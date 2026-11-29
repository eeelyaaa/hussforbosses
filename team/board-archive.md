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
