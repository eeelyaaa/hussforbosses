# M7 W2 (gui-designer B): pet tiles, bonus chips, F11 fix, BEATEN button
Date 2026-12-02. Flags: PET_PROMPTS (tiles, chips), GIANT + BOSS_HOURS (BEATEN). Off = the released look (P1 rows).

## Changed
- `Ui/PetTile.lua` (new): offlineCapped tile in "While you were away"; fightLost tile under the loss toast (stacked in the toast holder; on a short screen drawn wide at the root, left of the hold bar). Free route first (green, real next price from Upgrades.State.next, else Config.Training.cost), pet offer (gold) beside it at 340+ px, under it when narrower; same size or larger for the free route. Pet row opens the card, sends `Shop.OfferSeen { key = pass key, offer }`.
- `Ui/BonusChips.lua` (new): the chip part and its API (`active`, `make`, `word`, `benefit`, big first time then small).
- `Ui/Offline.lua`: Vault Hamster line, tile, free route = COLLECT first then the upgrade (the cash pays for it). Pet card opens STACKED so COLLECT stays.
- `Ui/Pets.lua`: `Pets.open({pet, offer, stack})` scrolls to the card; `Pets.buy` calls `buyFn(key, offer)`; `Pets.offerFor`.
- `Ui/HussBar.lua`: Zen Panda ticks and lighter extra width.
- `Ui/FightOverlay.lua`: F11 stamp narrows to 124 below 720 design px; Heart Hedgehog gold outline on the extra hearts, pop a beat later, "+2" chip; `beatenText` / `syncBeaten` ("BEATEN." / "Next in 51:40" caption over the Huss button, 0.5 s loop, only with GIANT + BOSS_HOURS on).
- `studio/checks/ScreensFight.lua`: waits 0.4 s after the stamp slam; clears `ScreensFightRun` at the end.
- `studio/checks/ScreensM7Pets.lua` (new).

## Checks (Studio, stand-in, edit mode, lock held, synced)
ScreensM7Pets 381/0 (874x402, 640x300, 1024x768, 1280x720). ScreensFight 506/0 twice in a row (F11 stamp clear of the bar at 640x300). RunButtonDesktop 112/0. FightBackFx all PASS. ScreensPets 434/0. TextFit 1121/0. HudViews no FAIL line. Workspace `ScreensFightRun` left nil.

## UNVERIFIED (on screen, orchestrator)
See report list. Gamepad: the loss tile is a toast-area tile (not in a selection group); the offline tile is inside the modal and is reachable. Not run: a real Shop.Buy with `offer` (needs Controllers/Shop line below).

## Lines sent to other owners
Names (gui A): `ui.petTile`, `ui.bonusChips`, `ui.giantBeaten` (exact text in the report). Controllers/Shop: `Shop.buy(key, offer)` must send `offer` in Shop.Buy.
