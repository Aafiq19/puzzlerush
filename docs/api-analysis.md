# University Fish API analysis

Source of truth for puzzle content. This is **not** an accounts, scores, or leaderboard API.

## Endpoint

- Method: `GET`
- URL: `https://marcconrad.com/uob/fish/api.php?out=csv&base64=yes`
- Auth: none
- Body: none

Query parameters (from the assignment URL):

| Parameter | Purpose |
| --- | --- |
| `out=csv` | Return a CSV text line |
| `base64=yes` | Embed the puzzle image as base64 instead of a remote URL |

Other `out` values (for example JSON) are **unconfirmed**. The app must not depend on them.

## Sample response (captured, not a live request)

One CSV line with three fields:

1. Base64-encoded PNG (sample decoded to 660×360, ~81 KB).
2. Extra field: `0` — **meaning unknown**. Store as raw `extra`; do not show it.
3. Answer: `7` (integer). The sample image shows 7 treasure chests, so the task is counting objects.

The capture file also contained `Source URL:` / `Title:` lines from the download tool. Those are **not** part of the API.

## Client handling

1. Trim the body. Split from the **right** so the last two comma-separated tokens are extra + answer (the base64 payload must not be split on internal commas if any appear).
2. Base64-decode field 1. Reject if it is not a PNG (`89 50 4E 47` signature).
3. Parse field 3 as an integer. Compare the player's choice with integer equality.
4. Display with `Image.memory`. No second image request.
5. Generate three distinct non-negative distractors near the answer and shuffle four options. Clamp at 0.
6. Never render the answer before submit.

## Errors

Treat as `PuzzleFetchError`:

- HTTP status other than 200
- Timeout (10 seconds)
- Empty / wrong field count
- Invalid base64, non-PNG, non-integer answer
- No network

UI: retry dialog; clock and lives held. If the cache is empty and the device is offline, the game cannot start.

## Caching

Safe to store locally: image bytes, integer answer, extra string, fetch time, usage counters, content hash of the image (no puzzle id is provided).

Limitations:

- No stable puzzle id → duplicates detected by image hash.
- Rate limits and uptime unknown.
- Offline play depends entirely on a prefetched cache.
- Answer range unknown; distractor generation must clamp at 0.

## Verification status

A captured sample was decoded locally during planning. A live request is **not** claimed until Step 4’s smoke test on a networked machine.
