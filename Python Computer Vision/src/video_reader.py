"""Video ingestion utilities for frame-by-frame cricket delivery analysis."""

from __future__ import annotations

import math
from pathlib import Path
from typing import Iterator

import cv2
import numpy as np

from .schemas import VideoMetadata


class VideoReader:
    """Reads frames and normalized timestamps from a video file or camera stream."""

    def __init__(
        self,
        source: str | int | Path,
        max_frames: int | None = None,
        stride: int = 1,
    ) -> None:
        if stride < 1:
            raise ValueError("stride must be >= 1")

        self.source = str(source) if isinstance(source, Path) else source
        self.max_frames = max_frames
        self.stride = stride

        if isinstance(self.source, str) and self.source.isdigit():
            cap_arg: str | int = int(self.source)
        else:
            cap_arg = self.source

        self._cap = cv2.VideoCapture(cap_arg)
        if not self._cap.isOpened():
            raise FileNotFoundError(f"Cannot open video source: {self.source}")

        raw_fps = float(self._cap.get(cv2.CAP_PROP_FPS) or 0.0)
        self.fps = raw_fps if math.isfinite(raw_fps) and raw_fps > 0 else 30.0
        self.total_frames = max(0, int(self._cap.get(cv2.CAP_PROP_FRAME_COUNT) or 0))
        self.width = int(self._cap.get(cv2.CAP_PROP_FRAME_WIDTH) or 0)
        self.height = int(self._cap.get(cv2.CAP_PROP_FRAME_HEIGHT) or 0)

    @property
    def metadata(self) -> VideoMetadata:
        """Return immutable video stream metadata."""
        return VideoMetadata(
            source=str(self.source),
            fps=round(self.fps, 3),
            total_frames=self.total_frames,
            width=self.width,
            height=self.height,
        )

    def frames(self) -> Iterator[tuple[int, float, np.ndarray]]:
        """Yield `(frame_idx, timestamp_sec, bgr_frame)` tuples."""
        frame_idx = 0
        yielded = 0

        while True:
            if self.max_frames is not None and yielded >= self.max_frames:
                break

            ok, frame = self._cap.read()
            if not ok:
                break

            if frame_idx % self.stride == 0:
                timestamp_sec = frame_idx / self.fps
                yield frame_idx, timestamp_sec, frame
                yielded += 1

            frame_idx += 1

    def release(self) -> None:
        """Release underlying OpenCV capture handle."""
        if self._cap is not None and self._cap.isOpened():
            self._cap.release()

    def __enter__(self) -> "VideoReader":
        return self

    def __exit__(self, exc_type, exc_val, exc_tb) -> None:
        self.release()
