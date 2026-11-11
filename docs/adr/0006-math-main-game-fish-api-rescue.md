# ADR 0006 — Math main game, Fish API rescue only

## Context

The first plan used the university Fish API as the source of every puzzle. Lecturer feedback requires our own mathematical puzzle generation for the main game, plus a small rescue that uses the Fish API. The API already returns `fish` and `chest` counts with the image.

## Decision

- Generate every main-game question locally (`MathPuzzleGenerator`).
- Use the Fish API only for a last-life, once-per-run rescue.
- Parse `question` (base64 PNG), `fish`, and `chest` from JSON. Generate a rescue question from those numbers.
- Do **not** use OCR, object detection, or computer vision to obtain counts.

## Alternatives

- Fish API for every puzzle — does not meet the new concept and couples the main game to the network.
- Count objects from the image with OCR or a vision model — unnecessary because the API already returns counts, and the images contain no text. Colour-blob counting was unreliable on overlapping sprites.

## Reasons

The API is an interoperability requirement, not the whole game. Local generation keeps the main loop offline and testable. Using the returned counts is the simplest reliable rescue.

## Consequences

The main game is independent of the Fish API. Rescue degrades to “unavailable” when the API or cache fails. Equal-share questions are rare with fish 0–9, so most rescues use total or difference templates.

## Rescue fetch (updated)

The first version of this ADR had the phone call the university host directly. That avoided a proxy, but it also put a third-party URL in the client. The phone now calls `GET /rescue/puzzle` on our API. FastAPI performs the university request, checks the PNG and the counts, and returns the image with `fish` and `chest`. It does not build the rescue question and does not return an answer.

The phone still generates and grades the question, still starts the six-second clock only after the image is visible, and still keeps up to three puzzles in SQLite. If our API or the university host fails, rescue uses that cache. Guests do not need an account. The route is limited per IP so it cannot be used to hammer the university API. Main-game questions stay on the device.
