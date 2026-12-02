# M7: the giant's look, its name, and the teaser (W0-ART)
Art-director, 2026-12-02. Spec: `roadmap/m7-spec.md` 1.6, 1.7; `m7-plan.md` ("What is the giant?"). Status: **three looks for the
manager; the build uses look A, PROVISIONAL, until the manager picks.**

Board: `m7-look/giant/board_giant_looks.png` (all three looks, beside Star Golem at its Mythic 14 studs and an avatar, a second view,
silhouettes at 160 and 64 px, and the teaser draft). Single renders: `m7-look/giant/concept_giant_{a,b,c}_{hero,front,sil,teaser}.png`.
Made as Blender renders because FigCraft was disconnected this session; no Higgsfield credits spent.

## What the spec asks for (said back)
One event creature, about twice a Mythic's height (28 studs against Star Golem's 14), in this game's own voxel-creature style (plain
cubes, no studs, matte, block fists, a face with an angry brow), a silhouette like none of the 36, nothing like a known character, and
three looks with a name each. On a spot it is scaled to fit the plot (9 studs, as Champ Roo).

## The three looks
| | Look | Read | Colours | Name (alternatives) |
|---|---|---|---|---|
| **A** | **Grumble Hill** (working pick) | A stepped, flat-topped hill that wakes up: three grass-capped steps (slate-cliff base, dirt above), a little tree and flowers on top, two stumpy slate legs, two huge slate-cliff fists with grass on the knuckles. Face on the middle step, lit eyes under a stepped brow, open mouth of square teeth | Zone 1's own: grass `#A9D86B`, lime `#8FD13B`, dirt `#7A4B33`, slate cliff `#5C6BA8`, leaf `#3F8A3F`, trunk `#B5563C`, flower `#FF7FB6`; eyes lit `#FFF0A6` | Grumble Hill (Mount Mumble, Old Mossback) |
| **B** | **Thunder Hippo** | A hippo standing up: barrel body, a huge square head that is mostly open mouth with two big tusk-teeth, eyes and ears on top, pink belly plate and round fists with pink knuckle pads | Lilac-grey `#9A8FB0` family (no boss uses it), belly `#F2B3C1` | Thunder Hippo (Big Bellow) |
| **C** | **Castle Clobber** | A brick watchtower that walked off a wall: battlements for a crown, a window slit holding two lit eyes, a gate for a mouth with square teeth, stone block fists, ivy | The hub wall's brick `#B5563C` family, cream course `#E8D9B0`, stone `#8C93A3`, ivy `#3F8A3F` | Castle Clobber (The Big Keep) |

Names checked against `Skins/brickbrawl/Names.lua`: none shares a word with a boss, special or pet ("Stomp" was dropped, it is Zone 7's
hazard; "Thump" was dropped, Thump Camel). "Titan" is avoided (Titan Hours exists).

**Why A is the working pick.** Its silhouette (a stepped pyramid with a tree on top) is unlike every one of the 36 and unlike any
known character; it is made of the zone it fights in, so it explains itself ("the hill behind zone 1 got up"); its stepped, flat-topped
body follows the world rule the manager set for terrain; and its silhouette makes the best teaser (a dark hill rising over the wall,
two lit eyes). Risk: in colour it reads a little like a layered cake; the modeler breaks the steps' edges with a few grass overhang
cubes and cliff notches. B is the most "creature" and the funniest; C ties best to part two ("the wall cracks").

**Originality check** (style guide 5, "Originality"): no look borrows a known character's shape, colours, face or name. B is a generic
hippo, not dressed like any film hippo (no tutu, no lipstick, no grey-and-pink cartoon styling beyond the belly). C is a generic tower.

## Rules for the build (any look)
- Size: 28 studs standing in zone 1 (the animator and the triangle budget may set the final size, per the plan). Cube about 0.7 studs,
  about 40 cubes tall (the tier table's cube size keeps growing: Mythic 0.41). On a spot: scaled to 9 studs, like Champ Roo.
- Matte cubes, no studs (it is a creature), the thin darker cube edge from the boss atlas. Glow: the eyes only (Neon `#FFF0A6`, the
  face rule allows glowing eyes when the description says so). It is a special, not a tier: **no tier aura**.
- Face: two eyes at least 3 x 3 cubes, a stepped angry brow, an open mouth with square white teeth and a dark-red inside, as every boss.
- Fists: each at least as wide as the face's eyes-to-eyes span; its signature is the spec's two-fist ground slam.
- The ground ring reads "1.5x YOU" in the hard colour (spec 1.6), a world label sized in studs (shrinks with distance).

## Brief for the modeler-3d (the giant, from the pick; working pick A)
1. Start from the concept data `tools/blender/concepts_m7/concept_giant_a.json` (build_boss format; regenerate with
   `make_data.py`). It is concept data: no rig groups beyond Body and the fists, no budget, no pivots checked. Rebuild it as
   `tools/blender/bosses/sp_giant.json` and build with `build_boss.py` (atlas route, group-owned import, as Champ Roo `sp_champ`).
2. Body type 1 (biped bruiser) groups: `Body` (the three steps and legs), `Head` = the middle step's face block if the animator wants a
   head bob (else the face stays in Body, like Chomp Frog), `FistL`, `FistR`, `Sig` = the tree on top (it sways; it whips on the slam).
   Pivots: fists at the shoulders, Sig at the trunk's foot, model pivot at the middle of the feet.
3. Break the cake look: notch the cliff and dirt edges (1 to 2 cube steps), let grass hang 1 cube over each ledge in places, keep every
   step top flat.
4. Budget: ask the performance-optimizer; suggested ceiling 12,000 triangles (twice the Mythic 6,000), with the on-spot copy using the
   same mesh scaled (at most 8 in a yard).
5. Renders back to the art-director: beside Star Golem and an avatar (same camera as `render_giants.py`), the 64 px silhouette, and the
   teaser cut-out. Then the import by the group route and the Look pass in zone 1.

## The teaser (part one's Event card): brief
Draft: `m7-look/giant/teaser_hub_gate.png` (the real hub wall and zone 1 gate from a capture, `assets-src/page/captures/lighting-after-warm.jpg`,
with look A blacked out and composited; the eyes lit; "???").
- **Frame:** from the hub spawn looking at the hub's front gate (zone 1's arch), sunny daylight lighting as in Live; desktop 16:9 and the
  card's own size. No HUD, no Studio UI, no selection outlines.
- **The giant:** the real model placed behind the hub wall, left of the gate so the towers do not cover its eyes, the top third showing
  (the tree, the top step, the brow and eyes). Every part flat black (`#0C0A10`, SmoothPlastic, no stud, no outline); the eyes Neon
  `#FFE26E`. Nothing else of it shows; no name anywhere.
- **Text:** "???" in the kit's type (white, ink outline) over the sky or the gate, nothing else in the picture; the card's title and
  subtitle are the producer's text ("THE GIANT + BOSS HOURS", "Something huge wakes up on Saturday.").
- **Who:** the main session captures it in Studio (holding `computer` then `studio`), with a temporary black copy of the model that a
  `studio/` script places and removes; the place is not saved with it. Then the card is composed in FigCraft when it is connected (or
  `compose.py` as here), and the manager approves the card before it is used.
- If the manager picks B or C, the same frame and rules; C's eyes in its window slit read especially well blacked out.
