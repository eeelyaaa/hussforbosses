# M6-KE: stud-textured hills and the cash pile, kit_e (modeler-3d, 2026-11-30)

The manager (2026-11-30): "hills should have stud texture" and "Let's make a little cash model or something for the pile of cash".
Script: `tools/blender/kit_m6e.py` (headless Blender 5.3, `-b --factory-startup`; loads kit_m6d's terraces and kit_m6b's helpers without
running their mains, so fit, axes, pivot, FBX settings and `Kit_White` are the kit's own). Re-run:
`D:/Games/steamapps/common/Blender/blender.exe -b --factory-startup --python tools/blender/kit_m6e.py` (`-- hills` or `-- cash` for one
half, `-- norender` for FBX only). New studio scripts: `studio/SetupHillStuds.lua`, `studio/ProbeHillStuds.lua` (guard line checked).
Not imported, not committed. No Higgsfield. TEAM CALLs M6-KE-1..3 in `decisions.md`.

## Pieces (FBX re-imported in Blender: one mesh each, rotation 0, scale 1, UV layer `UVMap` present)
| Piece | Tris | Box (studs, Roblox X x Y x Z) | Material | Use |
|---|---|---|---|---|
| **Hill_Step** | **138** (was 298) | 36 x 36 x 30 | `Kit_White`, UVs = stud grid | band 1 hub hills, zone 1-6 mountains |
| **Hill_Step_W** (new) | **138** | 36 x 36 x 30 (same geometry) | `Kit_White`, coarser UVs | band 2 `Mid` hills and the lane's-end hills (90 x 50 x 60) |
| **Mound_Step** | **56** (was 106) | 12 x 3.5 x 6 | `Kit_White`, UVs 1:1 | wall-top mounds, zone 2 dunes |
| **CashPile_S** | **128** | 2.75 x 0.65 x 4.86 | `m6b-atlas` | pad cash, stack count 1-2 |
| **CashPile_M** | **180** | 2.84 x 1.25 x 5.76 | `m6b-atlas` | stack count 3-4 |
| **CashPile_B** | **340** (budget 400) | 2.86 x 1.92 x 7.74 | `m6b-atlas` | stack count 5-6 |

Hills: same tiers, levels, silhouette and flat top as kit_d (top tier X -6..6, Z -6..6 of the nominal box, exactly at the box top), bbox
centre and origin 0,0,0, bottom open, 0 non-manifold / degenerate / duplicate / inconsistent faces. The geometry studs are gone (M6-KE-2).
Cash: origin = bbox centre, long axis along Roblox Z (the side pads are 3 x 8), bottom faces left off where they sit on the pad; separate
open boxes per part (bundle, band, coin), as the kit's flowers; B has 2 faces flagged "inside another part" (the loose bill's underside
lying on the tallest stack's band, hidden). Full checks: `assets-src/models/m6/kit_e/kit_e_report_hills.json`, `kit_e_report_cash.json`.

## 1. How the stud texture works
- **Texture:** the world's own stud maps, already uploaded and group-owned (`Tokens.stud`): colour-baked 134322499090979 (256 px, 4 x 4
  studs per tile, near-white with darker stud squares, so a tint gives the colour), normal 95643445290942 (flipped, the manager's B),
  roughness 106124900748892. Read back in Studio today: all three `GetProductInfo` AssetTypeId 1, Creator Group 432262304. No new upload.
- **UVs carry the size:** every hill face is axis-aligned, so each face gets a planar UV by its normal axis; 1 UV unit = one tile = 4 studs
  of pattern, over `4 x pitch` nominal studs. The UV grid starts at the box's min corner and the horizontal pitch divides the 3-stud design
  cell, so ledge edges land on stud boundaries. Measured: UV area per 3D area is one constant per axis (`uv_per_area_by_blender_axis`).
- **Pitch per box family** (a MeshPart stretches its UVs with its Size, so the builds' boxes set the final stud size):

  | Piece | Pitch x / y / z (nominal) | Boxes in the place | Stud size in the place |
  |---|---|---|---|
  | Hill_Step | 1.5 / 1.0 / 1.5 | band 1 36 x ~73 x 28 (or 28 x .. x 36); zones 40 x 57-65 x 30-40 | x 1.5-1.7, y 1.6-2.0, z 1.4-2.0 |
  | Hill_Step_W | 1.5 / 2.5 / 1.5 | band 2 90 x 50 x 60 | 3.75 x 3.5 x 3.0 |
  | Mound_Step | 1 / 1 / 1 | mounds 12 x 3.5 x 6 | 1 (the walls' stud) |
  | Mound_Step | 1 / 1 / 1 | dunes as built today: 5 x 2.5 x 14 | 0.4 x 0.7 x 2.3 (squeezed) -> stand them the long way (below): 1.2 x 0.7 x 0.8 |
- **Which pitch (the brief's question):** rendered at phone resolution (844 x 390, FOV 70 vertical), `hill_stud_pitch_test.png`:
  1:1 on a zone mountain at 110 studs turns into flat noise; ~2 studs reads as a clear stud grid. On band 2 at 220, ~3.5 reads as a fine
  stud grid; ~7 reads as big studs at 220 but as dark windows at 120 (the lane's-end hills are that close), so **~2 for band 1 and the
  zones, ~3.5 for band 2, 1:1 for the mounds** next to the walls.
- **How it is applied (recommended, A):** a `SurfaceAppearance "Studs"` on each kit_e hill template (ColorMap baked, NormalMap flipped,
  RoughnessMap, AlphaMode TintMask), made by `studio/SetupHillStuds.lua`. F.mesh clones the template, so every built hill has it; a
  SurfaceAppearance hides MeshPart.Color, so F.mesh must copy the colour into `SurfaceAppearance.Color` (one line, below).
- **What I tested in Studio** (`studio` lock held 2026-11-30, released; nothing left in the place; place not saved): SurfaceAppearance
  accepts `AlphaMode = TintMask`, `Color`, and the ColorMap id from the MCP's (plugin) context; `Enum.AlphaMode` has Overlay,
  Transparency, TintMask, Opaque. The live templates `KitScratch.Hill_Step` (82023321772806) and `Mound_Step` (97645888841773) and 54
  `Hill_Step` in Workspace found. `ContentProvider:PreloadAsync` returns Failure in edit mode for these stud images, and also for the boss
  atlas that draws in game, so it proves nothing either way. **Not tested: what anything looks like.** The MCP has no screenshot and
  computer use is the main session's, and the kit_e meshes (the only hill meshes with UVs) are not uploaded yet, so the visual test
  could not run on a real UV mesh. That is what `ProbeHillStuds.lua` is for (below).
- Unknowns the probe settles: that TintMask tints by `SurfaceAppearance.Color` where the map is opaque (my reading; the docs pages
  for SurfaceAppearance and AlphaMode carry no descriptions); B, the `Stud` MaterialVariant on a UV mesh (its tiling on MeshParts is not
  documented); C, five `Texture` children projected per face at `StudsPerTileU/V = 8` (world-sized studs whatever the box, no UV
  needed, but a Texture's projection onto a mesh's perpendicular faces may smear). If C draws clean it is the most even of the three.
- Workspace attributes left as found: `HussForBosses` true, `HFB_StartAtReviewLine` read as **false** (not true as the brief expected; not touched).

## 2. The cash pile
- Where it is today: `src/StarterPlayer/StarterPlayerScripts/Controllers/Base.lua` `setStack(d, count)`: up to `STACK_MAX = 6`
  SmoothPlastic `cashGreen` slabs (0.6 x pad X by 0.5 x pad Z, 0.35 tall) over `CashPad_k` (3 x 1 x 8 side pads, 8 x 1 x 3 back row,
  `studio/BuildPlots.lua` l.257), count = ceil(cash / cap x 6). The `$N` label (WorldLabel, 3.5 over the pad) stays.
- The model: banded bill bundles 1.25 x 2.7, 0.30 per bundle, sides striped bill green / dark green, pale-green top with a dark printed
  mark either side of a white paper band (cream ends), gold octagonal coins with a darker rim; B: stacks of 6/4/5/3 bundles, the
  3-stack turned 9 deg, a loose bill thrown on the tallest stack, coin piles of 3 and 2; M: 4/2/3 + a loose bill on the pad with 2 coins
  on it; S: 2/1 + coins. Stacks keep their places from S to B.
- Colours from cells of the existing m6b atlas (`assets-src/models/m6/b/m6b-atlas.png` = image **107484821578647**, group-owned,
  registry `tools/blender/m6b_atlas_cells.json`, cell pixels checked in the local PNG): #8CD07A (16) top, #4CAE56 (15) / #2F7A55 (43)
  sides and marks, #F2F5F8 (0) band, #E8E2D0 (67) band ends, #F2C230 (19) / #D9A520 (20) coins. **No texture upload.** The FBX
  references the PNG (copied into `CashPile_*.fbm/`); if the importer uploads a copy, ignore it and set TextureID to 107484821578647.

## Renders
- `assets-src/renders/m6/hill_step/hill_stud_sheet.png`: rows = band 1 hub hill 36 x 73 x 28 at ~90, zone mountain 40 x 65 x 30 at
  ~110, band 2 90 x 50 x 60 at ~220 and ~120 (Hill_Step_W), mounds on a wall cap + a zone 2 dune; cols = grass / sand / from above. Each
  frame is a phone frame (844 x 390, FOV 70 vertical), a 1-stud textured wall at 30 studs in front for size. Tiles `stud_*.png`.
- `assets-src/renders/m6/hill_step/hill_stud_pitch_test.png`: 1:1 vs chosen on the zone mountain at 110; chosen ~3.5 vs ~7 on band 2
  at 220 (`pt_*.png`; `pt_zoom.png`, `b2near_zoom.png` pixel crops).
- `assets-src/renders/m6/cash/cash_sheet.png`: S / M / B on 3 x 8 cash pads on a green stud plate, an avatar-sized block (5.2) beside,
  from behind and above at 15, 30, 60 studs, phone frames; `cash_close_SMB.png` the three sizes at 9 studs.
- Workbench, not Roblox lighting. Two stand-ins: the walls and plates wear the same stud texture at 1:1 (the real walls are the engine's
  legacy Studs surface, which looks different), and the stud maps' normal map is not drawn (only the baked colour), so the hill studs
  show as flat darker squares; in Roblox they also get the normal map's relief.

## My read of the sheets (honest)
- **Hills: the stud texture reads as studs at every box**, evenly sized on ledges and risers on each hill, in grass and sand, and the
  stepped silhouette is unchanged. On band 1 and the zone mountains the studs are visibly finer than the wall's at 30 studs and coarser
  than they would be at 1:1, which is what reads at that range; on band 2 they are a fine dot grid at 220 and clear studs at 120.
- **Weakest:** the dark-square look is the baked colour map alone; next to the walls' engine studs (lit, round-edged) it may read
  flatter and darker. The stud squares also darken the hill's overall colour by about 10% at a distance (the tile's average: 242 background, 169 studs over ~20% of it),
  so a hill tinted capA will look a touch darker than a capA wall cap. If it does in Studio: lift the hill colours a step, or use
  RoughnessMap/NormalMap only. Second weakest: the dunes are sand on sand and barely read either way; and the band 1 tall-narrow hill
  still reads as a stepped tower (unchanged from kit_d).
- **Cash: reads as cash at 15 and 30 studs**: white bands across green stacks, the printed marks and the gold coins make "money" at
  a glance; S / M / B are clearly three amounts. At 60 studs it is a small pale-green-and-white lump; the `$N` label carries the read
  there (it does today too). **Weakest:** S is low (0.65) and mostly flat bills from behind; the coins are small; the pale tops are close
  to the pad's green in value, the band and dark marks carry the contrast. Not looked at in Roblox lighting or on a phone.

## Import list (orchestrator; group-owned, Studio 3D Importer, same settings as kit_b/c/d: Merge Meshes off, Scale Unit studs, Set Pivot to Scene Origin on)
From `assets-src/models/m6/kit_e/`:
1. `Hill_Step.fbx`, `Hill_Step_W.fbx`, `Mound_Step.fbx` -> MeshPart templates in `ServerStorage.KitScratch` named `Hill_Step`,
   `Hill_Step_W`, `Mound_Step` (**replace** the kit_d `Hill_Step` / `Mound_Step` templates; FillKit checks the template's MeshId against
   `kit.meshes`). No texture with these.
2. `CashPile_S.fbx`, `CashPile_M.fbx`, `CashPile_B.fbx` -> mesh ids only (the client makes the MeshPart with `CreateMeshPartAsync`, as the
   arrow). TextureID = **107484821578647** (existing m6b atlas; no new image). If you want a template to look at, `ServerStorage.KitScratch`.
3. Record the ids in `team/assets.md` (a "M6 kit_e" section) and check group ownership with GetProductInfo.

## Build and skin changes after the import (I edited none of these)
1. `src/ReplicatedStorage/Skins/brickbrawl/Dressing.lua` `kit.meshes`: `Hill_Step = <new>`, `Mound_Step = <new>`, add `Hill_Step_W = <new>`.
   `Skins/stub/init.lua` meshes: add `Hill_Step_W = 0`.
2. `studio/lib/FillKit.lua`: `FK.KIT_TRIS` `Hill_Step = 138`, `Mound_Step = 56`, add `Hill_Step_W = 138`. In `F.mesh`, right after
   `StudLook.apply(...)` (l.675), copy the colour into the template's SurfaceAppearance:
   `local sa = p:FindFirstChildOfClass("SurfaceAppearance"); if sa then sa.Color = col end`
3. Run `studio/SetupHillStuds.lua` once after the import (adds `SurfaceAppearance "Studs"` to the three hill templates). Before it, run
   `studio/ProbeHillStuds.lua`, look (see the on-screen list), run it again to remove it; if route B or C wins instead, say so and:
   B = no SetupHillStuds, and F.mesh applies `StudLook.apply(p)` (variant) instead of `{smooth = true}` for the three hill pieces;
   C = no SetupHillStuds, and F.mesh adds five `Texture`s (Top/Front/Back/Left/Right, baked map, StudsPerTileU/V 8 for hills, 4 for
   mounds, Color3 = col) to the three hill pieces.
4. `studio/BuildSky.lua` l.114 (`hill2`: band 2 `Mid`n and the lane's-end hills): piece `"Hill_Step"` -> `"Hill_Step_W"`. Band 1 (l.68)
   and `BuildZone1..6` mountains keep `Hill_Step`; mounds keep `Mound_Step`.
5. `studio/BuildZone2.lua` l.317 dunes: `cmesh(c, Ex, "Dune" .. i, "Mound_Step", 0, depth / 2, 0, 14, 2.5, depth, 90, Dz.dune, { dz = 0 })`
   (same footprint; the mesh's long axis now runs along the 14, so the studs are not squeezed).
6. Checks: `checks/WorldZ1..6` and `WorldHub` count `Hill_Step` / `Mound_Step` and are unaffected (band 2 is in BuildSky); any BuildSky /
   WorldSky line that counts band 2 by piece name must accept `Hill_Step_W`. The 25,000-triangle skyline cap gets 18 x 160 = 2,880
   further under.
7. Re-run the builds that place hills (BuildHub, BuildSky, BuildZone1-6, then SeatOnHills as today); do not swap MeshIds in place.
8. Cash pile, `Skins/brickbrawl/Models.lua`: `M.cashPile = { S = <id>, M = <id>, B = <id>, textureId = 107484821578647 }` (stub: zeros).
   `Controllers/Base.lua` `setStack(d, count)`: size = count <= 2 and "S" or count <= 4 and "M" or "B" (0 = none); one MeshPart per pad
   from `InsertService:CreateMeshPartAsync` (cached per size, cloned), TextureID set, Color = `Tokens.colors.white`, SmoothPlastic,
   Anchored, no collide/query/touch, CastShadow false; `CFrame = pad.CFrame * CFrame.new(0, pad.Size.Y / 2 + size.Y / 2, 0)`, turned
   90 deg about Y when `pad.Size.X > pad.Size.Z` (the back-row pads); replace it only when the size changes; keep the slabs as the
   fallback while ids are 0 or the mesh fails (the arrow's pattern). Not a kit piece: `KIT_TRIS` does not change for it.
   Triangles: 340 per full pad; a full plot (17 pads) is 5,780; RenderFidelity Automatic lets the engine drop detail at range.

## On-screen list for the main session (UNVERIFIED until looked at; `computer` then `studio`)
- `ProbeHillStuds.lua` at Y 400 over the origin (desktop view, then a phone-size device): A, B, C side by side. Studs square and even
  on ledges and risers; tinted grass green (not white or grey); C: no smears on perpendicular faces. Pick one; remove the probe.
- After the rebuild: a hub gate view and zone 1 / zone 2 lane views: hill studs read as the world's studs, not windows, roughly 1.5-2x
  the wall studs on band 1 and the zones; hill colour not visibly darker than the matching wall caps; band 2 from the hub.
- Mounds on the wall caps up close (1:1 with the cap's studs) and zone 2's dunes.
- A plot with cash at 1-2, 3-4, 5-6 stacks: S/M/B sit on the pad, inside its edges, under the `$N` label, read as cash from the
  default camera on a phone; back-row pads turned.

## Orchestrator: import, probe, rebuild and look (2026-11-30 08:53-08:58)
- Imported through Studio's Import, Creator = the group (GetProductInfo Group:432262304): Hill_Step 80747186811478, Hill_Step_W 93449025465359,
  Mound_Step 110676821688203, CashPile_S 108300744517076, CashPile_M 95367516286614, CashPile_B 121316088414700. The cash meshes came in with TextureID
  107484821578647 (the existing atlas; no new image). Templates in ServerStorage.KitScratch.
- Probe looked at on screen: A (SurfaceAppearance, TintMask) draws evenly sized square studs tinted the hill colour on ledges and risers; B (MaterialVariant) draws
  a finer 1-stud pattern; C like A. Chose A (the pitch is set per mesh). Probe removed.
- Applied: Dressing ids (+Hill_Step_W), stub, KIT_TRIS, F.mesh copies the colour into the SurfaceAppearance, BuildSky band 2 -> Hill_Step_W, zone 2 dunes stood the
  long way, SetupHillStuds run, full rebuild. In the place: 44 Hill_Step, 10 Hill_Step_W, 30 Mound_Step, all with the SurfaceAppearance, 0 kit_d meshes.
- Checks: every build 0 failed; WorldHub 25/0, World 39/0, WorldSky 14/0 (distinct mesh ids limit 10 -> 11, M6-ORC-STUD; modelled triangles 15,872), WorldZ1-6 pass,
  HazardWay 32/0. SeatOnHills now waits for the new mesh's collision and needs 3 of 5 samples (the kit_e hills have a collision gap under one corner): 0 failed.
- Looked (edit, desktop): hub back hills from above (studded terraces, tree seated on the flat top), zone 2 from the lane at player height (studded hill with the
  cactus above the wall). NOT looked at: other zones, mounds and dunes up close, play mode, phone, in-view triangles. Cash piles: imported only, not in the game yet.
- Saved to Roblox 08:58:38 (this save also carries the pets fix M6-PET-1/2 and the zone strip M6-ZS, both unlooked on screen).

## Cash pile in the game (scripter-m6cash, 2026-11-30)
Built as the record says. `Skins/brickbrawl/Models.lua` `M.cashPile = { S = 108300744517076, M = 95367516286614, B = 121316088414700, textureId = 107484821578647 }`,
stub zeros. `Controllers/Base.lua`: one MeshPart per pad (`InsertService:CreateMeshPartAsync`, three templates made once, loads started in `Base.init`, cloned per pad),
white Color, SmoothPlastic, the atlas as TextureID, anchored, no collide / query / touch / shadow, in `HFB_ClientFx`; S for 1-2 stacks, M for 3-4, B for 5-6;
`pad.CFrame * (0, pad top + height / 2, 0)`, turned 90 deg on pads with X > Z (back row). Replaced only when the size changes. The old green slabs are the fallback while
an id is 0 (stub) or the load fails or has not finished. The pad part, the collect rule (server, 4 studs) and the `$N` label (same WorldLabel, offset 3.5) are untouched:
the label's bottom is 2.90 over the pad's centre, the B pile's top 2.42, so no change was needed. No server change, no new sound key.
Pops (`Config.Base.PILE`, values taken from `Feel.GLOVE.POP.two` / `UiFun.COUNT.POP` 1.12 and the 0.08-0.09 s settles, rounded to 0.1 s): a new size starts at 1.12 x its size and settles
(scaled about its bottom edge, so it stays on the pad); a collect (or the owner leaving: Base.State empties the spot) pops the pile up to 1.12 x while it fades out, then destroys it.
`Base.snapshot().pads[key]` gained a 4th entry (the size shown); `[3]` still counts slabs. Seams for checks: `Base.pileSize`, `pileStates`, `testPad`, `testStack`, `testPile`, `testFree`.
Config: `Config.Base.PILE = { S_MAX = 2, M_MAX = 4, POP_SCALE = 1.12, POP_T = 0.1 }`.

### Rows, before and after (`studio/checks/CashPile.lua`, edit mode, new)
Before (the place still had the old code): 2 FAIL (Base has no pile logic or seams; no `Config.Base.PILE`), the rest not reachable. After: **102 PASS, 0 FAIL**:
- skins: brickbrawl ids and atlas, stub zeros, same Models keys; the three meshes load (`ready`, 0.2-0.4 s).
- S / M / B at 1-2 / 3-4 / 5-6 stacks (`Base.pileSize` and on both a 3 x 8 side pad and an 8 x 3 back-row pad, every count 1..6): bottom on the pad top (0.000), inside the footprint
  (B 2.86 x 7.74 on 3 x 8 and 8 x 3), long side along the pad's long side, centred on the pad (0.00, 0.00).
- flags (anchored, no collide / query / touch / shadow), white Color, TextureID the m6b atlas, SmoothPlastic, parented to the fx folder.
- the `$N` label is above the B pile (bottom 2.90 vs top 2.42), still on the pad.
- 60 mixed updates leave exactly one MeshPart per pad and no slabs; 5 then 6 keeps the same instance.
- pops: a new size starts at 1.120 x and settles; a collect releases the pad's model at once, pops it out, and 0.35 s later nothing is left; after the pad is released nothing is left.
- fallback: ids 0 give 1..6 green slabs and no model; a failing mesh id (`1`) ends `failed` with 6 slabs; the skin's own row again shows the model and no slabs.
- nothing of the check left in the fx folder.
Reruns, all after the change: ContractM6 42/0, CheckSkin 13/0 (HFB_ForceSkin disarmed), play (stand-in profile, `HFB_SaveOff`, guard on): Base/a 39/0, Base/b 15/0, Offline/a 20/0, Offline/b 9/0.
Scans: check_skin 0 hits, check_assets 564 ids / 564 recorded / **0 missing**, check_guard 0, check_labels 0, check_streaming 0, check_nosteal 0.
Not rerun: the other `Plots8` / `Feel*` checks (they do not touch the pad stack; no change to what they read).

### One play run on the real client (stand-in profile; probe `studio/checks/CashPileProbe.client.lua`, installed by hand and removed)
`z1_t1` on spot 1 (side pad) and spot 13 (back row), `HFB_ClockOffset` 1000 / 3000 / 6500 at 3 s steps, then the avatar onto pad 1. The client drew: S (pads at $1,003-$1,006,
size 2.8 x 0.7 x 4.9), M at $3,006 (2.8 x 1.3 x 5.8), B at $6,509 (2.9 x 1.9 x 7.7), bottom 0.00 over each pad's top, centred, one MeshPart per pad, no slabs; on the collect (+$6,513) pad 1's pile
was gone within 0.5 s and pad 13's stayed. Server console: no errors, no `[HFB]` warnings from this change.

### On-screen list for the orchestrator (UNVERIFIED until someone has looked; a subagent has no computer use)
1. Edit mode is enough to look: in a play session on the stand-in profile (`HFB_SaveOff = true` before play; remove `HFB_StartAtReviewLine` first and put it back to true after), in the
   command bar of the server side: `workspace:SetAttribute("HFB_GrantBoss","z1_t1,to=1")` and again `"z1_t1,to=13"` (a back-row pad), then fill: `workspace:SetAttribute("HFB_ClockOffset", 1000)` (S),
   `3000` (M), `6500` (B). Clear `HFB_ClockOffset`, `HFB_GrantBoss` afterwards. The pile stands on the pad one second later (the label refreshes 4 times a second).
2. Camera line at one plot (Plot1; the plot is 50 x 92 from the fence): stand at the gate looking along the plot, camera about 18 studs back and 12 up (the default phone camera): look at pad 1 (the side row, x about 10)
   and pad 13 (the back row, y 78): S low and flat, M a thicker stack, B the tall pile with the loose bill and coins.
3. Look for: the pile lying along the pad (back row turned), standing on the pad (no gap, no sinking), the `$N` label clear above the B pile (0.5 stud), bills and coins readable as cash at 15-30 studs,
   the pop when the size changes (S to M to B), and the pile popping and fading when you walk onto the pad. Z-fighting on the pad top under the flat bills (the pile's bottom is at the pad's top).
4. Not looked at by the scripter: any of it on screen, a phone, the look in Roblox lighting. Mesh pivots read as the bounding box centre (the numbers above say so), so no offset is expected.
