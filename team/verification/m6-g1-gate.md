# M6 G1: the wave 0 + wave 1 gate (integration scripter `scripter-m6g1`, opus, 2026-11-29)
Spec: `requirements/m6-gate.md`, the G1 row in `m6-plan.md`, `m6-common.md`; the wave's evidence files (BUG, UI-0, LT-1, AMB-1,
SAVE-FIX, CT-1, D7-1, FE-1, AU-1, UI-1, MO-1, model import). Norms from `m5-gate-run.md`: stand-in store, AgentGuard armed, a fresh play
session per batch (GateAuto), written as the gate ran. Studio lock `scripter-m6g1` (acquired at the start, released 23:57 PST).
Repo: the game repo only. **Nothing committed. Place NOT saved.** The builder's files (`BuildHub`, `BuildPlots`, `Skins/*/Dressing`,
`checks/WorldHub`) were not edited or run (they compiled in the syntax pass).

## The manager's profile (STANDING RULE)
Never loaded. Every play session ran with `HFB_SaveOff = true` and `HFB_AgentGuard` armed (checked before each start: 650 to 1800 s
left), and every GateAuto session moved the player to the stand-in store first (`StandIn: OK HFB_Studio_GateStandIn/player_28683760 ...
first session temp`). The exact attribute names were read back before the tutorial walk (`HFB_SaveOff`, `HFB_TutorialReset`,
`HFB_AgentGuard`, `TutorialLiveMode`). End state: Workspace attributes `HussForBosses` only.

## 1. Sync, syntax, patches
| Run | Result |
|---|---|
| DevSync health | `{"project": "huss-for-bosses"}` (already running) |
| Sync + `loadstring` of every synced script | **188 / 188 compile** (first sync and every later one) |
| `loadstring` of every `studio/` script over the sync | **175 / 175 compile** (Dressing included; nothing mid-edit) |
| `git diff --numstat` for lost content; `tools/sync_group_data.py` | not run; `studio/data/*` intact (no tracked file lost lines) |

**Patches wanted, applied** (file: what):
| Patch (asked by) | File | Done |
|---|---|---|
| StandIns 20 not 30 (MO-1) | `studio/checks/StandIns.lua` | counts `36 - real zone rows`; real rows resolve to themselves at scale 1 |
| Net M6 block + `Shop.Prices` (CT-1, SAVE-FIX) | `Shared/Net.lua` | already side by side (Prices in the Shop family, M6 block after FAMILY_COUNT); ContractM6 42/0, SaveFix A3 rows read it: no edit |
| Names lines (SAVE-FIX, UI-1) | `Skins/*/Names.lua` | `notSaving`, `serverFull`, `savingChip` already in both (UI-1); added `m6.day7.growsShort` (both skins) for the Boss panel |
| Assets store exemption (CT-1) | `studio/checks/Assets.lua` | `store = true` rows listed (`STORE 2`), load-tested, not counted as not owned |
| Feel section 1 (FE-1) | `studio/checks/Feel.lua` | weight 1 pinned for hit / playerHit / bossImpact; lastHeart skips the extras diff |
| `_levelTag` -> `WorldLabel.plate` (UI-1) | `Controllers/Base.lua` | plate behind LV n + name; the special's name in champion teal |
| ScreenFun:210 BestZone (D7-1) | `Ui/ScreenFun.lua` (+ `Base.ownPlotId` export) | the special's reveal income = `Base.baseIncome(special, own plot)` |
| Boss panel `grows` reader (D7-1, UI-1) | `Ui/BossPanel.lua` | the special's zone line reads "EARNS LIKE A ZONE {B} EPIC" from the own plot's `BestZone` (TEAM CALL M6-G1-4) |
| Effects `creatureFx.sp_champ` (MO-1) | `Skins/brickbrawl/Effects.lua`, `Skins/stub/Effects.lua` | teal main, Huss red accent; stub grey |
| `m6-mo1-assets-rows.md` -> `assets.md` | `team/assets.md` | appended (148 rows); `check_assets` 405 / 405 |
| Rollback line (CT-1) | `team/manager-todo.md` | added under M6 |

