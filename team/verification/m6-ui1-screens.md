# M6-UI-1: the M6 screens (gui-designer, 2026-11-29)
Code only: no Studio lock, no sync, no play session. Luau re-read for syntax. Repo scans (rule 7) all clean: guard 184/0, skin 0 hits, streaming 0, labels 0 problems, nosteal 0, assets 298/0 missing, analytics 0 problems.
Inputs: `m6-common`, `m6-contract` s6, `m6-hud` (UI-0), `m6-playtest-bugs`, `m6-save-fix`, `m6-design`. `m6-button-look.md` (A-2) does not exist yet: see TEAM CALL 3 in `decisions.md`.

## What changed
| File | Change |
|---|---|
| `Ui/Hud.lua` | SIDE, RIGHT_ORDER, COL_PAD, RIGHT_PAD, LEFT_THUMB_KEEP, SELL_GAP, JUMP_CLEAR, QUIET now read `Config.UiScreens.HUD_COLUMNS` (no locals; ContractM6 C10 passes). NOT SAVING chip (`SaveChip`, `Hud._onProfile`, reads `Profile.Changed.saving`): under the counters, left column steps below it, hidden in a fight |
| `Config/UiScreens.lua` | `SAVE_CHIP`, `DAY7` numbers |
| `Ui/Kit.lua` | `Kit.rarityStyle(id)` (colour, word, text colour by `Ids.rarityOf`), `Kit.RarityTag{creatureId}`, `Kit.Card{creatureId}`, `Kit.Button{secondary}` (quiet tile) |
| `Ui/BossPanel.lua` | chip and plate colour by `rarityStyle`; picture = `Kit.Portrait(Ids.portraitKey)`: never an empty plate (the old "no id = plain plate" is gone) |
| `Ui/Confirm.lua` | tier chip by `rarityStyle` |
| `Ui/ScreenFun.lua` | reveal takes the special (teal, SPECIAL, `portraitSpChamp`, silhouette fallback via Kit.celebrate) |
| `Ui/Rewards.lua` | `kind = "special"` handled in every boss-kind test (icon, amount = the special's name, claim fly, reveal, rise); day-7 tile in champion teal with `Kit.Portrait` (silhouette until the id lands) and a SPECIAL chip; "<name> in N days" / "tomorrow" line under the track from day 1 (`Names.m6.day7`); `HFB_Day7Show` card / claim (read once, cleared). `grows` is for the Boss panel (D7-1 supplies `BestZone`; no reader here) |
| `Ui/EventBanner.lua` | big/small banner keeps clear of `TilesR` / `TilesS` too |
| `Ui/WorldLabel.lua` | `WorldLabel.plate(gui, fill, tint, ink)`: clean rounded text well in studs |
| `Ui/ZoneCard.lua`, `Ui/Tutorial.lua`, `Ui/Pets.lua` | checked, no edit needed: ZoneCard already clears both columns (UI-0); Tutorial finds `Tile_<slot>` recursively, so the moved buttons resolve and the hole follows; Pets has no boss portrait (pet portrait falls back to the name) |
| `Skins/*/Names.lua` | `ui.reasons.notSaving`, `serverFull` (save-fix patch), `ui.notices.savingChip` (both skins) |
| `studio/checks` | `ScreensM6.lua` (new, edit), `ScreensM6Probe.client.lua` (new, real play); `ScreensB:160`, `ScreensEvent:179,220`, `ScreensFight:259` read `TilesR` / `TilesS` too |

## Gate runs (expected)
- Edit mode, after a sync: `require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensM6.lua")` -> `ScreensM6: PASS`, 0 failed (rows M1 to M8 at 874x402, 640x300, 1024x768, 1280x720; about 140 rows). Then `ScreensA`, `ScreensB`, `ScreensEvent`, `ScreensFight`, `ScreensRewards`, `ScreensZoneCard`, `ScreensTutorial`, `HudViews`, `TextFit` unchanged counts (ScreensRewards rows for the day-7 tile may need the `special` card: expect none, the hook is off by default).
- Real play (stand-in store, AgentGuard): install `checks/ScreensM6Probe.client.lua` as `StarterPlayerScripts.HFB_M6Probe`; set `workspace.M6Probe` = `sizes`, wait 1 s, read TestReport `m6ui`, clear; then `day7`, `tutorial`, `chip`.
  - sizes: three entries (874x402, 640x300, 1280x720): `hit` = [] (no overlap among columns, counters, Huss ring, jump, stick), `small` = [], L >= 3, R >= 3.
  - day7: tile true, chip true, pic `silhouette` (or `image` once `portraitSpChamp` is pasted), days true.
  - tutorial: all six tiles give a rect, none `MISSING`.
  - chip: shown true, leftBelow true.
- `TutorialLive` walk (holes on the moved buttons) and `HFB_EventStart rush,zone=1` reveal: as in `m6-hud.md`.

## Patches wanted in others' files
- `Controllers/Base.lua` `_levelTag` (BUG's): after `WorldLabel.new`, `WorldLabel.plate(gui, C.panelGrey, 0.8, C.ink)` puts the two lines on a clean well (the "kit's look"); for the special use `Kit.rarityStyle(data.creatureId)` as the Name colour.
- `Controllers/BossVisuals.lua:450-451`, `Controllers/PlacedLod.lua:29` (CR-S1's): tag colour and word via `Kit.rarityStyle` is client UI-only; they may call `Ids.rarityOf == "special"` with `Tokens.colors.rarity.special`.
- `Controllers/Base.lua:494,530` (D7-1): the BossPanel `grows` line needs the plot's `BestZone`; add it when the panel gets a reader (not built here: no data source yet).
- Sell-confirm for the special already goes through Confirm (precious), now with the SPECIAL chip.

## On-screen list for the orchestrator (computer use, device emulator)
1. 874x402 and 640x300: HUD columns, no touch with the Huss ring, jump button or left stick; carry a boss: SELL beside the right column.
2. `HFB_Day7Show = card`, open Rewards: day-7 tile in teal with a SPECIAL chip and a dark silhouette (or the portrait), "CHAMP ROO IN n DAYS" under the track; `claim` plays the reveal in teal, word SPECIAL.
3. Boss panel of a placed boss: no blank picture frame; level 5+ and the special show the precious confirm card with the right chip.
4. Under AgentGuard (profile not saving): orange NOT SAVING chip under the counters, left column below it; gone in a fight.
5. Event banner and zone card centred, not over either column, at 640x300.
6. Placed-boss level label (after the Base patch): readable on a plate, shrinks with distance.

## UNVERIFIED
Everything: nothing ran in Studio. `ScreensM6` M3 and M8 depend on `Hud._onProfile` and `Rewards.open()` working in edit mode (if `Rewards.open` needs `Rewards.start`, call it in the check). The NOT SAVING chip text width at 640x300 and the 6-figure SELL button are on-screen items. L5/L6 icons and L7 (rebirth bar under 1%) were not in the contract paragraph for this task and are untouched.
