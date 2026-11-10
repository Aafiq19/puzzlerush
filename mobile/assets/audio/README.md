# Audio licences

The `.ogg` files are the original downloads. Names match the source filenames. iOS `AVPlayer` cannot decode Ogg Vorbis, so playback uses converted copies of those same recordings. The originals stay in this folder.

## Background music

| File | Original filename | Creator | Source | Licence | Use |
| --- | --- | --- | --- | --- | --- |
| `music/relax_background1.ogg` | `relax_background1.ogg` | joaquinton | https://opengameart.org/content/relaxbackground1 | CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/) | Source recording |
| `music/relax_background1.m4a` | converted from `relax_background1.ogg` | joaquinton | same source | CC0 | Playback copy: AAC-LC, 44.1 kHz, stereo, about 192 kbps |

The OpenGameArt page lists the author as joaquinton and the licence as CC0.

## Interface sounds

Pack: Interface Sounds 1.0 by Kenney (https://kenney.nl/assets/interface-sounds). Licence text: `sfx/interface-sounds-license.txt` (CC0).

| File | Original filename | Use |
| --- | --- | --- |
| `sfx/click_001.ogg` | `Audio/click_001.ogg` | Source recording |
| `sfx/click_001.wav` | converted from `click_001.ogg` | Playback copy: 16-bit PCM, 44.1 kHz. UI tap |
| `sfx/confirmation_001.ogg` | `Audio/confirmation_001.ogg` | Source recording |
| `sfx/confirmation_001.wav` | converted from `confirmation_001.ogg` | Playback copy: 16-bit PCM, 44.1 kHz. Correct answer |
| `sfx/error_001.ogg` | `Audio/error_001.ogg` | Source recording |
| `sfx/error_001.wav` | converted from `error_001.ogg` | Playback copy: 16-bit PCM, 44.1 kHz. Incorrect answer |

## Victory jingle

Pack: Music Jingles by Kenney Vleugels (https://kenney.nl/assets/music-jingles). Licence text: `sfx/music-jingles-license.txt` (CC0).

| File | Original filename | Use |
| --- | --- | --- |
| `sfx/jingles_HIT00.ogg` | `Audio/Hit jingles/jingles_HIT00.ogg` | Source recording |
| `sfx/jingles_HIT00.wav` | converted from `jingles_HIT00.ogg` | Playback copy: 16-bit PCM, 44.1 kHz. Puzzle Rush completion |

Playback uses one music player and one effect player, so a sound effect does not restart the music. Failures are logged in debug builds and do not stop a run.

On iOS the session category is `playback`, so the Ring/Silent switch does not mute the game. The app does not declare background audio. Music pauses when PuzzleRush leaves the foreground and resumes only if the run is still active.
