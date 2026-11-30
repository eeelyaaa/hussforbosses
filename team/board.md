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

## M6: the manager's M5 playtest notes (built; waiting on the manager's playtest)
Handoff `handoff-m6.md`; two-device list `two-device-checklist.md`; plan `requirements/m6-plan.md`; gate list `requirements/m6-gate.md`.
Old rows moved to `board-archive.md`. Evidence: `verification/m6-*.md`. G3 (the M6 gate), the four reviews and the security review were NOT run.
Quality passes: 1 Function, 2 Friction, 3 Feel, 4 Look, 5 manager's playtest. Pass 5 is the manager's for every row.

### Features (one line each; passes: F = Function, Fr = Friction, Fe = Feel, L = Look)
| Id | Feature | F | Fr | Fe | L | 5 | Evidence |
|---|---|---|---|---|---|---|---|
| M6-MAP | Map decoration: hub, plots, zones 1-6, skyline (direction A, three B extras), lighting, ambient life | DONE (build checks 0 FAIL) | not run | not run (ambient seen by probes only) | orchestrator looks at entry views in edit mode, accepted; LK-M6 not run | manager | `m6-b-hub.md`, `m6-b-z1..z6.md`, `m6-b-sky.md`, `m6-lt1-lighting.md`, `m6-amb1-ambient.md` |
| M6-PERF | Hub, zone and Ambient budgets; radius 384 | DONE except hub centre view 81-88k vs 70k, skyline 22,730 vs 9,000 | n/a | n/a | n/a | manager (phone: two-device list) | `m6-perf-h.md`, `m6-perf-f.md` |
| M6-ZS | Zone card redesign (the manager 2026-11-30, N13 again): top strip every entry, odds panel bottom right on first visit only | DONE, UNVERIFIED on screen | Function: ScreensZoneCard 872/0, ScreensM6 309/0, TextFit 741/0, ContractM6 42/0; Friction done (read-only, no tap); Feel/Look not run | n/a | orchestrator: on-screen list in the evidence | gui-designer (opus) | `verification/m6-zone-strip.md`, `requirements/m6-zone-strip/` |
| M6-TXT | Text-only lines transparent (the manager 2026-11-30) + Rewards card button gap | DONE, UNVERIFIED on screen | Function: TextFit T7 1121/0, ScreensRewards R11/R12 250/0, Event, Tutorial, W5 rows fail before and pass after; Friction/Feel/Look not run | n/a | orchestrator: on-screen list in the evidence | gui-designer | `verification/m6-text-transparent.md` |
| M6-HUD | Two-column HUD, smaller zone card, quiet HUD tiles (N4, N13, N16) | DONE (phones keep 3 + 3) | FR-M6 not run | n/a | orchestrator looked at 874 x 402; 640 x 300 not; A-2 list never written | manager | `m6-ui1-screens.md`, `m6-ui-fix1.md`, `requirements/m6-hud.md` |
| M6-BUGS | N1, N3, N5, N6, N8, N12 | DONE (real-play measured; N8 cut-off not reproduced) | not run | sell feel in FE-1/AU-1 | not looked at | manager | `m6-playtest-bugs.md` |
| M6-FEEL | Hit weight, bag reaction and chain (N10, N15) | DONE (checks 0 FAIL) | n/a | FE-M6 not run; nobody has felt it | n/a | manager | `m6-fe1-feel.md` |
| M6-AUDIO | Music by area, soft wind only while running, weight hit sounds, bag chain (N2, N9, N15) | DONE (ids load; AudioM6 59/0) | n/a | nobody has heard it; AU-2 point sounds not made | n/a | manager (listening page) | `m6-au1-audio.md`, `m6-uploads-1.md` |
| M6-D7 | Day-7 Champ Roo (N7), save v5 | DONE (Rewards f 25/0) | FL-M6 not run | reveal not looked at | not looked at | manager | `m6-d7-1-special.md`, `m6-ct1-contract.md` |
| M6-CREATURES | 30 creatures in three batches (A, B, C) + review place with 38 | DONE (MovesM6 438/0, 0 stand-ins) | n/a | motion not judged by anyone; stills of all 38 looked at | stills accepted; Void Mantis reads like a robot | manager | `m6-cr-*.md`, `m6-mo-fix1.md` |
| M6-OWN | Group-owned meshes (blocker 2) | DONE (206/206 by GetProductInfo; group inventory page not re-read) | n/a | n/a | n/a | n/a | `m6-model-import.md` |
| M6-DASH | Steal items off sale; four pet passes, three renamed (blockers 1, 3) | DONE (Rocket Duck stays 149) | n/a | n/a | n/a | manager (price call) | `m6-dashboard.md` |
| M6-SAVE | Audit P0 A1, A2, A3, A4 (plot release, notSaving, prices, v5) | DONE (SaveFix 32/0) | n/a | n/a | n/a | two-device list | `m6-save-fix.md` |

