from sqlmodel import SQLModel, Field
from sqlalchemy import Column, Integer, String, Boolean, ForeignKey, Index
from datetime import datetime

class ChatMessage(SQLModel, table=True):
    id: int | None = Field(default=None, primary_key=True)
    request_id: int = Field(
        sa_column=Column(Integer, ForeignKey("helprequest.id", ondelete="CASCADE"), index=True, nullable=False)
    )
    sender_id: int = Field(
        sa_column=Column(Integer, ForeignKey("user.id", ondelete="CASCADE"), nullable=False)
    )
    receiver_id: int = Field(
        sa_column=Column(Integer, ForeignKey("user.id", ondelete="CASCADE"), nullable=False)
    )
    message: str = Field(default="")          # empty string when message is audio-only
    audio_url: str | None = Field(default=None)  # full URL to the audio file, None for text messages
    timestamp: str = Field(default_factory=lambda: datetime.now().isoformat())
    is_read: bool = Field(default=False)

    __table_args__ = (
        # Composite index: speeds up per-request chat history ordered by time.
        Index("ix_chat_message_request_id_timestamp", "request_id", "timestamp"),
    )
