import pytest

from app.config import Settings
from app.mail import MailDeliveryError, MailMessage, SmtpMailer


def _gmail_settings(**overrides: str) -> Settings:
    values: dict[str, object] = {
        "smtp_host": "smtp.gmail.com",
        "smtp_port": 587,
        "smtp_username": "sender@gmail.com",
        "smtp_password": "app-password-value",
        "smtp_from": "sender@gmail.com",
        "smtp_tls": True,
    }
    values.update(overrides)
    return Settings(_env_file=None, **values)


def test_smtp_mailer_uses_gmail_as_sender_and_player_as_recipient(monkeypatch: pytest.MonkeyPatch) -> None:
    captured: dict[str, object] = {}

    class FakeSMTP:
        def __init__(self, host: str, port: int, timeout: int | None = None) -> None:
            captured["host"] = host
            captured["port"] = port

        def __enter__(self) -> "FakeSMTP":
            return self

        def __exit__(self, *args: object) -> bool:
            return False

        def starttls(self) -> None:
            captured["tls"] = True

        def login(self, user: str, password: str) -> None:
            captured["user"] = user

        def send_message(self, email: object) -> None:
            captured["from"] = email["From"]
            captured["to"] = email["To"]

    monkeypatch.setattr("app.mail.smtplib.SMTP", FakeSMTP)
    SmtpMailer(_gmail_settings()).send(
        MailMessage(to="player@example.com", subject="Verify your PuzzleRush email", body="code")
    )
    assert captured["host"] == "smtp.gmail.com"
    assert captured["port"] == 587
    assert captured["tls"] is True
    assert captured["user"] == "sender@gmail.com"
    assert captured["from"] == "sender@gmail.com"
    assert captured["to"] == "player@example.com"


def test_blank_app_password_does_not_open_a_socket(monkeypatch: pytest.MonkeyPatch) -> None:
    def refuse_socket(*args: object, **kwargs: object) -> None:
        raise AssertionError("SMTP socket should not open")

    monkeypatch.setattr("app.mail.smtplib.SMTP", refuse_socket)
    mailer = SmtpMailer(_gmail_settings(smtp_password=""))
    with pytest.raises(MailDeliveryError):
        mailer.send(MailMessage(to="player@example.com", subject="Reset", body="code"))
