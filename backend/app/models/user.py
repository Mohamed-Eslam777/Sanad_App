from sqlmodel import SQLModel, Field

class User(SQLModel, table=True):
    id: int | None = Field(default=None, primary_key=True)
    name: str
    email: str = Field(index=True, unique=True)
    password: str  # Hashed password — NEVER expose in API responses
    role: str  # 'volunteer' or 'needy'
    phone: str
    age: str
    gender: str
    disability_type: str | None = None
    id_card_path: str | None = None
    selfie_path: str | None = None
    is_active: bool = Field(default=True)  # For banning system
    is_verified: bool = Field(default=False)  # Admin must verify before volunteer can accept requests
    fcm_token: str | None = Field(default=None)

class UserPublic(SQLModel):
    """Safe user representation — password_hash is intentionally excluded."""
    id: int
    name: str
    email: str
    role: str
    phone: str
    age: str
    gender: str
    disability_type: str | None = None
    id_card_path: str | None = None
    selfie_path: str | None = None
    is_active: bool
