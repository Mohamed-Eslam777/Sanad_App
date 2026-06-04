from fastapi import APIRouter, Form, HTTPException, UploadFile, File, Request, Depends
from sqlmodel import Session, select, delete
from sqlalchemy import desc
import asyncio
import logging
import os
import uuid
import secrets
from datetime import datetime, timedelta
from app.database import get_session, engine
from app.models.user import User
from app.models.password_reset import PasswordReset
from app.models.refresh_token import RefreshToken
from app.security import hash_password, verify_password, create_access_token, hash_token, create_refresh_token, get_current_user
from app.validators import validate_phone_or_raise, validate_password_strength
from app.limiter import limiter
from app.services.sms_service import send_otp_sms

router = APIRouter()

MAX_UPLOAD_SIZE = 5 * 1024 * 1024  # 5MB
ALLOWED_IMAGE_TYPES = ["image/jpeg", "image/png", "image/webp"]
ALLOWED_IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp"}

EXTENSION_TO_MIME = {".jpg": "image/jpeg", ".jpeg": "image/jpeg", ".png": "image/png", ".webp": "image/webp"}

async def validate_and_save_image(file: UploadFile, prefix: str) -> str:
    # Infer content type from extension when the client sends a generic type
    content_type = file.content_type
    ext = os.path.splitext(file.filename or "")[1].lower()
    if content_type in (None, "application/octet-stream"):
        content_type = EXTENSION_TO_MIME.get(ext)

    if content_type not in ALLOWED_IMAGE_TYPES:
        raise HTTPException(status_code=415, detail=f"نوع الملف غير مدعوم لـ {prefix}. يجب أن يكون صورة.")

    if not ext:
        ext = ".jpg"
    if ext not in ALLOWED_IMAGE_EXTENSIONS:
        raise HTTPException(status_code=415, detail=f"امتداد الملف غير مسموح به لـ {prefix}.")

    unique_id = str(uuid.uuid4())
    timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    filename = f"{prefix}_{timestamp}_{unique_id}{ext}"
    filepath = os.path.join("uploads", filename)

    # Read the entire upload into memory (already async) before the blocking write
    chunks: list[bytes] = []
    size = 0
    while chunk := await file.read(1024 * 1024):
        size += len(chunk)
        if size > MAX_UPLOAD_SIZE:
            raise HTTPException(status_code=413, detail=f"حجم ملف {prefix} يتجاوز 5 ميجابايت")
        chunks.append(chunk)
    data = b"".join(chunks)

    # Write to disk off the event loop so we don't block async workers
    def _write_file() -> None:
        with open(filepath, "wb") as f:
            f.write(data)

    try:
        await asyncio.to_thread(_write_file)
    except Exception as e:
        # Best-effort cleanup of a partially-created file
        try:
            await asyncio.to_thread(os.remove, filepath)
        except FileNotFoundError:
            pass
        raise HTTPException(status_code=500, detail=f"فشل حفظ الملفات: {str(e)}")

    # Normalise to forward slashes so the path is a valid URL segment on all platforms
    return filepath.replace("\\", "/")

