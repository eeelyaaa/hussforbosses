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

## Import DONE (main session, 2026-12-02 10:12-10:13 local)
File > Import, preset Studio Default, Creator Huss for Bosses, Scale Unit Stud, Scale 1, Merge Meshes off, Set Pivot to Scene Origin on;
File Dimensions 36.40 x 28.70 x 14.70, polygon count 11,724 (atlas). Both models moved to `ServerStorage.BossScratch` as
`sp_giant_atlas` and `sp_giant_neon`. Read back with GetProductInfo: every mesh `Group:432262304`.
| Part | MeshId | Size |
|---|---|---|
| Body | 75560447697384 | 21 x 21.7 x 14.7 |
| FistL | 135119128654217 | 9.1 x 13.3 x 7.7 |
| FistR | 117492775478339 | 9.1 x 13.3 x 7.7 |
| Sig | 115298731416138 | 5.6 x 7.7 x 4.9 |
| Body_Neon | 140095054117459 | 7 x 2.1 x 0.001 |
Texture (one id for both files): 78242115033255 (the Output showed a transient "content representation is being generated" for it).
Not done yet (W3 task): the real Models.lua row replacing the STAND-IN, Body_Neon untextured with the skin colour, a Head joint
(StreamingEnabled), SetupBosses template `Boss_sp_giant`, the on-screen look and the perf measurement. Place NOT saved since the import.

