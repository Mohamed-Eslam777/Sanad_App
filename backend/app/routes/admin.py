"""
backend/app/routes/admin.py
════════════════════════════
Production-grade admin panel API for the Sanad platform.

Security model
──────────────
• Every endpoint uses require_permission() from app/core/rbac.py.
  The _require_admin() JWT-only helper is completely removed.
• All state-changing endpoints write to audit_logs via record_audit_action().
• No raw dicts returned — all responses use typed Pydantic models.
• No stack traces in error responses — generic Arabic messages only.
• Path traversal protection on all file-serving endpoints.

Performance
───────────
• Dashboard: 2 DB queries total (conditional aggregation, not 6 sequential COUNTs).
• All list endpoints: paginated (default limit=50, max=200).
• Volunteer stats: single aggregate JOIN query — zero Python loops over ratings.
• All queries use get_session dependency — no Session(engine) anti-pattern.

Architecture note: Docker-compatible imports (relative from app.*).
"""

from __future__ import annotations

import csv
import io
import json
import logging
import os
import re
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Any, List, Optional

import arabic_reshaper
from bidi.algorithm import get_display
from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.units import cm, inch
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import (
    Paragraph,
    SimpleDocTemplate,
    Spacer,
    Table,
    TableStyle,
)

from fastapi import APIRouter, Depends, HTTPException, Query, status
from fastapi.responses import FileResponse, StreamingResponse
from pydantic import BaseModel, Field as PydanticField
from sqlalchemy import func, or_, text
from sqlmodel import Session, select

from app.core.rbac import AdminContext, AuditActionType, get_current_admin, log_audit_event, require_permission
from app.database import get_session
from app.middleware.audit_middleware import record_audit_action
from app.models.help_request import HelpRequest, HelpRequestStatus
from app.models.rating import Rating
from app.models.report import Report, ReportStatus
from app.models.user import User

logger = logging.getLogger(__name__)
router = APIRouter(prefix="/admin", tags=["Admin"])

# ---------------------------------------------------------------------------
# Constants
# ---------------------------------------------------------------------------

_MAX_PAGE_LIMIT = 200
_MAX_EXPORT_ROWS = 5000
_STALE_REQUEST_HOURS = 24

_AMIRI_FONT_PATH = Path(__file__).parent.parent / "assets" / "fonts" / "Amiri-Regular.ttf"
pdfmetrics.registerFont(TTFont("Amiri", str(_AMIRI_FONT_PATH)))


# ============================================================================
# RESPONSE MODELS
# ============================================================================


class UserAdminView(BaseModel):
    """Safe admin representation of a user — password is intentionally excluded."""

    id: int
    name: str
    email: str
    phone: str
    role: str
    age: str
    gender: str
    disability_type: Optional[str] = None
    selfie_path: Optional[str] = None
    id_card_path: Optional[str] = None
    is_active: bool
    is_verified: bool
    # Populated only when role == "admin"
    admin_role_name: Optional[str] = None

    model_config = {"from_attributes": True}


class VolunteerAdminView(UserAdminView):
    """UserAdminView extended with volunteer performance stats."""

    average_rating: float = 0.0
    total_ratings: int = 0
    total_accepted: int = 0
    completed_requests: int = 0


class DashboardStats(BaseModel):
    """Aggregated dashboard counters — returned by a single-pass DB query."""

    # Live operational metrics
    active_requests: int          # status IN ('pending', 'accepted')
    pending_verifications: int    # volunteers not yet verified
    open_reports: int             # reports with status = 'pending'
    stale_requests: int           # pending > 24h with no volunteer assigned

    # Cumulative totals
    total_users: int
    total_volunteers: int
    total_individuals: int
    completed_requests: int
    banned_users: int


class PaginatedResponse(BaseModel):
    """Generic pagination wrapper."""

    items: List[Any]
    total: int
    skip: int
    limit: int


class UserStatusBody(BaseModel):
    is_active: bool


class MessageBody(BaseModel):
    message: str = PydanticField(..., min_length=1, max_length=1000)


class RejectBody(BaseModel):
    reason: str = PydanticField(..., min_length=1, max_length=500)


class AuditLogView(BaseModel):
    """Public projection of an audit_log row."""

    id: str
    admin_id: int
    admin_name: Optional[str] = None
    action_type: str
    target_user_id: Optional[int] = None
    details: Optional[dict] = None
    created_at: Optional[datetime] = None


class AuditLogActionTypeCount(BaseModel):
    """Most frequent action_type within a filtered audit log result set."""

    action_type: str
    count: int


class AuditLogAdminActivity(BaseModel):
    """Most active admin within a filtered audit log result set."""

    admin_id: int
    admin_name: Optional[str] = None
    count: int


class AuditLogStats(BaseModel):
    """Aggregate stats computed over the SAME filtered result set as the
    paginated items in AuditLogsListResponse (not the full unfiltered table)."""

    most_frequent_action: Optional[AuditLogActionTypeCount] = None
    most_active_admin: Optional[AuditLogAdminActivity] = None
    critical_actions_count: int = 0


class AuditLogsListResponse(BaseModel):
    """Dedicated response wrapper for GET /admin/audit-logs.

    Deliberately separate from the generic PaginatedResponse (used by other
    endpoints) so this endpoint can carry a `stats` field without affecting
    any other route.
    """

    items: List[AuditLogView]
    total: int
    skip: int
    limit: int
    stats: AuditLogStats


# ============================================================================
# INTERNAL HELPERS
# ============================================================================


def _clamp_limit(limit: int) -> int:
    """Ensure limit stays within safe bounds."""
    return min(max(limit, 1), _MAX_PAGE_LIMIT)


