# M3-39 boss portrait renders (modeler-3d, 2026-11-26)

Headless Blender, no Studio, no Higgsfield, nothing uploaded; no boss model changed.
Script: `tools/blender/render_portraits.py` (reuses `render_six.build`, the M2 data). Sheet: `tools/blender/portrait_sheet.py`.

- Angle az 24, el 10 (the M2 sheet's), orthographic, same sun and world light as the M2 renders (a little brighter), transparent background, no ground, each boss framed to its bounding box with a 10% margin (so a boss fills its well; tier size is not shown).
- Sizes: `assets-src/renders/<id>_portrait.png` 256x256 and `<id>_portrait@2x.png` 512x512, for z1_t1, z2_t2, z3_t3, z4_t4, z5_t5, z6_t6. Square suits all wells (boss panel well is about 3:4 on the kit board, shop and spin wells smaller): set the image to Fit.
- Upload list: `assets-src/renders/UPLOAD_LIST.md`. Keys `portraitZ1T1..Z6T6` (id 0) added to `Skins/brickbrawl/Icons.lua` and `Skins/stub/Icons.lua`.
- Evidence: `team/verification/m3-39-renders/contact_sheet.png` (256 px on top, 96 px below, on a grey well colour). All six read at 96 px: frog, scorpion (pincers and tail), shark, yeti, drake and golem silhouettes are distinct and colours hold. Golem's halo and the drake's wings make those two smaller in the square.
- UNVERIFIED: the sheet was composited on grey, not in a real well; check in M3-37. Skin check (`CheckSkin`) not run (needs Studio): the stub gained the six keys.
- Blocked: Headbutt Ram (z1_t4, no model) and the other 29 with the 30.
