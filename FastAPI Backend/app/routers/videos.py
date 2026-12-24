from pathlib import Path
from typing import Optional

from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile, status
from fastapi.responses import FileResponse
from sqlalchemy.orm import Session

from app.config import get_settings
from app.constants import VIDEO_EXTENSIONS
from app.database import get_db
from app.dependencies.authentication import get_current_user
from app.models import Delivery, User, Video
from app.schemas.video import VideoOut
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


@router.delete("/videos/{video_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_video(video_id: int, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    video = get_owned_video(db, user, video_id)
    path = Path(get_settings().upload_dir) / video.file_path
    db.delete(video)  # deliveries that referenced it keep their data; video_id becomes NULL
    db.commit()
    delete_file(path)
