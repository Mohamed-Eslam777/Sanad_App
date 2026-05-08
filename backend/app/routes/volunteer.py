from fastapi import APIRouter, Depends, HTTPException
from sqlmodel import Session, select, func
from app.database import get_session, engine
from app.models.user import User
from app.models.help_request import HelpRequest

router = APIRouter()

@router.get("/volunteer/stats/{volunteer_id}")
async def get_volunteer_stats(volunteer_id: int, session: Session = Depends(get_session)):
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
            HelpRequest.status == "completed"
        )
    ).one()
    
    total_incoming = session.exec(
        select(func.count(HelpRequest.id)).where(HelpRequest.volunteer_id == volunteer_id)
    ).one()
    
    return {
        "completed_count": completed_count,
        "total_incoming": total_incoming
    }
