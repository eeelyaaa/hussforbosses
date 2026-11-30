# M6 map redecoration: concept mockups for the manager to pick from (art-director, 2026-11-29)

Board row: M6-A-1. Quality pass: **Look** (review point A of `m6-map-research.md`: nothing is built before the manager picks).
For: the manager (the pick), then builder, modeler-3d, animator-vfx, lighting-specialist, the orchestrator.

**The manager's words (spec):** "I strongly dislike the map. I want to build it better... maybe we want to create mockups with
higgsfield/figcraft of different parts of the map, and then build them in studio using those as references?" and "like the general
layout of the map is good, just the decorations of it aren't amazing. super blocky. no life". Kept from earlier: "I like the tall walls
and style", "we need to use the stud texture that roblox games all use", studs look good, "the animations of the scorpions are amazing".

So in every mockup the camera, walls, lane, kerbs, gates, plots and floor plan are the real ones, taken from real captures.
Only decoration changes. These are concept pictures, not the game: nothing here has been built or measured.

## Files
| File | What |
|---|---|
| `requirements/m6-map-mockups/contact-sheet.png` | **The one to look at first**: six views, now / A / B, three questions |
| `requirements/m6-map-mockups/board-1-hub.png` ... `board-6-skyline.png` | One board per view: capture, mockup A, mockup B, numbered callouts (what is new, how it is built) |
| `requirements/m6-map-mockups/m6-map-mockups.figcraft` | The FigCraft file (7 pages). Opened in the app on 2026-11-29 |
| `requirements/m6-map-mockups/gen/*.png` | The ten Higgsfield images, 1344 x 576 |
| `requirements/m6-map-mockups/src/build_boards.py` | Rebuilds the file (`figcraft-cli run`); hand edits in the app are lost on a rebuild |

## 1. Diagnosis

Every prop in the game today is an axis-aligned box in a flat colour, so a tree, a rock, a stall and a wall all have the same
silhouette; nothing is round, nothing leans, nothing overlaps the wall line, and nothing moves but the bosses. The floor is the
largest quiet area and the wall top is a ruler line against the sky.

**What "super blocky, no life" says about my M5 spec (`m5-world-fill.md`).** The spec read "basic/blocky" as "empty" and answered
with quantity: eight shared recipes and four theme recipes per zone, placed on evenly spaced 12-stud slots, every one built from
boxes on the 1-stud grid, because the style guide's world section says "everything is boxes" and "curves are stepped". It added
about 890 parts a zone and the manager's verdict did not move, which means the count was never the problem: the shape language
was. A cube tree next to a cube wall next to a cube boss does not read as a tree. The spec also wrote "what sways" as six cloth
pieces and kept the windmill static, banned lights, changed no lighting value, and spread props like a fence instead of
grouping them into small scenes with gaps. I treated the style guide's box rule as the manager's taste; the manager's actual words
were about the walls and the stud texture, not about trees having to be cubes. The fix is not more boxes: it is a second, round
shape for living things, motion, depth behind the walls, and props in groups.

## 2. The two directions