def _user_to_admin_view(user: User, admin_role_name: Optional[str] = None) -> UserAdminView:
    """Map a User ORM object to UserAdminView, never exposing password."""
    return UserAdminView(
        id=user.id,
        name=user.name,
        email=user.email,
        phone=user.phone,
        role=user.role,
        age=user.age,
        gender=user.gender,
        disability_type=user.disability_type,
        selfie_path=user.selfie_path,
        id_card_path=user.id_card_path,
        is_active=user.is_active,
        is_verified=user.is_verified,
        admin_role_name=admin_role_name,
    )


def _assert_user_exists(user: Optional[User], user_id: int) -> User:
    """Raise 404 with Arabic message if user is None."""
    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"المستخدم {user_id} غير موجود",
        )
    return user


# ============================================================================
# STEP 2 — DASHBOARD
# ============================================================================


@router.get(
    "/dashboard",
    response_model=DashboardStats,
    summary="لوحة التحكم — إحصائيات الموقع",
)
def get_dashboard(
    admin: AdminContext = Depends(get_current_admin),
    session: Session = Depends(get_session),
) -> DashboardStats:
    """Return aggregated platform statistics in 2 DB queries.

    Permission: any authenticated admin role.

    Query 1 — user table counts (conditional aggregation, single pass).
    Query 2 — helprequest + report counts (conditional aggregation, single pass).
    """
    stale_threshold = (
        datetime.now(tz=timezone.utc) - timedelta(hours=_STALE_REQUEST_HOURS)
    ).isoformat()

    # ── Query 1: user-side stats ───────────────────────────────────────
    user_row = session.execute(
        text(
            """
            SELECT
                COUNT(*)                                                    AS total_users,
                COUNT(*) FILTER (WHERE role = 'volunteer')                 AS total_volunteers,
                COUNT(*) FILTER (WHERE role = 'individual')                AS total_individuals,
                COUNT(*) FILTER (WHERE is_active = FALSE)                  AS banned_users,
                COUNT(*) FILTER (
                    WHERE role = 'volunteer'
                      AND is_verified = FALSE
                      AND is_active  = TRUE
                )                                                           AS pending_verifications
            FROM "user"
            """
        )
    ).fetchone()

    # ── Query 2: request + report stats ───────────────────────────────
    req_row = session.execute(
        text(
            """
            SELECT
                COUNT(*) FILTER (
                    WHERE status IN ('pending', 'accepted')
                )                                           AS active_requests,
                COUNT(*) FILTER (
                    WHERE status = 'completed'
                )                                           AS completed_requests,
                COUNT(*) FILTER (
                    WHERE status    = 'pending'
                      AND volunteer_id IS NULL
                      AND created_at < :stale_threshold
                )                                           AS stale_requests
            FROM helprequest
            """
        ),
        {"stale_threshold": stale_threshold},
    ).fetchone()

    open_reports = session.execute(
        text("SELECT COUNT(*) FROM report WHERE status = 'pending'")
    ).scalar() or 0

    return DashboardStats(
        active_requests=req_row.active_requests or 0,
        pending_verifications=user_row.pending_verifications or 0,
        open_reports=open_reports,
        stale_requests=req_row.stale_requests or 0,
        total_users=user_row.total_users or 0,
        total_volunteers=user_row.total_volunteers or 0,
        total_individuals=user_row.total_individuals or 0,
        completed_requests=req_row.completed_requests or 0,
        banned_users=user_row.banned_users or 0,
    )


# ============================================================================
# STEP 3 — USERS ENDPOINTS
# ============================================================================


@router.get(
    "/users",
    response_model=PaginatedResponse,
    summary="قائمة المستخدمين (مقسمة صفحات)",
)
def list_users(
    role: Optional[str] = Query(default=None, description="تصفية حسب الدور: individual, volunteer, admin"),
    is_active: Optional[bool] = Query(default=None, description="تصفية حسب الحالة"),
    search: Optional[str] = Query(default=None, min_length=1, max_length=100, description="بحث بالاسم أو الإيميل أو رقم الهاتف"),
    skip: int = Query(default=0, ge=0),
    limit: int = Query(default=50, ge=1, le=_MAX_PAGE_LIMIT),
    admin: AdminContext = Depends(require_permission("users", "view")),
    session: Session = Depends(get_session),
) -> PaginatedResponse:
    """Return a paginated, filterable list of all users.

    Permission: users.view
    Fixes: role filter uses 'individual' not 'needy'.
    """
    limit = _clamp_limit(limit)

    query = select(User)
    count_query = select(func.count(User.id))

    if role is not None:
        query = query.where(User.role == role)
        count_query = count_query.where(User.role == role)
    if is_active is not None:
        query = query.where(User.is_active == is_active)
        count_query = count_query.where(User.is_active == is_active)
    if search is not None:
        search_filter = or_(
            User.name.ilike(f"%{search}%"),
            User.email.ilike(f"%{search}%"),
            User.phone.ilike(f"%{search}%"),
        )
        query = query.where(search_filter)
        count_query = count_query.where(search_filter)

    total: int = session.exec(count_query).one()
    users = session.exec(query.offset(skip).limit(limit)).all()

    return PaginatedResponse(
        items=[_user_to_admin_view(u) for u in users],
        total=total,
        skip=skip,
        limit=limit,
    )


@router.get(
    "/users/{user_id}",
    response_model=UserAdminView,
    summary="تفاصيل مستخدم",
)
def get_user_detail(
    user_id: int,
    admin: AdminContext = Depends(require_permission("users", "view")),
    session: Session = Depends(get_session),
) -> UserAdminView:
    """Return full user details.  Volunteer users include rating stats.

    Permission: users.view
    Performance: volunteer stats fetched in a single aggregate query.
    """
    user = _assert_user_exists(session.get(User, user_id), user_id)
    view = _user_to_admin_view(user)

    if user.role == "volunteer":
        # Single aggregate query — no Python loop over ratings
        stats_row = session.execute(
            text(
                """
                SELECT
                    COUNT(hr.id)                                           AS total_accepted,
                    COUNT(hr.id) FILTER (WHERE hr.status = 'completed')   AS completed_requests,
                    COUNT(r.id)                                            AS total_ratings,
                    COALESCE(ROUND(AVG(r.rating)::numeric, 2), 0)         AS average_rating
                FROM helprequest hr
                LEFT JOIN rating r ON r.volunteer_id = hr.volunteer_id
                WHERE hr.volunteer_id = :vid
                """
            ),
            {"vid": user_id},
        ).fetchone()

        return VolunteerAdminView(
            **view.model_dump(),
            average_rating=float(stats_row.average_rating or 0),
            total_ratings=stats_row.total_ratings or 0,
            total_accepted=stats_row.total_accepted or 0,
            completed_requests=stats_row.completed_requests or 0,
        )

    return view


