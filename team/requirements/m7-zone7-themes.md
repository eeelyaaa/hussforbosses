# M7 part two: Zone 7 theme boards, and one new creature (P2-W0, P2-ART2)
Art-director, 2026-12-02. Spec: `roadmap/m7-spec.md` 3.1 to 3.5; `m7-plan.md` ("Changed by the manager's second round"). Status:
**three themes for the manager; the build uses A. Dino Studs (the spec's default), PROVISIONAL. One new creature idea, Munch Fern,
PROVISIONAL default for a Zone 7 slot.** Made as Blender renders (FigCraft disconnected this session); no Higgsfield credits spent.

Boards: `m7-look/zone7/board_zone7_themes.png` (per theme: the gate from the lane, the palette with jobs, its bag 7) and
`m7-look/creature/board_new_creature.png`. Vignettes: `m7-look/zone7/vignette_{dino,candy,grid}.png`.

## The three themes
All three keep the world rules: built things are studded boxes on a 1-stud grid; hills and terrain-like pieces stepped and flat-topped;
growing things smooth low-poly kit pieces; creatures plain cubes. The gate is the standard arch (two 4 x 4 pillars 16 tall, 36-stud
lintel) striped in the zone's two ground colours, sign "ZONE 7 ???" until it opens.

| | Theme | Palette (hex, job) | Landmarks and props | Notes |
|---|---|---|---|---|
| **A** (default) | **Dino Studs**: a lost valley behind the cracked wall | `#CDBF7E` dry moss ground, `#93AE5A` fern ground, `#EFE6CF` bone (structure), `#3E7D3A` fern leaf, `#4A3A3E` tar (walls and pools only), `#F2A93A` amber (accent, Neon) | Ribcage arch over the bay (56 to 58 tall), a stepped skull cliff behind the far wall (62 to 76 tall), stepped fern hills, tar pools with amber cubes, giant ferns | Fits the spec's ten creatures as written. **A first try with an olive ground (`#B9C96A`) read as zone 1's grass**; the dry ochre ground fixes that. Amber is not shop gold or alarm orange, and stays off the Legendary orange by being a Neon accent only |
| B | **Candy Tiles**: a sweet-shop floor | `#F7D6E6` frosting ground, `#BDEBD9` mint ground, `#E8B57A` wafer (structure), `#7ED36A` gumdrop green, `#8A4B6E` berry (dark), `#FF5FA2` candy pink (accent) | Stepped gumdrop hills with sugar caps, wafer walls, a syrup river of flat studded plates, lollipop trees | The only pastel zone. The ten creatures are re-dressed (body types, tiers and moves kept). Candy pink must stay off Mythic `#FF3D7F` on anything near a boss |
| C | **Neon Grid**: an arcade at night | `#2B2A4A` grid floor, `#3B3A66` panel, `#8C8FB8` cabinet (structure), `#4FE3E0` cyan line (Neon), `#1C1B33` deep (walls), `#FF4FD8` magenta (accent, Neon) | Lit grid lines on the floor, cabinet towers with lit screens | **Breaks the style guide's never list** ("A dark zone, a dark ground, night that hides the lane"). Shown because the spec offered it; choosing it means the manager lifts that rule for Zone 7. Cyan is close to shield cyan, which no longer has a job since F8 (no stealing) |

Bag 7 per theme: 7A Fossil Bag, 7B Gumdrop Bag, 7C Grid Bag (`m7-bag7-look.md`).

## Next for part two (P2-ART, after the manager's pick)
Eleven creature sheets (the ten of spec 3.5 and the red panda of 2.3) in `requirements/m7-zone7-creatures.md`, each with a concept
render from voxel data like the ones here, checked against the 38 for silhouette and colour. Not started in this task.

## P2-ART2: one new creature idea (not a mantis, not close to any of the 38)
**Munch Fern**, a giant prehistoric snapping plant (`m7-look/creature/board_new_creature.png`; data
`tools/blender/concepts_m7/concept_munchfern.json`).
- **Look:** a clam-shaped trap head (berry-red `#C23B5A`, pale pink inside `#F6C6D2`, cream spike-teeth `#F2EAD0` on both rims) on a
  thick stalk, eyes on top of the trap under a stepped leaf brow, two broad leaf fists (fern greens `#3E8E4A` family), a root ball of
  tar-dark earth `#5A4636` with a moss collar for feet, fronds behind.
- **Fight:** plants its roots, the trap opens wide, CHOMP, then a leaf-fist double slap; hit: snaps shut and shivers. Body type 2
  (squat): it has no walk, it hops on its root ball.
- **Why it is not close to any of the 38:** none of the 36 bosses, Bag Brute, Champ Roo or the pets is a plant. Its nearest neighbours
  were rendered beside it (`munchfern_lineup.png`): Chomp Frog also chomps but is a squat green frog with no stalk and no red; Prickle
  Gecko is green with spikes but a lizard with a tail. Its read is the red trap on a stalk.
- **Names:** Munch Fern (default), Gulp Trap, Jaw Sprout. No word is shared with an existing name.
- **Where:** it takes one of Zone 7's ten slots, as the plan says (default: a Common or Uncommon second-creature slot, the game-designer's
  call), or is held for a later event creature if the manager prefers. For Candy Tiles it becomes a gumdrop trap; for Neon Grid a pixel
  trap.
