from sqlmodel import SQLModel, Field
from sqlalchemy import Column, Integer, ForeignKey
from datetime import datetime
from enum import Enum

class HelpRequestStatus(str, Enum):
    PENDING = "pending"
    ACCEPTED = "accepted"
    CONFIRMED = "confirmed"
    COMPLETED = "completed"
    CANCELLED = "cancelled"

class HelpRequest(SQLModel, table=True):
    id: int | None = Field(default=None, primary_key=True)
    individual_id: int = Field(
        sa_column=Column(Integer, ForeignKey("user.id", ondelete="CASCADE"), nullable=False)
    )
    volunteer_id: int | None = Field(
        default=None,
        sa_column=Column(Integer, ForeignKey("user.id", ondelete="SET NULL"), nullable=True, index=True),
    )
    request_type: str
    description: str
    location: str
    latitude: float | None = None   # GPS coordinates
    longitude: float | None = None  # GPS coordinates
    status: HelpRequestStatus = Field(default=HelpRequestStatus.PENDING, index=True)
    created_at: str = Field(default_factory=lambda: datetime.now().isoformat())
    updated_at: str = Field(default_factory=lambda: datetime.now().isoformat())
