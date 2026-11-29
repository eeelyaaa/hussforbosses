# M5 GATE run (G5), scripter-g5 (opus), 2026-11-29
Spec: `requirements/m5-gate.md` (H1-H32, V1-V15), `m5-plan.md` row G5; inputs `m5-w5-fix-a.md`, `m5-w5-fix-b.md`, `m5-tutorial-live-2.md`,
`requirements/m5-fight-rules-2.md`, `audits/m5-exploit-review.md`, `m5-look-review.md`, `m5-friction.md`. Norms from `m5-g3-gate.md`: stand-in
store with HFB_AgentGuard armed, one fresh session per batch, play calls stop near 60 s (long batches through GateAuto), report written as
the gate runs. Studio lock `scripter-g5` (acquired 08:48 PST). Repo: the game repo only. Nothing committed. Place NOT saved.
Base 651f35c + the uncommitted TUT-FIX-2, W5-FIX-A, W5-FIX-B (first run together here).
(Written as the gate runs.)

## 0. Patches applied before the first sync (owner in brackets)
- W5-FIX-A P1 `Ui/ZoneCard` (friction #4 / F5): a zone card met while the tutorial holds is dropped (`stats.droppedForTutorial`),
  never replayed at home; `ZoneCard.snapshot().dropped`. `TutorialLive` Z row now expects "dropped, nothing held" and the E row "not
  replayed" (was "held / shown after") (ZC-1 / TUT owner).
- W5-FIX-A P2 `Controllers/Tutorial` (friction #5): T2 / T3 with sub `walkToBag`: the bag arrow (as T1) and the hole on the bag area
  (pad + Bag), key `<n>:walk`; the line is the server's sub (`Names.ui.tutorial.walkToBag`) (T-2).
- W5-FIX-A P3 `Shared/Net.lua` comments only: Fight.State clock fields and reason `time`; Punch.Hold / Punch.Result `over`;
  Tutorial.State subs `counterLost`, `walkToBag`; Profile.ScreenOpened read by Systems/Tutorial (SF3).
- W5-FIX-A P4 `Systems/Analytics.onFightEnd`: result `time` when `f.endReason == "time"`; `Config/Analytics` FightEnd comment (AN-1).
- W5-FIX-B: GateData EDIT `edit:ScreensW5` (+ `edit:WorldHub`, which no list had).

## The manager's profile (STANDING RULE)
Before any play (08:53, `ProfileGuard backup` tag `g5` -> `HFB_Studio_ProfileBackups/player_28683760_g5`): **v4, Power 636.7, cash
$1,918, 1 boss (z1_t2 L1 spot 1)**, zonesBeaten [1], tutorialDone, leftAt 1795943711.5 (unchanged since G2).

## 1. Sync, syntax, rebuild, smoke (edit mode)
| Run | Result |
|---|---|
| Full sync + `loadstring` of every synced script | **173 / 173 compile** |
| `loadstring` of every `studio/` script over the sync | **172 / 172 compile** |
| BuildHub (2,590 hub parts), BuildPlots, BuildZones, BuildSkyline, SetStreamingModes, BuildBags (after SetStreamingModes, G3's order note), ApplyShadows | PASS, 0 failed each |
| SetupBosses, SetupPets, BuildReviewLine (7 bosses, 2 dummies) | PASS, 0 failed each |
| Streaming after SetStreamingModes (W5-FIX-A 6b) | `StreamOutBehavior` **Opportunistic** (writable from the MCP's edit context: the fix-a risk is closed), radius 512, 6 zone Regions **Nonatomic** |
| CheckSync 7/0, **CheckSkin 13/0**, **World 39/0**, **WorldHub 13/0** | PASS |
| Play start smoke (ClientLog probe, SaveOff + AgentGuard) | **server 0 errors**, 2 warnings = the gate's own probes' TestReports (`ebp`, `evp`); **client err 0 warn 0** (`[HFB] client up: skin=brickbrawl`); `Roam: 19 roamers ... layout M5` |

## 2. Edit-mode checks (Gate `edit`; first run, cause and fix, after)
| Check | First run | Cause / fix (owner) | After |
|---|---|---|---|
| CheckSync 7/0, CheckSkin 13/0, World 39/0, WorldHub 13/0, Refusals/live 6/0, BoughtScan 2/0, HudViews 287/0, PerfectFloat 74/0, ScreensB 990/0, Plots8 20/0, HazardWay 32/0, StandIns 12/0, Feel 60/0, BossFx 105/0, ZoneLighting 32/0, AudioM4 62/0, AudioM5 47/0, ScreensA 2125/0, ScreensC 5169/0, UiKit 505/0, ScreensUp 2301/0, ScreensPets 415/0, ScreensEvent 372/0, FightBackFx 120/0, UiFun 114/0, ScreensRewards 184/0, BagBoss 46/0 | PASS | | |
| ScreensW5 (new) | 151/15 | **(1) `Kit.clearUnder` / `Kit.glyphRect` read `TextBounds` in the wrong units: it is already in screen px (it scales with the UIScale: one label 113 px at 0.75, 248 px at 1.648).** glyphRect multiplied it by the scale again (a glyph "409 px" in a 280 px label) and the patch used it as design px (whole-face patches at 1920x1080, short ones under 1.0). Fixed both (`b = TextBounds` / `TextBounds / scale`). (2) **UDim offsets are integers**: a 13.96 px patch became 13 and left 1.5 px of glyph bare at 1.648: `math.ceil`. (3) inside an auto-sized surface the glyph runs past the padded area by a pixel at a large scale: clamp to the label's box there. (4) TextBounds settles a frame after a UIScale change without its signal: one settle pass 0.1 s after the last change. (5) **`showNextGoal` read `Config.Funnel.FIRST_BOSS`, which lives at `Config.Funnel.ARROW.FIRST_BOSS`: the next-goal toast never showed** (Controllers/Tutorial and the check). (6) check: "HUSS NOW, AND AGAIN" is 203 px on a 160 px button (no patch can cover text that overflows): "HUSS AGAIN!" (all W5-FIX-B; Kit is FX-B's this wave) | **166/0** |
| UiLook | 371/5 (S6 at tablet / desktop) | the `Kit` units fix above | **376/0** |
| TextFit | 579/10 (T6 at every size) | the `Kit` fixes; the check audited the HUD in the same frame as `setPower` (patches place a frame later): `task.wait(0.25)` (FX-B's row) | **589/0** at 874x402, 640x300, 1280x720, 1920x1080 |
| ScreensFight | 490/8 | (1) the `Kit` fixes (F8 tablet). (2) **F11: a toast sat over the clock** (toasts at y 140, clock plate 132..164): `Ui/Toasts.place` used a fixed 90 + clock room; it now reads the drawn clock plate's bottom + 6 (FX-B) | **498/0** |
| ContractM5 | 55/1 | F8 expected 5 `FightEvents.NAMES`; W5-FIX-A added `timeWarn`, `timeUrgent`, `timeUp` (expected change, row says 8) | **56/0** |
| ScreensZoneCard | 328/72 (Z6) | audit read the card in the frame it was built (patches place a frame later): `task.wait(0.2)` (check) | **PASS** (400/0) |
| ScreensTutorial | "1/0" in the gate tally | its total line is `N PASS, M FAIL`, which the gate parser does not read (counts 1); run alone | **6070/0** |
| Assets | 1/1 | **known publish blocker** (manager-todo 2c): the 58 user-owned meshes / textures (W3 re-import not done) | FAIL (manager) |
| Repo scans (`tools/gate_scans.py`, + `check_analytics` added to it) | guard 172/0, skin 0 hits, labels 0, streaming 0, nosteal 0, assets 280/280, analytics 0 problems | | PASS 7/7 |

## 3. Play: the full list (stand-in store + AgentGuard; GateAuto, a new session at every `fresh` call, budget 240 s so no session
reaches the new 5-minute Rare Rush; key `g5-<n>` in HFB_Studio_GateLog)
| Batch (session) | Result |
|---|---|
| g5-1..3: CoreLoop a **18/3 (gate set-up: `HFB_WorldLog`, `HFB_WorldHubLog` left by my edit-mode World / WorldHub runs; the arm step now clears every `HFB_*Log`) -> re-run below**, b 36/0, Refusals a 19/0 b 32/0, BurstValues a 32/0 b 29/0, NoDelay 10/0, Punch2 a/b/c 2/0, Bag 22/0 11/0, Zones a 9/0 c 6/0, Hazards a 28/0 **b 25/1** c 9/0, WalkSpeed 11/0, Base 37/0 15/0, Upgrades 18/0, Offline 20/0 9/0, Rebirth 19/0 7/0 8/0, Policy 16/0, Robux a 53/0 b 10/0 **c 15/3 (known order effect after Upgrades)**, Spin 21/0 | see fixes |
| g5-4..10: FirstSession 13/0, **Saving a 59/1 (known: ForceSave after FirstSession)**, b 20/0, c 24/0, d 42/0, SkinCheck3/save 5/0, MovesM2Real 53/28/28/28 /0, FrogMoves 15/0, Curves/a 5/0, FightCamera a/b/a2/b2 10/0 each, Roam a 30/0 b 12/0 c 34/0, Pets a-d 24/28/17/8 /0, Huss a 30/0 b 23/0 c 22/0 d 17/0 e 6/0 e2 6/0, Training 22/24/14 /0, MovesM3 179/179/13 /0, Events a **19/0 (+3 rows: FIRST_S 300)** **s 5/1, s2 8/2 (known: after MovesM3 under load)**, b 24/0, c 17/0, d 9/0, e 12/0 | see re-runs |
| g5-11..18: E2E all 20/0 m4a 14/0 m4b 9/0, SyncTest 60/30/15 2/0 each, MigrateV3/savingC 9/0, **FightBack a 16/0 (+1 lagAllow), b 14/0, c 24/0, c2 18/0 (+2 SF1 rows), d 18/0, e 18/0** | PASS |
| g5-19..26: **FightClock p 9/0, a 8/0, b 5/0, c 6/0 -> 7/0, d 6/0 -> 7/0, n 4/4 -> 8/0** | PASS after the check fix below |
| g5-27: **FightBackClient/a 26/4 (phase b's hit, the G1-G3 flaky row)**, Zones/e 13/0, Events/r 8/0, Curves/m5 27/0, FightBackFx z1z2 158/0 **z3z4 156/2 (known order effect)** z5z6 158/0 z1t0 142/0 | see re-runs |
Fixes in this table (all check-side):
- **FightClock c3, d (normal fight) and n 2-4 never ran**: after a fight ends (any end, `run` included) the next `Fight.begin` on that boss is
  refused `closed` for a moment (the boss's own cooldown, unchanged M2 behaviour); the check's `startFight` then returned nil and the row
  inside `if f then` silently did not run (c showed 6 rows, d 6, n failed with no detail). `startFight` now waits for a free start (the
  refusal is printed: `closed x4` in n) and a fight that never starts is a FAIL row (W5-FIX-A's check).
- Hazards/b "not grabbed": the check waited 6.5 s for the 5 s grace; `Carry.GRAB_S` is 8 now: waits `GRAB_S + 1.5` (W5-FIX-A's change, check).
**The fight clock measured (FightClock, stand-in profile, real Fight/Punch):** r 20 tapping every wind-up: **loss `time` at 30.015 s, 0
hearts**, a Start 2.6 s later `closed`; r 1 perfect: **win 1.51 s** (designer 2.2 s at Speed 1); r 4 perfect: **win 4.07 s** (designer 17.9 s
at Speed 1, Power 25; the stand-in's Speed and Strength upgrades shorten it: same direction, inside the clock); c1 a three received at
endsAt - 0.052 wins at endsAt + 0.367 (no time loss); c2 an up at endsAt + 0.05 refused, loss `time`, no beat; c3 a strike resolving past
endsAt: loss at 3.001 s, 0 hearts; tutorial fight endsAt nil, still running 4 s into a 3 s clock; normal 30, Titan 30; newcomer ramp
wind-ups 1.60 / 1.47 / 1.33 / 1.20 on the fair band (+0.40 / +0.27 / +0.13 / 0), the tutorial's 1.20.

| Batch (session) | Result |
|---|---|
| g5-28: **Fairness/w1 9/0** (722 s; all seven conditions: red line at 60 / 30 / 15 fps with and without SendLag 200/300 + PingOverride 0.30, and the reacting player: the attacks in all six bands resolved). Fairness/four not run: its four conditions are a subset of w1's | PASS; the per-band counter shares (`FAIR` lines) were not kept by GateAuto's filter, so the ">= 4/5" reading is UNVERIFIED (the check asserts "resolved", not the share) |
| g5-29..31 re-runs alone: Robux/c 18/0, Saving/a 60/0, Hazards/b 26/0 (after the GRAB_S fix), CoreLoop/a 20/0 (first in its session), Events/s 6/0, s2 10/0, FightBackClient/a 30/0, FightBackFx/z3z4 158/0 | PASS (order effects, as G2/G3) |
| g5-32..38: E2EM5/all 24/0, Rewards a 36/0 b 16/0 c 30/0 d 18/0 e 12/0, Tutorial a 18/0 b 12/0 c 9/0 **d 18/1 -> 19/0** (d1 the hazard hint is read in a 1 s window after the first leg: flaky once, passed on the re-run; the +2 SF3 rows pass), e 9/0, f 6/0, g 5/0, h 5/0, i 6/0, **j 10/0 (new)**, Analytics a 31/0 b 13/0 | PASS |
| g5-39: E2EG3/all 22/0 (analytics through the seam: every name once, 0 duplicates, 0 errors) | PASS |
| g5-40/41: **E2EG5/all (new, step 3) 8/4 -> 13/0** | PASS after the check fixes (below) |
| g5-42..46: SkinCheck3/save 5/0 then (armed stub) CoreLoop/a stub **19/1** -> 20/0, CoreLoop/b stub 36/0, SkinCheck3/load 7/0 | PASS (the stub CoreLoop/a failure: E2EG5 had left a placed boss on the stand-in, and CoreLoop/a's ClockOffset step saw its pad cash move; E2EG5 now wipes the stand-in at its end) |
| PlayStop (S15's Play-stop save) | **NOT RUN, by the standing rule**: it writes Power into the test player's normal Studio record (`HFB_Studio_Players`, the manager's profile) and needs it live; the AgentGuard makes the join a temp profile. UNVERIFIED (last PASS M2) |
E2EG5's first run (check-side): the client's AutoRelease, set before the server started the fight, presses Huss in the ring and starts
the fight itself first (`running`): it is now set after `Fight.begin`. The first rush is scheduled at the first arrival, so an
`EventTimes rushFirst` set later does not move it; the row now reads this server's `clockStart` (firstRushIn 300) and shortens the
interval (`rushEvery 2`), which Events.step applies from now.

## 4. End to end on a fresh stand-in profile, for real
**The tutorial (TutorialLive walk: the real client, a fresh in-memory profile, SaveOff + AgentGuard; Studio window 1367 x 478 plus the
874x402 / 640x300 overlay overrides).** First run **255/5**, then the fixes below, then **287/0**, **287/1** (the Z mechanism row, reworded:
the teleport into the ring makes the server see an inward crossing on some runs only) and the next-goal row added (PASS). Skip run **11/0**.
| T1 | T2 | T3 | T4 | T5 | T6 | T7/T8 | T9 | T10 | T11 | T12 | T13 | T14 | done |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1.0 | 8.7 | 11.7 | 16.0 | 23.5 | 27.1 | 30.1 | 62.6 | 64.6 | 66.4 | 71.8 | 83.1 | 88.2 | **89.3 s** |
- **Cross-system bug found here: T12 never completed** ("still on 12": 254/6 and 255/5). A server spy saw Advance 12 refused `noScreen` and
  **no `Profile.ScreenOpened` at all**: `Ui/Upgrades.open` read `S.fresh` after `modal.open`, and the Upgrades `build` (UF-2's row stagger)
  clears it, so the open was never sent. W5-FIX-A's SF3 rule (T12 needs the server to hear that open) then blocked every new player at T12;
  the same read also meant the Upgrade and Rebirth funnels' "Opened" never fired (AN-1). Fixed in `Ui/Upgrades` and `Ui/Rebirth` (TEAM CALL
  M5-G5-1). After it: T12 done 11 s after it began, the walk 287/0.
- Probe timing after W5-FIX-A: T4 ends 2 s after the goal when standing still (the probe now sets Power 0 to read it), T7 lasts 0.2 s (read at
  once or skipped with an INFO).
- Every step: nothing else open, no layer over the tutorial, the hole clear and on its target (T6 boss hole worst 0.0 px over 10 frames), the
  arrow on its hole and off the avatar; the zone 1 card met at T5 dropped (not queued, not replayed after: friction F5); after CLAIM the reward
  card goes, Rewards opens, the queue empties, **the next-goal toast shows once**.
- T1 -> done 89 s scripted (three legs path-walked; T8's carry home took 28 s), inside the 2:30 cap; a human run is the orchestrator's look.
**After the tutorial (E2EG3 22/0 and the new E2EG5 13/0, each a fresh session on the wiped stand-in; E2EM5 24/0):**
- the "next goal" toast: TutorialLive E row (above). Reach 25 Power: `SetPower 25` (E2EG5; the bag's own Power curve is CoreLoop / Bag).
- **The first real frog fight (Chomp Frog, Power 25, r 1.00, band fair):** newcomer fight 1 -> wind-up **1.60 s = 1.20 + 0.40**, clock 30 s,
  **won by hold-and-release (the client's 'react' releases) at 4.5 s with 2 counters and 0 hearts lost** (designer: r 1 hold60 2.2 s, perfect 2.2 s;
  the newcomer wind-up and two wind-ups waited for make it longer).
- **Tap-only at 4x (r 4.0, band impossible): loss reason `time` at 30.01 s, 0 hearts, the boss on 5%** (designer: tap at r 4 = time loss, 44 s with
  no clock). Analytics FightEnd results: run 1, win 1, **time 1** (P4).
- **A heart lost to a strike**: the client held through the first slot's strike: hearts 3 -> 2, why `hit`.
- Capture and respawn: E2EG3 N6 (a rolling roamer won, captured, a new roll >= 5.6 s later) and E2EM5 (respawn 85 studs off).
- Zone cards: E2EG3 N3 (zones 1-3: a card in each, none out); Zones/e 13/0.
- **Carry through hazards 3, 2, 1**: a zone 3 boss carried from the zone 3 room home and placed (0 hits on this run; Hazards a-c and HazardWay
  cover a hit, the drop and the grab).
- Place, income: E2EG3 N5 (placed, 60 s collected over the pad). Two upgrades by the client's button payload, cash once each: E2EG3 N1 (the
  celebration "once each" is the client's: UiFun 114/0 in edit mode, on the look list).
- Daily claim: E2EG3 N2; Rewards cards: ScreensRewards 184/0, Rewards a-e. Pets none / the follow limit / none: E2EG3 N8.
- **First Rare Rush at 5 minutes**: this server's clockStart scheduled the first rush 300 s after the first arrival; shortened (rushEvery 2)
  it started on its own (E2EG5 X5). A Titan with the event arrow: EGProbe (EventGuideProbe on the stand-in, done profile) **8/0, e8 included**
  (W5-FIX-A's banner fix); FightClock/d (the Titan's 30 s clock).
- Rebirth dry-run on the stand-in only: E2EG3 N9. Rejoin: E2EG3 N10 (rebirths, Power, cash, upgrades, daily day saved; still the stand-in store).
- Analytics once each through the seam: E2EG3 (every name once, 0 duplicate onboarding steps, 0 errors), E2EG5 X6.
**Walk times (H6, ZoneWalk at WalkSpeed 24 on the lane):** one zone 8.8 / 8.6 / 8.8 / 8.9 / 8.8 / 8.5 s (design 8.3 s: +2% to +7%); hub gate ->
zone 6's far wall 52.4 s (design 52.3 s to zone 6's middle). Within 10%. (ZoneWalk {4,5,6} started at the hub exit and ran out of its 30 s
first leg: it now starts at the first listed zone's gate. A stall in an earlier run was GateAuto re-running the last batch in the same
session: see the end state.)

## 5. Performance on the phone profile (PerfZones + PerfStream, FxQuality 1, pets phone; Studio PC rendering the 1367 x 478 window)
| Place | Triangles in view mean / max (<= 300k) | Draw calls (<= 150) | Shadow calls (<= 120) | Client script ms/frame | Loaded parts (<= 6,000) |
|---|---|---|---|---|---|
| Hub centre | 34.5k / 37.6k | 34 / 38 | 10 / 21 | 0.58 | **5,851** at 448 (6,119 at 512) |
| Hub gate (down the lane) | 46.2k / 46.3k | 40 / 42 | 32 | 0.81 | **6,142 at 448 (FAIL by 142)**; 6,336 at 512 |
| Zone 1 / 2 / 3 mid | 39.0k / 50.6k / 57.2k | 34 / 42 / 50 | 70 / 45 / 65 (max 77) | 0.88 / 0.78 / 0.91 | 6,560 / - / 7,519 (Studio PC never streamed the hub out) |
| Zone 4 / 5 / 6 mid | 55.4k / 68.0k / 63.8k | 34 / 33 / 30 | 62 / 45 / 43 | 1.07 / 0.76 / 0.64 | - / - / 3,294 |
| Zone 1, two rolling roamers forced tier 5/6 | 72.1k / 74.5k | 61 / 64 | 68 / 74 | 0.95 | |
| 8 players' pets at the hub | 60.2k / 73.1k | 52 / 59 | 48 / 56 | 0.88 | |
| Tutorial overlay (T3) | 37.2k | 28 | 49 / 57 | 0.66 (Tutorial 0.26) | UI 2D draw calls 75 |
| 300 s walk hub -> zone 6 -> hub | 48-68k mean, **max 105k** | max 63 | **max 109** | 0.71-0.78 | ws instances 7,641 -> 7,173; **memory 5,995 -> 5,972 MB (flat, the Studio process)** |
| Server | systems 0.066-0.083 ms/frame (Hazards, Income, Roam, Tutorial, Carry, Events, Punch), heartbeat 16.67 ms | | | | |
**Pop-in at the gates (W5-FIX-A Nonatomic):** standing IN gate n the next zone is already whole at both radii (448: gate 2 -> zone 2 748/748
and zone 3 748/748; gate 4 -> zones 4 and 5 whole, zone 6 468/765; gate 5 -> zone 6 765/765; gate 6 -> zone 6 whole): **no pop-in risk at a
gate**. Zone part counts in edit mode: 708 / 748 / 748 / 717 / 757 / 765; the whole place 8,641 parts (<= 11,000).
Not re-measured here (PERF-1's numbers stand, no file that drives them changed): the world-only split (the `_world` windows read the same as
with bosses this run: the probe's boss detach did not take; PERF-1's PerfDiag split 5-10k world in a zone stands), roam bytes (90-370 B/s)
and `Fight.Attack` bytes. The Titan window had no Titan (`titan missing`: the listener's spawn did not happen this run).
**Budget results:** triangles PASS (max 105k walking), draw calls PASS (max 64), shadow calls PASS (max 109 walking), script time PASS (max
1.07 ms), memory flat, **loaded parts: hub centre PASS (5,851), hub gate FAIL (6,142)** after the radius 512 -> 448 lever (TEAM CALL M5-G5-2).
The last 142: PERF-2 (the review line's 78 parts go at M6; the hub's own 4,199 is the rest). UNVERIFIED (two-device list): a real phone's
FPS, memory, heat; whether a phone streams out at 448.

## 6. The M5 gate table (Gate `summary5`, from every GATE row of this run; HFB_GateRows built from the play log + the edit / scan rows)
**27 PASS, 2 FAIL, 3 UNVERIFIED of 32** (with H28 read by hand below: 28 PASS, 2 FAIL, 2 UNVERIFIED).
| Row | Status | Detail |
|---|---|---|
| H1 fight-back server + clock + SF1 + ramp | PASS | FightBack a 16 b 14 c 24 c2 18 d 18 e 18 /0, FightClock p 9 a 8 b 5 c 7 d 7 n 8 /0, Fairness/w1 9/0 |
| H2 fight-back client | PASS (look UNVERIFIED: V1) | FightBackClient 30/0, SyncTest 60/30/15 2/0, ScreensFight 498/0, FightCamera a/b/a2/b2 10/0 |
| H3 moves | PASS | MovesM3 179/179/13, FightBackFx 158/158/158/142 + edit 120, BossFx 105 |
| H4 zones | PASS | World 39/0 (Regions Nonatomic) |
| H5 roam | PASS | Roam a-c, Zones a/e, Events a/s/s2/r, E2EM5 24/0 |
| H6 walk times, hazards | PASS | ZoneWalk legs 8.5-8.9 s (design 8.3, <= +7%), hub gate -> zone 6 52.4 s; HazardWay 32/0, Plots8 20/0 |
| H7 bag boss | PASS | BagBoss 46/0, StandIns 12/0, CheckSkin 13/0, FightBackFx z1t0 142/0 |
| H8 voxel arrow | PASS | FirstSession 13/0, TutorialLive walk 288/0, ScreensTutorial 6070/0, EGProbe 8/0 (e8 now PASS) |
| H9-H11 daily, group, invite | PASS (published parts UNVERIFIED) | Rewards a 36 b 16 c 30 d 18 /0 |
| H12 Rewards screen | PASS | ScreensRewards 184/0, Rewards/e 12/0 |
| H13 alerts | PASS | ScreensW5 166/0 (W7), TextFit 589/0, HudViews 287/0 |
| H14 zone pop-up | PASS | ScreensZoneCard 400/0, Zones/e 13/0, TutorialLive Z/E rows (dropped in the tutorial, not replayed) |
| H15 tutorial server | PASS | Tutorial a 18 b 12 c 9 d 19 e 9 f 6 g 5 h 5 i 6 j 10 /0 |
| H16 tutorial client | PASS | ScreensTutorial 6070/0, TutorialLive walk 288/0 + skip 11/0 |
| H17 end to end M5 | PASS | E2EM5 24/0, E2EG3 22/0, E2EG5 13/0, TutorialLive walk; the manager's profile verified equal to the backup |
| H18 analytics | PASS (dashboard UNVERIFIED) | Analytics a 31 b 13 /0, check_analytics 0 problems, FightEnd `time` (E2EG5 X6) |
| H19 fun UI | PASS | UiFun 114/0 (+1 UNVERIFIED open-pop row), TextFit 589/0, UiLook 376/0, UiKit 505/0, ScreensW5 166/0 |
| H20 upgrades in one place | PASS | ScreensUp 2301/0, ScreensA 2125/0 |
| H21 pets | PASS | Pets a-d 24/28/17/8, ScreensPets 415/0, ScreensW5 W2 |
| H22 tags and auras | PASS (the 20 s look UNVERIFIED: V2, V3) | BossFx 105/0 |
| H23 world fill | PASS | World 39/0, WorldHub 13/0 |
| H24 hazards 2-6 | PASS | Hazards a 28 b 26 c 9 /0, HazardWay 32/0, E2EG5 X4 (carry through 3, 2, 1) |
| H25 sound | PASS (the listen UNVERIFIED: V15) | AudioM4 62/0, AudioM5 47/0 |
| **H26 assets** | **FAIL** | Assets: the 58 user-owned meshes and textures (manager-todo 2c; publish blocker, the manager's choice: re-import or leave) |
| **H27 performance** | **FAIL** | loaded parts at the hub gate 6,142 > 6,000 (radius 448); every other line PASS (section 5). Owner PERF-2 |
| H28 M1-M4 rows | PASS (by hand) | summary 22 PASS / 0 FAIL / 2 UNVERIFIED (S15 PlayStop not run by the standing rule, S24 P7 on-screen), summary3 19/0/3 (G10, G21, G22: paper / on-screen rows), summary4 9/1/4 (F12 = H26's assets; F2, F5, F6, F11 blocking texts, F2/F6 stale since the sounds were uploaded: AudioM4/M5 pass). No M1-M4 row newly failing |
| H29 skin check | PASS | CheckSkin 13/0, check_skin 0 hits, SkinCheck3 save 5/0 load 7/0, CoreLoop a stub 20/0 b stub 36/0 |
| H30 policy | PASS | Policy/a 16/0; strings: no countdown, struck price or sale word; "Hurry! Beat it before time runs out!" is the fight clock's line (a game timer, not a purchase); group / invite texts plain; the rebirth confirm in RESETS / YOU KEEP form |
| H31 quality files | UNVERIFIED | exploit review: 0 must-fix, SF1-SF3 FIXED (its new Fixes section); Look review MUST M1-M5 fixed in code, scripted rows ticked, the look on screen open; friction S #1-#8 ticked; **no `/audit` file (`audits/m5-au1-audit.md`) exists** |
| H32 section 13 | UNVERIFIED | `verification/m5-perf2.md` is PERF-2's, after this gate |

## End state (READY FOR THE MANAGER, not saved)
- Play stopped (`get_studio_mode` = stop). Gate `cleanup` PASS (TmpChecks, TmpChecksData, TmpChecksTraining, every gate probe); removed by
  hand: ServerScriptService.HFB_GateAuto and HFB_G5Spy (my T12 spy), ServerStorage HFB_G5ZW / HFB_G5EG / HFB_G5Wipe, the EGProbe, the
  ClientLog probe, the TutorialLive probe + listener + RemoteEvent + log folder, the Perf probe + listener (Perf136 remove, then a sync:
  no script left patched); DataStore keys GateLog g5-1..47 and g5-spy, the TutorialLive log, the Perf key. **Workspace attributes: only
  `HussForBosses`** (HFB_AgentGuard cleared last, after ProfileGuard verify; `ScreensFightRun`, a non-HFB leftover of ScreensFight, cleared).
  StarterGui empty. Camera type Fixed (Studio's edit default). Left by design: HFB_Clips and the boss review line (7 bosses, GoPad and
  ReturnPad, hold 1.2 s).
- **The manager's profile: ProfileGuard verify tag g5 PASS, live equals the backup: v4 Power 636.7, cash $1,918, 1 boss (z1_t2 spot 1),
  leftAt unchanged (1795943711.5) through about 60 play sessions.**
- The place holds the synced code (every fix above), the rebuilt world, StreamingTargetRadius **448**, StreamOutBehavior Opportunistic,
  Regions Nonatomic. **NOT saved.** Lock released 11:46 PST. No background loop. Scans 7/7 clean (guard 173/0). Nothing committed.
- Session hygiene found here: GateAuto clears `HFB_GateAuto` in the play copy only, so every later play session re-ran the last batch until
  I cleared it in edit mode (it is why one ZoneWalk stalled and why some TutorialLive sessions also ran a StandIn in the background; the
  walks still passed, and the final walk 288/0 ran clean).

## On-screen list for the orchestrator (phone emulator 874 x 402, then 640 x 300; `computer` then `studio`; UNVERIFIED until looked at)
1. **Tutorial start to finish** (`HFB_SaveOff`, `HFB_TutorialReset`), timed (scripted 89 s): T2/T3 walk off the pad -> "Walk to your punching bag",
   the bag arrow and the hole on the bag (P2); T4 shows ~2 s once the goal is met standing still; T6 the counter; **T12 completes after opening
   Upgrades** (the G5 fix); after CLAIM and Rewards closed: **the green next-goal toast once**, and **no zone 1 card replayed**.
2. **Studs vs text** at both phone sizes and 1920 x 1080 (the G5 units fix): HUD numbers, tile words, Upgrades / Rebirth / Rewards / Shop titles
   and button words on clean blocks of their own fill, studs all round; no oversized patches on desktop.
3. **The fight clock** (`HFB_SetPower 10`, `HFB_FightTimeS 14`, a Chomp Frog): blue -> orange at 10 -> red at 5, TIME! and the toast **below the
   clock** (the G5 Toasts fix), nowhere near the Huss button or the hold bar; the tutorial's Brute fight has no clock.
4. **Walk hub -> zone 6 -> hub at radius 448**: any pop of walls, landmarks or gate crowns as zones stream (scripted: the next zone is whole at
   every gate); look down the lane from the hub gate (zone 2's far wall must show).
5. A Titan (`HFB_EventStart titan,zone=2,creature=z2_t2,now=1`): the event arrow to zone 2; tap the small banner (e8 is scripted now).
6. The rest of the gate's V1-V15 as listed in `m5-gate.md` (fight wind-up / COUNTER!, auras and tags 20 s, zone card in/out, daily claim,
   group/invite cards, Pets portraits and icon, "!" badges, hazards 2-6, sounds).
Hooks: `HFB_SaveOff`, `HFB_TutorialReset`, `HFB_TutorialStep`, `HFB_SetPower`, `HFB_SetCash`, `HFB_FightTimeS`, `HFB_EventStart`, `HFB_DailyDay`,
`HFB_GroupMember`, `HFB_ZoneCardShow`, `HFB_FunShow`. Running any `studio/checks/` script arms `HFB_AgentGuard` for 30 min: clear it before the
manager plays.