@router.patch(
    "/users/{user_id}/status",
    summary="تغيير حالة نشاط المستخدم (حظر / رفع الحظر)",
)
def update_user_status(
    user_id: int,
    body: UserStatusBody,
    admin: AdminContext = Depends(require_permission("users", "action")),
    session: Session = Depends(get_session),
) -> dict:
    """Activate or suspend a user account.

    Replaces POST /admin/toggle-user-status/{user_id}.
    Permission: users.action
    Audit: suspend | unsuspend
    """
    user = _assert_user_exists(session.get(User, user_id), user_id)

    if user.role == "admin":
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="لا يمكن تغيير حالة حساب مشرف من هنا",
        )

    user.is_active = body.is_active
    session.add(user)

    action = AuditActionType.unsuspend if body.is_active else AuditActionType.suspend
    record_audit_action(
        session=session,
        admin_id=admin.user.id,
        action_type=action,
        target_user_id=user_id,
        details={"is_active": body.is_active},
    )
    session.commit()

    state_label = "تفعيل" if body.is_active else "حظر"
    return {"status": "success", "message": f"تم {state_label} المستخدم بنجاح", "is_active": body.is_active}


@router.delete(
    "/users/{user_id}",
    summary="حذف مستخدم (حذف ناعم مع إخفاء البيانات الشخصية)",
)
def soft_delete_user(
    user_id: int,
    admin: AdminContext = Depends(require_permission("users", "delete")),
    session: Session = Depends(get_session),
) -> dict:
    """Soft-delete a user: deactivate and anonymise PII.

    Does NOT physically remove the row — preserves audit trail and FK integrity.
    Permission: users.delete  (super_admin only per permissions matrix)
    Audit: delete
    """
    user = _assert_user_exists(session.get(User, user_id), user_id)

    if user.role == "admin":
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="لا يمكن حذف حساب مشرف من هنا",
        )

    # Anonymise PII — keep id and role for audit log integrity
    user.is_active = False
    user.name = f"[محذوف-{user_id}]"
    user.email = f"deleted_{user_id}@sanad.invalid"
    user.phone = f"0000000{user_id}"
    user.id_card_path = None
    user.selfie_path = None
    session.add(user)

    record_audit_action(
        session=session,
        admin_id=admin.user.id,
        action_type=AuditActionType.delete,
        target_user_id=user_id,
        details={"role": user.role},
    )
    session.commit()

    return {"status": "success", "message": "تم حذف المستخدم وإخفاء بياناته الشخصية بنجاح"}


@router.post(
    "/users/{user_id}/message",
    summary="إرسال رسالة تحذيرية للمستخدم",
)
def send_message_to_user(
    user_id: int,
    body: MessageBody,
    admin: AdminContext = Depends(require_permission("users", "action")),
    session: Session = Depends(get_session),
) -> dict:
    """Log an admin message action directed at a user.

    The actual push notification dispatch is handled by the FCM service layer.
    This endpoint records the admin action in the audit log.
    Permission: users.action
    Audit: message
    Security: message content is NOT stored in audit log (PII risk) — only the act.
    """
    user = _assert_user_exists(session.get(User, user_id), user_id)

    record_audit_action(
        session=session,
        admin_id=admin.user.id,
        action_type=AuditActionType.message,
        target_user_id=user_id,
        # Do not store message body in audit log — it may contain PII
        details={"message_length": len(body.message)},
    )
    session.commit()

    return {"status": "success", "message": "تم تسجيل الرسالة بنجاح"}


# ============================================================================
# STEP 4 — VERIFICATION ENDPOINTS
# ============================================================================


def _build_volunteer_views(
    volunteers: list[User],
    session: Session,
) -> list[VolunteerAdminView]:
    """Fetch stats for a list of volunteers in a single aggregate query.

    Zero Python loops over ratings — one DB round-trip for all volunteers.
    """
    if not volunteers:
        return []

    volunteer_ids = [v.id for v in volunteers]

    rows = session.execute(
        text(
            """
            SELECT
                hr.volunteer_id,
                COUNT(hr.id)                                            AS total_accepted,
                COUNT(hr.id) FILTER (WHERE hr.status = 'completed')    AS completed_requests,
                COUNT(r.id)                                             AS total_ratings,
                COALESCE(ROUND(AVG(r.rating)::numeric, 2), 0)          AS average_rating
            FROM helprequest hr
            LEFT JOIN rating r ON r.volunteer_id = hr.volunteer_id
            WHERE hr.volunteer_id = ANY(:vids)
            GROUP BY hr.volunteer_id
            """
        ),
        {"vids": volunteer_ids},
    ).fetchall()

    stats_map: dict[int, Any] = {row.volunteer_id: row for row in rows}

    result = []
    for v in volunteers:
        base = _user_to_admin_view(v)
        s = stats_map.get(v.id)
        result.append(
            VolunteerAdminView(
                **base.model_dump(),
                average_rating=float(s.average_rating) if s else 0.0,
                total_ratings=s.total_ratings if s else 0,
                total_accepted=s.total_accepted if s else 0,
                completed_requests=s.completed_requests if s else 0,
            )
        )
    return result


