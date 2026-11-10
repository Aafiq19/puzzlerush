# ADR 0003 — Thin FastAPI backend with JWT

## Context

The assignment needs virtual identity and a place for online scores. The Fish API does not provide accounts.

## Decision

A small FastAPI + PostgreSQL service: register/login (bcrypt + short-lived JWT), result ingest, leaderboard. Guest play remains local. Schema created with SQLAlchemy `create_all` for the MVP.

## Alternatives

- Local-only MVP — weaker demonstration of identity and interoperability.
- Full profile/achievements/refresh tokens — too much for the first delivery.
- Session cookies — browsers send a `Cookie` header automatically after `Set-Cookie`. A Flutter `http.Client` has no cookie jar unless we add one. Bearer JWT in `flutter_secure_storage` is the mobile session.

## Reasons

Clear service boundary, environment-based secrets, enough identity for the module without a product-scale auth system.

## Consequences

No HTTP cookies, cookie jars, refresh tokens, or password reset. Access tokens (HS256, default 120 minutes) are stored with `flutter_secure_storage` and sent as `Authorization: Bearer`. `GET /me` revalidates a restored session when the API is reachable; a network failure does **not** delete a stored token. Production refuses placeholder JWT secrets. Alembic is post-MVP (schema changes may require a DB reset). Client scores are only plausibility-checked.

Do not claim the app implements cookies. Cookies remain lecture theory: a browser session cookie vs this app’s explicit Bearer header.
