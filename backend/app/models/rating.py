from sqlmodel import SQLModel, Field
from datetime import datetime

class Rating(SQLModel, table=True):
    id: int | None = Field(default=None, primary_key=True)
    request_id: int = Field(foreign_key="helprequest.id", unique=True)
    volunteer_id: int = Field(foreign_key="user.id", index=True)
    individual_id: int = Field(foreign_key="user.id")
    rating: int  # 1-5 stars
    comment: str | None = None
    created_at: str = Field(default_factory=lambda: datetime.now().isoformat())
