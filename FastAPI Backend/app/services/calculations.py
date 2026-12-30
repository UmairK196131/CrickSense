"""Bowling performance calculations.

Everything in this file is ordinary arithmetic and fixed rules. There is no AI,
machine learning or automatic detection: every input is a value the bowler (or a
coach) entered in the app.

The functions are "pure" (they only use their arguments), which makes them easy
to unit test and easy to explain.

IMPORTANT: the Consistency Score, Delivery Quality Score and Wicket Threat Score
are indicators defined by this project. They are not official cricket
standards, and the Wicket Threat Score is not a prediction that a wicket will
fall.
"""
from __future__ import annotations

import math
from dataclasses import dataclass
from typing import Iterable, Optional, Sequence

from app.constants import SPEED_AI_TRACKED, SPEED_CALCULATED, SPEED_MANUAL

# ---------------------------------------------------------------------------
# 1. Bowling speed
# ---------------------------------------------------------------------------

MS_TO_KMH = 3.6  # 1 m/s = 3.6 km/h


class CalculationError(ValueError):
    """Raised when the inputs cannot produce a valid result."""


def calculate_speed_kmh(distance_m: float, time_s: float) -> float:
    """Speed (km/h) = (distance in metres / time in seconds) x 3.6"""
    if distance_m is None or time_s is None:
        raise CalculationError("Both distance and time are required to calculate speed.")
    if distance_m <= 0:
        raise CalculationError("Distance must be greater than zero.")
    if time_s <= 0:
        raise CalculationError("Time must be greater than zero.")
    return round((distance_m / time_s) * MS_TO_KMH, 2)


def resolve_speed(
    speed: Optional[float],
    distance_m: Optional[float],
    time_s: Optional[float],
    speed_source: Optional[str] = None,
) -> tuple[Optional[float], Optional[str]]:
    """Decide which speed to store and where it came from.

    Rules (kept deliberately simple):
    * distance AND time given, no speed  -> speed is calculated ("calculated")
    * speed given with speed_source="ai_tracked" -> stored as "ai_tracked"
    * speed given                        -> speed is stored as typed ("manual")
      (distance and time may still be stored as extra information)
    * nothing given                      -> no speed is recorded
    * only one of distance / time        -> stored, but no speed is calculated
    """
    if speed is not None:
        if speed <= 0:
            raise CalculationError("Speed must be greater than zero.")
        source = SPEED_AI_TRACKED if speed_source == SPEED_AI_TRACKED else SPEED_MANUAL
        return round(speed, 2), source
    if distance_m is not None and time_s is not None:
        return calculate_speed_kmh(distance_m, time_s), SPEED_CALCULATED
    return None, None


# ---------------------------------------------------------------------------
# 2-5. Session statistics
# ---------------------------------------------------------------------------

MIN_SPEEDS_FOR_CONSISTENCY = 3  # fewer records than this -> "Insufficient Data"


def average(values: Sequence[float]) -> Optional[float]:
    """Average = sum of values / number of values (None when there are no values)."""
    if not values:
        return None
    return round(sum(values) / len(values), 2)


def best(values: Sequence[float]) -> Optional[float]:
    """Best (maximum) value, or None when there are no values."""
    return round(max(values), 2) if values else None


def population_std_dev(values: Sequence[float]) -> float:
    """Standard deviation = sqrt( sum((x - mean)^2) / n )"""
    mean = sum(values) / len(values)
    return math.sqrt(sum((v - mean) ** 2 for v in values) / len(values))


def accuracy_percentage(accurate_flags: Sequence[bool]) -> Optional[float]:
    """Accuracy = (accurate deliveries / total deliveries) x 100"""
    if not accurate_flags:
        return None
    return round(sum(1 for flag in accurate_flags if flag) / len(accurate_flags) * 100, 2)


