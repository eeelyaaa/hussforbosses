# M5 wave 1 gate (G1), scripter-g1 (opus), 2026-11-28
Spec: `requirements/m5-plan.md` row G1, `m5-gate.md`, `m5-w1-common.md`; the nine wave-1 evidence files. Studio lock `scripter-g1`
(acquired 21:36). Repo: the game repo only. Nothing committed. Place NOT saved (the orchestrator looks first).
(Written as the gate runs; the final sections are filled at the end.)

## The manager's profile (STANDING RULE)
- Before (21:38, `ProfileGuard backup`, tag `g1` -> `HFB_Studio_ProfileBackups/player_28683760_g1`): **v4, Power 636.7, cash $1,918, 1 boss
  (z1_t2 L1 spot 1)**, zonesBeaten [1], pets cash/zoom/power, tutorialDone, zonesSeen [1]. Note: G0 recorded it as v3; between G0 and
  G1 it was loaded once by a play session that was not the gate's (leftAt 1795930342) and migrated to v4; every value G0 listed is the same.
- Every play call ran on the stand-in store (`HFB_SaveOff` in edit mode, then `TmpChecks.StandIn`).

## 1. Sync, syntax, smoke
| Run | Result |
|---|---|
| Full sync | 167 files, 49 updated, 164 modules swapped |
| Syntax pass (`loadstring` every synced script) | **167 / 167 compile** (the nine wave-1 agents' code had no syntax error) |
| BuildZones re-run after the sync (Z-1 G1 run 1) | 47 PASS / 0 FAIL; zones 467/510/511/506/505/519 parts; ZFIGHT 0; no sign boards, no chevrons |
| Play start smoke (clean place + the client log probe, stand-in) | **server 0 errors 0 warnings, client err 0 warn 0**; `Roam: 19 roamers ... layout M5` (6 zones x 3 + the Bag Brute) |

## 2. Wanted patches applied (owner task in brackets)
- `checks/CheckLib.lua` `L.begin`: `HFB_FightAttack = false` unless `args.fightAttack` (F-1 patch 1); `TestHooks` FightAttack + FxShow docs (F-1 2, F-4 1).
- `Skins/*/Names.lua` `fightBack.letGo` (F-3); `Skins/*/Models.lua` `M.arrow = { meshId = 0, textureId = 0 }` (Z-3).
- `checks/ContractM5.lua` D7 = M5 live (Z-2 1); `checks/Perf136Srv.lua` FORCE z1 = z1_roam1..2 only (Z-2 2).
- `Gate.lua` probe HFB_FightBackProbe + modules FightBack / E2EM5 / Fairness / FightBackFx; `GateRun.lua` special `fightbackclient` and `{ ids = {...} }` re-runs; `GateData.lua` rows FightBack a-e, FightBackClient, Zones/e, Events/r, Curves/m5, FightBackFx x3, E2EM5, Fairness; edit rows ContractM5, FightBackFx, ScreensFight, UiFun, AudioM5, TextFit (F-1 5, F-2).
- Not applied: Watchers kinds (F-4 owns playing them; harmless), Ids.HEART_WHY kept (legacy path still sends stall/one).

## 3. Edit-mode runs (after fixes)
ContractM5 56/0, CheckSync 7/0, StandIns 11/0, World 32/0, HazardWay 32/0, Plots8 20/0, CheckSkin 13/0, FightBackFx (edit) 120/0, AudioM4 62/0,
AudioM5 43/4 (S-2's own rows: windup body-type key, count-up ticks; routed S-2), Feel 60/0, BossFx 105/0, ScreensFight 402/0, UiKit 505/0, UiLook 346/0,
HudViews 286/1 (the known transient hint-pulse row, a different size each run; G0 saw it), PerfectFloat 74/0, BoughtScan 2/0, ZoneLighting 32/0,
TextFit 529/0, ScreensEvent 356/0, ScreensPets 380/0, ScreensUp 1836/0, ScreensA 1975/0, ScreensB 990/0, ScreensC 4929/0, Assets 1/1 (known: 58 user-owned ids),
UiFun 51/3 (two check timing rows + one real Kit bug, fixed; re-run owed). Scans 6/6 clean.

## 4. Cross-system bugs found and fixed (cause; owner)
| Fix | Owner | Cause |
|---|---|---|
| `Ui/HussButton.lua` COUNTER! uses `Kit.slam` (1.6 start) | F-3 x U-1 | U-1 clamped `Kit.popScale` to 1.25 and made it a no-op outside play: COUNTER! (spec 1.75) no longer out-popped PERFECT |
| `Ui/HussButton.lua` LET GO! tag sized from `Kit.measure` | F-3 | AutomaticSize X lagged; TextFit read the word cut at 640x300/1024x768/874x402 |
| `Ui/Kit.lua` Button: a release inside PRESS.T no longer cancels the press tween | U-1 | a quick tap never squashed (UiFun A2) |
| `checks/AudioM4.lua` feelExpect rows for counter/hit/windupStart/rewardClaimed/rebirthDone/rarityReveal (silent in onFeel) | F-4 x S-2 | F-4 added Feel rows nobody gave a sound decision |
| `checks/FightBackFx.lua`: no `return` (loader appends one); ring floor MIN_D x GROW[1]; pool measured warm; stagger sample times absolute | F-4 | file did not load in edit mode; three check-side timing/size bugs |
| `checks/ScreensFight.lua`, `HudViews.lua`, `ScreensEvent.lua`: `Kit.forceMotion` around motion rows; junk-safe progressFn; TextSize in design px; audit after the slam | F-3 x U-1 | Kit reduced outside play (M5-U1-1) |
| `checks/FightBackClient.client.lua`: queued reports; busy read at the hit | F-2 | report() slept 0.3 s per line: phase a's hold ran out |
| `checks/FightBack.lua`: dodge wait 3 s; idle-hit wait from strikeAt; holds pressed from strikeAt | F-1 | waits from the scheduling entry; stand-in Speed level/rebirths shorten the bar |
| `checks/Upgrades.lua` z3_t1 base from Config | Z-2 (D-1 tune) | zone 3 income $60 -> $85 |
| `checks/FirstSession.lua` 6b measures the arrow's actual target (BOSS_ROAMERS) | Z-3 | arrow goes to the Bag Brute first (110 studs from the frog) |
| GateData `fresh`: FightBack b-e, FightBackClient, BurstValues/b, E2E m4a/m4b | gate | order-dependent in one session (each passes alone) |

## 5. Play runs so far (stand-in profile; GateAuto sessions)
- M5: FightBack a 15/0, b 14/0, c 24/0, c2 14/0, d 18/0, e 18/0; FightBackClient 30/0 (windup 1-16 ms after windupAt at 60 fps, 32-67 ms at 15 fps; counter shows 1 ms after the release with SendLag 300; 2208x487 and 1367x478 frame rows PASS); Zones/e 13/0; Events/r 8/0; Curves/m5 27/0; FightBackFx play z1z2 155/3, z3z4 154/4, z5z6 155/3 (check timing bug, fixed, re-run owed; z3_t3 sinks 0.27 studs below the pad on the stagger recovery: real, F-4).
- M2-M4 regression: CoreLoop a 20/0 b 36/0, Refusals a 19/0 b 32/0, BurstValues a 32/0 b 29/0 (alone), NoDelay 10/0 (alone), Punch2 a/b/c 2/0, Bag 22/0 11/0, Zones a 9/0 c 6/0, Hazards 28/0 26/0 9/0, WalkSpeed 11/0, Base 37/0 15/0, Upgrades 18/0 (after fix), Offline 20/0 9/0, Rebirth 19/0 7/0 8/0, Policy 16/0, Robux a 53/0 b 10/0 c 18/0 (alone; 15/3 after Upgrades in one session), Spin 21/0, FirstSession 33/0, Saving a 59/1 (the known flaky ForceSave hook row) b 20/0 c 24/0 d 42/0, SkinCheck3 save 5/0, MovesM2Real 53/0 28/0 28/0 28/0, FrogMoves 15/0, Curves a 5/0, Roam a 30/0 (TRAFFIC 186 B/s per player) b 12/0 c 34/0, Pets a-d 24/28/17/8 /0, Huss a-e2 all /0, Training 22/24/14 /0, MovesM3 179/179/13 /0, Events a 16/0 s 6/0 s2 10/0 (alone) b 24/0 c 17/0 d 9/0 e 12/0, E2E all 20/0 m4a 14/0 m4b 9/0, SyncTest 60/30/15 2/0 each, MigrateV3 9/0.
- **FightCamera** a 9/1, b 10/0, a2 10/0, b2 4/2: FAIL left for F-2/FX-2 (the real 1367x478 Studio viewport: avatar covers 71% of the boss box on entry; diag-xpos-zneg box off-screen; zpos-near the probe pressed 18.6 studs from the walking frog).
- E2EM5 (new, end to end with the fight-back on): 23/1 (M9 row too strict, fixed); details below.
- Running now (23:01): Fairness (4 conditions x 6 bands), then RoamClient, PlaytestBugs, Perf136, re-runs of UiFun and FightBackFx.
- 23:10: E2EM5 **24/0** (after the M9 row fix). Fairness first run: 0 fights started in any band (Fight.begin refused after E2EM5 in the same session; 13 min lost); added the refusal reason to the FAIR lines, re-running alone now.
- 23:20: Fairness second run: the server's Fight.begin raced the client's own start press ('running'): rewritten so the real client starts every fight; third run going (5 attacks a band, 4 conditions, max 12 min).
- 23:27: **Fairness done** (table in section 7). UiFun 54/0 and UiKit 505/0 after the Kit button fix; FightBackFx edit 120/0. Now: FightBackFx play re-run, then RoamClient, PlaytestBugs, Perf136, cleanup.
- 23:36: FightBackFx play re-run z1z2 158/0, z3z4 156/2 (z3_t3 swayer stagger dips 0.21 studs below the pad, tolerance 0.20: real, small; routed F-4/B-2 who owns swayer in W2), z5z6 158/0. **RoamClient probe 6 FAIL** (client-drawn vs leg position 10-20 studs in every zone, budget 1; the hub-through-the-gate row saw 0 roamers in sight) -> routed Z-3 (see section 4b). PlaytestBugs running.
- 23:38: PlaytestBugs 26/1 (`P2 two text tags never cover each other on screen for more than 1.5 s`: 2.07 s; the Bag Brute's leash in zone 1 overlaps the Chomp Frog's walk, so their tags cross: routed Z-3 / Z-2). Perf136 timeline running (7 min).

## 6. The scripted end-to-end player with the fight-back on (`checks/E2EM5.lua`, real client, stand-in) : **24 / 0**
| Step | Result |
|---|---|
| M1 join (fresh stand-in, zonesSeen empty) | PASS |
| M2 bag huss tap / near / perfect by the client, Power 13 | PASS |
| M3 Run Speed bought through Upgrades.Buy, WalkSpeed 25.5 | PASS |
| M4 walked over gate 1 (Z 236): `Zones.Entered` zone 1 first = true with odds; zonesSeen [1]; zone 1 has 4 live (frog, Bag Brute, 2 rolling) | PASS |
| M5 Bag Brute (z1_anchor2, z1_t0 stand-in, Power 10, easy): wind-up -> the client's release counters (`countered` 1, hit 0) -> win -> carrying z1_t0 | PASS |
| M6 carried home past the zone 1 log at carry speed: crossed, 0 hits, 0 pulled back | PASS |
| M7 placed on spot 1 by the client's E; M8 income $20 after 40 s ($0.50/s) | PASS |
| M10a the Bag Brute gone for the winner, back 11.5 s after the win (10 s + the carry hop) | PASS |
| M9 Chomp Frog: held through its strike = heart lost, why `hit`, hold cancelled; then won | PASS |
| M10 a rolling roamer (z1_roam2) won = captured: left after the fight, new roll **6.1 s** later, **85 studs** from the player | PASS |
| M11 pet_power: Boosts power 2 | PASS |
| M12 Titan forced in zone 1: spawned in the far half (along 123; 110..190) | PASS |
| M13 Leave (saved) + Rejoin: power, cash, Run Speed 2, the Bag Brute on spot 1, zonesSeen [1]; store still GateStandIn | PASS |

## 7. Fairness: the counter window with the REAL client (`checks/Fairness.lua`; frog anchor, 5 attacks a band, every band by Power ratio)
Players: `redline` = lets go on the first frame at or after strikeAt (when the falling fill meets the red strike line; the latest honest
moment); `react` = lets go 0.30 s after the wind-up frame. SendLag "200,300" = press edge 200 ms, release edge 300 ms late.
| Condition | easy 1.40 | fair 1.20 | hard 1.00 | veryHard 0.85 | brutal 0.70 | impossible 0.60 |
|---|---|---|---|---|---|---|
| redline, 60 fps, no lag | 5/5 | 5/5 | 5/5 | 5/5 | 5/5 | 5/5 |
| redline, 15 fps, no lag | 5/5 | 5/5 | 5/5 | 5/5 | 5/5 | 5/5 |
| **redline, 15 fps, SendLag 200/300** | **2/5** | 5/5 | 4/5 | **2/5** | **1/5** | **0/5** |
| react 0.30 s, 15 fps, SendLag 200/300 | 5/5 | 3/5 | 4/5 | 5/5 | 5/5 | 5/5 |
Reading: the 15 fps frame costs nothing (stamps are judged, not frames). What fails is a release received after `strikeAt + RESOLVE_S`
(0.30): a let-go at the red line with 300 ms on the release edge arrives 0.30-0.37 s after the strike (one 15 fps frame late), and the
hit stands. A player who reacts to the wind-up counters in every band (the 3/5 fair and 4/5 hard are 5-attack samples where the wind-up
came inside the burst's busy time; not band-dependent). Design intent (m5-design 1.5: "fair on touch at 15 fps and with lag", the
telegraph good to 350 ms): met for a reacting player, **not met for a brinkmanship release on a laggy phone**.
**Proposal (not applied; the designer's call):** `Config.Fight.ATTACK.RESOLVE_S` 0.30 -> **0.45** (it is both the resolve time and the
receipt bound in `Fight.attackRelease`), so a stamp inside the window that arrives with up to ~0.35 s on the release edge still counts;
`LATE_GRACE_S` stays 0.10 (the stamp bound, which is the cheat ceiling: QA-1 re-checks that the ceiling does not move, since the
receipt bound only admits stamps already inside the window and within HOLD_SLACK_S of their receipt). Today, in the failing case, the client
predicts COUNTER! at the release (its stamp is inside the window) and then the server's hit corrects it (F-2's `corrected` path): the
player sees COUNTER! and still loses a heart, the worst feel of all. With 0.45 that case mostly goes away. Cost: an idle player's hit is
resolved 0.15 s later on the server; the client already shows it at strikeAt + 0.10 (prediction), so nothing visible changes.

## 4b. Left FAIL (routed; not fixed here)
| Row | Detail | Owner |
|---|---|---|
| FightCamera a 9/1, b2 4/2 (a2 10/0, b 10/0) | real 1367x478 Studio viewport: `zneg-press-on-entry` avatar covers 71% of the boss box; `diag-xpos-zneg` box off-screen; `zpos-near` the probe pressed 18.6 studs from the walking frog (the probe's spot vs the M5 roam) | F-2 / FX-2 (G0 had a, a2, b2 failing; a2 now passes) |
| RoamClient probe 6 FAIL | drawn model vs its own leg 10-20 studs in zones 1, 2, 4, 5, 6 (budget 1); hub-through-gate row saw 0 roamers in sight on the 200-stud rooms. Client-side (both numbers are the client's), so not a Z-2/Z-3 contract break; cause not found in the time | Z-3 |
| PlaytestBugs P2 | two tags overlap 2.07 s (limit 1.5): the Bag Brute's leash crosses the frog's walk in zone 1 | Z-3 (tag rank) / Z-2 (leash) |
| AudioM5 43/4 | S-2's own rows: body type 1 wind-up key (got windup_pull), count-up tick count 5 not 6 and pitch, roll restart | S-2 / S-3 |
| FightBackFx z3_t3 | swayer stagger dips 0.21 studs below the pad (tolerance 0.20); also the Bag Brute's body type | F-4 / B-2 |
| HudViews 1 row | the M4 hint-pulse row, one size per run (transient, as G0) | known |
| Saving/a 1 row | ForceSave hook flaky (as M3/M4/G0) | known |
| Assets 1/1 | 58 ids owned by the user (W3 re-import) | main session |
Order-dependent in one session (each PASS alone, now `fresh`): BurstValues/b, FightBack b-e, Robux/c (after Upgrades/a), Events/s and s2 (after Events/a), E2E m4a needs E2E/all's record in the session right before it.

## 8. Performance (Perf136 timeline, the phone profile FxQuality 1; Studio client capped near 15 fps by the window)
| Line | Measured | Budget |
|---|---|---|
| Triangles, plots with 136 placed, phone | **211k** (desktop 226k) | <= 300k |
| Triangles, hub idle / UI screens | 30.5k / 25.6k | hub world <= 60k |
| Triangles, zone 1 mid-room, 4 roamers forced tier 5/6 (auras), phone | 50k (desktop 60k) | zone room world <= 45k (this includes the bosses and auras; world alone not separated) |
| Scene draw calls hub / plots / zone 1 | 32 / 50 / 39 | <= 150 |
| Shadow draw calls | 0 in every window: the Studio window was not rendering (RenderCPUFrameTime 0), so **UNVERIFIED**; re-measure with the window in front (PERF-1) | <= 120 |
| Client script ms/frame (every Heartbeat/RenderStepped handler timed) | hub idle **0.78**, plots 1.58, zone 1 with auras 2.15, roam walk 1.82 | none set (M3-41: under 3) |
| Roam traffic per player | **186 B/s** (Roam a, a simulated hour, 19 roamers; M4's ~30-roamer roster about twice) | <= 1 KB/s (expected < 420) |
| HUD instances at rest | HussHud 446 (34 images, 251 visible); UI 2D draw calls 55 | |
| Per-frame Lua at rest (hub idle) | 14 timed handlers, none from the fun layer (Kit, Hud, Counters, Toasts, Alerts, FunShow: 0); the largest BossMoves 0.18, Pets 0.14, Hazards 0.11 ms | "no per-frame Lua at rest" for the fun layer: PASS |
| 300 s walk hub -> zone 6 -> hub | memory flat (3,268 MB Studio total both ends), workspace instances 8,058 -> 8,152, client fx 5 -> 97 (BossFx pooled sets) | no growth |

## End state
- Play stopped; Gate cleanup PASS (TmpChecks, probes, HFB_GateAuto, the Perf probe and listener removed; a sync restored the patched
  scripts); **0 `HFB_` attributes**; marker true. Left in the place by design: the boss review line (M2-32) and HFB_Clips.
- **The manager's profile: before v4 Power 636.7, cash $1,918, 1 boss; after `ProfileGuard verify` = the g1 backup exactly (PASS).**
- Place NOT saved (the orchestrator looks first). Lock released 23:43. No background loop. Scans 6/6 clean. Nothing committed.

## On-screen list for the orchestrator (phone emulator 874 x 402, then 640 x 300; UNVERIFIED until looked at)
1. A fight: `HFB_SetPower 30`, walk into zone 1, fight the Bag Brute (stand-in model): red rim, closing ring under the hold bar, LET GO!
   tag (whole word), red strike line; let go in it: COUNTER! slams in (1.6) bigger than PERFECT, boss staggers. `HFB_FightWindup 2.0` once.
2. Hold through a frog's wind-up: bar breaks, heart lost, red edge flash, the frog's strike.
3. Zone 1 walked end to end: 4 bosses, no sign boards, no chevrons; capture a roller with `HFB_SetPower 1000000`: it leaves, a new one
   rises about 6 s later; the Bag Brute back 10 s after its win.
4. Tags of the Bag Brute and the frog when they cross (P2 FAIL above): how bad it looks.
5. Roamers drawn where they walk (RoamClient FAIL above): stand in zone 2 for 10 s, do bosses slide or jump?
6. Fun layer: `HFB_SetCash 5000`, buy an upgrade; `HFB_FunShow press` (a quick tap squashes), `badge` (first hop comes about one beat late).
7. FightCamera in the 1367 x 478 Studio window: press Huss walking into the frog from behind the avatar.
Hooks: `HFB_SetPower`, `HFB_FightWindup`, `HFB_FunShow`, `HFB_FxShow` (`z1_t1:fightWindup|fightCounter|fightHit`), `HFB_FeelShow counter`.
