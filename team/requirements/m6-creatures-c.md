# M6 creature looks, batch C: zones 5 and 6 (art-director, 2026-11-30)

Task M6-CR-A3, for modeler-3d M6-CR-M3 (block-out data, models, renders), animator-vfx M6-CR-S3 (moves, signatures,
in the game) and the look review. Same format and depth as batch B (`requirements/m6-creatures-b.md`, modelled in
`verification/m6-cr-m2-models.md`, render sheet `assets-src/renders/m6/b/m6b_render_sheet.png`).

The manager's words behind it: N14 ("the animations of the scorpions are amazing especially the walking one... wow")
and N7 ("unique and crazy. not just the basic frog"): **every creature has one clear personality feature, no generic
blobs.** Spec sources in order: the brief's creature, body-type and signature tables (`pack/brief.md`, Content), the
style guide section 5 (creature rule, glow caps, detached parts, notes on Magma Hydra), the two built bosses of these
zones (`tools/blender/bosses/z5_t5.json` Ember Drake, `z6_t6.json` Star Golem, and
`verification/m2-six-bosses/z5_t5_vs_picture.png`, `z6_t6_vs_picture.png`), batch A and B sheets, models and lessons.
Ids and names from `Shared/Ids` and `Skins/brickbrawl/Names.lua`. No images generated (no Higgsfield credits spent);
no Studio, no code, no FigCraft sheet (as A and B: the modeler's render sheet is the picture this sheet is checked
against).

Batch C: **Cinder Newt `z5_t1`, Ash Bat `z5_t2`, Coal Boar `z5_t3`, Molten Gorilla `z5_t4`, Magma Hydra `z5_t6`**
(zone 5, Lava Bricks), **Moon Mite `z6_t1`, Orbit Jelly `z6_t2`, Comet Hound `z6_t3`, Nebula Ray `z6_t4`, Void
Mantis `z6_t5`** (zone 6, Space Baseplate). Ember Drake `z5_t5` and Star Golem `z6_t6` stay as built and set the family
look.

**No new body type.** All ten use a move set that exists or that batch B already adds (Orbit Jelly shares the
tentacled floater, type 7, that CR-S2 writes for Tangle Squid). The new animation work is per creature and small,
listed in s0.9 and s12.

## 0. Rules for the whole batch

### 0.1 to 0.7: as batch A and B, unchanged except the Legendary cap
Coordinates and data (A s0.1: cube indices, x across centred, **+x is the `FistL` side**, front = -y, z up, feet at
z 0, half-open ranges, pivots in cubes, half cubes allowed as in the JSON; silhouette, colours, group names, nesting
and pivots to within 0.03 H are fixed, the modeler refines cube by cube inside them). Face kit (A s0.4), trailing part
(A s0.5), portrait framing and the 18% face rule (A s0.6), auras on Legendary and Mythic only (A s0.7).

| Tier | H studs | Cube | Cubes to the top | Triangle target / hard cap | Batch C |
|---|---|---|---|---|---|
| Common | 4 | 0.20 | 20 | 5,000 / 6,600 | Cinder Newt, Moon Mite |
| Uncommon | 5.3 | 0.22 | 24 | 6,500 / 9,600 | Ash Bat, Orbit Jelly |
| Rare | 6.8 | 0.26 | 26 | 8,000 / 11,200 | Coal Boar, Comet Hound |
| Epic | 8.3 | 0.26 | 32 | 9,500 / 10,300 | Molten Gorilla, Nebula Ray |
| Legendary | 10.9 | 0.30 | 36 | 11,000 / **14,000** | Void Mantis |
| Mythic | 14 | 0.40 | 35 | 13,000 / 14,000 | Magma Hydra |

**The Legendary hard cap is 14,000 in batch C** (A and B allowed 18,000, Ember Drake's count; the orchestrator set
14,000 as the top for this batch). Over target: drop the third scatter shade first, then interior detail; **never the
three readable features of s0.11, the face or the fists.**

Lessons carried: (1) check a 512 render before trusting extents (fists can hide the face); (2) ragged or bumpy
outlines cost faces fast: ragged edges on hems and tips only; (3) centre-line single cubes are 2 wide; (4) every Neon
colour is saturated (a pale Neon renders white); (5) Tidal Kraken reached 13,980 of 14,000: a Mythic with three heads
(the hydra) keeps two shades per colour, not three, from the start.

### 0.8 The family look of each zone (TEAM CALL M6-CA3-1)
Each zone's built boss gives the other five two shared features, so the six read as one zone's creatures in a spin
or on a base. Every creature in both zones keeps the **knuckle grid** (the front face of every fist has every third
row and column one shade darker than the fist): Ember Drake's and Star Golem's fists both show segmented knuckles.

| Zone | The boss | Shared features |
|---|---|---|
| 5 Lava Bricks | Ember Drake (red, a cream-gold belly of stepped plates, Neon lava cracks in zigzags on chest, arms and legs, a dark-basalt rock club) | **The drake's cracks:** every creature carries at least one Neon crack in the drake's shape: a 1-cube line stepping diagonally (two cubes along, one across), core `#FFC21A` (the drake's own lava cell), its ends one cube of lava `#FF8A1F`; named per creature, inside its glow cap. **The drake's belly plates:** a band of stepped plates on the belly or chest in the drake's cream-gold `#E9C47E` / `#F3DDAA` (2-cube rows with a 1-cube seam of `#D9B36A`). They also give the dark zone 5 creatures the light underside they need (s0.10) |
| 6 Space Baseplate | Star Golem (purple, gold armour bands, glowing plus-shaped stars, gold halo) | **The golem's star:** at least one plus-shaped star of 5 cubes (a centre and four arms of 1) in star `#FFD83A`: Neon where the creature's glow cap allows, otherwise matte gold `#F8CF55`; place named per creature. **The golem's gold band:** a 2-row gold band `#F0B429` (scatter `#D99A1C`) round the wrist of every fist, where the frog's yellow band sits on its fists |

### 0.9 Body types (all existing) and what each costs in CR-S3
| Body type (set) | Creatures | Reference | New in CR-S3 |
|---|---|---|---|
| Tailed striker (3), **the scorpion's rig** | Cinder Newt, Comet Hound | `z2_t2`; pivots are the scorpion's scaled (as Prickle Gecko and Flurry Fox), so **both use the scorpion's Geo row and walk as they are** | two sig files; the newt's fuse-run (BossFx colour step, the owl's code path with its own table) |
| Flyer (6) | Ash Bat | Bumble Brute `z1_t3` | one Geo row; the ears `Sig` with the flyer `trail` batch B adds for the parrot (rides `Head`); the nod-off pad move |
| Charger (4) | Coal Boar | Headbutt Ram `z1_t4` | one Geo row; `Sig` = the mane, which bristles (scale up 1.15) on each snort; the snort smoke burst (BossFx, the turtle's smoke burst with 3 cubes) |
| Biped (1), no legs | Molten Gorilla | Frost Byte `z4_t4` | sig file; the crater puff and eruption (BossFx burst) |
| Biped + legs + Sig (1, `legged`) | Void Mantis | Timber Bear / Glacier Mammoth | one Geo row with `feet` and `trail` (Sig, the abdomen, rides `Body`, pitch); the head tilt (a stepped `Head` roll in the guard) |
| Rearing swayer (5) | Magma Hydra, Nebula Ray | Bit Shark `z3_t3` / Dune Cobra `z2_t5` | two Geo rows; the hydra's outer heads are `FistL` / `FistR` riding `Upper` (no new group); the bicker pad move; the ray's coil bounce (a `Body` squash in the guard) |
| Squat (2) | Moon Mite | the squat set, walk as Roll Beetle's | sig file; `Sig` (antennae) follows the Head's hinge as `squat.lua` does; the squint is a `Head` squash |
| **Tentacled floater (7), batch B's** | Orbit Jelly | Tangle Squid `z3_t4` (CR-S2 writes `floater.lua`) | one Geo row; `Sig` = the cube ring, a stepped yaw tick (as Sun Sphinx's disc ticks) instead of the squid's mantle flop. **Depends on CR-S2 shipping type 7** |

### 0.10 Value and colour against the zone floor (TEAM CALL M6-CA3-2)
Zone 5's floor reads **charcoal** (value about 0.20 to 0.35) with yellow-orange lava seams (`#FF8A1F`, `#FFC83D`);
zone 6's floor reads **deep blue** (navy `#2C3A78` to plate blue-violet `#5566C4`, violet plates `#7A63D6`: hue 230 to
260, value 0.45 to 0.85). Batch B's fox vanished white on snow; the same trap here is black on charcoal and blue on
blue. So:
- **Zone 5:** no body colour of a creature is the floor's charcoal or the zone's dark basalt `#3E3842` (walls only;
  Ember Drake's club is the one exception and stays). A creature the brief calls black, charcoal or dark (newt, boar,
  gorilla) uses a **warm dark at value 0.30 to 0.40**, and must have all three: the drake's belly plates along its
  lower side, **ash dust** (the top layer of head, back and shoulders scattered 1 in 2 with ash `#8C7B80`, as zone 4's
  snow dust) and its Neon cracks on the side the camera sees. Orange is never the largest matte colour on a zone 5
  creature (it would sit in the lava): bat membranes are the only big orange, and the bat flies.
- **Zone 6:** no creature's largest colour sits inside the floor's band (hue 225 to 265 at value 0.40 to 0.85). The
  blue hound and violet jelly move out of it (named per creature: the jelly lighter and pinker, the hound brighter with
  a white-blue underside and socks); the black-violet mantis goes darker (value under 0.25) with light lilac edges.
- **Check:** each creature is also rendered standing on a plane in its floor colour (zone 5 `#34303A`, zone 6
  `#3A4A9A`) at the play camera (az 0, el 30, the whole creature in frame). The 64 px silhouette and that render are on
  the render sheet.

### 0.11 The template trap: anatomy first, then fists (TEAM CALL M6-CA3-3; batch B's lesson)
Batch B sent three of ten back: Tangle Squid and Tidal Kraken were built standing on feet with no tentacles, and
Flurry Fox was a white lump with a ball for a tail, white on snow. The "biped with fists" template had overwritten the
animal. So, for every creature below:
1. **Build the animal first, with the fists hidden.** Each sheet names **three readable features**: they are hard
   requirements. The 64 px black silhouette **with `FistL` / `FistR` hidden** must still show all three and read as
   that animal; then with the fists shown.
2. **What it stands or floats on is named**, and nothing else touches the floor. "No feet" means no part of the mesh
   forms a pair of vertical columns under the body; a hovering or floating creature's lowest cubes are tips (tentacle
   ends, a tail tip, toe claws), at uneven heights, never a flat row.
