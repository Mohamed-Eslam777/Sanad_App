from typing import Optional
from datetime import datetime
from sqlmodel import SQLModel, Field

class Report(SQLModel, table=True):
    id: Optional[int] = Field(default=None, primary_key=True)
    reporter_id: int = Field(index=True)
    reported_user_id: int = Field(index=True)
    reason: str
    created_at: str = Field(default_factory=lambda: datetime.utcnow().isoformat())
