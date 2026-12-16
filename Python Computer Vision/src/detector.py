"""Unified YOLO object detection and bat/pad impact analysis for CrickSense."""

from __future__ import annotations

import logging
import math
from pathlib import Path
from typing import Any, Sequence

import cv2
import numpy as np

from .schemas import (
    BoundingBox,
    Detection,
    DetectionSummary,
    FrameResult,
    ImpactEvent,
)
from .video_reader import VideoReader

logger = logging.getLogger(__name__)

REPO_ROOT = Path(__file__).resolve().parents[2]
YOLO_MODELS_DIR = REPO_ROOT / "YOLO Models"

CUSTOM_BALL_CANDIDATE_NAMES = ("ball_detector.pt", "ball_yolo26s.pt", "ball_yolov8s.pt", "best.pt")
DEFAULT_BAT_PAD_WEIGHTS = YOLO_MODELS_DIR / "bat_pad_yolo26s.pt"
COCO_SPORTS_BALL_CLASS_ID = 32


def resolve_ball_weights(explicit_path: str | Path | None = None) -> Path | None:
    """Locate custom trained cricket ball weights if present in YOLO Models/."""
    if explicit_path is not None:
        candidate = Path(explicit_path)
        if not candidate.exists():
            raise FileNotFoundError(f"Ball detector weights not found: {candidate}")
        return candidate

    for name in CUSTOM_BALL_CANDIDATE_NAMES:
        candidate = YOLO_MODELS_DIR / name
        if candidate.exists():
            return candidate
    return None


def _extract_detections(
    result: Any,
    model_names: dict[int, str],
    source_model: str,
    allowed_class_ids: set[int] | None = None,
) -> list[Detection]:
    """Convert an Ultralytics Result into typed Detection objects."""
    detections: list[Detection] = []
    boxes = getattr(result, "boxes", None)
    if boxes is None:
        return detections

    for box in boxes:
        cls_id = int(box.cls[0])
        if allowed_class_ids is not None and cls_id not in allowed_class_ids:
            continue

        x1, y1, x2, y2 = (float(v) for v in box.xyxy[0])
        conf = float(box.conf[0])
        label = str(model_names.get(cls_id, cls_id))
        detections.append(
            Detection(
                label=label,
                class_id=cls_id,
                confidence=conf,
                bbox=BoundingBox(x1=x1, y1=y1, x2=x2, y2=y2),
                source_model=source_model,
            )
        )
    return detections


