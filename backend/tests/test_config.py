import pytest
from pydantic import ValidationError

from app.config import InsecureJwtSecretError, Settings


def test_development_allows_placeholder_secret() -> None:
    loaded = Settings(
        environment="development",
        jwt_secret="change-me-in-env",
    )
    assert loaded.jwt_is_insecure
    assert loaded.environment == "development"


def test_production_rejects_placeholder_secret() -> None:
    with pytest.raises((InsecureJwtSecretError, ValidationError)):
        Settings(environment="production", jwt_secret="change-me-in-env")


def test_production_rejects_short_secret() -> None:
    with pytest.raises((InsecureJwtSecretError, ValidationError)):
        Settings(environment="production", jwt_secret="short-secret-value")


def test_gmail_smtp_settings_load_from_environment(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("SMTP_HOST", "smtp.gmail.com")
    monkeypatch.setenv("SMTP_PORT", "587")
    monkeypatch.setenv("SMTP_USERNAME", "sender@gmail.com")
    monkeypatch.setenv("SMTP_PASSWORD", "app-password-value")
    monkeypatch.setenv("SMTP_FROM", "sender@gmail.com")
    monkeypatch.setenv("SMTP_TLS", "true")
    loaded = Settings(_env_file=None)
    assert loaded.smtp_host == "smtp.gmail.com"
    assert loaded.smtp_port == 587
    assert loaded.smtp_username == "sender@gmail.com"
    assert loaded.smtp_from == "sender@gmail.com"
    assert loaded.smtp_tls is True
    assert loaded.smtp_password == "app-password-value"


def test_production_accepts_long_secret() -> None:
    loaded = Settings(
        environment="production",
        jwt_secret="a-sufficiently-long-test-secret-value-32",
    )
    assert not loaded.jwt_is_insecure