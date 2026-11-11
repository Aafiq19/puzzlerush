# University Fish API analysis

The Fish API is used only for the **rescue challenge**. It is not an accounts, scores, or leaderboard service, and it is not the source of main-game puzzles.

Counts come from the JSON fields. Do not use OCR or computer vision to count objects.

## Endpoint

- Method: `GET`
- URL (preferred): `https://marcconrad.com/uob/fish/api.php?out=json&base64=yes`
- Auth: none
- Body: none

Query parameters (both optional; documented at `https://marcconrad.com/uob/fish/doc.php`):

| Parameter | Default | Purpose |
| --- | --- | --- |
| `out=json` or `out=csv` | `json` | Response format |
| `base64=yes` or `base64=no` | `no` | Embed the PNG as base64, or return an image URL |

FastAPI calls this URL for `GET /rescue/puzzle`. The Flutter app calls only our API, then checks that the returned image is a PNG. JSON with an embedded image avoids a second request to another host.

## JSON response (confirmed)

```json
{ "question": "<base64 PNG>", "fish": 6, "chest": 4 }
```

| Field | Meaning |
| --- | --- |
| `question` | Base64-encoded PNG of the puzzle (660×360, transparent background) when `base64=yes`; otherwise a URL to the PNG |
| `fish` | Number of fish in the image. Official answer in the lecturer's demo (`solution = parsed.fish`) |
| `chest` | Number of treasure chests in the image |

The API does not provide a puzzle ID, a text description, or any other numbers.

## CSV response

```text
<base64 PNG or URL>,<fish>,<chest>
```

The middle numeric field is the fish count. The last numeric field is the chest count.

## Observed ranges

- Fish: 0–9 (the lecturer's demo input is limited to 0–9).
- Chests: 0–11.

A safety bound of 0–20 is applied in the client.

## Image handling

1. Base64-decode `question`.
2. Reject the response unless the bytes start with the PNG signature (`89 50 4E 47`).
3. Display with `Image.memory`. No second image request when `base64=yes`.

## Rescue questions

`fish` is the official answer to the original university “count the fish” puzzle. It is **not** automatically the answer to every rescue question.

The app generates a new mathematical question from the validated `fish` and `chest` values (equal share when valid, otherwise total or difference). The rescue answer is computed from that template and checked separately.

Never show the rescue answer before the player submits.

## Errors

Treat as `FishApiError`:

- HTTP status other than 200
- Timeout (10 seconds)
- Empty body or invalid JSON
- Missing or non-integer `fish` / `chest`
- Counts outside 0–20
- Invalid base64, non-PNG data
- No network

Quirk (confirmed 2 Nov 2026): the response header may say `Content-Type: text/html` even when the body is JSON. Parse the body; do not trust the header.

UI: the rescue is **unavailable**; the main game is not blocked. Clock and lives stay held until the player acknowledges and the run ends or continues according to rescue rules.

## Caching

Safe to store locally: image bytes, `fish`, `chest`, fetch time. There is no authentication or personal data. No puzzle ID exists, so duplicates can be detected with a hash of the image. Each cached rescue puzzle is used once.

Limitations:

- Rate limits and uptime unknown. The service “may be discontinued without notice”.
- Offline rescue works only if a cached puzzle is already on the device.
- The main math game does not need this cache.

## Verification status

Live read-only requests were made on 2 Nov 2026 (JSON and CSV, including `out=json&base64=yes`). Field meanings were checked against the official `doc.php` page, the lecturer's demo (`solution = parsed.fish`), and by counting objects in several real images.

A client smoke test lives at `mobile/test/data/fish/fish_api_smoke_test.dart`. It is skipped unless `FISH_API_SMOKE=1` is set:

```bash
cd mobile && FISH_API_SMOKE=1 flutter test test/data/fish/fish_api_smoke_test.dart
```
