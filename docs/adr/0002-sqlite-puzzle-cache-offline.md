# ADR 0002 — SQLite for local results and a small rescue cache

## Context

Local statistics need persisted runs. The rescue challenge may need a previously fetched Fish API puzzle when the player is offline. The main math game does not need a puzzle-image cache.

## Decision

Store game results, local profile, and up to **3** unused rescue puzzles (image BLOB, `fish`, `chest`) in SQLite via `sqflite`. Each rescue row is deleted after use.

## Alternatives

- SharedPreferences — cannot hold binary images well.
- Files on disk + a metadata DB — two stores to keep in sync.
- Hive/Isar — extra dependency without a teaching benefit.
- Caching ~20 Fish puzzles for the whole game — no longer needed; the main game is generated locally.

## Reasons

SQLite matches the assignment stack, keeps results and a tiny rescue cache in one transactional store, and is easy to inspect.

## Consequences

A few ~80 KB BLOBs are fine. Schema changes need a version bump. Cached `fish`/`chest` exist on-device; we do not claim anti-cheat. Offline rescue works only if a cached puzzle is already present.
