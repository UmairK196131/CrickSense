"""Helpers shared by the session, delivery, video and report routers."""
import json
from datetime import datetime, timezone

from fastapi import HTTPException, status
from sqlalchemy.orm import Session

from app.models import BowlingSession, Delivery, User, Video
from app.services.calculations import summarise


def as_utc(value: datetime | None) -> datetime | None:
    """SQLite returns naive datetimes; treat them as UTC."""
    if value is None:
        return None
    return value if value.tzinfo else value.replace(tzinfo=timezone.utc)


def get_owned_session(db: Session, user: User, session_id: int) -> BowlingSession:
    """Load a session that belongs to the user. Another user's session gives 404 (no information leak)."""
    session = db.get(BowlingSession, session_id)
    if session is None or session.user_id != user.id:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Session not found.")
    return session


def get_owned_delivery(db: Session, user: User, delivery_id: int) -> Delivery:
    delivery = db.get(Delivery, delivery_id)
    if delivery is None or delivery.session.user_id != user.id:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Delivery not found.")
    return delivery


def get_owned_video(db: Session, user: User, video_id: int) -> Video:
    video = db.get(Video, video_id)
    if video is None or video.session.user_id != user.id:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Video not found.")
    return video


def refresh_session_stats(session: BowlingSession) -> None:
    """Recalculate and store the summary statistics from the session's deliveries."""
    stats = summarise(session.deliveries)
    session.total_deliveries = stats.total_deliveries
    session.average_speed = stats.average_speed
    session.best_speed = stats.best_speed
    session.accuracy = stats.accuracy
    session.consistency_score = stats.consistency_score
    session.average_quality_score = stats.average_quality_score
    session.average_threat_score = stats.average_threat_score


def duration_seconds(session: BowlingSession) -> int:
    end = as_utc(session.end_time) or datetime.now(timezone.utc)
    return max(0, int((end - as_utc(session.start_time)).total_seconds()))


def video_to_dict(video: Video) -> dict:
    analysis = None
    if getattr(video, "analysis_json", None):
        try:
            analysis = json.loads(video.analysis_json)
        except (ValueError, TypeError):
            analysis = None
    has_annotated = bool(getattr(video, "annotated_file_path", None))
    return {
        "id": video.id,
        "session_id": video.session_id,
        "file_name": video.file_name,
        "original_name": video.original_name,
        "file_size": video.file_size,
        "content_type": video.content_type,
        "created_at": as_utc(video.created_at),
        "download_url": f"/videos/{video.id}/file",
        "has_annotated": has_annotated,
        "annotated_url": f"/videos/{video.id}/annotated" if has_annotated else None,
        "analysis": analysis,
    }


def session_to_dict(session: BowlingSession, include_children: bool = False) -> dict:
    data = {
        "id": session.id,
        "user_id": session.user_id,
        "session_name": session.session_name,
        "bowling_style": session.bowling_style,
        "bowling_arm": session.bowling_arm,
        "location": session.location,
        "notes": session.notes,
        "start_time": as_utc(session.start_time),
        "end_time": as_utc(session.end_time),
        "status": session.status,
        "duration_seconds": duration_seconds(session),
        "total_deliveries": session.total_deliveries,
        "average_speed": session.average_speed,
        "best_speed": session.best_speed,
        "accuracy": session.accuracy,
        "consistency_score": session.consistency_score,
        "average_quality_score": session.average_quality_score,
        "average_threat_score": session.average_threat_score,
        "video_count": len(session.videos),
    }
    if include_children:
        data["deliveries"] = list(session.deliveries)
        data["videos"] = [video_to_dict(v) for v in session.videos]
    return data
