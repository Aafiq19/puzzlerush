# PuzzleRush — AI assistant instructions

Read this file and `docs/architecture.md` before editing code.

## Project

PuzzleRush is a university assignment: an offline-first Flutter math puzzle game with its own puzzle generator, a once-per-run rescue that uses the university Fish API (`fish` and `chest` counts), and a thin FastAPI + PostgreSQL backend for optional accounts, result submission, and a leaderboard.

## Before you change anything

1. Read `docs/mvp-plan.md` and only implement the **currently approved step**.
2. Follow `docs/architecture.md` and the ADRs in `docs/adr/`.
3. Reuse existing modules. Do not invent parallel layers or extra packages.
4. Do not implement later steps, even if they look small.

## Architecture rules

- `mobile/lib/domain/` is pure Dart: no Flutter, HTTP, or database imports.
- UI screens render state and forward events. Gameplay rules live in `GameEngine`.
- The university Fish API is used only for the rescue challenge. FastAPI fetches it and returns the image and counts. Do not use it to generate main-game questions.
- Main-game code must not import Fish API client or rescue data types.
- The backend does not generate main-game puzzles and does not reveal a rescue answer. Rescue grading stays on the device.
- Do not add OCR or computer-vision packages to obtain fish or chest counts.
- Never show the puzzle answer in the UI before the player submits.
- Do not commit secrets. Use `.env` locally; keep `.env.example` placeholder-only.

## Dependencies

Do not add a package without a one-line justification in the step report. Preferred stack: Flutter `provider`, `http`, `sqflite`, FastAPI, SQLAlchemy, JWT.

## After a step

1. Run relevant tests (`flutter analyze`, `flutter test`, `pytest` as applicable).
2. Report files changed, commands run, actual results, and limitations.
3. Provide a manual verification checklist.
4. **Stop.** Do not start the next step until the user approves.

## Out of scope unless asked

Commits, pushes, gameplay features beyond the approved step, extra documentation files, and production deployment.
