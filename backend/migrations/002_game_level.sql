-- PuzzleRush 002 — level on submitted runs.
-- Existing rows stay on level 1 and keep their place on that board.
-- The (user_id, client_run_id) uniqueness is unchanged.
--
-- Apply to the existing PostgreSQL database. Do not drop or recreate it.
-- Use a libpq URL (postgresql://), not the SQLAlchemy postgresql+psycopg:// URL.
--
--   psql "postgresql://puzzlerush:puzzlerush@127.0.0.1:55432/puzzlerush" \
--     -v ON_ERROR_STOP=1 \
--     -f backend/migrations/002_game_level.sql
--
-- Fresh databases do not need this file. Starting the API runs create_all,
-- which creates the column from the current models.

BEGIN;

ALTER TABLE game_results
    ADD COLUMN IF NOT EXISTS level INTEGER NOT NULL DEFAULT 1;

CREATE INDEX IF NOT EXISTS ix_game_results_mode_level_score
    ON game_results (mode, level, score);

COMMIT;
