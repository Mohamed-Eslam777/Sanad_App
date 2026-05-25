import re
from fastapi import HTTPException

def validate_phone(phone: str) -> bool:
    """Validate Egyptian phone number (11 digits starting with 01)"""
    pattern = r'^01[0-2,5]{1}[0-9]{8}$'
    return bool(re.match(pattern, phone))

def validate_phone_or_raise(phone: str):
    """Validate phone and raise exception if invalid"""
    if not validate_phone(phone):
        raise HTTPException(
            status_code=400, 
            detail="رقم الهاتف يجب أن يكون 11 رقماً ويبدأ بـ 01"
        )

def validate_password_strength(password: str) -> None:
    """
    Raises HTTPException if password does not meet complexity requirements.
    - At least 8 characters
    - At least one uppercase letter (A-Z)
    - At least one lowercase letter (a-z)
    - At least one digit (0-9)
    - At least one special character (!@#$%^&*(),.?":{}|<>)
    """
    if len(password) < 8:
        raise HTTPException(status_code=400, detail="كلمة المرور يجب أن تتكون من 8 أحرف على الأقل")
    if not re.search(r'[A-Z]', password):
        raise HTTPException(status_code=400, detail="كلمة المرور يجب أن تحتوي على حرف كبير واحد على الأقل")
    if not re.search(r'[a-z]', password):
        raise HTTPException(status_code=400, detail="كلمة المرور يجب أن تحتوي على حرف صغير واحد على الأقل")
    if not re.search(r'[0-9]', password):
        raise HTTPException(status_code=400, detail="كلمة المرور يجب أن تحتوي على رقم واحد على الأقل")
    if not re.search(r'[!@#$%^&*(),.?":{}|<>]', password):
        raise HTTPException(status_code=400, detail="كلمة المرور يجب أن تحتوي على رمز خاص واحد على الأقل")
