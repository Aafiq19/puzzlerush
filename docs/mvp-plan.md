# MVP plan — exactly 10 implementation steps

Implement **one** approved step at a time. Stop for review after each.

The main game is an offline native math quiz. The university Fish API is used only for a once-per-run rescue challenge built from the `fish` and `chest` fields. No OCR or computer vision.

## Step 1 — Repository foundation and tooling (DONE, commit `57dee50`)

Empty Flutter app + FastAPI `/health` + Docker PostgreSQL + gitignore + smoke tests.

## Step 2 — Design system, app shell and navigation (DONE)

Prototype theme tokens, reusable widgets, named routes. Static Home, Mode Selection, Instructions. Placeholder Gameplay, Game Over, Leaderboard, Profile.

Verify with `flutter run`, then commit when asked. Instruction text that still mentions “inspect the image” is updated in Step 4.

## Step 3 — Math puzzle generator and game engine (pure Dart)

`MathPuzzleGenerator` (+, −, ×, exact ÷, missing number; difficulty rises with round; seeded `Random`). Shared `answer_options`. `GameState`, `GameEngine`, sealed `GameEvent`. Scoring, combos, lives, Puzzle Rush (10 rounds / 90 s), Survival (20 s per puzzle), Practice. No rescue rules, widgets, or network.

Acceptance: answers are integers ≥ 0; four distinct options with exactly one correct; division is exact; every wireframe rule is tested, including 675 + 150 = 825.

Verify: `flutter test test/domain`.

## Step 4 — Playable main game loop (offline)

`GameController` (`provider`, `Timer.periodic`). Gameplay with a native question card (not an API image). Feedback, Pause, background auto-pause, Game Over session stats. Updated instructions copy.

Acceptance: all three modes play in airplane mode; the answer is never shown before submit.

Verify: play every mode offline; pause and background the app.

## Step 5 — Local persistence and statistics

SQLite (`sqflite`, `path`): `game_results`, `local_profile`. Save at game over. Real Home / Profile / Game Over best-score stats and an editable guest name.

Acceptance: statistics survive an app restart.

Verify: play twice, kill and relaunch, check stats.

## Step 6 — Fish API integration and rescue question generator (no UI)

`FishApiClient` (`http`, `out=json&base64=yes`, 10 s timeout). `FishPuzzle(imageBytes, fish, chest)`, `FishApiError`, PNG validation. `RescueQuestionGenerator` (equal share when valid, else total or difference). Fixtures + live smoke test.

Acceptance: fixtures parse; malformed cases map to `FishApiError`; equal share only when fish divide exactly; zeros handled.

Verify: run the smoke test and review generated questions.

## Step 7 — Rescue challenge integrated with the main game

Engine rules: last life only, once per run, clock held, success sets lives to 1. Offer dialog + rescue route. `RescueController`. Unavailable fallback. SQLite rescue cache (prefetch up to 3, use once).

Acceptance: last-life rescue works; wrong / decline / unavailable → Game Over; Practice never offers rescue; the game never gets stuck.

Verify: online last-life rescue; airplane mode with empty cache → unavailable → Game Over.

## Step 8 — Backend database, authentication, results and leaderboard

SQLAlchemy `users` and `game_results` (`rescue_used`), bcrypt, JWT. `POST /auth/register`, `POST /auth/login`, `GET /me`. Idempotent `POST /results`. `GET /leaderboard?mode=` (Practice excluded).

Acceptance: 409 on duplicate username; 401 on bad token; duplicate `client_run_id` creates no extra row; implausible score → 422.

Verify: Swagger register / login / submit twice / read leaderboard.

## Step 9 — Mobile account, result sync and leaderboard screen

`BackendApiClient`, `AuthRepository` (`flutter_secure_storage`), Sign in / Register. `pending_sync` + `SyncService` (start, game over, reconnect via `connectivity_plus`). Leaderboard screen and Profile account status.

Acceptance: signed-in offline run uploads once after reconnect; guests never upload; 422 is not retried; 401 prompts sign-in.

Verify: register, play offline, reconnect, one PostgreSQL row.

## Step 10 — Reliability, polish and assignment evidence

Manual matrix (online, offline, API down, malformed API, backend down, empty rescue cache, backgrounded). Defect fixes, accessibility, `docs/evidence.md`. No new features.

Verify: follow the README from a clean clone. Evidence file: `docs/evidence.md`.

## Post-MVP

More rescue templates, more than one rescue per run, rescue bonus points. Achievements, settings, Sprint/speed bonus, weekly boards, tab bar. Refresh tokens, cookie sessions, Alembic, hosted backend. OpenTDB is deferred.

Full acceptance criteria: see `docs/requirements.md` and `docs/architecture.md`.
