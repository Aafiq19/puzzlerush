from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Runtime configuration. Secrets come from the environment, never from source."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    app_name: str = "PuzzleRush API"
    database_url: str = "postgresql+psycopg://puzzlerush:puzzlerush@127.0.0.1:55432/puzzlerush"
    jwt_secret: str = "change-me-in-env"
    jwt_expire_minutes: int = 120


settings = Settings()
