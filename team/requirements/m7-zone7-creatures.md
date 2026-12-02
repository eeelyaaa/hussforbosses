# M7 part two: Zone 7's ten creatures, the red panda, and the zone mockup (P2-ART)

Art-director, 2026-12-02. Asked for by the manager: "I want to see figcraft mocks of all the new creatures and the new zone we will add."
Spec: `roadmap/m7-spec.md` 3 (Zone 7) and 2.3 (the red panda); ids `m7-contract.md`; numbers `m7-numbers.md` 2; themes and Munch Fern
`m7-zone7-themes.md`. Style rules: `pack/style-guide.md` 4 and 5.

**Status: CONCEPT, for the manager's look. Every sheet is drawn for theme A, Dino Studs, the spec's default. The theme is still the
manager's pick** (B Candy Tiles or C Neon Grid keep the body types, tiers and moves; the art-director re-dresses them). Nothing here is
built; no Studio, no game code, no Higgsfield credits (0 spent). The modeler-3d starts from this data after the manager's pick.

## Where to look
- **FigCraft file:** `requirements/m7-look/zone7/m7-zone7.figcraft` (built by the CLI, no MCP needed). Pages: **Overview** (creatures
  overview, zone plan), **Creatures** (eleven sheets, frames `Z7 / Creature / <id> <name>`), **Zone 7** (plan, view from the gate, the
  lane end cracking open, aerial). Rebuild: `python requirements/m7-look/zone7/src/build_figcraft.py script.json` then
  `figcraft-cli run script.json --out ../m7-zone7.figcraft` (replaces the file; edits made in the app are lost).
- **PNGs:** `m7-look/creatures/board_overview.png`, `board_<id>.png` (eleven), `lineup.png`, `neighbours_{a,b,c}.png`;
  `m7-look/zone7/board_plan.png`, `board_view_gate.png`, `board_view_laneend.png`, `z7_view_aerial.png`.
- **Voxel data (build_boss format):** `tools/blender/concepts_m7/concept_<id>.json`, written by `make_z7_creatures.py`. Renders:
  `render_z7_creatures.py`, `render_z7_zone.py`; boards: `compose_z7.py` (the creature table there is the source of the sheets below).
  The shared atlas, `atlas_cells.json` and `tools/blender/bosses/` are untouched.

## The roster (theme A)

| Id | Name | Tier | Body type | H (studs) | Main colours | Silhouette at 64 px |
|---|---|---|---|---|---|---|
| `z7_t1` | **Nip Raptor** (anchor) | Common | 1 biped, legs | 4.2 | mustard, fern-green bands | small, leaning forward, stiff tail, big head |
| `z7_t1b` | **Munch Fern** (P2-ART2) | Common | 2 squat | 4.4 | berry trap, fern green | clam trap on a stalk, root ball |
| `z7_t2` | **Bonk Dome** | Uncommon | 4 charger | 5.9 | violet, bone dome | helmet skull, short arms |
| `z7_t2b` | **Swoop Ptero** | Uncommon | 6 flyer | 5.3 | sky blue, amber crest | angular wings, crest, long beak |
| `z7_t3` | **Club Tail** | Rare | 3 tailed striker | 6.8 | charcoal, bone plates | low plated slab, club up behind |
| `z7_t3b` | **Sail Back** | Rare | 1 biped, legs (Sig sail) | 7.5 incl. sail | slate blue, amber-orange sail | fan sail on the spine |
| `z7_t4` | **Triple Horn** | Epic | 4 charger | 8.1 | rose, bone frill | shield frill, three horns |
| `z7_t4b` | **Spike Stego** | Epic | 3 tailed striker | 7.3 | forest green, bone plates | double plate row, tail spikes |
| `z7_t5` | **Tower Neck** | Legendary | 5 rearing swayer | 10.8 | teal, navy spots | long neck, small head high up |
| `z7_t6` | **Rumble Rex** | Mythic | 1 biped | 15.2 (14 + spikes) | burnt orange, red gloves | huge head and tail, tiny gloved arms |
| `sp_scrap` | **Rascal Ringtail** (the red panda) | Special (earns like a Rare) | 1 biped + TailA/TailB | 6.0 | russet, cream mask, taped cream mitts | round body, big mitts, ringed tail curling up |