@router.post("/register/")
@limiter.limit("3/minute")
async def register(
    request: Request,
    name: str = Form(...), email: str = Form(...), password: str = Form(...),
    role: str = Form(...), phone: str = Form(...), age: str = Form(...),
    gender: str = Form(...), disability_type: str = Form(""),
    id_card: UploadFile = File(...), selfie: UploadFile = File(...)
):
    validate_phone_or_raise(phone)
    validate_password_strength(password)
    
    with Session(engine) as session:
        existing_user = session.exec(select(User).where(User.email == email)).first()
        if existing_user:
            raise HTTPException(status_code=400, detail="البريد الإلكتروني مسجل بالفعل")
    
    await asyncio.to_thread(os.makedirs, "uploads", exist_ok=True)

    # Track every file written so we can clean up on a DB failure
    saved_files: list[str] = []

    id_path = await validate_and_save_image(id_card, "id_card")
    saved_files.append(id_path)

    try:
        selfie_p = await validate_and_save_image(selfie, "selfie")
        saved_files.append(selfie_p)
    except Exception as e:
        # selfie write failed — clean up the id_card file that was already saved
        for path in saved_files:
            try:
                await asyncio.to_thread(os.remove, path)
            except FileNotFoundError:
                pass
        raise e

    hashed_password = hash_password(password)

    new_user = User(
        name=name,
        email=email,
        password=hashed_password,
        role=role,
        phone=phone,
        age=age,
        gender=gender,
        disability_type=disability_type,
        id_card_path=id_path,
        selfie_path=selfie_p
    )

    with Session(engine) as session:
        try:
            session.add(new_user)
            session.commit()
            session.refresh(new_user)
            return {"status": "success", "user_id": new_user.id}
        except Exception as e:
            # Atomically undo: remove uploaded files, roll back the transaction
            for path in saved_files:
                try:
                    await asyncio.to_thread(os.remove, path)
                except FileNotFoundError:
                    pass
            session.rollback()
            raise HTTPException(
                status_code=400,
                detail="Registration failed, email or phone might already exist."
            )


@router.post("/login/")
@limiter.limit("5/minute")
async def login(request: Request, email: str = Form(...), password: str = Form(...)):
    with Session(engine) as session:
        user = session.exec(select(User).where(User.email == email)).first()
        
        if not user or not verify_password(password, user.password):
            raise HTTPException(status_code=400, detail="الإيميل أو كلمة المرور غير صحيحة")
        
        if not user.is_active:
            return {
                "status": "banned",
                "message": "تم حظر حسابك من استخدام سند بسبب السلوك السيء والتقييمات المنخفضة"
            }
        
        access_token = create_access_token(data={"sub": str(user.id), "role": user.role})

        # Issue refresh token
        raw_refresh = create_refresh_token()
        token_hash = hash_token(raw_refresh)
        refresh_expires = datetime.utcnow() + timedelta(days=int(os.getenv("REFRESH_TOKEN_EXPIRE_DAYS", "7")))
        db_refresh = RefreshToken(user_id=user.id, token_hash=token_hash, expires_at=refresh_expires)
        session.add(db_refresh)
        session.commit()

        return {
            "status": "success", 
            "user_id": user.id,
            "name": user.name, 
            "role": user.role,
            "phone": user.phone,
            "selfie_path": user.selfie_path,
            "is_active": user.is_active,
            "access_token": access_token,
            "refresh_token": raw_refresh,
            "token_type": "bearer"
        }



@router.post("/auth/logout")
def logout(body: dict, current_user: dict = Depends(get_current_user), session: Session = Depends(get_session)):
    """Revoke the provided refresh token, logging the user out server-side."""
    raw_token = body.get("refresh_token")
    if raw_token:
        token_hash = hash_token(raw_token)
        db_token = session.exec(
            select(RefreshToken).where(
                RefreshToken.token_hash == token_hash,
                RefreshToken.user_id == int(current_user["sub"])
            )
        ).first()
        if db_token:
            db_token.is_revoked = True
            session.add(db_token)
            session.commit()
    return {"message": "تم تسجيل الخروج بنجاح"}


@router.post("/auth/refresh")
def refresh_access_token(body: dict, session: Session = Depends(get_session)):
    """Exchange a valid refresh token for a new access token + rotated refresh token."""
    raw_token = body.get("refresh_token")
    if not raw_token:
        raise HTTPException(status_code=422, detail="refresh_token مطلوب")

    token_hash = hash_token(raw_token)
    now = datetime.utcnow()

    db_token = session.exec(
        select(RefreshToken).where(
            RefreshToken.token_hash == token_hash,
            RefreshToken.is_revoked == False,
            RefreshToken.expires_at > now
        )
    ).first()

    if not db_token:
        raise HTTPException(status_code=401, detail="رمز التحديث غير صالح أو منتهي الصلاحية")

    user = session.get(User, db_token.user_id)
    if not user or not user.is_active:
        raise HTTPException(status_code=401, detail="الحساب غير نشط")

    # Rotate: revoke old token, issue new one
    db_token.is_revoked = True
    session.add(db_token)

    new_raw = create_refresh_token()
    new_hash = hash_token(new_raw)
    new_expires = datetime.utcnow() + timedelta(days=int(os.getenv("REFRESH_TOKEN_EXPIRE_DAYS", "7")))
    new_db_token = RefreshToken(user_id=user.id, token_hash=new_hash, expires_at=new_expires)
    session.add(new_db_token)
    session.commit()

    access_token = create_access_token(data={"sub": str(user.id), "role": user.role})
    return {
        "access_token": access_token,
        "refresh_token": new_raw,
        "token_type": "bearer"
    }


