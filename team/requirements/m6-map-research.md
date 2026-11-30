# M6 map research brief: 12 techniques to make the map lively and less blocky (research subagent, 2026-11-29)

For: art-director (owner of the map redecoration), builder, modeler-3d, animator-vfx, lighting-specialist, the orchestrator.
Quality pass: **Look** (and Feel for 6 to 9, 11). Sources: `vault/roblox-docs/environment-art-and-set-dressing.md` (docs facts) and
`vault/observations/2026-11-29-map-decoration-research.md` (all claims, evidence levels, roautomation.dev).

**The manager's words (spec):** "I strongly dislike the map ... I know we can make it better ... maybe we want to create mockups with
higgsfield/figcraft of different parts of the map, and then build them in studio using those as references?" and "the general layout of the
map is good, just the decorations of it aren't amazing. super blocky. no life". Earlier, kept: "I like the tall walls and style".
So: **the layout stays** (hub, six zones, lane, walls, gates, bay positions). The tall studded walls and the stud UI stay. What changes is
the decoration: shapes, colour, light, depth, motion.

## Diagnosis in one paragraph
Every prop is axis-aligned boxes in flat colours on a two-tone checker, with no slope, no round shape, no haze, no light variation, and
nothing that moves except bosses. The sky is the liveliest thing in `hub-filled.jpg`. The scouted games use the same stud walls but
add stepped slopes, trees on the walls, glow, particles and a distant silhouette. "Blocky" here means the same shape language
everywhere (docs: the Roblox art guide asks for variety in shape, material and silhouette so each prop feels distinct).

## Legend
- **Studs:** `keeps` = stays boxes with legacy studs. `mixes` = adds smooth shapes (Wedge, CornerWedge, Cylinder, Ball, imported mesh) next to studded boxes.
  Rule of thumb for the look: studs on walls, floors, kerbs, towers, crates, fences and UI; smooth on things that are organic or round
  (canopies, rocks, hills, water, banners, smoke, creatures). Whether studs show on Wedge and CornerWedge faces, and whether a
  Texture/Decal hides the stud pattern, must be checked in Studio before use (not stated in the docs read).
- **Phone cost** is low / medium / high with the reason. Roblox docs give particle caps (100/s per emitter on mobile), batching rules and
  fidelity thresholds; they give **no** mobile cost for Atmosphere, Bloom or ColorCorrection. Everything marked "measure" needs a
  device-emulator and Shift+F2 draw-call check, and the manager's phone.
- **Evidence:** `docs` (create.roblox.com), `devforum` (creator claim), `own` (our captures or reasoning, to be tested).

## The 12 techniques

