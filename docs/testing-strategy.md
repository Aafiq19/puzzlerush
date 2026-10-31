# Testing strategy

## Gates (every implementation step)

When the relevant tree exists:

- `cd mobile && flutter analyze && flutter test`
- `cd backend && pytest`

Report the actual command output. Do not claim tests passed if they were not run.

## Dart unit tests

- Game engine: scoring, combo, lives, per-mode end conditions, ticks (`fake_async`).
- Answer-option generator.
- CSV parser (including the captured Fish API sample and malformed inputs).
- Puzzle repository: cache vs network, using fakes + `sqflite_common_ffi`.
- Sync service: success, duplicate, rejected, network failure, 401.

## Widget tests

Navigation, four answer options, tap → feedback, loading/retry, game-over summary.

## Backend

`pytest` with FastAPI `TestClient` against a dedicated test database:

- Auth: register, login, `/me`, duplicate username, bad token.
- Results: validation, idempotent `client_run_id`, leaderboard order.

## Manual (from Step 5 onward)

- Play each mode on an emulator.
- Airplane mode with cache / without cache.
- API down mid-run → retry holds the run.
- Sign in, play offline, reconnect → one PostgreSQL row.

## Honesty

A live Fish API call is only “tested” after a networked smoke test. Client-submitted scores are plausibility-checked, not cheat-proof.
