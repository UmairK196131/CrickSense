"""Pitch homography calibration mapping 2D video pixels to ICC ground-plane metres."""

from __future__ import annotations

from typing import Sequence

import cv2
import numpy as np


PITCH_LENGTH_M = 20.12  # 22 yards (stump to stump)
PITCH_WIDTH_M = 3.05    # 10 feet
POPPING_CREASE_M = 1.22 # 4 feet from stumps


class PitchCalibrator:
    """Maps 2D image coordinates `(pixel_x, pixel_y)` to physical pitch coordinates `(X, Y)` in metres.

    Coordinate convention on the pitch plane:
    - `ground_y` in [0.0, 20.12]: distance in metres from the batting stumps (0 = batting end, 20.12 = bowling end).
    - `ground_x` in [-1.525, +1.525]: lateral offset in metres from middle stump
      (positive = off side for a right-handed batter, negative = leg side).
    """

    def __init__(self, homography_matrix: np.ndarray) -> None:
        if homography_matrix.shape != (3, 3):
            raise ValueError("Homography matrix must be 3x3.")
        self.H = homography_matrix.astype(np.float64)

    @classmethod
    def from_point_correspondences(
        cls,
        image_points: Sequence[tuple[float, float]],
        pitch_points_m: Sequence[tuple[float, float]],
    ) -> "PitchCalibrator":
        """Compute homography from >=4 `(pixel_x, pixel_y)` <-> `(ground_x_m, ground_y_m)` pairs."""
        if len(image_points) < 4 or len(image_points) != len(pitch_points_m):
            raise ValueError("Provide at least 4 matching image and pitch point pairs.")

        src = np.array(image_points, dtype=np.float32)
        dst = np.array(pitch_points_m, dtype=np.float32)
        if len(image_points) == 4:
            matrix = cv2.getPerspectiveTransform(src, dst)
        else:
            matrix, _ = cv2.findHomography(src, dst, method=cv2.RANSAC)
        if matrix is None:
            raise ValueError("Could not solve homography from the supplied correspondences.")
        return cls(matrix)

    @classmethod
    def from_frame_size(cls, width: int, height: int) -> "PitchCalibrator":
        """Default fixed-tripod homography matching the CrickSense behind-bowler/stumps stencil."""
        w = float(max(width, 1))
        h = float(max(height, 1))

        # Four pitch corners matching the camera alignment stencil:
        # Top (batting popping crease, 1.22m from stumps) & bottom (bowling popping crease, 18.90m).
        image_pts = [
            (w * 0.36, h * 0.36),  # Batting end off-side corner
            (w * 0.64, h * 0.36),  # Batting end leg-side corner
            (w * 0.10, h * 0.88),  # Bowling end off-side corner
            (w * 0.90, h * 0.88),  # Bowling end leg-side corner
        ]
        half_w = PITCH_WIDTH_M / 2.0  # 1.525 m
        pitch_pts = [
            (half_w, POPPING_CREASE_M),
            (-half_w, POPPING_CREASE_M),
            (half_w, PITCH_LENGTH_M - POPPING_CREASE_M),
            (-half_w, PITCH_LENGTH_M - POPPING_CREASE_M),
        ]
        return cls.from_point_correspondences(image_pts, pitch_pts)

    def transform_to_pitch(self, pixel_x: float, pixel_y: float) -> tuple[float, float]:
        """Project a pixel coordinate onto `(ground_x_m, ground_y_m)`."""
        pt = np.array([[[float(pixel_x), float(pixel_y)]]], dtype=np.float64)
        projected = cv2.perspectiveTransform(pt, self.H)[0][0]
        gx = float(np.clip(projected[0], -3.0, 3.0))
        gy = float(np.clip(projected[1], 0.0, 22.0))
        return round(gx, 3), round(gy, 3)

    @staticmethod
    def to_normalized_pitch(ground_x_m: float, ground_y_m: float) -> tuple[float, float]:
        """Convert physical metres to normalized `[0, 1]` coordinates matching Flutter's PitchPicker.

        - `pitch_x`: 0.0 = off-side edge, 0.5 = middle stump, 1.0 = leg-side edge.
        - `pitch_y`: 0.0 = batter's stumps, 1.0 = bowler's stumps.
        """
        nx = float(np.clip(0.5 - (ground_x_m / PITCH_WIDTH_M), 0.0, 1.0))
        ny = float(np.clip(ground_y_m / PITCH_LENGTH_M, 0.0, 1.0))
        return round(nx, 4), round(ny, 4)
