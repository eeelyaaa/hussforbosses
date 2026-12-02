# Release regression gate, 2026-12-01 evening build (gate-runner)
Working tree = afternoon live changes + REL-HUD-2, leaderboards, PACE-2, REL-HUD-3, LVL-1. Studio MCP, `studio` lock held throughout (renewed each ~10 min),
one DevSync (223 files, 0 updated), `HFB_SaveOff = true` before every Play, stand-in store only, the manager's profile never loaded. Play checks through
GateAuto (rows via the GateLog store, keys gr-e1..gr-e7). Nothing saved or committed. Game code untouched; only check files edited (below).
End state: Workspace attributes `HussForBosses` only; no TmpChecks / TmpChecksData / TmpChecksTraining / HFB_GateAuto / probes (HFB_PadProbe removed); lock released.
Time: the run took about 80 minutes, not 45 (the edit list alone is 10 min; every play session 2 to 15 min).

## REAL DEFECTS / needs a decision (class c)
1. **ReleaseSmallFixes S3 "the catcher is the top object at the tile"**: 4, 6, 3 and 10 FAILs on four runs (different tiles each run; mostly with Upgrades or Rewards as the open screen; first run had every other check green). Waiting longer for the tile stagger (2.4 s -> 4 s, tried and reverted) made it worse, so it is not timing. In words: with a screen open, the HUD tile's own `Button.Face` is hit before the tile's catcher, so the "one tap on another tile closes this screen and opens that one" path is not the one taking the tap. Likely cause: the evening Hud/Upgrades changes (the SPEED chip slot, `Ui/Hud.lua` +125 lines, `Ui/Upgrades.lua` `syncSpeedChip` / `Hud.setSlotFace` / `slotVisible`). Not proven; needs a look at layering in `Ui/Hud.lua`. Whether a tap still works through the tile's own handler needs eyes on a phone.
2. **TutorialPhone 640x300: "pointer right / pointer above is on the correct edge"** (2 FAIL + summary, identical on two runs; passed 186/0 when it shipped). The pointer rect is y 325..381, i.e. the "behind" (bottom) slot, for the right and above cases. The check's HUD now has the SPEED chip visible, so the pointer probably avoids it and falls back to the bottom. In real play the chip is hidden while the tutorial holds the HUD, so the player impact may be nil, but I could not prove it: the check should hide the chip (or the pointer logic should ignore it). `Ui/Tutorial.lua`, `Ui/Upgrades.lua` chip.
3. **UiFun A8 "the two badges hop together on the shared beat" [diff 4.00]**: fails on every run today (moves 6 to 8), 3 runs. The UPGRADES and REBIRTH tile badges are 4 px apart in phase. Probably the new chip's "!" (Alerts `runSpeedAffordable`) or the badge beat changed with REL-HUD-3; not proven. Also UiFun A4 "refresh() on an open modal starts no tween [4]" appeared once (second run), not the first: flaky or new, unknown.
4. **Assets "every non-zero id belongs to the group 432262304"**: `Icons.autoCollect 77865582015880` is owned by User 28683760, not the group (the Auto Collect pass icon uploaded by the main session through the Dashboard). Group-owned game, user-owned image: it loads in Studio (the "loads" row passes). Needs the main session / manager to confirm it renders for other players on Live (Auto Collect is ON for Live), or re-upload it as group-owned. `team/assets.md` line 52 records the id.