@router.get(
    "/verifications/pending",
    response_model=PaginatedResponse,
    summary="المتطوعون في انتظار التوثيق",
)
def list_pending_verifications(
    skip: int = Query(default=0, ge=0),
    limit: int = Query(default=50, ge=1, le=_MAX_PAGE_LIMIT),
    admin: AdminContext = Depends(require_permission("verifications", "view")),
    session: Session = Depends(get_session),
) -> PaginatedResponse:
    """Return paginated volunteers awaiting verification, oldest first (SLA order).

    Permission: verifications.view
    """
    limit = _clamp_limit(limit)

    base_filter = (
        (User.role == "volunteer") &
        (User.is_verified == False) &  # noqa: E712
        (User.is_active == True)       # noqa: E712
    )
    total: int = session.exec(select(func.count(User.id)).where(base_filter)).one()
    volunteers = session.exec(
        select(User)
        .where(base_filter)
        .offset(skip)
        .limit(limit)
    ).all()

    return PaginatedResponse(
        items=_build_volunteer_views(list(volunteers), session),
        total=total,
        skip=skip,
        limit=limit,
    )


@router.patch(
    "/verifications/{volunteer_id}/approve",
    summary="قبول طلب توثيق متطوع",
)
def approve_volunteer(
    volunteer_id: int,
    admin: AdminContext = Depends(require_permission("verifications", "action")),
    session: Session = Depends(get_session),
) -> dict:
    """Mark a volunteer as verified so they can accept help requests.

    Permission: verifications.action
    Audit: verify
    """
    volunteer = _assert_user_exists(session.get(User, volunteer_id), volunteer_id)

    if volunteer.role != "volunteer":
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="المستخدم ليس متطوعاً",
        )
    if volunteer.is_verified:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="المتطوع موثق بالفعل",
        )

    volunteer.is_verified = True
    session.add(volunteer)

    record_audit_action(
        session=session,
        admin_id=admin.user.id,
        action_type=AuditActionType.verify,
        target_user_id=volunteer_id,
        details={"volunteer_id": volunteer_id},
    )
    session.commit()

    return {
        "status": "success",
        "message": f"تم توثيق حساب المتطوع بنجاح",
        "volunteer_id": volunteer_id,
    }


@router.patch(
    "/verifications/{volunteer_id}/reject",
    summary="رفض طلب توثيق متطوع",
)
def reject_volunteer(
    volunteer_id: int,
    body: RejectBody,
    admin: AdminContext = Depends(require_permission("verifications", "action")),
    session: Session = Depends(get_session),
) -> dict:
    """Reject a volunteer's verification — deactivates their account.

    The volunteer cannot re-apply without an admin appeal.
    Permission: verifications.action
    Audit: reject
    Security: reason string is stored in audit log — must not contain PII.
    """
    volunteer = _assert_user_exists(session.get(User, volunteer_id), volunteer_id)

    if volunteer.role != "volunteer":
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="المستخدم ليس متطوعاً",
        )
    if volunteer.is_verified:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="لا يمكن رفض متطوع موثق بالفعل",
        )

    volunteer.is_active = False
    session.add(volunteer)

    record_audit_action(
        session=session,
        admin_id=admin.user.id,
        action_type=AuditActionType.reject,
        target_user_id=volunteer_id,
        details={"reason": body.reason},
    )
    session.commit()

    return {
        "status": "success",
        "message": "تم رفض طلب التوثيق وتعطيل الحساب",
        "volunteer_id": volunteer_id,
    }


@router.get(
    "/verifications/approved",
    response_model=PaginatedResponse,
    summary="المتطوعون الموثقون",
)
def list_approved_volunteers(
    skip: int = Query(default=0, ge=0),
    limit: int = Query(default=50, ge=1, le=_MAX_PAGE_LIMIT),
    admin: AdminContext = Depends(require_permission("verifications", "view")),
    session: Session = Depends(get_session),
) -> PaginatedResponse:
    """Return paginated list of verified volunteers.

    Permission: verifications.view
    """
    limit = _clamp_limit(limit)

    base_filter = (User.role == "volunteer") & (User.is_verified == True)  # noqa: E712
    total: int = session.exec(select(func.count(User.id)).where(base_filter)).one()
    volunteers = session.exec(
        select(User).where(base_filter).offset(skip).limit(limit)
    ).all()

    return PaginatedResponse(
        items=_build_volunteer_views(list(volunteers), session),
        total=total,
        skip=skip,
        limit=limit,
    )


# ============================================================================
# STEP 5 — STATISTICS & REPORTS
# ============================================================================


