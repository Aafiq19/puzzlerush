from fastapi import APIRouter, Depends
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.db import get_db
from app.models import GameResult, User
from app.schemas import ResultCreate, ResultOut
from app.security import get_current_user

router = APIRouter(tags=["results"])


@router.post("/results", response_model=ResultOut)
def submit_result(
    body: ResultCreate,
    db: Session = Depends(get_db),
    current: User = Depends(get_current_user),
) -> GameResult:
    existing = db.scalar(
        select(GameResult).where(
            GameResult.user_id == current.id,
            GameResult.client_run_id == body.client_run_id,
        )
    )
    if existing is not None:
        return existing

    row = GameResult(
        user_id=current.id,
        client_run_id=body.client_run_id,
        mode=body.mode.value,
        level=body.level,
        score=body.score,
        correct=body.correct,
        attempted=body.attempted,
        best_combo=body.best_combo,
        rescue_used=body.rescue_used,
    )
    db.add(row)
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        existing = db.scalar(
            select(GameResult).where(
                GameResult.user_id == current.id,
                GameResult.client_run_id == body.client_run_id,
            )
        )
        if existing is None:
            raise
        return existing
    db.refresh(row)
    return row
