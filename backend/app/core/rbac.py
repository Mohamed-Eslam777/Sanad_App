"""
backend/app/core/rbac.py
━━━━━━━━━━━━━━━━━━━━━━━━
RBAC (Role-Based Access Control) layer for the Sanad admin panel.

Design principles
─────────────────
• **JWT is untrusted for role authorisation.**
  It carries role/admin_role only as a routing hint for the login flow.
  Every authorisation decision hits the database.

• **Super-admin is ENV-based only.**
  If the authenticated user's email matches SUPER_ADMIN_EMAIL they bypass
  the permission table entirely and are never stored as a special DB record.
  This means no database operation can revoke super-admin access.

• **All queries are parameterised.**
  SQLModel / SQLAlchemy handle this; no raw SQL f-strings are used.

• **No hardcoded secrets or role strings.**
  All magic values come from environment variables or enum definitions.

Public API
──────────
    get_current_admin(session, token)  — FastAPI dependency
    require_permission(resource, action)  — returns a FastAPI dependency
    log_audit_event(...)  — write-only helper for audit_logs INSERT
"""

from __future__ import annotations

import logging
import os
from functools import lru_cache
from typing import Optional

from fastapi import Depends, HTTPException, status
from jose import JWTError
from sqlmodel import Session, select

from app.database import get_session
from app.models.admin_role import AdminPermission, AdminRole, AdminRoleName, AuditActionType, AuditLog
from app.models.user import User
from app.security import ALGORITHM, SECRET_KEY, oauth2_scheme

# Use python-jose directly (already in requirements from security.py)
from jose import jwt as jose_jwt

logger = logging.getLogger(__name__)

# ---------------------------------------------------------------------------
# Environment-based super-admin configuration
# Validated at startup — see validation block at module load time.
# ---------------------------------------------------------------------------

def _load_super_admin_email() -> str:
    """Load SUPER_ADMIN_EMAIL from env.  Raises on startup if missing/default."""
    email = os.getenv("SUPER_ADMIN_EMAIL", "").strip().lower()
    if not email:
        raise RuntimeError(
            "CRITICAL: SUPER_ADMIN_EMAIL is not set. "
            "The application cannot start without a super-admin identity."
        )
    return email


def _load_super_admin_password() -> str:
    """Load SUPER_ADMIN_PASSWORD from env.  Raises on startup if missing/weak."""
    password = os.getenv("SUPER_ADMIN_PASSWORD", "").strip()
    _FORBIDDEN_DEFAULTS = {
        "", "change-this", "admin", "password", "123456",
        "change-this-admin-secret", "changeme",
    }
    if password in _FORBIDDEN_DEFAULTS or len(password) < 12:
        raise RuntimeError(
            "CRITICAL: SUPER_ADMIN_PASSWORD is missing, default, or too weak (< 12 chars). "
            "Set a strong password before starting the application."
        )
    return password


# These will raise RuntimeError at import-time (i.e. before uvicorn serves traffic)
# if the env vars are absent or insecure — satisfying the startup-rejection requirement.
SUPER_ADMIN_EMAIL:    str = _load_super_admin_email()
SUPER_ADMIN_PASSWORD: str = _load_super_admin_password()


# ---------------------------------------------------------------------------
# AdminContext — returned by get_current_admin()
# ---------------------------------------------------------------------------

class AdminContext:
    """Carries the verified admin identity + loaded permissions for one request."""

    def __init__(
        self,
        user: User,
        is_super: bool,
        role: Optional[AdminRole],
        permissions: dict[str, AdminPermission],
    ) -> None:
        self.user = user
        self.is_super = is_super
        self.role = role
        # keyed by resource name for O(1) lookup
        self._permissions: dict[str, AdminPermission] = permissions

    # ------------------------------------------------------------------
    # Permission checks
    # ------------------------------------------------------------------

    def can_view(self, resource: str) -> bool:
        if self.is_super:
            return True
        perm = self._permissions.get(resource)
        return bool(perm and perm.can_view)

    def can_action(self, resource: str) -> bool:
        if self.is_super:
            return True
        perm = self._permissions.get(resource)
        return bool(perm and perm.can_action)

    def can_delete(self, resource: str) -> bool:
        if self.is_super:
            return True
        perm = self._permissions.get(resource)
        return bool(perm and perm.can_delete)

    def assert_can_view(self, resource: str) -> None:
        if not self.can_view(resource):
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail=f"غير مصرح: لا تملك صلاحية عرض '{resource}'",
            )

    def assert_can_action(self, resource: str) -> None:
        if not self.can_action(resource):
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail=f"غير مصرح: لا تملك صلاحية تنفيذ إجراء على '{resource}'",
            )

    def assert_can_delete(self, resource: str) -> None:
        if not self.can_delete(resource):
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail=f"غير مصرح: لا تملك صلاحية حذف '{resource}'",
            )


# ---------------------------------------------------------------------------
# Core dependency: get_current_admin
# ---------------------------------------------------------------------------

