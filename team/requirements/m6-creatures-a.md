# M6 creature looks, batch A: zones 1 and 2, and the day-7 special (art-director, 2026-11-29)

Task M6-CR-A1, for modeler-3d M6-CR-M1 (block-out data, models, renders), animator-vfx M6-MO-1 (walks, moves,
signatures) and M6-CR-S1 (in the game), and M6-LK-M6 (look review). Format and depth as the accepted M5 sheet
(`requirements/m5-bag-boss-look.md`).

The manager's words behind it: N11 ("I had a rare rush zone in 1 [...] there was no image there", the Bloom Stag
card in `verification/m6-manager-playtest/rare-rush-no-image`), N14 ("the animations of the scorpions are amazing
especially the walking one... wow"), N7 ("the day 7 boss should be something unique and crazy"). Spec sources in
order: the brief's creature and body-type tables (`pack/brief.md`, Content), the style guide section 5
(`pack/style-guide.md`: creature rule, glow, tier table, fight animation, what the modeler delivers, Never), the six
approved builds (`tools/blender/bosses/*.json`, `assets-src/models/*.groups.json`), `requirements/m6-design.md` s1
(Champ Roo). No images were generated for this sheet (the mockup task holds the credits); no Studio, no code.

Batch A: **Bop Bunny, Bumble Brute, Headbutt Ram, Timber Bear, Bloom Stag** (zone 1), **Roll Beetle, Prickle Gecko,
Thump Camel, Dune Cobra, Sun Sphinx** (zone 2), and **Champ Roo** (`sp_champ`, the day-7 special).

## 0. Rules for the whole batch

### 0.1 Coordinates and data (as `tools/blender/bosses/*.json`)
Cube indices. x across, centred (+x is the `FistL` side; `mirror` paints x -> -x-1 with `mirror_group`); y depth,
**front = -y**; z up, feet at z = 0. Ranges below are half-open `[a, b)` as `box` fills: "x -5..5" is 10 cubes.
Pivots are cube coordinates like the JSON `groups` block. The modeler may refine cube by cube inside each sheet:
**silhouette, colours, group names, nesting and pivots (to within 0.03 H) are fixed.** Pivots in fractions of H for
`Moves/_geo.lua` = pivot cubes x cube size / tier height (Roblox axes: -x, z, y).

### 0.2 Cube size and height per tier (TEAM CALL M6-CA1-1)
Same density as the six, because the 30 stand beside them in every zone, spin and card (style guide s5: "the other
30 follow the same design language: the cube size and density"). H is the tier height of `Skins/*/Models.lua`
(4 / 5.3 / 6.8 / 8.3 / 10.9 / 14), measured from the feet to the top of the silhouette. Ears and antennae count in H;
antlers, a detached disc and horns above the crown may rise up to **+0.3 H** above it (Star Golem's halo is the
precedent: 35 cubes plus the halo to 41).

| Tier | H studs | Cube | Cubes to the top | The built boss of the tier (cube, cubes) |
|---|---|---|---|---|
| Common | 4 | 0.20 | 20 | Chomp Frog 0.20, 20 |
| Uncommon | 5.3 | 0.22 | 24 | Snap Scorpion 0.19, 28 (low body, tail up) |
| Rare | 6.8 | 0.26 | 26 | Bit Shark 0.22, about 31 |
| Epic | 8.3 | 0.26 | 32 | Frost Byte 0.26, 32 |
| Legendary | 10.9 | 0.30 | 36 | Ember Drake 0.28, 39 |
| Mythic | 14 | 0.40 | 35 | Star Golem 0.40, 35 (+ halo) |

The Uncommon and Legendary cubes are a little bigger than their built boss (0.22 v 0.19, 0.30 v 0.28): 10 to 15%
fewer faces, invisible beside them at play distance.

### 0.3 Triangle budget (TEAM CALL M6-CA1-2; it changes a plan and gate line, see section 13)
The plan and gate K18 say "<= 2k triangles" per creature. **That cannot hold at the approved density.** Measured:
the six are 6,584 / 9,636 / 11,228 / 10,316 / 17,964 / 14,020 triangles (atlas route, hidden faces already removed),
and the builder's greedy-merge count only takes 30 to 40% off (4,662 to 10,798), because the cube-by-cube scatter
blocks merges. 2k is what the bag boss reached at 15 cubes tall with chunky 0.27 cubes; a Mythic at 2k would be
about 15 cubes tall at 0.9-stud cubes and would look like another game beside Star Golem. The style guide decides
this case ("if they do not fit, the picture wins and the performance-optimizer measures a raised budget", s5) and
the promoted pattern `approved-look-wins-over-budget-report-the-cost.md` says the same. So, per creature:

| Tier | Target (atlas route, seams included) | Hard cap (the tier's built boss) |
|---|---|---|
| Common | 5,000 | 6,600 |
| Uncommon | 6,500 | 9,600 |
| Rare | 8,000 | 11,200 |
| Epic | 9,500 | 10,300 |
| Legendary (and Champ Roo) | 11,000 | 18,000 |
| Mythic | 13,000 | 14,000 |

Over target: drop the third scatter shade on the biggest faces first, then interior detail, never the silhouette,
face or fists. What protects the phone is the placed-boss LOD that already exists (`Controllers/PlacedLod`: full
models only on the own plot and the 8 nearest within 70 studs; body groups only to 130; a block beyond) and the
300k-in-view budget PERF-F measures with all 36. Lever if PERF-F fails: the LOD counts, not the models.

### 0.4 The face kit (shared atlas cells with the six)
white `#F2F5F8`, ink `#14151C`, mouth inside `#6E1E2E`, pink `#F197BA`, yellow `#F1D417`, cream `#ECCF97`.
Eyes at least 3 x 3 white with an ink pupil 1 wide x 2 tall on the inner lower side (exceptions named per creature);
a stepped ink brow 1 cube proud, dropping one cube toward the middle (angry); an open mouth with square white teeth
and the pink-on-mouth-colour inside; no nose unless the brief names one (only Bop Bunny). Face flat on the front of
the head and the biggest thing on it. Never Neon on a face except the eyes the brief says glow (Timber Bear).

### 0.5 Moving groups, legs, and the trailing part (TEAM CALLs M6-CA1-3 and M6-CA1-4)
- Groups per body type as style guide s5 "What the modeler delivers", one mesh per group, Neon cubes as separate
  parts welded to their group.
- **Bipeds and chargers get `LegL` / `LegR`** (pivot at the hip). `Moves/init.lua` already lists them as optional
  groups and `biped.lua` loads their keys "if a later boss has them". Reason: the gate's real-play row samples feet
  at render for sliding (MO-1), and a tall upright body with fused legs slides visibly (the M3 playtest question was
  exactly "biped and golem especially"). Squat, tailed, swayer and flyer keep their legs in `Body`, as the scorpion
  does: small many-legged bodies read as walking from the sway and bob alone.
- **Why the scorpion's walk works** (`Moves/tailed.lua` `S.walk`, read for this sheet): two bobs a cycle (0.02 H)
  on the foot contacts, the body yaws +-6 degrees, the head counter-bobs and leans 6 forward, the claws swing +-18
  opposite each other, and the tail sways against the body with `TailB` **lagging 0.12 of a cycle**, lifting 4
  degrees at each contact. The lag on the end part is what makes it alive. So every creature below names one
  **trailing part** that MO-1 drives the same way (sways against the body, lags 0.1 to 0.15 of a cycle, settles
  after a stop with two decaying swings). It is always its own group, so it costs no new mesh rule.

### 0.6 Portrait framing (every creature, one script)
`tools/blender/render_portraits.py` unchanged: az 24, el 10, orthographic, the bbox of all groups x 1.10, square,
transparent, 512 (and 256), plus the 128 icon; guard pose, nothing hovering (a flyer renders at its rest height).
Acceptance at 512 per creature: the face is at least 18% of the frame width and both fists are inside the frame. A
creature that fails it is listed in `verification/m6-cr-m1-models.md` with the measured share, and the fix is its
pose (fists forward, antlers drawn in a little), never a crop or a second angle. Also a 64 px black silhouette per
creature (the creature rule's test) on the M1 render sheet.

### 0.7 Auras (tiers 5 and 6, existing `BossFx`)
Legendary (Timber Bear, Dune Cobra): 6 small cubes in `#FF9F1A` drifting slowly. Mythic (Bloom Stag, Sun Sphinx):
12 cubes in `#FF3D7F` and a slow pulse on the element glow (the stag's flowers, the sphinx's disc). Nothing below
Legendary. Champ Roo has its own aura (section 11).

### 0.8 Rig families (which share a rig)
"Share" means the same group list, nesting and body-type move set: no new move file; at most one `_geo.lua` data row.

| Family | Creatures | Reference | New in MO-1 |
|---|---|---|---|
| **Scorpion (tailed, type 3)** | Prickle Gecko | `z2_t2`: the gecko's pivots are the scorpion's within 0.02 H, so **it uses the scorpion's Geo row and walk as they are** | its signature only |
| Squat (type 2) | Roll Beetle | `z1_t1` set; walk borrowed from the scorpion (s6) | the beetle's walk overlay, signature |
| Biped + legs + Sig (type 1) | Bop Bunny, Timber Bear, Bloom Stag, Thump Camel | `z4_t4` set + `LegL/LegR` keys | leg keys (one walk for all four), Sig nest: on `Head` (bunny ear, stag antlers) or on `Body` (bear leaves, camel humps); 4 Geo rows |
| Charger quadruped (type 4) | Headbutt Ram, Sun Sphinx | new: the ram is the type's reference | the whole set (the brief's charger), front legs are `FistL/FistR`, hind legs `LegL/LegR`; Sig (disc) on `Head` for the sphinx |
| Swayer (type 5) | Dune Cobra | `z3_t3` / `z1_t0` set | Geo row; Sig (hood) rides `Upper` |
| Flyer (type 6) | Bumble Brute | new: the bee is the type's reference for batch B (Plunder Parrot) and C (Ash Bat, Aurora Owl) | the whole set |
| Boxer (special) | Champ Roo | new, idle only (`m6-design.md` s1.2) | idle, cheer, joey jab |

### 0.9 Atlas (TEAM CALL M6-CA1-5)
Batch A adds about 70 colours (the face kit and a few of the six's cells are reused: tan `#D9B47A`/`#B98F58`,
brown `#8A5A33`, gold `#F0B429`/`#D99A1C`, star `#FFD83A`). `boss-atlas.png` has 14 free cells. So batch A gets its
own atlas and registry as M5 did (`m6a-atlas.png` + `tools/blender/m6a_atlas_cells.json`, append-only), 512 x 512
with 32 px cells if the builder takes a size argument, else 256 x 256 with the scatter shades marked (3) below
dropped. Modeler's pick, logged.

### 0.10 Build order
1. **Bloom Stag** (the manager saw its empty card), 2. **Headbutt Ram** (the Starter Pack's boss: shown on a paid
product), 3. **Champ Roo** (the day-7 card shows it all week), 4. Prickle Gecko (the scorpion rig: fastest proof
that the pipeline still holds), then Bop Bunny, Roll Beetle, Bumble Brute, Timber Bear, Thump Camel, Dune Cobra,
Sun Sphinx.

---

## 1. Bop Bunny `z1_t2`: Uncommon, biped bruiser (1), zone 1

**Idea:** a stocky little boxer rabbit in hand wraps, one ear up, one ear folded over. **64 px read:** a pear body,
two big fists held at the chin, one tall ear and one bent ear.

| | |
|---|---|
| Cube, height | 0.22; 24 cubes (5.28 studs) to the tip of the upright ear; crown of the head at 18 |
| Footprint | 20 w (fists) x 12 d (feet) cubes = 4.4 x 2.6 studs |
| Triangles | target 6,500 |

| Group | What | Extent (cubes) | Pivot | Rides |
|---|---|---|---|---|
| `Body` | pear torso, wider at the bottom (11 wide at z 5, 9 at z 10), white belly patch on the front | x -5..5, y -3..4, z 5..11 | (0, 0, 0) | |
| `LegL` / `LegR` | short thick legs and big feet that stick forward | leg x 1..5, y -2..2, z 1..5; foot x 1..5, y -5..3, z 0..2 | (+-3, 0, 5) | Body |
| `Head` | round-cornered block, cheeks 1 cube proud each side (z 12..14), upright ear on the -x side | head x -5..5, y -4..4, z 11..18; ear x -4..-1, y 0..2, z 18..24 | (0, 0, 11) | Body |
| `Sig` | the bent ear: rises with the head to z 21 (in `Head`), then the top 3 cubes fold out over the +x side and hang down to z 18 | root x 1..4, y 0..2, z 18..21 (in `Head`); folded part from (3, 1, 21) out to x 7, down to z 18 | (3, 1, 21) | Head |
| `FistL` / `FistR` | 6 x 6 x 6 fists in boxer guard in front of the chin; 3 x 3 arms from the shoulder | fist x 3..9, y -9..-3, z 10..16 (mirror); arm from (5, 0, 12) | (+-5, 0, 12) | Body |

| Part | Colour | Notes |
|---|---|---|
| Fur | `#F2EEE6`, `#E3DED3`, `#D4CDBF` (3), scattered 3:2:1 | warm white, so the face white still reads |
| Belly, muzzle | `#F8F6F1` | plain, no scatter |
| Eye ring | `#CFCAC0` | one cube outside the eye white on the outer and lower sides, so white eyes read on white fur |
| Ear insides | pink `#F197BA` | one column on the front of each ear |
| Nose | `#FF7FB6` (zone 1 accent) | the single cube the brief names, at (0, -5, 13) |
| Hand wraps | `#8FD13B` (zone 1 second ground) | two 1-cube bands round each fist: knuckles and wrist. The zone colour of this creature |
| Face | eyes 3 x 3 at z 14..17 (x -4..-1 and 1..4); brow at z 17; mouth z 11..13, 4 wide open, pink inside, two buck teeth (white 1 x 2 each) at the top under the nose | |

Glow: none. Originality: a white boxing bunny is generic; no carrot, no costume, no gloves (wraps only), so it
doesn't recall any known rabbit character.

**Motion (biped + legs; trailing part: the bent ear `Sig`).** Guard: the biped's, fists at the chin, a quick 0.02 H
bounce. Walk: the biped walk with legs; the bent ear swings +-20 degrees about its fold, lagging 0.12 of a cycle;
the upright ear stays stiff (it is in `Head`). Signature "a quick hop and a fast one-two jab, its bent ear
flopping": wind-up 0.15 s, the body dips 0.05 H, `FistR` draws back past the chin; strike: a hop forward 0.05 H high
landing on the impact frame, `FistR` out 0.25 H (pop 1.2) at 0.21 s; second beat `FistL` 0.12 s later; the ear
whips up 40 degrees on the hop and flops back with two decaying swings. Gloat: both fists pumped, the ear flops.

Portrait: the upright ear makes the frame tall; the face should be about 40% of the width. Fine as is.

## 2. Bumble Brute `z1_t3`: Rare, flyer (6), zone 1

**Idea:** a fat, furious bumblebee boxer whose wings are far too small to hold it up, and which flies anyway. **64
px read:** a striped ball, a smaller head on top, two dark fists, antennae with pink pollen balls.

| | |
|---|---|
| Cube, height | 0.26; 26 cubes (6.76 studs) to the antenna tips; hovers 0.1 H above the pad (not in the mesh) |
| Footprint | 26 w (fists) x 19 d cubes |
| Triangles | target 8,000 |

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | the abdomen and thorax as one stepped ball, horizontal stripes 3 rows each from the bottom: ink, yellow, ink, yellow, ink, yellow (fuzz top). Three pairs of 1 x 1 ink leg stubs hang under it to z 0 at y -2, 1, 4. A 2 x 2 x 3 ink stinger out of the back | ball centre (0, 3, 10.5), r 8.5 (z 2..19); stinger (0, 12..15, 6..8) | (0, 0, 0) | |
| `Head` | a block on the top-front, face forward; two 1 x 1 ink antennae from (+-2, -4, 24) out to (+-4, -5, 25), each tipped with a 2 x 2 x 2 pink ball | x -6..6, y -9..0, z 15..24; tips to z 26 | (0, -3, 16) | Body |
| `WingL` / `WingR` | tiny square wings on the upper back, 5 wide x 1 deep x 6 tall, pale with a 1-cube frame, angled 20 degrees out | x 2..7, y 6..7, z 15..21 (mirror) | (+-2, 6, 18) | Body |
| `FistL` / `FistR` | 7 x 7 x 7 dark fists with a yellow wrist ring; short 3 x 3 arms | fist x 6..13, y -8..-1, z 8..15 | (+-7, -2, 14) | Body |

| Part | Colour | Notes |
|---|---|---|
| Yellow | `#F5C531`, `#E8B522`, `#F9D458` (3) | world yellow, not Shop gold `#FFC21A`, not Arrow yellow |
| Stripes, legs, stinger | `#23252E`, `#2E313B` | darker than the face ink so the face still has the darkest lines |
| Fists | `#23252E` scattered `#2E313B`, cuff ring yellow | heavy dark gauntlets |
| Wings | `#DCEFF5`, frame `#BFDDE8` | matte, not see-through |
| Pollen balls | `#FF7FB6` (zone 1 accent) | the zone colour |
| Face (yellow head) | eyes 3 x 3, the scowl brow 2 cubes thick dropping to the middle, a 6-wide square-tooth grimace, pink inside | |

Glow: none. Originality: no mascot pose, no hat, no honey pot; the dark gauntlets and the tiny wings are ours.

**Motion (flyer, the type's reference; trailing parts: the wings beat, the antennae ride the head nod).** Guard: hover
0.1 H, wings in two snapped poses every 0.12 s (+-35 degrees), a 0.02 H bob. Walk (roam): the hover with the body
pitched 8 degrees forward, the scorpion's sway (yaw +-6, two bobs 0.02 H a cycle), fists swinging +-12, the head
lagging the body pitch by 0.1 of a cycle. **No feet-plant check for flyers:** MO-1 samples the lowest point instead
and it must stay 0.08 to 0.12 H above the floor. Signature "buzzes in and drops a double heavy-fist punch, tiny wings
blurring": wind-up rises 0.1 H with both fists raised over the head, wings beat every 0.06 s; strike: a dive of a
step down and forward, both fists hammer down together on the impact frame (pop 1.2), second slam 0.12 s later;
recover to the hover. Defeat: the wings stop, it drops onto its back (a flyer's `lie` from the ball's radius).

Portrait: the hover is not rendered; the wide fists set the frame width.

## 3. Headbutt Ram `z1_t4`: Epic, charger (4), zone 1. The charger reference; the Starter Pack's boss

**Idea:** a cloud of a sheep with a fighter's skull: a woolly barrel on four legs, a thick wool brow, and two huge
stepped spiral horns. **64 px read:** a quadruped with a bumpy back and two big C-curls at the head.

| | |
|---|---|
| Cube, height | 0.26; 32 cubes (8.32 studs) to the top of the horns; the wool back at 24 |
| Footprint | 24 w (horns) x 32 d cubes = 6.2 x 8.3 studs |
| Triangles | target 9,500 |

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | the wool barrel, its outline bumpy (every other cube on the silhouette one proud); a 3 x 3 tail stub at the back | x -8..8, y -6..14, z 10..24; tail y 14..16, z 18..21 | (0, 0, 0) | |
| `FistL` / `FistR` (front legs) | a wool shoulder, a 3 x 3 leg, and a hoof-fist 6 w x 6 d x 5 t (2 x the leg) | leg x 3..9, y -8..-2, z 4..14; hoof z 0..5 | (+-6, -4, 18) | Body |
| `LegL` / `LegR` (hind legs) | 3 x 3 legs with 5 x 5 hooves | x 3..7, y 8..12, z 0..13 | (+-5, 10, 13) | Body |
| `Head` (the striking part, with the horns) | the face block, a muzzle 4 deep, a wool fringe across the forehead 3 cubes deep with a stepped angry lower edge (the "thick brow"); each horn starts at the top side (+-5, -8, 28), rises 2, sweeps out and back 4, down 6 behind the ear, then forward and up to end beside the cheek at (+-10, -12, 20): a stepped C-curl, 5 x 5 in section narrowing to 3 x 3 at the tip | face x -5..5, y -16..-5, z 18..29; horns to x +-12, z 32 | (0, -5, 22) | Body |

| Part | Colour | Notes |
|---|---|---|
| Wool | `#F4F2EC`, `#E6E2D8`, `#D9D3C6` (3) | |
| Face, legs | `#CFC3B4`, `#BFB2A2`; muzzle `#DDD3C5` | light taupe, so the eyes read |
| Horns | `#B5563C` (zone 1 structure: "bark/brick" hex) and `#8E3F2B` (zone 1 wall trim), in bands 2 cubes long along the horn | the ridges of a ram's horn; the zone colour |
| Hooves | `#3A2A22`, `#4A372C` | |
| Face | eyes 3 x 3 white with a **horizontal** ink pupil 2 wide x 1 tall (a ram's), an ink brow line under the wool fringe, an open square-tooth mouth on the muzzle front, 5 wide, pink inside | |

Glow: none (Epic may have 6%, the brief names none). Originality: no bell, no farm props; the boxer's stance and the
banded voxel horns are ours.

**Motion (charger reference; trailing part: the head's nod lags the body by 0.1 of a cycle).** Guard: head down 15
degrees, the right front hoof paws (0.05 H tap every 0.6 s). Walk: a diagonal-pair quadruped walk, `FistL` with
`LegR` and `FistR` with `LegL`, each +-20 degrees about its pivot; two bobs a cycle (0.02 H); body yaw +-4; the head
nods 4 degrees against the bob, lagging 0.1 of a cycle. Signature "steps back, then headbutts with its spiral horns":
wind-up 0.15 s backs half a step (0.1 H), head lowers 25 degrees, a front hoof paws twice; strike: a rush of one
step (0.2 H) in 0.06 s, the head snaps 30 degrees down and out 0.15 H so the horns land at the player's chest
(impact star at the horn curl); second beat a front-hoof stomp-punch 0.12 s later (pop 1.2). Gloat: rears, both
front hooves up.

Portrait: from az 24 the long body runs away from the camera and the face and both horns face it. This picture is
shown on a paid product (Starter Pack): LK-M6 checks it first.

## 4. Timber Bear `z1_t5`: Legendary, biped bruiser (1), zone 1

**Idea:** a forest bear whose forearms are two logs, a mantle of leaves on its shoulders, and amber eyes that glow.
**64 px read:** a massive wide body, round ears, two thick log arms hanging to the knees.

| | |
|---|---|
| Cube, height | 0.30; 36 cubes (10.8 studs) to the crown; the round ears to 38 |
| Footprint | 34 w x 18 d cubes |
| Triangles | target 11,000 |

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | barrel torso, belly patch on the front | x -9..9, y -6..6, z 10..27 | (0, 0, 0) | |
| `LegL` / `LegR` | thick legs, feet 7 w x 9 d with dark pads | x 2..8, y -4..4, z 0..10; foot y -6..3, z 0..2 | (+-5, 0, 10) | Body |
| `Head` | round head, a muzzle 6 w sticking out 3, round ears 4 x 2 x 4 | x -6..6, y -8..4, z 27..36; muzzle y -11..-8, z 28..32; ears (+-5, 0, 34..38) | (0, -2, 27) | Body |
| `Sig` | the leaf mantle: irregular clumps of leaf cubes 2 to 3 thick on both shoulders and a strip across the upper back; two or three single leaf cubes sprout from each log | x +-6..13, z 25..31, y -4..7 | (0, 2, 26) | Body |
| `FistL` / `FistR` | a fur upper arm 4 x 4, then the log forearm 7 x 7 in section, 10 long, hanging down and forward; the fist face is the **log's end grain**: concentric square rings, light, dark, light, with a dark 1 x 1 heart | upper arm from (10, 0, 25) down to z 18; log x 10..17, y -5..2, z 6..17 | (+-10, 0, 25) | Body |

| Part | Colour | Notes |
|---|---|---|
| Fur | `#7A4E32`, `#6B4329`, `#87593A` (3) | |
| Muzzle, belly | `#C9A27A` | |
| Bark (the logs) | `#B5563C` (zone 1 structure: the brief's "bark" is this exact hex) with vertical grooves `#8E3F2B` every second cube column | |
| End grain | rings `#D9B47A` / `#B98F58` (the scorpion's tan cells), heart `#8E3F2B` | |
| Leaves | `#3F8A3F` (zone 1 foliage), `#4F9E45`, `#8FD13B` (3) | |
| Foot pads | `#4A2F1F` | |
| Eyes | **Neon** `#FFB52E` amber, 3 x 3 each, no pupils (the brief: "glowing amber eyes"; style guide s5 lists this exception) | the only Neon: about 1% of outside cubes (cap 10%) |
| Face | stepped ink brow over the glowing eyes, open square-tooth mouth on the muzzle, pink inside; no nose | |

Aura: Legendary, 6 orange cubes. Originality: no hat, no honey, no lumberjack clothes; the log arms are the idea.

**Motion (biped + legs; trailing part: the leaf mantle `Sig` bounces).** Guard: the logs raised in front of the
chest, a slow heavy bounce. Walk: the biped walk with legs, heavier (the stride rule makes it slower at its H); the
logs swing +-14 degrees opposite the legs; the mantle squashes to 0.95 tall on each foot contact and lags 0.12 of a
cycle. Signature "raises both log forearms and hammers them down together": wind-up 0.15 s, both logs raised high
over the head (pitch about -150 degrees from hanging), the body leans back 8; strike: both slam down to 0.3 H in
front on the impact frame (pop 1.2), a burst of bark-brown and leaf cubes (4) at the log ends, the mantle jumps
0.05 H. One beat (both arms).

Portrait: wide; the hanging logs keep it squat in the frame, so the face is large. Fine.

## 5. Bloom Stag `z1_t6`: Mythic, biped bruiser (1), zone 1. **Build first**

**Idea:** the meadow's king, a tall green-and-gold stag standing upright like a boxer, its antlers in flower. **64 px
read:** a tall upright body, two gold hoof-fists, and wide branching antlers above the head.

| | |
|---|---|
| Cube, height | 0.40; 35 cubes (14 studs) to the crown; the antlers to 44 (+0.26 H, inside the +0.3 H rule) |
| Footprint | 28 w (fists; antlers 30) x 16 d cubes |
| Triangles | target 13,000 |

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | upright torso, cream belly, a gold collar band (z 24..26) and a gold diamond plate on the chest | x -7..7, y -5..5, z 12..26 | (0, 0, 0) | |
| `LegL` / `LegR` | straight legs, gold hooves 5 x 5 x 3 | x 2..6, y -3..3, z 0..12; hooves z 0..3 | (+-4, 0, 12) | Body |
| `Head` | a stag head with a long cream muzzle; 3 x 1 x 2 ears out to the sides | x -5..5, y -9..4, z 26..35; muzzle y -9..-5, z 26..30; ears at z 32 | (0, -1, 26) | Body |
| `Sig` | the antlers: from (+-3, 0, 35) a 2 x 2 main beam steps up and out to x +-13, z 44, with three tines each; 10 to 12 flower clusters along them, each a 2 x 2 x 1 pink flower with a 1-cube centre, and a few leaf cubes | x -15..15, z 35..44 | (0, 0, 35) | Head |
| `FistL` / `FistR` | green 3 x 3 arms, hoof-fists 6 x 6 x 6 with gold caps and a green cuff, held at chest height in guard | fist x 8..14, y -7..-1, z 18..24 | (+-8, 0, 24) | Body |

| Part | Colour | Notes |
|---|---|---|
| Body | `#5FA845`, `#4F9638`, `#6CB850` (3) | green dominates, so it never reads as Star Golem's gold |
| Gold | `#F0B429`, `#D99A1C` (Star Golem's cells) | collar, chest plate, hooves, fist caps |
| Belly, muzzle | cream `#ECCF97` | |
| Antlers | `#8A5A33` (the scorpion's brown), `#B5563C` (zone 1 structure) | bare branching shows between the flowers |
| Flowers | **Neon** `#FF7FB6` (zone 1 accent) petals, **Neon** `#FFF3A0` centres | about 60 cubes, under 2% (Mythic cap 15%) |
| Leaves | `#3F8A3F` (zone 1 foliage) | |
| Face | eyes 3 x 3 white with ink pupils, stepped brow, open square-tooth mouth on the muzzle front, pink inside; no nose | |

Aura: Mythic, 12 pink cubes; the pulse is on the flowers. Originality: a flowering-antler deer exists elsewhere as a
four-legged brown creature with a full bush of pink flowers; ours stands upright with block fists, is green and gold,
and the antlers stay mostly bare with clusters. Keep the flowers in clusters, never a solid pink mass.

**Motion (biped + legs; trailing part: the antlers `Sig`, heavy: sway +-4 degrees, lag 0.15 of a cycle).** Guard:
hoof-fists up, a slow bounce, the antlers settle late. Walk: the biped walk with legs at its long stride; the head
bobs against the body; the antlers sway and lag. Signature "lowers its flowering antlers and shoves, petals of cubes
flying": wind-up 0.15 s, the head and antlers pitch back 15 degrees, the body dips; strike: the body slides a step in,
the head pitches 35 degrees down so the antlers land at the player's chest (impact star at the main fork), a burst of
6 petal cubes (pink, cream) on the impact frame; second beat a gold hoof-fist jab 0.12 s later.

Portrait: the antlers make it 30 wide by 44 tall; the face is about 33% of the frame width, above the 18% line.

## 6. Roll Beetle `z2_t1`: Common, squat stomper (2), zone 2

**Idea:** a round sand-brown scarab under a flat turquoise shell, fists up. **64 px read:** a dome, a small head in
front, two fists raised.

| | |
|---|---|
| Cube, height | 0.20; 20 cubes (4 studs) to the top of the shell |
| Footprint | 22 w x 21 d cubes |
| Triangles | target 5,000 |

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | the underbody and six short legs (2 x 2 stubs splayed out to x +-10, down to z 0) | x -8..8, y -7..10, z 2..9 | (0, 0, 0) | |
| `Sig` (the shell) | a flat-topped stepped dome, an ink split line 1 cube wide down the middle front to back, one band of lighter cubes round it at z 15 | x -9..9, y -6..11, z 6..20 | (0, -6, 16) (the front hinge) | Body |
| `Head` | a squarish head in front, face forward, a stepped 3-cube head plate on its top front edge | x -5..5, y -11..-5, z 3..12 | (0, -5, 7) | Body |
| `FistL` / `FistR` | 2 x 2 arms, 5 x 5 x 5 fists raised in guard | fist x 6..11, y -11..-6, z 8..13 | (+-6, -5, 8) | Body |

| Part | Colour | Notes |
|---|---|---|
| Sand-brown | `#B8894F`, `#A87A44`, `#C49A5E` (3) | |
| Head plate, fists | `#8E6234` | |
| Legs | `#5A3E26` | |
| Shell | `#2FC4B8` (zone 2 accent) flat, no scatter; the band `#7FE6DC`; split line ink | style guide s5 "Notes on single creatures": exactly this |
| Face | eyes 3 x 3, stepped brow, 5-wide square-tooth mouth, pink inside | |

Glow: none. Originality: no dung ball; it is a boxer under a shell.

**Motion (squat; trailing part: the shell `Sig` rattles +-3 degrees of pitch about its hinge, lag 0.1).** Guard: the
squat's: fists out, a small hop each ring. **Walk: the scorpion's** (MO-1 lifts it from `tailed.lua` without the
tail): two bobs a cycle 0.02 H, body yaw +-6, the head counter-bobs, fists swing +-18 opposite, the shell rattles; a
small many-legged body reads best this way, and it is the walk the manager praised. Signature "tucks into its shell,
rolls into the player and pops up fists first", **drawn without a full roll** (TEAM CALL M6-CA1-6: a 360-degree
pitch about the feet would sink the shell into the pad): wind-up, the shell hinges down 25 degrees over the head and
the fists pull in, body squashed 0.88 tall; strike: a slide of one step forward in 0.06 s with the body pitched 20
degrees forward and wobbling +-10 degrees twice (the roll read); impact: the shell springs open (-30 degrees) and
both fists pop up and forward 0.2 H (pop 1.2). Gloat: shell flaps twice.

Portrait: a wide low dome; fine.

## 7. Prickle Gecko `z2_t3`: Rare, tailed striker (3), zone 2. **Shares the scorpion's rig**

**Idea:** a lime desert gecko with a cactus back full of white spines and the widest grin in the game, a spiky
club on its tail. **64 px read:** the scorpion's low body and raised tail, but a big flat grinning head and a round
spiky tail tip.

| | |
|---|---|
| Cube, height | 0.26; 26 cubes (6.76 studs) to the top of the tail curl |
| Footprint | 24 w x 30 d cubes |
| Triangles | target 8,000 |

Pivots are the scorpion's scaled by 26/28 (all within 0.02 H of the `z2_t2` Geo row, so MO-1 uses that row):

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | low body on four splayed legs ending in round toe pads (3-toe, 3 x 3 pads); the cactus-green back strip with white spine cubes (1 x 1 x 2) in three rows every second cube | x -7..7, y -6..8, z 2..10; legs out to x +-11 | (0, 0, 0) | |
| `Head` | a wide, flat head, the face on its front; big eyes bulging one cube above the top corners; the grin the full width of the face | x -6..6, y -12..-4, z 6..13 | (0, -1, 9) | Body |
| `FistL` / `FistR` | the front legs raised like the scorpion's claws: a 3 x 3 arm and a toe-pad fist 6 x 6 x 5, a fan of 4 toe cubes with round pads | fist x 6..12, y -12..-6, z 6..11 | (+-5, -1, 8) | Body |
| `TailA` | from the rump up and back, 5 x 5 in section, green on top with spines | y 7..14, z 9..19 | (0, 7, 10) | Body |
| `TailB` | curls over to the top front, 4 x 4 narrowing, ends in the club: a 5 x 5 x 5 ball with 6 white spikes 2 long radiating | to (0, 9, 26) | (0, 12, 19) | TailA |

| Part | Colour | Notes |
|---|---|---|
| Lime | `#9CD64A`, `#8CC63C`, `#B0E05A` (3) | |
| Cactus back and tail top | `#4FA36A` (zone 2 foliage: the brief's "cactus-green" is this hex), `#43915C` | |
| Spines | white `#F2F5F8` | |
| Belly, toe pads | `#D6EE8A` | |
| Face | eyes 3 x 3 with ink pupils; stepped brow; mouth 10 wide x 3 tall, a row of square teeth top and bottom, pink inside (the "wide grin") | |

Glow: none. Originality: no tongue-catch, no sticky-wall pose; spines and the club tail are ours.

**Motion (the scorpion's own, unchanged; trailing part: the tail, exactly as the scorpion's).** Guard and walk: the
scorpion's `tailed` set and Geo row. Signature "spins and whips its spiky tail": wind-up 0.15 s, body dips, both tail
segments drop to horizontal behind (TailA -50 degrees from guard) and the body turns 60 degrees away; strike: the body
spins round 360 + 60 degrees of yaw in 0.18 s so the tail sweeps round and the club lands at the player's chest on the
impact frame (impact star at the club); second beat the right toe-pad fist jabs 0.25 H 0.12 s later; recover to the
guard S. The tail root stays at z 10, so a flat sweep never touches the pad.

Portrait: as the scorpion's.

## 8. Thump Camel `z2_t4`: Epic, biped bruiser (1), zone 2

**Idea:** a big tan camel boxing on its hind legs, two humps up its back under a striped desert blanket, huge padded
mitts. **64 px read:** upright, a long muzzle forward, a hump showing above the shoulders, two big round fists.

| | |
|---|---|
| Cube, height | 0.26; 32 cubes (8.32 studs) to the head's crown; the upper hump at 30 |
| Footprint | 26 w x 22 d cubes |
| Triangles | target 9,500 |

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | upright torso, cream belly | x -7..7, y -5..6, z 11..24 | (0, 0, 0) | |
| `LegL` / `LegR` | thick legs, big padded camel feet 5 w x 7 d | x 2..6, y -3..4, z 0..11; feet z 0..2 | (+-4, 1, 11) | Body |
| `Sig` (humps and blanket) | two humps stacked up the back (upper at the shoulders, lower at the waist), both 10 wide, sticking out to y 12; the upper hump rises to z 30 so it shows above the shoulders from the front; the blanket drapes over both in horizontal stripes 2 cubes each, with 1 x 1 tassels at its side edges | upper y 5..12, z 21..30; lower y 5..11, z 13..21 | (0, 6, 15) | Body |
| `Head` | a short thick neck forward, a long head with big lips on the muzzle, small ears | neck x -3..3, y -6..0, z 23..27; head x -5..5, y -12..-2, z 25..32; muzzle y -15..-12, z 25..29 | (0, -3, 24) | Body |
| `FistL` / `FistR` | tan 3 x 3 upper arms, padded mitts 7 x 7 x 7 with a terracotta cuff | fist x 7..14, y -8..-1, z 16..23 | (+-7, 0, 23) | Body |

| Part | Colour | Notes |
|---|---|---|
| Tan | `#D9B47A` (the scorpion's cell), `#C9A266`, `#E3C28C` (3) | |
| Belly, mitts, feet | cream `#ECCF97`, `#D7BE8D` | |
| Blanket | stripes `#C8643C` (zone 2 structure), `#2FC4B8` (zone 2 accent), `#F0DFA0` (zone 2 ground), repeating; tassels `#F0DFA0` | the zone colours |
| Face | eyes 3 x 3 with ink pupils, a stepped brow, an open mouth on the muzzle front with square buck teeth, pink inside | |

Glow: none. Originality: no saddle, no rider, no fez; the blanket is plain stripes, no pattern from a real textile.

**Motion (biped + legs; trailing part: the humps and blanket `Sig`, sway +-8 degrees of yaw, lag 0.12, the tassels
ride it).** Guard: mitts up, the biped bounce. Walk: the biped walk with legs; the humps sway against the body.
Signature "hip-checks with its humps, then a padded haymaker": wind-up 0.15 s, the body yaws 70 degrees away (humps
toward the player), `Sig` lags; strike: yaw back through and a step in, `Sig` swings 25 degrees further so the humps
land first (impact star at the upper hump); second beat `FistR` swings a wide haymaker 0.12 s later (yaw arc -60 to
+20 degrees, pop 1.2).

Portrait: the long muzzle points left of camera at az 24; the face shows. Check the upper hump reads above the
shoulder in the 64 px silhouette.

## 9. Dune Cobra `z2_t5`: Legendary, rearing swayer (5), zone 2

**Idea:** a sand-gold cobra rearing up from its coils, a huge hood patterned with glowing turquoise, a block fist at
each lower edge of the hood. **64 px read:** a coiled base, a tall column, a wide spade-shaped hood with a fist at
each side.

| | |
|---|---|
| Cube, height | 0.30; 36 cubes (10.8 studs) to the top of the hood |
| Footprint | 30 w (fists) x 20 d cubes |
| Triangles | target 11,000 |

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | two stacked stepped coils at the base, the tail tip curled out at the back; belly plates on the outer faces | x -9..9, y -7..11, z 0..9 | (0, 0, 0) | |
| `Upper` | the rearing column 7 w x 6 d from the front of the coils, leaning a little forward at the top; belly plates on its front in 1-row bands | from (0, -2, 8) to z 26 | (0, -2, 9) | Body |
| `Head` | a wedge head, face forward | x -5..5, y -10..0, z 26..33 | (0, -3, 26) | Upper |
| `Sig` (the hood) | a flat stepped spade behind the head, 22 wide, 2 deep, from the shoulders to the top; its back and its front rim carry the Neon pattern: two large "eye" rings and a row of diamonds and edge dots | x -11..11, y 0..2, z 18..36 | (0, 1, 24) | Upper |
| `FistL` / `FistR` | 6 x 6 x 6 block fists at the hood's lower outer edges, on a 2 x 2 stub | x 9..15, y -4..2, z 16..22 | (+-9, 0, 20) | Upper |

| Part | Colour | Notes |
|---|---|---|
| Sand-gold | `#E0B95A`, `#D1A84A`, `#E8C870` (3) | |
| Belly plates | `#F0DFA0` (zone 2 ground) with `#E0C98A` between plates | |
| Hood rim | `#9C7A4D` (zone 2 shade stone) | |
| Hood pattern | **Neon** `#2FC4B8` (zone 2 accent) | about 5 to 8% of outside cubes (cap 10%) |
| Fists | sand-gold, a matte `#2FC4B8` knuckle row | |
| Face | eyes 3 x 3 white with an ink **slit** pupil 1 wide x 3 tall, centred (a snake's); stepped brow; open mouth: two white fangs 1 x 3 at the front corners, square teeth between, pink inside | |

Aura: Legendary, 6 orange cubes. Originality: no headdress, no basket, no charmer; the hood fists are ours.

**Motion (swayer; trailing part: the hood `Sig`, which sways +-6 degrees against `Upper` and lags 0.12).** Guard: the
swayer's sway 6 degrees on a 1.0 s sine. Walk (a glide; the coils have no feet, so sliding is right for a snake and
MO-1's feet check reads the coil base staying on the floor, no sinking): `Body` yaws +-8, `Upper` counter-sways +-6
lagging 0.12, the hood lags again. Signature "flares its glowing hood and strikes with a bite": wind-up 0.15 s, `Upper`
rears back 20 degrees, the hood flares (`Sig` 1.15 wide) and its Neon pulses once, fists move out 0.05 H; strike: a
lunge 0.25 H head first, the head pitches 15 degrees down on the bite (impact star at the fangs); second beat a hood
fist jabs 0.12 s later.

Portrait: tall and wide at the top; the hood frames the face, which is about 35% of the width.

## 10. Sun Sphinx `z2_t6`: Mythic, charger (4), zone 2. **Shares the ram's charger rig**

**Idea:** a stone lion guardian standing on all fours in sandstone and gold, a striped blue-and-gold headdress, and a
glowing sun disc of cubes behind its head. **64 px read:** a huge quadruped with a squared head and a ring with rays
behind it.

| | |
|---|---|
| Cube, height | 0.40; 35 cubes (14 studs) to the crown; the disc to 44 |
| Footprint | 24 w x 34 d cubes |
| Triangles | target 13,000 |

Same group list, nest and move set as the ram; its own Geo row (the body is longer: hips at 0.43 H back, the ram's
0.31).

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | lion torso with gold harness bands, a tail with a blue tuft curling up at the back | x -8..8, y -6..18, z 10..24; tail y 18..24, z 14..22 | (0, 0, 0) | |
| `FistL` / `FistR` (front legs) | pillar legs and paw-fists 8 w x 8 d x 5 with 4 gold claw cubes on the front | leg x 3..8, y -8..-2, z 4..20; paw z 0..5 | (+-6, -4, 20) | Body |
| `LegL` / `LegR` (hind legs) | haunches and 6 x 7 paws | x 3..8, y 12..18, z 0..14 | (+-6, 15, 14) | Body |
| `Head` | a squared stone face; the headdress frames it from the crown to the shoulders in stripes 2 cubes wide (lappets at x +-6..9, z 18..33) | x -6..6, y -14..-3, z 20..35 | (0, -4, 24) | Body |
| `Sig` (the sun disc, detached) | a ring in the vertical plane behind the head, outer r 9, inner r 6, 1 cube thick, with 8 rays 2 cubes long; nothing touches the head | centre (0, 0, 35), to z 44 | (0, 0, 35) | Head |

| Part | Colour | Notes |
|---|---|---|
| Sandstone | `#D9B36A` (zone 2 second ground: the brief's "stone" in this zone), `#CDA55C`, `#E3BF78` (3) | |
| Face | `#E8C98A` | lighter, so the eyes read |
| Gold | `#F0B429`, `#D99A1C` (Star Golem's cells); claws `#F8CF55` | |
| Deep blue | `#2A4FA8`, `#233F8C` | headdress stripes, the tail tuft; not plate blue `#1F6FD6` |
| Sun disc | ring **Neon** `#FFD83A` (Star Golem's star cell), rays matte `#F0B429` | about 2.5% of outside cubes (cap 15%) |
| Face | eyes 3 x 3 with ink pupils, a 1-cube deep-blue liner from each outer corner, stepped brow, open square-tooth mouth, pink inside; no nose | |

Aura: Mythic, 12 pink cubes; the pulse is on the disc. Originality: a sphinx is shared mythology; ours stands and
boxes with paw-fists and has no face of a real person or statue, no beard, no hieroglyph letters.

**Motion (charger; trailing part: the disc `Sig` lags the head by 0.12 and turns about its own axis one step of 45
degrees every 0.75 s, the stepped motion rule).** Guard and walk: the ram's charger set (diagonal pairs, head lag).
Signature "its sun disc flares as it pounces and swats with a front paw-fist": wind-up 0.15 s, the disc flares (1.15,
one Neon pulse), the body crouches to 0.88 tall; strike: a pounce of one step with a 0.05 H hop, `FistR` swats down
and across 0.25 H on the impact frame (pop 1.2); second beat `FistL` 0.12 s later.

Portrait: long body away from the camera, the face and the disc toward it; check the disc does not push the face
under 18% (expected about 30%).

## 11. Champ Roo `sp_champ`: the day-7 special, boxer (idle only)

From `requirements/m6-design.md` s1 (TEAM CALL M6-GD1-1, Champ Roo is the default). This sheet keeps its look brief
and adds the build values.

**Idea:** a kangaroo boxing champion with its joey, Lil Jab, in the pouch, both in red gloves. **64 px read:** an
upright kangaroo with tall ears, a thick tail on the ground behind, two huge gloves, and a small head on its belly.
Checked against the 36: no other creature has the tail-as-third-leg stance or a second face on the belly.

| | |
|---|---|
| Cube, height | 0.29; 31 cubes (9.0 studs) to the ear tips (the designer's 9 studs); crown of the head at 25 |
| Footprint | 26 w (gloves) x 30 d (with the tail) cubes |
| Triangles | target 11,000 (Legendary-sized, s0.3) |
| Glow | Legendary-sized cap 10%: the belt plate and one highlight per eye only |

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | long flat feet (4 w x 10 d), big haunches, the torso, the cream belly and pouch (rim one row darker at z 13), the gold belt (2 rows at z 11..13) with a 5 x 4 front plate showing a fist in cubes (no letters); the thick stepped tail from the back at z 4..10, out and down to rest on the ground, 5 x 5 narrowing to 3 x 3, as long as the body is tall | feet x 1..5, y -6..4, z 0..2 (mirror); haunch x -6..6, y -3..6, z 2..12; torso x -5..5, y -4..4, z 10..20; tail to y 22 | (0, 0, 0) | |
| `Head` | a slim head with a forward muzzle, tall ears 3 w x 7 t with pink insides, a Huss red headband across the brow with a 1-cube knot and 2-cube tails at the back | x -5..5, y -7..3, z 19..25; ears x +-2..5, z 25..31 | (0, -1, 20) | Body |
| `FistL` / `FistR` | thin 2 x 2 arms, **boxing gloves 9 w x 8 d x 8 t** (about the head's width) with a white cuff 2 rows and a thumb block on the inside; held up at the chin | glove x 4..13, y -12..-4, z 14..22 | (+-5, -1, 18) | Body |
| `Sig` (Lil Jab) | the joey in the pouch, 7 cubes tall: a head 7 w x 5 t poking out above the rim (eyes 3 x 3 each, touching, ink pupils 1 x 1; a 3-wide grin with one tooth), ears 2 x 1 x 3, a red headband row, and two tiny red gloves 3 x 3 x 3 on the rim | x -4..4, y -7..-3, z 12..19 | (0, -6, 13) (the pouch rim) | Body |

| Part | Colour | Notes |
|---|---|---|
| Fur | `#E8964A`, `#D9843C` (the designer's two close shades) | warm sandy orange, well away from alarm orange `#FF6A00` |
| Belly, pouch, muzzle | cream `#ECCF97`, rim `#D7BE8D` | |
| Gloves, headbands | Huss red `#E02A2A`, scatter `#C92424`; cuffs white `#F2F5F8` | TEAM CALL M6-CA1-7 below: red is allowed here |
| Belt | `#F0B429`, `#D99A1C`; plate **Neon** `#FFD83A` | |
| Eyes | white 3 x 3, ink pupil, one **Neon** white `#FFFFFF` highlight cube per eye (the designer's "eyes' highlights") | the only Neon on the face, as the look brief says |
| Ear insides | pink `#F197BA` | |

**TEAM CALL M6-CA1-7, red gloves.** The palette gives Huss red to "your punch" and "the boxing gloves on every
avatar"; Bag Brute's gloves were blue so a boss you fight never wears your colour. Champ Roo is never fought: it is
yours, it only stands on your base and cheers when you win. So its red gloves say "your punch" correctly, and they
are what makes it a champion at 64 px. Kept as the designer wrote it. If LK-M6 finds it reads as another player's
avatar, the cuffs go gold.

**TEAM CALL M6-CA1-8, the SPECIAL chip colour: `#12B5A0` "champion teal"** (a skin token, `Tokens` key
`rarity.special` or the contract's name), white text with the ink outline like every tier chip. Not gold, as the
designer suggested: gold in the UI means Robux (`#FFC21A` Shop gold: the shop, every Robux price, the bought tag),
and a reward chip in gold would read "bought". Teal is no tier colour, no UI job in use (shield cyan's lock jobs left
with F8, and teal sits between it and Uncommon green, apart from both). The special's aura is teal and Huss red
cubes, as the designer set.

**Motion (boxer: idle, the joey jab, the cheer; never a fight move, never a walk).** Idle on a spot: bounces on its
feet at 2 Hz (0.02 H, the tail stays planted and squashes to 0.95 on each landing: the trailing part), gloves bob
opposite. Joey jab every 12 s: Lil Jab (`Sig`) pops up 0.06 H out of the pouch and throws three jabs (0.12 s each,
the whole group punching forward 0.05 H with a yaw of +-10 degrees for left, right, left, pop 1.1), then ducks back.
Victory cheer (designer s1.3): a 1.5-stud jump in 0.35 s, both gloves straight up, Lil Jab pops up with them. Carry:
the shared carry rock. Portrait: the designer's "Lil Jab mid-jab": render with `Sig` at the jab pose (+0.06 H up,
+0.05 H forward), same angle and script as the rest.

Originality (the designer's Never): a kangaroo with a baby in its pouch exists as a known monster design (brown,
helmet-like head, no gloves), and a boxing kangaroo is a national sports emblem (green and gold). Ours keeps the real
kangaroo's tall ears, slim head and long feet, sandy orange fur, red gloves and headband, and the joey boxes too; no
green-and-gold combination on it anywhere.

## 12. The Never list, checked (style guide s8)
| Rule | Batch A |
|---|---|
| Cubes only, no studs, no curves, matte | every sheet: stepped cubes; rings, coils, discs and horns are stepped |
| A boss built as one part per cube | no: one mesh per group |
| Solid-Neon head or face; Neon face | none; Neon eyes only on Timber Bear (the brief) and the eye highlights of Champ Roo (the designer's brief) |
| An aura below Legendary | none (Champ Roo's is its own special aura, designed in `m6-design.md`) |
| A zone colour copying Huss red, alarm orange, shield cyan | none on the 10; Huss red only on Champ Roo's gloves and headbands (TEAM CALL M6-CA1-7) |
| Resembles a known character or another game's | checked per sheet; two closest risks named (Bloom Stag, Champ Roo) with what keeps them apart |
| Bending meshes, slow motion, leaving the pad, camera takeover | none: every move is rigid group turns and offsets; the beetle's roll and the gecko's spin stay on the pad |
| Text under the guide's rules, letters on models | no letters or numbers on any model (the belt plate is a fist) |
| Glow over the tier cap | all under: bear 1%, stag under 2%, cobra 5 to 8%, sphinx about 2.5%, Champ Roo under 3% |

## 13. What this changes for other tasks (patches wanted, not made)
- **`requirements/m6-plan.md` row M6-CR-M1 and `requirements/m6-gate.md` K18** (the producer's): "<= 2k triangles"
  becomes "<= the tier target of `m6-creatures-a.md` s0.3 (hard cap: the tier's built boss)". Plan "Budget" table
  line "Creature models <= 2k triangles each" the same. PERF-F's "36 real creatures' triangles" row is where the
  number is proven or the LOD counts are tuned.
- **MO-1:** new body-type sets for charger (4), flyer (6) and the boxer idle; `LegL/LegR` keys in the biped set;
  `Sig` nesting on `Head` (bunny, stag) and on `Body` (bear, camel), on `Upper` (cobra); the flyer's feet check
  replaced by a hover-height check (s2); the cobra's by a coil-on-floor check (s9).
- **CR-S1:** full `Models.lua` rows with `heightStuds` = the tier height; `LegL/LegR/WingL/WingR` in the groups map;
  the Geo rows from the measured pivots.
- **UI-1 / the skin:** the SPECIAL chip token `#12B5A0` (CT-1 or G1 adds the key).

## 14. For the manager's playtest (stills can't judge these)
Does each walk read as walking, as the scorpion's does (the bunny's ear, the camel's humps, the stag's antlers)? Does
Bumble Brute's hover read as flying with such tiny wings? Is the ram on the Starter Pack card worth 99 Robux to look
at? Does Champ Roo feel "unique and crazy" on the base, and does Lil Jab's jab make you smile?
