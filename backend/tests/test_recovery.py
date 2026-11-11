import threading
from datetime import UTC, datetime, timedelta

import jwt
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import sessionmaker

from app import recovery
from app.config import settings
from app.mail import FailingMailer, MailMessage, RecordingMailer, get_mailer
from app.main import app
from app.models import AuthRateEvent, Base, EmailVerificationToken, PasswordResetToken, User
from app.recovery import code_hash, reset_password
from app.security import verify_password

NEUTRAL = "If an account exists for that email, a reset code has been sent."
INVALID = "That reset code is invalid or has expired."


def _code(message: MailMessage) -> str:
    for line in message.body.splitlines():
        if line.isdigit() and len(line) == 6:
            return line
        if len(line) >= 20 and " " not in line:
            return line
    raise AssertionError("mail body did not contain a code")


def _register(
    client: TestClient,
    mailer: RecordingMailer,
    username: str = "aafiq",
    email: str | None = "aafiq@example.com",
    password: str = "secret123",
) -> dict:
    body: dict[str, str] = {"username": username, "password": password}
    if email is not None:
        body["email"] = email
    response = client.post("/auth/register", json=body)
    assert response.status_code == 201, response.text
    return response.json()


def _verify(client: TestClient, mailer: RecordingMailer, payload: dict, email: str) -> None:
    code = _code(mailer.messages[-1])
    confirmed = client.post(
        "/auth/email/confirm",
        json={"email": email, "code": code},
        headers={"Authorization": f"Bearer {payload['access_token']}"},
    )
    assert confirmed.status_code == 200, confirmed.text
    assert confirmed.json()["email_verified"] is True
    mailer.messages.clear()


def test_register_with_email_stays_unverified_until_confirm(
    client: TestClient, mailer: RecordingMailer
) -> None:
    created = _register(client, mailer)
    assert created["email"] == "aafiq@example.com"
    assert created["email_verified"] is False
    assert len(mailer.messages) == 1
    assert created["access_token"] not in mailer.messages[0].body
    assert "secret123" not in mailer.messages[0].body

    me = client.get("/me", headers={"Authorization": f"Bearer {created['access_token']}"})
    assert me.json()["email_verified"] is False
    _verify(client, mailer, created, "aafiq@example.com")


def test_register_without_email_still_works(client: TestClient, mailer: RecordingMailer) -> None:
    created = _register(client, mailer, email=None)
    assert created["email"] is None
    assert created["email_verified"] is False
    assert mailer.messages == []
    login = client.post(
        "/auth/login",
        json={"username": "aafiq", "password": "secret123"},
    )
    assert login.status_code == 200
    assert "ver" in jwt.decode(login.json()["access_token"], options={"verify_signature": False})


def test_duplicate_email_is_rejected(client: TestClient, mailer: RecordingMailer) -> None:
    _register(client, mailer, username="first", email="shared@example.com")
    conflict = client.post(
        "/auth/register",
        json={"username": "second", "password": "secret123", "email": "shared@example.com"},
    )
    assert conflict.status_code == 409
    assert conflict.json()["detail"] == "That email can't be used."


def test_verification_code_is_single_use_and_expiry_is_enforced(
    client: TestClient, mailer: RecordingMailer, monkeypatch
) -> None:
    created = _register(client, mailer)
    code = _code(mailer.messages[-1])
    headers = {"Authorization": f"Bearer {created['access_token']}"}
    first = client.post(
        "/auth/email/confirm",
        json={"email": "aafiq@example.com", "code": code},
        headers=headers,
    )
    assert first.status_code == 200
    reused = client.post(
        "/auth/email/confirm",
        json={"email": "aafiq@example.com", "code": code},
        headers=headers,
    )
    assert reused.status_code == 400
    assert reused.json()["detail"] == "That verification code is invalid or has expired."

    monkeypatch.setattr(settings, "reset_code_minutes", -1)
    mailer.messages.clear()
    requested = client.post(
        "/auth/email/request",
        json={"email": "next@example.com"},
        headers=headers,
    )
    assert requested.status_code == 200
    expired = client.post(
        "/auth/email/confirm",
        json={"email": "next@example.com", "code": _code(mailer.messages[-1])},
        headers=headers,
    )
    assert expired.status_code == 400
    me = client.get("/me", headers=headers)
    assert me.json()["email"] == "aafiq@example.com"
    assert me.json()["email_verified"] is True


