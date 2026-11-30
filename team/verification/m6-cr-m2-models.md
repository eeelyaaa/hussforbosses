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
| Tangle Squid `z3_t4` (CR-M2b redo) | 7376 | 9500 / 10300: under | Legs, Body, Head, Sig, FistL, FistR | 7.8 x 8.32 x 5.2 (8.3) | `z3_t4_atlas.fbx` |
| Cannon Turtle `z3_t5` | 10280 (main 10240 + neon 40) | 11000 / 18000: under | Body, Head, Sig, FistL, FistR | 11.4 x 10.8 x 11.4 (10.9) | `z3_t5_atlas.fbx`, `z3_t5_neon.fbx` |
| Tidal Kraken `z3_t6` (CR-M2b redo) | 13968 (main 13644 + neon 324) | 13000 / 14000: over target, 32 under cap | Legs, Body, Head, FistL, FistR, FistL2, FistR2 | 18.4 x 15.2 x 12.0 (14; crown +0.09 H) | `z3_t6_atlas.fbx`, `z3_t6_neon.fbx` |
| Waddle Penguin `z4_t1` | 5196 | 5000 / 6600: under cap, 196 over target | Body, Head, Sig, FistL, FistR | 5.2 x 4.0 x 4.0 (4) | `z4_t1_atlas.fbx` |
| Tusk Walrus `z4_t2` | 7192 | 6500 / 9600: under cap, 692 over target | Body, Head, Sig, FistL, FistR | 6.6 x 5.28 x 5.94 (5.3) | `z4_t2_atlas.fbx` |
| Flurry Fox `z4_t3` (CR-M2b redo) | 6668 | 8000 / 11200: under | Body, Head, FistL, FistR, TailA, TailB | 6.24 x 6.76 x 9.1 (6.8) | `z4_t3_atlas.fbx` |
| Glacier Mammoth `z4_t5` | 11132 (main 10476 + neon 656) | 11000 / 18000: under cap, 132 over target | Body, LegL, LegR, Head, Sig, FistL, FistR | 10.8 x 10.8 x 8.4 (10.9) | `z4_t5_atlas.fbx`, `z4_t5_neon.fbx` |
| Aurora Owl `z4_t6` | 12436 (main 11492 + neon 944) | 13000 / 14000: under | Body, Head, WingL, WingR, FistL, FistR | 14.4 x 14.0 x 10.4 (14) | `z4_t6_atlas.fbx`, `z4_t6_neon.fbx` |

Notes
- Neon meshes (separate welded parts, Material Neon): turtle `Sig_Neon` (the fuse cube, 0.2% of outside cubes), kraken `Body_Neon` (aqua spots)
  and `FistL_Neon`/`FistR_Neon` (2.5% in all, under the spec's 6 to 8%: the spots are 2 x 2 patches on a sphere that loses cubes to the crown and
  plate; cap 15%), mammoth `Sig_Neon` (the tusks, 4.3%, cap 10%), owl `WingL_Neon1..3` / `WingR_Neon1..3` (11.5%, cap 15%).
- **Owl Neon pieces are untextured** (white material, no UV, no texture) as the spec (s0.11) says, so BossFx can step their `Color`. Band 1 is the
  front third of the wing's bottom edge (green in the portrait), band 2 the middle (pink), band 3 the rear third plus the back edge (violet). The
  portrait colours them; the FBX is white. The tips are the bottom 2 rows and the back 2 columns of each wing.
- (First pass, superseded by CR-M2b) Tidal Kraken was 13,980 of 14,000: to get under the cap I cut the ball from r 12 to r 11.6, the face plate to 16 x 13 (spec 18 x 14), the barnacle
  crown to 7 cones with no small barnacles between (spec: with), and the tentacle's middle step (spec: curl in a spiral; each is now root, floor
  piece, curl). Reversible if the budget grows (PERF-F measures). The kraken is over its 13,000 target.
