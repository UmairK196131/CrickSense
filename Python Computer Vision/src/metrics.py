"""Bowling telemetry calculation (speed, line, length, pitch zone, and swing deviation)."""

from __future__ import annotations

import math
from dataclasses import dataclass
from typing import Sequence

from .calibrator import PitchCalibrator
from .tracker import TrackedPoint


# Exact same zone rules and labels as Flutter PitchZones & FastAPI constants.
LENGTH_BANDS: tuple[tuple[str, float, float], ...] = (
    ("Yorker", 0.0, 2.0),
    ("Full Length", 2.0, 6.0),
    ("Good Length", 6.0, 8.0),
    ("Short of Good Length", 8.0, 10.0),
    ("Short Ball", 10.0, 12.0),
    ("Bouncer", 12.0, 99.0),
)

LINE_BANDS: tuple[tuple[str, float, float], ...] = (
    ("Wide Outside Off", 0.40, 99.0),
    ("Outside Off", 0.18, 0.40),
    ("Off Stump", 0.06, 0.18),
    ("Middle Stump", -0.06, 0.06),
    ("Leg Stump", -0.18, -0.06),
    ("Outside Leg", -99.0, -0.18),
)


@dataclass(frozen=True)
class DeliveryMetrics:
    """Extracted bowling delivery telemetry mapped to backend/Flutter schemas."""

    speed_kmh: float | None
    distance_m: float | None
    delivery_time_s: float | None
    swing_angle_deg: float | None
    line: str
    length: str
    pitch_location: str
    pitch_x: float
    pitch_y: float
    bounce_frame: int | None
    ground_x_m: float
    ground_y_m: float

    def to_dict(self) -> dict:
        return {
            "speed_kmh": self.speed_kmh,
            "distance_m": self.distance_m,
            "delivery_time_s": self.delivery_time_s,
            "swing_angle_deg": self.swing_angle_deg,
            "line": self.line,
            "length": self.length,
            "pitch_location": self.pitch_location,
            "pitch_x": self.pitch_x,
            "pitch_y": self.pitch_y,
            "bounce_frame": self.bounce_frame,
            "ground_x_m": self.ground_x_m,
            "ground_y_m": self.ground_y_m,
        }


class DeliveryMetricsCalculator:
    """Computes speed, line, length, and post-bounce deviation from tracked pitch points."""

    def __init__(self, calibrator: PitchCalibrator) -> None:
        self.calibrator = calibrator

    @staticmethod
    def classify_length(distance_from_stumps_m: float) -> str:
        for label, low, high in LENGTH_BANDS:
            if low <= distance_from_stumps_m < high:
                return label
        return "Bouncer"

    @staticmethod
    def classify_line(lateral_offset_m: float) -> str:
        for label, low, high in LINE_BANDS:
            if low <= lateral_offset_m < high:
                return label
        return "Outside Leg"

    @staticmethod
    def _angle_between(v1: tuple[float, float], v2: tuple[float, float]) -> float:
        mag1 = math.hypot(v1[0], v1[1])
        mag2 = math.hypot(v2[0], v2[1])
        if mag1 < 1e-5 or mag2 < 1e-5:
            return 0.0
        cross = v1[0] * v2[1] - v1[1] * v2[0]
        dot = v1[0] * v2[0] + v1[1] * v2[1]
        return math.degrees(math.atan2(cross, dot))

    def calculate(
        self,
        tracked: Sequence[TrackedPoint],
        bounce_frame: int | None = None,
    ) -> DeliveryMetrics | None:
        """Compute full bowling telemetry from a Kalman-tracked ball path."""
        if len(tracked) < 2:
            return None

        pitch_points = [
            (p, self.calibrator.transform_to_pitch(p.pixel_x, p.pixel_y))
            for p in tracked
        ]

        # Locate bounce index in tracked list
        bounce_idx = len(pitch_points) // 2
        if bounce_frame is not None:
            for idx, (pt, _) in enumerate(pitch_points):
                if pt.frame_idx == bounce_frame:
                    bounce_idx = idx
                    break

        bounce_pt, (bounce_gx, bounce_gy) = pitch_points[bounce_idx]

        # Speed segment: use pre-bounce (or full track if bounce is at an edge)
        seg_end_idx = bounce_idx if bounce_idx >= 1 else (len(pitch_points) - 1)
        start_pt, start_g = pitch_points[0]
        end_pt, end_g = pitch_points[seg_end_idx]

        dt = end_pt.timestamp_sec - start_pt.timestamp_sec
        dx = end_g[0] - start_g[0]
        dy = end_g[1] - start_g[1]
        dist_m = math.hypot(dx, dy)

        speed_kmh: float | None = None
        distance_out: float | None = None
        time_out: float | None = None

        if dt > 0.02 and dist_m > 0.3:
            raw_speed = (dist_m / dt) * 3.6
            # Clamp to plausible bowling speeds while preserving honest measurements
            if 15.0 <= raw_speed <= 185.0:
                speed_kmh = round(raw_speed, 2)
                distance_out = round(dist_m, 2)
                time_out = round(dt, 3)

        # Swing / seam deviation between pre-bounce and post-bounce segments
        swing_deg: float | None = None
        if 1 <= bounce_idx < len(pitch_points) - 1:
            pre_vec = (bounce_gx - start_g[0], bounce_gy - start_g[1])
            _, last_g = pitch_points[-1]
            post_vec = (last_g[0] - bounce_gx, last_g[1] - bounce_gy)
            raw_swing = self._angle_between(pre_vec, post_vec)
            swing_deg = round(max(-45.0, min(45.0, raw_swing)), 2)

        line = self.classify_line(bounce_gx)
        length = self.classify_length(bounce_gy)
        norm_x, norm_y = self.calibrator.to_normalized_pitch(bounce_gx, bounce_gy)
        pitch_location = f"{length} / {line} ({bounce_gy:.1f} m)"

        return DeliveryMetrics(
            speed_kmh=speed_kmh,
            distance_m=distance_out,
            delivery_time_s=time_out,
            swing_angle_deg=swing_deg,
            line=line,
            length=length,
            pitch_location=pitch_location,
            pitch_x=norm_x,
            pitch_y=norm_y,
            bounce_frame=bounce_pt.frame_idx if bounce_frame is not None else None,
            ground_x_m=bounce_gx,
            ground_y_m=bounce_gy,
        )
