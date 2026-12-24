"""Builds dashboard / report data and the PDF report.

Every number comes from the deliveries stored in the database. When there is
not enough data the value is None and the app shows "Insufficient Data" or an
empty state; nothing is invented.
"""
from collections import Counter
from datetime import date, datetime, time, timedelta, timezone
from io import BytesIO
from typing import Optional

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.constants import LENGTH_OPTIONS, LINE_OPTIONS, OUTCOME_OPTIONS
from app.models import BowlingSession, Delivery, User
from app.services.calculations import MIN_SPEEDS_FOR_CONSISTENCY, summarise
from app.services.session_service import as_utc, session_to_dict
from app.services.stats_service import all_user_deliveries, career_stats

SESSION_METRICS = (
    "total_deliveries",
    "average_speed",
    "best_speed",
    "accuracy",
    "consistency_score",
    "average_quality_score",
    "average_threat_score",
)


def _user_sessions(db: Session, user: User, date_from: Optional[date] = None, date_to: Optional[date] = None):
    stmt = select(BowlingSession).where(BowlingSession.user_id == user.id)
    if date_from:
        stmt = stmt.where(BowlingSession.start_time >= datetime.combine(date_from, time.min, tzinfo=timezone.utc))
    if date_to:
        stmt = stmt.where(BowlingSession.start_time < datetime.combine(date_to + timedelta(days=1), time.min, tzinfo=timezone.utc))
    return list(db.scalars(stmt.order_by(BowlingSession.start_time)))


def _session_point(session: BowlingSession) -> dict:
    return {
        "id": session.id,
        "session_name": session.session_name,
        "start_time": as_utc(session.start_time),
        "status": session.status,
        **{metric: getattr(session, metric) for metric in SESSION_METRICS},
    }


def delivery_summary(delivery: Optional[Delivery]) -> Optional[dict]:
    if delivery is None:
        return None
    return {
        "id": delivery.id,
        "session_id": delivery.session_id,
        "session_name": delivery.session.session_name,
        "session_date": as_utc(delivery.session.start_time),
        "delivery_number": delivery.delivery_number,
        "speed": delivery.speed,
        "speed_source": delivery.speed_source,
        "line": delivery.line,
        "length": delivery.length,
        "outcome": delivery.outcome,
        "delivery_quality_score": delivery.delivery_quality_score,
        "wicket_threat_score": delivery.wicket_threat_score,
    }


def best_deliveries(deliveries: list[Delivery]) -> dict:
    if not deliveries:
        return {"best_quality": None, "fastest": None, "highest_threat": None}
    with_speed = [d for d in deliveries if d.speed is not None]
    best_quality = max(deliveries, key=lambda d: (d.delivery_quality_score, d.wicket_threat_score, d.speed or 0))
    highest_threat = max(deliveries, key=lambda d: (d.wicket_threat_score, d.delivery_quality_score, d.speed or 0))
    fastest = max(with_speed, key=lambda d: d.speed) if with_speed else None
    return {
        "best_quality": delivery_summary(best_quality),
        "fastest": delivery_summary(fastest),
        "highest_threat": delivery_summary(highest_threat),
    }


def dashboard_summary(db: Session, user: User) -> dict:
    sessions = _user_sessions(db, user)
    recent = sorted(sessions, key=lambda s: as_utc(s.start_time), reverse=True)[:5]
    active = next((s for s in recent if s.status == "active"), None)
    if active is None:
        active = next((s for s in sessions if s.status == "active"), None)
    chart = [_session_point(s) for s in sessions if s.total_deliveries > 0][-10:]
    profile = user.profile
    return {
        "user": {"id": user.id, "full_name": user.full_name, "email": user.email},
        "profile": {
            "age": profile.age if profile else None,
            "bowling_style": profile.bowling_style if profile else None,
            "bowling_arm": profile.bowling_arm if profile else None,
            "has_profile_picture": bool(profile and profile.profile_picture),
        },
        "stats": career_stats(db, user),
        "recent_sessions": [session_to_dict(s) for s in recent],
        "active_session": session_to_dict(active) if active else None,
        "performance_chart": chart,
        "min_speeds_for_consistency": MIN_SPEEDS_FOR_CONSISTENCY,
    }


