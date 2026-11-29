# M5 world fill-in spec: props, floors, walls, skyline, hub life, the voxel arrow (art-director, 2026-11-28)

Task M5-A-1. For: builder M5-WF-1 (hub), builder M5-WF-2 (zones, skyline), builder M5-Z-1 (what comes off), modeler-3d
M5-B-1 (arrow, bag boss), the orchestrator (section 8 looks), art-director M5-LK-1 (review against this file).
Quality pass: **Look**. Repo: the game repo. Companion file: `requirements/m5-bag-boss-look.md` (the punching-bag boss).
Block-outs: `requirements/m5-world-fill/` (data files and renders).

**The manager's words (spec, `decisions.md` 2026-11-28):** G3 "map looks a little too basic/blocky. will you fill it
in/make it look better?"; G2 "the arrows on runway don't look good. I think it's pretty clear that's where it needs to
go no need for those"; G1 "remodel the pointy arrow in voxel style"; G5 "gates for each region with labels on what
region should be removed in exchange for things that pop up on screen on UI"; G7 "zones/regions should be longer and
maybe little wider"; G8 "there should be a boss that looks like a punching bag". Earlier, kept: "I like the tall walls
and style".

References (the three games of 2026-11-26) are used for technique only. Nothing below copies a layout, a model, a
colour set or an asset: every recipe is our own block construction in our own palette.

**How to read the recipes.** Every part is an axis-aligned box written `[a0..a1, y0..y1, d0..d1] colour`, in studs,
in the local frame named at the head of its table. All parts go through `K.mk` (`studio/lib/WallKit.lua`), so they get
legacy studs, are anchored, and are counted. Colour names are keys of the skin table in section 2.1 (hex lives only in
`Skins/`). "N" after a colour means `Material = Neon`. "T0.2" means `Transparency = 0.2`.

**Rules for every fill part (no exceptions):**
- `CastShadow = false` (pass `noshadow = true`) on every part in this file **except** hero landmarks, hub trees, the hub
  ring, statue, gantry and stall posts. (Plan budget: props under 6 studs and floor pieces cast no shadow; toppers,
  hangers, niches, bands, lamps and banners are added to that list so shadow draw calls stay under 120.)
- `CanCollide = true` for shoulder props, heroes, hub props; `false` (and `CanQuery`, `CanTouch` false) for floor
  plates, hangers, niche items, toppers, banner cloths, pennants and skyline pieces.
- No lights (`PointLight`, `SurfaceLight`, `SpotLight`) anywhere. Lamps are Neon cubes.
- No text, no SurfaceGui, no BillboardGui on any fill part.
- `ZFIGHT` must stay at 0 pairs. Every recipe below was laid out so no two visible faces share a plane and a facing.
  If the scan flags a pair, move the fill part by 1 stud along the wall, never the wall.
- Whole studs everywhere except the three flat floor pieces in section 3 (0.2 thick), which the task allows.

---

## 1. Diagnosis: why it reads "basic/blocky"

Looked at: the manager's capture `verification/m5-manager-playtest/zone1.webp`, `m3-w5-look/zone1-roamers.jpg`,
`throat-log.jpg`, `m3-w3-look/hub-from-gate.jpg`, and the eleven reference frames again.

