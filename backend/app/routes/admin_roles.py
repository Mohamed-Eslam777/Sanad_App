"""
backend/app/routes/admin_roles.py
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
RBAC role management endpoints — super-admin-only.

Security model
──────────────
• All 3 endpoints use require_permission("settings", "action").
  This is effectively super-admin-only because no seeded admin role has
  settings.can_action=True (verified via live admin_permissions data).
  The super_admin (ENV-based) bypasses all permission checks.

• PATCH /admin/users/{user_id}/role modifies both user.role and
  user.admin_role_id atomically to satisfy the DB CHECK constraint
  ck_user_admin_role_id_only_for_admins.

Audit logging
─────────────
PATCH /admin/users/{user_id}/role writes an immutable audit log entry:
  • assign_role — when granting a role (captures admin_id, target_user_id, role_id)
  • revoke_role — when revoking a role (captures admin_id, target_user_id, prior role_id)
Added via migration cabdd69bd0ff.
"""

from __future__ import annotations

import logging
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel
from sqlmodel import Session, select

from app.core.rbac import AdminContext, require_permission
from app.middleware.audit_middleware import record_audit_action
from app.database import get_session
from app.models.admin_role import AdminPermission, AdminRole, AuditActionType
from app.models.user import User

logger = logging.getLogger(__name__)
router = APIRouter(prefix="/admin", tags=["Admin – Role Management"])


# ---------------------------------------------------------------------------
# Request/response schemas
# ---------------------------------------------------------------------------

class RoleResponse(BaseModel):
    id: str
    name: str
    description: Optional[str] = None


class PermissionResponse(BaseModel):
    resource: str
    can_view: bool
    can_action: bool
    can_delete: bool


class AssignRoleBody(BaseModel):
    """
    role_id: UUID string of the admin_roles row to assign,
             or null to revoke the current role.
    """
    role_id: Optional[str] = None


class AssignRoleResponse(BaseModel):
    user_id: int
    role: str
    admin_role_id: Optional[str] = None
    message: str


# ---------------------------------------------------------------------------
# GET /admin/roles — list all DB-backed admin roles
# ---------------------------------------------------------------------------

@router.get(
    "/roles",
    response_model=list[RoleResponse],
    summary="قائمة أدوار المشرفين",
)
def list_admin_roles(
    admin: AdminContext = Depends(require_permission("settings", "action")),
    session: Session = Depends(get_session),
) -> list[RoleResponse]:
    """Super-admin only — list all admin roles defined in the database.

    Returns the 3 DB-backed roles (verification_admin, content_admin,
    reports_admin). super_admin is ENV-based and is never stored as a
    DB row.

    Permission: settings.action (super-admin-only by design — no
    non-super role has settings.can_action=True)
    """
    roles = session.exec(select(AdminRole).order_by(AdminRole.name)).all()
    return [
        RoleResponse(
            id=str(role.id),
            name=role.name.value if hasattr(role.name, "value") else str(role.name),
            description=role.description,
        )
        for role in roles
    ]


# ---------------------------------------------------------------------------
# GET /admin/roles/{role_id}/permissions — list a role's permission grants
# ---------------------------------------------------------------------------

@router.get(
    "/roles/{role_id}/permissions",
    response_model=list[PermissionResponse],
    summary="صلاحيات دور مشرف محدد",
)
def get_role_permissions(
    role_id: str,
    admin: AdminContext = Depends(require_permission("settings", "action")),
    session: Session = Depends(get_session),
) -> list[PermissionResponse]:
    """Super-admin only — list permission grants for a specific role.

    Permission: settings.action
    """
    role = session.get(AdminRole, role_id)
    if not role:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="الدور غير موجود",
        )

    perms = session.exec(
        select(AdminPermission)
        .where(AdminPermission.role_id == role_id)
        .order_by(AdminPermission.resource)
    ).all()

    return [
        PermissionResponse(
            resource=p.resource,
            can_view=p.can_view,
            can_action=p.can_action,
            can_delete=p.can_delete,
        )
        for p in perms
    ]


# ---------------------------------------------------------------------------
# PATCH /admin/users/{user_id}/role — assign or revoke a role
# ---------------------------------------------------------------------------

@router.patch(
    "/users/{user_id}/role",
    response_model=AssignRoleResponse,
    summary="تعيين أو إلغاء دور مشرف لمستخدم",
)
def assign_user_role(
    user_id: int,
    body: AssignRoleBody,
    admin: AdminContext = Depends(require_permission("settings", "action")),
    session: Session = Depends(get_session),
) -> AssignRoleResponse:
    """Super-admin only — assign or revoke an admin role for a user.

    **Grant** (role_id is a valid UUID):
      Sets user.role = 'admin' and user.admin_role_id = role_id.
      Both fields are updated atomically to satisfy the CHECK constraint
      ck_user_admin_role_id_only_for_admins.

    **Revoke** (role_id is null):
      Sets user.admin_role_id = NULL and user.role = 'individual'.
      Reverting to 'individual' (rather than keeping 'admin' with
      NULL admin_role_id) leaves the user in an unambiguous non-admin
      state. The admin+NULL combination is reserved for the ENV-based
      super_admin only.

    Permission: settings.action

    Audit: assign_role / revoke_role (written atomically in the same
    transaction as the role change)
    """
    # Validate target user exists
    user = session.get(User, user_id)
    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="المستخدم غير موجود",
        )

    # Prevent modifying the super-admin's own role
    from app.core.rbac import SUPER_ADMIN_EMAIL
    if user.email.strip().lower() == SUPER_ADMIN_EMAIL:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="لا يمكن تعديل دور المشرف الأعلى",
        )

    if body.role_id is not None:
        # ── GRANT: validate role_id exists ──────────────────────────────
        role = session.get(AdminRole, body.role_id)
        if not role:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="الدور غير موجود",
            )

        user.role = "admin"
        user.admin_role_id = body.role_id
        session.add(user)
        record_audit_action(
            session=session,
            admin_id=admin.user.id,
            action_type=AuditActionType.assign_role,
            target_user_id=user_id,
            details={"role_id": body.role_id},
        )
        session.commit()
        session.refresh(user)

        logger.info(
            "ROLE_ASSIGN admin_id=%s target_user_id=%s role_id=%s",
            admin.user.id, user_id, body.role_id,
        )
        return AssignRoleResponse(
            user_id=user_id,
            role=user.role,
            admin_role_id=str(user.admin_role_id) if user.admin_role_id else None,
            message=f"تم تعيين الدور '{role.name.value}' للمستخدم بنجاح",
        )

    else:
        # ── REVOKE: clear admin_role_id, revert role ────────────────────
        previous_role_id = str(user.admin_role_id) if user.admin_role_id else None
        user.admin_role_id = None
        user.role = "individual"
        session.add(user)
        record_audit_action(
            session=session,
            admin_id=admin.user.id,
            action_type=AuditActionType.revoke_role,
            target_user_id=user_id,
            details={"role_id": previous_role_id},
        )
        session.commit()
        session.refresh(user)

        logger.info(
            "ROLE_REVOKE admin_id=%s target_user_id=%s",
            admin.user.id, user_id,
        )
        return AssignRoleResponse(
            user_id=user_id,
            role=user.role,
            admin_role_id=None,
            message="تم إلغاء دور المشرف من المستخدم بنجاح",
        )
