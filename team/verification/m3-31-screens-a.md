# M3-31 Screens A + HUD slots (gui-designer, 2026-11-28)
Pass: Function. Status: **code done, repo scans clean, UNVERIFIED in Studio** (no studio lock taken; the wave gate runs it).

## Changed
- `Ui/Kit.lua` (frozen after this wave): `IconButton`, `CloseButton`, `Header`, `Row`, `Card`, `Price` (cash / Robux; default, disabled, spent), `ProgressBar`, `TabBar`, `Badge`, `RarityTag`, `ScrollList`, `Button.setSpent`, `Button.restyle`, `studAudit`.
- `Ui/Hud.lua`: slots are stud icon buttons (3 per row under the counters), `Upgrades` and `Pets` built in, `Hud.onOpen/open/badge/sizeTiles/eventSlot`, modal close = `Kit.CloseButton`. Contract: `requirements/m3-feedback-contract.md`, "HUD slots".
- `Ui/Toasts.lua` studded (quiet tile), width from tokens, drops below the event slot. `Ui/BossPanel.lua`: picture card studded, rarity shown as `Kit.RarityTag`. Counters, Offline, Rebirth, Settings, Bag already sit on Kit surfaces; no change needed.
- `Skins/brickbrawl|stub/Tokens.lua` ui block: iconBtn*, hudSlotCols, rowH, card*, progressH, tabH, badgeMinPx, closePx, eventBanner*, toastW (same keys; `Shared/Skin.lua` SCHEMA lists them). `Names.lua` both: `ui.tiles.upgrades/pets`, `ui.robuxPrefix`.
- Not touched: `HussBar.lua`, `HussButton.lua` (already studded through Kit; no change needed). The white M2 text tiles are gone.

## Repo scans (2026-11-28)
check_guard 0 missing; check_skin 0 hits; check_labels 0 problems; check_nosteal 0 hits (4 pending in other owners' files); gate_scans 4 of 4 clean.

## Studio run (orchestrator, wave gate; edit mode, after one sync)
`require(game.ServerStorage.DevSync:Clone()).run("checks/UiKit.lua")`, `.run("checks/HudViews.lua")`, `.run("checks/ScreensA.lua")`. Expected: every line PASS, 0 FAIL, "every surface carries the stud tile (n of n)". If `studAudit` names a flat surface in HussBar or FightOverlay, that file is the huss/fight owner's: list it, do not patch.
Show hooks (set the Workspace attribute, run the script, set it to "" and run again to remove):
- `ScreensAShow` = boss | bag | bag2 | away | rebirth | confirm | settings | toasts, with `ScreensAVp` = phone | small | tablet | desktop. The HUD (with the slots) is always behind the screen.
- `UiKitShow` = phone | small | tablet | desktop | desktop2: the kit sheet, now with rows 5 and 6 (slot, close, header, card, prices, tabs, progress, badge, list row, rarity tags).

## On-screen checks (main session; UNVERIFIED until looked) at 874 x 402, 640 x 300, 1280 x 720 mouse
For each, write "stud tile visible" or the fault:
1. Power tile, cash tile; 2. the six slots (Shop gold, Upgrades green, Rebirth, Pets, Settings, Bag white): stud face, icon (Pets shows a stand-in square), label readable, nothing under 44 px (640 x 300: faces grow to 61 px); 3. slots sit left of the toasts and above the thumbstick zone, nothing touches the Huss button; 4. toasts (info, warn, good) studded; 5. boss panel: panel, header, Picture card studded, rarity tag in the tier colour; 6. bag, rebirth, confirm, settings, away: panel, header, X, buttons studded; 7. kit sheet rows 5 and 6; 8. tap Upgrades and Pets with nothing registered: shake, no error; 9. count the buttons a new player sees in the first minute: 6 slots + Huss.
Text over studs: the 30% tile under 14 px text; if busy, set `studTileTransparency` toward the quiet value (a token change only).

## Needs
- A `pets` icon (not on board 04; the manager's "no new icon" rule: the main session decides whether to make one). `Icons.sell` is 0, so the Sell slot uses the cash icon.
- Nothing committed. Repo: huss-for-bosses (ro-team untouched).
