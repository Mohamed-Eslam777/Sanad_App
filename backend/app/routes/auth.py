from fastapi import APIRouter, Form, HTTPException, UploadFile, File
from sqlmodel import Session, select
from sqlalchemy import desc
import os
import uuid
import random
from datetime import datetime, timedelta
from app.database import get_session, engine
from app.models.user import User
from app.models.password_reset import PasswordReset
from app.security import hash_password, verify_password
from app.validators import validate_phone_or_raise

router = APIRouter()

@router.post("/register/")
async def register(
    name: str = Form(...), email: str = Form(...), password: str = Form(...),
    role: str = Form(...), phone: str = Form(...), age: str = Form(...),
    gender: str = Form(...), disability_type: str = Form(""),
    id_card: UploadFile = File(...), selfie: UploadFile = File(...)
):
    validate_phone_or_raise(phone)
    
    with Session(engine) as session:
        existing_user = session.exec(select(User).where(User.email == email)).first()
        if existing_user:
            raise HTTPException(status_code=400, detail="البريد الإلكتروني مسجل بالفعل")
    
    os.makedirs("uploads", exist_ok=True)
    
    timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    unique_id = str(uuid.uuid4())[:8]
    
    id_card_ext = os.path.splitext(id_card.filename)[1] if id_card.filename else ".jpg"
    selfie_ext = os.path.splitext(selfie.filename)[1] if selfie.filename else ".jpg"
    
    id_card_filename = f"id_card_{timestamp}_{unique_id}{id_card_ext}"
    selfie_filename = f"selfie_{timestamp}_{unique_id}{selfie_ext}"
    
    id_path = f"uploads/{id_card_filename}"
    selfie_p = f"uploads/{selfie_filename}"
    
    try:
        with open(id_path, "wb") as f:
            f.write(await id_card.read())
        with open(selfie_p, "wb") as f:
            f.write(await selfie.read())
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"فشل حفظ الملفات: {str(e)}")
    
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
        session.add(new_user)
        session.commit()
        session.refresh(new_user)
        return {"status": "success", "user_id": new_user.id}


@router.post("/login/")
async def login(email: str = Form(...), password: str = Form(...)):
    with Session(engine) as session:
        user = session.exec(select(User).where(User.email == email)).first()
        
        if not user or not verify_password(password, user.password):
            raise HTTPException(status_code=400, detail="الإيميل أو كلمة المرور غير صحيحة")
        
        if not user.is_active:
            return {
                "status": "banned",
                "message": "تم حظر حسابك من استخدام سند بسبب السلوك السيء والتقييمات المنخفضة"
            }
        
        return {
            "status": "success", 
            "user_id": user.id,
            "name": user.name, 
            "role": user.role,
            "phone": user.phone,
            "selfie_path": user.selfie_path,
            "is_active": user.is_active
        }

@router.post("/auth/forgot-password")
async def forgot_password(phone_number: str = Form(...)):
    validate_phone_or_raise(phone_number)
    
    with Session(engine) as session:
        user = session.exec(select(User).where(User.phone == phone_number)).first()
        if not user:
            raise HTTPException(status_code=404, detail="رقم الهاتف غير مسجل")
        
        otp_code = str(random.randint(100000, 999999))
        expires_at = datetime.now() + timedelta(minutes=5)
        
        reset_entry = PasswordReset(phone_number=phone_number, otp_code=otp_code, expires_at=expires_at)
        session.add(reset_entry)
        session.commit()
        
        print(f"\n{'='*30}")
        print(f"SMS SENT TO: {phone_number}")
        print(f"YOUR SANAD OTP IS: {otp_code}")
        print(f"{'='*30}\n")
        
        return {"status": "success", "message": "تم إرسال رمز التحقق"}

@router.post("/auth/verify-otp")
async def verify_otp(phone_number: str = Form(...), otp_code: str = Form(...)):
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
async def reset_password(
    phone_number: str = Form(...), 
    otp_code: str = Form(...), 
    new_password: str = Form(...)
):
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
        session.delete(reset_entry)
        session.commit()
        
        return {"status": "success", "message": "تم تغيير كلمة المرور بنجاح"}
