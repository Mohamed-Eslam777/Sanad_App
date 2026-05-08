from sqlmodel import SQLModel, Field
from datetime import datetime

class PasswordReset(SQLModel, table=True):
    id: int | None = Field(default=None, primary_key=True)
    phone_number: str = Field(index=True)
    otp_code: str
    expires_at: datetime