def test_existing_user_can_add_and_replace_a_recovery_email(
    client: TestClient, mailer: RecordingMailer
) -> None:
    created = _register(client, mailer, email=None)
    headers = {"Authorization": f"Bearer {created['access_token']}"}
    added = client.post(
        "/auth/recovery-email",
        json={"email": "owner@example.com"},
        headers=headers,
    )
    assert added.status_code == 200
    assert "code" not in added.json()
    _verify(client, mailer, created, "owner@example.com")

    changed = client.post(
        "/auth/recovery-email",
        json={"email": "next@example.com"},
        headers=headers,
    )
    assert changed.status_code == 200
    me = client.get("/me", headers=headers)
    assert me.json()["email"] == "owner@example.com"
    assert me.json()["email_verified"] is True
    _verify(client, mailer, created, "next@example.com")
    me = client.get("/me", headers=headers)
    assert me.json()["email"] == "next@example.com"


def test_forgot_password_is_neutral_and_hides_the_code(
    client: TestClient, mailer: RecordingMailer
) -> None:
    created = _register(client, mailer, email="known@example.com")
    _verify(client, mailer, created, "known@example.com")
    known = client.post("/auth/forgot-password", json={"email": "known@example.com"})
    unknown = client.post("/auth/forgot-password", json={"email": "missing@example.com"})
    unverified = _register(client, mailer, username="other", email="plain@example.com")
    before = len(mailer.messages)
    pending = client.post("/auth/forgot-password", json={"email": "plain@example.com"})
    assert known.status_code == unknown.status_code == pending.status_code == 202
    assert known.json() == unknown.json() == pending.json() == {"message": NEUTRAL}
    assert _code(mailer.messages[0]) not in known.text
    assert len(mailer.messages) == before
    assert unverified["email_verified"] is False


def test_password_reset_replaces_the_hash_and_invalidates_jwts(
    client: TestClient, mailer: RecordingMailer
) -> None:
    created = _register(client, mailer)
    old_token = created["access_token"]
    _verify(client, mailer, created, "aafiq@example.com")
    client.post("/auth/forgot-password", json={"email": "aafiq@example.com"})
    code = _code(mailer.messages[-1])
    wrong = client.post(
        "/auth/reset-password",
        json={
            "email": "aafiq@example.com",
            "code": "000000",
            "password": "newpassword1",
        },
    )
    assert wrong.status_code == 400
    assert wrong.json()["detail"] == INVALID

    updated = client.post(
        "/auth/reset-password",
        json={"email": "aafiq@example.com", "code": code, "password": "newpassword1"},
    )
    assert updated.status_code == 200
    assert "access_token" not in updated.json()
    reused = client.post(
        "/auth/reset-password",
        json={"email": "aafiq@example.com", "code": code, "password": "anotherpass1"},
    )
    assert reused.status_code == 400
    assert reused.json()["detail"] == INVALID

    from app import db as dbmod

    assert dbmod.SessionLocal is not None
    db = dbmod.SessionLocal()
    try:
        user = db.scalar(select(User).where(User.username == "aafiq"))
        assert user is not None
        assert verify_password("newpassword1", user.password_hash)
        assert "newpassword1" not in user.password_hash
        assert user.token_version == 1
    finally:
        db.close()

    assert client.post(
        "/auth/login",
        json={"username": "aafiq", "password": "secret123"},
    ).status_code == 401
    signed_in = client.post(
        "/auth/login",
        json={"username": "aafiq", "password": "newpassword1"},
    )
    assert signed_in.status_code == 200
    assert client.get("/me", headers={"Authorization": f"Bearer {old_token}"}).status_code == 401
    assert (
        client.get(
            "/me",
            headers={"Authorization": f"Bearer {signed_in.json()['access_token']}"},
        ).status_code
        == 200
    )