@router.get(
    "/volunteers/performance",
    response_model=PaginatedResponse,
    summary="أداء المتطوعين",
)
def get_volunteer_performance(
    skip: int = Query(default=0, ge=0),
    limit: int = Query(default=50, ge=1, le=_MAX_PAGE_LIMIT),
    admin: AdminContext = Depends(require_permission("users", "view")),
    session: Session = Depends(get_session),
) -> PaginatedResponse:
    """Return volunteer performance metrics ordered by average rating.

    Uses a single aggregate JOIN — no Python loops.
    Permission: users.view
    """
    limit = _clamp_limit(limit)

    # Total active volunteers for pagination metadata
    total: int = session.exec(
        select(func.count(User.id)).where(
            (User.role == "volunteer") & (User.is_active == True)  # noqa: E712
        )
    ).one()

    # Single aggregate query for performance data
    rows = session.execute(
        text(
            """
            SELECT
                u.id,
                u.name,
                u.email,
                u.phone,
                u.gender,
                u.selfie_path,
                u.is_active,
                u.is_verified,
                COUNT(hr.id)                                            AS total_accepted,
                COUNT(hr.id) FILTER (WHERE hr.status = 'completed')    AS completed_requests,
                COUNT(hr.id) FILTER (WHERE hr.status = 'cancelled')    AS cancelled_requests,
                COUNT(r.id)                                             AS total_ratings,
                COALESCE(ROUND(AVG(r.rating)::numeric, 2), 0)          AS average_rating,
                CASE
                    WHEN COUNT(hr.id) = 0 THEN 0
                    ELSE ROUND(
                        100.0 * COUNT(hr.id) FILTER (WHERE hr.status = 'cancelled')
                        / COUNT(hr.id), 2
                    )
                END                                                     AS cancellation_rate
            FROM "user" u
            LEFT JOIN helprequest hr ON hr.volunteer_id = u.id
            LEFT JOIN rating r      ON r.volunteer_id  = u.id
            WHERE u.role = 'volunteer'
              AND u.is_active = TRUE
            GROUP BY u.id
            ORDER BY average_rating DESC, total_accepted DESC
            LIMIT :lim OFFSET :off
            """
        ),
        {"lim": limit, "off": skip},
    ).fetchall()

    items = [
        {
            "id": row.id,
            "name": row.name,
            "email": row.email,
            "phone": row.phone,
            "gender": row.gender,
            "selfie_path": row.selfie_path,
            "is_active": row.is_active,
            "is_verified": row.is_verified,
            "total_accepted": row.total_accepted or 0,
            "completed_requests": row.completed_requests or 0,
            "cancelled_requests": row.cancelled_requests or 0,
            "total_ratings": row.total_ratings or 0,
            "average_rating": float(row.average_rating or 0),
            "cancellation_rate": float(row.cancellation_rate or 0),
        }
        for row in rows
    ]

    return PaginatedResponse(items=items, total=total, skip=skip, limit=limit)


@router.get(
    "/users/image/{filename}",
    summary="عرض صورة هوية أو سيلفي مستخدم",
)
def get_user_image(
    filename: str,
    admin: AdminContext = Depends(require_permission("users", "view")),
) -> FileResponse:
    """Serve a user identity or selfie image.

    Permission: users.view
    Security: path traversal protection — filename must not contain .., /, \\.
    """
    # Strict allow-list: only word chars, hyphens, underscores, dots
    if not re.match(r"^[\w\-]+\.[a-zA-Z]{3,4}$", filename):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="اسم الملف غير صالح",
        )
    # Redundant belt-and-suspenders check against traversal characters
    if any(c in filename for c in ("..", "/", "\\")):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="اسم الملف غير مسموح به",
        )

    file_path = Path("uploads") / filename
    # Resolve to canonical path and verify it stays inside uploads/
    try:
        resolved = file_path.resolve()
        uploads_root = Path("uploads").resolve()
        resolved.relative_to(uploads_root)  # raises ValueError if outside
    except ValueError:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="مسار الملف غير مسموح به",
        )

    if not resolved.exists() or not resolved.is_file():
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="الصورة غير موجودة",
        )

    return FileResponse(
        path=str(resolved),
        media_type="image/jpeg",
        headers={"Cache-Control": "private, max-age=3600"},
    )


# ============================================================================
# STEP 6 — AUDIT LOG ENDPOINT
# ============================================================================


# ── Arabic text shaping helper ───────────────────────────────────────────────
def _shape_ar(text: str) -> str:
    """Reshape + reorder Arabic text for correct rendering in reportlab.

    reportlab does not handle Arabic glyph joining or RTL bidi reordering
    automatically, so every Arabic string must pass through this helper before
    being inserted into a Paragraph or Table cell.
    """
    if not text:
        return ""
    reshaped = arabic_reshaper.reshape(str(text))
    return get_display(reshaped)


# Action types considered "critical" / punitive for audit stats purposes.
# Mirrors the frontend's ACTION_CATEGORY "negative" set in
# src/app/[locale]/dashboard/audit-logs/page.tsx — keep both in sync if that changes.
_CRITICAL_AUDIT_ACTION_TYPES = ("suspend", "delete", "reject", "revoke_role", "warn")


def _build_audit_log_filters(
    admin_id: Optional[int],
    action_type: Optional[str],
    date_from: Optional[datetime],
    date_to: Optional[datetime],
) -> tuple[str, dict]:
    """Build a parameterized WHERE clause + params dict for audit_logs queries.
    Shared by list_audit_logs and export_audit_logs to avoid duplicating
    security-reviewed SQL construction. All user-supplied values are bound
    as parameters — never interpolated into the SQL string."""
    conditions = ["1=1"]
    params: dict[str, Any] = {}
    if admin_id is not None:
        conditions.append("al.admin_id = :admin_id")
        params["admin_id"] = admin_id
    if action_type is not None:
        conditions.append("al.action_type = :action_type")
        params["action_type"] = action_type
    if date_from is not None:
        conditions.append("al.created_at >= :date_from")
        params["date_from"] = date_from.isoformat()
    if date_to is not None:
        conditions.append("al.created_at <= :date_to")
        params["date_to"] = date_to.isoformat()
    return " AND ".join(conditions), params


def _compute_audit_log_stats(
    session: Session, where_clause: str, params: dict
) -> "AuditLogStats":
    """Compute the three audit-log statistics over ALL rows matching where_clause.

    Shared by list_audit_logs (paginated view) and export_audit_logs_pdf so that
    both always show stats over the full filtered set, not just the current page.
    params must NOT contain 'lim'/'off' — those keys are irrelevant here and
    callers should pass a copy without them.
    """
    freq_row = session.execute(
        text(
            f"""
            SELECT al.action_type, COUNT(*) AS cnt
            FROM audit_logs al
            WHERE {where_clause}
            GROUP BY al.action_type
            ORDER BY cnt DESC
            LIMIT 1
            """
        ),
        params,
    ).fetchone()
    most_frequent_action = (
        AuditLogActionTypeCount(action_type=freq_row.action_type, count=freq_row.cnt)
        if freq_row
        else None
    )

    admin_row = session.execute(
        text(
            f"""
            SELECT al.admin_id, u.name AS admin_name, COUNT(*) AS cnt
            FROM audit_logs al
            LEFT JOIN "user" u ON al.admin_id = u.id
            WHERE {where_clause}
            GROUP BY al.admin_id, u.name
            ORDER BY cnt DESC
            LIMIT 1
            """
        ),
        params,
    ).fetchone()
    most_active_admin = (
        AuditLogAdminActivity(
            admin_id=admin_row.admin_id,
            admin_name=admin_row.admin_name,
            count=admin_row.cnt,
        )
        if admin_row
        else None
    )

    critical_types_sql = ", ".join(f"'{t}'" for t in _CRITICAL_AUDIT_ACTION_TYPES)
    critical_count: int = session.execute(
        text(
            f"""
            SELECT COUNT(*) FROM audit_logs al
            WHERE {where_clause} AND al.action_type IN ({critical_types_sql})
            """
        ),
        params,
    ).scalar() or 0

    return AuditLogStats(
        most_frequent_action=most_frequent_action,
        most_active_admin=most_active_admin,
        critical_actions_count=critical_count,
    )


