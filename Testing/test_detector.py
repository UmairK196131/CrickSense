"""Unit and integration tests for CrickSense unified ball, bat, and pad detection."""

from __future__ import annotations

import json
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

from src.detector import (  # noqa: E402
    DEFAULT_BAT_PAD_WEIGHTS,
    BallDetector,
    BatPadDetector,
    ImpactAnalyzer,
    UnifiedCricketDetector,
)
from src.schemas import BoundingBox, Detection, FrameResult  # noqa: E402
from src.video_reader import VideoReader  # noqa: E402
from training.train_ball_detector import verify_dataset  # noqa: E402


def _make_box_tensor(boxes_xyxy: list[list[float]], classes: list[int], confs: list[float]):
    """Build lightweight fake Ultralytics Boxes iterable for unit testing."""
    items = []
    for xyxy, cls_id, conf in zip(boxes_xyxy, classes, confs):
        items.append(SimpleNamespace(xyxy=[xyxy], cls=[cls_id], conf=[conf]))
    return items


class _FakeModel:
    def __init__(self, names: dict[int, str], per_call_outputs: list[tuple[list[list[float]], list[int], list[float]]]):
        self.names = names
        self._outputs = list(per_call_outputs)
        self._idx = 0

    def __call__(self, frame, conf=0.25, verbose=False):
        if self._idx < len(self._outputs):
            xyxy, classes, confs = self._outputs[self._idx]
            self._idx += 1
        else:
            xyxy, classes, confs = [], [], []
        boxes = _make_box_tensor(xyxy, classes, confs)
        return [SimpleNamespace(boxes=boxes)]


def _write_synthetic_video(path: Path, num_frames: int = 10, width: int = 320, height: int = 240, fps: float = 30.0) -> None:
    writer = cv2.VideoWriter(str(path), cv2.VideoWriter_fourcc(*"mp4v"), fps, (width, height))
    assert writer.isOpened()
    for i in range(num_frames):
        frame = np.zeros((height, width, 3), dtype=np.uint8)
        cv2.circle(frame, (40 + i * 20, 120), 8, (0, 0, 220), -1)
        writer.write(frame)
    writer.release()


def test_video_reader_reads_metadata_and_frames(tmp_path: Path) -> None:
    video_path = tmp_path / "sample.mp4"
    _write_synthetic_video(video_path, num_frames=8, width=320, height=240, fps=30.0)

    with VideoReader(video_path, stride=2, max_frames=3) as reader:
        meta = reader.metadata
        assert meta.width == 320
        assert meta.height == 240
        assert meta.fps == 30.0
        frames = list(reader.frames())

    assert len(frames) == 3
    assert [f[0] for f in frames] == [0, 2, 4]
    assert frames[1][1] == pytest.approx(2 / 30.0, rel=1e-3)


def test_video_reader_raises_for_missing_source(tmp_path: Path) -> None:
    with pytest.raises(FileNotFoundError):
        VideoReader(tmp_path / "does_not_exist.mp4")


def test_ball_detector_filters_false_positives_and_selects_continuous_track() -> None:
    fake_model = _FakeModel(
        names={0: "cricketBall"},
        per_call_outputs=[
            (
                [
                    [10, 10, 250, 200],  # way too big (>5% frame area) -> reject
                    [50, 50, 55, 130],   # aspect ratio 5/80 = 0.0625 -> reject
                    [100, 100, 118, 118],  # valid ball (conf 0.65)
                    [220, 100, 236, 116],  # valid decoy ball (conf 0.85)
                ],
                [0, 0, 0, 0],
                [0.95, 0.90, 0.65, 0.85],
            )
        ],
    )
    detector = BallDetector(model_instance=fake_model)
    dummy_frame = np.zeros((480, 640, 3), dtype=np.uint8)

    candidates = detector.detect_frame(dummy_frame, conf_threshold=0.25)
    assert len(candidates) == 2
    assert candidates[0].confidence == pytest.approx(0.85)

    # Without previous center, highest confidence wins
    assert detector.select_primary_ball(candidates).confidence == pytest.approx(0.85)
    # With previous center near (95, 105), continuous ball (109, 109) wins over distant higher-conf decoy
    selected = detector.select_primary_ball(candidates, prev_center=(95.0, 105.0))
    assert selected is not None
    assert selected.bbox.center == pytest.approx((109.0, 109.0))


def test_ball_detector_requires_weights_when_fallback_disabled(tmp_path: Path) -> None:
    with pytest.raises(FileNotFoundError):
        BallDetector(weights_path=tmp_path / "missing.pt", allow_coco_fallback=False)


def test_real_bat_pad_yolo26s_weights_load_and_infer() -> None:
    assert DEFAULT_BAT_PAD_WEIGHTS.exists(), f"Missing trained weights at {DEFAULT_BAT_PAD_WEIGHTS}"
    detector = BatPadDetector(weights_path=DEFAULT_BAT_PAD_WEIGHTS)
    assert set(detector.model.names.values()) == {"bat", "pad"}

    blank = np.zeros((480, 640, 3), dtype=np.uint8)
    bats, pads = detector.detect_frame(blank, conf_threshold=0.5)
    assert isinstance(bats, list)
    assert isinstance(pads, list)


