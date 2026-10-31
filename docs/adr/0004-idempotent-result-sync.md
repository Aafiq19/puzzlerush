# ADR 0004 — Idempotent pending-result sync

## Context

Signed-in players may finish a run offline. Uploads can be retried after reconnect.

## Decision

Each run has a client UUID. SQLite `pending_sync` records uploads. The server unique-constrains `(user_id, client_run_id)` and treats duplicates as success. Guest runs are never queued.

## Alternatives

- Upload only while online — loses offline signed-in runs.
- Always-upload including guests — would mis-attribute local scores.
- Full CRDT/sync framework — unnecessary.

## Consequences

422 responses mark a row rejected (no infinite retry). 401 keeps the row pending. This is a small queue, not a generic sync engine.
