# M6-B-Z6: zone 6 Space Baseplate redecorated, direction A (builder-m6z56, 2026-11-30)

Spec: `requirements/m6-map-build-spec.md` 3.4 and 3.6 (zone 6: the crater with floating rocks, the dome module with a turning dish). There is no zone 6 board (boards: hub, plot, zone 1, 3, 5, skyline), so "matches the board" means the 3.6 recipe plus the zone 1 to 5 look. Same method and file shape as `m6-b-z4.md` / `m6-b-z5.md`: re-runnable `studio/BuildZone6.lua` (after `BuildZones.lua`), roles in `Skins/*/Dressing.lua` `zone6`, check `studio/checks/WorldZ6.lua`. Studio run with the `studio` lock (released); place not saved, nothing committed. Layout untouched. Zone 6 is EVEN: bay (the rocket) on the RIGHT wall, the dish station (hero B) behind the left. Gate Z of zone 6 = 1236, lane axis X 206, walls X 160 and 252.

## Counts
| | Before (M5) | After |
|---|---|---|
| Zone 6 Region parts | 721 | **680** (budget 720; Dress 141) |
| Kit meshes | 0 | 124: Blob_A 1, Bunting_Run 14, Critter_Butterfly 2, Crystal 17, Flower_Heads 21, Hill_Mound 9, Rock_A 23, Rock_B 4, Tuft 24, Tyre 1, Vine_Hang 8 |
| Triangles | | kit **27,127** as modelled (<= 65,000); with boxes and round parts 35,011 (<= 80,000) |
| Tagged movers | 2 | Sway 20, Bob 4 (floating rocks), Spin 2 (dome dish 12 deg/s, dish station top 6 deg/s), Path 4 (star motes flutter 2, moonlets circle 2), Emit 1 (star motes, Rate 5), Light 4 (built off: G3's lantern, the dome door, 2 gate lanterns); logical movers 23 <= 45 |
| Neon | 40 | **40** (cap 40: the build spends a budget, fixed glow first) |

## Runs (Studio, 2026-11-30)
| Run | Result |
|---|---|
| sync | 188 files |
| `BuildZone6.lua` | **PASS, 0 failed**: Region 680, KITFLAT 5 plates, ZFIGHT 0 pairs over 6,446 boxes, Neon 40 |
| `checks/WorldZ6.lua` | **20 rows, 20 PASS, 0 FAIL** |
| `BuildBags`, `SetStreamingModes`, `checks/World.lua` | PASS, PASS, **39/0** |
| `checks/HazardWay.lua` | **32/0** |
| `WorldZ1` .. `WorldZ5` | 20/0, 18/0, 20/0, 19/0, 19/0 |
| Real play `AmbientProbe` mode `z6`, `HFB_SaveOff` + AgentGuard armed, the manager's profile never loaded | `amb_z6` **5/5 ok**: 134 tracked, 0 refused; 3/3 near pieces moved, bad 0, maxExc 11.26 (a moonlet's circle); cost avg <= 0.066 ms, peak 0.19; lights max 4 on of 25; 5 emitters follow range |
| Repo scans | check_guard 0, check_skin 0 hits, check_streaming 0, check_labels 0 problems, check_assets 0 missing |
End state: attributes `HussForBosses` only. Not run: `ZoneWalk`, Zones/Roam play checks.

