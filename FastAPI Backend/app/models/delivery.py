from datetime import datetime
from typing import Optional

from sqlalchemy import Boolean, CheckConstraint, DateTime, Float, ForeignKey, Integer, String, Text, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database import Base
from app.models.user import utcnow


class Delivery(Base):
    __tablename__ = "deliveries"
    __table_args__ = (
        UniqueConstraint("session_id", "delivery_number", name="uq_delivery_number_per_session"),
        CheckConstraint("speed IS NULL OR (speed > 0 AND speed <= 200)", name="ck_delivery_speed"),
        CheckConstraint("distance IS NULL OR distance > 0", name="ck_delivery_distance"),
        CheckConstraint("delivery_time IS NULL OR delivery_time > 0", name="ck_delivery_time"),
        CheckConstraint("pitch_x IS NULL OR (pitch_x >= 0 AND pitch_x <= 1)", name="ck_delivery_pitch_x"),
        CheckConstraint("pitch_y IS NULL OR (pitch_y >= 0 AND pitch_y <= 1)", name="ck_delivery_pitch_y"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    session_id: Mapped[int] = mapped_column(ForeignKey("bowling_sessions.id", ondelete="CASCADE"), nullable=False, index=True)
    delivery_number: Mapped[int] = mapped_column(Integer, nullable=False)

    # Speed: either typed by the user (manual) or calculated from distance and time.
    speed: Mapped[Optional[float]] = mapped_column(Float)
    speed_source: Mapped[Optional[str]] = mapped_column(String(12))
    distance: Mapped[Optional[float]] = mapped_column(Float)       # metres (manual)
    delivery_time: Mapped[Optional[float]] = mapped_column(Float)  # seconds (manual)
    swing_angle: Mapped[Optional[float]] = mapped_column(Float)    # degrees (manual)

    line: Mapped[str] = mapped_column(String(30), nullable=False)
    length: Mapped[str] = mapped_column(String(30), nullable=False)
    pitch_location: Mapped[Optional[str]] = mapped_column(String(60))  # readable zone label
    pitch_x: Mapped[Optional[float]] = mapped_column(Float)  # 0 = off side edge, 1 = leg side edge
    pitch_y: Mapped[Optional[float]] = mapped_column(Float)  # 0 = batter's stumps, 1 = bowler's end

    is_accurate: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    hit_target: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    batsman_beaten: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    outcome: Mapped[Optional[str]] = mapped_column(String(20))

    # Calculated by app/services/calculations.py
    delivery_quality_score: Mapped[float] = mapped_column(Float, nullable=False, default=0)
    wicket_threat_score: Mapped[float] = mapped_column(Float, nullable=False, default=0)

    notes: Mapped[Optional[str]] = mapped_column(Text)
    video_id: Mapped[Optional[int]] = mapped_column(ForeignKey("videos.id", ondelete="SET NULL"))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow, nullable=False)

    session: Mapped["BowlingSession"] = relationship(back_populates="deliveries")
    video: Mapped[Optional["Video"]] = relationship(foreign_keys=[video_id])
