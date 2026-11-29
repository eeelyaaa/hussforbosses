# M5-Z-3: the roam client for the longer zones (scripter-z3, 2026-11-28)
Nothing run: no Studio lock in this wave (common rule 4). Scans after the last edit: check_guard 142/0, check_skin 0 hits (one LEX note: `Skins/stub/init.lua:63` is not mine), check_streaming, check_labels, check_nosteal, check_assets clean.

## What changed
- `Controllers/BossVisuals.lua`
  - Draw distance from Config: `CREATE_DIST = max(150, ROOM_END - ROOM_START + 20)` (190 on M5 rooms), `DESTROY_DIST = CREATE + 50`. The section rule `visibleFrom` already reads `ROAM.FALLBACK_AREA` (gate n = GATE_FIRST + GATE_STEP (n-1)), so it follows the flip with no literal: hub (and any room behind a wall) draws only what the sight line through every gate opening reaches. Walk budget (12), tag rank (6), shadows unchanged: fewer roamers (19 live of 6 zones vs 30) means less, not more.
  - Respawn / return pop: `rec.born` fade now `POP_S` (0.6 s, `ROAM.POP_S`) and the target rises `POP_RISE` (1.2 studs) down to its spot, quadratic ease, plus the existing spawn burst. Capture leave (`leg.x`) keeps the leave burst and fade for everyone.
  - Anchors beaten by this player (`rec.kind == "anchor"`, `isBeaten`, not in their own fight/carry hop): not drawn, leave burst unless the carry's hop already hid it; at `backAt` it is created again with the spawn burst and pop. The old 0.75 ghost stays for rolling roamers only.
  - `roamState` adds `popping`, `gone`, `kind`.
  - Tags and auras: untouched (P2 hysteresis, P6 follow). A recreated roamer builds its tag as before.
- `Controllers/Pads.lua`: no change needed (no bounds or counts in it; it only forwards Zones.Roam / RoamBeaten).
- `Controllers/Arrow.lua`: the voxel arrow. When `Skin.Models.arrow.meshId > 0` the MeshPart is made once with `InsertService:CreateMeshPartAsync` (texture from `textureId`), tip at the model origin, bob unchanged, spin `Config.Funnel.ARROW.SPIN_DEG_S` (90) about Y through the tip; the old cube-and-shaft arrow is drawn until then (and if the mesh fails: `snapshot().voxelState = "failed"`). The beacon column now stands on the mesh's top (`part.Size.Y`), same 48 studs and same steps (boss, home), so the cue still clears the 40-stud walls. `bossTarget` tries `ARROW.BOSS_ROAMERS` in order (z1_anchor2 then z1_anchor, skipping a beaten or absent one). `snapshot()` adds `voxel`, `voxelState`.
- `Config/Funnel.lua`: `SPIN_DEG_S = 90`, `BOSS_ROAMERS`. (`HEAD`/`SHAFT` stay until the mesh is in use; remove then, per the world-fill spec.)
- `Ui/WorldLabel.lua`: no change (tag sizes are studs; unchanged).
- `studio/checks/RoamClient.client.lua`: counts from Config (no 30), new rows: roamers inside the live region of their zone (within 1 stud), respawn pop with a fake id, capture leave burst, beaten anchor gone and back with burst. `studio/checks/PlaytestBugs.client.lua`: lane, gates and walk legs from Config (the old-coordinate list rows 36, 62-66, 320; the hub `120` at the end is the hub).

## Patches wanted in others' files (for the gate G1 / owners)
1. `Skins/brickbrawl/Models.lua` and `Skins/stub/Models.lua` (B-2 / gate; same keys in both): add `M.arrow = { meshId = 0, textureId = 0 }` (after the main session imports `assets-src/models/arrow_voxel.fbx`: meshId = the mesh asset id of `Body`, textureId = the shared M5 atlas image). Without the row Arrow.lua just draws the old arrow. Skin.lua's schema need not list it.
2. `Config/Zones.lua` (Z-2/gate), optional: `ROAM.POP_S = 0.6`, `ROAM.POP_RISE = 1.2` (BossVisuals reads them with these defaults).
3. Z-2 server contract this client relies on: capture sends `leg.x = true` to everyone, the respawn is a new roll (`leg.c`) under the same roamer id; an anchor beaten by a player arrives in `Zones.RoamBeaten` with `backAt`; zone 1's second anchor id is `z1_anchor2`.

## G1 runs and expected PASS
- RoamClient (`checks/RoamClient.lua` installer, play ~60 s now): all rows PASS, `ROAMPROBE-DONE fails=0` (the M5 world: 19 roamers expected; on the M4 world 30). New rows: "inside its zone's roam area", "new roll ... drawn with the pop", "pop ends within a second", "leaves with a burst", "gone after the leave", "respawn ... pops in", "fake dropped", "beaten anchor vanishes", "comes back with the spawn burst and the pop".
- PlaytestBugs: keep 27/0 on the M5 world (P2 tags steady: mode changes per 10 s; P6 auras 0-offset). Walk legs now follow the room, so counts of frames may shift; the thresholds are unchanged.
- FirstSession arrow rows: `bag`, `boss` (arrow over `z1_anchor` on the M4 world; on M5 over `z1_anchor2` while it is not beaten).
- Position within 1 stud of the server at the new bounds and instance counts stable: RoamClient rows 2, 2b and 6.

## On-screen list for the orchestrator (phone emulator 874x402 then 640x300)
1. Zone 1, walk end to end: roamers appear at about 190 studs without a visible pop at the room's far end; none show through walls from the hub except through the gate opening.
2. Win a fight on the bag boss (`HFB_SetPower` high): after the carry hop the bag boss is gone for you (burst) and returns within 10 s with a burst and a small rise. Capture of a rolling roamer by another player: it leaves with a burst for everyone, a new roll rises in 6 s later.
3. Tags steady for 20 s with four roamers near (`HFB_ForceRoam`): no flicker; auras follow in zone 6.
4. The arrow (after the import and the Models row): a spinning cube-built arrow with the beam over it, visible above the hub walls on the boss and home steps; bobbing, no squash.

## UNVERIFIED
Everything above (Studio unavailable by rule; no Luau parser here, code re-read). `CreateMeshPartAsync` from a client LocalScript with a group-owned mesh: assumed allowed (docs digest not refreshed here); falls back to the old arrow if it throws. The mesh's bounding box is assumed to stand on the model origin (tip at the bottom) as the B-1 import brief says; if the importer centres it, shift `v.CFrame` in `build()`. The stand-in z1_t0 is the existing Models row (z3_t3 at tier 1's height), drawn by the existing stand-in path, unchanged.