## W3 wiring (scripter-giantwire, 2026-12-02; Studio lock `scripter-giantwire`; DevSync 255 files; stand-in profile `HFB_SaveOff` + `HFB_AgentGuard` last, read back)
**Changed.** `Skins/brickbrawl/Models.lua` and `Skins/stub/Models.lua`: the STAND-IN `sp_giant` row replaced by the real one (standIn false, bodyType 1,
heightStuds 28, groups Body/FistL/FistR/Sig with the five mesh ids above, `neon = { Body = 140095054117459 }`, textureId 78242115033255; stub = same keys, ids 0).
`Skins/*/Effects.lua`: `creatureFx.sp_giant = { eye = #FFF0A6 }` (stub: grey; no main/accent, so no aura). `studio/SetupBosses.lua`: the row is picked up by its
"every real row" loop; Body_Neon is built UNTEXTURED (TextureID "", Color = the skin's `eye`, Material Neon, welded to Body) so Controllers/Giant can take the eyes dark;
an EMPTY `Head` (0.2 stud invisible part, Motor6D to Body at the face step, (0,12,-6.8)) is added for `sp_giant` only. `studio/data/sp_giant.groups.lua` added by hand
(tools/sync_group_data.py was NOT run again: it rewrites studio/data from a stale source list and 404'd the batch B/C setups; see lessons). `team/assets.md` rows updated.
**Head: joint chosen, not the BossMoves exemption.** `Controllers/BossVisuals.complete` (the template capture) ALSO requires Head, so with only a BossMoves exemption the
giant's template is never captured and nothing is drawn (ReleaseUi U2 showed it: silhouette). One empty Head satisfies both without touching either controller.
`Boss_sp_giant` on Z1's Fixed pad: 36.40 x 28.70 x 14.70, H 28, feet on the pad (0.000), Persistent, tag HFB_Boss, 4 matte MeshParts + Body_Neon + Head; Body_Neon colour (1, 0.941, 0.651), TextureID "".
No coplanar bounding-box faces between any two groups (0 of 10 pairs; Sig overlaps Body's top by volume, the same as every boss). Eye quads sit in the cells the Body mesh leaves out (builder filters neon fills out of Body), so no duplicate faces.
Roamer: `Roam.extent` GiantA a6 "28 studs tall, 28 template"; the spot copy is clamped by H (9 studs) in BossVisuals.makeModel. UNVERIFIED on screen.
**Checks (all 0 failed).** SetupBosses 0 FAIL (all 47 bosses, sp_giant 28 PASS); StandIns 13/0 (was 11/2; z1_t0 row and the template row now pass); GiantFeel edit 31/0, play P1-P11 11/0;
ContractM7 28/0; BossFx 106 lines 0 FAIL; FightBackFx 0 failures; ReleaseUi 430/0 (U2 passes with the real model view, `portraitSpGiant` stays 0); GiantA a/b/c/d 21/15/10/11 (each fresh play);
CoreLoop a 20/0, b 36/0; FlagsOffM7 11/0 (26 flags forced off). z-fighting on group seams: numeric (above) only; UNVERIFIED by eye.
**Perf (plan gate item 12; Studio PC, window not focused so frame time is 66.7 ms = invalid, per-frame script ms and triangles stand; Perf136 wrappers, `studio/checks/PerfGiant.client.lua`; the Titan force removed; q5, phone profile as PerfHub).**
Giant forced from the server for g1; g0 the same camera spot (g1's logged giant position 188, 0, 373). One session each.
| Window | Tris mean/max g0 -> g1 | Draw calls g0 -> g1 | Client scripts ms/frame g0 -> g1 |
|---|---|---|---|
| Hub gate looking down the lane | 85.2k/89.0k -> 122.8k/124.9k (+37.6k) | 86 -> 103 | 1.84 -> 2.12 |
| Zone 1, 46 studs in front of the giant | 89.6k/89.9k -> 113.4k/137.1k (+23.9k) | 74 -> 102 | 2.35 -> 2.70 (BossMoves 0.61 -> 0.72, BossFx 0 -> 0.21) |
| Zone 1 turned away (giant loaded, out of view) | 76.6k/85.2k -> 82.0k/92.9k (+5.4k) | 95 -> 98 | 2.71 -> 2.62 |
Notes: the giant is 11,724 triangles; +23.9k in view is about twice that (the boss Highlight outline draws it again; assumption, not measured). The hub +37.6k is more than the model alone: baselines move
5-10k between sessions at the same spot (an earlier g0 read 94k), so read it as "the giant is visible from the hub gate". Client script ms is above the M6 2 ms budget in BOTH columns (the wrapped
Studio build, 15 fps window), so the giant's own share is +0.28 hub, +0.35 zone 1 (about +0.1 BossMoves, +0.2 BossFx), not the totals. One run each: the performance read decides. The first g1 attempts had no giant
(the listener's force code sits after its endless loop; fixed with a separate forcing script, removed after).
**Left:** Studio in edit mode, Workspace attributes `HussForBosses` only, TmpChecks / probes / perf listener removed, src re-synced (255 files). Place NOT saved. The `studio` lease had lapsed by the end (release said "not held").

## Camera lines for the orchestrator (computer use; giant in zone 1 needs GIANT + BOSS_HOURS on, `HFB_GiantForce = "start,s=900"` in play, or `HFB_GiantShow` for the moments)
1. Zone 1, camera 46 studs in front of the giant (it stands still 2.5 s after it arrives, then walks), next to an R15 avatar at 15 studs: scale reads (avatar knee-high to a step), three grass steps, slate base, fists as wide as the face, tree on top; no grey meshes, atlas not smeared, matte (no studs).
2. Same view, eyes: dark during the climb, flicker on at 1.85 s after the landing, then pale yellow `#FFF0A6` and the only glow; brow one cube proud; teeth square. From 90 degrees to the side the eyes are flat quads: check they do not float off the step or vanish edge-on.
3. Overhangs: grass ledges over the cliff on the steps and fists read as ledges, not floating strips; check the step edges at 3/4 view and from behind (z-fighting or shimmer at Sig/Body overlap, fist-arm seams at the shoulder pivots).
4. On a spot (plot, 9 studs): `HFB_SetGiant wins=1` then place it; same checks at 9 studs: eyes visible, nothing clipped, collision off.
5. Walk and fight: fists swing from the shoulder pivots (no detach), tree sways from its foot; the wind-up (both fists up) and slam do not tear the arm from the body.
6. Portraits (phone): the boss panel and reveal show the real model view (ReleaseUi U2 passed), framed whole including the fists (36 wide).
