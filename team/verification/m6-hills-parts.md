# M6-HP: background hills and mounds as studded Block Parts (builder-m6hills, 2026-11-30)

The manager (2026-11-30): "it's using the wrong stud type for the hills." Two tries had failed (SurfaceAppearance with baked stud maps; the `Stud`
MaterialVariant on the mesh): both draw flat dark squares, the walls beside them have Roblox's legacy studs. So the hills, the wall-top mounds and the
zone 2 dunes are now **Block Parts made through `F.box` / `K.mk` / `StudLook.apply`, exactly the walls' path**: Plastic, no variant, `SurfaceType.Studs`
on the top and the four sides, bottom smooth. TEAM CALLs M6-HP-1..4 in `decisions.md`.

Studio lock `builder-m6hills` held for every MCP call (renewed, released). Place NOT saved. Nothing committed, pushed or uploaded. No computer use.

## How a hill is built (`studio/lib/FillKit.lua`, `F.stepHill`, `F.stepMound`)
- Same call as the mesh had: `(parent, name, cx, Ybase, cz, sx, sy, sz, yaw, colour, zone, opts)`, same positions, boxes, yaws and colours.
- One hill = a **Folder** named as the mesh was (`Hill3`, `Mid2`, `Hill2L`, `Mound4`, `Dune1`), attribute `HFB_StepHill` = family, holding
  `<name>_T1 .. _Tn` bottom to top (attribute `HFB_HillTier`); the top tier carries `HFB_HillTop`. A Folder, not a Model: no streaming mode of its own
  (the Skyline stays one Persistent Model; zone Regions stay Nonatomic).
- Tiers are stacked slabs (a tier sits on the one below, never overhangs it). The **top tier is centred on the box, at the box top (Ybase + sy)**,
  `opts.top` of each side (0.6 x 0.6, zones 0.6 x 0.7): **at least 39% of the base's footprint** (smallest measured, 0.393).
- 3 tiers: the base (whole footprint, Ybase .. y1), a middle tier flush with the base on one side and set in by 30 / 55 / 80% of the margin on the
  others (which side by a seed from name and position, and the yaw mirrors it), then the top. 2 tiers: the base set in on two sides, then the top.
  The middle heights split what shows above `opts.vis` (the Y under which no camera sees it: the hub wall's merlons at 40, a zone wall's line
  of sight at about 32) at a third and two thirds, +-1 by the seed; every tier at least 3 tall. Nothing under the wall line is stepped.
