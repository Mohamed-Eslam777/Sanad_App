from typing import Optional

from sqlmodel import SQLModel, Field
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.postgresql import UUID as PG_UUID

from app.models.admin_role import UserRole


class User(SQLModel, table=True):
    id: int | None = Field(default=None, primary_key=True)
    name: str
    email: str = Field(index=True, unique=True)
    password: str  # Hashed password — NEVER expose in API responses
    role: UserRole  # 'individual', 'volunteer', or 'admin'
    admin_role_id: Optional[str] = Field(
        default=None,
        sa_column=Column(
            PG_UUID(as_uuid=False),
            ForeignKey("admin_roles.id", ondelete="SET NULL", name="fk_user_admin_role_id"),
            nullable=True,
            index=True,
        ),
    )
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