3. **The fists attach where the anatomy says** (front paws, thumb claws, wingtips, outer heads, raptorial forearms,
   tentacle ends): the sheet names it. A fist never replaces one of the three features.
4. **Gate per creature (the modeler, in `verification/m6-cr-m3-models.md`):** a row for each creature with the three
   features as YES / NO read off the 512 render and both 64 px silhouettes, the floor render (s0.10), the face share
   and the triangle count. **Any NO is fixed before the next creature is started.** "Reads as a creature with a hat"
   or "reads as an ogre" is a NO.

### 0.12 Atlas (TEAM CALL M6-CA3-4)
Batch C gets its own, as A and B did: `m6c-atlas.png` (512, 32 px cells) + `tools/blender/m6c_atlas_cells.json`
(append-only), reusing the face kit and any earlier colour by hex (drake and golem cells included). Exception: **Cinder
Newt's five ember pieces are untextured** (no `TextureID`) so BossFx can step their colour, as Aurora Owl's tips.

### 0.13 Build order
1. **Orbit Jelly** (the third floater, the lesson's hardest case: no feet), 2. **Cinder Newt** and 3. **Moon Mite**
(each zone's first boss, seen by every player who gets there), 4. **Comet Hound** (the scorpion rig, and the fox's
lesson), 5. **Magma Hydra** (the most complex; Mythic budget), then Ash Bat, Coal Boar, Molten Gorilla, Nebula Ray,
Void Mantis.

---

## 1. Cinder Newt `z5_t1`: Common, tailed striker (3), zone 5. **Shares the scorpion's rig**

**Idea:** a cocky little charcoal newt, low and long, with a flat wide head, orange spots and a row of ember cubes down
its spine and tail like a lit fuse. **Personality: the fuse.** The ember row lights cube by cube from the neck to the
tail tip every 2 s, like a burning fuse, and runs fast before its signature; a wide cocky grin with the tongue tip
poking out of one corner.

**Must read (hard):**
1. A **long low body on four splayed legs** (hind legs out to the sides with three toes each, front paw-fists up),
   longer than it is tall, with the **flat wide head** held low in front: lizard, not dog, not scorpion.
2. A **flat paddle tail**: tall and thin from the side (a fin 2 cubes thick, up to 6 tall), raised behind in an S,
   never a round tube and never a ball at the end.
3. **Two bulging eye blocks on top of the head** (they stand 1 proud above the head's flat top).

**Stands on:** its belly is 2 cubes off the floor; the four feet (hind toes, and the front paw-fists only when
lowered) touch it. **Floor contrast:** charcoal body on a charcoal floor is the risk: warm dark `#5A4950` (value 0.35),
2 x 2 orange spots, cream-gold belly plates showing along the bottom row of each side, ash dust on the head and back,
the ember row on top.

| | |
|---|---|
| Cube, height | 0.20; 20 cubes (4 studs) to the top of the raised tail fin; the head's top at 10 (eye blocks to 11) |
| Footprint | 20 w (hind toes) x 26 d cubes |
| Triangles | target 5,000 |

Pivots are the scorpion's x 20/28 (within 0.02 H of the `z2_t2` Geo row, so CR-S3 uses that row):

| Group | What | Extent (cubes) | Pivot | Rides |
|---|---|---|---|---|
| `Body` | the long low body, 2 cubes off the floor, flat on top, the belly plates on its underside and lower sides; two hind legs splayed out and back, each a 2 x 2 upper leg to a 3-toe foot (toe cubes forward and out) | x -4..4, y -4..9, z 2..8; hind legs x 4..10 (mirror), y 4..9, z 0..4 | (0, 0, 0) | |
| `Head` | flat and wide (wider than the body), a blunt rounded front; two eye blocks 3 x 3 x 3 on the top front corners; three short stepped frill spikes at each side behind the jaw (2, 2, 1 long, orange-tipped) | head x -6..6, y -12..-3, z 3..10; eye blocks x 2..5 (mirror), y -11..-8, z 8..11; frills x +-(6..8), y -6..-3, z 5..9 | (0, -0.7, 7.1) | Body |
| `FistL` / `FistR` | the front legs raised in guard like the gecko's: a 2 x 2 leg and a 5 x 5 x 5 paw-fist, three orange toe cubes on its top front edge | fist x 5..10, y -10..-5, z 4..9; leg from (4, -2, 6) | (+-3.6, -0.7, 6.4) | Body |
| `TailA` | the tail root, 4 wide x 4 tall, flattening from the rump up and back | from (0, 9, 5) to (0, 13, 12) | (0, 5.7, 7.9) | Body |
| `TailB` | **the paddle**: a fin 2 thick, rising from TailA, up to 6 tall, curving forward at the top into an S; the ember row runs along its top edge to a 2 x 2 tip | x -1..1, y 6..14, z 12..20 | (0, 8.9, 14.3) | TailA |

| Part | Colour | Notes |
|---|---|---|
| Body, head, tail | `#5A4950`, `#4F4047`, `#655359` (3) | warm charcoal, value 0.30 to 0.40 (s0.10) |
| Spots | `#F07A2A` 2 x 2, about 14 over the back, head and tail | matte |
| Belly plates | `#E9C47E` / `#F3DDAA`, seams `#D9B36A` | zone 5 family (s0.8) |
| Ash dust | `#8C7B80` 1 in 2 on the top layer of head and back | the zone colour of this creature (zone 5 ground, exact) |
| Frill tips, toes | `#F07A2A`, `#D9661F` | |
| Ember row | **Neon**, five pieces `Body_Neon1..3`, `TailB_Neon1..2`, each 2 to 4 cubes of the spine and tail top; lit `#FFC21A`, dim `#8A2E1A` | the drake's cracks in a row (s0.8); about 1.5% of outside cubes (cap 3%); untextured (s0.12) |
| Knuckle grid | `#3E3238` | s0.8 |
| Face | eyes 3 x 3 white on the eye blocks' fronts with ink pupils 1 x 2 inner lower, a stepped brow 1 proud along the top of each block, dropping to the inside; **the grin**: a mouth 10 wide x 3 tall across the head front (x -5..5, z 4..7), square teeth top and bottom, pink inside, a pink 2 x 1 tongue tip poking out at the -x corner | |

Glow: element only (the ember row). Originality: no salamander-in-flames look, no fire on the tail or head; the fuse
row, the paddle tail and the boxing paw-fists are ours.

**Motion (the scorpion's set and Geo row; trailing part: the tail, exactly as the scorpion's).** Guard and walk: the
scorpion's. **The fuse-run (BossFx, the owl's colour-step code with this table):** every 2 s the five pieces light
`#FFC21A` one after another 0.1 s apart from the neck to the tip, each holding 0.3 s then dropping to dim; before the
signature the run plays at 0.03 s steps. Signature "flicks its tail and throws a spray of ember cubes": wind-up 0.15 s,
the body dips, the tail coils back (TailA +20, TailB +30), the fast fuse-run; strike: the paddle flicks over the body
so its tip lands at the player's chest at 0.21 s (impact star at the tip), a burst of 6 ember cubes (`#FFC21A`,
`#FF8A1F`) at the tip (nothing flies across the pad); second beat `FistR` jabs 0.25 H. Gloat: it rears its head back
and the whole row lights at once, twice.

