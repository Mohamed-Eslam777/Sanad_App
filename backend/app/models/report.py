from typing import Optional
from datetime import datetime
from enum import Enum
from sqlmodel import SQLModel, Field
from sqlalchemy import Column, Integer, ForeignKey


class ReportStatus(str, Enum):
    pending = "pending"
    resolved = "resolved"
    dismissed = "dismissed"


class Report(SQLModel, table=True):
    id: Optional[int] = Field(default=None, primary_key=True)
    reporter_id: int = Field(
        sa_column=Column(Integer, ForeignKey("user.id", ondelete="CASCADE"), index=True, nullable=False)
    )
    reported_user_id: int = Field(
        sa_column=Column(Integer, ForeignKey("user.id", ondelete="CASCADE"), index=True, nullable=False)
    )
    reason: str
    created_at: str = Field(default_factory=lambda: datetime.utcnow().isoformat())
    status: ReportStatus = Field(default=ReportStatus.pending)
    resolved_at: Optional[str] = Field(default=None)
    admin_notes: Optional[str] = Field(default=None)
    help_request_id: Optional[int] = Field(default=None, sa_column=Column(Integer, ForeignKey("helprequest.id", ondelete="SET NULL"), index=True, nullable=True))