class BallDetector:
    """Detects the cricket ball in video frames with geometric false-positive filtering."""

    def __init__(
        self,
        weights_path: str | Path | None = None,
        allow_coco_fallback: bool = True,
        fallback_weights: str = "yolov8n.pt",
        min_aspect_ratio: float = 0.4,
        max_aspect_ratio: float = 2.5,
        min_area_ratio: float = 0.00001,
        max_area_ratio: float = 0.05,
        model_instance: Any | None = None,
    ) -> None:
        self.min_aspect_ratio = min_aspect_ratio
        self.max_aspect_ratio = max_aspect_ratio
        self.min_area_ratio = min_area_ratio
        self.max_area_ratio = max_area_ratio

        if model_instance is not None:
            self.model = model_instance
            self.mode = "injected"
            self._allowed_class_ids: set[int] | None = None
            return

        resolved = resolve_ball_weights(weights_path)
        if resolved is not None:
            from ultralytics import YOLO

            self.model = YOLO(str(resolved))
            self.mode = "custom"
            self._allowed_class_ids = None
            return

        if not allow_coco_fallback:
            raise FileNotFoundError(
                "Custom cricket ball weights not found in 'YOLO Models/'. "
                "Train the model using 'Python Computer Vision/training/train_ball_detector.py' "
                "or 'CrickSense_Ball_Training_Colab.ipynb' and save as 'YOLO Models/ball_detector.pt'."
            )

        from ultralytics import YOLO

        logger.warning(
            "Custom ball weights not found in 'YOLO Models/ball_detector.pt'. "
            "Falling back to '%s' filtered to COCO class 'sports ball' (id=32). "
            "Train custom weights for reliable high-speed cricket ball recall.",
            fallback_weights,
        )
        self.model = YOLO(fallback_weights)
        self.mode = "coco_fallback"
        self._allowed_class_ids = {COCO_SPORTS_BALL_CLASS_ID}

    def filter_candidates(
        self,
        detections: Sequence[Detection],
        frame_shape: tuple[int, int],
    ) -> list[Detection]:
        """Reject detections whose aspect ratio or frame area cannot be a cricket ball."""
        frame_h, frame_w = frame_shape
        frame_area = float(frame_h * frame_w)
        if frame_area <= 0:
            return []

        valid: list[Detection] = []
        for det in detections:
            ar = det.bbox.aspect_ratio
            area_ratio = det.bbox.area / frame_area
            if not (self.min_aspect_ratio <= ar <= self.max_aspect_ratio):
                continue
            if not (self.min_area_ratio <= area_ratio <= self.max_area_ratio):
                continue
            valid.append(det)

        valid.sort(key=lambda d: d.confidence, reverse=True)
        return valid

    def detect_frame(
        self,
        frame: np.ndarray,
        conf_threshold: float = 0.25,
    ) -> list[Detection]:
        """Run ball detection on a single BGR frame and return filtered candidates."""
        result = self.model(frame, conf=conf_threshold, verbose=False)[0]
        raw = _extract_detections(
            result=result,
            model_names=getattr(self.model, "names", {0: "cricketBall"}),
            source_model=f"ball:{self.mode}",
            allowed_class_ids=self._allowed_class_ids,
        )
        return self.filter_candidates(raw, frame.shape[:2])

    @staticmethod
    def select_primary_ball(
        candidates: Sequence[Detection],
        prev_center: tuple[float, float] | None = None,
        max_jump_px: float = 250.0,
    ) -> Detection | None:
        """Select the most plausible ball candidate, preferring continuity if prev_center is set."""
        if not candidates:
            return None
        if prev_center is None or len(candidates) == 1:
            return candidates[0]

        px, py = prev_center
        best_det = candidates[0]
        best_score = -1.0

        for det in candidates:
            cx, cy = det.bbox.center
            dist = math.hypot(cx - px, cy - py)
            proximity_bonus = max(0.0, 1.0 - (dist / max_jump_px))
            score = (0.65 * det.confidence) + (0.35 * proximity_bonus)
            if score > best_score:
                best_score = score
                best_det = det

        return best_det


class BatPadDetector:
    """Detects batsman bat and leg pads using Nadeem's trained YOLO26s weights."""

    def __init__(
        self,
        weights_path: str | Path | None = None,
        model_instance: Any | None = None,
    ) -> None:
        if model_instance is not None:
            self.model = model_instance
            self.weights_path = Path("injected")
            return

        resolved = Path(weights_path) if weights_path else DEFAULT_BAT_PAD_WEIGHTS
        if not resolved.exists():
            raise FileNotFoundError(
                f"Bat/Pad weights not found at '{resolved}'. "
                "Expected 'YOLO Models/bat_pad_yolo26s.pt'."
            )

        from ultralytics import YOLO

        self.weights_path = resolved
        self.model = YOLO(str(resolved))

    def detect_frame(
        self,
        frame: np.ndarray,
        conf_threshold: float = 0.40,
    ) -> tuple[list[Detection], list[Detection]]:
        """Return `(bats, pads)` detected in the given BGR frame."""
        result = self.model(frame, conf=conf_threshold, verbose=False)[0]
        detections = _extract_detections(
            result=result,
            model_names=getattr(self.model, "names", {0: "bat", 1: "pad"}),
            source_model="bat_pad_yolo26s",
        )

        bats = [d for d in detections if d.label.lower() == "bat"]
        pads = [d for d in detections if d.label.lower() == "pad"]
        bats.sort(key=lambda d: d.confidence, reverse=True)
        pads.sort(key=lambda d: d.confidence, reverse=True)
        return bats, pads


