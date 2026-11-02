from uuid import uuid4

from fastapi.testclient import TestClient


def _register(client: TestClient, username: str) -> dict[str, str]:
    response = client.post(
        "/auth/register",
        json={"username": username, "password": "secret123"},
    )
    assert response.status_code == 201
    return {"Authorization": f"Bearer {response.json()['access_token']}"}


def _submit(client: TestClient, headers: dict[str, str], score: int, correct: int) -> None:
    payload = {
        "client_run_id": str(uuid4()),
        "mode": "survival",
        "score": score,
        "correct": correct,
        "attempted": correct,
        "best_combo": correct,
        "rescue_used": False,
    }
    assert client.post("/results", json=payload, headers=headers).status_code == 200


def test_leaderboard_is_public_and_excludes_practice(client: TestClient) -> None:
    first = _register(client, "alpha")
    second = _register(client, "bravo")
    _submit(client, first, score=100, correct=1)
    _submit(client, first, score=225, correct=2)
    _submit(client, second, score=100, correct=1)

    board = client.get("/leaderboard", params={"mode": "survival"})
    assert board.status_code == 200
    entries = board.json()["entries"]
    assert [row["username"] for row in entries] == ["alpha", "bravo"]
    assert entries[0]["score"] == 225
    assert entries[0]["rank"] == 1

    practice = client.get("/leaderboard", params={"mode": "practice"})
    assert practice.status_code == 422