def consistency_score(speeds: Sequence[float]) -> Optional[float]:
    """Consistency Score = 100 x (1 - standard deviation / average speed), clamped to 0-100.

    It measures how similar the recorded speeds are: identical speeds give 100.
    Returns None ("Insufficient Data") when there are fewer than
    MIN_SPEEDS_FOR_CONSISTENCY speed records or the average speed is zero.
    This is a project-defined statistical indicator, not an official standard.
    """
    if len(speeds) < MIN_SPEEDS_FOR_CONSISTENCY:
        return None
    mean = sum(speeds) / len(speeds)
    if mean <= 0:
        return None
    score = 100 * (1 - population_std_dev(speeds) / mean)
    return round(min(100.0, max(0.0, score)), 2)


# ---------------------------------------------------------------------------
# 6. Delivery Quality Score  (0 - 100, project-defined)
# ---------------------------------------------------------------------------
# Each component gets a value between 0 and 1, multiplied by its weight.
# Change the weights here to tune the score; they must add up to 100.

QUALITY_WEIGHTS = {"line": 30, "length": 30, "target": 20, "outcome": 20}

# How good each line is for a stock delivery (1 = ideal).
LINE_QUALITY = {
    "Off Stump": 1.0,
    "Middle Stump": 0.85,
    "Outside Off": 0.8,
    "Leg Stump": 0.5,
    "Wide Outside Off": 0.2,
    "Outside Leg": 0.1,
}
# How good each length is for a stock delivery (1 = ideal).
LENGTH_QUALITY = {
    "Good Length": 1.0,
    "Yorker": 0.95,
    "Full Length": 0.75,
    "Short of Good Length": 0.6,
    "Bouncer": 0.5,
    "Short Ball": 0.3,
}
# What happened to the ball, from the bowler's point of view.
OUTCOME_QUALITY = {
    "Wicket": 1.0,
    "Dot Ball": 0.8,
    "Runs Scored": 0.5,
    "Boundary": 0.1,
    "Wide": 0.0,
    "No Ball": 0.0,
}

# ---------------------------------------------------------------------------
# 7. Wicket Threat Score  (0 - 100, project-defined, NOT a wicket prediction)
# ---------------------------------------------------------------------------

THREAT_WEIGHTS = {"line": 30, "length": 30, "beaten": 25, "outcome": 15}

# Lines that make the batter play (attacking the stumps / the edge).
LINE_THREAT = {
    "Off Stump": 1.0,
    "Middle Stump": 0.9,
    "Outside Off": 0.8,
    "Leg Stump": 0.5,
    "Wide Outside Off": 0.1,
    "Outside Leg": 0.1,
}
LENGTH_THREAT = {
    "Good Length": 1.0,
    "Yorker": 1.0,
    "Full Length": 0.7,
    "Bouncer": 0.6,
    "Short of Good Length": 0.5,
    "Short Ball": 0.2,
}
OUTCOME_THREAT = {
    "Wicket": 1.0,
    "Dot Ball": 0.6,
    "Runs Scored": 0.2,
    "Boundary": 0.0,
    "Wide": 0.0,
    "No Ball": 0.0,
}


def _weighted_score(components: dict[str, Optional[float]], weights: dict[str, int]) -> float:
    """Combine component values (0-1) with their weights into a 0-100 score.

    A component that was not recorded (value None, e.g. no outcome entered) is
    left out and the remaining weights are scaled up so the maximum is still 100.
    """
    used = {name: value for name, value in components.items() if value is not None}
    total_weight = sum(weights[name] for name in used)
    if total_weight == 0:
        return 0.0
    score = sum(weights[name] * value for name, value in used.items()) / total_weight * 100
    return round(score, 1)


def delivery_quality_score(line: str, length: str, hit_target: bool, outcome: Optional[str]) -> float:
    """Quality = (30 x line + 30 x length + 20 x target + 20 x outcome) / 100 x 100"""
    return _weighted_score(
        {
            "line": LINE_QUALITY[line],
            "length": LENGTH_QUALITY[length],
            "target": 1.0 if hit_target else 0.0,
            "outcome": OUTCOME_QUALITY[outcome] if outcome else None,
        },
        QUALITY_WEIGHTS,
    )


