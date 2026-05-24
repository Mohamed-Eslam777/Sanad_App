from sqlmodel import SQLModel, Field
from datetime import datetime

class HelpRequest(SQLModel, table=True):
    id: int | None = Field(default=None, primary_key=True)
    individual_id: int = Field(foreign_key="user.id")
    volunteer_id: int | None = Field(default=None, index=True)
    request_type: str
    description: str
    location: str
    latitude: float | None = None   # GPS coordinates
    longitude: float | None = None  # GPS coordinates
    status: str = Field(default="pending", index=True)  # pending, accepted, confirmed, completed
    created_at: str = Field(default_factory=lambda: datetime.now().isoformat())
    updated_at: str = Field(default_factory=lambda: datetime.now().isoformat())