| # | What is wrong in our captures | What the references do instead (technique) |
|---|---|---|
| D1 | **Empty floor planes.** Zone 1's room is two flat greens and a grey lane. The only things on the floor are bosses and yellow chevrons. The hub yard is 87 x 100 studs of checker each side of the track with nothing on it | Small things sit on the floor every few dozen studs: stepped green blocks, stumps, rocks, shells, a carpet of another colour across the lane |
| D2 | **Uniform wall rhythm.** One checker, one cap, a pilaster every 48, the same on 2,000 studs of wall. After the first look nothing new arrives | Walls change along their length: a hanging zigzag cap of uneven depth, big coloured panels, a stall or a board against the wall |
| D3 | **No mid-scale objects.** We have 8-stud wall blocks and 2 x 2 stand-in props 3 to 5 studs tall, six per zone. Nothing is between avatar size and wall size | Fences, stalls with striped awnings, boards, trees, hedges: things 6 to 16 studs tall that give the eye a middle step |
| D4 | **Flat skyline.** The top edge of every wall is the same merlon line against plain sky. Landmarks are stand-in stacks; nothing stands on or behind the walls | Trees stand on top of the canyon walls and behind them; a tower shows far down the lane |
| D5 | **Few colours per zone.** Zone 1 uses two greens, two brick reds and lane grey. No third wall tone, no accent anywhere | One accent used small and often (a blue-white awning, a pink flower, a yellow sign) on top of the two big colours |
| D6 | **No life.** Nothing moves except bosses; nothing says "people are here": no bench, no stall, no flag | A lobby with stalls, leaderboards, pets idling; flags and awnings |
| D7 | **The floor chevrons** (the manager's G2): big yellow zigzags that fight the bosses' rings and read as clutter | The lane is marked by its own colour and its edges |

The fix, in the same order: floor detail and scatter (section 3), wall variation (section 4), a prop kit on the
shoulder bands (section 2), wall-top pieces, two tall landmarks a zone and a skyline (sections 2.6, 2.7, 4.5), a third
wall tone and one accent per zone (2.1), hub life and swaying cloth (sections 5, 2.8), chevrons gone (section 3.1).

---

## 2. The prop kit

### 2.0 Frames and where things may stand

Zone frame (as `m5-design.md` 2.1): `u` = studs past the zone's gate along +Z, `v` = X - 206. Gate of zone n at
Z 236 + 200 (n - 1). All numbers come from `Config.Zones.REGION` at build time (never typed into the script); the
values below are what they are after M5-C-1.

| Band | Where | What may stand there |
|---|---|---|
| Hazard throat | u 0..30, abs(v) <= 19 | **Nothing from this file** except the two lane edge strips and the gate threshold (section 3) |
| Roam area | u 34..196, abs(v) <= 42 | **Nothing with height.** Only: floor cell recolours, lane edge strips, flat scatter plates 0.2 thick (section 3) |
| Clear strips | u 30..34 and 196..200, abs(v) <= 42 | Nothing |
| **Shoulder band** | u 30..200, abs(v) 42..46 (4 deep, against each room wall) | The prop kit (2.2 to 2.4). Each prop keeps its footprint inside the band |
| Wall faces | room walls, inner face | Third-tone band, niches, hangers (section 4) |
| Wall tops | on the cap | Toppers (2.5) |
| Landmark bay | u 103..127, abs(v) 46..62, one side (odd zones left, even zones right) | Hero A (2.6) |
| Behind the far wall | u 150..170, abs(v) 50..70, the side without the bay | Hero B (2.6) |
| Behind the walls | abs(v) >= 50 | Mountains (as built), skyline (2.7) |

Shoulder prop frame: `a` = along the wall in the direction of +u, 0 at the prop's start; `d` = distance from the
room wall's inner face toward the lane (0 at the wall, 4 at the roam edge); `y` up from the floor. The right side is
the left side with `d` measured from its own wall (so every prop is built once and placed by side). What is already in
the band (kept): the base course at d 0..2, y 0..2; the planter at d 2..4, y 0..1 between pilasters; pilasters at
d 0..3; proud checker cells at d 0..1, y 2..18; the cap's overhang at d 0..3 from y 20 (drips) and y 26.
**So every shoulder prop: stands on the planter (its lowest part starts at y 1, d 2..4); may reach back to d 1 only
above y 2; never passes d 4; never passes y 18.**

### 2.1 Colours: the skin table

A new block `fill` in `Skins/brickbrawl/Dressing.lua` (WF-2 owns `Dressing` in wave 3; the same keys go into
`Skins/stub/Dressing.lua` with any distinct values, so the skin check passes). Paste as written. `neon = true` means the
build script sets `Material = Neon` on parts of that role; `t` is Transparency.

```lua
	-- M5-A-1 world fill (requirements/m5-world-fill.md 2.1). Roles per zone; the build scripts pick by role name.
	fill = {
		shared = { lampGlow = hex("#FFE9A8"), laneEdge = hex("#7E8898"), ink = hex("#101820") },
		zones = {
			{ mass = hex("#8B5A36"), trim = hex("#DDA75E"), leaf = hex("#3F8A3F"), leaf2 = hex("#8FD13B"), pop = hex("#FF7FB6"), cloth = hex("#FF7FB6"), lamp = hex("#FFE9A8"), x1 = hex("#E3C567"), x2 = hex("#F2F4F7"), wallC = hex("#F0C987"), floorC = hex("#3E9426") },
			{ mass = hex("#D9B36A"), trim = hex("#C8643C"), leaf = hex("#4FA36A"), leaf2 = hex("#7CC48E"), pop = hex("#2FC4B8"), cloth = hex("#2FC4B8"), lamp = hex("#FFE9A8"), x1 = hex("#EDE3CF"), x2 = hex("#9C4A2B"), wallC = hex("#2FC4B8"), floorC = hex("#C29550") },
			{ mass = hex("#8A5A3C"), trim = hex("#6B4430"), leaf = hex("#3E9A4A"), leaf2 = hex("#6CC06A"), pop = hex("#C8443A"), cloth = hex("#C8443A"), lamp = hex("#FFE9A8"), x1 = hex("#F3EFE2"), x2 = hex("#C9A36A"), wallC = hex("#F3E7B6"), floorC = hex("#CDB06C") },
			{ mass = hex("#6F7FA3"), trim = hex("#56658A"), leaf = hex("#2F7F6E"), leaf2 = hex("#F1F6FB"), pop = hex("#B58CFF"), cloth = hex("#B58CFF"), lamp = hex("#BFE9FF"), x1 = hex("#9FD8F5"), x2 = hex("#5AA9E0"), wallC = hex("#B58CFF"), floorC = hex("#A9CBE6"), t = { x1 = 0.2, x2 = 0.2 } },
			{ mass = hex("#5E5560"), trim = hex("#2B262F"), leaf = hex("#7F6E72"), leaf2 = hex("#8C7B80"), pop = hex("#FF8A1F"), cloth = hex("#A2402E"), lamp = hex("#FFC83D"), x1 = hex("#FFC83D"), x2 = hex("#D9CFC2"), wallC = hex("#A2402E"), floorC = hex("#6B5C61"), neon = { pop = true, x1 = true } },
			{ mass = hex("#B9C0D4"), trim = hex("#3F509A"), leaf = hex("#7A63D6"), leaf2 = hex("#9B88E8"), pop = hex("#FFE36E"), cloth = hex("#4FE3E0"), lamp = hex("#4FE3E0"), x1 = hex("#F3F5FA"), x2 = hex("#4FE3E0"), wallC = hex("#7A63D6"), floorC = hex("#3A4AA6"), neon = { pop = true, x2 = true } },
		},
		-- `lamp` is Neon in every zone. The hub uses zones[1].
	},
```

What each role is, per zone (so the look reviewer can name it):

| Role | Job | Z1 Meadow | Z2 Sand | Z3 Pirate | Z4 Ice | Z5 Lava | Z6 Space |
|---|---|---|---|---|---|---|---|
| `mass` | rock, wood, crate body | wood brown | sandstone | plank | slate rock | basalt | moon rock |
| `trim` | hoops, rails, lids, poles | pale wood | terracotta | dark plank | dark slate | near-black basalt | navy plate |
| `leaf` | bush, canopy, low mass | leaf green | cactus green | palm green | pine | ash mound | violet plate |
| `leaf2` | second foliage tone | lime | pale cactus | pale palm | snow | pale ash | pale violet |
| `pop` | **the zone's one accent**, used small | flower pink | turquoise | sail red | aurora violet | lava (Neon) | star yellow (Neon) |
| `cloth` | banners, awnings | pink | turquoise | sail red | aurora | scorched brick | cyan (plastic) |
| `lamp` | lantern cubes (Neon) | warm white | warm white | warm white | ice white | lava core | cyan |
| `x1` | theme extra 1 | hay | bone | canvas | ice (T0.2) | lava core (Neon) | rocket white |
| `x2` | theme extra 2 | petal white | dark clay | rope | deep ice (T0.2) | bone | cyan (Neon) |
| `wallC` | third wall tone (section 4.1) | cream brick | turquoise | beach cream | aurora | scorched brick | violet |
| `floorC` | worn floor patch (section 3.2) | deep green | dark sand | wet sand | blue ice | dark ash | deep plate blue |

Existing tokens used by name: `zoneN.wallA / wallB / wallTrim / capA / capB / floorA / floorB` (`Tokens.colors`),
`kerbWhite`, `plateBlue`, `padStone`, `fencePost`, `fenceRail`, `bagRed`, `laneGrey`. No fill part uses `arrowYellow`,
`alarmOrange`, `hussRed`, `shopGold`, `cashGreen` or a tier colour. Orange-and-ink stripes appear nowhere in the fill
(they mean "hazard"). Zone 5's `pop` and `x1` never sit next to `ink` or `trim` in alternating bands.
Neon per zone, counted: at most 40 parts. No Neon in the hub except lantern cubes.

### 2.2 Shared recipes S1 to S8 (every zone, in that zone's roles)

Frame: shoulder prop frame (2.0). `L` = the prop's length along the wall; its slot window is `[centre - L/2, centre + L/2]`.

| Id | Prop | L | Parts | Boxes |
|---|---|---|---|---|
| S1 | Bush pair | 6 | 3 | `[0..3, 1..3, 2..4] leaf` · `[3..6, 1..4, 2..4] leaf2` · `[1..2, 3..4, 3..4] pop` |
| S2 | Rock stack | 5 | 3 | `[0..5, 1..3, 2..4] mass` · `[1..4, 3..5, 2..4] mass` · `[2..4, 5..6, 2..4] zoneN.capA` |
| S3 | Crate stack | 5 | 4 | `[0..2, 1..3, 2..4] mass` · `[0..2, 3..4, 2..4] trim` · `[3..5, 1..3, 2..4] mass` · `[3..5, 3..5, 2..4] trim` |
| S4 | Barrel pair | 5 | 6 | barrel at a 0..2 and again at a 3..5, each: `[.., 1..2, 2..4] mass` · `[.., 2..3, 2..4] trim` · `[.., 3..4, 2..4] mass` |
| S5 | Fence run | 11 | 5 | posts `[0..1, 1..4, 3..4] mass`, `[5..6, 1..4, 3..4] mass`, `[10..11, 1..4, 3..4] mass` · rails `[1..5, 2..3, 3..4] trim`, `[6..10, 2..3, 3..4] trim` |
| S6 | Lamp post | 2 | 4 | `[0..2, 1..2, 2..4] trim` · post `[0..1, 2..11, 2..3] trim` · arm `[0..1, 11..12, 2..4] trim` · lantern `[0..1, 9..11, 3..4] lamp N` |
| S7 | Banner pole | 4 | 4 | `[0..2, 1..2, 2..4] trim` · pole `[0..1, 2..15, 2..3] trim` · arm `[0..4, 15..16, 2..3] trim` · cloth `[1..4, 9..15, 2..3] cloth`, tagged `HFB_Sway` (2.8) |
| S8 | Scatter | 4 | 3 | `[0..1, 1..2, 3..4] pop` · `[2..3, 1..2, 2..3] x2` · `[3..4, 1..2, 3..4] pop` |

Zone 5: S1's `pop` cube and S8's `pop` cubes are Neon embers; S8's middle cube is bone (`x2`). Zone 6: they are Neon star
bits; S8's middle cube is Neon cyan. That is intended (the element of the zone).

### 2.3 Theme recipes T1 to T4 per zone

Same frame. Each zone therefore has exactly **12 recipes** (the plan's limit: 12).

**Zone 1 Brick Meadow** (sum 18 parts)
| Id | Prop | L | Parts | Boxes |
|---|---|---|---|---|
| T1 | Wall tree | 6 | 6 | trunk `[2..4, 1..7, 2..4] mass` · `[0..6, 7..9, 1..4] leaf` · `[1..5, 9..11, 1..4] leaf2` · `[2..4, 11..12, 1..3] leaf` · apple `[1..2, 6..7, 3..4] pop` · flower `[5..6, 1..2, 3..4] x2` |
| T2 | Hay stack | 5 | 4 | `[0..4, 1..3, 2..4] x1` · `[1..5, 3..5, 2..4] x1` · `[1..3, 5..6, 2..4] x1` · bird `[2..3, 6..7, 3..4] x2` |
| T3 | Log pile | 6 | 4 | `[0..6, 1..2, 2..4] mass` · `[1..5, 2..3, 2..4] trim` · `[2..4, 3..4, 2..4] mass` · mushroom `[5..6, 2..3, 3..4] pop` |
| T4 | Birdhouse | 2 | 4 | post `[0..1, 1..7, 3..4] mass` · house `[0..2, 7..9, 2..4] x2` · roof `[0..2, 9..10, 2..4] pop` · flower `[1..2, 1..2, 2..3] pop` |

**Zone 2 Sand Blocks** (sum 19)
| Id | Prop | L | Parts | Boxes |
|---|---|---|---|---|
| T1 | Cactus | 5 | 6 | trunk `[2..4, 1..9, 2..4] leaf` · `[0..2, 4..5, 2..4] leaf` · `[0..1, 5..8, 2..4] leaf` · `[4..5, 5..6, 2..4] leaf` · `[4..5, 6..8, 2..4] leaf2` · flower `[2..3, 9..10, 3..4] pop` |
| T2 | Bones | 6 | 4 | `[0..4, 1..2, 3..4] x1` · rib `[1..2, 1..4, 2..3] x1` · rib `[3..4, 1..4, 2..3] x1` · skull `[4..6, 1..3, 3..4] x1` |
| T3 | Tent lean-to | 8 | 6 | posts `[0..1, 1..5, 3..4] mass`, `[7..8, 1..5, 3..4] mass` · awning `[0..8, 7..8, 1..2] cloth` · `[0..8, 6..7, 2..3] kerbWhite` · `[0..8, 5..6, 3..4] cloth` · pot `[3..5, 1..3, 2..3] trim` |
| T4 | Clay pots | 4 | 3 | `[0..2, 1..3, 2..4] trim` · `[2..4, 1..2, 2..4] x2` · lid `[0..1, 3..4, 3..4] pop` |

**Zone 3 Pirate Plates** (sum 20)
| Id | Prop | L | Parts | Boxes |
|---|---|---|---|---|
| T1 | Mast stub | 8 | 6 | `[3..5, 1..2, 2..4] trim` · mast `[3..5, 2..17, 2..4] mass` · yard `[0..8, 14..15, 1..2] trim` · sail `[1..7, 8..14, 1..2] x1` · nest `[2..6, 17..18, 2..4] trim` · pennant `[5..7, 15..17, 2..3] cloth` |
| T2 | Dock | 10 | 6 | deck `[0..10, 1..2, 2..4] mass` · posts `[0..1, 2..5, 3..4] trim`, `[9..10, 2..5, 3..4] trim` · rope `[1..9, 4..5, 3..4] x2` · ring `[4..6, 2..4, 2..3] x1` · crate `[7..9, 2..4, 2..3] mass` |
| T3 | Chest | 5 | 4 | `[0..4, 1..3, 2..4] mass` · lid `[0..4, 3..4, 2..4] trim` · glint `[1..3, 4..5, 3..4] lamp N` · ball `[4..5, 1..2, 3..4] trim` |
| T4 | Cannon | 6 | 4 | carriage `[0..4, 1..2, 2..4] mass` · barrel `[1..6, 2..4, 2..4] shared.ink` · breech `[0..1, 2..5, 2..4] trim` · fuse `[1..2, 4..5, 3..4] pop` |

**Zone 4 Ice Blocks** (sum 18)
| Id | Prop | L | Parts | Boxes |
|---|---|---|---|---|
| T1 | Crystal cluster | 5 | 4 | `[1..3, 1..8, 2..4] x1` · `[3..5, 1..5, 2..4] x2` · `[0..1, 1..4, 3..4] x2` · tip `[2..3, 8..9, 3..4] pop` |
| T2 | Igloo | 8 | 5 | `[0..3, 1..3, 2..4] leaf2` · `[5..8, 1..3, 2..4] leaf2` · door `[3..5, 1..3, 2..4] trim` · `[1..7, 3..5, 2..4] leaf2` · `[2..6, 5..6, 2..4] zone4.floorB` |
| T3 | Snow pine | 6 | 6 | trunk `[2..4, 1..4, 2..4] trim` · `[0..6, 4..6, 1..4] leaf` · `[1..5, 6..9, 1..4] leaf` · `[2..4, 9..12, 1..3] leaf` · cap `[2..4, 12..13, 1..3] leaf2` · lump `[5..6, 1..2, 3..4] leaf2` |
| T4 | Sled | 5 | 3 | `[0..5, 1..2, 2..4] trim` · seat `[1..4, 2..3, 2..4] pop` · pack `[2..3, 3..4, 2..4] x2` |

**Zone 5 Lava Bricks** (sum 18)
| Id | Prop | L | Parts | Boxes |
|---|---|---|---|---|
| T1 | Lava vent | 4 | 4 | rim `[0..4, 1..3, 2..4] mass` · core `[1..3, 3..4, 2..4] pop N` · ember `[1..2, 5..6, 3..4] x1 N` · ember `[3..4, 7..8, 2..3] pop N` |
| T2 | Basalt columns | 6 | 6 | `[0..2, 1..9, 2..4] mass` · `[2..4, 1..13, 2..4] trim` · `[4..6, 1..6, 2..4] mass` · ash caps `[0..2, 9..10, 2..4] leaf2`, `[2..4, 13..14, 2..4] leaf2`, `[4..6, 6..7, 2..4] leaf2` |
| T3 | Bones | 6 | 4 | zone 2's T2 in `x2` (bone) |
| T4 | Brazier | 3 | 4 | foot `[0..3, 1..2, 2..4] trim` · stem `[1..2, 2..5, 2..4] mass` · bowl `[0..3, 5..6, 2..4] trim` · coals `[1..2, 6..7, 2..4] x1 N` |

**Zone 6 Space Baseplate** (sum 19)
| Id | Prop | L | Parts | Boxes |
|---|---|---|---|---|
| T1 | Antenna mast | 4 | 5 | `[0..2, 1..2, 2..4] mass` · mast `[0..1, 2..16, 2..3] mass` · bar `[1..4, 12..13, 2..3] mass` · bar `[1..3, 9..10, 2..3] mass` · tip `[0..1, 16..17, 2..3] x2 N` |
| T2 | Crystal cluster | 5 | 4 | zone 4's T1 with `x1 -> leaf`, `x2 -> leaf2`, tip `pop N` |
| T3 | Dish | 5 | 5 | post `[2..3, 1..5, 2..4] mass` · `[0..5, 5..6, 2..4] x1` · `[0..1, 6..8, 2..4] x1` · `[4..5, 6..8, 2..4] x1` · feed `[2..3, 6..8, 3..4] x2 N` |
| T4 | Dome module | 8 | 5 | `[0..3, 1..4, 2..4] x1` · `[5..8, 1..4, 2..4] x1` · door `[3..5, 1..4, 2..4] x2 N` · `[1..7, 4..6, 2..4] x1` · `[2..6, 6..7, 2..4] mass` |

### 2.4 Placement on the shoulder: slots, pattern, density

- **Left wall (v < 0): 14 slots**, centres u = 38 + 12 i, i = 0..13 (38 .. 194).
  Order: `S1, T1, S8, S6, S2, T2, S5, S7, S4, T3, S8, S6, S3, T4`.
- **Right wall (v > 0): 13 slots**, centres u = 44 + 12 i, i = 0..12 (44 .. 188): offset 6 studs from the left, and the
  left order turned by five: `T2, S5, S7, S4, T3, S8, S6, S3, T4, S1, T1, S8, S6`.
  So a prop never faces its twin across the lane, and the two walls never line up: it does not look stamped.
- **Odd zones (1, 3, 5) mirror the whole room**: build the left list on the right wall and the right list on the left
  wall. Neighbouring zones then differ as well.
- **Bay mouth.** A slot whose window touches u 101..129 on the bay's side is **dropped** (not moved).
- **Pilasters.** A slot whose window overlaps a pilaster (4 wide, at world Z 22..26 mod 48) is moved toward +u by the
  smallest whole number of studs that clears it by 1 stud, at most 4. If 4 is not enough, or the move brings it within
  1 stud of the next slot's window or of u 200, the slot is dropped. `S5` (11 long) is dropped, never moved.
- The build prints, per zone: slots placed, moved, dropped, and parts per recipe. Dropped slots are not replaced.
- **Density:** 8.2 slots per 100 studs of wall on the left, 7.6 on the right; about 30 parts per 100 studs of wall.
- **Blocked share of the roam area: 0%.** Nothing in this file stands in the roam area, so no `HFB_RoamBlock` box is
  added and `m5-design.md` 2.1's 15% limit is not touched.
- The six M3 stand-in props per zone (`Dressing.zones.props`, 12 parts a zone) are **removed**; `Dressing.zones.props`
  is replaced by the two order lists above (`Dressing.fill.orderLeft`, `orderRight`).

Shoulder parts before drops, per zone: both walls = (3+3+4+6+5+8+4+6) x 2 - 3 (the right wall has no `S2`) + 2 x
(sum of T) = **75 + 2 x sum T**. Drops at the bay: because odd zones are mirrored, the bay is always on the wall that
carries the 13-slot list, and that list's slots 5, 6 and 7 (centres 104, 116, 128: `S8`, `S6`, `S3`, 11 parts) are the
ones dropped, in every zone.

### 2.5 Wall-top toppers (the skyline's first row)

On the cap of both **room** walls, in the gaps between merlons. Frame: `a` 0..4 = the gap `[8k, 8k+4]` in world Z;
`e` = across the cap, -2 at the wall's outer face, 0 at the inner face, +3 at the overhang's edge; `y` absolute (zone cap
top = 29; hub cap top = 37, add 8 to every y).
- Left wall: gaps with 8k = 0 (mod 32). Right wall: gaps with 8k = 16 (mod 32). Alternate TA, TB, TA, ... from the gate.
- Skip a gap at u 93..137 on the bay's side (the bay mouth, and zone 1's windmill arms pass over the wall there). At most 6 a wall; about 11 a zone.

| Zone | TA (3 parts) | TB (2 parts) |
|---|---|---|
| 1 | tree: `[1..3, 29..34, -1..1] mass` · `[-1..5, 34..37, -3..3] leaf` · `[0..4, 37..39, -2..2] leaf2` | bush: `[0..4, 29..31, -2..2] leaf` · `[1..3, 31..32, -1..1] pop` |
| 2 | cactus: `[1..3, 29..36, -1..1] leaf` · `[3..5, 33..34, -1..1] leaf` · `[4..5, 34..36, -1..1] leaf2` | urn: `[1..3, 29..31, -1..1] trim` · `[1..3, 31..32, -1..1] pop` |
| 3 | palm: `[1..3, 29..36, -1..1] mass` · `[-2..6, 36..37, -1..1] leaf` · `[1..3, 37..38, -4..4] leaf2` | flag: `[1..2, 29..37, 0..1] mass` · `[2..5, 34..37, 0..1] cloth` (`HFB_Sway`) |
| 4 | pine: `[0..4, 29..32, -2..2] leaf` · `[1..3, 32..35, -1..1] leaf` · `[1..3, 35..36, -1..1] leaf2` | crystal: `[1..3, 29..34, -1..1] x1` · `[0..1, 29..31, -1..1] x2` |
| 5 | spire: `[0..4, 29..32, -2..2] mass` · `[1..3, 32..37, -1..1] trim` · `[1..3, 37..38, -1..1] pop N` | vent: `[0..4, 29..31, -2..2] mass` · `[1..3, 31..32, -1..1] x1 N` |
| 6 | antenna: `[1..3, 29..30, -1..1] mass` · `[1..2, 30..38, 0..1] mass` · `[1..2, 38..39, 0..1] pop N` | moon rock: `[0..4, 29..31, -2..2] mass` · `[1..3, 31..32, -1..1] x2 N` |

Parts: at most 6 TA + 5 TB = **28 a zone**.

### 2.6 Hero landmarks: two a zone

Both are taller than the 32 wall and must show at least 16 studs over the wall line from the zone's own gate line
(section 8, check Z-a). They replace the M3 stand-in landmarks (`LM.*` in `BuildZones.lua`; look review F10).
They cast shadows. Colours are the zone's roles and tokens.

**Hero A** stands in the landmark bay. Frame: `p` = along u from the bay's centre line (u 115), -12..12; `q` = depth
into the bay from the room wall's line (0 at abs(v) 46, 16 at the bay's back wall); `y` from the floor.
**Hero B** stands behind the wall on the side without the bay, centred u 160, abs(v) 60. Frame: `p` = along u from
u 160; `q` = across from abs(v) 60, positive away from the lane; `y` from the floor (the pedestal starts at y -1).
The builder skips any M3 mountain whose footprint meets u 142..178 on hero B's side.

