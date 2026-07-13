from datetime import datetime
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel
from sqlmodel import Session, select

from app.core.rbac import AdminContext, require_permission
from app.database import get_session
from app.models.report import Report, ReportStatus
from app.models.user import User
from app.security import get_current_user

router = APIRouter(prefix="/reports", tags=["Reports"])


# ---------------------------------------------------------------------------
# Helper
# ---------------------------------------------------------------------------

def _require_admin(current_user: dict) -> None:
    """Raise 403 if the JWT payload does not carry the admin role."""
    if current_user.get("role") != "admin":
        raise HTTPException(status_code=403, detail="Admin access required")


# ---------------------------------------------------------------------------
# Request body schemas
# ---------------------------------------------------------------------------

class ResolveBody(BaseModel):
    admin_notes: Optional[str] = None


# ---------------------------------------------------------------------------
# Public endpoint
# ---------------------------------------------------------------------------

@router.post("/", status_code=201)
async def submit_report(
    reported_user_id: int,
    reason: str,
    current_user: dict = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    if int(current_user["sub"]) == reported_user_id:
        raise HTTPException(status_code=400, detail="لا يمكنك الإبلاغ عن نفسك")

    # Check if reported user exists
    reported_user = session.get(User, reported_user_id)
    if not reported_user:
        raise HTTPException(status_code=404, detail="المستخدم غير موجود")

    new_report = Report(
        reporter_id=int(current_user["sub"]),
        reported_user_id=reported_user_id,
        reason=reason,
    )
    session.add(new_report)
    session.commit()

    return {"message": "تم إرسال البلاغ بنجاح، ستقوم الإدارة بمراجعته"}


# ---------------------------------------------------------------------------
# Admin endpoints
# ---------------------------------------------------------------------------

@router.get("/")
async def list_reports(
    skip: int = Query(default=0, ge=0),
    limit: int = Query(default=20, ge=1, le=100),
    admin: AdminContext = Depends(require_permission("reports", "view")),
    session: Session = Depends(get_session),
):
    """Admin only — list all reports with pagination.

    Permission: reports.view
    """
    reports = session.exec(select(Report).offset(skip).limit(limit)).all()
    return reports


@router.get("/{report_id}")
async def get_report(
    report_id: int,
    admin: AdminContext = Depends(require_permission("reports", "view")),
    session: Session = Depends(get_session),
):
    """Admin only — retrieve a single report by ID.

    Permission: reports.view
    """
    report = session.get(Report, report_id)
    if not report:
        raise HTTPException(status_code=404, detail="البلاغ غير موجود")
    return report


@router.patch("/{report_id}/resolve")
async def resolve_report(
    report_id: int,
    body: ResolveBody = ResolveBody(),
    admin: AdminContext = Depends(require_permission("reports", "action")),
    session: Session = Depends(get_session),
):
    """Admin only — mark a report as resolved.

    Permission: reports.action
    Audit logging: not added — 'resolve' does not map to any of the 8 allowed
    AuditActionType values (approve/reject/suspend/unsuspend/delete/warn/
    message/verify). Adding 'approve' or 'reject' here would produce
    misleading audit records. A new action_type ('resolve') should be added
    to ck_audit_logs_action_type in a follow-up migration before logging.
    """
    report = session.get(Report, report_id)
    if not report:
        raise HTTPException(status_code=404, detail="البلاغ غير موجود")

    report.status = ReportStatus.resolved
    report.resolved_at = datetime.utcnow().isoformat()
    if body.admin_notes is not None:
        report.admin_notes = body.admin_notes

    session.add(report)
    session.commit()
    session.refresh(report)
    return report


@router.patch("/{report_id}/dismiss")
async def dismiss_report(
    report_id: int,
    body: ResolveBody = ResolveBody(),
    admin: AdminContext = Depends(require_permission("reports", "action")),
    session: Session = Depends(get_session),
):
    """Admin only — dismiss a report.

    Permission: reports.action
    Audit logging: not added — 'dismiss' does not map to any of the 8 allowed
    AuditActionType values. See resolve_report docstring for the full rationale.
    A new action_type ('dismiss') should be added to ck_audit_logs_action_type
    in a follow-up migration before logging.
    """
    report = session.get(Report, report_id)
    if not report:
        raise HTTPException(status_code=404, detail="البلاغ غير موجود")

    report.status = ReportStatus.dismissed
    report.resolved_at = datetime.utcnow().isoformat()
    if body.admin_notes is not None:
        report.admin_notes = body.admin_notes

    session.add(report)
    session.commit()
    session.refresh(report)
    return report
