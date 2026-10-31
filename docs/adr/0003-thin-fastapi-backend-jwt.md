# ADR 0003 — Thin FastAPI backend with JWT

## Context

The assignment needs virtual identity and a place for online scores. The Fish API does not provide accounts.

## Decision

A small FastAPI + PostgreSQL service: register/login (bcrypt + short-lived JWT), result ingest, leaderboard. Guest play remains local. Schema created with SQLAlchemy `create_all` for the MVP.

## Alternatives

- Local-only MVP — weaker demonstration of identity and interoperability.
- Full profile/achievements/refresh tokens — too much for the first delivery.
- Session cookies — less convenient for a mobile client.

## Reasons

Clear service boundary, environment-based secrets, enough identity for the module without a product-scale auth system.

## Consequences

No refresh tokens or password reset. Tokens in `flutter_secure_storage`. Alembic is post-MVP (schema changes may require a DB reset). Client scores are only plausibility-checked.
