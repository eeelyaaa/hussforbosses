# M3-13 the 8 plots (builder, 2026-11-28, `studio/BuildPlots.lua`)
Run from the open place with the Studio MCP under lock `builder-worldlook`, edit mode, `require(game.ServerStorage.DevSync:Clone()).run("BuildHub.lua")` then `.run("BuildPlots.lua")` (no full sync: other agents were mid-edit).

## Scripted (PASS)
- BuildPlots: PASS 0 failed. 8 plots found by the replicated `Plots.all()` lookup (Model, numeric PlotId 1..8, OwnerUserId 0); for each plot `Carry.plotFrame` (from Spot_1/2/9) gives the template's bag pad (39, 7), spawn (31, 12), entrance (25, 0.5), crate (5, 6); the spawn's look vector is local +x (faces the bag); 17 `Spot_k` + 17 `CashPad_k` with `SpotIndex`, all inside 50 x 92. Systems need no code change for these names, tags or attributes (read `Systems/Plots`, `Base.spotPart`, `Carry.plotFrame`, client `partOf`).
- Tags: HFB_Spot 136, HFB_CashPad 136, HFB_BagPad / PlotEntrance / PlotSpawn / Crate / NameBoard / SpotsFullSign 8 each; no HFB_LockPad / LockBoard, no shield parts. Plot 1 bag pad X 85..93, Z 179..187; entrances at X 125/179/233/287 (Z 114) and Z 143/197 (X 96 and 316), as the spec.
- StudLook audit 0 bad (1,200 plot parts). ZFIGHT 0 pairs (3,474 visible boxes, whole Workspace). No Baseplate. Fence boxes inside the hub and clear of each other and of the track.
- Part counts: plots 1,248 (156 per plot), hub 2,186 (floor cells 1,230), hub + plots 3,434 (spec: hub <= 3,000 incl. plots; world <= 6,000). **Over the hub budget by about 430**: the saving the spec names is `FLOOR_CELL = 16` in BuildHub (about -900 parts); left at 8 pending the orchestrator.
- Labels: SurfaceGuis only (name board "OwnerName", bag sign "BAG"), sized in studs; `check_labels.py` 0 problems; `check_guard.py` 104 scripts 0 missing; `check_skin.py` 0 hits.

## Jump test (play mode, server-owned character, WalkSpeed 24, jump held 2.5 to 3.5 s into each wall, rise measured 7.3)
Held (no exit): back wall at X 60, 120, 206, 300; left wall at Z 60, 130, 200; right wall at Z 140, 200; front wall at X 60, 100, 300, 330; both terrace stairs; stack 1; into every plot's back fence; plot 1 to plot 2 and plot 3 to plot 4 side fences. Gate control: walks through (Z 259 to 280). The FIRST run (before the invisible additions) climbed the left and right terraces and the front stack to the wall top and went over the left wall via the proud cells: fixed by the keep-off shells, wall guards and 30-tall plot blockers (decisions M3-12d-1).

## Run times at WalkSpeed 24: COMPUTED, not measured (a 9-route play-mode walk timed out the MCP)
Direct route bag pad -> entrance -> (206, 234): plots 1 and 8 132 studs 5.5 s; 4 and 5 139 / 5.8 s; 2 and 7 160 / 6.7 s; 3 and 6 162 / 6.7 s; to zone 1's ring edge (233, 268): +44 studs: 7.3 / 7.6 / 8.5 s. Fallback spawn (206, 160) to the gate 74 studs 3.1 s. These match the spec's table (5.0 to 6.6 s). UNVERIFIED in engine: the in-play timing for M3-43.

## NOT done / for the orchestrator
1. **Sync the skin, then re-run BuildHub and BuildPlots.** The place's synced `Skins` lack the new Tokens (zone floorA..capB x 6, fencePost, fenceRail) and the new Dressing rows: both scripts printed "TOKENS MISSING" and used old tokens (grass / structure colours) and the spec's scenery rows. Geometry, counts and z-fight are right; the colours on screen are NOT the spec's until the sync.
2. `Skins/brickbrawl/Lighting.lua` line 62 (`colorShiftTop = hex("#FFFFFF") -- warm shift ...,`) has the comma inside the comment: a syntax error unless fixed (not mine; lighting-specialist).
3. Re-run `SetStreamingModes.lua` if it covers Plots (plot models were rebuilt). Run `CheckSkin.lua` after the sync (Dressing hub keys now have the same shape in the stub).
4. On-screen look (UNVERIFIED), phone 874 x 402 then desktop, spec section 8 cameras: L1 (206,14,150)->(206,20,236); L2 (206,12,226)->(206,10,60); L3 (150,10,170)->(40,20,50); L4 (12,6,180)->(0,12,180); L5 (110,8,197)->(60,2,197); L6 (206,10,244)->(206,16,356) (zone 1 is the strip stand-in: wall/colour there is M3-14); L12/L13 in play. Check the name board and bag sign text, the notch above the lintel, drips and merlons.
