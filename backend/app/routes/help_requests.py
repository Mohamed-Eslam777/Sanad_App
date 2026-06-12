from fastapi import APIRouter, Form, HTTPException, Depends, Query
from sqlmodel import Session, select
from sqlalchemy import case, desc
from sqlalchemy.orm import aliased
from datetime import datetime
import asyncio
from app.database import engine
from app.models.user import User
from app.models.help_request import HelpRequest, HelpRequestStatus
from app.middleware import _BAN_MESSAGE
from app.services.notification import notify_volunteers_new_request, notify_individual_volunteer_offered, manager
from app.security import get_current_user

router = APIRouter()

@router.post("/help-requests/")
async def create_help_request(
    request_type: str = Form(...),
    description: str = Form(...),
    location: str = Form(...),
    latitude: float | None = Form(None),
    longitude: float | None = Form(None),
    current_user: dict = Depends(get_current_user)
):
    individual_id = int(current_user["sub"])
    with Session(engine) as session:
        user = session.get(User, individual_id)
        if not user:
            raise HTTPException(status_code=404, detail="المستخدم غير موجود")
        if not user.is_active:
            raise HTTPException(status_code=403, detail=_BAN_MESSAGE)
        if user.role != "needy":
            raise HTTPException(status_code=403, detail="فقط الأفراد يمكنهم إنشاء طلبات مساعدة")

        new_request = HelpRequest(
            individual_id=individual_id,
            request_type=request_type,
            description=description,
            location=location,
            latitude=latitude,
            longitude=longitude,
            status=HelpRequestStatus.PENDING
        )

        session.add(new_request)
        session.commit()
        session.refresh(new_request)

        request_data = {
            "id": new_request.id,
            "request_type": request_type,
            "description": description,
            "location": location,
            "latitude": latitude,
            "longitude": longitude,
            "individual_name": user.name,
            "individual_phone": user.phone,
            "disability_type": user.disability_type
        }
        saved_request_id = new_request.id

    # Session is now fully committed and closed — safe to fire the notification.
    asyncio.create_task(notify_volunteers_new_request(saved_request_id, request_data))
    return {"status": "success", "request_id": saved_request_id}


@router.get("/help-requests/active")
async def get_active_requests(
    current_user: dict = Depends(get_current_user),
    skip: int = Query(default=0, ge=0),
    limit: int = Query(default=50, le=100),
):
    IndividualUser = aliased(User)
    with Session(engine) as session:
        # Single JOIN query — eliminates N+1 session.get(User, individual_id) calls.
        rows = session.exec(
            select(HelpRequest, IndividualUser)
            .join(IndividualUser, HelpRequest.individual_id == IndividualUser.id)
            .where(HelpRequest.status == HelpRequestStatus.PENDING)
            .offset(skip)
            .limit(limit)
        ).all()

        return [
            {
                "id": req.id,
                "request_type": req.request_type,
                "description": req.description,
                "location": req.location,
                "latitude": req.latitude,
                "longitude": req.longitude,
                "created_at": req.created_at,
                "individual": {
                    "id": individual.id,
                    "name": individual.name,
                    "phone": individual.phone,
                    "selfie_path": individual.selfie_path,
                    "disability_type": individual.disability_type,
                },
            }
            for req, individual in rows
        ]


@router.get("/help-requests/my-requests")
async def get_my_requests(current_user: dict = Depends(get_current_user)):
    user_id = int(current_user["sub"])
    VolunteerUser = aliased(User)
    with Session(engine) as session:
        # LEFT OUTER JOIN so requests without a volunteer still appear.
        # Eliminates the per-row session.get(User, volunteer_id) N+1 calls.
        rows = session.exec(
            select(HelpRequest, VolunteerUser)
            .outerjoin(VolunteerUser, HelpRequest.volunteer_id == VolunteerUser.id)
            .where(HelpRequest.individual_id == user_id)
            .order_by(
                case(
                    (HelpRequest.status == HelpRequestStatus.PENDING, 0),
                    (HelpRequest.status == HelpRequestStatus.ACCEPTED, 1),
                    else_=2,
                ),
                desc(HelpRequest.created_at),
            )
        ).all()

        result = []
        for req, volunteer in rows:
            result.append({
                "id": req.id,
                "request_type": req.request_type,
                "description": req.description,
                "location": req.location,
                "status": req.status,
                "created_at": req.created_at,
                "volunteer": {
                    "id": volunteer.id,
                    "name": volunteer.name,
                    "phone": volunteer.phone,
                    "selfie_path": volunteer.selfie_path,
                } if volunteer else None,
            })
        return result


