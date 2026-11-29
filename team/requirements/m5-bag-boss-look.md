# M5 look sheet: the punching-bag boss `z1_t0` (art-director, 2026-11-28)

Task M5-A-1, for modeler-3d M5-B-1 (model, renders), animator-vfx / scripter M5-B-2 (moves), M5-LK-1 (review).
The manager (G8): "there should be a boss that looks like a punching bag." Numbers, id, rarity and where it roams are
the designer's (`requirements/m5-design.md` section 3). This file is only how it looks and moves.
Block-out: `requirements/m5-world-fill/z1_t0.blockout.json` (the format of `tools/blender/bosses/*.json`), renders
`z1_t0_front.png`, `z1_t0_side.png`, `z1_t0_threeq.png` in the same folder (headless Blender, Workbench, nothing
exported or uploaded).

## 1. The idea in one line
**The Starter Bag came to life and it is cross about being punched.** The same red bag every player has on their
plot (same red, same white cap, same ink chain), now standing on a weighted base with a face and two boxing gloves.
A new player sees their own bag's cousin as their first fight. It must read as "a punching bag" filled in black at
64 px: a tall cylinder on a wider foot, a hook on top, a glove each side.

## 2. Build
| | |
|---|---|
| Body type | 5, rearing swayer (`Moves/swayer.lua`) |
| Cube | **0.27 studs** (a Common's is 0.2: the Starter is chunkier on purpose, and it keeps the triangle count down) |
| Height | 15 cubes = **4.05 studs** to the top of the chain (a tier 1 boss's height) |
| Width, depth | 14 x 10 cubes = 3.78 x 2.7 studs (gloves included) |
| Cubes / triangles (measured on the block-out) | 781 cubes; **1,940 triangles** with the seams between groups, 1,472 without. Budget 2,000 |
| Colours | 11 flat colours, no Neon, no glow (Starter is below Common: element glow 0%) |

Cube indices as the block-out file: x across (the bag is x -4..3), y depth (front = -y), z up from the floor.

| Group | What | Rows (z) | Pivot, cubes | Pivot, studs (x, y, z) |
|---|---|---|---|---|
| `Body` | The weighted base: a dark disc 9 wide and an ink collar 8 wide | 0..2 | (0, 0, 0) | (0, 0, 0) |
| `Upper` | The lower bag, with the mouth. It rears from the base | 2..8 | (0, 0, 2) | (0, 0, 0.54) |
| `Head` | The upper bag: eyes, brow, the white cap | 8..13 | (0, 1, 8) | (0, 0.27, 2.16) |
| `FistL`, `FistR` | The gloves | 3..7 | (+/-4, -2, 5) | (+/-1.08, -0.54, 1.35) |
| `Sig` | The snapped chain and hook | 12..15 | (0, 0, 13) | (0, 0, 3.51) |

`Head`, `FistL`, `FistR` ride `Upper` (as the swayer file nests them); **`Sig` rides `Head`** (new for this boss:
M5-B-2 adds it to the nest for `z1_t0`).

## 3. Parts and colours
| Part | Colour | Notes |
|---|---|---|
| Bag | `#E02A2A` (the Starter Bag's `bagRed`), scattered cube by cube with `#C92424` and `#EE4A3C` | A stepped octagon 8 cubes wide (the bag tiers' silhouette). Matte |
| Seams | `#A81C22` | Two full rings: the bottom row of the bag (z 2) and one above the mouth (z 6). They are the bag's slab seams |
| Cap | `#F2F5F8` | One row, 6 wide, on top (the Starter Bag's optional white cap) |
| Base | `#3A3F4B` with a few `#5E5560`; collar `#14151C` | Reads as a rubber foot. Dark is allowed on a boss |
| Eyes | white `#F2F5F8`, 3 x 3 cubes each, with an ink `#14151C` pupil 1 wide x 2 tall on the inner lower side | Two cubes of red between them. They wrap the bag's stepped front |
| Brow | ink, 1 cube proud of the face | One stepped bar over each eye, dropping one cube toward the middle: angry |
| Mouth | an ink line 6 cubes wide (z 4) crossed by three white stitches 3 cubes tall | The designer's "stitched seam for a mouth". The stitches read as gritted square teeth, so the creature rule's teeth are there without a pink mouth |
| Gloves | `#2F6FD8` scattered with `#2458B8`; cuff `#F2F5F8` on the side against the bag; a darker thumb block on the front | 3 x 4 x 4 cubes each, plus the thumb. Blue against the red bag so they read at any size. The hub's glove statue is the same blue |
| Chain and hook | one ink link, then `#9AA3B2` links: up one, across two, down two | It broke off its gallows. No shine: matte grey |

Checked against the style guide: cubes only, no studs, matte; three body colours plus one accent (red shades, base
dark, white; accent blue); face flat on the front and the biggest thing on it; eyes 3 x 3; stepped brow; two fists;
the head group is a third of the height; no Neon face; no aura. Nothing in it resembles a known character: it is a
plain heavy bag with a face. Uses `bagRed`, which equals Huss red: allowed, it is the bag's own colour (palette,
"World: shared").

## 4. Where this differs from `m5-design.md` section 3 (TEAM CALL M5-A1-5)
The designer wrote that it "swings back on its chain" and that "the chain snaps" on defeat. A boss that roams the
zone has nothing to hang from, and the swayer's moves turn about the base. So: **it stands on a weighted base and
rocks from it; the chain is a snapped stub with a hook on its head.** The move keeps the designer's name, timing and
angles. To change back: a gallows frame would have to walk with it (about 150 more triangles and a new move file).

## 5. Moves (ideas for M5-B-2; angles about each group's pivot, H = 4.05)
- **Guard / idle:** `Upper` sways 6 degrees side to side on a 1.0 s sine (the swayer's guard, and the designer's
  "like a bag that was just hit"). `Sig` lags it: the hook swings 10 degrees the other way. Gloves bob 0.03 H.
- **Signature "Swing Slam", wind-up:** `Upper` rocks back 25 degrees; for the last 0.2 s it shudders 2 degrees each
  way (the designer's shudder); `Sig` whips forward 40 degrees (the chain rattle the sound hangs on); both gloves pull
  back 0.1 H. The red wind-up tell of `m5-design.md` 1.7 sits on the gloves.
- **Strike:** `Upper` swings through and forward 0.25 H from the base; `Head` nods 12 degrees; `FistL` lands, then
  `FistR` 0.06 s later (a one-two).
- **Hit reaction:** the designer's dent: `Upper` and `Head` squash to 0.85 wide for 0.1 s and rock back 8 degrees.
- **Defeat:** the hook drops off (`Sig` falls 0.5 H and is hidden), `Upper` tips back 80 degrees and thuds, the gloves
  flop out to the sides. No mesh bends, nothing leaves its ring.

## 6. What M5-B-1 delivers
- `tools/blender/bosses/z1_t0.json` from the block-out (the modeler may refine cube by cube inside sections 2 and 3:
  silhouette, colours, group names and pivots are fixed; the triangle count stays at or under 2,000 with seams).
- FBX with one mesh per group, the sidecar with pivots, and renders: guard pose, the Swing Slam impact pose, a 64 px
  black silhouette, portrait 512, icon 128.
- The look review (M5-LK-1) passes it when: the silhouette reads as a punching bag with gloves at 64 px; the face
  reads angry at 128 px; it stands next to Chomp Frog at the same height without looking like a different game.

## 7. For the manager's playtest (can't be judged from stills)
Does it read as a punching bag while it rocks and walks? Is the first fight against it funny? Is the name
"Bag Brute" (Q-M5-7) right for this look?
