# Assignment evidence

Updated after the Rush Paper UI redesign (Phases 0–9) plus earlier polish (JWT, `/me`, six-second rescue). Earlier Step 10 notes still apply.

## What the app does

- Local math quiz: Puzzle Rush (10 / 90s / 3 lives), Survival (20s per puzzle / 3 lives), Practice (no timer or lives).
- Scoring: 100 per correct, +25 on the second consecutive, +50 on the third or later.
- Last-life rescue (not Practice, not Puzzle Rush total-time expiry): university Fish API JSON `question` / `fish` / `chest`. No OCR. After the image is decoded, a **six-second wall-clock** countdown starts. One settle (correct / wrong / timeout).
- Optional FastAPI accounts, JWT Bearer in secure storage, `GET /me` to revalidate a restored session, idempotent result upload, public leaderboard (Practice excluded).
- **Not implemented:** HTTP cookies, refresh tokens, OpenTDB.

## Automated gates (this machine)

Recorded when these phases were implemented. Re-run the commands to refresh.

| Command | Result |
| --- | --- |
| `cd mobile && flutter analyze` | No issues |
| `cd mobile && flutter test` | 74 passed, 1 skipped (live smoke unless `FISH_API_SMOKE=1`) |
| `cd backend && pytest` | 14 passed |

## Manual matrix

Statuses are honest. “Covered in tests” is not a substitute for a device pass.

| Scenario | Expected | Status |
| --- | --- | --- |
| Play Puzzle Rush / Survival / Practice offline | Main loop works with no API | Covered in widget/engine tests |
| Pause and background the app | Clock held; pause dialog; ticker stopped while paused | Covered in `game_controller_test` |
| Last-life rescue: image then 6s countdown | Timer starts only after image ready | Covered in `rescue_controller_test` |
| Last-life rescue correct | Lives = 1, run continues | Engine + rescue widget tests |
| Last-life rescue wrong, timeout, or declined | Game Over | Controller tests for timeout; widgets for decline/wrong path |
| Last-life rescue, airplane, empty cache | Unavailable → Game Over | Widget test |
| Restore JWT, `/me` 200 | Stay signed in | `auth_controller_test` |
| Restore JWT, `/me` 401 | Sign-in prompt, token cleared | `auth_controller_test` |
| Restore JWT, `/me` network error | Token kept | `auth_controller_test` |
| Production placeholder JWT | Process must not start | `test_config.py` |
| Guest play | Never queues upload | Sync tests |
| Leaderboard without account | Public ranks or error copy | Widget test with mock |
| Dedicated login / register | Separate routes; 4-field register | `auth_leaderboard_test`, hub tests |
| Hub Home / Play / Progress / Profile | Bottom nav + IndexedStack | `widget_test`, `hub_progress_settings_test` |
| Personal dashboard empty + aggregates | SQLite `PerformanceSummary` + charts | Domain + widget tests |
| Settings haptics / reduce motion | Local `local_profile` keys | Widget + SQLite tests |

Device/simulator visual pass: **iPhone 16e simulator was listed** (`72B93632-…`) but the app was **not** launched for a visual walkthrough in this session. **No Android emulator or device was connected.** Run the README flow on an emulator before the assignment video.

## Cookies vs Bearer (for the video)

Browsers store `Set-Cookie` and send `Cookie` automatically. PuzzleRush is a Flutter `http.Client` with **no cookie jar**. The session is a JWT in `flutter_secure_storage`, sent as `Authorization: Bearer`. See [ADR 0003](adr/0003-thin-fastapi-backend-jwt.md).

## Video outline

1. Architecture: Flutter, Fish API, FastAPI, SQLite, PostgreSQL.
2. Guest Puzzle Rush (math, combo, lives).
3. Survival last life → Fish image → countdown starts → success or timeout.
4. Offline rescue cache vs empty cache.
5. Register/login, `/me`, `POST /results`, leaderboard.
6. Slide: cookies (theory) vs Bearer (this app).
7. `GameEngine` has no Fish HTTP import.

## Limitations

- Scores are plausibility-checked, not cheat-proof.
- No refresh tokens, Alembic, hosted production, or password reset.
- Equal-share rescue questions are rare with fish 0–9.
- Offline rescue needs a previously cached puzzle.
- Android emulator must use `BACKEND_URL=http://10.0.2.2:8000`.