## 2. Fixes found by the gate (file, cause; all re-run after)
| # | File | Cause / fix |
|---|---|---|
| F1 | `Shared/Moves/_lib.lua` (+ `flyer`, `charger`, `biped`, `sig/z2_t3`) | **MovesM6 D2 11 FAIL**: every lastHeart keyed the same groups twice at 0.65 s (the strike ends where the gloat starts; strikeLast inherits it at 0.45) and z1_t2's ear was keyed beside a Head key the follow pass fills. New `Lib.mergeSameTime` folds same-time keys into the first (poses unioned, earlier pose and ease kept) before sorting. MovesM6 153/0; MovesM3 179/179/13 unchanged |
| F2 | `studio/SetupBosses.lua` | **BuildReviewLine feet 3 FAIL** (Boss_z2_t6's Sig_Neon 37 studs under the floor): each FBX import lands at its own stacked height; the neon piece was placed with the atlas import's frame. Now placed by its offset from its own import's pivot, carried onto the atlas pivot, + a row "neon sits on its group" (6 PASS) |
| F3 | `Ui/Hud.lua` | `Net.get("Profile","Changed")` inside `Hud.build` (the NOT SAVING chip) blocked 10 s and threw wherever Remotes do not exist: Feel and ScreensM6 "the check ran to the end" FAIL, and a client that builds the HUD before Remotes replicate. Connected from a thread, only in a running game, dropped if the build was torn down |
| F4 | `Ui/Hud.lua` `sizeTiles` | UI-0 dropped the `max`: on desktop (scale > 1) the slot face became 44 SCREEN px (21 design px at 1920x1080, half of M5). Floor back to 44 design px |
| F5 | `Ui/Hud.lua` `place` | the right column runs into the Huss button's holder at every size; where the whole column fits above the holder (tablet, desktop) it now stops above it. Phones: see FAIL 1 |
| F6 | `Controllers/Ambient.lua` | the light records' list index was stored in `r.li`, overwriting the PointLight (`attempt to index number with 'Enabled'`): index field renamed `lgi` |
| F7 | `Controllers/Ambient.lua` | flutter bounded each axis to Radius, so the planar distance reached Radius x 1.41 (7.96 for 6): clamped to the ring |
| F8 | `Ui/Rewards.lua` | since `DAY7.LIVE` the Config row is kind `special` with no `creatureId` (the quote adds it): a pending or forced card drew a COMMON chip. A special card without an id is `Ids.SPECIAL` |
| F9 | `Ui/Rewards.lua` | "Champ Roo" ran past the day-7 well at 640x300 (ScreensRewards R8): the day-7 tile is as wide as the name needs at the text floor (>= TILE_W7) |
| F10 | `Ui/ZoneCard.lua` | the smaller card (UI-0) cut the visitors line at 640x300 (Z6, 18 rows): its well takes the line's width, at most the card's inner width, centred |
| C1-C14 | checks | AudioM6: `c1_1` was not a creature id; the second-sale step was shorter than cash_collect's one voice; it left `Workspace.HFB_Audio` (broke AudioM4/AudioM5 id-0 rows): cleans up now. AudioM4: hub bed rows (M6 HUB_BED false), bossImpact / bossSold decisions. UiLook S3, UiFun A8/U5, TextFit G9: tiles in either column; quiet tile on HUD slots (UI0-2). ScreensW5 W2: icon = min(40, face - 6). ScreensRewards R1: day 7 teal. ScreensPets, Robux 45, Pets c1/d1/d2: the four new pet passes have ids (K22). HudViews: the band pulse sampled over 0.12 s (one read at 0.04 s failed a different size each run). AudioM6Probe: an unparented Sound reports TimeLength 0. Gate/GateData: `Rewards/f` + the Day7 probe in the install |

## 3. Edit-mode checks (after the fixes; first run in brackets where it differed)
| Check | Expected | Got |
|---|---|---|
| ContractM6 | 42/0 | **42/0** |
| SaveFix | 32/0 | **32/0** (9.7 s; store base `SaveFixCheck`) |
| SetupBosses | 0 failed, 20 stand-ins | **0 failed**, "20 zone templates (36 minus 16 real) + 0 special" (first: 0 failed, but neon misplaced: F2) |
| SetupPets | 0 failures, 7 pets | **0 failures** |
| StandIns | old + 1 | **13/0** |
| MovesM6 | 0 FAIL (~160) | **153/0** (142/11: F1) |
| BuildReviewLine | 0 failed, 18 bosses | **0 failed**, 18 bosses, 2 dummies (3 FAIL: F2) |
| FeelM6 | 0 failed (~60) | **60/0** |
| AudioM6 | 0 failed (~60) | **59/0** (56/2: C) |
| ScreensM6 | 0 failed (~140) | **182/3** (FAIL 1) |
| Ambient | 0 failed (~55) | **58/0** (30/2: F6, F7) |
| Feel | as M5 (60) | **62/0** (59/1: F3) |
| Assets | 2/0 | **2/0** (STORE 2: 9046515443, 9046513297) |
| CheckSync 8/0, CheckSkin 13/0, BoughtScan 2/0, HudViews 287/0, PerfectFloat 74/0, ScreensA 2202/0, ScreensB 990/0, ScreensC 5173/0, World 39/0, Plots8 20/0, HazardWay 32/0, BossFx 105/0, ZoneLighting 32/0, UiKit 505/0, UiLook 376/0, ScreensUp 2301/0, ScreensPets 434/0, AudioM4 62/0, AudioM5 47/0, ScreensEvent 388/0, ContractM5 56/0, FightBackFx 120/0, UiFun 114/0 (+1 UNVERIFIED), TextFit 605/0, ScreensRewards 184/0, ScreensZoneCard 400/0, ScreensTutorial 6021/0, BagBoss 47/0, ScreensW5 166/0, ScreensFight 506/0 | M5 counts | **PASS** (the changed rows in section 2) |
| Not run | | `checks/WorldHub.lua`, `BuildHub.lua` (the builder's, by the brief); `Refusals/live` (TmpChecks edit row; Refusals a 19/0 b 32/0 ran in play) |
| Repo scans (end) | 7 clean | guard 202/0, skin 0, streaming 0, labels 0, nosteal 0, assets 405/405, analytics 0 problems |

## 4. Play: the full regression (GateAuto, budget 240 s, a new session at every `fresh` call; keys g1-1..45, removed)
| Sessions | Result |
|---|---|
| g1-1..3 | CoreLoop a 20 b 36, Refusals a 19 b 32, BurstValues a 32 b 29, NoDelay 10, Punch2 a/b/c 2 each, Bag 22 / 11, Zones a 9 c 6, Hazards a 28 b 26 c 9, WalkSpeed 11, Base a 37 b 15, Upgrades 18, Offline 20 / 9, Rebirth 19 / 7 / 8, Policy 16, **Robux a 52/1 (row 45: K22, check updated; re-run 53/0) c 15/3 (M5's known order effect; alone 18/0)**, b 10, Spin 21: /0 |
| g1-4..5 | FirstSession 13, **Saving a 59/1 (known: ForceSave after FirstSession; alone 60/0)**, b 20, c 24, **d 47/0 (42 + 5 D7 rows)**, SkinCheck3/save 5, MovesM2Real 53/28/28/28, FrogMoves 15, Curves 5, FightCamera a/b/a2/b2 10 each, Roam a 30 b 12 c 34, Pets a 24 b 28 **c 14/3 d 6/2 (K22: rows updated; re-run c 17/0, d 8/0)**, Huss a 30: /0 |
| g1-6..10 | Huss b 23 c 22 d 17 e 6 e2 6, Training 22/24/14, MovesM3 179/179/13, Events a 19 **s 5/1 s2 8/2 (known after MovesM3; together alone 6/0, 10/0)**, b 24 c 17 d 9 e 12: /0 |
| g1-11..23 | E2E all 20 m4a 14 m4b 9, SyncTest 60/30/15 2 each, MigrateV3/savingC 9, FightBack a 16 b 14 c 24 c2 18 d 18 e 18, FightClock p 9 a 8 b 5 c 7 d 7 n 8: /0 |
| g1-24 | **FightBackClient/a 25/5 (the M5 flaky phase b hit; alone 30/0)**, Zones/e 13, Events/r 8, Curves/m5 27, FightBackFx z1z2 158 **z3z4 156/2 (FAIL 2)** z5z6 158 z1t0 142 |
| g1-25..35 | E2EM5 24, Rewards a 36 b 16 c 30 d 18 e 12 **f 25/0 (new, with the real-play Day7 probe f12)**, Tutorial a 18 b 12 c 9 d 19 e 9 f 6 g 5 h 5 i 6 j 10, Analytics a 31 b 13, E2EG3 22, E2EG5 13: /0 |
| g1-43..45 | stub skin: CoreLoop a stub 20/0, b stub 36/0; SkinCheck3/load 5/2 (its save was 40 sessions old) -> save then load: **7/0** |
| Not re-run | Fairness/four, Fairness/w1 (14 min): no file they drive changed (Systems/Fight, Punch, FightBack untouched in M6; Feel's knock-back is client-only). PlayStop: the standing rule, as M5 |

## 5. Real-play probes (a real client in a play session, stand-in store)
| Probe | Sampled | Result |
|---|---|---|
| Fresh-player tutorial (TutorialLive walk, SaveOff + TutorialReset + AgentGuard, the 874x402 / 640x300 overlay overrides) | T1-T14 + E, every frame | **290 PASS / 0 FAIL, 94 s** (T1 1.8, T2 8.7, T3 11.7, T4 16.0, T5 23.0, T6 26.4, T9 62.7, T12 71.9, T13 83.2, T14 88.4); holes on the moved tiles; N1 0 seams on 2,146 frames; the next-goal toast once |
| HUD columns (HudColumnsProbe at the Studio window 1366x632, scale 1.17) | render | L 3 (x 16-101), R 3 (x 1064-1149), `hit` [], `small` [] **PASS** |
| ScreensM6Probe `sizes` (874x402, 640x299, 1279x719) | render | `hit` [], `small` [], L 3, R 3 at each **PASS**, but `ring` "-": the probe never measured the Huss ring (see FAIL 1) |
| ScreensM6Probe `day7` / `tutorial` / `chip` | render | day-7 tile, "DAY 7 / SPECIAL / Champ Roo", silhouette, days line; all six tutorial targets resolve; NOT SAVING chip shown, left column below it: **PASS** |
| SaveFixClient | 12 s | srv = ui = server `cachedPrice` for 2x_cash 280, fast_carry 120, pet_vault 120, cash_small 24, spin_10 320 **PASS** (saving=true: GateAuto's stand-in store is live, not temp) |
| Music area switch + PreloadAsync (AudioM6Probe load + sample 46 s, walk hub -> gate Z 236 -> lane -> stop -> run -> hub at WalkSpeed 30) | every 0.25 s | store ids **lobby Success 104.3 s, lane Success 134.7 s**, no permission error; hub: Music_hub, wind 0 even running; past the gate: lane track in, hub out by +2.3 s; wind 0 -> 0.060 in 0.5 s while running, -> 0 in 1.0 s when stopped, back on running; back in the hub: hub track in, lane out by +1.6 s, wind 0 **PASS**. TimePosition on re-entry not sampled (UNVERIFIED) |
| Hit weights (AudioM6Probe hit:1..4) | at once | hit_weight1 .36 + strike_hit .45, w2 .55, w3 .56 (duck Music .78), w4 .73 (duck .72); bag chain 1 / 3 / 5 = 1 / 2 / 3 layers (.30 .38 .48) **PASS** |
| Feel (FeelM6Probe) | render | hit w1..4 peak 0.32 / 0.42 / 0.58 / 0.88 studs, rest 0.9-1.05 s, endErr 0; bag chain 1 / 3 / 6 peak 11 / 14.3 / 18 deg, back true; sold fires trauma, particles, punch **PASS** |
| Knock-back vs the server range check | code + real fights | the slide is <= first-blow gap + 1.5; the server has no distance-based leave (Run is a client event) and the burst place check allows twice the range + 10; FightBackClient/a 30/0 and FightBack a-e ran with the live slide. PASS (no dedicated probe) |
| Day-7 claim on a stand-in (Rewards f) | server + client f12 | **25/0**: granted once in the claim's write, income at BestZone (client $400K at B 6, $8 at B 1), kept through rebirth |
| Batch A walking with tags (MovesM6Real, 6 s each, render) | render | tag attached and walk alive for all ten; **7 FAIL (FAIL 3)** |
| Ambient (AmbientProbe hub + zone 1, 20 s each) | render | tracked 0 / moves 0 FAIL by design (nothing tagged yet: B-HUB / B-Z1 not placed); cost 0.006 ms, lights 0, emit 0 PASS; Reduced 0 still. UNVERIFIED until the builds land |
| Review place (temporary client probe, removed) | 5 s + 8 s, prompts | 18 creatures (z1_t0..z1_t6, z2_t1..z2_t6, z3_t3, z4_t4, z5_t5, z6_t6, sp_champ), 20 plates all changed (moves cycling); E (HoldPrompt) -> ReviewHold hitPerfect, plate "HOLD: hitPerfect", still held 4 s later; F -> hitBig; E again -> released **PASS** |
| Mesh ownership after deleting the 14 `_olduser` copies | every MeshPart in the place | **206 of 206** of our mesh + texture ids Creator = Group 432262304; 1 ERR = the R15 dummy's built-in hand (id 1). No source references any of the 68 old ids |

## 6. Still FAIL or UNVERIFIED (owner, exact)
1. **FAIL: the Huss button's holder reaches under the right column on phones (ScreensM6 M1 at 874x402 and 640x300, M2 Sell at 640x300).**
   Holder (the ring's start size, 216 px) (582,152)-(798,368) vs the right column (774,61)-(858,284) at 874x402; at 640x300
   (525,149)-(761,385) vs (648,57)-(858,249), Sell (537,57)-(641,152) touches it by 3 px. The Huss TAP area (120 px, x 630-750, y 200-320
   at 874x402) does not touch the column: it is the ring's outer start circle that crosses the bottom right tile. A 3-tall right column
   cannot fit above the holder on a phone (91 px of room), so the fix is a layout decision, not a bug fix: narrower right cells on phones
   (60 px fits beside the holder), a smaller ring start on phones, or accept the ring passing over the tile. UI-0's map said "Huss starts
   at about 124 from the right edge"; it starts at 76. Owner: gui-designer (UI-1 / FR-M6). Desktop and tablet fixed (F5).
2. **FAIL: FightBackFx z3z4 156/2**, in sequence and alone (3 runs): "while it reels no part sinks below the pad": z3_t3 lowest -0.205 to
   -0.322 vs rest -0.082 to 0.067 (H 6.8, tolerance 0.204), z4_t4 -0.054 vs 0.248 (H 8.3). 0.025 to 0.05 studs past the tolerance. Ruled
   out: mesh geometry (new group imports identical to the old: sizes and offsets 0.000), the review line's load (failed with its client
   disabled), the moves (no M6 change touches z3_t3 / z4_t4's sets; MovesM3 179/179/13 and edit-mode FightBackFx 120/0 pass). The rest
   sample itself moves 0.3 studs between runs, so the reference frame is not at rest. Owner: animator-vfx (the check's rest sample or the
   stagger's hold lift). Two attempts spent.
3. **FAIL: batch A walk feet (MovesM6Real 7 FAIL).** Every LEGGED walker dips a corner below the ground: z1_t2 -0.58 (H 5.3), z1_t4 -0.34,
   z1_t5 -0.82, z1_t6 -0.61, z2_t4 -0.51, z2_t6 -0.77 studs (the rule allows -0.02 H). The compass walk keeps the foot CENTRE planted;
   the foot box rotates about the hip by +-A, so its toe / heel corner goes (depth / 2) x sin A under (0.3-0.8 studs for these legs);
   edit-mode E1/E2 measured the centre. Also **z1_t4 (ram) drawn 1.72 studs from Roam.at** (limit 1). The flyer, squat, tailed and swayer
   walkers pass (lowest >= 0). Owner: animator-vfx (MO-1): lift the body by the corner term or counter-rotate the leg's lowest point; a
   look decision (clip vs float). Not changed here.
4. UNVERIFIED: Ambient in real play (no tagged piece exists until B-HUB / B-Z1); the music's re-entry TimePosition; the special's aura
   colours on screen; everything a person must see or hear (section 7).
5. Not re-run with reason: Fairness (no fight file changed), PlayStop (standing rule).

## 7. ON-SCREEN LIST for the orchestrator (`computer` then `studio`; phone emulator 874x402 first, then 640x300; UNVERIFIED until looked at)
Hooks: `HFB_SaveOff` (always first), `HFB_TutorialReset`, `HFB_HitWeight` 1..4, `HFB_BagChain` 0..6, `HFB_Day7Show card|claim`,
`HFB_MusicArea hub|lane`, `HFB_EventStart rush,zone=1`, `HFB_ZoneCardShow 3`, `HFB_GrantBoss z6_t1,to=2`, `FeelShow` (hit | lastHeart |
bossImpact | bagHit | bagHitBig | bossSold). Running any `studio/checks/` script arms `HFB_AgentGuard` for 30 min: clear it before the
manager plays.
1. **The review place (the manager's request).** Play, then either hold E on the go pad in the hub's front-left corner (X 21, Z 227, behind
   plot 1's fence) or paste in the command bar (client): `game.Players.LocalPlayer.Character:PivotTo(workspace.ReviewLine.LineSpawn.CFrame + Vector3.new(0, 4, 0))`.
   The line is at Z -400, floor at Y 100: 18 creatures left to right (zone 1 Bag Brute, Chomp Frog, then batch A, zone 2, the four big ones,
   Champ Roo last) and the two avatar rigs. At each yellow stand: E holds / releases the move on screen, F jumps to the next move. Look: each
   walk reads, the trailing part lags, **the legged walkers' toes in the floor (FAIL 3)**, neon pieces on their groups (bear eyes, stag
   flowers, cobra hood, sphinx disc, Roo's belt: placed by F2), Champ Roo's bounce, jab, cheer and teal aura. Return pad: hold E.
2. **Two-column HUD at 874x402 and 640x300**: the ring of the Huss button passing over the bottom right tile on each beat (FAIL 1); thumbs
   reach both columns; carry a boss: SELL left of the right column. Desktop 1920x1080: slot faces back to M5 size (F4) and the right
   column clear above the Huss button (F5).
3. **Tutorial start to finish** (`HFB_SaveOff`, `HFB_TutorialReset`): no line across the screen, the Huss highlight back after stepping off
   the pad, holes on the moved buttons, the 7 s next-goal toast, the arrow to the Chomp Frog.
4. **Heavy hits**: `HFB_HitWeight` 1 then 4 + `FeelShow hit`, and a real Titan; weight 4 clearly heavier, not sickening at 640x300; the
   step back never fights the fight camera.
5. **The bag**: `HFB_BagChain` 1, 3, 6 + `FeelShow bagHitBig`, then a real chain of 6 bursts: flash, jitter, swing up to 18 degrees, settles.
6. **Day 7**: `HFB_Day7Show card` then open Rewards: teal tile as wide as "Champ Roo" (F9), SPECIAL chip, silhouette; `claim`: the teal
   reveal. Place it alone, then `HFB_GrantBoss z6_t1,to=2`: its panel line "EARNS LIKE A ZONE 6 EPIC" (TEAM CALL M6-G1-4), the level label
   on a plate over it (LV n, teal name).
7. **Zone card** at 640x300 (`HFB_ZoneCardShow 3`): the visitors line in one well, not cut (F10).
8. **Sound** (the manager's ear): walk hub -> lane -> hub: the two store tracks and the crossfade, the soft wind only while running.
9. Shop under AgentGuard: a cash pack shows "Saving is paused..." and no dialog; prices match the dashboard.

## End state
Play stopped (`stop`). Gate `cleanup` PASS (TmpChecks, TmpChecksTraining, the gate's probes, HFB_Day7Probe). Removed by hand: the six M6
client probes, my review probe, ServerScriptService.HFB_GateAuto, ServerStorage HFB_G1Run / HFB_G1Play / HFB_G1Drive / HFB_G1Drive2 /
HFB_G1Out, the MovesM6Real probe (its remove mode), the TutorialLive probe (its remove mode); DataStore keys g1-1..45, g1-p1..p4 and the
TutorialLive log. **Workspace attributes: `HussForBosses` only.** StarterGui empty; camera Fixed. Left by design: the review place
(`Workspace.ReviewLine`, 18 creatures, its driver and guard), HFB_Clips, `ServerStorage.HudViewsResult` (HudViews' own output),
`ServerStorage.Folder` (one child "F"; not created by this gate's runs as far as I can tell; left for the orchestrator to look at).
The place holds the synced code, the rebuilt templates (SetupBosses, SetupPets: group-owned meshes) and no `_olduser` copies. **NOT saved.**
Lock released 23:57 PST. No background loop. Nothing committed.
