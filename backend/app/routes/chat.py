from fastapi import APIRouter, Form, HTTPException, UploadFile, File, Request, Depends, Query
from sqlmodel import Session, select
from sqlalchemy.orm import aliased
import asyncio
import os
import uuid
from datetime import datetime
from typing import Optional
from app.database import engine, get_session
from app.models.user import User
from app.models.help_request import HelpRequest
from app.models.chat_message import ChatMessage
from app.security import get_current_user

router = APIRouter()

@router.post("/chat/send")
async def send_message(
    request_id: int = Form(...),
    receiver_id: int = Form(...),
    message: Optional[str] = Form(None),
    audio_url: Optional[str] = Form(None),
    current_user: dict = Depends(get_current_user)
):
    sender_id = int(current_user["sub"])
    text = (message or "").strip()
    audio = (audio_url or "").strip() or None

    if not text and not audio:
        raise HTTPException(status_code=400, detail="يجب إرسال نص أو رسالة صوتية")

    with Session(engine) as session:
        sender = session.get(User, sender_id)
        if not sender or not sender.is_active:
            raise HTTPException(status_code=403, detail="غير مصرح لك بإرسال رسائل")

        request = session.get(HelpRequest, request_id)
        if not request:
            raise HTTPException(status_code=404, detail="الطلب غير موجود")

        if sender_id not in [request.individual_id, request.volunteer_id]:
            raise HTTPException(status_code=403, detail="غير مصرح لك بالمشاركة في هذه المحادثة")

        new_message = ChatMessage(
            request_id=request_id,
            sender_id=sender_id,
            receiver_id=receiver_id,
            message=text,
            audio_url=audio,
        )

        session.add(new_message)
        session.commit()
        session.refresh(new_message)

        # Trigger async WebSocket broadcast for new message
        message_details = {
            "id": new_message.id,
            "request_id": new_message.request_id,
            "sender_id": new_message.sender_id,
            "receiver_id": new_message.receiver_id,
            "message": new_message.message,
            "audio_url": getattr(new_message, "audio_url", None),
            "timestamp": new_message.timestamp if new_message.timestamp else None,
            "is_read": new_message.is_read
        }

        import asyncio
        from app.services.notification import manager
        asyncio.create_task(manager.send_personal_message(
            {"type": "new_chat_message", "data": message_details},
            receiver_id
        ))

        # FCM push fallback — reaches receiver even when app is backgrounded.
        async def _send_chat_fcm():
            try:
                from app.services.fcm_service import send_push_notification
                with Session(engine) as fcm_session:
                    receiver = fcm_session.get(User, receiver_id)
                    if receiver and receiver.fcm_token:
                        fcm_body = text if text else "أرسل لك رسالة صوتية"
                        await send_push_notification(
                            fcm_token=receiver.fcm_token,
                            title="رسالة جديدة",
                            body=fcm_body,
                            data={
                                "type": "new_chat_message",
                                "request_id": str(request_id),
                                "sender_id": str(sender_id),
                            },
                        )
            except Exception as e:
                import logging
                logging.getLogger(__name__).error(f"FCM fallback failed (new_chat_message): {e}")

        asyncio.create_task(_send_chat_fcm())

        return {"status": "success", "message_id": new_message.id}


@router.post("/chat/upload-audio")
async def upload_audio(
    file: UploadFile = File(...),
    request: Request = None,
    current_user: dict = Depends(get_current_user),
):
    sender_id = int(current_user["sub"])
    allowed_extensions = {".m4a", ".mp3", ".ogg", ".wav", ".aac", ".opus", ".webm"}
    ext = os.path.splitext(file.filename or "")[1].lower()
    if ext not in allowed_extensions:
        raise HTTPException(
            status_code=400,
            detail=f"نوع الملف غير مدعوم. الأنواع المسموح بها: {', '.join(allowed_extensions)}"
        )

    with Session(engine) as session:
        sender = session.get(User, sender_id)
        if not sender or not sender.is_active:
            raise HTTPException(status_code=403, detail="غير مصرح لك برفع الملفات")

    timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    unique_id = str(uuid.uuid4())[:8]
    filename = f"audio_{timestamp}_{sender_id}_{unique_id}{ext}"
    save_path = os.path.join("uploads", "audio", filename)

    os.makedirs("uploads/audio", exist_ok=True)

    MAX_AUDIO_SIZE = 5 * 1024 * 1024  # 5 MB

    try:
        chunks: list[bytes] = []
        total_size = 0
        while chunk := await file.read(1024 * 1024):  # read 1 MB at a time
            total_size += len(chunk)
            if total_size > MAX_AUDIO_SIZE:
                raise HTTPException(
                    status_code=413,
                    detail="File too large. Maximum size is 5MB.",
                )
            chunks.append(chunk)

        with open(save_path, "wb") as f:
            for chunk in chunks:
                f.write(chunk)
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"فشل حفظ الملف الصوتي: {str(e)}")

    base_url = str(request.base_url).rstrip("/") if request else os.getenv("API_BASE_URL", "http://127.0.0.1:8000")
    audio_url = f"{base_url}/uploads/audio/{filename}"

    return {"status": "success", "audio_url": audio_url}


