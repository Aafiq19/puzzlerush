from uuid import uuid4

from fastapi.testclient import TestClient
from sqlalchemy import func, select

from app import db as dbmod
from app.models import GameResult

VALID = {
    "mode": "survival",
    "score": 225,
    "correct": 2,
    "attempted": 2,
    "best_combo": 2,
    "rescue_used": False,
}


def test_submit_result_is_idempotent_on_client_run_id(
    client: TestClient,
    auth_header: dict[str, str],
) -> None:
    run_id = str(uuid4())
    payload = {"client_run_id": run_id, **VALID}
    first = client.post("/results", json=payload, headers=auth_header)
    second = client.post("/results", json=payload, headers=auth_header)
    assert first.status_code == 200
    assert second.status_code == 200
    assert first.json()["id"] == second.json()["id"]

    db = dbmod.SessionLocal()
    try:
        count = db.scalar(select(func.count()).select_from(GameResult))
        assert count == 1
    finally:
        db.close()


def test_implausible_score_returns_422(
    client: TestClient,
    auth_header: dict[str, str],
) -> None:
    payload = {
        "client_run_id": str(uuid4()),
        "mode": "puzzle_rush",
        "score": 99999,
        "correct": 1,
        "attempted": 1,
        "best_combo": 1,
        "rescue_used": False,
    }
    response = client.post("/results", json=payload, headers=auth_header)
    assert response.status_code == 422


def test_omitted_level_is_stored_as_level_one(
    client: TestClient,
    auth_header: dict[str, str],
) -> None:
    payload = {"client_run_id": str(uuid4()), **VALID}
    response = client.post("/results", json=payload, headers=auth_header)
    assert response.status_code == 200
    assert response.json()["level"] == 1

    db = dbmod.SessionLocal()
    try:
        row = db.scalar(select(GameResult))
        assert row is not None
        assert row.level == 1
    finally:
        db.close()


def test_level_outside_one_to_five_returns_422(
    client: TestClient,
    auth_header: dict[str, str],
) -> None:
    payload = {"client_run_id": str(uuid4()), **VALID, "level": 0}
    response = client.post("/results", json=payload, headers=auth_header)
    assert response.status_code == 422


def test_unauthenticated_submit_returns_401(client: TestClient) -> None:
    payload = {"client_run_id": str(uuid4()), **VALID}
    response = client.post("/results", json=payload)
    assert response.status_code == 401
