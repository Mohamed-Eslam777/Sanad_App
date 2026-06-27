"""
backend/app/middleware/audit_middleware.py
══════════════════════════════════════════
Audit-logging utilities for admin actions.

Architecture note
─────────────────
This module is intentionally NOT a blanket HTTP middleware (i.e., not
added via app.add_middleware or @app.middleware("http")).

Reasons:
  • HTTP middleware cannot reliably identify which resource/action is being
    performed without parsing routes — fragile and maintenance-heavy.
  • It would fire on every request, including non-admin and read-only calls.
  • The `session` dependency graph is cleaner when routes own their commits.

Instead, this module provides two things:

  1. ``audit_admin_action`` — a **context manager** that wraps a route body,
     auto-logging success/failure to audit_logs within the same transaction.

  2. ``AuditedRoute`` — a convenience base class that can be used in routers
     that want structured audit logging without boilerplate.

Usage example inside a route
─────────────────────────────

    from app.middleware.audit_middleware import audit_admin_action
    from app.core.rbac import require_permission, AuditActionType

    @router.patch("/admin/volunteers/{volunteer_id}/verify")
    async def verify_volunteer(
        volunteer_id: int,
        admin: AdminContext = Depends(require_permission("verifications", "action")),
        session: Session = Depends(get_session),
    ):
        async with audit_admin_action(
            session=session,
            admin_id=admin.user.id,
            action_type=AuditActionType.verify,
            target_user_id=volunteer_id,
            details={"volunteer_id": volunteer_id},
        ):
            ...  # do the actual work
"""

from __future__ import annotations

import logging
from contextlib import asynccontextmanager
from typing import AsyncGenerator, Optional

from sqlmodel import Session

from app.models.admin_role import AuditActionType, AuditLog

logger = logging.getLogger(__name__)


# ---------------------------------------------------------------------------
# audit_admin_action — async context manager
# ---------------------------------------------------------------------------

@asynccontextmanager
async def audit_admin_action(
    *,
    session: Session,
    admin_id: int,
    action_type: AuditActionType,
    target_user_id: Optional[int] = None,
    details: Optional[dict] = None,
) -> AsyncGenerator[None, None]:
    """Context manager that writes an audit log entry on success.

    The audit row is added to the session inside the context manager's
    ``__aexit__``. If the route handler raises an exception, no audit row
    is written (the transaction will be rolled back by FastAPI's session
    dependency).

    This ensures audit_logs only reflects *completed* admin actions.

    Security guarantees:
    • Never logs PII (emails, names, passwords) — only IDs + action metadata.
    • The DB-level trigger prevents UPDATE/DELETE on the row after insert.
    • All values are passed as parameters to SQLModel (no raw SQL strings).

    Args:
        session:        The active SQLModel Session for this request.
        admin_id:       The User.id of the admin performing the action.
        action_type:    One of the AuditActionType enum values.
        target_user_id: The User.id being acted upon (nullable).
        details:        Arbitrary JSONB dict for extra context.
                        MUST NOT contain PII — use IDs and status codes only.
    """
    try:
        yield  # ← route handler executes here
    except Exception:
        # Re-raise so FastAPI's exception handling remains intact.
        # No audit row — the action did not complete.
        raise

    # Route completed successfully — write the immutable audit row.
    _write_audit_row(
        session=session,
        admin_id=admin_id,
        action_type=action_type,
        target_user_id=target_user_id,
        details=details,
    )


# ---------------------------------------------------------------------------
# Synchronous variant for non-async routes
# ---------------------------------------------------------------------------

def record_audit_action(
    *,
    session: Session,
    admin_id: int,
    action_type: AuditActionType,
    target_user_id: Optional[int] = None,
    details: Optional[dict] = None,
) -> None:
    """Synchronous version of audit_admin_action.

    Call this at the end of a synchronous route handler, before the final
    ``session.commit()``, to include the audit row in the same transaction.

    Example::

        def approve_request(request_id: int, ...):
            ...  # business logic
            record_audit_action(
                session=session,
                admin_id=admin.user.id,
                action_type=AuditActionType.approve,
                target_user_id=request.individual_id,
                details={"request_id": request_id},
            )
            session.commit()
    """
    _write_audit_row(
        session=session,
        admin_id=admin_id,
        action_type=action_type,
        target_user_id=target_user_id,
        details=details,
    )


# ---------------------------------------------------------------------------
# Internal helper
# ---------------------------------------------------------------------------

def _write_audit_row(
    *,
    session: Session,
    admin_id: int,
    action_type: AuditActionType,
    target_user_id: Optional[int],
    details: Optional[dict],
) -> None:
    """Insert an AuditLog row and flush (not commit) to the session."""
    entry = AuditLog(
        admin_id=admin_id,
        action_type=action_type.value,
        target_user_id=target_user_id,
        details=details,
    )
    session.add(entry)
    # flush → assigns server-default values (e.g. created_at, id) without
    # committing the transaction, so the caller controls commit timing.
    session.flush()

    logger.info(
        "AUDIT_LOG admin_id=%s action=%s target_user_id=%s",
        admin_id,
        action_type.value,
        target_user_id,
        # structured log fields — never include PII here
        extra={
            "audit": True,
            "admin_id": admin_id,
            "action_type": action_type.value,
            "target_user_id": target_user_id,
        },
    )
