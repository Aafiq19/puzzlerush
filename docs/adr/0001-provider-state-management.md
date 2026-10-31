# ADR 0001 — Use provider and ChangeNotifier

## Context

The assignment requires event-driven gameplay (answer taps, timer, connectivity) with a clear split between UI events and rules. Several Flutter state libraries could work.

## Decision

Use the `provider` package with `ChangeNotifier` controllers. Controllers call `GameEngine` and expose immutable `GameState`. UI rebuilds via `notifyListeners()`.

## Alternatives

- `setState` only — too little structure for timers, sync, and auth.
- Bloc/Cubit — explicit events, but extra boilerplate for a small university app.
- Riverpod — powerful, steeper than needed.

## Reasons

Official Flutter recommendation, easy to explain in a report, and enough to separate UI from rules without an event bus.

## Consequences

Manual provider wiring. Events are still explicit as controller methods plus a sealed `GameEvent` type from the engine.
