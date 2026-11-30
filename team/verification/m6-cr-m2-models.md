# M6-CR-M2: batch B models, zones 3 and 4 (modeler-3d, 2026-11-30)

Builder as batch A: headless Blender 5.3 (`D:/Games/steamapps/common/Blender/blender.exe -b`), `build_boss.py` used as a library and not edited.
New files in `tools/blender/`: `m6b_specs.py` (writes the ten `bosses/<id>.json`; imports batch A's `m6a_specs.py` helpers, changes nothing there),
`build_m6b.py` (build, FBX, sidecars, portraits, sheet), `label_sheet_m6b.py` (name labels on the sheet, Pillow), `verify_m6b.py` (re-import check),
`m6b_atlas_cells.json` (append-only registry). Batch A's files and `kit_m6b.py` untouched. No Higgsfield, no Studio, no lock, no commit.
Rebuild: `python tools/blender/m6b_specs.py`, then `blender -b --factory-startup --python tools/blender/build_m6b.py -- [id ...] [--render --sheet]`,
then `python tools/blender/label_sheet_m6b.py`; check: `blender -b --factory-startup --python tools/blender/verify_m6b.py`.

## Models (re-imported from the FBX and measured: `assets-src/models/m6/b/verify.json`)
Height = Roblox Y, width = Roblox X, depth = Roblox Z (feet at 0, front = Roblox -Z). All ten: mesh names exactly the spec's groups, origin
under the feet (z min 0, centre x 0 except the crab -0.1 for its lopsided claws), pivots listed in `<id>.groups.json`.
| Creature | Triangles | Target / hard cap | Groups (one mesh each) | Size studs W x H x D (tier H) | Files in `assets-src/models/m6/b/` |
|---|---|---|---|---|---|
| Pinch Crab `z3_t1` | 4920 | 5000 / 6600: under | Body, Head, Sig, FistL, FistR | 5.4 x 4.0 x 4.2 (4) | `z3_t1_atlas.fbx` |
| Plunder Parrot `z3_t2` | 5548 | 6500 / 9600: under | Body, Head, WingL, WingR, FistL, FistR, Sig | 5.28 x 5.28 x 5.94 (5.3) | `z3_t2_atlas.fbx` |
| Tangle Squid `z3_t4` | 7684 | 9500 / 10300: under | Legs, Body, Head, Sig, FistL, FistR | 7.8 x 8.32 x 5.46 (8.3) | `z3_t4_atlas.fbx` |
| Cannon Turtle `z3_t5` | 10280 (main 10240 + neon 40) | 11000 / 18000: under | Body, Head, Sig, FistL, FistR | 11.4 x 10.8 x 11.4 (10.9) | `z3_t5_atlas.fbx`, `z3_t5_neon.fbx` |
| Tidal Kraken `z3_t6` | 13980 (main 13662 + neon 318) | 13000 / 14000: over target, 20 under cap | Legs, Body, Head, FistL, FistR, FistL2, FistR2 | 16.0 x 15.2 x 11.2 (14; crown +0.09 H) | `z3_t6_atlas.fbx`, `z3_t6_neon.fbx` |
| Waddle Penguin `z4_t1` | 5196 | 5000 / 6600: under cap, 196 over target | Body, Head, Sig, FistL, FistR | 5.2 x 4.0 x 4.0 (4) | `z4_t1_atlas.fbx` |
| Tusk Walrus `z4_t2` | 7192 | 6500 / 9600: under cap, 692 over target | Body, Head, Sig, FistL, FistR | 6.6 x 5.28 x 5.94 (5.3) | `z4_t2_atlas.fbx` |
| Flurry Fox `z4_t3` | 6296 | 8000 / 11200: under | Body, Head, FistL, FistR, TailA, TailB | 6.24 x 6.76 x 8.06 (6.8) | `z4_t3_atlas.fbx` |
| Glacier Mammoth `z4_t5` | 11132 (main 10476 + neon 656) | 11000 / 18000: under cap, 132 over target | Body, LegL, LegR, Head, Sig, FistL, FistR | 10.8 x 10.8 x 8.4 (10.9) | `z4_t5_atlas.fbx`, `z4_t5_neon.fbx` |
| Aurora Owl `z4_t6` | 12436 (main 11492 + neon 944) | 13000 / 14000: under | Body, Head, WingL, WingR, FistL, FistR | 14.4 x 14.0 x 10.4 (14) | `z4_t6_atlas.fbx`, `z4_t6_neon.fbx` |

Notes
- Neon meshes (separate welded parts, Material Neon): turtle `Sig_Neon` (the fuse cube, 0.2% of outside cubes), kraken `Body_Neon` (aqua spots)
  and `FistL_Neon`/`FistR_Neon` (2.5% in all, under the spec's 6 to 8%: the spots are 2 x 2 patches on a sphere that loses cubes to the crown and
  plate; cap 15%), mammoth `Sig_Neon` (the tusks, 4.3%, cap 10%), owl `WingL_Neon1..3` / `WingR_Neon1..3` (11.5%, cap 15%).
- **Owl Neon pieces are untextured** (white material, no UV, no texture) as the spec (s0.11) says, so BossFx can step their `Color`. Band 1 is the
  front third of the wing's bottom edge (green in the portrait), band 2 the middle (pink), band 3 the rear third plus the back edge (violet). The
  portrait colours them; the FBX is white. The tips are the bottom 2 rows and the back 2 columns of each wing.
- Tidal Kraken is 13,980 of 14,000: to get under the cap I cut the ball from r 12 to r 11.6, the face plate to 16 x 13 (spec 18 x 14), the barnacle
  crown to 7 cones with no small barnacles between (spec: with), and the tentacle's middle step (spec: curl in a spiral; each is now root, floor
  piece, curl). Reversible if the budget grows (PERF-F measures). The kraken is over its 13,000 target.
