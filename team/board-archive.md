# Huss for Bosses: board archive

Finished milestones, moved from `board.md` with final statuses. Evidence: `verification/`. Exit-check tally for M1:
`verification/m1-exit-checks.md` (30 PASS, 0 FAIL, 11 UNVERIFIED looks).

## M0: Setup (closed 2026-11-25, commit 96bbb68)
| Id | Task | Owner | Model | Status | Evidence |
|---|---|---|---|---|---|
| M0-1 | Repo, `team/` files, layout, sync, place guard, exit checks | tech-lead | opus | DONE | `verification/m0-setup.md` |
| M0-2 | Board from the plan | producer | sonnet | DONE | board |

## M1: Core feel and the four proofs (closed 2026-11-25)
Quality passes: Function only for every M1 feature (proof slice, by plan). Friction, Feel, Look and the manager's playtest are M3 to M5.
Final status key: DONE = evidence in `verification/`; DONE (look UNVERIFIED) = scripted checks pass, an on-screen look is owed (see `m1-exit-checks.md`).

| Id | Task | Owner | Model | Final status | Evidence |
|---|---|---|---|---|---|
| M1-01 | Contract in code, Net, Config, Skin API check, stub skin, TestHooks v1, `check_skin.py`, `CheckSkin.lua` | tech-lead | opus | DONE (+ M1-01b, M1-01c follow-ups) | `m1-01-contract.md`, `m1-01b-fixes.md` |
| M1-02 | Skin tokens, names, icon keys | gui-designer | sonnet | DONE | `m1-02-skin-keys.md` |
| M1-03 | Voxel builder, Chomp Frog, gloves, renders, atlas | modeler-3d | sonnet then opus (redo M1-03b) | DONE (picture match failed once, redone on opus, accepted by the orchestrator's look) | `m1-chomp-frog.md`, `m1-chomp-frog/` |
| M1-04 | Audio tools, measurements, stand-in thud set, `Sounds.lua`, upload list | audio-specialist | sonnet | DONE | `m1-04-audio.md` |
| M1-05 | Stud maps, greybox slice, measurements | builder | sonnet | DONE (all within 2% of the layout; sight line on screen UNVERIFIED) | `m1-greybox.md` |
| M1-06 | Server: Punch, Bag, Power, Fight, Zones, Session | scripter | opus | DONE (60/60) | `m1-06-server.md` |
| M1-07 | Client: Input, Ring, BurstClock, Fight controller and camera | scripter | opus | DONE (look UNVERIFIED for real presses) | `m1-07-client.md` |
| M1-08 | HUD: Kit, Huss button, ring view, pips, counters, fight overlay, prompts | gui-designer | sonnet | DONE (270 PASS at 4 sizes; phone emulator look UNVERIFIED) | `m1-08-hud.md` |
| M1-09 | Chomp Frog's moves, `BossMoves` | animator-vfx | sonnet | DONE | `m1-09-moves.md` |
| M1-10 | Avatar: gloves, jab x3 and big third clips, `Avatar` | animator-vfx | sonnet | DONE (clips published by MS-B1) | `m1-10-avatar.md` |
| M1-11 | Server: Carry, log hazard, Base, Income | scripter | opus | DONE (54/54) | `m1-11-server.md` |
| M1-12 | Real slice, `SetupStud`, `SetupBosses`, `SetupGloves`, stud proof strip | builder | sonnet | DONE (0 z-fight pairs) | `m1-12-slice.md` |
| M1-13 | `Audio` controller, envelope probe on the uploaded F, `SyncTest.lua` | audio-specialist | sonnet | DONE (B21 not triggered) | `m1-13-audio.md` |
| M1-14 | Client: Carry, Hazards, Base controllers | scripter | sonnet | DONE (carry half never on screen) | `m1-14-client.md` |
| M1-15 | UI stud proof at three UIScales, font weight, stroke | gui-designer | sonnet | DONE | `m1-ui-stud.md` |
| M1-16 | Check scripts and `CheckAll` (the Core loop gate) | scripter | opus | DONE (gate passes) | `m1-16-gate.md`, `m1-core-loop.md`, `m1-refusals.md`, `m1-burst-values.md`, `m1-nodelay.md`, `m1-checkall.md` |
| M1-17 | Chomp Frog in Studio: B4, B5, no re-pivot, tris | modeler-3d | sonnet | DONE (B4 atlas, B5 one FBX) | `m1-17-chomp-frog-studio.md` |
| M1-18 | First-session times, fight lengths, layout re-measure | game-designer | sonnet | DONE (floor times; notes to M2) | `m1-first-session.md` |
| M1-19 | Sync test at 60, 30, 15 | audio-specialist | sonnet | DONE (listen UNVERIFIED) | `m1-sync-test.md` |
| M1-20 | Moves, no-delay, gloves R15/R6 on real assets | animator-vfx | sonnet | DONE (look UNVERIFIED) | `m1-20-moves-avatar.md` |
| M1-21 | Stud checks of style guide section 13 | builder | sonnet | DONE (looks 10c to 10f UNVERIFIED) | `m1-stud.md` |
| M1-22 | Re-run `CheckAll` and `check_skin.py` | haiku | | Superseded: the M1-26b gate run (full CheckAll) and `check_skin.py` 0 hits cover it | `m1-26-fight-camera.md` |
| M1-23 | Close M1 | producer | sonnet | DONE | `m1-exit-checks.md`, this file |
| M1-24 | Pad Power number on the client, missing skin keys (added from the gate's findings) | scripter | sonnet | DONE (CheckSkin 13/13) | `m1-24-pads-and-keys.md` |
| M1-25, 25b | HUD below the top bar, RUN off the plate (added from the on-screen look) | gui-designer | sonnet | DONE (640 x 300 UNVERIFIED) | `m1-25-hud-inset.md` |
| M1-26, 26b | Fight camera and server fight spot (added from the on-screen look, two retries) | scripter | opus | DONE (looked at, PASS) | `m1-26-fight-camera.md` |
| MS-A1..A3 | Uploads and imports (audio, stud images, models) | main session | | DONE | `assets.md` |
| MS-B1 | Four avatar clips published under the group | main session | | DONE | `assets.md`, `m1-10-avatar.md` |
| On-screen list | Ten looks | main session | | PARTIAL: 6 PASS, 5 UNVERIFIED | `m1-onscreen.md`, `m1-exit-checks.md` |

## M2: All version 1 systems, and the first six bosses (closed 2026-11-26)
Quality pass for all: Function only (Friction, Feel, Look in M3 to M5). Gate: 27/27 scripted rows PASS (`verification/m2-gate.md`, 11,000+ check lines). On screen (`verification/m2-30-onscreen.md`): O2, O3, O4, the boss review line, HUD, streaming, patrol, shutdown save PASS; O1, O5, O6, O7, O8 and the crate TAKE are UNVERIFIED and sit on the manager's M2 playtest list (`manager-todo.md`). Real purchases are UNVERIFIED until published (`verification/m2-18-robux.md`, "published game"). Questions Q1 to Q4 stay PROVISIONAL. Follow-ups: `requirements/m2-carryover.md`. Boss art: six bosses built; the other 30 wait for the manager's yes.

| Id | Task | Owner | Model | Depends on | Checks (gate) | Final status |
|---|---|---|---|---|---|---|
| M2-00 | P8: 19 items created and on sale, server size 8 (ids in `assets.md`; into `Config.Shop` by M2-01) | main session | n/a | none | read back in the dashboard | DONE |
| M2-ART | The other five pictured bosses in Blender (running; own files) | modeler-3d | sonnet | none | S22 (triangle counts), O5 | DONE (`verification/m2-six-bosses.md`; redo on opus accepted by look) |
| M2-01 | `m2-contract.md` completed; `Net`, `Ids`, `Config` skeletons, `TestHooks`, `test-hooks.md` (B8) | tech-lead | opus | none | contract and hooks list match | DONE (`verification/m2-01-contract.md`) |
| M2-02 | Review the contract before B and C are coded | qa-exploit-reviewer | opus | M2-01 | S25 | DONE (`audits/m2-02-contract-review.md`; 10 must-fix applied to the contract; code changes routed to M2-09, M2-11, M2-14, M2-15, M2-18, note to M2-06) |
| M2-03 | P2 and P3 numbers; curve method (`m2-punch-numbers.md`); manager-todo Q1 | game-designer | opus | none | numbers table | DONE (on paper; contract B4 needs M2-01's edit) |
| M2-04 L | P7 stud vanishing: cause and fix | builder | sonnet (tech-lead diagnoses after 2 fails) | none | S24, O6 | TODO |
| M2-05 | P1 world labels in studs; scan tool | gui-designer | sonnet | none | S24, O6 | DONE (`verification/m2-05-world-labels.md`; scan clean; phone-size shrink look UNVERIFIED, playtest O6) |
| M2-29 L | Re-run the stub-skin `CoreLoop` and skin parts 1 and 2 (carryover) | scripter | haiku | none | S23 | TODO |
| M2-06 | P3 server: untimed punch, rate rules, P2 values | scripter | opus | M2-01, M2-03 | S1, S4 | DONE, pass 1 (`verification/m2-06-punch-server.md`: Punch2 77/77 after M2-10, Refusals 51/51, BurstValues 57/57, CoreLoop 58/58, NoDelay 9/9 in play mode; M2-02 S6 fixed, TEAM CALLs M2-06-1 to -5) |
| M2-07 | P3 client, P4 fight camera, duplicate `defeat`, real input path | scripter | sonnet | M2-01, M2-03 (M2-06 contract B) | S24, O1, O8 | DONE, Function (`verification/m2-07-client-punch-camera.md`; FightCamera 16/0 + 16/0 after M2-07d; O1 on screen and O8 real presses UNVERIFIED, playtest) |
| M2-08 | PERFECT floats above the button; untimed pop | gui-designer | sonnet | M2-01 | O1 | DONE (Function; on-screen checks owed) |
| M2-09 | Data layer, lock, schema, migration, transfer, receipts, skin part 3 | data-engineer | opus | M2-01 | S14, S15, S23 | DONE (`verification/m2-09-data.md`: Saving a/b/c/d 50+20+9+20 PASS, SkinCheck3 5+7 PASS, 0 FAIL; Profile.Settings from a client UNVERIFIED; TEAM CALLs M2-09-1..8) |
| M2-10 L | Bag, Auto Punch, 6 zones, pads, rolls, zones beaten, patrol (P5) | scripter | opus | M2-01, M2-06, M2-09 API | S2, S3, S4, S5 | DONE, server (`verification/m2-10-bag-zones-patrol.md`; Bag 54/54, Zones 42/42 in play mode). Open: builder adds the 23 pads of the six-zone strip; Fight.fightSpot should use bossPos (M2-06 file); client auto ring + drawn patrol UNVERIFIED (M2-12); checks that read bag values must force `PassOwned` off (the Studio account owns the passes) |
| M2-11 L | Hazards (6), carry, base, income, upgrades | scripter | opus | M2-09 | S6 to S9 | DONE, server (`verification/m2-11-hazards-carry-base.md`: Hazards 28+27+8, Base 36+14+4, Upgrades 18, all PASS; regression Refusals b 32/0, CoreLoop b 36/0; CoreLoop a 2 FAIL = real 2x Power pass, not M2-11). Open: hazard visuals and ghost spots are M2-12; place save needed (BuildHazards pieces); income run at 3/10/30 min is 2.4-4.5x the brief's targets (M2-26) |
| M2-12 | Clients of A: pads, base, carry, hazards, boss visuals | scripter | sonnet | M2-10, M2-11, M2-05 | S5 to S8 | DONE (function; `verification/m2-12-client-a.md`). Open: zones 2-6 have no boss models in the place; crate TAKE trigger and on-screen looks UNVERIFIED |
| M2-13 | Plain screens A: boss, bag, away, rebirth, settings, toasts, numbers | gui-designer | sonnet | M2-01, M2-05 | O3 | DONE (scripted PASS 1929/0; on-screen O3 UNVERIFIED, see verification/m2-13-screens-a.md) |
| M2-14 L | Offline, rebirth, bought mark and cash | scripter | opus | M2-09, M2-11 | S11, S12, S19, S20 | DONE, Function (`verification/m2-14-offline-rebirth.md`: Offline a 20/0, b 9/0; Rebirth a 21/0, b 7/0, c 8/0; BoughtScan 2/0). On-screen: the away and rebirth screens with real payloads UNVERIFIED (main session) |
| M2-15 L | Wave B server: plots, stealing, shields, policy guard | scripter | opus | M2-02, M2-09, M2-11 | S10, S16, S18 | DONE (`verification/m2-15-steal-shield.md`: Steal a 54/0, b 24/0, c 8/0, Shield a 36/0, Policy a 18/0; two-client and on-screen checks UNVERIFIED for the main session; requests to M2-09, M2-11, M2-28 in the file) |
| M2-16 | Wave B client: steal, shield, watchers, respawn carrying | scripter | sonnet | M2-15 contract | O7 | DONE, Function (`verification/m2-16-steal-client.md`: client probe 20/20; two-client and on-screen checks UNVERIFIED) |
| M2-17 | Screens B: alerts, lock board, Break shield, confirm | gui-designer | sonnet | M2-01, M2-13 | O4 | DONE (function; O4 on-screen look owed) |
| M2-18 L | Wave C server: receipts, 10 passes, 9 products, spin, Starter Pack, policy for spins | scripter | opus | M2-02, M2-14, M2-15 | S13, S17, S20 | DONE, Function pass (`verification/m2-18-robux.md`: Robux a 57/0, b 22/0, c 18/0, Spin a 21/0; M2-27 SF2-SF4 fixed, BoughtScan 2/0; Shield a regression 1 FAIL for M2-15, row 12 needs the prompt stub); real purchases UNVERIFIED until published |
| M2-19 | Wave C client: shop and spin controllers | scripter | sonnet | M2-18 contract | S17 | DONE (probe 40/40) |
| M2-20 | Screens C: shop (19), spin with odds, offer, PAP row | gui-designer | sonnet | M2-13, M2-17 | O2 | DONE (Function; on-screen looks owed) |
| M2-21 | First-session arrow and the 12 funnel events | scripter | sonnet | M2-09, M2-10, M2-11, M2-18 | S21 | DONE, check PASS 28/0 (on-screen owed) |
| M2-22 L | Move sets for three body types and six signatures | animator-vfx | sonnet | M2-ART (look); schema check first | S22, O5 | DONE on box rigs (check passes); on-screen and mesh checks UNVERIFIED, see verification/m2-22-boss-moves.md |
| M2-23 L | Avatar's five other clips | animator-vfx | sonnet | none | O7 | TODO |
| M2-24 | Six bosses against `creatures.png` | art-director | opus | M2-ART, M2-22 | O5 | DONE (review; fix pass accepted by look and re-imported; `audits/m2-24-six-bosses-review.md`) |
| M2-25 L | One test boss per body type at smallest and largest tier; M1 boss notes | modeler-3d | sonnet | M2-ART, M2-22 | S22 | DONE (on-screen checks UNVERIFIED) |
| M2-26 | Curve measurements against the brief's tables | game-designer | opus | M2-10, M2-11, M2-14, M2-21 | S26 | DONE (`verification/m2-26-curves.md`, `studio/checks/Curves.lua`): bag Power/s within 1% of paper, but Speed 10 Good is -6.5% (FAIL: the client skips about 1 ring in 10 on a late Good, no server refusal; for the scripter, Ring/TestClient). Fight taps exact, seconds within 2 to 11%, heart rule as Q1. Income $3-6 / $91-188 / $3.0-5.5k at 3/10/30 min vs $5/$80/$800 (Q4, no tuning). Zone 2 3:33-4:33, zone 3 14:45-15:57 (brief 11:00). UNVERIFIED: rate rules under lag |
| M2-27 | Exploit review of A, B, C code | qa-exploit-reviewer | opus | M2-18 | S25, S20 | DONE (`audits/m2-27-exploit-review.md`; S25 and S20 PASS, no must-fix open; R1 and R2 to M5) |
| M2-28 L | Wire `CheckAll` and `Gate`; run; write `m2-gate.md` evidence | scripter | sonnet (opus if it fails) | all systems tasks | S1 to S27 | DONE (`verification/m2-gate.md`: 26 PASS, 1 FAIL S24 FightCamera stale vs patrol, 0 UNVERIFIED) |
| M2-32 L | Boss review line (the manager's ask): all imported bosses side by side in a row in the place, each looping its moves (guard, hits, signature, defeat...) with a 1 s break between moves, name plate in studs; avatar clips on an R15 and an R6 dummy at the end of the line. Built by a re-runnable `studio/` script, Studio-only (never runs in Live) | animator-vfx | sonnet | M2-22, six bosses imported (main session) | main session looks; the manager reviews | BUILT, UNVERIFIED on screen (`verification/m2-32-review-line.md`) |
| M2-30 | On-screen rows O1 to O8, recorded | main session (`computer`) | n/a | M2-28 | O1 to O8 | DONE for what can be looked at (`verification/m2-30-onscreen.md`: O2, O3, O4 PASS; O1, O5, O6, O7, O8 and crate TAKE UNVERIFIED, on the manager playtest list) |
| M2-31 | Board and state upkeep; manager-todo "look at: six bosses" | producer | sonnet | all | none | DONE (board closed 2026-11-26) |

## M3 and M4 (closed 2026-11-28, commits 612b32e and 8eaeaa3): the board rows as they stood at the close

#### M3: World and UI (reconciled 2026-11-28; plan `requirements/m3-close-plan.md`; gate `requirements/m3-gate.md`; spec = the manager's feedback F1 to F11 in `decisions.md`)

- M3-23 world look fixes (builder-lookfix): F5 arrows and F6 gallows WRITTEN, Studio run, F7 slab identification and the jump test UNVERIFIED (no studio lock in 45 min); see `verification/m3-look-world-fixes.md`.
Counts: 39 DONE, 3 RUNNING agents, 20 LEFT, 5 DROPPED/DEFERRED, 3 BLOCKED: manager. L = holds the studio lock itself; G = checked in the orchestrator's gate turn.
Quality passes: Function done for everything below marked DONE; Friction at M4-Q1; Feel at M4; Look = M3-23; manager playtest at the M4 review.

#### Running now
| Id | Task | Owner | Model | Status | Evidence |
|---|---|---|---|---|---|
| UI look pass (M3-31, M3-F6-2, M3-F9-6) | HUD tiles without studs and inconsistent; ScreensUp 1731/45; ScreensPets 414/1 | gui-designer | opus | DONE (checks): UiLook 316/0, ScreensUp 1776/0, ScreensPets 415/0, A/B/C, UiKit, HudViews 0 fails; on-screen look UNVERIFIED (orchestrator); Data change for shake/reducedMotion listed for the data owner | `verification/m3-ui-look-pass.md` |
| Gate fixes | Roam a 17/2, RoamClient 19/1, ClientPunch fight 9/1, Huss e, ShopClient | scripter | sonnet | IN PROGRESS (lock `scripter-gatefix`) | `verification/m3-w3-gate.md` |
| M3-06 | Exploit review: release huss, Training, Pets, roam start | qa-exploit-reviewer | opus | DONE (P, read from code): 0 must-fix, 4 should-fix (SF1 `beaten` lost on rejoin -> Roam owner; SF2 pet pass settle rule -> tech-lead decision; SF3 auto hold min hold -> Punch owner; SF4 retired items off sale = BLOCKED: manager, publish blocker), 10 notes; G1/G14/G16/G17/G18 security half PASS (paper); P1-P9 UNVERIFIED for the published build. **SF1-SF3 fixed and verified in Studio (scripter-sf, 2026-11-28; audit "Fixes": Huss a-d2, Pets a-c, Roam a-c, CoreLoop a, Saving a all 0 FAIL)** | `audits/m3-06-exploit-review.md` |

#### Left: wave 1 (parallel, disjoint files)
| Id | Task | Owner | Model | Status | Evidence |
|---|---|---|---|---|---|
| W1-A = M3-18 + M3-19 + M3-17 L | Six hazards with the voxel log, six bag models and swap, stud water, Clouds sky, stream modes, World check; at most +150 parts | builder | sonnet | DONE (S: World 30/0, BuildHazards/Bags/Extras PASS, ZFIGHT 0, +102 parts; looks UNVERIFIED, list in the evidence) | `verification/m3-17-18-19-world.md` |
| W1-B = M3-21 G | Zone lighting controller (ZoneLight) | scripter | sonnet | CODE DONE, studio run pending (see evidence) | `verification/m3-21-zone-lighting.md` |
| W1-C = M3-F11-2 G | Save keys `settings.shake`, `settings.reducedMotion` | data-engineer | sonnet | TODO | `verification/m3-f11-2-settings-keys.md` |
| M3-35 L (main) | Upload 7 icons + 7 pet portraits + sell icon (Asset Manager; no Chrome), read ids back | main | n/a | TODO (before W2-B) | `verification/m3-35-uploads/` |

#### Left: wave 2 (after wave 1, the UI look pass and the uploads)
| Id | Task | Owner | Model | Status | Evidence |
|---|---|---|---|---|---|
| W2-A = M3-28 + M3-22 + M3-43 L | Hazard way-through checks, plots wiring (raycast excludes, fight spots), hub walk times from 8 bag pads, Plots8 | scripter | sonnet | DONE (S; Plots8 final edit re-run owed) | `m3-28-hazard-checks.md`, `m3-22-plots-wiring.md`, `m3-43-hub-measure.md` |
| W2-B = M3-36 + M3-37 + M3-38 + F11-2 rows G | Icons wired in both skins, renders in wells, screens bound and gamepad order, Settings rows | gui-designer | sonnet | TODO | `m3-36-icons-in-place.md`, `m3-37-wells.md`, `m3-38-binding.md` |
| W2-C = M3-41 L | Performance: 136 placed, 30 roamers with auras, 8 carried, pets, roam traffic vs 2x contract; budgets | performance-optimizer | opus | DONE (measured 2026-11-28; FAIL lines routed: placed-boss triangles 763k at the hub -> Base distance budget (scripter) + voxel face merge (modeler/tech); floor CastShadow off (builder); phone FPS/memory UNVERIFIED, test plan in the report) | `verification/m3-41-performance.md` |
| W2-D = M3-23 | Look review incl. pets, auras, walled zones, new screens (needs the main session's screenshots) | art-director | opus | DONE (review): hub, plots, zone 1, log, six bosses PASS; FIX M3: F1 HUD slot colours, F2 roamer tags, F3 pet size/slots, F4 pets icon, F5 floor arrows, F6 bag gallows, F7 floating slab; M4: F8 to F13. Phone captures owed (10-shot wish-list); zones 2 to 6 and all screens but Upgrades UNVERIFIED | `audits/m3-23-look-review.md` |
| W2-E = M3-45 G | Asset inventory against `assets.md` | any | haiku | TODO (after uploads) | `verification/m3-45-inventory.md` |
| W2-F = M3-27 + M3-52 | Section 13 items written down; board, state, review list | producer | sonnet | TODO | `verification/m3-section13.md` |

#### Close-out
| Id | Task | Owner | Model | Status | Evidence |
|---|---|---|---|---|---|
| M3-50 L (folds M3-07) | Gate wiring and run, G1 to G22; run the checks not run at the W3 gate | scripter | sonnet (opus on failure) | RAN 2026-11-28 (16 PASS, 3 FAIL, 3 UNVERIFIED): FAIL rows routed in the file (Feel peak, ScreensC offer, G2 stale checks and the fight camera); plus M3-41 fixes DONE (placed-boss budget, shadows, roamer pool) | `verification/m3-gate-run.md` |
| M4-INT | M3 gate close + M4 integration: G2/G9/G15 fixed, G10 checks written, AudioM4, SyncTest, BossFx Titan, Events, banner on the real server, Titan patches, E2E all/m4a/m4b, Perf with M4 load | scripter (integ2) | opus | DONE 2026-11-28: 19 PASS, 1 FAIL (G10 ownership: 58 user-owned meshes/textures, re-import is the main session's), 2 UNVERIFIED (G21 paper, G22 eyes); on-screen list for the main session in the file | `verification/m4-integration.md` |
| M3-51 | On-screen rows OS1 to OS8 + Feel list | main | n/a | TODO | `verification/m3-onscreen.md` |
| Save, commit | File > Save to Roblox; local commit in the game repo, no push | main | n/a | TODO | n/a |

#### Done (evidence in `verification/`; S = Studio-verified, C = code only, P = paper)
| Id | Task | Owner | Status | Evidence |
|---|---|---|---|---|
| M3-00 | Baseline captures | main | DONE (S) | `m3-00-baseline/` |
| M3-01, M3-02 | Release-huss numbers (P), contract (C) | game-designer, tech-lead (opus) | DONE | `requirements/m3-release-huss-numbers.md`, `m3-02-contract.md` |
| M3-03, M3-04 | Huss server (S 176/0, gate Huss a-e), client (S 51/0) | scripter | DONE (ClientPunch fight 9/1 RUNNING) | `m3-03-huss-server.md`, `m3-04-huss-client.md`, `m3-w1-gate.md` |
| M3-05 | Hold bar | gui-designer | DONE (S Function; look OS6 owed) | `m3-05-hold-bar.md` |
| M3-08c | Walk speed 24 | scripter | DONE (S) | `m3-walk-speed.md` |
| M3-10, M3-11 | Stud diagnosis; stud look in build scripts | tech-lead, builder | DONE (look OS7 owed) | `m3-10-stud-diagnosis.md`, `m3-11-stud-look.md` |
| M3-12c/12d, M3-WL | Hub rebuild to the world look (BuildHub PASS, jump test held, run times 3.15/5.48/7.55 s) | builder, art-director | DONE (S) | `m3-12-hub.md`, `requirements/m3-world-look.md`, `m3-w3-look/` |
| M3-13 | 8 plots, low fences (BuildPlots PASS, ZFIGHT 0) | builder | DONE (S; times computed, M3-43 measures) | `m3-13-plots.md` |
| M3-14 (= F5-2) | Six walled zones, mountains, gates, 6 props a zone, no pad squares (5,757/6,000 parts) | builder | DONE (S; look OS2 owed) | `m3-14-lane.md` |
| M3-F8-1 | No stealing | tech-lead | DONE (S via gates); 5 items off sale = BLOCKED: manager | `m3-no-stealing.md` |
| M3-FB (D), BM, M3-F9-1 | Feedback design, boss motion spec, pet looks | game-designer, animator-vfx, art-director | DONE (P) | `requirements/m3-feedback-design.md`, `m3-boss-motion-and-auras.md`, `m3-pets-look.md` |
| M3-F2-1 + F3-1 | Walk cycles, pad idles (MovesM3 179/0) | animator-vfx | DONE (S); looks owed | `m3-f2-f3-motion.md` |
| M3-F4-1 | Auras and attack effects (BossFx 72/0) | animator-vfx | DONE (S); looks owed | `m3-f4-auras.md` |
| M3-F11-1 | Feel layer (Feel 50/0) | animator-vfx | DONE (S); client effects in play UNVERIFIED | `m3-feel.md` |
| M3-20 | Lighting base and zone rows (SetupLighting 43/0) | lighting-specialist | DONE (S); L1/L13 owed; controller = W1-B | `m3-20-lighting.md` |
| M3-FC-1, M3-FC-2 | Contract in code; save v3 (Saving 52/20/23/42) | tech-lead, data-engineer | DONE (S) | `m3-fc-contract.md`, `m3-fc-saving.md` |
| M3-31, M3-32, M3-33 | HUD, screens A, confirms/prompts, shop, spin, starter | gui-designer | DONE (S scripted); HUD look FAIL, fix RUNNING | `m3-31-screens-a.md`, `m3-33-shop-screens.md` |
| M3-F6-1 + F7-1 | Cash upgrades server (Training 22/24/14) | scripter | DONE (S) | `m3-f6-upgrades-server.md` |
| M3-F6-2, M3-F9-6 | Upgrades screen, Pets screen | gui-designer | RUNNING (look pass; text 13.2 px rows) | `m3-f6-upgrades-ui.md`, `m3-f9-pets-ui.md` |
| M3-F9-2, M3-F9-3 | Pet models; meshes imported (portraits upload in M3-35) | modeler-3d, main | DONE | `m3-f9-pet-models.md`, `m3-f9-pet-import.md` |
| M3-F9-4, M3-F9-5, M3-F9-7 | Pets server (21/27/17), follow visuals (38/0), price proposal (Q12) | scripter, producer | DONE (S); look OS8 owed | `m3-f9-pets-server.md`, `m3-f9-pets-client.md` |
| M3-F1-1 + F5-1, M3-F1-2, M3-F5-3 | Roam server and rarity roll, stand-ins (StandIns 10/0), roam client | scripter | DONE (S); Roam a 18/0, RoamClient 20/0 (gate fixes, `m3-w3-gate.md`) | `m3-f1-f5-server.md`, `m3-f1-standins.md`, `m3-f5-client.md` |
| M3-W3G | W2/W3 integration gate (E2E 20/0, play start clean) | scripter | DONE (S) | `m3-w3-gate.md` |
| M3-30, M3-34, M3-39, M3-36 art | Kit layer, 64 icons, renders, 7 new icons (2.0 credits; upload owed) | gui-designer | DONE | `m3-30-kit-layer.md`, `m3-34-icons.md`, `m3-39-renders.md`, `m3-36-new-icons.md` |

#### Dropped, deferred, blocked
- DROPPED as tasks: M3-15 and M3-16 (M3-14-4 built 6 props, a landmark and 2 mountains a zone; G6 amended to 6 a zone; saves about 60 parts), M3-12c (superseded by 12d), M3-40a and M3-26 (folded into F2-1 and F5-3), and the F8 drops listed in `requirements/m3-replan.md` section 1.
- DEFERRED: M3-44 optional paper brief for the 30 (idle slot, not a gate row).
- BLOCKED: manager: M3-B30 (30 boss designs, data, imports, renders; stand-ins meanwhile), M3-B32 (charger, flyer, floater moves; 30 signatures), M3-B33 (checks for 36 real models). Yes on the six, at the M4 review.
- Budget calls recommended in the close plan: hub + plots 3,434 vs 3,000 superseded by the 6,000 total (lever `FLOOR_CELL` 16); new world parts capped at +150.

#### M4: Feel, sound, events (first cut after the reconcile; detail in `requirements/m3-close-plan.md` section 4). Stop after M4-52.
F10 contract and Config.Events exist; the F11 Feel layer exists (M4 adds sound hooks and the missing events); no steal or shield sounds.
| Id | Task | Owner | Model | Wave | Status | Evidence |
|---|---|---|---|---|---|---|
| M4-01 | Sound map per `pack/sound-direction.md` (no steal/shield; adds upgrades, pets, roaming steps, auras, Feel events, events), candidates, listening page | audio-specialist | sonnet | M4-W1 | DONE (2026-11-28): `requirements/m4-sound-map.md`, 83 keys, 84 slots on `assets-src/audio/m4/candidates/index.html`, defaults in `assets-src/audio/m4/final/` | `verification/m4-01-sound-map.md` |
| M4-F10-1 L | Events server filling the stubs: Titan, Rare Rush, announcements, test hook; settles Roam a's two rows | scripter | opus | M4-W1 | DONE (2026-11-28): Studio phases a, s, s2, b, c, d, e all pass on their rows (only fail: other tasks' HFB_ attributes in the place); TEAM CALLs M4-F10-1-1..5; two-client Titan fight UNVERIFIED (two-device list) | `verification/m4-f10-events-server.md` |
| M4-02 G | Effect gaps in the Feel rows: event arrival, Rare Rush, Titan, buy, equip | animator-vfx | sonnet | M4-W1 | TODO | `verification/m4-02-motion.md` |
| M4-03 G | UI motion states | gui-designer | sonnet | M4-W1 | TODO | `verification/m4-03-ui-motion.md` |
| M4-F10-2 G | Event banner in the reserved slot | gui-designer | sonnet | M4-W2 | DONE (2026-11-28): ScreensEvent 356/0; on-screen look UNVERIFIED | `verification/m4-f10-banner.md` |
| M4-F10-3 G | Ultra-rare look | animator-vfx | sonnet | M4-W2 | BUILT (checks in the wave gate, evidence file) | `verification/m4-f10-ultra-look.md` |
| M4-04 L | Upload picked / first-candidate sounds (audio yes covers it) | main | n/a | M4-W2 | TODO | `verification/m4-04-uploads.md` |
| M4-05 G | Sound hooks on Feel rows and BossMoves/BossFx events, mix groups, ducking, music | scripter | sonnet | M4-W2 | BUILT, UNVERIFIED (no Studio turn: run checks/AudioM4.lua) | `verification/m4-05-sound-wiring.md` |
| M4-06 | Feel pass review (motion + sound, Q-FEEL1 switches) | animator-vfx + audio-specialist | sonnet | M4-W3 | TODO | `verification/m4-06-feel.md` |
| M4-Q1 | Friction walk-through, first session with the new features, phone | gui-designer + game-designer | sonnet + opus | M4-W3 | game-designer half DONE on paper (2026-11-28, code read, no Studio): 18 friction points, 8 S fixes to build before the playtest (arrow beacon column, arrow waits for $30, perfect-band pulse, eaten-tap shake, loss toasts, stale strings, pop x boosts, pet portraits + icons upload), 5 M items and 3 manager questions (events cadence, Q1, Q12). gui-designer half (device sizes, gamepad) TODO | `audits/m4-q1-friction.md` |
 ; S fixes 1-7 built 2026-11-28 (scripter-friction), checks written |
| M4-07 L | Sync test at 60/30/15 with real sounds | scripter | sonnet | M4-W3 | TODO | `verification/m4-07-sync.md` |
| M4-50 L | M4 gate "Feel and sound" + events rows | scripter | sonnet | M4-W3 | IN PROGRESS (scripter-m4gate: wired, play list partly run, lock lost to scripter-friction at ~10:55; see verification/m4-gate-run.md) | `verification/m4-gate-run.md` |
| M4-51 L | On-screen and listen list | main | n/a | M4-W3 | TODO | `verification/m4-onscreen.md` |
| M4-52 | Review package M2 to M4 (contents: close plan section 4); save; commit; STOP | producer + main | sonnet | M4-W4 | TODO | `team/review-m4.md` |
| M5-GD | M5 design: fight-back counters, zones 200x92 with 3 bosses, bag boss, daily/group/invite rewards, "!" rules, zone pop-up, 14-step tutorial, funnels, one Upgrades screen, pets none | game-designer | opus | M5 | DONE (paper, 2026-11-28; no Studio); Q-M5-1..8 PROVISIONAL in manager-todo | `requirements/m5-design.md`, `tools/m5_design_numbers.py` |
| M5-F10-4 | NOTED: cross-server events (MessagingService), Titan Hour | scripter | opus | M5 | later | none |
| M5-P45 G | Manager P4 (text in clean wells, one stud grid, no cut text), P5 (all cash upgrades on Upgrades, bag panel = bag only), G9 ("!" badges from Config.Alerts) | gui-designer (gui-p45) | opus | M5 | BUILT; Studio checks: see evidence; on-screen look UNVERIFIED (main session) | `verification/m5-ui-playtest-fixes.md` |
| M5-P126 | Manager P1 (zero pets can follow, saved), P2 (roam tags flicker: hysteresis, hold, fade, cover -> dot), P6 (auras on hidden templates and trailing: follow every frame) | scripter (scripter-p126) | opus | M5 | DONE (S: PlaytestBugs 27/0, BossFx 105/0, scans 6/6); Pets/b,c and RoamClient not re-run (profile / MCP limit); on-screen UNVERIFIED (main session); UNFOLLOW ALL button -> gui-designer | `verification/m5-playtest-bugs.md` |

- 2026-11-28 gui-lookfix: M3-23 F1 (white HUD slots, studs kept), F4 code half (Pets slot uses `pet_cash`), HUD gamepad order DONE (checks 0 fails); on-screen look UNVERIFIED; icon and portrait wiring waits on uploads (W2-B).


## M5 (archived 2026-11-29 at the M6 plan; the board rows as they stood after the M5 gate and review)
Plan `requirements/m5-plan.md` (owners of hot files per wave, checks, evidence), gate `requirements/m5-gate.md`, design `requirements/m5-design.md`. Spec: G1-G16, P1-P6 in `decisions.md`.
Rules: code-only tasks never take the `studio` lock; each wave ends in a gate (integration scripter, opus) that syncs once and runs the wave's checks; L = takes the lock itself; G = checked in the wave gate. At most two building Opus agents at once.
Quality passes (per feature, table in the plan): Function in W1-W3; Friction FR-1/FR-2 (W4); Feel F-4, S-2, S-3, FE-1; Look LK-1 (W4); the manager's playtest after M5.

### Landed before the plan
| Id | Task | Owner | Model | Status | Evidence |
|---|---|---|---|---|---|
| M5-GD | M5 design numbers | game-designer | opus | DONE (P); Q-M5-1..8 PROVISIONAL | `requirements/m5-design.md` |
| M5-P126 | P1 pets none, P2 tags steady, P6 auras follow | scripter | opus | DONE (S: PlaytestBugs 27/0, BossFx 105/0); G0: Pets a-d 24/28/17/8, RoamClient 19/0, PlaytestBugs 27/0; on-screen UNVERIFIED (OS0) | `verification/m5-playtest-bugs.md` |
| M5-P45 | P4 text in clean wells, P5 one Upgrades screen, G9 "!" badges | gui-designer | opus | BUILT (S checks in evidence); on-screen UNVERIFIED (OS0) | `verification/m5-ui-playtest-fixes.md` |
| M5-UP, M5-ICW | G16 uploads (13 images, 29 sounds) and wiring | main | n/a | DONE (8591829) | `verification/m5-uploads.md` |

### Wave 0: contract and specs (start now, all in parallel)
| Id | Task | Owner | Model | Studio | Status | Evidence |
|---|---|---|---|---|---|---|
| M5-C-1 | Contract: remotes, ids (`z1_t0`, starter), Config blocks, save v4, hooks, stubs, all M5 skin keys | tech-lead | opus | G | DONE (G0: ContractM5 56/0, CheckSkin 13/0 + stub part 2, StandIns 11/0, Saving c 24/0 d 42/0, Rebirth 19/7/8, Training 22/24/14, v3 -> v4 on the manager's record 9/0; nosteal fixed at G0) | `verification/m5-c1-contract.md`, `requirements/m5-contract.md` |
| M5-D-1 | Economy tune on paper (income at minute 30; zone targets within 20% of the brief) | game-designer | opus | none | TODO | `requirements/m5-economy-tune.md` |
| M5-A-1 | World fill-in spec with exact values (G3), voxel arrow (G1), bag boss look (G8), landmarks moved (G7) | art-director | fable | none | DONE (paper; block-outs rendered; looks UNVERIFIED until built) | `requirements/m5-world-fill.md`, `m5-bag-boss-look.md` |
| M5-A-2 | "UIs more fun" spec (G4): motion, bounce, big numbers, celebrations, icons, colour | art-director | fable | none | DONE (paper; mockups not made) | `requirements/m5-fun-ui.md` |
| M5-I-1 | Icons: Pets (from the pig), Rewards, group, invite, boost chips, day 7, starter, counter | gui-designer | sonnet | none | TODO | `verification/m5-i1-icons.md` |
| M5-S-1 | Sound additions (wind-ups, counter, chain, claim, zone card, tutorial), tier B/C list | audio-specialist | sonnet | none | CHECK (32 keys rendered and measured; listening page with the 29 uploaded sounds first; how they sound `UNVERIFIED` until the manager listens) | `verification/m5-s1-sounds.md` |
| G0 L | Wave 0 gate + PetsClient probe fix | integration scripter | opus | own | DONE 2026-11-28 (S): ContractM5 56/0, TextFit 529/0, every M2-M4 play call PASS alone, E2E 20/14/9, MigrateV3 9/0, PlaytestBugs 27/0, PetsClient 36/0, RoamClient 19/0, smoke 0/0 both sides; FAIL routed: FightCamera real ultrawide (F-2), Assets ownership (main W3); manager profile untouched (backup + verify); OS0 adds 2 looks | `verification/m5-g0-gate.md` |

### Wave 1: fight-back, zone rebuild, fun layer, models
| Id | Task | Owner | Model | Studio | Status | Evidence |
|---|---|---|---|---|---|---|
| M5-F-1 | P3 server: attack slots, counter judging, hits, stall -> attack, dodge switch, Auto Punch never in fights | scripter | opus | G | CODE DONE 2026-11-28 (scripter-f1); G1 runs FightBack a/b/c/c2/d/e (103 rows) + Huss/CoreLoop/old fight rows with `HFB_FightAttack=false` (CheckLib patch in the evidence); UNVERIFIED until run | `verification/m5-f1-fight-server.md` |
| M5-F-2 | P3 client timing + FightCamera ultrawide | scripter | sonnet | G | CODE DONE 2026-11-28 (scripter-f2); G1 runs FightBackClient + FightCamera a/a2/b/b2 (UNVERIFIED until run) | `verification/m5-f2-fight-client.md` |
| M5-F-3 | P3 overlay: red rim, closing ring, strike line, COUNTER! | gui-designer | sonnet | G | CODE DONE 2026-11-28 (gui-f3): G1 runs ScreensFight + TextFit/UiLook/HudViews/ScreensEvent; needs Names `fightBack.letGo` patch; UNVERIFIED on screen | `verification/m5-f3-fight-ui.md` |
| M5-F-4 | P3 moves (windup, staggered, "!" block) and Feel rows | animator-vfx | sonnet | G | CODE DONE 2026-11-28 (animator-f4); G1 runs `FightBackFx` (edit + play) + Feel / BossFx / MovesM3 re-runs; nothing run, on-screen UNVERIFIED | `verification/m5-f4-fight-moves.md` |
| M5-Z-1 L | G7/G5/G2 rebuild: 200 x 92 zones, sign boards and chevrons out, hazards and landmarks moved | builder | sonnet | own | BUILT in the open place (unsaved); World 32/0, HazardWay and Plots8 no FAIL, jump 15/0, walk 52.5 s; sync + Dressing + on-screen UNVERIFIED | `verification/m5-z1-zones.md` |
| M5-Z-2 | G7 server: 3 a zone (zone 1: 4), capture + 6 s respawn, anchors per player, Rush 4, Titan far half, `Zones.Entered`, D-1 values | scripter | opus | G | BUILT 2026-11-28 (`M5_LAYOUT` flipped, income s10 applied; checks Roam a/c, Zones a/e, Events a/r, Curves m5 written; nothing run: G1 runs them; ContractM5 D7 patch for G1; on-screen UNVERIFIED) | `verification/m5-z2-roam.md` |
| M5-Z-3 | G7 client: leave/spawn bursts, steady tags and auras on the new roam | scripter | sonnet | G | BUILT 2026-11-28 (code + probe rows written; nothing run: G1 runs RoamClient, PlaytestBugs; on-screen UNVERIFIED) | `verification/m5-z3-roam-client.md` |
| M5-B-1 | G8 bag boss + G1 voxel arrow models (Blender, FBX, renders) | modeler-3d | sonnet | none | BUILT, import UNVERIFIED | `verification/m5-models.md` |
| M5-U-1 | G4 fun layer in Kit/HUD/Counters/Toasts/Alerts; Pets icon | gui-designer | sonnet | G | CODE DONE, UNVERIFIED (G1 runs UiFun, UiKit, UiLook, HudViews, TextFit, Screens*; on-screen list in the evidence) | `verification/m5-u1-fun-layer.md` |
| M5-S-2 | Fight-back sounds wired (32 M5 keys, ids 0 until the upload) | audio-specialist | sonnet | G | CHECK (code written; `AudioM5` + `AudioM4` runs owed to G1) | `verification/m5-s2-fight-sounds.md` |
| G1 L | Wave 1 gate + the old-coordinate sweep in checks + Curves | integration scripter | opus | own | RUN 2026-11-28 (scripter-g1): syntax 167/167, smoke 0/0, every wave-1 check run; E2EM5 24/0; FAIL left: FightCamera real 1367x478 (F-2), RoamClient drawn-vs-leg 10-20 studs (Z-3), PlaytestBugs P2 tag overlap 2.07 s (Z-3/Z-2), AudioM5 4 (S-2), z3_t3 stagger dip 0.21 (F-4/B-2), Assets ownership (main W3); fairness proposal RESOLVE_S 0.45 (designer); place NOT saved | `verification/m5-g1-gate.md` |

### Wave 2: rewards, tutorial, zone pop-up, bag boss in game
| Id | Task | Owner | Model | Studio | Status | Evidence |
|---|---|---|---|---|---|---|
| M5-R-1 | G10-G12 server: daily, timed boosts, group, invite + inbox | scripter | opus | G | PASS in G2 (Rewards a 36/0 b 16/0 c 30/0 d 18/0 e 12/0; P1-P4 applied; group OFF live until Q-M5-R1); published-only rows UNVERIFIED | `verification/m5-r1-rewards-server.md` |
| M5-T-1 | G15 server: 14 steps, skip, resume, rewards, 19 funnel marks | scripter | opus | G | PASS in G2 (Tutorial a-h 18/12/9/17/9/6/5/5 /0, FirstSession 13/0; P1-P4 applied; scripted T1..T14 33.1 s); on-screen OS2 UNVERIFIED | `verification/m5-t1-tutorial-server.md` |
| M5-T-2 | G15 client: darken, spotlight, arrow, strip, skip; voxel arrow in use | gui-designer | sonnet | G | PASS in G2 (ScreensTutorial 6058/0 after the a+b rect fix; AutoHold patch); on-screen OS2 UNVERIFIED | `verification/m5-t2-tutorial-ui.md` |
| M5-RU-1 | Rewards screen, Rewards tile, boost chip, "!" rules | gui-designer | sonnet | G | PASS in G2 (ScreensRewards 180/0 after 6 fixes; Names patch; BAG tile removed); boost chip deferred; on-screen UNVERIFIED | `verification/m5-ru1-rewards-ui.md` |
| M5-ZC-1 | G5 zone pop-up + G13 pet portraits, UNFOLLOW ALL | gui-designer | sonnet | G | G2: ScreensZoneCard 300/4 (Z7 card over the Huss button/hold bar at phone sizes, routed FX-2), ScreensPets 380/0, TextFit 529/0; on-screen UNVERIFIED | `verification/m5-zc1-zone-card.md` |
| M5-B-2 L | G8 bag boss set-up, Swing Slam, idle, skin rows, 37 counts | animator-vfx | sonnet | own | PASS in G2 (SetupBosses 0, BagBoss edit 0 / play 0 + 0, FightBackFx/z1t0 142/0 after windupStill, StandIns 12/0, review line go pad moved, tier-0 patches 1-3 applied); on-screen UNVERIFIED | `verification/m5-b2-bag-boss.md` |
| M5-HZ-1 L | Hazards 2-6 detail (look review F12) | scripter | sonnet | own | PASS in G2 (BuildHazards 0 failed, CheckSkin 13/0 with the stub keys, Hazards a-c, HazardWay 32/0); on-screen UNVERIFIED | `verification/m5-hz1-hazards.md` |
| G2 L | Wave 2 gate + `E2E/m5` (fresh in-memory profile) | integration scripter | opus | own | RUN 2026-11-29 (scripter-g2): profile guard in code; every wave-2 check + full regression PASS but ScreensZoneCard Z7 (FX-2); see the report | `verification/m5-g2-gate.md` |

### Wave 3: map fill-in, fun pass, analytics, sounds, leftovers
| Id | Task | Owner | Model | Studio | Status | Evidence |
|---|---|---|---|---|---|---|
| M5-WF-1 L | G3 hub fill-in | builder | sonnet | own | TODO | `verification/m5-wf1-hub-fill.md` |
| M5-WF-2 L | G3 zones fill-in, landmarks, skyline | builder | sonnet | own | TODO | `verification/m5-wf2-zone-fill.md` |
| M5-UF-1 | G4 fun pass: Shop, Spin, Starter, Confirm, Prompts; `mult` icon (F13) | gui-designer | sonnet | G | CODE DONE 2026-11-29 (UNVERIFIED: G3 runs + on-screen look; `mult` x2 icon not regenerated) | `verification/m5-uf1-fun-screens-a.md` -> `m5-uf2-fun-screens-b.md` |
| M5-UF-2 | G4 fun pass: Upgrades (F8/F9), Rebirth, Settings, Bag, Boss, Offline, Pets | gui-designer | sonnet | G | CODE DONE 2026-11-29 (UNVERIFIED: Names patch + G3 runs + on-screen look; boost chip, Huss ring, reveals built here) | `verification/m5-uf2-fun-screens-b.md` |
| M5-AN-1 | G14 analytics: AnalyticsService, call sites in older systems | scripter | sonnet | G | CODE DONE, UNVERIFIED (G3 runs Analytics/a, /b) | `verification/m5-an1-analytics.md` |
| M5-EV-1 | Event zone arrow | scripter | sonnet | G | CODE DONE, UNVERIFIED (G3: EventGuideProbe) | `verification/m5-ev1-event-arrow.md` |
| M5-S-3 | Sound tiers B, C and the rest of M5 wired (`music` held) | audio-specialist | sonnet | G | TODO | `verification/m5-s3-sounds.md` |
| M5-LF-1 | Brawl Badger recolour + portrait (F11) | modeler-3d | sonnet | none | TODO | `verification/m5-lf1-badger.md` |
| M5-TUT-FIX L | G15 tutorial never drawn in a real session (+ ScreensZoneCard Z7 from FX-2) | scripter | opus | own | FIXED 2026-11-29 (scripter-tutfix): cause = the join's Tutorial.State sent before the client's handler exists (lost); the client now asks (Advance step 0). Also fixed: CLAIM card closed by the T13 answer; TutorialReset set before play was dropped; zone card over the Huss button (yields + owed). Live: TutorialLive walk 138/0 (all 14 steps, 3 sizes), skip 6/0, rejoin/done-profile watch OK; ScreensTutorial 6058/0, ScreensZoneCard 328/0, Tutorial a/e/f 18/9/6 /0. Open: T6 counter lesson skipped by a 3-huss Brute kill (patch for F-1), T4 0.2 s (designer); on-screen UNVERIFIED | `verification/m5-tutorial-live.md` |
| M5-TUT-FIX-2 | Tutorial look: a card over T1, hole read as opaque, arrow on the card, T6 hole lag (+ look review M1, M4a-e) | scripter | opus | own | FIXED 2026-11-29 (scripter-tutfix2): the card was the GOT IT grant sent for a join's pass answer (Shop now grants only non-fresh changes); every auto-opening screen is held by Controllers/Tutorial.later and runs after done/skip; hole was clear (card seen through it); T1 hole = pad + Bag; arrow above/away from the avatar; world targets projected every frame at Camera+1; T14 card now leaves (Kit.celebrate close bug); cash "$0". Live: TutorialLive walk 287/0 (repro on base 257/29), skip 11/0; ScreensTutorial 6058/0, ScreensC 5169/0, ScreensZoneCard, UiLook PASS. Robux not run (G4). On-screen UNVERIFIED | `verification/m5-tutorial-live-2.md` |
| G3 L | Wave 3 gate | integration scripter | opus | own | DONE 2026-11-29 (edit + play regression PASS after fixes; E2EG3 22/0, TutorialLive 137/1, Analytics 31/0 13/0; open rows in the file: hub loaded parts, T6 hole 4.6 px, EV-1 e8; on-screen list UNVERIFIED) | `verification/m5-g3-gate.md` |
| M5-PERF-1 L | First M5 measurement vs the new budget, streaming radius | performance-optimizer | opus | own | MEASURED at G3 by scripter-g3 (all budgets PASS but loaded parts: radius set 512, hub 6,516 > 6,000 OPEN; phone FPS / heat UNVERIFIED) | `verification/m5-g3-gate.md` section 5 |

### Wave 4: quality reviews
| Id | Task | Owner | Model | Studio | Status | Evidence |
|---|---|---|---|---|---|---|
| M5-QA-1 | Exploit review (fight-back, rewards, referral, tutorial, boosts, hooks, receipts) | qa-exploit-reviewer | opus | none | DONE 2026-11-29 (paper, base 651f35c, nothing run): 0 MUST, 4 SHOULD (SF1 forged steady lag counters up to strikeAt + 0.45 - L: bound by measured ping, FX-1; SF2 taps counter + no fight time limit = any boss beatable with minutes: TEAM CALL game-designer first; SF3 T12 Advance not tied to ScreenOpened, FX-1; SF4 retired items on sale, manager, publish blocker), 12 notes; hooks/AgentGuard proven unreachable on Live; P1-P10 published-only | `audits/m5-exploit-review.md` (the brief's name, not the plan's `m5-qa1-...`) |
| M5-FR-1 | Friction, flow half (non-payer, first 20 minutes) | game-designer | opus | none | DONE 2026-11-29 (paper, base 651f35c): 15 findings, 8 S fixes for W5 (5 of them in files TUT-FIX-2 is editing: after it lands), 5 questions; M4-Q1 fixes 1-8 confirmed in; F10 events question still not in manager-todo | `audits/m5-friction.md` |
| M5-FR-2 | Friction, device half (4 sizes, touch, gamepad, keyboard) | gui-designer | sonnet | G | TODO | `audits/m5-fr2-devices.md` |
| M5-LK-1 | Look review, whole game | art-director | fable | none | DONE 2026-11-29 (read-only): hub, plots, zone 3, Bag Brute, arrow, pets, icons PASS from captures; HUD PASS with 2 MUST; tutorial FIX; every screen after the fun pass and zones 1, 2, 4, 5, 6 have NO capture = UNVERIFIED. 5 MUST (M1 no card during the tutorial, hole is not broken; M2 no studs under any glyph; M3 Pets tile icon + icon 40 px; M4 T1 hole/arrow/layer; M5 Starter card off-kit), 7 LATER, 12-shot wish-list, 10-shot package | `audits/m5-look-review.md` |
| M5-AU-1 | `/audit` | auditor | fable | none | TODO | `audits/m5-au1-audit.md` |
| M5-FE-1 | Feel pass review + listen list | animator-vfx + audio-specialist | sonnet | none | TODO | `verification/m5-fe1-feel.md` |
| G4 L | Device checks, policy pass, skin check, findings list | integration scripter | opus | own | TODO | `verification/m5-w4-findings.md` |

### Wave 5: fixes, gate, final performance
| Id | Task | Owner | Model | Studio | Status | Evidence |
|---|---|---|---|---|---|---|
| M5-FX-1 / W5-FIX-A | Rules and logic: fight clock (M5-GD-11), SF1 measured-ping counter, SF3 T12 on ScreenOpened, first Rare Rush at 5 min, newcomer wind-up ramp, friction S #2 #3 #5 #6 #8 (rule halves), EventGuide e8, hub streaming (Regions Nonatomic + Opportunistic) | scripter | opus | G | CODE DONE 2026-11-29 (nothing run: G5 runs FightClock/p,a,b,c,d,n (new), FightBack/a,c,c2, Fairness w1, Tutorial/d,j, Events/a, TextFit, World, SetStreamingModes, EGProbe, PerfStream; patches P1-P5 for ZoneCard, Controllers/Tutorial, Net comments, Analytics FightEnd) | `verification/m5-w5-fix-a.md` |
| M5-FX-2 / W5-FIX-B | UI fixes: no stud tile under any glyph (`Kit.clearUnder`), Pets icon at 40, Starter card on-kit, fight clock UI, next-goal toast, counter words, Upgrades "!" re-arm, a player-opened screen hides the tutorial dim, corner icon vs top bar | gui-designer | sonnet | G | CODE DONE 2026-11-29 (nothing run: G5 runs UiLook, TextFit, ScreensFight, ScreensTutorial, ScreensW5 (new), ScreensRewards/Event/ZoneCard, HudViews, UiFun; on-screen UNVERIFIED) | `verification/m5-w5-fix-b.md` |
| M5-FX-3 L | World fixes, budget levers | builder | sonnet | own | TODO | `verification/m5-fx3.md` |
| G5 L | M5 gate H1-H32 | integration scripter | opus | own | RUN 2026-11-29: 28 PASS / 2 FAIL (H26 assets = manager-todo 2c; H27 hub gate 6,142 loaded parts > 6,000 at radius 448 -> PERF-2) / 2 UNVERIFIED (H31 no /audit file, H32 = PERF-2). Cross-system bug fixed: T12 never completed (Upgrades open never reported). Place NOT saved; on-screen list in the report | `verification/m5-gate-run.md` |
| M5-PERF-2 L | Final performance, section 13 | performance-optimizer | opus | own | TODO | `verification/m5-perf2.md` |
| M5-PR-1 | UNVERIFIED list, two-device checklist, review package | producer | sonnet | none | TODO | `review-m5.md` |

### Main session (in order)
| Id | Step | When | Status |
|---|---|---|---|
| M5-OS0..OS3 | On-screen looks after G0-G3 (phone emulator; list and hooks in the plan, "Waves at a glance") | after each gate | TODO |
| M5-UP2 | Upload I-1 icons; S-1 fight sounds (W1); bag boss and arrow FBX import under the group + portrait (end of W1); tiers B/C + M5 sounds, badger portrait, `mult` icon (W3) | W0-W3 | TODO |
| M5-OWN L | Re-import the 58 user-owned meshes/textures under the group (M4 F12 / H26) | W3 | TODO |
| M5-SAVE | File > Save to Roblox after every gate and import; never wipe the test profile | each wave | TODO |
| M5-V | Gate rows "seen by the orchestrator" V1-V15 | after G5 | TODO |
| M5-COMMIT | Local commit at the M5 close (per accepted wave if the manager says yes) | M5 close | TODO |

### Blocked, deferred, dropped
- BLOCKED: manager: the 30 other bosses (no yes on the six recorded; Q8); the Referral Rewards banner (after one day live); five steal items off sale (2a); pet prices (Q12); group join setting; music licence.
- DEFERRED: M5-F10-4 cross-server Titan callouts and Titan Hour (not in the M5 notes; question); removing the review line (M6).
- DROPPED: home-pointing floor chevrons (M4-Q1 item 13), replaced by G2 (runway arrows removed).
- 2026-11-28 M5-I-1 icons cut (6, 2.0 credits): see verification/m5-i1-icons.md. Awaiting art-director PNG look, then upload.
- 2026-11-28 M5-I-1 follow-up: crown, chestClosed, chestOpen added; bossBag redone to the block-out (2.0 credits).
- 2026-11-29 M5-HZ-1 BUILT (builder-hz1): hazards 2-6 voxel models, BuildHazards/World/HazardWay PASS, ZFIGHT 0; on-screen UNVERIFIED: verification/m5-hz1-hazards.md
- 2026-11-29 W1-FIX CHECK (scripter-w1fix, opus): bosses notice and face a player (TEAM CALL M5-W1F-1), one position source for model/tag/ring (77-stud render offset fixed), WorldLabel screen-space cap + HUD shrink-out, FIGHT prompt word, held pose cleared, swayer reel lift, AudioM5 47/0, RESOLVE_S 0.45, voxel arrow wired. W1Probe 15/0; on-screen UNVERIFIED: verification/m5-w1-fixes.md
- 2026-11-29 M5-WF-1/WF-2 BUILT (builder-wf): hub + plots + six zones + skyline filled, World 39/0, WorldHub 13/0, ZFIGHT 0, jump tests PASS; on-screen UNVERIFIED: verification/m5-wf-world-fill.md

## M6 rows as they stood before the handoff (moved 2026-11-30; statuses on them were stale)
## M6: the manager's M5 playtest notes (map decoration redo, music, feel, HUD, the 30 creatures)
Plan `requirements/m6-plan.md` (waves, hot-file owners, budgets, main-session list), gate `requirements/m6-gate.md`. Spec: the map note, N1-N16, blocker answers in `decisions.md`. **The layout stays; the decoration is redone from mockups the manager picks (STOP R1, the only stop).**
Rules: code-only tasks never take the `studio` lock; one integration agent per wave holds it for the gate; L = takes the lock itself; no W1 task opens a file in M6-BUG's diff until BUG returns; every player-facing task has a real-play probe row. At most two building Opus agents at once.
Quality passes: Function in W1/W2; Friction FR-M6 + FL-M6, Feel FE-1 + FE-M6, Look A-2/A-3/LOOK rows + LK-M6 (W3); the manager's playtest after M6. Nothing here is a prototype: every feature gets all five.

### In flight
| Id | Task | Owner | Model | Studio | Status | Evidence |
|---|---|---|---|---|---|---|
| M6-RS | Map decoration research + roautomation.dev | general | sonnet | none | IN PROGRESS | `requirements/m6-map-research.md` |
| M6-DB | Steal items off sale, pet passes (4 new, 3 renamed), mesh ownership check | general (Chrome) | sonnet | none | IN PROGRESS | `verification/m6-dashboard.md` |
| M6-BUG L | N1, N3, N5, N6, N8, N12 | scripter | opus | own | DONE (function, measured in real play sessions; on-screen list UNVERIFIED for the main session; two-device invite rows on the release list; TextFit's 3 G9 badge FAILs come from the HUD work, not this diff) | `verification/m6-playtest-bugs.md` |

### Wave 0: references, design, contract, candidates (start now)
| Id | Task | Owner | Model | Studio | Depends on | Status | Evidence |
|---|---|---|---|---|---|---|---|
| M6-CAP | Captures: map references (7 parts), M5 12-shot wish-list, HUD + screens at 874 x 402 | main | n/a | own | none | TODO | `verification/m6-cap/README.md` |
| M6-GD-1 | Day-7 special design (N7), hit weight table (N15), bag chain numbers (N10), sell confirm numbers (N12) | game-designer | opus | none | none | DONE (paper, 2026-11-29; special = Champ Roo, TEAM CALLs M6-GD1-1..5) | `requirements/m6-design.md` |
| M6-CT-1 | M6 contract (special id, Day7 block, Feel info fields, Audio areas, keys, hooks) | tech-lead | opus | gate (G1) | GD-1 | DONE (code; `ContractM6` 42 rows UNVERIFIED until G1 runs it; Assets.lua store patch for OWN-1/G1) | `verification/m6-ct1-contract.md`, `requirements/m6-contract.md` |
| M6-AU-0 | Free Creator Store music candidates (lobby, lane), heavy hit ladder, bag chain hits, softer wind, listening page | audio-specialist | sonnet | none | none | TODO | `verification/m6-au0-sounds.md` |
| M6-UI-0 | Two-column HUD proposal (N4), zone card size (N13), reveal fallback rule (N11) | gui-designer | sonnet | none | none | TODO | `requirements/m6-hud.md` |
| M6-A-2 | Where the chunky button look is overused, and the quiet variants (N16) | art-director | sonnet | none | CAP (c) | TODO | `requirements/m6-button-look.md` |
| M6-CR-A1 | Creature looks batch A (zones 1-2, 10) + the day-7 special | art-director | opus | none | GD-1 (special) | DONE 2026-11-29 (10 + Champ Roo specced; triangle budget by tier, TEAM CALL M6-CA1-2: producer to patch CR-M1 row + gate K18 before CR-M1 starts; no block-out renders made) | `requirements/m6-creatures-a.md` |
| M6-AUD | `/audit` (closes M5 H31) | auditor | fable | none | none | DONE 2026-11-29 (1 P0, 9 P1, 12 P2; paper, nothing run; fixes below) | `audits/m6-audit.md` |
| M6-A-1 | Map mockups: hub lobby, plot, zone 1, zone 3 or 5, gate, hazard, skyline; 2 directions where the estimate allows; Higgsfield (budget 14, cost before / balance after) through FigCraft; contact sheet | art-director | fable | none | RS, CAP (a) | DONE (art-director, 2026-11-29): 10 mockups, 6 boards + contact sheet; 10.0 Higgsfield credits, balance 20.24 -> 10.24. Look: UNVERIFIED until the manager picks (R1) | `requirements/m6-map-mockups.md`, `requirements/m6-map-mockups/contact-sheet.png`, `.../m6-map-mockups.figcraft` (opened in the app) |

### STOP R1: BLOCKED: manager (the one M6 stop)
| Id | Step | Status |
|---|---|---|
| M6-R1 | The manager picks A or B per part from `requirements/m6-map-mockups/contact-sheet.png` (three questions: direction, smooth shapes with studs, small lights; recommendation A + 3 pieces of B) (the main session opens the `.figcraft` and sends the sheet). Optional on the same message: the music listening page, the HUD layout PNGs (defaults go ahead). W1 and creature batch B keep running; only the world build (W2) waits | BLOCKED: manager (after A-1) |

### Wave 1: sound, feel, HUD, day 7, creatures A, ownership (runs during the pick)
| Id | Task | Owner | Model | Studio | Depends on | Status | Evidence |
|---|---|---|---|---|---|---|---|
| M6-AU-1 | Music by area + crossfade, no hub wind, lane wind -6 dB only while running, hit layers by weight, bag chain hits | audio-specialist | sonnet | gate | AU-0, CT-1, uploads | CODE DONE, gate runs UNVERIFIED (AudioM6 + AudioM6Probe; listen UNVERIFIED) | `verification/m6-au1-audio.md` |
| M6-FE-1 | Bag flash/shake/swing, chains amplify; getting hit by weight | animator-vfx | sonnet | gate | GD-1, CT-1 | DONE (code + checks written; UNVERIFIED until the gate runs `checks/FeelM6.lua` and the real-play probe) | `verification/m6-fe1-feel.md` |
| M6-UI-1 | Two-column HUD, smaller zone card, quiet buttons, no empty picture, N5 label look, L5-L7 | gui-designer | sonnet | gate | UI-0, A-2, BUG, CT-1 | BUILT, UNVERIFIED (code only; gate runs in `verification/m6-ui1-screens.md`) | `verification/m6-ui1-screens.md` |
| M6-D7-1 | Day 7 grants the special | scripter | opus | gate | GD-1, CT-1, BUG | CODE DONE, gate runs UNVERIFIED (Rewards f 23 rows + probe, Saving d +5, ContractM5 D9/F3/F4); patch for UI-1 `Ui/ScreenFun.lua:210` | `verification/m6-d7-1-special.md` |
| M6-CR-M1 | Batch A + special models, renders | modeler-3d | sonnet | none | CR-A1 | DONE 2026-11-29 (11 FBX + sheet; ram 292 tris over cap; import UNVERIFIED) | `verification/m6-cr-m1-models.md` |
| M6-MO-1 | Walks to the scorpion's quality (N14), moves and signatures for batch A | animator-vfx | sonnet | gate | CR-A1 | TODO | `verification/m6-mo1-motion.md` |
| M6-OWN-1 | Group upload route tested on one mesh, then the ~65 re-uploaded, id map to G1 | main + general | sonnet | own | DB | TODO | `verification/m6-own1-ownership.md` |
| M6-CR-S1 L | Batch A in the game (setup, Models rows, portraits) | animator-vfx | sonnet | own | CR-M1, MO-1, import | TODO | `verification/m6-cr-s1-batch-a.md` |
| G1 L | Wave 1 gate (+ RemoveReviewLine, OWN-1 ids, music load test, all probes) | integration scripter | opus | own | all W1 | DONE 2026-11-29, 3 FAIL open (not saved, not committed): 188/188 + 175/175 compile, ContractM6 42/0, SaveFix 32/0, every new check 0 FAIL but ScreensM6 182/3; full M1-M5 play list 123 calls green after re-runs except FightBackFx z3z4 156/2; real play: tutorial 290/0, music by area + both store ids load, hits, bag, day 7, review place, HUD at the Studio size PASS; batch A legged feet 7 FAIL; Assets 2/0 and 206/206 meshes group-owned, `_olduser` deleted. FAIL owners: phone ring vs right column (gui-designer), z3z4 reel (animator-vfx), legged toes + ram drift (animator-vfx). The review line is KEPT as the manager's review place (TEAM CALL M6-G1-1). ON-SCREEN list in the file | `verification/m6-g1-gate.md` |
| MO-FIX-1 | G1 FAIL 3 (legged toes, ram drift) + FAIL 2 (z3z4 reel) | animator-vfx | sonnet | own | G1 | DONE 2026-11-30 (not saved, not committed): walks plant the lowest foot CORNER (Lib.plantFeet, _geo feet); MovesM6 159/0 on the real template; MovesM6Real 10 creatures 50/0; ram drift was the probe's frame order (fixed in the probe); reel: the check's guard reference (fixed, every frame, guard lowest over a loop), FightBackFx z1z2 / z3z4 / z5z6+z1t0 0 failures; MovesM3 0 FAIL. ON-SCREEN list in the file; open: z3_t3 guard sway corner -0.23 studs | `verification/m6-mo-fix1.md` |

### Wave 2: the world from the picked mockups (after R1), zone by zone
| Id | Task | Owner | Model | Studio | Depends on | Status | Evidence |
|---|---|---|---|---|---|---|---|
| M6-A-3 | Build spec: kit (27 meshes + native parts), ambient tags, lights, per-area recipes, budgets, built-as/dropped list | art-director | fable | none | R1 | DONE (paper; nothing built or measured) | `requirements/m6-map-build-spec.md` |
| M6-KIT-1 | Kit meshes in Blender | modeler-3d | sonnet | none | A-3 | DONE (27 FBX + ripple.png + renders; import and in-Studio look UNVERIFIED) | `verification/m6-kit1-meshes.md` |
| M6-KIT-1b | Kit meshes redone round and smooth (direction A) | modeler-3d | opus | none | KIT-1 look | DONE (27 FBX `assets-src/models/m6/kit_b/`, 10,033 tris, 4 assembly renders; import and in-Studio look UNVERIFIED; fish faces sideways to its jump: orchestrator call) | `verification/m6-kit1b-meshes.md` |
| M6-AMB-1 | Ambient life controller | animator-vfx | sonnet | gate | A-3 | CODED, UNVERIFIED (edit-mode check + real-play probe await the gate; stand-in tags only until KIT-1) | `verification/m6-amb1-ambient.md` |
| M6-LT-1 | Lighting and atmosphere to the mockups | lighting-specialist | sonnet | gate | A-3 | TODO | `verification/m6-lt1-lighting.md` |
| M6-B-HUB L | Hub lobby, plots, hub gate (+ L3, L4) | builder | sonnet | own | A-3, KIT-1 import | BUILT AND CHECKED IN STUDIO (phase 2, 2026-11-30): BuildHub 25/0, BuildPlots 30/0, Plots8 0 fail, WorldHub 25/0, hub_look 7/7, amb_hub 5/5; hub 2,446 parts, plots 952, loaded at the gate 5,492; the look (orchestrator) is open | `verification/m6-b-hub.md` |
| M6-PERF-H L | Early perf at the hub gate (closes M5 H27) | performance-optimizer | opus | own | B-HUB | DONE 2026-11-30: hub gate 5,823 loaded parts PASS, draw calls / Ambient PASS, hub-centre triangles 87k vs 70k FAIL (cuts proposed, none applied), LIGHTS_ON_TOUCH stays false; phone UNVERIFIED | `verification/m6-perf-h.md` |
| M6-B-Z1..Z6 L | Zones 1-6, one at a time; each after the look at the last (L2 in zone 3) | builder | sonnet | own | A-3, KIT-1, previous LOOK | TODO | `verification/m6-b-z<n>.md` |
| M6-B-Z1 L | Zone 1 redecorated | builder | sonnet | own | B-HUB | BUILT AND CHECKED IN STUDIO (2026-11-30): BuildZone1 PASS, WorldZ1 20/0, World 39/0, WorldHub 25/0, HazardWay 32/0, amb_z1 5/5 (z1_moves 6/6); Region 653 -> 643 parts, kit 59,951 triangles; hub lantern value fixed; the look (orchestrator) is open | `verification/m6-b-z1.md` |
| M6-B-Z5 L | Zone 5 redecorated | builder | sonnet | own | B-Z4 | BUILT AND CHECKED IN STUDIO (2026-11-30, not saved, not committed): BuildZone5 PASS, WorldZ5 19/0, World 39/0, HazardWay 32/0, amb_z5 5/5; on-screen list in the file | `verification/m6-b-z5.md` |
| M6-B-Z6 L | Zone 6 redecorated | builder | sonnet | own | B-Z5 | BUILT AND CHECKED IN STUDIO (2026-11-30, not saved, not committed): BuildZone6 PASS, WorldZ6 20/0, amb_z6 5/5; on-screen list in the file | `verification/m6-b-z6.md` |
| M6-B-SKY L | Skyline | builder | sonnet | own | B-Z6 | BUILT AND CHECKED IN STUDIO (2026-11-30, not saved, not committed): BuildSky 84 parts PASS, WorldSky 14/0, amb_sky 3/3, hub gate view 5,750 loaded parts (<= 6,000, target 5,700 missed by 50); WorldHub shows plots 1,016 > 960 (not mine); zone 4 trail colour fixed (WorldZ4 19/0) | `verification/m6-b-sky.md` |
| M6-AU-2 | Point sounds for the new life | audio-specialist | sonnet | gate | A-3, G1 | TODO | `verification/m6-au2-points.md` |
| M6-CR-A2/M2 | Creature batch B (zones 3-4): looks, models | art-director / modeler-3d | opus / sonnet | none | CR-A1 accepted at G1 | A2 DONE (`requirements/m6-creatures-b.md`; squid + kraken need the new floater type 7); M2 TODO | `verification/m6-cr-m2-models.md` |
| M6-CR-S2 L | Batch B in the game | animator-vfx | opus | own | CR-M2, import | DONE (code + Studio checks; on-screen look UNVERIFIED; 2 FightBackFx tolerance rows open, see evidence) | `verification/m6-cr-s2-batch-b.md` |
| G2 L | Wave 2 gate (world rebuild from empty, 300 s walk at render) | integration scripter | opus | own | all W2 | DONE 2026-11-30 (not saved, not committed): 7 patches + anchor chain built (M6-G2-1..8); every edit check 0 FAIL after 2 fixes (Gate edit order, Ambient check isolation); play list 123 calls + stub list: every FAIL passed alone in a fresh session (CoreLoop/a authority row order-dependent, open); ZoneWalk walk 6/6 + jump 19/19; MovesM3 calls 1-3 179/179/13; tutorial overlay hidden in the review place PASS in real play. Open: join hitch from 38 hidden pad templates + the review line's driver (M6-G2-11 -> PERF-F; remove the review line before publishing); 300 s walk at render and the ON-SCREEN list UNVERIFIED | `verification/m6-g2-gate.md` |

### Wave 3: last creatures, final perf, quality passes, the M6 gate
| Id | Task | Owner | Model | Studio | Depends on | Status | Evidence |
|---|---|---|---|---|---|---|---|
| M6-CR-A3/M3/S3 | Creature batch C (zones 5-6) | art-director / modeler-3d / animator-vfx | opus / sonnet / sonnet | own (S3) | CR-S2 | A3 DONE (`requirements/m6-creatures-c.md`; no new body type, Orbit Jelly needs CR-S2's floater); M3 DONE; S3 DONE (code + Studio checks, 0 stand-ins left; CR-S2's mammoth row closed: the check, not the move; on-screen look UNVERIFIED) | `verification/m6-cr-s3-batch-c.md` |
| M6-PERF-F L | Final performance, style guide s13 (closes M5 H32) | performance-optimizer | opus | own | G2, CR-S3 | DONE 2026-11-30 (not saved, not committed): pad templates no longer animated (35 -> 0, BossMoves:HB 0.88 -> 0.01-0.07 ms), review line runs only with a player at it, placed/carried bosses warmed, Ambient deadline kept per piece (peaks 0.30-0.33 vs 0.32), radius 448 -> 384 (zone 1 5,920 / zone 3 5,919 / hub gate 5,454 shipped, PASS); hub own world 61k PASS, hub centre full view 81-88k FAIL (zone 1 through the gate); skyline rendered <= 4.5k; lights stay off; checks re-run 0 FAIL (FightBack c2/d/e order-dependent, pass alone). UNVERIFIED: phone, full plot at join, on-screen list | `verification/m6-perf-f.md` |
| M6-FR-M6 | Friction, device half (new HUD) | gui-designer | sonnet | gate | G2 | TODO | `audits/m6-fr-devices.md` |
| M6-FL-M6 | Friction, flow half | game-designer | opus | none | G2, OS2 | TODO | `audits/m6-friction.md` |
| M6-FE-M6 | Feel review + listen list | animator-vfx + audio-specialist | sonnet | none | G2 | TODO | `verification/m6-fe-review.md` |
| M6-LK-M6 | Look review vs the picked mockups | art-director | fable | none | G2, looks | TODO | `audits/m6-look-review.md` |
| G3 L | The M6 gate K1-K29 | integration scripter | opus | own | all W3 | TODO | `verification/m6-gate-run.md` |
| M6-PR-1 | UNVERIFIED list, two-device checklist, review package | producer | sonnet | none | G3 | TODO | `review-m6.md` |

### Audit fixes (from `audits/m6-audit.md`, 2026-11-29; K24 needs the P0 and P1 rows closed; suggested models, the main session decides)
| Id | Task | Owner | Model | Studio | Depends on | Status | Evidence |
|---|---|---|---|---|---|---|---|
| M6-AF-1 | **P0 A1** a joiner during a leaver's save gets no plot: free the plot before the yielding leave or make `assignPlot` wait (30 s), else kick with a line; `Saving` row with a held write | scripter | opus | gate (G1) | none (`Data/Session.lua`, no W1 owner) | CODE DONE 2026-11-29 (M6-SAVE-FIX, data-engineer opus: plot freed after the leaving hooks and before the final write; joiner waits up to 40 s, then a kick line; `checks/SaveFix.lua` A1 rows; gate run UNVERIFIED) | `verification/m6-save-fix.md` |
| M6-AF-2 | **P1 A2** `Shop.buy` refuses developer products while the profile is not saving (`notSaving`), plus a persistent HUD chip (patch for UI-1's `Ui/Hud.lua`) | scripter + gui-designer | sonnet | gate (G1) | UI-1 for the chip | SERVER DONE 2026-11-29 (M6-SAVE-FIX: products refused `notSaving`, no prompt; receipts NotProcessedYet checked; skin key patch for G1; HUD chip still open for UI-1) | `verification/m6-save-fix.md` |
| M6-AF-3 | **P1 A3** button prices from `GetProductInfo` on the server (cached, in `Shop.State`), BUY when unknown; the skin list is the Studio fallback | scripter + gui-designer | sonnet | gate (G1) | none | CODE DONE 2026-11-29 (M6-SAVE-FIX: server cache + `Shop.Prices`; `Ui/Shop.price` reads it, every price button goes through it; skin fallback on failure; gate run and two-region look UNVERIFIED) | `verification/m6-save-fix.md` |
| M6-AF-4 | **P1 A4** inputs for CT-1 / D7-1: the special in `Ids.parseCreature`, `Ids.rarityOf` and every tier-indexed reader in one change, `Schema.VERSION` 5 with a no-op migration, `Saving` round trip | tech-lead (CT-1), scripter (D7-1) | opus | gate (G1) | folded into CT-1 and D7-1 | CT-1 half DONE (ids, rows, v5 no-op step); D7-1 half CODE DONE (Saving d round trip with the special, UNVERIFIED) | their evidence files |
| M6-AF-5 | **P1 A5** PERF-H and PERF-F measure zone 1 and zone 3 mid with stream-out really happening, client memory by category; else the row is UNVERIFIED, not PASS | performance-optimizer | opus | own (PERF-H) | B-HUB | PERF-H part DONE: after a real walk z1 6,254 / z3 7,055 loaded (FAIL, pre-zone-build), stream-out seen (hub 2,446 -> 2,006); memory tags are the Studio process; phone UNVERIFIED; zones to PERF-F PERF-F DONE: after a real walk at radius 384 z1 5,920 / z3 5,919 (shipped, PASS; +373 in Studio for the review line), hub and plots stream out at zone 3; phone UNVERIFIED | `verification/m6-perf-h.md` |
| M6-AF-6 | **P1 A6** `bossSold` feel row and a cash sound for both sales (placed and carried) | animator-vfx (FE-1), audio-specialist (AU-1) | sonnet | gate (G1) | BUG returned | TODO | `verification/m6-fe1-feel.md` |
| M6-AF-7 | **P1 A7** release rule on PR-1's checklist: nothing paid on sale while `StandIns` > 0 | producer (PR-1) | sonnet | none | G3 | TODO | `review-m6.md` |
| M6-AF-8 | **P1 A8** inputs for FR-M6: five missing rows in `docs/controls.md` (Upgrades, Pets, Rewards, placed SELL, Upgrades buy), gamepad reach after the HUD move | gui-designer (FR-M6) | sonnet | gate | G2 | TODO | `audits/m6-fr-devices.md` |
| M6-AF-9 | **P1 A9** a carrier held above the lane (jump apex + 4 studs for 1.5 s) is pulled back like a teleport | scripter | opus | gate (G1) | none (`Systems/Carry.lua`) | TODO | `verification/m6-af9-carry-height.md` |
| M6-AF-10 | **P1 A10** predicted stalls: hide non-step prompts in the tutorial (a), cut or reword "Visitors from other zones" on the zone card (b), the Rush reveal card obeys the zone card's guard (c) | scripter (a), gui-designer UI-1 (b, c) | sonnet | gate (G1) | BUG returned | TODO | `verification/m6-ui1-hud.md` |
| M6-AF-11 | **P2 B1-B9** in one small pass: join pop-up chain (TEAM CALL), `SaveState` analytics event, `Net.rateOk` for a gone player, the two Studio asserts and the Punch stats sweep, delete `Pets.OFFER`, sound preload in two calls, erasure note | scripter, game-designer, audio-specialist | sonnet | gate (G3) | G2 | TODO | `verification/m6-af11-p2.md` |
| M6-AF-12 | **World inputs for A-3** (audit section 6 + B10, B11): critters never read as bosses, no ambient motion at hazard throats, clearance over the lane for a carried boss, collision flags off on decoration, judged with the HUD on at 874 x 402 | art-director (A-3) | fable | none | R1 | TODO | `requirements/m6-world-build.md` |

### Main session (in order; detail in the plan's "Main-session list")
| Id | Step | When | Status |
|---|---|---|---|
| M6-MS-CAP | CAP captures | now | TODO |
| M6-MS-FC | Open the mockups `.figcraft` in the app; send the contact sheet; record picks; report credits | after A-1 | TODO |
| M6-MS-UP | Uploads to the group: hit and bag takes, creature portraits/icons per batch, L5/L6 icons, point sounds (music is referenced, not uploaded) | W1-W3 | TODO |
| M6-MS-IMP | Imports by the OWN-1 route: creature batches A, B, C; the kit | W1-W3 | TODO |
| M6-MS-LOOK | OS1 after G1; LOOK-HUB, LOOK-Z1..Z6, LOOK-SKY each beside its mockup before the next build; OS2 after G2; gate S1-S18 after G3 | each step | TODO |
| M6-MS-SAVE | File > Save to Roblox after every gate, import and accepted zone; never wipe the test profile | each | TODO |
| M6-MS-COMMIT | Local commit after each accepted wave gate (G1, G2, G3); never push | each gate | TODO |

### Blocked, deferred, dropped
- BLOCKED: manager: M6-R1 the mockup pick (after A-1); the Referral Rewards banner (after one day live, yours); publishing.
- If OWN-1 finds no group route: `BLOCKED: manager` with exact steps (in `manager-todo.md`).
- DEFERRED (defaults, decision 24): cross-server Titan Hour and callouts.
- Moved: M5 PERF-2 -> M6-PERF-H (after the hub rebuild; measuring the old decoration would be wasted).

- 2026-11-29 M6-UI-0 gui-designer: code built, unverified; evidence requirements/m6-hud.md; waits on gate runs (HudColumnsProbe).

- 2026-11-29 M6-AU-0 (audio-specialist): sound map, candidates page (29 cands), 16 effect files to upload, music ids chosen (lobby 9046515443, corridor 9046513297). Needs: upload, G1 preload. See requirements/m6-sound-map.md.
- 2026-11-29 M6-A-3 art-director: spec written (`requirements/m6-map-build-spec.md`); two style-guide lines changed in `pack/style-guide.md`; TEAM CALLs M6-A3-1..14. Unblocks KIT-1, AMB-1, LT-1. Open: O-2 the kit upload (27 meshes + 1 texture) needs logging as covered by the pick before the IMPORT; PERF-H owns the mesh-id line, the lights-on-touch flag and the hub gate number.

- M6-LT-1 lighting: values written (colour shift, haze, desktop rays, zone 5), SetupLighting gets ZONE preview; scans pass; on-screen checks UNVERIFIED (`verification/m6-lt1-lighting.md`).
- 2026-11-29 M6-AMB-1 animator-vfx: `Controllers/Ambient.lua`, `Config/Ambient.lua`, `checks/Ambient.lua`, `checks/AmbientProbe.client.lua`; evidence `verification/m6-amb1-ambient.md` (the tag contract for B-HUB..B-SKY). Starts itself (AUTO_START): no patch in Main. Open: gate runs, phone cost read by PERF-H, `LIGHTS_ON_TOUCH` flag.

- 2026-11-29 M6-UI-1 gui-designer: code built, unverified; evidence verification/m6-ui1-screens.md; waits on ScreensM6 (edit) + ScreensM6Probe (real play).
- 2026-11-29 M6-MO-1 + M6-CR-S1 (code) + REV-1 animator-vfx: moves for batch A and the special (charger, flyer, legged sets, 9 signatures), Models rows real, all re-import ids wired, SetupBosses extended (neon welds), the review place holds every modelled creature (`studio/BuildReviewLine.lua`, E hold / F next); code written, NOTHING RUN; evidence `verification/m6-mo1-moves.md` (gate run order, StandIns patch, on-screen list).
