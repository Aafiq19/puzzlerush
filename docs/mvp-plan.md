# MVP plan — exactly 10 implementation steps

Implement **one** approved step at a time. Stop for review after each.

Foundation work in this repository also includes planning docs (`AGENTS.md`, `docs/*`, Cursor rules). That is not one of the 10 feature steps.

## Step 1 — Repository foundation and tooling

Empty Flutter app + FastAPI `/health` + Docker PostgreSQL + gitignore + smoke tests. No screens, theme, tables, or API calls.

## Step 2 — Design system, app shell and navigation

Prototype theme tokens, reusable widgets, named routes. Static Home, Mode Selection, Instructions. Placeholder Gameplay, Game Over, Leaderboard, Profile.

## Step 3 — Pure Dart game engine

Rules, scoring, combos, lives, mode end conditions, answer-option generator. Unit tests only. No widgets or network.

## Step 4 — University Fish API integration

Parser, `FishApiClient`, typed errors, online-only repository. Fixture tests + optional live smoke test.

## Step 5 — Playable gameplay loop (online)

`GameController`, timer, gameplay/feedback/pause/game-over, loading/retry, lifecycle auto-pause. All three modes.

## Step 6 — Local persistence and offline play

SQLite puzzles + results + local profile. Prefetch cache. Home/Profile statistics. Offline empty state.

## Step 7 — Backend database and authentication

PostgreSQL users, bcrypt, JWT, `POST /auth/register`, `POST /auth/login`, `GET /me`.

## Step 8 — Backend results and leaderboard

Idempotent `POST /results`, `GET /leaderboard`. Plausibility validation only.

## Step 9 — Mobile account, sync and leaderboard

Secure token storage, sign-in UI, `pending_sync`, `SyncService`, leaderboard screen.

## Step 10 — Reliability, polish and assignment evidence

Manual matrix, accessibility check, `docs/evidence.md`, README clone-and-run. No new features.

## Post-MVP

Achievements, settings, Sprint/speed bonus, weekly boards, tab bar, Alembic, hosted backend, refresh tokens, stronger anti-cheat.

Full acceptance criteria: see the approved Cursor plan and `docs/requirements.md`.
