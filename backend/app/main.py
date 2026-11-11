import logging
from contextlib import asynccontextmanager

from fastapi import FastAPI, Response, status

from app.config import settings
from app.db import configure_engine, init_db, probe_database
from app.routers import leaderboard, results
from app.routers.auth import me_router, router as auth_router
from app.routers.rescue import router as rescue_router

logger = logging.getLogger(__name__)


@asynccontextmanager
async def lifespan(app: FastAPI):
    from app.db import engine

    if engine is None:
        configure_engine()
    init_db()
    yield


def create_app() -> FastAPI:
    if settings.jwt_is_insecure:
        logger.warning(
            "JWT_SECRET is a placeholder or shorter than 32 characters. "
            "Set a long random JWT_SECRET in backend/.env before any real use."
        )
    app = FastAPI(title=settings.app_name, version="0.1.0", lifespan=lifespan)
    app.include_router(auth_router)
    app.include_router(me_router)
    app.include_router(results.router)
    app.include_router(leaderboard.router)
    app.include_router(rescue_router)

    @app.get("/health")
    def health(response: Response) -> dict[str, str]:
        database = probe_database()
        if database != "ok":
            response.status_code = status.HTTP_503_SERVICE_UNAVAILABLE
            return {"status": "degraded", "database": database}
        return {"status": "ok", "database": "ok"}

    return app


app = create_app()
