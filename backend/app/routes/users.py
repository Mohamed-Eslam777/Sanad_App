from fastapi import APIRouter, Depends, HTTPException, Request
from sqlmodel import Session, select
import asyncio
import os
import uuid
from datetime import datetime
from app.database import get_session, engine
from app.models.user import User
from app.models.help_request import HelpRequest
from app.models.chat_message import ChatMessage
from app.models.rating import Rating
from app.models.password_reset import PasswordReset
from app.security import hash_password, get_current_user
from app.validators import validate_phone_or_raise
from app.utils.file_validation import validate_upload_file
from app.services.notification import manager

router = APIRouter()

@router.get("/users/me/{user_id}")
async def get_user_profile(
    user_id: int,
    current_user: dict = Depends(get_current_user),
):
    if int(current_user["sub"]) != user_id:
        raise HTTPException(
            status_code=403,
            detail="Not authorized to access or modify this profile",
        )

    with Session(engine) as session:
        user = session.get(User, user_id)
        if not user:
            raise HTTPException(status_code=404, detail="المستخدم غير موجود")
        
        return {
            "id": user.id,
            "name": user.name,
            "email": user.email,
            "phone": user.phone,
            "role": user.role,
            "age": user.age,
            "gender": user.gender,
            "disability_type": user.disability_type,
            "selfie_path": user.selfie_path,
            "id_card_path": user.id_card_path,
            "is_active": user.is_active
        }


@router.put("/users/me/{user_id}")
async def update_user_profile(
    user_id: int,
    request: Request,
    current_user: dict = Depends(get_current_user),
):
    if int(current_user["sub"]) != user_id:
        raise HTTPException(
            status_code=403,
            detail="Not authorized to access or modify this profile",
        )
    content_type = request.headers.get("content-type", "")
    phone = None
    password = None
    selfie = None

    if "application/json" in content_type:
        body = await request.json()
        phone = body.get("phone")
        password = body.get("password")
    elif "multipart/form-data" in content_type:
        form = await request.form()
        phone = form.get("phone")
        password = form.get("password")
        selfie = form.get("selfie")
        if isinstance(selfie, str):
            selfie = None

    with Session(engine) as session:
        user = session.get(User, user_id)
        if not user:
            raise HTTPException(status_code=404, detail="المستخدم غير موجود")
        
        if phone:
            validate_phone_or_raise(phone)
            user.phone = phone
        
        if password:
            if len(password) < 6:
                raise HTTPException(status_code=400, detail="كلمة المرور يجب أن تكون 6 أحرف على الأقل")
            user.password = hash_password(password)
        
        if selfie and getattr(selfie, "filename", None):
            # Validate type, size, and magic bytes before any disk writes
            await validate_upload_file(
                selfie,
                allowed_types=["image/jpeg", "image/png"],
                max_size=5 * 1024 * 1024,
            )

            # Capture old path BEFORE any writes so we can clean it up afterward
            old_selfie_path = user.selfie_path

            await asyncio.to_thread(os.makedirs, "uploads", exist_ok=True)
            timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
            unique_id = str(uuid.uuid4())[:8]
            selfie_ext = os.path.splitext(selfie.filename)[1] if selfie.filename else ".jpg"
            selfie_filename = f"selfie_{timestamp}_{unique_id}{selfie_ext}"
            selfie_path = f"uploads/{selfie_filename}"

            # Write new file off the event loop (non-blocking)
            data = await selfie.read()
            try:
                await asyncio.to_thread(open(selfie_path, "wb").write, data)
            except Exception as e:
                raise HTTPException(status_code=500, detail=f"فشل حفظ الصورة: {str(e)}")

            user.selfie_path = selfie_path

            # Bug #14 fix: delete the old file only after the new one is safely on disk
            if old_selfie_path:
                try:
                    await asyncio.to_thread(os.remove, old_selfie_path)
                except OSError:
                    # File already missing or unreadable — not a fatal error
                    pass
        
        session.add(user)
        session.commit()
        session.refresh(user)
        
        return {
            "status": "success",
            "message": "تم تحديث الملف الشخصي بنجاح",
            "user": {"id": user.id, "name": user.name, "phone": user.phone, "selfie_path": user.selfie_path}
        }


