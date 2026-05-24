from sqlmodel import SQLModel, Field
from sqlalchemy import Index
from datetime import datetime

class ChatMessage(SQLModel, table=True):
    id: int | None = Field(default=None, primary_key=True)
    request_id: int = Field(foreign_key="helprequest.id", index=True)
    sender_id: int = Field(foreign_key="user.id")
    receiver_id: int = Field(foreign_key="user.id")
    message: str = Field(default="")          # empty string when message is audio-only
    audio_url: str | None = Field(default=None)  # full URL to the audio file, None for text messages
    timestamp: str = Field(default_factory=lambda: datetime.now().isoformat())
    is_read: bool = Field(default=False)

    __table_args__ = (
        # Composite index: speeds up per-request chat history ordered by time.
        Index("ix_chat_message_request_id_timestamp", "request_id", "timestamp"),
    )
