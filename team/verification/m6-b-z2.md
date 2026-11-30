# M6-B-Z2: zone 2 Sand Blocks redecorated, direction A (builder-m6z2, 2026-11-30)

Spec: `requirements/m6-map-build-spec.md` 3.4 (shared recipe) and 3.6 (zone 2: palm oasis and striped tent camp). **There is no zone 2 board** in `m6-map-mockups/` (boards 1 to 6 are hub, plot, zone 1, zone 3, zone 5, skyline; the spec says zone 2 is "derived from A's rules"), so "matches the board" means the 3.6 recipe plus the zone 1 look. Method and file shape as `m6-b-z1.md`: re-runnable `studio/BuildZone2.lua` (runs after `BuildZones.lua`), role names in `Skins/*/Dressing.lua` `zone2`, check `studio/checks/WorldZ2.lua`. Studio run with the `studio` lock held (`builder-m6z2`, released); place not saved, nothing committed. Layout untouched. Zone 2 is even: bay (pyramid) on the RIGHT wall, twin obelisks on the left.

## Counts
| | Before (M5) | After |
|---|---|---|
| Zone 2 Region parts | 698 | **682** (budget 720; Dress 155) |
| Kit meshes | 0 | 141: Arch 1, Awning_Round 2, Blob_A 7, Bunting_Run 14, Cactus 13, Cloth_Banner 10, Critter_Bird 4, Critter_Butterfly 2, Flower_Heads 20, Frond_Fan 7, Hill_Mound 12, Rock_A 11, Rock_B 3, Trunk_Curve 7, Tuft 28. No Blob_B, Vine_Hang, Tyre, Boat |
| Triangles | | kit **40,497** as modelled (<= 65,000); with boxes and round parts **47,601** (<= 80,000). Flower_Heads 20 (zone 1: 23), Blob pieces 7 (zone 1: 34) |
| Tagged movers | 0 | Sway 31 (logical 31 of 45), Path 6 (hop 2, flutter 2, circle 2), Flow 1, Emit 1 (dust, Rate 6), Light 4 (built off), Spin 0; Neon 9 |
| Removed | Props, toppers, hangers, 20 scatter plates, niche item boxes, 36 mountain boxes, gate crown boxes | Pilaster rule: 8 moved, 0 dropped |

