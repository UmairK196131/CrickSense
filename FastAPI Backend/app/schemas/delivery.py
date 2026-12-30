from datetime import datetime
from typing import Literal, Optional

from pydantic import BaseModel, ConfigDict, Field, model_validator

from app.schemas.common import LengthOption, LineOption, OutcomeOption


class DeliveryBase(BaseModel):
    speed: Optional[float] = Field(default=None, gt=0, le=200, description="km/h, typed or AI-tracked")
    speed_source: Optional[Literal["manual", "calculated", "ai_tracked"]] = Field(
        default=None,
        description="Optional override ('ai_tracked' when auto-extracted from video)",
    )
    distance: Optional[float] = Field(default=None, gt=0, le=40, description="metres, if measured")
    delivery_time: Optional[float] = Field(default=None, gt=0, le=10, description="seconds, if measured")
    swing_angle: Optional[float] = Field(default=None, ge=-45, le=45, description="degrees, if measured manually")
    line: LineOption
    length: LengthOption
    pitch_location: Optional[str] = Field(default=None, max_length=60)
    pitch_x: Optional[float] = Field(default=None, ge=0, le=1)
    pitch_y: Optional[float] = Field(default=None, ge=0, le=1)
    is_accurate: bool = False
    hit_target: bool = False
    batsman_beaten: bool = False
    outcome: Optional[OutcomeOption] = None
    notes: Optional[str] = Field(default=None, max_length=1000)
    video_id: Optional[int] = None

    @model_validator(mode="after")
    def pitch_point_complete(self):
        if (self.pitch_x is None) != (self.pitch_y is None):
            raise ValueError("pitch_x and pitch_y must be provided together.")
        return self


class DeliveryCreate(DeliveryBase):
    delivery_number: Optional[int] = Field(default=None, ge=1, le=1000, description="Leave empty to use the next number")


class DeliveryUpdate(DeliveryBase):
    delivery_number: int = Field(ge=1, le=1000)


class DeliveryOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    session_id: int
    delivery_number: int
    speed: Optional[float]
    speed_source: Optional[str]
    distance: Optional[float]
    delivery_time: Optional[float]
    swing_angle: Optional[float]
    line: str
    length: str
    pitch_location: Optional[str]
    pitch_x: Optional[float]
    pitch_y: Optional[float]
    is_accurate: bool
    hit_target: bool
    batsman_beaten: bool
    outcome: Optional[str]
    delivery_quality_score: float
    wicket_threat_score: float
    notes: Optional[str]
    video_id: Optional[int]
    created_at: datetime
