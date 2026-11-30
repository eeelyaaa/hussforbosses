# Release art: FigCraft layout (art-director, 2026-11-30)

File: `assets-src/page/release-art.figcraft` (built by `assets-src/page/build/build_release_art.py` + `run_release_art.py`; re-running replaces the file). Exports in `assets-src/page/export/`. Nothing generated, uploaded, committed; no Studio, no locks. Judged from the exported PNGs and `_tile-check-320x180.png` (every 16:9 piece at 320 x 180 on light and dark). The manager's playtest/page checks (real Home tile, moderation, event crop) stay UNVERIFIED.

## Exports (all bytes under 3 MB)
| File | Size px | Bytes | Recommend |
|---|---|---|---|
| `icon-512.png` (HUSS, top-right in sky) | 512 | 410,522 | **UPLOAD** (text version; the word reads at 150, is a smudge at 64) |
| `icon-512-no-text.png` / `icon-1024-no-text.png` | 512 / 1024 | 365,658 / 1,228,232 | fallback if the manager prefers no word |
| `icon-preview-strip.png` | 660x260 | 67,462 | check only (150 and 64 px, light and dark) |
| `thumb-1-punch-1920x1080.png` | 1920x1080 | 2,899,483 | **UPLOAD this (no caption)** |
| `thumb-1-punch-1920x1080-caption.png` | 1920x1080 | 2,712,431 | alt: caption stack covers tree and wall only |
| `thumb-2-fight-1920x1080.png` | 1920x1080 | 2,627,209 | alt |
| `thumb-2-fight-1920x1080-caption.png` | 1920x1080 | 2,472,526 | **UPLOAD this** (HUSS HUSS HUSS! over sky, clear of shark and avatar) |
| `thumb-3-base-1920x1080.jpg` | 1920x1080 | 747,438 | alt (PNG was 3.4 MB, so JPG) |
| `thumb-3-base-1920x1080-caption.jpg` | 1920x1080 | 740,162 | **UPLOAD this** (36 BOSSES on the wall; the picture is busy and the number is the hook) |
| `ad-1-fight-1920x1080.png` (wordmark, no line) | 1920x1080 | 2,252,909 | ad concept 1 |
| `ad-2-base-1920x1080.png` (wordmark + 36 BOSSES) | 1920x1080 | 2,731,013 | ad concept 2 |
| `ad-3-punch-1920x1080.png` (wordmark + HUSS HUSS HUSS!) | 1920x1080 | 2,293,241 | ad concept 3 |
| `group-icon-512.png` | 512 | 389,998 | **UPLOAD**; `group-icon-preview-strip.png` (660x260, 58,977) is the circle check |
| `event-giant-teaser-1920x1080.png` | 1920x1080 | 1,233,096 | **UPLOAD** for Saturday |
| `_contact-sheet.png` (3000x1500), `_tile-check-320x180.png` (1840x960) | | 2,486,385 / 1,852,473 | for the manager |

Thumbnail order on the page: D2 punch, D3 fight, D4 base. Ad line assignment is a team call: HUSS HUSS HUSS! on the punch ad, 36 BOSSES on the base ad, none on the fight ad.

## Acceptance (plan section 5) per group
| Check | Icon | Thumbs | Ads | Group | Event |
|---|---|---|---|---|---|
| Reads small | PASS at 150; 64 px: picture reads, the word is about 6 px tall and not legible (FAIL for the word at 64, pass for the picture; the no-text file is the answer) | PASS at 320x180 (captions legible, subjects clear) | PASS (wordmark plates readable at 320) | PASS (glove, teeth, avatar eye in circle at 150 and 64) | PASS (shape, eyes and ??? read) |
| Core action | PASS | D2, D3 PASS; D4 shows the reward | PASS (each its concept) | PASS | n/a |
| Matches game | PASS (the pictures are the generated files, unedited: crop and zoom only) | PASS, but D2 frog is simplified (known) | same | same | PASS, picture darkened only |
| Real content only | PASS | PASS (the base shows Star Golem, chosen by the manager) | PASS | PASS | PASS (the giant is a generic stepped silhouette, no existing creature; the Saturday update must really be the Giant) |
| Honest, no Robux or rewards | PASS | PASS (36 BOSSES is true) | PASS | PASS | PASS conditional on the update landing |
| Style guide (Montserrat Black only, white with ink outline and hard shadow, red and blue plates, no gradients, glow or soft shadow) | PASS | PASS | PASS | PASS | PASS; eyes are plain white, not flash yellow (yellow is hit feedback) |
| Layout | PASS: word clear of glove, teeth, eye | PASS: bottom 15% has no text; text in top half. The punch caption sits over tree and wall. D4 bottom edge still shows the avatar's hair (known) | PASS: wordmark top 40-240, line 262-420, bottom 15% clear. The ad-3 line crosses the top of the bag | PASS: content inside the 80% circle (avatar hair is cut by the circle on purpose) | PASS: eyes and ??? within middle 60% (??? bottom edge at 82%) |
| File | PASS | PASS (JPG for base only) | PASS | PASS | PASS |
| No watermark / generated letters | PASS | PASS | PASS | PASS | PASS |

Wordmark note: the red plate and the blue bar are my team reading of the kit (plan section 4); the manager sees them on the board.

## Known flaws and what only a regenerate fixes
- **Blurred pet under the avatar, fight picture (D3, ad-1, event).** Not croppable: it sits directly under the avatar (x 1470-1570, y 780-960 on the 1920 frame), so any crop that removes it removes the avatar. On the event card the dark tint hides most of it. Fix: a new fight shot with pets hidden (Studio photo, no credits) then a regenerate at 2k, **1.75 credits** (balance 3.99); or ship as is.
- **Base thumbnail:** the avatar's hair is cut at the bottom edge and the right-hand boss area is crowded. Retake plus regenerate 1.75.
- **Punch thumbnail:** the frog is simplified; a regenerate (1.75) with the frog in the keep-list.
- **Icon word at 64 px** unreadable; to fix, the word would have to be about twice the size and cover the picture: not recommended, use the no-text file if the 64 px look matters more.
- **Event card:** the silhouette is plain blocks (reads a little like a robot or a space invader) and sits in front of the scene, not behind a wall, because there is no wall photo at this crop. A thin blue sliver of the shark shows at the shoulder's top right edge (about x 1030-1060, y 385). A hub-gate capture (no credits, Studio) would let the giant rise behind a real wall: 0 credits if captured, 1.75 only if regenerated.
- Fight caption crosses the ice bridge sky area, not any subject.
