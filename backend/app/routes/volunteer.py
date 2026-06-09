from fastapi import APIRouter, Depends, HTTPException
from sqlmodel import Session, select, func
from app.database import get_session, engine
from app.models.user import User
from app.models.help_request import HelpRequest, HelpRequestStatus
from app.security import get_current_user

router = APIRouter()

@router.get("/volunteer/stats")
async def get_volunteer_stats(
    session: Session = Depends(get_session),
    current_user: dict = Depends(get_current_user)
):
    volunteer_id = int(current_user["sub"])
    volunteer = session.get(User, volunteer_id)
    if not volunteer:
        raise HTTPException(status_code=404, detail="المتطوع غير موجود")
    if volunteer.role != "volunteer":
        raise HTTPException(status_code=403, detail="هذا المستخدم ليس متطوعاً")
    if not volunteer.is_active:
        raise HTTPException(status_code=403, detail="تم حظر حسابك من استخدام سند")
    
    completed_count = session.exec(
        select(func.count(HelpRequest.id)).where(
            HelpRequest.volunteer_id == volunteer_id,
            HelpRequest.status == HelpRequestStatus.COMPLETED
        )
    ).one()
    
    total_incoming = session.exec(
        select(func.count(HelpRequest.id)).where(HelpRequest.volunteer_id == volunteer_id)
    ).one()
    
    return {
        "completed_count": completed_count,
        "total_incoming": total_incoming
    }


@router.get("/volunteer/stats/{volunteer_id}")
async def get_volunteer_stats_by_id(
    volunteer_id: int,
    session: Session = Depends(get_session),
):
    """Public-facing stats lookup by volunteer ID."""
    volunteer = session.get(User, volunteer_id)
    if not volunteer:
        raise HTTPException(status_code=404, detail="المتطوع غير موجود")
    if volunteer.role != "volunteer":
        raise HTTPException(status_code=403, detail="هذا المستخدم ليس متطوعاً")

    completed_count = session.exec(
        select(func.count(HelpRequest.id)).where(
            HelpRequest.volunteer_id == volunteer_id,
            HelpRequest.status == HelpRequestStatus.COMPLETED
        )
    ).one()

    active_count = session.exec(
        select(func.count(HelpRequest.id)).where(
            HelpRequest.volunteer_id == volunteer_id,
            HelpRequest.status == HelpRequestStatus.ACCEPTED
        )
    ).one()

    # Compute average rating if Rating model is available
    from app.models.rating import Rating
    ratings = session.exec(
        select(Rating.rating).where(Rating.volunteer_id == volunteer_id)
    ).all()
    avg_rating = round(sum(ratings) / len(ratings), 2) if ratings else 5.0

    return {
        "completed_requests": completed_count,
        "active_requests": active_count,
        "rating": avg_rating,
    }
