import json
from pathlib import Path
from typing import Optional

from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile, status
from fastapi.concurrency import run_in_threadpool
from fastapi.responses import FileResponse
from sqlalchemy.orm import Session

from app.config import get_settings
from app.constants import VIDEO_EXTENSIONS
from app.database import get_db
from app.dependencies.authentication import get_current_user
from app.models import Delivery, User, Video
from app.schemas.video import VideoAnalysisOut, VideoOut
from app.services import cv_service
from app.services.session_service import get_owned_session, get_owned_video, video_to_dict
from app.services.storage import delete_file, save_upload

router = APIRouter(tags=["Videos"])

# Android galleries sometimes send video files as application/octet-stream,
# so that type is accepted too; the file extension is always checked.
ALLOWED_VIDEO_CONTENT_PREFIXES = ("video/", "application/octet-stream")


@router.post("/sessions/{session_id}/videos", response_model=VideoOut, status_code=status.HTTP_201_CREATED)
async def upload_video(
    session_id: int,
    video: UploadFile = File(..., description="Bowling video recorded on the phone or picked from the gallery"),
    delivery_id: Optional[int] = Form(default=None, description="Optional: link the video to one delivery"),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    settings = get_settings()
    session = get_owned_session(db, user, session_id)
    if video.content_type and not video.content_type.startswith(ALLOWED_VIDEO_CONTENT_PREFIXES):
        raise HTTPException(status.HTTP_415_UNSUPPORTED_MEDIA_TYPE, "Only video files can be uploaded.")
    delivery = None
    if delivery_id is not None:
        delivery = db.get(Delivery, delivery_id)
        if delivery is None or delivery.session_id != session.id:
            raise HTTPException(422, "That delivery does not belong to this session.")

    folder = settings.video_dir / f"user_{user.id}"
    file_name, size = await save_upload(video, folder, VIDEO_EXTENSIONS, settings.max_video_size_mb * 1024 * 1024)
    record = Video(
        session_id=session.id,
        file_name=file_name,
        original_name=(video.filename or "")[:255] or None,
        file_path=f"videos/user_{user.id}/{file_name}",
        file_size=size,
        content_type=video.content_type,
    )
    db.add(record)
    db.flush()
    if delivery is not None:
        delivery.video_id = record.id
    db.commit()
    db.refresh(record)
    return video_to_dict(record)


@router.get("/sessions/{session_id}/videos", response_model=list[VideoOut])
def list_videos(session_id: int, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    session = get_owned_session(db, user, session_id)
    return [video_to_dict(v) for v in session.videos]


@router.get("/videos/{video_id}", response_model=VideoOut)
def get_video(video_id: int, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    return video_to_dict(get_owned_video(db, user, video_id))


@router.get("/videos/{video_id}/file")
def stream_video(video_id: int, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    """Return the video file (supports HTTP range requests, so the app can stream it)."""
    video = get_owned_video(db, user, video_id)
    path = Path(get_settings().upload_dir) / video.file_path
    if not path.exists():
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Video file is missing on the server.")
    return FileResponse(path, media_type=video.content_type or "video/mp4", filename=video.original_name or video.file_name)


@router.post("/videos/{video_id}/analyze", response_model=VideoAnalysisOut)
async def analyze_video(
    video_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Run automated ball detection, Kalman tracking, and pitch calibration on an uploaded video."""
    video = get_owned_video(db, user, video_id)
    settings = get_settings()
    src_path = Path(settings.upload_dir) / video.file_path
    if not src_path.exists():
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Video file is missing on the server.")

    annotated_name = f"annotated_{Path(video.file_name).stem}.mp4"
    annotated_rel = f"videos/user_{user.id}/{annotated_name}"
    annotated_abs = Path(settings.upload_dir) / annotated_rel

    try:
        raw_result = await run_in_threadpool(cv_service.analyze_video_file, src_path, annotated_abs)
    except RuntimeError as exc:
        raise HTTPException(status.HTTP_503_SERVICE_UNAVAILABLE, str(exc)) from exc

    annotated_ok = annotated_abs.exists() and annotated_abs.stat().st_size > 0
    if annotated_ok:
        video.annotated_file_path = annotated_rel

    payload = {
        "video_id": video.id,
        "ball_detected": bool(raw_result.get("ball_detected", False)),
        "speed": raw_result.get("speed"),
        "distance": raw_result.get("distance"),
        "delivery_time": raw_result.get("delivery_time"),
        "swing_angle": raw_result.get("swing_angle"),
        "line": raw_result.get("line"),
        "length": raw_result.get("length"),
        "pitch_location": raw_result.get("pitch_location"),
        "pitch_x": raw_result.get("pitch_x"),
        "pitch_y": raw_result.get("pitch_y"),
        "bounce_frame": raw_result.get("bounce_frame"),
        "ball_detected_frames": int(raw_result.get("ball_detected_frames", 0)),
        "frames_processed": int(raw_result.get("frames_processed", 0)),
        "detection_method": str(raw_result.get("detection_method", "none")),
        "impact_verdict": str(raw_result.get("impact_verdict", "no_impact")),
        "annotated_available": annotated_ok,
        "annotated_url": f"/videos/{video.id}/annotated" if annotated_ok else None,
        "trajectory_points": raw_result.get("trajectory_points", []),
        "message": str(raw_result.get("message", "")),
    }

    video.analysis_json = json.dumps(payload)
    db.commit()
    return VideoAnalysisOut(**payload)


@router.get("/videos/{video_id}/annotated")
def stream_annotated_video(video_id: int, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    """Stream the trajectory-annotated MP4 generated by AI video analysis."""
    video = get_owned_video(db, user, video_id)
    if not video.annotated_file_path:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Video has not been analyzed yet.")
    path = Path(get_settings().upload_dir) / video.annotated_file_path
    if not path.exists():
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Annotated video file is missing on the server.")
    return FileResponse(path, media_type="video/mp4", filename=f"annotated_{video.original_name or video.file_name}")


@router.delete("/videos/{video_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_video(video_id: int, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    video = get_owned_video(db, user, video_id)
    upload_dir = Path(get_settings().upload_dir)
    path = upload_dir / video.file_path
    annotated_path = (upload_dir / video.annotated_file_path) if video.annotated_file_path else None
    db.delete(video)  # deliveries that referenced it keep their data; video_id becomes NULL
    db.commit()
    delete_file(path)
    if annotated_path is not None:
        delete_file(annotated_path)
