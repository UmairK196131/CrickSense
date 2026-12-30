"""Constant-acceleration Kalman Filter ball tracker and bounce-frame detector."""

from __future__ import annotations

import math
from dataclasses import dataclass
from typing import Sequence

import numpy as np

from .schemas import Detection


@dataclass(frozen=True)
class TrackedPoint:
    """Single ball trajectory state on a frame (observed or Kalman-interpolated)."""

    frame_idx: int
    timestamp_sec: float
    pixel_x: float
    pixel_y: float
    vx: float
    vy: float
    is_interpolated: bool
    confidence: float

    def to_dict(self) -> dict:
        return {
            "frame_idx": self.frame_idx,
            "timestamp_sec": round(self.timestamp_sec, 4),
            "pixel_x": round(self.pixel_x, 2),
            "pixel_y": round(self.pixel_y, 2),
            "vx": round(self.vx, 2),
            "vy": round(self.vy, 2),
            "is_interpolated": self.is_interpolated,
            "confidence": round(self.confidence, 4),
        }


class BallTracker:
    """2D constant-acceleration Kalman Filter that smooths noisy detections and bridges blur."""

    def __init__(
        self,
        process_noise: float = 25.0,
        measurement_noise: float = 9.0,
        max_missed_frames: int = 6,
        max_gate_px: float = 220.0,
    ) -> None:
        self.process_noise = process_noise
        self.measurement_noise = measurement_noise
        self.max_missed_frames = max_missed_frames
        self.max_gate_px = max_gate_px

        # State: [x, y, vx, vy, ax, ay]^T
        self._x: np.ndarray | None = None
        self._P: np.ndarray | None = None
        self._H = np.array(
            [
                [1.0, 0.0, 0.0, 0.0, 0.0, 0.0],
                [0.0, 1.0, 0.0, 0.0, 0.0, 0.0],
            ],
            dtype=float,
        )
        self._R = np.eye(2, dtype=float) * self.measurement_noise

    def reset(self) -> None:
        self._x = None
        self._P = None

    @staticmethod
    def _transition_matrix(dt: float) -> np.ndarray:
        dt2 = 0.5 * dt * dt
        return np.array(
            [
                [1.0, 0.0, dt, 0.0, dt2, 0.0],
                [0.0, 1.0, 0.0, dt, 0.0, dt2],
                [0.0, 0.0, 1.0, 0.0, dt, 0.0],
                [0.0, 0.0, 0.0, 1.0, 0.0, dt],
                [0.0, 0.0, 0.0, 0.0, 1.0, 0.0],
                [0.0, 0.0, 0.0, 0.0, 0.0, 1.0],
            ],
            dtype=float,
        )

    def _init_state(self, cx: float, cy: float) -> None:
        self._x = np.array([cx, cy, 0.0, 0.0, 0.0, 0.0], dtype=float)
        self._P = np.diag([10.0, 10.0, 500.0, 500.0, 500.0, 500.0])

    def _predict(self, dt: float) -> None:
        assert self._x is not None and self._P is not None
        F = self._transition_matrix(max(dt, 1e-4))
        Q = np.eye(6, dtype=float) * self.process_noise
        self._x = F @ self._x
        self._P = F @ self._P @ F.T + Q

    def _update(self, cx: float, cy: float) -> None:
        assert self._x is not None and self._P is not None
        z = np.array([cx, cy], dtype=float)
        y = z - (self._H @ self._x)
        S = self._H @ self._P @ self._H.T + self._R
        K = self._P @ self._H.T @ np.linalg.inv(S)
        self._x = self._x + K @ y
        I = np.eye(6, dtype=float)
        self._P = (I - K @ self._H) @ self._P

    def track(
        self,
        observations: Sequence[tuple[int, float, Detection | None]],
    ) -> list[TrackedPoint]:
        """Track the ball across chronological `(frame_idx, timestamp_sec, detection)` entries."""
        self.reset()
        tracked: list[TrackedPoint] = []
        missed = 0
        prev_t: float | None = None

        for frame_idx, timestamp_sec, det in observations:
            dt = (timestamp_sec - prev_t) if prev_t is not None else (1.0 / 30.0)
            prev_t = timestamp_sec

            if self._x is None:
                if det is None:
                    continue
                cx, cy = det.bbox.center
                self._init_state(cx, cy)
                missed = 0
                tracked.append(
                    TrackedPoint(
                        frame_idx=frame_idx,
                        timestamp_sec=timestamp_sec,
                        pixel_x=cx,
                        pixel_y=cy,
                        vx=0.0,
                        vy=0.0,
                        is_interpolated=False,
                        confidence=det.confidence,
                    )
                )
                continue

            self._predict(dt)
            pred_x, pred_y = float(self._x[0]), float(self._x[1])

            if det is not None:
                cx, cy = det.bbox.center
                jump = math.hypot(cx - pred_x, cy - pred_y)
                # Accept if within gate OR if track was just initializing (<= 2 points)
                if jump <= self.max_gate_px or len(tracked) <= 2:
                    self._update(cx, cy)
                    missed = 0
                    tracked.append(
                        TrackedPoint(
                            frame_idx=frame_idx,
                            timestamp_sec=timestamp_sec,
                            pixel_x=float(self._x[0]),
                            pixel_y=float(self._x[1]),
                            vx=float(self._x[2]),
                            vy=float(self._x[3]),
                            is_interpolated=False,
                            confidence=det.confidence,
                        )
                    )
                    continue

            # No valid detection this frame -> emit interpolated point while within patience window
            missed += 1
            if missed <= self.max_missed_frames:
                tracked.append(
                    TrackedPoint(
                        frame_idx=frame_idx,
                        timestamp_sec=timestamp_sec,
                        pixel_x=pred_x,
                        pixel_y=pred_y,
                        vx=float(self._x[2]),
                        vy=float(self._x[3]),
                        is_interpolated=True,
                        confidence=0.0,
                    )
                )
            else:
                # Trim trailing pure-prediction points that were never re-acquired
                while tracked and tracked[-1].is_interpolated:
                    tracked.pop()
                self.reset()
                if det is not None:
                    cx, cy = det.bbox.center
                    self._init_state(cx, cy)
                    missed = 0
                    tracked.append(
                        TrackedPoint(
                            frame_idx=frame_idx,
                            timestamp_sec=timestamp_sec,
                            pixel_x=cx,
                            pixel_y=cy,
                            vx=0.0,
                            vy=0.0,
                            is_interpolated=False,
                            confidence=det.confidence,
                        )
                    )

        while tracked and tracked[-1].is_interpolated:
            tracked.pop()

        return tracked

    @staticmethod
    def detect_bounce_frame(tracked: Sequence[TrackedPoint]) -> int | None:
        """Identify the pitch bounce frame from trajectory vertical inflection.

        In image coordinates (y increases downward), a pitched cricket ball drops
        toward the turf (`vy > 0`) and rebounds upward (`vy < 0`), creating a local
        maximum in `pixel_y` and a sign reversal in vertical velocity.
        """
        if len(tracked) < 5:
            return None

        ys = np.array([p.pixel_y for p in tracked], dtype=float)
        # Smooth slightly to suppress single-frame bounding-box jitter
        kernel = np.array([0.2, 0.6, 0.2], dtype=float)
        ys_smooth = np.convolve(np.pad(ys, 1, mode="edge"), kernel, mode="valid")
        dy = np.diff(ys_smooth)

        best_idx: int | None = None
        best_prominence = 0.0
        for i in range(1, len(dy)):
            # Look for downward motion (dy[i-1] > 0) turning upward (dy[i] < 0)
            if dy[i - 1] > 0.5 and dy[i] < -0.5:
                prominence = float(dy[i - 1] - dy[i])
                if prominence > best_prominence:
                    best_prominence = prominence
                    best_idx = i

        if best_idx is not None:
            return tracked[best_idx].frame_idx

        # Fallback: deepest interior point if trajectory is clean downward-then-upward
        interior = ys_smooth[1:-1]
        if len(interior) > 0:
            max_i = int(np.argmax(interior)) + 1
            if ys_smooth[max_i] > ys_smooth[0] and ys_smooth[max_i] > ys_smooth[-1]:
                return tracked[max_i].frame_idx

        return None