class ImpactAnalyzer:
    """Analyzes spatial proximity between the ball, bat, and pad for LBW/edge detection."""

    def __init__(self, min_proximity_px: float = 15.0, ball_scale_factor: float = 0.75) -> None:
        self.min_proximity_px = min_proximity_px
        self.ball_scale_factor = ball_scale_factor

    @staticmethod
    def box_iou(a: BoundingBox, b: BoundingBox) -> float:
        """Compute Intersection-over-Union between two bounding boxes."""
        inter_x1 = max(a.x1, b.x1)
        inter_y1 = max(a.y1, b.y1)
        inter_x2 = min(a.x2, b.x2)
        inter_y2 = min(a.y2, b.y2)

        inter_w = max(0.0, inter_x2 - inter_x1)
        inter_h = max(0.0, inter_y2 - inter_y1)
        inter_area = inter_w * inter_h
        if inter_area <= 0:
            return 0.0

        union_area = a.area + b.area - inter_area
        return inter_area / union_area if union_area > 0 else 0.0

    @staticmethod
    def box_edge_distance(a: BoundingBox, b: BoundingBox) -> float:
        """Compute minimum Euclidean distance between two axis-aligned boxes (0 if overlapping)."""
        dx = max(0.0, a.x1 - b.x2, b.x1 - a.x2)
        dy = max(0.0, a.y1 - b.y2, b.y1 - a.y2)
        return math.hypot(dx, dy)

    def _closest_contact(
        self,
        ball_box: BoundingBox,
        targets: Sequence[Detection],
    ) -> tuple[Detection, float, float] | None:
        threshold = max(self.min_proximity_px, ball_box.diagonal * self.ball_scale_factor)
        best: tuple[Detection, float, float] | None = None

        for target in targets:
            dist = self.box_edge_distance(ball_box, target.bbox)
            iou = self.box_iou(ball_box, target.bbox)
            if dist <= threshold or iou > 0.0:
                if best is None or dist < best[1]:
                    best = (target, dist, iou)
        return best

    def analyze_frame(self, frame_result: FrameResult) -> ImpactEvent | None:
        """Check whether the ball contacts a bat or pad in a single frame."""
        if frame_result.ball is None:
            return None

        ball_box = frame_result.ball.bbox
        bat_hit = self._closest_contact(ball_box, frame_result.bats)
        pad_hit = self._closest_contact(ball_box, frame_result.pads)

        if bat_hit and pad_hit:
            # Both within proximity threshold on the same frame
            target, dist, iou = bat_hit if bat_hit[1] <= pad_hit[1] else pad_hit
            return ImpactEvent(
                frame_idx=frame_result.frame_idx,
                timestamp_sec=frame_result.timestamp_sec,
                impact_type="bat_and_pad",
                ball_bbox=ball_box,
                target_bbox=target.bbox,
                min_distance_px=dist,
                iou=iou,
            )

        if bat_hit:
            target, dist, iou = bat_hit
            return ImpactEvent(
                frame_idx=frame_result.frame_idx,
                timestamp_sec=frame_result.timestamp_sec,
                impact_type="bat",
                ball_bbox=ball_box,
                target_bbox=target.bbox,
                min_distance_px=dist,
                iou=iou,
            )

        if pad_hit:
            target, dist, iou = pad_hit
            return ImpactEvent(
                frame_idx=frame_result.frame_idx,
                timestamp_sec=frame_result.timestamp_sec,
                impact_type="pad",
                ball_bbox=ball_box,
                target_bbox=target.bbox,
                min_distance_px=dist,
                iou=iou,
            )

        return None

    def analyze_sequence(
        self,
        frame_results: Sequence[FrameResult],
    ) -> tuple[str, int | None, int | None, list[ImpactEvent]]:
        """Evaluate all frames in chronological order and return impact verdict."""
        events: list[ImpactEvent] = []
        first_bat_frame: int | None = None
        first_pad_frame: int | None = None

        for frame_res in frame_results:
            event = self.analyze_frame(frame_res)
            if event is None:
                continue
            events.append(event)

            if event.impact_type in ("bat", "bat_and_pad") and first_bat_frame is None:
                first_bat_frame = event.frame_idx
            if event.impact_type in ("pad", "bat_and_pad") and first_pad_frame is None:
                first_pad_frame = event.frame_idx

        if first_bat_frame is None and first_pad_frame is None:
            return "no_impact", None, None, events
        if first_pad_frame is not None and (first_bat_frame is None or first_pad_frame < first_bat_frame):
            return "pad_first", first_bat_frame, first_pad_frame, events
        if first_bat_frame is not None and (first_pad_frame is None or first_bat_frame < first_pad_frame):
            return "bat_first", first_bat_frame, first_pad_frame, events
        return "bat_and_pad", first_bat_frame, first_pad_frame, events