| Zone | Hero A (bay) | Hero B (behind the far wall) |
|---|---|---|
| 1 | **Windmill**, top 56, 17 parts. `[-7..7, 0..16, 2..14] zone1.wallA` · `[-6..6, 16..30, 3..13] zone1.wallB` · `[-5..5, 30..40, 4..12] zone1.wallA` · roof `[-6..6, 40..43, 3..13] zone1.wallTrim` · `[-4..4, 43..46, 5..11] zone1.wallTrim` · `[-2..2, 46..48, 7..9] wallC` · door `[-2..2, 0..6, 1..2] zone1.wallTrim` · window `[-5..-3, 22..25, 2..3] lamp N` · sail hub `[-1..1, 35..37, 1..4] kerbWhite` · arms (kerbWhite, q 1..2, in front of the whole tower): `[-1..1, 37..56]`, `[-1..1, 16..35]`, `[1..20, 35..37]`, `[-20..-1, 35..37]` · sails (wallC, q 1..2): `[3..17, 37..41]`, `[-5..-1, 39..53]`, `[-17..-3, 31..35]`, `[1..5, 19..33]`. The side arms pass over the room wall's top either side of the bay (their bottom is y 35, the merlons end at 32). The sails do not turn | **Great oak**, top 62, 8 parts. trunk `[-5..5, -1..40, -5..5] mass` · canopy `[-14..14, 40..46, -14..14] leaf` · `[-11..11, 46..52, -11..11] leaf2` · `[-8..8, 52..58, -8..8] leaf` · `[-4..4, 58..62, -4..4] leaf2` · blossoms (pop, 2 x 2 x 2): `[-6..-4, 48..50, -13..-11]`, `[3..5, 48..50, -13..-11]`, `[-1..1, 54..56, -10..-8]` |
| 2 | **Stepped pyramid**, top 56, 9 parts. tiers `[-10..10, 0..8, 1..15] mass` · `[-8..8, 8..16, 2..14] zone2.floorA` · `[-6..6, 16..24, 3..13] mass` · `[-4..4, 24..32, 4..12] zone2.floorA` · `[-3..3, 32..40, 5..11] mass` · `[-2..2, 40..48, 6..10] zone2.floorA` · capstone `[-1..1, 48..54, 7..9] pop` · tip `[-1..1, 54..56, 7..9] lamp N` · door `[-2..2, 0..5, 0..1] trim` | **Twin obelisks**, top 70, 7 parts. pedestal `[-8..8, -1..34, -6..6] zone2.wallTrim` · `[-7..-1, 34..58, -3..3] mass` · `[-6..-2, 58..66, -2..2] zone2.floorA` · `[-5..-3, 66..70, -1..1] pop` · `[2..8, 34..50, -3..3] mass` · `[3..7, 50..56, -2..2] zone2.floorA` · `[4..6, 56..60, -1..1] pop` |
| 3 | **Brick ship** in the harbour (the stud water of `BuildExtras` stays), top 58, 15 parts. hull `[-9..9, 0..4, 4..12] mass` · `[-10..10, 4..8, 3..13] trim` · rails `[-10..10, 8..9, 3..4] mass`, `[-10..10, 8..9, 12..13] mass` · cabin `[-9..-4, 8..14, 5..11] mass` · roof `[-10..-3, 14..15, 4..12] trim` · mast `[-1..1, 8..52, 7..9] mass` · yards `[-8..8, 40..41, 6..7] trim`, `[-6..6, 26..27, 6..7] trim` · sails `[-7..7, 34..40, 6..7] x1`, `[-7..7, 28..34, 6..7] pop`, `[-5..5, 16..26, 6..7] x1` · nest `[-2..2, 52..54, 6..10] trim` · pole `[0..1, 54..58, 8..9] mass` · flag `[1..5, 55..58, 8..9] cloth` | **Lighthouse**, top 70, 8 parts. pedestal `[-7..7, -1..33, -7..7] zone3.floorB` · bands `[-5..5, 33..41, -5..5] kerbWhite` · `[-5..5, 41..49, -5..5] pop` · `[-5..5, 49..57, -5..5] kerbWhite` · gallery `[-7..7, 57..59, -7..7] trim` · lamp room `[-3..3, 59..65, -3..3] lamp N` · roof `[-4..4, 65..67, -4..4] pop` · `[-2..2, 67..70, -2..2] pop` |
| 4 | **Snow fort tower**, top 58, 12 parts. `[-8..8, 0..21, 2..14] mass` · ledge `[-9..9, 21..23, 1..15] leaf2` · `[-6..6, 23..38, 4..12] zone4.wallB` · four merlons (leaf2, y 23..26): `[-9..-7, 1..3]`, `[7..9, 1..3]`, `[-9..-7, 13..15]`, `[7..9, 13..15]` (p, q) · turret `[-3..3, 38..48, 5..11] mass` · cap `[-4..4, 48..50, 4..12] leaf2` · spire `[-1..1, 50..58, 7..9] x1` · gate `[-2..2, 0..7, 1..2] trim` · window `[-1..1, 28..32, 3..4] lamp N` | **Ice spire**, top 74, 6 parts. pedestal `[-8..8, -1..34, -7..7] mass` · `[-6..2, 34..50, -5..3] x2` · `[-3..3, 50..64, -3..3] x1` · `[-1..1, 64..72, -1..1] x1` · `[3..7, 34..44, -2..4] x1` · `[-1..1, 72..74, -1..1] pop` |
| 5 | **Stepped volcano**, top 58, 13 parts. `[-10..10, 0..10, 1..15] mass` · `[-8..8, 10..20, 2..14] zone5.wallA` · `[-6..6, 20..30, 3..13] mass` · `[-4..4, 30..40, 4..12] zone5.wallA` · `[-3..3, 40..46, 5..11] mass` · core `[-2..2, 46..48, 6..10] pop N` · streams (pop N, p -1..1): `[40..46, 4..5]`, `[30..40, 3..4]`, `[20..30, 2..3]`, `[10..20, 1..2]` (y, q) · embers (x1 N, 2 x 2 x 2): `[-4..-2, 50..52, 6..8]`, `[1..3, 53..55, 7..9]`, `[-1..1, 56..58, 8..10]` | **Forge chimney**, top 76, 8 parts. pedestal `[-8..8, -1..34, -8..8] wallC` · `[-5..5, 34..50, -5..5] zone5.wallB` · `[-4..4, 50..62, -4..4] wallC` · rim `[-5..5, 62..64, -5..5] trim` · glow `[-3..3, 64..66, -3..3] pop N` · smoke (leaf2): `[0..3, 68..71, -1..2]`, `[2..6, 72..76, 0..4]`, `[-3..0, 70..72, -3..0]` |
| 6 | **Rocket on a pad**, top 58, 15 parts. pad `[-8..8, 0..2, 1..15] mass` · body `[-4..4, 2..26, 4..12] x1` · band `[-4..4, 26..30, 4..12] leaf` · `[-4..4, 30..38, 4..12] x1` · nose `[-3..3, 38..44, 5..11] x1` · `[-2..2, 44..50, 6..10] leaf` · `[-1..1, 50..54, 7..9] x1` · fins (leaf, y 2..12): `[-7..-4, 7..9]`, `[4..7, 7..9]`, `[-1..1, 1..4]`, `[-1..1, 12..15]` (p, q) · window `[-2..2, 32..36, 3..4] x2 N` · gantry `[6..8, 2..40, 10..12] trim` · arm `[4..6, 36..38, 10..12] trim` · star `[-1..1, 56..58, 7..9] pop N` | **Dish station**, top 66, 7 parts. pedestal `[-7..7, -1..34, -7..7] mass` · mast `[-2..2, 34..48, -2..2] trim` · dish `[-4..4, 48..50, -4..4] x1` · `[-8..8, 50..52, -8..8] x1` · `[-10..10, 52..54, -10..10] x1` · feed `[-1..1, 54..62, -1..1] trim` · star `[-2..2, 62..66, -2..2] pop N` |

