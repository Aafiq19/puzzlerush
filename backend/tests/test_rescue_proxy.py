import base64

import httpx
from fastapi.testclient import TestClient

from app.config import settings
from app.fish import FISH_API_URL
from app.main import app
from app.routers.rescue import get_fish_client

PNG = (
    "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=="
)


def _install(handler) -> None:
    app.dependency_overrides[get_fish_client] = lambda: httpx.Client(
        transport=httpx.MockTransport(handler)
    )


def _clear() -> None:
    app.dependency_overrides.pop(get_fish_client, None)


def test_rescue_puzzle_returns_image_and_counts_only(client: TestClient) -> None:
    seen: list[str] = []

    def handler(request: httpx.Request) -> httpx.Response:
        seen.append(str(request.url))
        return httpx.Response(200, json={"question": PNG, "fish": 6, "chest": 3, "answer": 9})

    _install(handler)
    try:
        response = client.get("/rescue/puzzle")
    finally:
        _clear()
    assert response.status_code == 200
    assert response.json() == {"question": PNG, "fish": 6, "chest": 3}
    assert seen == [FISH_API_URL]
    assert base64.b64decode(response.json()["question"]).startswith(b"\x89PNG")


def test_upstream_failure_hides_the_body(client: TestClient) -> None:
    def handler(request: httpx.Request) -> httpx.Response:
        return httpx.Response(500, text="upstream-secret-body")

    _install(handler)
    try:
        response = client.get("/rescue/puzzle")
    finally:
        _clear()
    assert response.status_code == 503
    assert response.json()["detail"] == "Rescue is unavailable right now."
    assert "upstream-secret-body" not in response.text


def test_non_png_is_rejected(client: TestClient) -> None:
    def handler(request: httpx.Request) -> httpx.Response:
        encoded = base64.b64encode(b"not-a-png").decode()
        return httpx.Response(200, json={"question": encoded, "fish": 1, "chest": 1})

    _install(handler)
    try:
        response = client.get("/rescue/puzzle")
    finally:
        _clear()
    assert response.status_code == 503


def test_rate_limit_does_not_call_upstream(client: TestClient, monkeypatch) -> None:
    monkeypatch.setattr(settings, "fish_request_limit", 1)
    calls = 0

    def handler(request: httpx.Request) -> httpx.Response:
        nonlocal calls
        calls += 1
        return httpx.Response(200, json={"question": PNG, "fish": 2, "chest": 2})

    _install(handler)
    try:
        first = client.get("/rescue/puzzle")
        second = client.get("/rescue/puzzle")
    finally:
        _clear()
    assert first.status_code == 200
    assert second.status_code == 429
    assert second.json()["detail"] == "Rescue is unavailable right now."
    assert calls == 1
