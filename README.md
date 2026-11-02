# PuzzleRush

Offline-first Flutter math puzzle game for a university assignment. The main game generates questions locally. The university Fish API is used only for a last-life rescue (`fish` and `chest` counts plus the puzzle image). A thin FastAPI + PostgreSQL service handles optional accounts, result upload, and a leaderboard.

Assignment evidence: [docs/evidence.md](docs/evidence.md).

## Layout

- `mobile/` — Flutter application
- `backend/` — FastAPI service (auth, results, leaderboard)
- `docs/` — architecture, API analysis, MVP steps, ADRs, evidence
- `wireframe.pdf.pdf` / `prototype.pdf.pdf` — university design files

## Prerequisites

- Flutter 3.41+ (Dart 3.11+)
- Python 3.12 or 3.14
- Docker Desktop (for local PostgreSQL)

## Clean clone — play offline (no backend)

```bash
cd mobile
flutter pub get
flutter run
```

Play is fully local. Sign-in and the online leaderboard need the API below.

Android emulator talking to a host API:

```bash
flutter run --dart-define=BACKEND_URL=http://10.0.2.2:8000
```

## Clean clone — optional API and database

```bash
docker compose up -d db
cd backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
uvicorn app.main:app --reload --host 127.0.0.1 --port 8000
```

Compose Postgres is on **55432** so it does not collide with Homebrew Postgres on 5432. Default credentials in `docker-compose.yml` / `.env.example` are **local-dev only**. Never commit `.env`.

Check `http://127.0.0.1:8000/health` and Swagger at `http://127.0.0.1:8000/docs`.

- `POST /auth/register`, `POST /auth/login`, `GET /me`
- `POST /results` (JWT, idempotent on `client_run_id`)
- `GET /leaderboard?mode=puzzle_rush|survival` (public; Practice is rejected)

## Tests

```bash
cd mobile && flutter analyze && flutter test
cd backend && source .venv/bin/activate && pytest
```

Live Fish API (optional):

```bash
cd mobile && FISH_API_SMOKE=1 flutter test test/data/fish/fish_api_smoke_test.dart
```

## Implementation workflow

See [docs/mvp-plan.md](docs/mvp-plan.md) and [AGENTS.md](AGENTS.md).