Hero parts per zone: 25, 16, 23, 18, 21, 22.

### 2.7 Skyline behind the walls (`studio/BuildSkyline.lua`, new; `Workspace.Skyline`, Persistent)

No collision, no shadows, no studs needed beyond `StudLook.apply`. Budget 300; this is **139**.

- **Hub ring: 8 hills + 2 trees = 54 parts.** A hill is the M3 mountain recipe (three tiers, each a body in
  `zone1.wallTrim` and a 1-stud top in `zone1.capA` / `capB`, each tier inset 6 from the one below): footprint 36 x 28,
  tier tops at h - 32, h - 14, h. Behind the back wall (footprint Z -42..-14): X centres 60, 150, 262, 352 with h 56,
  72, 64, 52. Behind the left wall (footprint X -46..-18): Z centres 70, 160 with h 60, 68. Behind the right wall
  (X 430..458): Z centres 96, 186 with h 64, 56 (not a mirror of the left). A tree (zone 1 topper TA, scaled x 3: trunk
  6 x 15 x 6, canopies 18 x 9 x 18 and 12 x 6 x 12) on the hills at X 150 and at right Z 96.
- **Zone spires: 3 a zone, 4 parts each = 72.** Footprint 12 x 12, at abs(v) 52..64: both sides at u 66..78, and the
  bay's side at u 150..162. Recipe: `[12 x (h1+1) x 12, from y -1] A` · `[8 x h2 x 8] B` · `[4 x h3 x 4] C` · cube
  `[2 x 2 x 2] pop` on top, centred. The builder skips any M3 mountain whose footprint meets a spire's.

  | Zone | Read | h1, h2, h3 | A, B, C |
  |---|---|---|---|
  | 1 | poplar | 30, 18, 10 | `mass`, `leaf`, `leaf2` |
  | 2 | butte | 34, 12, 6 | `zone2.wallTrim`, `mass`, `zone2.floorA` |
  | 3 | sea stack with a palm top | 32, 14, 8 | `zone3.floorB`, `mass`, `leaf` |
  | 4 | ice peak | 34, 16, 12 | `mass`, `x2`, `x1` |
  | 5 | basalt horn | 34, 18, 10 | `trim`, `mass`, `zone5.wallB` |
  | 6 | pylon | 34, 20, 10 | `mass`, `trim`, `x1` |