## What was built
Crystals: `Crystal` 4x14x4 with a Ball 1.6 `pop` tip (TREE-L, Neon while the budget lasts), 3x7x3 (TREE-S); `Rock_A` bushes; `Flower_Heads` `pop` Neon / `leaf2`. Clusters G1 x5, G2 x3, G3 (crates, barrel, lamp post with a cyan Neon lantern and a light), G4 (fence). **SA crater** (bay side u 62): `Tyre` rim 12x1.4x12 at d 11 (ground cover), its floor disc, a crystal with a Neon tip, four floating rocks (`Rock_A` x3, `Rock_B`; Bob Amp 0.8, 0.8, 0.8, 0.6; periods 4..7; none collides), two Neon flowers. **SB dome module** (left u 96): `Blob_A` dome, Neon door with a light, post, a tilted dish (disc 5 x 0.6 and a Neon ball, one Atomic Model tagged Spin 12 deg/s about world Y through the post), two rocks. Dish station (hero B): mast and its three dish boxes (HeroB_2..5) moved into one Atomic Model `DishTop`, tagged Spin 6 deg/s about the mast (146, 1396); antenna and tip stay. 7 swags (cloth + x1), 4 cyan panes, 8 drapes (`Vine_Hang` Neon cyan / trim), wall-top crystals with Neon balls and rocks, mounds, throat tops, gate crowns as `Rock_A` caps with lanterns, mountains as `Hill_Mound` with a 12x30x12 crystal on row 2, three flower drifts, 12 tufts, trail in `leaf2`. Two star motes (Neon, flutter), two moonlets circling (Home u 115, Y 45; radius 30 and 22), rising star-mote particles. No birds.

## TEAM CALLs (to `decisions.md` by the orchestrator)
- **M6-BZ6-1** Neon: the spec's Neon tip balls, flowers and drapes would pass the 40 cap; the build spends the budget in order of build and the rest of those pieces are non-Neon (same shape, role colour). Fixed glow (panes, lanterns, door, dish ball, star motes, crater tip) is always Neon.
- **M6-BZ6-2** The dish station's mast and dish boxes are re-parented into `R.HeroB.DishTop` (the hero's Kind, Height and the antenna stay direct children). Re-running `BuildZones.lua` recreates them; run `BuildZone6.lua` after it.
- **M6-BZ6-3** SB is shifted as one piece by the pilaster rule (dome, door, post, dish together). The pilaster fit never enters a clear strip (M6-BZ5-2); nothing was dropped in zone 6.
- Crater floor colour `trim` (#3F509A), not `floorC` (the floor's own colour would make the disc invisible).

## Files changed (game repo)
`studio/BuildZone6.lua`, `studio/checks/WorldZ6.lua` (new); Dressing and stub skin as in `m6-b-z5.md`; `studio/checks/AmbientProbe.client.lua`.

## On-screen list for the orchestrator (UNVERIFIED until looked at; nothing here was seen on screen)
Edit mode, FieldOfView 70, phone 874 x 402 first, then 640 x 300. All points are open air. Gate Z 1236, rocket bay RIGHT (X > 252), dish station behind the LEFT (X 146).
1. **The zone down the lane from its entry (u 45)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,9,1281),Vector3.new(206,15,1426))`
2. **The gate from zone 5's end**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,10,1208),Vector3.new(206,22,1238))`
3. **Crater and the crystal (right wall, u 62..80)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,7,1288),Vector3.new(241,4,1305))`
4. **Floating rocks (look up the right wall)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,9,1294),Vector3.new(248,12,1306))`
5. **Dome module and turning dish (left wall, u 96..112)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,8,1326),Vector3.new(165,6,1340))`
6. **Rocket bay**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,16,1321),Vector3.new(262,30,1351))`
7. **Dish station top (over the left wall)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,30,1371),Vector3.new(146,50,1396))`
8. **Wall detail (swags, panes, drapes, wall-top crystals)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,10,1300),Vector3.new(250,18,1340))`
9. **Hazard throat tops**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,9,1244),Vector3.new(206,26,1268))`
Check on screen: the zone is bright (pale metal rocks, violet crystals, cyan and yellow glow), not dark; floating rocks hover over the crater and bob; the dish tilts and turns; no z-fighting; nothing stands on the lane or in the roam lawn. Play: dish and station turn, rocks bob, motes flutter, moonlets circle; Reduced motion stops it all.

## UNVERIFIED
Everything seen on screen (shape reads, board match: none exists); the 640 x 300 view; lights on a real phone; `ZoneWalk` and Zones/Roam play checks; loaded parts at zone 6 mid.