def overview(db: Session, user: User, date_from: Optional[date] = None, date_to: Optional[date] = None) -> dict:
    sessions = _user_sessions(db, user, date_from, date_to)
    deliveries = [d for s in sessions for d in s.deliveries]
    stats = summarise(deliveries).as_dict()
    stats["total_sessions"] = len(sessions)
    line_counts = Counter(d.line for d in deliveries)
    length_counts = Counter(d.length for d in deliveries)
    outcome_counts = Counter(d.outcome for d in deliveries if d.outcome)
    return {
        "date_from": date_from,
        "date_to": date_to,
        "has_data": bool(deliveries),
        "overall": stats,
        "sessions": [_session_point(s) for s in sessions if s.total_deliveries > 0],
        "line_distribution": {name: line_counts.get(name, 0) for name in LINE_OPTIONS},
        "length_distribution": {name: length_counts.get(name, 0) for name in LENGTH_OPTIONS},
        "outcome_distribution": {name: outcome_counts.get(name, 0) for name in OUTCOME_OPTIONS},
        "best": best_deliveries(deliveries),
    }


def compare_sessions(session_a: BowlingSession, session_b: BowlingSession) -> dict:
    a = _session_point(session_a)
    b = _session_point(session_b)
    differences = {}
    for metric in SESSION_METRICS:
        va, vb = a[metric], b[metric]
        differences[metric] = round(vb - va, 2) if va is not None and vb is not None else None
    return {"session_a": a, "session_b": b, "differences": differences}


# ---------------------------------------------------------------------------
# PDF report
# ---------------------------------------------------------------------------


def _fmt(value, suffix: str = "", digits: int = 1) -> str:
    if value is None:
        return "Insufficient Data" if suffix == "consistency" else "-"
    if suffix == "consistency":
        return f"{value:.{digits}f}"
    return f"{value:.{digits}f}{suffix}" if isinstance(value, float) else f"{value}{suffix}"


