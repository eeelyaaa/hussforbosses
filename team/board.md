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


## M3: closed (2026-11-28, commit 612b32e)
Gate `verification/m3-gate-run.md`: 19 PASS, 1 FAIL (G10 asset ownership, carried to M5 as H26), 2 UNVERIFIED (G21, G22). Rows: `board-archive.md`.

## M4: closed (2026-11-28, commit 8eaeaa3; M5 start 8591829)
Gate `verification/m4-gate-run.md`: 7 PASS, 3 FAIL (asset ownership -> M5 H26; FightCamera at 2208 x 487 -> M5-F-2; PetsClient probe isolation -> G0), 4 UNVERIFIED (sound rows, second client, Perf136 re-run -> M5 waves). Review package `review-m2-m4.md`; the manager played and gave G1-G16, P1-P6 (`decisions.md`). Rows: `board-archive.md`.

## M5: closed (2026-11-29, commits up to 1d70f36)
Gate `verification/m5-gate-run.md`: 28 PASS, 2 FAIL (H26 asset ownership -> M6-OWN-1 / K21; H27 hub gate 6,142 loaded parts -> M6-PERF-H / K5), 2 not run (H31 `/audit` -> M6-AUD / K24; H32 PERF-2 -> M6-PERF-F / K6). Review `review-m5.md`; the manager played and gave the map note + N1-N16 (`decisions.md`); every open decision settled at its default (`manager-todo.md`, M6 section). Rows: `board-archive.md`.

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
