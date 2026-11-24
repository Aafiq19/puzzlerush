import re
from enum import StrEnum
from uuid import UUID

from pydantic import BaseModel, Field, field_validator, model_validator

USERNAME_PATTERN = re.compile(r"^[A-Za-z0-9_]{3,32}$")
PUZZLE_RUSH_ROUND_LIMIT = 10


class GameMode(StrEnum):
    puzzle_rush = "puzzle_rush"
    survival = "survival"


EMAIL_PATTERN = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")


def normalize_email(value: str) -> str:
    cleaned = value.strip().lower()
    if not EMAIL_PATTERN.fullmatch(cleaned) or len(cleaned) > 254:
        raise ValueError("Enter a valid email address.")
    return cleaned


class RegisterRequest(BaseModel):
    username: str
    password: str = Field(min_length=8, max_length=72)
    email: str | None = None

    @field_validator("username")
    @classmethod
    def username_format(cls, value: str) -> str:
        trimmed = value.strip()
        if not USERNAME_PATTERN.fullmatch(trimmed):
            raise ValueError("username must be 3-32 letters, digits, or underscores")
        return trimmed

    @field_validator("email")
    @classmethod
    def email_format(cls, value: str | None) -> str | None:
        if value is None or not value.strip():
            return None
        return normalize_email(value)


class LoginRequest(BaseModel):
    username: str
    password: str = Field(min_length=8, max_length=72)


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    username: str
    email: str | None = None
    email_verified: bool = False


class UserOut(BaseModel):
    id: UUID
    username: str
    email: str | None = None
    email_verified: bool = False

    model_config = {"from_attributes": True}


class MessageResponse(BaseModel):
    message: str


class EmailRequest(BaseModel):
    email: str

    @field_validator("email")
    @classmethod
    def email_format(cls, value: str) -> str:
        return normalize_email(value)


class EmailConfirmRequest(BaseModel):
    email: str
    code: str = Field(pattern=r"^\d{6}$")

    @field_validator("email")
    @classmethod
    def email_format(cls, value: str) -> str:
        return normalize_email(value)


class DeleteAccountRequest(BaseModel):
    password: str = Field(min_length=8, max_length=72)


class PasswordResetRequest(BaseModel):
    email: str

    @field_validator("email")
    @classmethod
    def email_format(cls, value: str) -> str:
        return normalize_email(value)


class PasswordResetConfirmRequest(BaseModel):
    email: str
    code: str = Field(pattern=r"^\d{6}$")
    password: str = Field(min_length=8, max_length=72)

    @field_validator("email")
    @classmethod
    def email_format(cls, value: str) -> str:
        return normalize_email(value)


class ResultCreate(BaseModel):
    client_run_id: UUID
    mode: GameMode
    score: int = Field(ge=0)
    correct: int = Field(ge=0)
    attempted: int = Field(ge=0)
    best_combo: int = Field(ge=0)
    rescue_used: bool = False
    level: int = Field(default=1, ge=1, le=5)

    @model_validator(mode="after")
    def plausible(self) -> "ResultCreate":
        if self.correct > self.attempted:
            raise ValueError("correct cannot exceed attempted")
        if self.mode == GameMode.puzzle_rush and self.attempted > PUZZLE_RUSH_ROUND_LIMIT:
            raise ValueError("Puzzle Rush allows at most 10 attempted rounds")
        if self.correct == 0:
            if self.score != 0 or self.best_combo != 0:
                raise ValueError("score and combo must be 0 when nothing is correct")
            return self
        if self.best_combo < 1 or self.best_combo > self.correct:
            raise ValueError("best_combo is out of range")
        minimum = 100 * self.correct
        maximum = _max_score(self.correct)
        if self.score < minimum or self.score > maximum:
            raise ValueError("score is not plausible for this correct count")
        return self


class ResultOut(BaseModel):
    id: UUID
    client_run_id: UUID
    mode: GameMode
    score: int
    correct: int
    attempted: int
    best_combo: int
    rescue_used: bool
    level: int

    model_config = {"from_attributes": True}


class LeaderboardEntry(BaseModel):
    rank: int
    username: str
    score: int
    correct: int
    rescue_used: bool


class LeaderboardOut(BaseModel):
    mode: GameMode
    level: int
    entries: list[LeaderboardEntry]


def _max_score(correct: int) -> int:
    if correct <= 0:
        return 0
    if correct == 1:
        return 100
    if correct == 2:
        return 225
    return 225 + 150 * (correct - 2)
