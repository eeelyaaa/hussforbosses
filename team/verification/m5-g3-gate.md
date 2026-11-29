# M5 wave 3 gate (G3) + PERF-1 measuring, scripter-g3 (opus), 2026-11-29
Spec: `requirements/m5-plan.md` rows G3 and PERF-1, `m5-gate.md`, `m5-w3-common.md`; the wave-3 evidence files (tutorial-live,
wf-world-fill, uf1/uf2 fun screens, an1 analytics, uploads-3). Norms from `m5-g2-gate.md`: stand-in store with HFB_AgentGuard
armed, one fresh session per batch, play calls stop near 60 s (long batches through GateAuto), report written as the gate runs.
Studio lock `scripter-g3` (acquired at the start). Repo: the game repo only. Nothing committed. Place NOT saved.
(Written as the gate runs.)

## 0. Patches and orchestrator decisions applied before the sync (owner in brackets)
- TUT-FIX P1 `checks/ContractM5` B5 (step 0 valid, -1 refused); P2 `Net.lua` Tutorial.Advance comment (step 0 = state request);
  P3 `Config.Tutorial.REQUEST_EVERY_S = 2`, `REQUEST_TRIES = 10`.
- AN-1 P1 `Net.lua` `Profile.ScreenOpened` c2s (`{ screen: string }`, rate 2; the server handler validates against
  `Config.Analytics.SCREENS`, Net's limiter bounds it); P2 `Ui/Upgrades.open` / `Ui/Rebirth.open` fire it on a fresh open only;
  P3 GateData `Analytics/a`, `Analytics/b`, Gate installs the `Analytics` module. ContractM5 C-row `Analytics.STUB == true` -> `false`
  (the expected flip AN-1 named).
- UF-2 P1 Names in both skins: `ui.fun` (16 keys), `ui.upgrades.sections` = punch/move/fight/cash, `ui.upgrades.nn` (9 tracks);
  P2 `TestHooks` FunShow doc + `test-hooks.md` (`upgrade|equip|grant|chip|ring|shop|revealspin`).
- **M5-G3-a (orchestrator, Neon)**: `FillKit.NEON_CAP = 40`; `BuildZones` trims each zone's fill Neon after the build: Landmark and
  HeroB parts kept first, then the parts nearest the lane centre; the rest get the plain stud recipe in the same colour.
  `checks/World` now FAILS a zone over 40 (was "reported, not capped", <= 80).
- **M5-G3-b (orchestrator, tutorial fight)**: `Tutorial.fightFloor(player)` = `Config.Tutorial.FIRST_FIGHT_FLOOR` (0.1) while the
  tutorial is at T5 / T6; `Fight.applyBeat` keeps a non-counter beat from taking the boss under 10 % of its health while the
  fight has no counter. The counter's own release (x COUNTER_MULT) can finish it. Outside the tutorial nothing changes.
  Chosen over "bring the first wind-up forward": the bar visibly stops at a sliver, the wind-up comes on its normal schedule
  (OPEN_LEAD_S after the burst, 2.0 s tutorial wind-up), and the counter is what wins: the lesson reads as cause and effect.
- **M5-G3-c (orchestrator, T4)**: T4 (powerGoal) completes only when the goal is met AND it has shown `POWER_GOAL_MIN_S` 1.5 s AND
  the player has walked `POWER_GOAL_WALK_STUDS` 8 closer to gate 1 since the goal was met (the later of the two). Added: a player
  who stands still moves on `POWER_GOAL_WALK_CAP_S` 6 s after the goal (T4 has no arrow to the gate; without it the step
  could hold forever).

## 1. Sync, syntax, rebuild, smoke (edit mode)
| Run | Result |
|---|---|
| Full sync + `loadstring` of every synced script | **173 / 173 compile** |
| `loadstring` of every `studio/` script over the sync (166 files) | **166 / 166 compile** |
| BuildHub, BuildPlots, BuildZones (Neon trim), BuildSkyline, SetStreamingModes, ApplyShadows | PASS, 0 failed each (hub 2,590 + planters 48; plots 1,280; zones 653 / 698 / 707 / 687 / 711 / 721; skyline 139) |
| BuildBags in WF's order (after BuildPlots, before SetStreamingModes) | 1 FAIL `Plots still Atomic`: BuildPlots rebuilds the plots non-Atomic and SetStreamingModes runs after. Re-run after SetStreamingModes: **PASS 0 failed**. Rebuild order note: BuildBags after SetStreamingModes (or re-run it) |
| SetupBosses 0 failed, SetupPets 0 FAIL lines, BuildReviewLine 0 failed (7 bosses) | PASS |
| CheckSkin **13/0**, World **39/0** (Neon after the trim: zones 1-6 = 2 / 4 / 8 / 8 / **40 / 40**), WorldHub **13/0** | PASS |
| Play start smoke (client log probe, SaveOff + AgentGuard) | **server 0 errors 0 warnings; client err 0 warn 0** (`[HFB] client up: skin=brickbrawl`; Roam 19 roamers, layout M5) |
Gate set-up note: running `CheckSkin.lua` directly (not through Gate, which passes `HFB_CheckSkinNoArm`) ARMS the skin check: it set
`HFB_ForceSkin = stub` and the first smoke came up `skin=stub` (13 stub warnings: no pet templates, no clips). Disarmed (attribute +
`ServerStorage.HFB_SkinCheck`), smoke re-run clean. The manager's profile before any play: ProfileGuard backup tag `g3`, live record
v4 **Power 636.7, cash $1,918, 1 boss**, leftAt 1795943711.5.

## 2. Edit-mode checks (Gate `edit`, background runner; first run, fix, after)
| Check | First run | Cause / fix (owner) | After |
|---|---|---|---|
| CheckSync 7/0, CheckSkin 13/0, Refusals/live 6/0, BoughtScan 2/0, HudViews 287/0, PerfectFloat 74/0, ScreensB 990/0, Plots8 20/0, HazardWay 32/0, StandIns 12/0, Feel 60/0, BossFx 105/0, ZoneLighting 32/0, UiKit 505/0, UiLook 346/0, ScreensUp 2301/0, AudioM4 62/0, ScreensEvent 356/0, ContractM5 **56/0** (B5 patched), FightBackFx 120/0, ScreensFight 402/0, AudioM5 47/0, ScreensRewards 180/0, ScreensZoneCard **328/0**, BagBoss 46/0 | PASS | | |
| ScreensA | 2120/5 | the bag hero's big number read `1.35`; the check (and A-2 3.6) want `x1.35`: `Ui/BagPanel` writes it through `Names.ui.fun.multFmt` (UF-2) | **2125/0** |
| ScreensC | 906/21 (then 5165/4) | (1) **Hud.destroy left a modal that was open still "open" and listening to the scale**: the next HUD's scale change rebuilt it into the new screen layer (a second, stale `Modal_Shop` with 8 cards; the check read it). `Ui/Hud.destroy` now marks every stacked modal closed and drops its scale listener (Hud). (2) a Grant refreshes the open shop: the check re-reads the frame after it (UF-1's check). (3) **a celebration card whose layer was destroyed held Kit's celebrate queue for good** (its timers check `card.Parent`): `Kit.setTopLayer` drops the old layer's active card and queue (Kit, minimal). Row now "drawn or queued" | **5169/0** |
| ScreensTutorial | 0/9 in the batch, 3362/8 alone | **ContractM5's F9 row registered `hussButton` -> 42 on the cached Ui/Tutorial and never restored it**, so every later check in the same sync saw the Huss button target as a number. ContractM5 registers a throwaway `contractProbe` instead (G1's check) | **6058/0** |
| UiFun | 107/8 | check set-up: Upgrades.open reads the HUD's cash (Counters), the check fed only Upgrades (A16 x2, the pulse, A7); `holdStart(os.clock())` is not the bar's clock (the hold "ran out" at once); the open-pop row read a panel rebuilt without its Open scale (edit mode only: now UNVERIFIED, on the look list); A14 reads every drawn OWNED tag (Pets below); the rebirth x2 count and the reveal card were the jammed celebrate queue (Kit fix above) (UF-2's check) | **113/2 -> see the last run below** |
| TextFit | 525/4 | **Pets: FOLLOWING (+ tick) / FOLLOW ME did not fit beside the OWNED tag** (73 px for 93 at 874x402, desktop; 52 / 80 for 115 at 640x300). `Ui/Pets`: where the button's word does not fit, the OWNED tag gives its room and the button spans the column (only an owned pet has FOLLOW / FOLLOWING; the green FOLLOWING has its tick) (UF-2). ScreensPets' owned-card row accepts the full-width button | **529/0 at 874x402, 640x300, 1280x720, 1920x1080** |
| ScreensPets | 410/5 (after the Pets fix) | the row above | **415/0** |
| Assets | 1/1 | known: the user-owned model ids (W3 re-import, main session) | known |
Also: `Ui/Upgrades` / `Ui/Rebirth` fire `Profile.ScreenOpened` in a `task.spawn` (a remote lookup never holds the open).
Last edit-mode runs after every fix (one sync): UiFun **114/0 + 1 UNVERIFIED** (the Upgrades open-pop row, edit mode only),
World 39/0, CheckSkin 13/0, ScreensC 5169/0, ScreensA 2125/0, ScreensTutorial 6058/0, ScreensPets 415/0, TextFit 529/0, ScreensUp 2301/0,
HudViews 287/0, UiLook 346/0, ScreensRewards 180/0, ContractM5 56/0.

## 3. Play: wave-3 checks and the full regression (stand-in store + AgentGuard; GateAuto sessions, a new session at every `fresh` call)
| Batch (session) | Result |
|---|---|
| CoreLoop a 20/0 b 36/0, Refusals a 19/0 b 32/0, BurstValues a 32/0 **b 29/0**, NoDelay 10/0, Punch2 a/b/c 2/0, Bag 22/0 11/0, Zones a 9/0 c 6/0, Hazards 28/0 26/0 9/0, WalkSpeed 11/0, Base 37/0 15/0, Upgrades 18/0, Offline 20/0 9/0, Rebirth 19/0 7/0 8/0, Policy 16/0, Robux a 53/0 b 10/0 **c 15/3 in the batch (known order effect after Upgrades) -> 18/0 alone**, Spin 21/0 | PASS |
| **FirstSession 10/3 -> 13/0**, **Saving a 59/1 (twice after FirstSession) -> 60/0 after E2EG3**, b 20/0, c 24/0, d 42/0, SkinCheck3/save 5/0, MovesM2Real 53/28/28/28 /0, FrogMoves 15/0, Curves/a 5/0, FightCamera a/b/a2/b2 10/0 each, Roam a 30/0 b 12/0 c 34/0, Pets a-d 24/28/17/8 /0 | PASS after fixes |
| Huss a 30/0 b 23/0 c 22/0 d 17/0 e 6/0 e2 6/0, Training 22/24/14 /0, MovesM3 179/179/13 /0, Events a 16/0 **s 5/1 s2 8/2 in the batch (after MovesM3; Studio loaded, MCP calls timing out) -> 6/0 and 10/0 alone**, b 24/0 c 17/0 d 9/0 e 12/0, E2E all 20/0 m4a 14/0 m4b 9/0, SyncTest 60/30/15 2/0 each, MigrateV3/savingC 9/0 | PASS |
| FightBack a 15/0 b 14/0 c 24/0 c2 14/0 d 18/0 e 18/0, **FightBackClient 26/4 (phase b's hit never raised; G2's flaky row) -> 30/0 alone**, Zones/e 13/0, Events/r 8/0, Curves/m5 27/0, FightBackFx z1z2 158/0 z3z4 158/0 z5z6 158/0 z1t0 142/0 | PASS |
| E2EM5/all **24/0**, Rewards a 36/0 b 16/0 c 30/0 d 18/0 e 12/0, **Tutorial a 17/1 -> 18/0**, b 12/0 (b9: T4 held, the walk toward gate 1), c 9/0, d 17/0, e 9/0, f 6/0, g 5/0, h 5/0, **Tutorial/i (new, M5-G3-b) 5/1 -> 6/0** | PASS after fixes |
| **Analytics a 31/0, b 13/0** (AN-1, first run ever); `tools/check_analytics.py` 0 problems | PASS |
| **E2EG3/all (new, step 3) 20/2 -> 22/0** | PASS |
| Stub list: CoreLoop/a stub 20/0, b stub 36/0; SkinCheck3/load 5/2 when 20 sessions ran after its save -> **save 5/0 then load 7/0** back to back | PASS (order) |
| Not run: Fairness/four and Fairness/w1 (8 + 14 min; the only fight-rule change is the tutorial floor, off outside T5/T6; Tutorial/i covers it) | |
Causes of the fixes in this table (all check-side; no system was wrong):
- FirstSession 2/6/7 and Tutorial a15: **Systems/Analytics (AN-1) logs each onboarding step once per player per server**; the play
  start's join had logged Joined / FirstHuss for the same player before the check's wipe. FirstSession, Tutorial's `freshAt` and a15
  call `Analytics.reset(p)` first (a wiped profile is a new player); a15 also allows for the log's 200 cap.
- Tutorial/i i2 first used a perfect release, which in the first slot lands inside the wind-up and counters (no floor needed: the
  lesson is not skipped); a quick tap (500 x one > the Brute's 100) before the wind-up is the case: **health 10 of 100 (floor 10),
  the fight went on, the counter's release then won it, T8**.
- E2EG3 N8: seven pets at once are refused `tooMany` (FOLLOW_MAX 3): the row asks for seven (refused), then the limit (3 follow),
  then none. N11: a funnel step counts once per funnel session; two buys with no screen opened in between are one Upgrade session.

## 4. End to end on a fresh stand-in profile
**The tutorial for real (TutorialLive walk, the real client, SaveOff + AgentGuard; Studio window 1367 x 478): 137/1, twice.**
Timeline from the client's `Tutorial.State` (both runs within 0.7 s of each other):
| T1 | T2 | T3 | T4 | T5 | T6 | T7/T8 | T9 | T10 | T11 | T12 | T13 | T14 | done |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1.6 | 5.9 | 8.9 | **13.1** | **19.4** | 22.8 (retry line 26.6) | 30.8 | 57.9 | 59.9 | 61.8 | 67.1 | 78.4 | 83.6 | **84.6 s** |
- **T4 now shows 6.3 s** (was 0.2 s): the scripted player stands at the bag after T3, so the 6 s "stood still" cap ended it; a player
  who walks toward the gate moves on at 1.5 s + 8 studs (Tutorial/b b9: held with the goal met, done after the walk).
- **T6 counter lesson guaranteed**: in both runs the probe's first counter missed (a strike landed, `counterRetry` line at 26.6 s);
  the Brute stayed in the fight (the floor) and the second wind-up's counter won it at 30.8 s. Before M5-G3-b a good release could end
  the fight before any wind-up (TUT-FIX: 1.2 s). Tutorial/i proves the floor itself (health 10 of 100, then the counter wins).
- T1 -> done 83 s scripted (three legs path-walked, T12-T14 at the client's own pacing). The design's ~1:40 with reading is inside
  the 2:30 cap. A human run is the orchestrator's look.
- **The 1 FAIL (both runs): T6 "hole on the boss within 4 px": centre 4.2 / 4.6 px** (hole (631,146)-(860,410) vs the boss box
  (633,145)-(866,410)): the hole trails the wind-up pose of an animated boss by 5-7 px at its right edge (TUT-FIX measured 1.8 px on a
  run whose first counter landed). Over the 4 px line by under 1 px; routed to T-2 (follow the boss box at render, or tolerance on an
  animated target). Skip run: **6/0**.
**The loop after the tutorial, fun layer on (new check E2EG3, one fresh session): 22/0.**
N1 Run Speed + Carry Speed bought by the client's button payload (cash once each), N2 daily day 1 claimed, N3 zones 1, 2, 3: a card
on the way in each (first), none on the way out, N4 the Bag Brute countered and won, N5 carried home past the log, placed, 60 s of
income collected over the pad, N6 a rolling roamer won, captured, a new roll 6.0 s later, N7 a Titan in zone 2, N8 pets none -> seven
asked = `tooMany` -> the limit (3) following -> none, N9 rebirth on the stand-in (rebirths 1, Power reset), N10 leave + rejoin: all
saved, still the stand-in store. **Analytics through the seam for the whole session** (published mode, recorder sender):
`C:BossCaptured=2 C:DailyClaimed=1 C:FightEnd=2 C:SessionEnd=1 E:daily_d1=1 E:pad_collect=1 E:rebirth_reset=1 E:upg_carry=1
E:upg_walk=1 F:Rebirth.Eligible=1 F:Rebirth.Rebirthed=1 F:Rewards.DailyClaimed=1 F:Trip.BossPlaced=1 F:Trip.EnteredZone=2
F:Trip.FightStarted=2 F:Trip.FightWon=2 F:Trip.LeftBase=2 F:Trip.PastHazard=1 F:Upgrade.Bought=1` + 8 onboarding steps once each;
0 duplicates, 0 module errors. The "celebration fires once each" half is the client's (UiFun's buy-moment rows 113/0 in edit mode
read one moment per Result); on the look list. E2EM5/all 24/0 covers the counter / capture / respawn / pet / Titan far-half rows again.
**Event arrow (EV-1, EventGuideProbe on a done stand-in): e1-e7 PASS; e8 FAIL** (the small banner's button is watched): the probe
injects its events through the module's seams, the real EventBanner never draws its small banner (`ebp pad=nobanner`), so there is no
button to watch. Routed to EV-1 (drive a real Events.State, or read it on screen). On a fresh (tutorial) profile e1-e3 read
`tutorial/bag`: the tutorial's rank-100 arrow wins, as designed.

## 5. PERF-1 (phone profile: FxQuality 1, pets phone; the real 1367 x 478 Studio window rendering; Studio PC, not a phone)
New probes: `checks/PerfZones.client.lua` (per place, camera Scriptable at eye height, 4 s window, mean / max of every frame),
`checks/PerfDiag.client.lua` (what drives the triangles: one group at a time made Transparency 1 on the client only),
`checks/PerfStream.client.lua` (parts loaded on the client per place); `Perf136Srv` (+ a Studio-only `HOOK` line) is the listener,
its Titan is up in zone 1 for the whole run. Streaming radius 1,024 for the first two, then 512 (below).
| Place | Triangles in view (mean / max) vs 300k | Draw calls vs 150 | Shadow calls vs 120 | Client script ms/frame vs 2 | Loaded parts vs 6,000 |
|---|---|---|---|---|---|
| Hub centre (towards the gate) | 36k / 43k | 29-37 | 10 | 0.53-0.57 | **7,980 (1,024) -> 6,516 (512)** |
| Hub gate (down the lane) | 51k / 56k | 36-42 | 32 | 0.72 | 8,757 |
| Zone 1 mid, 4 bosses + the Titan aura | 58k / 59k | 51 / 59 | 54 / 61 | 0.96 | 8,770 -> 7,268 |
| Zone 1, the 2 rolling roamers forced tier 5 / 6 (G2's line) | **75k / 80k (G2: 124k)** | 55 | 83 | 0.87 | |
| Zone 2 / 3 / 4 mid (7 / 6 / 6 bosses) | 62k / 62k / 56k | 34-40 | 44-62 | 0.78-0.90 | 8,780; zone 3 at 512: 8,775 |
| Zone 5 mid (6 bosses) | 75k | 26 | 43 | 0.85 | 8,783 |
| Zone 6 mid (6 bosses) | 56k / 60k | 30 | 59 | 0.73 | 8,784 -> **4,063** |
| 8 players' pets at the hub (16 followers drawn) | 72k | 62 | 48 / 56 | 0.75 | 8,805 |
| Tutorial overlay up (T3, two holes) | 52k | 41 | 46 | 0.72 (Controllers/Tutorial HB 0.23) | |
| 300 s walk hub -> zone 6 -> hub (10 samples) | 54-64k mean, **max 91k** | max 64 | **max 101** | 0.75-0.80 | memory flat (5,324-5,360 MB Studio process), instances 69.2k-69.5k flat, ws instances 10.1k-10.3k |
**What drives the triangles in view (PerfDiag, group hidden, its share of the scene):**
- Zone 1 (53k): **bosses + their client fx (auras, tags) 21.4k**, walls + floor + lane + gates 6.2k, all six zones' fill (props,
  toppers, hangers, niches, bands, floor fill, landmarks, shoulders) **3.0k**, mountains / skyline / hub under 2.5k each (noise),
  the rest 27k (the avatar, the Titan's pad and the hazards and the terrain sky and water: not split).
- Zone 5 (75k): **bosses + fx 53.8k**, fill 2.4k, walls etc. 2.8k.
- So the world-only triangles in a zone room are about **10k (zone 1) and 5-8k (zone 5)**, far under 45k; the hub's world is
  36-43k (no bosses in view) under 60k. **Zone 1's 124k at G2 was the bosses**: four forced tier 5 / 6 roamers with auras; now two
  rolling roamers forced = 75-80k, natural zone 1 = 58k. The fill is not a lever (3k for the whole lane).
- Server: systems 0.064-0.073 ms/frame; roam traffic per player 90-370 B/s (Zones.Roam), Roam.simulate 120 s = 20.4 KB (170 B/s) vs 1 KB/s.
- UI: HUD 698-732 GUI instances, UI 2D draw calls 64-88 (max 129 with the Rewards auto-open on join).
**Budget results:** triangles in view PASS everywhere (max 91k walking); world triangles PASS (hub 43k, zones 5-10k); draw calls
PASS (max 64); shadow calls PASS (max 101 walking, 83 in the forced zone 1); script time PASS (max 0.96 ms); roam bytes PASS.
**Loaded parts FAIL at 1,024** (the client held the whole world, 8.0k at the hub and 8.8k in every zone): per the plan's rule
(512 if the hub passes 6,000) **StreamingTargetRadius 512 is set in `SetStreamingModes.lua`** (TEAM CALL M5-G3-f; the skyline and
boss models stay Persistent, the zone Regions Atomic). At 512: zone 6 4,063, zone 1 7,268, the hub **6,516: still over by 516**
(Hub 2,638 + Plots 1,344 + 2,211 of zones 1-3 near the gate; parts streamed in stay until memory pressure, so zone 3 still read
8,775 after walking there). Not fixed here (no named lever left): FX-3 / PERF-2 choose between `StreamOutBehavior = Opportunistic`,
a smaller radius, or cutting the hub's own 2,638 + 1,344 (the hub alone is two thirds of the budget).
UNVERIFIED (real phone, the two-device list): FPS, memory and heat at the hub, in zone 5 (75k, 6 bosses with auras) and with 8
players; the pop at each gate at radius 512 (an on-screen look: walk hub -> zone 6, watch the landmarks and the walls over the
gates appear); whether a phone streams out at 512 (Studio PC never did).

- **M5-G3-f (PERF-1)**: StreamingTargetRadius 512 (SetStreamingModes), per the plan's rule; the hub still holds 6,516 parts.

## 6. Still failing / not closed
| Row | Owner |
|---|---|
| Loaded parts at the hub 6,516 > 6,000 at radius 512 (8,0k at 1,024); parts never streamed out on Studio PC | FX-3 / PERF-2 (StreamOutBehavior, radius, or the hub's own 4k) |
| TutorialLive T6 hole 4.2 / 4.6 px off an animated boss (4 px line), twice | T-2 |
| EventGuideProbe e8 (banner button watched): no real banner during the probe's seamed events | EV-1 |
| UiFun: the Upgrades open pop read in edit mode only (UNVERIFIED; look on screen whether it is cut short) | UF-2 / the look |
| Assets: the user-owned model ids (W3 re-import) | main session |
| Flaky / order rows (PASS alone): FightBackClient phase b, Robux/c after Upgrades, Events/s and s2 under load, Saving/a ForceSave after FirstSession, SkinCheck3/load when sessions run between save and load | known |
| Not run: Fairness/four, Fairness/w1 | G4 if the fight rules change |
| Not built: the `mult` x2 icon (F13), the Rewards boost chip (RU-1) | UF-1 / RU-1 |

## End state
- Play stopped (`get_studio_mode` = stop). Gate cleanup PASS (TmpChecks, TmpChecksTraining, all probes); removed by hand:
  ServerScriptService.HFB_GateAuto, ServerStorage G3Rows / G3Diag, the TutorialLive probe + listener + RemoteEvent, the EventGuide
  probe, the Perf probe + listener (Perf136 remove) and a sync after it (no script left patched); the GateLog g3-* keys, the
  TutorialLive log key, the Perf key. **Workspace attributes: only `HussForBosses`** (0 `HFB_`, HFB_AgentGuard cleared). StarterGui empty.
- **The manager's profile: before v4 Power 636.7, cash $1,918, 1 boss; after `ProfileGuard verify` tag g3: PASS, live equals the
  backup (leftAt unchanged at 1795943711.5 through about 45 play sessions).**
- The place holds the synced code, the rebuilt world (Neon trimmed in zones 5 / 6) and StreamingTargetRadius 512. **NOT saved.**
  Lock released 07:56 PST. No background loop. Scans clean (guard 170/0, skin, streaming, labels, nosteal, assets, analytics). Nothing committed.

## On-screen list for the orchestrator (phone emulator 874 x 402, then 640 x 300; UNVERIFIED until looked at)
1. Tutorial with a fresh profile (`HFB_SaveOff`): T4 "GET 10 POWER" now stays up (1.5 s and a walk toward the gate, 6 s standing);
   in the T6 fight a strong first release stops the Bag Brute's bar at a sliver until the counter; the T6 hole over the winding-up boss
   (the 4-5 px drift).
2. Zones 5 and 6: do they still read lit and fiery with Neon cut to 40 (the farthest-from-lane embers / lamps are plain now)?
3. Walk hub -> zone 6 -> hub at radius 512: any pop of walls, landmarks or the gates' crowns as zones stream in.
4. Pets screen at 640 x 300 and 874 x 402: owned + following cards show a full-width FOLLOWING / FOLLOW ME (no OWNED tag where it did
   not fit); OWNED tag still on the cards where it fits.
5. Upgrades open: the panel pops in (not cut short); buy two upgrades (`HFB_SetCash 5000`): one buy moment each.
6. Bag panel: the hero number reads `x1.35`. Shop: one GOT IT! card per purchase (`HFB_FunShow grant`).
7. `HFB_EventStart titan,zone=2,creature=z2_t2,now=1`: the arrow to zone 2, tap the small banner (e8 by hand).
Hooks: `HFB_SaveOff`, `HFB_TutorialReset`, `HFB_TutorialStep`, `HFB_SetCash`, `HFB_SetPower`, `HFB_FunShow`, `HFB_EventStart`.