| # | Technique | What it does for THIS map | Studs | Phone cost | Evidence |
|---|---|---|---|---|---|
| 1 | **Smooth canopy and bush kit.** 5 to 8 low-poly meshes (round canopy, cone pine, bush clump, flower patch, cactus arm) built by scripted Blender, imported once, reused by MeshId for every tree, bush and topper | Replaces the stacked-cube trees (hub ring, wall trees, toppers, great oak) with rounded silhouettes that still use the zone palette. Biggest single fix for "blocky". One mesh replaces 6 to 8 boxes, so part counts fall | mixes (trunks and bases stay studded boxes) | Low: identical meshes batch into one draw call (docs, the 144x reuse example); keep each at a few hundred triangles, RenderFidelity Automatic, collision off | docs (batching, fidelity, 20,000-triangle cap), own |
| 2 | **Slopes and rounds from native parts.** Wedge, CornerWedge, Cylinder, Ball for hills, mounds, ramps, boulders, tent roofs, barrels, domes | The skyline and shoulder get diagonals and curves with no import and no new asset. Replace stepped 3-tier hills with wedge-sided mounds; barrels become cylinders; the lamp heads become balls | mixes (verify studs on slopes) | Low: native parts, count the same as boxes | own; the docs list the shapes, no cost rule found |
| 3 | **Vignettes, not scatter.** Place 3 to 5 props as one small story: camp with a fire pit and logs, dock with crates and a rope, stall with an awning and a barrel, a broken cart | Gives "people were here" without text. Cluster by zone theme, vary heights (big, medium, small), leave empty gaps between vignettes (the M5 slots are evenly spaced: 12 studs, which reads as a fence) | keeps | Low: same part budget as M5, reuse the props | docs (set dressing tells the story), vault pattern `dense-small-props-lived-in-town` (unverified) |
| 4 | **Layered depth.** Three bands behind the walls: near spires, mid hills, far silhouette, each lighter and bluer; Atmosphere haze, low Offset, to blend them | The tall walls already make a canyon; the vista at the end of the lane needs a horizon that fades. Gives the "world is bigger than this lane" feel that the scouted games show | keeps for walls; mixes for hills | Medium: Atmosphere cost on phones undocumented: measure; no collision or shadow on skyline parts | docs (Atmosphere properties), own |
| 5 | **Per-zone colour grade.** ColorCorrection tint and a small Bloom (tight radius), Ambient and OutdoorAmbient tints, one accent colour per zone | The zones already have palettes; the lighting is the same everywhere. A warm Sand tint and a cold Ice tint change the whole frame with zero parts | n/a | Medium: Bloom and ColorCorrection mobile cost not documented: measure; gate bloom behind the existing FxQuality | docs (effects), devforum (tight bloom reads better) |
| 6 | **Sway.** Extend the M5 `HFB_Sway` module from banner cloths to canopy meshes, wall-top toppers, flags and vines: small angle (5 degrees), 15 Hz, only within about 120 studs, off at FxQuality 0 | The cheapest "life": nothing moves on the map today. Also use `GlobalWind` so any smoke and dust drift the same way | keeps (it only rotates parts) | Low if distance-gated; the community WindShake module reports its own `RenderDistance` default 150; we write our own | docs (GlobalWind applies to grass, clouds, particles only), devforum (WindShake claims, one machine) |
| 7 | **Moving landmarks.** Windmill sails turn (the M5 spec has them static), the ship's flag waves, the lighthouse lamp pulses, the forge chimney smokes, the volcano core glows | Each zone gets one thing in the distance that moves, which the eye finds from the gate. Rotate 4 sail parts as one model on the client, within a distance gate | keeps | Low: a handful of parts updated at 15 Hz; one smoke emitter | docs (particles), own |
| 8 | **Slow ambient particles.** One emitter per zone, low rate: pollen and petals (Meadow), dust and heat shimmer (Sand), sea spray and gulls' dust (Pirate), snow (Ice), embers (Lava), star motes (Space) | Fills the air with micro-motion (the Roblox tutorial's advice: keep speed slow). Hold under 100/s, short life, `Enabled = false` outside a range | n/a | Low to medium: docs say particles do not batch and cap 100/s on mobile; keep to one emitter per area, small | docs (rate cap, micro motion), devforum (particles are the main lever) |
| 9 | **Critters on client loops.** 6 to 10 voxel birds, butterflies, crabs, fish, bats per zone made from 3 to 5 boxes each, moving on a client tween or CFrame path outside the roam area | The only "life" players recognise as life. Keep them off the lane and away from boss paths; do not use particle sprites for birds (they clip and look wrong from some angles) | keeps (voxel) | Low to medium: distance-gate and cap the total; no physics | devforum (birds as particles look wrong), own |
| 10 | **Ground that is not a checker.** Keep the two-tone checker, then lay big irregular patches (grass, worn path, sand drift) as flat parts or a Texture, add flat detail (tufts, cracks, flower beds, pebble paths), and irregular stones along the kerb instead of a ruler-straight strip | Floors are 87 x 100 studs of flat checker in the hub and two flats in Zone 1. This is the quietest, largest area of "no life" | keeps (flat boxes and kerb stones); Texture/Decal mixes (verify studs under it) | Low: flat parts, no collision, no shadow; Texture streams automatically; keep textures under 256 | docs (Texture vs Decal, streaming), own |
| 11 | **Surfaces that flow.** Water, lava, ice and slime as a Part with a scrolling Texture (tween `OffsetStudsU/V`), a slight bob, foam edge boxes, Neon glow for lava | The Pirate harbour water and the Lava zone become the most animated areas without Terrain water (the game builds stud water today). Keep the shore and walls studded | mixes | Low: one tween per surface, distance-gated | docs (Texture offsets can be tweened) |
| 12 | **Wall tops and faces that vary, still studded.** Uneven cap heights, overgrowth and vines hanging over the lip, inset windows, a second colour band, trees growing out of the cliff, a few doors and plaques at the base | Honours "I like the tall walls and style": same studs and bricks, but the 2,000 studs of wall stop repeating. Move variety to the top edge and the lip, where the player sees the silhouette | keeps | Low: boxes without shadow or collision; the M5 band, niche and hanger rules already control the count | docs (set dressing, silhouette), own |

Lights: the M5 rule (no PointLight, SurfaceLight, SpotLight; glow by Neon cubes) holds. Docs say shadows are off below graphics level 4 and
point lights are the costliest (devforum). Only add a light if the manager asks and a phone test passes.

