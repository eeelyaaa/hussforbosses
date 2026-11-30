# M6-B-Z1: zone 1 Brick Meadow redecorated, direction A (builder-m6z1, 2026-11-30)

Spec: `requirements/m6-map-build-spec.md` 3.4 and 3.5, board `m6-map-mockups/board-3-zone1.png` A. Method as `m6-b-hub.md`: a re-runnable `studio/BuildZone1.lua`
(runs after `BuildZones.lua`, clears what it made and the M5 fill it replaces), role names in `Skins/*/Dressing.lua` `zone1`, a check `studio/checks/WorldZ1.lua`.
Studio run with the `studio` lock held (edit mode, then one play session); place not saved, nothing committed. Layout untouched.

## Counts
| | Before (M5) | After |
|---|---|---|
| Zone 1 Region parts | 653 | **643** (budget 720; Dress 170 of them) |
| Kit meshes | 0 | 139: Blob_A 17, Blob_B 17, Flower_Heads 23, Tuft 30, Vine_Hang 13, Bunting_Run 14, Hill_Mound 9, Rock_A 5, Rock_B 4, Critter_Bird 4, Critter_Butterfly 2, Critter_Fish 1 |
| Triangles | | kit 59,951 as modelled; with boxes and round parts 66,695 |
| Tagged movers | 0 | Sway 47, Path 7 (hop 2, circle 2, flutter 2, jump 1), Flow 1, Emit 1, Spin 1 (Sails); logical 44 of 45; lights built 1 (G3 lantern, off); Neon 6 |
| Removed | Props ~100, toppers, hangers, 20 scatter plates, niche items, 36 mountain boxes, oak boxes, rotor boxes | clusters (G1 x5, G2 x3, G3, G4, SA, SB), 3 ledges, 7 swags, 4 niche panes, 8 vines, 9 wall tops + 5 mounds, throat tops, 6 hill mounds + 2 big trees, 3 flower drifts, 11 tufts, 4 trail plates, 6 critters, petals, Sails, oak blobs |
The Region fell by only 10 parts because the part-heavy M5 content (about 250) was replaced by about 240 new parts; the budget row (720) passes with 77 spare. The A5 finding
(zones over 6,000 loaded) is for the performance agent: zone 1 now has meshes in place of cube clusters, and the trees, canopies, vines and bunting are single parts each.

**Proposed zone kit-triangle budget (for the performance agent to measure): zone dressing kit <= 65,000, zone total <= 80,000** (hub: 110,000 kit for a yard about 4x the area; the spec's 14k
per room is for the caps, the kit as modelled is about 4.2x them). `WorldZ1` carries the row (59,951 and 66,695 today).

## Runs (all in Studio, 2026-11-30)
| Run | Result |
|---|---|
| sync | 188 files |
| `BuildZone1.lua` | **PASS, 0 failed**: Region 643, KITFLAT 7 plates, ZFIGHT 0 pairs over 7,251 boxes (the first run found 10: sails overlapping, bed/ledge/trunk faces coplanar with wall cells; fixed) |
| `checks/WorldZ1.lua` | **20 rows, 20 PASS, 0 FAIL** |
| `checks/World.lua` | **39/0** (two patches in it, below) |
| `BuildHub.lua` + `BuildPlots.lua` + `BuildBags.lua` + `SetStreamingModes.lua` (hub rebuilt for the lantern colour) + `checks/WorldHub.lua` | WorldHub **25/0** |
| `checks/HazardWay.lua` | **32/0** (run with its prints captured) |
| `checks/Zones.lua`, `Roam.lua` | play-mode checks (they fail to load in edit mode as designed); layout and roam box untouched, no `HFB_RoamBlock` added: not re-run |
| Real play, `AmbientProbe` (window 8 s in my installed copy; the repo file is unchanged), `SaveOff` + `AgentGuard` armed | `amb_z1` **5/5 ok**: `z1_tracked` 166 tracked, 0 refused; **`z1_moves` 6/6 moved, max 3.81 studs, 481 frames**; cost avg <= 0.080 ms, peak 0.35; lights max 4 on of 19; emitters follow range. `amb_hub` 5/5, `amb_red` 2/2 ok |
| Repo scans | check_guard 0, check_skin 0 hits, check_streaming 0, check_labels 0 problems, check_nosteal 0, check_assets 0 missing |
End state: Workspace attributes `HussForBosses` only; the probe is removed from StarterPlayerScripts; lock released. Not run: `ZoneWalk` (no collider was added to the lane or the roam area; `WorldZ1` checks it by geometry),
check_analytics.

## What WorldZ1 checks (20 rows)
Region and attribute; parts <= 720; M5 fill gone; windmill tower kept, rotor boxes gone; kit pieces equal to the build's record (no drift); no M5 `HFB_Sway`; the tag contract (Sway, Path, Flow, Emit, Light, Spin, nothing
colliding or floating); moving pieces <= 45; the fish is an Atomic Model facing -Z with its mesh turned 90 (TEAM CALL M6-BH-3); the Sails (Atomic, 8 parts, no tip below Y 33 outside the bay's width); no kit mesh collides except Rock_B,
shadows only on the oak's two canopies, DoubleSided on all 59 thin pieces; nothing collides in swags, vines, tops, ground, life, ledges, mountains; the roam area (ground cover <= 1.7 tall, foliage overhang <= 2 below Y 14 and 8 above, nothing nearer than abs(v) 21,
flying critters excluded); the throat (nothing below Y 20, 3.6 proud) and the clear strips; Neon <= 40, 1 light, no GUI; lantern heads warm yellow (zone 1 and the hub); KITFLAT; triangles; stud audit; ZFIGHT.