@router.post("/auth/forgot-password")
@limiter.limit("3/minute")
async def forgot_password(request: Request, phone_number: str = Form(...)):
    validate_phone_or_raise(phone_number)

    with Session(engine) as session:
        user = session.exec(select(User).where(User.phone == phone_number)).first()
        if not user:
            raise HTTPException(status_code=404, detail="رقم الهاتف غير مسجل")

        # Delete expired OTPs for this phone before creating new one
        expired_stmt = delete(PasswordReset).where(
            PasswordReset.phone_number == phone_number,
            PasswordReset.expires_at < datetime.utcnow()
        )
        session.exec(expired_stmt)

        otp_code = f"{secrets.randbelow(900000) + 100000}"
        expires_at = datetime.now() + timedelta(minutes=5)

        reset_entry = PasswordReset(phone_number=phone_number, otp_code=otp_code, expires_at=expires_at)
        session.add(reset_entry)
        session.commit()

    # Session is committed and closed — safe to dispatch the SMS.
    sms_sent = send_otp_sms(phone_number, otp_code)
    if not sms_sent:
        raise HTTPException(
            status_code=503,
            detail="Failed to send OTP. Please try again."
        )

    return {"status": "success", "message": "تم إرسال رمز التحقق"}

@router.post("/auth/verify-otp")
@limiter.limit("5/minute")
async def verify_otp(request: Request, phone_number: str = Form(...), otp_code: str = Form(...)):
    with Session(engine) as session:
        reset_entry = session.exec(
            select(PasswordReset)
            .where(PasswordReset.phone_number == phone_number)
            .where(PasswordReset.otp_code == otp_code)
            .order_by(desc(PasswordReset.id))
        ).first()
        
        if not reset_entry:
            raise HTTPException(status_code=400, detail="رمز التحقق غير صحيح")
            
        if datetime.now() > reset_entry.expires_at:
            raise HTTPException(status_code=400, detail="انتهت صلاحية رمز التحقق")
            
        return {"status": "success", "message": "تم التحقق بنجاح"}

@router.post("/auth/reset-password")
@limiter.limit("3/minute")
async def reset_password(
    request: Request,
    phone_number: str = Form(...),
    otp_code: str = Form(...),
    new_password: str = Form(...)
):
    validate_password_strength(new_password)
    with Session(engine) as session:
        reset_entry = session.exec(
            select(PasswordReset)
            .where(PasswordReset.phone_number == phone_number)
            .where(PasswordReset.otp_code == otp_code)
            .order_by(desc(PasswordReset.id))
        ).first()
        
        if not reset_entry:
            raise HTTPException(status_code=400, detail="رمز التحقق غير صحيح")
            
        if datetime.now() > reset_entry.expires_at:
            raise HTTPException(status_code=400, detail="انتهت صلاحية رمز التحقق")
            
        user = session.exec(select(User).where(User.phone == phone_number)).first()
        if not user:
            raise HTTPException(status_code=404, detail="المستخدم غير موجود")
            
        user.password = hash_password(new_password)
        session.add(user)
        session.commit()
        
        # Delete all OTPs for this phone after successful verification
        cleanup_stmt = delete(PasswordReset).where(
            PasswordReset.phone_number == phone_number
        )
        session.exec(cleanup_stmt)
        session.commit()
        
        return {"status": "success", "message": "تم تغيير كلمة المرور بنجاح"}
