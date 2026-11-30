# M6 G2: the wave 2 integration gate (integration scripter `scripter-m6g2`, opus, 2026-11-30)
Start state: game repo HEAD `e4c1289`, place saved 04:19. Studio lock `scripter-m6g2` held for every MCP call (acquired 04:2x, renewed every ~10 min,
released ~05:5x; taken again for ZoneWalk and released 06:07 PST). **Nothing committed. Place NOT saved. No upload, no Higgsfield, no dashboard.**
Decisions: `TEAM CALL M6-G2-1..11` in `decisions.md`. Lessons: 3 lines in `lessons.md`.

## The manager's profile (standing rule)
Never loaded. Every play session ran with `HFB_SaveOff = true` and `HFB_AgentGuard` armed (1,626 to 1,800 s left at each start); every GateAuto session moved the
player to the stand-in store first (`StandIn: OK HFB_Studio_GateStandIn/player_28683760 ... first session temp`); the probe sessions added `HFB_TutorialReset`
(a fresh in-memory profile). End state: Workspace attributes **`HussForBosses` only**; DataStore keys `g2-1..46`, `g2-p1..p3` removed; Gate `cleanup` PASS
(TmpChecks, TmpChecksTraining and every probe removed); my probe LocalScript, `HFB_G2Run`, `HFB_GateAuto`, `HFB_ZoneWalk` removed. Left by design: the review place
(`Workspace.ReviewLine`, `HFB_ReviewLine*` scripts, guard), `ServerStorage.HFB_Clips`, `ServerStorage.Folder` (as G1 found it). Camera Fixed, StarterGui empty.
`HFB_ReviewLine` was set `Disabled` for ONE probe session (g2-p2) and set back to `false` right after (read back: false).

## 1. Patches (what, where, the check)
| # | Asked for | Done | Check / measure |
|---|---|---|---|
| P1 | `Moves.warm` when a creature id first appears | The old `warm` paid the whole build on its first step (the first `resolve` built the set's pad-safe copy, the signature's and every derived move in one call). `Lib.padSafeSet` / `Moves.safeSet` / `Moves.get` / `Moves.sig` take an optional `step`; `warm` yields between moves; a plain call meanwhile builds its own and wins. Caller: `Controllers/BossVisuals` queues a roamer's creature id when it is within CREATE_DIST + 150 of the camera and not drawn yet; ONE worker warms the queue (M6-G2-1) | **Before** (edit, plain first resolve): z3_t6 240 ms, z5_t6 165, z6_t2 259, z4_t5 202 in one call. **After** (warm's chunks, same code path timed per step): 47-51 chunks a creature, **worst chunk 17-41 ms**, total 132-254 ms. In play: no error from the worker in 46 sessions; zone 1/2 creatures warm 12 s after spawn |
| P1b | (found) | `Controllers/Audio` impact cue called `Moves.sig(cid)` without the body type: a boxed creature's signature was re-made pad-safe, uncached, on every hit. Now `Moves.sig(cid, bt)` (M6-G2-2) | AudioM4 62/0, AudioM5 47/0, AudioM6 59/0 |
| P2 | PlacedLod isDetail `^(%w+)_Neon%d*$` | done. Note: wings are not detail groups, so the owl's bands stay with its wings either way; the newt's `Body_Neon*` stay core with Body, `TailB_Neon*` with TailB (core) | compile; Screens/LOD rows unchanged |
| P3 | `Ids.GROUPS_M6` + Legs, FistL2, FistR2 | done (spec s0.9 / s12); ContractM6 A6 now expects the spec's list and that each name is in `Moves.GROUPS` (M6-G2-8) | **ContractM6 42/0** |
| P4 | Wind-up cue for body type 7 | **Already there**: `Config.Audio.WINDUP.byBodyType[7] = "windup_flap"` (wired id); the 3D `windup_b7` falls back to `windup_b1` lower (M6-G2-3). CR-S2's note read Controllers/Audio, where the mapping is not. No change | AudioM6 59/0 |
| P5 | WorldHub "plots 1,016 > 960" | The spec's 960 is "bags not counted, as today" (m6-map-build-spec 4.2 and its 1,272 -> 944 sum; m5-world-fill). The row now counts the BuildBags `Look` models apart. Same budget, same parts (M6-G2-5) | **plots 952 <= 960 without the bag looks (64 apart, 1,016 in all)**; WorldHub 25/0 |
| P6 | Bit Shark guard sway 0.23 under the pad | z3_t3's Geo row gets `boxes` measured on its imported template (`Zones.Z3.Pads.Fixed.Boss_z3_t3`), so Moves makes its whole set pad-safe as the M6 creatures (M6-G2-4) | Before (lowAt over 61 samples): guard -0.230, idle -0.154, hitBig -0.184, attack/lastHeart -0.136, defeat -0.597 studs. After: MovesM3 z1-3 **179/0** (z3_t3 in it), FightBackFx z3z4 **418/0**, edit FightBackFx 380/0, MovesM6 438/0 |
| P7 | Tutorial overlay in the review place | `Controllers/Tutorial` polls `inReviewPlace()` (the line's `Floor` box + 20 studs, read once; the model's own box covers the hub because GoPad / HomeSpawn live in it: my first version hid the overlay at spawn, caught by the probe) and `Ui/Tutorial.setAway` disables the ScreenGui; state untouched (M6-G2-6) | **Real play, fresh profile (g2-p2): hub enabled true -> review place (Z -355) enabled false -> back at hub (Z 191) enabled true** |
| B1 | Anchor chain dressing (L2, spec 3.7) | Built (about 15 min, not a builder job): `BuildHazards.lua` Chain proxy Transparency 1, 9 welded 1-stud cubes (every third laneGrey), flukes 1.5 x wider with the outer edge kept at the hit box (M6-G2-7). BuildHazards re-run, then SetStreamingModes | BuildHazards PASS (101 hazard parts), HazardWay 32/0, World 39/0, WorldZ3 20/0, Hazards a/b/c 28/26/9 /0, ZoneWalk zone 3 leg PASS, Hazard_3 Atomic, 9 links, Chain transparent |