def wicket_threat_score(line: str, length: str, batsman_beaten: bool, outcome: Optional[str]) -> float:
    """Threat = (30 x line + 30 x length + 25 x beaten + 15 x outcome) / 100 x 100"""
    return _weighted_score(
        {
            "line": LINE_THREAT[line],
            "length": LENGTH_THREAT[length],
            "beaten": 1.0 if batsman_beaten else 0.0,
            "outcome": OUTCOME_THREAT[outcome] if outcome else None,
        },
        THREAT_WEIGHTS,
    )


# ---------------------------------------------------------------------------
# Summary of a group of deliveries (one session, or all sessions)
# ---------------------------------------------------------------------------


@dataclass
class DeliveryStats:
    total_deliveries: int
    speed_records: int
    average_speed: Optional[float]
    best_speed: Optional[float]
    accuracy: Optional[float]
    consistency_score: Optional[float]
    average_quality_score: Optional[float]
    average_threat_score: Optional[float]
    batsman_beaten_count: int
    target_hit_count: int

    def as_dict(self) -> dict:
        return self.__dict__.copy()


def summarise(deliveries: Iterable) -> DeliveryStats:
    """Calculate every statistic for a list of Delivery objects."""
    items = list(deliveries)
    speeds = [d.speed for d in items if d.speed is not None]
    return DeliveryStats(
        total_deliveries=len(items),
        speed_records=len(speeds),
        average_speed=average(speeds),
        best_speed=best(speeds),
        accuracy=accuracy_percentage([d.is_accurate for d in items]),
        consistency_score=consistency_score(speeds),
        average_quality_score=average([d.delivery_quality_score for d in items]),
        average_threat_score=average([d.wicket_threat_score for d in items]),
        batsman_beaten_count=sum(1 for d in items if d.batsman_beaten),
        target_hit_count=sum(1 for d in items if d.hit_target),
    )


def scoring_rules() -> dict:
    """A readable description of every formula, used by the app's "How scores work" screen."""
    return {
        "speed": "Speed (km/h) = (distance in metres / time in seconds) x 3.6. A typed speed is stored as 'manual'.",
        "average_speed": "Sum of recorded speeds / number of deliveries that have a speed.",
        "best_speed": "Highest recorded speed.",
        "accuracy": "(Deliveries marked accurate / total deliveries) x 100.",
        "consistency": (
            "100 x (1 - standard deviation of speeds / average speed), limited to 0-100. "
            f"Needs at least {MIN_SPEEDS_FOR_CONSISTENCY} speed records, otherwise 'Insufficient Data'. "
            "Project-defined indicator, not an official cricket standard."
        ),
        "quality": {
            "formula": "Weighted average of line, length, target and outcome values (each 0-1), scaled to 0-100.",
            "weights": QUALITY_WEIGHTS,
            "line_values": LINE_QUALITY,
            "length_values": LENGTH_QUALITY,
            "target_values": {"Hit target": 1.0, "Missed target": 0.0},
            "outcome_values": OUTCOME_QUALITY,
        },
        "wicket_threat": {
            "formula": "Weighted average of line, length, batter beaten and outcome values (each 0-1), scaled to 0-100.",
            "weights": THREAT_WEIGHTS,
            "line_values": LINE_THREAT,
            "length_values": LENGTH_THREAT,
            "beaten_values": {"Batter beaten": 1.0, "Not beaten": 0.0},
            "outcome_values": OUTCOME_THREAT,
            "note": "Project-defined indicator. It is not a prediction that a wicket will fall.",
        },
        "missing_outcome": "If no outcome is recorded, the outcome weight is left out and the other weights are scaled so the maximum stays 100.",
    }
