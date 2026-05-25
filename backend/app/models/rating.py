from sqlmodel import SQLModel, Field
from sqlalchemy import Column, Integer, ForeignKey
from datetime import datetime

class Rating(SQLModel, table=True):
    id: int | None = Field(default=None, primary_key=True)
    request_id: int = Field(
        sa_column=Column(Integer, ForeignKey("helprequest.id", ondelete="CASCADE"), unique=True, nullable=False)
    )
    volunteer_id: int = Field(
        sa_column=Column(Integer, ForeignKey("user.id", ondelete="CASCADE"), index=True, nullable=False)
    )
    individual_id: int = Field(
        sa_column=Column(Integer, ForeignKey("user.id", ondelete="CASCADE"), nullable=False)
    )
    rating: int  # 1-5 stars
    comment: str | None = None
    created_at: str = Field(default_factory=lambda: datetime.now().isoformat())
