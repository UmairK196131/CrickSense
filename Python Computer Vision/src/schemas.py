"""Structured data schemas for CrickSense Computer Vision detection and impact analysis."""

from __future__ import annotations

import json
from dataclasses import asdict, dataclass, field
from typing import Any


@dataclass(frozen=True)
class BoundingBox:
    """Axis-aligned 2D bounding box in pixel coordinates [x1, y1, x2, y2]."""

    x1: float
    y1: float
    x2: float
    y2: float

    @property
    def width(self) -> float:
        return max(0.0, self.x2 - self.x1)

    @property
    def height(self) -> float:
        return max(0.0, self.y2 - self.y1)

    @property
    def area(self) -> float:
        return self.width * self.height

    @property
    def center(self) -> tuple[float, float]:
        return ((self.x1 + self.x2) / 2.0, (self.y1 + self.y2) / 2.0)

    @property
    def aspect_ratio(self) -> float:
        return self.width / self.height if self.height > 0 else 0.0

    @property
    def diagonal(self) -> float:
        return (self.width ** 2 + self.height ** 2) ** 0.5

    def to_xywh(self) -> list[float]:
        """Return [x1, y1, width, height]."""
        return [round(self.x1, 2), round(self.y1, 2), round(self.width, 2), round(self.height, 2)]

    def to_dict(self) -> dict[str, float]:
        cx, cy = self.center
        return {
            "x1": round(self.x1, 2),
            "y1": round(self.y1, 2),
            "x2": round(self.x2, 2),
            "y2": round(self.y2, 2),
            "width": round(self.width, 2),
            "height": round(self.height, 2),
            "center_x": round(cx, 2),
            "center_y": round(cy, 2),
        }


@dataclass(frozen=True)
class Detection:
    """Single object detection emitted by a YOLO detector."""

    label: str
    class_id: int
    confidence: float
    bbox: BoundingBox
    source_model: str = "custom"

    def to_dict(self) -> dict[str, Any]:
        return {
            "label": self.label,
            "class_id": self.class_id,
            "confidence": round(self.confidence, 4),
            "bbox": self.bbox.to_dict(),
            "source_model": self.source_model,
        }


@dataclass(frozen=True)
class ImpactEvent:
    """Proximity/collision event between the cricket ball and bat or pad."""

    frame_idx: int
    timestamp_sec: float
    impact_type: str  # "bat", "pad", "bat_and_pad"
    ball_bbox: BoundingBox
    target_bbox: BoundingBox
    min_distance_px: float
    iou: float

    def to_dict(self) -> dict[str, Any]:
        return {
            "frame_idx": self.frame_idx,
            "timestamp_sec": round(self.timestamp_sec, 4),
            "impact_type": self.impact_type,
            "ball_bbox": self.ball_bbox.to_dict(),
            "target_bbox": self.target_bbox.to_dict(),
            "min_distance_px": round(self.min_distance_px, 2),
            "iou": round(self.iou, 4),
        }


@dataclass
class FrameResult:
    """Combined ball, bat, and pad detections for a single video frame."""

    frame_idx: int
    timestamp_sec: float
    ball: Detection | None = None
    ball_candidates: list[Detection] = field(default_factory=list)
    bats: list[Detection] = field(default_factory=list)
    pads: list[Detection] = field(default_factory=list)

    def to_dict(self) -> dict[str, Any]:
        return {
            "frame_idx": self.frame_idx,
            "timestamp_sec": round(self.timestamp_sec, 4),
            "ball": self.ball.to_dict() if self.ball else None,
            "bats": [b.to_dict() for b in self.bats],
            "pads": [p.to_dict() for p in self.pads],
        }


@dataclass(frozen=True)
class VideoMetadata:
    """Metadata describing the analyzed video stream."""

    source: str
    fps: float
    total_frames: int
    width: int
    height: int

    @property
    def duration_sec(self) -> float:
        return self.total_frames / self.fps if self.fps > 0 and self.total_frames > 0 else 0.0

    def to_dict(self) -> dict[str, Any]:
        data = asdict(self)
        data["duration_sec"] = round(self.duration_sec, 3)
        return data


@dataclass
class DetectionSummary:
    """End-of-video structured summary ready for FastAPI and Flutter consumption."""

    metadata: VideoMetadata
    ball_model_mode: str
    bat_pad_model_loaded: bool
    frames_processed: int
    ball_detected_frames: int
    impact_verdict: str  # "pad_first", "bat_first", "bat_and_pad", "no_impact"
    first_bat_impact_frame: int | None
    first_pad_impact_frame: int | None
    impact_events: list[ImpactEvent] = field(default_factory=list)
    frames: list[FrameResult] = field(default_factory=list)

    @property
    def ball_detection_rate(self) -> float:
        if self.frames_processed <= 0:
            return 0.0
        return self.ball_detected_frames / self.frames_processed

    def to_dict(self, include_frames: bool = True) -> dict[str, Any]:
        payload: dict[str, Any] = {
            "metadata": self.metadata.to_dict(),
            "models": {
                "ball_model_mode": self.ball_model_mode,
                "bat_pad_model_loaded": self.bat_pad_model_loaded,
            },
            "stats": {
                "frames_processed": self.frames_processed,
                "ball_detected_frames": self.ball_detected_frames,
                "ball_detection_rate": round(self.ball_detection_rate, 4),
            },
            "impact_analysis": {
                "verdict": self.impact_verdict,
                "first_bat_impact_frame": self.first_bat_impact_frame,
                "first_pad_impact_frame": self.first_pad_impact_frame,
                "events": [e.to_dict() for e in self.impact_events],
            },
        }
        if include_frames:
            payload["frames"] = [f.to_dict() for f in self.frames]
        return payload

    def to_json(self, indent: int = 2, include_frames: bool = True) -> str:
        return json.dumps(self.to_dict(include_frames=include_frames), indent=indent)
