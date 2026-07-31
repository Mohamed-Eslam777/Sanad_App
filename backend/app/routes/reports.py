from datetime import datetime
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel
from sqlalchemy import func
from sqlmodel import Session, select

from app.core.rbac import AdminContext, require_permission
from app.middleware.audit_middleware import record_audit_action
from app.models.admin_role import AuditActionType
from app.database import get_session
from app.models.report import Report, ReportStatus
from app.models.user import User
from app.routes.admin import PaginatedResponse
from app.security import get_current_user

router = APIRouter(prefix="/reports", tags=["Reports"])


# ---------------------------------------------------------------------------
# Response models
# ---------------------------------------------------------------------------

class ReportAdminView(BaseModel):
    """Enriched report representation for the admin panel."""

    id: int
    reporter_id: int
    reporter_name: str
    reporter_email: str
    reported_user_id: int
    reported_user_name: str
    reported_user_email: str
    reason: str
    created_at: str
    status: str
    resolved_at: Optional[str] = None
    admin_notes: Optional[str] = None
    help_request_id: Optional[int] = None
    reported_user_report_count: int = 0
    reporter_report_count: int = 0


# ---------------------------------------------------------------------------
# Request body schemas
# ---------------------------------------------------------------------------

class ResolveBody(BaseModel):
    admin_notes: Optional[str] = None


# ---------------------------------------------------------------------------
# Internal helpers
# ---------------------------------------------------------------------------

_UNKNOWN_NAME = "غير معروف"


def _enrich_report(
    report: Report,
    users_map: dict[int, User],
    counts_map: dict[int, int],
    reporter_counts_map: dict[int, int],
) -> ReportAdminView:
    """Map a Report ORM row + pre-fetched users dict into a ReportAdminView."""
    reporter = users_map.get(report.reporter_id)
    reported = users_map.get(report.reported_user_id)
    return ReportAdminView(
        id=report.id,
        reporter_id=report.reporter_id,
        reporter_name=reporter.name if reporter else _UNKNOWN_NAME,
        reporter_email=reporter.email if reporter else "",
        reported_user_id=report.reported_user_id,
        reported_user_name=reported.name if reported else _UNKNOWN_NAME,
        reported_user_email=reported.email if reported else "",
        reason=report.reason,
        created_at=report.created_at,
        status=report.status,
        resolved_at=report.resolved_at,
        admin_notes=report.admin_notes,
        help_request_id=report.help_request_id,
        reported_user_report_count=counts_map.get(report.reported_user_id, 0),
        reporter_report_count=reporter_counts_map.get(report.reporter_id, 0),
    )


# ---------------------------------------------------------------------------
# Public endpoint
# ---------------------------------------------------------------------------

@router.post("/", status_code=201)
async def submit_report(
    reported_user_id: int,
    reason: str,
    help_request_id: Optional[int] = None,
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
        help_request_id=help_request_id,
    )
    session.add(new_report)
    session.commit()

    return {"message": "تم إرسال البلاغ بنجاح، ستقوم الإدارة بمراجعته"}


# ---------------------------------------------------------------------------
# Admin endpoints
# ---------------------------------------------------------------------------

