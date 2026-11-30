# M6 creature looks, batch B: zones 3 and 4 (art-director, 2026-11-30)

Task M6-CR-A2, for modeler-3d M6-CR-M2 (block-out data, models, renders), animator-vfx M6-CR-S2 (moves, signatures,
in the game) and the look review. Same format and depth as the accepted batch A sheet (`requirements/m6-creatures-a.md`,
built as `tools/blender/m6a_specs.py`, checked in `verification/m6-cr-m1-models.md` and the render sheet
`assets-src/renders/m6/a/m6a_render_sheet.png`).

The manager's words behind it: N14 ("the animations of the scorpions are amazing especially the walking one... wow")
and N7 (the day-7 special "unique and crazy. not just the basic frog"), read here as: **every creature has one clear
personality feature, no generic blobs.** Spec sources in order: the brief's creature, body-type and signature tables
(`pack/brief.md`, Content), the style guide section 5 (creature rule, glow, tier table, fight animation, what the
modeler delivers, notes on single creatures: Glacier Mammoth and Aurora Owl), the two built bosses of these zones
(`tools/blender/bosses/z3_t3.json` Bit Shark, `z4_t4.json` Frost Byte, and their portraits), batch A's sheet, models and
lessons. Ids and names from `Shared/Ids` and `Skins/brickbrawl/Names.lua`. No images were generated (no Higgsfield
credits spent); no Studio, no code. Batch A had no FigCraft sketch sheet, so batch B has none either: the modeler's
render sheet is the picture this sheet is checked against.

Batch B: **Pinch Crab `z3_t1`, Plunder Parrot `z3_t2`, Tangle Squid `z3_t4`, Cannon Turtle `z3_t5`, Tidal Kraken
`z3_t6`** (zone 3, Pirate Plates), **Waddle Penguin `z4_t1`, Tusk Walrus `z4_t2`, Flurry Fox `z4_t3`, Glacier Mammoth
`z4_t5`, Aurora Owl `z4_t6`** (zone 4, Ice Blocks). Bit Shark `z3_t3` and Frost Byte `z4_t4` stay as built and set the
family look.

## 0. Rules for the whole batch

### 0.1 to 0.7: as batch A, unchanged
Coordinates and data (A s0.1: cube indices, x across centred, **+x is the `FistL` side**, front = -y, z up, feet at
z 0, half-open ranges, pivots in cubes; silhouette, colours, group names, nesting and pivots to within 0.03 H are fixed,
the modeler refines cube by cube inside them). Cube size and height per tier (A s0.2, M6-CA1-1). Triangle targets and
hard caps (A s0.3, M6-CA1-2, accepted by the orchestrator). The face kit (A s0.4). Legs and the trailing part (A s0.5,
M6-CA1-3/4). Portrait framing and the 18% face rule (A s0.6). Auras on Legendary and Mythic only (A s0.7).

| Tier | H studs | Cube | Cubes to the top | Triangle target / hard cap | Batch B |
|---|---|---|---|---|---|
| Common | 4 | 0.20 | 20 | 5,000 / 6,600 | Pinch Crab, Waddle Penguin |
| Uncommon | 5.3 | 0.22 | 24 | 6,500 / 9,600 | Plunder Parrot, Tusk Walrus |
| Rare | 6.8 | 0.26 | 26 | 8,000 / 11,200 | Flurry Fox |
| Epic | 8.3 | 0.26 | 32 | 9,500 / 10,300 | Tangle Squid |
| Legendary | 10.9 | 0.30 | 36 | 11,000 / 18,000 | Cannon Turtle, Glacier Mammoth |
| Mythic | 14 | 0.40 | 35 | 13,000 / 14,000 | Tidal Kraken, Aurora Owl |

Batch A's lessons applied here: (1) check a 512 render of every creature before trusting the extents: fists or a trunk
can hide the face (Champ Roo's gloves did); (2) **ragged or bumpy outlines cost faces fast** (the ram's wool was 40% of
its triangles and the only creature over cap): the shaggy and fluffy creatures below (mammoth, fox, walrus, owl) keep
the ragged edge to the hems and tips named, never a checkerboard over a whole surface; (3) centre-line single cubes are
2 wide (M6-CR-M1-4); (4) a Neon part in a pale colour renders white (builder M6-BZ1, 2026-11-30): **every Neon colour
below is saturated**.

### 0.8 The family look of each zone (TEAM CALL M6-CA2-1)
Each zone already has one built boss. The other five of the zone share two of its features, so the six read as one
zone's creatures in a spin or on a base, and every creature in both zones shares the knuckle grid of both bosses.

| Zone | The boss | Shared features |
|---|---|---|
| Both | Bit Shark, Frost Byte | **Knuckle grid:** the front face of every fist has every third row and column one shade darker than the fist (both bosses' fists show it; batch A's mostly do not, so it marks zones 3 and 4) |
| 3 Pirate Plates | Bit Shark (blue, white belly, a huge grin of square teeth with red gums) | **The shark's grin:** where a creature has a toothed mouth, a row of the shark's gum red `#C92424` sits above the upper teeth (not on the red crab, where it would vanish; not on beaks). **Sea colours:** beach `#F3E7B6` on bellies, suckers and undersides, water `#57BDE6` / deep water `#2E7FC2` on tips |
| 4 Ice Blocks | Frost Byte (white-lavender scattered fur, pale-blue face plate, blue fists and feet) | **Frost-blue knuckles:** Frost Byte's `#4FA8E8` on the knuckle row or toe pads of every fist. **Snow dust:** the top layer of head and shoulders scattered 1 in 2 with snow `#F1F6FB`. **Reads on snow:** a white creature uses Frost Byte's lavender scatter (`#F2F2FA`, `#DAD7EE`, `#BDB8DE`) and its lower third one shade darker, because zone 4's ground is snow `#F1F6FB` |

### 0.9 Body types and rig families (which share a rig)
Body types are the brief's (Content, "Body types"; the manager's approved table). Eight of the ten reuse a set that
exists. **Tangle Squid and Tidal Kraken are the brief's tentacled floater (type 7), which has no move set yet**
(`Moves/init.lua`: "7 floater is later"). That is new animation work, and it was always going to be needed: Orbit Jelly
(batch C) is the third floater. It is said plainly in the final report. The cheapest route is in s0.10.