**A: studs + smooth shapes.** Studs stay on everything built (walls, floors, lane, kerbs, gates, towers, crates, fences, trunks, UI).
Everything that grows, flows or hangs gets a rounded low-poly shape: canopies, bushes, rocks, water, rope, cloth, hills. Warm light,
haze toward the far gate, three bands of skyline. Bosses stay cubes, so they still stand out (the style guide's "cubes mean boss").

**B: all-stud brick diorama.** Nothing smooth. Everything stays brick-built, but far richer: stepped-dome trees from a dozen bricks,
wedge roofs, mosaic paths, wall windows and colour bands, pennants, brick animals, dense vignettes. Life comes from colour, density
and motion.

Both keep the layout and are buildable for phones; they differ in cost and in what they do about "blocky".

| | A: studs + smooth | B: all-stud diorama |
|---|---|---|
| Answers "blocky" by | adding a second shape language | more and smaller blocks |
| Answers "no life" by | sway, particles, critters, water, turning sails (same in both) | the same |
| Parts | **fewer than today**: one canopy mesh replaces 6 to 8 boxes; identical meshes batch (docs) | **2 to 3 times today's** if built from Parts (a tree is 12 to 16 boxes, a flower bed 20 to 30); the hub already failed its part gate at 6,142 loaded parts (M5 H27) |
| New uploads | about 20 small meshes (needs your OK: not in the approved asset list) | none, unless dense pieces are baked into voxel meshes (then about the same number of uploads) |
| Style guide change | two lines of section 4 ("everything is boxes", "curves are stepped") | none |
| Risk | smooth pieces look pasted on if the palette, flat shading and scale drift: one kit, one maker, flat colours only | still reads as blocks at phone size; bosses (cubes) get lost against a world of small cubes |
| Unknown | whether studs show on Wedge faces (one-hour Studio test) | draw calls and frame time at that density on a phone |

## 3. Each view

Numbers match the yellow pins on each board. "Kit" names are in section 4.

### View 1: hub lobby (base: `verification/m5-w3-look/hub-filled.jpg`)
| # | A: what changes, how built | B: what changes, how built |
|---|---|---|
| 1 | Round canopy trees: `Canopy_Round` on a studded box trunk | Stepped-dome brick trees with 1-stud fruit: 12 to 16 boxes each, or a baked voxel mesh |
| 2 | Pond with lily pads: one flat part, scrolling Texture, pebble Balls, 3 flat discs | Brick fountain: about 30 boxes, blue plates, white foam studs |
| 3 | Bunting and lantern posts: wedge flags on a rope, `HFB_Sway`; Ball lantern in Neon | Cube lantern posts: 5 boxes, Neon cube |
| 4 | Stalls with round awnings: `Awning_Round`, Cylinder barrels, stud crates (decor only) | Striped wedge-roof stalls, brick barrels, a cart |
| 5 | Flower beds along the kerbs: `Flower_Patch` in 3 colours | Raised brick planters with 20 to 30 one-stud flowers each |
| 6 | Rock and bush clusters, 3 to 5 pieces, gaps between: `Rock_A/B`, `Bush_Clump` | Wall windows (Neon niches) and a sand colour band |
| 7 | Worn dirt paths: flat no-collide plates over the checker | Brick animals (dog, birds): 3 to 8 boxes, client loop |
| 8 | Wall-top trees and vines, hills and a turning windmill behind | Stepped brick hills and windmill, denser |

### View 2: player plot with its bag (base: `verification/m5-final-look/tutorial-step1-fixed.jpg`; UI removed)
The bag is not redesigned (the six tiers stay as approved; the generator drew its own bag). The gallows post, bag pad, fence line and
stepping stones stay where they are. Every plot gets the same dressing from one template, so 8 plots cost one set of pieces.
| # | A | B |
|---|---|---|
| 1 | Corner tree with a tyre swing (`Canopy_Round`, `Tyre` torus, sways) | Stepped brick tree |
| 2 | Fence keeps its pickets, gets Ball caps and bunting | Brick gallows frame with a braced arm and wedge roof |
| 3 | Striped `Awning_Round` on the gallows | Cube lantern in a cage |
| 4 | Hanging lantern (Neon; a light only if allowed) | Weights rack with 9 brick dumbbells |
| 5 | Training corner: dumbbells, kettlebell, towel rack, bucket (about 12 parts) | Trophy shelf (decor only) |
| 6 | Bench, bushes, flowers along the fence | Speed bag stand, water cooler, bench |
| 7 | Pebble-edged stepping stones, grass tufts, a doormat | Low brick wall with pennants and planters instead of the picket fence |
| 8 | A bird on the fence, a butterfly | Mosaic path, a mailbox |

### View 3: zone 1 Brick Meadow, mid-lane with bosses (base: `verification/m5-w1-look/zone1-a.jpg`; UI removed)
Bosses, pets and the avatar are untouched. Props stay off the roam paths: a tree the mockup shows in the roam area moves to the wall band in the build.
| # | A | B |
|---|---|---|
| 1 | Canopy trees against the walls, 3 sizes | Stepped-dome brick trees on shoulders and wall tops |
| 2 | Vines and blossom hanging over the lip (`Vine_Hang`, sways) | Arched windows and a yellow band on the walls |
| 3 | Planter ledges on the cliff face with a small tree | Pennant swags on the walls (sway) |
| 4 | Hay cart and round bales (one vignette) | Market stall, hay bricks, cart (about 60 boxes) |
| 5 | Pond with reeds and mossy rocks | Brick well |
| 6 | Flower drifts, tufts, a dirt trail beside the lane | Scarecrow and picket fence |
| 7 | Windmill over the far gate, sails turn | One-stud flowers in drifts, dark plate patches |
| 8 | Petals, butterflies, birds, haze, sun on one wall | Brick windmill, birds on the wall cap |

### View 4: zone 3 Pirate Plates, from its gate (base: `verification/m5-w3-look/zone3-gate.jpg`)
The gate frame, lever post and hazard strip stay.
| # | A | B |
|---|---|---|
| 1 | Rope swags, skull and crossed swords on the lintel (`Rope_Swag` x6, one emblem mesh) | Voxel skull panel (1-stud mosaic) and pennants |
| 2 | Hanging ship lanterns (Neon panes, gentle swing) | Chains and cube lanterns |
| 3 | Torn red sail banners (cloth mesh, sways) | Portcullis teeth (decor, blocks nothing) |
| 4 | Palms with curved trunks (`Palm_Trunk`, `Palm_Frond`, fronds sway) | Brick palms with stepped plate fronds |
| 5 | Chest, barrels, rope coils in one vignette | Chest, brick barrels, crabs |
| 6 | Dock, rowing boat, turquoise water with a scrolling texture and foam edge | Dock and boat on two-tone stud-plate water |
| 7 | Ship masts and cloth sails behind the wall, gulls | Brick ship, parrot, cannons on the wall tops |
| 8 | Seaweed, barnacles, rocks, crabs at the gate foot | Portholes and plank bands along the wall |

### View 5: zone 5 Lava Bricks (A only; base: the zone 1 capture recoloured, because no zone 5 capture exists)
Lava falls in wall niches (Neon + scrolling texture), a lava channel behind a kerb at the wall base, the forge with one smoke emitter,
a ribcage arch (one mesh, two sizes), braziers with wedge flames, cracked ground over Neon seams, basalt columns (Cylinders) and
boulders, dead trees, the volcano over the far gate with a smoke plume. The zone stays daytime (style guide: no zone is dark).
The real zone 5 props and hazard are not in this picture.

### View 6: the far skyline (A only; base: the hub capture with the lobby left blocky on purpose)
Wall-top canopy trees, uneven grass lips and vines; band 1 brick spires right behind the walls; band 2 smooth hills carrying each
zone's landmark (windmill, lighthouse, tower); band 3 pale flat mountain silhouettes with the volcano and the rocket teasing the
late zones; haze between bands; drifting clouds, a bird flock, a balloon. All without collision or shadows.

## 4. Kit pieces (direction A; B's list follows)

Made once by the modeler-3d in headless Blender (project rule: no Higgsfield 3D), flat colours, no texture, one material, collision
off, `CastShadow` off for small pieces, reused by MeshId and recoloured per zone from `Skins/` roles. Triangle counts are targets,
not measured. Uploading them needs the manager's OK (not in the approved asset list).

| Piece | Shape | Tris (target) | Reused where |
|---|---|---|---|
| `Canopy_Round` S / M / L | faceted blob, flat base | 120 / 180 / 260 | every round tree: hub ring, plots, zone 1, wall tops, skyline band 1; recoloured as snow-capped in zone 4 |
| `Canopy_Cone` | 3-tier cone | 150 | pines (zone 4), skyline |
| `Bush_Clump` | 3 merged blobs | 140 | all zones (cactus-green in 2, frosted in 4) |
| `Flower_Patch` | 5 to 7 flat-petal flowers on a tuft | 160 | hub kerbs, plots, zone 1; recoloured coral for zone 3 |
| `Grass_Tuft` / `Reed` | 5 crossed blades | 40 | lawns, pond edges, seaweed in zone 3 |
| `Rock_A`, `Rock_B` | chiselled boulder | 60, 90 | all zones (basalt in 5, moon rock in 6, ice in 4) |
| `Vine_Hang` | tapering leaf strip | 80 | wall lips in zones 1 to 3; icicle recolour in 4 |
| `Awning_Round` | half barrel, scalloped edge | 120 | hub stalls, plot gallows, zone 2 tents |
| `Rope_Swag` | sagging tube | 60 | gates, docks, bunting line |
| `Cloth_Banner`, `Cloth_Torn` | bent quad strip | 20 to 40 | bunting, sails, banners (all on `HFB_Sway`) |
| `Palm_Trunk`, `Palm_Frond` | curved tube; bent leaf | 80, 30 | zones 2 and 3 |
| `Hill_Mound` S / L | squashed dome | 80 / 140 | skyline band 2, wall-top mounds |
| `Mountain_Flat` | 3-face peak | 12 | skyline band 3 |
| `Cloud` | 4 merged blobs | 120 | sky, all zones |
| `Tyre`, `Boat`, `Ribcage`, `Dead_Tree`, `Emblem_Skull` | one-off props | 100 to 300 | one zone each |

Native parts, no upload: Cylinder barrels, bales, columns, dumbbells; Ball lantern heads, pebbles, barnacles, post caps; Wedge flags,
flames and roofs; flat parts for water, paths, lava. Scripts, no parts: `HFB_Sway` on canopies, cloth and vines; turning sails; one
slow particle emitter per zone; voxel critters on client loops; scrolling water and lava textures.
About 20 meshes, roughly 2,500 triangles for the whole kit. A zone that swaps its cube trees and bushes for kit pieces should land
under M5's 890 parts; this must be counted in the pilot, not assumed.

**B's pieces** are recipes, not meshes: stepped-dome tree (12 to 16 boxes), brick planter (25), fountain (30), wedge-roof stall (30),
well (18), weights rack (20), wall window niche (9), pennant swag (7), voxel skull panel (about 90 one-stud boxes or one baked mesh),
brick animals (3 to 8). At M5's slot counts that is roughly 2,000 to 2,700 parts a zone against a plan limit of 1,000, so B would have
to bake its dense pieces into voxel meshes in Blender (the boss pipeline can do it), which costs the same uploads as A.

## 5. Recommendation

**A, with three pieces of B kept:** the pennant swags on the walls, the wall windows and colour band, and the voxel skull panel on
the pirate gate. Reasons:
1. "Blocky" is a shape complaint, and A is the only one of the two that changes the shapes. M5 already tried "more blocks".
2. A lowers the part count; B raises it two to three times in a place that already failed its part gate.
3. A keeps what you said you like: the tall studded walls, the stud texture on everything built, the stud UI. In the A mockups the
   walls are the same walls.
4. Cube bosses read better against round foliage than against a world of small cubes (zone 1 A against zone 1 B).
5. B's best ideas are wall ideas, and they fit A unchanged because A keeps the walls studded.

The pick is yours; a mix by view ("A everywhere, but the plot from B") is also buildable.

## 6. Questions for the manager (also on the contact sheet)
1. **Which direction:** A, B, or A with named pieces of B?
2. **May smooth shapes mix with the stud look?** A needs it. Yes means two lines of the style guide's world section change
   ("everything is boxes", "curves are stepped") to "built things are studded boxes; living and flowing things are round low-poly".
3. **May small lights come back** (lanterns, lamp glow, lava glow on the ground)? M5 banned light objects for phone cost. Without
   them the lanterns still glow as Neon. Yes means: measured on a phone profile first, off at low graphics.

Following from the pick, not blocking it: uploading about 20 kit meshes to the group (A, or B's baked pieces); whether the plot
dressing is the same on every plot.

## 7. What I could not make, and round two

- **Zone 5 from a real capture:** none exists; made from the zone 1 capture, recoloured. Zone 6 (space), zone 2 and zone 4: not made.
- **B for views 5 and 6:** not made (credit limit).
- **A zone's shoulder close-up, a hazard, a zone landmark close-up, the hub ring and lawn, the track toward the zone gate:** no
  capture exists; not made.
- **Zone 2:** the manager's `zone-card.webp` shows it only behind the zone card, too covered to use as a base.
- Motion and sound cannot be shown in a still: sway, sails, particles and critters are described in callouts only.
- Generated pictures drift: the plot mockups drew their own bag and thicker gallows, zone 1 A put trees inside the roam area,
  zone 3 changed the far gate. The callouts say what is meant; the pictures are not measurements.

**Captures wanted for round two** (main session, Studio, edit mode unless noted, HUD off, FOV 70, 1371 x 484 like the others, view
gizmo hidden; positions in each zone's own frame as `m5-world-fill.md` section 2.0 uses it: along the lane from the zone's entry gate,
height above the lane, sideways from the lane centre):
1. Each of zones 2, 4, 5, 6 from its gate: 10 studs outside the entry gate, on the centre line, 6 studs up, looking along the lane (the zone 3 capture's view).
2. Each of zones 1 to 6 mid-lane: 100 studs in (the zone is 200 long), centre line, 7 studs up, looking along the lane, pitch 5 degrees down.
3. Shoulder close-up, zones 1 and 5: 60 studs in, on the kerb, 5 studs up, looking 60 degrees off the lane axis at the wall.
4. Hazard track, zones 1 and 5: at the hazard's start, centre line, 8 studs up, looking along the lane with the hazard in frame (play mode).
5. Landmark, each zone: from the gate of the zone before it, 12 studs up, aimed at the landmark's top third.
6. Plot close-up without tutorial UI: 22 studs behind the bag pad, 9 studs up, looking at the bag, pitch 12 degrees down (play mode, an owned plot with two placed bosses).
7. Hub ring and lawn: from the centre of the left lawn, 7 studs up, looking at the ring; and from the track 30 studs before the zone 1 gate, looking at the gate.
8. Skyline: from the hub gate, 20 studs up, pitch 5 degrees up, so the wall tops sit in the lower third.

## 8. Higgsfield log

Model `gpt_image_2_6`, image-to-image with the capture as the one reference, aspect 21:9, resolution 1k, quality medium, 1.0 credit
each (estimates before the calls: low 0.75, medium 1.0; `nano_banana_2` 1.5; nothing cost more than 2). Output 1344 x 576 PNG.

| # | File | Base capture | Job id | Credits |
|---|---|---|---|---|
| 1 | `gen/1-hub-A.png` | hub-filled.jpg | 0c0e7e7c-88e4-43f0-943c-b21d1310fabd | 1.0 |
| 2 | `gen/1-hub-B.png` | hub-filled.jpg | 269e40b1-a7df-4e1d-ac5a-922f32a71ead | 1.0 |
| 3 | `gen/2-plot-A.png` | tutorial-step1-fixed.jpg | b79b4e5c-e5e4-4319-9943-f45721748605 | 1.0 |
| 4 | `gen/2-plot-B.png` | tutorial-step1-fixed.jpg | 8a09790b-c340-4b80-887f-a1ea14e67ef0 | 1.0 |
| 5 | `gen/3-zone1-A.png` | zone1-a.jpg | baebfc90-9e56-493c-b815-794e9a1b0d6b | 1.0 |
| 6 | `gen/3-zone1-B.png` | zone1-a.jpg | 426ac9b8-214a-4f95-9fca-426029385837 | 1.0 |
| 7 | `gen/4-zone3-A.png` | zone3-gate.jpg | 8e13245e-8963-4bb5-9ba1-c3f04bfdd7c9 | 1.0 |
| 8 | `gen/4-zone3-B.png` | zone3-gate.jpg | 62eee4ff-9448-4ebb-8c5d-d4ef09ffcd01 | 1.0 |
| 9 | `gen/5-lava-A.png` | zone1-a.jpg | 9393ba69-9e6f-41bc-91bc-79508e60863a | 1.0 |
| 10 | `gen/6-skyline-A.png` | hub-filled.jpg | 3a3f847b-c6f5-4f24-8082-e920a6fb1497 | 1.0 |

**Balance before 20.24, after 10.24: 10.0 credits spent** (limit for the round: 12). No retries; every image was used.
The four captures were uploaded to Higgsfield as references under generic file names (`base-hub.jpg` and so on).

### Prompts
Each prompt had three parts. The full text of each is stored with its job id on Higgsfield.

**Part 1, the keep block (one per base capture), opening every prompt:**
- Hub: "Edit this Roblox game screenshot into a concept mockup of the SAME place, redecorated. KEEP EXACTLY: the camera angle and
  framing, the wide grey studded road running straight down the middle to the blue gantry arch, the low white kerbs and the side path
  crossing in the foreground, the bright green two-tone checker lawn, the red-brown brick checker cliff walls with green grass caps
  ringing the lobby, the blue boxing ring on the left and the blue podium structure on the right in the same positions, the blue sky."
- Plot: "... KEEP EXACTLY: the camera angle and framing, the Roblox avatar seen from behind in the centre standing on a green pad with
  three small voxel pets around him, the red punching bag hanging in front of him from the tall brown wooden gallows post on the
  right, the white bag pad with red border on the ground, the blue structure behind, the wooden picket fence line across the
  mid-ground, the grey stepping-stone path and green plates on the left, the brick cliff wall with grass top in the left background,
  the green studded checker lawn. REMOVE all user interface ..."
- Zone 1: "... KEEP EXACTLY: the camera angle and framing, the wide grey studded road down the middle with white kerbs leading to the
  gate in the distance, the very tall red-brown brick checker canyon walls on both sides with green grass tops, the bright green lawn
  shoulders each side of the road, the Roblox avatar seen from behind in the centre with his small voxel pets, the green voxel frog
  boss on the left of the road and the other voxel frog on the right, the faint green circle on the ground. REMOVE all user interface ..."
- Zone 3: "... KEEP EXACTLY: the camera angle and framing, the huge dark brown studded brick gate frame filling the left, right and
  top of the picture, the grey studded road running straight through the gate into the distance with orange and black hazard stripes
  on the threshold, the small grey anchor-shaped lever post in the centre foreground, the sandy beach checker floor beyond, the tall
  brown plank-and-brick canyon walls on both sides of the lane beyond, the lighthouse on top of the left wall, the far gate, the blue sky."

**Part 2, the direction block:**
- A: "Style: Roblox stud world, flat bright colours, classic square Roblox stud texture kept on walls, road, kerbs and lawn, matte
  plastic, NOT photoreal, no realistic textures, low-poly and buildable from Roblox parts on a phone. CHANGE ONLY THE DECORATION,
  direction 'studs plus smooth shapes': ..." ending "Warm early-afternoon sunlight, soft blue shadows, gentle depth haze."
- B: "Direction 'all-stud brick diorama': EVERYTHING stays brick-built from studded toy bricks with the classic square Roblox stud
  texture, flat bright colours, matte plastic, NOT photoreal, no smooth organic meshes; but far richer and denser, like a master
  builder's display model. ..." ending "Bright sunny light, crisp."

**Part 3, the decoration list:** the items in section 3 for that view and direction, written out as a comma list (for example hub A:
round low-poly trees on studded trunks, round bushes and boulders in clusters, flower beds along the kerbs, a worn dirt footpath, a
pond with lily pads, bunting between lamp posts with round lanterns, two stalls with striped rounded awnings, butterflies and birds,
trees and vines on the cliff tops, layered hills and a windmill behind). Every prompt ended "No text, no UI."
- Lava (image 9) used the zone 1 keep block plus: "re-themed as a LAVA zone ... RECOLOUR: walls become dark basalt and scorched red
  brick checker with the square Roblox stud texture; the shoulders become ash grey studded ground ... daytime, NOT dark: warm
  orange-tinted sky and haze", remove the frogs, then the list in view 5.
- Skyline (image 10): "a concept mockup that changes ONLY THE SKYLINE. KEEP EXACTLY and unchanged: [everything in the lobby] ...
  CHANGE ONLY what is on top of the walls and behind them", then the three bands in view 6, "each band lighter and bluer than the one
  in front".

## Suggestions from the vault (optional; the manager picks)
- Per-zone colour grade stronger than today's table (research technique 5; docs for the properties, phone cost unmeasured).
- Props as vignettes with gaps instead of even slots (`dense-small-props-lived-in-town`, unverified).

## Patterns and playbooks applied
`vault/playbooks/art-director.md` (two or three directions with a recommendation; references teach technique),
`vault/patterns/own-scene-and-approved-image-as-style-references.md` (the game's own capture as the reference),
`vault/roblox-docs/environment-art-and-set-dressing.md` and `requirements/m6-map-research.md` (the 12 techniques; mesh reuse batches),
`vault/roblox-docs/figcraft-mcp.md` (command script route). No layout or asset of another game was used: the only image input to
any generation was this game's own capture.

## Unverified
Everything about cost on phones (Atmosphere, lights, particle and sway load, draw calls with the kit); studs on Wedge faces; triangle
counts (targets); part counts after the swap. All belong to the pilot (zone 1 plus the hub gate view) after the pick.
