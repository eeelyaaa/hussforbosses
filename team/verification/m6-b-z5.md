# M6-B-Z5: zone 5 Lava Bricks redecorated, direction A (builder-m6z56, 2026-11-30)

Spec: `requirements/m6-map-build-spec.md` 3.4 and 3.8 (signatures: the ribcage and the lava fall with its channel). Board: `board-5-lava.png` was not opened by me (no computer use in a subagent): the build follows the 3.8 text. Method and file shape as `m6-b-z3.md` / `m6-b-z4.md`: re-runnable `studio/BuildZone5.lua` (after `BuildZones.lua`), roles in `Skins/*/Dressing.lua` `zone5` (stub carries the same keys), check `studio/checks/WorldZ5.lua`. Studio run with the `studio` lock (released); place not saved, nothing committed. Layout untouched. Zone 5 is ODD: bay (volcano) on the LEFT wall, forge chimney (hero B) behind the right. Gate Z of zone 5 = 1036 (u = Z - 1036), lane axis X 206, walls X 160 and 252.

## Counts
| | Before (M5) | After |
|---|---|---|
| Zone 5 Region parts | 711 | **666** (budget 720; Dress 136) |
| Kit meshes | 0 | 128: Arch 5, Blob_B 6, Bunting_Run 14, Critter_Bird 2, Critter_Butterfly 2, Dead_Tree 15, Hill_Mound 9, Rock_A 12, Rock_B 9, Tuft 46, Vine_Hang 8 |
| Triangles | | kit **32,526** as modelled (<= 65,000); with boxes and round parts 40,325 (<= 80,000) |
| Tagged movers | 0 | Sway 31, Bob 9 (3 ember cubes, 3 plume, 3 smoke), Path 4 (bats circle 2, fireflies flutter 2), Flow 2 (fall, channel; tag only, no Flow texture while `kit.tex.ripple` is 0), Emit 1 (embers, Rate 8), Light 4 (built off: brazier flame, the fall, 2 gate lanterns); logical movers 39 <= 45 |
| Neon | | **38** (<= 40; the build spends a budget: heroes' own first, the recipe's fixed glow reserved, flames and drape glow from what is left) |

