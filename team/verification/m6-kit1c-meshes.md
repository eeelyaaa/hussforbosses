# M6-KIT-1c: Flower_Heads, Blob_A, Blob_B re-exported lighter (modeler-3d, 2026-11-30)

Script: `tools/blender/kit_m6b.py`, new variant `-- kit=c` (headless Blender, `-b --factory-startup`; no Higgsfield, Studio or lock). The default run (all 27 kit_b pieces) is unchanged: `LIGHT` is False unless `kit=c`. Re-run:
`D:/Games/steamapps/common/Blender/blender.exe -b --factory-startup --python tools/blender/kit_m6b.py -- kit=c` (builds the kit_b meshes in memory for the comparison, exports only the three kit_c FBX). Not imported, not committed.

## Numbers (kit_b rebuilt by the script matches `kit_b/kit_report.json`; FBX re-imported in Blender to confirm; Roblox axes)
| Piece | kit_b tris | kit_c tris | Target | Size (studs) b = c | Centre / pivot b = c | Smooth | Closed / loose |
|---|---|---|---|---|---|---|---|
| Flower_Heads | 680 | **190** | <= 200 | 4 x 1.5 x 3 | 0, 0, 0 (box centre) | yes | 5 closed heads + 5 open stems (30 stem edges); 0 loose |
| Blob_A | 678 | **294** | <= 300 | 8 x 6 x 8 | 0, 0, 0 | yes | 1 closed, 0 open edges |
| Blob_B | 698 | **294** | <= 300 | 10 x 6 x 8 | 0, 0, 0 | yes | 1 closed, 0 open edges |

Same box (fitted by the same `fit()`), same box-centre pivot, same R2B orientation, same FBX settings, same seeds, one white `Kit_White` material, no UVs, no vertex colour, no texture. 0 non-manifold edges, 0 degenerate, 0 duplicate, 0 inconsistent winding in all three (`kit_c_report.json` has the full check).

## What changed
- Blob_A / Blob_B: metaball surface built at a coarser grid (0.2 / 0.22 instead of 0.1 / 0.11), same ball layout, decimated to 296, cut and closed underneath as before; normals smooth everywhere (hard edge only above 160 degrees, so effectively none) so the lumps read as rounded cloud, not faceted. Silhouette is a touch more polygonal than kit_b at 8 to 12 studs; the lump layout is the same.
- Flower_Heads: each head is a domed centre (6 verts and apex) stitched to a 10-vertex cupped rim (5 petals, near-round), closed underneath; stem is a 3-sided single segment (kit_b: 20-gon rim with dome ring, 4-sided two-segment stem). 38 tris a head. Reads as a round pad with a small nub rather than the lobed blossom of kit_b; the nub is subtle and the dome is smaller. At 20 studs both read as a coloured dot.

## Renders (`assets-src/renders/m6/kit_c/`)
- `sheet_compare.png`: each piece, kit_b on the LEFT and kit_c on the RIGHT, same camera; left column close (flowers 6.4 studs, Blob_A 12.8, Blob_B 16), right column 20 studs. Tiles alone: `tile_<Piece>_close.png`, `tile_<Piece>_20.png`; `tile_Flower_Heads_high.png` (50 degrees from above).
- `flower_bed_row.png` and `flower_bed_row_20.png`: a row of seven beds, kit_c in front, kit_b behind, same colours and yaws, a wall stand-in and a 5-stud avatar. Workbench lighting, not Roblox's.

## Known, said plainly
- Flower_Heads kit_c has a less defined blossom than kit_b (no notched petals, small dome); it was kept inside 200 triangles as asked. Heads tilted away from the light go dark in both versions.
- Blobs lose some fine surface detail; the silhouette is slightly more angular at close range.
- Not seen in Studio: colour, lighting and the real hub view are unjudged (Workbench renders only).

## For the import (main session)
`assets-src/models/m6/kit_c/{Flower_Heads,Blob_A,Blob_B}.fbx`, same import settings as kit_b (Merge Meshes off, studs, Set Pivot to Scene Origin on); mesh ids change in `Dressing.kit`. Expected triangle saving at the hub: 52 flower beds x 490 = about 25.5k, plus Blob_A/B about 385 each per placement.
