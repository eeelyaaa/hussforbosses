# M3-11: the manager's stud look in the world (builder, 2026-11-26)

## What changed
- New `studio/lib/StudLook.lua` (API in `requirements/m3-stud-look.md`, "M3-11 as built"). BuildSlice, BuildStrip, BuildHazards, BuildReviewLine and SetupStud now call it; none sets Material / MaterialVariant / surfaces itself. SetupStud gained proof set C (X 640, the new look) beside A and B.
- Re-run in the open place (studio lock held, released): sync, SetupStud, BuildSlice, BuildStrip, BuildHazards, SetupBosses (BuildSlice wipes Zones, so the six bosses were put back), BuildReviewLine. `workspace.HFB_CheckSkinNoArm` set and cleared; no hook left armed; edit mode, play not started; QualityLevel back to Automatic, camera Fixed.
- The place is modified and NOT saved: the manager (or the main session) saves it.

## Scripted results
- `checks/StudLookCheck.lua` PASS: 119 visible parts in Hub / Plots / Zones / Sight (bosses skipped): 115 are Plastic Block parts with Top = Studs, Bottom = Smooth, no variant; 4 are cylinders/balls (log, three hazard bodies) with the `Stud` variant; 0 bad. 3 parts have a fractional top size (plot spots/pads, one zone part), left as the layout has them. `MaterialService.Stud` still exists. No MeshPart is in the world outside bosses (bosses stay on their atlas, smooth).
- ZFIGHT 0 pairs: BuildSlice (106 boxes), BuildStrip (145), BuildHazards (22 against 167). All BuildSlice / BuildStrip / BuildHazards / BuildReviewLine PASS, 0 failed.
- `tools/check_guard.py` 80 scripts, 0 missing; `check_labels.py` 0 problems; `check_skin.py` 0 hits; `CheckSkin.lua` (parts A to E) 13 passed, 0 failed.

## Measured risks (edit mode, no one can see)
- Quality level 1 / 5 / 10 set and read back through `settings().Rendering.QualityLevel` (scriptable); camera at 10 / 40 / 100 studs looking down the zone 1 ground slab: the render loop held 60 fps in all nine cases (59.3 once at level 5, 10 studs). That is the display cap, so it shows no frame-time regression on the 412 x 144..236 stud slabs, not their GPU cost. Whether studs draw at level 1 or fade at 100 studs is NOT measurable from a script: on-screen.
- Eight slabs of 412 studs wide carry studs (Hub floor, six zone grounds, review floor): one Part each, studs drawn by the engine.

## On-screen checks owed (main session, `computer`, studio lock): UNVERIFIED until looked at
1. Next to the manager's grey part (`Workspace.Part`, ~495, 0.5, 409): `Workspace.StudProof.Set_LEGACY` (X 640..720, Z 400..470) at camera 10 / 40 / 100 studs: square studs, light rim, dark inner shadow, same as the grey part. Compare with Set_StudProof_B (variant).
2. The zone 1 ground and the hub floor at 10 / 40 / 100 studs, each at QualityLevel Level01, Level05, Level10 (reset to Automatic): studs stay (or fade evenly), no on/off flashing while the camera moves along Z (M2-04's goal).
3. Phone width (874 x 402 and 375 wide): studs not a moire/noise at distance; the pad ring, lane and walls read.
4. Walls' side faces and the thin lane edges: studs only where >= 1 stud tall; check for odd look on the 0.2 stud lane/line strips and rotated pieces.
5. The log and hazards 2 to 6 (variant Stud, smooth top) next to studded ground: acceptable, or ask for another route.
