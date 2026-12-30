from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.constants import SESSION_COMPLETED
from app.database import get_db
from app.dependencies.authentication import get_current_user
from app.models import BowlingSession, Delivery, User, Video
from app.schemas.delivery import DeliveryCreate, DeliveryOut, DeliveryUpdate
from app.services.calculations import CalculationError, delivery_quality_score, resolve_speed, wicket_threat_score
from app.services.session_service import get_owned_delivery, get_owned_session, refresh_session_stats

router = APIRouter(tags=["Deliveries"])


def _apply_fields(delivery: Delivery, body, db: Session, session: BowlingSession) -> None:
    """Copy the form values onto the delivery and (re)calculate speed and scores."""
    try:
        speed, source = resolve_speed(body.speed, body.distance, body.delivery_time, body.speed_source)
    except CalculationError as exc:
        raise HTTPException(422, str(exc)) from exc

    if body.video_id is not None:
        video = db.get(Video, body.video_id)
        if video is None or video.session_id != session.id:
            raise HTTPException(422, "The selected video does not belong to this session.")

    delivery.speed = speed
    delivery.speed_source = source
    delivery.distance = body.distance
    delivery.delivery_time = body.delivery_time
    delivery.swing_angle = body.swing_angle
    delivery.line = body.line
    delivery.length = body.length
    delivery.pitch_location = body.pitch_location
    delivery.pitch_x = body.pitch_x
    delivery.pitch_y = body.pitch_y
    delivery.is_accurate = body.is_accurate
    delivery.hit_target = body.hit_target
    delivery.batsman_beaten = body.batsman_beaten
    delivery.outcome = body.outcome
    delivery.notes = body.notes
    delivery.video_id = body.video_id
    delivery.delivery_quality_score = delivery_quality_score(body.line, body.length, body.hit_target, body.outcome)
    delivery.wicket_threat_score = wicket_threat_score(body.line, body.length, body.batsman_beaten, body.outcome)


def _number_taken(db: Session, session_id: int, number: int, exclude_id: int | None = None) -> bool:
    stmt = select(Delivery.id).where(Delivery.session_id == session_id, Delivery.delivery_number == number)
    if exclude_id is not None:
        stmt = stmt.where(Delivery.id != exclude_id)
    return db.scalar(stmt) is not None


@router.post("/sessions/{session_id}/deliveries", response_model=DeliveryOut, status_code=status.HTTP_201_CREATED)
def create_delivery(session_id: int, body: DeliveryCreate, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    session = get_owned_session(db, user, session_id)
    if session.status == SESSION_COMPLETED:
        raise HTTPException(status.HTTP_409_CONFLICT, "This session is finished. Deliveries can be edited but not added.")
    number = body.delivery_number
    if number is None:
        number = (db.scalar(select(func.max(Delivery.delivery_number)).where(Delivery.session_id == session.id)) or 0) + 1
    elif _number_taken(db, session.id, number):
        raise HTTPException(status.HTTP_409_CONFLICT, f"Delivery number {number} already exists in this session.")

    delivery = Delivery(session_id=session.id, delivery_number=number)
    _apply_fields(delivery, body, db, session)
    db.add(delivery)
    db.flush()
    db.refresh(session)
    refresh_session_stats(session)
    db.commit()
    db.refresh(delivery)
    return delivery


@router.get("/sessions/{session_id}/deliveries", response_model=list[DeliveryOut])
def list_deliveries(session_id: int, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    return get_owned_session(db, user, session_id).deliveries


@router.get("/deliveries/{delivery_id}", response_model=DeliveryOut)
def get_delivery(delivery_id: int, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    return get_owned_delivery(db, user, delivery_id)


@router.put("/deliveries/{delivery_id}", response_model=DeliveryOut)
def update_delivery(delivery_id: int, body: DeliveryUpdate, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    delivery = get_owned_delivery(db, user, delivery_id)
    session = delivery.session
    if _number_taken(db, session.id, body.delivery_number, exclude_id=delivery.id):
        raise HTTPException(status.HTTP_409_CONFLICT, f"Delivery number {body.delivery_number} already exists in this session.")
    delivery.delivery_number = body.delivery_number
    _apply_fields(delivery, body, db, session)
    db.flush()
    db.refresh(session)
    refresh_session_stats(session)
    db.commit()
    db.refresh(delivery)
    return delivery


@router.delete("/deliveries/{delivery_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_delivery(delivery_id: int, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    delivery = get_owned_delivery(db, user, delivery_id)
    session = delivery.session
    db.delete(delivery)
    db.flush()
    db.refresh(session)
    refresh_session_stats(session)
    db.commit()
