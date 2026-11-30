# M6-CR-M1: batch A models and the day-7 special (modeler-3d, 2026-11-29)

Builder: headless Blender 5.3 (`D:/Games/steamapps/common/Blender/blender.exe -b`), `tools/blender/build_boss.py` used as a library and
NOT edited. New files in `tools/blender/`: `m6a_specs.py` (generator: writes the 11 specs `bosses/<id>.json` in the existing format),
`build_m6a.py` (build, FBX, sidecars, portraits, render sheet), `m6a_atlas_cells.json` (append-only registry). Rebuild:
`python tools/blender/m6a_specs.py` then `blender -b --factory-startup --python tools/blender/build_m6a.py -- [--render --sheet]`.
Everything written inside the game repo. (A stray `C:ssets-srcenders` from an earlier agent still exists; not mine, not touched.)

## Models (atlas route, seams between groups kept, same-group interior faces dropped)
| Creature | Triangles | Target / hard cap (M6-CA1-2) | Groups (one mesh each) | Size studs Roblox X,Y,Z | Files in `assets-src/models/m6/a/` |
|---|---|---|---|---|---|
| Bloom Stag `z1_t6` | 6836 (main 6160 + neon 676) | 13000 / 14000: under target | Body, LegL, LegR, Head, Sig, FistL, FistR | [11.2, 18.0, 5.6] (tier H 14) | `z1_t6_atlas.fbx`, `z1_t6_neon.fbx` |
| Headbutt Ram `z1_t4` | 10592 (main 10592 + neon 0) | 9500 / 10300: OVER CAP | Body, FistL, FistR, LegL, LegR, Head | [7.28, 8.58, 8.58] (tier H 8.3) | `z1_t4_atlas.fbx` |
| Champ Roo `sp_champ` | 6488 (main 6424 + neon 64) | 11000 / 18000: under target | Body, Head, FistL, FistR, Sig | [8.12, 8.99, 9.86] (tier H 9) | `sp_champ_atlas.fbx`, `sp_champ_neon.fbx` |
| Prickle Gecko `z2_t3` | 5708 (main 5708 + neon 0) | 8000 / 11200: under target | Body, Head, FistL, FistR, TailA, TailB | [6.24, 7.28, 7.28] (tier H 6.8) | `z2_t3_atlas.fbx` |
| Bop Bunny `z1_t2` | 3712 (main 3712 + neon 0) | 6500 / 9600: under target | Body, LegL, LegR, Head, Sig, FistL, FistR | [4.84, 5.28, 2.86] (tier H 5.3) | `z1_t2_atlas.fbx` |
| Roll Beetle `z2_t1` | 6404 (main 6404 + neon 0) | 5000 / 6600: over target, under cap | Body, Sig, Head, FistL, FistR | [4.4, 4.0, 4.6] (tier H 4) | `z2_t1_atlas.fbx` |
| Bumble Brute `z1_t3` | 5820 (main 5820 + neon 0) | 8000 / 11200: under target | Body, Head, WingL, WingR, FistL, FistR | [6.76, 6.76, 6.5] (tier H 6.8) | `z1_t3_atlas.fbx` |
| Timber Bear `z1_t5` | 9924 (main 9892 + neon 32) | 11000 / 18000: under target | Body, LegL, LegR, Head, Sig, FistL, FistR | [10.2, 11.4, 5.7] (tier H 10.9) | `z1_t5_atlas.fbx`, `z1_t5_neon.fbx` |
| Thump Camel `z2_t4` | 7448 (main 7448 + neon 0) | 9500 / 10300: under target | Body, LegL, LegR, Sig, Head, FistL, FistR | [7.28, 8.84, 7.02] (tier H 8.3) | `z2_t4_atlas.fbx` |
| Dune Cobra `z2_t5` | 6776 (main 6416 + neon 360) | 11000 / 18000: under target | Body, Upper, Head, Sig, FistL, FistR | [9.0, 10.8, 7.2] (tier H 10.9) | `z2_t5_atlas.fbx`, `z2_t5_neon.fbx` |
| Sun Sphinx `z2_t6` | 11684 (main 10964 + neon 720) | 13000 / 14000: under target | Body, FistL, FistR, LegL, LegR, Head, Sig | [8.8, 18.4, 16.0] (tier H 14) | `z2_t6_atlas.fbx`, `z2_t6_neon.fbx` |

