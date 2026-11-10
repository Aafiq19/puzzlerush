# Testing strategy

## Gates (every implementation step)

When the relevant tree exists:

- `cd mobile && flutter analyze && flutter test`
- `cd backend && pytest`

Report the actual command output. Do not claim tests passed if they were not run.

## Dart unit tests

- Math puzzle generator: seeded, integer answers ≥ 0, exact division, four options with one correct.
- Game engine: scoring, combo, lives, per-mode end conditions, ticks (`fake_async`).
- Rescue eligibility: last life, once per run, Practice never, total-time expiry never.
- Rescue question generator: equal share only when `fish % chest == 0` and `chest >= 2`; total always valid; zeros handled; answer matches the template.
- Fish JSON parser (fixtures and malformed inputs).
- Rescue cache: network first, then cache; used once.
- Sync service: success, duplicate, rejected, network failure, 401.
- Auth: username/password validators, `/me` success, `/me` 401, `/me` network keeps the token.
- Rescue controller: image-ready starts the six-second deadline; timeout and background settle once.

## Widget tests

Navigation, four answer options, tap → feedback, game-over summary, rescue dialog, rescue screen, unavailable fallback.

## Backend

`pytest` with FastAPI `TestClient` against a dedicated test database:

- Auth: register, login, `/me`, duplicate username, bad token, expired JWT, short login password.
- Config: production rejects placeholder JWT secrets.
- Health: `database` field when the test DB is up.
- Results: validation, idempotent `client_run_id`, leaderboard order.

## Manual (from Step 4 onward)

- Play each mode on an emulator, including airplane mode.
- Last-life rescue online (success and fail).
- Last-life rescue offline with empty cache → unavailable → Game Over.
- Sign in, play offline, reconnect → one PostgreSQL row.

## Honesty

A live Fish API call is only “tested” after a networked smoke test. Client-submitted scores are plausibility-checked, not cheat-proof.

Manual matrix and command results for the assignment write-up: `docs/evidence.md`.
