# M6-B-Z4: zone 4 Ice Blocks redecorated, direction A (builder-m6z34, 2026-11-30)

Spec: `requirements/m6-map-build-spec.md` 3.4 and 3.6 (zone 4: igloo camp and ice arch over a frozen pond). There is **no zone 4 board** (boards are hub, plot, zone 1, zone 3, zone 5, skyline), so "matches the board" means the 3.6 recipe plus the zone 1 to 3 look. Method and file shape as `m6-b-z2.md`: re-runnable `studio/BuildZone4.lua` (after `BuildZones.lua`), roles in `Skins/*/Dressing.lua` `zone4`, check `studio/checks/WorldZ4.lua`. Studio run with the `studio` lock held (released); place not saved, nothing committed. Layout untouched. Zone 4 is even: the bay (snow fort) on the RIGHT wall, the ice spire (hero B) behind the left. Gate Z of zone 4 = 836 (u = Z - 836), lane axis X 206, walls X 160 and 252.

## Counts
| | Before (M5) | After |
|---|---|---|
| Zone 4 Region parts | 687 | **663** (budget 720; Dress 145 of them) |
| Kit meshes | 0 | 133: Arch 1, Blob_A 14, Blob_B 1, Bunting_Run 14, Cone_Tier 26, Critter_Bird 5, Critter_Fish 1, Crystal 25, Hill_Mound 10, Rock_A 5, Rock_B 3, Tuft 24, Vine_Hang 4 |
| Triangles | | kit **36,656** as modelled (<= 65,000); with boxes and round parts under 80,000 (the `WorldZ4` budget row passes) |
| Tagged movers | 0 | Sway 27, Path 6 (circle 2, hop 3, jump 1: the fish), Emit 1 (snow, Rate 8), Light 4 (built off); Neon 4 built |
| Removed | Props, toppers, hangers, 20 scatter plates, niche items, 36 mountain boxes, gate crown boxes, the spire's four shard boxes | cube clusters cut as zone 3 (G3 stack, G4 short fence) |
Loaded parts in real play at zone 4 mid (u 100, teleported, 15 s): **4,796** (Hub and Plots no longer loaded; ReviewLine 182, Skyline 139, HFB_Audio 70, HFB_ClientFx 53, Zones 4,308): under the 6,000 line. (Zone 3's line is in `m6-b-z3.md`.)

## Runs (Studio, 2026-11-30, edit mode then play)
| Run | Result |
|---|---|
| sync | 188 files |
| `BuildZone4.lua` | **PASS, 0 failed** on the second run (first: 1 ZFIGHT, the pine trunk's face against a niche shell cell: trunk made 1.7 wide): Region 663, KITFLAT 6 plates, ZFIGHT 0 pairs over 6,809 boxes |
| `checks/WorldZ4.lua` | **19 rows, 19 PASS, 0 FAIL** (fixed on the way: cones and snow turned at an angle overhanging the roam edge, spire crystals' shadow flag, Vine_Hang minimum) |
| `BuildBags.lua`, `SetStreamingModes.lua`, `checks/World.lua` | PASS, PASS, **39/0** |
| `checks/HazardWay.lua` | **32/0** |
| `checks/WorldZ1.lua` / `WorldZ2.lua` / `WorldZ3.lua` | **20/0**, **18/0**, **20/0** (stay) |
| Real play, `AmbientProbe` (`z4` run added; 8 s windows in my installed copy), `HFB_SaveOff` + AgentGuard armed, manager's profile never loaded | `amb_z4` **5/5 ok**: 190 tracked, 0 refused; 3/3 near pieces moved (maxExc 0.66, 481 frames); cost avg <= 0.064 ms, peak 0.33; lights max 4 on of 19; emitters follow range. `amb_hub`, `amb_z1`, `amb_z2`, `amb_red` ok |
| Repo scans | check_guard 0, check_skin 0 hits, check_streaming 0, check_labels 0 problems, check_nosteal 0 hits, check_assets 0 missing |
End state: Workspace attributes `HussForBosses` only; probes removed. Not run: `ZoneWalk`, Zones/Roam play checks, check_analytics.

## What was built
Pines: `Cone_Tier` with a snow tip as TREE-L (on a short trunk), a plain cone as TREE-S; clusters G1 x5 (pines, snow bush, ice crystal, tufts), G2 x3 (rocks), G3 (crates, barrel, lamp post and lantern with light), G4 (short fence); **SA igloo camp** (bay side u 62: the `Blob_A` dome half in the wall, door, lantern with light, a three-box sled with a bird, a snow drift, an ice crystal); **SB ice arch over a frozen pond** (left u 96: `Arch` in translucent ice, three crystals, the pond disc with a fishing hole and a fish that leaps nose-first, two rim rocks, a bird on the arch's top); 7 pennant swags, 4 window panes and sills, icicle drapes over the lip (`Vine_Hang`, translucent), wall-top pines and snow caps with mounds, throat tops, mountains as `Hill_Mound` with a big pine on row 2, 3 ice-crystal drifts, 12 tufts, worn trail; gate with snow caps and two lanterns with light; **ice spire:** the four shard boxes become `Crystal` 14 x 40 x 12 and 8 x 24 x 8 on the pedestal (top 74 kept, the pink tip stays); two birds circle over the fort, one on a wall-top snow bush; snow falls over the room.

## TEAM CALLs (to `decisions.md` by the orchestrator)
- **M6-BZ4-1** Floor ice crystals (FLOWER slot, drifts) are 1.5 tall (spec 2.5): the roam area's ground-cover limit; the ones on the planter keep 2.5. Cones are not turned (a rotated footprint overhung the roam edge by more than 2).
- **M6-BZ4-2** Cube clusters cut as zone 3 (M6-BZ3-2); TREE-S cones and the zone's wall-top fronds do not all sway (mover cap 45: 27 here).
- **M6-BZ4-3** Igloo dome 8.5 x 5.5 x 8 at d 1.5, base Y 0.6 (rim 2 over the roam edge, 0.3 above the floor); door 1.6 proud of the shoulder at 3.5 tall (within the foliage limit).
- **M6-BZ4-4** Zone 4 `lamp` role changed `#BFE9FF` -> `#FFB63D` (pale blue Neon renders white): the lanterns, window panes and the fort's lamp are warm amber against the ice. The frozen pond is `x1` (ice blue, Transparency 0.2), not `floorC` (spec), so it reads against the floor; the trail uses `kit.shared.dirtPath` as zones 1 and 2.

## Files changed
As `m6-b-z3.md` (one shared list). Repo: the game repo.

## On-screen list for the orchestrator (UNVERIFIED until looked at; nothing here was seen on screen)
Edit mode, FieldOfView 70, phone 874 x 402 first, then 640 x 300. All points are open air. Zone 4: gate at Z 836, fort bay RIGHT (X > 252), spire behind the LEFT (X 146).
1. **The zone down the lane from its entry (u 45)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,9,881),Vector3.new(206,15,1026))`
2. **The gate from zone 3's end (snow caps, lanterns)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,10,808),Vector3.new(206,22,838))`
3. **Igloo camp (right wall, u 62..80)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,7,888),Vector3.new(248,4,906))`
4. **Ice arch over the frozen pond (left wall, u 96..112)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,8,926),Vector3.new(165,6,940))`
5. **Snow fort bay with the circling birds**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,16,921),Vector3.new(262,12,951))`
6. **Ice spire (over the left wall)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,30,971),Vector3.new(146,45,996))`
7. **Wall detail, bay-side wall (swags, panes, icicle drapes, wall-top pines)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,10,900),Vector3.new(250,18,940))`
8. **Hazard throat tops (pine and icicles each wall)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,9,844),Vector3.new(206,26,868))`
Check on screen: translucent crystals and the arch read as ice (no odd sorting where two overlap), the dome reads as an igloo with its door and warm lantern, the sled and its bird, the pond disc and the dark fishing hole, the fish leaps nose-first and vanishes between jumps, the spire's crystals stand on the pedestal with the pink tip at the top, cones do not look cut by the roam edge, icicles hang flat off the wall, no z-fighting; nothing stands on the lane or in the roam lawn. Play: snow falls, swags and some pines sway, birds hop and circle; Reduced motion stops it all. Phone: frame time and draw calls at zone 4 mid (PERF).

## UNVERIFIED
Everything seen on screen (shapes, translucency, the spire's read, the arch and crystal fit, board match: none exists); the 640 x 300 view; lights on a real phone; `ZoneWalk` and Zones/Roam play checks; loaded parts on a phone.
