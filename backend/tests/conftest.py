import pytest
from fastapi.testclient import TestClient

from app import db as dbmod
from app.mail import RecordingMailer, get_mailer
from app.main import app
from app.models import Base


@pytest.fixture
def mailer():
    box = RecordingMailer()
    app.dependency_overrides[get_mailer] = lambda: box
    yield box
    app.dependency_overrides.pop(get_mailer, None)


@pytest.fixture
def client(mailer: RecordingMailer):
    dbmod.configure_engine("sqlite+pysqlite:///:memory:")
    dbmod.init_db()
    with TestClient(app) as test_client:
        yield test_client
    if dbmod.engine is not None:
        Base.metadata.drop_all(bind=dbmod.engine)


@pytest.fixture
def auth_header(client: TestClient) -> dict[str, str]:
    response = client.post(
        "/auth/register",
        json={"username": "player_one", "password": "secret123"},
    )
    assert response.status_code == 201
    token = response.json()["access_token"]
    return {"Authorization": f"Bearer {token}"}
