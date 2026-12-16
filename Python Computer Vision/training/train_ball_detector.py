"""Train and evaluate the CrickSense YOLO cricket ball detection model.

Usage:
    python "Python Computer Vision/training/train_ball_detector.py"
    python "Python Computer Vision/training/train_ball_detector.py" --epochs 100 --imgsz 960
    python "Python Computer Vision/training/train_ball_detector.py" --validate-only --weights "YOLO Models/ball_detector.pt"
"""

from __future__ import annotations

import argparse
import json
import shutil
from pathlib import Path

import yaml


REPO_ROOT = Path(__file__).resolve().parents[2]
DEFAULT_DATA_YAML = REPO_ROOT / "Dataset" / "cricket_ball" / "data.yaml"
DEFAULT_OUTPUT_WEIGHTS = REPO_ROOT / "YOLO Models" / "ball_detector.pt"
DEFAULT_METRICS_OUT = REPO_ROOT / "Documentation" / "model_metrics" / "ball_metrics.json"


def verify_dataset(data_yaml: Path) -> Path:
    """Validate that data.yaml and its train/val image directories exist."""
    if not data_yaml.exists():
        raise FileNotFoundError(
            f"Dataset config not found at {data_yaml}. "
            "Expected Dataset/cricket_ball/data.yaml."
        )

    with data_yaml.open("r", encoding="utf-8") as fh:
        cfg = yaml.safe_load(fh) or {}

    base_path = Path(cfg.get("path", "."))
    if not base_path.is_absolute():
        base_path = (data_yaml.parent / base_path).resolve()

    train_dir = base_path / cfg.get("train", "train/images")
    val_dir = base_path / cfg.get("val", "valid/images")

    if not train_dir.exists() or not val_dir.exists():
        raise FileNotFoundError(
            "Cricket ball dataset images not found.\n"
            f"  Expected train images: {train_dir}\n"
            f"  Expected val images:   {val_dir}\n"
            "Download 'kushagra3204/cricket-ball-dataset-for-yolo' from Kaggle and extract into "
            f"{data_yaml.parent}, or run CrickSense_Ball_Training_Colab.ipynb on Google Colab."
        )

    # Write a resolved temporary YAML with an absolute dataset path for Ultralytics safety
    resolved_yaml = data_yaml.parent / "data_resolved.yaml"
    resolved_cfg = dict(cfg)
    resolved_cfg["path"] = str(base_path)
    with resolved_yaml.open("w", encoding="utf-8") as fh:
        yaml.safe_dump(resolved_cfg, fh, sort_keys=False)

    return resolved_yaml


def save_metrics_report(metrics_obj, output_path: Path, model_name: str, imgsz: int) -> dict:
    """Extract standard YOLO detection metrics and write them to JSON."""
    results_dict = getattr(metrics_obj, "results_dict", {}) or {}
    report = {
        "model": model_name,
        "imgsz": imgsz,
        "precision": round(float(results_dict.get("metrics/precision(B)", 0.0)), 4),
        "recall": round(float(results_dict.get("metrics/recall(B)", 0.0)), 4),
        "mAP50": round(float(results_dict.get("metrics/mAP50(B)", 0.0)), 4),
        "mAP50_95": round(float(results_dict.get("metrics/mAP50-95(B)", 0.0)), 4),
    }
    output_path.parent.mkdir(parents=True, exist_ok=True)
    with output_path.open("w", encoding="utf-8") as fh:
        json.dump(report, fh, indent=2)
    return report


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Train CrickSense YOLO Cricket Ball Detector")
    parser.add_argument("--data", type=Path, default=DEFAULT_DATA_YAML, help="Path to data.yaml")
    parser.add_argument(
        "--model",
        default="yolo26s.pt",
        help="Base YOLO checkpoint (e.g. yolo26s.pt, yolov8s.pt)",
    )
    parser.add_argument("--epochs", type=int, default=100, help="Training epochs")
    parser.add_argument(
        "--imgsz",
        type=int,
        default=960,
        help="Input resolution (960+ recommended for small fast-moving cricket balls)",
    )
    parser.add_argument("--batch", type=int, default=-1, help="Batch size (-1 for auto-batch)")
    parser.add_argument("--patience", type=int, default=20, help="Early stopping patience")
    parser.add_argument("--device", default=None, help="Device: '0' for GPU, 'cpu', or None for auto")
    parser.add_argument(
        "--output-weights",
        type=Path,
        default=DEFAULT_OUTPUT_WEIGHTS,
        help="Destination path for exported best weights",
    )
    parser.add_argument(
        "--validate-only",
        action="store_true",
        help="Skip training and evaluate --weights on validation split",
    )
    parser.add_argument("--weights", type=Path, default=None, help="Weights path for --validate-only")
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    from ultralytics import YOLO

    resolved_yaml = verify_dataset(args.data)

    if args.validate_only:
        eval_weights = args.weights or args.output_weights
        if not eval_weights.exists():
            raise FileNotFoundError(f"Weights not found for validation: {eval_weights}")
        model = YOLO(str(eval_weights))
        metrics = model.val(data=str(resolved_yaml), imgsz=args.imgsz, device=args.device)
        report = save_metrics_report(metrics, DEFAULT_METRICS_OUT, str(eval_weights), args.imgsz)
        print("Validation metrics:", json.dumps(report, indent=2))
        return

    model = YOLO(args.model)
    train_results = model.train(
        data=str(resolved_yaml),
        epochs=args.epochs,
        imgsz=args.imgsz,
        batch=args.batch,
        patience=args.patience,
        device=args.device,
        cos_lr=True,
        # Augmentations tuned for small high-speed cricket balls on fixed-camera pitch footage
        mosaic=0.8,
        mixup=0.1,
        scale=0.5,
        fliplr=0.5,
        flipud=0.0,
        hsv_h=0.015,
        hsv_s=0.5,
        hsv_v=0.4,
        project=str(REPO_ROOT / "runs" / "ball_detector"),
        name="train",
        exist_ok=True,
    )

    best_pt = Path(train_results.save_dir) / "weights" / "best.pt"
    if not best_pt.exists():
        raise FileNotFoundError(f"Training completed, but best weights missing at {best_pt}")

    args.output_weights.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(best_pt, args.output_weights)
    print(f"Exported best ball detector weights to: {args.output_weights}")

    trained_model = YOLO(str(args.output_weights))
    val_metrics = trained_model.val(data=str(resolved_yaml), imgsz=args.imgsz, device=args.device)
    report = save_metrics_report(val_metrics, DEFAULT_METRICS_OUT, args.model, args.imgsz)
    print("Final validation metrics:", json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
