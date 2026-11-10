# ADR 0007 — Rescue countdown is a six-second wall clock

## Context

The last-life Fish rescue had no time limit. The assignment now needs a strict six-second window after the puzzle image is visible.

## Decision

`RescueController` owns the countdown. The timer starts only after `markImageReady()` (image decoded). Remaining time is derived from a deadline `DateTime`, not from a separate UI animation. The first of: correct answer, wrong answer, timeout, or image failure settles the outcome once. Backgrounding does not freeze the deadline; `onAppBackgrounded` re-checks wall-clock time so the player cannot gain extra thinking time.

## Alternatives

- Widget-only `AnimationController` — can disagree with game logic and is easy to leak.
- Pause the rescue clock while backgrounded — grants extra time.
- Fail instantly on background with no wall-clock — harsher than needed if a notification shade is pulled.

## Consequences

Tests inject a `clock` and `TickerFactory`. The main `GameController` ticker stays stopped in `offeringRescue`. Fish parsing and `RescueQuestionGenerator` are unchanged.
