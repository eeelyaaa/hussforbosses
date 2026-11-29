# M5-B-1 models: Bag Brute (z1_t0) and the voxel guide arrow (modeler-3d, 2026-11-28)

Built headless from the art-director's block-outs, copied unchanged to `tools/blender/bosses/z1_t0.json` and `arrow.json`. Nothing uploaded, imported or committed; no Studio. Boss atlas, pet atlas and their registries untouched. Rebuild: `blender -b --factory-startup --python tools/blender/build_m5.py --` ; renders: `tools/blender/render_m5.py -- all`.

## Measured
| | triangles | cubes | size studs (Roblox X, Y, Z) | budget |
|---|---|---|---|---|
| `z1_t0` | **1,940** (Body 368, Upper 592, Head 560, Sig 52, FistL 184, FistR 184); 1,472 without group seams | 781 | 3.78 x 4.05 x 2.70 (cube 0.27) | 2,000 ok |
| arrow | **856** (one mesh `Body`) | 408 | 4.2 x 5.6 x 1.4 (cube 0.35) | 2,000 ok |
Same counts as the art-director's measure. Forward = Roblox -Z. Largest mesh 592 (limit 20,000).

## Files
- `assets-src/models/z1_t0_atlas.fbx` (+ `z1_t0.groups.json`, ignore `z1_t0_atlas.fbm/`), `studio/data/z1_t0.groups.lua` (same shape as the bosses: guard line, JSON in a long comment).
- `assets-src/models/arrow_voxel.fbx` (+ `arrow.groups.json`, ignore `arrow_voxel.fbm/`).
- NEW atlas `assets-src/models/m5-atlas.png` (256x256, 32 px cells, 16 colours used; registry `tools/blender/m5_atlas_cells.json`). One image asset serves both models.
- Renders in `assets-src/renders/`: `z1_t0.png` (256), `z1_t0@2x.png` (512), `arrow.png`, `arrow@2x.png` (same framing as the boss portraits: ortho, az 24, el 10, bbox + 10%, transparent), contact sheet `m5_models_sheet.png` (top: bag + Chomp Frog front, 3-4; bag side. Bottom: bag + arrow front; arrow 3-4). Looked at: reads as a red punching bag with a face, white cap, blue gloves and a hook; same scale family as the frog. Icon 128 and a 64 px silhouette were not made (not in this task's list; `render_m5.py portrait` can add them).

## Import brief (main session)
- 3D Importer: Scale unit studs, Merge Meshes OFF, Set Pivot to Scene Origin, creator = the group. Do not import the `.fbm` folders.
- Expected mesh names: `z1_t0`: `Body`, `Upper`, `Head`, `Sig`, `FistL`, `FistR` (six, not five: the look sheet's swayer needs `Upper`, the lower bag that rears from the base). `arrow`: `Body`.
- Material: upload `m5-atlas.png` as an Image; set `TextureID` on every MeshPart of both models to it. Set Color white (255,255,255), SmoothPlastic, Reflectance 0 on all (the boss Color fix, `m1-17-chomp-frog-studio.md`). No Neon anywhere. Anchored, CanCollide off for the arrow.
- Pivots (Roblox offset from the model pivot = middle of the feet, from `z1_t0.groups.lua`): Body (0,0,0); Upper (0, 0.54, 0) i.e. z up 0.54 studs; Head (0, 2.16 up, 0.27 back); Sig (0, 3.51 up, 0); FistL (-1.08, 1.35 up, -0.54 front) and FistR (+1.08, ...). Exact values in the sidecar (Roblox X = -Blender x, so FistL "+4" cubes lands at Roblox -1.08; check the sign against `swayer` L/R as with the frog).
- Nesting for `Moves/swayer.lua`: its NEST is `Upper` with children `Head`, `FistL`, `FistR`. The spec needs **`Sig` nested under `Head`** (M5-B-2 adds it for z1_t0; the file does not carry it today). Body is root.
- Arrow: origin = the tip (bottom centre), pointing down (-Y in Roblox); spin about the vertical axis through the origin is a clean spin; bob by moving the model. Whole model is one mesh, one material.

## Not verified
Studio import, textures in play, size next to an avatar (UNVERIFIED until imported). Look review M5-LK-1 is the art-director's.
