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

No HTTP cookies, cookie jars, or refresh tokens. Access tokens (HS256, default 120 minutes) are stored with `flutter_secure_storage` and sent as `Authorization: Bearer`. `GET /me` revalidates a restored session when the API is reachable; a network failure does **not** delete a stored token. Production refuses placeholder JWT secrets. Client scores are only plausibility-checked.

Do not claim the app implements cookies. Cookies remain lecture theory: a browser session cookie vs this app’s explicit Bearer header.

## Account recovery (updated)

The first version of this ADR rejected password reset. That was because the account model had only a username and a password hash, so a reset could not prove that the person requesting it owned the account. Recovery is now allowed, and only by email.

- Registration may store an optional email. It stays unverified until the owner confirms a single-use code. Sign-in with username and password still works when the email is missing or unverified.
- An existing signed-in user can add a recovery email with `Authorization: Bearer`. A new address does not replace a verified address until the new code is confirmed.
- `POST /auth/forgot-password` answers HTTP 202 with the same message for a known verified email, an unknown email, and an unverified email. Only a verified address is sent a code.
- Reset and verification codes are `secrets.token_urlsafe` values. The database stores only their SHA-256 hashes. They expire after 15 minutes (configurable) and can be used once. A new request invalidates older unused codes. API responses and logs do not include the code, the password, or a JWT.
- `POST /auth/reset-password` updates the bcrypt hash, increments `users.token_version`, and does not return a JWT. The player signs in again.
- New access tokens include a `ver` claim. `get_current_user` rejects a token whose `ver` does not match `users.token_version`. A token that has no `ver` claim is treated as version 0, so sessions created before this change keep working until a reset bumps the version.
- Mail goes through `app.mail.SmtpMailer` (`SMTP_HOST`, `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD`, `SMTP_FROM`, `SMTP_TLS`). Tests inject `RecordingMailer` and do not open a socket. If delivery fails, the new reset token is rolled back and the public response stays neutral.
- Request and failed-attempt limits are rows in `auth_rate_events`, so more than one API process shares the limit. Defaults: 5 send requests per hour, 8 failed code attempts per 15 minutes.
- There is still no cookie session, refresh token, or token blacklist.

### Database migration

`create_all` builds a fresh database. It does not add columns to an existing PostgreSQL `users` table. Apply the additive script once, with a libpq URL:

```bash
psql "postgresql://puzzlerush:puzzlerush@127.0.0.1:55432/puzzlerush" \
  -v ON_ERROR_STOP=1 \
  -f backend/migrations/001_email_recovery.sql
```

The script sets existing users to `email = NULL`, `email_verified = false`, and `token_version = 0`. It does not change `game_results`. Roll back recovery data only with `backend/migrations/001_email_recovery_rollback.sql`. Do not drop the database.

### Development email

Leave `SMTP_HOST` empty until a provider is configured. The API still starts. Forgot-password returns the neutral 202 and does not leave an active reset code. Automated tests never send mail. Do not treat a green test run as proof that a real inbox received a message.
