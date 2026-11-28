# M3 world look spec: walls, hub, floors, fences, zones, lighting (art-director, 2026-11-28)

For: builder (M3-12d hub re-run, M3-13 plots, M3-14 = F5-2 zones, M3-15/16 landmarks), lighting-specialist (M3-20b),
the orchestrator (the on-screen look in section 8). Owner of this file: art-director. Quality pass: **Look**.
Written after the orchestrator FAILED the hub look (`verification/m3-w1-look/README.md`, `hub-far.jpg`, `hub-gate.jpg`).

**The manager's words (spec):** "make sure your taking notes of the map. the walls, the lobby, the fenced area. I like
the tall walls and style" (2026-11-26, about the three games in `vault/observations/2026-11-26-*.md`); "we need to use
the stud texture that roblox games all use"; "it will take user really long to grab stuff since map is so big".
References are used for technique only. No layout, model, colour set or asset of theirs is copied: the recipes below
are our own block construction in our own palette.

Every number here is meant to be applied as written. Where this file and the pack differ, the differences are listed
in section 9 for the manager's M4 review. Colours: hex lives only in `Skins/*/Tokens.lua` (the skin rule); this file
names the token and gives the hex the builder writes into the skin table.

---

## 1. Diagnosis: why the hub fails and the references read as "tall walls and style"

