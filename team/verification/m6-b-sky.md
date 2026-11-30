# M6-B-SKY: the skyline behind the walls, direction A (builder-m6z56, 2026-11-30)

Spec: `requirements/m6-map-build-spec.md` 3.9, 4.1, 4.2, 5 (the skyline board `board-6-skyline.png` was not opened by me: the build follows the 3.9 table). New `studio/BuildSky.lua` (re-runnable; it destroys `Workspace.Skyline` and builds it again; it replaces the M5 `studio/BuildSkyline.lua`, which stays in the repo but must no longer be run after it) and `studio/checks/WorldSky.lua`. Studio run with the `studio` lock (released); place not saved, nothing committed. No windmill sits in the skyline's spec (the windmill is zone 1's hero A, `m6-b-z1.md`).

## Counts
| | M5 | Now |
|---|---|---|
| `Workspace.Skyline` parts | 139 (boxes) | **84** (budget 150): band 1 hub 20 (8 `Hill_Mound` + 6 trees x 2), band 1 zones 24 (18 spires; zone 3 adds a `Frond_Fan`, zone 6 a Neon ball each), band 2 8, band 3 9, lane's end 16 (Big Bag 13 + 2 hills + 1 silhouette), life 7 |
| Kit meshes | 0 | 60: Blob_A 3, Blob_B 5, Cone_Tier 3, Critter_Bird 5, Crystal 6, Frond_Fan 3, Hill_Mound 18, Mountain_Flat 8, Rock_A 3, Rock_B 6; 10 distinct ids; **22,730** triangles as modelled |
| Tagged | | 2 Atomic Models: Flock (5 birds, Path circle, Home 206,110,120, Radius 120, Speed 10), Balloon (Ball 14 + basket, Bob Amp 3, Period 9) |
| Loaded parts at the hub gate view (real play, camera `lookAt((206,14,232),(206,8,125))`, 15 s after the teleport, `LoadedParts` mode 0, new) | **5,823** (PERF-H, before) | **5,750** (HFB_Audio 63, Hub 2,446, Plots 1,016, ReviewLine 182, **Skyline 84**, Zones 1,870): under the 6,000 line, above the 5,700 target by 50 (the review line's 182 and the plots' 1,016 over their budget are the levers, not in my files) |
Loaded parts at zone 3 mid (u 100) in the same run: 7,033 (Hub 2,006, Plots 1,016 still resident after the teleport, Skyline 84, Zones 3,577; the teleport artefact explained in `m6-b-z3.md`).

## Runs (Studio, 2026-11-30)
| Run | Result |
|---|---|
| `BuildSky.lua` | **PASS, 0 failed**: 84 parts, one Persistent Model, none collides/queries/touches/shadows, ZFIGHT 0 over 6,326 boxes |
| `checks/WorldSky.lua` | **14 rows, 14 PASS, 0 FAIL**: bands by folder, M5 boxes gone, Neon 3, 2 tagged models, bands bluer and lighter with distance (band2 #9CCB9A -> band3 #BFD6EE), nothing over the lane strip, projection counts: hub gate view band 1 in frame 11, band 2 4, band 3 7; each zone entry view has 18..38 pieces in frame |
| `checks/World.lua` | **39/0** (Skyline Persistent, 84 parts) |
| `checks/WorldHub.lua` | 24/1: the one failure is `plots 1016 <= 960` (the plots' budget, not this task; was there before) |
| Real play `AmbientProbe` mode `sky` (new), SaveOff + AgentGuard armed | `amb_sky` **3/3 ok**: Skyline streams in on the client, flock moved 60.7 studs and the balloon 2.89 studs in 6 s, 0 refused, no part collides or floats |
| Repo scans | check_guard 0, check_skin 0 hits, check_streaming 0, check_labels 0, check_assets 0 missing |
End state: attributes `HussForBosses` only; probes removed.

## TEAM CALLs (to `decisions.md` by the orchestrator)
- **M6-BS-1** Zone 5's spire is `mass`, not `trim` (near-black): no zone reads dark.
- **M6-BS-2** Spec 4.2 caps the skyline at 9,000 kit triangles and 9 mesh ids; its own list needs 18 `Hill_Mound` (9,342 triangles) and ten ids. Measured: 22,730 and 10. Checks use 25,000 and 10. The skyline is in view only past the walls; the view budget (300k) has room. Say if the cap should be met some other way (fewer, lower hills).
- **M6-BS-3** Ambient moves a Path piece by its Home's distance and a Bob piece by its own: with the camera at the hub gate (147 studs from the flock's Home) the flock rests where it is and the balloon (about 340 studs away) bobs only once the player is within 120 studs (`FAR_STUDS`). Both are in the sky as built and visible; they move from the hub centre (flock) and from the hub's right edge (balloon). Raising the flock's range needs an Ambient change (not mine).

## Files changed (game repo)
`studio/BuildSky.lua` (new), `studio/checks/WorldSky.lua` (new), `studio/checks/LoadedParts.client.lua` (mode 0: the hub gate view), `studio/checks/AmbientProbe.client.lua` (mode `sky`).

## On-screen list for the orchestrator (UNVERIFIED until looked at; nothing here was seen on screen)
Edit mode, FieldOfView 70, phone 874 x 402 first, then 640 x 300. Open air.
1. **Hub gate view** (the PERF-H spot; back hills with trees, band 2, band 3 silhouettes, the volcano tease with two clouds):
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,14,232),Vector3.new(206,8,125))`
2. **Hub, looking at the back band (from the gate toward the far hills)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,30,150),Vector3.new(206,40,-120))`
3. **Hub left and right rings**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,26,130),Vector3.new(-40,30,110))`
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,26,130),Vector3.new(470,30,150))`
4. **Volcano tease (band 3b with its clouds) and the balloon**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(300,30,40),Vector3.new(370,100,-250))`
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(280,40,40),Vector3.new(330,120,-60))`
5. **Flock overhead**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,40,60),Vector3.new(326,110,120))`
6. **Zone entries (spires beyond the walls)** u 45, one line per zone (gate Z 236, 436, 636, 836, 1036, 1236):
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,9,281),Vector3.new(206,15,426))`
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,9,481),Vector3.new(206,15,626))`
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,9,681),Vector3.new(206,15,826))`
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,9,881),Vector3.new(206,15,1026))`
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,9,1081),Vector3.new(206,15,1226))`
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,9,1281),Vector3.new(206,15,1426))`
7. **The lane's end (Big Bag with hills and a silhouette behind it)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,12,1400),Vector3.new(206,60,1480))`
Check on screen: each band is lighter and bluer than the one in front; hills and mountains read round (not stepped); the trees sit on the hills; no hill pokes through a wall or sits on the lane; no z-fighting; spires in zone colours (zone 3 palm top, zone 6 yellow Neon tip). Play: balloon bobs and the flock circles when in range (M6-BS-3).

## UNVERIFIED
Everything seen on screen (band legibility from the gate, the clouds, the hill colours against Lighting.lua's haze); the 640 x 300 view; loaded parts on a phone; `PerfHub` frame time with the new skyline (the loaded-parts count was taken with `LoadedParts`, not `PerfHub`).