def test_expired_reset_code_is_rejected(client: TestClient, mailer: RecordingMailer) -> None:
    created = _register(client, mailer)
    _verify(client, mailer, created, "aafiq@example.com")
    from app import db as dbmod

    assert dbmod.SessionLocal is not None
    db = dbmod.SessionLocal()
    try:
        user = db.scalar(select(User).where(User.username == "aafiq"))
        assert user is not None
        raw = "042819"
        db.add(
            PasswordResetToken(
                user_id=user.id,
                token_hash=code_hash(raw),
                expires_at=datetime.now(UTC) - timedelta(minutes=1),
            )
        )
        db.commit()
    finally:
        db.close()
    response = client.post(
        "/auth/reset-password",
        json={"email": "aafiq@example.com", "code": raw, "password": "newpassword1"},
    )
    assert response.status_code == 400
    assert response.json()["detail"] == INVALID
    assert client.post(
        "/auth/login",
        json={"username": "aafiq", "password": "secret123"},
    ).status_code == 200


def test_mail_failure_leaves_no_active_reset_token(
    client: TestClient, mailer: RecordingMailer
) -> None:
    created = _register(client, mailer)
    _verify(client, mailer, created, "aafiq@example.com")
    app.dependency_overrides[get_mailer] = lambda: FailingMailer()
    try:
        response = client.post("/auth/forgot-password", json={"email": "aafiq@example.com"})
    finally:
        app.dependency_overrides[get_mailer] = lambda: mailer
    assert response.status_code == 202
    assert response.json()["message"] == NEUTRAL
    from app import db as dbmod

    assert dbmod.SessionLocal is not None
    db = dbmod.SessionLocal()
    try:
        unused = db.scalar(
            select(func.count())
            .select_from(PasswordResetToken)
            .where(PasswordResetToken.used_at.is_(None))
        )
        assert int(unused or 0) == 0
    finally:
        db.close()


def test_reset_requests_are_rate_limited(
    client: TestClient, mailer: RecordingMailer, monkeypatch
) -> None:
    monkeypatch.setattr(settings, "auth_attempt_limit", 2)
    created = _register(client, mailer)
    _verify(client, mailer, created, "aafiq@example.com")
    body = {
        "email": "aafiq@example.com",
        "code": "000000",
        "password": "newpassword1",
    }
    assert client.post("/auth/reset-password", json=body).status_code == 400
    assert client.post("/auth/reset-password", json=body).status_code == 400
    blocked = client.post("/auth/reset-password", json=body)
    assert blocked.status_code == 400
    assert blocked.json()["detail"] == INVALID


def test_reset_code_is_six_digits_and_keeps_a_leading_zero(
    client: TestClient, mailer: RecordingMailer, monkeypatch
) -> None:
    created = _register(client, mailer)
    _verify(client, mailer, created, "aafiq@example.com")
    monkeypatch.setattr(recovery, "new_verification_code", lambda: "000001")
    sent = client.post("/auth/forgot-password", json={"email": "aafiq@example.com"})
    assert sent.status_code == 202
    assert sent.json()["message"] == NEUTRAL
    assert _code(mailer.messages[-1]) == "000001"
    assert "000001" not in sent.text
    updated = client.post(
        "/auth/reset-password",
        json={"email": "aafiq@example.com", "code": "000001", "password": "newpassword1"},
    )
    assert updated.status_code == 200
    from app import db as dbmod

    db = dbmod.SessionLocal()
    try:
        user = db.scalar(select(User).where(User.username == "aafiq"))
        assert user is not None
        assert "000001" not in user.password_hash
        stored = db.scalar(select(PasswordResetToken))
        assert stored is not None
        assert stored.token_hash == code_hash("000001")
        assert "000001" not in stored.token_hash
    finally:
        db.close()


def test_reset_code_must_be_six_digits(client: TestClient) -> None:
    short = client.post(
        "/auth/reset-password",
        json={"email": "aafiq@example.com", "code": "12345", "password": "newpassword1"},
    )
    letters = client.post(
        "/auth/reset-password",
        json={"email": "aafiq@example.com", "code": "12ab56", "password": "newpassword1"},
    )
    assert short.status_code == letters.status_code == 422