- Tangle Squid: fins are 2 deep (spec 1) and the mantle tapers 4, 3, 2, 1 half-widths (the tip is 2 x 2 for 1 row, z 31..32): a 1-deep fin cannot be
  seen from the front three-quarter view. The head is z 16..24 (spec 16..26) so the mantle has 8 rows to point; the pivots are the spec's.
  `Legs` is 3 connected pieces (side tentacles + the knot); that is by design.
- Penguin: the face is a flat white plate on the egg (a stepped sphere cannot take a flat 3 x 3 eye), 3 proud at the top.
- The crab's two claws are 7 and 6 cubes (spec); the big one is `FistR` (-x), the small one `FistL`, so `FistR` is the one to lead with.
- Loose pieces: one connected piece per mesh except by design: crab `Sig` (two stalks), mammoth `Sig` (two tusks), squid `Legs` (3).
- Heights are the tier heights; Kraken 15.2 includes the middle barnacle (spec: +0.09 H).
- Knuckle grids (every third row and column one shade darker) are on every fist's front face, with Frost Byte's `#4FA8E8` knuckle row on the zone 4
  fists, as spec s0.8. The shark's gum row `#C92424` sits above the teeth on the squid, turtle, kraken, not on the crab or the beaked parrot.

## Atlas
One shared `assets-src/models/m6/b/m6b-atlas.png` (512 x 512, 32 px cells), registry `tools/blender/m6b_atlas_cells.json` (append-only). The owl's
Neon band colours are not in it (untextured). TEAM CALL M6-CR-M2-1 (as M6-CA2-2): batch B has its own atlas.

