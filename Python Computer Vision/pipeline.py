"""End-to-end CrickSense video analysis pipeline: video -> ball tracking -> metrics & annotated MP4.

Usage:
    python "Python Computer Vision/pipeline.py" --source delivery.mp4 --output annotated.mp4 --json-out metrics.json
"""

from __future__ import annotations

import argparse
import json
import logging
from dataclasses import asdict, dataclass, field
from pathlib import Path
from typing import Any

import cv2
import numpy as np

from src.calibrator import PitchCalibrator
from src.detector import BallDetector, BatPadDetector, UnifiedCricketDetector
from src.metrics import DeliveryMetrics, DeliveryMetricsCalculator
from src.schemas import BoundingBox, Detection, FrameResult
from src.tracker import BallTracker, TrackedPoint
from src.video_reader import VideoReader

logger = logging.getLogger(__name__)


@dataclass
class VideoAnalysisResult:
    """Complete automated analysis output consumed by FastAPI and Flutter."""

    ball_detected: bool
    speed: float | None
    distance: float | None
    delivery_time: float | None
    swing_angle: float | None
    line: str | None
    length: str | None
    pitch_location: str | None
    pitch_x: float | None
    pitch_y: float | None
    bounce_frame: int | None
    ball_detected_frames: int
    frames_processed: int
    detection_method: str
    impact_verdict: str
    annotated_video_path: str | None = None
    trajectory_points: list[dict[str, Any]] = field(default_factory=list)
    message: str = ""

    def to_dict(self) -> dict[str, Any]:
        return asdict(self)

    def to_json(self, indent: int = 2) -> str:
        return json.dumps(self.to_dict(), indent=indent)


