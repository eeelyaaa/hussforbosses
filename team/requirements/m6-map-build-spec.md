# M6 map build spec: direction A, built (art-director, 2026-11-29)

Task M6-A-3. Quality pass: **Look**. Repo: the game repo. Nothing here was run in Studio: every count is arithmetic from the
build scripts and `verification/m5-gate-run.md`, and every phone cost is a budget for PERF-H to measure.
For: modeler-3d KIT-1 (section 2), animator-vfx AMB-1 (2.5, 2.6), lighting-specialist LT-1 (3.10), builder B-HUB (3.1 to 3.3),
PERF-H (section 4), builders B-Z1..Z6 (3.4 to 3.8), B-SKY (3.9), audio AU-2 (2.7), the orchestrator (section 6), LK-M6.
(The plan and the board called this file `requirements/m6-world-build.md`; the task brief named this path. TEAM CALL M6-A3-1.)

**The manager's words (spec).** "for direction do all A. feel free to include some b extras a couple." Earlier, kept: "the
general layout of the map is good, just the decorations of it aren't amazing. super blocky. no life"; "I like the tall walls and
style"; "we need to use the stud texture that roblox games all use".

**Said back: what will be built.**
- Direction A everywhere: studs stay on everything built (walls, floors, lane, kerbs, gates, towers, fences, crates, stalls, trunks,
  pads). Everything that grows, flows or hangs becomes a round low-poly piece from ONE small kit, and things move.
- Three B extras, no more (TEAM CALL R1-a): pennant swags on walls, wall windows plus the colour band, the voxel skull panel on
  the pirate gate.
- **The layout does not change**: walls, lane, kerbs, gates, plots, floor plan, `Config.Zones`, roam areas, hazard ways, walk times.
  No new interactable, no new system. Everything below is scenery.
- Small lights return (TEAM CALL R1-b): built switched off, turned on by the Ambient controller under the rule in 2.6.

Mockups: `requirements/m6-map-mockups/board-1-hub.png` to `board-6-skyline.png`, `contact-sheet.png`. The pictures drift (own
bag, trees in the roam area, a changed far gate): where a picture and this file disagree, this file is the build; section 7
lists every mockup element as built or dropped.

---

## 1. Style guide: the two lines (applied to `team/pack/style-guide.md`, section 4 "Scale and blocks", logged in `decisions.md`)

**Line 1, old:**
`- Everything is boxes. Sizes are whole studs and positions sit on a 1-stud grid, so stud tiles stay whole.`
**new:**
`- Built things are studded boxes (walls, floors, the lane, kerbs, gates, towers, fences, crates, stalls, trunks, pads, plots): sizes are whole studs and positions sit on a 1-stud grid, so stud tiles stay whole. Things that grow, flow or hang (canopies, bushes, flowers, grass, vines, rocks, hills, water, lava, rope, cloth) are round low-poly shapes from the one decoration kit, and the small critters are cube-built from it: flat palette colours, smooth, no studs (they join section 2's smooth list). Manager, 2026-11-29: "for direction do all A". The kit: \`requirements/m6-map-build-spec.md\`.`

**Line 2, old:**
`- Curves are stepped. Rotation is allowed only for: palm fronds and trunk lean (multiples of 15 degrees), awnings,`
`  the X bars on crates, and hazards that roll, swing or orbit.`
**new:**
`- On built things curves stay stepped; the kit's shapes carry the real curves and may be scaled and turned to any angle. Built boxes turn only for: trunk lean (multiples of 15 degrees), awnings, the X bars on crates, windmill sails, and hazards that roll, swing or orbit.`

Nothing else in the guide was edited. Three other sentences now disagree in letter and are read with the pick until the
orchestrator says to align them (section 9, open item O-1): section 4 "Detail comes from stacking ... never from textures or
decals" (one ripple tile on water and lava, 2.4), section 7 "no PointLight glow" (2.6), section 8 "a world block without
[studs]" (kit pieces are in the smooth list by line 1).

---

## 2. The kit

### 2.1 Rules for every kit mesh (KIT-1)
- Headless Blender, scripted (`tools/blender/`, new kit files; no Higgsfield 3D). One object per piece, one FBX per piece or one
  file with all, named exactly as the table. Renders: one sheet of all pieces at one scale beside an avatar-height bar (5 studs).
- **Size:** the bounding box at scale 1 is the "Box" column in studs (X x Y x Z; Y up). Origin: the centre of the box. Flat
  bottom where the piece stands on something; **no bottom faces** (they are never seen).
- **Look:** faceted low-poly, flat shading (no smooth groups across facets), no bevels, no texture, no vertex colour, one material.
  Colour comes from the part's `Color` in the game, so every piece is modelled plain white. Shapes are chunky and a little
  irregular (no perfect spheres): the references are the canopies and boulders in `board-3-zone1.png` A.
- **Triangle cap** per piece is the table's. Thin pieces marked DS are modelled single-sided; the builder sets
  `MeshPart.DoubleSided = true`. If Studio refuses that property, KIT-1 doubles the faces of the DS pieces (their caps double; the
  kit total becomes 2,828) and says so in its evidence.