## Parts budget
M5 left about 890 to 900 parts a zone against a plan limit of 1,000. Items 1, 2 and 12 reduce counts (a mesh replaces 6 to 8 boxes).
Items 6 to 9 and 11 add scripts, not parts. Items 3 and 10 are in the budget only if trees and props are swapped one for one. The art
director's pass should write the replacements as a table: old recipe (S1 to S8, T1 to T4, heroes, toppers) to new kit piece or new recipe.

## Recommended pipeline: concept, then build
1. **Pick the views (art-director, 30 minutes).** Four per zone: the gate looking in, the lane from the middle, the shoulder close-up, the
   landmark. Plus three for the hub: the gate view, the ring and lawn, the track toward the zone gate. Capture each from Studio at a fixed
   camera as a lab screenshot (main session, behind the queue), so the layout in the mockup is the real layout.
2. **Mockups (art-director with Higgsfield, in FigCraft).** Default method from the manager's memory: lab screenshot, then Higgsfield improves
   it (image to image) to add the smooth shapes, the light, the depth and the life, keeping the camera and the layout. The manager
   generates on the site by default; agents generate only small images or when told. One board per zone in FigCraft with the 4 views
   side by side and a short list of "what is new" per view. Export PNGs; show the manager the files. **Review point A: the manager approves
   or marks up each zone's board.** Nothing is built before this. Open the `.figcraft` in the app after making them.
3. **Break the mockup into a shape list (art-director, builder).** For each element in the approved image, choose the cheapest way: native
   part recipe (techniques 2, 3, 10, 12), a mesh from the kit (1), a script (6 to 9, 11), or lighting (4, 5). Write it as a recipe table in
   the M5 style (`[a0..a1, y0..y1, d0..d1] role`) so the build is repeatable from a script, with colours from `Skins/` roles.
4. **Kit (modeler-3d, headless Blender).** Scripted low-poly kit, one `.fbx` per piece or one file of up to about 200 objects, then import and
   reuse by MeshId. Triangle budget: a few hundred each (docs cap: 20,000), one material, one UV set, texture 256 or flat colour (docs:
   keep minor images under 256x256). Check scale against the avatar. Image-to-3D services are not needed and the project rule says no
   Higgsfield 3D. Uploads go under the group; the manager must approve the new asset list first (the pack's approved list does not cover
   these meshes).
5. **Pilot one zone (builder, scripter, animator-vfx, lighting-specialist).** Zone 1 plus the hub gate view. Build scripts rerunnable on an
   empty place (project rule: nothing hand-built). Take the same four screenshots the mockup used and put them next to the mockups.
   Measure: part count, draw calls (Shift+F2), device emulator on a phone profile, frame time near the Sway and particle gates.
   **Review point B: the manager playtests the pilot** (their eyes decide "lively"; agents can compare to the mockup, not judge fun).
6. **Roll out zone by zone** with the same recipe tables; **review point C** per zone as a screenshot set, then a full playtest.
   Look pass by the art-director against `style-guide.md`; Feel pass (sounds and motion) by the audio-specialist and animator-vfx.

## Experiments worth one hour each (before the pilot)
- Studs on Wedge and CornerWedge faces, and on a Part that carries a Texture or Decal.
- Assistant `/generate_mesh` or `/generate_procedural_model` for one canopy: compare to the Blender kit (style fit, triangle count, time).
  Output ownership is not stated in the docs; use only inside the game and read the terms once (see digest, section 5).
- Atmosphere and Bloom cost on a phone profile: frame time with and without, behind `FxQuality`.

## What to learn from roautomation.dev, and what not to
The site (marketing only, no independent evidence) offers a subscription with 15 agents, a "Playbook" of knowledge, a library of ready
assets and world packs, 3D models built in Blender, and a Studio link. Its guides do not cover environment building; none of its
pages showed a method for making a map look better. It is the same shape of thing as this repo. What is worth copying for free:
a kit of reusable pieces and an approval step with pictures. What would need the manager: buying a plan ($29 to $69 a month) or
asset packs, or installing anything.

## Needs the manager's decision
1. May smooth shapes (rounded canopies, wedge hills) mix into the stud look, with studs kept on walls, floors, kerbs and UI?
2. Credits for Higgsfield mockup images (small; manager generates by default, or approves the agents doing it).
3. Uploading a new set of kit meshes to the group (not in the approved asset list).
4. Not buying roautomation.dev for now: confirm.
5. Allowing the Assistant mesh-generation experiment, inside the game only.
6. Whether any light objects may return (M5 bans them).