| Family | Creatures | Reference | New in CR-S2 |
|---|---|---|---|
| **Scorpion (tailed, 3)** | Flurry Fox | `z2_t2`; pivots as Prickle Gecko's (the scorpion's x 26/28), so **it uses the scorpion's Geo row and walk as they are** | its signature only (the gecko's spin file with its own values) |
| Squat (2) | Pinch Crab, Waddle Penguin, Tusk Walrus, Cannon Turtle | the squat set; walk as Roll Beetle's (`sig/z2_t1.lua` `walk`: the scorpion's recipe without the tail) | four sig files (walk overlay + signature). Sig follows the Head's hinge on this body type for the crab, penguin and walrus (as `squat.lua` does); the turtle's cannon has its own pivot on `Body`, as the beetle's shell hinge has |
| Biped + legs + Sig (1, `legged`) | Glacier Mammoth | Timber Bear / Bloom Stag | one Geo row with `feet` and `trail` (Sig, the tusks, rides `Head` as the stag's antlers) |
| Flyer (6) | Plunder Parrot, Aurora Owl | Bumble Brute `z1_t3` | two Geo rows; a `trail` for the parrot's tail `Sig` (the flyer set moves no `Sig` today: the legged set's trail recipe, a few lines, not a new type); the owl's head swivel (its own pad move) and the Neon colour step (BossFx data, s10) |
| **Tentacled floater (7), NEW** | Tangle Squid (the type's reference), Tidal Kraken | none: new | the whole set; groups `Legs`, `FistL2`, `FistR2` added to `Moves.GROUPS` and `Ids.GROUPS_M6` |

### 0.10 The floater, the cheapest way (for CR-S2)
The style guide's floater: "Floating 0.08 H up, tentacles curling in two poses every 0.3 s. Wind-up: tentacle fists
swing back. Strike: one lash, or both, one after the other." That is the flyer with three changes, so `floater.lua`
should start as a copy of `flyer.lua`: (1) `HOVER` 0.08 H, not 0.1; (2) the wing snap becomes the `Legs` curl: two
poses every 0.3 s, `Legs` turning +-6 degrees of yaw with a scale step `{1.05, 0.95, 1.05}` / `{0.95, 1.05, 0.95}`
(inside the 1.2 limit for a non-Body group), Sine not snapped; (3) the double-fist dive becomes the lash (each
creature's sig). The flyer's lowest-point check stands in for the feet check: the lowest point of the model stays 0.06
to 0.10 H above the floor in every base loop. Tidal Kraken's `FistL2` / `FistR2` move as `FistL` / `FistR` with the
opposite phase in every loop (when the upper pair swings forward, the lower pair swings back).

### 0.11 Atlas (TEAM CALL M6-CA2-2)
Batch B adds about 75 colours. Batch A's `m6a-atlas.png` has 168 free cells, but appending changes an image that is
already uploaded and used by eleven creatures. So batch B gets its own, as A did: `m6b-atlas.png` (512, 32 px cells) +
`tools/blender/m6b_atlas_cells.json` (append-only), reusing the face kit and any batch A or six's colour by hex.
Exception: **Aurora Owl's feather-tip Neon pieces are untextured** (no `TextureID`, a white `MeshPart`) so BossFx can
step their colour (s10). Modeler's pick if the builder disagrees; logged.

### 0.12 Build order
1. **Tangle Squid** (the floater's reference: CR-S2 needs its pivots before it can write the new set), 2. **Pinch Crab**
and 3. **Waddle Penguin** (each zone's first boss, seen by every player), 4. Flurry Fox (the scorpion rig: fastest
proof), 5. Tidal Kraken (the floater with four fists), then Plunder Parrot, Tusk Walrus, Cannon Turtle, Glacier
Mammoth, Aurora Owl.

---

## 1. Pinch Crab `z3_t1`: Common, squat stomper (2), zone 3

**Idea:** a scrappy red shore crab with one claw far bigger than the other, eyes up on stalks, walking sideways.
**Personality:** the lopsided claw (it leads with the big one; the small one is the jab) and the sideways scuttle.
**64 px read:** a wide low oval, two stalks topped with blocks, one huge claw and one small one.

| | |
|---|---|
| Cube, height | 0.20; 20 cubes (4 studs) to the tops of the eye blocks; the shell's top at 11 |
| Footprint | 27 w (claws) x 21 d cubes = 5.4 x 4.2 studs |
| Triangles | target 5,000 |

| Group | What | Extent (cubes) | Pivot | Rides |
|---|---|---|---|---|
| `Body` | the shell, a flat stepped oval (top layer z 10..11 only x -6..6, y -3..5), a beach-coloured underside band; three legs a side, 2 x 2, from the shell's sides at y -2, 1, 4, up to a knee at z 6 out at x +-11, down to a pointed dark tip at z 0 | shell x -9..9, y -6..7, z 3..11; legs to x +-12 | (0, 0, 0) | |
| `Head` (the face plate, frog-style: the head is the body) | a plate standing 2 proud of the shell's front, carrying the mouth | x -6..6, y -8..-6, z 4..10 | (0, -6, 7) (its back) | Body |
| `Sig` (eye stalks) | two 2 x 2 stalks from the shell's top front, each topped by a 4 x 4 x 4 eye block; on its front a 3 x 3 white eye (inner side of the block) with the ink pupil 1 x 2 inner lower, and the ink brow along the block's top front edge, its inner cube dropped one (angry) | stalks x 2..4 (mirror), y -5..-3, z 11..16; eye blocks x 1..5 (mirror), y -6..-2, z 16..20 | (0, -4, 11) | Head |
| `FistR` (the big claw, -x) | a 3 x 3 arm forward and out, then a claw 7 x 7 x 7: upper jaw z 8..11, lower jaw z 4..7, a dark 1-cube slot z 7..8 from the front 5 deep (the pincer); darker tips on the front row | claw x -14..-7, y -14..-7, z 4..11; arm from (-8, -3, 7) | (-8, -3, 7) | Body |
| `FistL` (the small claw, +x) | the same shape, 6 x 6 x 6, slot z 7..8 4 deep | claw x 7..13, y -12..-6, z 5..11 | (8, -3, 7) | Body |

| Part | Colour | Notes |
|---|---|---|
| Shell, claws, stalks | `#D9483A`, `#C8443A` (zone 3 accent, sail red), `#E25E4C` (3) | the zone colour of this creature; shifted from Huss red `#E02A2A` as the zone palette is |
| Shell speckles | `#F07A64` | six single cubes on the shell top |
| Underside, belly band, claw slot edges | beach `#F3E7B6` | sea colour (s0.8) |
| Leg and claw tips, knuckle grid | `#8E2A22` | |
| Face | mouth on the plate, 8 wide (x -4..4) z 4..7: a row of square white teeth on top, pink inside; no gum row (red on red, s0.8); eyes and brows on the stalk blocks as above | |

Glow: none. Originality: a red cartoon crab is common; ours has no human-like face on the shell, no hat or shells for
clothes; the stalk blocks with angry brows and the lopsided boxer claw are ours.

**Motion (squat; trailing part: the eye stalks `Sig`, pitch +-12 degrees, lag 0.12 of a cycle).** Guard: the squat's
low wide stance, the big claw held higher than the small one. **Walk: sideways.** The beetle's walk (two bobs a cycle
0.02 H, legs in `Body`, the head counter-bobbing, fists swinging +-18 opposite) with the `Body` held yawed 90 degrees to
the direction of travel, so it scuttles; the stalks sway and lag. If the roam controller cannot hold a constant yaw
offset, 60 degrees, CR-S2's call, logged. Signature "scuttles sideways and pinches with both big claws": wind-up
0.15 s, the body slides 0.1 H to its +x side and squashes to 0.88 tall, both claws swing out wide (yaw +-30) and up
10 degrees; strike: it slides back and a half step in (0.15 H) in 0.06 s and both claws snap in together (yaw 25
inward each) to meet at the player's chest (impact star between the claws, both pop 1.2); second beat 0.12 s later the
big claw `FistR` punches 0.25 H. Gloat: the big claw raised high, clacked twice (two 10-degree taps), stalks wobble.

Portrait: wide and low; the face plate is about 40% of the frame width; check both stalk blocks show their eyes at az 24.

## 2. Plunder Parrot `z3_t2`: Uncommon, flyer (6), zone 3

**Idea:** a chunky green-and-red pirate parrot with a big square yellow beak, a punk crest of three feathers, boxing
with the fists at the ends of its wings. **Personality:** a pirate's glare without a costume: one eye squinted, the
other wide open under a raised brow, and a crest that flicks. **64 px read:** a pear-shaped bird, a hooked block beak
in front, three crest spikes, a long tail hanging behind.

| | |
|---|---|
| Cube, height | 0.22; 24 cubes (5.28 studs) to the crest tip; hovers 0.1 H above the pad (not in the mesh) |
| Footprint | 24 w (fists) x 27 d (with the tail) cubes |
| Triangles | target 6,500 |

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | a stocky upright pear, rounded corners, lighter belly patch on the front; two 3 x 3 grey feet hanging under, 3 toe cubes forward each | x -6..6, y -4..6, z 3..15; belly x -4..4, z 4..13; feet x 1..4 (mirror), y -2..1, z 0..3 | (0, 0, 0) | |
| `Head` | a round-cornered block on the top front; the crest: three 2-wide feather blocks rising up and back from the crown (front one shortest, middle to z 24); the beak: an upper beak 6 w x 4 d x 3 t whose front column hooks down one cube, a lower beak 4 w x 3 d x 2 t, open between with pink inside | head x -6..6, y -8..3, z 14..22; crest x -1..1, y -4..2, z 22..24; upper beak x -3..3, y -12..-8, z 16..19 (hook to z 15); lower beak x -2..2, y -11..-8, z 13..15 | (0, -2, 15) | Body |
| `WingL` / `WingR` | the flight feathers: a stepped fan 6 w x 2 d x 12 t on the upper back, angled 25 degrees out; green top rows, red middle, water-blue tips on the bottom 3 rows | x 3..9 (mirror), y 6..8, z 6..18 (behind the body, as the bee's) | (+-3, 6, 15) | Body |
| `FistL` / `FistR` | the wing's leading edge as an arm: a green 3 x 3 arm forward, a red 6 x 6 x 6 fist with a row of water-blue feather tips along its top front edge (the brief's "wings ending in fists") | fist x 6..12, y -9..-3, z 7..13; arm from (6, -1, 13) | (+-6, -1, 13) | Body |
| `Sig` (the tail) | three long tail feathers, 2 wide each, from the rump back and down; red, water-blue tips | x -3..3, y 6..15, z 1..8 | (0, 6, 6) | Body |

| Part | Colour | Notes |
|---|---|---|
| Green | `#3E9A4A` (zone 3 palm, exact), `#358A41`, `#4CAE56` (3) | the zone colour of this creature |
| Belly | `#8CD07A` | |
| Red (head, fists, tail) | `#C8443A` (zone 3 sail red), `#B53A31`, `#D65445` (3) | not Huss red |
| Beak | `#F2C230`, hook and lower beak `#D9A520` | the square yellow beak; not Shop gold `#FFC21A` |
| Feather tips | water `#57BDE6`, a stripe of deep water `#2E7FC2` | sea colours (s0.8) |
| Feet | `#5C6270` | |
| Knuckle grid | `#9C3029` | s0.8 |
| Face | its left eye (+x) 3 x 3 white with ink pupil and a brow raised one cube (no drop); its right eye (-x) **squinted, 3 wide x 2 tall** under a 2-thick brow dropping to the middle (named exception to 3 x 3); the beak is the mouth (style guide: "a square beak where the creature has one"), no teeth, no gum row | |

Glow: none. Originality: no eyepatch, no hat, no hook, no gold earring, no shoulder to sit on; the squint, the punk
crest and the boxing wing-fists are ours.

**Motion (flyer, Bumble Brute's set; trailing part: the tail `Sig`, yaw +-10 degrees, lag 0.12; the wings snap as the
type's).** Guard: hover 0.1 H, wings in two snapped poses every 0.12 s, a 0.02 H bob, and every 2 s a parrot head-bob
(the `Head` pushes 0.04 H forward and back twice, 0.08 s each). Walk (roam): the flyer's (body pitched 8 forward, yaw
+-6, two bobs a cycle), the tail wagging and lagging. Signature "swoops and pecks with its square beak": wind-up 0.15 s,
it rises 0.1 H, the head pulls back 20 degrees, wings up, the crest flattens back 15; strike: a dive of a step forward
and down 0.06 H, the `Head` pitches 35 down and pushes 0.1 H forward so the beak lands at the player's chest (strike
group `Head`, impact star at the beak tip); second beat 0.12 s later `FistR` jabs 0.25 H (pop 1.2). Gloat: wings
spread, two head-bobs, the crest flicks up 20.

Portrait: the tail runs back away from the camera; the head and beak face it. Face about 45% of the width.

## 3. Tangle Squid `z3_t4`: Epic, tentacled floater (7, NEW), zone 3. **Build first: the floater's reference**

**Idea:** a tall purple squid floating just off the pad, its pointed finned mantle flopping above a big angry face, two
long front tentacles ending in fists, and its other tentacles tangled in a knot underneath. **Personality:** the
tangle: two of its feet tentacles cross in a visible knot at the front, and the floppy pointed top. **64 px read:** a
tall arrow-tipped shape with two side fins, a skirt of curls below, two fists out front.

| | |
|---|---|
| Cube, height | 0.26; 32 cubes (8.32 studs) to the mantle tip; floats 0.08 H above the pad (not in the mesh) |
| Footprint | 30 w (fins and fists) x 22 d cubes |
| Triangles | target 9,500 |

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Legs` | six curled tentacles, 3 x 3, from a ring under the torso, each going down and curling outward into a stepped spiral on the floor; the two front ones cross over each other in one stepped knot at the front centre (the tangle) | x -10..10, y -8..10, z 0..9 | (0, 0, 9) (their root) | Body |
| `Body` | the torso under the face, lighter underside | x -6..6, y -5..5, z 9..17 | (0, 0, 0) (the middle of the base) | |
| `Head` | the face block: big eyes, the mouth, the lower mantle | x -7..7, y -7..6, z 16..26 | (0, 0, 17) | Body |
| `Sig` (the mantle top) | the pointed mantle above the face, stepping in by one each side every two rows to a 2 x 2 tip at z 30..32; two fins, 1 deep, stepped triangles out to x +-11 (widest at z 27), on its sides; rows of 2 x 2 darker spots | x -11..11 (fins), y -5..5, z 26..32 | (0, 0, 26) | Head |
| `FistL` / `FistR` | the two long front tentacles: 3 x 3 from the torso's front sides, a stepped S forward, out and up, ending in a 7 x 7 x 7 fist; a row of beach-coloured sucker cubes along the underside and a 3 x 3 sucker patch on the palm | fist x 8..15, y -12..-5, z 10..17; tentacle from (5, -4, 13) | (+-5, -3, 13) | Body |

| Part | Colour | Notes |
|---|---|---|
| Purple | `#8A4FC2`, `#7B43B0`, `#9B62D2` (3) | |
| Underside, inner tentacles | `#C9A6E8` | |
| Spots, fin edges, knuckle grid | `#5E2F8C` | |
| Suckers | beach `#F3E7B6` | the zone colour of this creature (s0.8) |
| Face | eyes **4 x 4** white (a squid's big eyes) with ink pupil 1 x 2 inner lower, stepped brow; mouth x -4..4, z 17..21 on the front: the shark's gum row `#C92424` (s0.8), square teeth, pink inside; no beak, no nose | |

Glow: none (Epic may have 6%; the brief names none). Originality: a tall-headed cephalopod character exists in a well-known
cartoon (grey-green, a long drooping nose, no fins); ours is purple, has fins and a pointed tip, no nose, big angry
eyes and fists. Keep the tip pointed and finned, never a rounded bald dome.

**Motion (floater, the type's reference, s0.10; trailing part: the mantle top `Sig`, flops +-8 degrees of pitch, lag
0.12; the `Legs` curl is the type's).** Guard: float 0.08 H, `Legs` curl in two poses every 0.3 s, fists up and
weaving (+-6 degrees), a 0.02 H bob. Walk (roam, a glide: no feet): body pitched 10 forward, yaw +-6, two bobs a cycle,
the `Legs` curl twice a cycle, fists swing +-15 opposite, the mantle top lags. Signature "whips both front tentacle
fists in a double lash": wind-up 0.15 s, both fists swing back and up over the head (pitch +130 about their pivots),
the body leans back 10, the mantle top flops back; strike: `FistR` lashes over and down to the player's chest (pitch
-40 from rest, pop 1.2) at 0.21 s; second beat `FistL` 0.12 s later; the tip flops forward on each. Gloat: both
tentacle fists straight up, wiggling twice; the tip flops.

Portrait: tall; the fins make it wide at the top. Face about 45% of the width.

## 4. Cannon Turtle `z3_t5`: Legendary, squat stomper (2), zone 3

**Idea:** a grumpy old sea turtle with a deck for a shell, planks and iron bands, and a short ship's cannon on a
carriage on top, pointing back over its tail until it swings it round. **Personality:** a grumpy old gunner: heavy
two-row brow, a beak hooked over its grin, and the fuse cube fizzing on its back. **64 px read:** a wide dome on four
flippers, a small head poking out front, a stubby barrel on top.

| | |
|---|---|
| Cube, height | 0.30; 36 cubes (10.8 studs) to the fuse; the shell's top at 28 |
| Footprint | 38 w (flipper-fists) x 37 d cubes |
| Triangles | target 11,000 |

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | the plastron (belly plates), the stepped shell dome (x -12..12 at z 8 to x -4..4 at the top), an iron rim at z 8..10 round the shell's edge, planks running front to back in rows 3 cubes wide with 1-cube dark seams, two iron bands 2 wide (one front to back on the centre line, one across at y 1..3) with a rivet every third cube; two hind legs 5 x 5, a short tail stub | plastron x -10..10, y -8..12, z 4..8; shell x -12..12, y -10..14, z 6..28; hind legs x 6..11 (mirror), y 9..14, z 0..6; tail y 14..17, z 5..8 | (0, 0, 0) | |
| `Head` | a thick neck 6 x 6 out of the shell front, a blunt head; the upper beak's edge overhangs the mouth one cube | neck from (0, -10, 12) to (0, -13, 14); head x -6..6, y -20..-12, z 9..19; beak edge y -21..-20, z 13..14 | (0, -10, 13) | Body |
| `Sig` (the cannon) | a plank carriage with iron corners on the shell top; the barrel, 5 x 5 in section with the corners cut, 10 long, pointing BACK and up 15 degrees at rest; an iron muzzle ring 7 x 7 x 1 at its end, the bore 2 x 2 ink; a breech knob at the front; a 2 x 2 rope fuse 2 tall on the breech, topped by the 2 x 2 x 2 fuse cube | carriage x -4..4, y 0..8, z 27..29; barrel from (0, 2, 31) to (0, 12, 34); fuse cube z 34..36 at (0, 2) | (0, 4, 28) (the carriage mount; it yaws) | Body |
| `FistL` / `FistR` (front flippers) | a flat flipper arm 3 thick from the shell's front sides, forward and out, ending in a flipper-fist 8 w x 8 d x 7 t with an iron knuckle band and 3 rivets across its top front | fist x 11..19, y -18..-10, z 5..12; arm from (11, -6, 12) | (+-11, -6, 12) | Body |

| Part | Colour | Notes |
|---|---|---|
| Skin | `#4FA37A`, `#43916B`, `#5DB588` (3) | sea green: never the blue of the cannon-shelled turtle monster (s Originality) |
| Plastron | beach `#F3E7B6`, seams `#D8C98F` | sea colour |
| Planks | `#8A5A3C` (zone 3 plank: the brief's "plank" is this exact hex), `#7A4E33`; seams `#5E3B26` | the zone colour of this creature |
| Iron | `#4A4F5A`, `#5C6270`; rivets `#8A909C` | |
| Cannon | `#3A3E48`, `#2E3139`; muzzle ring `#5C6270`; bore ink | |
| Fuse | rope `#C9A66B`; the fuse cube **Neon** `#FFB52E` (Timber Bear's amber cell, saturated) | the only Neon: about 0.3% of outside cubes (cap 10%) |
| Beak edge, knuckle grid | `#2F7A55` | |
| Face | eyes 3 x 3 with ink pupils, a **2-row** stepped brow dropping to the middle (grumpy), mouth x -4..4, z 10..13 under the beak edge: gum row `#C92424`, square teeth, pink inside | |

Aura: Legendary, 6 orange cubes. Originality: a turtle monster with cannons out of its shell is famous (blue, two
cannons, standing upright); ours stays on four flippers, is sea green, has one short cannon on a carriage that points
backward at rest, and a ship's-deck shell. Never two barrels, never blue skin, never upright.

**Motion (squat; trailing part: the cannon `Sig` lags the body's yaw by 0.12 of a cycle, +-6 degrees, its muzzle
nodding with each bob).** Guard: the squat's, low and wide, flipper-fists out; the fuse cube blinks (Neon on 0.1 s
every 1.5 s, a fizz). Walk: the beetle's, slower (the stride rule at its H), flippers swing +-18 opposite, the head
counter-bobs. Signature "swings its back cannon round and fires a puff of smoke cubes at the player": wind-up 0.15 s,
the cannon yaws 180 in two snapped 90-degree steps (0.06 s each) to point forward over the head and pitches 20 down
toward the player; the fuse flashes; the head pulls 0.05 H back into the shell; the body squashes to 0.88; strike: on
the impact frame the cannon kicks back 0.06 H and pitches up 10 (recoil, pop 1.2), a burst of 8 smoke cubes (white
`#F2F5F8`, grey `#B8BEC8`) at the muzzle (strike group `Sig`, impact star at the muzzle; nothing flies across the pad);
second beat 0.12 s later `FistR` slaps 0.25 H; recover: the cannon swings back to the rear by 0.45 s. Gloat: the cannon
points straight up and puffs once, flippers pumped.

Portrait: the dome is wide; the head is small (Legendary may go to a sixth). Check the face is over 18% (expected about
28%) and the barrel reads above the dome in the 64 px silhouette.

## 5. Tidal Kraken `z3_t6`: Mythic, tentacled floater (7, NEW, + `FistL2` / `FistR2`), zone 3

**Idea:** the sea's king: a huge teal kraken whose crown is a ring of barnacles, the shark's grin across its face, and
four thick arms that box. **Personality:** the barnacle crown (a real crown shape: tallest in the middle front) and a
four-fist drum roll. **64 px read:** a big dome with a spiky crown, four fists out at two heights, curls below.

| | |
|---|---|
| Cube, height | 0.40; 35 cubes (14 studs) to the crown ring; the middle barnacle to 38 (+0.09 H, inside +0.3 H); floats 0.08 H |
| Footprint | 40 w (fists) x 28 d cubes |
| Triangles | target 13,000 (the barnacles and eight tentacles are the cost: drop the third scatter shade first) |

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Legs` | eight thick tentacles, 4 x 4, from a ring under the mantle, curling outward on the floor in stepped spirals; beach suckers on their undersides, deep-water tips | x -14..14, y -12..16, z 0..9 | (0, 2, 8) | Body |
| `Body` | the mantle, a stepped ball; the crown: seven barnacle cones on the top rim (3 x 3 base stepping to 1 x 1, 3 to 6 tall, an ink 2 x 2 hole on top; the middle front one tallest) with smaller 2 x 2 barnacles between; about 30 Neon aqua spots (2 x 2) over the sides and back | ball centre (0, 2, 20), r 12 (x -12..12, y -10..14, z 8..32); crown z 30..38 | (0, 0, 0) (the middle of the base) | |
| `Head` | the face plate, 3 proud of the mantle front | x -9..9, y -13..-9, z 10..24 | (0, -9, 14) | Body |
| `FistL` / `FistR` (upper arms) | 5 x 5 arms from the mantle's sides out and forward, 8 x 8 x 8 fists, suckers on the palms, 3 Neon spots on each arm's top | fist x 12..20, y -14..-6, z 18..26; arm from (11, -4, 21) | (+-11, -3, 21) | Body |
| `FistL2` / `FistR2` (lower arms) | the same, lower | fist x 12..20, y -15..-7, z 6..14; arm from (10, -4, 12) | (+-10, -3, 12) | Body |

| Part | Colour | Notes |
|---|---|---|
| Teal | `#1F9E9A`, `#188A87`, `#2BB0AA` (3) | apart from Bit Shark's blue, so the two zone-3 big ones never read as one |
| Underside, inner arms | `#8FDCD2` | |
| Suckers | beach `#F3E7B6` | sea colour |
| Tentacle tips | deep water `#2E7FC2` | the zone colour of this creature |
| Barnacles | `#D8CFB0`, `#BDB394`; holes `#3A3E48` | |
| Spots | **Neon** `#22D3C5` (saturated aqua) | about 6 to 8% of outside cubes (cap 15%) |
| Knuckle grid | `#146E6B` | s0.8 |
| Face | eyes **5 x 5** white with an ink pupil 2 x 3 inner lower, a stepped brow 2 thick; **the shark's grin**: a mouth 14 wide x 6 tall, square white teeth top and bottom, the gum row `#C92424` above the top teeth, pink inside | the zone family's mouth (s0.8) |

Aura: Mythic, 12 pink cubes; the pulse is on the aqua spots. Originality: no ship in its arms, no pirate hat, no
single giant eye; the barnacle crown and the boxing arms are ours.

**Motion (floater + 4 fists; trailing part: the `Legs`, heavy: curl lags the body's bob by 0.15 of a cycle).** Guard:
float 0.08 H, the four fists up and alternating (upper pair forward while the lower pair is back, s0.10), `Legs`
curling. Walk: the floater glide, the four fists swinging in opposite pairs. Signature "pummels with its four arms, one
fist after another": wind-up 0.15 s, all four fists draw back (pitch +40, back 0.05 H), the mantle leans back 8, the
aqua spots pulse once; strike: `FistR` lands at 0.21 s (heart breaks, pop 1.2), `FistL2` at 0.27, `FistL` at 0.33 (the
brief's second beat), `FistR2` at 0.39, each out 0.2 H at chest height; recover by 0.45 s. Gloat: drums all four fists
on its own mantle top, two rounds.

Portrait: wide; the face is about 40% of the frame width. Check the upper fists do not cover the eyes at az 24 (batch
A's Roo lesson).

## 6. Waddle Penguin `z4_t1`: Common, squat stomper (2), zone 4

**Idea:** a round, tough little navy penguin with an orange square beak, rosy cheeks and an angry brow, boxing with
flipper fists. **Personality:** a cowlick of three feathers that bounces, and the waddle (its body rolls side to side
with every step). **64 px read:** an egg, a block beak, two stubby flippers with fists, a tuft on top.

| | |
|---|---|
| Cube, height | 0.20; 20 cubes (4 studs) to the cowlick tip; the crown at 18 |
| Footprint | 26 w (fists) x 16 d cubes |
| Triangles | target 5,000 |

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | the egg (a stepped ball) below the face, the white belly on its front; two orange feet 4 w x 6 d | egg centre (0, 1, 9), r 8 (x -8..8, y -7..9, z 1..17) minus `Head`; belly x -5..5, z 2..9; feet x 1..5 (mirror), y -5..1, z 0..2 | (0, 0, 0) | |
| `Head` (frog-style: the head is the top of the body) | the egg's cubes above z 9 in front of y 2, with the face mask and the beak: a white mask x -6..6, z 9..17 on the front; the navy cap above it, snow-dusted | z 9..18, y -8..2; beak x -2..2, y -11..-8: upper z 11..13, open gap z 10..11 (pink inside), lower z 9..10 | (0, 2, 12) (the back of the jaw) | Body |
| `Sig` (the cowlick) | three navy feather cubes, 2 x 2 at the base, stepping up and curling forward | from (0, -1, 18) to (0, -3, 20) | (0, -1, 18) | Head |
| `FistL` / `FistR` | navy flippers 2 thick x 4 deep, down and forward from the shoulders, ending in 5 x 5 x 5 fists with Frost Byte's blue knuckle row | fist x 8..13, y -9..-4, z 4..9; flipper from (8, -1, 13) | (+-8, -1, 13) | Body |

| Part | Colour | Notes |
|---|---|---|
| Navy | `#2A3A66`, `#243358`, `#31437A` (3) | far darker than plate blue `#1F6FD6` |
| Belly, mask | snow `#F1F6FB` (zone 4, exact) | the zone colour of this creature |
| Snow dust on the cap | `#F1F6FB` 1 in 2 on the top layer | s0.8 |
| Beak, feet | `#F2A03D`, `#D98A2E` | well away from alarm orange `#FF6A00` |
| Cheeks | pink `#F197BA`, 2 x 1 under each eye | |
| Knuckles | `#4FA8E8` (Frost Byte's) | s0.8 |
| Face | eyes 3 x 3 white at x +-(1..4), z 13..16 on the mask with a 1-cube navy ring on their outer and lower sides (white on white, as Bop Bunny's), ink pupils, stepped ink brow at z 16..17 dropping to the middle; the beak is the mouth | |

Glow: none. Originality: a round coloured penguin with a white belly is close to a well-known online game's penguins;
ours keeps apart with the angry brow and blushing cheeks together, the open square beak, the cowlick, the frost-blue
boxing knuckles, and no clothes or props of any kind.

**Motion (squat; trailing part: the cowlick `Sig`, flicks +-15 degrees of pitch, lag 0.12).** Guard: the squat's, a
small hop each ring. Walk: **the waddle**: the beetle's walk with the yaw replaced by a roll, `Body` rolling +-10
degrees on each foot contact, the head counter-rolling 4, flippers swinging +-18 opposite, the cowlick flicking.
Signature "belly-slides into the player and slaps with a flipper fist": wind-up 0.15 s, a small hop and the body tips
forward 50 degrees onto its belly, flippers swept back; strike: it slides one step forward on its belly in 0.06 s, the
body lifted by its radius x sin 50 so its front never goes under the pad (the beetle's leap lesson), the head lands
first at the player's shins (strike group `Head`, impact star at the crown); second beat 0.12 s later it pops upright
and `FistR` slaps 0.25 H (pop 1.2). Gloat: both flippers flapped twice fast, the cowlick flicks.

Portrait: round; the face is about 50% of the frame width. Fine.

## 7. Tusk Walrus `z4_t2`: Uncommon, squat stomper (2), zone 4

**Idea:** a heavy grey-brown walrus, an old strongman with a huge handlebar moustache and two long white tusks.
**Personality:** the moustache: two puffs whose ends curl up (a handlebar), twitching as it moves. **64 px read:** a
lump with a round head, two long thin white lines hanging below the face, flat flipper-fists.

| | |
|---|---|
| Cube, height | 0.22; 24 cubes (5.28 studs) to the head's top |
| Footprint | 30 w (fists) x 21 d cubes |
| Triangles | target 6,500 |

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | a blob, widest at the bottom (x -8..8 at z 0..6, -7..7 to z 12, -6..6 to z 16), two blubber folds (darker rows) across the front at z 5 and z 10; two rear flippers fanned behind | x -8..8, y -6..10, z 0..16; rear flippers x 2..7 (mirror), y 10..15, z 0..2 | (0, 0, 0) | |
| `Head` | a round head on the front top, snow-dusted crown; the mouth below the moustache, between the tusks | x -7..7, y -9..3, z 12..24 | (0, -2, 14) | Body |
| `Sig` (moustache and tusks) | the moustache: two puffs 6 w x 3 d x 4 t each side of the centre, their outer ends curled up one cube (handlebar), bristle dots every second cube; the tusks: 2 x 2 from under the moustache straight down, the bottom two cubes stepping one in and one forward | puffs x -6..6, y -12..-9, z 14..18, curls x +-(6..7), z 17..19; tusks x 2..4 (mirror), y -11..-9, z 3..14 | (0, -9, 16) (the upper lip) | Head |
| `FistL` / `FistR` (front flippers) | a flipper arm 2 thick from the body's sides, a flipper-fist 7 w x 7 d x 6 t, Frost Byte's blue knuckle row | fist x 8..15, y -11..-4, z 3..9; arm from (8, -2, 10) | (+-8, -2, 10) | Body |

| Part | Colour | Notes |
|---|---|---|
| Hide | `#9A7F6E`, `#8A6F5F`, `#A88D7B` (3) | grey-brown |
| Folds, flippers | `#7E6455`, `#6E5848` | |
| Moustache | `#C9B49A`, bristles `#5A4638` | |
| Tusks | white `#F2F5F8`, ivory tips `#E8E2D0` | |
| Snow dust on the crown | `#F1F6FB` (zone 4 snow, exact) | the zone colour of this creature |
| Knuckles | `#4FA8E8` | s0.8 |
| Face | eyes 3 x 3 at x +-(2..5), z 19..22, ink pupils, stepped brow at z 22..23 dropping to the middle; mouth x -3..3, z 12..14 between the tusks: square teeth, pink inside | |

Glow: none. Originality: no fisherman's cap, no fish; the handlebar moustache and boxing flippers are ours.

**Motion (squat; trailing part: the moustache and tusks `Sig`, pitch +-5 degrees, lag 0.12, so the moustache twitches
on every step).** Guard: the squat's, heavy; the body squashes to 0.95 on each landing (blubber). Walk: the beetle's,
slow and heavy, a 0.95 squash on each contact. Signature "rears up and drops tusks first": wind-up 0.15 s, the body
pitches back 20 and stretches (0.9 wide, 1.1 tall), the head tips up, the tusks swing forward; strike: it crashes
forward a half step in 0.06 s, the body pitching 25 forward and squashing to 0.88 tall, `Sig` pitches a further 25 down
so the tusk tips land in front at the player's chest (strike group `Sig`, impact star at the tips); second beat 0.12 s
later `FistR` slaps 0.25 H. Gloat: the moustache wiggles +-8 twice, flippers clap together.

Portrait: the face and moustache are about 45% of the width; check the tusks read as two white lines in the 64 px
silhouette (they are inside the outline from the front: if they vanish, CR-M2 widens them to 3 x 2).

## 8. Flurry Fox `z4_t3`: Rare, tailed striker (3), zone 4. **Shares the scorpion's rig**

**Idea:** a sly white arctic fox crouched low like a boxer, its brush of a tail bigger than its whole head, tipped pale
blue. **Personality:** narrow sly eyes and a lopsided smirk. **64 px read:** the scorpion's low body and raised tail,
but two pointed ears and a huge round brush curling over the back.

| | |
|---|---|
| Cube, height | 0.26; 26 cubes (6.76 studs) to the top of the brush |
| Footprint | 24 w x 30 d cubes |
| Triangles | target 8,000 |

Pivots are the scorpion's scaled by 26/28, as Prickle Gecko's (within 0.02 H of the `z2_t2` Geo row, so CR-S2 uses
that row):

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | a low body on folded haunches, the hind paws in front of them; a fluffy chest ruff one cube proud at the front, its lower edge jagged (hem only) | x -6..6, y -4..9, z 2..11; haunches x 4..7 (mirror), y 3..9, z 0..6; paws y 0..4, z 0..2 | (0, 0, 0) | |
| `Head` | a fox head with a pointed muzzle 6 wide; two pointed stepped ears (4, 3, 2, 1 wide upward, 2 deep); jagged cheek ruffs 1 proud at the sides | head x -6..6, y -12..-3, z 7..15; muzzle x -3..3, y -15..-12, z 6..10; ears x 2..6 (mirror), z 15..20 | (0, -1, 9) | Body |
| `FistL` / `FistR` | the front legs raised in guard like the gecko's: a 3 x 3 white leg and a paw-fist 6 x 6 x 5 with Frost Byte-blue toe pads (4 small cubes on the top row and a 2 x 2 pad) on its front | fist x 6..12, y -12..-6, z 6..11; leg from (5, -2, 8) | (+-5, -1, 8) | Body |
| `TailA` | the tail root, 6 x 6, fluffy (jagged sides only), from the rump up and back | from (0, 9, 6) to (0, 14, 16) | (0, 7, 10) | Body |
| `TailB` | **the brush**: a stepped plume 10 w x 10 d x 10 t, bigger than the head, curling forward over the back; its top front end (the last 4 cubes of its length) pale blue | x -5..5, y 4..14, z 16..26 | (0, 12, 19) | TailA |

| Part | Colour | Notes |
|---|---|---|
| Fur | `#F2F2FA`, `#DAD7EE` (Frost Byte's w1, w2), `#E8E9F4` (3); the lower third of the body and legs `#DAD7EE` | the zone boss's own fur cells (s0.8, reads on snow) |
| Shadows, inner ears, eye rings | `#BDB8DE` (Frost Byte's w3) | |
| Brush tip | ice `#9FD8F5` (zone 4 ice, exact: the brief's "pale blue"), `#BDE6FA` | the zone colour of this creature; matte |
| Toe pads | `#4FA8E8` | s0.8 |
| Face | **narrow eyes (named exception): 4 wide x 2 tall** white at x +-(1..5), z 11..13, an ink pupil 1 x 2 on the inner side, a lavender ring under each; a hard stepped brow sloping down to the middle; mouth on the muzzle front x -3..3, z 6..9, **lopsided**: its right end (-x) one cube higher (the smirk), square teeth on top, pink inside; no nose | |

Glow: none (a few Neon cubes would be allowed in the tip; the brief says pale blue, not glowing). Originality: a white
ice-fox monster is known (several tails, a curled tuft on its head); ours has one tail, no head tuft, narrow sly eyes,
and boxes with its paws.

**Motion (the scorpion's own set and Geo row, unchanged; trailing part: the tail, exactly as the scorpion's).** Guard
and walk: the scorpion's. Signature "twirls and swats with its fluffy tail in a puff of snow cubes": the gecko's spin
(`sig/z2_t3.lua` with its own values) plus a hop: wind-up 0.15 s, the body dips, the tail drops behind, the body turns
60 degrees away; strike: a hop of 0.05 H as it spins 360 + 60 degrees of yaw in 0.18 s so the brush sweeps round and
lands at the player's chest on the impact frame (impact star at the brush, a burst of 6 snow cubes, white and ice
blue); second beat `FistR` jabs 0.25 H 0.12 s later. Gloat: sits back, the brush curls round its front, the head tilts
10 degrees (the smirk).

Portrait: the brush is bigger than the head; check the face is still over 18% (expected about 30%) and the ears show
above the head in the 64 px silhouette (batch A's gecko was weak at 64 px: the ears and brush are what fix it here).

## 9. Glacier Mammoth `z4_t5`: Legendary, biped bruiser (1, legged), zone 4

**Idea:** a huge shaggy blue-grey mammoth standing on two legs, a fringe of hair over its eyes, its trunk curled up at
the tip like a third fist, and two great curved tusks of glowing ice. **Personality:** it glares out from under its
fringe. **64 px read:** a massive upright body, a domed head, two big U-curved tusks in front, two fists.

| | |
|---|---|
| Cube, height | 0.30; 36 cubes (10.8 studs) to the top knot |
| Footprint | 36 w (fists) x 24 d (with the tusks) cubes |
| Triangles | target 11,000 (shaggy hems only: lesson 2) |

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | a barrel torso; a hair skirt round the hips, its lower edge ragged (every other column 1 to 2 cubes longer, to z 9); snow dust across the shoulders | x -10..10, y -7..7, z 11..28; skirt to z 9 | (0, 0, 0) | |
| `LegL` / `LegR` | pillar legs, a ragged hair cuff at the top, round feet 8 x 9 with three cream toenail cubes on the front | leg x 2..8 (mirror), y -3..3, z 2..11; foot x 1..9, y -5..4, z 0..2 | (+-5, 0, 11) | Body |
| `Head` | a domed head with a ragged 3-cube top knot; **the fringe**: a hair band 2 deep across the forehead, its stepped lower edge dropping to the middle just over the eyes (it is the angry brow); flat ragged ears 2 x 6 x 6 at the sides; the trunk, 4 x 4, from the face centre down to z 20 then curling forward and up to a 4 x 4 tip (a J, like a raised fist); the mouth split by the trunk: teeth and pink showing either side | head x -7..7, y -10..3, z 26..35; knot x -2..2, z 35..36; fringe y -12..-10, z 30..34; ears x +-(7..9), y -4..2, z 27..33; trunk from (0, -11, 30) down to (0, -12, 20), tip at (0, -16, 23); mouth x -5..5, y -11..-10, z 23..26 | (0, -2, 27) | Body |
| `Sig` (the tusks) | from the mouth corners, 3 x 3 narrowing to 2 x 2, each curving down, forward, then out and up to the tip: a big stepped U; matte deep-ice rings at the root, the rest Neon | from (+-4, -11, 24) down to (+-5, -15, 17), tips at (+-8, -20, 23) | (0, -10, 24) | Head |
| `FistL` / `FistR` | a shaggy 5 x 5 upper arm, a ragged hair cuff, a dark fist 8 x 8 x 8 with Frost Byte's blue knuckle row | fist x 10..18, y -8..0, z 13..21; arm from (11, 0, 26) | (+-11, 0, 26) | Body |

| Part | Colour | Notes |
|---|---|---|
| Hair | `#6F7FA3` (zone 4 rock, exact), `#5F6E92`, `#8090B2` (3) | the zone colour of this creature; blue-grey |
| Fringe, top knot | `#55628A` | darker, so the eyes under it read |
| Face, trunk skin | `#4E5A7A` | |
| Snow dust | `#F1F6FB` | s0.8 |
| Toenails | `#E8E2D0` | |
| Fists | `#3E4866`, knuckles `#4FA8E8` | s0.8 |
| Tusks | **Neon** `#5AA9E0` (zone 4 deep ice, exact) with matte ice `#9FD8F5` rings at the root (TEAM CALL M6-CA2-3) | about 5% of outside cubes (cap 10%); solid, never see-through (style guide s5 note) |
| Face | eyes 3 x 3 white with ink pupils at x +-(2..5), z 27..30, just under the fringe; the fringe's stepped edge is the brow; mouth as above, square teeth, pink inside | |

**TEAM CALL M6-CA2-3, the tusk Neon.** The guide says a named zone material uses the zone's exact hex, and "ice" is
`#9FD8F5`; but a pale Neon renders white (lesson 4), so white tusks would lose "bright ice-blue". The tusks glow in the
zone's other ice hex, deep ice `#5AA9E0`, and the pale ice `#9FD8F5` rings at the root show the material. Both are
zone 4 hexes. Reversible: if LK finds them too dark, `#7FC4F0`.

Aura: Legendary, 6 orange cubes. Originality: a known shaggy tusked ice monster is brown and on four legs, and a known
film mammoth is brown; ours is blue-grey, upright, boxes, and its tusks glow.

**Motion (biped + legs, Timber Bear's `legged` set; trailing part: the tusks `Sig`, heavy: sway +-4 degrees, lag 0.15,
as the stag's antlers).** Guard: fists up, a slow heavy bounce, the trunk tip curled up. Walk: the compass walk with
legs (feet planted by the lowest corner, M6-MO-FIX-1), heavy; the tusks sway and lag. Signature "sweeps its glowing ice
tusks across the player": wind-up 0.15 s, the body yaws 45 degrees to its right, the head turns 20 further and lifts
10, the tusks Neon-pulse once; strike: it yaws back through to 25 degrees the other way with a half step in, in 0.06 s,
the head pitching 20 down so the tusks sweep across at chest height (strike group `Sig`, impact star at the curve of the
left tusk, pop 1.2), 4 ice cubes burst; second beat 0.12 s later `FistR` hammers down. Gloat: rears back, trunk up (head
pitch +15), fists pumped.

Portrait: the tusks reach forward toward the camera; check they do not cover the mouth (the face share expected about
32%) and both fists are inside the frame.

## 10. Aurora Owl `z4_t6`: Mythic, flyer (6), zone 4

**Idea:** a giant snowy owl, stern as a headmaster, whose wing-tip feathers ripple through the colours of the aurora.
**Personality:** the owl's head swivel: in its idle and gloat the head snaps round to look behind it, holds, and snaps
back; and the stern V brow. **64 px read:** a huge round body, a squarish head with two small ear tufts, two big folded
wings, two fists out front.

| | |
|---|---|
| Cube, height | 0.40; 35 cubes (14 studs) to the ear tufts; hovers 0.1 H |
| Footprint | 36 w (fists) x 22 d cubes |
| Triangles | target 13,000 |

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | a round stout body (a stepped ball), sparse slate chevron bars across the chest every third row (a snowy owl's), feathered legs 4 x 4 to the floor with three dark talon cubes forward each | ball centre (0, 2, 13), r 11 (x -11..11, y -9..13, z 2..24); legs x 2..6 (mirror), y -3..1, z 0..3 | (0, 0, 0) | |
| `Head` | a big round-cornered head; a flat facial disc 1 proud on its front, a shade lighter; two small stepped ear tufts on the top corners; the beak: 4 wide, pointing down between the eyes, open with pink inside | head x -10..10, y -9..7, z 22..33; disc x -8..8, y -10..-9, z 23..32; tufts x +-(6..9), y -2..1, z 33..35; beak x -2..2, y -13..-10, z 23..27 (upper z 25..27, gap z 24..25, lower z 23..24) | (0, -1, 23) | Body |
| `WingL` / `WingR` | the great wings folded half open at the sides, angled out 15 degrees: layered feather rows, white with slate bars; **the feather tips** (the bottom 2 rows and the back 2 columns) are Neon, split into **three bands per wing** (inner, middle, outer), each its own welded Neon piece | x 10..13 (mirror), y -2..10, z 8..25 | (+-10, 4, 24) | Body |
| `FistL` / `FistR` | the wing's wrist as an arm: a white feathered 4 x 4 arm forward, a fist 8 x 8 x 8, white with a slate knuckle bar and Frost Byte's blue knuckle caps | fist x 10..18, y -13..-5, z 10..18; arm from (10, -2, 20) | (+-10, -2, 20) | Body |

| Part | Colour | Notes |
|---|---|---|
| Plumage | snow `#F1F6FB` (zone 4, exact), `#E4EAF2`, `#F8FAFC` (3); the lower third `#E4EAF2` | the zone colour of this creature; reads on snow by the bars and the darker lower third (s0.8) |
| Bars, brow | `#6F7FA3` (zone 4 rock), `#55628A` | |
| Facial disc | `#F8FAFC` | |
| Beak, talons | `#3E4866` | |
| Knuckle caps | `#4FA8E8` | s0.8 |
| Feather tips | **Neon**, stepping green `#2EE88A`, pink `#FF4FC8`, violet `#B58CFF` (zone 4 aurora, exact) every 2 s (style guide s5 note); the three bands of a wing step 0.67 s apart, so the colour rolls across the wing | about 9% of outside cubes (cap 15%); untextured pieces coloured by `MeshPart.Color` (s0.11) |
| Face | eyes **5 x 5 (named exception: an owl)**: a white rim, a 3 x 3 yellow iris `#F1D417` (face kit yellow), an ink pupil 2 x 2 at the inner lower corner of the iris; the stern brow: a slate V 2 thick from the outer top corners down to the middle above the beak; the beak is the mouth | |

Aura: Mythic, 12 pink cubes; the pulse is on the feather tips (all three bands brighten together). Originality: no
glasses, no mortarboard, no letters or scrolls; a real snowy owl, with the boxing wing-fists and aurora tips as ours.

**Motion (flyer, Bumble Brute's set; trailing part: the wings, which beat slower than the bee's: two snapped poses
every 0.2 s, a Mythic's weight).** Guard: hover 0.1 H, wings beating, a 0.02 H bob. Idle and gloat: **the head
swivel**: `Head` yaws 90 degrees in one 0.06 s snap, holds 0.5 s, snaps to -90, holds, snaps back (a pad move, s5's
"pad extras"); the gloat swivels a full 180 and back. Walk: the flyer's. Signature "spreads its colour-shifting wings
and buffets the player": wind-up 0.15 s, it rises 0.1 H, the wings spread wide and up (roll +-80), all six tip bands
jump to the same colour (one Neon pulse), the fists draw back; strike: a dive of a step down and forward, the wings
sweep forward and in, both fists buffet the player's chest together on the impact frame (pop 1.2), a gust of 8 snow
cubes (white, ice `#9FD8F5`) between the fists; second beat 0.12 s later `FistR`. Defeat: the wings stop, it drops onto
its back (the flyer's `lie`).

**For CR-S2 and BossFx (the colour step):** six `Wing<L|R>_Neon<1..3>` pieces, welded to their wing; BossFx steps each
piece's `Color` green, pink, violet on a 2 s cycle, band n offset by n x 0.67 s; a hard step, not a tween (the stepped
motion rule). The three colours are skin values (`Skins/brickbrawl/Effects.lua`, `creatureFx.z4_t6.aurora`), never
literals in code.

Portrait: the wings make it wide; the head is about 45% of the frame width. The portrait renders the bands in their
modelled colours (green inner, pink middle, violet outer), so the still shows all three.

## 11. The Never list, checked (style guide s8 and s5)
| Rule | Batch B |
|---|---|
| Cubes only, no studs, no curves, matte | every sheet: stepped cubes; spirals, tusks, domes and the barrel are stepped |
| A boss built as one part per cube | no: one mesh per group |
| Solid-Neon head or face; Neon face | none: Neon only on the turtle's fuse, the kraken's spots, the mammoth's tusks and the owl's feather tips |
| An aura below Legendary | none |
| A zone colour copying Huss red, alarm orange, shield cyan | none: reds are sail red `#C8443A` and its shades; oranges `#F2A03D`; aquas `#22D3C5` and teals |
| Resembles a known character or another game's | checked per sheet; the closest risks named with what keeps them apart: Tangle Squid, Cannon Turtle, Waddle Penguin, Flurry Fox, Glacier Mammoth |
| A costume the brief does not name | none: no hats, patches, scarves or props; the parrot's pirate look is its squint and crest, the turtle's is the brief's own cannon and planks |
| Bending meshes, slow motion, leaving the pad, camera takeover, projectiles | none: rigid group turns; the cannon's smoke is a burst at the muzzle; the penguin's slide and the fox's hop stay on the pad |
| Letters or numbers on a model | none |
| Glow over the tier cap | all under: turtle 0.3%, kraken 6 to 8% (15), mammoth about 5% (10), owl about 9% (15) |

## 12. What this changes for other tasks (patches wanted, not made)
- **CR-S2 (animator-vfx):** a new body type 7, `floater.lua` (s0.10), in `Moves/init.lua` `BODY_TYPE_MODULES`; groups
  `Legs`, `FistL2`, `FistR2` in `Moves.GROUPS`; the floater's hover check in `MovesM6`-style checks (lowest point 0.06
  to 0.10 H above the floor); a `trail` for a flyer's `Sig` (the parrot's tail); the owl's swivel pad move; four squat
  sig files with walk overlays (the crab's sideways yaw, the penguin's roll); the turtle's cannon on its own pivot; Geo
  rows from the measured pivots (the fox uses `z2_t2`'s).
- **`Shared/Ids.lua`** `GROUPS_M6` gains `Legs`, `FistL2`, `FistR2` (structure, its owner's line).
- **CR-S2 / `Skins/brickbrawl/Models.lua`:** rows with `bodyType` 7 for `z3_t4`, `z3_t6`; the owl's six Neon pieces
  listed so `SetupBosses` welds them and leaves them untextured.
- **`Skins/brickbrawl/Effects.lua`** (its owner): `creatureFx.z4_t6.aurora = { green, pink, violet }` as tokens; BossFx
  reads them (a data row and a stepped colour loop on the tagged pieces).
- **CR-M2 (modeler):** `m6b-atlas.png` + `m6b_atlas_cells.json` (s0.11); `m6b_specs.py` / `build_m6b.py` as batch A's,
  output in `assets-src/models/m6/b/` and `assets-src/renders/m6/b/` with `m6b_render_sheet.png` (ten creatures, 64 px
  silhouettes under each).

## 13. For the manager's playtest (stills can't judge these)
Does the crab's sideways scuttle read as a crab, and the penguin's waddle as a penguin? Do the two floaters read as
floating (Tangle Squid's knot and floppy tip, the kraken's four-fist drum roll)? Does the cannon's swing round and puff
feel like a cannon without anything flying at you? Does the owl's head swivel and the aurora rolling across its wings
make it feel like the zone's Mythic? Are the white creatures (fox, owl) easy to see on the snow?