- **Critters and the skull panel** are cube-built (the bosses' language, merged cubes, interior faces dropped) and stay under 1.6
  studs (critters), so nothing small and cubic can be read as a boss.
- **Collision:** none on any piece (`CanCollide`, `CanQuery`, `CanTouch` false), except `Rock_B` and `Boat`, imported with
  `CollisionFidelity = Box` and built with `CanCollide = true`. If the importer cannot set Box, they do not collide either. Never
  Hull or PreciseConvexDecomposition.
- `RenderFidelity = Automatic`. `CastShadow = false` except where a recipe says "shadow".
- **In the game:** the main session imports the kit (OWN-1 route) into `ServerStorage.KitScratch`, one template MeshPart per piece,
  named as the table. Build scripts never set a MeshId: they clone the template. Ids go into `Dressing.kit.meshes` (2.4) and the
  helper checks the template's `MeshId` contains the skin row's id (as `SetupBosses` does). A missing template prints
  `KIT MISSING <name>` and FAILs the build.

### 2.2 The 27 mesh pieces
"Moves" names the Ambient tag (2.5); "-" means static. Colour roles are `Dressing.fill.zones[n]` roles (unchanged) or
`Dressing.kit.shared` keys (2.4).

| # | Piece | Box (studs) | Tris cap | What it is | Used as (by scale and colour) | Moves |
|---|---|---|---|---|---|---|
| 1 | `Blob_A` | 8 x 6 x 8 | 120 | round faceted blob, flat base | canopy, bush, snow drift, igloo, dome, gate crown | `HFB_AmbSway` (canopies) |
| 2 | `Blob_B` | 10 x 6 x 8 | 160 | three merged lobes, flat base | canopy, bush clump, smoke puff, moss | `HFB_AmbSway` / `HFB_AmbBob` (smoke) |
| 3 | `Cone_Tier` | 8 x 12 x 8 | 120 | three-tier cone | pine, snow tip (small copy on top), poplar spire | `HFB_AmbSway` |
| 4 | `Frond_Fan` (DS) | 14 x 4 x 14 | 160 | eight bent leaves from one centre | palm crown | `HFB_AmbSway` |
| 5 | `Trunk_Curve` | 2.5 x 12 x 5 | 80 | six-sided trunk leaning 2.5 studs over its height | palm trunk | - |
| 6 | `Tuft` (DS) | 2 x 2 x 2 | 24 | five crossed blades | grass, reeds (tall), flames (Neon) | `HFB_AmbSway` (reeds, flames only) |
| 7 | `Flower_Heads` | 4 x 1.5 x 3 | 96 | six flat-petal flowers on short stems | flowers, shells, star bits (Neon) | - |
| 8 | `Cactus` | 5 x 10 x 3 | 140 | rounded saguaro, two arms | cactus | - |
| 9 | `Dead_Tree` | 7 x 12 x 6 | 160 | bare forked tree | dead tree, coral (small, `pop`) | - |
| 10 | `Vine_Hang` (DS) | 4 x 12 x 1.5 | 64 | tapering leaf strip, three strands | vine, seaweed, icicle drape, lava drip, light strip | `HFB_AmbSway` (every second) |
| 11 | `Rock_A` | 5 x 4 x 5 | 48 | chiselled boulder | rock, pebble (small), floating rock | `HFB_AmbBob` (floating only) |
| 12 | `Rock_B` | 8 x 5 x 6 | 80 | wider chiselled boulder | boulder, sea stack, butte (tall) | - |
| 13 | `Crystal` | 5 x 8 x 4 | 60 | three faceted shards | ice, crystal, pylon, ice peak (tall) | - |
| 14 | `Hill_Mound` | 40 x 16 x 30 | 120 | squashed faceted dome | hills, mountains behind walls, grass lip, dune | - |
| 15 | `Mountain_Flat` | 80 x 40 x 6 | 16 | flat three-peak silhouette | far skyline band | - |
| 16 | `Arch` | 16 x 12 x 3 | 100 | chunky half-ring arch | sandstone arch, ice arch, ribs (thin) | - |
| 17 | `Bunting_Run` (DS) | 12 x 3 x 0.4 | 40 | sagging rope with three triangle flags at 1, 5 and 9 studs along | bunting, pennant swags | `HFB_AmbSway` |
| 18 | `Rope_Swag` | 12 x 2.5 x 0.6 | 60 | sagging six-sided rope | gate ropes, dock rope | `HFB_AmbSway` |
| 19 | `Cloth_Banner` (DS) | 6 x 8 x 1 | 32 | bent strip with a swallowtail end | banner, sail, rug, flag | `HFB_AmbSway` |
| 20 | `Awning_Round` | 12 x 3 x 9 | 96 | half-barrel awning cut into six 1-stud slats with 1-stud gaps, scalloped front | striped awning (two copies, 2.3 N-5) | - |
| 21 | `Tyre` | 3 x 1 x 3 | 96 | torus | tyre swing, tyre stack, rope coil, life ring, crater rim (large) | `HFB_AmbSway` (swing) |
| 22 | `Boat` | 10 x 3 x 4 | 140 | rowing boat, two thwarts | zone 3 only | - |
| 23 | `Skull_Panel` | 10 x 10 x 1 | 300 | 1-stud cube mosaic skull, eye and nose holes cut through | zone 3 gate only (B extra) | - |
| 24 | `Critter_Bird` | 1.2 x 1 x 1.6 | 60 | cube-built bird, wings folded | bird, gull, bat (dark), flock | `HFB_AmbPath` |
| 25 | `Critter_Butterfly` (DS) | 1.2 x 0.2 x 1 | 8 | two wing quads and a body bar | butterfly, firefly and star mote (Neon) | `HFB_AmbPath` |
| 26 | `Critter_Crab` | 1.6 x 0.8 x 1.2 | 80 | cube-built crab | zone 3 | `HFB_AmbPath` |
| 27 | `Critter_Fish` | 1.4 x 0.6 x 0.4 | 40 | cube-built fish | ponds | `HFB_AmbPath` |

**Total: 27 pieces, 2,500 triangles for one of each.** No other mesh is made. Plus one texture, 2.4.

**How variety comes from a small kit (builders: these are the only levers).**
- **Scale:** every recipe gives a size; sizes may be non-uniform. Trees come in three sizes (S, M, L) from the same two blobs.
- **Rotation:** every recipe gives a yaw; where it says "yaw 37 x i" the i-th copy turns that much, so no two neighbours match.
- **Palette:** `leaf` and `leaf2` alternate on foliage; flowers cycle `pop`, `x2`, `x1`; the zone's roles recolour the same piece
  (a `Vine_Hang` is a vine in zone 1, an icicle drape in zone 4, a lava drip in zone 5).
- **Grouping:** pieces stand in clusters with gaps (3.4), never on an even grid.

### 2.3 Native parts (no upload). Everything here could not be a kit piece and need not be.
All go through `StudLook` (a Cylinder or Ball gets the `Stud` variant by the lib's own rule) unless marked smooth.

| Id | Recipe | Parts |
|---|---|---|
| N-1 Trunk | one box, `mass` (hub: `Tokens.dirt`), 2 x 2 footprint (hub lawn and terrace trees 3 x 3), height by the tree's size; collides | 1 |
| N-2 Barrel / bale / column / pot | `Part` Shape Cylinder, size in the recipe | 1 |
| N-3 Lantern | `Part` Shape Ball, Neon, `lamp`, plus a 1 x 1 bracket or arm box; carries the PointLight where the recipe says "light" | 2 |
| N-4 Water / lava / ice / dirt plate | flat `Part` (Block or Cylinder disc) 0.2 thick lying at Y 0..0.2 (the M5 scatter-plate rule), smooth, no collision. Water: `Dressing.water.color`, Transparency 0.25. Lava: `pop` Neon. Tagged `HFB_AmbFlow` where the recipe says "flows" | 1 |
| N-5 Striped awning | two `Awning_Round` at the same place, the second shifted by exactly one slat (size X / 12) along its width, in the second colour. Slats interleave; no face overlaps | 2 |
| N-6 Two-colour bunting | two `Bunting_Run` at the same place, the second turned 180 degrees about Y and 0.3 lower, in the second colour. Flags interleave at 2-stud pitch; the ropes are 0.3 apart | 2 |
| N-7 Lily pad | Cylinder disc 0.1 thick at Y 0.2..0.3, `kit.shared.lily`, smooth | 1 |
| N-8 Window pane (B extra) | box `[2..6, 5..11, 1..1.4]` in the niche frame, `lamp` Neon, plus a sill `[1..7, 3..4, 1..2.5]` `wallC` | 2 |
| N-9 Particle holder | invisible 1 x 1 x 1 part tagged `HFB_AmbEmit` holding one `ParticleEmitter` (2.5) | 1 |

No Wedge or CornerWedge is used anywhere (whether studs show on their faces was never tested, so the spec does not depend on it).

**Helpers** (B-HUB adds them to `studio/lib/FillKit.lua`, the zone builders reuse them; names are fixed so the specs below read as calls):
- `F.mesh(parent, name, piece, X, Ybase, Z, sx, sy, sz, yawDeg, colourName, zn, flags)`: clones `ServerStorage.KitScratch[piece]`,
  sets `Size = (sx, sy, sz)`, centres it on world (X, Z), puts its box bottom at `Ybase - 0.3` when `flags.stand` (the default; the
  sink rule of section 5) or at `Ybase` when `flags.hang` (then `Ybase` is the TOP it hangs from and the box top goes there),
  `StudLook.apply(p, { smooth = true })` (or `neon`), colour by the FillKit resolver, `Anchored`, no collision, no shadow.
  `flags`: `N` Neon, `T` transparency, `collide`, `shadow`, `double` (DoubleSided), `amb = { tag, attrs }`.
- `F.round(parent, name, shape, X, Y0, Z, sx, sy, sz, colourName, zn, flags)`: a Cylinder or Ball `Part`; `flags.axis = "x" | "y" | "z"` for a cylinder's axis.
- `F.light(part, colourName, zn)`: a `PointLight` under `part`: `Range 12`, `Brightness 0.8`, `Shadows false`, **`Enabled false`**;
  tags the part `HFB_AmbLight`.

### 2.4 Skin keys (paste into `Skins/brickbrawl/Dressing.lua`; the same keys with any distinct values into `Skins/stub/Dressing.lua`)
B-HUB adds the block; the main session pastes the ids after the import; each zone builder touches only its own rows.
```lua
	-- M6-A-3 the decoration kit (requirements/m6-map-build-spec.md 2.4). meshes: asset id per piece (0 = not imported: the build FAILs with KIT MISSING).
	kit = {
		meshes = { Blob_A = 0, Blob_B = 0, Cone_Tier = 0, Frond_Fan = 0, Trunk_Curve = 0, Tuft = 0, Flower_Heads = 0, Cactus = 0, Dead_Tree = 0,
			Vine_Hang = 0, Rock_A = 0, Rock_B = 0, Crystal = 0, Hill_Mound = 0, Mountain_Flat = 0, Arch = 0, Bunting_Run = 0, Rope_Swag = 0,
			Cloth_Banner = 0, Awning_Round = 0, Tyre = 0, Boat = 0, Skull_Panel = 0, Critter_Bird = 0, Critter_Butterfly = 0, Critter_Crab = 0, Critter_Fish = 0 },
		tex = { ripple = 0 }, -- 0 = no Flow texture is built; water and lava then only bob
		shared = { dirtPath = hex("#B98A5A"), lily = hex("#58B947"), rope = hex("#C9A36A"), tyre = hex("#2B262F"), bird = hex("#F2F4F7"),
			birdDark = hex("#3E3842"), band2 = hex("#9CCB9A"), band3 = hex("#BFD6EE"), band3b = hex("#AEC6E4"), cloud = hex("#FFFFFF") },
	},
```
No new zone role: the eleven roles of `Dressing.fill.zones[n]` are enough. Rocks are `Tokens.padStone` in the hub, zone 1 and
zone 3, and `mass` in zones 2, 4, 5, 6. Critters: bird `kit.shared.bird` (bat and flock `birdDark`), butterfly `pop` or `x2`, crab
`pop` (zone 3's sail red), fish `x1`. `FK.NEON_CAP` (40 Neon parts a zone) stays and its trim rule in `BuildZones` stays.
`Dressing.fill.orderLeft` / `orderRight` are deleted with the M5 slots (3.4).

**The one texture, `ripple`** (KIT-1 draws it with Python, no generator; the main session uploads it with the kit): 128 x 128 PNG,
transparent, three hard-edged white dashes 6 px thick, each a shallow chevron, at 55% alpha, tiling on both axes. No gradient, no
blur. Built as a `Texture` named `Flow` on the top face (the lane-facing face on a lava fall): `StudsPerTileU = StudsPerTileV = 8`,
`Transparency 0.35`, `Color3` white on water and `x1` on lava. It is the "slow texture drift" the style guide's Water section allows.

### 2.5 What moves: tags for `Controllers/Ambient.lua` (AMB-1). The builder sets the tag and the attributes; the client does the rest.
All motion is client-only, cosmetic, on anchored parts, with no physics and no tween objects. Updated 15 times a second, only for
pieces within 120 studs of the camera, nearest first, at most 80 pieces a frame (`Config.Ambient`). **Off** (pieces rest at their
built pose, emitters and lights disabled) under Reduced motion and at the lowest FxQuality level. A tag sits on a `BasePart`, or on
a small `Model` (`ModelStreamingMode = Atomic`, 20 parts at most) when several parts move as one.

| Tag | Attributes | Motion |
|---|---|---|
| `HFB_AmbSway` | `Hinge` Vector3 (world), `Axis` Vector3 (unit), `Deg` number, `Period` seconds | turns about the hinge: angle = Deg x sin(2 pi t / Period + phase), phase = (Hinge.X + Hinge.Z) mod Period. The M5 `HFB_Sway` rule with two more numbers; M6 builds no `HFB_Sway` part |
| `HFB_AmbBob` | `Amp` studs, `Period` seconds | moves up and down by Amp about the built position |
| `HFB_AmbSpin` | `Pivot` Vector3 (world), `Axis` Vector3 (unit), `DegPerSec` number | turns steadily about the axis through the pivot |
| `HFB_AmbPath` | `Path` string, `Home` Vector3, `Radius` studs, `Speed` studs/s, `Span` Vector3 (line only), `Pause` seconds | `circle`: orbits Home at Radius, facing along the path, bobbing 0.5. `flutter`: wanders inside Radius of Home with a jitter of 1 stud, turning. `hop`: stays at Home, a 0.4-stud hop and a quarter turn every Pause +/- 50%. `line`: Home to Home + Span and back, waiting Pause at each end, facing its way. `jump`: every Pause +/- 50% an arc 2.5 studs high and 3 long out of Home and back; hidden (Transparency 1) between jumps |
| `HFB_AmbFlow` | `SpeedU`, `SpeedV` studs/s | scrolls the child `Texture` named `Flow` (`OffsetStudsU/V`); no child, no work |
| `HFB_AmbFlicker` | `Low` number, `High` number, `Hz` number | Transparency of a Neon part steps between Low and High (lighthouse lamp, flames) |
| `HFB_AmbEmit` | `Range` studs | the part's `ParticleEmitter` is `Enabled` only while the camera is within Range |
| `HFB_AmbLight` | none | the part's `PointLight` is enabled by the rule in 2.6 |

Default numbers (use these unless a recipe gives others): canopy `Deg 1.5, Period 3.6`, hinge at the trunk's top centre, axis
world X on even copies and world Z on odd; cloth, bunting, rope, vine, reed `Deg 5, Period 2.4`, hinge at the middle of the top
edge, axis along that edge; hanging lantern `Deg 3, Period 3.0`; butterfly `flutter, Radius 6, Speed 3`; perched bird `hop, Pause 4`;
circling bird `circle, Speed 8`; crab `line, Speed 1.5, Pause 2`; fish `jump, Pause 6`; water `SpeedU 0.4, SpeedV 0.15`; lava
fall `SpeedV 1.2`.

**Particles** (emitters on N-9 holders): texture `Skins Effects.square` (as BossFx uses it), `LightEmission 0`, square, size 0.25,
`Rate` 5 to 8, lifetime 6 to 8, speed 1 to 2, no light, no trail. At most 2 emitters an area and a summed Rate of 20 or less.

### 2.6 Lights
- Only `PointLight`. `Range 12` (lava fall 14), `Brightness 0.8`, `Shadows = false`, colour the zone's `lamp` (lava fall `pop`),
  **built `Enabled = false`** on a part tagged `HFB_AmbLight`.
- **Count caps (built):** hub 10 (8 track lamp posts, 2 gantry lanterns); each plot 1; each zone 6 (2 gate lanterns, the rest named in
  the recipes). Nothing else may carry a light. The lantern glows as Neon whether or not its light is on.
- **The rule the controller applies:** a light is on only when all hold: FxQuality is above its lowest level; the player's saved
  graphics quality is not levels 1 to 3; the light is within 90 studs of the camera; it is one of the 6 nearest; and on a touch
  device `Config.Ambient.LIGHTS_ON_TOUCH` is true.
- **Phone test:** `LIGHTS_ON_TOUCH` starts **false**. PERF-H measures the hub gate view on the phone profile (874 x 402) with lights
  forced on and off; it flips the flag only if frame time rises by less than 1.0 ms and draw calls stay at or under 150, and
  writes both numbers down. Until then phones see Neon glow only, which is today's look.

### 2.7 Point sounds (for AU-2; optional by its plan row, nothing new is built for them)
Four sources at most, each a part that already exists: `amb_water` (hub pond, zone 1 pond, zone 3 dock water; loop, 30 studs),
`amb_windmill` (zone 1 rotor hub; loop, 60 studs), `amb_lava` (zone 5 lava fall; loop, 40 studs), `amb_bird` (each perched bird;
one-shot every 8 to 20 s, 40 studs). The builder tags those parts `HFB_AmbSound` with attribute `Key`.

---

## 3. Per area: what comes off, what goes on, where

Frames are the M5 ones (`m5-world-fill.md` 2.0): zone frame `u` (studs past the zone's gate) and `v` (X - 206); shoulder frame
`a` (along the wall), `d` (from the room wall's inner face toward the lane), `y` up. Read every region number from
`Config.Zones.M5` at build time. Mesh lines read `piece size(sx x sy x sz) @ (a, d) y base, colour, yaw`; a mesh's `(a, d)` is its
centre. Box lines keep the M5 form `[a0..a1, y0..y1, d0..d1] colour`.

### 3.1 Hub lobby (B-HUB; `studio/BuildHub.lua`; match `board-1-hub.png` A, top and bottom halves)
World coordinates (X, Z), ground Y 0. Roles are `fill.zones[1]`.

**Removed** (their functions and rows go): the stacked-plate `tree()`, `bush()`, `bushPair()`, `flowers()` bodies; lawn bush pairs
(5.6); lawn flower clusters and petal scatters (5.7); stall `Back`, six awning slabs and three goods each (5.3); bench legs;
lamp post base and lantern cube (5.5); gantry pennant boxes and lamp cubes (5.2); the three tyre boxes, bar and plate boxes (5.6);
planter `Leaf` and `Flower` boxes (5.8); hub vines (4.3) and wall-top trees (2.5); the gate's tower crowns (`FK.CROWN[1]`).
**Kept as built:** walls, floor checker and worn patches, terraces, stacks, track, kerbs, start line, paths and their white edges,
track edge strips, threshold, lintel and its five teeth, the third-tone band (36 parts: the B extra "colour band" is already
there), the ring (21 parts), the glove (8), the gantry's posts and beam, stall posts, counters and fronts, bench seats and backs.

| Id | What | Where and how | Parts |
|---|---|---|---|
| H-1 | Terrace trees (6) | same `Dressing.hub.cornerTrees` rows. N-1 trunk 3 x 3, then a canopy `F.mesh` with its base 1 below the trunk top. Tier 1: size M, tier 2: L, tier 3: M | 12 |
| H-2 | Lawn trees (6) | same centres (112,132) L, (166,184) M, (140,210) S, (300,132) M, (246,156) L, (272,210) S. Canopies **cast shadows** (the only kit shadows in the hub) | 12 |
| | Tree sizes | S: trunk 4 tall, `Blob_A` 8 x 6 x 8. M: trunk 6, `Blob_B` 12 x 8 x 10. L: trunk 9, `Blob_A` 14 x 10 x 14. Colour `leaf` on odd ids, `leaf2` on even; yaw 37 x id; `HFB_AmbSway` default | |
| H-3 | Bushes | every old `bush()` call becomes one mesh at the old footprint's centre: odd id `Blob_B` 5 x 3 x 4 `leaf2`, even id `Blob_A` 4 x 2.5 x 4 `leaf`, yaw 20 x id. Rows: `cornerBushes` (4 bushes), `frontBushes` (12) | 16 |
| H-4 | Flowers | every old `flowers()` call becomes one `Flower_Heads` 4 x 1.5 x 3 at (x + 1.5, z + 2), colour cycling `pop`, `x2`, `x1` by id, yaw 45 x id. Rows: `cornerFlowers` (6), `frontFlowers` (8) | 14 |
| H-5 | Kerb flower beds (new) | `Flower_Heads` as H-4 at X 185 (left) and X 227 (right), Z = 131, 136, 153, 159, 164, 176, 181, 187, 205, 209, 220 (clear of the paths, lamp posts and gantry posts) | 22 |
| H-6 | Lawn drifts (new) | `Flower_Heads` at (126,186), (130,189), (124,190), (132,185) and (258,150), (262,153), (256,154), (264,149) | 8 |
| H-7 | Rock clusters (6) | at the old rock min corners r = (104,176), (176,132), (122,206), (304,150), (232,204), (290,180): `Rock_B` 8 x 5 x 6 @ (rx + 4, rz + 3) yaw 25 x i, collides; `Rock_A` 4 x 3 x 4 @ (rx + 8, rz + 5) yaw 70 x i; `Blob_B` 5 x 3 x 4 `leaf` @ (rx + 1, rz + 7). Rocks `padStone` | 18 |
| H-8 | Pond (new, left lawn) | N-4 water, Cylinder disc diameter 14 centred (172, 160), flows. Lily pads N-7 diameter 2, 1.6, 2.4 at (169,158), (174,163), (171,164). Rim: five `Rock_A` on a circle of radius 7.2 at 20, 95, 170, 250, 310 degrees, sizes 2 x 1.2 x 2 up to 3 x 2 x 3. Reeds: three `Tuft` 2 x 4 x 2 `leaf` at radius 6.5 and 60, 200, 285 degrees, swaying (Deg 3). One `Critter_Fish`, `jump`, Home the disc centre | 13 |
| H-9 | Worn dirt paths (new) | N-4 plates, `kit.shared.dirtPath`, (X0, X1, Z0, Z1): left (108,114,146,160), (110,116,160,177), (113,119,177,194); right (298,304,146,160), (296,302,160,177), (300,306,177,194) | 6 |
| H-10 | Gym corner | three `Tyre` 4 x 1 x 4 stacked at (154, 164), Y 0, 1, 2, colours `shared.ink`, `padStone`, `shared.ink`, yaw 0, 15, 30. Stands kept (2 boxes). Bar: Cylinder diameter 1, length 8 along Z at (152.5, 3.5, 175). Plates: Cylinders diameter 3, 1 thick at Z 170.5 and 179.5 | 8 |
| H-11 | Glove (L4) | one more box `CuffBand` `[X 267.5..280.5, Y 8.5..10.5, Z 163.5..176.5]` `kerbWhite`. (The cuff and the thumb L4 asked for are already built) | 1 |
| H-12 | Gantry | three N-6 buntings under the beam, each 12 long along X, starting at X 188, 200, 212, rope ends at Y 16, Z 170.5; colours `pop` and `kerbWhite`. They hang to Y 13 (a carried boss tops out at 11.5). Two N-3 lanterns, Ball diameter 2.4 on the beam's ends at (185, 19.2, 170) and (227, 19.2, 170), no bracket, **light** | 8 |
| H-13 | Stalls (4, same min corners) | kept: 4 posts, counter, front. New: one N-5 awning 12 x 3 x 9 at Y 8, centred on the stall, colours A and `kerbWhite` (A as M5: `plateBlue`, `pop`, `pop`, `plateBlue`). Barrel: Cylinder diameter 2.4, 3 tall, `fencePost`, at (x - 2, z + 3). Crate: box 2 x 2 x 2 `fenceRail` at X x + 13..x + 15, Z z + 1..z + 3. A melon: Ball diameter 1.4 `pop` on the counter at (x + 6, z + 1) | 44 |
| H-14 | Benches (8) | seat and back kept; the two legs become one base box 4 x 1 x 1 under the seat's middle | 24 |
| H-15 | Lamp posts (8, same X and Z) | post 1 x 10 x 1 `trim`, arm 1 x 1 x 2 at Y 10..11 toward the track, N-3 Ball diameter 1.8 under the arm's tip (centre Y 9.1), **light** | 24 |
| H-16 | Bunting between lamp posts | four spans along Z, post top to post top (Z 127..147 and 193..213 on each side, at the posts' X, rope ends Y 10): each span two N-6 buntings scaled to 10 long. Left colours `pop` / `plateBlue`, right `x1` / `kerbWhite` | 16 |
| H-17 | Entrance planters (`BuildPlots`, hub `Fill.Planters`) | box kept. Left planter: `Blob_A` 3 x 2.5 x 3 `leaf` on it. Right planter: `Flower_Heads` 3 x 1.5 x 2.5 `pop` | 32 |
| H-18 | Vines over the lip | one `Vine_Hang` 4 x 12 x 1.5 hanging from the cap's underside (Y 34), centred d 1.75, in the empty drip slots at wall coordinate 26 (mod 96) and 58 (mod 96) on the back and side walls; none on the front wall; skipped where a terrace, stack, tower or name board covers it. `leaf`, every second `leaf2` and swaying. If more than 22 are placed, drop from the side walls starting nearest the front wall | 22 max |
| H-19 | Wall-top trees | on the cap (top Y 37) in the gaps with 8k = 64 (mod 96) on all four walls and also 8k = 16 (mod 96) on the back wall, skipped over towers: N-1 trunk 2 x 2, 4 tall, then alternately `Blob_A` 9 x 7 x 9 and `Blob_B` 10 x 6 x 8, yaw 50 x k. Back-wall copies sway. Cap 17 trees | 34 max |
| H-20 | Grass lip mounds | `Hill_Mound` 12 x 3.5 x 6, `zone1.capA`, base Y 36.5, in the gaps with 8k = 40 (mod 96) on the back and side walls. It swallows the merlons beside it on purpose | 10 max |
| H-21 | Pennant swags (B extra) | back wall only, in bays m = 1, 3, 5, 7 between pilasters: two N-6 buntings end to end (24 studs) centred in the bay, rope ends at Y 19, d 1.3. Colours `pop` / `x1` in bays 1 and 5, `plateBlue` / `kerbWhite` in 3 and 7 | 16 |
| H-22 | Critters | two birds `hop` on the ring's corner posts (129, 11, 161) and (147, 11, 179); two birds `circle` at Home (206, 52, 150) Radius 40 and (120, 48, 90) Radius 30; four butterflies `flutter` at (128, 2, 187), (260, 2, 152), (185, 2, 159), (227, 2, 181), colours `pop`, `x2`, `pop`, `x2` | 8 |
| H-23 | Petals in the air | two N-9 holders at (140, 30, 170) and (272, 30, 170), holder size 70 x 1 x 90 (still one part each), emitting down, Rate 5 each, colours `pop` and `x2`, Range 160 | 2 |

**No wall windows in the hub** (its walls are too far from the player to read them; they are a zone piece, 3.4).
**Hub dressing: 370 parts at the caps** (H-1 to H-23) + the gate's 6 new parts (3.3) + the kept ring 21, glove 8, gantry posts
and beam 3, band 36, strips, edges and threshold 17, lintel teeth 5 = **466** against 659 today (128 M3 scenery + 531 M5 fill).

### 3.2 A player plot (B-HUB; `studio/BuildPlots.lua`, one template, 8 plots; match `board-2-plot.png` A)
Plot-local `x` 0..50, `y` 0..92 through the script's own `L(...)`; mesh centres use the same `to(x, y)`.
The bag, bag pad, plinth, crate, spots, cash pads, signs, driveway, spawn, blockers and the fence LINE do not move.

| Id | What | How | Parts |
|---|---|---|---|
| P-1 | **Fence rails merged** | the 68 rail segments become 10 through-rails. Each rail is 1 x 1 in section, **centred on the fence line**, and runs through the interior posts: lower rail Y 1..2, upper rail Y 2.5..3.5. Runs: front `x 1..17` and `x 33..49`; back `x 1..49`; left and right `y 1..91`. Each ends on a corner post's or name-board post's face. A rail's faces lie inside the 2 x 2 posts (half a stud in from every post face, tops at 2 and 3.5 under the post top at 4): no shared plane. Posts unchanged | 10 (was 68) |
| P-2 | **Name board posts (L3)** | `NameBoardPostA` and `B` become 1 x 1: `L(Plot, "NameBoardPostA", 17, -1, 1, 1, 0, 12, post)`, `B` at x 32. The board, its tag and its text do not move | 2 (as now) |
| P-3 | Corner tree with a tyre swing | N-1 trunk `L(.., 3, 14, 2, 2, 0, 14, C.dirt)`; `Blob_A` 11 x 8 x 11 centred local (4, 15), base Y 13, `leaf`, sways. Rope: smooth box 0.4 x 10 x 0.4 at local (8.5, 15), Y 3..13, `kit.shared.rope`. `Tyre` 3 x 1 x 3 turned to stand on its edge, centre Y 2.5, `kit.shared.tyre`. Rope and tyre are one Atomic Model `Swing` tagged `HFB_AmbSway`: Hinge at the rope's top, Axis the plot's local x, Deg 4, Period 3.0 | 4 |
| P-4 | Awning on the gallows | N-5 awning scaled 8 x 2 x 6, base on the beam's top (Y 17), centred local (46, 8), colours `bagRed` and `kerbWhite` | 2 |
| P-5 | Hanging lantern | bracket box at local x 47..48, y 11.5..12.5, Y 12..13, `plateBlue`; N-3 Ball diameter 1.6 centred local (48.2, 12), Y 11.2, **light** (the plot's one) | 2 |
| P-6 | Training corner | dumbbell at local (12, 2.5): bar Cylinder diameter 0.5, 3 long, centre Y 0.75, `padStone`; two plates Cylinder diameter 1.5, 0.6 thick, `shared.ink`. Kettlebell: Ball diameter 1.6 `shared.ink` at local (15, 3) | 4 |
| P-7 | Bush and flowers at the front fence | `Blob_B` 4 x 2.5 x 2.4 `leaf2` at local (4, 1.3); `Flower_Heads` 4 x 1.5 x 2.4 `pop` at local (40, 1.3) | 2 |
| P-8 | Bunting on the front fence | one N-6 bunting scaled 16 long on the outside of the front fence, rope ends Y 5, local y -1.3: odd plots on the left run (x 1..17), even plots on the right (x 33..49). `pop` / `kerbWhite` | 2 |
| P-9 | A bird on the fence | `Critter_Bird`, `hop`, on the front-right corner post's top (local (50, 0), Y 4) | 1 |

Added 17 a plot, removed 58: **1,272 -> about 944 plots parts** (bags not counted, as today).
Nothing stands in the aisle (local x 14..36, y 12..78), on a spot, a cash pad, the bag pad, the driveway or the way from the
spawn to the crate.

### 3.3 The hub gate (B-HUB; `BuildHub.lua`; the far end of `board-1-hub.png` A)
Towers, lintel, notch, threshold and the five teeth stay. Crowns: one `Blob_A` 5 x 4 x 5 `leaf` on each tower top between the
merlons (base Y 47.5). Lanterns: on each tower's hub-side face a bracket box (left `[X 184..185, Y 20..21, Z 229..231]`, right
`X 227..228`) and an N-3 Ball diameter 2 under its tip (centre Y 19), no light. 6 new parts, 6 removed. Nothing is added under
the lintel (a carried boss needs the 12 studs) or on the track.

### 3.4 Every zone: the shared recipe (B-Z1..Z6; `BuildZones.lua`, `FillKit.lua`)

**Removed in every zone:** the M5 shoulder slots (`FK.plan`, recipes S1 to S8 and T1 to T4, about 100 parts), the toppers (`Toppers`,
28), the hangers (`Hangers`, 44), the twenty scatter plates, the two item parts in each niche, the tower crowns' boxes, and the
stepped mountains behind the walls (36). **Kept:** floor, worn cells, lane, kerbs, dashes, edge strips, thresholds, walls, guards,
the roam box, pads, hazards and their tracks, the third-tone band, each niche's shell, the lintel teeth, both heroes' bodies.

**Where things may stand** (the M5 table, with two additions):
- Hazard throat (u 0..30): nothing below Y 20, nothing more than 3 studs proud of a throat wall. Only the throat-top pieces (g).
- Clear strips (u 30..34 and 196..200): nothing.
- Roam area (u 34..196, abs(v) <= 42): **ground cover only**: pieces 1.5 studs tall or less, or flat plates 0.2 thick, no collision,
  never nearer the lane than abs(v) 21. Blocked share stays 0%: no `HFB_RoamBlock` is added.
- Shoulder band (abs(v) 42..46): the clusters. Footprints stay inside d 0..4, except that kit foliage may overhang the roam edge by
  2 studs below Y 14 and by 8 studs above it (no collision; the tallest boss is 14).
- Pilasters (4 wide, d 0..3): a piece whose footprint at d < 3.2 comes within 1 stud of a pilaster moves toward +a by the smallest
  whole number of studs that clears it, 5 at most, else it is dropped. The build prints moved and dropped pieces.

**(a) Slots: what each zone puts in a generic place.**

| Slot | Z1 Meadow | Z2 Sand | Z3 Pirate | Z4 Ice | Z5 Lava | Z6 Space |
|---|---|---|---|---|---|---|
| TREE-L | trunk 2 x 16 x 2 `mass` + `Blob_A` 10 x 7 x 10 `leaf`, base Y 16 | `Trunk_Curve` 2.5 x 14 x 5 `x2` + `Frond_Fan` 12 x 3.5 x 12 `leaf` | as Z2, trunk `mass` | trunk 2 x 6 x 2 `trim` + `Cone_Tier` 6 x 12 x 6 `leaf` + `Cone_Tier` 3 x 4 x 3 `leaf2` on its tip | `Dead_Tree` 7 x 14 x 6 `trim` | `Crystal` 4 x 14 x 4 `leaf` + Ball 1.6 `pop` Neon on its tip |
| TREE-S | trunk 2 x 9 x 2 + `Blob_B` 7 x 5 x 6 `leaf2`, base Y 9 | `Cactus` 4 x 8 x 2.5 `leaf` | `Trunk_Curve` 2 x 9 x 4 + `Frond_Fan` 9 x 3 x 9 `leaf2` | `Cone_Tier` 5 x 8 x 5 `leaf` | `Dead_Tree` 4.5 x 8 x 4 `mass` | `Crystal` 3 x 7 x 3 `leaf2` |
| BUSH | `Blob_B` 5 x 3 x 4 `leaf2` | `Blob_A` 3.5 x 2 x 3.5 `leaf2` | `Blob_B` 5 x 3 x 4 `leaf` | `Blob_A` 5 x 2.5 x 4 `leaf2` (snow) | `Rock_A` 4 x 3 x 4 `mass` | `Rock_A` 4 x 3 x 4 `mass` |
| ROCK | `Rock_B` 8 x 5 x 6 / `Rock_A` 4 x 3 x 4, `padStone` | `mass` | `padStone` | `mass` | `mass` | `mass` |
| FLOWER | `Flower_Heads` `pop` / `x2` | `Flower_Heads` `pop` | `Flower_Heads` `x1` (shells) / `Dead_Tree` 2 x 2.5 x 2 `pop` (coral) | `Crystal` 2 x 2.5 x 2 `x1` | `Tuft` 2 x 2.5 x 2 `pop` Neon (flame, sways) / `Tuft` `x2` | `Flower_Heads` `pop` Neon / `Flower_Heads` `leaf2` |
| TUFT | `Tuft` `leaf2` | `leaf2` | `leaf2` | `leaf` | `leaf2` | `leaf2` |
| VINE | `Vine_Hang` `leaf` / `leaf2` | `Cloth_Banner` 4 x 10 x 0.6 `pop` / `x1` (rugs) | `Vine_Hang` `leaf` / `Cloth_Banner` 4 x 8 x 0.6 `cloth` | `Vine_Hang` `x1` T0.2 (icicles) | `Vine_Hang` `pop` Neon / `trim` | `Vine_Hang` `x2` Neon / `trim` |
| TOP-TREE | trunk 2 x 4 x 2 + `Blob_A` 8 x 6 x 8 | `Cactus` 5 x 9 x 3 | `Trunk_Curve` 2 x 8 x 3.5 + `Frond_Fan` 10 x 3 x 10 | `Cone_Tier` 7 x 10 x 7 + snow tip | `Dead_Tree` 6 x 10 x 5 `trim` | `Crystal` 4 x 10 x 4 `leaf` + Neon Ball |
| TOP-BUSH | `Blob_B` 6 x 3.5 x 5 `leaf2` | `Rock_A` 4 x 3 x 4 | pole box 1 x 8 x 1 `mass` + `Cloth_Banner` 3 x 3 x 0.5 `cloth`, sways | `Blob_A` 6 x 3 x 5 `leaf2` | `Rock_B` 6 x 4 x 5 | `Rock_A` 4 x 3 x 4 |

Where a slot shows two options with "/", copies alternate. A TREE trunk stands on the planter at d 2..4 (Y 1 up); its canopy is
centred at d 4.5. Canopies and fronds sway (default). No zone tree casts a shadow (shadow calls are at 109 of 120).

**(b) Generic clusters** (shoulder frame; `a` from the window's start; planter top Y 1 at d 2..4, floor Y 0 beyond d 4).

| Id | Name, length | Pieces | Parts (Z1) |
|---|---|---|---|
| G1 | Grove, 16 | TREE-L @ a 4; TREE-S @ a 12; BUSH @ (8, 3.2) Y 1; FLOWER @ (14.5, 5.5) Y 0; TUFT @ (1.5, 5) and (9.5, 6.2) Y 0 | 8 |
| G2 | Rocks, 14 | ROCK (`Rock_B`) @ (4, 3) Y 1, collides; ROCK (`Rock_A`) @ (8.5, 3.3) Y 1; BUSH @ (11.5, 3) Y 1; TUFT @ (2, 5.5) and (10, 5.8); FLOWER @ (6.5, 5.6) | 6 |
| G3 | Stack, 14 (built things, studded) | crate `[0..3, 1..4, 2..4] mass`; crate `[1..3, 4..6, 2..4] trim`; barrel Cylinder diameter 2, 3 tall @ (5.5, 3) Y 1 `mass`; lantern post `[8..9, 1..7, 3..4] trim` + N-3 Ball 1.4 on its top, **light**; TUFT @ (11, 5.2); FLOWER @ (12.5, 3) Y 1 | 7 |
| G4 | Fence and flowers, 16 | the M5 S5 fence: posts `[0..1, 1..4, 3..4]`, `[7..8, ..]`, `[15..16, ..] mass`, rails `[1..7, 2..3, 3..4]`, `[8..15, 2..3, 3..4] trim`; FLOWER @ (4, 5.3) and (11, 5.6); one perched bird on the middle post's top | 8 |

"Reversed" means every `a` becomes (length - a).

**(c) Windows and the cluster plan.** Six cluster windows a wall, the same on both walls: A u 36..50, B 62..80, C 96..112,
D 130..146, E 158..176, F 182..196. The gaps hold only ground cover and wall pieces, so the shoulder reads as groups with air
between them. The bay's side (left in odd zones, right in even) has no C.

| Wall | A | B | C | D | E | F |
|---|---|---|---|---|---|---|
| Bay side | G1 | **SA** (the zone's signature A) | none (bay mouth) | G2 | G1 reversed | G3 |
| Other side | G2 | G1 | **SB** (signature B) | G4 | G1 reversed | G2 reversed |

11 clusters a zone: 6.5 clusters and about 50 shoulder pieces per 100 studs of lane (M5: 16 evenly spaced slots per 100).

**(d) Wall faces.**
- **Colour band (B extra):** kept as built (14 parts).
- **Wall windows (B extra):** the four M5 niches (columns u 52..60 and 148..156 on each wall) keep their shell; the two item parts
  become N-8 (a glowing pane and a sill). 24 parts, as now. Pane colour `lamp` (zone 5 `pop`, zone 6 `x2`).
- **Pennant swags (B extra):** N-6 buntings 12 long, rope ends Y 20, d 1.3, at u 50..62 and 146..158 (over the windows) on both
  walls, u 82..94 on both walls, and u 115..127 on the wall without the bay: 7 swags, 14 parts. Where a pilaster cuts a span, that
  swag moves out to d 3.3. Colours `cloth` and `x2` (zone 6: `cloth` and `x1`).
- **Vines over the lip:** one VINE piece hanging from the cap's underside (Y 26, so Y 14..26), centred d 1.75, in the M5 hanger
  slots (world Z 8k + 2..8k + 6, k = 3 mod 4, room walls), skipping a slot inside a swag span, a window column or the bay mouth.
  8 at most; every second sways.

**(e) Wall tops** (cap top Y 29). In the M5 topper gaps (left wall 8k = 0 mod 32, right wall 8k = 16 mod 32, none at u 93..137 on
the bay's side): alternately TOP-TREE and TOP-BUSH from the gate, 11 at most. Plus a grass-lip mound `Hill_Mound` 12 x 3.5 x 6 in
the zone's `capA`, base Y 28.5, 16 studs past every TOP-BUSH, 5 at most. Wall-top pieces live in the zone's `Region` (they stream
with the zone), not in `Workspace.Skyline`.

**(f) Ground cover** (roam area; nothing over 1.5 tall).
- Three flower drifts of four FLOWER pieces, at offsets (0, 0), (3, 2), (-2, 3.5), (4.5, -2.5), yaw 0, 60, 120, 200, centred
  (u 58, v -30), (u 120, v 32), (u 172, v -28). Odd zones mirror v.
- Twelve TUFT: i = 1..12, u = 40 + 13 i, v = s x (23 + (11 i mod 17)), s = +1 for odd i and -1 for even; size 2 x 1.5 x 2. Static.
- A worn trail: four N-4 plates 4 wide in `floorC` at abs(v) 22..26 on the side without the bay: u 40..70, 76..110, 118..150, 158..192.

**(g) Hazard dressing** (the throat; `BuildZones` for the tops, `BuildHazards` only for L2). On each throat wall's cap: one TOP-TREE
(left wall u 8, right wall u 20) and one VINE over the lip (left u 24, right u 14). 4 to 6 parts. Nothing else: the hazard's way,
its striped track, its hit shapes and its timings are not touched, and nothing in the throat is below Y 20.

**(h) Mountains behind the walls** (`Mountains` folder, same `MT` rows and skip rules): each stepped mountain (6 boxes) becomes one
`Hill_Mound` sized to the mountain's footprint and standing from Y -1 to its top, `capA` on odd rows and `capB` on even. Row 2 on
each side also carries a TOP-TREE at three times its size on its top. About 8 parts (was 36).

**(i) The gate into the zone** (zones 2 to 6; `gate(n)`): lintel and five teeth kept. Each tower's crown becomes the zone's
TOP-BUSH piece. On each tower's approach face (the side the player walks up to) an N-3 lantern at Y 14 (bracket + Ball 2,
swaying Deg 3), **light**. 13 parts at most. Nothing under the lintel.

**(j) Life.** Six critters a zone and one N-9 emitter over the room (holder 60 x 1 x 150 at Y 30 over u 40..190, Range 200), listed
per zone below. Lights: the two gate lanterns, G3's lantern, and those the signature rows name; never more than 6.

### 3.5 Zone 1 Brick Meadow (B-Z1; match `board-3-zone1.png` A)
- **SA, hay cart** (length 18): cart bed `[2..8, 2..3, 2..5] mass`; two wheels, Cylinder diameter 2.4, 0.6 thick, axis along d,
  centre Y 1.2, at (3.2, 5.3) and (6.8, 5.3), `trim`; a bale on the cart, Cylinder diameter 2, 3 long, axis along a, at (5, 3.5)
  Y 3; a standing bale, Cylinder diameter 3, 3 tall, at (11.5, 3) Y 1; a lying bale, diameter 3, 3 long, axis along d, at
  (14.5, 2.9) Y 1, all `x1`; FLOWER @ (16.5, 5.5); TUFT @ (10, 6); a bird `hop` on the cart's bale. 9 parts.
- **SB, pond with reeds and mossy rocks** (length 16): N-4 water disc diameter 12 centred (8, 11), flows; two lily pads N-7 at
  (6.5, 10) and (10, 12.5); `Rock_B` @ (4, 3.2) Y 1; `Rock_A` @ (9, 3.5) Y 1; `Rock_A` 3 x 1.5 x 3 @ (13, 5) Y 0; moss
  `Blob_A` 4 x 1.5 x 3.5 `leaf2` on the `Rock_B`'s top; three reeds `Tuft` 2 x 1.5 x 2 `leaf` at (3, 6), (12.5, 7), (8, 5.2),
  swaying; one fish `jump` at the disc's centre. 11 parts.
- **Planter ledges on the cliff face** (mockup callout 3): on each wall at u 86..92 and, on the wall without the bay, u 116..122:
  ledge `[0..6, 12..13, 0..3] wallC`; `Blob_A` 4 x 3 x 4 `leaf` on it; `Vine_Hang` 3 x 8 x 1.2 `leaf2` hanging from its front edge. 9 parts.
- **Hero A, the windmill turns:** tower, roof, door and window as built. The rotor is rebuilt so it clears the walls: hub
  centre at p 0, **Y 44** (was 36), q 1..4; one arm box 2 x 32 x 1 and two side arms 15 x 2 x 1 (`kerbWhite`, q 1..2); four sail
  boards 4 x 12 x 1 (`wallC`), one along each arm, starting 3 from the hub. The eight parts and the hub are one Atomic Model
  `Sails` tagged `HFB_AmbSpin`: Pivot the hub centre, Axis across the bay (the world X direction), DegPerSec 20. With a 16-stud
  arm and the hub at 44 no arm tip comes below Y 33 outside the bay's width, so it never enters a wall.
- **Hero B, the great oak:** trunk kept; the four canopy boxes and three blossoms become `Blob_B` 30 x 14 x 28 `leaf` (base Y 39)
  and `Blob_A` 20 x 10 x 20 `leaf2` (base Y 50), swaying Deg 1. Casts a shadow.
- **Life:** two butterflies `flutter` at the first and third drift (`pop`, `x2`); two birds `circle` at Home (u 115, Y 50, v 0)
  Radius 34 and (u 60, Y 44, v -50) Radius 16; the two perched birds of SA and G4. Emitter: petals, `pop`, Rate 6, drifting down.
- **Lights:** G3's lantern only (the hub gate's lanterns are Neon only): 1.

### 3.6 Zones 2, 4 and 6 (no mockup: derived from A's rules; each zone's two signature pieces are named)

**Zone 2 Sand Blocks. Signatures: the palm oasis and the striped tent camp.**
- **SA, palm oasis** (18): N-4 water disc diameter 10 centred (9, 10), flows; TREE-L @ a 4 and @ a 13 (the second turned 180
  degrees so the two lean apart); two reeds `Tuft` 2 x 1.5 x 2 `leaf` at (6, 5.5), (12, 6), swaying; `Rock_A` 3 x 1.5 x 3 at
  (9, 4.8) and (11, 5.2) Y 0; FLOWER @ (15, 5.5). 10 parts.
- **SB, tent camp** (16): posts `[1..2, 1..7, 3..4]` and `[12..13, 1..7, 3..4] mass`; N-5 awning 12 x 3 x 5 at Y 7, centred
  (7, 3), `cloth` / `kerbWhite`; pots: Cylinder diameter 2, 2.5 tall `trim` @ (4, 3) Y 1, Ball diameter 2 `x2` @ (6.5, 3.2),
  Cylinder diameter 1.4, 1.6 tall `pop` @ (9, 3.4); a rug, N-4 plate `[3..11, 0..0.2, 4.5..8.5] pop`; `Cactus` 4 x 8 x 2.5 @ (16, 3)
  Y 1; N-3 Ball 1.4 under the awning's middle (Y 6.2), **light**. 11 parts.
- **Extras:** one sandstone `Arch` 16 x 12 x 3 `mass` on the shoulder of the wall without the bay, centred u 121, d 1..4, Y 1;
  three dunes `Hill_Mound` 14 x 2.5 x 6 `zone2.floorA` at the wall's foot (d 1..7): u 88 on the bay's wall, u 86 and u 121 on the other. 4 parts.
- **Heroes:** pyramid and obelisks as built; one TREE-L palm in the bay beside the pyramid (p -11, q 2).
- **Life:** two butterflies (`pop`) at the oasis and the second drift; two birds `circle` over the pyramid (Radius 20, Y 62);
  two perched birds (G4, an obelisk's pedestal). Emitter: dust, `floorC`, Rate 6, drifting sideways at speed 2. **Lights:** 4.

**Zone 4 Ice Blocks. Signatures: the igloo camp and the ice arch over a frozen pond.**
- **SA, igloo camp** (18): igloo `Blob_A` 9 x 5.5 x 8 `leaf2` centred (5, 1.5) Y 1 (half of it is inside the wall); door box
  `[4..6, 1..4, 4.8..5.8] trim`; the M5 sled's three boxes at a 11..16 (`trim`, `pop`, `x2`); a snow drift `Blob_B` 5 x 2 x 4
  `leaf2` @ (18, 3) Y 1; `Crystal` 3 x 5 x 3 `x1` T0.2 @ (9.5, 3.2) Y 1; N-3 Ball 1.4 over the door (5, 5.9) Y 4.6, **light**. 9 parts.
- **SB, ice arch and frozen pond** (16): `Arch` 16 x 12 x 3 `x2` T0.2, a 0..16, d 1..4, Y 1; `Crystal` 5 x 8 x 4 `x1` T0.2 @ (3, 3),
  3 x 5 x 3 `x2` T0.2 @ (13, 3.2), 2 x 3 x 2 `pop` @ (8, 3), all Y 1; frozen pond: N-4 disc diameter 12 `floorC` centred (8, 11),
  no flow; a fishing hole, Cylinder disc diameter 2.4 at Y 0.2..0.3 `x2` @ (7, 10.5); a fish `jump` there; two `Rock_A` 3 x 1.5 x 3 on
  the rim at (3, 7) and (13.5, 8). 10 parts.
- **Heroes:** the snow fort as built. The ice spire's five shard boxes become `Crystal` 14 x 40 x 12 `x2` T0.2 and `Crystal`
  8 x 24 x 8 `x1` T0.2 on the same pedestal (top 74 kept).
- **Life:** the fish; two birds `circle` over the fort (Radius 18, Y 64); two perched birds (the arch's top, a wall-top bush);
  one bird `hop` on the sled. Emitter: snow, `x2`, Rate 8, falling at speed 1.5. **Lights:** 4.

**Zone 6 Space Baseplate. Signatures: the crater with floating rocks and the dome module with a turning dish.**
- **SA, crater and floating rocks** (18): crater rim `Tyre` 12 x 1.4 x 12 `mass` centred (9, 11) Y 0; its floor, N-4 disc
  diameter 8 `floorC`; `Crystal` 4 x 7 x 4 `leaf` @ (9, 3) Y 1 with a Ball 1.4 `pop` Neon on its tip; floating rocks, each
  `HFB_AmbBob`: `Rock_A` 3 x 2.4 x 3 `mass` at (4, 3) Y 8 (Amp 0.8, Period 4), (9, 3.4) Y 12 (0.8, 5), (14, 2.8) Y 9.5 (0.8, 6), and
  `Rock_B` 5 x 3 x 4 at (9, 6) Y 15 (0.6, 7, not colliding); two FLOWER (Neon) @ (5, 5.6), (13, 5.8). 10 parts.
- **SB, dome module and dish** (16): dome `Blob_A` 8 x 5 x 7 `x1` centred (4.5, 1.8) Y 1; door box `[3.5..5.5, 1..4, 4.6..5.6] x2`
  Neon, **light**; dish post `[11..12, 1..6, 3..4] mass`; dish Cylinder diameter 5, 0.6 thick, `x1`, tilted 35 degrees, centred
  (11.5, 3.5) Y 7.5, with a Ball 0.8 `x2` Neon at its middle: dish and ball are one Atomic Model `Dish` tagged `HFB_AmbSpin`
  about the world Y axis through the post, DegPerSec 12; `Rock_A` @ (14.5, 3) Y 1 and 3 x 2 x 3 @ (8.5, 3.2) Y 1. 7 parts.
- **Heroes:** the rocket as built. The dish station's mast and three dish boxes become one Atomic Model tagged `HFB_AmbSpin`
  (world Y through the mast, DegPerSec 6).
- **Life:** two star motes (`Critter_Butterfly`, `pop` Neon, `flutter`) at the crater and the second drift; two moonlets
  (`Rock_A` 2 x 1.6 x 2 `mass`, `HFB_AmbPath circle`, Home (u 115, Y 45, v 0), Radius 30 and 22, Speed 4); no birds. Emitter:
  star motes, `pop`, Rate 5, rising at speed 1. **Lights:** 4.

### 3.7 Zone 3 Pirate Plates (B-Z3; match `board-4-zone3.png` A, with B's skull)
- **The gate into zone 3:** as 3.4 (i), plus: **`Skull_Panel`** 10 x 10 x 1 `x1` on the lintel's approach face, centred on the
  lane, Y 12..22, 0.3 proud (the dark lintel and the sky show through its eye holes); two `Rope_Swag` 12 x 2.5 x 0.6
  `x2` on the same face at v -18..-6 and 6..18, rope ends Y 18.5, swaying; two torn sail banners `Cloth_Banner` 6 x 10 x 1 `cloth` on
  the towers' approach faces, Y 22..32, swaying. 18 parts. Nothing below Y 12 in the opening.
- **Hazard (L2, `BuildHazards.lua`, dressing only):** the anchor's `Chain` stays the posed proxy at Transparency 1; welded
  children 1 x 1 x 1 `ink` cubes every 1.5 studs along it (n = ceil(L / 1.5)), every third one `laneGrey`; the flukes 1.5 times
  wider. The hit shape, the model's name, tags and attributes do not change; `HazardWay` and `Hazards` must read as before.
- **SA, dock and hauled-out boat** (18): deck `[1..15, 1..2, 2..4] mass`; posts `[1..2, 2..5, 3..4]` and `[14..15, 2..5, 3..4] trim`;
  `Rope_Swag` 12 x 2 x 0.5 `x2` between the post tops (a 2..14, Y 5 at the ends, d 3.5), swaying; N-4 water plate
  `[0..18, 0..0.2, 4..12]`, flows; foam `[0..18, 0..0.2, 12..13] kerbWhite`; `Boat` 8 x 2.4 x 3.2 `trim` on the deck's far end,
  centred (9, 2.4) Y 2, tilted 12 degrees toward the lane; a life ring `Tyre` 2 x 0.7 x 2 `pop` standing on the first post;
  barrel Cylinder diameter 2, 3 tall `mass` @ (16.5, 3) Y 1; a crab `line` along the deck's edge (Home (3, 4.6) Y 0, Span 10
  along a). 11 parts.
- **SB, treasure** (20): chest `[2..6, 1..3, 2..4] mass`, lid `[2..6, 3..4, 2..4] trim`, glint Ball 1 `lamp` Neon @ (4, 3) Y 4,
  **light**; barrels Cylinder diameter 2.4, 3 tall `mass` @ (8.5, 3) and (11, 3.2) Y 1, and one lying, axis along a, @ (14.5, 3)
  Y 1; rope coils `Tyre` 2.4 x 0.8 x 2.4 `x2` @ (17, 3) Y 1 and @ (17.2, 3.1) Y 1.7, yaw 20; FLOWER @ (19, 5.5); a crab `line`
  (Home (6, 6) Y 0, Span 8 along a). 10 parts.
- **Hero A, the brick ship:** hull, cabin, mast, yards, nest as built. The three sail boxes become `Cloth_Banner` 14 x 6 x 1 `x1`,
  14 x 6 x 1 `pop`, 10 x 10 x 1 `x1` hung from the yards, swaying Deg 2; the flag becomes `Cloth_Banner` 4 x 3 x 0.5 `cloth`,
  swaying. The harbour water (`BuildExtras.lua`) gets the `Flow` texture and `HFB_AmbFlow`; the foam line stays. The ship does not
  bob (it would need all 15 parts in one moving model).
- **Hero B, the lighthouse:** as built; the lamp room is tagged `HFB_AmbFlicker` (Low 0, High 0.5, Hz 0.5).
- **Life:** the two crabs; two gulls `circle` round the ship's mast (Home the nest, Radius 14 and 20, Y 56); two perched gulls
  (a dock post, the lighthouse gallery). Emitter: sea spray, `x1`, Rate 5, rising slowly over the dock side. **Lights:** 4.

### 3.8 Zone 5 Lava Bricks (B-Z5; match `board-5-lava.png` A). Signatures: the ribcage and the lava fall with its channel.
The zone stays daytime (style guide: no zone is dark).
- **SA, ribcage** (18): five half-ribs, each an `Arch` turned so it rises from the shoulder and curls back into the wall: span
  5.5 along d (d -1.5..4), 1.2 thick along a, at a 2, 5.5, 9, 12.5, 16, heights 9, 11, 12, 11, 9, `x2`; a skull boulder `Rock_B`
  4 x 3.5 x 4 `x2` @ (19, 3) Y 1 (not colliding); two FLOWER flames. 8 parts.
- **SB, lava fall and channel** (16): fall: Neon box `[6..10, 2..26, 1..1.5] pop`, `Flow` on its lane-facing face, `HFB_AmbFlow`
  SpeedV 1.2, **light** (Range 14); channel: N-4 Neon plate `[4..12, 1..1.2, 2.5..3.5] pop` on the planter, flows; basalt
  columns, Cylinders diameter 2, standing on the planter: (1.5, 3) 7 tall `mass`, (3.3, 2.8) 10 tall `trim`, (13, 3) 5 tall `mass`,
  (14.8, 3) 8 tall `trim`; `Rock_A` 3 x 1.5 x 3 `mass` @ (5, 5.6) and (11.5, 5.5) Y 0. 8 parts.
- **Cracked ground:** four N-4 Neon seams 1 x 6 `pop` (long side along u) at the three drift centres and at (u 90, v 30).
  The drifts' FLOWER pieces alternate flame and `x2` so the zone stays at or under 40 Neon parts; G3's lantern is replaced by the
  M5 brazier's foot, stem and bowl with a flame `Tuft` 2 x 3 x 2 `x1` Neon on it, swaying, **light**.
- **Hero A, the volcano:** body, core and streams as built. The three ember cubes get `HFB_AmbBob` (Amp 1.5, Period 2.5). A plume:
  `Blob_B` 6 x 4 x 5, 9 x 6 x 7, 12 x 7 x 10 `leaf2` over the core at Y 60, 66, 73, each `HFB_AmbBob` (Amp 1, Period 5, 6, 7).
- **Hero B, the forge chimney:** as built; its three smoke boxes become `Blob_B` 4 x 3 x 3, 6 x 4 x 5, 8 x 5 x 6 `leaf2` at the same
  heights, `HFB_AmbBob` (Amp 1, Period 5).
- **Life:** two bats (`Critter_Bird` `birdDark`) `circle` round the volcano (Radius 16 and 24, Y 54); two fireflies
  (`Critter_Butterfly` `x1` Neon, `flutter`) at the first and third drift; no perched birds. Emitter: embers, `pop`, Rate 8,
  rising at speed 2. **Lights:** 4 (two gate lanterns, the brazier, the fall). The forge's glow gets none: it is behind the wall.

### 3.9 The skyline (B-SKY; `studio/BuildSkyline.lua`, `Workspace.Skyline`, Persistent; match `board-6-skyline.png` A)
No collision, no shadow, nothing moves except the flock and the balloon. Wall tops are NOT built here (3.1 H-19, 3.4 e).

| Band | What | Parts |
|---|---|---|
| 1, right behind the hub walls | the eight stepped hills become eight `Hill_Mound` on the same footprints (36 x h x 28, h as M5: 56, 72, 64, 52, 60, 68, 64, 56), `zone1.capA` and `capB` alternating. Six trees among them: N-1 trunk 6 x 15 x 6 + `Blob_A` 20 x 14 x 20 or `Blob_B` 24 x 13 x 20, on the hills at back X 150 and 262, left Z 70 and 160, right Z 96 and 186 | 20 |
| 1, behind each zone | the three stepped spires a zone (12 boxes) become one or two pieces each on the same footprints: Z1 `Cone_Tier` 14 x 58 x 14 `leaf`; Z2 `Rock_B` 16 x 52 x 14 `zone2.wallTrim`; Z3 `Rock_B` 14 x 54 x 14 `zone3.floorB` + `Frond_Fan` 16 x 4 x 16 `leaf` on top; Z4 `Crystal` 14 x 62 x 12 `x2`; Z5 `Rock_A` 14 x 62 x 14 `trim`; Z6 `Crystal` 10 x 64 x 10 `mass` + Ball 3 `pop` Neon | 24 |
| 2, mid hills round the hub | `Hill_Mound` 90 x 50 x 60 in `kit.shared.band2`, base Y -1: behind the back wall at Z -110 and X 20, 150, 290, 400; beyond the left wall at X -120 and Z 60, 180; beyond the right wall at X 530 and Z 100, 200 | 8 |
| 3, far silhouettes round the hub | `Mountain_Flat` 160 x 90 x 6 in `kit.shared.band3`, base Y -1, facing the hub: behind the back wall at Z -260 and X -40, 130, 300, 470; left at X -280, Z 120; right at X 690, Z 120. The volcano tease: one more at Z -250, X 380 in `band3b`, 120 x 110 x 6, with two `Blob_B` 20 x 12 x 16 `kit.shared.cloud` over its peak | 9 |
| The lane's end | the Big Bag as built (13). Behind it two `Hill_Mound` 90 x 50 x 60 `band2` at Z 1560, X 130 and 290, and one `Mountain_Flat` `band3` at Z 1680, X 206 | 16 |
| Sky life | a flock: five `Critter_Bird` at three times size, `birdDark`, one Atomic Model tagged `HFB_AmbPath circle`, Home (206, 110, 120), Radius 120, Speed 10. A balloon: Ball diameter 14 `fill.zones[1].pop` + basket Cylinder diameter 4, 3 tall `kit.shared.rope` 9 below it, one Atomic Model at (330, 120, -60), `HFB_AmbBob` Amp 3, Period 9. Clouds stay Roblox's `Clouds` object | 7 |

**Skyline: 84 parts** (was 139; budget 150). Each band is lighter and bluer than the one in front; haze does the rest (3.10).

### 3.10 Lighting and atmosphere to the mockups (LT-1; `Skins/*/Lighting.lua`). Starting values, unmeasured; TEAM CALL M6-A3-12.
The mockups show warm early-afternoon light and haze toward the far gate. The style guide's rules stay: no zone is dark, the
next gate stays crisp, Bloom lets only Neon glow, the phone-safe fallback holds with every post effect off.

| Where | Key | From | To | Must hold |
|---|---|---|---|---|
| Base (all areas) | `ColorShift_Top` | `#FFF4D6` | `#FFE8B8` | shadows stay blue, not black |
| Base | Atmosphere `Haze` | 1.2 | 1.5 | from a gate, the next gate's two tower band colours stay 8% V apart (the M5 Z-a test); else back to 1.2 |
| Hub and zone 1 | ColorCorrection `Saturation` | 0.12 | 0.16 | `TextFit` brightest-frame contrast rows pass |
| Zone 5 | Atmosphere `Color`, ColorCorrection `TintColor` | `#FFC9A8`, `#FFE8D6` | `#FFB894`, `#FFE0CC` | a shoulder prop in shade keeps V >= 0.30 |
| Zones 2, 3, 4, 6 | none | | | |

---

## 4. Budgets

### 4.1 The hub gate view: 6,142 loaded parts today, 6,000 allowed. It comes DOWN while looking fuller.
What a client loads standing in the hub gate (radius 448): the hub, all eight plots (Atomic), zones 1 and 2, the start of zone 3,
the skyline (Persistent), bosses and pets.

| Lever | How | Parts |
|---|---|---|
| The review line goes (G1, decision 25) | already planned | -78 |
| **Hub: merged meshes replace part stacks** | a 9-box tree becomes a trunk and a canopy; a 4-box vine, a 3-cube flower cluster, a 3-box rock, a 4-box bush pair, six awning slabs and nine pennants become one or two meshes each. Hub dressing 659 -> 466 at its caps | -193 |
| **Plots: fence rails merged** | 68 rail segments a plot become 10 through-rails (3.2 P-1), on the same fence line with the same posts | -464 |
| Plots: new dressing | 17 parts a plot (3.2) | +136 |
| Zones 1 and 2, start of zone 3 | each zone's dressing falls by about 40 (mountains 36 -> 8, slots, toppers and hangers -> clusters) | -90 |
| Skyline | 139 -> 84 | -55 |
| **Expected at the hub gate** | 6,142 - 744 | **about 5,400** |

The build is fuller where the player looks (trees in three sizes, a pond, flower beds on both kerbs, bunting on four lamp spans and
the back wall, striped round awnings, critters, a turning windmill over the wall) because one mesh now does the work of several
boxes. PERF-H measures; **pass is 6,000 or fewer, and the target is 5,700 or fewer** so the creature batches have room.
If PERF-H measures over 5,700, take in this order and report which: (1) H-18 vines on the side walls; (2) H-20 mounds; (3) H-16
lamp-span bunting; (4) P-6 training corner. Never: the lawn trees, the pond, the kerb flower beds, the awnings, the fence posts.
`FLOOR_CELL` 8 -> 16 in the hub (about -900 parts) stays the last lever and is not taken without the orchestrator: it changes the
lawn's checker, which every hub mockup keeps.

### 4.2 Per area

| Area | Parts (budget) | Of which dressing | Kit mesh instances | Kit triangles | Distinct mesh ids | Lights built | Emitters (summed Rate) | Tagged moving pieces |
|---|---|---|---|---|---|---|---|---|
| Hub (`Workspace.Hub`) | <= 2,450 (2,590 today) | <= 470 | <= 250 | <= 26k | <= 14 | 10 | 2 (10) | <= 75 |
| Plots (all 8) | <= 960 (1,272 today) | 17 a plot | 9 a plot | <= 1.2k a plot | (the hub's) | 1 a plot | 0 | 5 a plot |
| A zone room | <= 720 (708 to 765 today); zone 3 <= 740 | <= 265 | <= 135 | <= 14k | <= 14 | <= 6 | <= 2 (<= 16) | <= 45 |
| Skyline | <= 150 (139 today) | all | <= 70 | <= 9k | <= 9 | 0 | 0 | 2 models |
| **Hub gate view, loaded** | **<= 6,000, target <= 5,700** | | | | | | | |
| Place total | <= 11,000 (8,641 today; expected about 8,000) | | | | | | | |

- **Triangles:** the plan's lines stand: world triangles hub <= 70k and a zone room <= 55k, in view <= 300k. Expected: the hub gate
  view rises from 46k to about 68k (kit 26k + plots 9k, less the 8k of removed boxes); a zone room gains about 10k. If the hub
  passes 70k, drop H-5's flower beds to every second one before anything else (96 triangles each).
- **Distinct mesh ids:** the plan's line (6 a zone, 10 in the hub) cannot hold with a round kit; this spec uses up to 14 an area and
  27 in all (TEAM CALL M6-A3-2). Its purpose, draw calls, has room: 40 to 64 measured against 150. PERF-H confirms or hands back
  a number.
- **Shadows:** kit shadow casters are the six hub lawn canopies and the great oak. Shadow calls must stay <= 120 (109 today).
- **Neon:** <= 40 parts a zone (`FK.NEON_CAP`). In the hub only the 12 lanterns are Neon (8 lamp posts, 2 on the gantry, 2 on the gate).
- **Ambient:** <= 0.4 ms a frame with every zone's pieces loaded (AMB-1's own cap); at most 80 pieces updated a frame.
- **Lights:** 2.6. Counts above are built lights; at most 6 are ever on.

---

## 5. Rules every builder checks (a FAIL row each; none may be waived)
1. **No z-fighting.** `ZFIGHT 0 pairs` as today. Also: a standing kit piece is sunk 0.3 into what it stands on (`F.mesh` does it);
   a hanging one starts at the surface it hangs from; a flat card (cloth, bunting, vine) is at least 0.3 off any wall face; a flat
   plate is 0.2 thick with its top 0.2 above the floor and never overlaps another flat plate; the two copies of N-5 and N-6 are
   placed exactly as 2.3 says; no two pieces share a position. Print `KITFLAT PASS` after checking every N-4 plate against every other.
2. **Nothing in the walk path or a hazard's way.** No dressing part with height inside: the lane and the track (abs(v) <= 19), a
   throat below Y 20, a clear strip, the roam area (ground cover only, 3.4), a plot's aisle, spots, pads and driveway, the hub's
   six footpaths, a gate opening below Y 12. `HubMeasure` and `ZoneWalk` times unchanged; `HazardWay` unchanged; jump tests as M5.
3. **No BillboardGui, SurfaceGui or text** on any dressing part. Nothing keeps its screen size with distance.
4. **Streaming.** Zone dressing is plain parts in Folders under the zone's Nonatomic `Region`. Only the moving multi-part things
   are Models, each `Atomic` and 20 parts or fewer (`Sails`, `Swing`, `Dish`, the dish station's top, the flock, the balloon).
   Nothing new is Persistent except `Workspace.Skyline` (<= 150 parts). Plots stay Atomic.
5. **Anchored**, and `CanCollide`, `CanQuery`, `CanTouch` false on every dressing part, except: N-1 trunks, `Rock_B`, `Boat`, crates,
   barrels, fences, stall and gantry posts, benches, lamp posts (these collide, as their M5 versions did).
6. **`CastShadow` false** on every dressing part except the six hub lawn canopies, the great oak's canopies, the heroes' bodies,
   the ring, glove, gantry and stall posts (as M5).
7. **Skin rule.** No colour literal, asset id or name outside `Skins/`; both skins carry `kit`. Build scripts clone templates.
8. **Prints.** Each build prints, per area: parts, dressing parts, kit instances by piece, Neon count, lights, tagged pieces by
   tag, pieces moved and dropped at pilasters, and PASS/FAIL against 4.2.
9. **Re-runnable from an empty place** in the existing order; nothing hand-built.

---

## 6. The orchestrator's look (one frame pair per row: the capture beside the mockup; phone 874 x 402 first, then 640 x 300)
Save to `verification/m6-looks/<id>-<size>.png`. G_n = 236 + 200 (n - 1). Edit rows use FieldOfView 70.

| Id | Camera | Beside | Must be seen |
|---|---|---|---|
| LOOK-HUB-1 | edit, (206, 14, 130) -> (206, 16, 236) | `board-1-hub.png` A | round trees in three sizes on the lawns and terraces; flower beds along both kerbs; bunting between the lamp posts and under the gantry; round lanterns; four stalls with striped ROUND awnings, a barrel and a crate each; the pond with lily pads left of the track; rock and bush groups with gaps between them; trees and vines on the wall tops; the track, kerbs, start line and gate unchanged; **no cube tree, no cube bush anywhere** |
| LOOK-HUB-2 | play, phone, avatar on the start line facing back up the track | `board-1-hub.png` A | pennant swags on the back wall; the dirt trails; hills behind the wall; the ring and the glove (white band at its wrist) clearly different |
| LOOK-PLOT | play, phone, avatar on plot 1's bag pad, default camera; then turned to the gate | `board-2-plot.png` A | the tree with the tyre swing; the striped awning over the gallows; the lantern; bunting on the front fence; a bird on the corner post; the fence still reads as a picket fence with two rails; the name-board posts no longer fill the frame (L3); the bag, pad and spots untouched and unobstructed |
| LOOK-GATE | play, phone, avatar 30 studs before the hub gate | `board-1-hub.png` A, far end | leafy crowns and lanterns on the towers; zone 1's windmill over or beside the notch with its sails **turning** (two frames 2 s apart differ) |
| LOOK-Z1 | play, phone, zone 1, avatar on the lane at u 60, default camera | `board-3-zone1.png` A | canopy trees against both walls in two sizes; vines and swags on the walls; glowing windows; the hay cart; the pond; flower drifts and tufts on the lawn; bosses read first and no prop with height stands in the roam area; the windmill ahead |
| LOOK-Z3 | edit, (206, 6, G_3 - 10) -> (206, 12, G_3 + 200) | `board-4-zone3.png` A | the skull panel on the lintel with rope swags either side; lanterns and torn red banners on the towers; nothing under the lintel; palms, the dock with the boat, the treasure; the ship's cloth sails; the lighthouse |
| LOOK-Z5 | play, phone, zone 5, avatar on the lane at u 60 | `board-5-lava.png` A | the lava fall and channel glowing; the ribcage; basalt columns; dead trees; Neon seams in the ground; the volcano with its plume; daytime, the next gate crisp |
| LOOK-Z2, Z4, Z6 | play, phone, avatar on the lane at u 60; then edit (206, 10, G_n) -> (206, 16, G_n + 200) | this file's 3.6 (no mockup) | both signature pieces named in 3.6 found in the first frame; the zone reads as its theme with the HUD covered; the same cluster-and-gap rhythm as zone 1 |
| LOOK-SKY | edit, (206, 20, 236) -> (206, 26, 60); then play from the hub's start line | `board-6-skyline.png` A | three bands over the back wall, each paler: round hills with trees, mid hills, flat far mountains with the volcano tease; trees on the wall tops; the flock; the balloon |
| LOOK-WALK | play, phone, walk hub -> zone 2's gate | none | nothing pops in over a wall; no light pops on or off within sight (if one does: `Config.Ambient` range, not a look fix) |

Each zone's look passes before the next zone is built. A look that fails twice goes one model up (the stuck rule).
**Can't be judged from stills, for the manager's playtest:** whether the sway, the critters and the sails feel alive or busy;
whether the lanterns' light is worth its cost; whether the hub feels fuller or cluttered with eight players in it.

---

## 7. Every mockup element: built as, or dropped because

| Board | # | Element | Built as / dropped because |
|---|---|---|---|
| 1 hub | 1 | Round canopy trees | H-1, H-2, H-19 |
| | 2 | Pond with lily pads | H-8 |
| | 3 | Bunting and lantern posts | H-12, H-15, H-16 |
| | 4 | Stalls with round awnings, barrels, crates | H-13 |
| | 5 | Flower beds along the kerbs | H-5 |
| | 6 | Rock and bush clusters | H-7 |
| | 7 | Worn dirt paths | H-9 |
| | 8 | Wall-top trees and vines, hills, turning windmill | H-18, H-19, H-20, 3.9 band 1, 3.5 hero A |
| 2 plot | 1 | Corner tree with a tyre swing | P-3 (moved to the left side: the corners hold spots) |
| | 2 | Fence with Ball caps and bunting | bunting P-8. **Ball caps dropped**: 36 posts a plot, 8 plots, against the hub gate's part budget |
| | 3 | Striped awning on the gallows | P-4 |
| | 4 | Hanging lantern | P-5 |
| | 5 | Training corner | P-6 (dumbbell and kettlebell; **towel rack and bucket dropped**: parts) |
| | 6 | Bench, bushes, flowers | bush and flowers P-7. **Bench dropped**: no clear floor off the aisle |
| | 7 | Pebble-edged stones, tufts, doormat | **dropped**: the stones are the cash pads, which stay clean so they read |
| | 8 | Bird, butterfly | bird P-9; butterflies are the hub's (H-22) |
| 3 zone 1 | 1 | Canopy trees against the walls, 3 sizes | TREE-L, TREE-S, TOP-TREE |
| | 2 | Vines and blossom over the lip | 3.4 (d) |
| | 3 | Planter ledges with a small tree | 3.5 |
| | 4 | Hay cart and round bales | SA |
| | 5 | Pond with reeds and mossy rocks | SB |
| | 6 | Flower drifts, tufts, dirt trail | 3.4 (f) |
| | 7 | Windmill over the far gate, sails turn | hero A, rebuilt rotor |
| | 8 | Petals, butterflies, birds, haze, sun on one wall | 3.5 life; 3.10. Trees the picture shows in the roam area stand on the shoulder |
| 4 zone 3 | 1 | Rope swags, skull on the lintel | 3.7 (B's cube skull, as picked). **Crossed swords dropped**: the skull panel replaced the emblem |
| | 2 | Hanging ship lanterns | the gate lanterns, on the towers (nothing may hang under the lintel) |
| | 3 | Torn red sail banners | 3.7 |
| | 4 | Palms with curved trunks | TREE-L, TREE-S |
| | 5 | Chest, barrels, rope coils | SB |
| | 6 | Dock, rowing boat, turquoise water, foam | SA (the boat is hauled onto the dock: nothing with height may stand in the roam area) |
| | 7 | Ship masts and cloth sails, gulls | hero A's cloth sails; gulls |
| | 8 | Seaweed, barnacles, rocks, crabs at the gate foot | crabs in SA and SB. **Gate-foot pieces dropped**: the clear strip before a gate holds nothing |
| 5 lava | | Lava falls, channel, ribcage, basalt columns, boulders, dead trees, cracked ground, braziers, forge smoke, volcano plume | 3.8. Wedge flames are `Tuft` flames. Lava falls: one (SB), not one per niche: the Neon cap |
| 6 skyline | | Wall-top trees, grass lips, vines; band 1; band 2 hills; band 3 mountains with the volcano; clouds, flock, balloon | 3.1, 3.4 (e), 3.9. **Rocket tease and brick spires behind the hub dropped**: the real heroes already show over the walls. The zone landmarks on band 2 are the zones' own heroes |
| B extras | | Pennant swags; wall windows and colour band; cube skull panel | H-21 and 3.4 (d); 3.4 (d); 3.7 |

---

## 8. Build order
1. KIT-1 models the 27 pieces and the ripple tile; the main session imports them into `ServerStorage.KitScratch` and pastes the ids.
2. AMB-1 builds the controller against the tag table (it can start now on stand-in parts carrying the tags).
3. B-HUB: `Dressing.kit` (both skins), the `FillKit` helpers, 3.1, 3.2, 3.3. Then LOOK-HUB, LOOK-PLOT, LOOK-GATE.
4. PERF-H: 4.1, the lights test of 2.6, the mesh-id line of 4.2. Levers back to B-HUB if needed.
5. B-Z1 (the pilot for 3.4), its look; then B-Z2 .. B-Z6, one at a time, a look between each. LT-1's values ride with each turn.
6. B-SKY: 3.9, `SetStreamingModes` (the Atomic models of rule 4), `ApplyShadows`.

## 9. Open items and the calls made here (logged in `decisions.md` as TEAM CALL M6-A3-1 to 14)
- **O-1 (orchestrator):** three style-guide sentences outside the two changed lines now disagree in letter (section 1). Not edited.
- **O-2 (blocks the kit IMPORT, not KIT-1's modelling):** uploading 27 meshes and one texture to the group is not in the pack's
  approved asset list. The mockup sheet said direction A needs "about 20 small meshes (needs your OK)" and the manager picked A; the
  orchestrator should log that the pick covers it, or ask, before the main session imports.
- **O-3 (PERF-H):** the mesh-id line (4.2), `LIGHTS_ON_TOUCH` (2.6), and the hub gate number (4.1) are measurements this file only
  budgets.
- **O-4 (KIT-1):** `MeshPart.DoubleSided` and `CollisionFidelity = Box` on import are assumed; 2.1 says what to do if either fails.

## Suggestions from the vault (optional; the manager picks; none is built)
- Critters that cross the lane's edges as ambient traffic (`one-road-lots-both-sides-forest-boundary.md`, unverified).
- A stronger per-zone colour grade than 3.10 (`warm-emissive-glow-and-hazy-distance.md`, unverified; phone cost unmeasured).

## Patterns and playbooks applied
`vault/playbooks/art-director.md` (fewer shapes, repeated; a simple style applied consistently; the manager's pick decides);
`vault/playbooks/quality-bar.md` Look; `approved-look-wins-over-budget-report-the-cost.md` (4.1 keeps the picked look and names the
last lever instead of taking it); `own-scene-and-approved-image-as-style-references.md`; `m6-map-research.md` techniques 1, 2, 3, 4,
6 to 12; `vault/roblox-docs/environment-art-and-set-dressing.md` (identical meshes batch), `instance-streaming.md` (Atomic models
small). Team rules kept: `StudLook` on every part, colours only in `Skins/`, z-fighting at 0, world labels never constant-size.

## Unverified (everything, until built)
Part counts (arithmetic from the scripts and the M5 gate run); triangle counts (caps, not measured); every phone cost; the lights'
cost; whether `DoubleSided` and Box collision are available; how the round kit reads beside studs at 874 x 402 (the pilot is zone 1
and the hub gate view).
