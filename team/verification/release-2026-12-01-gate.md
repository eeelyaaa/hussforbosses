# Release regression gate, 2026-12-01 (gate-runner, time-capped run)
Working tree = today's bug fixes + playtime rewards (save v7). Studio MCP, `studio` lock held, one DevSync (217 files, 0 updated: already in sync),
`HFB_SaveOff = true`, `HFB_AgentGuard` armed, stand-in store only; the manager's profile never loaded. Play checks through GateAuto (rows via the
GateLog store, keys gr-1..gr-6). End state: Workspace attributes `HussForBosses` only; no TmpChecks / TmpChecksData / TmpChecksTraining / probes /
HFB_GateAuto / FeatureFlags; nothing saved or committed; lock released. Time cap: the wider gate lists were NOT run (see bottom).

| Check | Pass/fail | Notes |
|---|---|---|
| Gate `prepare` edit list: CheckSync, CheckSkin, Refusals/live, BoughtScan | 7/0, 13/0, 6/0, 2/0 | |
| HudViews, PerfectFloat | 287/0, 74/0 | |
| ScreensA, ScreensB | 2965/0, 990/0 | ScreensC row scrolled out of the log (no FAIL seen) |
| World, Plots8, HazardWay, StandIns, WorldHub, BuildBags, SetStreamingModes | 39/0, 20/0, 32/0, 13/0, 25/0, 16/0, 6/0 | BuildHub/BuildPlots/BossFx/Assets rows scrolled out, no FAIL seen |
| Feel, ZoneLighting, UiKit, UiLook, ScreensPets, AudioM4, ScreensEvent | 62/0, 32/0, 505/0, 376/0, 434/0, 62/0, 392/0 | |
| ContractM5, FightBackFx, ScreensFight, AudioM5, TextFit | 56/0, 380/0, 506/0, 47/0, 1121/0 | |
| ScreensRewards, ScreensZoneCard, BagBoss, ScreensW5 | 250/0, 872/0, 46/0, 126/0 | |
| ScreensUp | 3088/5 (alone, twice) | The 5 rows are "HUD slot shows the affordable badge" at 5 viewports: the known order-dependent row (release-ui-fixes.md, release-playtest-ui.md). In the batch it also showed "mult NOW -> NEXT" (x2 vs 1) FAILs, which did not recur alone. |
| UiFun | 113/1 | A6 "no Heartbeat loop in Kit": `Kit.lua:3335` `Heartbeat:Wait()`; Kit.lua is unchanged versus HEAD, so not today's change (the check was 114/0 on an earlier run; something committed after that added the line). |
| ScreensTutorial | 6052/13 (alone) | FAIL, see "Real failure". |
| TutorialFixes (edit) | no FAIL line, F1/F2 rows PASS (not counted) | |
| Features / SaveV7 / PlaytimeRewards / SaveV6 | 14/0, 23/0, 45/0, 49/0 | SaveV6 run first after the sync, alone |
| ScreensPlaytime | 400/0 | |
| RewardsBadge | ran, no FAIL line (prints no total) | |
| Saving a / b / c / d / e | 60/0, 20/0, 24/0, 47/0, 14/0 | Saving/a was 60/1 in the first batch: "hook left armed HFB_WorldLog, HFB_WorldHubLog" left by the edit-mode World checks; alone 60/0 |
| Rewards a / b / c / d / e | 36/0, 16/0, 32/0, 18/0, 12/0 | Rewards/a was 35/1 (analytics daily rows) after Saving in one session; alone 36/0 |
| Hazards/c, CoreLoop/b, Pets/a, Robux/a, Training/b | 9/0, 36/0, 24/0, 53/0, 24/0 | SLOWDOWN = true; rows still assert the real slowed speed (Config.Carry.CARRY 18, Training Run x 0.75), not tautologies |
| CoreLoop/a | 20/0 | 19/1 as the first call of a session ("join: character at SpawnPoint"), alone 20/0 (known first-call flake, M6-G2) |
| Tutorial a-j | a 18/0, b 12/0, c 9/0, d 19/0, e 9/0, f 6/0, g 5/0, h 5/0, i 6/0, j 10/0 | b and j needed expectation updates (below); b, j, h re-run after |
| Analytics b / c / d | 14/0, 15/0, 7/0 | a not re-run (d5 couples with a) |
| CarryVisible server + client | server 0 FAIL, client 0 FAIL, 55 PASS | after the SLOWDOWN update (below); see note |
| Repo scans | check_guard 289/0, check_skin 0, check_features 23 flags 0 on for Live, check_analytics 0, check_labels 0, check_streaming 0, check_assets 558/558 | |
| check_nosteal | 3 hits, exit 1 | `studio/BuildPlots.lua:197` (the known one) PLUS 2 new: `studio/checks/SaveV7.lua:151-152` (a v1 fixture record using the retired field names shieldReadyAt / transferNote). Not the only hit. Check file, not game code; needs an ALLOWED entry in tools/check_nosteal.py or a reworded fixture. |