Notes on the table
- Headbutt Ram is 10,592: 292 over its hard cap 10,300 (the Epic built boss) and 1,100 over target. Bumpy wool and horns are the cost; the
  approved look is kept and the overage reported (m6-creatures-a s0.3; PERF-F measures, PlacedLod is the lever). Cheap cut if wanted: drop the
  side wool clumps (about -1,300).
- Roll Beetle is 6,404: over target 5,000, under cap 6,600 (the stepped shell is 2,752).
- Six creatures sit well under target (Bunny 3.7k, Gecko 5.7k, Bumble 5.8k, Cobra 6.8k, Stag 6.8k, Roo 6.5k): the approved extents at these cube
  sizes do not fill the target; no detail was padded.
- Heights are the tier heights; Stag 18.0 and Sphinx 18.4 include antlers / disc (+0.3 H rule).
- Group names as the sheet: Body, Head, FistL, FistR, Sig, LegL/LegR (bunny, ram, bear, stag, camel, sphinx), Upper (cobra), TailA/TailB
  (gecko), WingL/WingR (bumble). Pivots per creature in `<id>.groups.json` (cube units, Blender studs, Roblox offset from the model pivot, and
  fraction of tier height in Roblox axes for `_geo.lua`). Origin = middle of the feet, front = Roblox -Z, as the six.
- Loose geometry: every mesh checked for connected pieces. One piece per mesh except by design: Bear Sig (7 leaf clumps) and Fists (log + leaf
  sprouts), Stag Sig (2 antlers), Cobra Sig (hood + edge pieces, 5), Sphinx Sig (ring + 8 rays, detached by the sheet), Gecko TailB (club + spikes,
  3), Roo Body (tail tip, 2) and Head (headband knot, 2), Bumble Body (stinger, 2). No other stray cubes.
- Neon (style guide s5, separate welded parts): faces of cubes in the sheet's neon roles are not in the main mesh; they are in `<id>_neon.fbx`
  as `<Group>_Neon`. Share of outside cubes: Bear 0.6%, Stag 4.8% (flowers; the sheet said under 2%), Cobra 5.7%, Sphinx 3.5%, Roo 0.6%: all under caps.

## Atlas
One shared `assets-src/models/m6/a/m6a-atlas.png` (512 x 512, 32 px cells), registry `tools/blender/m6a_atlas_cells.json`: @@N@@ colours (face kit and
reused cells included). TEAM CALL M6-CR-M1-1.

