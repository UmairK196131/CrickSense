from datetime import datetime
from typing import Optional

from sqlalchemy import CheckConstraint, DateTime, Float, ForeignKey, Index, Integer, String, Text
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database import Base
from app.models.user import utcnow


class BowlingSession(Base):
    __tablename__ = "bowling_sessions"
    __table_args__ = (
        CheckConstraint("status IN ('active', 'completed')", name="ck_session_status"),
        Index("ix_sessions_user_start", "user_id", "start_time"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    session_name: Mapped[str] = mapped_column(String(100), nullable=False)
    bowling_style: Mapped[Optional[str]] = mapped_column(String(20))
    bowling_arm: Mapped[Optional[str]] = mapped_column(String(20))
    location: Mapped[Optional[str]] = mapped_column(String(150))
    notes: Mapped[Optional[str]] = mapped_column(Text)
    start_time: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow, nullable=False)
    end_time: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))
    status: Mapped[str] = mapped_column(String(20), default="active", nullable=False)

    # Summary statistics. They are recalculated from the deliveries every time a
    # delivery is added, edited or deleted, and when the session is finished.
    total_deliveries: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    average_speed: Mapped[Optional[float]] = mapped_column(Float)
    best_speed: Mapped[Optional[float]] = mapped_column(Float)
    accuracy: Mapped[Optional[float]] = mapped_column(Float)
    consistency_score: Mapped[Optional[float]] = mapped_column(Float)
    average_quality_score: Mapped[Optional[float]] = mapped_column(Float)
    average_threat_score: Mapped[Optional[float]] = mapped_column(Float)

    user: Mapped["User"] = relationship(back_populates="sessions")
    deliveries: Mapped[list["Delivery"]] = relationship(
        back_populates="session", cascade="all, delete-orphan", order_by="Delivery.delivery_number"
    )
    videos: Mapped[list["Video"]] = relationship(back_populates="session", cascade="all, delete-orphan")
