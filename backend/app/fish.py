import base64
import hashlib
import logging
from datetime import UTC, datetime, timedelta

import httpx
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.config import settings
from app.models import AuthRateEvent

logger = logging.getLogger(__name__)

FISH_API_URL = "https://marcconrad.com/uob/fish/api.php?out=json&base64=yes"
PNG_SIGNATURE = b"\x89PNG"
MIN_COUNT = 0
MAX_COUNT = 20


class FishUpstreamError(Exception):
    """The university puzzle could not be used."""


def fetch_fish_puzzle(client: httpx.Client) -> dict[str, object]:
    try:
        response = client.get(FISH_API_URL)
    except httpx.HTTPError:
        logger.warning("fish upstream request failed")
        raise FishUpstreamError() from None
    if response.status_code != 200:
        logger.warning("fish upstream status %s", response.status_code)
        raise FishUpstreamError()
    try:
        payload = response.json()
    except ValueError:
        logger.warning("fish upstream body was not json")
        raise FishUpstreamError() from None
    if not isinstance(payload, dict):
        raise FishUpstreamError()
    question = payload.get("question")
    fish = _count(payload.get("fish"))
    chest = _count(payload.get("chest"))
    if not isinstance(question, str) or fish is None or chest is None:
        raise FishUpstreamError()
    compact = "".join(question.split())
    if not compact:
        raise FishUpstreamError()
    try:
        raw = base64.b64decode(compact, validate=True)
    except ValueError:
        raise FishUpstreamError() from None
    if not raw.startswith(PNG_SIGNATURE):
        raise FishUpstreamError()
    return {"question": question, "fish": fish, "chest": chest}


def allow_fish_request(db: Session, client_host: str) -> bool:
    subject = hashlib.sha256(f"fish-ip:{client_host}".encode()).hexdigest()
    cutoff = datetime.now(UTC) - timedelta(minutes=settings.fish_request_window_minutes)
    count = db.scalar(
        select(func.count())
        .select_from(AuthRateEvent)
        .where(
            AuthRateEvent.scope == "fish",
            AuthRateEvent.subject == subject,
            AuthRateEvent.created_at >= cutoff,
        )
    )
    if int(count or 0) >= settings.fish_request_limit:
        return False
    db.add(AuthRateEvent(scope="fish", subject=subject, created_at=datetime.now(UTC)))
    db.commit()
    return True


def _count(value: object) -> int | None:
    if isinstance(value, bool):
        return None
    if isinstance(value, int):
        parsed = value
    elif isinstance(value, float) and value.is_integer():
        parsed = int(value)
    elif isinstance(value, str) and value.strip().lstrip("-").isdigit():
        parsed = int(value.strip())
    else:
        return None
    if parsed < MIN_COUNT or parsed > MAX_COUNT:
        return None
    return parsed