- (First pass, superseded by CR-M2b) Tangle Squid: fins are 2 deep (spec 1) and the mantle tapers 4, 3, 2, 1 half-widths (the tip is 2 x 2 for 1 row, z 31..32): a 1-deep fin cannot be
  seen from the front three-quarter view. The head is z 16..24 (spec 16..26) so the mantle has 8 rows to point; the pivots are the spec's.
  `Legs` is 3 connected pieces (side tentacles + the knot); that is by design.
- Penguin: the face is a flat white plate on the egg (a stepped sphere cannot take a flat 3 x 3 eye), 3 proud at the top.
- The crab's two claws are 7 and 6 cubes (spec); the big one is `FistR` (-x), the small one `FistL`, so `FistR` is the one to lead with.
- Loose pieces: one connected piece per mesh except by design: crab `Sig` (two stalks), mammoth `Sig` (two tusks), squid `Legs` (5), kraken `Legs` (8, one per tentacle).
- Heights are the tier heights; Kraken 15.2 includes the middle barnacle (spec: +0.09 H).
- Knuckle grids (every third row and column one shade darker) are on every fist's front face, with Frost Byte's `#4FA8E8` knuckle row on the zone 4
  fists, as spec s0.8. The shark's gum row `#C92424` sits above the teeth on the squid, turtle, kraken, not on the crab or the beaked parrot.

