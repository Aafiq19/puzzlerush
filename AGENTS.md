# PuzzleRush — AI assistant instructions

Read this file and `docs/architecture.md` before editing code.

## Project

PuzzleRush is a university assignment: an offline-first Flutter puzzle game that fetches visual puzzles from the university Fish API, applies its own gameplay rules, and uses a thin FastAPI + PostgreSQL backend for optional accounts, result submission, and a leaderboard.

## Before you change anything

1. Read `docs/mvp-plan.md` and only implement the **currently approved step**.
2. Follow `docs/architecture.md` and the ADRs in `docs/adr/`.
3. Reuse existing modules. Do not invent parallel layers or extra packages.
4. Do not implement later steps, even if they look small.

## Architecture rules

- `mobile/lib/domain/` is pure Dart: no Flutter, HTTP, or database imports.
- UI screens render state and forward events. Gameplay rules live in `GameEngine`.
- The university Fish API is the puzzle-content provider only. Do not proxy it through our backend.
- Our backend does not serve puzzle images or answers.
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
