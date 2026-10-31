# PuzzleRush

Offline-first Flutter puzzle game for a university assignment. Puzzles come from the university Fish API. Gameplay rules live in the app. A thin FastAPI + PostgreSQL service will later handle optional accounts, result upload, and a leaderboard.

This repository currently contains **planning documentation** and a **runnable empty skeleton** (Step 1). Game screens and backend business logic are not implemented yet.

## Layout

- `mobile/` — Flutter application
- `backend/` — FastAPI service (`GET /health` only)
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

The app should show a centred **PuzzleRush** label.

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
cp .env.example .env   # optional for /health
uvicorn app.main:app --reload --host 127.0.0.1 --port 8000
```

Check: `curl http://127.0.0.1:8000/health` → `{"status":"ok"}`

```bash
cd backend
source .venv/bin/activate
pytest
```

## Local PostgreSQL

Used from Step 7 onward. Safe to start now:

```bash
docker compose up -d db
```

Default credentials are **local-dev only** (see `docker-compose.yml` and `.env.example`). Do not use them in a hosted environment. Never commit `.env`.

## Implementation workflow

See [docs/mvp-plan.md](docs/mvp-plan.md) and [AGENTS.md](AGENTS.md). Work one approved step at a time.
