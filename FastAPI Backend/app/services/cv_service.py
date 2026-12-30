"""Bridge between FastAPI backend and the Python Computer Vision pipeline."""

from __future__ import annotations

import json
import logging
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Any

logger = logging.getLogger(__name__)

REPO_ROOT = Path(__file__).resolve().parents[3]
CV_DIR = REPO_ROOT / "Python Computer Vision"
CV_PIPELINE = CV_DIR / "pipeline.py"


def _find_cv_python() -> Path | None:
    """Locate the Python interpreter that has OpenCV + Ultralytics installed."""
    candidates = [
        CV_DIR / "venv" / "Scripts" / "python.exe",
        CV_DIR / "venv" / "bin" / "python",
        CV_DIR / ".venv" / "Scripts" / "python.exe",
        CV_DIR / ".venv" / "bin" / "python",
    ]
    for candidate in candidates:
        if candidate.exists():
            return candidate
    return None


def analyze_video_file(
    video_path: Path,
    annotated_output_path: Path,
    ball_conf: float = 0.25,
    bat_pad_conf: float = 0.40,
) -> dict[str, Any]:
    """Run the CV ball-tracking & pitch-calibration pipeline on a stored delivery video.

    Uses in-process execution when `cv2` and `ultralytics` are installed in the
    current environment, and otherwise delegates cleanly to the dedicated CV venv.
    """
    if not video_path.exists():
        raise FileNotFoundError(f"Source video not found: {video_path}")

    annotated_output_path.parent.mkdir(parents=True, exist_ok=True)

    # 1. Try direct in-process execution if CV packages exist in this interpreter
    try:
        import cv2  # noqa: F401
        import ultralytics  # noqa: F401

        if str(CV_DIR) not in sys.path:
            sys.path.insert(0, str(CV_DIR))
        from pipeline import analyze_delivery_video

        res = analyze_delivery_video(
            video_path=video_path,
            annotated_output_path=annotated_output_path,
            ball_conf=ball_conf,
            bat_pad_conf=bat_pad_conf,
        )
        return res.to_dict()
    except ImportError:
        pass

    # 2. Subprocess fallback using Python Computer Vision's dedicated virtual environment
    cv_python = _find_cv_python()
    if cv_python is None or not CV_PIPELINE.exists():
        raise RuntimeError(
            "Computer Vision environment is not configured. Expected either ultralytics/cv2 in the "
            f"backend environment or a configured venv at '{CV_DIR / 'venv'}'."
        )

    with tempfile.NamedTemporaryFile(suffix=".json", delete=False) as tmp:
        json_out = Path(tmp.name)

    try:
        cmd = [
            str(cv_python),
            str(CV_PIPELINE),
            "--source",
            str(video_path),
            "--output",
            str(annotated_output_path),
            "--json-out",
            str(json_out),
            "--ball-conf",
            str(ball_conf),
            "--bat-pad-conf",
            str(bat_pad_conf),
        ]
        proc = subprocess.run(cmd, cwd=str(CV_DIR), capture_output=True, text=True, timeout=300)
        if proc.returncode != 0:
            logger.error("CV pipeline failed: %s", proc.stderr or proc.stdout)
            raise RuntimeError(f"CV pipeline failed: {(proc.stderr or proc.stdout).strip()}")

        return json.loads(json_out.read_text(encoding="utf-8"))
    finally:
        json_out.unlink(missing_ok=True)