@router.get("/help-requests/my-accepted")
async def get_my_accepted_requests(current_user: dict = Depends(get_current_user)):
    volunteer_id = int(current_user["sub"])
    IndividualUser = aliased(User)
    with Session(engine) as session:
        # Single JOIN query — eliminates N+1 session.get(User, individual_id) calls.
        rows = session.exec(
            select(HelpRequest, IndividualUser)
            .join(IndividualUser, HelpRequest.individual_id == IndividualUser.id)
            .where(
                HelpRequest.volunteer_id == volunteer_id,
                HelpRequest.status.in_([HelpRequestStatus.ACCEPTED, HelpRequestStatus.CONFIRMED]),
            )
        ).all()

        result = []
        for req, individual in rows:
            result.append({
                "id": req.id,
                "request_type": req.request_type,
                "description": req.description,
                "location": req.location,
                "status": req.status,
                "created_at": req.created_at,
                "individual": {
                    "id": individual.id,
                    "name": individual.name,
                    "phone": individual.phone,
                    "selfie_path": individual.selfie_path,
                    "disability_type": individual.disability_type,
                },
            })
        return result

@router.patch("/help-requests/{request_id}/cancel")
async def cancel_help_request(
    request_id: int,
    current_user: dict = Depends(get_current_user)
):
    individual_id = int(current_user["sub"])
    with Session(engine) as session:
        request = session.get(HelpRequest, request_id)
        if not request:
            raise HTTPException(status_code=404, detail="الطلب غير موجود")
            
        if request.individual_id != individual_id:
            raise HTTPException(status_code=403, detail="غير مصرح لك بإلغاء هذا الطلب")
            
        if request.status not in [HelpRequestStatus.PENDING, HelpRequestStatus.ACCEPTED]:
            raise HTTPException(
                status_code=400,
                detail=f"Invalid state transition. Request is currently {request.status}",
            )
            
        cancel_type = "Silent Cancel"
        notified_volunteer_id = None  # track for post-commit WS notification
        if request.status == HelpRequestStatus.ACCEPTED:
            cancel_type = "Active Cancel"
            notified_volunteer_id = request.volunteer_id  # capture BEFORE nulling
            request.volunteer_id = None

        cancelled_request_id = request.id
        request.status = HelpRequestStatus.CANCELLED
        request.updated_at = datetime.now().isoformat()

        session.add(request)
        session.commit()

    # Session is fully committed and closed — safe to dispatch the notification.
    if notified_volunteer_id is not None:
        asyncio.create_task(manager.send_personal_message(
            {"type": "request_cancelled", "request_id": cancelled_request_id},
            notified_volunteer_id,
        ))

    return {"status": "success", "message": "تم إلغاء الطلب بنجاح", "cancel_type": cancel_type}


@router.post("/help-requests/{request_id}/accept")
async def volunteer_accept_request(
    request_id: int,
    current_user: dict = Depends(get_current_user)
):
    volunteer_id = int(current_user["sub"])
    with Session(engine) as session:
        volunteer = session.get(User, volunteer_id)
        if not volunteer:
            raise HTTPException(status_code=404, detail="المتطوع غير موجود")
        if not volunteer.is_active:
            raise HTTPException(status_code=403, detail=_BAN_MESSAGE)
        if not volunteer.is_verified:
            raise HTTPException(
                status_code=403,
                detail="حسابك قيد المراجعة. لا يمكنك قبول طلبات حتى يتم توثيق حسابك من الإدارة."
            )
        if volunteer.role != "volunteer":
            raise HTTPException(status_code=403, detail="فقط المتطوعين يمكنهم قبول الطلبات")
        
        request = session.get(HelpRequest, request_id)
        if not request:
            raise HTTPException(status_code=404, detail="الطلب غير موجود")
        if request.status != HelpRequestStatus.PENDING:
            raise HTTPException(
                status_code=400,
                detail=f"Invalid state transition. Request is currently {request.status}",
            )

        # Bug #15: prevent a volunteer from accepting their own request.
        if request.individual_id == volunteer_id:
            raise HTTPException(
                status_code=400,
                detail="You cannot accept your own help request",
            )
        
        request.volunteer_id = volunteer_id
        request.status = HelpRequestStatus.ACCEPTED
        request.updated_at = datetime.now().isoformat()
        
        session.add(request)
        session.commit()

        # Capture IDs and names before the session closes.
        individual_id = request.individual_id
        notif_request_data = {"id": request_id}
        notif_volunteer_data = {"id": volunteer_id, "name": volunteer.name}

    # Session fully committed and closed — safe to dispatch the notification.
    asyncio.create_task(
        notify_individual_volunteer_offered(
            individual_id,
            notif_request_data,
            notif_volunteer_data,
        )
    )
    return {"status": "success", "message": "تم قبول الطلب بنجاح"}


