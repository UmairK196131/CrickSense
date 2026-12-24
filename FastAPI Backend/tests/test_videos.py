import io
from pathlib import Path

from app.config import get_settings
from tests.conftest import add_delivery, make_session


def upload(client, headers, session_id, name="ball.mp4", content=b"\x00" * 4096, ctype="video/mp4", **form):
    return client.post(f"/sessions/{session_id}/videos", files={"video": (name, io.BytesIO(content), ctype)}, data=form, headers=headers)


def test_video_upload_list_stream_and_delete(client, headers):
    s = make_session(client, headers)
    response = upload(client, headers, s["id"], name="../../evil name.mp4")
    assert response.status_code == 201
    video = response.json()
    assert video["file_size"] == 4096
    assert video["file_name"].endswith(".mp4") and ".." not in video["file_name"] and " " not in video["file_name"]
    assert video["original_name"] == "../../evil name.mp4"  # kept for display only
    stored = Path(get_settings().upload_dir) / "videos"
    assert any(p.name == video["file_name"] for p in stored.rglob("*.mp4"))

    assert len(client.get(f"/sessions/{s['id']}/videos", headers=headers).json()) == 1
    assert client.get(f"/videos/{video['id']}", headers=headers).json()["id"] == video["id"]
    assert client.get(f"/videos/{video['id']}/file", headers=headers).content == b"\x00" * 4096

    assert client.delete(f"/videos/{video['id']}", headers=headers).status_code == 204
    assert client.get(f"/videos/{video['id']}", headers=headers).status_code == 404
    assert not any(p.name == video["file_name"] for p in stored.rglob("*.mp4"))


def test_video_upload_validation(client, headers):
    s = make_session(client, headers)
    assert upload(client, headers, s["id"], name="notes.txt", ctype="text/plain").status_code == 415
    assert upload(client, headers, s["id"], name="clip.exe", ctype="application/octet-stream").status_code == 415
    assert upload(client, headers, s["id"], content=b"").status_code == 400
    too_big = upload(client, headers, s["id"], content=b"\x00" * (1024 * 1024 + 1))  # tests set the limit to 1 MB
    assert too_big.status_code == 413
    assert client.get(f"/sessions/{s['id']}/videos", headers=headers).json() == []
    # Android galleries may send octet-stream; accepted when the extension is a video type
    assert upload(client, headers, s["id"], name="clip.3gp", ctype="application/octet-stream").status_code == 201


def test_video_can_be_linked_to_a_delivery(client, headers):
    s = make_session(client, headers)
    d = add_delivery(client, headers, s["id"])
    video = upload(client, headers, s["id"], delivery_id=str(d["id"])).json()
    assert client.get(f"/deliveries/{d['id']}", headers=headers).json()["video_id"] == video["id"]
    other = make_session(client, headers, "Other")
    assert upload(client, headers, other["id"], delivery_id=str(d["id"])).status_code == 422
    client.delete(f"/videos/{video['id']}", headers=headers)
    assert client.get(f"/deliveries/{d['id']}", headers=headers).json()["video_id"] is None
