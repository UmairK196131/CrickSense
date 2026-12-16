"""CrickSense Unified Cricket Video Detection CLI.

Replaces the standalone bat/pad script with a unified pipeline that runs
ball detection, bat/pad detection, trajectory trail rendering, and
bat-vs-pad impact analysis (for LBW / edge detection).

Usage:
    python "Python Computer Vision/detect_video.py" --source delivery.mp4 --save --json-out results.json
    python "Python Computer Vision/detect_video.py" --source 0 --show
"""

from __future__ import annotations

import argparse
from pathlib import Path

from src.detector import BallDetector, BatPadDetector, UnifiedCricketDetector


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="CrickSense Unified Ball, Bat & Pad Detection")
    parser.add_argument("--source", default="0", help="Video file path or camera index (e.g. 0)")
    parser.add_argument("--ball-weights", default=None, help="Optional path to custom ball detector .pt")
    parser.add_argument("--bat-pad-weights", default=None, help="Optional path to bat/pad detector .pt")
    parser.add_argument("--ball-conf", type=float, default=0.25, help="Ball confidence threshold")
    parser.add_argument("--bat-pad-conf", type=float, default=0.40, help="Bat/pad confidence threshold")
    parser.add_argument("--save", action="store_true", help="Save annotated video to --output-video")
    parser.add_argument("--output-video", default="runs/output_annotated.mp4", help="Output video path")
    parser.add_argument("--json-out", default=None, help="Optional path to write JSON telemetry")
    parser.add_argument("--max-frames", type=int, default=None, help="Optional max frame cap")
    parser.add_argument("--stride", type=int, default=1, help="Process every Nth frame")
    parser.add_argument("--show", action="store_true", help="Show live OpenCV window")
    parser.add_argument("--no-coco-fallback", action="store_true", help="Require custom ball weights")
    return parser.parse_args()


def main() -> None:
    args = parse_args()

    ball_detector = BallDetector(
        weights_path=args.ball_weights,
        allow_coco_fallback=not args.no_coco_fallback,
    )
    bat_pad_detector = (
        BatPadDetector(weights_path=args.bat_pad_weights)
        if args.bat_pad_weights
        else None
    )

    detector = UnifiedCricketDetector(
        ball_detector=ball_detector,
        bat_pad_detector=bat_pad_detector,
    )

    out_video: Path | None = Path(args.output_video) if args.save else None
    summary = detector.process_video(
        source=args.source,
        output_video_path=out_video,
        json_output_path=args.json_out,
        ball_conf=args.ball_conf,
        bat_pad_conf=args.bat_pad_conf,
        max_frames=args.max_frames,
        stride=args.stride,
        show=args.show,
    )

    print(summary.to_json(include_frames=False))


if __name__ == "__main__":
    main()