def test_impact_analyzer_pad_first_and_bat_first() -> None:
    analyzer = ImpactAnalyzer(min_proximity_px=15.0)
    bat = Detection("bat", 0, 0.9, BoundingBox(200, 100, 230, 260))
    pad = Detection("pad", 1, 0.9, BoundingBox(150, 200, 190, 340))

    # Sequence 1: ball hits pad on frame 2 before bat on frame 4 -> pad_first (LBW check)
    seq_pad_first = [
        FrameResult(0, 0.0, ball=Detection("cricketBall", 0, 0.9, BoundingBox(40, 220, 56, 236)), bats=[bat], pads=[pad]),
        FrameResult(2, 0.067, ball=Detection("cricketBall", 0, 0.9, BoundingBox(155, 225, 171, 241)), bats=[bat], pads=[pad]),
        FrameResult(4, 0.133, ball=Detection("cricketBall", 0, 0.9, BoundingBox(205, 225, 221, 241)), bats=[bat], pads=[pad]),
    ]
    verdict, first_bat, first_pad, events = analyzer.analyze_sequence(seq_pad_first)
    assert verdict == "pad_first"
    assert first_pad == 2
    assert first_bat == 4
    assert len(events) == 2

    # Sequence 2: ball hits bat on frame 1 and never hits pad -> bat_first
    seq_bat_first = [
        FrameResult(1, 0.033, ball=Detection("cricketBall", 0, 0.9, BoundingBox(205, 150, 221, 166)), bats=[bat], pads=[pad]),
    ]
    verdict2, first_bat2, first_pad2, _ = analyzer.analyze_sequence(seq_bat_first)
    assert verdict2 == "bat_first"
    assert first_bat2 == 1
    assert first_pad2 is None

    # Sequence 3: ball far away -> no_impact
    seq_miss = [
        FrameResult(0, 0.0, ball=Detection("cricketBall", 0, 0.9, BoundingBox(10, 10, 24, 24)), bats=[bat], pads=[pad]),
    ]
    verdict3, _, _, events3 = analyzer.analyze_sequence(seq_miss)
    assert verdict3 == "no_impact"
    assert events3 == []


def test_unified_detector_process_video_outputs_video_and_json(tmp_path: Path) -> None:
    video_path = tmp_path / "delivery.mp4"
    _write_synthetic_video(video_path, num_frames=5, width=320, height=240, fps=30.0)

    fake_ball = BallDetector(
        model_instance=_FakeModel(
            names={0: "cricketBall"},
            per_call_outputs=[
                ([[50, 120, 64, 134]], [0], [0.91]),
                ([[95, 130, 109, 144]], [0], [0.89]),
                ([[125, 145, 139, 159]], [0], [0.92]),  # approaching pad (31px away)
                ([[175, 175, 189, 189]], [0], [0.88]),  # overlaps pad
                ([[210, 170, 224, 184]], [0], [0.87]),
            ],
        )
    )
    fake_bat_pad = BatPadDetector(
        model_instance=_FakeModel(
            names={0: "bat", 1: "pad"},
            per_call_outputs=[
                ([[230, 100, 250, 200], [170, 160, 205, 225]], [0, 1], [0.85, 0.90]),
            ]
            * 5,
        )
    )

    unified = UnifiedCricketDetector(ball_detector=fake_ball, bat_pad_detector=fake_bat_pad)
    out_mp4 = tmp_path / "annotated.mp4"
    out_json = tmp_path / "results.json"

    summary = unified.process_video(
        source=video_path,
        output_video_path=out_mp4,
        json_output_path=out_json,
    )

    assert summary.frames_processed == 5
    assert summary.ball_detected_frames == 5
    assert summary.impact_verdict == "pad_first"
    assert summary.first_pad_impact_frame == 3
    assert out_mp4.exists() and out_mp4.stat().st_size > 0
    assert out_json.exists()

    parsed = json.loads(out_json.read_text(encoding="utf-8"))
    assert parsed["impact_analysis"]["verdict"] == "pad_first"
    assert len(parsed["frames"]) == 5


def test_verify_dataset_checks_missing_and_valid(tmp_path: Path) -> None:
    data_yaml = tmp_path / "data.yaml"
    data_yaml.write_text("path: .\ntrain: train/images\nval: valid/images\nnc: 1\nnames:\n  0: cricketBall\n", encoding="utf-8")

    with pytest.raises(FileNotFoundError):
        verify_dataset(data_yaml)

    (tmp_path / "train" / "images").mkdir(parents=True)
    (tmp_path / "valid" / "images").mkdir(parents=True)
    resolved = verify_dataset(data_yaml)
    assert resolved.exists()