@router.get("/", response_model=PaginatedResponse)
async def list_reports(
    skip: int = Query(default=0, ge=0),
    limit: int = Query(default=20, ge=1, le=100),
    status: Optional[str] = Query(default=None, description="تصفية حسب الحالة: pending, resolved, dismissed"),
    admin: AdminContext = Depends(require_permission("reports", "view")),
    session: Session = Depends(get_session),
):
    """Admin only — list all reports with pagination and optional status filter.

    Permission: reports.view
    """
    query = select(Report)
    count_query = select(func.count(Report.id))

    # Apply status filter (permissive — invalid values are silently ignored,
    # mirroring admin.py's role filter convention).
    if status is not None:
        valid_statuses = {s.value for s in ReportStatus}
        if status in valid_statuses:
            query = query.where(Report.status == status)
            count_query = count_query.where(Report.status == status)

    total: int = session.exec(count_query).one()
    reports = session.exec(query.offset(skip).limit(limit)).all()

    # Batch-fetch all referenced users in a single query
    all_user_ids: set[int] = set()
    for r in reports:
        all_user_ids.add(r.reporter_id)
        all_user_ids.add(r.reported_user_id)

    users_map: dict[int, User] = {}
    if all_user_ids:
        users = session.exec(select(User).where(User.id.in_(all_user_ids))).all()
        users_map = {u.id: u for u in users}

    # Count total reports (all statuses) for each reported_user_id on this page
    reported_ids = {r.reported_user_id for r in reports}
    counts_map: dict[int, int] = {}
    if reported_ids:
        count_rows = session.exec(
            select(Report.reported_user_id, func.count(Report.id))
            .where(Report.reported_user_id.in_(reported_ids))
            .group_by(Report.reported_user_id)
        ).all()
        counts_map = {uid: cnt for uid, cnt in count_rows}

    # Count total reports (all statuses) for each reporter_id on this page
    reporter_ids = {r.reporter_id for r in reports}
    reporter_counts_map: dict[int, int] = {}
    if reporter_ids:
        reporter_count_rows = session.exec(
            select(Report.reporter_id, func.count(Report.id))
            .where(Report.reporter_id.in_(reporter_ids))
            .group_by(Report.reporter_id)
        ).all()
        reporter_counts_map = {uid: cnt for uid, cnt in reporter_count_rows}

    items = [_enrich_report(r, users_map, counts_map, reporter_counts_map) for r in reports]

    return PaginatedResponse(items=items, total=total, skip=skip, limit=limit)


@router.get("/{report_id}", response_model=ReportAdminView)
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

    reporter = session.get(User, report.reporter_id)
    reported = session.get(User, report.reported_user_id)
    users_map: dict[int, User] = {}
    if reporter:
        users_map[reporter.id] = reporter
    if reported:
        users_map[reported.id] = reported

    # Count total reports (all statuses) for the reported user
    total_count: int = session.exec(
        select(func.count(Report.id)).where(
            Report.reported_user_id == report.reported_user_id
        )
    ).one()
    counts_map: dict[int, int] = {report.reported_user_id: total_count}

    # Count total reports (all statuses) submitted by the reporter
    total_reporter_count: int = session.exec(
        select(func.count(Report.id)).where(
            Report.reporter_id == report.reporter_id
        )
    ).one()
    reporter_counts_map: dict[int, int] = {report.reporter_id: total_reporter_count}

    return _enrich_report(report, users_map, counts_map, reporter_counts_map)


@router.patch("/{report_id}/resolve")
async def resolve_report(
    report_id: int,
    body: ResolveBody = ResolveBody(),
    admin: AdminContext = Depends(require_permission("reports", "action")),
    session: Session = Depends(get_session),
):
    """Admin only — mark a report as resolved.

    Permission: reports.action
    Audit: resolve (written atomically in the same transaction as the status change)
    """
    report = session.get(Report, report_id)
    if not report:
        raise HTTPException(status_code=404, detail="البلاغ غير موجود")

    report.status = ReportStatus.resolved
    report.resolved_at = datetime.utcnow().isoformat()
    if body.admin_notes is not None:
        report.admin_notes = body.admin_notes

    session.add(report)
    record_audit_action(
        session=session,
        admin_id=admin.user.id,
        action_type=AuditActionType.resolve,
        target_user_id=report.reported_user_id,
        details={"report_id": report_id},
    )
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
    Audit: dismiss (written atomically in the same transaction as the status change)
    """
    report = session.get(Report, report_id)
    if not report:
        raise HTTPException(status_code=404, detail="البلاغ غير موجود")

    report.status = ReportStatus.dismissed
    report.resolved_at = datetime.utcnow().isoformat()
    if body.admin_notes is not None:
        report.admin_notes = body.admin_notes

    session.add(report)
    record_audit_action(
        session=session,
        admin_id=admin.user.id,
        action_type=AuditActionType.dismiss,
        target_user_id=report.reported_user_id,
        details={"report_id": report_id},
    )
    session.commit()
    session.refresh(report)
    return report
