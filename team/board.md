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
| REL-UI | The manager's seven release UI fixes: transparent text boxes, real-model creature pictures, card outlines inside scrollers, cash in the Upgrades / boss header, X gap, Shop scrolls to the end, level pips in order (REL-UI-1..7) | DONE (scripted): ReleaseUi 430/0, TextFit 1119/2 (toast rows at 1920, flaky, untouched), ScreensA/B/C, UiLook, UiKit, W5, ZoneCard, Rewards, Pets, Event, Fight, Tutorial, UiFun, ContractM6 all 0 FAIL; ScreensM6 9 FAIL = DROP layout (REL-CARRY); ScreensUp 5 = known order row. On screen UNVERIFIED | not run | n/a | orchestrator: on-screen list in the evidence | gui-designer (gui-relfix) | `verification/release-ui-fixes.md` |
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

## M7: "The Giant + Boss Hours", two parts (planned 2026-11-30; plan `requirements/m7-plan.md`)
Part one ships Sat 2026-12-05 14:00 UTC; part two (Zone 7, the red panda) target Wed 2026-12-09, latest Sat 12-12. M8 and M9: `requirements/m8-plan.md`, `m9-plan.md` (not on this board until run).
Quality passes per feature: 1 Function, 2 Friction, 3 Feel, 4 Look, 5 manager's playtest. Spec for every row: `requirements/roadmap/m7-spec.md`. Hot files have one owner per wave.