@router.get("/chat/history/{request_id}")
async def get_chat_history(
    request_id: int,
    current_user: dict = Depends(get_current_user),
    skip: int = Query(default=0, ge=0),
    limit: int = Query(default=50, le=100),
):
    user_id = int(current_user["sub"])
    try:
        with Session(engine) as session:
            request = session.get(HelpRequest, request_id)
            if not request:
                raise HTTPException(status_code=404, detail="الطلب غير موجود")

            if user_id not in [request.individual_id, request.volunteer_id]:
                raise HTTPException(status_code=403, detail="غير مصرح لك بعرض هذه المحادثة")

            SenderUser = aliased(User)
            rows = session.exec(
                select(ChatMessage, SenderUser)
                .join(SenderUser, ChatMessage.sender_id == SenderUser.id)
                .where(ChatMessage.request_id == request_id)
                .order_by(ChatMessage.timestamp)
                .offset(skip)
                .limit(limit)
            ).all()

            return [
                {
                    "id": msg.id,
                    "sender_id": msg.sender_id,
                    "sender_name": sender.name,
                    "receiver_id": msg.receiver_id,
                    "message": msg.message,
                    "audio_url": getattr(msg, "audio_url", None),
                    "timestamp": msg.timestamp,
                    "is_read": msg.is_read,
                }
                for msg, sender in rows
            ]

    except HTTPException:
        raise
    except Exception as e:
        print(f"[get_chat_history] DB error: {e}")
        return []


@router.post("/chat/mark-read/{message_id}")
async def mark_message_read(
    message_id: int,
    current_user: dict = Depends(get_current_user),
):
    caller_id = int(current_user["sub"])

    with Session(engine) as session:
        message = session.get(ChatMessage, message_id)
        if not message:
            raise HTTPException(status_code=404, detail="الرسالة غير موجودة")

        if message.receiver_id != caller_id:
            raise HTTPException(status_code=403, detail="Only the receiver can mark messages as read")

        message.is_read = True
        session.add(message)
        session.commit()

        from app.services.notification import manager
        asyncio.create_task(manager.send_personal_message(
            {"type": "message_read", "message_id": message_id},
            message.sender_id
        ))

        return {"status": "success"}


@router.delete("/chat/messages/{message_id}")
async def delete_message(
    message_id: int,
    current_user: dict = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    message = session.get(ChatMessage, message_id)
    if not message:
        raise HTTPException(status_code=404, detail="الرسالة غير موجودة")

    # Security: only the sender may delete their own message
    if int(current_user["sub"]) != message.sender_id:
        raise HTTPException(status_code=403, detail="غير مصرح لك بحذف هذه الرسالة")

    # Capture the audio URL before the row is gone
    audio_path = message.audio_url

    session.delete(message)
    session.commit()

    # Bug #17 fix: clean up the orphaned audio file from disk
    if audio_path:
        # audio_url is stored as a full URL (e.g. http://host/uploads/audio/file.m4a)
        # Extract just the filename and reconstruct the local relative path.
        filename = os.path.basename(audio_path.rstrip("/"))
        physical_path = os.path.join("uploads", "audio", filename)
        try:
            await asyncio.to_thread(os.remove, physical_path)
        except OSError:
            # File already gone or never existed — not a fatal error
            pass

    return {"status": "success", "message": "تم حذف الرسالة بنجاح"}