### Gates and reviews
| Id | Task | Status |
|---|---|---|
| G1 | Wave 1 gate | DONE 2026-11-30; its 3 FAILs fixed (MO-FIX-1) or decided (M6-ORC-HUD) | `m6-g1-gate.md` |
| G2 | Wave 2 gate | DONE 2026-11-30 | `m6-g2-gate.md` |
| PERF-H, PERF-F | Performance | DONE with two failing budgets (above) |
| M6-AUD | `/audit` (closes M5 H31) | DONE (1 P0, 9 P1, 12 P2); P0 and A2-A4 fixed; A5 by PERF; A6 partly; A7-A10, B1-B11 not recorded as done | `audits/m6-audit.md` |
| M6-SEC | Security review of M6 server paths | DONE (0 C, 1 H, 1 M, 4 L) | `audits/m6-security.md` |
| M6-SEC-FIX | H1, M1, L1, L2 fixed with before/after rows (scripter-m6sec, 2026-11-30); L3, L4 left as recorded. The early-upgrade question is answered (Q-M6-SEC1: (c), built as M6-ROO below); the panel and carried-sale numbers on screen UNVERIFIED | DONE | `audits/m6-security.md` "Fixed" |
| M6-ROO | Champ Roo's level capped by the highest zone ever beaten (TEAM CALL M6-ORC-ROO, M6-ROO-1..7; scripter-m6roo, 2026-11-30): server refusal `specialCap`, Base.State levelCap / capped / capZone, the panel's cap line. Rows before/after: Upgrades/a 18/6 -> 24/0, ScreensA 3002/35 -> 3082/0. Panel on screen UNVERIFIED (orchestrator list in the record) | DONE | `verification/m6-champ-roo-cap.md` |
| M6-PET | The manager: "heart hedgehog / zen panda don't work, check vault hamster". Server effects always on (he owns all 7); fixed the away summary's join race (Vault Hamster cap, Penny Pig 2x; M6-PET-1) and the Upgrades panel that contradicted the pets (M6-PET-2). Offline/c 4/4 -> 8/0, Pets/e 13/0, Pets/d 9/0, ScreensUp 2301/1 -> 3065/0. On screen UNVERIFIED (list in the record); D 5.5 offers not built | DONE (scripter-m6pets) | `verification/m6-pets.md` |
| M6-FR-M6 | Friction, device half | TODO | `audits/m6-fr-devices.md` |
| M6-FL-M6 | Friction, flow half | TODO | `audits/m6-friction.md` |
| M6-FE-M6 | Feel review and listen list | TODO | `verification/m6-fe-review.md` |
| M6-LK-M6 | Look review against the picked mockups | TODO | `audits/m6-look-review.md` |
| G3 | The M6 gate (K1-K29, S1-S18) | TODO (not run; no `m6-gate-run.md`) |
| M6-A-2 | Button-look list (N16) | TODO (never written) |
| M6-AU-2 | Point sounds for the new map life; newt fizz, boar snort, gorilla eruption, jelly tick | TODO |
| M6-AF-8..12 | controls.md rows, carrier height pull-back, predicted stalls, P2 batch, world inputs | TODO / not recorded as done |
| M6-CASH | Cash pile model on the pads (S/M/B by stacks, pop, slab fallback) | scripter sonnet | CHECK (Function done: CashPile 102/0, Base a/b, Offline a/b, ContractM6, CheckSkin, scans, play run; Friction/Feel/Look on screen UNVERIFIED, list in `verification/m6-kit-e.md`) |
| M6-HP | Hills, wall-top mounds and dunes as studded Block Parts (the manager: "wrong stud type for the hills"); builder-m6hills | CHECK (Function done: all builds 0 failed, WorldHub 25/0, World 39/0, WorldSky 14/0, WorldZ1-6 0 failed, HazardWay 32/0, Plots8 20/0, SeatOnHills PASS, ZFIGHT 0; loaded parts hub 5,458 / z1 5,934 / z3 5,969 <= 6,000; zone mountains cut to 2 tiers for the budget). UNVERIFIED: nothing looked at on screen (on-screen list in the file); Look pass not run | `verification/m6-hills-parts.md` |

### BLOCKED: manager
- The M6 playtest (pass 5), with the script in `handoff-m6.md` section 2.
- Judgement calls listed in `manager-todo.md` (Rocket Duck price, glass sound, Champ Roo, phone HUD ring, creatures to redo).
- Before publishing: run `studio/RemoveReviewLine.lua`, clear `HFB_` attributes, save; publishing, the two-device sitting, Referral Rewards banner.
- No `UNVERIFIED` row is cleared by an agent until someone has looked: every "not looked at" line in `handoff-m6.md` section 4 stays UNVERIFIED.

### Deferred and dropped
- DEFERRED (defaults, decision 24): cross-server Titan Hour and callouts.
- Moved: M5 PERF-2 was done in M6 (PERF-H, PERF-F).