### W0, ready to hand out now (R0 first; the rest in one message beside it where files do not overlap)
| Id | Task | Role | Model | Files | Done when |
|---|---|---|---|---|---|
| W0-FLAGS | **First W0 task (new, 2026-11-30):** the feature-flag module. Spec `requirements/m7-flags.md` (tech-lead), build (scripter), read of the server enforcement (qa-exploit-reviewer). Every feature of M7 and later behind a named flag, off on Live, on in Studio; a hook; refusing remotes; nothing visible; a check that fails if a flag is on for Live without its gate. Full text: `requirements/m7-plan.md` | tech-lead, scripter, qa-exploit-reviewer | opus | `Shared/Config/Features.lua`, `studio/checks/Features.lua`, `test-hooks.md` | The task's "Done when" in `m7-plan.md` |
| R0-1 | DONE 2026-11-30 (data-m7v6): save v6 built and checked on stand-in stores: `specials`, `events`, `offers`, `powerBest`, `book.captured` (the manager's "captured" rule) + `book.beaten`, `stats`; SaveV6 49/0, Saving a-e, SaveFix 32/0, ContractM6 42/0, Rebirth, Rewards, Offline pass (only `HFB_Photo` leftovers fail). Not saved, not committed. Published-only rows UNVERIFIED. Evidence `verification/m7-r0-save-v6.md` | data-engineer | opus | `Data/Schema.lua`, `Data/*`, `Config.Rebirth.KEPT`, `Shared/Ids.lua`, a check in `studio/checks/` | A v5 record and a v5 record holding Champ Roo load as v6; keys in `Schema.PROTECTED` and `CLAIMS`; before/after check rows pass; evidence `verification/m7-r0-save-v6.md` |
| R0-2 | DONE 2026-12-02 (techlead-m7contract): `requirements/m7-contract.md` covers part one, part two, carry 2/3, bag 7, base rarity, FIX-RUN: Config keys and owners, systems and seams (`Fight.decorate`, `Punch.onPaid`), replicated attributes, ids (`sp_scrap` kept; `z7_t1b..z7_t4b`; ACCEPT-7 in W2), flags + off look (4 new: ZONE7_TEASE, CARRY_STACK, BAG7, BASE_RARITY), file ownership W0-P2, hooks. One new remote (`Profile.Seen`, calendar "!"); none for giant or meter. Inert stubs: Config Giant, Specials, Meter, Calendar, ZoneGoals, Underdog, PetPrompts, CarryStack + M7 blocks in Events, Rewards, Zones. `gate_scans` 7/7, `check_features` 0 problems; not synced (no Studio). TEAM CALL M7-CT-1..9; Q-M7-CT-1 (Roo cap table) in `manager-todo.md` | tech-lead | opus | `requirements/m7-contract.md`, `Shared/Config/*` stubs (after R0-1 lands the ids) | Contract written; every later brief quotes it |
| W0-GD | DONE 2026-12-02 (gd-m7w0, paper): `m7-numbers.md` (every spec number confirmed or corrected; changed: giant cut read at 1.5 and shared like the Titan, meter TARGET x2 / reward 180 s, TOO STRONG 2.5x, zone 7 INCOME x0.5, Stampede speeds; Curves/m5 bands for the scripter, section 5) and `m7-carry-stack.md` (CARRY_STACK). Q-M7-GD-1..4 in `manager-todo.md` (Q-M7-GD-1, the giant vs PACE-3, wants an answer before Sat 14:00 UTC). Was: Final numbers and edge cases; a paper re-run of Titan Hours, the meter and the giant's income | game-designer | opus | `requirements/m7-numbers.md` | Every number in the spec is confirmed or corrected; edge-case list matches spec 1.5 |
| W0-ART | DONE 2026-12-02 (artdir-m7w0): giant `m7-giant-look.md` (A Grumble Hill working pick, B Thunder Hippo, C Castle Clobber; teaser draft and brief), Zone 7 `m7-zone7-themes.md` (A Dino Studs default; P2-ART2 Munch Fern), bag 7 `m7-bag7-look.md` (7A Fossil Bag), base rarity `m7-base-rarity.md` (A + B default). Boards in `requirements/m7-look/`, Blender concept renders (FigCraft disconnected, 0 Higgsfield credits), picks in `manager-todo.md` "M7 looks". Was: The giant: three looks and a name; the teaser brief; Zone 7 theme boards (three) for the manager | art-director | opus | `requirements/m7-giant-look.md`, `requirements/m7-zone7-themes.md` | Three looks, one marked as the working pick; theme boards ready for the manager |
| W0-MOD | BUILT 2026-12-02 (modeler-giant), import BLOCKED: main session (computer use; Studio MCP disconnected): look A, `assets-src/models/m7/sp_giant_{atlas,neon}.fbx`, 11,752 tris (ceiling 12,000), groups Body/FistL/FistR/Sig + Body_Neon (eyes), own atlas (shared atlases unchanged), import steps in `verification/m7-model-import.md`; TEAM CALL M7-MOD-1..5. Was: The giant's model and import (group route) | modeler-3d | opus | `assets-src/models/m7/`, `verification/m7-model-import.md` | Mesh groups as the style guide's table; ids in `assets.md`; triangle count reported |
| W0-ORC | The teaser picture (lab shot, Higgsfield; state the cost first); the Event card text to `manager-todo.md` | orchestrator | - | `assets-src/page/`, `manager-todo.md` | Picture and text ready; credits reported (BLOCKED: manager for the top-up) |
| W2-TEASE-TUBE | DONE 2026-12-02 (builder-m7w2): `studio/BuildZone7Tease.lua` (cracks + Neon halos + 3 loose bricks + BagSway data, 25 parts) and `studio/BuildMeterTube.lua` (21 parts at hub (244,174)) into `ServerStorage.FlagWorld.<FLAG>`; `Controllers/MeterTube.lua`. Edit-mode checks PASS (tease 11, World 40, WorldHub 26, WorldSky 15, WorldZ6 21, ZoneLighting 32). Look / play UNVERIFIED (orchestrator on-screen list) | builder | sonnet | `verification/m7-tease-tube.md` | Needs FlagWorld.lua (scripter D) and the sway line |
| W2-ACCEPT7-ROT-FW | DONE 2026-12-02 (scripterD-m7w2): ACCEPT-7 (`LIMITS.zones 7`, parsers + `b` form, `Schema.isCreature`), the day-7 rotation (DAY7_ROTATION: new / star / back / full, no second Roo, NEXT WEEK `nextSpecial`/`nextOwned`), `Systems/FlagWorld` (tease + tube + Big Bag sway, UNLESS ZONE7); W2 Ids/Net/TestHooks lines in. Accept7 29/0 edit + 11/0 play, Rotation 22/0, FlagWorld 14/0, SaveV6 49/0, SaveV7 23/0, Saving a-e, Rewards a-f, MigrateV3, ContractM7, Features, FlagsOffM7 all pass. On-screen UNVERIFIED (orchestrator list) | scripter | opus | `verification/m7-accept7-rotation-flagworld.md` | gui A: NEXT WEEK card reads nextSpecial / give |
| P2-ART | Part two: creature sheets for the ten and the red panda (theme default Dino Studs), no shared files with part one | art-director | opus | `requirements/m7-zone7-creatures.md` | Eleven briefs; the manager's pick logged |

| W1-ANIM | DONE (code + checks) 2026-12-02 (anim-m7w1, opus): the giant's moves `Moves/sig/sp_giant.lua` (guard, two-fist slam, hits, topple defeat, getUp, arrive, leave, walk, idle), `Controllers/Giant.lua` (arrival with eyes and ring, rumble, steps, slam ring, topple, keep crate, dizzy stars, leave), giant rows in `Config/Feel` + `Controllers/Feel` (weight 4, distance falloff). GiantFeel edit 31/0, play 11/0 (stand-in rig; model not imported); Feel 69/0, FightBackFx 0 failures, BossFx 0 FAIL, gate_scans 7/7. UNVERIFIED on screen and the hub/zone-1 client cost with the real model (after the import). Lines sent: GiantShow hook + arrival/leave facing (scripter A), untextured Body_Neon + a Head joint (import) | animator-vfx | opus | `verification/m7-giant-feel.md` | Feel pass of the giant built; on-screen list for the main session |
| W2-ANIM | DONE (code + checks) 2026-12-02 (anim-m7w2): Feel rows `meterNear`, `meterFull` (+ Quiet in a fight), `meterBoost` (2x Power ring), `underdog`, `zoneReady` (on `ZoneGoal.onReady`), `stackHop` / `stackHopTall` (thud + wobble up the pile, `hitBig` on each boss), `stackTopple` (a thud per boss); each behind its flag; `Config.Feel.M7`. M7Feel edit 24/0, play 5/0; Feel 78/0, FeelM6 60/0, GiantFeel 31/0, FightBackFx 0 failures, BossFx no FAIL. UNVERIFIED on screen (list in the evidence) | animator-vfx | opus | `verification/m7-w2-feel.md` | Feel pass of the W2 moments built |

| M7-W2-AUDIO | PROVISIONAL 2026-12-02 (audio-m7w2, sonnet): 14 keys (giant rumble / climb / arrive / step / slam / down / keep / yawn / leave, Boss Hour start, giant win, meter full, UNDERDOG!, ZONE READY) wired behind their flags with already-uploaded fall-backs; 17 earshot renders + listening page `assets-src/audio/m7/candidates/index.html`; `AudioM7` written, NOT RUN (Studio queue), AudioM4/5/6 not re-run. UNVERIFIED: compile, checks, how any of it sounds. Upload of the 17 files waits for the main session. Evidence `verification/m7-audio.md` | Feel | 

| M7-W2-GOALS-PROMPTS | DONE (Function, scripted) 2026-12-02 (scripterC-m7w2, opus): `Systems/ZoneGoals` (ZONE n READY, flags ZoneReady<n>, waits for tutorial/fight/carry/prompt, silent for known zones), `Systems/Underdog` (2x+ win: Fight.State underdog, server banner under 300 s / 20 s gaps, no reward), `Systems/Offers` + `Offline` cappedS/vaultCash/offer + `Shop.onOfferBuy` (fightLost, offlineCapped, every cap; nothing new sold), Config ZoneGoals (TOO_STRONG_RATIO 2.5 + shared helpers), Underdog, PetPrompts, Analytics (+4 names, 22). Checks ZoneGoals 25/0, Underdog 19/0, PetPrompts a 27/0 b 12/0; Robux, Offline, Pets a-e, Analytics/a, Features, ContractM5/M7, FlagsOffM7 all pass. On-screen checks UNVERIFIED (main session list). TEAM CALL M7-W2C-1..6 | scripter C | opus | `verification/m7-goals-underdog-prompts.md` | All cross-owner lines landed (scripter D) |
| M7-W2-CARRY-STACK | DONE (Function, scripted) 2026-12-02 (scripterE-m7w2, opus): CARRY_STACK: limit 1/2/3 by rebirth (flag off 1), a win while carrying goes on top, refusal at the limit, hazard/DROP drop the whole stack (one pile, one timer), one grab takes the pile back, place/swap/sell the top, one spot boss per stack, leave/death end each boss by origin, speed unchanged, CarryCount/CarryStack/CarryLimit attributes, the pile drawn own and others', CarryStack analytics, Trip ends when empty. CarryStack a 24/0 b 13/0 c 19/0 d 14/0, CarryStackVis 15/0, RelCarry all 15 phases 0 FAIL, CarryVisible 0 fails, Hazards a-c, Base a-b, Rebirth a-c, E2E all + m4b, Features, FlagsOffM7 pass; E2E m4a 13/1 (E11 event banner, not carry). **BLOCKED (orchestrator): the Punch.lua line (a real punch while carrying) and the Controllers/Fight line (FIGHT under the limit), in the evidence.** On-screen UNVERIFIED. TEAM CALL M7-CS-1..5 | scripter E | opus | `verification/m7-carry-stack.md` | Lines to scripter C (Analytics row), D (Net comment), gui A (Names, Rebirth lines, toast, pop) |

### Next waves (not handed out yet)
W1 Wed 2 Dec: server clock, roamer, fight, rewards, Titan Hours (scripter A, opus); meter, calendar windows, `SPECIAL_LEVEL_CAP` (scripter B, opus); giant moves (animator-vfx, opus); chip and list (gui-designer, sonnet).
W2 Thu 3 Dec: Underdog, zone goals, rotation and NEXT WEEK card, pet prompts, bonus chips (gui-designer sonnet, scripter opus); cracked wall and meter tube (builder sonnet); sound (audio sonnet); security, performance (opus).
W3 Fri 4 Dec: looks, part one's gate (14 items), handoff, save, commit. Part two waves P2-W1 to P2-W3 only after that gate.

| M7-W1-CHIP | DONE 2026-12-02 (gui-m7w1): `Ui/EventChip.lua` chip + hours list behind CALENDAR (giant rows BOSS_HOURS), EventBanner giant callout, Names both skins, `ScreensM7Chip` 518/0 + HudViews, HudDesktopCenter, TextFit, CheckSkin, ScreensEvent PASS. UNVERIFIED: on-screen look and gamepad in play (`verification/m7-event-chip.md`). Needs Ids/Net/Events.State/CalendarSeen lines from scripters A and B | gui-designer | sonnet | `verification/m7-event-chip.md` | Chip and list verified on screen |
| M7-W1-METER-CAL | DONE 2026-12-02 (scripterB-m7w1): `Shared/Calendar` (windows, chip, upcoming), `Systems/Calendar` (Profile.Seen -> CalendarSeen), `Systems/Meter` + `Punch.onPaid` (HUSS_METER; target 300..1700, 180 s, rest 600), `SPECIAL_LEVEL_CAP {3,6,9,12,15,18,20}` + `specialCapShown`. Calendar 49/0, Meter 34/0, Upgrades/a 24/0, Huss/a 30/0 (11 real releases counted), Huss/c 23/0 (fights 0), Bag 22/0 + 11/0, Features 14/0, off look PASS. ScreensUp 5 FAIL (HUD affordable badge, not this task). Base.State clamp line sent to scripter A. UNVERIFIED: two real clients on one meter | scripter | opus | `verification/m7-meter-calendar.md` | Gate 8, 9, 11 (cap) checked |
| M7-W1-GIANT | DONE (server + checks) 2026-12-02 (scripterA-m7w1, opus): `Systems/Giant` (Boss Hour clock on os.time() + CalendarOffset, z1_giant spawn / leave, banners, refusals tutorial / closed / wonThisHour, Power max(40, 1.5x) read once, band hard, cut at 1.5, the win in ONE Events-claim mutate: first / star / back / boost, attributes), `Fight.decorate`, Roam kind giant (fixed loop, shared like the Titan), Titan Hours + Rush Weekend in Events (CALENDAR), Income / Base stars, Ids / Net / TestHooks M7 rows. ContractM7 28/0; GiantA a 21/0, b 15/0, c 10/0, d 11/0; regression CoreLoop, Events a-e+r, FightBack a-e, FightClock p-n, Rewards a-f, Saving b-e, Features all 0 FAIL (Events/r and FightBack/c2 fresh); Saving/a 1 FAIL from the new Names row `today` (gui-designer). Lines sent: Carry skip, Tutorial fallback, BossVisuals takenFor, Models stand-in row, Ids.SPECIALS, Names / Icons, Upgrades LEVELS, Analytics GiantWin. UNVERIFIED on screen (list in the evidence) | scripter | opus | `verification/m7-giant.md` | Gate 2, 3, 4, 8 checked by script |
| M7-W2-MERGE | DONE (Function, scripted) 2026-12-02 (scripter-w2merge, opus): W2 lines (Punch in a fight, FIGHT under the stack limit, carry words + toasts, Shop.Buy offer proven to Shop.onOfferBuy, bonus chips mole/pig/duck/gold edge, NEXT WEEK COMING SOON fix + card 7 words, DailyClaimed give), security H1/M1/M2/L1 fixed (CarryStack/e 12/0), E11 = CALENDAR chip owns the slot (check fixed, also ScreensFight F3), AudioM7/M4/M5/M6 51/62/47/59 all 0 fail, wave-end smoke all pass (`verification/m7-w2-merge.md`). Open: Badger x1.5 + check_streaming Feel.lua:2043 (animator lines); on-screen items 1-6 UNVERIFIED |
| M7-W1-MERGE | DONE (Function, scripted) 2026-12-02 (scripter-w1merge, opus): the W1 cross-owner lines applied (Carry and Analytics skip a giant win, Giant's carry net gone; Tutorial fallback, BossVisuals takenFor; sp_giant STAND-IN Models rows, Names "Grumble Hill" PROVISIONAL + giantRefusals, portraitSpGiant 0, Ids.SPECIALS + sp_giant; Upgrades LEVELS; GiantWin + MeterFilled analytics (18 of 100); Toasts giant refusals; SEEN_REPORT). Regressions fixed: Saving/a 60/0 (scan), ScreensUp 3177/0 (check order). Wave-end smoke all green incl. flags-off FlagsOffM7 10/0. On screen UNVERIFIED (list in the evidence). Evidence `verification/m7-w1-merge.md` |

### BLOCKED: manager (M7)
- Zone 7 theme and the red panda's name (default used); the Boss Book draft and example bases to look at; the Event cards' yes; a Higgsfield top-up; publishing and "migrate to latest". Exact steps: `manager-todo.md`, "Roadmap questions".

### Deferred and dropped
- DEFERRED (defaults, decision 24): cross-server Titan Hour and callouts.
- Moved: M5 PERF-2 was done in M6 (PERF-H, PERF-F).
- M6-BX example bases (builder, 2026-11-30): BUILT in the open place, edit rows 0 FAIL, UNVERIFIED on screen (camera lines in `verification/m6-base-examples.md`); not saved; remove with `studio/RemoveBaseExamples.lua` before publishing.

## Update 1 and Update 2 (the manager, 2026-11-30)
Update 1 = M7 (both parts), M8, M8b, M9 and the Huss Boxing Ring (slot: spec `requirements/roadmap/boxing-ring-spec.md` by the game-designer; not designed by the producer; size unknown). Update 2 = M10 plus the running list in `roadmap/roadmap.md` 1a. Update 1 goes live in parts behind flags; events vs quiet releases per the roadmap's proposal column. The manager publishes; the main session saves and prepares the build. Bug fixes: any time (`release-readiness.md` section 5).

## M8 to M10 (planned 2026-11-30; updated with the manager's second and third rounds; not on the board until run)
| Plan | Contents now | Where |
|---|---|---|
| M7 | Adds: the Book's record is written on the place path ("captured", R0-1; data-engineer told); the Book's count stays open (no 36 or 46 literal); P2-ART2: one new creature idea, not a mantis | `requirements/m7-plan.md` |
| M8 | Boss Book approved as drafted ("captured"; BOOK tile, corner gear; zone rewards = spin tickets + a permanent bonus; one Book that grows), Stars, perks, bag upgrades, fusion | `requirements/m8-plan.md` |
| M8b | The Bigger Base: example B (27 spots, 126 deep) as a real feature; hub enlarged (the risky part; invalidates PERF numbers and page art of the hub); spec by the tech-lead first; target Sat 2027-01-02 | `requirements/m8-plan.md` |
| M9 | Quests, all glove ideas and the Locker, the group reward becomes a free glove, event skins, likes, the boss rush | `requirements/m9-plan.md` |
| M10 | Season 1: season pass, shape B, a free glove first, a gold row, a season creature; ships Sat 2027-02-06 | `requirements/m10-plan.md` |

### BLOCKED: manager (new)
- The release order (`release-readiness.md`, section 3); the price table (`manager-todo.md`, "Prices"); the new creature idea once shown; the ads plan.

## Release fixes (the manager's ten, 2026-11-30): the carry, drop and walk-sound part (scripter-relfix, opus)
Evidence `verification/release-carry-fixes.md`. Run in Studio 2026-11-30 (second pass): RelCarry a/b/c 42/0, carry/fight/hazard/base/roam lists, ScreensM6 365/0, HudViews 287/0, AudioM4/M6, ContractM5/M6, CheckSkin, SaveFix all PASS; FightBack b-e each fail only the pre-existing "authority: spots" row (Boosts settle, not carry).
| Id | Task | Status | Passes | Evidence |
|---|---|---|---|---|
| REL-CARRY-1 | "beat a boss, drop it from the obstacles, then fight a different boss, it doesn't let you get it": a dropped boss no longer blocks a fight; the fight start clears it; the win goes on the head | DONE (RelCarry/a 16/0, /b 10/0; carry rows in CoreLoop, Hazards, Base, Roam pass) | Function done | `release-carry-fixes.md` |
| REL-CARRY-2 | DROP button: tile beside SELL (in its place outside the base), G, gamepad Y, hold-to-drop card, `Carry.Drop` remote, BossDropped event; D-pad down now really fires Sell | DONE Function (RelCarry/c 16/0, Refusals/b 34/0, ScreensM6 365/0 after the Sell-row fix); Friction, Feel (no drop sound or effect yet), Look not run | Function done | `release-carry-fixes.md` |
| REL-AUDIO-1 | "remove the walking sound of the bosses": walk steps and the Titan step silent, ids out of the skin, out of tier A, assets marked unused | DONE (AudioM4 62/0, AudioM6 59/0; 12 s live: 145 steps, 0 sounds) | Function done | `release-carry-fixes.md` |
| REL-CARRY-7/8/9 | The manager's playtest: "if you drop something, then fight another one and pick it up, it doesn't go on top of your character". Cause: a win over a ROLLING (captured) roamer never drew the head copy (the hop's onDone died with the leaving roamer); crate carry within 3 s of a win hopped a world boss. Fix in `Controllers/Carry` (reconcile to the server's Carry.State by uid every frame; only fight carries hop). Client probe + RelCarry v1-v4 | DONE Function (RelCarry v1 12/0, v2 14/0, v3 9/0, v4 10/0; before v1-v4 failed on every rolling-roamer win and the crate case; a/c, CoreLoop, Hazards, Base, Roam/a, FightBack/a, HudViews, ScreensM6, ContractM6 PASS; RelCarry/b R7 flaky 1 of 2, server-side check timing). On screen UNVERIFIED | Function done | `release-carry-fixes.md`, "The head-carry visual bug" |
| REL-CARRY-10/11 | The manager: "it can stay for the regular 8 - 10 secfonds like when they run into an obstacle". DROP = the hazard drop (`Carry.drop` at the feet, 8 s, GRAB / walk-in, timer, fight start clears it); crate / spot boss goes back; card text from Names + Config, one tap (Titan holds); a dropped boss no longer blocks TAKE / PICK UP | DONE Function (DropCard 122/0, RelCarry c 16/0, d1 16/0, d2 12/0, a 16/0, b 10/0, v1 12/0, v4 10/0, Hazards a-c, CoreLoop a-b, Base a-b, Playthrough drop 13/0). On screen UNVERIFIED; Feel owed | Function done | `release-carry-fixes.md`, "DROP stays on the ground" |
| REL-CARRY-12 | "other players don't see you carrying a boss home": the server publishes each carry as Player attributes; `Controllers/CarryOthers` draws every other player's carried boss on their head and their dropped boss with its plate (same model, size, label, Titan look) | DONE Function (CarryVisible 55/0 in play: server attributes through begin, drop, lose, take, respawn; a stand-in rig as the other player: drawn, follows the head, drop + ticking plate, cleared, removed with the character, drawn again on return; local carry unchanged). Two real accounts UNVERIFIED (BLOCKED: manager, published test) | Function done | `verification/release-carry-visible.md` |
| REL-CARRY-13 | "character should not slow down when carrying a boss": `Config.Carry.SLOWDOWN = false`, carrier keeps their own walk speed | DONE Function (CarryVisible WalkSpeed rows, Hazards/c 9/0, CoreLoop/b 36/0, Pets/a 24/0, Training/b 24/0, Robux/a 53/0). Fast Carry pass, Carry Speed track and Rocket Duck texts now over-promise: manager's call | Function done | `verification/release-carry-visible.md` |
| REL-NB-3 | Long names cut off on the plot name board: the size was scaled from 110 while the engine caps text at 100; now fits inside 13 of 16 studs on both faces | DONE Function (CarryVisible board rows: classictestsaccount, 20 x W, 20 mixed, eeelya, both faces). On screen UNVERIFIED | Function done | `verification/release-carry-visible.md` |
| REL-HAZ-1 | The manager: "test out the standing". Standing still is one hit per pass on all six hazards; the double hits were the ice block's side wait and walking back into your own dropped boss (and the forced hook). Fix: `Config.Hazards.HIT_COOLDOWN_S = 2` per player | DONE Function (RelCarry s1-s6 31/0 with before/after rows). On screen UNVERIFIED | Function done | `release-carry-fixes.md`, "Standing in a hazard" |
- UNVERIFIED on screen (orchestrator, computer use): the DROP tile and card at 874x402 and 640x300, the card on a bought boss, G and Y; list in the evidence file.

## Release: the new-user playtest's UI findings (gui-designer gui-playfix, 2026-11-30)
Evidence `verification/release-playtest-ui.md`; TEAM CALL REL-PT-1..7. Check `ReleasePlaytest` 1370 / 0 (P1..P7, 5 viewports).
| Id | Task | Status | Evidence |
|---|---|---|---|
| REL-PT-1 | Tutorial overlay steps aside over every open screen (own-step screens keep hole + arrow); toasts and zone odds never over a screen's header | DONE Function (P1 395/0; ScreensTutorial 6075/0) | `release-playtest-ui.md` |
| REL-PT-2/3 | Rewards: SPECIAL tag above DAY 7; CLAIM DAY and card buttons keep the kit gap from their outline (was overlapping the cards) | DONE Function (P2 210/0, P3 365/0 in 14 states; ScreensRewards 250/0) | `release-playtest-ui.md` |
| REL-PT-4 | Shop: centred short rows, full-width bought-cash strip | DONE Function (P4 45/0) | `release-playtest-ui.md` |
| REL-PT-5 | Pets badges on the picture, clear of the buttons (two-line where wide) | DONE Function (P5 20/0; ScreensPets 434/0; TextFit 1121/0; ReleaseUi 430/0) | `release-playtest-ui.md` |
| REL-PT-6 | REBIRTH tile silent in the tutorial: not reproduced; silent-tap shake + toast added | DONE Function (P6 15/0); cause UNVERIFIED on screen | `release-playtest-ui.md` |
| REL-PT-7 | Generic no-overlap row: Settings knob, Boss UPGRADE row gap, Pets card bottom fixed | DONE Function (P7 320/0) | `release-playtest-ui.md` |
- UNVERIFIED on screen (orchestrator, computer use): the 8-item list in the evidence file (REBIRTH at T1..T13 included). Friction/Feel/Look passes not run. Not committed.

## Release: analytics before the ads (scripter-funnel, opus, 2026-11-30)
Evidence `verification/release-analytics.md`; TEAM CALL REL-AN-1..4. `tools/check_analytics.py` 0 problems.
| Id | Task | Status | Evidence |
|---|---|---|---|
| REL-AN-1 | Orphan funnel steps (Trip, Upgrade, Rebirth) and a pass counted twice | DONE Function (Analytics a 31/0, b 14/0, c 15/0, d 7/0; E2EG3 22/0; FirstSession 13/0) | `release-analytics.md` |
| REL-AN-2 | FirstTime, ShopPrompt, ShopPurchase, SessionStart, ServerIssue | DONE Function (Analytics c 15/0; Tutorial b-e 49/0; ContractM5 56/0) | `release-analytics.md` |
| REL-AN-P | Events reach the Creator Hub (published only) | BLOCKED: manager (after publishing, before ads: `manager-todo.md`, two-device row 38b) | |
| REL-CONSOLE | Console / gamepad (the manager 2026-12-01: Console on): every screen reachable and usable with a gamepad only (L1 HUD menu, selection in Kit/Hud.modal, B / scroll-follow / restore, gamepad words, shop key bound) | DONE Function (scripted): Gamepad 78/0 (6 UNVERIFIED), HudViews 287/0, ScreensM6 365/0, ScreensUp 3093/0, ReleasePlaytest 1370/0, TextFit 1121/0, CoreLoop/a 20/0, FightBack/a 16/0, RelCarry/c 16/0, Tutorial a 18/0, b 12/0, c 9/0, e 9/0. UNVERIFIED on screen: the Controller Emulator list in the evidence (orchestrator); real console: two-device list | `release-console-controls.md` |

## Playtime rewards (plan `requirements/playtime-rewards.md`; flag PLAYTIME_REWARDS, off for Live)
- [x] PTR-0 feature flags (`Config/Features.lua`, hook family `HFB_Flag_<NAME>`, `studio/checks/Features.lua` 14/0, `tools/check_features.py`) (scripter-playtime, 2026-12-01)
- [x] PTR-1 save v7 `playtime` (`studio/checks/SaveV7.lua` 22/0; Saving a-e, SaveV6 pass) (scripter-playtime)
- [x] PTR-2 server: `Systems/PlaytimeRewards.lua`, Net family `PlaytimeRewards`, analytics names (`studio/checks/PlaytimeRewards.lua` 41/0, play smoke 11/0) (scripter-playtime). Pass 1 Function: server side verified; claim over the wire with the UI UNVERIFIED
- [ ] PTR-3 UI (gui-playtime), PTR-ECON, PTR-SEC, PTR-GATE (adds `GATE: PASS` to `verification/playtime-rewards.md`, then the one-line Live flip)
- Note for the M7 orchestrator: save is now **v7**; M7 code that asserts `VERSION == 6` rebases on v7 (plan 4.3).

## Weekly leaderboards (2026-12-01; the manager: "3 different leaderboards that we can publish right away")
- [x] LB-SERVER `Systems/Leaderboards.lua`, `Config/Leaderboards.lua`, Net family `Leaderboards`, flag `LEADERBOARDS` (Live off), `Session.onEarned`, hooks LbWeek/LbFake/LbRefresh; `studio/checks/Leaderboards.lua` 48/0; Features 14/0, PlaytimeRewards 45/0, Saving/a 60/0, Base/a 39/0, Base/b 15/0 (scripter-leaderboards). Pass 1 Function: server done.
- [x] LB-RANK own rank (top 100 fetched, `you.rank` / `you.beyond`) 54/0; LB-4 fourth board `bosses` (captures), FLUSH_S 90: Leaderboards 63/0, Features 14/0, CoreLoop a/b 20/0, 36/0 (scripter-leaderboards)
- [ ] LB-W display and hub boards (builder-leaderboards)
- [ ] LB on-screen checks (main session, computer use) and the two-device published check after the Live flip: `UNVERIFIED`
- [ ] LB-GATE: `GATE: PASS` in `verification/leaderboards.md`, then the one-line Live flip (main session)

## Rebirth pacing (PACE-1 answer `requirements/first-rebirth-pacing.md`; PACE-2 in `decisions.md`)
- [x] PACE-2 `Config.Rebirth.REQUIRED` = 1M, 20M, 100M, 350M, 900M, 2B, 4B, 7.5B, 13B, 22B (the manager: 1M first, later ones progressively harder; [4..10] with the new levels, LVL-PLAN-1); `Ui/Rebirth.lua` fallback, `Controllers/Tutorial.lua` fallback, `checks/Rebirth.lua`, `checks/ScreensA.lua` (scripter-rebirth-2m, opus). Checks: Rebirth a 18/1 (the 1 is pre-existing: "kept exactly" sees `flags.FirstRebirth`, written by REL-AN-2's Funnel mark at the rebirth; not the threshold), b 7/0, c 8/0; Tutorial b 12/0, c 9/0, d 19/0 (T13 -> T14); SaveV6 49/0, SaveV7 23/0; ScreensA 3025/0 (rebirth card "POWER 1.2M / 1M"); ScreensTutorial 5997/14 (dim/vignette/hole after step 6 at one viewport, varies by run: the overlay's, not this change). On-screen: `UNVERIFIED` (rebirth card and T13 line). Ships with the new levels (B.4).

## Walk speed x1.5 and more levels (LVL-1, `requirements/more-levels-and-walk-speed.md`)
- [x] LVL-1 built (scripter-levels, opus): walk 24 -> 36, Run Speed 13 levels (top 60, 75 with Rocket Duck), Strength 35, Punch Speed 12, Steady Hands 15, Hearts 5 (9 with the pet), Pad Vault 7; FightOverlay draws 9 hearts; checks updated; new `checks/Levels.lua`. Checks: Levels 20/0 (+ my SaveOff row), Training a/b/c, Bag a, Hazards a/b/c, CoreLoop a/b, Pets a, Robux a, RelCarry a/b/c, WalkSpeed, Tutorial a-c, Saving a-e, SaveV6, SaveV7, CarryVisible: all pass (`verification/release-levels-walk-speed.md`).
- [ ] On-screen checks (main session): the lane at 75 on a phone view, hazards, stopping at a ring, Upgrades bars, 9 hearts: `UNVERIFIED`
- [ ] Curves FirstBossPlaced band re-baseline (tuned at walk 24): not run
- [ ] BLOCKED: manager: at publish, Creator Hub > Shut down all servers (old servers cut new track levels on save)

## Wrong boss model after a rejoin (REL-MODEL-1, the manager's top priority, 2026-12-01 late)
- [x] REL-MODEL-1 fixed (scripter-rejoin, opus): client template fallback drew a neighbour creature; saves were right. BossVisuals + Base; checks RelModelEdit (old 3/5, new 8/0), RelModel/a 13/0; regressions Base a/b, Roam a/b/c, E2E/all, RelCarry/v1, BossLock/a all 0 fail. `verification/rejoin-model-bug.md`
- [ ] On-screen (main session): a plot with bosses of several zones after Stop + Play, and the Boss panel portrait: `UNVERIFIED`
- [ ] Not run: RelCarry a b c v2-v4 d1 d2 s1-s6, BossLock/t, CarryVisible, E2EM5/G3/G5
- [ ] Live confirmation after the publish (the wife's account rejoining): `UNVERIFIED`, BLOCKED: manager (publish)