What the two captures show (`hub-far.jpg` from (206, 14, 40); `hub-gate.jpg` from (206, 9, 175)):
1. **Height to width.** A 24-stud wall around a 412 x 234 yard. From the yard centre the side walls are 206 studs away:
   24 studs there is 6.7 degrees, about 10% of a phone's screen height. The references put a 5-to-8-avatar wall (25 to
   40 studs) round a lobby or a lane that is 1.5 to 4 wall-heights across (Throw Food's lobby and canyon, Escape
   Tsunami's corridor). Steal An Egg has a wide field, and it still reads walled because its wall carries big pattern.
2. **One flat colour.** The wall is one brick red with nothing on it. Legacy studs (`SurfaceType.Studs`, 1-stud pitch)
   are below 2 px each beyond about 50 studs on a phone, so a far wall turns into a flat red slab. In every reference the
   wall carries a pattern that is still readable at distance: big inset studs, a two-tone block checker, or both. We
   keep the manager's legacy studs, which work up close, and add a pattern that works at distance: **8 x 8-stud two-tone
   blocks, every other one standing 1 stud proud**, so the sun draws a shadow edge on each block.
3. **No cap.** A 1-stud grass band reads as a line. The references top the wall with a thick green overhang that
   steps out over the face, hangs down in uneven drips and has a crenellated, stepped edge against the sky. That cap is
   most of the "style".
4. **Washed-out floor.** The grass `#A9D86B` has hue 86 degrees (yellow-green) and L* 81. Under Brightness 3, Exposure
   +0.15, a warm `ColorShift_Top` `#FFF4D6`, Atmosphere Haze 1.2 and EnvironmentDiffuse 1 it comes out pale yellow. The
   references' floors are a saturated green two-tone checker (hue about 100, clearly two values).
5. **Long empty runs.** A 412-stud wall with no break, and an empty yard. The references break the runs with
   buttresses, wall blocks, stepped cliff corners, stalls, fences and props every few dozen studs.
6. **What already works:** the banded green gate and its sign, the track and chevrons, studs up close.

The fix is in three parts. Make the walls taller and patterned (section 2). Make the yard a little smaller and fill
its dead corners (section 3). Make the floor vivid and lit right (sections 4 and 7).

---

## 2. Walls: one recipe for the hub, the zones, the gates and the bays

### 2.1 The module
- **Block module 8 x 8 studs.** Every wall pattern, floor tile and gate band lines up to it. Along a wall the grid is
  absolute world coordinates: cell edges at multiples of 8 in X (back and front walls) or Z (side and zone walls).
- **Heights.** `H = 8r + 16`, where r is the number of checker rows.
  - **Hub: r = 3, H = 40** (8 avatars, the top of the references' range: the lobby is the tallest space).
  - **Zone rooms, throats, return walls and landmark bays: r = 2, H = 32.**
  - **Gate towers: H + 8** (48 at the hub, 40 between zones).

### 2.2 The parts of one wall run (inner face; "depth" is measured from the inner face into the open space)
| Part | Y (bottom..top) | Depth | Along the wall | Token | Notes |
|---|---|---|---|---|---|
| Lower body | -1 .. 2+8r (26 hub, 18 zone) | -2 .. 0 (wall 2 thick) | full run | `zoneN.wallA` | one part per run |
| Shade band | 2+8r .. 10+8r (26..34 hub, 18..26 zone) | -2 .. 0 | full run | `zoneN.wallTrim` | the dark band under the grass. One part per run |
| Base course | 0 .. 2 | 0 .. 2 | segments between pilasters | `zoneN.wallTrim` | ends touch pilaster sides |
| Checker cells | rows Y 2..10, 10..18 (, 18..26 hub) | 0 .. 1 (1 proud) | 8 wide; only cells with (i + j) odd, i = floor(along/8), j = row index from 0 | `zoneN.wallB` | the body shows wallA between them, which gives the checker. Clip to the run's ends; drop a sliver under 2 wide |
| Cap | 10+8r .. 13+8r (34..37 hub, 26..29 zone) | -2 .. +3 (3-stud overhang into the space) | full run | `zoneN.capA` | one part per run |
| Merlons | 13+8r .. 16+8r (37..40 hub, 29..32 zone) | -2 .. +2 (stepped back 1 from the cap edge) | [8k+4, 8k+8] | `zoneN.capB` | the crenellated silhouette |
| Drips | top at cap bottom; heights cycle 3, 6, 3, 0 along k | 0 .. 2 | [8k+2, 8k+6] | k even `capB`, k odd `capA` | grass hanging over the shade band. Bottoms land at 31/28 (hub) or 23/20 (zone), never on a row edge |
| Pilasters | 0 .. 9+8r (33 hub, 25 zone) | 0 .. 3 | [p, p+4], p = 22 mod 48 (22, 70, 118, ...) | `zoneN.wallTrim` | a buttress every 48 studs that breaks the run. Stops 1 under the cap (a shadow line) |

- **Outer faces:** only body and band (flat). Exception: the hub front wall's outer face (zone 1's throat looks back at
  it) gets cells, drips, base course and pilasters as well, mirrored to depth toward +Z.
- **Covered pieces:** a cell, drip, merlon or pilaster that intersects a tower, terrace, step stack or bay is clipped
  to its uncovered part, or dropped when what is left is under 2 studs. Base course and pilasters are skipped where a
  terrace or stack stands.
- **Z-fighting.** The offsets above are chosen so that no two visible faces share a plane and a facing (cells at +1,
  drips/base at +2, cap/pilasters at +3; cells on 8k, drips on 8k+2/8k+6, merlons on 8k+4/8k+8, pilasters on 22/26
  mod 48; drip bottoms off row edges). The `ZFIGHT` scan must stay at 0 pairs. If it flags a pair, move the decoration,
  never the cell grid.
- **Studs:** every part goes through `StudLook.apply` (legacy studs: top and the four sides of a part 1 or more tall).
  So the yard-facing face of every cell, the body and the cap carries studs. **How the pattern survives distance:**
  near (under about 50 studs) the legacy studs read. Far (50 to 400 studs) the 8-stud blocks read: on a 402-px phone
  a cell is 13 px at 200 studs and 6.6 px at 400. The blocks' 1-stud relief throws a sun shadow on every proud cell's
  lower edge, and the wallA/wallB pair differs by L* 10 to 12 (section 6 table), so the checker stays visible through
  the haze.
- `CastShadow` true on every wall part (the relief needs it).

### 2.3 Part budget per 100 studs of wall (phones)
Hub (r = 3): body + band + cap 3, base segments 2, cells 19, merlons 13, drips 10 (3 of every 4 slots), pilasters 2:
**about 49**. Zones (r = 2): **about 43**. **Cap: 55 per 100 studs of wall.** Hub walls about 1,220 studs inside plus the
front outer face: about 690 parts. Zones: about 300 studs of wall each, about 130 parts, about 780 for six. The world
target is **6,000 parts or fewer, the hub 3,000 or fewer** (plots and scenery included); M3-41 measures. If it is over,
the first saving is the floor cell (section 4: 8 -> 16) and the second is drips every 16 instead of every 8.

### 2.4 Gate towers (the hub gate and every zone gate)
- Two towers, **8 x 8**, flanking the 36-wide opening: hub X 180..188 and 224..232, Z 231..239 (3 proud on each face of
  the front wall); zones, the same in zone frame (v = +/-18..+/-26, u = L-3..L+3).
- Height H + 8. Built as **4-stud bands** (one part each, 8 x 4 x 8) alternating the entered zone's `floorA` / `floorB`,
  starting with `floorA` at Y 0. Four 2 x 2 x 2 corner merlons on top in `capB`.
- **Lintel** 36 across, Y 12..16, in 4-wide segments alternating `floorB`/`floorA` (as now), with the sign plate on its
  yard face (as now, Z 233..234 at the hub). **No header above the lintel: the notch between the towers is open to the
  sky from Y 16**, so the next zone's landmark shows through it. Remove the hub's `Header_*` parts.
- Wall runs, caps and merlons end at the towers' side faces.

---

## 3. The hub: one recommended footprint

**Recommendation: keep the plot template and the U. Cut the empty front band, raise the walls to 40, fill the two dead
back corners with stepped cliff terraces, add stacks and pilasters to break the runs, and add footpaths.** The 17-spot
plot (50 x 92, `base-layout.md` section 3, minus the lock pieces) is the manager-approved template and the reason the
hub is wide. Re-arranging the eight plots (two facing rows, a ring) was measured on paper and makes the far plots
walk further, not less. The empty space is the 30-stud strip in front of the side plots and the two 92 x 92 back
corners: the first is cut, the second becomes wall mass.

### 3.1 Coordinates (hub frame = world; X across, Z toward the gate, Y up, ground top Y 0, gate unchanged at Z 234..236)
| Piece | Where |
|---|---|
| Inside the walls | **X 0..412, Z 18..234 (412 x 216)**. Was Z 0..234. The gate, the front wall and every zone coordinate stay where they are |
| Back wall | Z 16..18 (inner face 18), X -2..414, H 40 |
| Side walls | X -2..0 and 412..414, Z 16..236, H 40 |
| Front wall | Z 234..236, runs X 0..180 and 232..412, H 40. Both faces patterned (section 2.2) |
| Invisible blockers | unchanged (X 0..188 / 224..412, Z 232..236, Y 0..14, `HFB_Blocker`) |
| Dirt / skirt | X -2..414, Z 16..236 (shifted from Z -2) |
| Plots 3, 4, 5, 6 (back row, face +Z) | X 100..150, 154..204, 208..258, 262..312; Z 22..114; entrances on Z 114 at X 125, 179, 233, 287 |
| Plots 2, 1 (left wall, face +X) | X 4..96; plot 2 Z 118..168, plot 1 Z 172..222; entrances on X 96 at Z 143, 197 |
| Plots 7, 8 (right wall, face -X) | X 316..408; plot 7 Z 118..168, plot 8 Z 172..222; entrances on X 316 at Z 143, 197 |
| Bag pads (template, as base-layout section 3) | local (35..43, 3..11): plot 1 (front fence X 96, local x = 0 at Z 222) at X 85..93, Z 179..187 -> the builder computes all 8 from the template's turn; never mirrored |
| Track | X 188..224, **Z 118..236** (was 100); kerbs X 187..188 and 224..225, Z 118..233 |
| Start line | unchanged, Z 226..228 |
| Chevrons | unchanged centres Z 130, 170, 210; new size (section 4.3) |
| Footpaths (new, section 4.2) | left back: X 119..187, Z 118..124; right back: X 225..293, Z 118..124; left side: X 100..187 at Z 140..146 and 194..200; right side: X 225..312 at Z 140..146 and 194..200 |
| Fallback spawn | unchanged (206, 160) |
| Plot spawns | per plot from the template (base-layout section 3), facing the bag |
| Back-corner terraces (new) | Left, 4 tiers against the back and left walls: T1 X 0..86, Z 18..106, top Y 8; T2 X 0..62, Z 18..82, top 20; T3 X 0..38, Z 18..58, top 30; T4 X 0..18, Z 18..38, top 38. Each tier = a body (Y 0 .. top-1) + a 1-stud grass slab on top (top-1 .. top). Bodies alternate `zone1.wallA` (T1, T3) / `zone1.wallB` (T2, T4); slabs alternate `capA` / `capB`. Right corner: the same, mirrored about X 206 (X 412 - x). No floor cells under a terrace. Players cannot climb them (8 studs > jump 7.2) |
| Front-wall step stacks (new) | Left, 3 tiers against the front wall's inner face: S1 X 130..162, Z 226..234, top 8; S2 X 134..158, Z 228..234, top 16; S3 X 138..154, Z 230..234, top 24. Body + 1-stud slab each, same colours as the terraces. Right: mirrored (X 250..282 ...) |
| Gate towers | section 2.4 |
| Scenery (`Dressing.hub`, rewritten) | **cornerTrees** (on the terraces; trunk starts at that tier's top): (74, 94) on T1, (50, 70) on T2, (28, 48) on T3. **cornerBushes** (on T1): (70, 100). **cornerFlowers** (floor): (90, 60), (40, 108), (60, 110). **frontBushes** (floor): (8, 226), (40, 226), (70, 226), (104, 224), (166, 222). **frontFlowers**: (24, 228), (56, 228), (88, 228), (118, 222), (172, 214). All mirrored for the right half, as now. Each stays 4 off every fence and kerb |
| Shop / upgrade stalls, leaderboards | **Not built.** The brief has no leaderboard in version 1 and no shared stands (they are optional suggestions, base-layout section 9). The Upgrades panel opens at each plot's bag sign (D 3.2). Put to the manager as Q17 (`manager-todo.md`). If yes, they stand on the front wall's inner face in front of the step stacks, facing the yard |

### 3.2 Walk times at speed 24 (bag pad to the gate; base-layout's routes minus the 18 studs cut)
| Plots | Bag to the gate | At 24 | Was (pack, at 16) |
|---|---|---|---|
| 1 and 8 | 121 | 5.0 s | 139, 8.7 s |
| 4 and 5 | 138 | 5.8 s | 156, 9.8 s |
| 2 and 7 | 153 | 6.4 s | 171, 10.7 s |
| 3 and 6 | 158 | 6.6 s | 176, 11.0 s |
From the gate to zone 1's room (30 studs): +1.25 s. A zone 1 round trip without the fight: about 15 to 18 s (pack at
16: about 32 to 37 s). M3-43 measures the real numbers with `HubMeasure`.

---

## 4. Floors

### 4.1 Checker
- **Two-tone checker, 8 x 8 cells, flush** (each cell one part, Y -1..0, under the walls' faces; edges on multiples of 8
  in world X and Z; partial cells at the edges). Colour `zoneN.floorA` where (floor(X/8) + floor(Z/8)) is even, else
  `floorB`. No overlay plates, so nobody trips. Everything (pads, posts, track) sits on Y 0.
- **The hub and zone 1 use `zone1.floorA` / `floorB`.** Plot interiors keep the same checker: a plot is marked by its
  fence, driveway, name board and pads, as in the references, not by a different floor.
- Budget: hub about 1,300 cells. If M3-41 measures the hub over 3,000 parts, set `FLOOR_CELL = 16` (one constant in
  BuildHub and BuildLane).
- Zones: the same checker over the room, the bays and the throat outside the lane, in the zone's tokens.

### 4.2 Paths
- Footpaths (section 3.1 coordinates), **6 wide, Y 0..0.2, `laneGrey`**, studs on top, no kerbs. They join the 12-wide
  driveways (`laneGrey`, as base-layout) to the track's kerb, so every plot has a grey road to the start line.

### 4.3 Floor arrows (the hub track's three chevrons and the lane's every 40 studs)
- Each chevron is 9 plates, `arrowYellow`, Y 0.2..0.4 on the track. Arms: for k = 0..3, a left plate X 192+3k .. 196+3k
  and a right plate X 216-3k .. 220-3k, both at Z z0+2k .. z0+2k+2. Tip: X 202..210, Z z0+8 .. z0+10. z0 = centre - 5.
  The chevron spans 28 of the track's 36 and points to +Z. It replaces the current 8-plate chevrons.
- Zone centre lines keep the style guide's dashes (2-stud strip, 4-stud dashes, the zone's `floorB`).