## Check rows I edited
- `studio/checks/Tutorial.lua` b9: no longer requires T4 to be held (`held`) until a walk; now "T4 passes at once with the goal already met", still requires the step reaches 5 and both funnel marks (TUT-FIX-2). Label changed.
- `studio/checks/Tutorial.lua` j6: Power 30 already meets the T4 goal, so after the lost fight the step goes to T5 (goToBoss) with sub `counterLost` instead of back to T4 (label and wait updated). j7 unchanged and passes.
- `studio/checks/CarryVisible.server.lua`: the row "SLOWDOWN is false" is now "is true"; the two "WalkSpeed during a carry == before" / "Carry.speed == the walk boost" rows now expect walk x `Boosts.get(p,"carryShare")` (REL-CARRY-14). Added `local Boosts = require(SSS.Systems.Boosts)`.
- Note on that check: in the Studio session the test player has carryShare 1 (30 -> 30; the Studio account owns Fast Carry), so these rows pass without proving a slowdown. The slowed speed is really asserted by Hazards/c, CoreLoop/b, Pets/a, Robux/a, Training/b (they pass).

## Real failure (not fixed, game code untouched)
ScreensTutorial 6052/13, alone and in the batch (was 6075/0 before today). Rows: step 6 "the screen edge (the red hit flash) stays undimmed" at 874x402, 640x300, 1280x720, 1920x1080; and at 1280x720 steps 7-10 "a world step does not dim [0.4]" / "the vignette shows [0]" and steps 11-13 "hole on target within 4 px" (hole at x 874..1110 y 395..631 vs target x 310..490 y 170..234).
Reading: TUT-FIX-1 / 1b changed `Ui/Tutorial.lua` (root one design px larger than the screen, ScreenInsets None, `coverScreen` sizing from `gui.AbsoluteSize`, hole origin from `S.root.AbsolutePosition`). (a) Step 6: the dim now reaches the very edge where the red hit flash sits: the check's "edge stays undimmed" expectation is probably stale by intent (the fix is to dim to every edge), but the hit flash being dimmed is a visual question for the main session. (b) The 1280x720 rows look like an edit-mode artefact (no override viewport at that size, so `coverScreen` falls back to an un-rendered StarterGui ScreenGui's AbsoluteSize), but I could not prove that; TutorialFixes (same sizes, notch simulated) passes. Needs: the on-screen tutorial check in play at 1280x720 and 874x402, then update ScreensTutorial's step-6 and 1280x720 rows or fix `coverScreen`.

## Not run (time cap) / UNVERIFIED
- Not re-run, last result stands: Analytics/a (31/0 before; d5 couples with it), ContractM6 (42/0), Gamepad, the rest of the wider GateData play list (Roam, Events, E2E, Huss, FightBack, Curves, SyncTest, MovesM*, Punch2, BurstValues, NoDelay ...) and the stub list, playstop. ScreensC, BuildHub, BuildPlots, BossFx, Assets rows ran inside prepare but their lines scrolled out of the log (no FAIL line seen).
- Scripted only, needs eyes: notch dim and the tutorial look (above); the TUT-FIX-2 timing; CarryVisible on a real second client.
- GateLog store keys gr-1..gr-6 (HFB_Studio_GateLog, Studio env) were left in place; harmless.

REGRESSION: FAIL (ScreensTutorial 6052/13 after TUT-FIX-1/1b: needs a look; UiFun A6 Kit Heartbeat line, not today's change; check_nosteal 2 new hits in studio/checks/SaveV7.lua fixture; ScreensUp 5 known order-dependent rows; wider lists not run)
