# M6-KIT-1b: kit meshes, redone round and smooth (modeler-3d, opus, 2026-11-29)

Replaces KIT-1 (`m6-kit1-meshes.md`, rejected at the look). Script `tools/blender/kit_m6b.py` (headless Blender 5.3, `-b --factory-startup`, no Blender MCP, no window, no Higgsfield, no Studio). `kit_m6.py` left as it was; `ripple.png` is not redrawn (KIT-1's `assets-src/models/m6/kit/ripple.png` stands).
Re-run: `D:/Games/steamapps/common/Blender/blender.exe -b --factory-startup --python tools/blender/kit_m6b.py` (about 15 s; `-- only=A,B` for single pieces, `-- noscenes` to skip the assemblies).

## What is kept from the spec (builders and AMB-1 unaffected)
The 27 names, every box size in studs, pivot = box centre (stand pieces have their base at -Y/2), DS flags, collision rules, colour by `MeshPart.Color` from the skin keys, and the tag contract (critters face -Z as `HFB_AmbPath` needs, except the fish: see "Known problems"). One white material `Kit_White`, no UVs, **no vertex colour, no texture**. Two-colour pieces use the spec's split: awning = N-5 (two copies, the second shifted X/12), bunting = N-6, tree = canopy piece + N-1 box trunk, palm = Trunk_Curve + Frond_Fan. Flowers are one colour (petal shading and a raised dome centre carry the read).
Export as KIT-1 (FBX_SCALE_ALL, -Z forward, Y up, Blender (-X, Z, Y) -> Roblox (X, Y, Z)), except `mesh_smooth_type = "OFF"` (normals only) so the split normals arrive as built.

## How the look was made (TEAM CALL M6-KIT1b)
- Canopies, bushes, rocks, cactus, dead tree, hill: **metaball clusters** of overlapping spheres merged into ONE surface (clean outline, no interior faces), cut flat where they stand (canopies and Rock_A closed underneath, since they are seen from below or float), decimated to a triangle target, then smooth shaded with hard edges only above a per-piece angle (canopies 75 degrees: only the underside rim; rocks 24: a few planes; crystal 20: faceted).
- Lathe / sweep pieces (Cone_Tier, Trunk_Curve, Arch, Rope_Swag, Tyre, Boat) are smooth with hard edges at tier rims, trunk rings, gunwales.
- Sheets (Frond_Fan, Tuft, Vine_Hang leaves, Bunting flags, Cloth_Banner) are one-sided as before (DS), now broad and curved.
- Critters and Skull_Panel stay cube-built (the style guide's critter line), at 0.1-stud cells for critters, greedy-merged.

## Piece table (from `assets-src/models/m6/kit_b/kit_report.json`)
Size is the measured bounding box (Roblox axes); every centre measured at (0, 0, 0) = box centre. "Open edges" are the intended open bottoms / sheet edges, or (voxel pieces) T-junctions on coplanar merges, not holes. Every piece: 0 loose vertices or edges, 0 edges shared by more than two faces, 0 duplicate or degenerate faces, 0 faces wound against a neighbour.

| Piece | Tris | Size studs (= box) | Parts | Open edges | Faces inside another part | File |
|---|---|---|---|---|---|---|
| Blob_A | 678 | 8 x 6 x 8 | 1 closed | 0 | 0 | `assets-src/models/m6/kit_b/Blob_A.fbx` |
| Blob_B | 698 | 10 x 6 x 8 | 1 closed | 0 | 0 | `.../Blob_B.fbx` |
| Cone_Tier | 540 | 8 x 12 x 8 | 1 closed | 0 | 0 | `.../Cone_Tier.fbx` |
| Frond_Fan (DS) | 608 | 14 x 4 x 14 | 7 leaves + hub | 196 (leaf edges) | 0 | `.../Frond_Fan.fbx` |
| Trunk_Curve | 392 | 2.5 x 12 x 5 | 1 | 8 (bottom) | 0 | `.../Trunk_Curve.fbx` |
| Tuft (DS) | 128 | 2 x 2 x 2 | 8 blades | 96 | 0 | `.../Tuft.fbx` |
| Flower_Heads | 680 | 4 x 1.5 x 3 | 5 heads + 5 stems | 40 (stem ends) | 0 | `.../Flower_Heads.fbx` |
| Cactus | 519 | 5 x 10 x 3 | 1 | 13 (bottom) | 0 | `.../Cactus.fbx` |
| Dead_Tree | 519 | 7 x 12 x 6 | 1 | 11 (bottom) | 0 | `.../Dead_Tree.fbx` |
| Vine_Hang (DS) | 522 | 4 x 12 x 1.5 | 3 stems, 3 lips, leaves | 250 | **28** (leaf roots tucked under the top lips; hidden) | `.../Vine_Hang.fbx` |
| Rock_A | 130 | 5 x 4 x 5 | 1 closed | 0 | 0 | `.../Rock_A.fbx` |
| Rock_B | 190 | 8 x 5 x 6 | 1 | 16 (bottom) | 0 | `.../Rock_B.fbx` |
| Crystal | 90 | 5 x 8 x 4 | 5 shards | 30 (bottoms) | 0 | `.../Crystal.fbx` |
| Hill_Mound | 519 | 40 x 16 x 30 | 1 | 39 (bottom) | 0 | `.../Hill_Mound.fbx` |
| Mountain_Flat | 574 | 80 x 40 x 6 | 1 (relief front, flat back) | 84 (bottom) | 0 | `.../Mountain_Flat.fbx` |
| Arch | 256 | 16 x 12 x 3 | 1 | 16 (feet) | 0 | `.../Arch.fbx` |
| Bunting_Run (DS) | 218 | 12 x 3 x 0.4 | rope + 3 flags | 36 | 0 | `.../Bunting_Run.fbx` |
| Rope_Swag | 400 | 12 x 2.5 x 0.6 | 1 closed (twisted) | 0 | 0 | `.../Rope_Swag.fbx` |
| Cloth_Banner (DS) | 108 | 6 x 8 x 1 | 1 | 30 | 0 | `.../Cloth_Banner.fbx` |
| Awning_Round | 840 | 12 x 3 x 9 | 6 closed slats | 0 | 0 | `.../Awning_Round.fbx` |
| Tyre | 224 | 3 x 1 x 3 | 1 closed | 0 | 0 | `.../Tyre.fbx` |
| Boat | 240 | 10 x 3 x 4 | hull + 2 thwarts | 16 (thwart ends) | **2** (thwart end slivers in the hull wall; hidden) | `.../Boat.fbx` |
| Skull_Panel | 136 | 10 x 10 x 1 | voxel | 124 (T-junctions) | 0 | `.../Skull_Panel.fbx` |
| Critter_Bird | 186 | 1.2 x 1 x 1.6 | voxel | 158 (T-junctions) | 0 | `.../Critter_Bird.fbx` |
| Critter_Butterfly (DS) | 134 | 1.2 x 0.2 x 1 | voxel | 106 (T-junctions) | 0 | `.../Critter_Butterfly.fbx` |
| Critter_Crab | 356 | 1.6 x 0.8 x 1.2 | voxel | 264 (T-junctions) | 0 | `.../Critter_Crab.fbx` |
| Critter_Fish | 148 | 1.4 x 0.6 x 0.4 | voxel | 96 (T-junctions) | 0 | `.../Critter_Fish.fbx` |

**Total for one of each: 10,033 triangles** (target about 12,000). Spent where the eye goes: canopies/bushes 678 and 698, pine 540, palm crown 608, flowers 680, awning 840. Every piece is under Roblox's 20,000-triangle mesh limit by far.

## Look-and-fix rounds (renders read beside `requirements/m6-map-mockups/board-2`, `-3`, `-4`)
- **Round 1** (first build vs board-3 A): canopies were pear-shaped with one peak; cactus arms swallowed by the body; Tuft blades thin; Flower_Heads specks; Awning read as a ribcage (full half-hoops); rocks pebble-smooth; bunting flags small; sheet labels drawn over pieces; a metaball inner shell in Blob_B. Fixed: Blob_A respaced into a wider lumpy cloud (7 ring lumps + 5 upper + crown, flatter base); cactus body thinner, arms set out 2.4 with an elbow; Tuft 8 broad blades; flowers rebuilt as one closed head each; Awning made a quarter-round canopy high at the back with a rounded tongue on each slat; rocks sharper (24 degrees); flags 1.7 wide; only the largest metaball part kept.
- **Round 2** (assembly scenes): trees, pine, bushes, vines, palms, banner and the interleaved red/white awning all read as the mockups' shapes. Still weak: flowers read as flat star pads; the bird was a muddled block. Fixed: flower petals made round (5 vertices a petal, notched between), cupped, with a raised dome centre, heads tilted toward the lane; bird rebuilt with a slim body, a small head and beak, flat spread wings and a tail fan.
- **Round 3**: flowers read as round blossoms in the meadow scene; their cost cut from 1,080 to 680 by dropping the underside ring; vine lips and boat thwarts narrowed to clear overlaps.

## Renders (`assets-src/renders/m6/kit_b/`)
- One per piece: `<Piece>.png` (3/4 view, a Roblox-like colour); from below: `Blob_A_below.png`, `Blob_B_below.png`, `Cone_Tier_below.png`, `Frond_Fan_below.png`, `Awning_Round_below.png`, `Critter_Bird_below.png`, `Critter_Butterfly_below.png`.
- Sheets: `sheet_all.png` (all 27 at one scale with the 5-stud bar), `sheet_detail.png` (without hill, mountain, arch). On `sheet_all.png` the big-row labels sit a row low; `sheet_detail.png` labels are right.
- Assemblies (Workbench, one sun with shadows, a 5-stud blocky avatar for scale; ground and wall studs are render stand-ins, larger than Roblox's):
  - `scene_1_meadow_tree_row.png`: tree row on grass by a stud wall (3 canopy trees S/M/L on box trunks, pine, bushes, vines off the wall lip, flower drifts in pink/yellow/white, tufts, rocks, birds, butterflies).
  - `scene_2_plot_corner.png`: plot corner (gallows with the two-copy red/white awning, bunting pair on a picket fence, flowers, bushes, tree with tyre swing, bird, butterfly).
  - `scene_3_pirate_beach.png`: pirate/beach corner (two palms, red banners, rope swag, skull panel, life ring, rocks, boat on water, reeds, crabs, fish, gulls).
  - `scene_4_far_shapes.png`: hills, two mountain bands, arch, cacti, dead tree, crystals, rocks, floating rock.

## Import list (for the main session; ServerStorage.KitScratch, OWN-1 route)
3D Importer: Merge Meshes off, Scale Unit studs, Set Pivot to Scene Origin on. Each FBX holds one mesh named as the piece; template MeshPart name = the piece name.

| File | Mesh name | Texture |
|---|---|---|
| `assets-src/models/m6/kit_b/<Piece>.fbx` for each of the 27 pieces above | `<Piece>` | none (colour from `MeshPart.Color`) |
| `assets-src/models/m6/kit/ripple.png` (from KIT-1, unchanged) | image for the `Flow` Texture | itself |

Collision as the spec: `Rock_B`, `Boat` CanCollide with `CollisionFidelity = Box`; all others off. `DoubleSided = true` on the DS pieces. `RenderFidelity = Automatic`.

## Known problems, said plainly
- **Critters are still small**: their boxes (1.2 to 1.6 studs, the spec's "nothing small and cubic reads as a boss" rule) make them dots past about 20 studs whatever the shape. Up close they read (bird with wings and beak, red crab with claws and eyes, fish with tail fork, butterfly with four wings), but the bird is still blocky. If the look wants them seen from the lane, the builders' Size is the lever (spec caps critters at 1.6).
- **Fish faces sideways to its jump**: the spec box is 1.4 long on X, but `Ambient.lua` P_JUMP poses with `CFrame.lookAt` (-Z forward), so the fish will leap side-on. Box kept as briefed. Fix options for the orchestrator: a fish box of 0.4 x 0.6 x 1.4 (spec change, I can re-run in seconds) or a yaw offset in the controller.
- Vine_Hang: 28 leaf-root faces sit under the top lips, Boat: 2 thwart-end faces in the hull wall. Both hidden; not fully clean.
- Rocks read smoother than "a few planes" at a distance; Mountain_Flat's relief only shows at an angle (head-on it is a soft silhouette).
- Workbench renders are not Roblox lighting; colour and shading in Studio are unjudged.

## UNVERIFIED
- Nothing imported or uploaded (no Studio, no uploads by brief). Size, pivot, the -X/Z/Y axis route for this file set, `DoubleSided`, Box collision, and whether Roblox keeps the exported split normals (smooth with hard rims) are untested in Studio.
- Phone cost of the higher triangle counts (canopies about 680 each, many copies) is for PERF-H to measure.
- On-screen (main session, holding `computer` then `studio`, after import): Blob_A and Blob_B on N-1 trunks next to an avatar at the zone 1 lane camera beside board-3 A; the two-copy awning on the plot gallows beside board-2 A (stripes interleave, no z-fighting on the 0.2 and 0.04 overlaps); Frond_Fan on Trunk_Curve and the banners beside board-4 A; Flower_Heads at 30 studs on the phone profile; shading smooth (no faceting) on the canopies.