---

## 5. Fences, plots, pads, the sign

### 5.1 Fence (every plot edge, waist-to-chest high: the references' "this space is yours")
- **Posts 2 x 2 x 4** (Y 0..4), every 8 studs along the edge, and at every corner and each side of the 12-wide entrance.
  Token `fencePost`.
- **Rails 1 tall x 1 deep, two of them at Y 1..2 and Y 3..4**, between post faces, flush with the fence's yard-side
  face. Token `fenceRail`.
- Fence centred on the plot edge, inside the plot's 50 x 92 (posts occupy the outer 2 studs). The invisible
  `HFB_Blocker` on the fence line stays as M3-13 says (to 10 studs), so the entrance is the only way in. No lock, no
  shield (F8).
- Parts per plot: 284 studs of edge / 8 -> about 38 posts + about 70 rails.

### 5.2 Plot pieces (base-layout sections 3 and 4, unchanged unless said)
- Plot floor: the yard checker (section 4.1).
- Driveway 12 x 4, `laneGrey`, Y 0..0.2.
- Bag pad 8 x 8 x 1 `kerbWhite` with a 1-stud `bagRed` border; plinth `padStone`. Spots 8 x 8 x 1 `padStone`, rim
  white / tier colour as base-layout. Cash pads 8 x 3 x 1 `cashGreen`. Crate 6 x 6 x 6 `shopGold` with white rails. All
  1 stud proud of the floor, which gives relief.
