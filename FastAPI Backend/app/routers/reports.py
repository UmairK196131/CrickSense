from datetime import date
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query, status
from fastapi.responses import Response
from sqlalchemy.orm import Session

from app.database import get_db
from app.dependencies.authentication import get_current_user
from app.models import User
from app.services import report_service
from app.services.calculations import scoring_rules
from app.services.session_service import get_owned_session
from app.services.stats_service import all_user_deliveries

router = APIRouter(tags=["Dashboard and reports"])


@router.get("/dashboard/summary")
def dashboard_summary(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    """Everything the home dashboard shows, calculated from the database."""
    return report_service.dashboard_summary(db, user)


@router.get("/reports/overview")
def reports_overview(
    date_from: Optional[date] = Query(default=None),
    date_to: Optional[date] = Query(default=None),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if date_from and date_to and date_from > date_to:
        raise HTTPException(422, "date_from must be on or before date_to.")
    return report_service.overview(db, user, date_from, date_to)


@router.get("/reports/session-comparison")
def session_comparison(
    session_a: int = Query(..., description="First session id"),
    session_b: int = Query(..., description="Second session id"),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if session_a == session_b:
        raise HTTPException(422, "Choose two different sessions to compare.")
    first = get_owned_session(db, user, session_a)
    second = get_owned_session(db, user, session_b)
    return report_service.compare_sessions(first, second)


@router.get("/reports/best-delivery")
def best_delivery(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    return report_service.best_deliveries(all_user_deliveries(db, user))


@router.get("/reports/scoring-rules")
def get_scoring_rules(_: User = Depends(get_current_user)):
    """The formulas and weights used for every calculated value."""
    return scoring_rules()


@router.get("/reports/pdf", response_class=Response, responses={200: {"content": {"application/pdf": {}}}})
def pdf_report(
    session_id: Optional[int] = Query(default=None, description="Leave empty for an overall report"),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    session = get_owned_session(db, user, session_id) if session_id is not None else None
    pdf = report_service.build_pdf(db, user, session)
    name = f"cricksense-session-{session_id}.pdf" if session else "cricksense-report.pdf"
    return Response(pdf, media_type="application/pdf", headers={"Content-Disposition": f'attachment; filename="{name}"'})