class UnifiedCricketDetector:
    """Runs ball detection, bat/pad detection, impact analysis, and frame annotation together."""

    # BGR colors matching CrickSense UI palette
    COLOR_BALL = (68, 68, 239)  # Cricket Red #EF4444
    COLOR_BAT = (129, 185, 16)  # Primary Green #10B981
    COLOR_PAD = (11, 158, 245)  # Speed Gold #F59E0B

    def __init__(
        self,
        ball_detector: BallDetector | None = None,
        bat_pad_detector: BatPadDetector | None = None,
        impact_analyzer: ImpactAnalyzer | None = None,
        enable_bat_pad: bool = True,
    ) -> None:
        self.ball_detector = ball_detector or BallDetector()
        if bat_pad_detector is not None:
            self.bat_pad_detector: BatPadDetector | None = bat_pad_detector
        elif enable_bat_pad and DEFAULT_BAT_PAD_WEIGHTS.exists():
            self.bat_pad_detector = BatPadDetector()
        else:
            self.bat_pad_detector = None
            if enable_bat_pad:
                logger.warning("Bat/pad weights missing at %s; running ball-only detection.", DEFAULT_BAT_PAD_WEIGHTS)

        self.impact_analyzer = impact_analyzer or ImpactAnalyzer()

    def process_frame(
        self,
        frame: np.ndarray,
        frame_idx: int,
        timestamp_sec: float,
        ball_conf: float = 0.25,
        bat_pad_conf: float = 0.40,
        prev_ball_center: tuple[float, float] | None = None,
    ) -> FrameResult:
        """Detect ball, bats, and pads on a single frame."""
        candidates = self.ball_detector.detect_frame(frame, conf_threshold=ball_conf)
        primary_ball = BallDetector.select_primary_ball(candidates, prev_center=prev_ball_center)

        bats: list[Detection] = []
        pads: list[Detection] = []
        if self.bat_pad_detector is not None:
            bats, pads = self.bat_pad_detector.detect_frame(frame, conf_threshold=bat_pad_conf)

        return FrameResult(
            frame_idx=frame_idx,
            timestamp_sec=timestamp_sec,
            ball=primary_ball,
            ball_candidates=candidates,
            bats=bats,
            pads=pads,
        )

    @classmethod
    def _draw_detection(cls, canvas: np.ndarray, det: Detection, color: tuple[int, int, int]) -> None:
        x1, y1, x2, y2 = (int(round(det.bbox.x1)), int(round(det.bbox.y1)), int(round(det.bbox.x2)), int(round(det.bbox.y2)))
        cv2.rectangle(canvas, (x1, y1), (x2, y2), color, 2)
        label = f"{det.label} {det.confidence:.2f}"
        cv2.putText(
            canvas,
            label,
            (x1, max(y1 - 8, 18)),
            cv2.FONT_HERSHEY_SIMPLEX,
            0.55,
            color,
            2,
            cv2.LINE_AA,
        )

    @classmethod
    def annotate_frame(
        cls,
        frame: np.ndarray,
        frame_result: FrameResult,
        trail_points: Sequence[tuple[int, int]] = (),
        impact_event: ImpactEvent | None = None,
    ) -> np.ndarray:
        """Render bounding boxes, ball trail, and HUD status onto a copy of the frame."""
        annotated = frame.copy()

        for bat in frame_result.bats:
            cls._draw_detection(annotated, bat, cls.COLOR_BAT)
        for pad in frame_result.pads:
            cls._draw_detection(annotated, pad, cls.COLOR_PAD)

        if len(trail_points) >= 2:
            for i in range(1, len(trail_points)):
                thickness = max(1, int(1 + 3 * (i / len(trail_points))))
                cv2.line(annotated, trail_points[i - 1], trail_points[i], cls.COLOR_BALL, thickness, cv2.LINE_AA)

        if frame_result.ball is not None:
            cls._draw_detection(annotated, frame_result.ball, cls.COLOR_BALL)
            cx, cy = frame_result.ball.bbox.center
            cv2.circle(annotated, (int(round(cx)), int(round(cy))), 4, (255, 255, 255), -1)

        hud_text = f"Frame {frame_result.frame_idx} | t={frame_result.timestamp_sec:.2f}s"
        if impact_event is not None:
            tag = "LBW CHECK: PAD" if impact_event.impact_type == "pad" else f"IMPACT: {impact_event.impact_type.upper()}"
            hud_text += f" | {tag}"
        cv2.putText(annotated, hud_text, (16, 30), cv2.FONT_HERSHEY_SIMPLEX, 0.7, (255, 255, 255), 2, cv2.LINE_AA)

        return annotated

    def process_video(
        self,
        source: str | int | Path,
        output_video_path: str | Path | None = None,
        json_output_path: str | Path | None = None,
        ball_conf: float = 0.25,
        bat_pad_conf: float = 0.40,
        max_frames: int | None = None,
        stride: int = 1,
        show: bool = False,
    ) -> DetectionSummary:
        """Process a complete video stream, optionally saving annotated video and JSON telemetry."""
        frame_results: list[FrameResult] = []
        trail_points: list[tuple[int, int]] = []
        prev_ball_center: tuple[float, float] | None = None
        writer: cv2.VideoWriter | None = None

        with VideoReader(source, max_frames=max_frames, stride=stride) as reader:
            meta = reader.metadata

            if output_video_path is not None:
                out_path = Path(output_video_path)
                out_path.parent.mkdir(parents=True, exist_ok=True)
                writer = cv2.VideoWriter(
                    str(out_path),
                    cv2.VideoWriter_fourcc(*"mp4v"),
                    meta.fps,
                    (meta.width, meta.height),
                )

            try:
                for frame_idx, timestamp_sec, frame in reader.frames():
                    res = self.process_frame(
                        frame=frame,
                        frame_idx=frame_idx,
                        timestamp_sec=timestamp_sec,
                        ball_conf=ball_conf,
                        bat_pad_conf=bat_pad_conf,
                        prev_ball_center=prev_ball_center,
                    )
                    frame_results.append(res)

                    if res.ball is not None:
                        cx, cy = res.ball.bbox.center
                        prev_ball_center = (cx, cy)
                        trail_points.append((int(round(cx)), int(round(cy))))
                        if len(trail_points) > 25:
                            trail_points.pop(0)

                    impact = self.impact_analyzer.analyze_frame(res)

                    if writer is not None or show:
                        annotated = self.annotate_frame(frame, res, trail_points, impact)
                        if writer is not None:
                            writer.write(annotated)
                        if show:
                            cv2.imshow("CrickSense Unified Detection", annotated)
                            if cv2.waitKey(1) & 0xFF == ord("q"):
                                break
            finally:
                if writer is not None:
                    writer.release()
                if show:
                    cv2.destroyAllWindows()

        verdict, first_bat, first_pad, events = self.impact_analyzer.analyze_sequence(frame_results)
        ball_frames = sum(1 for f in frame_results if f.ball is not None)

        summary = DetectionSummary(
            metadata=meta,
            ball_model_mode=self.ball_detector.mode,
            bat_pad_model_loaded=self.bat_pad_detector is not None,
            frames_processed=len(frame_results),
            ball_detected_frames=ball_frames,
            impact_verdict=verdict,
            first_bat_impact_frame=first_bat,
            first_pad_impact_frame=first_pad,
            impact_events=events,
            frames=frame_results,
        )

        if json_output_path is not None:
            json_path = Path(json_output_path)
            json_path.parent.mkdir(parents=True, exist_ok=True)
            json_path.write_text(summary.to_json(), encoding="utf-8")

        return summary