- **The Big Bag, the end of the lane: 13 parts.** Behind zone 6's end wall, on the lane axis, so there is something
  at the vanishing point of the whole runway: the game's own bag on its gallows, eleven times the plot's. World
  coordinates, X from 206: plinth `[X 186..244, Y -1..4, Z 1456..1496] padStone` · post `[X 232..240, Y 4..104,
  Z 1472..1480] plateBlue` · beam `[X 198..240, Y 104..112, Z 1472..1480] plateBlue` · chain, three `shared.ink`
  cubes 4 x 4 x 4 at X 204..208, Z 1474..1478, Y 100..104, 94..98, 88..92 · bag slabs centred (206, 1476):
  `[16 x 4 x 16, Y 84..88] kerbWhite` · `[22 x 14 x 22, Y 70..84] bagRed` · `[22 x 8 x 22, Y 62..70] bagRed`
  (a seam: the two red slabs meet) · `[22 x 14 x 22, Y 48..62] bagRed` · `[16 x 4 x 16, Y 44..48] bagRed` · brace
  `[X 224..232, Y 96..104, Z 1472..1480] plateBlue` · post cap `[X 232..240, Y 112..116, Z 1472..1480] kerbWhite`.
  `bagRed` here is the bag's own colour doing its own job. If the rebuilt lane has anything standing at Z 1456..1496,
  move the whole piece toward +Z until it is 20 clear, and report the offset.

### 2.8 What sways (cheap life)