def build_pdf(db: Session, user: User, session: Optional[BowlingSession] = None) -> bytes:
    """Create a PDF report (whole career, or a single session) with ReportLab."""
    from reportlab.graphics.charts.barcharts import VerticalBarChart
    from reportlab.graphics.shapes import Drawing
    from reportlab.lib import colors
    from reportlab.lib.pagesizes import A4
    from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
    from reportlab.lib.units import mm
    from reportlab.platypus import Paragraph, SimpleDocTemplate, Spacer, Table, TableStyle

    green = colors.HexColor("#16a34a")
    styles = getSampleStyleSheet()
    title = ParagraphStyle("t", parent=styles["Title"], textColor=colors.HexColor("#0b0d0c"), alignment=0, fontSize=20)
    h2 = ParagraphStyle("h2", parent=styles["Heading2"], textColor=green, spaceBefore=10)
    small = ParagraphStyle("s", parent=styles["Normal"], fontSize=8, textColor=colors.HexColor("#555555"))
    cell = ParagraphStyle("cell", parent=styles["BodyText"], fontSize=8, leading=10)

    def table(rows, widths=None):
        t = Table(rows, colWidths=widths, repeatRows=1)
        t.setStyle(
            TableStyle(
                [
                    ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#14171a")),
                    ("TEXTCOLOR", (0, 0), (-1, 0), colors.white),
                    ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
                    ("FONTSIZE", (0, 0), (-1, -1), 8),
                    ("ROWBACKGROUNDS", (0, 1), (-1, -1), [colors.white, colors.HexColor("#f2f5f3")]),
                    ("GRID", (0, 0), (-1, -1), 0.25, colors.HexColor("#d0d7d2")),
                    ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
                ]
            )
        )
        return t

    buffer = BytesIO()
    doc = SimpleDocTemplate(buffer, pagesize=A4, leftMargin=15 * mm, rightMargin=15 * mm, topMargin=15 * mm, bottomMargin=15 * mm)
    story = []
    profile = user.profile
    story.append(Paragraph("CrickSense - Bowling Performance Report", title))
    who = f"{user.full_name} ({user.email})"
    if profile and (profile.bowling_style or profile.bowling_arm):
        who += f" - {profile.bowling_arm or ''} {profile.bowling_style or ''}".rstrip()
    story.append(Paragraph(who, styles["Normal"]))
    story.append(Paragraph(f"Generated {datetime.now(timezone.utc).strftime('%d %b %Y %H:%M')} UTC", small))
    story.append(Spacer(1, 6))

    if session is not None:
        deliveries = list(session.deliveries)
        stats = summarise(deliveries)
        story.append(Paragraph(f"Session: {session.session_name}", h2))
        story.append(
            Paragraph(
                f"{as_utc(session.start_time).strftime('%d %b %Y %H:%M')} UTC - {session.location or 'No location'} - status: {session.status}",
                styles["Normal"],
            )
        )
        sessions_for_table = [session]
    else:
        deliveries = all_user_deliveries(db, user)
        stats = summarise(deliveries)
        sessions_for_table = [s for s in _user_sessions(db, user) if s.total_deliveries > 0]
        story.append(Paragraph("Overall statistics", h2))

    summary_rows = [
        ["Metric", "Value"],
        ["Total deliveries", str(stats.total_deliveries)],
        ["Deliveries with a speed", str(stats.speed_records)],
        ["Average speed", _fmt(stats.average_speed, " km/h")],
        ["Best speed", _fmt(stats.best_speed, " km/h")],
        ["Accuracy", _fmt(stats.accuracy, " %")],
        ["Consistency score", _fmt(stats.consistency_score, "consistency")],
        ["Average Delivery Quality Score", _fmt(stats.average_quality_score)],
        ["Average Wicket Threat Score", _fmt(stats.average_threat_score)],
        ["Batter beaten", str(stats.batsman_beaten_count)],
        ["Target hit", str(stats.target_hit_count)],
    ]
    story.append(table(summary_rows, [70 * mm, 60 * mm]))

    if session is None and sessions_for_table:
        story.append(Paragraph("Sessions", h2))
        rows = [["Date", "Session", "Balls", "Avg km/h", "Best km/h", "Accuracy %", "Consistency"]]
        for s in sessions_for_table:
            rows.append(
                [
                    as_utc(s.start_time).strftime("%d %b %Y"),
                    Paragraph(s.session_name, cell),
                    str(s.total_deliveries),
                    _fmt(s.average_speed),
                    _fmt(s.best_speed),
                    _fmt(s.accuracy),
                    _fmt(s.consistency_score, "consistency"),
                ]
            )
        story.append(table(rows, [24 * mm, 52 * mm, 14 * mm, 20 * mm, 20 * mm, 22 * mm, 26 * mm]))

        speed_points = [s for s in sessions_for_table if s.average_speed is not None][-12:]
        if len(speed_points) >= 2:
            story.append(Paragraph("Average speed by session (km/h)", h2))
            drawing = Drawing(170 * mm, 60 * mm)
            chart = VerticalBarChart()
            chart.x, chart.y, chart.width, chart.height = 10 * mm, 8 * mm, 155 * mm, 48 * mm
            chart.data = [[s.average_speed for s in speed_points]]
            chart.categoryAxis.categoryNames = [
                (s.session_name[:12] + "..") if len(s.session_name) > 14 else s.session_name for s in speed_points
            ]
            chart.categoryAxis.labels.fontSize = 7
            chart.valueAxis.labels.fontSize = 7
            low = min(s.average_speed for s in speed_points)
            chart.valueAxis.valueMin = max(0, int(low) - 10)
            chart.bars[0].fillColor = green
            drawing.add(chart)
            story.append(drawing)

    if session is not None and deliveries:
        story.append(Paragraph("Deliveries", h2))
        rows = [["#", "Speed", "Source", "Line", "Length", "Accurate", "Beaten", "Outcome", "Quality", "Threat"]]
        for d in deliveries:
            rows.append(
                [
                    str(d.delivery_number),
                    _fmt(d.speed),
                    d.speed_source or "-",
                    d.line,
                    d.length,
                    "Yes" if d.is_accurate else "No",
                    "Yes" if d.batsman_beaten else "No",
                    d.outcome or "-",
                    _fmt(d.delivery_quality_score),
                    _fmt(d.wicket_threat_score),
                ]
            )
        story.append(table(rows))

    story.append(Spacer(1, 10))
    story.append(
        Paragraph(
            "All values come from measurements entered by the user. Speed marked 'calculated' = distance / time x 3.6. "
            "Consistency, Delivery Quality and Wicket Threat are project-defined indicators, not official cricket standards; "
            "the Wicket Threat Score is not a prediction of a wicket. No AI or automatic ball tracking is used.",
            small,
        )
    )
    doc.build(story)
    return buffer.getvalue()
