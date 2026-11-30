# M6-KIT-1c: Flower_Heads, Blob_A, Blob_B re-exported lighter (modeler-3d, 2026-11-30)

Script: `tools/blender/kit_m6b.py`, new variant `-- kit=c` (headless Blender, `-b --factory-startup`; no Higgsfield, Studio or lock). The default run (all 27 kit_b pieces) is unchanged: `LIGHT` is False unless `kit=c`. Re-run:
`D:/Games/steamapps/common/Blender/blender.exe -b --factory-startup --python tools/blender/kit_m6b.py -- kit=c` (builds the kit_b meshes in memory for the comparison, exports only the three kit_c FBX). Not imported, not committed.

## Numbers (kit_b rebuilt by the script matches `kit_b/kit_report.json`; FBX re-imported in Blender to confirm; Roblox axes)
| Piece | kit_b tris | kit_c tris | Target | Size (studs) b = c | Centre / pivot b = c | Smooth | Closed / loose |
|---|---|---|---|---|---|---|---|
| Flower_Heads | 680 | **290** (third build, hand-built) | <= 300, under 260 if it reads | 4 x 1.5 x 3 | 0, 0, 0 (box centre) | petals and dome yes; rim, dome base and stem edges hard | 5 closed heads + 5 open stems (40 stem edges); 0 loose |
| Blob_A | 678 | **294** | <= 300 | 8 x 6 x 8 | 0, 0, 0 | yes | 1 closed, 0 open edges |
| Blob_B | 698 | **294** | <= 300 | 10 x 6 x 8 | 0, 0, 0 | yes | 1 closed, 0 open edges |

Same box (fitted by the same `fit()`), same box-centre pivot, same R2B orientation, same FBX settings, same seeds, one white `Kit_White` material, no UVs, no vertex colour, no texture. 0 non-manifold edges, 0 degenerate, 0 duplicate, 0 inconsistent winding in all three (`kit_c_report.json` has the full check).

## What changed
- Blob_A / Blob_B: metaball surface built at a coarser grid (0.2 / 0.22 instead of 0.1 / 0.11), same ball layout, decimated to 296, cut and closed underneath as before; normals smooth everywhere (hard edge only above 160 degrees, so effectively none) so the lumps read as rounded cloud, not faceted. Silhouette is a touch more polygonal than kit_b at 8 to 12 studs; the lump layout is the same.
- Flower_Heads (second redo, 240 tris, REJECTED: petals pinched into tents; superseded by the third build below): each head is a flat notched 5-petal disc (15 rim verts: notch at 0.58 radius, two shoulders at 0.82) around a low 5-sided dome centre, closed underneath (40 tris), on a 4-sided single-segment stem (8 tris): 48 a head, 240 for five. Normals smooth (hard edges only above 62 degrees: the rim). The dome is a soft pentagonal nub, not the round bulb of kit_b, and the notches pinch a little more than kit_b's rounded petals.

- Flower_Heads third build (2026-11-30, modeler-3d, `kit=c only=Flower_Heads`): hand-built, not decimated. Per head: a 20-vertex rosette rim (each petal = notch, shoulder 30 deg off the tip at r 0.63, tip at kit_b's lobe radius 0.7 and cup height 0.24) with the petals cut to the centre, so the 5 notch vertices are the dome's base ring (15 top tris); dome = that ring + one ring of 5 rotated 36 deg + apex (15); a thin closed underside fanned to one point (20); a 4-sided stem, one segment (8). 58 a head, 290 for the five. Same head positions, tilts, rotation seeds and lobe radius as kit_b (kit_b has FIVE heads, not three; all five kept).
  - Deviation from the brief, said plainly: the dome has 5 segments, not 6, so its rings line up with the 5 petals (6 against 5 lobes gives uneven stitching, which is what pinched the second build). 260 was not reached: 2-ring dome + full stem cost 290; a cone stem and a capped dome would reach 260 at the cost of the round dome.
  - Re-imported FBX (Blender, Roblox axes): 290 tris, one object `Flower_Heads`, size 4 x 1.5 x 3, bbox centre 0,0,0, origin 0,0,0, rotation 0, scale 1, one material `Kit_White`, 0 UV layers, 0 colour attributes. kit_b re-imported the same way: identical box, centre, origin, rotation. Head centroids within 0.012 studs of kit_b's in X and Z (heights differ by up to 0.03, from the different vertex spread, not a move). Every head is closed with positive signed volume (normals outward); 0 inconsistent winding, 0 non-manifold, 0 degenerate; split normals never more than 43 deg from their face normal (no dark corners).
  - Seen in `flower_compare.png` (EEVEE, sun from above, pink #FF7EB6 on green, 70 deg FOV camera 30 deg down): close (7 studs) kit_c reads as five-petal flowers with round domes, petal outlines slightly pentagonal and flatter than kit_b's cupped round petals; no pinches, tents, dark creases or flipped faces. At 20 studs both read as a clump of pink flowers with light centres; kit_c shows the petal gaps a little more. `flower_bed_row*.png` (Workbench) re-rendered with the new mesh in the front row.

## Renders (`assets-src/renders/m6/kit_c/`)
- `sheet_compare.png` still shows the rejected 240-tri flower (made by an earlier run; not re-rendered). The `tile_Flower_Heads_*` and `flower_bed_row*` images show the 290 build.
- `flower_compare.png`: kit_b LEFT, kit_c RIGHT (labelled in the image), same camera; top panel 7 studs, bottom panel 20 studs.
- `sheet_compare.png`: each piece, kit_b on the LEFT and kit_c on the RIGHT, same camera; left column close (flowers 6.4 studs, Blob_A 12.8, Blob_B 16), right column 20 studs. Tiles alone: `tile_<Piece>_close.png`, `tile_<Piece>_20.png`; `tile_Flower_Heads_high.png` (50 degrees from above).
- `flower_bed_row.png` and `flower_bed_row_20.png`: a row of seven beds, kit_c in front, kit_b behind, same colours and yaws, a wall stand-in and a 5-stud avatar. Workbench lighting, not Roblox's.

## Known, said plainly
- Flower_Heads kit_c: notched petals and a raised centre are kept, but the dome is a low soft nub and petal outlines are slightly pointier than kit_b (240 tris vs 680). Heads tilted away from the light go dark in both versions.
- Blobs lose some fine surface detail; the silhouette is slightly more angular at close range.
- Not seen in Studio: colour, lighting and the real hub view are unjudged (Workbench renders only).

## For the import (main session)
`assets-src/models/m6/kit_c/{Flower_Heads,Blob_A,Blob_B}.fbx`, same import settings as kit_b (Merge Meshes off, studs, Set Pivot to Scene Origin on); mesh ids change in `Dressing.kit`. Expected triangle saving at the hub: 52 flower beds x 390 (680 to 290) = about 20.3k, plus Blob_A/B about 385 each per placement.
