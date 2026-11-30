# M6-KIT-1: kit meshes (modeler-3d, 2026-11-29)

Script `tools/blender/kit_m6.py` (headless, Blender 5.3, no Higgsfield). Output `assets-src/models/m6/kit/` (27 FBX + `ripple.png` + `kit_report.json`), renders `assets-src/renders/m6/kit/` (one PNG per piece, `sheet_all.png` all at one scale with the 5-stud bar, `sheet_detail.png` the same without hill, mountain, arch at 2x). Re-run: `D:/Games/steamapps/common/Blender/blender.exe -b --python tools/blender/kit_m6.py`.

Every piece: 1 Blender unit = 1 stud, bounding box = the spec's Box exactly, origin = box centre (spec 2.1; the base is at -Y/2), no bottom faces on standing pieces, flat faces, one white material `Kit_White`, no UVs, no vertex colour, no texture. Stored as Blender (-X, Z, Y) and exported with the M5 settings (FBX_SCALE_ALL, -Z forward, Y up) so it lands at Roblox (X, Y, Z) like the bosses.

| Piece | Tris (cap) | Size studs (box) | Pivot | File |
|---|---|---|---|---|
| Blob_A | 90 (120) | 8.0 x 6.0 x 8.0 | box centre | `assets-src/models/m6/kit/Blob_A.fbx` |
| Blob_B | 126 (160) | 10.0 x 6.0 x 8.0 | box centre | `assets-src/models/m6/kit/Blob_B.fbx` |
| Cone_Tier | 72 (120) | 8.0 x 12.0 x 8.0 | box centre | `assets-src/models/m6/kit/Cone_Tier.fbx` |
| Frond_Fan (DS) | 112 (160) | 14.0 x 4.0 x 14.0 | box centre | `assets-src/models/m6/kit/Frond_Fan.fbx` |
| Trunk_Curve | 64 (80) | 2.5 x 12.0 x 5.0 | box centre | `assets-src/models/m6/kit/Trunk_Curve.fbx` |
| Tuft (DS) | 15 (24) | 2.0 x 2.0 x 2.0 | box centre | `assets-src/models/m6/kit/Tuft.fbx` |
| Flower_Heads | 96 (96) | 4.0 x 1.5 x 3.0 | box centre | `assets-src/models/m6/kit/Flower_Heads.fbx` |
| Cactus | 120 (140) | 5.0 x 10.0 x 3.0 | box centre | `assets-src/models/m6/kit/Cactus.fbx` |
| Dead_Tree | 132 (160) | 7.0 x 12.0 x 6.0 | box centre | `assets-src/models/m6/kit/Dead_Tree.fbx` |
| Vine_Hang (DS) | 39 (64) | 4.0 x 12.0 x 1.5 | box centre | `assets-src/models/m6/kit/Vine_Hang.fbx` |
| Rock_A | 38 (48) | 5.0 x 4.0 x 5.0 | box centre | `assets-src/models/m6/kit/Rock_A.fbx` |
| Rock_B | 68 (80) | 8.0 x 5.0 x 6.0 | box centre | `assets-src/models/m6/kit/Rock_B.fbx` |
| Crystal | 45 (60) | 5.0 x 8.0 x 4.0 | box centre | `assets-src/models/m6/kit/Crystal.fbx` |
| Hill_Mound | 108 (120) | 40.0 x 16.0 x 30.0 | box centre | `assets-src/models/m6/kit/Hill_Mound.fbx` |
| Mountain_Flat | 16 (16) | 80.0 x 40.0 x 6.0 | box centre | `assets-src/models/m6/kit/Mountain_Flat.fbx` |
| Arch | 84 (100) | 16.0 x 12.0 x 3.0 | box centre | `assets-src/models/m6/kit/Arch.fbx` |
| Bunting_Run (DS) | 19 (40) | 12.0 x 3.0 x 0.4 | box centre | `assets-src/models/m6/kit/Bunting_Run.fbx` |
| Rope_Swag | 56 (60) | 12.0 x 2.5 x 0.6 | box centre | `assets-src/models/m6/kit/Rope_Swag.fbx` |
| Cloth_Banner (DS) | 16 (32) | 6.0 x 8.0 x 1.0 | box centre | `assets-src/models/m6/kit/Cloth_Banner.fbx` |
| Awning_Round | 96 (96) | 12.0 x 3.0 x 9.0 | box centre | `assets-src/models/m6/kit/Awning_Round.fbx` |
| Tyre | 96 (96) | 3.0 x 1.0 x 3.0 | box centre | `assets-src/models/m6/kit/Tyre.fbx` |
| Boat | 100 (140) | 10.0 x 3.0 x 4.0 | box centre | `assets-src/models/m6/kit/Boat.fbx` |
| Skull_Panel | 136 (300) | 10.0 x 10.0 x 1.0 | box centre | `assets-src/models/m6/kit/Skull_Panel.fbx` |
| Critter_Bird | 60 (60) | 1.2 x 1.0 x 1.6 | box centre | `assets-src/models/m6/kit/Critter_Bird.fbx` |
| Critter_Butterfly (DS) | 6 (8) | 1.2 x 0.2 x 1.0 | box centre | `assets-src/models/m6/kit/Critter_Butterfly.fbx` |
| Critter_Crab | 62 (80) | 1.6 x 0.8 x 1.2 | box centre | `assets-src/models/m6/kit/Critter_Crab.fbx` |
| Critter_Fish | 32 (40) | 1.4 x 0.6 x 0.4 | box centre | `assets-src/models/m6/kit/Critter_Fish.fbx` |

