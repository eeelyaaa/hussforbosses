# RUN ORDER for the orchestrator (builder-closefix, 2026-11-28; scripts only, nothing run, UNVERIFIED)
Edit mode, studio lock held, sync first (`require(game.ServerStorage.DevSync:Clone())()`), then `...DevSync:Clone().run("<file>")`:
1. `BuildHub.lua` -> `BuildHub: PASS ... 0 failed`, ZFIGHT 0
2. `BuildPlots.lua` -> `BuildPlots: PASS`, ZFIGHT 0 (the gallows Frame.Post / Beam are 2 parts a plot)
3. `BuildZones.lua` -> PASS, ZFIGHT 0 (it also destroys Sight.WindmillStandIn)
4. `BuildHazards.lua` -> `BuildHazards: PASS`, ZFIGHT 0
5. `BuildBags.lua` -> `BuildBags: PASS, 0 failed`: six models 8 / 9 / 10 / 11 / 9 / 13 parts (each <= 16), ZFIGHT 0, stud audit 0 bad 0 fractional
6. `BuildExtras.lua` -> PASS
7. `SetStreamingModes.lua` -> PASS (plots, hazards, regions Atomic)
8. `BuildReviewLine.lua` -> 0 failed: six bosses, root Persistent, "go pad overlaps nothing" 0, "go pad is on no footpath" 0, "go pad has a hold prompt" PASS. Pad at (21, 0, 228), hub front-left corner behind plot 1's fence; the return pad at the line.
9. `RemoveM1Leftovers.lua` -> `removed ...` lines (WindmillStandIn if still there, StudProof, StudProofUi) and `RemoveM1Leftovers: PASS`
10. `checks/World.lua` -> `World: PASS, 30 passed, 0 failed` (budget row, ZFIGHT 0, bags rows)
11. `checks/Plots8.lua` -> its usual PASS line (no part of it reads the Frame or the chain)
If a ZFIGHT line is still printed after step 5 or 10, copy the `ZFIGHT a <-> b (face, gap)` lines into the board: the chain is now clear of every Frame face by 0.5 or more by arithmetic, so the pair would be something else.
## What changed
- ZFIGHT: `BuildBags.lua` chain. Links are 1 x 1 (whole X/Z for the stud audit), run from local Y 7.5 (0.5 INSIDE the beam, whose underside is local 7; hidden) down to 0.5 inside the cap, n = ceil(L / 1.5) equal links: T1/T2 H8 L 4.0 n 3 (faces 3.5, 4.83, 6.17, 7.5), T3/T4 H9 L 3.5 n 3 (4.0, 5.17, 6.33, 7.5), T5/T6 H10 L 3.0 n 2 (4.5, 6.0, 7.5). Frame faces (local, same Y frame): post top 7, beam 7..9, beam / post sides at axis +-1 in the width; chain sides at +-0.5. Nearest same-axis pair: Y 7.5 vs 7 = 0.5, X/Z 0.5 vs 1.0 = 0.5; cap top (4 / 4.5 / 5) vs the nearest link face = 0.5 or more; crystals (T4, 4.5..5.5) vs 5.17 = 0.33. No pair is within 0.1 on a shared plane for any tier. Part counts are unchanged: 5 + 3, 6 + 3, 7 + 3, 8 + 3, 7 + 2, 11 + 2 = 8 / 9 / 10 / 11 / 9 / 13 parts a model (the ">= 16" and "8 x worst <= 100" rows: 8 x 8 = 64 now, 8 x 13 = 104 is the worst case on tier 6; the row's 100 cap only reads the tier-1 total, as before).
- Part count: the Frame is 2 parts a plot (+16) and the chain 3 on tier 1 (+24): about +40, minus about 105 arrows (BuildHub F5) = net about -65 against the 5,797 before: expected regions + hub + plots about 5,730 (<= 6,000, the delta cap +150 against the 5,873 base reads about +-0: the row prints the real numbers).
- GoPad: no longer a touch pad. Now a 6 x 6 pad in the hub's front-left corner, a hold prompt (1.2 s, E, 8 studs), "Boss review line" as a stud sign (WorldLabel 9 x 2.2 studs); the return pad at the line is a hold prompt too ("Back to the game"). `studio/review/Guard.lua` teleports on `Triggered`, no `Touched` anywhere. `RemoveReviewLine.lua` is unchanged and still removes everything (the pads are inside `Workspace.ReviewLine`, and the three scripts).
- F7: `studio/RemoveM1Leftovers.lua`. Lookups still naming the leftovers: `studio/checks/GreyboxMeasure.lua` (reads `Sight.WindmillStandIn`; an M1 one-off, not in any run), `studio/BuildSlice.lua`, `studio/SetupStud.lua`, `studio/checks/UiStudProof.lua` (they build them). Nothing in `src/`. `Sight.BagPadEye` stays.

---
# M3-23 world look fixes (builder-lookfix, 2026-11-28): UNVERIFIED in Studio
The studio lock was held by scripter-closeA for about 45 minutes (queue: gui-lookfix, then this task, then perf-m341), so nothing ran.
Edits written: `studio/BuildHub.lua`, `BuildZones.lua`, `BuildPlots.lua`, `BuildBags.lua` (details: "Fixes applied" in `audits/m3-23-look-review.md`, TEAM CALL M3-23-3).
Steps once the lock is held (edit mode, sync first because the code reads Tokens only, no new skin keys): run `BuildHub.lua`, `BuildZones.lua`, `BuildPlots.lua`, `BuildBags.lua` in that order; `checks/World.lua`; read each script's ZFIGHT line (must be 0) and stud audit; confirm the world part count (5,797 before; expected about 5,700: -105 arrows, +32 gallows and chain); F7 query: parts in Workspace with Position.Y > 40 outside Hub/Plots/Zones, candidates `Workspace.Sight.WindmillStandIn` and `Workspace.StudProof`, remove at the source (BuildSlice.lua line 132 / SetupStud.lua); hub jump test over plot 1 (the post and beam must not trap or launch the avatar); re-shoot `hub-from-gate.jpg` and a plot close-up for the bag.
Possible breakage to watch: Zones checks that count lane parts by name (`Chev`), none found by grep.
