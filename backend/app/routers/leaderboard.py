from uuid import UUID

from fastapi import APIRouter, Depends, Query
from sqlalchemy import select
from sqlalchemy.orm import Session, joinedload

from app.db import get_db
from app.models import GameResult
from app.schemas import GameMode, LeaderboardEntry, LeaderboardOut

router = APIRouter(tags=["leaderboard"])


@router.get("/leaderboard", response_model=LeaderboardOut)
def leaderboard(
    mode: GameMode = Query(...),
    level: int = Query(default=1, ge=1, le=5),
    db: Session = Depends(get_db),
) -> LeaderboardOut:
    rows = db.scalars(
        select(GameResult)
        .options(joinedload(GameResult.user))
        .where(GameResult.mode == mode.value, GameResult.level == level)
        .order_by(GameResult.score.desc(), GameResult.created_at.asc())
    ).all()

    seen: set[UUID] = set()
    entries: list[LeaderboardEntry] = []
    for row in rows:
        if row.user_id in seen:
            continue
        seen.add(row.user_id)
        entries.append(
            LeaderboardEntry(
                rank=len(entries) + 1,
                username=row.user.username,
                score=row.score,
                correct=row.correct,
                rescue_used=row.rescue_used,
            )
        )
        if len(entries) >= 50:
            break
    return LeaderboardOut(mode=mode, level=level, entries=entries)
