from typing import Optional

from sqlalchemy import CheckConstraint, Float, ForeignKey, Integer, String
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database import Base


class BowlerProfile(Base):
    __tablename__ = "bowler_profiles"
    __table_args__ = (
        CheckConstraint("age IS NULL OR (age >= 8 AND age <= 80)", name="ck_profile_age"),
        CheckConstraint("height IS NULL OR (height >= 100 AND height <= 250)", name="ck_profile_height"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), unique=True, nullable=False)
    age: Mapped[Optional[int]] = mapped_column(Integer)
    bowling_style: Mapped[Optional[str]] = mapped_column(String(20))
    bowling_arm: Mapped[Optional[str]] = mapped_column(String(20))
    profile_picture: Mapped[Optional[str]] = mapped_column(String(255))  # stored file name inside uploads/photos
    height: Mapped[Optional[float]] = mapped_column(Float)  # centimetres

    user: Mapped["User"] = relationship(back_populates="profile")
