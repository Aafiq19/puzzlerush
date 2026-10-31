# ADR 0002 — SQLite for local puzzles and results

## Context

Offline play needs cached puzzle images and answers. Local statistics need persisted runs.

## Decision

Store puzzles (image BLOB, answer, extra, content hash) and game results in SQLite via `sqflite`. Target cache ~20 puzzles (cap 50).

## Alternatives

- SharedPreferences — cannot hold binary images well.
- Files on disk + a metadata DB — better at large scale, two stores to keep in sync.
- Hive/Isar — extra dependency without a teaching benefit.

## Reasons

SQLite matches the assignment stack, keeps cache and results in one transactional store, and is easy to inspect.

## Consequences

BLOBs of ~80 KB each are fine at this size. Schema changes need a version bump. Cached answers exist on-device; we do not claim anti-cheat.
