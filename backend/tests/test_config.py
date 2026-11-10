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


def test_production_accepts_long_secret() -> None:
    loaded = Settings(
        environment="production",
        jwt_secret="a-sufficiently-long-test-secret-value-32",
    )
    assert not loaded.jwt_is_insecure