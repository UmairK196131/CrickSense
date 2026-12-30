"""Tests for automated AI video analysis integration in FastAPI."""
from pathlib import Path
from unittest.mock import patch

from tests.conftest import make_session


def test_analyze_video_persists_metrics_and_supports_ai_tracked_delivery(client, headers):
    session = make_session(client, headers, name="AI Tracking Session")
    session_id = session["id"]

    # Upload an MP4 payload
    upload_res = client.post(
        f"/sessions/{session_id}/videos",
        files={"video": ("delivery.mp4", b"\x00\x00\x00\x18ftypmp42mockdata", "video/mp4")},
        headers=headers,
    )
    assert upload_res.status_code == 201
    video_id = upload_res.json()["id"]

    def _fake_analyze(src_path: Path, annotated_path: Path):
        annotated_path.parent.mkdir(parents=True, exist_ok=True)
        annotated_path.write_bytes(b"annotated-mp4-bytes")
        return {
            "ball_detected": True,
            "speed": 131.4,
            "distance": 16.42,
            "delivery_time": 0.45,
            "swing_angle": 1.9,
            "line": "Outside Off",
            "length": "Good Length",
            "pitch_location": "Good Length / Outside Off (6.8 m)",
            "pitch_x": 0.41,
            "pitch_y": 0.34,
            "bounce_frame": 8,
            "ball_detected_frames": 12,
            "frames_processed": 15,
            "detection_method": "motion_fallback",
            "impact_verdict": "no_impact",
            "trajectory_points": [
                {
                    "frame_idx": 0,
                    "timestamp_sec": 0.0,
                    "pixel_x": 320.0,
                    "pixel_y": 400.0,
                    "vx": 0.0,
                    "vy": -120.0,
                    "is_interpolated": False,
                    "confidence": 0.72,
                }
            ],
            "message": "Ball tracked across 12/15 frames.",
        }

    with patch("app.services.cv_service.analyze_video_file", side_effect=_fake_analyze):
        analyze_res = client.post(f"/videos/{video_id}/analyze", headers=headers)

    assert analyze_res.status_code == 200
    body = analyze_res.json()
    assert body["ball_detected"] is True
    assert body["speed"] == 131.4
    assert body["line"] == "Outside Off"
    assert body["length"] == "Good Length"
    assert body["annotated_available"] is True
    assert body["annotated_url"] == f"/videos/{video_id}/annotated"

    # Video metadata now advertises annotated stream and analysis payload
    meta_res = client.get(f"/videos/{video_id}", headers=headers)
    assert meta_res.status_code == 200
    assert meta_res.json()["has_annotated"] is True
    assert meta_res.json()["annotated_url"] == f"/videos/{video_id}/annotated"

    # Stream annotated video
    stream_res = client.get(f"/videos/{video_id}/annotated", headers=headers)
    assert stream_res.status_code == 200
    assert stream_res.content == b"annotated-mp4-bytes"

    # Create delivery using AI-tracked speed_source
    del_res = client.post(
        f"/sessions/{session_id}/deliveries",
        json={
            "speed": body["speed"],
            "speed_source": "ai_tracked",
            "distance": body["distance"],
            "delivery_time": body["delivery_time"],
            "swing_angle": body["swing_angle"],
            "line": body["line"],
            "length": body["length"],
            "pitch_location": body["pitch_location"],
            "pitch_x": body["pitch_x"],
            "pitch_y": body["pitch_y"],
            "video_id": video_id,
        },
        headers=headers,
    )
    assert del_res.status_code == 201
    assert del_res.json()["speed_source"] == "ai_tracked"
    assert del_res.json()["speed"] == 131.4
