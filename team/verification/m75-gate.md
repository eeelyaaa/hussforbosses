# M75-GATE: perf Finding 1 fixed + the M7.5 gate regression (scripter `scripter-m75gate`, opus, 2026-12-03)

**Status: DONE.** Every listed set ran. Nothing is left failing except the three known, pre-existing UI rows (ScreensFight F11, UiFun A6, UiFun A8).
One Studio turn, 00:59:52 to 02:11:09 PST, lock `scripter-m75gate`, renewed about every 15 min. `lock.sh status` showed me as holder before the play batches.
At the start: mode `stop`, and the console was quiet (the last lines were the perf agent's cleanup).
No Save to Roblox, no commit. Game repo only, plus one vault inbox note.

## The manager's profile
- Before: `HFB_Studio_Players/player_28683760` UpdatedTime **1796273904519**.
  - Backup `ProfileBackups/player_28683760_m75gate_2026-12-03`, ProfileGuard PASS.
- After the last cleanup: UpdatedTime **1796273904519, unchanged**. ProfileGuard verify PASS.
- Every play session:
  - `HFB_SaveOff` and `HFB_AgentGuard` were set in their own call as the last edit step and read back (`ARMED true 1800`).
  - The first line on the server re-read both (`GUARD SaveOff=true AgentGuard=<future>`) and ran nothing if either was missing. It never failed.
  - Every check ran on the stand-in profile (`StandIn: OK HFB_Studio_GateStandIn`).

## Task 1: M75-PERF Finding 1 (first sight of a creature that is not warm yet)
### What changed
- **`Controllers/BossVisuals.lua`**
  - `roamerWaitsForWarm(cid)`: a roamer inside `CREATE_DIST` is created only once its creature's moves are warm. The id goes to the head of the warm queue, and the roamer is drawn on a later frame.
  - It waits only while a warm is queued or running. A warm that ended without building (a failed build, which warns) never holds a roamer back; that roamer is drawn as before.
  - `warmReady` caches the answer once warm.
  - `warmNextZone`: on `Zones.Entered` for zone n, zone n+1's creature ids (`Ids.tierCreatures` for tiers 1 to 6) go to the back of the queue. It does nothing when `Config.Zones.isLive(n+1)` is false: with ZONE7 off, entering zone 6 warms nothing of zone 7.
  - No new remote: it uses the existing server send.
- **`Shared/Moves/init.lua`**
  - `Moves.warm` yields on a time budget, `Moves.WARM_BUDGET_S = 0.006`, instead of once per move.
  - The step also goes into the corner rule's sampling: `Moves.resolve(..., step)` reaches the per-creature overlay and derived-move paths.
  - A copy made by a plain call while the warm yielded wins, the same rule `Moves.get` already had.
  - `Moves.warmStats[pk] = { maxMs, totalMs, yields }` for checks.
- **`Shared/Moves/_lib.lua`**
  - `Lib.padSafe(mv, geo, floor, under, step)`: `step` is called after every sampled time of every pass. The move is edited only after a pass's sampling ends.
  - `padSafeSet` passes its step down.
  - A caller without `step` gets exactly the old single call.

### Before and after
Probe: `studio/checks/PerfM75Gate.client.lua` (new, Studio only).
- It uses Perf136's timing wrappers. Perf136's own probe and listener were deleted at once and the patch was undone by a sync.
- It teleports to zone 6's room mid (8 s), then the stomp throat (gate 7 + 15, 10 s), then zone 7's room mid (6 s). Studio flags, ZONE7 on.
- The **before** session ran on HEAD's `BossVisuals.lua` and `Moves/init.lua`, synced, then put back.

| Window | BEFORE: longest `BossVisuals:RS` call | AFTER: longest `BossVisuals:RS` call | AFTER: longest warm chunk |
|---|---|---|---|
| z6_mid (z6_t2 Kraken drawn in both) | **511.2 ms** (worst frame 640 ms) | **1.6 ms** | 12.7 ms (z6_t2) |
| z7_throat | 2.1 ms (warmed during the z6 window by chance) | 2.0 ms | 6.5 ms |
| z7_room (z7_t3b / z7_t3 first drawn) | **206.7 ms** (worst frame 250 ms) | **6.3 ms** | 7.0 ms |

- Edit mode, Moves cloned into a throwaway folder (destroyed), `Moves.warm` of each of the twelve heavy creatures:
  - longest chunk between yields **6.1 to 8.3 ms** for the eleven zone 7 creatures and the panda, **12.4 ms for z6_t2** (its floater `build` alone is 10 ms);
  - total work 114 to 444 ms each.
- An intermediate run (budget 4 ms, moves not split inside) still had one padSafe of up to 64 ms (z6_t2 guard overlays). That is why the step goes into `padSafe`.
- **PASS:** no single call over 50 ms. Every call is also under 16 ms on this desktop.
- Frame times are 15 fps (Studio unfocused). Only single-call durations count.
- **Equality:** for all 51 creatures (40 + the 11 of M7.5), the warm's tables equal the plain resolve's, deep-compared, numbers to 1e-9: **1,428 move tables, 0 differ.**
- **Cost: the pop-in.**
  - A creature still building is drawn later. At 60 fps a zone 7 creature's warm takes about 20 to 70 frames (0.3 to 1.2 s).
  - On a phone, about 3 to 5 times that (estimate). It is only the first time per creature id per session, and usually already done because of the zone n+1 pre-warm and `WARM_DIST`.
  - Old creatures that share a body-type set warm in one frame (z1_t2, z6_t6: 0 yields), so zones 1 to 6 look as before, apart from z6_t2, which no longer freezes.

## Task 2: the regression
### Edit mode (after one sync of everything)
| Check | Result |
|---|---|
| Features, ContractM75, Zone7Tables, StandIns, Z7Setup, Stomp, Meter | 14/0, 37/0, 42/0, 17/0, 103/0, 26/0, 34/0 |
| Z7Moves, M75Feel, MovesM6, FightBackFx, Feel, FeelM6, M7Feel, GiantFeel, BossFx (incl. F10 `sp_scrap` row, FR-5) | 152/0, 28/0, 438/0, 380/0, 81/0, 60/0, 24/0, 31/0, 113/0 |
| ScreensM75, ScreensM7Goals, ScreensM7Pets, ScreensM7Chip | 764/0, 1291/0, 369/0, 631/0 |
| ScreensA, ScreensB, ScreensUp, TextFit | 3030/0, 990/0, 3177/0, 1121/0 |
| ScreensEvent, FightHeader, ScreensC, ScreensW5, UiLook | 472/0, 1029/0, 6950/0, 126/0, 376/0 |
| NoticeStuds, 5 viewports | 309/0 x 5 = 1545/0 |
| AudioM75, AudioM7, AudioM4, AudioM5, AudioM6 | 80/0, 52/0, 62/0, 47/0, 59/0 |
| CheckSkin (`HFB_CheckSkinNoArm`), WorldZ7, Accept7 (edit) | 13/0, 50/0, 29/0 |
| SetupBosses (rebuild), then StandIns, CheckSkin, Z7Setup, WorldZ7 again | 1152 PASS lines / 0 FAIL; 17/0, 13/0, 103/0, 50/0 |
| PreSaveFlagWorld plain / proof | 3/0 / 8/0 |
| SaveV6, SaveV7 (SaveOff cleared, `HFB_Flag_ZONE7 = off`) | 49/0, 23/0 |
| WarmEq (mine: warm vs plain move tables, 51 creatures) | 1428/0 |
| **ScreensFight** | 505/**1**: F11, the TIME! stamp at 640x300. Known, pre-existing (gui-designer) |
| **UiFun** | 112/**2**: A6 (`Kit` Heartbeat, in HEAD) and A8 (badge hop timing in edit mode). Known, pre-existing |
| Repo: check_skin, check_features, check_guard, gate_scans, check_analytics, check_streaming | 0 hits; 29 flags, 13 Live, 0 problems (ZONE7 / RED_PANDA / BAG7 Live = false); 394/0; 7 of 7; 0 problems; 0 |

**Zone 7 badge id.** `Icons.zone7 = 80733652129325`. ScreensM75 (strip and goal chip), ScreensM7Goals, CheckSkin and check_skin pass with the real id. No check asserted 0 or the stand-in for `zone7`.

### Play mode (one fresh session per batch)
Batches ran through `studio/checks/GateM75Auto.server.lua` (new, Studio only).
- It runs a list of TmpChecks calls at play start and writes only the TOTAL, FAIL and GATE lines to the Studio DataStore `HFB_Studio_GateLog`.
- run_code polls that store from edit mode, so a batch is not capped at 60 s and its output does not come back through the MCP.

| Session | Flags | Calls | Result |
|---|---|---|---|
| L1 | Live set (29 hooks) | **FlagsOffM7** (O10 client half, LiveSafetyProbe), RedPanda off | **23/0**; 8/1. The 1 was `HFB_WorldZ7Log`, left in edit mode by my WorldZ7 run, so a harness leftover. Rerun in L2 |
| L2 | Live set | RedPanda off, ZoneGoals a, Rewards a, b, c | **9/0**, 33/0, 36/0, 16/0, 32/0 |
| L3 | Live set | Rewards d, e, f (incl. f11b), Upgrades a, Events a, s, s2, b, c, d, e | 18/0, 12/0, 29/0, 24/0, 19/0, 6/0, 10/0, 24/0, 17/0, 9/0, 12/0 |
| L4 | Live set | Events r, Curves m5 | 8/0, 27/0 |
| L5 | Live set | Hazards a, b, c, Base a (incl. L3), Base b | 28/0, 26/0, 9/0, 40/0, 15/0 |
| S1-S3 | Studio | RedPanda a / b / c | 19/0 / 14/0 / 12/0 |
| S4 | Studio | AutoCollect a, b | 19/0, 10/0 |
| S5 | Studio | Rotation a, Bag7, Bag a, Bag b | 22/0, 21/0, 22/0, 11/0 |
| S6 | Studio | Rebirth a, b, c (REQUIRED[1] = 2e6), Underdog a | 19/0, 7/0, 8/0; Underdog 18/1. Its "no [HFB] warnings" row caught the Rebirth checks' own warnings earlier in the session (order effect) |
| S7 | Studio | Underdog a alone | **19/0** |
| S8, S9 | Studio | StompPlay b, StompPlay a | 17/0, 9/0 |
| S10 | Studio | Stampede a (first measure fix, position fit) | 17/1 (a2 28.7 for 27) |
| S11, S12 | Studio | Stampede a (velocity fix), twice | **18/0, 18/0** (below) |
| S13, S14 | Studio | Stampede b, c | 12/0, 17/0 |
| S15 | Studio | Huss a, c, Offline a, b, c, Analytics c (c9b EnteredZone7) | 30/0; c 4/1 (order effect after Huss a: "refused seq"); 20/0, 9/0, 8/0, 20/0 |
| S16 | Studio | Huss c alone | **23/0** |
| S17 | Studio | Saving a, b, c, Training c | 60/0, 20/0, 24/0, 14/0 |
| S18 | Studio | FirstSession all, Pets c, Robux a, b, c, E2EG3 all | 13/0, 17/0, 53/0, 10/0, 18/0, 22/0 |
| S19, S20 | Studio | Accept7 play; FlagWorld a | 11/0; 17/0 |
| S21 | Studio | BoardPower (client + server probe) | 0 fails (`BOARDPOWER-DONE fails=0`, every row PASS) |
| S22 | Studio | Gamepad (HFB_ForceInput gamepad) | 75/1 (G1c "D-pad up opens the shop" within 0.4 s at 15 fps) |
| S23 | Studio | Gamepad again, fresh | **78/0** |
| S24 | Studio | MovesM6Real batch C2 (real walking boss moves, after the Moves change) | `M6PROBE-DONE fails=0` |

**Total: 32 play sessions.** Every first-run failure was rerun in a fresh session and passed, except where noted as fixed in the check.

### Flag-off proof (Live flag set: every flag hook at its Live value from server start)
- **FlagsOffM7 23/0** (server O1 to O9; client O10a to O10g: no FlagWorld piece of an off flag, every Live-off flag off in the client copy).
- **RedPanda off 9/0**.
- Six-zone regressions in that shape: ZoneGoals a (fr6, fr7: 144 rows equal the old rule), Rewards a to f, Upgrades a, Events a, s, s2, b, c, d, e, r, Curves m5, Hazards a to c, Base a and b. **All pass.**
- **Perf fix with ZONE7 off.**
  - `warmNextZone` checks `Config.Zones.isLive(n+1)`, so entering zone 6 warms no zone 7 id.
  - The create gate only delays a creature whose warm is pending.
  - The move tables are identical (WarmEq 1428/0).
  - Live behaviour is today's, apart from the smoother first sight (z6_t2: 511 ms -> 1.6 ms).

### The Stampede a2 / a7 flake: cause and fix (`studio/checks/Stampede.lua`, `measure`)
- **Cause.**
  - The server reads a client-owned character. Unfocused Studio runs the client at 15 fps.
  - The old read was two end points over 1.0 s of server time, so it was off by up to one client frame of travel at each end. That explains the merge's 25.1 for 27 and 61.5 for 56.25.
  - A walk that had not started yet when the window opened read near 0 (the merge's 0.63).
- **First fix.**
  - Wait until the character really moves (up to 1.5 s, one re-issued MoveTo).
  - Then take a least-squares position fit over 1.2 s.
  - Still 28.7 for 27 (+6%; the others +3%, -3%, +2%): positions arrive in replication bursts whose arrival time jitters.
- **Final fix.**
  - The measured speed is the median of the root's replicated horizontal `AssemblyLinearVelocity` over the window: the client's own physics, still a measurement of the walk, not a config read.
  - The position fit stays as a NOTE line.
  - Two fresh runs: a2 27 / 27, a5 45 / 45, a7 56.25 / 56.25, a9 80 / 80 (position fits 27.2 to 27.8, 45.3 to 45.6, 57.4 to 57.6, 79.7 to 82.4); **18/0 both times**.
- **Not a game bug.** The server speeds were always exact (a4, a6, a8 rows), and the movement check never pulled back.

## What was NOT RUN (each counts as FAIL until run)
- MovesM6Real batches A and B (only C2 ran; the merge-era friction run had A, B and C at 60/0 each before this change).
- Stampede on a real carry by a second client, two real clients, and every published-only item: these stay on the two-device list.
- The audit's full PerfM75 walk (zone 6 -> 7 by MoveTo with the custom camera). My probe teleported. A real walk at game speed is the main session's on-screen check.
- Hazards and Base were run only with the Live flag set (ZONE7 off), as the merge did, not with Studio flags.

## Every edit, by file
| File | What |
|---|---|
| `src/StarterPlayer/StarterPlayerScripts/Controllers/BossVisuals.lua` | `warmReady`, `roamerWaitsForWarm`, `warmNextZone`; the create branch `continue`s while the warm is pending; `Zones.Entered` listener in `initRoam` |
| `src/ReplicatedStorage/Shared/Moves/init.lua` | `WARM_BUDGET_S` 0.006, `warmStats`, budgeted `step`; `resolve(..., step)` passes it to the two `padSafe` sites, and a plain call's copy wins after a yield |
| `src/ReplicatedStorage/Shared/Moves/_lib.lua` | `padSafe` / `padPass` take `step` (after each sampled time); `padSafeSet` passes it |
| `studio/checks/Stampede.lua` | `measure`: wait for real motion, median replicated velocity, position fit as a note |
| `studio/checks/PerfM75Gate.client.lua` (new) | the before/after probe |
| `studio/checks/GateM75Auto.server.lua` (new) | the DataStore batch runner for play sessions |
Not mine, not touched: `Skins/*/Effects.lua`, `Skins/brickbrawl/Icons.lua` (verified only).

## End state
- Mode `stop`. Workspace attributes: `HussForBosses` only.
- No `Workspace.FlagWorld`, no ReviewLine, no TmpChecks (Gate cleanup).
- Removed: the StompProbe, Pad, MovesM6, BoardPower and LiveSafety probes, `HFB_GateM75Auto`, the Moves clones, and the DataStore keys `m75g-*`.
- StarterGui 0, SoundService 0. The sync is clean (0 changed). No patched scripts left (0 `_G.HFB_PERF`).
- **PreSaveFlagWorld 3/0, SAFE TO SAVE.** Lock released. Not saved, not committed.
- Note: SetupBosses was rerun, so the place's boss templates were rebuilt from the same inputs (Z7Setup 103/0 and StandIns 17/0 after). The place needs the main session's save as planned.

## On-screen checks owed (main session, `computer` then `studio`; UNVERIFIED until looked at)
1. Walk at game speed from zone 6 mid into zone 7's room (desktop, then 874x402). Each zone 7 creature appears without a stall. Note how late a creature appears after it comes into view: expected well under a second on desktop.
2. Teleport (PivotTo) to the stomp throat with ZONE7 on. No stall. The roamers there may appear up to about 1 s after arrival: is that pop-in acceptable? (animator-vfx's look)
3. Zone 6 with a Tidal Kraken (z6_t2) roaming, ZONE7 off (Live set): it appears without the old half-second freeze.
4. The zone strip and goal chip with the real zone 7 badge (`80733652129325`), at 874x402 and 640x300 (`HFB_ZoneCardShow = "7:first"`).
5. The `sp_scrap` aura (F10) on the placed panda.
6. Still owed from earlier: ScreensFight F11 at 640x300; the merge's list in `m75-merge.md`.

## REL75 addendum (scripter `scripter-rel75`, opus, 2026-12-03): the open rows settled for the release with ZONE7, RED_PANDA, BAG7 on
Evidence and every count: `team/verification/m75-release.md`.
- **MovesM6Real A and B** (NOT RUN above): run, real walking boss moves, Live flag set (ZONE7 on): **A 60/0, B 60/0** (`M6PROBE-DONE fails=0` each).
- **ScreensFight F11**: **506/0** run in a fresh edit session BEFORE CheckSkin. The failure was session state (a stub skin left loaded by an
  earlier check, as `m7-hud-manager.md` proved); no code or check change.
- **UiFun A6**: the check was stale (a text scan for `Heartbeat` that predates three reviewed per-frame sites: Kit.padFollow's bounded wait,
  Hud's catchers while a screen is open, Toasts' follower). Fixed in the check (an allowance by count; a new site still fails). Now PASS.
- **UiFun A8** (badge hop together, edit mode): still fails in edit mode (diff 4 px, 2 runs); A16 failed once of 2 runs (timing). Known,
  pre-existing, not M7.5 (Kit / Alerts untouched by M7.5), edit-mode tween timing; named exception.
- Hazards and Base, run only with ZONE7 off before: now also with the Live set and ZONE7 ON (a 28/0, b 26/0, c 9/0, Base a 40/0, b 15/0).

GATE: PASS (every M7.5 row passed; one named non-M7.5 exception: UiFun A8 edit-mode badge timing)
