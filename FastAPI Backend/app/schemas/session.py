from datetime import datetime
from typing import Optional

from pydantic import BaseModel, ConfigDict, Field, field_validator

from app.schemas.common import BowlingArm, BowlingStyle


class SessionCreate(BaseModel):
    session_name: str = Field(min_length=1, max_length=100)
    bowling_style: Optional[BowlingStyle] = None
    bowling_arm: Optional[BowlingArm] = None
    location: Optional[str] = Field(default=None, max_length=150)
    notes: Optional[str] = Field(default=None, max_length=2000)

    @field_validator("session_name")
    @classmethod
    def not_blank(cls, value: str) -> str:
        value = value.strip()
        if not value:
            raise ValueError("Session name cannot be empty.")
        return value


class SessionUpdate(BaseModel):
    session_name: Optional[str] = Field(default=None, min_length=1, max_length=100)
    bowling_style: Optional[BowlingStyle] = None
    bowling_arm: Optional[BowlingArm] = None
    location: Optional[str] = Field(default=None, max_length=150)
    notes: Optional[str] = Field(default=None, max_length=2000)


class SessionOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    user_id: int
    session_name: str
    bowling_style: Optional[str]
    bowling_arm: Optional[str]
    location: Optional[str]
    notes: Optional[str]
    start_time: datetime
    end_time: Optional[datetime]
    status: str
    duration_seconds: int
    total_deliveries: int
    average_speed: Optional[float]
    best_speed: Optional[float]
    accuracy: Optional[float]
    consistency_score: Optional[float]
    average_quality_score: Optional[float]
    average_threat_score: Optional[float]
    video_count: int


class SessionDetailOut(SessionOut):
    deliveries: list["DeliveryOut"]
    videos: list["VideoOut"]


from app.schemas.delivery import DeliveryOut  # noqa: E402
from app.schemas.video import VideoOut  # noqa: E402

SessionDetailOut.model_rebuild()