Portrait: long and low; the head and grin face the camera. Face share expected about 45%.

## 2. Ash Bat `z5_t2`: Uncommon, flyer (6), zone 5

**Idea:** a round grey bat, woken up in the daytime and furious about it: huge ears, heavy half-shut lids, tiny fangs,
and wide square wings with torn orange membranes. **Personality: the drowsy grump.** Its lids are half shut; every 3
s in its idle its head slowly droops (nodding off mid-air) and snaps back up.

**Must read (hard):**
1. **Two wings spread wide**, each wider than the body, with three grey finger bones and orange membranes between,
   the lower edge torn: two notches between the finger tips (hem only). Total span 40 cubes.
2. **Two big pointed ears**, each at least 6 tall, taller than half the head.
3. **A round ball body** hovering, two tiny clawed feet hanging under it.

**Floats:** hovers 0.1 H; nothing touches the floor. **Floor contrast:** ash grey body (value 0.55) and orange
membranes against charcoal: strong; the hover puts it against the backdrop too.

| | |
|---|---|
| Cube, height | 0.22; 24 cubes (5.28 studs) to the ear tips; hovers 0.1 H above the pad (not in the mesh) |
| Footprint | 40 w (wings) x 18 d cubes |
| Triangles | target 6,500 (the wings are flat: they merge well) |

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | a round ball, a cream-gold belly plate patch on its front, a short drake crack across the chest; two tiny feet 2 x 2 with 2 dark claw cubes each, hanging | ball centre (0, 1, 10), r 7 (x -7..7, y -6..8, z 3..17); feet x 2..4 (mirror), y -1..1, z 0..3 | (0, 0, 0) | |
| `Head` | a round-cornered block on the top front, a short blunt snout block 4 w x 2 d under the eyes (no nostrils) | x -6..6, y -8..3, z 13..20; snout x -2..2, y -10..-8, z 14..16 | (0, -2, 14) | Body |
| `Sig` (the ears) | two tall pointed stepped ears (4, 4, 3, 3, 2, 1 wide upward, 2 deep), angled 10 out, orange inner; the -x ear's top 2 cubes bent outward (a dent) | x 2..6 (mirror), y -3..-1, z 20..24 and the tips | (0, -2, 20) | Head |
| `WingL` / `WingR` | the spread wing: from the back of the shoulders out and up, three finger bones (1 x 1 grey lines) fanning from the wrist to the top corner, the middle and the bottom corner; orange membrane between, 1 deep; torn lower edge | x 6..20 (mirror), y 5..7, z 6..22 | (+-6, 6, 15) | Body |
| `FistL` / `FistR` | the thumb claws as fists: a 3 x 3 grey arm forward from the wing root, a 6 x 6 x 6 grey fist with a 2-cube dark claw on top | fist x 6..12, y -10..-4, z 7..13; arm from (6, -1, 12) | (+-6, -1, 12) | Body |

| Part | Colour | Notes |
|---|---|---|
| Fur | ash `#8C7B80` (zone 5 ground, exact), `#7E6E73`, `#9C8C91` (3) | the zone colour of this creature |
| Lids, finger bones, fists | `#5E5560` (zone 5 basalt) | |
| Membranes, inner ears | `#F08A2E`, `#E07422` (matte) | |
| Belly plate patch | `#E9C47E` / `#F3DDAA` | s0.8 |
| Chest crack | **Neon** `#FFC21A`, ends `#FF8A1F`, one 6-cube crack | s0.8; about 0.5% (cap 3%) |
| Claws, feet | `#3E3842` | small parts only |
| Knuckle grid | `#4E4650` | s0.8 |
| Face | **half-shut eyes (named exception):** 4 wide x 3 tall white with the top row covered by a basalt lid 1 proud (so 4 x 2 white shows), ink pupils 1 x 2 at the inner bottom; a stepped brow over the lids; mouth x -3..3, z 13..15 under the snout: two tiny white fangs 1 x 2 hanging at the front corners, square teeth between, pink inside | |

Glow: the chest crack only. Originality: no cape, no vampire teeth or collar, no castle look; the sleepy lids, the
dented ear and the thumb-claw fists are ours.

**Motion (flyer, Bumble Brute's set; trailing part: the ears `Sig`, yaw +-8, lag 0.12, the flyer trail batch B adds,
riding `Head`).** Guard: hover 0.1 H, wings in two snapped poses every 0.16 s (slower than the bee's: big wings), a
0.02 H bob. **The nod-off (a pad extra):** every 3 s the head pitches 15 down over 0.4 s (Sine, slow), then snaps back
up in 0.06 s and the ears flick. Walk (roam): the flyer's. Signature "swoops in, wraps its wings and nips with its
tiny fangs": wind-up 0.15 s, it rises 0.1 H, wings up and back, head pulled back 15; strike: a dive a step forward and
down 0.06 H, the wings wrap forward round the player (`WingL` / `WingR` yaw 70 inward), the `Head` pitches 25 down and
pushes 0.1 H forward so the fangs land at the player's chest at 0.21 s (strike group `Head`, impact star at the
fangs); second beat `FistR` jabs 0.25 H. Gloat: wings spread wide, a slow sleepy nod, ears flick twice.

Portrait: the wings make it wide; the face is about 30% of the width (check over 18%).

## 3. Coal Boar `z5_t3`: Rare, charger (4), zone 5. **Shares the ram's charger rig**

**Idea:** a stocky black boar like a lump of coal, two up-curved bone tusks, a bristle mane down its spine, glowing
cracks along its flanks. **Personality: the hothead.** In its guard it paws and snorts two puffs of ash smoke from its
snout every 1.5 s, and its mane bristles up on every snort.

