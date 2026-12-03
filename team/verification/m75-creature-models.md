# M75-MOD: Zone 7's ten creatures and Rascal Ringtail as FBX (modeler-3d `modeler-m75`, 2026-12-02)

No Studio, no computer use, no locks taken, no Higgsfield (0 credits), nothing installed, nothing committed. Headless Blender 5.3 only.

## What was built
- Source: the approved concept data `tools/blender/concepts_m7/concept_<id>.json` (M7-Z7-OK, "as drawn"). Copied cube for cube and colour
  for colour into `tools/blender/bosses/<id>.json` by `tools/blender/m75_specs.py`. The only change: the hip pivot numbers of three
  quadrupeds (M75-MOD-2, below). No cube, colour or group name changed.
- Build: `tools/blender/build_m75.py` (build_boss.py as a library, unchanged; atlas route; one mesh per moving group; Neon cubes as
  `<Group>_Neon` in a second FBX, as batch C). Own 512 atlas `assets-src/models/m7/m75-atlas.png` (79 cells used of 256, registry
  `tools/blender/m75_atlas_cells.json`). The giant's `m7-atlas.png` / `m7_atlas_cells.json` were not touched (M75-MOD-1).
- Checks and renders: `tools/blender/verify_m75.py` (re-imports every FBX) -> `assets-src/models/m7/m75_verify.json`,
  `team/verification/m75-creature-models/renders/`. Sheets: `tools/blender/sheet_m75.py` (Pillow).
- Regenerate everything (from the game repo root):
  ```
  python tools/blender/m75_specs.py
  D:/Games/steamapps/common/Blender/blender.exe -b --factory-startup --python "$PWD/tools/blender/build_m75.py"
  D:/Games/steamapps/common/Blender/blender.exe -b --factory-startup --python "$PWD/tools/blender/verify_m75.py"
  python tools/blender/sheet_m75.py
  ```

Budgets: batches A to C's tier table (`m6-creatures-b.md` 0.1-0.7, `build_m6c.py`): Common 5,000 / 6,600, Uncommon 6,500 / 9,600, Rare
8,000 / 11,200, Epic 9,500 / 10,300, Legendary 11,000 / 14,000 (batch C's cap, stricter than A's 18,000), Mythic 13,000 / 14,000; the
panda on the Rare row (it earns like a Rare; cube 0.26 as drawn). Scale 1 Blender unit = 1 stud, cube sizes as drawn (0.20 / 0.22 / 0.26 /
0.30 / 0.40). Pivot rule as every boss: model origin = middle of the feet, front = Blender -y (Roblox -Z), Blender (x,y,z) -> Roblox (-x,z,y).