## Table
| Check | Pass/fail | Class | Notes |
|---|---|---|---|
| Edit list (Gate): CheckSync, CheckSkin, Refusals/live, BoughtScan, HudViews, PerfectFloat, ScreensA, ScreensB, ScreensC | 7/0, 13/0, 6/0, 2/0, 287/0, 74/0, 3025/0, 990/0, 6946/0 | pass | |
| BuildHub, BuildPlots, SetStreamingModes, BuildBags, World, Plots8, HazardWay, StandIns | 25/0, 30/0, 6/0, 16/0, 39/0, 20/0, 32/0, 13/0 | pass | WorldHub 25/0: 0 market stalls expected and found |
| Feel, BossFx, ZoneLighting, UiKit, UiLook, ScreensPets, AudioM4, ScreensEvent | 62/0, 105/0, 32/0, 505/0, 376/0, 434/0, 62/0, 472/0 | pass | |
| ContractM5, FightBackFx, ScreensFight, AudioM5, TextFit, ScreensRewards, BagBoss, ScreensW5, WorldHub | 56/0, 380/0, 506/0, 47/0, 1121/0, 250/0, 46/0, 126/0, 25/0 | pass | |
| ScreensZoneCard | 871/1 in batch, 872/0 alone | b | S1 "strip at most two rows tall" 640x300 once in the batch, not alone |
| ScreensUp | 3167/10 in batch, 3172/5 alone | b (known) | the 10 = 5 "affordable badge" + 5 "mult NOW -> NEXT [x2 / x2.1]" (batch-only, as this morning); alone only the 5 known order-dependent badge rows |
| UiFun | 111/3 (three runs) | A6 b (known: Kit.lua Heartbeat); A8 c (item 3); "new pip is filled" a (fixed); A4 once | pip row: Run Speed has 13 levels (LVL-1), a track above 10 levels draws a bar not pips |
| ScreensTutorial | 3 FAIL at step 6 (desktop 1280x720, 1920x1080, small phone 640x300 "screen edge stays undimmed"), twice alone after a fresh sync, identical | a/known (not edited) | The 13 to 14 fails at one viewport (steps 7-13 at 1280x720: dim / vignette / hole) did NOT reproduce alone after a fresh sync, twice: it is a check-order / edit-mode artefact (b), not an overlay bug. The 3 step-6 rows are the TUT-FIX-1 intended change (dim to every edge), named "known" in `release-tutorial-phone.md`; I did NOT change the row because whether the red hit flash may be dimmed is a visual call. Row text: `studio/checks/ScreensTutorial.lua:171`. The check prints no pass total in this build (rows read 0/3). |
| TutorialPhone | 0 pass lines / 3 FAIL | c | item 2 |
| ReleaseSmallFixes | 999/16 -> 1029/6 -> 1032/3 -> (2.4s->4s) 10 | S1 a (fixed), S3 c | item 1. S1 "bottom line on the card" (16 FAIL): PACE-2 made 1M the first rebirth threshold, the check's "not ready" Power 1M was now ready. Cause = PACE-2 (not the new chip). |
| Assets | 1/1 | c | item 4 |
| SaveV6 (run first after the sync), SaveV7, PlaytimeRewards, Features | 49/0, 23/0, 45/0, 14/0 | pass | check_features: 25 flags, only AUTO_COLLECT and PLAYTIME_REWARDS on for Live ("gate passed"); LEADERBOARDS off for Live |
| TutorialFixes, RewardsBadge, ScreensPlaytime, AutoCollectFeedback, PowerCounter | 29/0, 13/0, 400/0, 22/0, 11/0 | pass | |
| Leaderboards, LeaderboardsUi | 63 lines 0 FAIL (11/0 total), 11/0 | pass | LeaderboardsUi ran after BuildLeaderboards state of the place as found |
| SpeedChip | 215/0 | pass | |
| ScreensM6, Gamepad (edit), ContractM6 | 389/0, no FAIL, 42/0 | pass | Gamepad ran its edit check, no FAIL lines; a real controller emulation was not run |
| CoreLoop/a, /b | 19/2 first, 20/0 re-run; 36/0 | b | first-run 2 FAIL = "hook left armed HFB_WorldLog / HFB_WorldHubLog / HFB_LeaderboardsUiLog": attributes my edit-mode checks left (the Gate's `edit` clears only HFB_Build*Log). Cleared before every later Play |
| WalkSpeed/a | 10/1 first, 11/0 re-run | b | first run polluted by the same leftover attributes? Re-run clean 11/0 (36 on spawn, 45 with Fast Carry) |
| Levels/a | 20/1 first, 21/0 re-run | b | first: "honest carry at 75 ... walked 12.9" once; re-run alone 21/0 |
| AutoCollect/a, /b | 19/0, 10/0 | pass | |
| Bag/a, /b, Hazards/a, /b, /c | 22/0, 11/0, 28/0, 26/0, 9/0 | pass | |
| Rebirth/a | 18/1 -> 19/0 | a (row edited) | "kept exactly ... flags": the rebirth writes flags.FirstRebirth |
| Rebirth/b, /c | 7/0, 8/0 | pass | |
| Training/a | 22/1 after Levels/a, 23/0 alone | b | Levels/a leaves `Config.Training.BUY_RATE` = 1000 (the spam row then reads RATE0 1000). Order artefact between two checks; Levels should restore it |
| Training/b, /c | 24/0, 14/0 | pass | |
| BossLock/a, /t | 18/2 -> 22/0, 11/0 | b | first: leftover HFB_ attributes made the server print TestHooks warnings (L11 "no [HFB] warnings"); clean 22/0 |
| Curves/m5, Curves/a-good10 | 27/0, 5/0 | pass | FirstBossPlaced band: no FAIL at walk 36, nothing to re-baseline in these two calls (the paper model does not read walk speed). The band is judged inside Curves "a" modes I did not run (see below) |
| Analytics/a, b, c, d | 31/0, 14/0, 15/0, 7/0 | pass | d ran in its own session, not with a |
| Roam/a, b, c | 30/0, 12/0, 34/0 | pass | |
| Events/a, b, c, d, e | 19/0, 24/0, 17/0, 9/0, 12/0 | pass | |
| Robux/a, b, c, Spin/a, Pets/a, b, c | 53/0, 10/0, 18/0, 21/0, 24/0, 28/0, 17/0 | pass | Pets/b, c first read 3/1, 4/3 only because the session was dead after Offline/b |
| Offline/a, Offline/b | 20/0; Offline/b 1/6 after /a, 9/0 alone | b (new order artefact) | after Offline/a, Offline/b throws "index nil with 'cash'" (profile nil after the rejoin) and the whole play session stays dead: every call after it timed out ("check ran to the end", profile nil). Run Offline/b in its own session. Worth a note to the data-engineer: Offline/a leaves something that breaks the next join |
| Zones/a, c, Base/a, b, Upgrades/a, Refusals/a, b, Punch2/a, b, c, Rewards/a-e, Tutorial/a, E2E/all | all 0 FAIL after the dead-session re-run, except Rewards/a 35/1 | b | Rewards/a 35/1 "analytics daily rows" is the known order artefact (after other calls in one session). Punch2 reports 2/0 per phase. Tutorial/a 18/0 |
| E2E/all | 18/2 -> 20/0 | a (row edited) | E3 and E10 "WalkSpeed 25.5": Run Speed level 2 is now 36 + 2.25 = 38.25 (LVL-1) |
| Tutorial/b, c, d | 12/0, 9/0, 19/0 | pass | b ran without a first (known: b after a fails) |
| Saving/a, b, c, d, e | 60/0, 20/0, 24/0, 47/0, 14/0 | pass | |
| Repo scans | check_guard 299/0, check_skin 0, check_features 0 problems, check_analytics 0, check_labels 0, check_streaming 0, check_assets 559/559, check_nosteal 0 hits | pass | check_nosteal now 0 (this morning 3) |

## Check rows I edited (check files only)
- `studio/checks/ReleaseSmallFixes.lua` lines 106-107: the "not ready" Rebirth Power 1M -> 400K (PACE-2: 1M is the first threshold). Header line 6 updated. (The 2.4 s stagger wait was changed and reverted: no net change.)
- `studio/checks/Rebirth.lua` (kept loop, ~line 166): `flags` is compared without the once-flag `FirstRebirth`.
- `studio/checks/E2E.lua` rows E3 and E10 and `studio/checks/E2EM5.lua` row M3 (line 131): WalkSpeed 25.5 -> `Config.Carry.WALK + Config.Training.TRACKS.walk.ADD[2]` (38.25). E2EM5 was edited but NOT run (see below); `stepTo(..., 25.5, 4)` at E2EM5:139 is a speed argument I left alone.
- `studio/checks/UiFun.lua` ("new pip is filled"): accepts the bar a track above 10 levels draws.
- No re-baselining of Curves was needed or done.

## Not run, and why
- The rest of the GateData play list, which is long and mostly `fresh` (each needs its own Play session): BurstValues a/b, NoDelay, FirstSession, SkinCheck3 and the stub list (CoreLoop stub), MovesM2Real/M3, FrogMoves, FightCamera, Huss a-e2, Training done, FightBack a-e + FightBackClient, FightClock, Fairness four / w1 (8 and 14 minutes each), E2EM5, E2EG3, E2EG5, RelCarry a-s6, Tutorial e-j, SyncTest 60/30/15, Rewards f, Pets d/e, Zones e, Events s/s2/r, Spin, Saving done, MigrateV3, FightBackFx (play), Curves other modes. The first session also ran them only via the ids I listed; none of the untouched ones were exercised by LVL-1/PACE-2 except the ones above. RelCarry, Huss, FightBack, E2EG3/G5, E2EM5 and Tutorial e-j are the ones most likely to read walk speed (36) or Run Speed levels: run them before trusting the build, or say which to trust from the morning gate.
- Edit: CarryVisible (server + client), AutoCollect repo scan (check 9), ZoneWalk (play, needs a walk), Hazards/WalkSpeed in stub, ScreensC beyond the gate row, PlayStop (playstop1/2), the 6 gate "summary" tables.
- On screen (UNVERIFIED, needs eyes): the SPEED chip beside UPGRADES on phones, tile tapping with a screen open (item 1), the tutorial pointer on 640x300 (item 2), the weekly boards in the hub.
- GateLog store keys gr-e1..gr-e7 left in HFB_Studio_GateLog (Studio env, harmless).

## Notes for the team (not game code)
- The Gate's `edit` mode does not clear `HFB_WorldLog`, `HFB_WorldHubLog`, `HFB_LeaderboardsUiLog` or the plain `ScreensFightRun` attribute; they poison the first play call (CoreLoop/a, BossLock/a). Clear them between the edit and play halves (Gate cleanup does).
- `Levels.lua` leaves `Config.Training.BUY_RATE = 1000`: restore it (Training/a fails after it).
- `Gate.lua` MODULES / `GateData.lua` do not include Levels, AutoCollect (play) or any of the new edit checks. I installed Levels and AutoCollect by hand into the temporary TmpChecks (not in the repo). They should be added to the lists.
- The `run_code` and GateAuto output caps hide rows: `GateRun` cuts a failure to 110 characters; I patched the installed copy only.

REGRESSION: FAIL (real, unresolved: ReleaseSmallFixes S3 tile catchers; TutorialPhone 640x300 pointer; UiFun A8 badge hop; Assets Icons.autoCollect not group-owned; known: ScreensTutorial 3 step-6 rows, ScreensUp 5 badge rows, UiFun A6; wide play lists not run: RelCarry, Huss, FightBack, Fairness, E2EM5/G3/G5, Tutorial e-j, MovesM*, SyncTest, BurstValues, NoDelay, FirstSession, SkinCheck3/stub, FightCamera, CarryVisible)
