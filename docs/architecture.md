# PuzzleRush architecture

## Overview

A Flutter client owns the main math game, local SQLite, and optional result sync. Rescue images come from our FastAPI service, which is the only caller of the university Fish API. FastAPI also stores users and submitted runs in PostgreSQL.

```
Flutter UI → GameController → GameEngine + MathPuzzleGenerator
           → RescueController → RescuePuzzleRepository → FishApiClient → FastAPI → Fish API
                             → RescueQuestionGenerator
           → SyncService → BackendApiClient → FastAPI → PostgreSQL
```

The main game never imports Fish API code. The only link is a `RescueOutcome` returned from the rescue route.

## Mobile layout (`mobile/lib/`)

| Area | Responsibility |
| --- | --- |
| `main.dart`, `app.dart` | Provider wiring, routes, theme |
| `core/` | Config, theme tokens, shared errors |
| `domain/` | `GameMode`, `GameState`, `GameEngine`, `MathPuzzleGenerator`, `answer_options`, `RescueQuestionGenerator` |
| `data/fish/` | Rescue client for our API, JSON parse, PNG check, rescue cache DAO, `RescuePuzzleRepository` |
| `data/sqlite_stats_repository.dart` | Local finished-run statistics |
| `data/api/` | HTTP client for our API, auth repository, pending sync |
| `state/` | ChangeNotifiers (`GameController`, `RescueController`, profile, auth, leaderboard). Connectivity is a stream in `main.dart`, not a ChangeNotifier. |
| `ui/screens/`, `ui/widgets/` | Presentation only |

No extra interface layer by default. Pass dependencies through constructors so tests can inject fakes.

## Backend layout (`backend/app/`)

| Module | Responsibility |
| --- | --- |
| `main.py` | App factory and router includes |
| `config.py` | Environment settings |
| `db.py` | Engine / session (from Step 8) |
| `models.py`, `schemas.py` | Persistence and validation |
| `security.py` | Password hash and JWT |
| `fish.py`, `routers/rescue.py` | University Fish API fetch for rescue only |
| `routers/` | HTTP endpoints |

## Data flow

1. Player starts a mode → `GameController` asks `MathPuzzleGenerator` for a question (always local).
2. Player taps an option → engine returns a new `GameState` and a `GameEvent`.
3. UI shows feedback. Continue loads the next puzzle or Game Over.
4. If the last life would be lost and rescue is unused → offer dialog.
5. If accepted → the app asks our API for a rescue puzzle (or uses the SQLite cache). The API fetches the university Fish API. The phone generates a question from `fish`/`chest`. After the image is decoded, a six-second wall-clock countdown starts. The player answers once.
6. `RescueOutcome` (`succeeded | failed | unavailable | declined`) is popped back. Success sets lives to 1 and continues; otherwise Game Over.
7. Signed-in runs are written to `pending_sync` and uploaded when connectivity allows.

## Error handling

- Fish API / decode / invalid counts: typed `FishApiError` → rescue unavailable → Game Over. The main run is not left stuck.
- Offline with a cached rescue puzzle: rescue can proceed.
- Offline with no cache: rescue unavailable.
- Backend 401: keep pending row, prompt sign-in.
- Backend 422: mark pending row rejected (do not retry forever).
- Network / 5xx: increment attempts, retry later.
- Connectivity plugin is a hint; a successful HTTP call is proof.

## Authentication boundary

Guest play is default and fully local. JWT is required only to submit results and appear on the leaderboard. Leaderboard **read** needs connectivity, not an account. Guest runs are never uploaded.

## Testing

See `docs/testing-strategy.md`. Domain logic is unit-tested without Flutter. API clients use `http.MockClient`. SQLite tests use `sqflite_common_ffi`. Backend uses `pytest` + FastAPI `TestClient`.

## Design decisions

Recorded in `docs/adr/`: provider, SQLite for results and a small rescue cache, thin FastAPI + JWT (Bearer, not cookies), idempotent sync, wireframe rules + prototype visuals, math main game + Fish API rescue, six-second wall-clock rescue countdown.
