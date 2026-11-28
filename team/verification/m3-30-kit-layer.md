# M3-30 UI kit layer (gui-designer, 2026-11-26)

Pass: Function. Files: `Ui/Kit.lua` (extended, not forked), `Ui/Counters.lua` (now built from `Kit.Counter`), `Ui/HussButton.lua` and `Ui/Hud.lua` (read the new tokens),
`Skins/brickbrawl|stub/Tokens.lua` (ui block, same keys in both), `Shared/Skin.lua` (SCHEMA lists the new keys), `studio/checks/UiKit.lua` (new check + on-screen sheet).

## What the kit layer now has
| Piece | Where | Notes |
|---|---|---|
| Stud tile | `Kit.StudTile(parent, corner, fixedScale, quiet)` | 16 px at phone scale, clamp 12..32 on screen; UDim Offset is whole, so the size now rounds UP (a tile at its 12 px floor is never drawn under it). Strength from `Tokens.ui.studTileTransparency` (0 = dark L 30%, as approved); `quiet = true` uses `studTileQuietTransparency` (0.33, dark L about 20%) |
| One UIScale | `Kit.Scale` (unchanged) | min(w/874, h/402), x0.75 on mouse. Check: exactly one layout UIScale per screen gui |
| Safe areas | `Kit.safeInsets()`, `handle.getSafe()` | design-px insets from the real top bar (+10 px gap), `GetSafeZoneOffsets` left/right/bottom; `getSafe()` returns a frame inside them (made on first call, follows TopbarInset and scale) |
| Keep-out zones | `Kit.keepOut()` | jump button (80 + 22 + 12 screen px) and thumbstick zone (150), design px, root space |
| Huss size | `Kit.hussDiameter()` | 120, never under 96 on screen; HussButton reads it |
| Components | `Kit.Well`, `Kit.Chip` (tier), `Kit.Tag` (BOUGHT, 26 px), `Kit.Counter`, plus existing `Plate/Panel/Button/Icon/Text` | sizes and colours from the skin table; text passed in from `Skin.Names` |
| Touch floor | `Kit.Button` adds an invisible `Hit` that grows only to 44 px on screen and follows scale changes | |
| Glyphs | `Kit.Glyph / glyphLabel / glyphKind` | docs/controls.md: F/RT, E/X, BKSP/B, Q/Y, B/UP, N/RIGHT, M/LEFT, sell DOWN, close B; nothing on touch |
| Audit | `Kit.audit(root)` | lists text under 14 px on screen, pressables under 44 px, Huss area under 96: the G9 scan the screen tasks call |
New tokens (`ui`): tagH 26, chipPadX 8, glyphPlatePx 32, studTileTransparency 0, studTileQuietTransparency 0.33, safeGapPx 10, jumpPx 80, jumpMarginPx 22, jumpGapPx 12, thumbZonePx 150 (starting value, to check on a phone).

## Scripted (Studio MCP, edit mode, studio lock held, synced 130 files)
- `checks/UiKit.lua`: **365 passed, 0 failed**, five viewports (phone 874x402, small 640x300, tablet 1024x768, desktop 1280x720 and 1920x1080): scale rule, one UIScale, root covers the viewport, tile 16.00 px at phone and 12..32 elsewhere, tile strength tokens, panel/well/tag/chip(6)/counter colours and heights, disabled button, a 28 px button's hit area >= 44 px on screen at every viewport and after a change to 640x300, Huss >= 96 px, insets not negative, safe frame inside the screen, keep-out sizes, glyph table and plate sizes, no glyph on touch, `Kit.audit` with no pressable under 44 px and no text under 14 px at phone, tablet and both desktops.
- **Montserrat Heavy**: `Tokens.font.weight "Heavy"` = Enum.FontWeight.Heavy (900) = Montserrat Black. Measured at last (M1-15's bounds call was inconclusive): TextBounds of "HUSS HUSS HUSS 0123456789" in a label, Heavy vs Bold: 298 vs 290 (phone), 220 vs 215 (small), 337 vs 335, 323 vs 319, 483 vs 471: Heavy resolves to the wider face at every size. Whether it looks like the type board is an on-screen item below.
- Regression reruns after the change: **ScreensA 1944 passed, 0 failed** (same count as M2); **ScreensB 2164 / 0**; **ScreensC 5762 / 0**. Smallest text on screen 13.2 px at 640x300, unchanged (the 1.3x boost cap, M1 limit; 14 px at 874x402 and larger).
- `check_skin.py` 0 hits, `check_guard.py` 82 scripts clean, `check_labels.py` 0 problems, `check_streaming.py` 0.
- Not run: play mode, a tap on a button, a phone's real inset.

## Judgement calls
- **30% dark L under text: kept at 30%** (the approved art). Reasoning only (no pixels measured, no image library installed): the L is about 7% of the tile thick, ~1 px at 16 px and under 1 px at 12 px, and the text has a 2 px ink outline; so text legibility is carried by the outline. The lever to 20% is a token plus `quiet = true`, with no new upload. On-screen item 2 decides; if busy, M3-31 sets `quiet` on counters and the Huss button label surface.
- **Whole-pixel tile**: see above.

## On-screen checks owed (main session; UNVERIFIED until looked at)
Show the sheet: Workspace attribute `UiKitShow` = phone | small | tablet | desktop | desktop2, run `checks/UiKit.lua` (leaves `StarterGui.KitSheet`; set `""` and run again to remove). Beside `ui-kit/01`, `02`, `03` boards and the M3-00 baselines:
1. Stud tile at 16 px (phone) and 12 px (small): same look as `01-foundations.png`'s 16 px strip; the panel and the quiet panel side by side.
2. "POWER 1,234" over the studs at phone and small: readable, or busy? If busy, use the quiet tile (item 1's second panel shows it).
3. Type: the HUSS line vs `01-foundations.png`'s type board (Black weight), the Bold sample under it.
4. Chips (6 tier colours), tag, well, both counters, buttons (default, disabled, the 28 px one), glyph plates (keyboard, gamepad rows; touch row is empty by design).
5. Safe frame: at the phone viewport the sheet should start under the top bar and stay clear of the bottom corners.
