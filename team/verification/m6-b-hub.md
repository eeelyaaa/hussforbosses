# M6-B-HUB: the hub lobby, the plots and the hub gate, redecorated (builder, 2026-11-29)

Phase 1: the scripts are written; **nothing has run in Studio** (no lock taken, no sync). Every count below is arithmetic from the scripts, and every
row is UNVERIFIED until the wave gate runs it. The spec is `requirements/m6-map-build-spec.md` 3.1 to 3.3, 4, 5; the manager's words behind it are
"the general layout of the map is good, just the decorations of it aren't amazing. super blocky. no life" and "for direction do all A. feel free to
include some b extras a couple". **The layout is untouched**: walls, lane, kerbs, gates, towers, lintel, floor checker, terraces, stacks, plots' bag, pad,
plinth, crate, spots, cash pads, signs, driveway, spawn, blockers and the fence line, ring and glove bodies, track edges and paths.

## What changed (files)
| File | Change |
|---|---|
| `studio/BuildHub.lua` | H-1 to H-23 and the gate (3.3). Removed: stacked-plate trees, bushes, bush pairs, flowers, petal scatters, stall back / six awning slabs / three goods, bench legs, lamp base and cube, gantry pennants and lamp cubes, M5 tower crowns, M5 vines and cap trees. New groups in `Hub.Fill`: `Pond`, `DirtPaths`, `Bunting`, `Critters`, `Air`, `Mounds`, `Swags`. KITFLAT, light and Neon rows added. |
| `studio/BuildPlots.lua` | P-1 (68 rail segments -> 10 through-rails), P-2 (1 x 1 name board posts), P-3 to P-9 (17 parts a plot), H-17 (planter bush and flower mesh), rows for them, budget row 960. |
| `studio/lib/FillKit.lua` | The spec's helpers (additive only; the M5 recipes stay for the zone builders): `F.mesh`, `F.round`, `F.light`, `F.disc`, `F.plate`, `F.kitFlat`, `F.bunting` (N-6), `F.awning` (N-5), `F.sway`, `F.path`, `F.tagIt`, `F.kitStats`, `FK.KIT_TRIS`; the colour resolver takes `kit.shared.<key>` and a ready Color3; `F.box` takes `smooth`. Zone builders reuse these. |
| `src/ReplicatedStorage/Skins/brickbrawl/Dressing.lua` | `kit = { meshes (27 real group-owned ids), tex.ripple = 0, shared (10 colours) }`; zone 1 `leaf` #3F8A3F -> #3FA23F (brighter canopy green, direction A). |
| `src/ReplicatedStorage/Skins/stub/init.lua` | the same `kit` keys (stub Dressing lives in `init.lua`; there is no `stub/Dressing.lua`), ids 0, greys. |
| `team/assets.md` | the 27 mesh ids recorded (`check_assets` 0 missing). |
| `studio/checks/Plots8.lua` | (not on my row; the smallest patch) the plot's known tags and part names now list the M6 plot dressing (`HFB_AmbSway/Path/Light`, `Swing`, `GallowsAwning`, `Lantern`, `Dumbbell`, `Kettlebell`); without it the "unexpected tags or parts" row fails by design. |
| `studio/checks/WorldHub.lua` | rewritten: 25 rows (below). |
| `studio/checks/WorldHubProbe.client.lua` | new real-play client probe `hub_look` (kit replicated at the spawn and in the gate, lane rays clear, no collision, no GUI). |

No mesh id is in a build script: the helper clones `ServerStorage.KitScratch[piece]`, checks the template's `MeshId` contains the skin's id, and a missing
piece prints `KIT MISSING <name>` and fails the build. Placement is deterministic (ids, mod rules, no random): a rerun matches. Everything is anchored;
dressing has `CanCollide/CanQuery/CanTouch` off except the spec's list (trunks, `Rock_B`, barrels, crates, fences, posts, benches, lamp posts); `CastShadow`
only on the six lawn canopies (+ the M5 ring, glove, gantry, stall posts). No BillboardGui, SurfaceGui or text on any dressing part. Lights are built
`Enabled = false`, `Shadows = false`, range 12, brightness 0.8 (hub 10: 8 lamp posts + 2 gantry lanterns; plots 1 each).