Ten different main colours plus the panda's russet; no two zone 7 creatures share a body colour. Cube sizes follow the family (Common 0.20,
Uncommon 0.22, Rare and Epic 0.26, Legendary 0.30, Mythic 0.40; the panda 0.26 for about 6 studs on a spot). Glow stays inside the tier
caps (Sail Back 1.2%, Spike Stego 1.4%, Tower Neck 0.5%, Rumble Rex 1.1% of outside cubes; amber, the zone's Neon accent). Faces are never
Neon. Every creature has at least two fists or its own version (fists, block feet, wing hands, leaf fists, gloves, mitts).

## The sheets (each one is a board; full text there)
Moves are the spec's personality moves (3.5) plus the signature the fight uses (style guide 5, "Fight animation").

- **Nip Raptor (`z7_t1`).** Two quick snaps, then scratches its head with a foot. Signature: snap-snap with the head, then a fist jab.
  Not close to: Prickle Gecko and Cinder Newt are low four-legged lizards; this one stands on two legs. Names: Snap Raptor, Dash Claw.
- **Munch Fern (`z7_t1b`).** Roots planted, trap opens wide, CHOMP, leaf-fist double slap; hit: snaps shut and shivers. Hops on its root
  ball. No boss, special or pet is a plant. Names: Gulp Trap, Jaw Sprout. **Takes the second Common slot in place of Crack Hatchling**
  (TEAM CALL M7-ART-7).
- **Bonk Dome (`z7_t2`).** Paws, charges, headbutts, sees stars after its own headbutt. Not close to Headbutt Ram (white wool, curled horns,
  four legs). Names: Dome Bonk, Thick Skull.
- **Swoop Ptero (`z7_t2b`).** Hovers, folds, dive-bombs, lands on its face. Not close to Plunder Parrot, Ash Bat or Bumble Brute (no beak
  and crest line, no stepped angular wings). Names: Dive Ptero, Crest Swoop.
- **Club Tail (`z7_t3`).** Spins once and swings the club (a tail gets used). Not close to Cannon Turtle (round shell) or Snap Scorpion
  (curled stinger). Names: Bash Tail, Brick Club.
- **Sail Back (`z7_t3b`).** The sail flashes before each attack (Neon edge), so it teaches the counter. Nothing among the 38 has a sail.
  Names: Fan Back, Flash Sail.
- **Triple Horn (`z7_t4`).** Hides behind its frill to guard, then rams. No other creature has a frill; none is rose. Names: Shield Horn, Tri Ram.
- **Spike Stego (`z7_t4b`).** Plates rattle down its back like dominoes before the tail whip. Not close to Prickle Gecko (short spikes,
  lime) or Club Tail (flat back, club). Names: Plate Stomp, Rattle Back.
- **Tower Neck (`z7_t5`).** Rears up and brings the neck down like a hammer. Not close to Dune Cobra (a legless snake). Names: Long Neck, Sky Neck.
- **Rumble Rex (`z7_t6`).** Tries to jab, cannot reach, looks at its arms, headbutts; on defeat it falls apart into a neat pile of bricks
  and one glove waves (the zone's moment worth filming). Not close to Ember Drake (red, wings, rock club) or Champ Roo (long arms).
  **Gloves are Huss red, as Champ Roo's are** (the game's glove colour); say if you want them another colour. Names: Jab Rex, Tiny Arms.
- **Rascal Ringtail (`sp_scrap`).** Big Scary every 14 s or so (rears up, mitts high, wobbles, tips over, springs up); on a collect it drops
  to all fours, dashes to the fullest pad, slaps it and dashes back; shadow-boxes when its owner wins nearby. **Mitts are taped cream, not
  red**, so it never reads as a second Champ Roo or Brawl Badger. The tail curls out to its side so the rings show from the front.
  No robe, no staff, nothing from a film. Names: Rascal Ringtail (default), Scrappy Red, Maple Mitts.

Originality was checked side by side with the nearest of the 38 and the pets: `m7-look/creatures/neighbours_a.png` (raptor, Rex, stego
beside Prickle Gecko, Cinder Newt, Ember Drake), `neighbours_b.png` (Bonk Dome, Triple Horn, Club Tail beside Headbutt Ram, Coal Boar,
Cannon Turtle), `neighbours_c.png` (the panda, ptero, Tower Neck beside Champ Roo, Brawl Badger, Plunder Parrot, Ash Bat, Dune Cobra).
Nothing resembles a known film, toy or game dinosaur or red panda: every face is the family's (square eyes, stepped brow, square teeth).

## The zone mockup (to scale; every number from `Config.Zones`)
Frame: X across from the lane centre (world X 206), Z along the lane.
- **Lane end (part one's tease, finished):** zone 6's end wall at Z 1434..1436 broken open in stepped 2 x 2 bricks round gate 7, amber Neon
  on the broken edge, fallen bricks on zone 6's floor (no collision). Off look while `ZONE7` is off: the intact M6 wall.
- **Gate 7** at Z 1436 (`Zones.gateZ(7)`): the standard arch, 36 open, striped in dry moss `#CDBF7E` and fern `#93AE5A`.
- **Big Stomp throat** Z 1436..1466: three footprint pads 12 x 8 (tar, a toe print, orange-and-ink hazard stripes), staggered one per
  slice; shadow 0.9 s, foot 0.5 s, next print 1.2 s later, 3.6 s a cycle; 24 of 36 studs always clear. Only the leg is ever seen: a
  stepped olive-grey cube column (`#8A8F6E`) out of the sky, foot with three toes.
- **Room** Z 1466..1636: 170 long, 92 wall to wall, walls 32 (tar `#4A3A3E`, bone band and cap), lane stripe 36. Roam area along 34..196,
  half width 42. Shoulders only: ferns, tar pools with amber cubes, bone piles (keep-outs small, nothing on the lane).
- **Hero A:** a ribcage arch over the bay (left, u 103..127, 16 deep), 56 to 58 tall. **Hero B:** a stepped skull cliff behind the right
  wall (u 160, abs(v) 60), 72 tall on a fern cliff, amber eyes facing the gate.
- **New end wall** Z 1634..1636 (`Zones.Z7.LANE_END_Z`). **The Big Bag**, moved 200 studs: plinth Z 1656..1696, the same 13 parts, seen
  over the end wall from the gate; its hills move to Z 1760 and 1880.
- The views are Blender blockouts in the stud style (studded boxes on the 1-stud grid, smooth ferns, cube creatures), not final art.

## Open for the manager (lines in `manager-todo.md`, "M7 looks")
Theme; the red panda's name; each creature OK or swap; Munch Fern in the Common slot (or keep Crack Hatchling); Rumble Rex's red gloves.

## For the modeler-3d (after the pick)
Rebuild each from its `concept_<id>.json` to the rig table (style guide 5, "What the modeler delivers"): groups and rough pivots are in the
data; check pivots, count triangles (unmerged outside faces x 2 today: 3,000 to 9,300; Rumble Rex is the largest), render guard and
impact poses for the art-director. Rumble Rex comes down to 14 studs with its spikes inside +0.3 H.
