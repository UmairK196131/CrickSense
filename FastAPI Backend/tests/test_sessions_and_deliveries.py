from datetime import date, timedelta

from tests.conftest import add_delivery, make_session


def test_session_creation_records_automatic_fields(client, headers):
    client.put("/profile", json={"bowling_style": "Fast", "bowling_arm": "Right Arm"}, headers=headers)
    s = make_session(client, headers)
    assert s["id"] > 0 and s["user_id"] > 0
    assert s["status"] == "active" and s["start_time"] and s["end_time"] is None
    assert s["bowling_style"] == "Fast" and s["bowling_arm"] == "Right Arm"  # defaulted from the profile
    assert s["total_deliveries"] == 0


def test_session_name_required(client, headers):
    assert client.post("/sessions", json={"session_name": "   "}, headers=headers).status_code == 422


def test_delivery_creation_and_calculations(client, headers):
    s = make_session(client, headers)
    calculated = add_delivery(client, headers, s["id"], speed=None, distance=18, delivery_time=0.5,
                              line="Off Stump", length="Good Length", hit_target=True, batsman_beaten=True, outcome="Wicket")
    assert calculated["delivery_number"] == 1
    assert calculated["speed"] == 129.6 and calculated["speed_source"] == "calculated"
    assert calculated["delivery_quality_score"] == 100.0
    assert calculated["wicket_threat_score"] == 100.0

    manual = add_delivery(client, headers, s["id"], speed=118.5, line="Outside Leg", length="Short Ball", is_accurate=False)
    assert manual["delivery_number"] == 2 and manual["speed_source"] == "manual"

    detail = client.get(f"/sessions/{s['id']}", headers=headers).json()
    assert detail["total_deliveries"] == 2
    assert detail["average_speed"] == round((129.6 + 118.5) / 2, 2)
    assert detail["best_speed"] == 129.6
    assert detail["accuracy"] == 50.0
    assert detail["consistency_score"] is None  # only 2 speeds -> Insufficient Data
    assert [d["delivery_number"] for d in detail["deliveries"]] == [1, 2]


def test_delivery_validation(client, headers):
    s = make_session(client, headers)
    url = f"/sessions/{s['id']}/deliveries"
    assert client.post(url, json={"line": "Somewhere", "length": "Good Length"}, headers=headers).status_code == 422
    assert client.post(url, json={"line": "Off Stump", "length": "Good Length", "speed": -5}, headers=headers).status_code == 422
    assert client.post(url, json={"line": "Off Stump", "length": "Good Length", "distance": 18, "delivery_time": 0}, headers=headers).status_code == 422
    assert client.post(url, json={"line": "Off Stump", "length": "Good Length", "pitch_x": 0.5}, headers=headers).status_code == 422
    add_delivery(client, headers, s["id"], delivery_number=5)
    duplicate = client.post(url, json={"line": "Off Stump", "length": "Good Length", "delivery_number": 5}, headers=headers)
    assert duplicate.status_code == 409


def test_edit_and_delete_delivery_recalculate_session(client, headers):
    s = make_session(client, headers)
    d1 = add_delivery(client, headers, s["id"], speed=120)
    add_delivery(client, headers, s["id"], speed=130)
    edit = client.put(f"/deliveries/{d1['id']}", json={"delivery_number": 1, "line": "Leg Stump", "length": "Full Length", "speed": 140}, headers=headers)
    assert edit.status_code == 200
    assert edit.json()["line"] == "Leg Stump" and edit.json()["speed"] == 140
    assert edit.json()["delivery_quality_score"] < 100
    assert client.get(f"/sessions/{s['id']}", headers=headers).json()["best_speed"] == 140

    assert client.delete(f"/deliveries/{d1['id']}", headers=headers).status_code == 204
    after = client.get(f"/sessions/{s['id']}", headers=headers).json()
    assert after["total_deliveries"] == 1 and after["best_speed"] == 130
    assert client.get(f"/deliveries/{d1['id']}", headers=headers).status_code == 404


def test_finish_session_stores_end_time_and_final_stats(client, headers):
    s = make_session(client, headers)
    for speed in (120, 122, 124):
        add_delivery(client, headers, s["id"], speed=speed)
    finished = client.post(f"/sessions/{s['id']}/finish", headers=headers)
    assert finished.status_code == 200
    data = finished.json()
    assert data["status"] == "completed" and data["end_time"]
    assert data["total_deliveries"] == 3 and data["average_speed"] == 122.0
    assert data["consistency_score"] is not None
    # cannot finish twice or add new deliveries afterwards
    assert client.post(f"/sessions/{s['id']}/finish", headers=headers).status_code == 409
    assert client.post(f"/sessions/{s['id']}/deliveries", json={"line": "Off Stump", "length": "Good Length"}, headers=headers).status_code == 409


def test_history_search_date_filter_update_and_delete(client, headers):
    a = make_session(client, headers, "Morning nets")
    make_session(client, headers, "Evening match practice")
    assert len(client.get("/sessions", headers=headers).json()) == 2
    found = client.get("/sessions", params={"search": "morning"}, headers=headers).json()
    assert [s["session_name"] for s in found] == ["Morning nets"]
    today = date.today().isoformat()
    assert len(client.get("/sessions", params={"date_from": today, "date_to": today}, headers=headers).json()) == 2
    tomorrow = (date.today() + timedelta(days=2)).isoformat()
    assert client.get("/sessions", params={"date_from": tomorrow}, headers=headers).json() == []
    assert client.get("/sessions", params={"date_from": tomorrow, "date_to": today}, headers=headers).status_code == 422

    renamed = client.put(f"/sessions/{a['id']}", json={"session_name": "Morning nets (new ball)"}, headers=headers)
    assert renamed.json()["session_name"] == "Morning nets (new ball)"
    add_delivery(client, headers, a["id"])
    assert client.delete(f"/sessions/{a['id']}", headers=headers).status_code == 204
    assert client.get(f"/sessions/{a['id']}", headers=headers).status_code == 404
    assert len(client.get("/sessions", headers=headers).json()) == 1
