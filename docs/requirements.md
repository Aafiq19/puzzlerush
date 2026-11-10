# PuzzleRush requirements

Confirmed assignment needs, design inventory, and open questions. Distinguish **confirmed**, **decided**, and **assumed**.

## Assignment (confirmed)

- Offline-first mobile puzzle game for a university module.
- Stack: Flutter/Dart, SQLite, FastAPI, PostgreSQL, REST/JSON.
- Must demonstrate:
  - Low coupling and high cohesion
  - Event-driven programming
  - Interoperability with external services
  - Virtual identity / authentication
- Main-game rules live in the app. The university Fish API is used only for the rescue challenge.

## Product decisions (agreed)

- Wireframe (`wireframe.pdf.pdf`) is the source of truth for **modes, rules, and screens**.
- Prototype (`prototype.pdf.pdf`) is the source of truth for **visual style**, loading/retry/pause states, and reusable components.
- State management: `provider` + `ChangeNotifier`.
- MVP includes a **thin backend**: register/login (JWT), submit run results, global leaderboard. Guest play stays fully local.
- Main game: our own mathematical puzzle generator. Fully playable offline.
- Rescue: Fish API `fish` and `chest` values generate a math question. No OCR or computer vision.
- Rescue trigger: only when a wrong answer or Survival timeout would remove the **last life**; at most **once per run**; never in Practice.

## Game rules (wireframe)

| Mode | Lives | Timer | End conditions |
| --- | --- | --- | --- |
| Puzzle Rush | 3 | 90 seconds total | 10 rounds complete, time up, or 0 lives |
| Survival | 3 | Assumed 20s per puzzle (from prototype) | 0 lives (timeout costs a life) |
| Practice | None (assumed) | None | Player exits |

Scoring (wireframe):

- +100 per correct answer.
- Combo: +25 on the 2nd consecutive correct, +50 on the 3rd or later.
- Wrong answer: −1 life, combo reset, score unchanged.
- Answer is never shown before submit.

Rescue (decided):

- Offered only on last-life loss. Not offered when Puzzle Rush’s 90-second clock expires.
- Clock held during offer and rescue.
- Success: lives = 1, score unchanged, combo stays reset, next round.
- Fail, decline, or unavailable: short explanation, then Game Over.

## Screen inventory

| Screen | Source | MVP? | Implementation step |
| --- | --- | --- | --- |
| Home Dashboard | Wireframe /4 | Yes | 2 (static), 5 (real stats) |
| Mode Selection | Wireframe /5 | Yes | 2 |
| Pre-Game Instructions | Wireframe /6 | Yes | 2 (static), 4 (math copy) |
| Main Gameplay | Wireframe /7 | Yes | 4 (question card, not API image) |
| Correct / incorrect feedback | Wireframe /8–9 | Yes | 4 |
| Pause | Wireframe /10 | Yes | 4 |
| Game Over | Wireframe /11 | Yes | 4 (session stats), 5 (persisted high score) |
| Rescue offer dialog | Prototype DIALOG/RETRY | Yes | 7 |
| Rescue challenge | Derived (full-screen route) | Yes | 7 |
| Rescue unavailable | Derived | Yes | 7 |
| Leaderboard | Linked in wireframe; designed in prototype | Yes | 9 |
| Profile (local + account status) | Linked / prototype You tab | Yes | 5, 9 |
| Sign in / Register | Not drawn | Yes (minimal, prototype components) | 9 |
| Achievements | Linked | Post-MVP | — |
| Settings | Linked | Post-MVP | — |
| How to play (dedicated) | Prototype | Post-MVP (instructions screen covers MVP) | — |
| Welcome / onboarding | Prototype p1; wireframe p1–3 missing | Post-MVP | — |

Wireframe pages labelled 1–3 are **missing** from `wireframe.pdf.pdf`.

## Explicitly not in MVP

OCR, object detection, computer vision, a custom counting model. More than one rescue per run, rescue bonus points. Achievements, settings (sound/haptics/motion), Sprint mode, speed bonus, weekly leaderboards, tab bar, server-side profile editing, refresh tokens, cookie sessions, Alembic, production hosting, strong anti-cheat, OpenTDB.

## Open questions / assumptions

- Survival: 20 seconds per puzzle; timeout costs a life (**assumed** from prototype).
- Practice: no lives, no timer, play until exit (**assumed**).
- Clock is **held** during pause, answer feedback, rescue offer, and rescue (**assumed**).
- Rescue: single attempt, no timer, no points, combo stays reset (**assumed**).
- Rescue question **states the counts** in the text (**recommendation**; confirm with lecturer).
- "Level 6 · Puzzle Explorer" is undefined → post-MVP.
- Target platform for development: Android emulator first; iOS simulator also used (**confirmed locally**).