## Run order (Studio MCP, edit mode, `studio` lock held, sync server up: `python tools/devsync.py`)
1. Sync `src/` (`require(game.ServerStorage.DevSync:Clone())()`), so the place carries `Dressing.kit` and `FillKit`. Confirm `ServerStorage.KitScratch` has the 27 MeshParts.
2. `run("BuildHub.lua")`. Expect **25 `BuildHub: PASS` rows, 0 FAIL**, the last line `... PASS, 0 failed, N parts in Workspace.Hub`, N about 2,350 (<= 2,450 - 32). It prints `kit instances ... tags ...` and `H-21 swag bay ... dropped` only if a swag is covered.
3. `run("BuildPlots.lua")`. Expect **30 `BuildPlots: PASS` rows, 0 FAIL** (8 + 8 per-plot rows, 2 new M6 rows, ZFIGHT, parts <= 960), `plots ~944`.
4. `run("checks/Plots8.lua")`: unchanged row count, all PASS (the known-lists patch). `run("checks/HubMeasure.lua")` is play mode (below).
5. `run("checks/WorldHub.lua")`. Expect **25 rows: 23 PASS and the two `BUDGET` triangle rows FAIL** (see "Findings"), the rest PASS: parts, groups, scenery, gate, kit pieces by recipe, plot kit pieces, hub tags, tagged moving pieces <= 75, fish turn, plot tags, Neon 12 / lights 10 / no GUI, plots GUI, track and footpaths, fence boxes, plot aisle, collision and shadow, no-collide groups, KITFLAT 10 plates, loaded parts <= 6,000, stud audit, ZFIGHT 0.
6. Play mode (`run_script_in_play_mode`, three calls as before): `HubMeasure.lua` with `PADS = {1,2,3}`, `{4,5,6}`, `{7,8}`: **the walk times equal the M5 ones** (nothing blocks; the through-rails sit on the same fence line and the same blockers). Jump tests as M5 (`m5-gate-run.md`).
7. Real-play probe: install `checks/WorldHubProbe.client.lua` as `StarterPlayerScripts.HFB_HubProbe` (guard line stripped), play, `workspace:SetAttribute("HubProbe","run")`; expect `hub_look` rows `spawn_kit` (>= 40), `spawn_collide` 0, `spawn_gui` 0, `lane` 0 hits, `gate_kit` (>= 25), `gate_collide` 0, `gate_gui` 0, all ok. Also `AmbientProbe` `amb_hub` (the hub now has tagged pieces). Remove the probe after.
8. Save the place only on the manager's say (the build is re-runnable from an empty place).

## The part arithmetic (budget 4.1, expected, not measured)
- Hub dressing by group, new: scenery 42, ring 20, glove 9, gantry 11, stalls 44, benches 24, lamps 24, lawns 30, gym 8, flowers 30, pond 13, dirt paths 6, lamp bunting 16,
  critters 8, air 2, edges 17, band 36, vines about 16 (max 22), cap trees about 32 (max 34), mounds 8, swags 16, gate +6, planters 32 = about 450 against 659 today
  (spec: 466 at its caps). Hub folder 2,590 - 659 + 450 = **about 2,380** (budget 2,450).
- Plots: 1,272 - 58 + 17 x 8 -> **about 944** (budget 960).
- Hub gate view (radius 448): 6,142 - 209 (hub) - 328 (plots) = **about 5,605 from B-HUB alone**; with the review line (-78), zones (-90) and skyline (-55) from the other rows the spec's **about 5,400**. The row `loaded parts at the hub gate view <= 6,000` passes now; the 5,700 target needs those other levers. PERF-H measures.
- Kit meshes: hub about 213 (canopies 12, bushes 16, flowers 44, rocks 18, tyres 3, pond 9, bunting 38, awnings 8, critters 8, vines about 16, cap-tree canopies about 16, mounds 8, crowns 2, planters 16; cap 250; the BuildHub log line `kit instances N` has the exact figure), plots 9 a plot (SwingCanopy, FenceBush, Tyre, 2 Awning_Round, FenceFlowers, 2 Bunting_Run, FenceBird) + 2 planter meshes a plot in the hub. Tagged moving pieces in the hub: about 64 logical (cap 75), lights 10, emitters 2 (summed Rate 10).

