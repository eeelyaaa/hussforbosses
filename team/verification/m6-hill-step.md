# M6-HS: stud-style background hills, Hill_Step and Mound_Step (modeler-3d, 2026-11-30)

The manager (2026-11-30): "we should remodel the hills in backgreounds to be stud style I think. it doesn't work well with the assets on top of them."
Script: `tools/blender/kit_m6d.py` (headless Blender, `-b --factory-startup`; no Higgsfield, Studio or lock). It loads kit_m6b.py's helpers
(fit, R2B, check, export, Workbench look) without running its main, so pivot, axes, FBX settings and the material are the kit's own.
`Hill_Mound` (kit_b) is untouched. Re-run:
`D:/Games/steamapps/common/Blender/blender.exe -b --factory-startup --python tools/blender/kit_m6d.py` (add `-- norender` for FBX only, `-- preview` for the four-angle piece previews).
Not imported, not committed.

## Pieces (FBX re-imported in Blender to confirm; Roblox axes)
| Piece | Tris | Nominal box (studs) | Use | Flat top (measured, at the box top, covers the centre) | Studs | Shading |
|---|---|---|---|---|---|---|
| **Hill_Step** | **298** (Hill_Mound 519) | 36 x 36 x 30 | every tall hill: band 1 hub hills, band 2 mid hills, the lane's-end hills, zone 1-6 "mountains behind the walls" | X -6..6, Z -6..6 of the box: **33% x 40%** of the footprint (12 x 12 at the nominal box; 12 x 24 at 40 x 61 x 60; 30 x 24 at 90 x 50 x 60; 9.3 x 14.4 at band 1's 28 x 36) | 16, square, open-bottom, on the four lower ledges, none on the top tier | flat (hard edges above 20 deg) |
| **Mound_Step** | **106** | 12 x 3.5 x 6 | the wall-top grass-lip mounds (hub, zones 1-6) and the zone 2 dunes | X -3..1.5, Z -1.5..1.5: 37.5% x 50% | 5 small ones on the ledges | flat |

Both: one object named as the piece, size = box, bbox centre 0,0,0, origin 0,0,0, rotation 0, scale 1, one material `Kit_White`, 0 UV layers, 0 colour attributes (colour from `MeshPart.Color` like every kit mesh). 0 non-manifold, 0 degenerate, 0 duplicate faces, 0 inconsistent winding, positive volume (outward). Bottom open (it stands from Y -1, sunk 0.3, as Hill_Mound). Full check: `assets-src/models/m6/kit_d/kit_d_report.json`.
Said plainly: "closed" holds for the hill body (no inner faces, bottom open); each stud is its own open-bottom component sunk 0.06 (design units) into its ledge, like the flower stems in kit_c. Boundary edges reported are the hill's open bottom plus the stud bottoms, all hidden.

## How it is built
- **Terraces:** 5 tiers on a 12 x 10 cell grid (Mound_Step: 3 tiers on 8 x 4), each tier a rectilinear outline with notches 2-3 cells wide and offsets: some sides drop two tiers sheer, others step every tier, so it is neither a wedding cake nor a pyramid. Tier heights 3.0 / 2.8 / 2.5 / 2.1 / 1.6 of 12. Built as one heightfield, walls split at every level (no T-junctions), coplanar faces dissolved, triangulated: the body is 138 triangles.
- **Studs (TEAM CALL M6-HS-2):** kit meshes have no UVs and `F.mesh` gives every kit mesh `StudLook {smooth = true}`; legacy Studs surfaces never draw on MeshParts (`m3-10-stud-diagnosis.md`), and the `Stud` MaterialVariant on a no-UV mesh stretched 1x-3x per axis is unmeasured. So the cheapest stud read that needs no build change and no Studio test is geometry: **square** studs (the style guide's stud is a square with sharp corners), 4 sides + top = 10 tris each, 0.8 cell wide (2.4 studs at the nominal box, 6 at band 2's 90 wide), 0.4 units tall, on the outer cells of the four lower ledges by a fixed parity (6 / 5 / 3 / 2 a tier). 16 studs = 160 tris; that is what the 300 budget allowed.
- **Flat top:** the top tier carries no studs, so the box top IS the flat top over the centre. A prop placed by the builds on the nominal box top (trunk base at top - 1, i.e. 0.7 below the surface after the 0.3 sink) stands on a real flat face.

