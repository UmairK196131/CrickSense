from datetime import date, datetime, time, timedelta, timezone
from pathlib import Path
from typing import Literal, Optional

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from app.config import get_settings
from app.constants import SESSION_ACTIVE, SESSION_COMPLETED
from app.database import get_db
from app.dependencies.authentication import get_current_user
from app.models import BowlingSession, User
from app.schemas.session import SessionCreate, SessionDetailOut, SessionOut, SessionUpdate
from app.services.session_service import get_owned_session, refresh_session_stats, session_to_dict
from app.services.storage import delete_file

router = APIRouter(prefix="/sessions", tags=["Bowling sessions"])


@router.post("", response_model=SessionOut, status_code=status.HTTP_201_CREATED)
def create_session(body: SessionCreate, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    profile = user.profile
    session = BowlingSession(
        user_id=user.id,
        session_name=body.session_name,
        # Default to the profile's style/arm when the form leaves them empty.
        bowling_style=body.bowling_style or (profile.bowling_style if profile else None),
        bowling_arm=body.bowling_arm or (profile.bowling_arm if profile else None),
        location=body.location,
        notes=body.notes,
        status=SESSION_ACTIVE,
    )
    db.add(session)
    db.commit()
    db.refresh(session)
    return session_to_dict(session)


@router.get("", response_model=list[SessionOut])
def list_sessions(
    search: Optional[str] = Query(default=None, max_length=100, description="Matches session name, location or notes"),
    date_from: Optional[date] = Query(default=None, description="YYYY-MM-DD (inclusive)"),
    date_to: Optional[date] = Query(default=None, description="YYYY-MM-DD (inclusive)"),
    status_filter: Optional[Literal["active", "completed"]] = Query(default=None, alias="status"),
    limit: int = Query(default=200, ge=1, le=500),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if date_from and date_to and date_from > date_to:
        raise HTTPException(422, "date_from must be on or before date_to.")
    stmt = select(BowlingSession).where(BowlingSession.user_id == user.id)
    if search:
        pattern = f"%{search.strip()}%"
        stmt = stmt.where(
            or_(
                BowlingSession.session_name.ilike(pattern),
                BowlingSession.location.ilike(pattern),
                BowlingSession.notes.ilike(pattern),
            )
        )
    if date_from:
        stmt = stmt.where(BowlingSession.start_time >= datetime.combine(date_from, time.min, tzinfo=timezone.utc))
    if date_to:
        stmt = stmt.where(BowlingSession.start_time < datetime.combine(date_to + timedelta(days=1), time.min, tzinfo=timezone.utc))
    if status_filter:
        stmt = stmt.where(BowlingSession.status == status_filter)
    stmt = stmt.order_by(BowlingSession.start_time.desc()).limit(limit)
    return [session_to_dict(s) for s in db.scalars(stmt)]


@router.get("/{session_id}", response_model=SessionDetailOut)
def get_session(session_id: int, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    return session_to_dict(get_owned_session(db, user, session_id), include_children=True)


@router.put("/{session_id}", response_model=SessionOut)
def update_session(session_id: int, body: SessionUpdate, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    session = get_owned_session(db, user, session_id)
    data = body.model_dump(exclude_unset=True)
    if "session_name" in data:
        data["session_name"] = (data["session_name"] or "").strip()
        if not data["session_name"]:
            raise HTTPException(422, "Session name cannot be empty.")
    for field, value in data.items():
        setattr(session, field, value)
    db.commit()
    return session_to_dict(session)


@router.post("/{session_id}/finish", response_model=SessionOut)
def finish_session(session_id: int, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    session = get_owned_session(db, user, session_id)
    if session.status == SESSION_COMPLETED:
        raise HTTPException(status.HTTP_409_CONFLICT, "This session has already been finished.")
    session.status = SESSION_COMPLETED
    session.end_time = datetime.now(timezone.utc)
    refresh_session_stats(session)  # store the final statistics
    db.commit()
    return session_to_dict(session)


@router.delete("/{session_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_session(session_id: int, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    session = get_owned_session(db, user, session_id)
    upload_root = Path(get_settings().upload_dir)
    video_paths = [upload_root / v.file_path for v in session.videos]
    db.delete(session)  # deliveries and video records are removed by cascade
    db.commit()
    for path in video_paths:  # remove the video files from disk as well
        delete_file(path)
