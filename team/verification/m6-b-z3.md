# M6-B-Z3: zone 3 Pirate Plates redecorated, direction A (builder-m6z34, 2026-11-30)

Spec: `requirements/m6-map-build-spec.md` 3.4 and 3.7, board `m6-map-mockups/board-4-zone3.png` A, with B's cube skull panel (the manager's one named B extra for this zone). Method and file shape as `m6-b-z1.md` / `m6-b-z2.md`:
re-runnable `studio/BuildZone3.lua` (after `BuildZones.lua` and `BuildExtras.lua`), roles in `Skins/*/Dressing.lua` `zone3`, check `studio/checks/WorldZ3.lua`. Studio run with the `studio` lock held (`builder-m6z34`, released); place not saved, nothing committed. Layout untouched. Zone 3 is odd: the bay (brick ship, harbour) on the LEFT, the lighthouse behind the right wall. Gate Z of zone 3 = 636 (u = Z - 636), lane axis X 206, walls X 160 and 252.

## Counts
| | Before (M5) | After |
|---|---|---|
| Zone 3 Region parts | 707 | **696** (budget 740; Dress 153 of them) |
| Kit meshes | 0 | 146: Blob_B 7, Boat 1, Bunting_Run 14, Cloth_Banner 20, Critter_Bird 4, Critter_Crab 2, Dead_Tree 6, Flower_Heads 15, Frond_Fan 16, Hill_Mound 9, Rock_A 3, Rock_B 3, Rope_Swag 3, Skull_Panel 1, Trunk_Curve 16, Tuft 24, Tyre 2 |
| Triangles | | kit **42,917** as modelled (<= 65,000); with boxes and round parts **50,045** (<= 80,000) |
| Tagged movers | 0 | Sway 43, Path 6 (circle 2, hop 2, line 2), Flow 1 in the Region (+1 on the harbour water `Water_Z3`), Emit 1 (spray, Rate 5), Light 4 (built off), Flicker 1 (lamp room); logical movers 44 of 45; Neon 4 built |
| Removed | Props ~100, toppers, hangers, 20 scatter plates, niche items, 36 mountain boxes, gate crown boxes, the ship's 3 sail boxes and flag box | cube clusters cut: G3 stack 7 parts, G4 fence 2 posts + 1 rail, no pots or tufts beyond one a cluster |

**Loaded parts (the 7,055 that was reported).** The Region only fell 11 parts because 543 of its 696 parts are the layout (floor cells, walls, pilasters, towers, guards, hero bodies) that the rules leave untouched; the dressing is 153 parts. In real play, standing at zone 3 mid (u 100) with the character teleported there and 15 s to stream (`studio/checks/LoadedParts.client.lua`, new): **7,152 parts before zone 4's rebuild, 7,122 after** (so the cut moved it by about 30). What else is loaded there: Hub 2,006, Plots 1,016, ReviewLine 182, Skyline 139, HFB_Audio 59-63, Zones 3,623-3,647 (zones 1 to 5 within 448 studs; Z6 not loaded). The same probe at zone 4 mid reads **4,796** (Hub and Plots already streamed out). So the line at zone 3 is the hub and plots still being resident after the teleport (the walk in `m6-perf-h.md` saw them partly let go: 2,006 hub + 864 plots), not the dressing; the levers are the review line's removal (-182), the hub and plots stream-out, and the zones' own cells (PERF-F), none in this task's files. A walk (not a teleport) was not repeated.

## Runs (Studio, 2026-11-30, edit mode then play)
| Run | Result |
|---|---|
| sync | 188 files |
| `BuildZone3.lua` | **PASS, 0 failed** (first run died on a missing `flowers` role, fixed; the re-run clears its own gate parts): Region 696, KITFLAT 6 plates, ZFIGHT 0 pairs over 6,974 boxes |
| `checks/WorldZ3.lua` | **20 rows, 20 PASS, 0 FAIL** (fixed on the way: gate duplicates after the failed first run, 54 > 45 logical movers, roam rows for the boat, coral, barrels, throat palm width) |
| `BuildBags.lua`, `SetStreamingModes.lua`, then `checks/World.lua` | PASS, PASS, **39/0** |
| `checks/HazardWay.lua` | **32/0** |
| `checks/WorldZ1.lua` / `WorldZ2.lua` | **20/0**, **18/0** (stay) |
| Real play, `AmbientProbe` (`z3` run added to the repo file, 8 s windows in my installed copy), `HFB_SaveOff` + AgentGuard armed, the manager's profile never loaded | `amb_z3` **5/5 ok**: 253 tracked, 0 refused; 3/3 near pieces moved (only 3 tagged pieces within 45 studs of the camera 40 studs past the gate), maxExc 0.53, 481 frames; cost avg <= 0.077 ms, peak 0.33; lights max 4 on of 27; emitters follow range. `amb_hub`, `amb_z1`, `amb_z2`, `amb_red` ok |
| Repo scans | check_guard 0, check_skin 0 hits, check_streaming 0, check_labels 0 problems, check_nosteal 0 hits, check_assets 0 missing |
End state: Workspace attributes `HussForBosses` only; probes removed from StarterPlayerScripts. Not run: `ZoneWalk`, Zones/Roam play checks (nothing added to the lane or roam area; `WorldZ3` checks by geometry), check_analytics.

