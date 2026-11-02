from contextlib import asynccontextmanager

from fastapi import FastAPI

from app.config import settings
from app.db import configure_engine, init_db
from app.routers import leaderboard, results
from app.routers.auth import me_router, router as auth_router


@asynccontextmanager
async def lifespan(app: FastAPI):
    from app.db import engine

    if engine is None:
        configure_engine()
    init_db()
    yield


def create_app() -> FastAPI:
    app = FastAPI(title=settings.app_name, version="0.1.0", lifespan=lifespan)
    app.include_router(auth_router)
    app.include_router(me_router)
    app.include_router(results.router)
    app.include_router(leaderboard.router)

    @app.get("/health")
    def health() -> dict[str, str]:
        return {"status": "ok"}

    return app


app = create_app()
