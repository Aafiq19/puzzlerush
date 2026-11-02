# Assignment evidence

Recorded 2 Nov 2026 during Step 10. This is a reliability and documentation pass, not a new gameplay feature.

## What the MVP does

- Local math quiz: Puzzle Rush (10 / 90s / 3 lives), Survival (20s per puzzle / 3 lives), Practice (no timer or lives).
- Scoring: 100 per correct, +25 on the second consecutive, +50 on the third or later.
- Last-life rescue (not Practice, not Puzzle Rush total-time expiry): university Fish API JSON `question` / `fish` / `chest`. No OCR.
- Optional FastAPI accounts, idempotent result upload, public leaderboard (Practice excluded).

## Automated gates (this machine)

| Command | Result |
| --- | --- |
| `cd mobile && flutter analyze` | No issues |
| `cd mobile && flutter test` | 59 passed, 1 skipped (live smoke unless `FISH_API_SMOKE=1`) |
| `cd backend && pytest` | 8 passed |
| `FISH_API_SMOKE=1 flutter test test/data/fish/fish_api_smoke_test.dart` | Passed (example: fish=3, chest=6, difference) |

Unit tests cover generator rules, engine (including 675 + 150 = 825), rescue eligibility, Fish parser, cache, sync (guest / 422 / 401 / network), and widget flows for play, rescue, auth, and leaderboard.

## Manual matrix

Statuses are honest. “Covered in tests” means an automated test exists; it is not a substitute for a device pass.

| Scenario | Expected | Status |
| --- | --- | --- |
| Play Puzzle Rush / Survival / Practice offline | Main loop works with no API | Covered in widget/engine tests; play on a device from the README |
| Pause and background the app | Clock held; pause dialog | Engine holds ticks off `awaitingAnswer`; lifecycle calls `pauseFromLifecycle` |
| Last-life rescue online, correct | Lives = 1, run continues | Covered in engine + rescue widget tests |
| Last-life rescue wrong or declined | Game Over | Covered in tests |
| Last-life rescue, airplane, empty cache | Unavailable → Game Over | Covered in tests (fake source / no cache) |
| Malformed Fish JSON | Unavailable, run not stuck | Parser unit tests map to `FishApiError` |
| Fish API timeout / non-200 | Unavailable or cache | Client unit tests |
| Backend down, guest play | Game still plays | Guests never queue uploads |
| Backend down, signed-in finish | Row stays `pending`, retried later | Sync service network test |
| Duplicate `client_run_id` | One server row | Backend + client tests |
| Implausible score | 422, not retried | Backend + sync tests |
| 401 on upload | Pending kept, sign-in prompt | Sync + profile copy |
| Leaderboard with no account | Public ranks or “Could not load” | Widget test with mock; live needs uvicorn |
| Practice never offered rescue | No dialog | Engine test |
| Puzzle Rush 90s expiry | No rescue | Engine test |

## How to follow the README from a clean clone

1. Install Flutter 3.41+, Python 3.12+, Docker Desktop.
2. `cd mobile && flutter pub get && flutter run` — play offline.
3. `docker compose up -d db` then the backend commands in the README (Compose port **55432**).
4. Sign in on Profile, finish Survival, confirm one `game_results` row in Postgres.
5. Open `/docs` on the API and `GET /leaderboard?mode=survival`.

## Accessibility (Step 10)

- Answer options, explore tiles, and stats expose a single spoken label.
- Lives HUD is announced as “Lives x of y” instead of three unlabeled hearts.
- Rescue image is labeled without revealing the numeric answer.
- Loading indicators have labels.
- Feedback uses a live region after submit.
- Sign-in and profile screens scroll with the keyboard.

## Limitations (not defects of this step)

- Scores are plausibility-checked, not cheat-proof.
- No refresh tokens, Alembic, hosted production, or password reset.
- Equal-share rescue questions are rare with fish 0–9.
- Offline rescue needs a previously cached puzzle.
- Android emulator must use `BACKEND_URL=http://10.0.2.2:8000`.
- Local Homebrew Postgres on 5432 is not the Compose database.

## Out of scope (post-MVP)

OCR, extra rescues, rescue timer, achievements, settings, Sprint mode, weekly boards.