def test_reset_code_retries_after_a_hash_collision(
    client: TestClient, mailer: RecordingMailer, monkeypatch
) -> None:
    owner = _register(client, mailer, username="owner", email="owner@example.com")
    _verify(client, mailer, owner, "owner@example.com")
    other = _register(client, mailer, username="other", email="other@example.com")
    _verify(client, mailer, other, "other@example.com")
    from app import db as dbmod

    db = dbmod.SessionLocal()
    try:
        other_user = db.scalar(select(User).where(User.username == "other"))
        assert other_user is not None
        db.add(
            PasswordResetToken(
                user_id=other_user.id,
                token_hash=code_hash("111111"),
                expires_at=datetime.now(UTC) + timedelta(minutes=15),
            )
        )
        db.commit()
        other_id = other_user.id
    finally:
        db.close()
    codes = iter(["111111", "222222"])
    monkeypatch.setattr(recovery, "new_verification_code", lambda: next(codes))
    sent = client.post("/auth/forgot-password", json={"email": "owner@example.com"})
    assert sent.status_code == 202
    assert _code(mailer.messages[-1]) == "222222"
    db = dbmod.SessionLocal()
    try:
        other_token = db.scalar(
            select(PasswordResetToken).where(PasswordResetToken.user_id == other_id)
        )
        owner_user = db.scalar(select(User).where(User.username == "owner"))
        owner_token = db.scalar(
            select(PasswordResetToken).where(PasswordResetToken.user_id == owner_user.id)
        )
        assert other_token is not None and other_token.used_at is None
        assert other_token.token_hash == code_hash("111111")
        assert owner_token is not None and owner_token.token_hash == code_hash("222222")
    finally:
        db.close()


def test_reset_code_retries_when_flush_reports_a_collision(
    client: TestClient, mailer: RecordingMailer, monkeypatch
) -> None:
    created = _register(client, mailer)
    _verify(client, mailer, created, "aafiq@example.com")
    calls = {"n": 0}
    real = recovery._flush_reserved

    def flaky(db) -> None:
        calls["n"] += 1
        if calls["n"] == 1:
            raise IntegrityError("INSERT", {}, Exception("unique"))
        real(db)

    monkeypatch.setattr(recovery, "_flush_reserved", flaky)
    sent = client.post("/auth/forgot-password", json={"email": "aafiq@example.com"})
    assert sent.status_code == 202
    assert calls["n"] >= 2
    assert _code(mailer.messages[-1]).isdigit()
    assert len(_code(mailer.messages[-1])) == 6


def test_verification_mail_failure_does_not_consume_the_send_quota(
    client: TestClient, mailer: RecordingMailer, monkeypatch
) -> None:
    monkeypatch.setattr(settings, "auth_request_limit", 1)
    created = _register(client, mailer, email=None)
    headers = {"Authorization": f"Bearer {created['access_token']}"}
    app.dependency_overrides[get_mailer] = lambda: FailingMailer()
    try:
        failed = client.post(
            "/auth/recovery-email",
            json={"email": "owner@example.com"},
            headers=headers,
        )
    finally:
        app.dependency_overrides[get_mailer] = lambda: mailer
    assert failed.status_code == 503
    assert (
        failed.json()["detail"]
        == "We could not send the verification email. Try again in a moment."
    )
    me = client.get("/me", headers=headers)
    assert me.json()["email"] is None
    from app import db as dbmod

    assert dbmod.SessionLocal is not None
    db = dbmod.SessionLocal()
    try:
        unused = db.scalar(
            select(func.count())
            .select_from(EmailVerificationToken)
            .where(EmailVerificationToken.used_at.is_(None))
        )
        verify_rows = db.scalar(
            select(func.count())
            .select_from(AuthRateEvent)
            .where(AuthRateEvent.scope == "verify")
        )
        assert int(unused or 0) == 0
        assert int(verify_rows or 0) == 0
    finally:
        db.close()
    retry = client.post(
        "/auth/recovery-email",
        json={"email": "owner@example.com"},
        headers=headers,
    )
    assert retry.status_code == 200
    assert len(mailer.messages) == 1


