# ADR 0005 — Wireframe rules, prototype visuals

## Context

`wireframe.pdf.pdf` and `prototype.pdf.pdf` disagree on mode names, timers, and scoring. The prototype demo puzzle (sequence tiles) does not match the Fish API (count objects, numeric answer).

## Decision

- Modes, scoring, and screen flow: **wireframe**.
- Colour, type, components, loading/retry/pause: **prototype**.
- Answer UI: four numeric options, as in the wireframe and the real API.

## Alternatives

Follow the prototype entirely (Sprint mode, speed bonus) or follow the wireframe styling (plain light UI).

## Reasons

The wireframe matches the assignment’s named modes. The prototype is the intended look. The API, not the demo art, defines the puzzle.

## Consequences

Home uses an Explore list, not a tab bar. Survival timer (20s/puzzle) is taken from the prototype as an assumption until confirmed. Speed bonus and Sprint are post-MVP.