Total for one of each: **1904** triangles (spec 2,500). All 27 under their caps. Checks run on every piece: no duplicate or degenerate faces, no loose vertices, no edge shared by more than two faces. Single-sided DS pieces are not doubled (the 2,828 fallback is not needed unless Studio refuses `DoubleSided`; doubling would still fit every cap except Frond_Fan 224>160, so say so if it comes to that).

Looked at (sheets and per-piece PNGs, backface culling on for non-DS pieces so a flipped face shows). Iterated: Blob_A and Blob_B (steep helmet sides flattened to rounder domes), Mountain_Flat (first version read as a lump from behind: now front and back outlines, 5+5+3 quads = 16), the three voxel critters (over cap, re-cut: bird 80 to 60, crab 106 to 62, fish 50 to 32), Skull_Panel (diagonal pinch edges removed). Still plain: Cloth_Banner is crumpled, Flower_Heads read as small stars on stalks, Awning_Round slats are single-sided thin shells with a pointed front scallop and a small gap between top and underside at the tip. Rope_Swag is a 4-segment polyline. Overlaps: cactus arms, dead-tree branches and shards start inside their parent (hidden stubs, no coplanar faces). Frond_Fan leaves are 8 separate strips meeting near the centre (not welded).

Deviations to know: (1) Awning_Round slats are 1.0 wide with 1.2 gaps (box X must be 12; a second copy shifted 1.1 studs fills the gaps with 0.1 overlap). (2) Mountain_Flat front faces +Z (builder yaws it to face the hub). (3) The task note said pivot at the base for standing pieces; the spec says box centre and F.mesh places by box, so centre it is.

## Ripple tile
`assets-src/models/m6/kit/ripple.png`: 128x128 RGBA, three chevron dashes 6 px thick, white at alpha 140 (55%), hard edged, all inside the tile (margins >= 7 px) so it tiles on both axes. Drawn with plain Python.

## Import list for the main session (OWN-1 route, ServerStorage.KitScratch)
Each FBX holds one mesh named as the piece; the template MeshPart name = the piece name. Texture: none for any mesh (colour from the part). Collision: `Rock_B`, `Boat` CanCollide true with CollisionFidelity Box; all others off. DoubleSided true on the DS pieces (set after import).

| File | Expected mesh name | Texture |
|---|---|---|
| Blob_A.fbx | Blob_A | none |
| Blob_B.fbx | Blob_B | none |
| Cone_Tier.fbx | Cone_Tier | none |
| Frond_Fan.fbx | Frond_Fan | none |
| Trunk_Curve.fbx | Trunk_Curve | none |
| Tuft.fbx | Tuft | none |
| Flower_Heads.fbx | Flower_Heads | none |
| Cactus.fbx | Cactus | none |
| Dead_Tree.fbx | Dead_Tree | none |
| Vine_Hang.fbx | Vine_Hang | none |
| Rock_A.fbx | Rock_A | none |
| Rock_B.fbx | Rock_B | none |
| Crystal.fbx | Crystal | none |
| Hill_Mound.fbx | Hill_Mound | none |
| Mountain_Flat.fbx | Mountain_Flat | none |
| Arch.fbx | Arch | none |
| Bunting_Run.fbx | Bunting_Run | none |
| Rope_Swag.fbx | Rope_Swag | none |
| Cloth_Banner.fbx | Cloth_Banner | none |
| Awning_Round.fbx | Awning_Round | none |
| Tyre.fbx | Tyre | none |
| Boat.fbx | Boat | none |
| Skull_Panel.fbx | Skull_Panel | none |
| Critter_Bird.fbx | Critter_Bird | none |
| Critter_Butterfly.fbx | Critter_Butterfly | none |
| Critter_Crab.fbx | Critter_Crab | none |
| Critter_Fish.fbx | Critter_Fish | none |
| ripple.png | (image asset for the `Flow` Texture) | itself, upload as Decal/Image under the group |

## UNVERIFIED
- Nothing imported: size, pivot, `DoubleSided` acceptance, Box collision and how flat shading and normals look in Studio next to an avatar are untested (no Studio, no uploads).
- DS pieces' lighting from the back side depends on `DoubleSided`.
- On-screen: look at Blob_A, Cone_Tier, Frond_Fan, Vine_Hang, Boat and Awning_Round in Studio at game scale beside the board-3 mockup.