## What was built
Palms: `Trunk_Curve` + `Frond_Fan` as TREE-L and a small TREE-S; shoulder clusters G1 x5 (two palms, bush, shells or coral, tufts), G2 x3 (rocks), G3 (crates, barrel, lamp post and lantern with light), G4 (short fence), **SA dock and hauled-out boat** (bay side u 62: deck, two posts, `Rope_Swag` between them, harbour water plate that flows with a foam line, the `Boat` rolled 12 degrees toward the lane, life ring, barrel, a crab on a line), **SB treasure** (right u 96: chest and lid, glowing glint with light, two barrels, rope coil, a crab); 7 pennant swags, 4 window panes and sills, 6 torn sail banners over the lip, palm and banner wall tops with mounds, throat tops, mountains as `Hill_Mound` with a big palm on row 2, 3 shell drifts, 12 tufts, worn trail. **Gate:** the `Skull_Panel` on the lintel's approach face (Y 12..22, centred, 0.3 proud), two `Rope_Swag` swags, a torn sail banner and a crown pole with a small flag on each tower, a swaying lantern with light each side. **Ship:** the three sail boxes and the flag box become `Cloth_Banner`s hung from the yards, swaying; hull, mast, yards and nest as built; gulls circle the nest and perch on the dock post and the lighthouse gallery. **Lighthouse:** the lamp room flickers. The harbour water carries `HFB_AmbFlow`; spray rises over the dock.

## TEAM CALLs (to `decisions.md` by the orchestrator)
- **M6-BZ3-1** TREE-S palm fan is 5.5 wide (spec 9): the spec's would hang 5.5 studs over the roam edge at Y 9 where the rule allows 2. The small fronds do not sway (mover cap).
- **M6-BZ3-2** Cube clusters cut hard (G3, G4, SB, SA shorter than the spec) for the loaded-parts line; no tufts-per-cluster doubling.
- **M6-BZ3-3** Boat centred d 1.9 (spec 2.4) so the rolled hull stays inside the shoulder; coral is 1.5 tall on the floor (spec 2.5: the roam area's ground-cover limit); shell drifts of 3 (not 4).
- **M6-BZ3-4** The throat's palm has a 4.6 wide fan (the throat allows 3 proud). Wall-top palm fronds and flags sway on every second piece only (mover cap 45).
- **M6-BZ3-5** Zone 3 `lamp` role changed `#FFE9A8` -> `#FFB63D` (pale Neon renders white; as zones 1 and 2): the lighthouse lamp, lanterns, glint and window panes are now warm. Stub keeps its greys.
- **M6-BZ3-6** NOT BUILT: the anchor hazard's ink chain cubes (3.7 "Hazard L2", `BuildHazards.lua`): that file is the hazard way's, outside this task, and the cubes (about 30 parts) cost loaded parts. Hazard checks stay 32/0.

## Files changed
`studio/BuildZone3.lua`, `studio/BuildZone4.lua`, `studio/checks/WorldZ3.lua`, `studio/checks/WorldZ4.lua`, `studio/checks/LoadedParts.client.lua` (new), `studio/checks/AmbientProbe.client.lua` (`z3`, `z4` runs), `Skins/brickbrawl/Dressing.lua` (`zone3`, `zone4` roles; zone 3 and 4 `lamp`), `Skins/stub/init.lua` (same keys). Not touched: Ui/, Shared/Moves, BuildHub, BuildPlots, BuildZone1/2, zone 1 and 2 keys. Repo: the game repo.

## On-screen list for the orchestrator (UNVERIFIED until looked at; nothing here was seen on screen)
Edit mode, FieldOfView 70, phone 874 x 402 first, then 640 x 300. All points are open air. Zone 3: gate at Z 636, bay and ship LEFT (X < 160), lighthouse behind the RIGHT wall (X 266).
1. **The zone down the lane from its entry (u 45)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,9,681),Vector3.new(206,15,826))`
2. **The gate from zone 2's end (skull, ropes, sail banners, lanterns, crown flags)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,11,606),Vector3.new(206,18,636))`
3. **Dock, boat and harbour water (left wall, u 62..80)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,7,686),Vector3.new(166,4,707))`
4. **Treasure (right wall, u 96..112)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,7,721),Vector3.new(249,4,740))`
5. **The brick ship with its cloth sails and the circling gulls (bay)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,22,721),Vector3.new(145,32,751))`
6. **Lighthouse with its flickering lamp (over the right wall)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,30,771),Vector3.new(266,45,796))`
7. **Wall detail, left wall (swags, panes, banners over the lip, wall-top palms and flags)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,10,706),Vector3.new(162,19,731))`
8. **Hazard throat tops (palm and banner each wall)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,9,644),Vector3.new(206,26,668))`
Check on screen: the skull reads (eye holes show the lintel and sky) and sits 0.3 off the lintel, the ropes hang flat beside it, the sail banners hang flat on the tower faces; palm fans sit on the trunk tops (the lean direction is by assumption from the Blender script: crown offset 0.25 x the trunk's Z size toward the lean); the boat sits on the deck tilted 12 degrees and not buried in the wall; the harbour water plate is blue with the foam line and the crab walks along its edge; the three sail cloths hang from the yards and do not pass through the mast; the lantern heads glow warm amber; no shimmer or z-fighting; gulls circle the nest and hop on the post; the lighthouse lamp pulses; nothing stands on the lane or in the roam lawn. Play: sails, banners, swags and palms sway, spray rises over the dock, Reduced motion stops it all. Phone: frame time and draw calls at zone 3 mid (PERF), loaded parts on a phone.

## UNVERIFIED
Everything seen on screen (shapes, lean directions, the boat's roll sign, the skull's read, board match); the 640 x 300 view; lights on a real phone (`LIGHTS_ON_TOUCH` stays false); `ZoneWalk` and Zones/Roam play checks; loaded parts after a WALK (teleport measured); loaded parts and triangles on a phone.