- **Name board** (the sign over the entrance): 16 x 4 x 1 (was 3.5: whole studs), Y 8..12, `plateBlue`, smooth (sign
  list), owner's name in white Montserrat Black with ink outline, letters 2.4. Two posts 2 x 2 x 12 in `fencePost` (they
  replace the entrance's two fence posts and stand taller than them).
- Bag sign and spots-full sign: as base-layout, on `fencePost` posts.

---

## 6. Zone regions and the lane

### 6.1 Shape (zone frame: u = studs past the zone's gate line along +Z; v = X - 206; L = the zone's length from `Config.Zones`, 120 by the style guide)
| Piece | Where |
|---|---|
| Throat (hazard) | u 0..30, walls' inner faces at v = +/-19 (outside the kerbs), H 32 |
| Return walls | at u = 30, from v +/-19 to +/-38, facing +u, H 32 |
| Room (roam area per D 2.1) | u 30..L, walls' inner faces at v = +/-38, H 32 |
| End wall | at u = L, from v +/-26 to +/-38 (the towers stand at +/-18..26), H 32; the next zone's gate (section 2.4) |
| Landmark bay | one per zone, centred at u = (30 + L) / 2: 24 wide along u, 16 deep (the wall steps out from v 38 to 54 and back). Odd zones on the left (v < 0), even zones on the right. Bay walls use the same recipe. Outside the roam area, so no keep-out box is needed |
| Landmark | in its bay, footprint at most 20 x 14, **at least 48 tall** (16 over the 32 wall), so it shows over the walls and through the open gate notch from the zone before |
| Other 7 props | on the 4-stud shoulder (v 34..38) only if 3 or fewer deep (flowers, bushes, fence runs); bigger ones get `HFB_RoamBlock` keep-outs, at most 15% of the room (D 2.1), or stand outside the walls with their tops showing |
| Mountains (M3-14) | stepped, at least 16 behind the walls' outer faces, tops 48 to 72, bodies `zoneN.wallTrim`, tops `capA`/`capB`; never in line with a bay |
| Floor | section 4.1 checker in the zone's tokens; lane, kerbs and arrows as the style guide |
| Zone 1 starts at the hub | its throat walls start at Z 239 (the gate towers' outer face) |

### 6.2 Colours per zone (new tokens; add the same keys to BOTH skins: brickbrawl values below, stub any distinct values)
Ground colours are shifted vivid (the manager's references; the style guide's "under 60% saturation" is changed,
section 9). Walls keep the style guide's structure/dark colours as `wallA`. Checker pairs differ by L* 7 to 12.

| Token key | Z1 Brick Meadow | Z2 Sand Blocks | Z3 Pirate Plates | Z4 Ice Blocks | Z5 Lava Bricks | Z6 Space Baseplate |
|---|---|---|---|---|---|---|
| `zoneN.floorA` | `#6CCB3F` | `#E8C47E` | `#F6E8BC` | `#F2F8FD` | `#9A8586` | `#5D6ED4` |
| `zoneN.floorB` | `#4FAA2C` | `#D2A862` | `#E0C684` | `#C5DDF1` | `#7F6E72` | `#4757BA` |
| `zoneN.wallA` | `#B5563C` | `#C8643C` | `#8A5A3C` | `#6F7FA3` | `#3E3842` | `#2C3A78` |
| `zoneN.wallB` | `#D47A55` | `#E0845A` | `#A87452` | `#8C9BC0` | `#5A5160` | `#3F509A` |
| `zoneN.wallTrim` | `#8E3F2B` | `#9C4A2B` | `#6B4430` | `#56658A` | `#2B262F` | `#212C5C` |
| `zoneN.capA` | `#6CCB3F` | `#E8C47E` | `#F6E8BC` | `#F2F8FD` | `#9A8586` | `#B9C0D4` |
| `zoneN.capB` | `#4FAA2C` | `#D2A862` | `#E0C684` | `#C5DDF1` | `#7F6E72` | `#9FA8C0` |

Shared world tokens (new): `fencePost` `#8B5A36`, `fenceRail` `#DDA75E`.
Neighbours differ: grass green / warm tan / pale cream with brown plank walls / white-blue with slate walls / ash with
basalt walls / blue-violet with navy walls and moon-rock caps. No floor uses `arrowYellow`, `alarmOrange`, `hussRed` or a
tier colour. The hub is `zone1`.

### 6.3 Landmark per zone (style guide names; in the bay; at least 48 tall)
1 windmill (left bay), 2 stepped pyramid (right), 3 brick ship's mast and hull, bow out of the bay (left), 4 snow fort
tower (right), 5 stepped volcano with a Neon lava core cube (left), 6 rocket on a pad (right). Built by M3-15/16 from
the zone's own tokens; recipes are theirs.

### 6.4 Gates between zones
Section 2.4: towers 8 x 8 x 40 in the entered zone's `floorA`/`floorB` bands, lintel 12..16 with the two-line sign, open
notch above, end walls 32 tall either side. The gate is the only way between zones.

---

## 7. Lighting corrections (`Skins/brickbrawl/Lighting.lua`; the stub keeps the same keys)
Why the floor reads pale yellow: a warm sun tint, high exposure and brightness, strong sky diffuse on up-facing faces,
haze and bloom whitening everything, all on a yellow-green grass. Fix by light and by colour (section 6.2) together.

| Key | Now | New |
|---|---|---|
| `base.clockTime` | 13.0 | **12.5** (shadows short inside 32/40 walls) |
| `base.geographicLatitude` | 35 | **20** (higher noon sun: a 40 wall's shadow about 12 to 16 studs, not across the lane) |
| `base.brightness` | 3 | **2.25** |
| `base.exposureCompensation` | 0.15 | **-0.15** |
| `base.ambient` | `#8A91A6` | keep (shade inside the walls stays blue) |
| `base.colorShiftTop` | `#FFF4D6` | **`#FFFFFF`** (the warm shift is what yellows the grass) |
| `base.colorShiftBottom` | `#C9D6F0` | keep |
| `base.environmentDiffuseScale` | 1 | **0.5** |
| `base.environmentSpecularScale` | 0.2 | keep |
| `atmosphere.haze` / `glare` | 1.2 / 0.1 | **0.4 / 0** |
| `atmosphere.offset`, `color`, `decay` | | keep |
| `bloom` intensity / size / threshold | 0.3 / 24 / 0.95 | **0.2 / 24 / 1.4** (only Neon blooms; white kerbs and text don't) |
| `depthOfField` focus / inFocus / far | 60 / 90 / 0.18 | **80 / 150 / 0.08** (the far walls' checker stays sharp) |
| `colorCorrection` brightness / contrast / saturation | 0.02 / 0.08 / 0.14 | **0 / 0.12 / 0.25** |
| `colorCorrection.tintColor` | `#FFFBF2` | keep (= zone 1's tint) |
| `zones[n].atmosphereDensity` | 0.28, 0.32, 0.26, 0.36, 0.38, 0.34 | **0.22, 0.26, 0.20, 0.28, 0.30, 0.26** |
| `zones[n].atmosphereColor`, `tint`, `outdoorAmbient` | | **keep all six (per-zone tints kept)** |
| `phone.bloomIntensity` | 0.15 | **0.1**; DoF off, sun rays off as now |

If the shot in section 8 check L1 still fails, the lighting-specialist changes ONLY `exposureCompensation` in 0.05 steps
(down to -0.3) and reports it, and doesn't change anything else.

---

## 8. Acceptance: the orchestrator's on-screen look
Edit-mode camera (Workspace.CurrentCamera CFrame, FieldOfView 70), then the same in play mode at the default camera.
**Phone 874 x 402** (device emulator, landscape) first, then **desktop 1920 x 1080**. Save each shot as
`verification/m3-world-look/<id>-<phone|desk>.png`.

| Id | Camera at -> looking at | Must be seen |
|---|---|---|
| L1 | (206, 14, 150) -> (206, 20, 236) | Gate towers in green bands rising over the 40 wall; open sky in the notch above the lintel; the front wall's two-tone 8-stud blocks clearly distinct; the grass cap's overhang, drips and merlon silhouette; floor a vivid two-tone green checker up to the wall. **Pixel check:** a sunlit floor pixel in the lower third has HSV hue 85 to 130, S >= 0.45, V 0.55 to 0.90 (not pale yellow). Walls >= 25% of screen height |
| L2 | (206, 12, 226) -> (206, 10, 60) | The back plots' fences and name boards; the back wall above them still a checker (not flat) at about 210 studs; both corner terraces stepping up to the wall top, with trees; pilasters every 48 |
| L3 | (150, 10, 170) -> (40, 20, 50) | A terrace close: 4 tiers, alternating wall tones, grass slabs; drips over the shade band; no flicker anywhere (z-fighting) |
| L4 | (12, 6, 180) -> (0, 12, 180) (12 studs off the left wall) | Legacy studs on the body and on the proud cells; the 1-stud relief edges; base course and a pilaster |
| L5 | (110, 8, 197) -> (60, 2, 197) (plot 1's entrance) | Wood fence: brown posts every 8, two tan rails, waist-to-chest on an avatar; name board on its two tall posts; bag pad, spots and cash pads 1 proud of the checker; the grey driveway and path |
| L6 | (206, 10, 244) -> (206, 16, 356) | Zone 1's throat: a 32 canyon; the room widening at u 30; the windmill bay on the left; zone 2's banded gate towers at the far end with sky in the notch; the pyramid's top over the far wall |
| L7 to L11 | for n = 2..6: 10 studs past zone n's gate on the centre line, looking +Z | That zone's floor and wall colours (section 6.2), different from the zone before; its landmark bay; the next gate (zone 6: the end wall) |
| L12 | play mode, phone, avatar on plot 1's bag pad, default camera | The yard and the gate towers in view; nothing flat or pale; text on the name board readable |
| L13 | play mode, phone, avatar on the start line facing the gate | Shade at the foot of the front wall is blue-grey, not black (shade pixel V >= 0.35); the towers' bands and sign readable |
Also: `BuildHub` and `BuildLane` print `ZFIGHT PASS (0 pairs)`; part counts inside the budgets (section 2.3); the pack's
"no hex outside Skins" scan clean. Motion and sound can't be judged from stills: the manager's playtest judges how the
walk feels at 24 in the smaller yard.

---

## 9. Changed by the manager's direction, for the M4 review
Source: the manager's notes above ("I like the tall walls and style", "map is so big", the stud texture). Each item
can be reverted in one place.
| Pack says | This spec | Revert |
|---|---|---|
| Hub inside 412 x 234 (base-layout 2) | **412 x 216**: the 30-stud front band becomes 12; back wall at Z 16..18; plots +18 in Z | `HUB_Z0` in BuildHub (18 -> 0) |
| Back and side walls 16, front 4 (M3-12c had 24) | **40 everywhere in the hub; 32 in zones** (pack: 16, zone 1 4) | `WALL_R` (rows) |
| Wall: one colour, 1-stud grass top band | Two-tone 8 x 8 proud checker, shade band, 3-deep grass cap with drips and merlons, pilasters every 48 | the wall builder function |
| Back corners: scenery (92 x 92 each) | Stepped cliff terraces with the corner trees on them | terrace table |
| Front strip: scenery under 4 tall | Two step stacks breaking the front wall run | stack table |
| Gate pillars 4 x 4 x 16, lintel only (M3-12c: header to 24) | Towers 8 x 8 x 48 in 4-stud bands; open notch above the lintel | gate block |
| Sight line from every bag pad over the front wall to zone 1 | Through the gate notch only (zone 1's windmill shows in it) | with the wall height |
| Grass `#A9D86B` single colour; guide: grounds under 60% saturation | Vivid two-tone checker per zone (new `floorA/B` tokens); old ground tokens kept for UI/props | Tokens |
| Fence: kerb-white posts every 4, two rails, 3 tall | Wood fence: `fencePost` 2 x 2 x 4 every 8, two `fenceRail` rails | Tokens + fence function |
| Name board 16 x 3.5 x 1 on kerb-white posts | 16 x 4 x 1 on 2 x 2 x 12 `fencePost` posts | plot template |
| "Nothing in the yard but the track" | Plus six 6-wide grey footpaths from the driveways to the track | path table |
| Chevrons: 8 small plates | 9 plates, 28 wide | chevron function |
| Landmarks at least 40 tall, anywhere visible | At least 48, in a wall bay per zone | M3-15/16 |
| Lighting: the guide's table (M3-20-1) | Section 7 | Lighting.lua |

## 10. Who does what next (suggested; the orchestrator assigns and sets models)
- builder, sonnet: M3-12d `BuildHub.lua` to sections 2 to 4 (hub), Dressing hub rows, Tokens (both skins: the section
  6.2 keys + `fencePost`, `fenceRail`), `ZFIGHT` 0, part counts. Then M3-13 plots with section 5, then M3-14 with
  section 6. The wall recipe is one function in `studio/lib/` (`WallKit.lua`, loaded like StudLook) so the hub, zones,
  bays and gates share it.
- lighting-specialist, sonnet: section 7 into `Skins/*/Lighting.lua`, `SetupLighting`, check L1/L13 values by script.
- orchestrator: section 8 looks, then art-director M3-23 reviews the shots.

## Patterns and playbooks applied
- `vault/playbooks/art-director.md`: palette with jobs, one module repeated, references for technique only.
- `vault/playbooks/quality-bar.md` Look: no flat untextured blocks in a finished area, no empty map near spawn, colour
  that reads its job.
- Observations 2026-11-26 (three games): tall stud-textured enclosure (3 of 3), low fences inside tall walls, floor
  colour per zone, floor arrows. Pattern candidate "tall inset-stud walls enclosing the play space" (3 sources, style,
  not yet curated).
- Team rules kept: legacy studs through `StudLook` (the manager's choice), the z-fighting rule, world labels in studs,
  colours only in `Skins/`.
