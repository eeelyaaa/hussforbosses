# M5 UI playtest fixes: P4, P5, G9 (gui-p45, 2026-11-28)

The manager's playtest (`decisions.md`, 2026-11-28; screenshot `m5-manager-playtest/rebirth-screen.png`): studs ran under body text, two
stud layers stacked, and "$0 bought cash (bought cash" was cut on the Rebirth screen. TEAM CALLs M5-P4-1..3, M5-P5-1, M5-G9-1.

## What changed (game repo only)
- `Ui/Kit.lua`: `Kit.textWell` (clean inset panel: solid fill, ink outline, 1 px inner edge "Inset", attribute `TextWell`); Kit.Plate makes
  one for `quiet`/`textWell`; Kit.Well, chips, tags, badges, glyph plates and progress bars are text wells. `Kit.strongStroke` (3 px on
  header titles), `Kit.SectionHeader` (plate-blue strip), `Kit.measure` / `Kit.textSize`, `Kit.iconLabelH`, `Kit.textAudit` (the new
  text-fit audit), studAudit now reports text wells, studded wells and stacked grids; STUD_MIN_ALPHA 0.30.
- `Skins/*/Tokens.lua`: `studTileLayers` 1 (one grid), new `insetPx`, `insetShade`, `headingOutlinePx`, `sectionH`, `measureSlack`,
  `modalMarginPx`. `Skins/*/Names.lua`: upgrades `sections` + new hint, bag `tierTitle/tierBody/nextTier/topTier/upgrades`, `alerts.badge`.
- `Ui/Hud.lua`: a modal taller than the room under the top bar scrolls as a whole (`BodyScroll`, 8 px bar) and is centred in the safe
  band; `Hud.modalRoom`; `Hud.onModalOpened`, `Hud.onTileAdded`; textBox is a text well; slot grid follows the label floor.
- `Ui/Rebirth.lua`: columns are text wells as tall as the longest measured text (no inner scroll); confirm box measured; reports
  `rebirthReady`. `Ui/Confirm.lua`, `Ui/EventBanner.lua`: text boxes measured. `Ui/Shop.lua`: description wells measured, section
  headings stroked.
- `Ui/Upgrades.lua`: P5, the one place cash is spent: section headers PUNCHING BAG / TRAINING / YOUR BASE; effect lines wrap and the row
  grows; reports `upgradeAffordable` to Alerts. `Ui/BagPanel.lua`: the bag only (name, tier, Power per punch, next bag) + UPGRADES
  button (opens Upgrades); Auto Punch rows kept (Robux, the bag's behaviour).
- New `Shared/Config/Alerts.lua` (the rules table) and `Ui/Alerts.lua` (the mechanism). `Ui/Pets.lua`: one word (`quiet` off on the
  card, so the card is studded and its text sits in the DescWell).
- Checks: new `studio/checks/TextFit.lua`; updated ScreensA (bag panel), ScreensB/C/Up (text wells exempt), ScreensC (bag rows),
  ScreensPets, UiKit, UiLook (thresholds).

## Studio checks (edit mode, lock `gui-p45`, after a full sync; play stopped; no HFB_ attribute left; no HussHud left)
| Check | Result |
|---|---|
| TextFit (new; 56 screens x 4 sizes, 1,019 labels measured, 403 text wells) | 528 passed, **1 failed** (below) |
| UiKit | 505 / 0 PASS |
| UiLook | 346 / 0 PASS (stud alpha 0.33 every size, tile 14.6 to 26.4 px, ink contrast 5.06:1) |
| HudViews | 287 / 0 PASS |
| ScreensA | 1975 / 0 PASS |
| ScreensB | 990 / 0 PASS |
| ScreensC | 4927 / 0 PASS |
| ScreensUp | 1836 / 0 PASS |
| ScreensEvent | 356 / 0 PASS |
| ScreensPets | 415 / 0 PASS |
| CheckSkin | 13 / 0 PASS (it armed `HFB_ForceSkin`; cleared right after) |
| Repo scans (`tools/gate_scans.py`) | 6 / 6 clean |

Rebirth at 640x300 and its confirm scroll as a whole (content taller than the screen); everywhere else no modal scrolls.

**Still cut (1 fail, not fixed: `Ui/Pets.lua` is the scripter's file, restyle-only for me):** at 640x300 the Pets cards' one-line
`DescWell.Desc` (e.g. "Every bag punch gives double Power.") needs 40 design px and has 36 (7 cards). Fix: in `Pets.card`, size the
DescWell to `Kit.measure(S.desc[petId], TY.small, cw - 10, true).Y + 4` (and the card height to match), or drop `TextTruncate`. One
edit for whoever owns Pets.lua; TextFit then passes.

## G9 badge rules (defaults, `Config/Alerts.lua`; the designer's section 6 replaces them there)
Upgrades: while any upgrade is affordable. Rebirth: while the requirement is met. Shop: Starter Pack neither owned nor given, until the
shop is opened (per session). Pets: a pet that arrived during the session, until the Pets screen opens (owned at join = viewed; viewed is
not saved). Settings: never. TextFit G9 rows all pass (incl. any-route open, redraw after a HUD rebuild).

## On-screen checks for the main session (UNVERIFIED until looked at)
Each check script has a "leave it on screen" mode: set the workspace attribute, run the check, look, then clear it and run again.
1. Rebirth (the playtest screen): `ScreensAShow = "rebirth"`, `ScreensAVp` = phone, small, desktop2; run `checks/ScreensA.lua`. Expect
   three white columns with NO studs under the text, a thin inner edge, the grey studded panel around them, every line whole
   ("...is not returned)" visible); at small the panel shows a scroll bar. `"confirm"` for the second screen.
2. Bag panel: `ScreensAShow = "bag"` / `"bag2"`. Expect the bag's name and tier, the next bag line, a white UPGRADES button, no $ price.
3. Upgrades: `checks/ScreensUp.lua` on-screen mode (or play: the green UPGRADES slot). Expect PUNCHING BAG / TRAINING / YOUR BASE blue
   strips with Punch Strength and Punch Speed under the first; rows are clean wells; effect lines wrap, nothing ends in "...".
4. Shop and Starter Pack: `ScreensCShow = "shop"` / `"starter"`. Expect clean description wells, stroked section headings on the studs.
5. Pets: `checks/ScreensPets.lua` on-screen mode at small: the known cut description (above).
6. Badges: in play, with cash for an upgrade: the red "!" on UPGRADES; at 10M Power on REBIRTH; on a fresh profile (Starter Pack not
   owned) on SHOP until the shop opens; never on SETTINGS.
7. Look at one header and one button at phone size: single stud grid (no doubled L marks), the header title's thicker outline.
