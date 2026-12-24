import io

from tests.conftest import add_delivery, auth_headers, make_session

PROTECTED = [
    ("get", "/profile"), ("get", "/sessions"), ("post", "/sessions"), ("get", "/sessions/1"),
    ("get", "/deliveries/1"), ("get", "/videos/1"), ("get", "/dashboard/summary"),
    ("get", "/reports/overview"), ("get", "/reports/best-delivery"), ("get", "/reports/pdf"),
]


def test_unauthorized_access_is_rejected(client):
    for method, url in PROTECTED:
        response = getattr(client, method)(url)
        assert response.status_code == 401, (method, url, response.status_code)


def test_users_cannot_see_each_others_records(client):
    ali = auth_headers(client, "ali@example.com", "Ali Raza")
    sara = auth_headers(client, "sara@example.com", "Sara Ahmed")
    session = make_session(client, ali)
    delivery = add_delivery(client, ali, session["id"])
    video = client.post(f"/sessions/{session['id']}/videos", files={"video": ("ball.mp4", io.BytesIO(b"\x00" * 2048), "video/mp4")}, headers=ali).json()

    assert client.get("/sessions", headers=sara).json() == []
    assert client.get(f"/sessions/{session['id']}", headers=sara).status_code == 404
    assert client.put(f"/sessions/{session['id']}", json={"session_name": "hacked"}, headers=sara).status_code == 404
    assert client.delete(f"/sessions/{session['id']}", headers=sara).status_code == 404
    assert client.post(f"/sessions/{session['id']}/finish", headers=sara).status_code == 404
    assert client.post(f"/sessions/{session['id']}/deliveries", json={"line": "Off Stump", "length": "Good Length"}, headers=sara).status_code == 404
    assert client.get(f"/deliveries/{delivery['id']}", headers=sara).status_code == 404
    assert client.delete(f"/deliveries/{delivery['id']}", headers=sara).status_code == 404
    assert client.get(f"/videos/{video['id']}", headers=sara).status_code == 404
    assert client.get(f"/videos/{video['id']}/file", headers=sara).status_code == 404
    assert client.get("/reports/pdf", params={"session_id": session["id"]}, headers=sara).status_code == 404
    assert client.get("/dashboard/summary", headers=sara).json()["stats"]["total_deliveries"] == 0
    # Ali's data is untouched
    assert client.get(f"/sessions/{session['id']}", headers=ali).json()["session_name"] == "Nets practice"