- Every X / Z edge is a whole world stud (box centres and sizes here are whole), so no top face shows a cut stud (`StudLook.audit` fractional = 0).
- Before a tier is placed, its faces are tested against the visible axis-aligned Block parts already standing there (WallKit.zfight's rule, 0.1):
  a shared same-facing plane makes the tier slide 0.5 away (X / Z, size stays whole) or moves a bottom 0.5 down / a top 0.5 up. In this build only
  the three dunes moved (they stand against the wall base and a pilaster): Dune1 X 246.5..251.5, Dune2 X 160.5..165.5, Dune3 X 160.5..163.5 / Z 550.5..564.5.
- Mounds: T1 = the long side less 1 stud each end, the short side 1 over each cap edge, Ybase .. +2 (28.5..30.5 on a zone cap: under the cap top 29 by 0.5,
  so no plane meets the cap's 26 / 29 or the merlons' 29 / 32); T2 = 4 long (exactly the gap between two merlons), short side less 1 each edge, +2 .. +4.
- Nothing collides, answers a ray, touches or casts a shadow (as the meshes); `F.hillStats` counts what was built.

## Tier plan per box family (parts per hill; as built)
| Family | Boxes | Hills | Parts each | Parts (meshes before) | Why |
|---|---|---|---|---|---|
| band 1 (hub hills) | 36 x 53..73 x 28 (or 28 x .. x 36), `vis` 40 | 8 | **3** | 24 (8) | seen above the 40-stud hub wall: base + two steps |
| band 2 (mid hills) | 90 x 50 x 60, `vis` 30 | 8 | **2** | 16 (8) | far and hazy; Persistent, so every zone pays for each part |
| lane's end | 90 x 50 x 60 | 2 | **2** | 4 (2) | as band 2 |
| zone mountains | 40 x 57..65 x 30..40, `vis` 32, top 0.6 x 0.7 | 36 (6 a zone) | **2** | 72 (36) | **cut from 3**: with 3, zone 3 mid read 6,011 (below) |
| zone wall-top mounds | 12 x 3.5 x 6 on the cap | 19 (3, 3, 3, 4, 3, 3) | **2** | 38 (19) | |
| hub mounds | 12 x 3.5 x 6 on the hub cap | 8 | **1** (one block 10 x 4 x 8 over the cap gap) | 8 (8) | the hub's own budget: `WorldHub` hub <= 2,450 was at 2,446 |
| zone 2 dunes | 14 x 2.5 x 5 (one 14 x 2.5 x 3) | 3 | **1** | 3 (3) | the brief's 1-2; zone 3's view counts them |
| **All** | | **84** | | **165 (84)** | **+81 parts** |

Example (zone 1, Hill2L, the tree's hill): T1 X 86..123, Y -1..49, Z 290..319; T2 (top) X 94..118, Y 49..64, Z 294..316, the trunk base 0.5 inside it.
Band 1 Hill2: T1 -1..50 (X 132..168), T2 50..62 (X 135..168, Z -41..-18), T3 62..72 (X 139..161, Z -37..-19).

## Loaded parts against 6,000 (play mode, `checks/LoadedParts.client.lua`, radius 384)
Method: the probe installed as `StarterPlayerScripts.HFB_LoadProbe`, one play session per spot (`run_script_in_play_mode`, server sets `LoadProbe`),
character **teleported** and anchored, 15 s to stream, count of BaseParts under each Workspace child; `HFB_SaveOff` + `HFB_AgentGuard` armed, the
manager's profile never loaded. PERF-F walked instead of teleporting; at zone 3 both leave the hub at 1,592 and plots near 500, so the numbers compare.
The review line is gone from the place, so Studio = shipped.

| Spot | Before (meshes) | With 3-tier zone mountains | **After (as built)** | vs 6,000 |
|---|---|---|---|---|
| Hub gate view (mode 0) | 5,419 (Skyline 84, Zones 1,761) | 5,474 | **5,458** (Skyline 110, Zones 1,779) | PASS, 542 spare |
| Zone 1 mid | 5,890 (Zones 2,224) | 5,956 | **5,934** (Zones 2,250) | PASS, 66 spare |
| Zone 3 mid | 5,896 (Zones 3,569) | **6,011** (incl. `HFB_ClientFx` 57) | **5,969** (Zones 3,613) | PASS, **31 spare** |
| Zone 6 mid | not measured (PERF-F 3,072) | | not measured | far under |

- Region parts (World row), before -> after: Z1 643 -> 652, Z2 682 -> 691, Z3 696 -> 705, Z4 663 -> 673, Z5 666 -> 675, Z6 680 -> 689 (each <= 720 / 740 in its WorldZ row).
- Hub 2,446 -> 2,446 (hub mounds stay one part each). Skyline 84 -> 110 (<= 150).
- Small folders (characters, roamers, client effects) move the totals by about +-40 between sessions; `HFB_ClientFx` (57 parts, a client effect)
  appeared in one zone 3 run only. **With it, zone 3 mid would read about 6,026.** It was not in the "before" run either (that would have read 5,953).
- What a zone gained: 6 mountains x 1 + its mounds x 1 = 9-10 parts; the skyline (Persistent, counted everywhere) +26.

## Triangles
- Skyline kit meshes as modelled 15,872 -> **13,388** (18 x 138 gone); kit meshes 60 -> 42, distinct ids 10 -> 9.
- Zones: each zone's kit sum falls by 6 x 138 + mounds x 56 (about 1,000); the boxes add 12 triangles a part (165 parts, about 2,000 in the whole world).
  Legacy studs are a surface texture, not geometry. Every BUDGET triangle row passes as before.

## Checks (edit mode, after the full rebuild in the gate's order)
Builds: BuildHub, BuildPlots, BuildSky, BuildZone1-6, BuildHazards, SetStreamingModes, BuildBags, SeatOnHills: all PASS, 0 failed.
| Check | Result |
|---|---|
| WorldHub | 25 / 0 |
| World | 39 / 0 (ZFIGHT over the whole Workspace 0 pairs, 6,508 boxes; stud audit 0 bad) |
| WorldSky | 14 / 0 (parts 110 = 110; 18 hill folders; 44 hill tiers audited as studded Blocks, 0 cut studs) |
| WorldZ1..Z6 | 20, 18, 20, 19, 19, 20 / 0 |
| HazardWay | 32 / 0 |
| Plots8 | 20 / 0 |
| SeatOnHills | PASS: 84 hills, 18 props, all 0.3..0.7 inside the flat top; first run moved the 12 zone props up 0.5 (they stood 1.0 in), second run moved 0 |
| BuildSky ZFIGHT / BuildHub ZFIGHT | 0 pairs |
| Repo scans | guard 245 / 0, skin 0 hits, labels 0, streaming 0, analytics 0, assets 561 / 561; **nosteal 1 hit in `studio/BuildPlots.lua:197`** (a comment from the fence change, not my file; reported, not fixed) |

Rows rewritten (no budget loosened; each names M6-HP-1):
- `WorldZ1-6` "Mountains %d parts (<= 14)" -> hills <= 6, tier parts == 2 x hills, prop parts <= 8 (the old 14 was 6 meshes + 8 props).
- `WorldZ1-6` kit row: `Hill_Step + Mound_Step >= N` -> stepped-hill folders in the Region >= N (same N); the folder count is listed in the row.
- `WorldHub`: `Mound_Step == nMounds` -> no Mound_Step mesh, and mound parts == mound folders (one block each); `nMounds` counts folders.
- `WorldSky` / `BuildSky`: parts 84 -> 110 computed from the tier counts; kit meshes >= 60 -> >= 42 (the 18 hills left the kit) and no Hill_Step;
  the stud audit now also requires 0 cut studs and every hill tier studded.

## Kit tables
- `Dressing.lua kit.meshes` and the stub: Hill_Step, Hill_Step_W, Mound_Step removed (nothing uses them); `FK.KIT_TRIS` the same; `Hill_Mound` kept.
- `team/assets.md`: the three kit_e rows marked unused (the ids stay recorded). `SetupHillStuds.lua`, `ProbeHillStuds.lua` retired (header + refusing error).
- `F.mesh` no longer special-cases the hill pieces (every kit mesh is smooth again, as before kit_e).
- In the place: `ServerStorage.KitScratch.Hill_Step / Hill_Step_W / Mound_Step` templates are still there, unused (not deleted).

## Weakest
1. **Zone 3 mid has 31 parts to spare.** A transient client effect (57) or a few roamers more puts it over 6,000. The next lever is zone mounds to one block (-15 there) or band 1 to two tiers (-8).
2. **Zone mountains are two tiers**: a block with a centred block on it, one visible step. The brief's example was 3-4; the budget cut it. Band 2 and the lane's end are the same shape. Irregularity comes only from the base being set in on two sides; that ledge is under the wall line, so from the floor they may read as "wedding cake" mesas. Not looked at.
3. **Hub mounds are single 10 x 4 x 8 blocks** over the cap gap (they swallow the two merlons beside them, as the mesh did), not stepped.
4. Dunes are single blocks, slid half a stud off the stud grid (to clear the wall base and a pilaster): their top studs sit half a stud out of line with the floor's.
5. Band 1 tree trunks stand exactly 0.3 inside (the window's edge); the zone props were raised 0.5 by SeatOnHills (from 1.0 to 0.5 inside).
6. Nothing here has been looked at on screen.

## ON-SCREEN LIST for the orchestrator (`computer` then `studio`; UNVERIFIED until looked at)
Edit mode, desktop, then a 640 x 300 window. Compare the studs on each hill with the wall beside it: they must be the same raised, lit studs, one per stud.
1. **A hill beside the hub wall, as in the manager's screenshot**: camera `CFrame.lookAt(Vector3.new(150, 30, 60), Vector3.new(150, 55, -28))` (band 1 Hill2 over the back wall). Expect three studded steps above the merlons, the tree on the flat top, studs on top and sides like the wall's.
2. **A zone mountain with its prop**: zone 1 `CFrame.lookAt(Vector3.new(230, 12, 305), Vector3.new(106, 55, 305))` (Hill2L and its tree over the left wall). Zone 2 the same at Z 505 (cactus), zone 4 at Z 905 (pine; its cone base is 21 wide on a 22-deep top).
3. **A wall-top mound**: zone 1 `CFrame.lookAt(Vector3.new(230, 26, 290), Vector3.new(251.5, 30, 290))` (Mound1 on the right cap: two studded steps, merlons poking out beside the top). Hub: `CFrame.lookAt(Vector3.new(42, 30, 60), Vector3.new(42, 38, 18))` (one block over the cap).
4. **A dune**: zone 2 `CFrame.lookAt(Vector3.new(225, 6, 524), Vector3.new(249, 1, 524))` (Dune1 against the right wall).
5. **The hub from the gate**: `CFrame.lookAt(Vector3.new(206, 14, 232), Vector3.new(206, 8, 125))`: band 1 steps over the back wall, band 2 mesas behind, nothing flickering where a hill meets a wall or cap.
6. Play mode, phone size: walk hub -> zone 3 and look back; no hill pops in (the skyline is Persistent; zone mountains stream with their Region).

## Not run
Computer use (none in a subagent): nothing seen. Zone 6 mid and a walked (not teleported) count. The G3 gate's play checks. Frame time or draw calls
(165 more parts, all non-colliding and shadowless). The two-device list.

## Files (game repo `projects/huss-for-bosses`)
`studio/lib/FillKit.lua` (F.stepHill, F.stepMound, F.hillStats; F.mesh hill branch and KIT_TRIS rows removed), `studio/BuildSky.lua`, `studio/BuildHub.lua`,
`studio/BuildZone1..6.lua`, `studio/SeatOnHills.lua` (rewritten), `studio/checks/WorldSky.lua`, `WorldHub.lua`, `WorldZ1..6.lua`,
`studio/SetupHillStuds.lua`, `studio/ProbeHillStuds.lua` (retired), `src/ReplicatedStorage/Skins/brickbrawl/Dressing.lua`, `Skins/stub/init.lua`,
`team/assets.md`, this file, `team/decisions.md`, `team/lessons.md`, `team/board.md`.
Note: most of these were swept into the orchestrator's commit `c66d3fd` ("Roadmap: ...") while I was working; the 2-tier zone change and the
slide rule (BuildZone1-6, WorldZ1-6, FillKit) are uncommitted on top of it.

## Orchestrator's look (2026-11-30 09:53, edit, desktop)
- A band 1 hill beside the hub wall (the manager's view): raised, lit legacy studs on the tops and sides, the same stud as the walls. Three stacked blocks.
- Zone 2 from above the lane: sand hills as two big studded blocks, the cactus standing on the flat top; the hub and zone 3-4 props visible beyond.
- Reads plainer than the mesh terraces (two or three blocks a hill, the part budget); matches the stud world. NOT looked at: mounds, dunes, zones 1 and 3-6, play, phone.
- Saved to Roblox 09:54:00.
