# M3-F9-2 pet models (modeler-3d, 2026-11-27)
Built from the art-director's JSON block-outs, unchanged. Nothing uploaded, no Studio, nothing committed. Boss atlas/registry untouched.
Rebuild: `blender -b --factory-startup --python tools/blender/build_pet.py` (all seven; or give ids after `--`). Portraits: `tools/blender/render_pet_portraits.py -- <ABSOLUTE outdir>`.

## Files
- FBX (one per pet, atlas route, Merge Meshes off in the importer): `assets-src/models/pets/<id>.fbx` (+ `.groups.json`; ignore the `.fbm` folders).
- Atlas (import as Image, one asset for all seven): `assets-src/pet-atlas.png` (256 x 256, 32 px cells, nearest).
- Pivots: `studio/data/<id>.groups.lua` (same shape as the boss files: PLACE-GUARD line, then JSON in `--[==[ ]==]`; `groups.<G>.pivot_studs_roblox_offset_from_model_pivot` = offset from the feet).
- Renders: `assets-src/renders/pet_<id>.png` (256) and `pet_<id>@2x.png` (512), transparent, boss framing (az 24, el 10, 10% margin). Contact sheet with the 256 cards and the 96 px size on petCard #D8E9FF: `assets-src/renders/pet_contact_sheet.png`.

## Per pet (Roblox X x Y x Z studs; model origin = middle of feet or base; front = -Z)
| Pet | Tris | Size | Meshes (tris) | Neon |
|---|---|---|---|---|
| pet_power | 1,620 | 4.5 x 3.0 x 2.0 | Body 424, Head 724, FistL 236, FistR 236 | none |
| pet_cash | 1,604 | 4.0 x 3.25 x 3.25 | Body 632, Head 796, WingL 88, WingR 88 | none |
| pet_zoom | 1,628 | 2.5 x 3.5 x 3.25 | Body 668, Head 664, Sig 248 (rocket), SigFlame 48 | SigFlame |
| pet_brawler | 1,488 | 3.0 x 3.25 x 2.5 | Body 480, Head 624, FistL 192, FistR 192 | none |
| pet_guard | 1,736 | 3.0 x 3.25 x 3.75 | Body 1,084, Head 468, Sig 184 (heart) | none |
| pet_focus | 1,676 | 3.5 x 3.25 x 3.0 | Body 668, Head 624, Sig 384 (ring) | Sig |
| pet_vault | 1,548 | 3.0 x 3.25 x 3.0 | Body 776, Head 680, Sig 92 (door) | none |
All under 1,800. Duck is 16 over the look file (1,612) because the flame is now its own mesh (seam faces kept). Sizes match the look file.

## What SetupPets.lua needs (another task writes it)
- Expected mesh names: as the table (importer keeps FBX object names). Floaters (cash, zoom, focus) sit with origin at the base; the follow code raises them 1 stud.
- Textured MeshParts: set Color white, SmoothPlastic, Reflectance 0 (the boss Color fix); TextureID = the pet atlas asset id, same on all pets.
- Neon: set Material Neon and Color on `pet_zoom.SigFlame` (zoomFlame #FF8A1F; the core cubes are #FFD84A in the same mesh, so the atlas texture carries both: keep Color white, Neon only) and `pet_focus.Sig` (focusRing #FFF36B). Faces never Neon.
- Pivots: read `<id>.groups.lua` as the boss setup does; `SigFlame` shares Sig's pivot (0, 4, 6 cubes).
- Importer: Scale unit studs, Set Pivot to Scene Origin; anchored, collision off.
- Hamster door: `Sig` hinge is the pet's right front edge; portrait shows it opened 35 deg (rotated +35 about Z in Blender; check the sign in Studio when writing the idle).

## Off-spec / unverified
- Pig wings in the portrait are at rest, not "top of the flap" (the flap pose is not defined in the look file); duck flame at 1.0 as built.
- Portraits are named `pet_<id>.png`, not `pet_<id>_portrait.png` as the look file section 6 says; rename if the Pets screen task expects the other.
- Checked by look at the contact sheet only (96 px reads: yes for all seven; hedgehog heart and panda ring clear). Not looked at in Studio next to an avatar (no lock taken).
- Stray empty `C:\assets-src\renders` created by a first run with a relative path; delete by hand.
