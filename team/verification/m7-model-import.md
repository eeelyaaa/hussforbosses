# M7 W0-MOD: the giant's model (sp_giant) and its import (modeler-giant, 2026-12-02)

Look **A Grumble Hill**, PROVISIONAL until the manager picks (`requirements/m7-giant-look.md`, `manager-todo.md` "M7 looks").
Result: **model built and exported; NOT imported.** The import is `BLOCKED: main session` (steps below): the group route M6 used is
Studio's File > Import through computer use, which a subagent can't drive, and the Roblox Studio MCP failed to connect this
session. Nothing was changed in the place; the `studio` lock was not taken. No Higgsfield credits spent.

## Files (game repo)
| File | What |
|---|---|
| `tools/blender/m7_giant_specs.py` | Generator (plain python): the giant as a voxel grid (so notches can be carved), written as build_boss fills |
| `tools/blender/bosses/sp_giant.json` | The spec in build_boss format: groups Body, FistL, FistR, Sig; `neon: ["eye"]`; 409 fills, 14,183 cubes |
| `tools/blender/build_m7_giant.py` | Builder (build_boss as a library, unchanged, as `build_m6a.py`); `--render` writes the check renders |
| `tools/blender/m7_atlas_cells.json` | The giant's OWN append-only cell registry (18 colours) |
| `assets-src/models/m7/sp_giant_atlas.fbx` | Body, FistL, FistR, Sig (one mesh each, UVs into m7-atlas) |
| `assets-src/models/m7/sp_giant_neon.fbx` | Body_Neon (the eyes; Material Neon in Studio, welded to Body) |
| `assets-src/models/m7/m7-atlas.png` | 256 x 256 atlas, 32 px cells with the thin darker edge (as every boss) |
| `assets-src/models/m7/sp_giant.groups.json` | Triangles, size, pivots (Blender and Roblox numbers) |
| `assets-src/renders/m7/giant/` | `sp_giant_hero.png` (beside Star Golem at 14 studs and an avatar, the concept board's camera), `_front`, `_left34`, `_side`, `_back`, `_top`, `_pose` (fists raised 70 degrees about the shoulders, tree bent 18 degrees about its foot), `_sil` + `_sil_160` + `_sil_64`, `_teaser` (black, lit eyes) |

Rebuild: `D:/Games/steamapps/common/Blender/blender.exe -b --factory-startup --python tools/blender/build_m7_giant.py -- --render`
(after `python tools/blender/m7_giant_specs.py`).

## Numbers
- **Triangles: 11,752** (ceiling 12,000): Body 8,192, FistL 1,472, FistR 1,472, Sig 588, Body_Neon 28. Read back by re-importing both
  FBX in a fresh headless Blender (names, one UV layer, material `m7-atlas`, the same counts). One on-spot copy uses the same meshes
  scaled (contract: at most 8 in a yard).
- Size (Roblox X, Y, Z): **36.4 x 28.7 x 14.7 studs**; 41 cubes of 0.7 tall. The top step's grass is at 21.7 studs, the tree's top
  at 28.7. Wide because the fists stand out at the sides (as the concept: 58 cubes across there, 52 here).
- Cube 0.7, matte, no studs (a creature, as the brief and every boss), the atlas's thin darker cube edge. Glow: the eyes only
  (`Body_Neon`, 7 lit cubes per eye on a 4 x 3 eye with a 2 x 2 ink pupil, the brow covering one). **No tier aura** (none built).
- Face (step 2's front): eyes 4 x 3, stepped angry brow one cube proud, open mouth 14 x 4 with square white teeth on top, two
  below, pink tongue, dark-red inside. Fists 10 cubes wide, as wide as the eyes' outer span (10).

## Groups and pivots (Blender cubes -> Roblox studs offset from the model pivot; Blender (x,y,z) -> Roblox (-x,z,y))
| Group | Pivot (cubes) | Roblox offset (studs) | What |
|---|---|---|---|
| Body | 0, 0, 0 | 0, 0, 0 | the three steps, legs, face; model pivot = middle of the feet |
| FistL | 13, -1, 20 | -9.1, 14.0, -0.7 | arm + fist on the creature's left (Blender +x), swings at the shoulder (step 2's side) |
| FistR | -13, -1, 20 | 9.1, 14.0, -0.7 | mirror |
| Sig | 0, 0, 30 | 0, 21.0, 0 | the tree; sways and whips at the trunk's foot on the top step |
No `Head` group: the face stays in Body (as Chomp Frog); the brief allowed either, and a separate face block would cost seam faces
over the 12,000 line. If the animator wants a head bob, ask and it is a rebuild of the spec (one group).

## The cake look, broken (brief point 3)
Stepped corners (one- or two-cube stairs, all 12 vertical corners, not symmetric); 21 recessed slabs one cube in under the grass
so the grass ledge hangs one cube over the cliff/dirt in places; 14 grass drips one or two cubes down the faces; a darker strata
line on the cliff and slate showing at the foot of the dirt steps; notched fist corners and rock through the knuckle grass; every
step top flat. Judged in `sp_giant_hero.png` and `_left34.png` against `requirements/m7-look/giant/concept_giant_a_hero.png`.

## The shared atlases are untouched
The builder uses its own registry and PNG; `build_boss.write_atlas` is pointed at a temp directory. SHA-256 of
`atlas_cells.json`, `m5/m6a/m6b/m6c/pet_atlas_cells.json`, `boss-atlas.png`, `m5-atlas.png`, `m6/{a,b,c}/*-atlas.png` and
`m6/kit/ripple.png` taken before the first run and after the last: **identical** (12 of 12).

## Import: steps for the main session (holding `computer`, then `studio`)
The group route of `verification/m6-model-import.md` (OWN-1):
1. Studio, the Huss for Bosses place (Workspace `HussForBosses` = true). Edit mode.
2. File > Import. **Check the preset reads "Studio Default"** and Creator **Huss for Bosses** (the group) before importing.
   Folder: `C:\Users\elya\Desktop\ro-team\projects\huss-for-bosses\assets-src\models\m7`, files `"sp_giant_atlas.fbx" "sp_giant_neon.fbx"`.
   Settings as M6: Merge Meshes off, Scale Unit studs, Set Pivot to Scene Origin on. Start Import.
3. Move the two imported models into `ServerStorage.BossScratch` as `sp_giant_atlas` and `sp_giant_neon`.
4. Read back: `MarketplaceService:GetProductInfo(meshId).Creator` = `Group:432262304` for all five MeshParts; the TextureIDs.
   The importer has uploaded the atlas PNG more than once before: pick ONE texture id for both files.
5. Record the ids: the five mesh ids + the texture in `team/assets.md` (row "M7 giant" left as PENDING) and in this file.
6. Look (studio, next to a character): size against the ROOM_HEIGHT 28 the code scales to, pivots of the four groups vs the
   table above, the atlas reads (no grey, no smear), eyes Neon, collision off on meshes (as every boss), triangle count in
   the Studio stats.
7. Workspace attributes `HussForBosses` only after the session; don't save the place unless the orchestrator decides to.
Then the `Skins/brickbrawl/Models.lua` row (modeler-3d / orchestrator per the contract):
`sp_giant = { model = "Boss_sp_giant", bodyType = 1, standIn = false, heightStuds = 28 (scaled by Config.Giant), groups = { Body, FistL, FistR, Sig }, textureId = <one atlas id>, neon = { Body = <Body_Neon id> } }`.
The pivots above go to the structure side (`Moves/_geo.lua` / `Moves/sig/sp_giant.lua`, animator-vfx and scripter A).

## On-screen checks owed (main session, computer use)
- Import done and group-owned (above). UNVERIFIED until then.
- In Studio beside an R15 avatar: the giant at 28 studs in zone 1 and at 9 on a spot; the eyes Neon in Live lighting (sunny); the
  grass overhangs read as ledges, not as floating strips; no z-fighting at group seams (seams are kept faces, like every boss).
- The 64 px silhouette at the size the HUD uses (`sp_giant_sil_64.png` is the Blender read).
