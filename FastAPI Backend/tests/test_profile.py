import io

from tests.conftest import add_delivery, make_session


def test_profile_created_on_register_and_updated(client, headers):
    profile = client.get("/profile", headers=headers).json()
    assert profile["full_name"] == "Ali Raza" and profile["age"] is None
    assert profile["stats"]["total_sessions"] == 0

    updated = client.put(
        "/profile",
        json={"full_name": "Ali Raza Khan", "age": 21, "bowling_style": "Medium Fast", "bowling_arm": "Left Arm", "height": 182},
        headers=headers,
    )
    assert updated.status_code == 200
    data = updated.json()
    assert (data["full_name"], data["age"], data["bowling_style"], data["bowling_arm"], data["height"]) == (
        "Ali Raza Khan", 21, "Medium Fast", "Left Arm", 182
    )


def test_profile_validation(client, headers):
    assert client.put("/profile", json={"age": 3}, headers=headers).status_code == 422
    assert client.put("/profile", json={"bowling_style": "Leg breaks"}, headers=headers).status_code == 422
    assert client.put("/profile", json={"bowling_arm": "Both"}, headers=headers).status_code == 422


def test_profile_stats_come_from_database(client, headers):
    session = make_session(client, headers)
    for speed in (120, 124, 128):
        add_delivery(client, headers, session["id"], speed=speed)
    stats = client.get("/profile", headers=headers).json()["stats"]
    assert stats == {"total_sessions": 1, "total_deliveries": 3, "average_speed": 124.0, "best_speed": 128.0,
                     "accuracy": 100.0, "consistency_score": stats["consistency_score"]}
    assert stats["consistency_score"] is not None


def test_profile_photo_upload_and_validation(client, headers):
    png = b"\x89PNG\r\n\x1a\n" + b"0" * 100
    ok = client.post("/profile/photo", files={"photo": ("me.png", io.BytesIO(png), "image/png")}, headers=headers)
    assert ok.status_code == 200 and ok.json()["has_profile_picture"]
    assert client.get("/profile/photo", headers=headers).content == png
    bad = client.post("/profile/photo", files={"photo": ("me.exe", io.BytesIO(b"MZ"), "application/x-msdownload")}, headers=headers)
    assert bad.status_code == 415
