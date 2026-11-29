# Huss for Bosses: board

Owned by the producer. One line per task: id, task, owner, model, status, evidence link. Detail goes in
`requirements/` and `verification/`. Finished milestones are in `board-archive.md`.
Statuses: `TODO`, `IN PROGRESS`, `CHECK` (built, evidence owed), `DONE` (evidence in `verification/`),
`UNVERIFIED` (not looked at), `PROVISIONAL` (built on a default; question in `manager-todo.md`), `BLOCKED: manager`.
Quality passes per player-facing feature: Function, Friction, Feel, Look, Manager playtest.

## M1: closed (2026-11-25)
M1 closed: the Core loop gate passes, 30 PASS, 0 FAIL, 11 UNVERIFIED looks (`verification/m1-exit-checks.md`). Rows and final
statuses are in `board-archive.md`. Quality passes done: Function only (by plan). Follow-ups for later milestones:
`requirements/m2-carryover.md`. Nothing is `BLOCKED: manager` or `PROVISIONAL`; the manager's optional steps are in
`manager-todo.md`.

## M2: closed (2026-11-26)
M2 closed: the gate passes 27/27 scripted rows (`verification/m2-gate.md`). On screen, O2, O3, O4 and the review line PASS; O1, O5, O6, O7, O8 and the crate TAKE are `UNVERIFIED` and listed in `manager-todo.md` as the M2 playtest. Rows and final statuses are in `board-archive.md`. Quality pass done: Function only (by plan). Follow-ups: `requirements/m2-carryover.md`. PROVISIONAL: Q1 to Q4 in `manager-todo.md`. The next milestone (M3, the world) is planned when the manager has reviewed M2.

## M3: World and UI (reconciled 2026-11-28; plan `requirements/m3-close-plan.md`; gate `requirements/m3-gate.md`; spec = the manager's feedback F1 to F11 in `decisions.md`)

- M3-23 world look fixes (builder-lookfix): F5 arrows and F6 gallows WRITTEN, Studio run, F7 slab identification and the jump test UNVERIFIED (no studio lock in 45 min); see `verification/m3-look-world-fixes.md`.
Counts: 39 DONE, 3 RUNNING agents, 20 LEFT, 5 DROPPED/DEFERRED, 3 BLOCKED: manager. L = holds the studio lock itself; G = checked in the orchestrator's gate turn.
Quality passes: Function done for everything below marked DONE; Friction at M4-Q1; Feel at M4; Look = M3-23; manager playtest at the M4 review.

### Running now
| Id | Task | Owner | Model | Status | Evidence |
|---|---|---|---|---|---|
| UI look pass (M3-31, M3-F6-2, M3-F9-6) | HUD tiles without studs and inconsistent; ScreensUp 1731/45; ScreensPets 414/1 | gui-designer | opus | DONE (checks): UiLook 316/0, ScreensUp 1776/0, ScreensPets 415/0, A/B/C, UiKit, HudViews 0 fails; on-screen look UNVERIFIED (orchestrator); Data change for shake/reducedMotion listed for the data owner | `verification/m3-ui-look-pass.md` |
| Gate fixes | Roam a 17/2, RoamClient 19/1, ClientPunch fight 9/1, Huss e, ShopClient | scripter | sonnet | IN PROGRESS (lock `scripter-gatefix`) | `verification/m3-w3-gate.md` |
| M3-06 | Exploit review: release huss, Training, Pets, roam start | qa-exploit-reviewer | opus | DONE (P, read from code): 0 must-fix, 4 should-fix (SF1 `beaten` lost on rejoin -> Roam owner; SF2 pet pass settle rule -> tech-lead decision; SF3 auto hold min hold -> Punch owner; SF4 retired items off sale = BLOCKED: manager, publish blocker), 10 notes; G1/G14/G16/G17/G18 security half PASS (paper); P1-P9 UNVERIFIED for the published build. **SF1-SF3 fixed and verified in Studio (scripter-sf, 2026-11-28; audit "Fixes": Huss a-d2, Pets a-c, Roam a-c, CoreLoop a, Saving a all 0 FAIL)** | `audits/m3-06-exploit-review.md` |

### Left: wave 1 (parallel, disjoint files)
| Id | Task | Owner | Model | Status | Evidence |
|---|---|---|---|---|---|
| W1-A = M3-18 + M3-19 + M3-17 L | Six hazards with the voxel log, six bag models and swap, stud water, Clouds sky, stream modes, World check; at most +150 parts | builder | sonnet | DONE (S: World 30/0, BuildHazards/Bags/Extras PASS, ZFIGHT 0, +102 parts; looks UNVERIFIED, list in the evidence) | `verification/m3-17-18-19-world.md` |
| W1-B = M3-21 G | Zone lighting controller (ZoneLight) | scripter | sonnet | CODE DONE, studio run pending (see evidence) | `verification/m3-21-zone-lighting.md` |
| W1-C = M3-F11-2 G | Save keys `settings.shake`, `settings.reducedMotion` | data-engineer | sonnet | TODO | `verification/m3-f11-2-settings-keys.md` |
| M3-35 L (main) | Upload 7 icons + 7 pet portraits + sell icon (Asset Manager; no Chrome), read ids back | main | n/a | TODO (before W2-B) | `verification/m3-35-uploads/` |