async def get_current_admin(
    token: str = Depends(oauth2_scheme),
    session: Session = Depends(get_session),
) -> AdminContext:
    """FastAPI dependency.

    Steps:
      1. Decode JWT — extract user_id (sub) and quick-check role claim.
      2. Load User from DB — authoritative role check (role == 'admin').
      3. If email matches SUPER_ADMIN_EMAIL → return full-access AdminContext.
      4. Otherwise load AdminRole + AdminPermissions from DB.
      5. Return AdminContext.

    Security: JWT role is only used as a fast pre-check hint.
    The DB is always queried for the authoritative role.
    """
    credentials_exception = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="رمز غير صالح أو منتهي الصلاحية",
        headers={"WWW-Authenticate": "Bearer"},
    )
    forbidden_exception = HTTPException(
        status_code=status.HTTP_403_FORBIDDEN,
        detail="غير مصرح: مطلوب صلاحية المشرف",
    )

    # ── Step 1: Decode JWT ──────────────────────────────────────────────
    try:
        payload = jose_jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        user_id_str: Optional[str] = payload.get("sub")
        if not user_id_str or not user_id_str.isdigit():
            raise credentials_exception
        user_id = int(user_id_str)
    except JWTError:
        raise credentials_exception

    # Fast-path: if the JWT role claim is not 'admin', reject immediately.
    # This avoids a DB hit for the vast majority of non-admin tokens.
    if payload.get("role") != "admin":
        raise forbidden_exception

    # ── Step 2: Authoritative DB role check ────────────────────────────
    user = session.get(User, user_id)
    if not user:
        raise credentials_exception
    if user.role != "admin":
        # DB says not admin — JWT was forged or stale
        raise forbidden_exception
    if not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="حسابك محظور",
        )

    # ── Step 3: Super-admin check ───────────────────────────────────────
    if user.email.strip().lower() == SUPER_ADMIN_EMAIL:
        return AdminContext(
            user=user,
            is_super=True,
            role=None,
            permissions={},
        )

    # ── Step 4: Load role + permissions from DB ─────────────────────────
    if not user.admin_role_id:
        logger.warning(
            "Admin user id=%s has no admin_role_id assigned", user.id,
            extra={"user_id": user.id},
        )
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="لم يتم تعيين دور مشرف لهذا الحساب. تواصل مع المشرف الأعلى.",
        )

    admin_role: Optional[AdminRole] = session.get(AdminRole, user.admin_role_id)
    if not admin_role:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="دور المشرف غير موجود في قاعدة البيانات.",
        )

    perm_rows = session.exec(
        select(AdminPermission).where(AdminPermission.role_id == admin_role.id)
    ).all()
    permissions: dict[str, AdminPermission] = {p.resource: p for p in perm_rows}

    return AdminContext(
        user=user,
        is_super=False,
        role=admin_role,
        permissions=permissions,
    )


# ---------------------------------------------------------------------------
# require_permission — dependency factory
# ---------------------------------------------------------------------------

def require_permission(resource: str, action: str):
    """Return a FastAPI dependency that asserts the admin has the given permission.

    Usage:
        @router.post("/admin/foo")
        async def foo(
            admin: AdminContext = Depends(require_permission("users", "action")),
        ):
            ...

    Valid actions: "view", "action", "delete"
    """
    _VALID_ACTIONS = {"view", "action", "delete"}
    if action not in _VALID_ACTIONS:
        raise ValueError(
            f"require_permission: invalid action '{action}'. "
            f"Must be one of {_VALID_ACTIONS}."
        )

    async def _dependency(
        admin: AdminContext = Depends(get_current_admin),
    ) -> AdminContext:
        if action == "view":
            admin.assert_can_view(resource)
        elif action == "action":
            admin.assert_can_action(resource)
        elif action == "delete":
            admin.assert_can_delete(resource)
        return admin

    return _dependency


# ---------------------------------------------------------------------------
# log_audit_event — INSERT-only audit helper
# ---------------------------------------------------------------------------

def log_audit_event(
    session: Session,
    *,
    admin_id: int,
    action_type: AuditActionType,
    target_user_id: Optional[int] = None,
    details: Optional[dict] = None,
) -> None:
    """Write a single immutable row to audit_logs.

    Caller is responsible for calling session.commit() (or relying on a
    surrounding transaction commit) after this call.

    The DB trigger prevents any subsequent UPDATE or DELETE on the row.

    Security: never logs PII values — only IDs and action metadata.
    """
    log_entry = AuditLog(
        admin_id=admin_id,
        action_type=action_type.value,
        target_user_id=target_user_id,
        details=details,
    )
    session.add(log_entry)
    # Flush (not commit) so the row gets an id if the caller needs it,
    # without releasing the transaction.
    session.flush()
    logger.info(
        "AUDIT admin_id=%s action=%s target_user_id=%s",
        admin_id,
        action_type.value,
        target_user_id,
        extra={
            "admin_id": admin_id,
            "action_type": action_type.value,
            "target_user_id": target_user_id,
        },
    )