## Findings the orchestrator must decide (nothing was reshaped quietly)
1. **Triangle budgets cannot hold with the kit as modelled.** The spec's caps sum to 2,500 triangles for one of each piece; KIT-1b modelled 10,033. The hub's repeated pieces
   are the expensive ones: `Flower_Heads` 680 x 44 (+8 planters) = 30k, canopies and bushes `Blob_A/B` about 680 x 70 = 48k, `Vine_Hang` 522 x 16, `Bunting_Run` 218 x 38,
   `Awning_Round` 840 x 8. My estimate: hub kit about 98k (+11k planters) against the spec's 26k, plots 4.6k a plot (36.7k in all) against 1.2k, so the hub gate view is about
   145k kit triangles against the spec's 35k (and 300k in view). Rows `BUDGET hub kit triangles` and `BUDGET plot kit triangles` in `WorldHub` will FAIL with the real numbers.
   Levers, in order: a KIT-1c pass to the spec caps on the repeated pieces (Flower_Heads 96, Blob_A/B 120/160, Vine_Hang 64, Bunting_Run 40, Awning_Round 96: the hub falls to about 26k); then
   the spec's own lever (H-5 kerb beds every second one, -7.5k). PERF-H decides from the phone profile. The build uses the pieces as imported.
2. Spec points I could not follow literally (each logged as a TEAM CALL in `decisions.md`):
   - **H-21 swags**: bay 1 (centre X 48) lies behind terrace tier 2 (top Y 20, the swag hangs Y 16..19), so bay 2 stands in (bays 2, 3, 5, 7); the build prints and drops a covered bay.
   - **Flat-card clearance (5.1)**: swag rope at d 1.5 (spec 1.3) and the plot fence bunting at local y -1.5 (spec -1.3), so a flat card stays 0.3 off the proud block cells and the post faces.
   - **H-16 lamp-span bunting hangs Y 6.7..10 over the two side footpaths** (the spans run along Z at the lamp posts' X, which the paths cross). Rule 5.2 says nothing with height in a footpath; the row tests below Y 6.5 (avatar height). Non-colliding, above heads; the spec's own placement.
   - **H-22 butterflies** next to the track flutter in a 3-stud radius (the spec's 6 would drift over the lane).
   - **Fish**: placed turned 90 degrees (`m6-kit1b-meshes.md`); if `Ambient.lua` re-poses it with `lookAt` the turn is lost: AMB-1 should confirm at the gate.
   - **Spec 3.2 P-3** canopy at local (4, 15) overhangs the left fence by 1.5 studs (the spec allows foliage overhang).
   - The spec writes "Skins/stub/Dressing.lua"; the stub's Dressing is inside `stub/init.lua`: the keys went there.
3. `kit.tex.ripple` is 0 (not uploaded): the pond's water carries `HFB_AmbFlow` but has no `Flow` texture, so it only bobs; the build adds the texture when the id is set. The petals use `Effects.square` (still "" in the skin: an empty-texture emitter, as BossFx does until the upload).
4. Leaf green: zone 1's `leaf` raised to #3FA23F (brighter, to the direction-A canopies). Zone builders read the same role.

## On-screen list for the orchestrator (UNVERIFIED; phone 874 x 402 first, then 640 x 300, FieldOfView 70, beside `m6-map-mockups/board-1-hub.png` A and `board-2-plot.png` A)
1. Hub from the gate: round canopies on trunks (three sizes), pond with lily pads and rim rocks, flower beds on both kerbs, striped round awnings on the four stalls, bunting on the gantry and the lamp spans, lamp balls glowing, worn dirt paths, wall-top trees and mounds, vines over the lip, bunting swags on the back wall. Nothing floats, nothing sinks through the floor, no z-fighting shimmer, nothing blocks the lane.
2. Mesh orientation: the awnings scalloped edge faces the customer side (-Z), the flower patches and bushes sit flat on the ground, the swing tyre stands on its edge in the plot, the gantry buntings hang under the beam.
3. A plot: through-rails run through the posts on the same fence line, the name board posts are slim, corner tree with the tyre swing, bunting on the front fence, awning on the gallows, lantern on the post; the aisle, spots, cash pads and the spawn-to-crate way are clear.
4. Motion (AMB-1 running): canopies sway, bunting sways, birds hop and circle, butterflies flutter, the fish jumps, the swing swings, petals fall; Reduced motion stops it all.
5. Phone: frame time and draw calls at the hub gate (PERF-H), shadow calls <= 120 (six canopies), triangles in view.

## UNVERIFIED
Everything: no Luau parser here (block balance re-read by script: opens equal ends in all edited files; every edited file re-read against `git diff`), no Studio run. In particular the mesh `Size`
-> scale behaviour (the pieces are assumed to import at their box size), `DoubleSided` (a `pcall` sets it; the row reads it back), the `CollisionFidelity = Box` on `Rock_B`, the facing of the awning's
scalloped edge and the bunting's flags, whether `ParticleEmitter` volumes of 70 x 1 x 90 look right, and every number in the budget section.
