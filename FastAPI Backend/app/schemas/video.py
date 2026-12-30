from datetime import datetime
from typing import Any, Optional

from pydantic import BaseModel, ConfigDict


class VideoOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    session_id: int
    file_name: str
    original_name: Optional[str]
    file_size: int
    content_type: Optional[str]
    created_at: datetime
    download_url: str
    has_annotated: bool = False
    annotated_url: Optional[str] = None
    analysis: Optional[dict[str, Any]] = None


class TrajectoryPointOut(BaseModel):
    frame_idx: int
    timestamp_sec: float
    pixel_x: float
    pixel_y: float
    vx: float
    vy: float
    is_interpolated: bool
    confidence: float


class VideoAnalysisOut(BaseModel):
    video_id: int
    ball_detected: bool
    speed: Optional[float] = None
    distance: Optional[float] = None
    delivery_time: Optional[float] = None
    swing_angle: Optional[float] = None
    line: Optional[str] = None
    length: Optional[str] = None
    pitch_location: Optional[str] = None
    pitch_x: Optional[float] = None
    pitch_y: Optional[float] = None
    bounce_frame: Optional[int] = None
    ball_detected_frames: int = 0
    frames_processed: int = 0
    detection_method: str = "none"
    impact_verdict: str = "no_impact"
    annotated_available: bool = False
    annotated_url: Optional[str] = None
    trajectory_points: list[TrajectoryPointOut] = []
    message: str = ""