## Lantern heads (hub too)
The lamp role of zone 1 was `#FFE9A8`: Neon of that pale yellow renders white. `Dressing.fill.zones[1].lamp` is now `#FFC23D` (one value; the hub's 8 lamp posts, 2 gantry and 2 gate lanterns and zone 1's lantern read it). The hub was rebuilt
(BuildHub, then BuildPlots for the planters, BuildBags, SetStreamingModes) and `WorldHub` and `World` pass. Zones 2 and 3 still have `#FFE9A8` for their builders. The stub keeps its greys.

## Files changed
`studio/BuildZone1.lua` (new), `studio/checks/WorldZ1.lua` (new), `Skins/brickbrawl/Dressing.lua` (`zone1` roles; zone 1 `lamp`), `Skins/stub/init.lua` (same keys), `studio/checks/World.lua` (two patches, not on the plan row: the zone 1 prop-count row accepts
a redecorated zone (`M6Dressed`), and the stud audit skips kit meshes and smooth plates as WorldHub does; without the second, Plots' kit meshes failed it already). Repo: the game repo `projects/huss-for-bosses`.

## TEAM CALLs (also in `decisions.md`)
- **M6-BZ1-1** Shoulder pieces stay inside d <= 4 where the spec's numbers stood into the roam area: Rock_B 4 (d) x 5 x 8, Rock_A 3.6 x 3 x 4, hay cart bed d 1.1..3.4 with wheels at d 3.7, bales d 1..4, TREE-S canopy 5.5 x 5 x 5 at d 3.25 (spec 7 x 5 x 6 at d 4.5 hangs 4 studs over the edge at Y 9..14, the rule allows 2). Mounds, trees, vines as the spec.
- **M6-BZ1-2** Pilaster rule: when +a does not clear within 5 studs, up to 8 studs toward -a before a drop (the standing hay bale, 7 studs from the pilaster). 8 pieces moved, 0 dropped.
- **M6-BZ1-3** Throat vines are 6 tall (Y 20..26): the spec's 12-tall vine would hang below Y 20 in the throat. Throat trunks sink 0.3 into the cap (their feet were coplanar with the merlons').
- **M6-BZ1-4** The worn trail uses `kit.shared.dirtPath` (the board's dirt), not `floorC` (a green: invisible on the lawn). Swags use d 1.5 (3.5 at a pilaster), as the hub. Ledge runs 0.5 in from each end and 0.5 into the wall (z-fighting with cell edges). Sails: the right sail sits below its arm and the left above, so no two sails overlap (the spec's four overlap in volume). Ledge and mountain canopies do not sway (the cap of 45 tagged movers). Swag spans over both window columns on both walls (u 50..62, 146..158) + u 82..94 both + u 115..127 right = 7.

## On-screen list for the orchestrator (UNVERIFIED until looked at; nothing here was seen on screen)
Edit mode, FieldOfView 70, phone 874 x 402 first, then 640 x 300. Paste in the command bar. All points are open air (lane axis X 206, above the kerbs; walls and clusters are 38 to 46 studs to the sides).
1. **Board 3 A, from the lane at u 45 looking down the zone** (both walls, canopies in two sizes, vines and swags, glowing windows, flower drifts and tufts on the lawn, windmill in the left bay far ahead):
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,9,281),Vector3.new(206,15,426))`
2. **Hay cart and left trees (bay side, u 62..80)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,8,292),Vector3.new(166,5,312))`
3. **Pond with reeds and mossy rocks (right wall, u 96..112)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,7,322),Vector3.new(238,1,340))`
4. **Windmill, the sails turn (two frames 2 s apart differ in play; in edit they are static)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,18,318),Vector3.new(152,44,351))`
5. **Great oak (right wall, behind the far end)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,12,372),Vector3.new(266,46,396))`
6. **Wall detail: pennant swags, windows, vines, planter ledges (right wall, u 40..130)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,10,300),Vector3.new(246,18,340))`
7. **Hazard throat tops (tree and vine on each throat wall)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,9,244),Vector3.new(206,26,268))`
Check on screen: canopies sit on trunks (no floating), the pond's disc reads as water with lily pads, the hay cart's wheels and bales read as round, flowers sit flat, striped no-shimmer bunting under the swag ropes, the lantern ball on G3's post (u 182..196, left wall) glows warm yellow, nothing stands on the lane, the bosses' roam lawn stays open,
the oak's blobs sit on the trunk, the sails clear both walls, no z-fighting shimmer. Play: the critters hop, circle and flutter; the fish leaps nose-first (the mesh's nose may be -X: if it leaps tail-first change the inner yaw 90 to 270 in `BuildZone1` SB and the hub's fish); the Reduced motion switch stops all of it.
Phone: frame time and draw calls at zone 1 mid (PERF), shadow calls (the oak adds 2 casters).

## UNVERIFIED
Everything seen on screen (shapes, orientation of the awning-less pieces, the fish's nose, the board match); the 640 x 300 view; lights on a real phone (`LIGHTS_ON_TOUCH` stays false); the hazard way in play (HazardWay rows pass in edit mode); `ZoneWalk` times; Zones / Roam play checks; loaded parts and triangles on a phone.