## CR-M2b: the three rejected creatures rebuilt (modeler-3d, step-up, 2026-11-30)
The orchestrator accepted seven and rejected three (squid "purple biped with a mushroom hat", kraken "teal blob on feet", fox "white lump with a
ball on its back"). Only `tangle_squid`, `tidal_kraken` and `flurry_fox` in `m6b_specs.py` changed; groups, pivots, cube sizes, heights and the
seven other creatures' files are untouched (their FBX, renders and atlas cells are byte-identical). The atlas gained no cells: every colour used
is already registered (the fox's `sh` #C9D1DE and `sock` #8090B2 are the owl's and mammoth's hexes).
- **Tangle Squid:** no feet. `Legs` is a skirt of eight hanging strands from the ring under the torso to the floor (3 x 3, then 2 x 2 below z 5,
  a wave at z 3..4, dark tips flicking outward, beach sucker dots down the fronts); the two front inner strands drift across each other in an X
  (the knot). The mantle is a bullet (half-widths 6, 5, 4 on `Head`, then 3, 2, 1 on `Sig`) with the big 4 x 4 eyes low on it, and the fins are a
  diamond each side (out to x +-10 at z 24..25, stopping at z 29) so the point stands clear above them. The grin moved to the torso front, under
  the mantle's lip, so the eyes sit low on the mantle. `Legs` is 5 pieces by design (the knot pair is one).
- **Tidal Kraken:** no feet. Eight tentacles, each a curl in an x-z plane at its own depth (front, side, back-side, rear pairs): out along the floor,
  up and back in on itself, 4 thick at the side roots, 3 mid, 2 at the deep-water tips, beach suckers on the front faces. The side pair reaches
  x +-23, past the lower fists, so the curls show in the silhouette (width 18.4 studs, was 16). The dome is a stepped ball r 11.3 at (0, 2, 21)
  with a flat underside at z 10 (taller than before); crown, face plate, four fists and Neon spots as before. Cap held by: ball r 11.3 (spec 12),
  3-thick roots on the front and back-side pairs, a short rear pair (hidden behind the dome).
- **Flurry Fox:** a wedge head (wide cheeks to a pointed 6-wide muzzle with a 4-wide tip and a 2 x 2 ink nose; spec said "no nose", the
  orchestrator asked for a dark one), tall 7-row ears with pink inner ears and blue-grey tips, blue-grey bridge and crown, blue-grey lower third
  and back, dark socks on the hind paws and paw-fists (knuckle grid in `#BDB8DE`, frost-blue pads kept). The brush is a tapered plume
  (`TailB`, a path of shrinking capsules) that rises from the rump and sweeps up and out to -x, behind its right shoulder, ending in an
  ice-blue point (TEAM CALL M6-CR-M2b-1: spec extent x -5..5 -> -13..1 so the tail shows beside the head in the portrait and silhouette; the
  pivots are the spec's, TailB's is within 3 cubes of its mesh).
- Looked at: each close render and the 64 px silhouette, three rounds for the squid (fins first made a flat cap, then a flat top), two for the
  kraken (over cap; then side curls hidden behind the lower fists), two for the fox. At 64 px: squid = pointed finned top over dangling strands
  and two fists; kraken = crowned dome, four fists, hooked curls at the base; fox = two ears, a big plume with a point, paws out.

## Atlas
One shared `assets-src/models/m6/b/m6b-atlas.png` (512 x 512, 32 px cells), registry `tools/blender/m6b_atlas_cells.json` (append-only). The owl's
Neon band colours are not in it (untextured). TEAM CALL M6-CR-M2-1 (as M6-CA2-2): batch B has its own atlas.

## Renders (looked at, 3 rounds)
`assets-src/renders/m6/b/`: **`m6b_render_sheet.png`** (all ten, 3/4 front az 24 el 10, name under each, 64 px black silhouette at the left under
each), `<id>@2x.png` (512 close render, transparent, as batch A's: view on a coloured background) and `<id>_icon.png` (128).
Face share (Head group projected width / frame): crab 35%, parrot 57%, squid 44% (CR-M2b), turtle 33%, kraken 29% (CR-M2b; spec about 40%: the curls widen the frame), penguin 66%, walrus 52%, fox 51% (CR-M2b), mammoth
58%, owl 61%: all over the 18% line.
Changed after looking: squid (first pass read as a purple ogre with a hat: mantle now a taper with large fins), walrus (the bristle dots over the whole
moustache read as a waffle: now one fringe row), fox (the tail neck was thin and the ice covered half the brush: thicker root, ice only on the
top front end, wider ears), kraken (over cap, see above).
What reads at a glance: crab (lopsided claws, eyes on stalks, sideways pose), parrot (red head, square yellow beak, crest, squint), penguin (egg, orange
beak, cowlick, blush), mammoth (fringe, trunk, glowing U tusks), owl (disc, yellow eyes, V brow, chevrons, tip colours at the wing edges), walrus
(handlebar moustache, two white tusks), turtle (deck dome, cannon and fuse, grumpy face), kraken (barnacle crown, four boxing arms, shark grin).
Weaker (first pass; the squid, kraken and fox were rebuilt in CR-M2b above): **Flurry Fox** (white on a pale ground and its brush is a ball over a thin neck at the stand-in size; face and ears read, the body is a low
blob; at 64 px it is the scorpion's shape with a ball), **Tangle Squid** (reads as a creature with a pointed hat; the knot in the front tentacles is
small at this size), **Cannon Turtle** (a brown deck mound: the green is only the head and flippers, as spec), and the walrus's tusks are inside
its black silhouette at 64 px (spec predicted it; widening to 3 x 2 would not change that, so not done).

## Import list for the main session (all in `assets-src/models/m6/b/`; current after CR-M2b: `z3_t4`, `z3_t6`, `z4_t3` re-exported 2026-11-30, names unchanged)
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
- M6-CR-M2b-1 the fox's brush sweeps out to -x (x -13..1, spec -5..5). M6-CR-M2b-2 squid grin on the torso front, eyes low on the mantle. M6-CR-M2b-3 kraken ball r 11.3, roots 3 thick on two pairs, side curls to x +-23 (spec footprint 40 w).
- M6-CR-M2-3 Kraken is cut to 13,980 (see notes) rather than left over cap. M6-CR-M2-4 Squid fins 2 deep and a lower head so the mantle can point.

## UNVERIFIED
- Nothing imported or seen in Studio: scale beside a character, MeshPart count, collision, Neon welds, the owl's untextured pieces, pivots in the MeshPart frame.
- Rest pose only; no motion check. The fox's pivots are the spec's (scorpion x 26/28); not re-measured against `z2_t2`'s Geo row.
- The aura cubes (Legendary, Mythic) are not in the meshes (BossFx).
