from tests.conftest import add_delivery, make_session


def test_reports_empty_state(client, headers):
    overview = client.get("/reports/overview", headers=headers).json()
    assert overview["has_data"] is False and overview["sessions"] == []
    assert overview["overall"]["average_speed"] is None
    best = client.get("/reports/best-delivery", headers=headers).json()
    assert best == {"best_quality": None, "fastest": None, "highest_threat": None}
    dash = client.get("/dashboard/summary", headers=headers).json()
    assert dash["stats"]["total_sessions"] == 0 and dash["recent_sessions"] == [] and dash["performance_chart"] == []


def test_dashboard_and_overview_calculations(client, headers):
    s1 = make_session(client, headers, "Session one")
    for speed, accurate in ((110, True), (115, False), (120, True)):
        add_delivery(client, headers, s1["id"], speed=speed, is_accurate=accurate)
    client.post(f"/sessions/{s1['id']}/finish", headers=headers)
    s2 = make_session(client, headers, "Session two")
    add_delivery(client, headers, s2["id"], speed=132, line="Outside Off", length="Yorker", batsman_beaten=True, outcome="Wicket")

    dash = client.get("/dashboard/summary", headers=headers).json()
    assert dash["stats"]["total_sessions"] == 2
    assert dash["stats"]["total_deliveries"] == 4
    assert dash["stats"]["average_speed"] == round((110 + 115 + 120 + 132) / 4, 2)
    assert dash["stats"]["best_speed"] == 132
    assert dash["stats"]["accuracy"] == 75.0
    assert dash["active_session"]["id"] == s2["id"]
    assert [p["session_name"] for p in dash["performance_chart"]] == ["Session one", "Session two"]

    overview = client.get("/reports/overview", headers=headers).json()
    assert overview["has_data"] is True
    assert overview["sessions"][0]["average_speed"] == 115.0
    assert overview["sessions"][0]["accuracy"] == round(2 / 3 * 100, 2)
    assert overview["line_distribution"]["Off Stump"] == 3 and overview["line_distribution"]["Outside Off"] == 1
    assert overview["length_distribution"]["Yorker"] == 1
    assert overview["best"]["fastest"]["speed"] == 132


def test_session_comparison_and_best_delivery(client, headers):
    a = make_session(client, headers, "A")
    add_delivery(client, headers, a["id"], speed=110)
    b = make_session(client, headers, "B")
    add_delivery(client, headers, b["id"], speed=125, hit_target=True, outcome="Wicket", batsman_beaten=True)
    comparison = client.get("/reports/session-comparison", params={"session_a": a["id"], "session_b": b["id"]}, headers=headers).json()
    assert comparison["differences"]["average_speed"] == 15.0
    assert comparison["session_b"]["average_quality_score"] > comparison["session_a"]["average_quality_score"]
    same = client.get("/reports/session-comparison", params={"session_a": a["id"], "session_b": a["id"]}, headers=headers)
    assert same.status_code == 422
    best = client.get("/reports/best-delivery", headers=headers).json()
    assert best["best_quality"]["session_name"] == "B" and best["best_quality"]["delivery_quality_score"] == 100.0


def test_pdf_reports(client, headers):
    s = make_session(client, headers)
    for speed in (120, 124, 128):
        add_delivery(client, headers, s["id"], speed=speed)
    overall = client.get("/reports/pdf", headers=headers)
    assert overall.status_code == 200 and overall.headers["content-type"] == "application/pdf"
    assert overall.content.startswith(b"%PDF")
    single = client.get("/reports/pdf", params={"session_id": s["id"]}, headers=headers)
    assert single.status_code == 200 and single.content.startswith(b"%PDF")


def test_scoring_rules_endpoint(client, headers):
    rules = client.get("/reports/scoring-rules", headers=headers).json()
    assert rules["quality"]["weights"] == {"line": 30, "length": 30, "target": 20, "outcome": 20}
    assert "not a prediction" in rules["wicket_threat"]["note"]