## Runs (Studio, 2026-11-30, edit mode then one play session)
| Run | Result |
|---|---|
| sync | 188 files |
| `BuildZone2.lua` | **PASS, 0 failed** first time: Region 682, KITFLAT 6 plates, ZFIGHT 0 pairs over 7,084 boxes |
| `checks/WorldZ2.lua` | **18 rows, 18 PASS, 0 FAIL** (one FAIL on the first run, two pots standing 0.2 into the roam edge: moved) |
| `checks/World.lua` | **39/0** (needed `BuildBags` + `SetStreamingModes` re-run first: hub rebuilt by the zone 1 agent had left 2 FAIL rows, not zone 2's) |
| `checks/HazardWay.lua` | **32/0** |
| `checks/WorldZ1.lua` | **20/0** (stays) |
| Real play, `AmbientProbe` (`z2` run added to the repo file; 8 s window in my installed copy), `HFB_SaveOff` + AgentGuard armed, manager's profile never loaded | `amb_z2` **5/5 ok**: `z2_tracked` 203 tracked, 0 refused; `z2_moves` 3/3 moved (only 3 tagged pieces within 45 studs of the camera, 40 studs past the gate), max 0.63 studs, 480 frames; cost avg <= 0.070 ms, peak 0.34; lights max 4 on of 23; emitters follow range. `amb_hub` 5/5, `amb_z1` 5/5, `amb_red` 2/2 |
| Repo scans | check_guard 0, check_skin 0 hits, check_streaming 0, check_labels 0 problems, check_nosteal 0 hits; check_assets 3 missing (`Dressing.lua:51`, the kit_c mesh ids 124564380826308, 108045512172656 not in `assets.md`: not this task's) |
End state: Workspace attributes `HussForBosses` only; the probe removed from StarterPlayerScripts; not run: `ZoneWalk`, Zones/Roam play checks (no collider added to the lane or roam area; `WorldZ2` checks by geometry), check_analytics.

## What was built (zone 2)
Shoulder clusters as zone 1's plan, bay side right: G1 x4 (palm TREE-L + cactus TREE-S + Blob_A bush + flower + tufts), G2 x3 (rocks), G3 (crates, barrel, lamp post and lantern with light), G4 (fence, flowers, perched bird), **SA palm oasis** (water disc 10 across, flows; two palms leaning apart; reeds; pebbles; right wall u 62), **SB tent camp** (striped round awning from two Awning_Round, posts, three pots, rug, cactus, lantern with light; left wall u 96); sandstone Arch (left u 121) and three dunes; 7 teal/brick pennant swags; 4 window panes and sills; banners (Cloth_Banner, pop and cream) over the lip, 4 a wall; cactus and rock wall tops with sand mounds; throat tops (cactus + banner each wall); gate into zone 2 (rock crowns, bracket and swaying lantern each tower, light); mountains as Hill_Mound with a 15 x 27 x 9 cactus on row 2; 3 flower drifts (3 flowers each), 12 tufts, worn trail on the left; life: 2 butterflies, 2 circling birds over the pyramid, a bird on the obelisk pedestal, a palm in the bay beside the pyramid, dust.

## TEAM CALLs (to `decisions.md` by the orchestrator, or as written there)
- **M6-BZ2-1** Zone 2 `lamp` role changed `#FFE9A8` -> `#FFB63D` (pale yellow Neon renders white; as zone 1). Only `Dressing.fill.zones[2].lamp`; the stub keeps its greys; zone 3 still pale.
- **M6-BZ2-2** Tent posts run to Y 9.5 (spec 7) so they reach the half-barrel awning's underside (its apex is 3 above the Y 7 base). Palm trunk 2 wide on the planter (spec 2.5); fronds turned in 90s so the roam check's box matches the radial leaves; palms in the oasis lean apart (spec's turn would lean them together).
- **M6-BZ2-3** Arch at d 3.2..6 (no pilaster rule needed; spec d 1..4 would be dropped by the u 114..118 pilaster) with legs sunk to the floor; dunes 14 x 2.5 x 5 at d 0..5 with no pilaster rule (spec d 1..7 stands 3 into the roam); the u 121 dune is 3 deep and stays behind the arch.
- **M6-BZ2-4** Flower drifts of 3 flowers (spec 4) and no Blob_B / Vine_Hang: the costliest pieces; the lighter versions will swap by id.
- **M6-BZ2-5** Banners 4 a wall (cap 8 total as zone 1). Flower colours cycle pop, cream, terracotta; butterflies pop and terracotta (spec: pop). Gate lanterns at Y 14 per 3.4 i (the hub's are at 19).

## Files changed
`studio/BuildZone2.lua`, `studio/checks/WorldZ2.lua` (new), `studio/checks/AmbientProbe.client.lua` (a `z2` run before the Reduced-motion rows), `Skins/brickbrawl/Dressing.lua` (`zone2` roles; zone 2 `lamp`), `Skins/stub/init.lua` (same keys). Not touched: Ui/, Shared/Moves, BuildHub, BuildPlots, BuildZone1, zone 1's keys. Repo: the game repo.

## On-screen list for the orchestrator (UNVERIFIED until looked at; nothing here was seen on screen)
Edit mode, FieldOfView 70, phone 874 x 402 first, then 640 x 300. Gate of zone 2 at Z 436 (u = Z - 436), lane axis X 206, walls at X 160 and 252, bay and pyramid to the right (X > 252). All points are open air.
1. **The zone from the lane at u 45 looking down (both walls, palms and cacti, swags, banners, panes, flower drifts, the pyramid's side in the bay)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,9,481),Vector3.new(206,15,626))`
2. **Palm oasis (right wall, u 62..80)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,7,490),Vector3.new(242,3,508))`
3. **Tent camp (left wall, u 96..112)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,7,522),Vector3.new(164,5,540))`
4. **Sandstone arch and dune (left wall, u 113..129)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,8,540),Vector3.new(165,6,557))`
5. **Pyramid bay with its palm and the circling birds**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,16,520),Vector3.new(262,12,551))`
6. **Twin obelisks with the perched bird (over the left wall)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,30,570),Vector3.new(148,45,596))`
7. **Wall detail, bay-side wall (swags, banners, window panes, wall-top cactus and rocks)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,10,500),Vector3.new(250,18,540))`
8. **Gate into zone 2 from zone 1's end (rock crowns, lanterns)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,10,408),Vector3.new(206,22,438))`
9. **Hazard throat tops (cactus and banner each wall)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,9,444),Vector3.new(206,26,468))`
Check on screen: palm fronds sit on the trunk tops (the trunk leans along the wall: the crown is offset 1.25 studs on the lean side by assumption from the Blender script, confirm which way it leans), the oasis disc reads as water, awning stripes alternate cloth and white with no gaps or shimmer, posts reach the awning, the lantern under it glows warm amber, the arch stands on the floor in front of its dune, cacti arms spread along the wall (seen from the lane), banners hang flat 0.3+ off the wall, nothing stands on the lane, the roam lawn stays open, the bay palm is not mostly buried in the bay's side wall (it stands 1 stud from it: the 9 wide fan may clip; shrink or move if so), the 4 lanterns glow, no z-fighting. Play: butterflies flutter, birds circle over the pyramid and hop on the fence and the pedestal, the palms and swags sway, dust drifts; Reduced motion stops it all. Phone: frame time and draw calls at zone 2 mid (PERF).

## UNVERIFIED
Everything seen on screen (shapes, lean direction, the awning stripes, the bay palm clipping, board match: none exists); the 640 x 300 view; lights on a real phone (`LIGHTS_ON_TOUCH` stays false); `ZoneWalk`, Zones/Roam play checks; loaded parts and triangles on a phone.
