from pydantic import AliasChoices, Field, model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict

PLACEHOLDER_JWT_SECRETS = frozenset(
    {
        "change-me-in-env",
        "replace-with-a-long-random-string",
    }
)
MIN_PRODUCTION_JWT_SECRET_LENGTH = 32


class InsecureJwtSecretError(RuntimeError):
    """Raised when production would start with a placeholder or short JWT secret."""


class Settings(BaseSettings):
    """Runtime configuration. Secrets come from the environment, never from source."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
        populate_by_name=True,
    )

    app_name: str = "PuzzleRush API"
    database_url: str = "postgresql+psycopg://puzzlerush:puzzlerush@127.0.0.1:55432/puzzlerush"
    jwt_secret: str = "change-me-in-env"
    jwt_expire_minutes: int = 120
    smtp_host: str = ""
    smtp_port: int = 587
    smtp_username: str = ""
    smtp_password: str = ""
    smtp_from: str = ""
    smtp_tls: bool = True
    reset_code_minutes: int = 15
    auth_request_limit: int = 5
    auth_request_window_minutes: int = 60
    auth_attempt_limit: int = 8
    auth_attempt_window_minutes: int = 15
    fish_request_limit: int = 30
    fish_request_window_minutes: int = 60
    environment: str = Field(
        default="development",
        validation_alias=AliasChoices("PUZZLERUSH_ENV", "ENVIRONMENT"),
    )

    @property
    def jwt_is_insecure(self) -> bool:
        secret = self.jwt_secret.strip()
        return secret in PLACEHOLDER_JWT_SECRETS or len(secret) < MIN_PRODUCTION_JWT_SECRET_LENGTH

    @model_validator(mode="after")
    def reject_insecure_production_secret(self) -> "Settings":
        if self.environment.strip().lower() == "production" and self.jwt_is_insecure:
            raise InsecureJwtSecretError(
                "Production requires JWT_SECRET of at least "
                f"{MIN_PRODUCTION_JWT_SECRET_LENGTH} characters and not a placeholder."
            )
        return self


settings = Settings()
