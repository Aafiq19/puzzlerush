-- Rolls back 001_email_recovery.sql.
-- Drops recovery tables and the email columns. Users, passwords, and game results stay.
-- Verified recovery addresses and unused codes are removed.

BEGIN;

DROP TABLE IF EXISTS auth_rate_events;
DROP TABLE IF EXISTS password_reset_tokens;
DROP TABLE IF EXISTS email_verification_tokens;
DROP INDEX IF EXISTS uq_users_email;
ALTER TABLE users DROP COLUMN IF EXISTS token_version;
ALTER TABLE users DROP COLUMN IF EXISTS email_verified;
ALTER TABLE users DROP COLUMN IF EXISTS email;

COMMIT;
