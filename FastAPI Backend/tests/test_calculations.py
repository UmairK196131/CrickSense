"""Unit tests for the pure calculation functions (no database needed)."""
import math

import pytest

from app.services import calculations as calc


def test_speed_from_distance_and_time():
    # 18 m in 0.5 s = 36 m/s = 129.6 km/h
    assert calc.calculate_speed_kmh(18, 0.5) == 129.6


@pytest.mark.parametrize("distance,time", [(0, 0.5), (-1, 0.5), (18, 0), (18, -0.2)])
def test_speed_rejects_non_positive_values(distance, time):
    with pytest.raises(calc.CalculationError):
        calc.calculate_speed_kmh(distance, time)


def test_resolve_speed_sources():
    assert calc.resolve_speed(125.0, None, None) == (125.0, "manual")
    assert calc.resolve_speed(None, 20.0, 0.6) == (120.0, "calculated")
    assert calc.resolve_speed(125.0, 20.0, 0.6) == (125.0, "manual")  # typed speed wins
    assert calc.resolve_speed(None, 20.0, None) == (None, None)
    assert calc.resolve_speed(None, None, None) == (None, None)


def test_average_best_and_accuracy():
    assert calc.average([120, 130, 125]) == 125.0
    assert calc.average([]) is None
    assert calc.best([120, 131.5, 125]) == 131.5
    assert calc.accuracy_percentage([True, False, True, True]) == 75.0
    assert calc.accuracy_percentage([]) is None


def test_consistency_formula_matches_specification():
    speeds = [120, 125, 130]
    mean = 125
    sd = math.sqrt(((120 - mean) ** 2 + 0 + (130 - mean) ** 2) / 3)
    assert calc.consistency_score(speeds) == round(100 * (1 - sd / mean), 2)
    assert calc.consistency_score([130, 130, 130]) == 100.0


def test_consistency_insufficient_data():
    assert calc.consistency_score([]) is None
    assert calc.consistency_score([120, 125]) is None  # fewer than 3 speed records


def test_consistency_is_clamped():
    assert 0 <= calc.consistency_score([1, 1, 200]) <= 100


def test_quality_score_perfect_and_worst():
    assert calc.delivery_quality_score("Off Stump", "Good Length", True, "Wicket") == 100.0
    assert calc.delivery_quality_score("Outside Leg", "Short Ball", False, "No Ball") == round((30 * 0.1 + 30 * 0.3) / 100 * 100, 1)


def test_quality_score_without_outcome_rescales_weights():
    # line 1.0 x30 + length 1.0 x30 + target 1.0 x20 = 80 of 80 -> 100
    assert calc.delivery_quality_score("Off Stump", "Good Length", True, None) == 100.0
    # target missed: 60 of 80 -> 75
    assert calc.delivery_quality_score("Off Stump", "Good Length", False, None) == 75.0


def test_wicket_threat_score():
    assert calc.wicket_threat_score("Off Stump", "Good Length", True, "Wicket") == 100.0
    # 30*0.8 + 30*0.7 + 0 + 15*0.6 = 54
    assert calc.wicket_threat_score("Outside Off", "Full Length", False, "Dot Ball") == 54.0


def test_scoring_weights_add_up_to_100():
    assert sum(calc.QUALITY_WEIGHTS.values()) == 100
    assert sum(calc.THREAT_WEIGHTS.values()) == 100