## Renders (`assets-src/renders/m6/hill_step/`, Workbench, not Roblox lighting)
- `hill_step_sheet.png`: rows = band 1 hub hill 36 x 73 x 28 + tree, zone mountain 40 x 61 x 60 + tree (trunk 6 x 12 x 6 + Blob_A 24 x 18 x 24, placed as BuildZone<n> places it), band 2 hill 90 x 50 x 60, wall-top mound 12 x 3.5 x 6, zone 2 dune 5 x 2.5 x 14 (as the dune call stretches it). Columns = grass lane / grass side / sand lane / sand side. In every tile **Hill_Mound is LEFT, the new piece RIGHT**. "Lane" = a camera 6 studs up (2 for mounds), the hills turned 35 deg so two walls show; "side" = a horizontal camera 90 deg round.
- Tiles alone: `<row>_<colour>_<view>.png`; `sky1_grass_high.png`, `band2_grass_high.png` from above; the pieces alone from four angles: `pv_<Piece>_<el>_<az>.png` (`pv_all.png` stitched).

## My read of the sheet (honest)
- **Reads as stud-brick terrain at every box: yes for the shape.** Every new hill is chunky stacked slabs with right-angle steps; the old one is a soft blob next to studded walls. The tree trunk sits flush on a flat top in every tall case; on Hill_Mound the same trunk floats over the rounded peak (what SeatOnHills had to fix).
- **Tall-narrow (36 x 73 x 28) is the weakest:** it reads as a stepped brick tower / stacked blocks, not a spike, but it is steep (the 2x vertical stretch makes each ledge 3 studs deep for 12-15 studs of riser). It is the box the build asks for; a wider footprint or a shorter box would read more like a hill. Not my call to change the build.
- **The studs are the weakest element.** At 40-80 studs they show as small square nubs on the ledges; from the lane (below) they show as small dark notches on the ledge edges, which can read as crenellations or windows rather than studs. At 150-300 studs (band 2) they are a few pixels; there the stud read is the stepped silhouette plus the studded world around it. The look in Roblox lighting is unjudged.
- **Mound_Step:** reads as a low stack of 2-3 slabs; the bottom slab's 1-cell lip is thin at the dune's 2.5 height (0.9 studs). Stretched to the dune's 5 x 14 the studs become 0.5 x 3.5 slivers: barely visible, harmless.
- Not seen in Studio: colour, lighting, the real views, how it sits against the walls (z-fighting with the wall faces is the builder's check, as before; the hill's walls are flat now, so a hill whose footprint edge lands on a wall face would fight where the blob did not).

## For the import (main session)
`assets-src/models/m6/kit_d/Hill_Step.fbx`, `assets-src/models/m6/kit_d/Mound_Step.fbx`; same 3D Importer settings as kit_b/kit_c (Merge Meshes off, Scale Unit studs, Set Pivot to Scene Origin on), group-owned; put each MeshPart template in `ServerStorage.KitScratch` named `Hill_Step` / `Mound_Step` (FillKit `template()` looks it up by piece name, also inside an importer Model). Keep the `Hill_Mound` template.

