# M3 W2/W3 integration gate (scripter-integ, 2026-11-28, opus)
Studio MCP, `studio` lock `scripter-integ`. Gate installed with `checks/Gate.lua` "prepare" (sync + edit checks + TmpChecks),
play calls through `GateRun({ only = id })`, a few per call. Client console read through a new probe
`studio/checks/ClientLog.client.lua` (installed by hand in ReplicatedFirst as `HFB_ClientLogProbe`, removed after): it sends
every client warning/error and `[HFB]` line to the server as `Profile.TestReport clog<n>` 14 s after start.
Gate driver: `Gate.lua` MODULES + `GateData.lua` PLAY now include Roam a/b/c, Pets a/b/c, Huss a-e, Saving d.

## 1. Play start
| Run | Server | Client | Notes |
|---|---|---|---|
| 01:20, 12 s idle | 0 errors, 0 warnings; `Roam: 30 roamers; areas 1..6:fallback` (no HFB_RoamArea boxes yet: zones world not built, by design) | 0 errors, 2 warnings | `Avatar: clip stealLift (R15/R6) has no id`: from a STALE `HFB_ReviewLineDriver` copy in the place (the repo's `studio/review/Driver.lua` had dropped stealLift). Fixed by re-running `BuildReviewLine.lua` |
| 01:24 | 0 / 0 | 0 errors, 0 warnings | after the review line rebuild |
| 01:26 (after animator-feel's files synced) | 0 / 0 | 2 ERRORS | `TestHooks: unknown hook FeelShow` / `FeelOptions` (Controllers/Feel, mid-edit by animator-feel; TestHooks.lua changed 01:26). Theirs; re-read below |

## 2. Batched checks
| Check | PASS / FAIL | First failing line / note |
|---|---|---|
| edit CheckSync | 7 / 0 | |
| edit CheckSkin | 13 / 0 | |
| edit Refusals live | 6 / 0 | |
| edit BoughtScan | 2 / 0 | |
| edit PerfectFloat | 74 / 0 | |
| edit HudViews | 258 / 4 | stud tile: `HussButton.Face.HoldGlyph`, `FightOverlay.Plate.HealthTrack` flat |
| edit ScreensA | 2048 / 29 | stud tile: Bag `Row.Right.Toggle`, Rebirth `Column1.Body`, Confirm `ConfirmText`, Settings `Track.Knob`, HUD HoldGlyph |
| edit ScreensB | 990 / 0 | |
| edit ScreensC | 4897 / 11 | stud tile `Card_pets_card.Icon_pets`; `price for pets_card` |
| CoreLoop a | 20 / 0 | |
| CoreLoop b | 7 / 8 | `5 the client's Huss press sent Fight.Start (remote) 0`: the check stands next to pad z1_fixed; the client (M3-F5-3) no longer draws pads, its start ring is a roamer's. CROSS-SYSTEM (check vs roam client) |
| Refusals a / b | 19 / 0, 32 / 0 | |
| Punch2 d | 13 / 0 | (pad patrol; retires with the pads) |
| Zones a / b | 18 / 1, 7 / 0 | a: pad timers 15 s apart (pads retiring) |

## Cross-system fix 1: the pads retired server-side (04:05-04:16)
Cause of CoreLoop b 7/8 (and ClientPunch fight 2/1): the checks start fights on pad `z1_fixed`; the roam client (M3-F5-3)
draws only roamers, so the real client's start ring is a roamer's and its Huss press never sent Fight.Start near a pad.
Fix (the fix-up list's "retire the pads server-side"): `Systems/Zones` lost its pad half (24 pads, rolls, patrol, Zones.Pads,
PadBeaten, ForceRoll, PadsFast, HFB_BossPad registration); `Systems/Fight` refuses a pad id ('pad'/'bad'), the pad start path and
its spot helpers are gone, Fight.Start reads `{ roamerId }` only; `Net` Zones.Pads / PadBeaten removed, Fight.Start payload
`{ roamerId }`; `Config.Zones` PADS / ROLL_S / ROLL_STAGGER / PATROL and `Config.Fight.FIXED_BACK_S` removed; `Shared/Patrol.lua`
deleted; `Bag` first-boss Power from `Ids.creature(1,1)`; client `Carry` drops its PadBeaten listener; `Arrow` points at the zone 1
anchor roamer (`BossVisuals.roamState("z1_anchor").wanted`). Checks: `CheckLib.nearBoss` stands ahead of a roamer (`L.BOSS =
"z1_anchor"`, pad ids map to their zone's anchor); "z1_fixed" -> "z1_anchor" in BurstValues, Curves, NoDelay, Pets, Refusals, Huss,
Training, ClientPunchSetup, CoreLoop; CoreLoop b follows the walking anchor until the client's press starts the fight; Zones check
rewritten on roamers (a, c; b retired); Punch2 d retired (Roam b/c cover it). The pad Models stay in the world as data (templates).

| Run 04:16 (after the sync, 146 files, 1 removed) | PASS / FAIL | Notes |
|---|---|---|
| Play start, client (probe) | 0 errors, 0 warnings | `[HFB] client up`; the Feel hooks are now in TestHooks (the 01:26 errors were a mid-edit sync) |
| Play start, server | 0 errors, 0 [HFB] warnings | |
| Zones a | 8 / 0 | odds, 100k rolls, six anchors 25..2.5M, no pad id is a boss, Pads/PadBeaten remotes gone |
| CoreLoop a | 20 / 0 | |
| CoreLoop b | 35 / 1 | the real client starts the fight on the ROAMING anchor, wins, carries past the log, places, collects. The 1 FAIL was the check's order (canStart says 'carrying' before 'beaten'); row now reads Roam.isBeaten (re-run below) |

## Batched checks, 04:24-04:36 (sync 146 files; Gate install; HFB_ClientLogProbe in ReplicatedFirst for every play call)
Every play call below: client probe `err 0, warn 0`; server 0 errors, 0 [HFB] warnings outside the checks' own refusals.
| Check | PASS / FAIL | Notes |
|---|---|---|
| edit CheckSync / CheckSkin / Refusals live / BoughtScan / PerfectFloat | 7/0, 13/0, 6/0, 2/0, 74/0 | CheckSkin with petCard in SCHEMA |
| edit HudViews | 262 / 0 | was 258/4 (Kit fix-up) |
| edit ScreensA / ScreensB | 2077 / 0, 990 / 0 | ScreensA was 2048/29 |
| edit ScreensC | 4927 / 0 | was 4897/11; then 29 FAIL "card for pass_pet_*" after the pet passes joined Ids.PASSES, fixed in the check (they sell on the Pets screen) |
| edit UiKit | 495 / 0 | |
| edit ScreensPets | 414 / 1 | `small phone 640x300: every text is 14 px or more` (Strip.Hint 13.2 px): the screen's (M3-F9-6, gui) |
| edit ScreensUp | 1731 / 45 | 44 rows `small phone 640x300 ... text size 13.2 px` + `HUD slot shows the affordable badge` (phone and small): the screen's (M3-F6-2, gui); first Studio run of this screen |
| CoreLoop a / b | 20/0, 36/0 | b on the ROAMING anchor, real client start (was 7/8) |
| Refusals a / b | 19/0, 32/0 | b now fuzzes Fight.Start {roamerId}, Upgrades.Buy and Pets.Show from the real client, snapshot includes upgrades + petsShown |
| Rebirth a | 19 / 0 | RESET + KEPT name every v3 key once; upgrades reset |
| WalkSpeed a | 11 / 0 | |
| Hazards a / b / c | 28/0, 26/0, 9/0 | |
| Base a / b | 37/0, 14/0 | |
| Upgrades a | 18 / 0 | |
| Zones a / c | 8/0, 6/0 | roamer version (c's Auto Punch row moved to Huss d: it forged the retired Punch.Report) |
| Roam a | 17 / 2 | `F1 Rare Rush zone 3 ... own pays (51.4)`: code gives own 55 (= 100 - others); the check's 51.4 is from D 6.2. And `F5 ... 5 live per zone`: minLivePerZone 2 (check wants >= 3). Both Systems/Roam (M3-F1-1+F5-1) / Events (M4): routed, not changed |
| Roam b / c | 12/0, 24/0 | c was 2/1 in one session after b (b's run closes the anchor 5 s): c now waits out the cooldown |
| Pets a | 21 / 0 | a6 on the anchor roamer. NOTE: "padCap reader not wired" (see Training b) |
| Areas | | the builder-zones HFB_RoamArea boxes are in the place now: `Roam: areas 1..6:box`, no REGION mismatch warning |
| Pets b / c | 27/0, 17/0 | b was 26/1: the check took its send index after own() (whose wait already held the State send); fixed in the check |
| Training a / b / c | 22/0, 24/0, 14/0 | b was 22/2: the check's $1e9 could not buy 20 Strength Multiplier (~$503B) / 10 Cash Boost (~$24.9B) levels: cash set to 1e15. c was 13/1: a REAL bug, see fix 3 |
| Saving a / b / c / d | 52/0, 20/0, 23/0, 42/0 | c: pre-removal v1 -> v3 and real v2 -> v3 |
| Huss a / b / c / d | 30/0, 23/0, 22/0, 17/0 | c alone; run straight after b in one session its down after the Miss was refused (gap rule state from b) and the check crashed on the missing startAt (now reported, not a crash) |
| Huss e | NOT RUN | runs past the MCP's ~60 s limit (timed out twice, alone too); passed 10/0 twice in the hussfix run |
| Robux a / b / c | 53/0, 10/0, 18/0 | a was 51/2 after the pet passes joined Ids.PASSES (rows 33, 45 counted all 11; id-0 pet passes are never asked): rows fixed |
| FirstSession all | 29 / 0 | the arrow follows the zone 1 anchor roamer (0.3 studs off its server position); the first fight is started by the real client next to the ROAMING anchor |
| ClientPunch fight | 9 / 1 | was 2/1: the real client now starts its fight on the roamer. FAIL `F fight: a slot with no press draws a Miss (client) | misses +1` (client counter row, M3-04; not reached before) |
| RoamClient probe | 19 / 1 | FAIL `back in the hub no roamer is drawn (drawn 5)`: the zones build put zone 1's room within the 190-stud draw distance of the hub; the row predates the zones world (M3-F5-3 owner). Every other row PASS (30 roamers, 6 zones drawn within 0.11 stud, <= 12 animated, no pad square, FIGHT label, keyboard/gamepad/touch/prompt start, held roamer, stable counts) |
| PetsClient probe | 38 / 0 | |
| UiKit | 495 / 0 | |
| ScreensUp / ScreensPets | 1731/45, 414/1 | text 13.2 px on the 640x300 small phone (both screens) + the Upgrades slot badge never shows: gui (M3-F6-2, M3-F9-6) |
| ShopClient | NOT RUN | time |
| NoDelay, BurstValues, Curves, FightCamera, MovesM2Real, Spin, Policy, Offline | NOT RUN | not on this gate's list (moved to roamers in code: NoDelay, BurstValues, Curves) |

Client-log probes read through a Studio DataStore key (`HFB_Studio_ProbeLog`, removed after): `run_code` runs in the EDIT DataModel even
during play (IsRunning false), and a play call stops near 60 s, so a probe longer than that writes its lines from the server listener.

## Cross-system fix 2: Fight payload, knockback, Arrow (fix-up list)
- `Fight.State` carries `roamerId` and `variant` (statePayload; Net comment).
- Loss knockback: `Fight.knockSpot` keeps the player at their own height, stops short of a wall a ray finds, and pulls the spot back
  inside the zone's room (roam area + SHOULDER - AVATAR_RADIUS, outside keep-outs), because HFB_Blocker walls are CanQuery off. Roam c
  C7 (a real loss) and Huss c pass with it; not separately measured against a wall (on-screen item).
- `Controllers/Arrow` points at the zone 1 anchor roamer (FirstSession 6b: 0.3 studs).

## Cross-system fix 3: a returning player's WalkSpeed (found by Training c)
After a profile load (join or Rejoin) the Humanoid stayed at 24 while Boosts said 27: the character spawns before the profile loads,
Boosts refreshed only on Session.onChanged (a load is not a change) and on the 3 s republish, which fires its listeners only when the
cached values changed (a Rejoin's had not). `Systems/Boosts.start` now listens to `Session.onJoin`: forget the published values and
refresh, so Carry's speed apply always runs. Training c 14/0, E2E E10 (WalkSpeed 25.5 after rejoin) PASS.

## 4. End to end, scripted player (`studio/checks/E2E.lua`, one play call, 05:00): 20 PASS / 0 FAIL
| Step | Result |
|---|---|
| E1 join (wiped, real saving) | PASS live, walk 24 |
| E2 bag huss tap / near / perfect (real client, Punch.Huss) | PASS one/two/three, Power +13 |
| E3 upgrade through the Upgrades.Buy remote (client probe sends it) | PASS Run Speed 2, $300, WalkSpeed 25.5 |
| E4 to zone 1, fight on the ROAMING anchor by the client's press | PASS z1_anchor z1_t1; leg held f = true; Fight.State roamerId |
| E5 win (client releases) | PASS win; carrying z1_t1; zonesBeaten {1} |
| E6 carry home past the zone 1 hazard at carry speed | PASS crossed the log's band, 0 hits (LogForce clear), 0 pull-backs |
| E7 place on spot 1 (client E, Base.Place) | PASS |
| E8 income accrues, collect | PASS $40 in 40 s, collected 700 -> 740 |
| E9 force-own a pet (pass_2x_power = pet_power), boost applies | PASS power 2, a real perfect +16 |
| E10 leave -> rejoin | PASS saved; power 41, cash 740, walk 2, the boss on spot 1, zonesBeaten 1; WalkSpeed 25.5; pet power 2; Base.State earning |

## End state
Gate "cleanup" PASS (no TmpChecks, probes, HFB_ attributes; marker true); the ClientLog / Roam / Pets probes and their DataStore keys
removed; `get_studio_mode` = stop; lock released 05:06. Scans after the last edit: check_guard 113/0, check_skin 0, check_streaming 0,
check_labels 0 problems, check_nosteal 0 hits. The place is NOT saved (File > Save to Roblox is the main session's): it holds the
04:24 sync plus the 04:36 Boosts sync, the rebuilt review line, and builder-zones' world.

## Gate fixes (scripter-gatefix, 2026-11-28, opus-class task; Studio MCP, lock `scripter-gatefix`, released)
Synced 146 files (6 updated), play calls through GateRun `only`, client probes by hand-installed copies, all removed; Gate "cleanup" PASS.
| Item | Result | Notes |
|---|---|---|
| 1 Roam a | 18 / 0 (was 17 / 2) | Rush: the CHECK was wrong: D 6.2 x5 on the higher weights and "own zone pays" give own = 100 - (7+20+15+2.5+0.5) = 55, not 51.4; row now expects 55. Live count: a REAL gap: fight extensions and releases bunch the leaves (2 live seen in the simulated hour). `Config.Zones.ROAM.MIN_LIVE = 4` (anchor + 3 rolling), `Roam.canLeave`: a roamer whose life is over (or hard cap, or release) waits while the zone has only MIN_LIVE live. Simulated hour: live per zone 4..5, life cap overrun 0.6 s (check tolerance 2 x LEAVE_S + tick) |
| 2 RoamClient | 20 / 0 (was 19 / 1) | `BossVisuals.visibleFrom(cam, pos)`: a roamer is drawn only in the camera's own section of the strip (hub, zone n) or when the sight line crosses every gate wall between inside the opening (`ROAM.VIEW` GATE_HALF 18 + MARGIN 6); created only if visible, dropped 1.5 s after it stops being visible (slow tick). The hub row now asks: drawn == seen through the gate, none of zones 2..6. The probe's hub start point sees none (0 drawn, fx folder 5); the through-the-gate branch itself was NOT exercised on screen (UNVERIFIED, on-screen item: stand in the hub in line with the gate, zone 1 roamers show in the opening, none beside it) |
| 3 ClientPunch fight | 10 / 0 twice (probe 7 / 0, Miss row PASS, misses +1) | No code change: I found no fault in Hold's slot logic (a slot opens at the busy end and a Miss fires barEnd later) and it did not reproduce in two clean runs, so the cause of the 9/1 is NOT identified (likely the earlier session's state / mid-edit roam client; the row counts misses between two samples, a second Miss inside the window would fail it). Watch it in the next gate |
| 4 Huss e | e 5/0 (perfect, near, far) + e2 6/0 (tap, over, double, SendLag), every row kept; 22 s and 26 s | `Huss.lua` phases e / e2, `GateData` Huss/e2. ShopClient probe: 41 / 0 |
| 5 Save keys | Saving a 59/0 (was 52), c 24/0, d 42/0 | `settings.shake` (default true) and `settings.reducedMotion` (false): Schema DEFAULTS + validate (booleans required) + reconcile fills older records; `Session.applySettings` (the Profile.Settings handler, now a function): each of music/effects/shake/reducedMotion optional, at least one, wrong type refuses the whole message, unsent fields keep their value; Net payload comment updated. Rows: round trip through leave/rejoin and the stored record, partial/typed/rounded/refused messages, validate, a pre-keys record gets the defaults, v1 migration gets the defaults |
Stale `HFB_BuildZonesLog / PlotsLog / HubLog` attributes left by build scripts made every check's "attribute cleared" row FAIL until removed (not the checks'); Gate cleanup clears them. Scans: check_guard 115/0, check_skin 0, check_streaming 0, check_labels 0 problems, check_nosteal 0 hits. Place not saved.