def _detect_moving_ball_fallback(
    frames: list[tuple[int, float, np.ndarray]],
) -> list[tuple[int, float, Detection | None]]:
    """Lightweight motion-blob fallback when YOLO misses blurred fast balls on fixed tripod footage."""
    if len(frames) < 3:
        return [(idx, ts, None) for idx, ts, _ in frames]

    observations: list[tuple[int, float, Detection | None]] = [(frames[0][0], frames[0][1], None)]
    prev_gray = cv2.cvtColor(frames[0][2], cv2.COLOR_BGR2GRAY)
    prev_gray = cv2.GaussianBlur(prev_gray, (5, 5), 0)
    prev_center: tuple[float, float] | None = None

    h, w = prev_gray.shape[:2]
    frame_area = float(h * w)
    min_area = max(12.0, frame_area * 0.00003)
    max_area = frame_area * 0.008

    for frame_idx, ts, frame in frames[1:]:
        gray = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
        gray = cv2.GaussianBlur(gray, (5, 5), 0)
        diff = cv2.absdiff(prev_gray, gray)
        prev_gray = gray

        _, thresh = cv2.threshold(diff, 28, 255, cv2.THRESH_BINARY)
        # Skip frames with global camera shake (>15% pixels moving)
        if float(np.count_nonzero(thresh)) / frame_area > 0.15:
            observations.append((frame_idx, ts, None))
            continue

        kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3))
        thresh = cv2.morphologyEx(thresh, cv2.MORPH_OPEN, kernel)
        thresh = cv2.dilate(thresh, kernel, iterations=1)

        contours, _ = cv2.findContours(thresh, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
        candidates: list[Detection] = []
        for cnt in contours:
            area = cv2.contourArea(cnt)
            if not (min_area <= area <= max_area):
                continue
            x, y, bw, bh = cv2.boundingRect(cnt)
            if bw <= 0 or bh <= 0:
                continue
            ar = bw / float(bh)
            if not (0.45 <= ar <= 2.2):
                continue
            # Circularity / fill compactness check
            fill = area / float(bw * bh)
            if fill < 0.35:
                continue
            conf = min(0.75, 0.35 + 0.4 * fill)
            candidates.append(
                Detection(
                    label="cricketBall",
                    class_id=0,
                    confidence=conf,
                    bbox=BoundingBox(float(x), float(y), float(x + bw), float(y + bh)),
                    source_model="motion_fallback",
                )
            )

        selected = BallDetector.select_primary_ball(candidates, prev_center=prev_center, max_jump_px=220.0)
        if selected is not None:
            prev_center = selected.bbox.center
        observations.append((frame_idx, ts, selected))

    return observations


def _render_annotated_video(
    frames: list[tuple[int, float, np.ndarray]],
    frame_results: list[FrameResult],
    tracked: list[TrackedPoint],
    metrics: DeliveryMetrics | None,
    impact_verdict: str,
    fps: float,
    output_path: Path,
) -> str:
    """Render trajectory trail, bounce ring, bat/pad boxes, and telemetry HUD to MP4."""
    h, w = frames[0][2].shape[:2]
    output_path.parent.mkdir(parents=True, exist_ok=True)
    writer = cv2.VideoWriter(
        str(output_path),
        cv2.VideoWriter_fourcc(*"mp4v"),
        fps if fps > 0 else 30.0,
        (w, h),
    )
    if not writer.isOpened():
        raise RuntimeError(f"Could not open VideoWriter for {output_path}")

    tracked_by_frame = {pt.frame_idx: pt for pt in tracked}
    bounce_frame = metrics.bounce_frame if metrics else None
    trail: list[tuple[int, int]] = []
    bounce_pixel: tuple[int, int] | None = None

    try:
        for (frame_idx, _, frame), res in zip(frames, frame_results):
            annotated = UnifiedCricketDetector.annotate_frame(frame, res, trail_points=trail)
            pt = tracked_by_frame.get(frame_idx)
            if pt is not None:
                px_pt = (int(round(pt.pixel_x)), int(round(pt.pixel_y)))
                trail.append(px_pt)
                if len(trail) > 40:
                    trail.pop(0)

                dot_color = (0, 200, 255) if pt.is_interpolated else (68, 68, 239)
                cv2.circle(annotated, px_pt, 6, dot_color, -1, cv2.LINE_AA)
                if bounce_frame is not None and frame_idx == bounce_frame:
                    bounce_pixel = px_pt

            if bounce_pixel is not None:
                cv2.circle(annotated, bounce_pixel, 14, (16, 185, 129), 2, cv2.LINE_AA)
                cv2.putText(
                    annotated,
                    "BOUNCE",
                    (bounce_pixel[0] + 16, max(bounce_pixel[1] - 6, 20)),
                    cv2.FONT_HERSHEY_SIMPLEX,
                    0.5,
                    (16, 185, 129),
                    2,
                    cv2.LINE_AA,
                )

            if metrics is not None:
                speed_str = f"{metrics.speed_kmh:.1f} km/h" if metrics.speed_kmh is not None else "Speed N/A"
                summary_bar = f"{speed_str} | {metrics.length} | {metrics.line}"
                if impact_verdict != "no_impact":
                    summary_bar += f" | {impact_verdict.upper()}"
                cv2.putText(
                    annotated,
                    summary_bar,
                    (16, h - 18),
                    cv2.FONT_HERSHEY_SIMPLEX,
                    0.6,
                    (16, 230, 140),
                    2,
                    cv2.LINE_AA,
                )

            writer.write(annotated)
    finally:
        writer.release()

    return str(output_path)


def analyze_delivery_video(
    video_path: str | Path,
    annotated_output_path: str | Path | None = None,
    json_output_path: str | Path | None = None,
    ball_weights: str | Path | None = None,
    bat_pad_weights: str | Path | None = None,
    ball_conf: float = 0.25,
    bat_pad_conf: float = 0.40,
    enable_motion_fallback: bool = True,
    max_frames: int | None = None,
    unified_detector: UnifiedCricketDetector | None = None,
) -> VideoAnalysisResult:
    """Run full ball detection, Kalman tracking, pitch calibration, and metrics extraction."""
    frames: list[tuple[int, float, np.ndarray]] = []
    with VideoReader(video_path, max_frames=max_frames) as reader:
        meta = reader.metadata
        for item in reader.frames():
            frames.append(item)

    if not frames:
        return VideoAnalysisResult(
            ball_detected=False,
            speed=None,
            distance=None,
            delivery_time=None,
            swing_angle=None,
            line=None,
            length=None,
            pitch_location=None,
            pitch_x=None,
            pitch_y=None,
            bounce_frame=None,
            ball_detected_frames=0,
            frames_processed=0,
            detection_method="none",
            impact_verdict="no_impact",
            message="Video contained no readable frames.",
        )

    if unified_detector is None:
        ball_det = BallDetector(weights_path=ball_weights, allow_coco_fallback=True)
        bat_pad_det = BatPadDetector(weights_path=bat_pad_weights) if bat_pad_weights else None
        unified_detector = UnifiedCricketDetector(ball_detector=ball_det, bat_pad_detector=bat_pad_det)

    frame_results: list[FrameResult] = []
    prev_center: tuple[float, float] | None = None
    for frame_idx, ts, frame in frames:
        res = unified_detector.process_frame(
            frame=frame,
            frame_idx=frame_idx,
            timestamp_sec=ts,
            ball_conf=ball_conf,
            bat_pad_conf=bat_pad_conf,
            prev_ball_center=prev_center,
        )
        if res.ball is not None:
            prev_center = res.ball.bbox.center
        frame_results.append(res)

    observations: list[tuple[int, float, Detection | None]] = [
        (r.frame_idx, r.timestamp_sec, r.ball) for r in frame_results
    ]
    yolo_ball_count = sum(1 for _, _, det in observations if det is not None)
    detection_method = f"yolo_{unified_detector.ball_detector.mode}"

    if yolo_ball_count < 3 and enable_motion_fallback:
        motion_obs = _detect_moving_ball_fallback(frames)
        motion_count = sum(1 for _, _, det in motion_obs if det is not None)
        if motion_count >= 3 and motion_count > yolo_ball_count:
            observations = motion_obs
            detection_method = "motion_fallback"
            for r, (_, _, m_det) in zip(frame_results, motion_obs):
                if r.ball is None and m_det is not None:
                    r.ball = m_det

    tracker = BallTracker()
    tracked = tracker.track(observations)
    bounce_frame = tracker.detect_bounce_frame(tracked)

    verdict, _, _, _ = unified_detector.impact_analyzer.analyze_sequence(frame_results)
    detected_frames = sum(1 for _, _, det in observations if det is not None)

    if len(tracked) < 2 or detected_frames < 2:
        out_path_str = None
        if annotated_output_path is not None:
            out_path_str = _render_annotated_video(
                frames, frame_results, tracked, None, verdict, meta.fps, Path(annotated_output_path)
            )
        result = VideoAnalysisResult(
            ball_detected=False,
            speed=None,
            distance=None,
            delivery_time=None,
            swing_angle=None,
            line=None,
            length=None,
            pitch_location=None,
            pitch_x=None,
            pitch_y=None,
            bounce_frame=None,
            ball_detected_frames=detected_frames,
            frames_processed=len(frames),
            detection_method="none",
            impact_verdict=verdict,
            annotated_video_path=out_path_str,
            trajectory_points=[],
            message="No moving cricket ball detected in video. Ensure camera is steady on the pitch and retry, or enter measurements manually.",
        )
    else:
        calibrator = PitchCalibrator.from_frame_size(meta.width, meta.height)
        calc = DeliveryMetricsCalculator(calibrator)
        metrics = calc.calculate(tracked, bounce_frame=bounce_frame)
        out_path_str = None
        if annotated_output_path is not None:
            out_path_str = _render_annotated_video(
                frames, frame_results, tracked, metrics, verdict, meta.fps, Path(annotated_output_path)
            )
        result = VideoAnalysisResult(
            ball_detected=True,
            speed=metrics.speed_kmh if metrics else None,
            distance=metrics.distance_m if metrics else None,
            delivery_time=metrics.delivery_time_s if metrics else None,
            swing_angle=metrics.swing_angle_deg if metrics else None,
            line=metrics.line if metrics else None,
            length=metrics.length if metrics else None,
            pitch_location=metrics.pitch_location if metrics else None,
            pitch_x=metrics.pitch_x if metrics else None,
            pitch_y=metrics.pitch_y if metrics else None,
            bounce_frame=metrics.bounce_frame if metrics else None,
            ball_detected_frames=detected_frames,
            frames_processed=len(frames),
            detection_method=detection_method,
            impact_verdict=verdict,
            annotated_video_path=out_path_str,
            trajectory_points=[p.to_dict() for p in tracked[:120]],
            message=f"Ball tracked across {detected_frames}/{len(frames)} frames via {detection_method}.",
        )

    if json_output_path is not None:
        jp = Path(json_output_path)
        jp.parent.mkdir(parents=True, exist_ok=True)
        jp.write_text(result.to_json(), encoding="utf-8")

    return result


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="CrickSense Automated Video Ball Tracking & Metrics Pipeline")
    parser.add_argument("--source", required=True, help="Input delivery video (.mp4)")
    parser.add_argument("--output", default=None, help="Optional annotated output video path (.mp4)")
    parser.add_argument("--json-out", default=None, help="Optional JSON metrics output path")
    parser.add_argument("--ball-weights", default=None, help="Optional custom ball detector .pt path")
    parser.add_argument("--bat-pad-weights", default=None, help="Optional bat/pad detector .pt path")
    parser.add_argument("--ball-conf", type=float, default=0.25)
    parser.add_argument("--bat-pad-conf", type=float, default=0.40)
    parser.add_argument("--max-frames", type=int, default=None)
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    res = analyze_delivery_video(
        video_path=args.source,
        annotated_output_path=args.output,
        json_output_path=args.json_out,
        ball_weights=args.ball_weights,
        bat_pad_weights=args.bat_pad_weights,
        ball_conf=args.ball_conf,
        bat_pad_conf=args.bat_pad_conf,
        max_frames=args.max_frames,
    )
    print(res.to_json())


if __name__ == "__main__":
    main()