- Parts tagged `HFB_Sway` (banner cloths S7, zone 3's flags, hub pennants): the builder sets attribute `Hinge`
  (Vector3, world position of the middle of the cloth's top edge) and `Axis` (Vector3, unit, along the top edge).
- A client module (new, about 40 lines; owner to be assigned by the producer, suggested animator-vfx in W3) turns each
  tagged part about its hinge: angle = 5 degrees x sin(2 pi t / 2.4 + phase), phase = (Hinge.X + Hinge.Z) mod 2.4,
  updated 15 times a second, only for parts within 120 studs of the camera, off at `FxQuality` 0. No physics, no
  constraint, no tween objects.
- Until that module exists the cloths hang still. The look does not depend on it.
- Nothing else in the fill moves. The windmill does not turn (its arms would pass through the bay walls).

### 2.9 The arithmetic per zone

Maximum parts this file adds (before drops), and what it removes.

| Line | Z1 | Z2 | Z3 | Z4 | Z5 | Z6 |
|---|---|---|---|---|---|---|
| Shoulder props (75 + 2 x sum T - 11 at the bay) | 100 | 102 | 104 | 100 | 100 | 102 |
| Toppers (2.5) | 28 | 28 | 28 | 28 | 28 | 28 |
| Heroes A + B (2.6) | 25 | 16 | 23 | 18 | 21 | 22 |
| Third-tone band (4.1) | 14 | 14 | 14 | 14 | 14 | 14 |
| Niches, 4 x 6 (4.2) | 24 | 24 | 24 | 24 | 24 | 24 |
| Hangers, at most 11 x 4 (4.3) | 44 | 44 | 44 | 44 | 44 | 44 |
| Floor: 2 edge strips + 3 threshold + 20 scatter (3) | 25 | 25 | 25 | 25 | 25 | 25 |
| Gate dressing for the gate INTO this zone (4.4) | hub | 11 | 11 | 11 | 11 | 11 |
| **Added** | **260** | **264** | **273** | **264** | **267** | **270** |
| Removed: 6 stand-in props (12), the stand-in landmark (about 8), 4 checker cells behind niches | -24 | -24 | -24 | -24 | -24 | -24 |
| **Net** | **+236** | **+240** | **+249** | **+240** | **+243** | **+246** |

The plan allows 1,000 a zone and expects about 650 after M5-Z-1's rebuild, so about **890 to 900 a zone**.
Triangles: 270 boxes are 3,240 triangles; a zone room stays far under 45k. If Z-1's rebuilt zone reports more than
740 parts, take these in order until the zone is at or under 1,000, and report which: (1) `FLOOR_CELL` 24 in zones
(the plan's lever); (2) hangers on every second slot; (3) drop `S4` and `S3` from both order lists; (4) niches 2 a zone.
Never drop a hero, the toppers or the band.

---

## 3. Floor

### 3.1 The runway arrows come off (G2), everywhere
M5-Z-1 removes every floor chevron and block arrow: the hub track's three and the lane's (every 40 studs in every
zone), and the functions that build them. `arrowYellow` is then used by nothing on the floor (it stays the guide
arrow's colour, section 7). The centre-line dashes stay (TEAM CALL M5-PL-5).

### 3.2 What marks the lane instead
The lane already reads by colour (the manager: "pretty clear that's where it needs to go"). Three quiet things keep
it clear without arrows:
1. **Lane grey and white kerbs**, unchanged, the whole 1,436 studs.
2. **Edge strips** (new): inside each kerb, a strip 2 wide (abs(v) 16..18) in `shared.laneEdge`, 0.2 thick, its top
   0.1 above the lane's top face, the zone's whole length (u 0..200), one part a side a zone. The same two strips on
   the hub track (X 188..190 and 222..224, Z 118..233). They give the lane a drawn edge, as a road has.
3. **Gate thresholds** (new): on each gate line, across the lane (abs(v) <= 18), three bands 2 deep at u -3..-1,
   -1..1, 1..3 in the entered zone's `floorA`, `floorB`, `floorA`, 0.2 thick, top 0.1 above the lane. You step over
   the next zone's colours as you enter it. Three parts a gate (zone 1's at the hub gate, Z 233..239).
The centre dashes keep the zone's `floorB`.

### 3.3 Breaking up the checker (no new parts)
- The floor stays the flush two-tone checker in `floorA` / `floorB`. **Worn patches** are a recolour of existing cells
  to `fill.zones[n].floorC`: cell (i, j), i = floor(X / cell), j = floor(Z / cell), is worn when
  `(7 i + 13 j) mod 19 == 0` or `(7 (i - 1) + 13 j) mod 19 == 0` (so patches are two cells wide, about 10% of cells).
  Zones (cell 16): patches 32 x 16. Hub (cell 8): patches 16 x 8, rule with `mod 23` (about 9%), and never inside a
  plot (plots keep the clean checker so pads read).
- A cell under the lane, a kerb, a path or a driveway is never recoloured.
- Zone-coloured floor: unchanged from `m3-world-look.md` 6.2 (each zone's own pair).

### 3.4 Scatter plates (sparingly: 10 a zone, 2 plates each)
Flat plates lying on the room floor between the kerb and the shoulder, inside the roam area, so they have no
collision and no height: 0.2 thick, bottom on the floor.
- Positions, i = 1..10: u = 40 + 15 i; v = s x (22 + (7 i mod 18)), s = -1 for odd i, +1 for even i (so abs(v) is
  22..39, never on the lane or the shoulder). Plate A 2 x 2 at (u, v); plate B 1 x 1 at (u + 2, v + 1).
- Colours A / B: Z1 `pop` / `x2` (petals) · Z2 `floorC` / `pop` (pebbles, one turquoise) · Z3 `x1` / `pop` (shells,
  a starfish) · Z4 `x1` / `x2` without transparency (ice chips) · Z5 `trim` / `pop N` (a crack with an ember; plate A
  is 1 x 4 here, long side along u) · Z6 `floorC` / `pop N` (a small crater with a star bit; plate A is 4 x 4 here).
- Hub: 16 scatters on the lawns, zone 1's petals, at the coordinates in section 5.7.

### 3.5 Hub paths
The six footpaths stay. Each gets a 1-wide `kerbWhite` edge plate along both long sides (0.2 thick, top 0.1 above the
path): 12 parts. They make the paths read as laid paths, not strips of a different floor.

---

## 4. Walls

### 4.1 A third tone: the band
One belt along every **room** wall, both throat walls and the bay's back wall: `[along the run, y 9..11, d 0..1.5]`
in `fill.zones[n].wallC`, cut at each pilaster (segments run between pilaster faces) and at each niche. Its face is
half a stud proud of the proud cells, its top and bottom are 1 stud off the row edge at y 10: no shared planes.
About 14 parts a zone. In the hub: the same belt on all four walls' inner faces (y 9..11), about 36 parts, `zones[1].wallC`.
This is the 1.5-stud exception to "whole studs": it is what stops z-fighting with the cells.

### 4.2 Inset alcoves (niches): 4 a zone
- Where: on each room wall, the 8-wide checker column that contains u 56 and the one that contains u 152. If that
  column holds a pilaster, take the next column toward +u. Never in the bay mouth.
- The column's proud cells are not built (the wall body shows). Frame: `a` 0..8 across the column, `y`, `d`.
- Parts (6): back `[1..7, 2..14, 0..1] zoneN.wallTrim` (the dark recess) · jambs `[0..1, 2..14, 0..2] wallC`,
  `[7..8, 2..14, 0..2] wallC` · arch `[0..8, 14..16, 0..2] wallC` · and the zone's item, two parts, standing on the
  base course at d 1..2:

  | Zone | Item |
  |---|---|
  | 1 | pot `[3..5, 2..4] trim` · flower `[3..4, 4..6] pop` |
  | 2 | vase `[3..5, 2..5] trim` · gem `[3..5, 5..6] pop` |
  | 3 | base `[3..5, 2..3] trim` · lantern `[3..5, 3..6] lamp N` |
  | 4 | base `[3..5, 2..3] mass` · ice lantern `[3..5, 3..6] lamp N` |
  | 5 | skull `[3..5, 2..4] x2` · ember `[3..4, 4..5] pop N` |
  | 6 | base `[3..5, 2..3] mass` · star `[3..5, 5..7] pop N` (floats 2 above its base) |
- The band (4.1) stops at the jambs. The hub has no niches (its walls are too far away to read them).

### 4.3 Hangers: vines, rugs, buoys, icicles, lava drips, light strips
The cap's drips cycle 3, 6, 3, 0: every fourth slot is empty. The zone's hanger goes in those empty slots on the
**room** walls: world Z `[8k+2, 8k+6]` with k = 3 (mod 4). Skip a slot in a niche column or over the bay mouth. At most 11
a zone. Frame: `a` 0..4 across the slot; all parts at d 1..2 (in front of the cells); the cap's underside is y 26.
Four parts each:

| Zone | Hanger |
|---|---|
| 1 | vine: `[1..3, 14..26] leaf` · `[0..1, 19..23] leaf2` · `[3..4, 16..20] leaf2` · flower `[1..2, 13..14] pop` |
| 2 | rug: rod `[0..4, 24..25] trim` · `[0..4, 20..24] pop` · `[0..4, 17..20] x1` · `[0..4, 13..17] pop` |
| 3 | buoys: rope `[0..4, 25..26] x2` · `[0..1, 22..25] pop` · `[2..3, 20..25] x1` · `[3..4, 23..25] pop` |
| 4 | icicles: `[0..1, 20..26] x1` · `[1..3, 16..26] x2` · `[3..4, 22..26] x1` · tip `[1..2, 13..16] x1` |
| 5 | lava drip: `[1..3, 16..26] pop N` · drop `[1..2, 13..16] pop N` · crust `[0..1, 22..26] trim` · `[3..4, 20..26] trim` |
| 6 | light strip: `[0..1, 14..26] trim` · `[1..2, 14..26] x2 N` · `[2..4, 14..26] trim` · foot `[0..4, 13..14] mass` |

Hub: zone 1's vine on every third empty slot (wall coordinate 26 mod 96), y + 8 (the hub cap's underside is 34);
skipped where a terrace, stack, tower or plot name board covers it. 13 vines, 52 parts.

### 4.4 Zone gates without sign boards (G5) that still read as gates
M5-Z-1 removes the sign plates and their text from every lintel (hub gate included) and the `gate` text rows from
`Dressing`. The towers (8 x 8, banded in the entered zone's `floorA` / `floorB`, 40 tall; 48 at the hub) and the
36-wide lintel at y 12..16 stay, and the notch above the lintel stays open to the sky. What says "gate to zone n" now
is on the gate itself, in the theme of the zone being entered, with no words (11 parts a gate):

- **Lintel teeth** (5): on the lintel's top, the lintel's own depth, at v -18..-14, -10..-6, -2..2, 6..10, 14..18.
  The four outer teeth y 16..18 in `wallC`; the middle one is the **keystone**, y 16..20, in `pop`.
  Nothing hangs under the lintel (a carried boss needs the 12 studs).
- **Tower crowns** (3 a tower), between the four corner merlons. Frame: `s`, `t` 0..8 across the tower top; T = the
  tower's top (40; 48 at the hub).

  | Gate into | Crown |
  |---|---|
  | 1 (hub gate) | `[2..6, T..T+3, 2..6] leaf` · `[3..5, T+3..T+5, 3..5] leaf2` · `[3..5, T+5..T+6, 3..5] pop` |
  | 2 | `[2..6, T..T+2, 2..6] mass` · `[3..5, T+2..T+5, 3..5] zone2.floorA` · `[3..5, T+5..T+7, 3..5] pop` |
  | 3 | pole `[3..5, T..T+10, 3..5] mass` · nest `[2..6, T+10..T+11, 2..6] trim` · flag `[5..8, T+7..T+10, 3..4] cloth` (`HFB_Sway`) |
  | 4 | `[2..4, T..T+8, 2..4] x1` · `[4..6, T..T+5, 3..5] x2` · `[2..4, T..T+3, 4..6] x2` |
  | 5 | `[2..6, T..T+3, 2..6] mass` · `[3..5, T+3..T+7, 3..5] trim` · `[3..5, T+7..T+9, 3..5] pop N` |
  | 6 | `[3..5, T..T+2, 3..5] mass` · `[3..4, T+2..T+10, 3..4] mass` · `[3..5, T+10..T+12, 3..5] pop N` |
- The zone name, the Power needed and the odds are the on-screen pop-up's (`m5-design.md` section 7), never the world's.

### 4.5 Cap details and the wall-top line
The cap, drips and merlons stay as built. The wall-top line is broken by the toppers (2.5) every 32 studs, the tower
crowns at each gate, the heroes over it and the spires behind it. Nothing else is added to the cap.

---

## 5. The hub: lobby life

The hub stays the open-air boxing gym (style guide, "The hub"). Everything here is **scenery with no function**: no
prompt, no shop, no leaderboard, no text (the brief has no shared stands; `m3-world-look.md` Q17 stays open).
World coordinates (X, Z; ground Y 0). Colours: `fill.zones[1]` roles and tokens.

### 5.1 Two centre features, one each side of the track (not a mirror)
- **The ring** (left lawn), 20 parts. apron `[X 128..148, Y 0..2, Z 160..180] plateBlue` · canvas
  `[X 130..146, Y 2..3, Z 162..178] kerbWhite` · four posts 2 x 9 x 2 (Y 2..11) on the apron's corners: (128, 160) and
  (146, 178) `plateBlue`, (146, 160) and (128, 178) `kerbWhite` · twelve ropes 1 x 1 x 16, between the posts on all
  four sides at Y 4..5 `kerbWhite`, Y 7..8 `plateBlue`, Y 9..10 `kerbWhite`, on the outer stud of the post line · step
  `[X 136..140, Y 0..1, Z 158..160] padStone` · one invisible `HFB_Blocker` `[X 128..148, Y 2..16, Z 160..180]` so
  nobody stands in it.
- **The glove** (right lawn), 8 parts, 20 tall. plinth `[X 266..282, Y 0..3, Z 162..178] padStone` · step
  `[X 268..280, Y 3..4, Z 164..176] kerbWhite` · cuff `[X 270..278, Y 4..8, Z 166..174] kerbWhite` · fist
  `[X 268..280, Y 8..16, Z 164..176] plateBlue` · `[X 269..279, Y 16..20, Z 165..175] plateBlue` · thumb
  `[X 264..268, Y 9..15, Z 167..173] plateBlue` · knuckles `[X 270..278, Y 12..15, Z 163..164] plateBlue` · shine
  `[X 276..278, Y 17..19, Z 164..165] kerbWhite`. The same blue gloves the punching-bag boss wears.

### 5.2 The gantry over the track, 14 parts
Posts `[X 184..186, Y 0..16, Z 169..171] fencePost` and `[X 226..228, ...]` · beam `[X 184..228, Y 16..18,
Z 169..171] plateBlue` · nine pennants 2 x 2 x 1 hanging under the beam at X 188 + 4 i .. 190 + 4 i (i = 0..8),
Y 14..16, Z 170..171, colours cycling `pop`, `kerbWhite`, `plateBlue`, tagged `HFB_Sway` · two lantern cubes
2 x 2 x 2 `lamp N` on the beam's ends (Y 18..20). Clearance under the pennants 14 (a carried boss tops out at 11.5).

### 5.3 Four stalls (decor), 16 parts each = 64
Footprint 12 x 8, facing the yard (-Z), backs toward the front wall. Min corners: left (104, 218) and (164, 218);
right (296, 218) and (236, 218). Local `sx` 0..12 along X, `sz` 0..8 from the front.
- posts 1 x 8 x 1 at the four corners `fencePost` (4) · counter `[sx 1..11, Y 3..4, sz 0..2] fenceRail` · front
  `[sx 1..11, Y 0..3, sz 0..1] A` · back `[sx 1..11, Y 0..6, sz 7..8] fencePost` · awning, six slabs
  `[sx 2k..2k+2, Y 8..9, sz -1..8]`, k = 0..5, alternating `A`, `kerbWhite` · goods on the counter:
  `[sx 2..4, Y 4..5, sz 0..2] fencePost`, `[sx 6..7, Y 4..6, sz 0..1] leaf2`, `[sx 9..10, Y 4..6, sz 0..1] lamp N`.
- `A`: left stalls `plateBlue`, `pop`; right stalls `pop`, `plateBlue` (so the two sides differ).
- `Dressing.hub.frontBushes` rows 4 and 5 and `frontFlowers` row 4 are deleted (the stalls stand there): -22 parts.

### 5.4 Benches (8, 4 parts each = 32)
Bench: seat 6 x 1 x 2 at Y 1..2 `fenceRail` · back 6 x 2 x 1 at Y 2..4 on the seat's rear stud `fenceRail` · two legs
1 x 1 x 2 at Y 0..1 under the seat's ends `fencePost`. Min corners (X, Z), long side along X, facing the nearest path:
left (158, 147) faces -Z; (118, 147) faces -Z; (158, 191) faces +Z; (118, 201) faces -Z. Right: (248, 147),
(288, 147), (248, 191), (288, 201), same facings.

### 5.5 Lamp posts along the track (8, 4 parts each = 32)
Recipe S6 standing on the floor (every y - 1), the lantern on the track's side. Left, base X 182..184 (lantern at
X 183..184), Z min 126, 148, 192, 214. Right, base X 228..230 (lantern at X 228..229), the same Z.

### 5.6 Trees, rocks, bushes on the lawns
- Six trees, the hub's own `tree` recipe (9 parts): left centres (112, 132), (166, 184), (140, 210); right (300, 132),
  (246, 156), (272, 210). 54 parts.
- Six rocks (S2 on the floor, every y - 1, long side along X), min corners: left (104, 176), (176, 132), (122, 206);
  right (304, 150), (232, 204), (290, 180). 18 parts.
- Four bush pairs (the hub's `bushPair`, 4 parts): left (150, 128), (104, 152); right (252, 128), (300, 200). 16 parts.
- Gym corner beside the ring (8 parts): tyres `[X 152..156, Y 0..1, Z 162..166] shared.ink`, `[Y 1..2] padStone`,
  `[Y 2..3] shared.ink` (same footprint) · barbell stands `[X 152..153, Y 0..3, Z 172..173] fencePost`,
  `[X 152..153, Y 0..3, Z 177..178] fencePost` · bar `[X 152..153, Y 3..4, Z 170..180] padStone` · plates
  `[X 151..154, Y 2..5, Z 170..171] shared.ink`, `[X 151..154, Y 2..5, Z 179..180] shared.ink`.

### 5.7 Flowers
- Ten flower clusters (the hub's `flowers`, 3 cubes): left (108, 128), (182, 150), (124, 160), (170, 204), (108, 214);
  right (302, 128), (228, 160), (296, 166), (238, 190), (300, 214). 30 parts.
- Sixteen petal scatters (3.4, plates A and B): left at (120, 136), (160, 154), (110, 170), (178, 176), (124, 188),
  (156, 204), (122, 222), (174, 214); right at X' = 410 - X, Z' = Z - 2. 32 parts, counted in the floor line below.

### 5.8 Plot decoration and the bag gallows
- **Entrance planters** (hub folder, outside every plot's fence, either side of the 12-wide driveway): box 2 x 2 x 2
  `fenceRail` · leaf 2 x 1 x 2 on it `leaf` · flower cube 1 x 1 x 1 on that `pop` (left planter) or `x2` (right
  planter). Their inner faces are 7 studs from the entrance's centre, their backs 1 stud off the fence line on the yard
  side. 6 parts a plot, 48.
- **The gallows** (plots folder; `BuildPlots.lua`, plot-local as its `L(...)` calls). Today: post `L(Fr, "Post", 45,
  11, 2, 2, 1, 14)`, beam `L(Fr, "Beam", 45, 6, 2, 7, 15, 2)`, both `plateBlue`, the chain in the bag model. The post
  starts at Y 1 beside the plinth, which ends at local z 10: it has nothing under it. Add three parts a plot (24):
  foot `L(Fr, "Foot", 44, 10, 4, 4, 0, 1, padStone)` · brace `L(Fr, "Brace", 45, 9, 2, 2, 13, 2, plateBlue)` (the
  stepped corner under the beam) · cap `L(Fr, "Cap", 45, 11, 2, 2, 17, 1, kerbWhite)`.
  The look is then: stone foot, blue post, a stepped brace into the beam, a white cap, the ink chain, the bag. It is
  the same gallows as the Big Bag at the end of the lane (2.7).

### 5.9 Hub walls and gate
Third-tone band (4.1, 36 parts), vines (4.3, 52), toppers: zone 1's TA tree on the cap, y + 8, in the gaps with
8k = 64 (mod 96) on all four walls, skipped over towers (13 trees, 39 parts). The hub gate's crown and lintel teeth
(4.4, 11 parts) and threshold (3.2, 3 parts).

### 5.10 The arithmetic for the hub
| Line | Parts |
|---|---|
| Ring 20, glove 8, gantry 14 | 42 |
| Stalls | 64 |
| Benches 32, lamps 32 | 64 |
| Trees 54, rocks 18, bush pairs 16, gym corner 8, flower clusters 30 | 126 |
| Entrance planters | 48 |
| Wall band 36, vines 52, toppers 39 | 127 |
| Gate crown and teeth 11, threshold 3, track edge strips 2, path edges 12, petal scatters 32 | 60 |
| **Added to the hub** | **531** |
| Removed: chevrons 27 (Z-1), sign plate about 2 (Z-1), front bushes and flowers 22 | -51 |
| **Net** | **+480** |
Hub today 2,186; with the fill **about 2,666** of 2,700. Plots: 1,248 + 24 = **1,272** of 1,350 (bags not counted,
as today). Triangles added in the hub: 531 x 12 = 6.4k (plan: up to 25k). If `WorldHub` reports the hub over 2,700,
take in order: petal scatters, vines, bush pairs.

---

## 6. Lighting and atmosphere

**No value in `Skins/*/Lighting.lua` changes for the fill.** Reasons: the M3 corrections fixed the floor; Bloom's
threshold 1.4 already lets only Neon bloom, which is what makes the lantern cubes, lava and stars glow with no light
objects; the zone tints stay.

Two conditional tweaks, applied only if the pixel test in section 8 (check Z-b) fails, and only these keys:
| If | Key | From | To |
|---|---|---|---|
| Zone 5: a shoulder prop in shade against the dark wall has V < 0.30 | `zones[5].outdoorAmbient` | `#C09A90` | `#CDA79C` |
| Zone 6: the same test | `zones[6].outdoorAmbient` | `#A9A3E0` | `#B5AFEA` |

Atmosphere density stays 0.22 to 0.30: with 200-stud zones the next gate (200 studs) and the hero landmarks (160
studs) must stay crisp, and they do at these values. If check Z-a shows the far gate's bands washed out (the two band
colours within 8% V of each other), lower that zone's density by 0.04, once.

---

## 7. The voxel guide arrow (G1) and the punching-bag boss (G8)

### 7.1 The arrow
Replaces the corner-cube and shaft of `Controllers/Arrow.lua` `build()`. Built by modeler-3d (M5-B-1) with the voxel
builder, in the bosses' cube language, so it belongs to the same world as the bosses it points at.

- **Block-out data:** `requirements/m5-world-fill/arrow.blockout.json` (the format of `tools/blender/bosses/*.json`).
  Renders: `arrow_front.png`, `arrow_side.png`, `arrow_threeq.png` in the same folder.
- **Grid:** cube 0.35 studs; 12 cubes wide, 16 tall, 4 deep = **4.2 x 5.6 x 1.4 studs** (today's is about 4 x 6.9).
  It points down; the tip is the model's origin (so `Config.Funnel.ARROW.LIFT` keeps its meaning).
- **Shape, rows from the tip up:** head, six rows 2, 4, 6, 8, 10, 12 cubes wide (a 45-degree stepped point); shaft
  6 wide, 10 rows. One group, `Body`, pivot (0, 0, 0).
- **Colours (5, one atlas):** a 1-cube rim all round the silhouette in amber `#C98A12`; inside it arrow yellow
  `#FFD84A` scattered with `#F5C52E` and `#FFE680` (the bosses' cube-by-cube scatter); one column of 7 pale cubes
  `#FFF6CF` on the shaft's left (the "shine", matte). No Neon, no ink, no face.
- **Measured:** 408 cubes, **856 triangles** (budget 2,000).
- **In the game:** one MeshPart, `CastShadow` false, no collision. The white `Highlight` outline and the beacon
  column stay as `Arrow.lua` has them (the column in `arrowYellow`, 1.2 wide).
- **Motion** (`Config.Funnel.ARROW`): bob 1.2 studs, 0.9 s, as now; **spin** about Y at 90 degrees a second (new key
  `SPIN_DEG_S = 90`), so its flat face is never edge-on for long; no squash, no pulse (one thing pulsing at a time).
- `HEAD` and `SHAFT` in `Config.Funnel.ARROW` are no longer read once the mesh is in; remove them in the same change.

### 7.2 The punching-bag boss
The full look sheet is `requirements/m5-bag-boss-look.md`. In short: the Starter Bag come to life. A red bag
(`bagRed`) on a dark weighted base, a white cap, a snapped chain and hook on top, angry block eyes under an ink brow,
a stitched grin, two blue boxing gloves with white cuffs. Body type 5 (rearing swayer): groups `Body` (base),
`Upper` (lower bag, pivot on the base), `Head` (upper bag with the eyes and cap), `FistL`, `FistR`, `Sig` (chain and
hook). 15 cubes of 0.27 = 4.05 studs tall; **1,940 triangles** measured (budget 2,000). Block-out data and renders:
`requirements/m5-world-fill/z1_t0.blockout.json`, `z1_t0_front.png`, `z1_t0_side.png`, `z1_t0_threeq.png`.

---

## 8. Acceptance: the orchestrator's look

Edit mode first (camera CFrame given, FieldOfView 70), then play mode at the default camera where marked.
**Phone 874 x 402** (device emulator, landscape) first, then **desktop 1920 x 1080**. Save as
`verification/m5-world-fill/<id>-<phone|desk>.png`. G_n = 236 + 200 (n - 1).

| Id | Camera at -> looking at | Must be seen |
|---|---|---|
| H1 | (206, 14, 130) -> (206, 16, 236) | The track with **no chevrons**, darker edge strips inside both kerbs; the gantry with nine pennants; four lamp posts each side; stalls with striped awnings either side of the gate; the gate with **no sign board**, a leafy crown on each tower, five lintel teeth with a pink keystone; sky in the notch; trees on the wall top |
| H2 | (206, 12, 226) -> (206, 10, 60) | The ring on one side and the blue glove on the other, clearly different; benches by the paths; trees on the lawns; white path edges; hills and two big trees over the back wall; darker floor patches that read as wear, not as errors |
| H3 | (170, 8, 150) -> (138, 6, 170) | The ring close: blue apron, white canvas, two blue and two white posts, three ropes a side; tyres and barbell beside it; no flicker |
| H4 | (140, 8, 200) -> (110, 5, 222) | A stall close: posts, counter with three goods, six-stripe awning; the front wall's cream band and a vine behind it |
| H5 | 14 studs in front of plot 1's bag, eye height 8, looking at the bag | The gallows: stone foot under the post, stepped brace, white cap, chain, bag. Entrance planters either side of the driveway |
| Z-a (n = 1..6) | (206, 10, G_n) -> (206, 16, G_n + 200) | **Both heroes at least 16 studs over the wall line** (one each side); the next gate's banded towers with their crowns (zone 6: the end wall and **the Big Bag over it**); no sign board on any gate; no arrows on the lane; edge strips and the threshold under the camera; toppers along both wall tops; spires behind |
| Z-b (n = 1..6) | (206, 8, G_n + 70) -> (160, 6, G_n + 110) | The shoulder: at least five different props in view, none in the roam area; the third-tone band; one niche with its item; one hanger; scatter plates on the floor. **Pixel test:** a prop pixel in shade has V >= 0.30. Then the same looking at the other wall (X 252 instead of 160) |
| Z-c (n = 1..6) | odd n: (232, 10, G_n + 150) -> (152, 22, G_n + 115); even n: (180, 10, G_n + 150) -> (260, 22, G_n + 115) | Hero A whole in its bay, reading as what it is named at a glance (windmill, pyramid, ship, snow fort, volcano, rocket) |
| P1 | play, phone, avatar on plot 1's bag pad, default camera | The yard is busy but the way to the gate is plain: lane colour, kerbs, gantry, gate. Nothing covers the HUD's corners |
| P2 | play, phone, avatar on the start line facing the gate | Gate crowns, teeth and keystone readable; zone 1's windmill top in or beside the notch |
| P3 | play, phone, zone 1, avatar at u 60 on the lane, default camera | Bosses read first; props stay at the edges; no prop within 4 studs of a roaming boss's path; the voxel arrow (if the first session is on) reads as a cube-built arrow, spinning |
| P4 | play, phone, walk hub -> zone 2's gate | Nothing pops in over a wall as you walk (heroes, spires, the Big Bag). If something does, that is a streaming finding for PERF-1, not a look fix |

Also, by script: `World` rows per zone (counts per recipe as 2.9, none in the roam area, zone total <= 1,000), `WorldHub`
(hub <= 2,700, plots <= 1,350), `ZFIGHT PASS (0 pairs)`, skyline <= 300, the "no hex outside Skins" scan clean,
shadow casters not above the PERF-1 line. **Can't be judged from stills, for the manager's playtest:** whether the
sway and the arrow's spin feel right; whether the hub feels alive or cluttered when eight players and their bosses are
in it; whether the walk down a 200-stud zone now has enough to look at.

---

## 9. Changes from the pack and from earlier specs (for the manager's review)

Every item is the manager's G1 to G8 or follows from "fill it in". Each can be reverted in one place.

| Pack or earlier spec says | This spec | Why | Revert |
|---|---|---|---|
| Style guide "The lane": an arrow-yellow arrow every 40 studs; "The hub": chevrons on the track | **No floor arrows anywhere.** Edge strips and gate thresholds instead | G2 | the two functions |
| Style guide "Zone gates": a two-line sign on the lintel | **No sign.** Tower crowns, lintel teeth and a keystone in the zone's theme; the words move to the pop-up | G5 | 4.4 |
| Style guide "Scale and blocks": whole studs only; "detail never from decals" | Three flat floor pieces 0.2 thick (edge strips, thresholds, scatter plates) and one 1.5-deep wall band | G3; the task allows flat floor parts; the band's depth avoids z-fighting | sections 3, 4.1 |
| Style guide: scenery "at least 4 studs off the kerb (outside the corridor walls)"; M3: props only on the shoulder planter, 6 a zone | Up to 27 props a zone on the shoulder; flat plates on the room floor | G3 | 2.4, 3.4 |
| Style guide: one landmark a zone, at least 40 tall (M3: 48, in a bay) | **Two** a zone: the bay's (56 to 58) and a second behind the far wall (62 to 76) | G3, and the 200-stud zones (G7) need a second thing to walk toward | 2.6 |
| Style guide signature props per zone (8 named) | 8 shared shapes in each zone's colours plus 4 theme pieces; of the guide's lists these are built: tree, bush, flowers, fence, hay, stall (hub), windmill; cactus, pots, tent, pyramid, obelisk; ship, dock, chest, barrels, cannon, lighthouse; crystals, pine, igloo, sled, snow fort; volcano, basalt columns, bones, brazier, forge; rocket, crater, dish, antenna, dome. Not built: pond, sandstone arch, dune ridge, rope bridge, frozen pond, icicle arch, lava channel, chain bridge, floating plate steps | They need room the roam area has, or more parts than the budget | 2.3 |
| Style guide "The hub": "Nothing stands in the yard but the track, the start line and scenery. No shared stands" | Scenery with no function: ring, glove statue, gantry, four stalls, benches, lamps, trees. Still no shared stand that does anything | G3 ("fill it in"); the task's hub list | section 5 |
| Wall: two tones, grass cap (M3) | A third tone band, niches, a hanger per zone, toppers | G3 | section 4 |
| Zone palette table (6 colours a zone) | Eleven roles a zone in `Dressing.fill`: 9 reuse existing hexes, new are `leaf2` (zones 2, 3, 6), `x1`/`x2` extras, `floorC`, `wallC` for zone 1, `lampGlow`, `laneEdge` | A third tone and a worn floor tone need colours | 2.1 |
| The guide arrow: a cube on its corner and a block shaft (`Arrow.lua`) | A voxel mesh, 4.2 x 5.6 x 1.4, amber rim, spinning | G1 | 7.1 |
| 36 creatures | A 37th look: the punching-bag boss (designer's `z1_t0`) | G8 | `m5-bag-boss-look.md` |
| `m5-design.md` section 3: the bag boss "swings back on its chain" | It stands on a weighted base and rocks from it; the chain is a snapped stub on top | A roaming boss has nothing to hang from, and the swayer move pivots at the base | `m5-bag-boss-look.md` 3 |
| Nothing at the end of the lane | The Big Bag behind zone 6's end wall | G3: the runway had no end point | 2.7 |

Not changed: wall heights, the checker, the cap, the hub's footprint, plot template, lighting values, every colour job
in the style guide's palette, the Never list (checked: no stripes off hazards, no dark ground, no text under 14 px
because there is no text, no toy-brick shapes, no known character or layout).

## 10. Who does what (suggested; the orchestrator assigns and sets models)
- **M5-Z-1** (builder, W1): 3.1 (arrows off), 4.4's removals (sign plates and `gate` rows). Leaves the stand-in props
  and landmarks for WF-2 to replace.
- **M5-B-1** (modeler-3d, W1): 7.1 and `m5-bag-boss-look.md`, from the two block-out files.
- **M5-WF-2** (builder, W3): `Dressing.fill` (2.1, both skins, **before WF-1 starts**: WF-1 reads `fill.zones[1]`),
  then sections 2.2 to 2.7, 3.2 to 3.4 (zones), 4 (zones), `BuildSkyline.lua`.
- **M5-WF-1** (builder, W3): section 5, 3.2 to 3.5 (hub), 4 (hub), 5.8 in `BuildPlots.lua`.
- **Unowned, for the producer:** the sway module (2.8) and `SPIN_DEG_S` in `Controllers/Arrow.lua` (T-2 or EV-1 owns
  `Arrow.lua`). The look holds without the sway.
- **Orchestrator:** section 8. **M5-LK-1:** reviews the captures against this file.

## Patterns and playbooks applied
- `vault/playbooks/art-director.md`: fewer colours, each with a job (one accent a zone); references for technique only;
  a simple style applied consistently.
- `vault/playbooks/quality-bar.md`, Look: "An empty map: flat ground and nothing to look at near spawn"; no world
  label that keeps its size (there are no labels).
- Observations 2026-11-26 (three games), principles only: trees on and behind tall walls; small props on a checker
  floor; a stall with a striped awning in the lobby; the lane's colour carrying the route.
- Team rules kept: legacy studs through `StudLook`, z-fighting scan at 0, colours only in `Skins/`, world budgets of
  `m5-plan.md`, the shadow rule of M3-50.
