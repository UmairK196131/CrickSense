from tests.conftest import DEFAULT_PASSWORD, register


def test_register_returns_token_and_user(client):
    data = register(client)
    assert data["token_type"] == "bearer"
    assert data["user"]["email"] == "ali@example.com"
    assert "password" not in str(data).lower().replace("password_hash", "")


def test_password_is_hashed_not_stored_in_plain_text(client):
    from app.database import get_db
    from app.models import User

    register(client)
    db = next(client.app.dependency_overrides[get_db]())
    user = db.query(User).filter_by(email="ali@example.com").one()
    assert user.password_hash != DEFAULT_PASSWORD
    assert user.password_hash.startswith("$pbkdf2-sha256$")


def test_duplicate_email_rejected(client):
    register(client)
    response = client.post(
        "/auth/register",
        json={"full_name": "Someone", "email": "ALI@example.com", "password": DEFAULT_PASSWORD, "confirm_password": DEFAULT_PASSWORD},
    )
    assert response.status_code == 409


def test_register_validation(client):
    bad_email = client.post("/auth/register", json={"full_name": "A B", "email": "not-an-email", "password": "Abcdefg1", "confirm_password": "Abcdefg1"})
    weak = client.post("/auth/register", json={"full_name": "A B", "email": "a@b.com", "password": "short", "confirm_password": "short"})
    mismatch = client.post("/auth/register", json={"full_name": "A B", "email": "a@b.com", "password": "Abcdefg1", "confirm_password": "Abcdefg2"})
    assert bad_email.status_code == weak.status_code == mismatch.status_code == 422


def test_login_success_and_invalid_password(client):
    register(client)
    ok = client.post("/auth/login", json={"email": "ali@example.com", "password": DEFAULT_PASSWORD})
    assert ok.status_code == 200 and ok.json()["access_token"]
    wrong = client.post("/auth/login", json={"email": "ali@example.com", "password": "WrongPass1"})
    assert wrong.status_code == 401
    unknown = client.post("/auth/login", json={"email": "nobody@example.com", "password": DEFAULT_PASSWORD})
    assert unknown.status_code == 401
    assert wrong.json()["detail"] == unknown.json()["detail"]  # does not reveal which emails exist


def test_me_requires_valid_token(client, headers):
    assert client.get("/auth/me", headers=headers).json()["full_name"] == "Ali Raza"
    assert client.get("/auth/me").status_code == 401
    assert client.get("/auth/me", headers={"Authorization": "Bearer not-a-real-token"}).status_code == 401


def test_change_password(client, headers):
    wrong = client.post("/auth/change-password", json={"current_password": "Nope12345", "new_password": "NewPass2026", "confirm_new_password": "NewPass2026"}, headers=headers)
    assert wrong.status_code == 400
    ok = client.post("/auth/change-password", json={"current_password": DEFAULT_PASSWORD, "new_password": "NewPass2026", "confirm_new_password": "NewPass2026"}, headers=headers)
    assert ok.status_code == 200
    assert client.post("/auth/login", json={"email": "ali@example.com", "password": DEFAULT_PASSWORD}).status_code == 401
    assert client.post("/auth/login", json={"email": "ali@example.com", "password": "NewPass2026"}).status_code == 200
