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
- Gameplay rules live in the app, not in the university puzzle API.

## Product decisions (agreed)

- Wireframe (`wireframe.pdf.pdf`) is the source of truth for **modes, rules, and screens**.
- Prototype (`prototype.pdf.pdf`) is the source of truth for **visual style**, loading/retry/pause states, and reusable components.
- State management: `provider` + `ChangeNotifier`.
- MVP includes a **thin backend**: register/login (JWT), submit run results, global leaderboard. Guest play stays fully local.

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

## Screen inventory

| Screen | Source | MVP? | Implementation step |
| --- | --- | --- | --- |
| Home Dashboard | Wireframe /4 | Yes | 2 (static), 6 (real stats) |
| Mode Selection | Wireframe /5 | Yes | 2 |
| Pre-Game Instructions | Wireframe /6 | Yes | 2 |
| Main Gameplay | Wireframe /7 | Yes | 5 |
| Correct / incorrect feedback | Wireframe /8–9 | Yes | 5 |
| Pause | Wireframe /10 | Yes | 5 |
| Game Over | Wireframe /11 | Yes | 5 (session stats), 6 (persisted high score) |
| Puzzle loading / retry | Prototype | Yes | 5 |
| Offline empty cache | Derived | Yes | 6 |
| Leaderboard | Linked in wireframe; designed in prototype | Yes | 9 |
| Profile (local + account status) | Linked / prototype You tab | Yes | 6, 9 |
| Sign in / Register | Not drawn | Yes (minimal, prototype components) | 9 |
| Achievements | Linked | Post-MVP | — |
| Settings | Linked | Post-MVP | — |
| How to play (dedicated) | Prototype | Post-MVP (instructions screen covers MVP) | — |
| Welcome / onboarding | Prototype p1; wireframe p1–3 missing | Post-MVP | — |

Wireframe pages labelled 1–3 are **missing** from `wireframe.pdf.pdf`.

## Explicitly not in MVP

Achievements, settings (sound/haptics/motion), Sprint mode, speed bonus, weekly leaderboards, tab bar, server-side profile editing, refresh tokens, Alembic, production hosting, strong anti-cheat.

## Open questions / assumptions

- Survival: 20 seconds per puzzle; timeout costs a life (**assumed** from prototype).
- Practice: no lives, no timer, play until exit (**assumed**).
- Clock is **held** during loading, retry, pause, and answer feedback (**assumed**).
- "Level 6 · Puzzle Explorer" is undefined → post-MVP.
- Target platform for development: Android emulator first (**assumed**).
