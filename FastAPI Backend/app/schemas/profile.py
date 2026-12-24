from typing import Optional

from pydantic import BaseModel, Field

from app.schemas.common import BowlingArm, BowlingStyle


class ProfileUpdate(BaseModel):
    full_name: Optional[str] = Field(default=None, min_length=2, max_length=100)
    age: Optional[int] = Field(default=None, ge=8, le=80)
    bowling_style: Optional[BowlingStyle] = None
    bowling_arm: Optional[BowlingArm] = None
    height: Optional[float] = Field(default=None, ge=100, le=250, description="Height in centimetres (optional)")


class CareerStats(BaseModel):
    total_sessions: int
    total_deliveries: int
    average_speed: Optional[float]
    best_speed: Optional[float]
    accuracy: Optional[float]
    consistency_score: Optional[float]


class ProfileOut(BaseModel):
    user_id: int
    full_name: str
    email: str
    age: Optional[int]
    bowling_style: Optional[str]
    bowling_arm: Optional[str]
    height: Optional[float]
    has_profile_picture: bool
    profile_picture_url: Optional[str]
    stats: CareerStats
