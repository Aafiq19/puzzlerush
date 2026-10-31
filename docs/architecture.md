# PuzzleRush architecture

## Overview

A Flutter client owns gameplay, local SQLite, and optional sync. Puzzle images come from the university Fish API. Our FastAPI service stores users and submitted runs in PostgreSQL.

```
Flutter UI → controllers (provider) → GameEngine (pure Dart)
                                 → PuzzleRepository → Fish API / SQLite cache
                                 → SyncService → BackendApiClient → FastAPI → PostgreSQL
```

## Mobile layout (`mobile/lib/`)

| Area | Responsibility |
| --- | --- |
| `main.dart`, `app.dart` | Provider wiring, routes, theme |
| `core/` | Config, theme tokens, shared errors |
| `domain/` | `GameMode`, `GameState`, `GameEngine`, scoring, answer options |
| `data/puzzles/` | Fish client, CSV parser, puzzle DAO, repository |
| `data/results/` | Local run results and pending-sync rows |
| `data/backend/` | HTTP client for our API, auth repository, sync |
| `state/` | ChangeNotifiers (`GameController`, profile, auth, connectivity, leaderboard) |
| `ui/screens/`, `ui/widgets/` | Presentation only |

No extra interface layer by default. Pass dependencies through constructors so tests can inject fakes.

## Backend layout (`backend/app/`)

| Module | Responsibility |
| --- | --- |
| `main.py` | App factory and router includes |
| `config.py` | Environment settings |
| `db.py` | Engine / session (from Step 7) |
| `models.py`, `schemas.py` | Persistence and validation |
| `security.py` | Password hash and JWT |
| `routers/` | HTTP endpoints |

## Data flow

1. Player starts a mode → controller loads a puzzle (network if online, else cache).
2. Clock is held until the puzzle is ready.
3. Player taps an option → engine returns a new `GameState` and a `GameEvent`.
4. UI shows feedback; continue loads the next puzzle or game over.
5. Signed-in runs are written to `pending_sync` and uploaded when connectivity allows.

## Error handling

- Fish API failures: typed client error → retry UI; run preserved.
- Backend 401: keep pending row, prompt sign-in.
- Backend 422: mark pending row rejected (do not retry forever).
- Network / 5xx: increment attempts, retry later.
- Connectivity plugin is a hint; a successful HTTP call is proof.

## Authentication boundary

Guest play is default and fully local. JWT is required only to submit results and appear on the leaderboard. Leaderboard **read** needs connectivity, not an account. Guest runs are never uploaded.

## Testing

See `docs/testing-strategy.md`. Domain logic is unit-tested without Flutter. API clients use `http.MockClient`. SQLite tests use `sqflite_common_ffi`. Backend uses `pytest` + FastAPI `TestClient`.

## Design decisions

Recorded in `docs/adr/`: provider, SQLite cache, thin FastAPI + JWT, idempotent sync, wireframe rules + prototype visuals.