@router.post("/users/me/fcm-token")
async def update_fcm_token(
    request: Request,
    current_user: dict = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    """Save or refresh the client's FCM device token for push notifications."""
    body = await request.json()
    fcm_token = body.get("fcm_token")
    if not fcm_token:
        raise HTTPException(status_code=400, detail="fcm_token is required")

    user_id = int(current_user["sub"])
    user = session.get(User, user_id)
    if not user:
        raise HTTPException(status_code=404, detail="المستخدم غير موجود")

    user.fcm_token = fcm_token
    session.add(user)
    session.commit()
    return {"message": "FCM token updated"}


@router.get("/users/{user_id}/public_profile")
async def get_user_public_profile_v2(user_id: int, session: Session = Depends(get_session)):
    user = session.get(User, user_id)
    if not user:
        raise HTTPException(status_code=404, detail="المستخدم غير موجود")
    
    if user.role == "volunteer":
        ratings = session.exec(select(Rating).where(Rating.volunteer_id == user_id)).all()
    else:
        ratings = [] 
        
    # Collect unique rater IDs in one pass, then fetch all in a single IN query
    rater_ids = list({r.individual_id for r in ratings})
    raters = session.exec(select(User).where(User.id.in_(rater_ids))).all()
    rater_map = {u.id: u for u in raters}

    ratings_list = []
    total_score = 0
    for r in ratings:
        rater = rater_map.get(r.individual_id)
        ratings_list.append({
            "id": r.id,
            "reviewer_name": rater.name if rater else "مستخدم مجهول",
            "rating": r.rating,
            "comment": r.comment,
            "created_at": r.created_at
        })
        total_score += r.rating
    
    avg_rating = 0.0
    if len(ratings) > 0:
        avg_rating = round(total_score / len(ratings), 1)
        
    return {
        "id": user.id,
        "name": user.name,
        "phone": user.phone,
        "role": user.role,
        "selfie_path": user.selfie_path,
        "average_rating": avg_rating,
        "total_reviews": len(ratings),
        "reviews": ratings_list
    }


@router.get("/users/{user_id}/profile")
async def get_volunteer_public_profile(user_id: int, session: Session = Depends(get_session)):
    user = session.get(User, user_id)
    if not user:
        raise HTTPException(status_code=404, detail="المستخدم غير موجود")
    if user.role != "volunteer":
        raise HTTPException(status_code=400, detail="هذا البريد يخص فرد وليس متطوع")
    
    ratings = session.exec(select(Rating).where(Rating.volunteer_id == user_id)).all()
    # Collect unique individual IDs in one pass, then fetch all in a single IN query
    individual_ids = list({r.individual_id for r in ratings})
    individuals = session.exec(select(User).where(User.id.in_(individual_ids))).all()
    individual_map = {u.id: u for u in individuals}

    ratings_list = []
    total_score = 0
    for r in ratings:
        individual = individual_map.get(r.individual_id)
        ratings_list.append({
            "id": r.id,
            "rating": r.rating,
            "comment": r.comment,
            "individual_name": individual.name if individual else "مستخدم مجهول",
            "created_at": r.created_at
        })
        total_score += r.rating
    
    avg_rating = 0.0
    if len(ratings) > 0:
        avg_rating = round(total_score / len(ratings), 2)
        
    return {
        "id": user.id,
        "name": user.name,
        "phone": user.phone,
        "selfie_path": user.selfie_path,
        "average_rating": avg_rating,
        "total_ratings": len(ratings),
        "ratings": ratings_list
    }


@router.delete("/users/{user_id}")
async def delete_user(
    user_id: int,
    current_user: dict = Depends(get_current_user),
):
    """Self-delete: a user may only delete their own account.

    Admin-initiated deletion (with RBAC, soft-delete, and audit trail) must
    use DELETE /admin/users/{user_id} instead.  This endpoint no longer has
    any admin-role bypass — passing an admin JWT for a different user_id
    returns 403, identical to any other non-owner caller.
    """
    caller_id = int(current_user["sub"])

    if caller_id != user_id:
        raise HTTPException(status_code=403, detail="Cannot delete another user's account")

    with Session(engine) as session:
        user = session.get(User, user_id)
        if not user:
            raise HTTPException(status_code=404, detail="المستخدم غير موجود")

        # Bug #19 — revert any accepted requests this volunteer owns before deletion
        if user.role == "volunteer":
            accepted_requests = session.exec(
                select(HelpRequest).where(
                    HelpRequest.volunteer_id == user_id,
                    HelpRequest.status == "accepted"
                )
            ).all()

            for req in accepted_requests:
                req.status = "pending"
                req.volunteer_id = None
                req.updated_at = datetime.now().isoformat()
                session.add(req)

                # Notify the individual that their request was returned to pending
                notification = {
                    "type": "request_returned_to_pending",
                    "request_id": req.id,
                    "title": "طلبك عاد للانتظار",
                    "body": "تم إلغاء المتطوع المعين لطلبك، وقد أُعيد طلبك إلى قائمة الانتظار.",
                    "timestamp": datetime.now().isoformat(),
                }
                asyncio.create_task(
                    manager.send_personal_message(notification, req.individual_id)
                )

            # Commit the status reversions before the user row is deleted so
            # the DB cascade on volunteer_id (SET NULL) doesn't race with us.
            session.commit()

        # PostgreSQL CASCADE rules now handle deleting ChatMessage, Rating,
        # HelpRequest (for needy users), and PasswordReset automatically.
        session.delete(user)
        session.commit()
        return {"status": "success", "message": "تم حذف الحساب وجميع البيانات المتعلقة بنجاح"}
