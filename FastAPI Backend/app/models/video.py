from datetime import datetime
from typing import Optional

from sqlalchemy import DateTime, ForeignKey, Integer, String, Text
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database import Base
from app.models.user import utcnow


class Video(Base):
    __tablename__ = "videos"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    session_id: Mapped[int] = mapped_column(ForeignKey("bowling_sessions.id", ondelete="CASCADE"), nullable=False, index=True)
    file_name: Mapped[str] = mapped_column(String(80), nullable=False)       # safe random name on disk
    original_name: Mapped[Optional[str]] = mapped_column(String(255))         # name sent by the phone (display only)
    file_path: Mapped[str] = mapped_column(String(255), nullable=False)      # path relative to the upload folder
    file_size: Mapped[int] = mapped_column(Integer, nullable=False)          # bytes
    content_type: Mapped[Optional[str]] = mapped_column(String(100))
    annotated_file_path: Mapped[Optional[str]] = mapped_column(String(255))
    analysis_json: Mapped[Optional[str]] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow, nullable=False)

    session: Mapped["BowlingSession"] = relationship(back_populates="videos")
