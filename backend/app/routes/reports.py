from fastapi import APIRouter, Depends, HTTPException
from sqlmodel import Session
from app.database import get_session
from app.models.user import User
from app.models.report import Report
from app.security import get_current_user

router = APIRouter(prefix="/reports", tags=["Reports"])

@router.post("/", status_code=201)
async def submit_report(
    reported_user_id: int,
    reason: str,
    current_user: dict = Depends(get_current_user),
    session: Session = Depends(get_session)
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
        reason=reason
    )
    session.add(new_report)
    session.commit()
    
    return {"message": "تم إرسال البلاغ بنجاح، ستقوم الإدارة بمراجعته"}
