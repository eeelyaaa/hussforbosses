# M3 plan: waves, models, lock, the first batch (producer, 2026-11-26)
**SUPERSEDED 2026-11-27 for waves and scope by `m3-replan.md` (the manager's feedback F1-F10). Task rows below stay valid only where the replan keeps them.**
Requirement files: `m3-release-huss.md` (A), `m3-stud-look.md` (B), `m3-hub-and-plots.md` (C), `m3-lane-and-zones.md` (D), `m3-hazards-and-bags.md` (E), `m3-lighting.md` (F), `m3-ui-screens.md` (G), `m3-bosses.md` (H), `m3-performance.md` (I), `m3-gate.md`. Full task rows (inputs, owned files, depends, checks, evidence) are in each.
L = needs the `studio` lock (builders write the script first, then queue). At most 2 opus at once.

| Wave | Tasks (owner, model) | Files do not overlap because |
|---|---|---|
| 1 (now) | M3-01 game-designer **opus**; M3-02 tech-lead **opus**; M3-10 L tech-lead sonnet (stud diagnosis); M3-30 gui-designer sonnet (kit layer); M3-34 gui-designer sonnet (cut the 64 icons); M3-39 modeler-3d sonnet (six renders, Blender only); M3-00 L main session (baseline captures) | each owns its own docs, `Ui/Kit*`, `assets-src/icons`, `assets-src/renders` |
| 2 | M3-03 scripter **opus** (server hold/release); M3-04 scripter sonnet (client); M3-05 gui-designer sonnet (the bar); M3-11 L builder sonnet (stud look); M3-35 L main session (upload icons and renders; dashboard icons) | Punch/Fight server vs Controllers vs Ui/HussButton vs studio stud |
| 3 | M3-06 qa-exploit-reviewer **opus**; M3-07 L scripter sonnet (checks); M3-12 L builder sonnet (hub); M3-40a animator-vfx sonnet; M3-31 gui-designer sonnet (screens A); M3-32 gui-designer sonnet (screens B) | review files, checks, BuildHub, BossMoves, Ui files A and B |
| 4 | M3-13 L builder (plots); M3-14 L builder (lane, corridors, mountains, gates); M3-33 gui-designer (screens C); M3-37 gui-designer (wells); M3-38 scripter (screen binding) | BuildPlots vs BuildLane vs Ui C; hub must exist |
| 5 | M3-15, M3-16, M3-17 L builders (props 1-3, 4-6, pads/water/sky) (three builder runs, separate scripts and dressing rows); M3-18 L builder (hazards); M3-19 L builder (bags); M3-20 L lighting-specialist; M3-22 L scripter (plots wiring) | separate studio scripts and Dressing rows (rows are per-zone keys; edits to `Dressing.lua` are merged by the orchestrator after the wave) |
| 6 | M3-21 scripter (zone lighting); M3-26 scripter (binding); M3-28 L scripter (hazard checks); M3-27 L builder (section 13 world); M3-36 L gui + main (icons in place); M3-43 L builder (hub measure); M3-45 haiku | |
| 7 | M3-41 L performance-optimizer **opus**; M3-23 art-director **opus** (Look review of zones, six bosses, screens, stud); (M3-44 art-director opus optional paper, only if a slot frees) | 2 opus |
| 8 | M3-50 L scripter sonnet (gate wiring and run); M3-51 main session on-screen rows OS1 to OS7 (`computer`); fixes back one model up; M3-52 producer board close; orchestrator commits locally at the milestone | |
Launch rule for the Studio lock: L tasks queue one at a time; do the file work first. The orchestrator syncs once per wave and runs the smoke check.

## Models and why
Opus: M3-01 (numbers behind the new core mechanic), M3-02 (contract), M3-03 (server authority), M3-06 (exploit review), M3-41 (budgets every later task obeys), M3-23 and optional M3-44 (judgment). Everything else sonnet (exact recipes) or haiku (M3-45). A failed check goes one model up.

## The 30-boss family: `BLOCKED: manager (yes on the six, at the M4 review)`
M3-B30 design review, M3-B31 data files, builder runs and imports, M3-B32 the three body types' moves and 30 signatures, M3-B33 the 30 bosses' placed/carried/fight checks, the 36-boss renders for the wells. M3-44 is the only prepared piece (PROVISIONAL paper).

## Task rows not in a feature file
| Id | Task | Owner | Model | Inputs | Owned files | Depends on | Checks | Evidence |
|---|---|---|---|---|---|---|---|---|
| M3-23 L | Look review: each zone from its gate, the stud look, the six bosses on pads/spots/carried against `creatures.png`, each screen against the kit; the section 13 items that need judgment; the lane corridor colours per zone (style guide section 13: then the manager); open mismatches go on the board for M5; the six are not changed | art-director | opus | `style-guide.md`, screenshots from the main session or its own `studio` turn | `audits/m3-23-look-review.md` | M3-14 to M3-20, M3-31 to M3-37 | one verdict per zone, boss, screen | `audits/m3-23-look-review.md` |
| M3-50 L | Gate wiring and run: rows G1 to G16 into `CheckAll`/`Gate` | scripter | sonnet (opus if it fails) | `m3-gate.md` | `studio/checks/CheckAll.lua`, `Gate.lua`, `StyleScan.lua`, `Assets.lua`, `World.lua`, `Hub.lua`, `Bags.lua` | waves 1 to 7 | PASS/FAIL/UNVERIFIED counts | `verification/m3-gate.md` |
| M3-51 L | On-screen rows OS1 to OS7, recorded | main session (`computer`, `studio`) | n/a | M3-50 | `verification/m3-onscreen.md` | M3-50 | screenshots saved; anything not looked at is `UNVERIFIED` | `verification/m3-onscreen.md` |
| M3-52 | Board, state, manager-todo upkeep at close; the M4 review package list started (M2 items O1, O5 to O8, crate TAKE, the six, the review line, Chomp Frog and Golem notes) | producer | sonnet | all | `board.md`, `build-state.md`, `manager-todo.md` | M3-51 | none | `board.md` |