## 2. Fixes found by the gate
| # | File | Cause / fix |
|---|---|---|
| F1 | `studio/checks/GateData.lua` | Gate `prepare` runs BuildHub alone, which deletes the plots' entrance planters (BuildPlots makes them): WorldHub 23/2 ("Planters -1/32", "planter meshes 12/8"). The edit list now runs BuildPlots, SetStreamingModes, BuildBags after BuildHub (M6-G2-10). Re-ran BuildPlots 0 FAIL, SetStreamingModes, BuildBags 0 FAIL, WorldHub 25/0 |
| F2 | `studio/checks/Ambient.lua` + `Controllers/Ambient.lua` (`_scope` seam) | the check assumed an untagged place: 49/9 with the 416 tagged world pieces. Now judges only its own folder; leftover count against the pre-run total (M6-G2-9). **58/0** |

## 3. Edit-mode checks
| Check | Expected | Got |
|---|---|---|
| Sync + compile of every synced script | all | DevSync 209 files; **209/209 compile** |
| CheckSync / CheckSkin / Refusals live / BoughtScan | G1 | 7/0, 13/0, 6/0, 2/0 |
| HudViews / PerfectFloat | 287 / 74 | **287/0, 74/0** |
| ScreensA / B / C | 2202 / 990 / 5173 | **2202/0, 990/0, 5173/0** |
| BuildHub (gate re-run) | 0 FAIL | 25/0 (hub 2,446 after BuildPlots) |
| BuildPlots / BuildBags / SetStreamingModes / BuildHazards | 0 FAIL | 0 / 0 (after F1's order; first BuildBags 1 FAIL "Plots still Atomic" before SetStreamingModes ran) / ran / PASS |
| World / Plots8 / HazardWay / StandIns | 39 / 20 / 32 / 13 | **39/0, 20/0, 32/0, 13/0** |
| WorldHub | 25 | **25/0** (plots row: 952 + 64 bag parts apart; hub gate view 5,827 loaded <= 6,000) |
| WorldZ1..Z6 / WorldSky | 20/18/20/19/19/20 / 14 | **all 0 FAIL** (Z3 region 696 <= 740) |
| Feel / BossFx / ZoneLighting | 62 / ~105 / 32 | 62/0, **108/0**, 32/0 |
| UiKit / UiLook / ScreensUp / ScreensPets | 505/376/2301/434 | all /0 |
| AudioM4 / ScreensEvent / Assets / ContractM5 | 62/388/2/56 | all /0 (Assets 187 s, STORE ids load) |
| FightBackFx (edit) | 0 FAIL | **380/0** |
| ScreensFight / UiFun / AudioM5 / TextFit | 506/114/47/605 | all /0 |
| ScreensRewards / ScreensZoneCard / ScreensTutorial / BagBoss / ScreensW5 | 184/400/6061/~47/166 | all /0 (ScreensTutorial prints only its summary: 6061 PASS; the Gate row shows 1. BagBoss 46 rows, 0 FAIL) |
| ContractM6 / MovesM6 / FeelM6 / AudioM6 | 42 / 438 / 60 / 59 | **42/0, 438/0, 60/0, 59/0** |
| Ambient | 58 | **58/0** (49/9 before F2) |
| ScreensM6 | ~182 | **269/0** (UI-FIX rows; G1's 3 phone FAILs are gone) |
| SaveFix | 32 | **32/0** |
| Repo scans (end) | 7 clean | guard 239/0, skin 0, labels 0, streaming 0 (1 before the `stream-ok` mark on the review lookup), nosteal 0, assets 558/558, analytics 0 |

## 4. Play regression (GateAuto, budget 240 s, a new session at every `fresh` call; keys g2-1..46)
| Sessions | Result |
|---|---|
| g2-1..3 | **CoreLoop/a 19/1 (first call of the first session: "authority" row; alone g2-36: 20/0)**, CoreLoop/b 36, Refusals a 19 b 32, BurstValues a 32 b 29, **NoDelay/a 9/1 (one beat > 35 ms; alone g2-37: 10/0)**, Punch2 a/b/c 2 each, Bag 22/11, Zones a 9 c 6, Hazards a 28 b 26 c 9, WalkSpeed 11, Base 37/15, Upgrades 18, Offline 20/9, Rebirth 19/7/8, Policy 16, Robux a 53 b 10 **c 15/3 (M5's known order effect; alone g2-38: 18/0)**, Spin 21: /0 |
| g2-4..5 | FirstSession 13, **Saving/a 59/1 (known after FirstSession; alone g2-39: 60/0)**, Saving b 20 c 24 d 47, SkinCheck3/save 5, MovesM2Real 53/28/28/28, FrogMoves 15, Curves 5, FightCamera a 10 **b 5/1 ("the fight did not start", ring edge; alone g2-40: 10/0)** a2 10 b2 10, **Roam a 30 b 12 c 34**, Pets 24/28/17/8, Huss/a 30: /0 |
| g2-6..10 | Huss b 23 c 22 d 17 e 6 e2 6, Training 22/24/14, **MovesM3 z1-3 179, z4-6 179, global 13 (calls 1-3, first time since the map rebuild)**, Events a 19 **s 5/1 s2 8/2 (known after MovesM3; together alone g2-41: 6/0, 10/0)**, b 24 c 17 d 9 e 12: /0 |
| g2-11..23 | E2E all 20 m4a 14 m4b 9, SyncTest 60/30/15 2 each, MigrateV3/savingC 9, FightBack a 16 b 14 c 24 c2 18 d 18 e 18, FightClock p 9 a 8 b 5 c 7 d 7 n 8: /0 |
| g2-24 | **FightBackClient/a 26/4 (the M5 flaky phase b hit; alone g2-42: 30/0)**, Zones/e 13, Events/r 8, Curves/m5 27, **FightBackFx z1z2 418, z3z4 418, z5z6 418, z1t0 402: /0** |
| g2-25..35 | E2EM5 24, Rewards a 36 b 16 c 30 d 18 e 12 f 25, Tutorial a 18 b 12 c 9 d 19 e 9 f 6 g 5 h 5 i 6 j 10, Analytics a 31 b 13, E2EG3 22, E2EG5 13: /0. `GATE done play list (123 calls)` |
| g2-43..46 stub skin | CoreLoop/a stub 19/1 (first call: "Zones.Clock arrived"; second run after SkinCheck3/load: 19/1 "authority"; **alone g2-46: 20/0**), CoreLoop/b stub 36/0, SkinCheck3/load 5/2 (stale save, as G1) -> save (g2-44 5/0) then load: **7/0** |
| Not re-run | Fairness/four, Fairness/w1 (14 min): no fight file changed in M6 W2 or here. PlayStop: the standing rule |

**The order-dependent rows.** Every FAIL above passed alone in a fresh session; each is the same row G1 and M5 recorded as order-dependent (state carried in the
live stand-in profile, or the session-start hitch on the first call). CoreLoop/a's "authority" row is new to this list: it failed as the first call of the
first session and as the second call after SkinCheck3/load, and passed twice alone. I did not change it (open, item 4 below).

## 5. Play checks run by hand (`run_script_in_play_mode`, SaveOff + AgentGuard)
| Check | Got |
|---|---|
| ZoneWalk walk zones 1-3 | zone 1 9.4 s, zone 2 8.8, zone 3 8.6 (26.7 s) **PASS** |
| ZoneWalk walk zones 4-6 | 9.4, 8.6, 8.6 (26.6 s) **PASS** |
| ZoneWalk jump zones 1-6 (19 cases) | every wall, bay side and the end wall: inside, max height 10.4-12.3 (< 20) **19/19 PASS** (one call of all six timed out at the MCP's ~90 s; re-run as 1-3 and 4-6) |
| Real-play probe g2-p1/p2/p3 (client LocalScript -> RemoteEvent -> server print, fresh profile) | tutorial overlay: see P7 (p1 caught the hub-covering box, fixed, p2 PASS). Worst frame 139 ms (p1) / 150 ms (p2, review driver off) in the first 12 s after spawn. p3: the client holds 38 creature models in `Zones/*/Fixed` (the hidden pad templates) + 38 in the review line; see open item 2 |

## 6. Still open (owner, exact)
1. **UNVERIFIED on screen** (no computer use here): everything in the on-screen list below.
2. **Join hitch, not this gate's change (M6-G2-11) -> PERF-F:** `Controllers/Fight.idleAll` loops the idle on all 38 hidden pad templates, so every client builds all 38
   creatures' moves at join (worst frame 139-150 ms on the Studio PC, fresh profile) and keeps animating 38 invisible models (PERF-H's BossMoves:HB 0.45-0.72 ms).
   The review line's driver does the same for its 38 clones while `Workspace.ReviewLine` is in the place: **remove the review line (RemoveReviewLine.lua) before
   publishing**, or the published game carries both costs. A phone will be slower than these numbers.
3. **Moves.warm covers roamers only.** Placed bosses on plots and a carried boss still build on first sight (fresh profile here, so not measured with a full plot).
4. **CoreLoop/a "authority" row is order-dependent** (2 of 4 runs failed when not alone in a fresh session; the row prints no detail). Owner: tech-lead / the check's
   author, to print the offending ledger line; not loosened.
5. Not run: Fairness four/w1 (no fight file changed), PlayStop (standing rule), the 300 s walk at render (needs the main session's eyes), AmbientProbe / FeelM6Probe /
   MovesM6Real / ScreensM6Probe real-play probes (no file they measure changed here except Moves; MovesM6Real covers batch walkers, not z3_t3, whose pad-safety
   FightBackFx and MovesM3 cover in play).
6. Sound for batch B/C signatures (newt fizz, boar snort, gorilla eruption, jelly tick) is still the audio-specialist's (CR-S3 list); not in this gate.

## 7. ON-SCREEN LIST for the orchestrator (`computer` then `studio`; UNVERIFIED until looked at)
Hooks: `HFB_SaveOff` first, `HFB_TutorialReset` for a fresh profile. Running any `studio/checks/` script arms `HFB_AgentGuard`: clear it before the manager plays.
1. **Tutorial overlay leaves the review place** (`HFB_SaveOff`, `HFB_TutorialReset`, Play): at spawn the banner and dim show; command bar (client)
   `game.Players.LocalPlayer.Character:PivotTo(workspace.ReviewLine.LineSpawn.CFrame + Vector3.new(0, 4, 0))`: within 0.1 s no banner, no dim rectangle, no arrow over
   the line; hold E on the return pad (or pivot back to `workspace.ReviewLine.HomeSpawn.CFrame + Vector3.new(0,4,0)`): the tutorial step is back where it was.
2. **The anchor's chain** (edit or play, zone 3 throat): camera
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,14,610),Vector3.new(206,10,651))` (set back to Fixed
   after). In play: a chain of dark cubes with a grey link every third one swings with the anchor, never separates from the head or the gantry beam; the flukes look
   wider and stay inside the swing strip; the old solid ink bar is gone. Look at 640x300 too: the chain reads, does not cut the view in two (L2).
3. **Bit Shark** (review line, F to its stand; or zone 3 in play): its guard sway no longer dips a corner into the floor; the idle and hits sit on the floor;
   the defeat flop lies ON the floor (it was 0.6 studs under).
4. **Roamer first sight**: walk from the hub into zone 1 and zone 2 at phone size: no stutter when a creature first appears (warm queue); report any hitch with the zone.
5. **Join hitch** (item 2): from Play, the first second at the hub. If it stutters, that is the 38 hidden templates + the review line, for PERF-F.
6. **WorldHub plots**: nothing to see (a counting change). The hub was rebuilt by the gate's BuildHub + BuildPlots + BuildBags: glance at the hub gate view and one
   plot's entrance planters (4 per plot) and the bag on its plinth, beside board-1/board-2.

## Files changed (game repo `projects/huss-for-bosses`, uncommitted)
`src/ReplicatedStorage/Shared/Ids.lua`, `Shared/Moves/_geo.lua`, `Shared/Moves/_lib.lua`, `Shared/Moves/init.lua`, `Controllers/Ambient.lua`, `Controllers/Audio.lua`,
`Controllers/BossVisuals.lua`, `Controllers/PlacedLod.lua`, `Controllers/Tutorial.lua`, `Ui/Tutorial.lua`; `studio/BuildHazards.lua`, `studio/checks/Ambient.lua`,
`checks/ContractM6.lua`, `checks/GateData.lua`, `checks/WorldHub.lua`; `team/decisions.md`, `team/lessons.md`, `team/board.md`, this file.
In the place (not saved): the hub and plots rebuilt (BuildHub, BuildPlots, BuildBags), hazards rebuilt (BuildHazards), streaming modes set, synced code.

## Orchestrator's look (2026-11-30 06:08, desktop window)
- Item 1 PASS: fresh profile (SaveOff + TutorialReset): banner, highlight and arrow show at the hub; at the review line no banner, dim or arrow. Return not looked at.
- Item 2 (edit, still): the anchor hangs on a chain of cubes under the skull gate; no solid bar. Swing in play and 640x300 not looked at.
- Item 3 (stills, two frames): Bit Shark stands on the floor in the review line. Defeat flop not caught.
- Items 4, 5, 6: not looked at (roamer first sight, join hitch: PERF-F; hub planters).
- Attributes cleared. Saved to Roblox 06:10:36.