@router.post("/help-requests/{request_id}/individual-response")
async def individual_respond_to_volunteer(
    request_id: int,
    action: str = Form(...),  # "accept" or "reject"
    current_user: dict = Depends(get_current_user)
):
    with Session(engine) as session:
        request = session.get(HelpRequest, request_id)
        if not request:
            raise HTTPException(status_code=404, detail="الطلب غير موجود")
        if request.individual_id != int(current_user["sub"]):
            raise HTTPException(status_code=403, detail="غير مصرح")

        # State machine guard: individual can only respond when a volunteer has
        # offered (status == "accepted"). Prevents double-responses and bypasses.
        if request.status != HelpRequestStatus.ACCEPTED:
            raise HTTPException(
                status_code=400,
                detail=f"Invalid state transition. Request is currently {request.status}",
            )

        # Capture before any mutation so we always have the assigned volunteer.
        notified_volunteer_id = request.volunteer_id

        if action == "accept":
            request.status = HelpRequestStatus.CONFIRMED
        elif action == "reject":
            request.volunteer_id = None
            request.status = HelpRequestStatus.PENDING
        else:
            raise HTTPException(status_code=400, detail="إجراء غير صحيح")

        request.updated_at = datetime.now().isoformat()
        session.add(request)
        session.commit()

    # Session is fully committed and closed — safe to dispatch notifications.
    if action == "accept":
        async def _notify_accept():
            await manager.send_personal_message(
                {
                    "type": "offer_accepted",
                    "request_id": request_id,
                    "message": "وافق الشخص المحتاج على عرضك",
                },
                notified_volunteer_id,
            )
            # FCM push — reaches volunteer even when app is backgrounded.
            try:
                from app.services.fcm_service import send_push_notification
                with Session(engine) as session:
                    volunteer = session.get(User, notified_volunteer_id)
                    if volunteer and volunteer.fcm_token:
                        await send_push_notification(
                            fcm_token=volunteer.fcm_token,
                            title="تم قبول عرضك",
                            body="وافق الشخص المحتاج على مساعدتك",
                            data={
                                "type": "offer_accepted",
                                "request_id": str(request_id),
                            },
                        )
            except Exception as e:
                import logging
                logging.getLogger(__name__).error(f"FCM fallback failed (offer_accepted): {e}")

        asyncio.create_task(_notify_accept())

    elif action == "reject" and notified_volunteer_id is not None:
        asyncio.create_task(
            manager.send_personal_message(
                {
                    "type": "offer_rejected",
                    "request_id": request_id,
                    "message": "رفض الشخص المحتاج عرضك",
                },
                notified_volunteer_id,
            )
        )

    return {"status": "success", "message": "تم تحديث الطلب"}


@router.post("/help-requests/{request_id}/complete")
async def complete_request(
    request_id: int,
    current_user: dict = Depends(get_current_user)
):
    with Session(engine) as session:
        request = session.get(HelpRequest, request_id)
        if not request:
            raise HTTPException(status_code=404, detail="الطلب غير موجود")
        if request.individual_id != int(current_user["sub"]) and request.volunteer_id != int(current_user["sub"]):
            raise HTTPException(status_code=403, detail="غير مصرح")

        # State machine guard: a request can only be completed from "confirmed".
        # Prevents jumping from pending/accepted/cancelled directly to completed.
        if request.status != HelpRequestStatus.CONFIRMED:
            raise HTTPException(
                status_code=400,
                detail=f"Invalid state transition. Request is currently {request.status}",
            )

        # Capture volunteer_id before the session closes.
        notified_volunteer_id = request.volunteer_id

        request.status = HelpRequestStatus.COMPLETED
        request.updated_at = datetime.now().isoformat()

        session.add(request)
        session.commit()

    # Session is fully committed and closed — safe to dispatch notifications.
    if notified_volunteer_id is not None:
        async def _notify_complete():
            await manager.send_personal_message(
                {
                    "type": "request_completed",
                    "request_id": request_id,
                    "message": "تم إكمال الطلب بنجاح",
                },
                notified_volunteer_id,
            )
            # FCM push — reaches volunteer even when app is backgrounded.
            try:
                from app.services.fcm_service import send_push_notification
                with Session(engine) as session:
                    volunteer = session.get(User, notified_volunteer_id)
                    if volunteer and volunteer.fcm_token:
                        await send_push_notification(
                            fcm_token=volunteer.fcm_token,
                            title="تم إكمال الطلب",
                            body="تم إكمال طلب المساعدة بنجاح",
                            data={
                                "type": "request_completed",
                                "request_id": str(request_id),
                            },
                        )
            except Exception as e:
                import logging
                logging.getLogger(__name__).error(f"FCM fallback failed (request_completed): {e}")

        asyncio.create_task(_notify_complete())

    return {"status": "success", "message": "تم إكمال الطلب"}
