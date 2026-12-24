"""Statistics that combine several sessions (career / dashboard figures)."""
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models import BowlingSession, Delivery, User
from app.services.calculations import summarise


def all_user_deliveries(db: Session, user: User) -> list[Delivery]:
    stmt = (
        select(Delivery)
        .join(BowlingSession)
        .where(BowlingSession.user_id == user.id)
        .order_by(BowlingSession.start_time, Delivery.delivery_number)
    )
    return list(db.scalars(stmt))


def career_stats(db: Session, user: User) -> dict:
    sessions_count = db.query(BowlingSession).filter(BowlingSession.user_id == user.id).count()
    stats = summarise(all_user_deliveries(db, user))
    return {
        "total_sessions": sessions_count,
        "total_deliveries": stats.total_deliveries,
        "average_speed": stats.average_speed,
        "best_speed": stats.best_speed,
        "accuracy": stats.accuracy,
        "consistency_score": stats.consistency_score,
        "average_quality_score": stats.average_quality_score,
        "average_threat_score": stats.average_threat_score,
    }