def test_failed_reset_send_does_not_block_the_next_send(
    client: TestClient, mailer: RecordingMailer, monkeypatch
) -> None:
    monkeypatch.setattr(settings, "auth_request_limit", 1)
    created = _register(client, mailer)
    _verify(client, mailer, created, "aafiq@example.com")
    app.dependency_overrides[get_mailer] = lambda: FailingMailer()
    try:
        failed = client.post("/auth/forgot-password", json={"email": "aafiq@example.com"})
    finally:
        app.dependency_overrides[get_mailer] = lambda: mailer
    assert failed.status_code == 202
    assert failed.json()["message"] == NEUTRAL
    sent = client.post("/auth/forgot-password", json={"email": "aafiq@example.com"})
    assert sent.status_code == 202
    assert len(mailer.messages) == 1


def test_verification_requests_are_rate_limited(
    client: TestClient, mailer: RecordingMailer, monkeypatch
) -> None:
    monkeypatch.setattr(settings, "auth_request_limit", 1)
    created = _register(client, mailer, email=None)
    headers = {"Authorization": f"Bearer {created['access_token']}"}
    first = client.post(
        "/auth/email/request",
        json={"email": "owner@example.com"},
        headers=headers,
    )
    second = client.post(
        "/auth/email/request",
        json={"email": "owner@example.com"},
        headers=headers,
    )
    assert first.status_code == 200
    assert second.status_code == 429


def test_legacy_jwt_without_version_still_authenticates_version_zero(client: TestClient) -> None:
    created = client.post(
        "/auth/register",
        json={"username": "legacy", "password": "secret123"},
    )
    assert created.status_code == 201
    from app import db as dbmod

    assert dbmod.SessionLocal is not None
    db = dbmod.SessionLocal()
    try:
        user = db.scalar(select(User).where(User.username == "legacy"))
        assert user is not None
        user_id = user.id
    finally:
        db.close()
    legacy = jwt.encode(
        {"sub": str(user_id), "exp": datetime.now(UTC) + timedelta(minutes=5)},
        settings.jwt_secret,
        algorithm="HS256",
    )
    me = client.get("/me", headers={"Authorization": f"Bearer {legacy}"})
    assert me.status_code == 200


def test_concurrent_reset_cannot_consume_a_token_twice(tmp_path) -> None:
    engine = create_engine(
        f"sqlite+pysqlite:///{tmp_path}/reset.db",
        connect_args={"check_same_thread": False, "timeout": 5},
    )
    Base.metadata.create_all(engine)
    factory = sessionmaker(bind=engine, autoflush=False, autocommit=False)
    raw = "concurrent-reset-code-value-012345"
    db = factory()
    user = User(
        username="aafiq",
        password_hash="placeholder-hash",
        email="aafiq@example.com",
        email_verified=True,
        token_version=0,
    )
    db.add(user)
    db.commit()
    db.refresh(user)
    db.add(
        PasswordResetToken(
            user_id=user.id,
            token_hash=code_hash(raw),
            expires_at=datetime.now(UTC) + timedelta(minutes=15),
        )
    )
    db.commit()
    db.close()

    outcomes: list[str] = []

    def worker() -> None:
        session = factory()
        try:
            reset_password(session, "aafiq@example.com", raw, "newpassword1", "127.0.0.1")
            outcomes.append("ok")
        except Exception:
            outcomes.append("no")
        finally:
            session.close()

    first = threading.Thread(target=worker)
    second = threading.Thread(target=worker)
    first.start()
    second.start()
    first.join()
    second.join()
    assert sorted(outcomes) == ["no", "ok"]
    check = factory()
    try:
        stored = check.scalar(select(User).where(User.username == "aafiq"))
        assert stored is not None
        assert stored.token_version == 1
        assert verify_password("newpassword1", stored.password_hash)
    finally:
        check.close()
