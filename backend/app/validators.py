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
