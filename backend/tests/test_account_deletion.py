from uuid import uuid4

from fastapi.testclient import TestClient
from sqlalchemy import func, select

from app import db as dbmod
from app.models import EmailVerificationToken, GameResult, PasswordResetToken, User

VALID = {
    "mode": "survival",
    "score": 100,
    "correct": 1,
    "attempted": 1,
    "best_combo": 1,
    "rescue_used": False,
}


def _register(client: TestClient, username: str) -> dict:
    response = client.post(
        "/auth/register",
        json={"username": username, "password": "secret123", "email": f"{username}@example.com"},
    )
    assert response.status_code == 201, response.text
    return response.json()


def _count(model) -> int:
    db = dbmod.SessionLocal()
    try:
        return int(db.scalar(select(func.count()).select_from(model)) or 0)
    finally:
        db.close()


def test_wrong_password_does_not_delete_the_account(client: TestClient) -> None:
    created = _register(client, "aafiq")
    headers = {"Authorization": f"Bearer {created['access_token']}"}
    submitted = client.post(
        "/results",
        json={"client_run_id": str(uuid4()), **VALID},
        headers=headers,
    )
    assert submitted.status_code == 200
    rejected = client.request(
        "DELETE",
        "/auth/account",
        json={"password": "wrongpass1"},
        headers=headers,
    )
    assert rejected.status_code == 401
    assert rejected.json()["detail"] == "Incorrect password."
    assert _count(User) == 1
    assert _count(GameResult) == 1
    assert _count(EmailVerificationToken) == 1
    assert client.get("/me", headers=headers).status_code == 200


def test_delete_account_removes_only_that_user(client: TestClient, mailer) -> None:
    owner = _register(client, "aafiq")
    other = _register(client, "other")
    owner_headers = {"Authorization": f"Bearer {owner['access_token']}"}
    other_headers = {"Authorization": f"Bearer {other['access_token']}"}
    code = next(
        line
        for line in mailer.messages[-1].body.splitlines()
        if line.isdigit() and len(line) == 6
    )
    confirmed = client.post(
        "/auth/email/confirm",
        json={"email": "other@example.com", "code": code},
        headers=other_headers,
    )
    assert confirmed.status_code == 200
    client.post("/auth/forgot-password", json={"email": "other@example.com"})
    owner_run = client.post(
        "/results",
        json={"client_run_id": str(uuid4()), **VALID},
        headers=owner_headers,
    )
    other_run = client.post(
        "/results",
        json={"client_run_id": str(uuid4()), **VALID},
        headers=other_headers,
    )
    assert owner_run.status_code == other_run.status_code == 200

    deleted = client.request(
        "DELETE",
        "/auth/account",
        json={"password": "secret123"},
        headers=owner_headers,
    )
    assert deleted.status_code == 204
    assert deleted.content == b""
    assert client.get("/me", headers=owner_headers).status_code == 401
    assert client.get("/me", headers=other_headers).status_code == 200

    db = dbmod.SessionLocal()
    try:
        users = db.scalars(select(User)).all()
        assert [user.username for user in users] == ["other"]
        remaining = users[0]
        results = db.scalars(select(GameResult)).all()
        assert len(results) == 1
        assert results[0].user_id == remaining.id
        tokens = db.scalars(select(EmailVerificationToken)).all()
        resets = db.scalars(select(PasswordResetToken)).all()
        assert all(row.user_id == remaining.id for row in tokens)
        assert all(row.user_id == remaining.id for row in resets)
        assert resets
    finally:
        db.close()
