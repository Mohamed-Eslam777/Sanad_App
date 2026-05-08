from fastapi import APIRouter, Form, HTTPException, UploadFile, File, Request
from sqlmodel import Session, select
import os
import uuid
from datetime import datetime
from typing import Optional
from app.database import engine
from app.models.user import User
from app.models.help_request import HelpRequest
from app.models.chat_message import ChatMessage

router = APIRouter()

@router.post("/chat/send")
async def send_message(
    request_id: int = Form(...),
    sender_id: int = Form(...),
    receiver_id: int = Form(...),
    message: Optional[str] = Form(None),
    audio_url: Optional[str] = Form(None)
):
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

        return {"status": "success", "message_id": new_message.id}


@router.post("/chat/upload-audio")
async def upload_audio(
    file: UploadFile = File(...),
    sender_id: int = Form(...),
    request: Request = None,
):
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

    try:
        contents = await file.read()
        with open(save_path, "wb") as f:
            f.write(contents)
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"فشل حفظ الملف الصوتي: {str(e)}")

    base_url = str(request.base_url).rstrip("/") if request else os.getenv("API_BASE_URL", "http://127.0.0.1:8000")
    audio_url = f"{base_url}/uploads/audio/{filename}"

    return {"status": "success", "audio_url": audio_url}


@router.get("/chat/history/{request_id}")
async def get_chat_history(request_id: int, user_id: int):
    try:
        with Session(engine) as session:
            request = session.get(HelpRequest, request_id)
            if not request:
                raise HTTPException(status_code=404, detail="الطلب غير موجود")

            if user_id not in [request.individual_id, request.volunteer_id]:
                raise HTTPException(status_code=403, detail="غير مصرح لك بعرض هذه المحادثة")

            messages = session.exec(
                select(ChatMessage)
                .where(ChatMessage.request_id == request_id)
                .order_by(ChatMessage.timestamp)
            ).all()

            result = []
            for msg in messages:
                sender = session.get(User, msg.sender_id)
                result.append({
                    "id": msg.id,
                    "sender_id": msg.sender_id,
                    "sender_name": sender.name if sender else "Unknown",
                    "receiver_id": msg.receiver_id,
                    "message": msg.message,
                    "audio_url": getattr(msg, "audio_url", None),
                    "timestamp": msg.timestamp,
                    "is_read": msg.is_read,
                })

            return result

    except HTTPException:
        raise
    except Exception as e:
        print(f"[get_chat_history] DB error: {e}")
        return []


@router.post("/chat/mark-read/{message_id}")
async def mark_message_read(message_id: int):
    with Session(engine) as session:
        message = session.get(ChatMessage, message_id)
        if not message:
            raise HTTPException(status_code=404, detail="الرسالة غير موجودة")
        
        message.is_read = True
        session.add(message)
        session.commit()
        return {"status": "success"}
