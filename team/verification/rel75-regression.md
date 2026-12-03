# Release regression, 2026-12-03 (scripter-cash, opus; lock `scripter-cash`)

The rows left red by the REL75 runs and the gate rows not yet run, before the place is saved for the Friday 2026-12-04 publish. Stand-in
profile only (`HFB_Studio_GateStandIn`; W1Probe and FightLook on a SaveOff temp profile); the guard attributes were set last in their own call
before every play session; the manager's record never loaded. Not saved, not committed. Every change is in `studio/checks/` (game repo).

## Failures: cause and what was done (no game bug found)
| Row | Cause | Rebased to (the true new expectation) | Now |
|---|---|---|---|
| ContractM6 B1/B2 | ZONE7 is Live: zone rolls may give zone 7's ten (Z7.ZONE_MIX visitors) | every outcome in `Ids.rollable(Config.Zones.count())` (46 ids), never the special, every live zone walked | 42/0 |
| ContractM7 A3 | M75-PANDA-JOIN appended `sp_scrap` to `Ids.SPECIALS` | SPECIALS { sp_champ, sp_giant, sp_scrap }, ALL_CREATURES 40, sp_scrap not rollable | 28/0 |
| Upgrades/a roo2, roo4 | ZONE7 Live: zone 6 beaten shows zone 7 as the zone that opens more (roo1's own rule) | capZone 7 while ZONE7 is on, nil while off | 24/0 |
| Events/a D 6.2 | the base rows are the seven-column Z7 rows with ZONE7 on | `Config.Zones.mixRow` / `oddsRow` per live zone; rule unchanged (higher x5, lower kept, own pays, 100) | 19/0 |
| Base/a (hook left armed) | the edit rows World / WorldHub leave `HFB_WorldLog` / `HFB_WorldHubLog` (by design, for reading past the console) and the next play call reads any `HFB_` attribute as a hook | `Gate.lua` runEdits now clears `HFB_World*Log` as it already cleared `HFB_Build*Log` (the gate has read every line through MessageOut) | 40/0 |
| World (found on the way) | the place is saved in its Live look: zone 6's end wall is held out of Workspace, the lane ends at `FlagWorld.ZONE7.EndWall7` | with ZONE7 shown: EndWall7 inner face at `Z7.LANE_END_Z - 2` (1634) and zone 6's wall gone; else the M5 wall at 1434 | 39/0 |
| ScreensZoneCard S1 | run order: TextFit leaves the HUD Power at 10.4M; the strip's "You: 10.4M" wraps it to three rows at 640x300 (872/0 alone, 871/1 after TextFit) | the check pins the HUD Power to zone 4's entry Power (`POWER.z4_t1`). **Finding for the gui-designer:** a first visit with Power ~10M at 640x300 draws a three-row strip | 872/0 after TextFit |
| Rewards/a d7 (new) | DAY7_ROTATION and RED_PANDA Live: after one finished week the card is the rotation's second special, the red panda | card 7 = `day7Active()[weeks % n + 1]` (sp_scrap at weeks 1), kind special | 36/0 |
| Rewards/a analytics row (once) | run after FirstSession in the same session: the analytics rate limit dropped events | none (order effect; passes in its own session) | 36/0 |
| FightCamera a/b/a2/b2 2/8 each (new) | the probe judged HUD overlap by ONE box around every FightOverlay piece; since M7 W1/W2 the overlay has pieces in separate places, so the union crossed the boss (49-57 %) while no piece did | per-element rects (`FightCameraProbe.client.lua`): no HUD piece may cover the boss box; the camera rows (on screen, avatar off head < 0.5 %, off box < 15 %) unchanged | 10/0 x4 |
| W1Probe B (2), D (1) | **not reproduced.** Same probe (one temporary DIAG line, then reverted) on a SaveOff temp profile in the Live-look place with the fight-camera change synced: the player reached range after a 5.8-stud walk (8.3 studs flat, range 9.4), FIGHT up 5.2 s, prompt FIGHT = button FIGHT. Not the probe, not the Live look, not the fight camera (F passed both times). The fight-camera scripter's run was while the Stampede scripter's Systems/Carry movement change was mid-way (since re-run, all passed); the most likely cause, not proven | none | 16/0 (fails=0) |

Named exceptions that remain: **ScreensFight F11** (TIME! stamp at 640x300), **ScreensTutorial step 6** (red-flash edge, 640x300 / 1280x720 /
1920x1080), **UiFun A8** (badge hop; the detail now reads "diff 0.00 moves 0", was "diff 4 px": still edit-mode timing, same named row).

## New runs (counts)
- Edit: ContractM6 42/0, ContractM7 28/0, AudioM75 80/0 (after the main session's line 348 fix), SaveV6 49/0, SaveV7 23/0, PlaytimeRewards 45/0,
  World 39/0, WorldHub 25/0, HudViews 287/0, TextFit 1121/0, ScreensZoneCard 872/0.
- Play: Upgrades/a 24/0, Events/a 19/0, Base/a 40/0; Training a/b/c 23/14/24 /0; Pets a..e 24/28/17/9/13 /0; Rewards a..e 36/16/32/18/12 /0;
  Saving a..e 60/20/24/47/14 /0 (save shape unchanged: v6 and v7 checks and the round trips pass); FirstSession 13/0; E2EM5 24/0;
  GiantA a/b/c/d 21/15/10/12 /0 (run directly: StandIn + GiantA, a fresh session each); FightCamera a/b/a2/b2 10/0 each; W1Probe fails=0.
- FightLook (measurement, for the main session's look): fight running at 15 s; real camera 12.5 studs, ray clear, boss u .44-.65 v .35-.82,
  avatar off the boss, 8 sides at 874x402: 0 cameras behind a wall, worst margin 0.028; the live hooks read back and clear.
- RelCarry: skipped (the Stampede scripter ran every phase, all pass).

## Method
Long batches ran from a temporary server Script (`ServerScriptService.HFB_RegRun`) that ran GateRun (or StandIn + GiantA) and wrote only the
GATE / TOTAL / FAIL rows to the Studio DataStore `HFB_Studio_RegRows`, read back in edit mode. Removed at the end with every key it wrote.

## End state
Play stopped; `HFB_RegRun`, the W1 and FightLook probes and scripts, TmpChecks removed; `HFB_Studio_RegRows` keys removed; Workspace
attributes `HussForBosses` only; `PreSaveFlagWorld` 3/0 SAFE TO SAVE (Live look kept); lock released. `python tools/check_guard.py` 404/0.
