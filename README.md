# PuzzleRush

Offline-first Flutter math puzzle game for a university assignment. The main game generates questions locally. The university Fish API is used only for a last-life rescue (`fish` and `chest` counts plus the puzzle image). A thin FastAPI + PostgreSQL service handles optional accounts, result upload, and a leaderboard.

## Layout

- `mobile/` — Flutter application
- `backend/` — FastAPI service (auth, results, leaderboard)
- `docs/` — architecture, API analysis, MVP steps, ADRs
- `wireframe.pdf.pdf` / `prototype.pdf.pdf` — university design files

## Prerequisites

- Flutter 3.41+ (Dart 3.11+)
- Python 3.12 or 3.14
- Docker (for local PostgreSQL)

## Run the mobile app

```bash
cd mobile
flutter pub get
flutter run
```

The app opens on the Home dashboard. Play is offline. Sign in from Profile to upload Survival and Puzzle Rush scores. Android emulator: `flutter run --dart-define=BACKEND_URL=http://10.0.2.2:8000`.

```bash
cd mobile
flutter analyze
flutter test
```

## Run the API

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
uvicorn app.main:app --reload --host 127.0.0.1 --port 8000
```

PostgreSQL must be running (`docker compose up -d db`). Check `GET /health` and open Swagger at `http://127.0.0.1:8000/docs`.

- `POST /auth/register`, `POST /auth/login`, `GET /me`
- `POST /results` (JWT, idempotent on `client_run_id`)
- `GET /leaderboard?mode=puzzle_rush|survival` (public; Practice is rejected)

```bash
cd backend
source .venv/bin/activate
pytest
```

## Local PostgreSQL

Used from Step 8 onward. Safe to start now:

```bash
docker compose up -d db
```

The Compose database is published on **55432** so it does not collide with a Homebrew/Postgres.app instance on 5432. Use `127.0.0.1` in `DATABASE_URL` so the client does not hit IPv6 localhost. Default credentials are **local-dev only** (see `docker-compose.yml` and `.env.example`). Do not use them in a hosted environment. Never commit `.env`.

## Implementation workflow

See [docs/mvp-plan.md](docs/mvp-plan.md) and [AGENTS.md](AGENTS.md). Work one approved step at a time.