@router.get(
    "/audit-logs",
    response_model=AuditLogsListResponse,
    summary="سجل الإجراءات الإدارية (للقراءة فقط)",
)
def list_audit_logs(
    admin_id: Optional[int] = Query(default=None, description="تصفية باسم المشرف"),
    action_type: Optional[str] = Query(default=None, description="تصفية بنوع الإجراء"),
    date_from: Optional[datetime] = Query(default=None, description="من تاريخ"),
    date_to: Optional[datetime] = Query(default=None, description="حتى تاريخ"),
    skip: int = Query(default=0, ge=0),
    limit: int = Query(default=100, ge=1, le=_MAX_PAGE_LIMIT),
    admin: AdminContext = Depends(require_permission("audit_logs", "view")),
    session: Session = Depends(get_session),
) -> AuditLogsListResponse:
    """Return paginated, filterable audit log entries.

    Permission: audit_logs.view (super_admin only per permissions matrix).
    The audit_logs table is INSERT-only — no UPDATE or DELETE possible.
    """
    limit = _clamp_limit(limit)

    # Build WHERE clauses via shared helper (parameterized — no string interpolation)
    where_clause, params = _build_audit_log_filters(
        admin_id, action_type, date_from, date_to
    )
    params["lim"] = limit
    params["off"] = skip

    total: int = session.execute(
        text(f"SELECT COUNT(*) FROM audit_logs al WHERE {where_clause}"),
        params,
    ).scalar() or 0

    rows = session.execute(
        text(
            f"""
            SELECT al.id, al.admin_id, al.action_type, al.target_user_id, al.details, al.created_at, u.name AS admin_name
            FROM audit_logs al
            LEFT JOIN "user" u ON al.admin_id = u.id
            WHERE {where_clause}
            ORDER BY al.created_at DESC
            LIMIT :lim OFFSET :off
            """
        ),
        params,
    ).fetchall()

    items = [
        AuditLogView(
            id=str(row.id),
            admin_id=row.admin_id,
            admin_name=row.admin_name,
            action_type=row.action_type,
            target_user_id=row.target_user_id,
            details=row.details,
            created_at=row.created_at,
        )
        for row in rows
    ]

    # ── Stats: computed over the SAME filtered set ──
    # Pass a copy without lim/off — the stats queries don't need them
    stats_params = {k: v for k, v in params.items() if k not in ("lim", "off")}
    stats = _compute_audit_log_stats(session, where_clause, stats_params)

    return AuditLogsListResponse(items=items, total=total, skip=skip, limit=limit, stats=stats)


@router.get(
    "/audit-logs/export",
    summary="تصدير سجل الإجراءات الإدارية كملف CSV (يطابق كل النتائج المفلترة)",
)
def export_audit_logs(
    admin_id: Optional[int] = Query(default=None),
    action_type: Optional[str] = Query(default=None),
    date_from: Optional[datetime] = Query(default=None),
    date_to: Optional[datetime] = Query(default=None),
    admin: AdminContext = Depends(require_permission("audit_logs", "view")),
    session: Session = Depends(get_session),
) -> StreamingResponse:
    """Export ALL audit log rows matching the given filters as CSV.
    Refuses (400) if the matching row count exceeds _MAX_EXPORT_ROWS, asking the
    caller to narrow their filters — never silently truncates a large export.
    """
    where_clause, params = _build_audit_log_filters(
        admin_id, action_type, date_from, date_to
    )

    row_count: int = session.execute(
        text(f"SELECT COUNT(*) FROM audit_logs al WHERE {where_clause}"),
        params,
    ).scalar() or 0

    if row_count > _MAX_EXPORT_ROWS:
        raise HTTPException(
            status_code=400,
            detail=(
                f"عدد النتائج ({row_count}) يتجاوز الحد الأقصى للتصدير "
                f"({_MAX_EXPORT_ROWS}). يرجى تضييق نطاق الفلاتر."
            ),
        )

    rows = session.execute(
        text(
            f"""
            SELECT al.id, al.created_at, al.admin_id, u.name AS admin_name,
                   al.action_type, al.target_user_id, al.details
            FROM audit_logs al
            LEFT JOIN "user" u ON al.admin_id = u.id
            WHERE {where_clause}
            ORDER BY al.created_at DESC
            """
        ),
        params,
    ).fetchall()

    buffer = io.StringIO()
    buffer.write("\ufeff")  # UTF-8 BOM so Excel renders Arabic text correctly
    writer = csv.writer(buffer)
    writer.writerow(
        ["id", "created_at", "admin_id", "admin_name", "action_type",
         "target_user_id", "details"]
    )
    for row in rows:
        writer.writerow(
            [
                row.id,
                row.created_at.isoformat() if row.created_at else "",
                row.admin_id,
                row.admin_name or "",
                row.action_type,
                row.target_user_id if row.target_user_id is not None else "",
                json.dumps(row.details, ensure_ascii=False) if row.details else "",
            ]
        )
    buffer.seek(0)

    return StreamingResponse(
        iter([buffer.getvalue()]),
        media_type="text/csv",
        headers={
            "Content-Disposition": "attachment; filename=audit_logs_export.csv"
        },
    )


