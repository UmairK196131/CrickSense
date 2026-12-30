"""Unit and integration tests for BallTracker, PitchCalibrator, DeliveryMetricsCalculator, and pipeline."""

from __future__ import annotations

import sys
from pathlib import Path
from types import SimpleNamespace

import cv2
import numpy as np
import pytest

REPO_ROOT = Path(__file__).resolve().parents[1]
CV_ROOT = REPO_ROOT / "Python Computer Vision"
if str(CV_ROOT) not in sys.path:
    sys.path.insert(0, str(CV_ROOT))

from pipeline import analyze_delivery_video  # noqa: E402
from src.calibrator import PITCH_LENGTH_M, PitchCalibrator  # noqa: E402
from src.detector import BallDetector, UnifiedCricketDetector  # noqa: E402
from src.metrics import DeliveryMetricsCalculator  # noqa: E402
from src.schemas import BoundingBox, Detection  # noqa: E402
from src.tracker import BallTracker  # noqa: E402


def test_kalman_tracker_bridges_missing_frames_and_detects_bounce() -> None:
    tracker = BallTracker(max_missed_frames=4, max_gate_px=250.0)
    fps = 30.0
    # Synthetic parabolic bounce in image coordinates: y peaks at frame 6 (downward then upward)
    raw_ys = [120, 140, 165, 195, 225, 255, 280, 250, 220, 195, 175]
    raw_xs = [320 + i * 2 for i in range(len(raw_ys))]

    observations = []
    for i, (x, y) in enumerate(zip(raw_xs, raw_ys)):
        ts = i / fps
        if i in (3, 7):  # simulate motion blur dropouts
            observations.append((i, ts, None))
        else:
            det = Detection("cricketBall", 0, 0.9, BoundingBox(x - 7, y - 7, x + 7, y + 7))
            observations.append((i, ts, det))

    tracked = tracker.track(observations)
    assert len(tracked) == len(raw_ys)
    assert tracked[3].is_interpolated is True
    assert tracked[7].is_interpolated is True

    bounce = tracker.detect_bounce_frame(tracked)
    assert bounce in (5, 6, 7)


def test_pitch_calibrator_maps_stencil_corners_accurately() -> None:
    cal = PitchCalibrator.from_frame_size(1280, 720)
    # Center of batting popping crease -> (0.0 m lateral, ~1.22 m from stumps)
    gx_bat, gy_bat = cal.transform_to_pitch(1280 * 0.50, 720 * 0.36)
    assert abs(gx_bat) < 0.05
    assert gy_bat == pytest.approx(1.22, abs=0.1)

    # Center of bowling popping crease -> (0.0 m lateral, ~18.90 m from stumps)
    gx_bowl, gy_bowl = cal.transform_to_pitch(1280 * 0.50, 720 * 0.88)
    assert abs(gx_bowl) < 0.05
    assert gy_bowl == pytest.approx(PITCH_LENGTH_M - 1.22, abs=0.1)

    nx, ny = cal.to_normalized_pitch(0.0, 10.06)
    assert nx == pytest.approx(0.5, abs=0.01)
    assert ny == pytest.approx(0.5, abs=0.01)


def test_metrics_calculator_computes_speed_line_and_length() -> None:
    cal = PitchCalibrator.from_frame_size(1000, 1000)
    calc = DeliveryMetricsCalculator(cal)

    assert calc.classify_length(1.5) == "Yorker"
    assert calc.classify_length(4.5) == "Full Length"
    assert calc.classify_length(6.8) == "Good Length"
    assert calc.classify_length(8.5) == "Short of Good Length"
    assert calc.classify_length(11.0) == "Short Ball"
    assert calc.classify_length(13.0) == "Bouncer"

    assert calc.classify_line(0.45) == "Wide Outside Off"
    assert calc.classify_line(0.25) == "Outside Off"
    assert calc.classify_line(0.10) == "Off Stump"
    assert calc.classify_line(0.00) == "Middle Stump"
    assert calc.classify_line(-0.10) == "Leg Stump"
    assert calc.classify_line(-0.30) == "Outside Leg"


def test_pipeline_analyzes_static_video_without_fake_results(tmp_path: Path) -> None:
    # A completely static black video must NOT invent a fake bowling speed!
    video_path = tmp_path / "static_wall.mp4"
    writer = cv2.VideoWriter(str(video_path), cv2.VideoWriter_fourcc(*"mp4v"), 30.0, (320, 240))
    blank = np.zeros((240, 320, 3), dtype=np.uint8)
    for _ in range(10):
        writer.write(blank)
    writer.release()

    class _EmptyModel:
        names = {0: "cricketBall"}
        def __call__(self, frame, conf=0.25, verbose=False):
            return [SimpleNamespace(boxes=[])]

    unified = UnifiedCricketDetector(
        ball_detector=BallDetector(model_instance=_EmptyModel()),
        enable_bat_pad=False,
    )
    res = analyze_delivery_video(video_path, unified_detector=unified)
    assert res.ball_detected is False
    assert res.speed is None
    assert res.detection_method == "none"


def test_pipeline_tracks_moving_ball_via_motion_fallback_and_writes_video(tmp_path: Path) -> None:
    video_path = tmp_path / "moving_ball.mp4"
    out_mp4 = tmp_path / "annotated.mp4"
    w, h, fps = 640, 480, 30.0
    writer = cv2.VideoWriter(str(video_path), cv2.VideoWriter_fourcc(*"mp4v"), fps, (w, h))

    # Ball travels down the pitch (y from 420 up toward 170) with a realistic bounce at frame 8
    positions = [
        (320, 420), (320, 395), (320, 370), (320, 345), (320, 320),
        (320, 295), (320, 275), (320, 260), (320, 270), (318, 250),
        (316, 225), (314, 200), (312, 180),
    ]
    for cx, cy in positions:
        frame = np.full((h, w, 3), 25, dtype=np.uint8)
        cv2.circle(frame, (cx, cy), 8, (40, 40, 240), -1)
        writer.write(frame)
    writer.release()

    class _EmptyModel:
        names = {0: "cricketBall"}
        def __call__(self, frame, conf=0.25, verbose=False):
            return [SimpleNamespace(boxes=[])]

    unified = UnifiedCricketDetector(
        ball_detector=BallDetector(model_instance=_EmptyModel()),
        enable_bat_pad=False,
    )
    res = analyze_delivery_video(
        video_path,
        annotated_output_path=out_mp4,
        unified_detector=unified,
    )
    assert res.ball_detected is True
    assert res.detection_method == "motion_fallback"
    assert res.speed is not None and 15.0 <= res.speed <= 185.0
    assert res.line is not None
    assert res.length is not None
    assert res.pitch_x is not None and 0.0 <= res.pitch_x <= 1.0
    assert res.pitch_y is not None and 0.0 <= res.pitch_y <= 1.0
    assert out_mp4.exists() and out_mp4.stat().st_size > 0