### Left: wave 2 (after wave 1, the UI look pass and the uploads)
| Id | Task | Owner | Model | Status | Evidence |
|---|---|---|---|---|---|
| W2-A = M3-28 + M3-22 + M3-43 L | Hazard way-through checks, plots wiring (raycast excludes, fight spots), hub walk times from 8 bag pads, Plots8 | scripter | sonnet | DONE (S; Plots8 final edit re-run owed) | `m3-28-hazard-checks.md`, `m3-22-plots-wiring.md`, `m3-43-hub-measure.md` |
| W2-B = M3-36 + M3-37 + M3-38 + F11-2 rows G | Icons wired in both skins, renders in wells, screens bound and gamepad order, Settings rows | gui-designer | sonnet | TODO | `m3-36-icons-in-place.md`, `m3-37-wells.md`, `m3-38-binding.md` |
| W2-C = M3-41 L | Performance: 136 placed, 30 roamers with auras, 8 carried, pets, roam traffic vs 2x contract; budgets | performance-optimizer | opus | DONE (measured 2026-11-28; FAIL lines routed: placed-boss triangles 763k at the hub -> Base distance budget (scripter) + voxel face merge (modeler/tech); floor CastShadow off (builder); phone FPS/memory UNVERIFIED, test plan in the report) | `verification/m3-41-performance.md` |
| W2-D = M3-23 | Look review incl. pets, auras, walled zones, new screens (needs the main session's screenshots) | art-director | opus | DONE (review): hub, plots, zone 1, log, six bosses PASS; FIX M3: F1 HUD slot colours, F2 roamer tags, F3 pet size/slots, F4 pets icon, F5 floor arrows, F6 bag gallows, F7 floating slab; M4: F8 to F13. Phone captures owed (10-shot wish-list); zones 2 to 6 and all screens but Upgrades UNVERIFIED | `audits/m3-23-look-review.md` |
| W2-E = M3-45 G | Asset inventory against `assets.md` | any | haiku | TODO (after uploads) | `verification/m3-45-inventory.md` |
| W2-F = M3-27 + M3-52 | Section 13 items written down; board, state, review list | producer | sonnet | TODO | `verification/m3-section13.md` |

### Close-out
| Id | Task | Owner | Model | Status | Evidence |
|---|---|---|---|---|---|
| M3-50 L (folds M3-07) | Gate wiring and run, G1 to G22; run the checks not run at the W3 gate | scripter | sonnet (opus on failure) | RAN 2026-11-28 (16 PASS, 3 FAIL, 3 UNVERIFIED): FAIL rows routed in the file (Feel peak, ScreensC offer, G2 stale checks and the fight camera); plus M3-41 fixes DONE (placed-boss budget, shadows, roamer pool) | `verification/m3-gate-run.md` |
| M4-INT | M3 gate close + M4 integration: G2/G9/G15 fixed, G10 checks written, AudioM4, SyncTest, BossFx Titan, Events, banner on the real server, Titan patches, E2E all/m4a/m4b, Perf with M4 load | scripter (integ2) | opus | DONE 2026-11-28: 19 PASS, 1 FAIL (G10 ownership: 58 user-owned meshes/textures, re-import is the main session's), 2 UNVERIFIED (G21 paper, G22 eyes); on-screen list for the main session in the file | `verification/m4-integration.md` |
| M3-51 | On-screen rows OS1 to OS8 + Feel list | main | n/a | TODO | `verification/m3-onscreen.md` |
| Save, commit | File > Save to Roblox; local commit in the game repo, no push | main | n/a | TODO | n/a |

### Done (evidence in `verification/`; S = Studio-verified, C = code only, P = paper)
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

### Dropped, deferred, blocked
- DROPPED as tasks: M3-15 and M3-16 (M3-14-4 built 6 props, a landmark and 2 mountains a zone; G6 amended to 6 a zone; saves about 60 parts), M3-12c (superseded by 12d), M3-40a and M3-26 (folded into F2-1 and F5-3), and the F8 drops listed in `requirements/m3-replan.md` section 1.
- DEFERRED: M3-44 optional paper brief for the 30 (idle slot, not a gate row).
- BLOCKED: manager: M3-B30 (30 boss designs, data, imports, renders; stand-ins meanwhile), M3-B32 (charger, flyer, floater moves; 30 signatures), M3-B33 (checks for 36 real models). Yes on the six, at the M4 review.
- Budget calls recommended in the close plan: hub + plots 3,434 vs 3,000 superseded by the 6,000 total (lever `FLOOR_CELL` 16); new world parts capped at +150.

## M4: Feel, sound, events (first cut after the reconcile; detail in `requirements/m3-close-plan.md` section 4). Stop after M4-52.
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
