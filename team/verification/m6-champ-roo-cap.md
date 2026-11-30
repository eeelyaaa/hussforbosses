# Verification: Champ Roo's level cap (TEAM CALL M6-ORC-ROO, M6-ROO-1..7)
Date: 2026-11-30   Agent: scripter-m6roo (opus)   Resources used: studio (lock held, released); computer: none (subagent)

The day-7 special's level is capped by the highest zone ever beaten (saved `zonesBeaten`): 3 / 6 / 10 / 13 / 16 / 20 for zones 1..6,
none = 3. Code in the game repo, not committed. Place not saved.

## How it was run
- Play checks on the stand-in profile only: `HFB_SaveOff = true` in edit mode, AgentGuard armed by DevSync, `StandIn: OK
  HFB_Studio_GateStandIn` printed on every play call. The manager's profile was never loaded.
- `HFB_StartAtReviewLine` removed during the play checks (M6-ROO-7) and set back to `true` at the end.
- BEFORE: the four logic files at HEAD (`Config/Upgrades`, `Systems/Upgrades`, `Systems/Base`, `Ui/BossPanel`), synced, new check rows run.
  AFTER: the new files restored, synced, same rows.
- Edit mode: `require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensA.lua")`; Gate `install`; play:
  `require(game.ServerStorage.TmpChecks.GateRun)({ ids = { ... } })` through `run_script_in_play_mode`.

## New rows

| Row | Where | What | Before | After |
|---|---|---|---|---|
| roo1 | `checks/Upgrades` | `specialLevelCap`: the table, none = 3, the zone that opens more (nil at 20), bad entries ignored | FAIL (no function) | PASS |
| roo2 | `checks/Upgrades` | every edge (none, zones 1..6): cap-1 -> cap accepted; at the cap `specialCap` (20: `cap`), level and cash unchanged; Base.State levelCap / capped / capZone | FAIL (every edge upgraded past its cap, no state fields) | PASS |
| roo3 | `checks/Upgrades` | over the cap (L15, cap 6): keeps L15 and its L15 income, refused, nothing spent, State capped / capZone 3 | FAIL (upgraded to 16) | PASS |
| roo4 | `checks/Upgrades` | zone 5 beaten (cap 16): one upgrade to 16, then `specialCap` | FAIL (went to 18) | PASS |
| roo5 | `checks/Upgrades` | a plain boss carries no cap fields | PASS | PASS |
| roo6 | `checks/Upgrades` | rebirth: `zonesBeaten` in KEPT, not RESET; `Rebirth.op` leaves {1,2,3}; the special keeps L12 over its cap 10 | FAIL (no cap function) | PASS |
| ROO x 7 per viewport | `checks/ScreensA` (5 viewports) | at the cap: UPGRADE disabled (kit look), no price, line "Beat Pirate Plates to unlock more levels", clear of UPGRADE / PICK UP / SELL; under: "UPGRADE $5,000" enabled + "Level 4 / 6"; Boss.Result to the cap turns it capped; Base.State cap 10 brings the price back + "Level 6 / 10"; L20 = MAX LEVEL, no line; cap 16 names "Space Baseplate"; the layout audit (fits, inside the panel, text >= 13 px, 44 px targets) on every state | 35 FAIL (no line, price shown) | PASS |

Totals: Upgrades/a **18/6 -> 24/0** (the 7th before-fail was the false review-line attribute, M6-ROO-7); ScreensA **3002/35 -> 3082/0**.

## Regression (after, same session rules)
Upgrades/a 24/0, Base/a 39/0, Base/b 15/0, Rebirth/a 19/0, Rebirth/b 7/0, Rebirth/c 8/0, Offline/a 20/0, Offline/b 9/0, Rewards/a 36/0,
b 16/0, c 32/0, d 18/0 (the offline rejoin rows), e 12/0, f 28/0 (H1 rows h1a-h1c still pass). Edit: ScreensA 3082/0, ScreensUp 2301/0,
TextFit 605/0, ContractM6 42/0, SaveFix 32/0 (run with `HFB_SaveOff` cleared), CheckSkin 13/0, CheckSync 0 failed; sync 209 files.
Repo scans (`python tools/gate_scans.py`): 7 of 7 clean (guard 241/0, skin 0 hits).

End state: Gate `cleanup` run; Workspace attributes `HFB_StartAtReviewLine = true` and `HussForBosses` only; TmpChecks, TmpChecksData,
TmpChecksTraining gone; StarterGui empty; the review line's own scripts (`HFB_ReviewLine`, `HFB_ReviewLineDriver`) left as found.
Studio stopped. Place not saved.

## Not run
Income (no separate check id; income rows are in Base/b, Offline, Rewards d/f), M6BugsServer, ScreensM6, the rest of the play list, the
stub-skin list. No real-play client probe of the panel (the ScreensA rows drive the panel module with contract payloads in edit mode).

## On-screen checks for the orchestrator (UNVERIFIED until looked at)
In play on the stand-in (`HFB_SaveOff = true`), set `HFB_GrantBoss` = `sp_champ,to=1,level=3`, stand at spot 1, open its panel:
1. Phone 874 x 402 and small phone 640 x 300: with no zone beaten, UPGRADE is grey with no price and the line under it reads
   "Beat Sand Blocks to unlock more levels"; PICK UP and SELL sit below it, nothing overlaps or clips.
2. Press UPGRADE anyway (or force a Boss.Upgrade): the toast reads "Beat a new zone to unlock more levels."
3. `HFB_SetZonesBeaten` = `1,2,3` (cap 10): the panel comes back to "UPGRADE $..." with "Level 3 / 10" under it, without reopening.
4. `HFB_GrantBoss` = `sp_champ,to=2,level=20` with all zones beaten: MAX LEVEL, no line, like any boss.
5. Desktop 1280 x 720: the line reads at the same size as the zone line above (TY.small) and sits left-aligned under the button.
Clear every `HFB_` attribute after, except `HFB_StartAtReviewLine` = true.
