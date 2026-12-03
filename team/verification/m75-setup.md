# M75-SETUP: the eleven creatures made real (animator-vfx `animator-m75setup`, 2026-12-02 night)

Studio turn 22:07:57 to 22:13:42 (edit mode, lock held; waited from 21:35). No play, no flag left set, nothing saved, nothing committed.

## What changed
- `Skins/brickbrawl/Models.lua`: the ten W1 stand-in rows replaced by real rows (standIn false, `Boss_<id>`, 78 mesh ids from `m75-model-import.md` cross-checked by script, textureId 108460924455373, neon pieces for z7_t3b Sig, z7_t4b Body+TailB, z7_t5 Body+Upper, z7_t6 Body+Head) and a new `sp_scrap` row (bodyType 1, H 6.8 = the moves' H; built 5.98; spot height stays `Config.Specials.ROWS.sp_scrap.height` 6). `Skins/stub/Models.lua`: same keys, ids 0.
- `Skins/*/Icons.lua`: `zone7` (0, badge upload owed), `portraitZ7T1..T6`, `T1b..T4b`, `portraitSpScrap` (all 0: the Boss panel / reveal / Book draw the REAL MODEL in a viewport, like Champ Roo and the giant; no placeholder art). Stub has the same keys.
- `studio/data/<id>.groups.lua` x11 (copied from `assets-src/models/m7/<id>.groups.json`; NOT `sync_group_data.py --write`, which is still unsafe for 26 other files).
- `studio/SetupBosses.lua`: builds the eleven (exact `<id>_atlas` source, white/SmoothPlastic always, flat Motor6D per group, neon welded to groups, built height within 15% of H, feet check). sp_scrap goes on Z1's Fixed pad like the giant and is held out by `FlagWorld.applyTemplates` while RED_PANDA is off. Zone 7 has no pad: the ten are built into `ServerStorage.FlagWorld.ZONE7.Z7Templates` (Folder tagged `HFB_BossPad`, so BossVisuals never draws them and BossFx gives no aura; 5 x 2 grid, 14 studs apart, floor Y 0, Z gate7+90/114), which FlagWorld parents into Workspace only while ZONE7 is shown. The `BossStandIns` count now counts zones 1..6 only and expects 0.
- `studio/checks/StandIns.lua`: new block E (none of the eleven is a stand-in in either skin; `Skin.standInIds()` empty; the eleven resolve to themselves at scale 1).
- `studio/checks/Z7Setup.lua` (new).

## Results (Studio edit mode)
| Run | Result |
|---|---|
| SetupBosses | PASS, 0 failed (all 1600 log lines; the eleven: bounding heights 4.20 / 4.40 / 5.94 / 10.12 wide wings 5.28 / 6.76 / 7.54 / 8.06 / 7.28 / 10.80 / 15.20 / panda 5.98; lowest corner 0.000 for all) |
| Z7Setup | PASS, 103 passed, 0 failed (rows both skins, 11 templates, 79 group-owned ids via GetProductInfo, Live-safety through FlagWorld) |
| StandIns | PASS, 17 passed, 0 failed |
| CheckSkin | PASS, 13 passed, 0 failed; repo scan `tools/check_skin.py` 0 hits; `check_guard.py` 0 missing |
| Z7Moves (first run, not mine) | 143 PASS, 9 FAIL (below) |

Flag-off proof (Z7Setup D): ZONE7 off = 0 `Boss_z7_*` in Workspace / ReplicatedStorage / StarterGui / Lighting / StarterPack / ReplicatedFirst / StarterPlayer, the ten wait in ServerStorage, 0 tagged in Workspace; ZONE7 on = the ten in `Workspace.FlagWorld.ZONE7.Z7Templates`, tagged HFB_Boss, Persistent; RED_PANDA off = `Boss_sp_scrap` held in `ServerStorage.HFB_FlagTemplates`, on = back on Z1's Fixed pad. Hooks left: none.

## Z7Moves first-run failures (files not mine)
1. A4 z7_t2 (WingR/WingL) and A4 z7_t4 (TailA/TailB), C1 z7_t2 (LegL/LegR "not on the model"): a CHECK bug, `realGroups` in `Z7Moves.lua` finds the model by substring (`d.Name:find(id, 1, true)`), so `z7_t2` reads `z7_t2b_atlas` (Swoop Ptero) and `z7_t4` reads `z7_t4b_atlas`. Fix: look up `scratch:FindFirstChild(id .. "_atlas")` first. The real z7_t2 / z7_t4 models have LegL/LegR (Z7Setup confirms).
2. E2 walk: z7_t3 (lowest foot 0.0678 H, fewest plant 22/96), z7_t4b (0.0443 H, 24/96), z7_t5 (0.0431 H, 30/96), z7_t2 (0.125 H, 0/96): the walk cycles lift feet over the 0.02 H line / plant under 40%. Move tables (animator M75-MOVES); z7_t2's 0/96 may also follow from the model mix-up in 1.
3. "overlay ends at rest": z7_t2 and z7_t4 `cheer`, `gloat`, `lastHeart`, `strikeLast` leave Head off its seam (probably also the Head pivot read of the wrong model in 1; recheck after the fix).

## Lines for other owners
- `Shared/Ids.lua` line 55: `table.insert(Ids.SPECIALS, "sp_scrap")` is still a comment (M75-PANDA-JOIN not landed when I checked); `PORTRAIT_SPECIAL.sp_scrap = "portraitSpScrap"` IS there. sp_scrap's Models row is ready for it.
- The aura rule for tiers 5 and 6 (Tower Neck, Rumble Rex) is a skin Effects row (`Skins/*/Effects.lua`, not mine): not done here.
- `Config.Specials.ROWS.sp_scrap.height` (6) is not read anywhere I could find (`grep .height` finds only Giant's SPOT_HEIGHT); the placed panda will draw at the row's H 6.8 unless Base scales by it. Tell scripter C / UI.
- `WorldZ7` was not re-run: it asserts names (not an exact count) in ZONE7, so the extra `Z7Templates` child should pass, but its z-fight scan runs with ZONE7 on and now sees ten template models standing on the floor top at Y 0 (feet faces face down, not coplanar with the floor top): NOT RUN, run it once.
- Checks that count `HFB_BossPad` models (BuildStrip: 24) see 25 while ZONE7 is shown (Studio default on). Six-zone regressions already run with the hook forcing ZONE7 off.
- The `BossStandIns` folder is rebuilt EMPTY (0 stand-ins left in the game).

## Owed
- Uploads (manager-todo): `zone7` badge icon and ten portrait renders + `portraitSpScrap` (optional: the real-model viewport draws meanwhile).
- The place is not saved since SetupBosses: `ServerStorage.FlagWorld.ZONE7.Z7Templates`, `Boss_sp_scrap` on Z1's Fixed pad and `ServerStorage.BossScratch` meshes exist only in the open place until the manager saves.

## On-screen checks (main session; UNVERIFIED, nobody has looked)
Template models are hidden to clients by design, so look at them in edit mode (Explorer: ServerStorage.FlagWorld.ZONE7.Z7Templates, or move the camera there with ZONE7 hook on) beside an R15 avatar:
1. Size: Rex about 2.9 avatars tall, Munch Fern and Nip Raptor below the shoulder, panda about avatar height, Swoop Ptero wings 10 studs wide.
2. Colours not grey, atlas cells crisp.
3. Neon reads amber (not white) on Sail Back's sail, Spike Stego's plates, Tower Neck's back spots, Rex's spikes; no glow on faces.
4. Feet on the floor (no toes in it), Rex's gloves red, panda's mitts cream with tape band, ringed tail.
5. Viewport portraits (Boss panel / reveal) show the real model for the ten and the panda (needs the UI task landed).