## Renders
`assets-src/renders/m6/a/`: `<id>@2x.png` (portrait 512 transparent; az 24, el 10, ortho, bbox x 1.10, the six's framing), `<id>_icon.png` (128), and
**`m6a_render_sheet.png`** (all eleven, with a 64 px black silhouette under each). Rest pose; Champ Roo is not at the jab pose (motion's; ask if wanted).
Looked at and iterated on (3 rounds, sheet and 512 close-ups): Champ Roo (gloves hid the face and the joey: moved out and down, headband flat),
Bop Bunny (fists hid the mouth: moved out), Prickle Gecko (tail club too small: bigger ball, spikes, thicker tail), Dune Cobra (hood washed out:
darker hood golds, more Neon diamonds), Headbutt Ram (face did not read: darker taupe; triangles cut by sparser clumps and slimmer horns).
Face share (Head group's projected width / frame): 32% to 51% for the ten non-ram creatures (the ram's 83% includes its horns); by eye every face is
over the 18% line at 512 and both fists are inside every frame. At 64 px the bunny, stag, ram, beetle, bear and cobra read; **the gecko and Roo are
the weakest silhouettes** (gecko is the scorpion's low shape; Roo's gloves merge with the head): for LK-M6.

## Import list for the main session
| File | Expected mesh names | Texture |
|---|---|---|
| `assets-src/models/m6/a/z1_t6_atlas.fbx` | Body, LegL, LegR, Head, Sig, FistL, FistR | m6a-atlas |
| `assets-src/models/m6/a/z1_t6_neon.fbx` | Sig_Neon (weld to the group of the same name; Material Neon) | m6a-atlas |
| `assets-src/models/m6/a/z1_t4_atlas.fbx` | Body, FistL, FistR, LegL, LegR, Head | m6a-atlas |
| `assets-src/models/m6/a/sp_champ_atlas.fbx` | Body, Head, FistL, FistR, Sig | m6a-atlas |
| `assets-src/models/m6/a/sp_champ_neon.fbx` | Body_Neon, Head_Neon (weld to the group of the same name; Material Neon) | m6a-atlas |
| `assets-src/models/m6/a/z2_t3_atlas.fbx` | Body, Head, FistL, FistR, TailA, TailB | m6a-atlas |
| `assets-src/models/m6/a/z1_t2_atlas.fbx` | Body, LegL, LegR, Head, Sig, FistL, FistR | m6a-atlas |
| `assets-src/models/m6/a/z2_t1_atlas.fbx` | Body, Sig, Head, FistL, FistR | m6a-atlas |
| `assets-src/models/m6/a/z1_t3_atlas.fbx` | Body, Head, WingL, WingR, FistL, FistR | m6a-atlas |
| `assets-src/models/m6/a/z1_t5_atlas.fbx` | Body, LegL, LegR, Head, Sig, FistL, FistR | m6a-atlas |
| `assets-src/models/m6/a/z1_t5_neon.fbx` | Head_Neon (weld to the group of the same name; Material Neon) | m6a-atlas |
| `assets-src/models/m6/a/z2_t4_atlas.fbx` | Body, LegL, LegR, Sig, Head, FistL, FistR | m6a-atlas |
| `assets-src/models/m6/a/z2_t5_atlas.fbx` | Body, Upper, Head, Sig, FistL, FistR | m6a-atlas |
| `assets-src/models/m6/a/z2_t5_neon.fbx` | Sig_Neon (weld to the group of the same name; Material Neon) | m6a-atlas |
| `assets-src/models/m6/a/z2_t6_atlas.fbx` | Body, FistL, FistR, LegL, LegR, Head, Sig | m6a-atlas |
| `assets-src/models/m6/a/z2_t6_neon.fbx` | Sig_Neon (weld to the group of the same name; Material Neon) | m6a-atlas |

FBX settings as the six's (1 unit = 1 stud, -Z forward, Y up). Texture: `assets-src/models/m6/a/m6a-atlas.png` (upload once, TextureID on each
MeshPart); the `.fbm` folders beside the FBX are Blender's embedded copies.

## TEAM CALLs made here (also in decisions.md)
- M6-CR-M1-1 own atlas 512 x 512 (builder's ATLAS set at run time, builder file unchanged). M6-CR-M1-2 Neon cubes go to `<id>_neon.fbx`.
- M6-CR-M1-3 Timber Bear's log forearms point forward (10 long, 7 x 7) so the end-grain fist face shows from the front (the hanging log shows it only underneath).
- M6-CR-M1-4 centre-line single cubes are 2 wide (Bunny nose, Beetle split line); Cobra `Upper` is 8 wide not 7; Roo's gloves at z 12..20, x 6..14.
- M6-CR-M1-5 Cobra hood in two darker golds (`#C79A45`, `#B88B3B`).

## UNVERIFIED
- Nothing imported or seen in Studio: scale beside a character, MeshPart count, collision, the Neon welds, pivots in the MeshPart frame.
- Rest pose only; no motion check (MO-1). Gecko's pivots are the sheet's, not re-measured against `z2_t2`'s Geo row (within 0.02 H by the sheet's own scaling).
- Ram over cap by 292 triangles.