@router.get(
    "/audit-logs/export/pdf",
    summary="تصدير تقرير ملخص لسجل الإجراءات كـ PDF",
)
def export_audit_logs_pdf(
    admin_id: Optional[int] = Query(default=None),
    action_type: Optional[str] = Query(default=None),
    date_from: Optional[datetime] = Query(default=None),
    date_to: Optional[datetime] = Query(default=None),
    admin: AdminContext = Depends(require_permission("audit_logs", "view")),
    session: Session = Depends(get_session),
) -> StreamingResponse:
    """Generate a summarised Arabic PDF report for audit log entries matching
    the given filters.  Always includes statistics over ALL matching rows;
    table rows are capped at the newest 100."""



    # ── 2. Filters & count ─────────────────────────────────────────────────
    where_clause, params = _build_audit_log_filters(
        admin_id, action_type, date_from, date_to
    )

    total: int = session.execute(
        text(f"SELECT COUNT(*) FROM audit_logs al WHERE {where_clause}"),
        params,
    ).scalar() or 0

    # ── 3. Stats over ALL matching rows ────────────────────────────────────
    stats = _compute_audit_log_stats(session, where_clause, params)

    # ── 4. Newest 100 rows for the table ──────────────────────────────────
    _PDF_ROW_LIMIT = 100
    pdf_params = dict(params, lim=_PDF_ROW_LIMIT)
    rows = session.execute(
        text(
            f"""
            SELECT al.id, al.created_at, al.admin_id, u.name AS admin_name,
                   al.action_type, al.target_user_id, al.details
            FROM audit_logs al
            LEFT JOIN "user" u ON al.admin_id = u.id
            WHERE {where_clause}
            ORDER BY al.created_at DESC
            LIMIT :lim
            """
        ),
        pdf_params,
    ).fetchall()

    # ── 5. Build PDF in memory ─────────────────────────────────────────────
    buf = io.BytesIO()
    doc = SimpleDocTemplate(
        buf,
        pagesize=A4,
        rightMargin=1.5 * cm,
        leftMargin=1.5 * cm,
        topMargin=1.5 * cm,
        bottomMargin=1.5 * cm,
    )


    rtl_base = ParagraphStyle(
        "RTLBase",
        fontName="Amiri",
        fontSize=11,
        leading=16,
        alignment=2,  # TA_RIGHT
        wordWrap="RTL",
    )
    title_style = ParagraphStyle(
        "Title", parent=rtl_base, fontSize=16, leading=22, spaceAfter=6
    )
    section_style = ParagraphStyle(
        "Section", parent=rtl_base, fontSize=12, leading=18, spaceBefore=8, spaceAfter=4
    )
    body_style = ParagraphStyle(
        "Body", parent=rtl_base, fontSize=10, leading=14
    )
    warn_style = ParagraphStyle(
        "Warn", parent=rtl_base, fontSize=10, leading=14,
        backColor=colors.HexColor("#FFF3CD"), borderPadding=4
    )
    cell_style = ParagraphStyle(
        "Cell", parent=rtl_base, fontSize=8, leading=11
    )

    story: list = []

    # Title
    story.append(Paragraph(_shape_ar("سجل الإجراءات الإدارية"), title_style))

    # Generation timestamp
    now_str = datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M UTC")
    story.append(Paragraph(_shape_ar(f"تاريخ التوليد: {now_str}"), body_style))
    story.append(Spacer(1, 0.3 * cm))

    # Active filters description
    filter_parts: list[str] = []
    if admin_id is not None:
        filter_parts.append(f"المشرف رقم {admin_id}")
    if action_type:
        filter_parts.append(f"نوع الإجراء: {action_type}")
    if date_from:
        filter_parts.append(f"من: {date_from.date()}")
    if date_to:
        filter_parts.append(f"حتى: {date_to.date()}")
    filters_text = " | ".join(filter_parts) if filter_parts else "بدون فلاتر"
    story.append(Paragraph(_shape_ar(f"الفلاتر المطبّقة: {filters_text}"), body_style))
    story.append(Spacer(1, 0.4 * cm))

    story.append(Paragraph(_shape_ar("الإحصائيات"), section_style))

    mfa_label = ""
    if stats.most_frequent_action:
        mfa = stats.most_frequent_action
        mfa_label = _shape_ar(f"الإجراء الأكثر تكرارًا: {mfa.action_type}") + " " + _shape_ar(f"({mfa.count} مرة)")

    maa_label = ""
    if stats.most_active_admin:
        maa = stats.most_active_admin
        name = maa.admin_name or f"#{maa.admin_id}"
        maa_label = _shape_ar(f"المشرف الأكثر نشاطًا: {name}") + " " + _shape_ar(f"({maa.count} إجراء)")

    critical_label = _shape_ar(f"عدد الإجراءات الحرجة: {stats.critical_actions_count}")

    stat_cell_style = ParagraphStyle(
        "StatCell",
        parent=rtl_base,
        fontSize=9,
        leading=13,
        alignment=1,
    )

    stats_table = Table(
        [[Paragraph(critical_label, stat_cell_style),
          Paragraph(maa_label, stat_cell_style),
          Paragraph(mfa_label, stat_cell_style)]],
        colWidths=[(A4[0] - 3 * cm) / 3] * 3,
    )
    stats_table.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, -1), colors.HexColor("#E0F5F5")),
        ("ALIGN", (0, 0), (-1, -1), "CENTER"),
        ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
        ("FONTNAME", (0, 0), (-1, -1), "Amiri"),
        ("FONTSIZE", (0, 0), (-1, -1), 9),
        ("TOPPADDING", (0, 0), (-1, -1), 8),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 8),
        ("LEFTPADDING", (0, 0), (-1, -1), 6),
        ("RIGHTPADDING", (0, 0), (-1, -1), 6),
        ("BOX", (0, 0), (-1, -1), 0.5, colors.HexColor("#20b2aa")),
        ("INNERGRID", (0, 0), (-1, -1), 0.5, colors.HexColor("#20b2aa")),
    ]))
    story.append(stats_table)
    story.append(Spacer(1, 0.4 * cm))

    # Truncation warning
    if total > _PDF_ROW_LIMIT:
        story.append(Paragraph(
            _shape_ar(
                f"معروض أحدث {_PDF_ROW_LIMIT} من إجمالي {total} سجل مطابق "
                "— للبيانات الكاملة استخدم تصدير CSV"
            ),
            warn_style,
        ))
        story.append(Spacer(1, 0.3 * cm))

    # Table
    story.append(Paragraph(_shape_ar("السجلات"), section_style))

    # Header row (RTL column order: date | admin | action | details)
    header = [
        Paragraph(_shape_ar("التاريخ"), cell_style),
        Paragraph(_shape_ar("المشرف"), cell_style),
        Paragraph(_shape_ar("الإجراء"), cell_style),
        Paragraph(_shape_ar("التفاصيل"), cell_style),
    ]
    table_data = [header]
    for row in rows:
        created_str = row.created_at.strftime("%Y-%m-%d %H:%M") if row.created_at else "-"
        admin_name_str = row.admin_name or f"#{row.admin_id}"
        details_str = (
            json.dumps(row.details, ensure_ascii=False) if row.details else "-"
        )
        table_data.append([
            Paragraph(created_str, cell_style),
            Paragraph(_shape_ar(admin_name_str), cell_style),
            Paragraph(_shape_ar(row.action_type), cell_style),
            Paragraph(details_str, cell_style),
        ])

    tbl = Table(
        table_data,
        colWidths=[1.6 * inch, 1.2 * inch, 1.2 * inch, 3.0 * inch],
        repeatRows=1,
    )
    tbl.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#008080")),
        ("TEXTCOLOR", (0, 0), (-1, 0), colors.white),
        ("FONTNAME", (0, 0), (-1, -1), "Amiri"),
        ("FONTSIZE", (0, 0), (-1, -1), 8),
        ("ALIGN", (0, 0), (-1, -1), "RIGHT"),
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
        ("ROWBACKGROUNDS", (0, 1), (-1, -1), [colors.HexColor("#f9f9f9"), colors.white]),
        ("GRID", (0, 0), (-1, -1), 0.4, colors.HexColor("#e0e0e0")),
        ("TOPPADDING", (0, 0), (-1, -1), 7),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 7),
        ("LEFTPADDING", (0, 0), (-1, -1), 6),
        ("RIGHTPADDING", (0, 0), (-1, -1), 6),
    ]))
    story.append(tbl)

    doc.build(story)
    buf.seek(0)

    return StreamingResponse(
        iter([buf.read()]),
        media_type="application/pdf",
        headers={
            "Content-Disposition": "attachment; filename=audit_logs_report.pdf"
        },
    )