**Must read (hard):**
1. **A heavy wedge head held low** with a **flat snout disc** at the front (the boar's muzzle; TEAM CALL M6-CA3-5).
2. **Two up-curved tusks** rising from the mouth corners above the snout, bone white, 2 x 2: two light hooks in the
   silhouette.
3. **A bristle mane ridge** along the spine, highest at the shoulders, on **four legs** (a hump-backed quadruped).

**Stands on:** four hooves: the front pair are the hoof-fists, the hind pair `LegL` / `LegR`. **Floor contrast:**
black is the risk: warm dark coal `#4D4450` (value 0.31) with glints, ash dust on the back and mane, cream-gold belly
plates, **ash socks** (lower legs `#8C7B80`), the flank cracks, bone tusks and mane tips.

| | |
|---|---|
| Cube, height | 0.26; 26 cubes (6.76 studs) to the mane's top at the shoulders |
| Footprint | 18 w x 36 d cubes |
| Triangles | target 8,000 |

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | a barrel, higher at the shoulders (a hump) than the rump; belly plates on the underside from chest to belly; a short curly tail stub at the back (3 cubes stepping round) | x -7..7, y -8..14, z 8..20; hump x -6..6, y -6..2, z 20..22; tail y 14..16, z 15..18 | (0, 0, 0) | |
| `Sig` (the mane) | a ridge of 2-wide bristle spikes along the spine from the back of the head to the rump, 2 to 4 tall, tallest over the hump, bone tips | x -1..1, y -6..12, z 20..26 | (0, 2, 20) | Body |
| `Head` | a wedge, low and forward; **the snout disc**: a flat 6 w x 6 t plate 2 proud at the front with two ink nostril cubes; the face above it; small ragged ears at the top back corners; the mouth under the snout with the tusks from its corners | head x -6..6, y -18..-6, z 7..18; snout x -3..3, y -20..-18, z 8..14; ears x +-(4..7), y -9..-7, z 18..20; tusks from (+-4, -18, 8) out to x +-6 and up to z 16, tips curling back one cube | (0, -6, 14) | Body |
| `FistL` / `FistR` (front legs) | a 4 x 4 leg from the shoulder, ash sock on its lower half, a hoof-fist 6 x 6 x 6 standing on the floor, its front split by a 1-cube dark cleft | leg x 3..7, y -6..-2, z 6..16; hoof-fist x 2..8, y -8..-2, z 0..6 | (+-5, -4, 16) | Body |
| `LegL` / `LegR` (hind legs) | 4 x 4, ash sock, a dark 5 x 5 hoof | x 3..7, y 8..12, z 0..12 | (+-5, 10, 12) | Body |

| Part | Colour | Notes |
|---|---|---|
| Coal | `#4D4450`, `#433B46`, glints `#6A6070` scattered 1 in 6 on the top faces (3) | warm dark (s0.10) |
| Ash dust, socks, ears | `#8C7B80` (zone 5 ash, exact) | the zone colour of this creature |
| Belly plates | `#E9C47E` / `#F3DDAA` | s0.8 |
| Mane | `#3F3742`, tips bone `#D9CFC2` (zone 5 bone, exact) | |
| Tusks | `#E8E2D0`, tips `#F2F5F8` | |
| Snout | `#6E5F6A`, nostrils ink | |
| Hooves | `#3E3842` | small parts on the floor; the socks above them carry the contrast |
| Flank cracks | **Neon** drake cracks, three a side, each 8 to 12 cubes, `#FFC21A` with `#FF8A1F` ends | about 4% (cap 6%) |
| Knuckle grid | `#2E2833` on the hoof-fists' fronts | s0.8 |
| Face | eyes 3 x 3 white at x +-(1..4), z 14..17 above the snout, ink pupils, a 2-thick stepped brow dropping hard to the middle; mouth x -4..4, z 7..9 under the snout: square teeth, pink inside, the tusks from its corners | |

**TEAM CALL M6-CA3-5, the snout.** The face rule says no nose unless the brief names one. A boar without its snout
disc reads as a bear or a dog (that is batch B's lesson), so the snout is treated as the boar's muzzle, as the fox and
hound have muzzles: a flat plate with two ink nostril cubes, not a nose cube. Reversible: if the look review rejects
it, the nostrils go and the plate stays.

Glow: the flank cracks only (the brief's "glowing orange cracks"). Originality: no armour, no saddle; the snort-and-
bristle and hoof-fists are ours.

**Motion (charger, the ram's set; trailing part: the mane `Sig`, pitch +-6 against the body, lag 0.12).** Guard: head
down 15, a front hoof paws; **the snort:** every 1.5 s, on the paw, a burst of 3 ash cubes (`#8C7B80`, `#B8AEB2`)
from the snout front (BossFx, the turtle's smoke burst) and the mane scales up 1.15 for 0.15 s. Walk: the charger's
diagonal pairs, heavy. Signature "snorts and gores upward with its curved tusks": wind-up 0.15 s, a snort burst, the
head drops 25, the body sinks 0.03 H and draws back a half step, the mane bristles; strike: the rush 0.25 H and the
head tosses up 35 degrees so the tusk tips sweep up through the player's chest at 0.21 s (strike group `Head`, impact
star at the tusk tips); second beat `FistR` (front hoof) punches 0.12 s later. Gloat: two snorts, the mane bristles,
the head tosses twice.

Portrait: side-on length; check both tusks show as hooks above the snout at az 24 and the face is over 18% (expected
about 30%).

## 4. Molten Gorilla `z5_t4`: Epic, biped bruiser (1), zone 5

**Idea:** a dark rock gorilla with a molten chest showing through cracks, glowing knuckles, and a small volcano for a
head crest. **Personality: the volcano crest.** It smokes (a puff of ash every 2 s) and erupts on every slam and in its
gloat: a Neon flash and four ember cubes.

**Must read (hard):**
1. **Massive shoulders and arms, longer than the legs**: the fists are bigger than the head and hang to knee height
   when lowered.
2. **Short thick bowed legs** under a narrow waist.
3. **The head low and forward between the shoulders** with a heavy brow shelf and the pointed crest on top.

**Stands on:** two short legs in `Body` (a biped with no leg groups, as Frost Byte: the legs are short enough that a
bounce reads, and the walk is Frost Byte's). **Floor contrast:** basalt rock (0.37) on charcoal is weak by itself: the
ash back (a "silverback" in ash), the Neon chest and knuckles, the belly plates and bone toe cubes carry it.

| | |
|---|---|
| Cube, height | 0.26; 32 cubes (8.32 studs) to the crest tip |
| Footprint | 40 w (fists) x 18 d cubes |
| Triangles | target 9,500 |

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | an inverted pear: shoulders x -12..12 at z 22..28, narrowing to hips x -7..7 at z 10; the chest: cracked rock plates with Neon cracks between them; a band of 3 belly plates under the chest; the back and shoulders ash; two short bowed legs, a 1-cube outward step at the knee, feet 7 x 9 with three bone toe cubes | torso x -12..12, y -6..6, z 10..28; legs x 3..9 (mirror), y -3..4, z 2..10; feet x 2..10, y -5..4, z 0..2 | (0, 0, 0) | |
| `Head` | low between the shoulders and forward of them; a brow shelf 2 deep across the top of the face; **the crest**: a stepped cone on the crown (6 x 6 base stepping to 2 x 2) with a 2 x 2 Neon crater at its top | head x -5..5, y -10..0, z 22..30; brow y -12..-10, z 27..29; crest x -3..3, y -6..0, z 30..32 | (0, -3, 24) | Body |
| `FistL` / `FistR` | a 6 x 6 arm from the shoulder, longer than the legs, ash on its top; a 9 x 9 x 9 rock fist, its knuckle row Neon | fist x 11..20, y -9..0, z 10..19; arm from (11, 0, 26) | (+-11, 0, 26) | Body |

| Part | Colour | Notes |
|---|---|---|
| Rock | basalt `#5E5560` (zone 5, exact), `#544C57`, `#685F6A` (3) | the zone colour of this creature (warm dark, s0.10) |
| Ash back, shoulders, arm tops | `#8C7B80`, `#9C8C91` | the ash dust as a silverback |
| Face skin | `#7A6A70` | lighter, so the face reads |
| Belly plates | `#E9C47E` / `#F3DDAA` | s0.8 |
| Chest cracks, knuckle row, crater | **Neon** `#FF8A1F` (zone 5 lava) with core `#FFC21A` in the widest cracks | about 5.5% (cap 6%): the knuckle row is the front face's top row only |
| Toes | bone `#D9CFC2` | |
| Knuckle grid | `#3E3842` on the fist fronts below the Neon row | s0.8 |
| Face | eyes 3 x 3 white with ink pupils under the brow shelf, whose stepped lower edge is the angry brow; mouth x -4..4, z 22..25: square teeth top and bottom, pink inside | |

Glow: the brief's chest and knuckles, plus the crater (its element). Originality: no famous giant-ape poses on
buildings, no lava-monster with a fire head; the volcano crest is a small rock cone, never flames.

**Motion (biped, Frost Byte's set; trailing part: none of its own; the fists lag the bounce 0.1 as Frost Byte's).**
Guard: fists up, a slow heavy bounce; **the crest puff:** every 2 s one ash cube rises 0.1 H from the crater and fades
(BossFx). Walk: Frost Byte's, heavier (0.95 squash on each contact), arms swinging +-18. Signature "slams both glowing
knuckles into the ground in front of the player": wind-up 0.15 s, both arms raised over the head (arm angle 200), the
body rises and stretches 1.05 tall, the knuckles pulse once; strike: both fists hammer down in 0.06 s to the pad in
front of the player (they stop at the pad, never through), the body squashes 0.88, **the crest erupts** (crater flash,
4 ember cubes up), a ring of 6 lava cubes and 4 ash cubes on the pad at the impact (strike group `FistR`, impact star
between the fists at the player's shins); second beat 0.12 s later `FistR` uppercuts 0.25 H. Gloat: two chest thumps
and a big eruption.

Portrait: wide shoulders; the head is small (Epic: a quarter to a third). Check the face is over 18% and both fists are
inside the frame.

## 5. Magma Hydra `z5_t6`: Mythic, rearing swayer (5), zone 5

**Idea:** a three-headed lava serpent rising from its own coils: one thick body splitting into three necks, three
matte heads in red, orange and gold, glowing cracks running down the body and over the heads. The two outer heads do
the punching. **Personality: the three heads bicker.** Every 3 s in its idle the two outer heads turn and snap at each
other, and the middle head (the boss) knocks them apart; in its gloat all three roar together. Each head has its own
temper: the red middle head the chief (biggest brow, a crest of three basalt spikes), the orange head a hothead (its
brow drops hardest), the gold head a sneak (a lopsided grin).

**Must read (hard):**
1. **Three necks and three heads** branching from one body, all at the top of the silhouette, the middle one highest:
   a trident at 64 px.
2. **A thick coiled serpent base** on the floor, **no legs or feet of any kind**.
3. **Each head a long wedge snout** with its own full face (eyes, brow, mouth).

**Stands on:** its coils (two stacked rings), as Dune Cobra. **Floor contrast:** scorched brick body (value 0.64) and
bright matte heads on charcoal: strong. The coils are brick, not basalt.

| | |
|---|---|
| Cube, height | 0.40; 35 cubes (14 studs) to the middle head's crest |
| Footprint | 36 w (outer heads) x 24 d cubes |
| Triangles | target 13,000 (three faces: two shades per colour only, lesson 5; drop the coil's belly-plate seams first) |

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | two stacked stepped coils, the tail tip curled out at the back; belly plates on the coils' outer faces; Neon cracks | x -12..12, y -9..13, z 0..9 | (0, 0, 0) | |
| `Upper` | the thick body rising from the front of the coils, 12 w x 9 d, belly plates down its front; at the top it widens into the "shoulders" where the three necks branch | column x -6..6, y -6..3, z 8..20; shoulders x -10..10, y -5..3, z 18..23 | (0, -2, 9) | Body |
| `Head` (middle, red) | a 6 x 6 neck straight up from the shoulders' middle; a wedge head, the snout 2 longer than the outer heads'; a crest of three basalt spikes (2 x 2, 2 to 3 tall) on its crown | neck x -3..3, y -4..2, z 23..26; head x -6..6, y -13..2, z 25..33; crest x -1..1, y -4..2, z 33..35 | (0, -1, 24) | Upper |
| `FistL` (+x, orange) / `FistR` (-x, gold) | the outer heads: a 5 x 5 neck from the shoulders out and forward (a stepped curve), a wedge head 9 w x 11 d x 8 t; each 1.8x as wide as its neck (the fist rule) | neck from (8, -1, 22) to (12, -6, 23); head x 9..18, y -15..-4, z 18..26 | (+-8, -1, 22) | Upper |

| Part | Colour | Notes |
|---|---|---|
| Body, coils, necks | scorched brick `#A2402E` (zone 5, exact), `#8E3726` (2) | the zone colour of this creature |
| Belly plates | `#E9C47E` / `#F3DDAA` | s0.8 (the drake's) |
| Middle head | red `#D33A26`, `#BD3020` | matte |
| Left head | orange `#E8742A`, `#D46420` | matte; never alarm orange `#FF6A00` |
| Right head | gold `#E8B43A`, `#D49E2A` | matte; not shop gold `#FFC21A` (that cell is the drake's lava Neon) |
| Crest spikes, brows | `#3E3842` dark basalt, ink brows | |
| Cracks | **Neon** drake cracks down the column and coils and over each head (two per head), `#FF8A1F` with `#FFC21A` core | |
| Eyes, mouth insides | **Neon** (style guide s5 note: "Neon cracks, eyes and mouth-insides on all three heads"): eye whites `#FFC83D` (zone 5 core), mouth insides `#FF8A1F` | with the cracks about 11 to 13% (cap 15%) |
| Knuckle grid | the outer heads' snout fronts: every third row and column one shade darker | s0.8 |
| Face (each head) | eyes 4 x 4, Neon core whites with a **matte ink pupil** 1 x 2 inner lower (the pupil stays ink so the faces read); stepped ink brows (middle 2 thick, orange dropping 2 to the middle, gold one side raised); open mouths with square bone `#D9CFC2` teeth top and bottom, Neon lava inside; the gold head's mouth lopsided (its outer end 1 higher) | a head is never solid Neon (s5) |

Aura: Mythic, 12 pink cubes; the pulse is on the cracks. Originality: a many-headed water serpent of myth is generic;
the hydras known in games are green or blue on legs. Ours is lava-brick on coils, three coloured heads with their own
tempers, the outer heads boxing. Never more than three heads, never legs, never a flame.

**Motion (swayer; trailing part: the outer heads, which follow `Upper`'s sway lagging 0.12 of a cycle, +-6 degrees of
yaw).** Guard: the swayer's sway on a 1.0 s sine; the outer heads weave. **The bicker (a pad extra, every 3 s in the
idle):** `FistL` and `FistR` yaw 25 inward toward each other in 0.06 s and snap (pitch 8 down, 0.06 s) at each other,
the middle `Head` pitches 12 down at them in 0.06 s, both outer heads snap back out. Walk: a glide on the coils
(Body yaw +-8, Upper counter-sways lagging 0.12), as Dune Cobra's. Signature "the middle head roars; the two outer
heads strike one after the other": wind-up 0.15 s, `Upper` rears back 20, the middle head pitches up 20 (the roar,
cracks pulse once), the outer heads draw back (pitch +30); strike: a lunge 0.2 H and `FistR` (gold) strikes 0.25 H to
the player's chest at 0.21 s (pop 1.1, not 1.2: it carries a face; impact star at its snout); second beat `FistL`
(orange) 0.12 s later. Gloat: all three heads up, roaring, the middle crest shaking.

Portrait: wide; the middle face is about 25% of the width and the three faces together over 50%. Check the outer heads
do not cover the middle face at az 24.

## 6. Moon Mite `z6_t1`: Common, squat stomper (2), zone 6

**Idea:** a small grey moon-rock bug, a cratered dome on four stubby legs, one huge eye under one heavy brow, two
antennae with glowing ball tips. **Personality: the cyclops glare.** Its one eye is half its face and its single brow
does all the acting: it squints before every headbutt.

**Must read (hard):**
1. **One big round eye** taking about half the front of the dome; no second eye.
2. **Two antennae** with ball tips, rising above the dome (the tips are the top of H).
3. **A round cratered dome on short bug legs** (4 legs in `Body` + the 2 fist arms = a bug's six limbs).

**Stands on:** four stubby legs; the dome's underside is 2 off the floor. **Floor contrast:** moon rock (value 0.83)
on deep blue: strong.

| | |
|---|---|
| Cube, height | 0.20; 20 cubes (4 studs) to the antenna tips; the dome's top at 15 |
| Footprint | 28 w (fists) x 18 d cubes |
| Triangles | target 5,000 (the craters are pits, not bumps: lesson 2) |

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | the dome's back half and underside; 4 or 5 craters (stepped 1-deep pits 3 x 3 and 4 x 4 with a lighter 1-cube rim); four stubby 2 x 2 legs, two a side, bending out to the floor with a dark toe cube | dome centre (0, 1, 8), r 7.5 (x -8..8, y -7..9, z 2..15); legs x 6..9 (mirror), y -2..6, z 0..4 | (0, 0, 0) | |
| `Head` (frog-style: the dome's front) | the front half of the dome in front of y 1, carrying the eye, the brow and the mouth; the family star on its top in matte gold | y -8..1, z 2..15 | (0, 1, 8) | Body |
| `Sig` (antennae) | two 2 x 2 stalks from the dome's top, curving forward and out, each tipped with a 2 x 2 x 2 Neon ball | stalks x 2..4 (mirror), y -3..-1, z 15..18; balls z 18..20 | (0, -2, 15) | Head |
| `FistL` / `FistR` | the front pair of limbs: a 3 x 3 arm from the dome's sides, a 6 x 6 x 6 fist with the gold band and the knuckle grid | fist x 8..14, y -9..-3, z 3..9; arm from (7, -2, 8) | (+-7, -2, 8) | Body |

| Part | Colour | Notes |
|---|---|---|
| Moon rock | `#B9C0D4` (zone 6 moon rock, exact), `#A8AFC4`, `#C8CEDF` (3) | the zone colour of this creature |
| Crater floors, rims | `#8E95AA`, `#D6DBE6` | |
| Legs, stalks, toes | `#4A5068` | |
| Antenna balls | **Neon** `#FFD83A` (the golem's star, saturated) | about 1% (cap 3%) |
| Family star | matte gold `#F8CF55`, 5 cubes on the dome's top front | s0.8 (matte: the balls use the glow) |
| Gold bands | `#F0B429` / `#D99A1C` | s0.8 |
| Knuckle grid | `#8E95AA` | s0.8 |
| Face | **one eye (named, the brief's):** 8 wide x 7 tall at x -4..4, z 7..14, white with a yellow iris 4 x 4 `#F1D417` and an ink pupil 2 x 3 at the iris's lower middle; **one brow** 2 thick across the eye's top, stepped down to the middle (it reads as a single scowl); mouth x -3..3, z 3..6: an underbite, the lower jaw 1 proud with two square teeth pointing up, pink inside | |

Glow: the antenna balls. Originality: a one-eyed minion character is famous (yellow, goggles, overalls); ours is grey
moon rock with craters, a bug's legs, no goggles or clothes, a scowl not a smile. Never yellow skin, never goggles.

**Motion (squat; trailing part: the antennae `Sig`, pitch +-15, lag 0.12: they whip on every hop).** Guard: the
squat's, a small hop each ring. Walk: the beetle's, quick little steps, the antennae whipping. **The squint:** the
`Head` squashes (1.04 wide, 0.85 tall) for 0.12 s every 2.5 s in the idle and on every wind-up. Signature "squints its
one big eye and headbutts, antennae whipping": wind-up 0.15 s, the squint, the body rocks back 15, the antennae swing
back 30; strike: a hop forward a half step and 0.08 H up, the dome's front lands at the player's chest at 0.21 s
(strike group `Head`, impact star at the brow), the antennae whip forward lagging; second beat `FistR` jabs 0.25 H.
Gloat: the antennae spin round twice (yaw 360 each, stepped 45), a happy hop.

Portrait: round; the eye alone is about 40% of the width. Fine.

## 7. Orbit Jelly `z6_t2`: Uncommon, tentacled floater (7, batch B's), zone 6. **Build first**

**Idea:** a floating violet jellyfish like a small planet: a domed bell, a fringe of hanging tentacles, and a ring of
eight yellow cubes orbiting it. Two long tentacle arms end in fists. **Personality: the smug little planet.** Its ring
is always going round it; it watches you with half-lidded smug eyes and a sideways smirk, and in its gloat it spins
its whole bell round once to show off.

**Must read (hard):**
1. **A dome bell**, wider than it is tall, with a scalloped rim.
2. **A fringe of thin hanging tentacles** under the bell, of uneven lengths, wavy, **no feet**: nothing under the bell
   is thicker than 2 x 2, no two strands hang side by side as a pair, and the tips end at different heights.
3. **The ring of 8 yellow cubes** circling the bell, wider than the bell, tilted like a planet's ring.

**Floats:** 0.08 H above the pad (the floater's hover); the lowest cubes are the tentacle tips, at uneven heights.
**Floor contrast:** violet on violet floor plates is the risk: the bell is lighter and pinker than the floor's
violet (`#C58CF2`, value 0.95), its top third pale (`#E6D2FC`), the tentacles pink; the yellow ring.

| | |
|---|---|
| Cube, height | 0.22; 24 cubes (5.28 studs) to the bell's top; floats 0.08 H above the pad (not in the mesh) |
| Footprint | 28 w (the ring) x 28 d cubes |
| Triangles | target 6,500 |

Groups as Tangle Squid (`Legs`, `Body`, `Head`, `Sig`, `FistL`, `FistR`), so the floater's Geo layout fits:

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Legs` (the fringe) | 8 thin tentacles, 2 x 2, hanging from a ring of radius 6 under the bell, each a zigzag ribbon (one cube sideways every 3 rows, alternating), lengths 8, 11, 9, 10, 8, 11, 9, 10 round the ring; pink, lighter tips | x -7..7, y -6..7, z 0..11 | (0, 0, 11) (their root) | Body |
| `Body` | the bell's underside and its scalloped rim: a band 2 tall with 2 x 2 lobes hanging 1 lower every 3 cubes; deeper violet inside | x -10..10, y -9..10, z 10..13 | (0, 0, 0) | |
| `Head` (the bell) | the dome above the rim, stepping in to a top layer x -5..5; the face on its front lower half; a pale highlight on the top third; the family star in Neon on the top | x -10..10, y -9..10, z 13..24 | (0, 0, 13) | Body |
| `Sig` (the ring) | 8 blocks of 3 x 3 x 3 on a circle of radius 13 round the bell centre (0, 0, 17), tilted 15 degrees (higher at the back), alternating yellow and gold; no cubes joining them (a detached part, s5: 8 pieces) | x -14..14, y -14..14, z 14..21 | (0, 0, 17) | Head |
| `FistL` / `FistR` | two long arm tentacles 3 x 3 from the bell's front sides under the rim, curving out, forward and up, ending in 6 x 6 x 6 fists with the gold band | fist x 9..15, y -13..-7, z 9..15; arm from (6, -5, 11) | (+-6, -5, 11) | Body |

| Part | Colour | Notes |
|---|---|---|
| Bell | `#C58CF2`, `#B57BE8`, `#D29FF6` (3) | violet, lighter and pinker than the floor's `#7A63D6` (s0.10) |
| Bell top third | `#E6D2FC` | the highlight |
| Bell inside, rim | `#8E5BD0` | |
| Tentacles, arms | `#F08AD8`, tips `#F8C6EC` | |
| Ring | yellow `#F1D417` (face kit), gold `#F0B429` | matte (s5: Orbit Jelly's ring is a matte detached part of 8) |
| Family star | **Neon** `#FFD83A`, 5 cubes on the bell's top | about 0.6% (cap 3%) |
| Gold bands | `#F0B429` / `#D99A1C` | s0.8 |
| Knuckle grid | `#B05FA0` | s0.8 |
| Face | **smug half-lidded eyes (named exception):** 3 wide x 3 tall white with the top row a bell-coloured lid 1 proud, ink pupils 1 x 2 looking to the +x side; a stepped brow; mouth x -4..4, z 13..16 on the bell front: a smirk, its +x end 1 higher, square teeth, pink inside | |

Glow: the star only. Originality: no famous sea-jelly cartoon pink bells with stings; ours is a planet with a ring,
boxing arms and a smirk.

**Motion (floater, batch B's set; trailing part: the fringe `Legs`, the floater's curl; the ring is NOT a trailing
part).** Guard: float 0.08 H, a 0.02 H bob, the fringe curling in two poses every 0.3 s, fists weaving. **The ring
orbit:** `Sig` yaws in stepped 15-degree ticks every 0.12 s (the stepped motion rule; the alternating colours make a
tick visible: a 45-degree tick would land on the same picture), always, in every move. Walk: the floater's glide.
Signature "spins its cube ring fast and slaps with both tentacle fists": wind-up 0.15 s, the ring ticks every 0.03 s,
both fists swing back and up over the bell, the bell leans back 10; strike: `FistR` slaps over and down to the player's
chest at 0.21 s (pop 1.2), `FistL` 0.12 s later; the ring stays fast until the recover, then slows. Gloat: the bell
spins 360 (yaw, stepped 45 every 0.06 s) with the ring fast, the smirk to the camera.

Portrait: the ring makes it wide; the face is about 35% of the width. Check at 64 px that the fringe reads as a fringe
(many strands), not as legs: if it reads as legs, the strands go thinner (1 x 2) and more uneven, never fewer.

## 8. Comet Hound `z6_t3`: Rare, tailed striker (3), zone 6. **Shares the scorpion's rig**

**Idea:** a deep-blue space dog, a scrappy over-excited thug pup, crouched like a boxer, its star-speckled fur
running back into a streaming white-blue comet tail longer than its body. **Personality: the scrappy pup:** one ear
up, one ear flopped over, the tongue lolling out of the side of its toothy grin, and its tail wags (fast) in the guard.

**Must read (hard):**
1. **A dog's head:** a long square muzzle (6 long) with the mouth on its front, and **two ears, one up and one
   flopped**.
2. **Four legs:** folded haunches with the hind paws visible on the floor in front of them, front paw-fists up.
   **The body is a clear block with a back line, never a lump** (batch B's fox).
3. **The comet tail** streaming **up and back**, longer than the body, splitting into 3 streaks at its end. It never
   curls forward over the back and never ends in a ball.

**Stands on:** hind paws and haunches. **Floor contrast:** deep blue on a deep blue floor is the risk: the blue is a
brighter royal blue `#2B55D0`, the chest, belly, muzzle, socks and paw palms are white-blue `#DDEBFF`, and the tail is
white-blue: the lower edge and the tail read light on the floor.

| | |
|---|---|
| Cube, height | 0.26; 26 cubes (6.76 studs) to the top of the tail streaks |
| Footprint | 24 w x 39 d (with the tail) cubes |
| Triangles | target 8,000 |

Pivots are the scorpion's x 26/28, the same as Flurry Fox's (so CR-S3 uses the `z2_t2` Geo row):

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | a firm low body with a straight back line, a white-blue chest and belly; haunches folded at the back sides; hind paws in front of them on the floor, white-blue socks | x -6..6, y -4..9, z 3..12; haunches x 4..8 (mirror), y 3..10, z 0..7; paws x 4..8, y -1..3, z 0..2 | (0, 0, 0) | |
| `Head` | a block head; **the muzzle** 6 w x 6 long x 5 t forward of it, white-blue; ears: the +x ear upright (stepped 4, 3, 2, 1 wide, 5 tall), the -x ear upright for 2 rows then bent outward and hanging down the side 4 cubes; a pink tongue 2 x 3 hanging out of the mouth's -x corner | head x -6..6, y -9..-1, z 8..17; muzzle x -3..3, y -15..-9, z 8..13; ears x 2..6 (mirror), y -6..-4, z 17..22 | (0, -1, 9) | Body |
| `FistL` / `FistR` | the front legs raised in guard like the gecko's: a 3 x 3 blue leg with a white-blue sock, a paw-fist 6 x 6 x 5 with the gold band at the wrist and white-blue toe pads | fist x 6..12, y -12..-6, z 6..11; leg from (5, -2, 8) | (+-5, -1, 8) | Body |
| `TailA` | the tail root, 5 x 5, from the rump up and back, blue fading to white-blue; the comet's head here: 4 Neon cyan cubes | from (0, 9, 7) to (0, 13, 15) | (0, 7, 10) | Body |
| `TailB` | **the streak**: a plume 6 wide at its root, tapering, streaming up and back, splitting into 3 streaks (2, 2, 1 wide) of different lengths, the outer ones angled 15 out; 4 Neon sparkle cubes along it | x -5..5, y 12..24, z 14..26 | (0, 12, 19) | TailA |

| Part | Colour | Notes |
|---|---|---|
| Blue fur | `#2B55D0`, `#2448B8`, `#3463DA` (3) | royal blue, brighter than the floor's navy (s0.10) |
| Star speckles | single cubes `#FFE36E` (zone 6 star, exact) and `#F3F5FA` 1 in 12 on the back and head | the zone colour of this creature; matte |
| Chest, belly, muzzle, socks, pads | `#DDEBFF`, `#C8DCFA` | |
| Tail | `#DDEBFF`, `#B8D4FF`, root `#F4F8FF` (matte, the brief's white-blue) | |
| Tail glow | **Neon** cyan `#4FE3E0` (zone 6 cyan), 4 at the comet's head and 4 along the streak | about 1.5% (cap 6%: the brief's "a few") |
| Family star | **Neon** `#FFD83A`, 5 cubes on the -x shoulder | s0.8 |
| Gold bands | `#F0B429` / `#D99A1C` | s0.8 |
| Inner ears, tongue | pink `#F197BA` | |
| Knuckle grid | `#1E3FA0` | s0.8 |
| Face | eyes 3 x 3 white at x +-(1..4), z 12..15, ink pupils 1 x 2 inner lower, a stepped brow dropping to the middle; mouth on the muzzle front x -3..3, z 8..11: square teeth top and bottom, pink inside, the tongue hanging from the -x corner; no nose | |

Glow: inside the Rare 6%. Originality: no space suit, no helmet, no famous space-dog mascot; the lopsided ears, the
tongue and the comet tail are ours.

**Motion (the scorpion's set and Geo row, unchanged; trailing part: the tail, exactly as the scorpion's).** Guard: the
scorpion's, plus **the wag:** `TailA` yaws +-10 at 4 Hz (stepped, 0.12 s per side) layered on the guard. Walk: the
scorpion's. Signature "pounces with its comet tail streaking behind and swipes with a paw-fist": wind-up 0.15 s, the
body dips 0.04 H and draws back, the tail sweeps back flat (TailA -30, TailB -20), the head lowers 10; strike: a pounce
a half step forward and 0.06 H up, the tail streaming straight back, `FistR` swipes across (yaw 40 inward, pitch -30)
to land at the player's chest at 0.21 s (pop 1.2, impact star at the paw, a burst of 4 star cubes `#FFE36E`); second
beat `FistL` jabs 0.12 s later. Gloat: sits back, the tail wags fast, the head tilts 10 with the tongue out.

Portrait: the tail rises behind; check the face is over 18% (expected about 30%) and both ears show in the 64 px
silhouette, one up and one hanging.

## 9. Nebula Ray `z6_t4`: Epic, rearing swayer (5), zone 6

**Idea:** a manta ray standing upright on a coiled spring of its own whip tail, a flat wide diamond of pink with
purple cloud patterns and a few stars, its wingtips curled into fists, two rolled horn-fins at the top of its head.
**Personality: the spring.** It bounces on its coiled tail like a spring (the coil squashes and stretches on every
bob), and its wings ripple in a slow wave.

**Must read (hard):**
1. **A flat wide diamond** with pointed wings, **wider than it is tall** (wingspan 36) and **thin from the side**
   (4 deep at the middle, 2 at the edges).
2. **The thin whip tail:** it stands on its tail coiled into a flat stepped spring, and the whip end flicks up behind.
3. **Two rolled horn-fins** (cephalic fins) at the top corners of the head.

**Stands on:** the coiled tail (two stepped loops on the floor), nothing else. **Floor contrast:** pink on deep blue:
strong. The coil and the lower wings are pink, not purple (purple sits near the floor's violet).

| | |
|---|---|
| Cube, height | 0.26; 32 cubes (8.32 studs) to the top of the horn-fins |
| Footprint | 36 w (wingtip fists) x 16 d cubes |
| Triangles | target 9,500 (the disc is flat: merges well; the cloud patches are big blobs, not single cubes) |

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | the tail: a flat spring of two stepped loops (3 x 3 section) on the floor; from its front a 3 x 3 stalk up to the disc; from its back the whip end, 2 x 2 then 1 x 1 (2 wide on the centre line, lesson 3), curving up behind to a tip | coil x -6..6, y -5..7, z 0..5; stalk x -1..2, y -2..1, z 5..11; whip from (0, 7, 3) to (0, 11, 13) | (0, 0, 0) | |
| `Upper` | the disc: a diamond standing upright, widest (x -10..10) at z 20, tapering to x -2..2 at z 11 and at z 30; 4 deep at the middle (y -3..1), 2 at the edges; the pale belly patch on its front below the face | x -10..10, y -3..1, z 11..30 | (0, -1, 11) | Body |
| `Head` | the front lobe: a plate 2 proud of the disc's upper front carrying the face; **the horn-fins**: two 3 x 3 lobes rolled forward (a stepped curl, 3 cubes round) on the top corners | plate x -7..7, y -5..-3, z 18..28; fins x +-(4..7), y -6..-2, z 27..32 | (0, -3, 20) | Upper |
| `FistL` / `FistR` (the outer wings) | each wing's outer half, from x 10 to 17, stepping thinner, its tip **curled forward and in** into a 6 x 6 x 6 fist with the gold band | wing x 10..17, y -2..0, z 14..26; fist x 12..18, y -8..-2, z 15..21 | (+-10, -1, 20) | Upper |

| Part | Colour | Notes |
|---|---|---|
| Pink | `#E86FB5`, `#D95FA6`, `#F282C4` (3) | the main colour |
| Cloud patches | `#8A4FD0`, `#A066E0`: 6 to 8 big stepped blobs (6 to 12 cubes across) over the disc's back and wing tops | purple; never on the coil or the lower wing edges (s0.10) |
| Belly patch, wing undersides | `#F8C6E4` | |
| Stars | `#F3F5FA` single cubes 1 in 15 on the patches; the family star **Neon** `#FFD83A` on the disc's back centre and one on the front above the belly patch | about 1.5% (cap 6%) |
| Horn-fins | `#8A4FD0` with `#F282C4` inner curl | |
| Gold bands | `#F0B429` / `#D99A1C` | s0.8 |
| Knuckle grid | `#B04A8C` | s0.8 |
| Face | eyes 3 x 3 white at x +-(2..5), z 24..27, ink pupils, a stepped brow dropping to the middle; **a wide mouth** x -5..5, z 19..22 (a manta's): square teeth top and bottom, pink inside | |

Glow: the stars only (no element named). Originality: no famous water-type ray mascot (blue, with a small fish on
it); ours is pink and purple, upright on a spring tail, boxing with its wingtips.

**Motion (swayer; trailing part: the wings `FistL` / `FistR`, which ripple: pitch +-6 a quarter cycle behind
`Upper`'s sway).** Guard: the swayer's sway, plus **the spring:** `Body` squashes 0.92 / stretches 1.06 tall on each
bob (2 a second; inside the 1.2 limit), `Upper` riding up and down with it. Walk: a glide on the coil (as Dune
Cobra's), the wings rippling. Signature "folds its wings forward and claps both wingtip fists together": wind-up 0.15
s, `Upper` rears back 20, the wings spread back (yaw 30 outward), the coil squashes 0.85; strike: the coil springs
(1.1 tall), a lunge 0.2 H, both wing fists swing forward and in (yaw 70 inward) and clap together at the player's chest
at 0.21 s (impact star between them, both pop 1.2); second beat a smaller clap 0.12 s later. Gloat: three big bounces
on the spring, the wings fanning.

Portrait: wide and flat; the face is about 35% of the width. Check from az 24 that the disc still reads flat (not a
block) and the whip end shows behind.

## 10. Void Mantis `z6_t5`: Legendary, biped bruiser (1, legged), zone 6

**Idea:** a tall black-violet mantis, a triangular head with two big glowing magenta eyes, heavy saw-edged blade
forearms folded in front of its chest, each ending in a fist, a long abdomen behind. **Personality: the head tilt.**
Every 1.5 s in its guard its triangular head snaps 20 degrees to one side, holds, and snaps to the other: curious and
creepy. It holds its blades folded up in a praying guard.

**Must read (hard):**
1. **Raptorial forearms as the fists:** an upper arm forward from the shoulder, a heavy forearm folded up in front of
   the chest with a **saw edge** (a row of light cubes stepping out every 2 cubes along its outer edge), ending in a
   block fist.
2. **A triangular head**, wide at the top with the two big eyes on its top corners, narrowing to the mouth at the
   bottom; two thin antennae.
3. **A tall thin body on two thin legs** with a **long segmented abdomen** hanging behind it.

**Stands on:** two thin legs (`LegL` / `LegR`, the legged set) with a backward step at the knee. **Floor contrast:**
darker than the floor (value 0.24 against 0.45 to 0.85), outlined by lilac blade edges and top-edge rims, the magenta
eyes and the gold bands.

| | |
|---|---|
| Cube, height | 0.30; 36 cubes (10.8 studs) to the head's top; antennae to 40 (+0.11 H, inside +0.3 H) |
| Footprint | 30 w (fists) x 34 d (the abdomen) cubes |
| Triangles | target 11,000 (thin parts: few faces; the saw edge is the one ragged outline, keep it to the blades) |

| Group | What | Extent | Pivot | Rides |
|---|---|---|---|---|
| `Body` | the thorax, upright and narrow, a waist at its bottom; a thin neck; folded wings on the back, layered 1-deep violet panels lying along the abdomen's top | thorax x -5..5, y -4..4, z 16..30; waist x -3..3, z 14..16; neck x -2..2, y -2..1, z 30..32; wings x -4..4, y 4..14, z 18..24 | (0, 0, 0) | |
| `LegL` / `LegR` | thin legs 3 x 4, a 1-cube backward step at the knee (z 8), feet 5 x 7 with 2 claw cubes forward | x 2..5 (mirror), y -2..2, z 2..15; feet x 1..6, y -4..3, z 0..2 | (+-4, 0, 15) | Body |
| `Head` | the triangle: widest x -8..8 at z 34..36, stepping in 1 a side per row to x -2..2 at z 29; 6 deep; the eyes on its top corners; antennae 2 x 2 (centre-line rule) from the top centre curving back and up | x -8..8, y -6..0, z 29..36; antennae x -2..2, y -3..1, z 36..40 | (0, -2, 31) | Body |
| `Sig` (the abdomen) | segmented, darker band every 3 rows, widest x -5..5, from the waist back and down to a 2 x 2 tip, its end lifted 1 | from (0, 4, 15) to (0, 18, 9) | (0, 3, 15) | Body |
| `FistL` / `FistR` | a 3 x 3 upper arm forward and down from the shoulder; **the blade forearm** 4 w x 5 t folded up in front of the chest, the saw edge along its outer edge (lilac); the gold band; an 8 x 8 x 8 fist | upper arm from (6, -1, 28) to (8, -8, 22); forearm up to the fist; fist x 7..15, y -13..-5, z 20..28 | (+-6, -1, 28) | Body |

| Part | Colour | Notes |
|---|---|---|
| Black-violet | `#2A1E3C`, `#23192F`, `#33254A` (3) | value under 0.25 (s0.10) |
| Rims (top edges of thorax, head, arms) | `#5A3E80` | |
| Blade saw edge, wing veins | lilac `#C9A6FF` | light outline against the floor |
| Abdomen bands | `#4A3466` | |
| Eyes | **Neon** magenta `#FF2EC8`, 4 x 4 each, no pupil (style guide s5: Void Mantis's magenta) | |
| Family star | **Neon** `#FFD83A`, 5 cubes on the thorax front | |
| Antenna tips | **Neon** magenta 2 x 2 | eyes + star + tips about 3% (cap 10%) |
| Gold bands | `#F0B429` / `#D99A1C` | s0.8 |
| Knuckle grid | `#160F20` | s0.8 |
| Face | the eyes as above; a stepped ink brow can't sit on dark violet, so the brow is a lilac `#C9A6FF` stepped ridge over each eye dropping to the middle; mouth at the triangle's point x -2..2, z 29..31: square white teeth, pink inside, two dark mandible cubes either side | |

Aura: Legendary, 6 orange cubes. Originality: no famous mantis fighter (green, martial-arts master); ours is
black-violet with glowing magenta eyes, gold bands and boxing fists on its blades. Never green.

**Motion (biped + legs, Timber Bear's `legged` set; trailing part: the abdomen `Sig`, pitch +-5, lag 0.15, riding
`Body`).** Guard: the praying stance: fists up in front of the chest (the biped's guard), a light bounce; **the head
tilt:** `Head` rolls 20 to one side in 0.06 s, holds 0.6 s, rolls to the other, every 1.5 s (stepped). Walk: the
compass walk with legs (feet planted by the lowest corner), long careful steps, the abdomen lagging. Signature
"crosses both blade forearms in an X slash, ending in its fists": wind-up 0.15 s, both arms raised high and out (arm
200, yaw 30 out), the head tilts 20, the eyes pulse; strike: a half step in and both arms slash down and across in
0.06 s, `FistR` passing in front of `FistL`, crossing in an X at the player's chest at 0.21 s (impact star at the
crossing, both pop 1.2); second beat both fists punch out of the X 0.12 s later. Gloat: blades folded, a slow full head
tilt both ways, the antennae twitch.

Portrait: tall and thin; the head's triangle is wide. Check the folded fists do not cover the face at az 24 (batch A's
Roo lesson) and the face share is over 18% (expected about 30%).

## 11. The Never list, checked (style guide s8 and s5)
| Rule | Batch C |
|---|---|
| Cubes only, no studs, no curves, matte | every sheet: stepped cubes; coils, spirals, tusks, the ring and the comet streaks are stepped |
| A boss built as one part per cube | no: one mesh per group |
| Solid-Neon head or face; Neon face | none: Neon only on the newt's ember row, bat's and boar's cracks, gorilla's chest, knuckles and crater, hydra's cracks, eye whites and mouth insides (pupils matte), mite's antenna balls, the zone 6 stars, hound's tail cubes, mantis's eyes and antenna tips |
| An aura below Legendary | none: auras on Void Mantis (Legendary) and Magma Hydra (Mythic) only |
| A zone colour copying Huss red, alarm orange, shield cyan | none: reds `#D33A26` and brick; oranges `#E8742A`, `#F07A2A`, `#F08A2E`; cyan `#4FE3E0` (zone 6's own) on the hound's tail only |
| Resembles a known character or another game's | checked per sheet; closest risks named: Moon Mite (one-eyed minion), Void Mantis (mantis fighter), Molten Gorilla, Magma Hydra, Nebula Ray, Comet Hound |
| A costume the brief does not name | none: no hats, capes, suits, goggles or props; the gorilla's crest and the jelly's ring are anatomy and the brief's ring |
| Bending meshes, slow motion, leaving the pad, camera takeover, projectiles | none: rigid group turns; ember sprays, smoke and the eruption are bursts at a point; the hound's pounce and the mite's hop stay on the pad |
| Letters or numbers on a model | none |
| Glow over the tier cap | all under: newt 1.5% (3), bat 0.5% (3), boar 4% (6), gorilla 5.5% (6), hydra 11 to 13% (15), mite 1% (3), jelly 0.6% (3), hound 2% (6), ray 1.5% (6), mantis 3% (10) |
| Ember Drake's rule: no flame anywhere | none of zone 5 has a flame cube; the crater and cracks are Neon cubes, never flame shapes |

## 12. What this changes for other tasks (patches wanted, not made)
- **CR-S3 (animator-vfx):** Geo rows from the measured pivots (the newt and hound use `z2_t2`'s); eight sig files;
  pad extras: the bat's nod-off, the hydra's bicker, the mantis's head tilt, the mite's squint (Head squash), the
  ray's spring (Body squash), the hound's wag; the jelly's ring tick (`Sig` stepped yaw, as the sphinx disc) inside
  the floater set **that CR-S2 writes** (if type 7 is not in by CR-S3, the jelly waits; it never borrows the flyer).
  The flyer `trail` riding `Head` (the bat's ears; batch B's parrot trail rides `Body`).
- **BossFx / `Config/BossFx.lua` (CR-S3):** the newt's fuse-run (the owl's colour-step code, a table of 5 pieces, a
  lit and a dim colour, a step time), the boar's snort burst and the gorilla's crest puff and eruption (the turtle's
  smoke burst with its own counts).
- **`Skins/brickbrawl/Effects.lua`** (its owner): `creatureFx.z5_t1.fuse = { lit, dim }`, the burst colours for
  `z5_t3`, `z5_t4`, `z6_t3` as tokens; never literals in code.
- **`Skins/brickbrawl/Models.lua`:** rows for the ten (`bodyType` 7 for `z6_t2`); the newt's five Neon pieces listed
  so `SetupBosses` welds them and leaves them untextured.
- **CR-M3 (modeler):** `m6c-atlas.png` + `m6c_atlas_cells.json` (s0.12); `m6c_specs.py` / `build_m6c.py` as batch
  B's, output in `assets-src/models/m6/c/` and `assets-src/renders/m6/c/` with `m6c_render_sheet.png`: ten creatures,
  under each **two** 64 px silhouettes (fists shown, fists hidden) and the floor render (s0.10); the per-creature
  three-feature table in `verification/m6-cr-m3-models.md` (s0.11).
- **`studio/checks/StandIns.lua`:** after batch C the zone stand-in count is 0 (the plan's line).

## 13. For the manager's playtest (stills can't judge these)
Does the newt's fuse-run read as a fuse? Does the bat's nod-off read as sleepy, not broken? Does the boar's snort and
bristle feel hot-headed? Does the gorilla's eruption on the slam land? Do the hydra's heads look like they bicker? Does
the mite's squint read with one eye? Does the jelly's ring read as orbiting (not flickering) at 15-degree ticks? Does
the hound's wag and tongue read as a scrappy pup? Does the ray's spring bounce read as a spring? Does the mantis's head
tilt feel creepy-curious? And on the real floors: are the dark zone 5 creatures and the blue and violet zone 6 ones
easy to see?
