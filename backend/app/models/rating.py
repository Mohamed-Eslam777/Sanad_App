from sqlmodel import SQLModel, Field
from sqlalchemy import Column, Integer, ForeignKey, CheckConstraint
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
    rating: int = Field(
        sa_column=Column(
            Integer,
            CheckConstraint("rating >= 1 AND rating <= 5", name="ck_rating_value_range"),
            nullable=False,
        )
    )  # 1-5 stars
    comment: str | None = None
    created_at: str = Field(default_factory=lambda: datetime.now().isoformat())