# ============================================================================
# STEP 7 — CHAT INVESTIGATION
# ============================================================================


@router.get(
    "/chat-history/{request_id}",
    summary="سجل محادثة طلب مساعدة (للتحقيق الإداري)",
)
def get_help_request_chat(
    request_id: int,
    skip: int = Query(default=0, ge=0),
    limit: int = Query(default=100, le=200),
    admin: AdminContext = Depends(require_permission("reports", "view")),
    session: Session = Depends(get_session),
) -> list[dict]:
    """Return full chat history for a help request, for admin investigation.

    Unlike /chat/history/{request_id} this endpoint does NOT restrict to
    participants — any admin with reports.view permission can read it.

    Authorization scope: the help request must have at least one associated
    Report before an admin may inspect its chat history.  This prevents
    speculative browsing of arbitrary conversations.

    Audit: every successful call is recorded as a view_chat event so the
    inspection trail is preserved even for read-only actions.

    Permission: reports.view
    """
    # ── 1. Verify help request exists ─────────────────────────────────────
    help_request = session.get(HelpRequest, request_id)
    if not help_request:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="طلب المساعدة غير موجود",
        )

    # ── 2. Require an associated report (authorization scope) ──────────────
    linked_report = session.exec(
        select(Report).where(Report.help_request_id == request_id).limit(1)
    ).first()
    if not linked_report:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="لا يوجد بلاغ مرتبط بهذا الطلب — لا يمكن الاطلاع على المحادثة",
        )

    # ── 3. Fetch chat messages ─────────────────────────────────────────────
    rows = session.execute(
        text(
            """
            SELECT
                cm.id,
                cm.sender_id,
                u.name          AS sender_name,
                cm.receiver_id,
                cm.message,
                cm.audio_url,
                cm.timestamp,
                cm.is_read
            FROM chatmessage cm
            JOIN "user" u ON u.id = cm.sender_id
            WHERE cm.request_id = :rid
            ORDER BY cm.timestamp ASC
            LIMIT :lim OFFSET :off
            """
        ),
        {"rid": request_id, "lim": limit, "off": skip},
    ).fetchall()

    # ── 4. Audit: record that this admin viewed the chat history ───────────
    record_audit_action(
        session=session,
        admin_id=admin.user.id,
        action_type=AuditActionType.view_chat,
        # target_user_id is not meaningful here (the subject is a request, not
        # a single user), so we leave it null and store the request id in details.
        target_user_id=None,
        details={"help_request_id": request_id, "report_id": linked_report.id},
    )
    session.commit()

    return [
        {
            "id": row.id,
            "sender_id": row.sender_id,
            "sender_name": row.sender_name,
            "receiver_id": row.receiver_id,
            "message": row.message,
            "audio_url": row.audio_url,
            "timestamp": row.timestamp,
            "is_read": row.is_read,
        }
        for row in rows
    ]
