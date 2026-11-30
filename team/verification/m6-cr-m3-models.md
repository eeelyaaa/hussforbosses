# M6-CR-M3: batch C models, zones 5 and 6 (modeler-3d, 2026-11-30)

Builder as batches A and B: headless Blender 5.3 (`D:/Games/steamapps/common/Blender/blender.exe -b`), `build_boss.py` used as a
library and not edited. New files in `tools/blender/`: `m6c_specs.py` (writes the ten `bosses/<id>.json`; imports batch A's and
B's helpers, changes nothing there; adds an occupancy mirror of the fills so paint can be projected onto curved surfaces),
`build_m6c.py` (build, FBX, sidecars, portraits, floor renders, look pictures, sheet), `label_sheet_m6c.py` (labels, Pillow),
`verify_m6c.py` (re-import check), `m6c_atlas_cells.json` (append-only registry, 91 cells). Batch A and B files untouched.
No Higgsfield, no Studio, no lock, no commit.
Rebuild: `python tools/blender/m6c_specs.py`, then `blender -b --factory-startup --python tools/blender/build_m6c.py -- [id ...]`
(export), the same with `--render --sheet`, then `python tools/blender/label_sheet_m6c.py`; check:
`blender -b --factory-startup --python tools/blender/verify_m6c.py`.

## Models (re-imported from the FBX and measured: `assets-src/models/m6/c/verify.json`)
Height = Roblox Y, width = Roblox X, depth = Roblox Z (feet at 0, front = Roblox -Z). All ten: mesh names exactly the spec's
groups (`names_ok`, `neon_ok` true), origin under the feet (z min 0, centre x 0 except the hound 0.13 for its lopsided ears and
leaning tail), every pivot within 3 cubes of its mesh except `Body`'s floor-origin pivot on the boar, jelly and mantis, whose
Body sits off the floor (by design, as batch B). Pivots in `<id>.groups.json` are the spec's numbers, unchanged.

| Creature | Triangles (main + neon) | Target / hard cap | Groups (one mesh each) | W x H x D studs (tier H) | Neon share / cap |
|---|---|---|---|---|---|
| Cinder Newt `z5_t1` | 4480 (4418 + 62) | 5000 / 6600: under | Body, Head, FistL, FistR, TailA, TailB | 4.4 x 4.0 x 6.6 (4) | 1.7% / 3% |
| Ash Bat `z5_t2` | 6748 (6720 + 28) | 6500 / 9600: under cap, 248 over target | Body, Head, Sig, WingL, WingR, FistL, FistR | 9.24 x 5.28 x 3.96 (5.3) | 0.4% / 3% |
| Coal Boar `z5_t3` | 8372 (8180 + 192) | 8000 / 11200: under cap, 372 over target | Body, Sig, Head, FistL, FistR, LegL, LegR | 4.16 x 6.76 x 9.62 (6.8) | 2.4% / 6% |
| Molten Gorilla `z5_t4` | 9756 (9566 + 190) | 9500 / 10300: under cap, 256 over target | Body, Head, FistL, FistR | 10.92 x 8.32 x 4.68 (8.3) | 1.6% / 6% |
| Magma Hydra `z5_t6` | 10632 (10156 + 476) | 13000 / 14000: under | Body, Upper, Head, FistL, FistR | 15.2 x 14.0 x 12.8 (14) | 5.0% / 15% |
| Moon Mite `z6_t1` | 4564 (4444 + 120) | 5000 / 6600: under | Body, Head, Sig, FistL, FistR | 5.6 x 4.0 x 3.4 (4) | 2.3% / 3% |
| Orbit Jelly `z6_t2` | 8516 (8504 + 12) | 6500 / 9600: under cap, **2016 over target** | Legs, Body, Head, Sig, FistL, FistR | 6.6 x 5.28 x 6.16 (5.3) | 0.3% / 3% |
| Comet Hound `z6_t3` | 6840 (6796 + 44) | 8000 / 11200: under | Body, Head, FistL, FistR, TailA, TailB | 7.02 x 6.76 x 10.66 (6.8) | 0.4% / 6% |
| Nebula Ray `z6_t4` | 6088 (6064 + 24) | 9500 / 10300: under | Body, Upper, Head, FistL, FistR | 10.92 x 8.32 x 5.2 (8.3) | 0.6% / 6% |
| Void Mantis `z6_t5` | 8452 (8226 + 226) | 11000 / 14000: under | Body, LegL, LegR, Head, Sig, FistL, FistR | 9.0 x 12.0 x 9.6 (10.9; antennae to 40 cubes = +0.11 H, spec) | 2.1% / 10% |

Notes
- Neon shares are surface Neon cubes / surface cubes; all under the tier caps. The gorilla (1.6%, spec "about 5.5%"), boar
  (2.4%, about 4%), hound, ray and jelly sit under the spec's estimates: cracks and stars as drawn, not padded.
- Over target, under cap: the jelly's dome bell is the cost (a round stepped dome, every surface cube 2 faces each side). The
  builder has no face merging (two triangles per exposed cube face), so dropping scatter shades saves nothing; geometry would.
- Loose pieces (mesh islands), all by design: bat `Sig` 2 (the ears), mite `Sig` 2 (the antennae), jelly `Legs` 8 (strands)
  and `Sig` 8 (the ring's detached blocks). The hydra's `Body` 4 / `FistL` 3 islands are the matte mesh split where Neon cracks
  cross it; the cubes are connected (checked on the voxels), and with the `_Neon` parts welded they are whole.
- Zone families: knuckle grid on every fist; zone 5 drake cracks (core `#FFC21A`, `#FF8A1F` ends) and cream-gold belly plates
  on all five; zone 6 golem star (Neon on jelly, hound, ray, mantis; matte gold on the mite, whose glow is its antenna balls)
  and the 2-row gold wrist band on every zone 6 fist.
- Cinder Newt's ember pieces `Body_Neon1..3`, `TailB_Neon1..2` are untextured (white material, no UV: checked
  `untextured_neon_ok`), fuse order neck to tip: Body_Neon1 (y -2..0), 2, 3, then TailB_Neon1 (the paddle's middle top), TailB_Neon2
  (the tip). The renders show them lit `#FFC21A`.

## The three features, YES / NO (s0.11), looked at on the 512 render, both 64 px silhouettes and the floor render
Read in `assets-src/renders/m6/c/<id>_look.png` (3/4 render on the floor colour | play-camera floor render | 64 px silhouettes
x4: top = fists shown, bottom = FistL/FistR hidden) and on the sheet. Face share = Head group width / frame at az 24.

| Creature | Feature 1 | Feature 2 | Feature 3 | Floor render (s0.10) | Face share | Rounds |
|---|---|---|---|---|---|---|
| Cinder Newt | YES long low lizard on splayed legs, flat wide head held low | YES flat paddle in an S, blunt end (no ball, no sting) | YES two eye blocks proud on the head top | YES orange spots, ash dust, cream jaw and belly line on charcoal | 60% | 3 (tail read as a neck, then as a scorpion's hook) |
| Ash Bat | YES two wings spread, 3 bones, torn hem with 2 notches, span 40 | YES two tall pointed ears, peaks above the wing line at 64 px | YES round ball body, two tiny clawed feet | YES grey and orange on charcoal | 37% | 3 (ears too short, then lost in the wings) |
| Coal Boar | YES wedge head low, flat snout disc with nostrils | YES two up-curved bone tusks, light hooks in the silhouette | YES mane tallest at the shoulder hump, four legs | YES ash socks, mane, tusks, cracks read on charcoal | 64% | 2 (box body, grey mane) |
| Molten Gorilla | YES massive shoulders, arms longer than legs, fists bigger than the head | YES short thick bowed legs under a narrow waist | YES head low between the shoulders, brow shelf, cone crest with crater | YES ash silverback, Neon chest and knuckles | 34% | 2 (long-looking legs, tiny crest) |
| Magma Hydra | YES three heads on three necks, middle highest (trident at 64 px; at az 24 the near gold head stands close to the middle one) | YES a round tube coiled 1.5 turns with a plate stripe, tail tip curled out, no legs | YES three wedge heads, each eyes + brow + open mouth | YES brick and bright heads on charcoal | 38% (middle) | 5 (cake pedestal, T shape, sunglasses brows) |
| Moon Mite | YES one big round eye (1-proud lens, yellow iris, ink pupil), one scowl brow | YES two antennae, Neon ball tips at the top of H | YES cratered dome on 4 stubby legs + 2 fist arms | YES moon rock on deep blue | 53% | 3 (flat eye, mask brow) |
| Orbit Jelly | YES dome bell wider than tall, flared scalloped rim | YES 8 thin uneven strands, a fringe at 64 px, lowest cubes are tips at different heights, no feet | YES ring of 8 yellow/gold blocks circling, wider than the bell, tilted | YES light pink-violet on blue | 65% | 4 (egg dome, strands read as legs) |
| Comet Hound | YES block head, long square muzzle, one ear up, one flopped and hanging (both show at 64 px) | YES folded haunches, hind paws on the floor, paw-fists up; body a block with a back line | YES white-blue comet tail up and back, 3 streaks, no ball | YES white-blue underside, socks, tail on blue | 67% | 3 (flopped ear lost behind the tail) |
| Nebula Ray | YES flat wide diamond, thin from the side, pointed wings (fists shown; see below) | YES stands on a flat open spiral coil, whip end up behind | YES two rolled horn-fins on the head's top corners | YES pink on blue | 28% | 4 (head on a stick, drum coil, tall fin wings) |
| Void Mantis | YES raptorial arms: upper arm to a low elbow, saw-edged blade forearm folded up to the fist | YES triangular head, big magenta eyes on its top corners, two antennae | YES tall thin waisted body on thin legs, abdomen hanging behind | YES dark with lilac edges, magenta eyes, gold bands on blue | 39% | 2 (robot thorax, comb blade) |

With the fists hidden: the newt, bat, boar, gorilla, mite, jelly, hound and mantis still show all three. Three spec group splits
make a fist part of a feature, so the "fists hidden" silhouette loses it by design: the hydra's outer heads are `FistL`/`FistR`
(feature 1 then shows one head on a neck), the ray's outer wings are `FistL`/`FistR` (the disc alone is about as wide as tall),
and the mantis's blade forearms are `FistL`/`FistR` (feature 1). For those three the fists-shown silhouette is the one judged.

## TEAM CALLs made here
- **M6-CR-M3-1** Cinder Newt: the paddle's plane is turned 35 deg toward -x (the portrait camera's side), so its flat side faces
  the 3/4 and play cameras (spec extent x -1..1 -> about -6..1; pivots unchanged), as the fox's M6-CR-M2b-1. The fins are the
  spec's 2 thick; the curl is gentle with a blunt end (a hooked top read as a scorpion's sting).
- **M6-CR-M3-2** Comet Hound: the comet tail leans out to +x (spec x -5..5 -> about 0..13) so it rises behind the head and the
  flopped -x ear (up 2 rows, a flap out, a tip hanging 4 with a gap from the head, out to x -13) shows at 64 px.
- **M6-CR-M3-3** Magma Hydra: no shoulder bar; the outer necks branch diagonally from the column top (z 16..19, spec shoulders
  18..23), the outer heads are raised 2 (z 20..28, spec 18..26), and the coils are one round tube winding 1.5 turns inward and up
  (spec: two stacked stepped rings, which read as a cake pedestal). Middle neck x -3..3 shows between the outer heads.
- **M6-CR-M3-4** Nebula Ray: a 1-deep pointed wingtip flicks up past each curled fist (x 16..21, z 20..26), and the disc and
  wings follow one diamond outline (disc clipped at x +-10.5, wings to x +-17); the spring is a flat open spiral with gaps.
- **M6-CR-M3-5** Orbit Jelly: the spec's own fallback taken: strands 2 x 2 for the two root rows then 1 wide x 2 deep, roots on a
  ring of radius 7.5 (spec 6) turned 10 deg so each strand hangs at its own x from the front. Lengths are the spec's.
- Smaller refinements inside the spec's boxes: bat head 1 lower (z 11..19) and wing tops 2 lower so the 6-row ears stand clear;
  gorilla fists 10 cubes (spec 9) so they are bigger than the head, head z 21..29 with a 3-row crest; mite eye on a 1-proud lens;
  boar barrel round with a shoulder ball; mantis thorax tapered to a waist (x +-5 at the shoulders to +-2).

## Renders (`assets-src/renders/m6/c/`)
**`m6c_render_sheet.png`** (all ten, 3/4 front az 24 el 10 on the zone floor colour, name under each; under that the two 64 px
black silhouettes, fists shown and fists hidden, and the play-camera floor render az 0 el 30 on `#34303A` / `#3A4A9A`).
Per creature: `<id>@2x.png` (512 close render, transparent, as batch B), `<id>_icon.png` (128), `<id>_nofist.png`,
`<id>_floor.png`, `<id>_look.png` (the four side by side).

## Import list for the main session (all in `assets-src/models/m6/c/`)
| File | Expected mesh names | Texture |
|---|---|---|
| `z5_t1_atlas.fbx` | Body, Head, FistL, FistR, TailA, TailB | m6c-atlas |
| `z5_t1_neon.fbx` | Body_Neon1, Body_Neon2, Body_Neon3, TailB_Neon1, TailB_Neon2 (weld to Body / TailB; Material Neon; **NO texture**, white, Color stepped by BossFx: lit `#FFC21A`, dim `#8A2E1A`) | none |
| `z5_t2_atlas.fbx` | Body, Head, Sig, WingL, WingR, FistL, FistR | m6c-atlas |
| `z5_t2_neon.fbx` | Body_Neon (weld to Body; Material Neon) | m6c-atlas |
| `z5_t3_atlas.fbx` | Body, Sig, Head, FistL, FistR, LegL, LegR | m6c-atlas |
| `z5_t3_neon.fbx` | Body_Neon | m6c-atlas |
| `z5_t4_atlas.fbx` | Body, Head, FistL, FistR | m6c-atlas |
| `z5_t4_neon.fbx` | Body_Neon, Head_Neon, FistL_Neon, FistR_Neon (weld to the group of the same name) | m6c-atlas |
| `z5_t6_atlas.fbx` | Body, Upper, Head, FistL, FistR | m6c-atlas |
| `z5_t6_neon.fbx` | Body_Neon, Head_Neon, FistL_Neon, FistR_Neon (cracks, eye whites, mouth insides; `Upper` has no Neon) | m6c-atlas |
| `z6_t1_atlas.fbx` | Body, Head, Sig, FistL, FistR | m6c-atlas |
| `z6_t1_neon.fbx` | Sig_Neon (the antenna balls) | m6c-atlas |
| `z6_t2_atlas.fbx` | Legs, Body, Head, Sig, FistL, FistR | m6c-atlas |
| `z6_t2_neon.fbx` | Head_Neon (the star) | m6c-atlas |
| `z6_t3_atlas.fbx` | Body, Head, FistL, FistR, TailA, TailB | m6c-atlas |
| `z6_t3_neon.fbx` | Body_Neon (star), TailA_Neon, TailB_Neon (cyan) | m6c-atlas |
| `z6_t4_atlas.fbx` | Body, Upper, Head, FistL, FistR | m6c-atlas |
| `z6_t4_neon.fbx` | Upper_Neon (the two stars) | m6c-atlas |
| `z6_t5_atlas.fbx` | Body, LegL, LegR, Head, Sig, FistL, FistR | m6c-atlas |
| `z6_t5_neon.fbx` | Body_Neon (star), Head_Neon (eyes, antenna tips) | m6c-atlas |
Texture: upload `m6c-atlas.png` (512, 32 px cells) once, TextureID on every atlas-route MeshPart (not `z5_t1_neon.fbx`). FBX
settings as batches A and B (1 unit = 1 stud, -Z forward, Y up). The `.fbm` folders beside the FBX are Blender's embedded copies;
do not import them. Group pivots are numbers in `<id>.groups.json` (cube units, Blender studs, Roblox offset from the model pivot,
fraction of tier height for `_geo.lua`). `Skins/brickbrawl/Models.lua` needs the newt's five Neon pieces listed as untextured.

## UNVERIFIED
- Nothing imported or seen in Studio: scale beside a character, MeshPart count, collision, Neon welds, the newt's untextured
  pieces, pivots in the MeshPart frame. Rest pose only; no motion check (the hydra's outer heads and the ray's wings swing on
  the spec's pivots, which are unchanged; the raised hydra heads sit 2 cubes higher above their pivots than the spec drew).
- The newt and hound pivots are the spec's (the scorpion's Geo row); not re-measured against `z2_t2`'s row.
- Auras (Legendary, Mythic) are BossFx, not in the meshes.