## Renders (looked at, 3 rounds)
`assets-src/renders/m6/b/`: **`m6b_render_sheet.png`** (all ten, 3/4 front az 24 el 10, name under each, 64 px black silhouette at the left under
each), `<id>@2x.png` (512 close render, transparent, as batch A's: view on a coloured background) and `<id>_icon.png` (128).
Face share (Head group projected width / frame): crab 35%, parrot 57%, squid 48%, turtle 33%, kraken 35%, penguin 66%, walrus 52%, fox 55%, mammoth
58%, owl 61%: all over the 18% line.
Changed after looking: squid (first pass read as a purple ogre with a hat: mantle now a taper with large fins), walrus (the bristle dots over the whole
moustache read as a waffle: now one fringe row), fox (the tail neck was thin and the ice covered half the brush: thicker root, ice only on the
top front end, wider ears), kraken (over cap, see above).
What reads at a glance: crab (lopsided claws, eyes on stalks, sideways pose), parrot (red head, square yellow beak, crest, squint), penguin (egg, orange
beak, cowlick, blush), mammoth (fringe, trunk, glowing U tusks), owl (disc, yellow eyes, V brow, chevrons, tip colours at the wing edges), walrus
(handlebar moustache, two white tusks), turtle (deck dome, cannon and fuse, grumpy face), kraken (barnacle crown, four boxing arms, shark grin).
Weaker: **Flurry Fox** (white on a pale ground and its brush is a ball over a thin neck at the stand-in size; face and ears read, the body is a low
blob; at 64 px it is the scorpion's shape with a ball), **Tangle Squid** (reads as a creature with a pointed hat; the knot in the front tentacles is
small at this size), **Cannon Turtle** (a brown deck mound: the green is only the head and flippers, as spec), and the walrus's tusks are inside
its black silhouette at 64 px (spec predicted it; widening to 3 x 2 would not change that, so not done).

## Import list for the main session (all in `assets-src/models/m6/b/`)
| File | Expected mesh names | Texture |
|---|---|---|
| `z3_t1_atlas.fbx` | Body, Head, Sig, FistL, FistR | m6b-atlas |
| `z3_t2_atlas.fbx` | Body, Head, WingL, WingR, FistL, FistR, Sig | m6b-atlas |
| `z3_t4_atlas.fbx` | Legs, Body, Head, Sig, FistL, FistR | m6b-atlas |
| `z3_t5_atlas.fbx` | Body, Head, Sig, FistL, FistR | m6b-atlas |
| `z3_t5_neon.fbx` | Sig_Neon (weld to Sig; Material Neon) | m6b-atlas |
| `z3_t6_atlas.fbx` | Legs, Body, Head, FistL, FistR, FistL2, FistR2 | m6b-atlas |
| `z3_t6_neon.fbx` | Body_Neon, FistL_Neon, FistR_Neon (weld to the group of the same name; Material Neon) | m6b-atlas |
| `z4_t1_atlas.fbx` | Body, Head, Sig, FistL, FistR | m6b-atlas |
| `z4_t2_atlas.fbx` | Body, Head, Sig, FistL, FistR | m6b-atlas |
| `z4_t3_atlas.fbx` | Body, Head, FistL, FistR, TailA, TailB | m6b-atlas |
| `z4_t5_atlas.fbx` | Body, LegL, LegR, Head, Sig, FistL, FistR | m6b-atlas |
| `z4_t5_neon.fbx` | Sig_Neon (weld to Sig; Material Neon) | m6b-atlas |
| `z4_t6_atlas.fbx` | Body, Head, WingL, WingR, FistL, FistR | m6b-atlas |
| `z4_t6_neon.fbx` | WingL_Neon1, WingL_Neon2, WingL_Neon3, WingR_Neon1, WingR_Neon2, WingR_Neon3 (weld to WingL / WingR; NO texture, white, Color stepped by BossFx) | none |
Texture: upload `m6b-atlas.png` once, TextureID on every atlas-route MeshPart (not the owl's `z4_t6_neon.fbx`). FBX settings as batch A's (1 unit = 1 stud,
-Z forward, Y up). The `.fbm` folders beside the FBX are Blender's embedded copies; do not import them. Group pivots are numbers in `<id>.groups.json`
(cube units, Blender studs, Roblox offset from the model pivot, fraction of tier height in Roblox axes for `_geo.lua`); Body's pivot is the floor
origin, so it lies outside the Body mesh on the floaters and legged creatures, as spec.

## TEAM CALLs made here
- M6-CR-M2-1 own atlas `m6b-atlas.png` 512 x 512. M6-CR-M2-2 owl tip bands are role-named `aur1..3` and exported as `<Wing>_Neon1..3`, untextured.
- M6-CR-M2-3 Kraken is cut to 13,980 (see notes) rather than left over cap. M6-CR-M2-4 Squid fins 2 deep and a lower head so the mantle can point.

## UNVERIFIED
- Nothing imported or seen in Studio: scale beside a character, MeshPart count, collision, Neon welds, the owl's untextured pieces, pivots in the MeshPart frame.
- Rest pose only; no motion check. The fox's pivots are the spec's (scorpion x 26/28); not re-measured against `z2_t2`'s Geo row.
- The aura cubes (Legendary, Mythic) are not in the meshes (BossFx).