## What the builder must change after the import (I edited none of these)
1. `src/ReplicatedStorage/Skins/brickbrawl/Dressing.lua` `kit.meshes`: add `Hill_Step = <new id>, Mound_Step = <new id>` (keep `Hill_Mound`). `src/ReplicatedStorage/Skins/stub/init.lua` `meshes`: add `Hill_Step = 0, Mound_Step = 0`.
2. `studio/lib/FillKit.lua` `FK.KIT_TRIS`: add `Hill_Step = 298, Mound_Step = 106`.
3. Switch the `F.mesh(... "Hill_Mound" ...)` calls (sizes, positions, yaws, colours unchanged):
   - **to `Hill_Step`:** `BuildSky.lua` line 68 (band 1 `Hill`n, 8) and line 114 (`hill2`: band 2 `Mid`n and the lane's-end hills, 10); `BuildZone1..6.lua` the "mountains behind the walls" `Hill%d%s` calls (Z1 l.442, Z2 l.446, Z3 l.454, Z4 l.428, Z5 l.418, Z6 l.427).
   - **to `Mound_Step`:** `BuildHub.lua` l.680 (`Mound`n on the hub walls); `BuildZone1..6.lua` the wall-top `Mound%d` calls (Z1 l.402, Z2 l.392, Z3 l.392, Z4 l.374, Z5 l.365, Z6 l.374); `BuildZone2.lua` l.317 the three `Dune` calls.
   - Optional for the dunes: the call stretches the mesh's X to the depth (5) and Z to 14, so the mesh's long axis is squeezed; `cmesh(..., 14, 2.5, depth, 90, ...)` would keep the steps the long way. Either reads as stacked slabs.
4. Checks: `checks/WorldHub.lua` l.107-110 (`hubP.Hill_Mound == nMounds`) -> `hubP.Mound_Step`; `checks/WorldZ1..6.lua` `byPiece.Hill_Mound >= N` -> `(byPiece.Hill_Step or 0) + (byPiece.Mound_Step or 0) >= N` (the zone counts mix mountains, mounds and Z2's dunes); `BuildSky.lua` l.201 check text names Hill_Mound (the 25,000 cap still holds).
5. **Re-run the builds, do not swap MeshIds in place.** `SeatOnHills.lua` has already lowered props on the old blobs by several studs; on a flat-topped Hill_Step those props would be buried. BuildSky and BuildZone1..6 put them back at the nominal top.
6. **SeatOnHills.lua is no longer needed** for Hill_Step: the zone trees' trunk base is at top - 1, i.e. 0.7 inside the flat top (it moves nothing); band 1's trunks start at the surface (y0 - 0.3), so a run would lower them 0.3 to its 0.6 SINK, harmless. Keep it in the run order as a guard or retire it; its rays at the prop base hit only the top tier (no studs there). Its name match (`Hill%d`, `Mid%d`) still finds the hills.
7. Triangles: skyline 18 hills x (519 - 298) = **3,978 fewer as modelled (22,730 -> about 18,750)**; zones 221 fewer per mountain, 413 fewer per mound or dune.

## On-screen list for the main session (UNVERIFIED until looked at; `computer` then `studio`)
- Hub gate view and a zone 1 / zone 2 lane view after the rebuild: hills read as stacked brick slabs in capA/capB and band2 colours; trees sit on the flat tops (no floating, no burying); the studs read as studs, not windows (if they read as windows, the fix is fewer/lower studs, a re-run of kit_m6d.py with other caps).
- Hub wall tops and zone 2's dunes: Mound_Step on the cap, no z-fighting with the cap or wall faces.

## Orchestrator: import, rebuild and look (2026-11-30 08:15)
- Imported through Studio, Creator = the group: Hill_Step 82023321772806, Mound_Step 97645888841773 (GetProductInfo: Group:432262304). Templates in ServerStorage.KitScratch.
- Switched: Dressing kit.meshes, stub, KIT_TRIS, BuildSky (2 calls), BuildZone1-6 (hills and wall-top mounds), BuildZone2 dunes, BuildHub mounds, WorldHub / WorldZ1-6 rows.
- Rebuilt: BuildHub, BuildPlots, BuildSky, BuildZone1-6, BuildHazards, SetStreamingModes, BuildBags, SeatOnHills (band 1 trunks 0.6 into the flat top). In the place: 54 Hill_Step, 30 Mound_Step, 0 Hill_Mound.
- Checks: WorldHub 25/0, World 39/0, WorldSky 14/0, WorldZ1 20/0, Z2 18/0, Z3 20/0, Z4 19/0, Z5 19/0, Z6 20/0, HazardWay 32/0, every build 0 failed.
- Looked (edit, desktop): hub back hills from above (brick terraces with studs, trees on flat tops), zone 2 from above the lane (sand terraces, cactus on a flat top),
  the hub from the gate at player height (nothing broken). NOT looked at: zones 1, 3-6 hills, wall-top mounds and dunes up close, play mode, phone size, in-view triangles.
- Saved to Roblox 08:18:03.