## Runs (Studio, 2026-11-30)
| Run | Result |
|---|---|
| sync | 188 files |
| `BuildZone5.lua` | **PASS, 0 failed** (first run: 10 ZFIGHT pairs, the fence's rail and posts moved apart by the pilaster rule, and the fall against a wall drip: one shift for the whole fence, the fall made 3.4 wide at d 1.3..1.8 and 25.7 tall) |
| `checks/WorldZ5.lua` | **19 rows, 19 PASS, 0 FAIL** (a first pass showed 18/1: three pieces' -a pilaster shift entered a clear strip; the shift rule now never enters u 30..34 or 196..200 and drops the piece instead: 3 dropped, see TEAM CALL) |
| `BuildBags`, `SetStreamingModes`, `checks/World.lua` | PASS, PASS, **39/0** |
| `checks/HazardWay.lua` | **32/0** |
| `WorldZ1` .. `WorldZ4` | **20/0, 18/0, 20/0, 19/0** (unchanged; WorldZ4 after the path colour fix) |
| Real play `AmbientProbe` mode `z5` (new: one zone, 8 s window), `HFB_SaveOff` + AgentGuard armed, the manager's profile never loaded | `amb_z5` **5/5 ok**: 177 tracked, 0 refused; 7/7 near pieces moved, bad 0; cost avg <= 0.077 ms, peak 0.23; lights max 4 on of 26; 6 emitters follow range |
| Repo scans | check_guard 0, check_skin 0 hits, check_streaming 0, check_labels 0 problems, check_assets 0 missing |
End state: Workspace attributes `HussForBosses` only; probes removed. Not run: `ZoneWalk`, Zones/Roam play checks.

## What was built
Dead trees: `Dead_Tree` 7x14x6 (TREE-L, turned 90 so its 6 studs run across d: 2 over the roam edge) and 4.5x8x4 (TREE-S); `Rock_A` as the bush; flames (`Tuft` `pop` Neon, sway) alternate with ember beds (`Tuft` `x2`). Clusters G1 x5, G2 x3, G3 (crates, barrel, **brazier**: foot, stem, bowl and a swaying Neon flame with a light, replacing the lamp post), G4 (fence). **SA ribcage** (bay side u 62): five `Arch` ribs 5.5 across d, d -1.5..4, heights 9, 11, 12, 11, 9 in bone (`x2`), a skull boulder, two flames. **SB lava fall and channel** (right u 96): a Neon fall down the wall face from the lip (Flow tag, light range 14), a Neon channel plate on the planter (Flow tag), four basalt columns, two rocks. Four Neon crack seams (1x6) at the three drift centres and (u 90, v 30); 7 pennant swags; 4 glowing panes with sills; 8 lava drapes (`Vine_Hang`, 4 Neon alternating with basalt, every second sways); wall-top dead trees and rocks with mounds; throat tops; gate crowns as basalt caps with swaying lantern balls and lights; mountains as `Hill_Mound` (row 2 carries a 18x30x15 dead tree); worn trail in `leaf2`. **Volcano:** body, core, streams as built; the three ember cubes (Hero_11..13) bob (Amp 1.5, 2.5 s) and no longer collide (Bob is refused on a colliding part); three `Blob_B` plume pieces over the core at Y 60, 66, 73 bob. **Forge chimney:** its three smoke boxes become `Blob_B` 4x3x3, 6x4x5, 8x5x6 bobbing. Two bats circle the volcano (radius 16 and 24, Y 54), two fireflies flutter at drifts 1 and 3, embers rise over the room.

## TEAM CALLs (to `decisions.md` by the orchestrator)
- **M6-BZ5-1** Colours: TREE-L dead trees, TOP-TREE and mountain tree use `mass` (#5E5560) not `trim` (#2B262F near-black); drapes' second colour `mass`, top rocks `leaf2`: no zone reads dark. `trim` stays on small accents only (basalt column B, brazier stem). Zone 5's `lamp` (#FFC83D) already reads warm under Neon: unchanged.
- **M6-BZ5-2** The pilaster fit never moves a piece into a clear strip (u 30..34, 196..200): where the only free shift would, the piece is dropped. 3 dropped here: the first cluster's TREE-L (a dead tree 7 wide) and two `Rock_B`. Clusters keep their other pieces.
- **M6-BZ5-3** Ground flames and floor flowers are 1.5 tall (the roam area's ground-cover limit), 2.5 on the planter (as M6-BZ4-1).
- **M6-BZ5-4** Skin: new `zone5` and `zone6` role tables in both skins, `zone4.path` ("mass", slate #6F7FA3) in both; every build reads its trail colour from the zone table (zones 1 to 3 still use `kit.shared.dirtPath`).

## Files changed (game repo)
`studio/BuildZone5.lua` (new), `studio/checks/WorldZ5.lua` (new), `src/ReplicatedStorage/Skins/brickbrawl/Dressing.lua` and `Skins/stub/init.lua` (zone4.path, zone5, zone6), `studio/checks/AmbientProbe.client.lua` (modes `z5`, `z6`, `sky`; the full run also does z5 and z6).

## On-screen list for the orchestrator (UNVERIFIED until looked at; nothing here was seen on screen)
Edit mode, FieldOfView 70, phone 874 x 402 first, then 640 x 300. All points are open air. Gate Z 1036, volcano bay LEFT (X < 160), forge chimney behind the RIGHT (X 266).
1. **The zone down the lane from its entry (u 45)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,9,1081),Vector3.new(206,15,1226))`
2. **The gate from zone 4's end (basalt caps, lanterns)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,10,1008),Vector3.new(206,22,1038))`
3. **Ribcage (left wall, u 62..80)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,7,1088),Vector3.new(164,4,1106))`
4. **Lava fall and channel (right wall, u 96..112)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,8,1126),Vector3.new(248,10,1141))`
5. **Volcano bay with the plume and the bats**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,16,1121),Vector3.new(152,30,1151))`
6. **Forge chimney (over the right wall)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,30,1171),Vector3.new(266,55,1196))`
7. **Wall detail, left wall (swags, panes, drapes, wall-top trees)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,10,1100),Vector3.new(162,18,1140))`
8. **Brazier and crates (left, u 182..196)**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,7,1206),Vector3.new(165,5,1226))`
9. **Hazard throat tops**:
   `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,9,1044),Vector3.new(206,26,1068))`
Check on screen: the zone reads daytime and warm, not dark (grey basalt trees against the red walls, orange glow); the ribs rise from the shoulder and curl into the wall; the fall runs the wall face from the lip, hung flat; cracks glow; no z-fighting; nothing stands on the lane or in the roam lawn. Play: embers rise, flames and some drapes sway, plume and smoke bob, bats circle; Reduced motion stops it all. Phone: frame time and draw calls at zone 5 mid (PERF).

## UNVERIFIED
Everything seen on screen (shape reads, glow level against the zone lighting, board match); the 640 x 300 view; lights on a real phone; `ZoneWalk` and Zones/Roam play checks; loaded parts at zone 5 mid; the Flow texture on the fall (none exists: `kit.tex.ripple` 0).
