# M3 UI look pass (gui-designer, 2026-11-28)

The manager, on the HUD screenshot: "all these UI elements should definitely have the stud UI texture on them as well."
Pass: Function + Friction (checks below); Look on screen is the orchestrator's (list at the end), the manager judges at the playtest.

## Root cause: the tile was present but too faint to see
- The approved UI tile (`assets-src/stud/stud-ui-overlay-64.png`, `Tokens.stud.uiTileId`) draws its dark L at alpha 84/255 (0.33),
  about 4/64 of the tile wide; the light line is 49/255 (0.19). Measured from the PNG.
- The Kit drew it as ONE layer with a 12 px on-screen floor. At the orchestrator's play viewport (scale 0.56) and on any small phone,
  that is a half-pixel line at 33%: on yellow, green and white faces it vanishes at a glance (rows on white still showed some speckle,
  which is why the Upgrades screen looked studded and the HUD did not). The "quiet" tile (transparency 0.33) was only 22%.
- The checks only asked "is there a Studs child", so they passed. Nothing else (ZIndex, ImageColor, transparency of the face) was wrong.
- Found on the way: (1) a UIPadding on a studded surface (counter, chip, badge, toast) shrank the tile away from the edges;
  (2) nesting a scale-sized image inside a scale-sized image makes an AutomaticSize parent grow without end (measured: 96 -> 2,208 px).

## What changed (repo `huss-for-bosses`; nothing committed)
- `Ui/Kit.lua`: `StudTile` draws `studTileLayers` (2) stacked copies, siblings `Studs2..` that follow `Studs` (dark L 55%, light 34%);
  quiet = 1 copy (33%) only under ink text. `Kit.studAlpha`, `Kit.setStudQuiet` (tabs/toggles that switch text colour), padding
  fit for non-automatic surfaces. Kit.Button: ink text gets the quiet tile. Chips, tags, badges, cards, progress tracks, glyph plates now
  carry the full tile. Text floor boost cap 1.3 -> 1.45. IconButton: no stand-in square when the icon id is 0. Strict
  `Kit.studAudit` now measures alpha (>= 0.45 coloured, >= 0.30 quiet), tile >= 14 px on screen, and that the tile covers the face.
- `Skins/brickbrawl` and `stub`: `Tokens.ui` studTileMin 14, studTileQuietTransparency 0, studTileLayers 2, studTileQuietLayers 1;
  `Icons` + pets, focus, vault, mult, event, titan, rareRush (0); `Names.ui.settings` + shake, reducedMotion.
- `Ui/Hud.lua`: slot colours (Shop gold, Upgrades green, Pets pink, Rebirth orange, Settings/Bag blue, Sell green); cells widen to
  the widest label; `Hud.badge` idempotent.
- `Ui/Upgrades.lua`: badge every update (fixes the W3 gate failure: the cached state went stale across a HUD rebuild); icons
  fastCarry/focus/mult/vault with board-04 fallbacks while 0; no second tile on rows.
- `Ui/Settings.lua`: SCREEN SHAKE / REDUCED MOTION rows (ON green / OFF white stud buttons), `Feel.setOptions` (pcall-guarded),
  payload carries both booleans, `onProfile` reads them back. Slider knob studded.
- Studded too: HussButton pips and hold glyph, HussBar track (styling only), FightOverlay health track and tier chip, Settings and
  Bag rows, Bag toggle, Boss panel and Offline wells, Rebirth bar and columns. Toasts slide right of the slot stack on a narrow phone.
  Confirm and Spin tier chips 10-12 px wider (LEGENDARY/UNCOMMON at the 14 px floor). BagPanel guards a malformed State.
- New check `studio/checks/UiLook.lua` (S1 to S5 below).

## Checks (Studio MCP, edit mode, lock `gui-lookpass`; no play mode needed)
| Check | Result |
|---|---|
| UiLook (new: HUD + Upgrades, Pets, Settings, Rebirth, Bag at 5 viewports) | 316 / 0 |
| UiKit | 495 / 0 |
| HudViews | 262 / 0 |
| ScreensA | 2167 / 0 |
| ScreensB | 990 / 0 |
| ScreensC | 4927 / 0 |
| ScreensUp (was 1731 / 45) | 1776 / 0, smallest text 14.0 px |
| ScreensPets (was 414 / 1) | 415 / 0 |
| Repo: check_guard, check_skin, check_labels, check_nosteal | clean |

