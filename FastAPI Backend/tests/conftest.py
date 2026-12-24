"""Test setup: every test gets a fresh in-memory SQLite database and a temporary upload folder."""
import os
import shutil
import tempfile

UPLOAD_ROOT = tempfile.mkdtemp(prefix="cricksense-test-")
os.environ["CRICKSENSE_SECRET_KEY"] = "test-secret-key-not-for-production-0123456789"
os.environ["CRICKSENSE_UPLOAD_DIR"] = UPLOAD_ROOT
os.environ["CRICKSENSE_DATABASE_URL"] = "sqlite://"
os.environ["CRICKSENSE_MAX_VIDEO_SIZE_MB"] = "1"  # small limit so the size check can be tested quickly

import pytest  # noqa: E402
from fastapi.testclient import TestClient  # noqa: E402
from sqlalchemy import event  # noqa: E402
from sqlalchemy import create_engine  # noqa: E402
from sqlalchemy.orm import sessionmaker  # noqa: E402
from sqlalchemy.pool import StaticPool  # noqa: E402

from app.database import Base, get_db  # noqa: E402
from app.main import app  # noqa: E402
from app import models as _models  # noqa: E402,F401  (registers tables)


@pytest.fixture()
def client():
    engine = create_engine("sqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool)

    @event.listens_for(engine, "connect")
    def _fk(conn, _):
        conn.execute("PRAGMA foreign_keys=ON")

    Base.metadata.create_all(engine)
    TestingSession = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)

    def override_get_db():
        db = TestingSession()
        try:
            yield db
        finally:
            db.close()

    app.dependency_overrides[get_db] = override_get_db
    with TestClient(app) as c:
        yield c
    app.dependency_overrides.clear()
    engine.dispose()


def pytest_sessionfinish(session, exitstatus):
    shutil.rmtree(UPLOAD_ROOT, ignore_errors=True)


DEFAULT_PASSWORD = "Bowler2026"


def register(client, email="ali@example.com", name="Ali Raza", password=DEFAULT_PASSWORD):
    response = client.post(
        "/auth/register",
        json={"full_name": name, "email": email, "password": password, "confirm_password": password},
    )
    assert response.status_code == 201, response.text
    return response.json()


def auth_headers(client, email="ali@example.com", name="Ali Raza"):
    token = register(client, email=email, name=name)["access_token"]
    return {"Authorization": f"Bearer {token}"}


@pytest.fixture()
def headers(client):
    return auth_headers(client)


def make_session(client, headers, name="Nets practice"):
    response = client.post("/sessions", json={"session_name": name, "location": "University ground"}, headers=headers)
    assert response.status_code == 201, response.text
    return response.json()


def add_delivery(client, headers, session_id, **fields):
    body = {"line": "Off Stump", "length": "Good Length", "speed": 120.0, "is_accurate": True}
    body.update(fields)
    response = client.post(f"/sessions/{session_id}/deliveries", json=body, headers=headers)
    assert response.status_code == 201, response.text
    return response.json()