## Per creature
Checks column, every row: names == groups.json and spec, tris == groups.json and under cap, pivots == spec and inside their group's box
(Body's is the model pivot), lowest vertex z 0.0000 and nothing below, Body centred on x, 0 loose verts / loose edges / duplicate verts /
duplicate faces / zero-area faces, one material per mesh, each main mesh one connected piece, every UV inside 0..1 and every face inside
one 32 px cell of its own palette. **All eleven PASS.** Sheets are in `team/verification/m75-creature-models/`.

| Id | Name | Files (`assets-src/models/m7/`) | Tris (target / cap) | Groups (Neon) | Body type | H (tier) / built height | Touches ground | Sheet | Deviation |
|---|---|---|---|---|---|---|---|---|---|
| z7_t1 | Nip Raptor | `z7_t1_atlas.fbx`, `.groups.json` | 3,648 (5,000 / 6,600) | Body, LegL, LegR, Head, FistL, FistR | 1 biped | 4.0 / 4.20 | LegL, LegR | `sheet_z7_t1.png` | none |
| z7_t1b | Munch Fern | `z7_t1b_atlas.fbx` | 3,256 (5,000 / 6,600) | Body, Head, Sig, FistL, FistR | 2 squat | 4.0 / 4.40 | Body (root ball) | `sheet_z7_t1b.png` | none |
| z7_t2 | Bonk Dome | `z7_t2_atlas.fbx` | 4,876 (6,500 / 9,600) | Body, LegL, LegR, Head, FistL, FistR | 4 charger | 5.3 / 5.94 | LegL, LegR | `sheet_z7_t2.png` | none |
| z7_t2b | Swoop Ptero | `z7_t2b_atlas.fbx` | 4,768 (6,500 / 9,600) | Body, Head, WingL, WingR, FistL, FistR | 6 flyer | 5.3 / 5.28 | Body (feet) | `sheet_z7_t2b.png` | none |
| z7_t3 | Club Tail | `z7_t3_atlas.fbx` | 6,684 (8,000 / 11,200) | Body, Head, FistL, FistR, LegL, LegR, TailA, TailB | 3 tailed striker | 6.8 / 6.76 | FistL, FistR, LegL, LegR | `sheet_z7_t3.png` | none |
| z7_t3b | Sail Back | `z7_t3b_atlas.fbx`, `z7_t3b_neon.fbx` | 4,536 (8,000 / 11,200) | Body, LegL, LegR, Head, Sig, FistL, FistR (Sig_Neon 84) | 1 biped (Sig sail) | 6.8 / 7.54 incl. sail | LegL, LegR | `sheet_z7_t3b.png` | none; glow 1.2% (cap 6%) |
| z7_t4 | Triple Horn | `z7_t4_atlas.fbx` | 9,644 (9,500 / 10,300) | Body, Head, FistL, FistR, LegL, LegR | 4 charger | 8.3 / 8.06 | FistL, FistR, LegL, LegR | `sheet_z7_t4.png` | hip pivots z 12 -> 10 cubes (M75-MOD-2); 144 tris over target, under cap (the frill is the cost) |
| z7_t4b | Spike Stego | `z7_t4b_atlas.fbx`, `z7_t4b_neon.fbx` | 6,780 (9,500 / 10,300) | Body, Head, FistL, FistR, LegL, LegR, TailA, TailB (Body_Neon 192, TailB_Neon 40) | 3 tailed striker | 8.3 / 7.28 | FistL, FistR, LegL, LegR | `sheet_z7_t4b.png` | hip pivots z 10 -> 7 (M75-MOD-2); glow 1.4% |
| z7_t5 | Tower Neck | `z7_t5_atlas.fbx`, `z7_t5_neon.fbx` | 8,808 (11,000 / 14,000) | Body, Upper, Head, FistL, FistR, LegL, LegR (Body_Neon 72, Upper_Neon 4) | 5 rearing swayer | 10.9 / 10.80 | FistL, FistR, LegL, LegR | `sheet_z7_t5.png` | hip pivots z 12 -> 9 (M75-MOD-2); glow 0.5% |
| z7_t6 | Rumble Rex | `z7_t6_atlas.fbx`, `z7_t6_neon.fbx` | 10,380 (13,000 / 14,000) | Body, Head, FistL, FistR, LegL, LegR (Body_Neon 80, Head_Neon 104) | 1 biped | 14.0 / 15.20 (head top 14.4, spike tips 15.2) | LegL, LegR | `sheet_z7_t6.png` | none: spikes +1.2 studs over H = 0.086 H, inside the +0.3 H line; red gloves `#E02A2A` / `#C92424` as drawn; glow 1.1% |
| sp_scrap | Rascal Ringtail | `sp_scrap_atlas.fbx` | 4,448 (8,000 / 11,200) | Body, Head, FistL, FistR, TailA, TailB | 1 biped + TailA/TailB | 6.8 (Rare row) / 5.98 | Body (feet) | `sheet_sp_scrap.png` | none; tail curls to +x (the FistL side) as drawn, so the whole model's box is off-centre while the body is centred |

Every pivot number (cubes, Blender studs, Roblox offset from the model pivot, fraction of H) is in each `<id>.groups.json`; the groups.json
format is batch C's plus `tier`, `body_type`, `body_type_name`, `H`, `height_studs_built`, `atlas`, `palette_cells`.

**Looked at:** each sheet (approved front | built front | approved three-quarter | built three-quarter | built back) and `lineup.png`
(approved lineup above the built one, same camera). Silhouettes, colours, faces, Rex's red gloves, the panda's taped cream mitts and ringed
tail, Sail Back's amber sail, Spike Stego's amber tips, Triple Horn's frill and horns, Club Tail's raised club, Swoop Ptero's crest and
wings, Munch Fern's trap and root ball all match the approved pictures; no mismatch found, nothing changed for looks. The built renders use
the FBX meshes with `m75-atlas.png` (Closest), so they also show the UVs land on the right colours.

## TEAM CALLs (logged in `decisions.md`)
- **M75-MOD-1:** the batch has its own atlas `m75-atlas.png` (512, 32 px cells) and registry `m75_atlas_cells.json`. The m7 atlas is
  256 / 64 cells and already uploaded for the giant (78242115033255); the eleven need 79 colours, and growing that atlas would move the
  giant's UVs. Same as each M6 batch having its own. One extra texture upload.
- **M75-MOD-2:** rear-leg hip pivots of Triple Horn, Spike Stego and Tower Neck moved down to the seam with the body (the concept's rough
  pivots sat 2.6 to 3.2 cubes above the leg's top, so a leg swing would slide the leg along the belly; A to C put hips at the seam or within
  1.5 cubes, e.g. z1_t4, z5_t3). Pivot numbers only, in `m75_specs.py` PATCHES. Every other pivot is the art-director's, checked against
  where its group meets its parent (all within 1.5 cubes).

## Import notes for the main session (M75-IMPORT)
- Files: per id `<id>_atlas.fbx`; plus `<id>_neon.fbx` for **z7_t3b, z7_t4b, z7_t5, z7_t6** only. 15 FBX in all. Texture: ONE image,
  `assets-src/models/m7/m75-atlas.png` (also copied into each `<id>_atlas.fbm/`); upload it once and use that id for every mesh of the eleven
  (the batch C way). Do not use `m7-atlas.png` for these.
- Import preset as batches A to C and the giant: Studio's 3D Importer, default preset, creator = the group (432262304), Blender's FBX
  axes already converted (-Z forward, Y up), 1 unit = 1 stud. Each file imports as a model with one MeshPart per mesh, named as the group.
- After import (SetupBosses' job): MeshPart `Color` white (lesson M1-17, the importer leaves it grey and Color multiplies the texture),
  SmoothPlastic, `TextureID` = the atlas id; Neon pieces: Material Neon. The Neon meshes carry atlas UVs (amber `#F7B548` cells); the giant
  imported its Neon untextured with the colour from Effects; either works, the cells are saturated amber so a textured Neon reads amber.
- Group pivots are numbers in `<id>.groups.json` (not in the FBX): geometry is in model space with every object origin at the model
  origin (middle of the feet). Atlas and Neon imports of one creature share that origin (lesson M6-G1): place Neon parts by their offset
  from their own file's pivot.
- New group names beyond Ids.GROUPS are all already in use by M6 creatures: LegL/LegR, WingL/WingR, TailA/TailB, Upper. No Legs, FistL2 or
  FistR2 in this batch.
- Nothing to import untextured.

## On-screen checks (UNVERIFIED until the main session looks; subagent had no computer use and no Studio)
1. After import, each of the eleven beside an R15 avatar on the zone 7 ground: size matches `lineup.png` (Rex about 2.9 avatars tall,
   Munch Fern and Nip Raptor below the avatar's shoulder, the panda about avatar height).
2. Colours right (not grey-tinted: Color white), atlas cells crisp (no bleeding between colours at a distance; 1 px inset per cell).
3. Feet on the floor: lowest corners 0.000 in SetupBosses for all eleven; no toes in the floor.
4. Neon reads amber, not white, on Sail Back's sail edge, Spike Stego's plate tips, Tower Neck's back spots, Rex's spikes; faces have no glow.
5. Rex's gloves read Huss red; the panda's mitts cream with a dark tape band.
6. Pose sanity once moves exist: a leg swing on Triple Horn, Spike Stego and Tower Neck leaves no gap at the hip (M75-MOD-2).
7. Collision: as the other creatures (SetupBosses sets it); none tested here.
