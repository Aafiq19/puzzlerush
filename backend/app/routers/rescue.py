from collections.abc import Iterator

import httpx
from fastapi import APIRouter, Depends, HTTPException, Request, status
from sqlalchemy.orm import Session

from app.db import get_db
from app.fish import FishUpstreamError, allow_fish_request, fetch_fish_puzzle

router = APIRouter(tags=["rescue"])

UNAVAILABLE = "Rescue is unavailable right now."


def get_fish_client() -> Iterator[httpx.Client]:
    with httpx.Client(timeout=10.0) as client:
        yield client


def _client_host(request: Request) -> str:
    if request.client is None or not request.client.host:
        return "unknown"
    return request.client.host


@router.get("/rescue/puzzle")
def rescue_puzzle(
    request: Request,
    db: Session = Depends(get_db),
    client: httpx.Client = Depends(get_fish_client),
) -> dict[str, object]:
    if not allow_fish_request(db, _client_host(request)):
        raise HTTPException(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            detail=UNAVAILABLE,
        )
    try:
        return fetch_fish_puzzle(client)
    except FishUpstreamError:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail=UNAVAILABLE,
        ) from None