UiLook measured, per viewport (phone 874x402 / small 640x300 / tablet / 1280x720 / 1920x1080): tile on screen 16.0 / 14.6 / 18.7 /
17.6 / 26.4 px; every coloured surface alpha 0.55 (threshold 0.45), quiet wells 0.33 (threshold 0.30); ink text vs its darkest
stud pixel at least 5.06:1 (threshold 4.5); all HUD slots palette-coloured, none white, no stand-in square; labels fit.
Thresholds: 0.45 is above the single layer (0.33) the orchestrator saw as invisible; 0.30 is the M1 proof level the manager approved.
Run order note: run a check right after a sync that swapped modules; screen modules keep state between checks run back to back
(UiLook after ScreensC once failed "Bag opens", fixed by the BagPanel guard; ScreensA after UiLook fails "Hud.open(pets) with no screen").

## For the data owner (not edited: Data is not mine)
Settings sends `{ music, effects, shake: boolean, reducedMotion: boolean }`; the server keeps only music and effects today.
1. `Data/Schema.lua` DEFAULTS: `settings = { music = 1, effects = 1, shake = true, reducedMotion = false }`.
2. `Schema.validate`: `type(s.shake) == "boolean" and type(s.reducedMotion) == "boolean"` (the migration fill at line ~193 already
   copies missing default keys).
3. `Data/Session.lua` Profile.Settings handler: accept optional booleans (`p.shake == nil or type(p.shake) == "boolean"`, same for
   reducedMotion), keep the old value when absent, write `q.settings = { music, effects, shake, reducedMotion }`.
4. `Shared/Net.lua` payload comment: `{ music: number, effects: number, shake: boolean?, reducedMotion: boolean? }`.
Until then the toggles work for the session only (Feel is set at once).

## On-screen checks owed (orchestrator, computer use; UNVERIFIED until looked at)
1. Play, phone 874x402 and 640x300 emulator, and desktop: the stud pattern is visible at a glance on the Power and cash plates and on
   all six slot buttons (no zoom). Studs read as the classic Roblox stud (square stud, dark L, light line), not as noise.
2. Slots: Shop gold, Upgrades green, Pets pink with only "PETS" below (no icon, no black square), Rebirth orange, Settings blue.
3. Text: POWER/cash numbers and slot labels readable over the studs; HUSS! on the red button.
4. Upgrades and Pets at 640x300: rows readable, the green "!" badge on the Upgrades slot when cash covers a row.
5. Settings: four rows fit at 640x300; SCREEN SHAKE OFF stops the camera shake on a hit; REDUCED MOTION ON calms it.
6. White wells and the white X: studs present but quiet; ink text clean.
7. If the studs still read faint, the next lever is `studTileLayers = 3` in both skins' Tokens (alpha 0.70), or a bolder tile asset.

## Look review fixes (gui-lookfix, 2026-11-28; audits/m3-23-look-review.md F1, F4 code half, W2-B gamepad)
- `Ui/Hud.lua`: Pets, Rebirth, Settings, Bag = WHITE stud buttons (full 2-layer tile, alpha 0.55, not quiet); Shop gold, Upgrades and Sell green. Pets slot icon key `pet_cash` (Penny Pig portrait; id 0 until uploaded, then label only). `Hud.linkPad()` gamepad order (row-major, 3 per row).
- `Ui/BagPanel.lua`: speedLevel guard like strengthLevel (UiLook failed "Bag opens" 5/5 on a State without it).
- `studio/checks/UiLook.lua` S3: expects gold/green/white faces and `Kit.studAlpha >= 0.45` on every slot face, white included (measured 0.55 on all; contrast of ink text unchanged 5.06:1; tile on screen 16.0 / 14.6 / 18.7 / 17.6 / 26.4 px).
- Studio (edit mode, lock gui-lookfix, synced then run): UiLook 346/0, UiKit 495/0, HudViews 262/0, ScreensA 2167/0, B 990/0, C 4927/0, Up 1776/0, Pets 415/0; smallest text 14.0 px. Repo scans clean (guard, skin, labels, nosteal, streaming). No play mode, no HFB_ attributes set; lock released.
- UNVERIFIED on screen (orchestrator): white slots show studs at a glance at phone 874x402 and 640x300 (compare `m3-w5-look/hud-studs.jpg`); pet_cash portrait on the Pets slot after upload.
- Not done (waits on uploads): wiring the 7 icon ids and 7 pet portraits (`images.txt` has none yet) and the wells.
