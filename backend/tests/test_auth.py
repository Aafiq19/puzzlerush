from fastapi.testclient import TestClient


def test_register_login_and_me(client: TestClient) -> None:
    created = client.post(
        "/auth/register",
        json={"username": "aafiq", "password": "secret123"},
    )
    assert created.status_code == 201
    token = created.json()["access_token"]

    me = client.get("/me", headers={"Authorization": f"Bearer {token}"})
    assert me.status_code == 200
    assert me.json()["username"] == "aafiq"

    login = client.post(
        "/auth/login",
        json={"username": "aafiq", "password": "secret123"},
    )
    assert login.status_code == 200
    assert login.json()["username"] == "aafiq"


def test_duplicate_username_returns_409(client: TestClient) -> None:
    body = {"username": "taken_user", "password": "secret123"}
    assert client.post("/auth/register", json=body).status_code == 201
    conflict = client.post("/auth/register", json=body)
    assert conflict.status_code == 409


def test_bad_login_and_bad_token_return_401(client: TestClient) -> None:
    client.post("/auth/register", json={"username": "real_user", "password": "secret123"})
    bad_login = client.post(
        "/auth/login",
        json={"username": "real_user", "password": "wrongpass"},
    )
    assert bad_login.status_code == 401

    missing = client.get("/me")
    assert missing.status_code == 401

    invalid = client.get("/me", headers={"Authorization": "Bearer not-a-jwt"})
    assert invalid.status_code == 401
