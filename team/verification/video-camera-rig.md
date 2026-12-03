# Video camera rig (scripter, 2026-12-03; vault/proposals/2026-12-03-video-producer.md V1, V2)

Studio-only helper code, installed by `studio/BuildPhotoMode.lua`, removed by `studio/RemovePhotoMode.lua`. Nothing in `src/` changed except the six hook rows in `Shared/TestHooks.lua` (listed in `team/test-hooks.md`).

Files: `studio/photo/CamRig.lua` (pure maths), `studio/photo/Shots.lua` (shot list as data), `studio/photo/Client.lua` / `Server.lua` (`HFB_Photo = shot`), `studio/checks/CamRig.lua`.

## Play a shot (set in edit mode, then Play; HFB_SaveOff = true as for every photo shot)
- `HFB_Photo = "shot"`, `HFB_PhotoShot = "lane_low"` (names: lane_low, lane_zone1..7, bag_push, boss_orbit, boss_push, carry_follow, base_rise, titan_reveal)
- quarter speed: `HFB_PhotoTimeScale = 0.25`; vertical: `HFB_PhotoRot90 = true` (capture a 1920x1080 viewport, then `ffmpeg -vf transpose=1`)
- frame step: `HFB_PhotoFrame = n`, `HFB_PhotoFps = 60`; the player attribute `HFB_PhotoFrameShown` equals n once that frame is on screen
- boss shots: `HFB_PhotoBossId = "z3_t6"`; length override: `HFB_PhotoSeconds`; key 0 restarts.

## Results
Edit-mode run 2026-12-03 under the studio lock (`checks/CamRig.lua`): ALL PASS, 37 checks, 0 failed (speed worst 0.72%; C1 limits 0.05 studs, 0.25 deg, 0.35 deg fov at 240 Hz; bank peak 96% of clamp; fov 40..80 at 16:9, max 96.4 for rot90 at 4:3; rot90 projection error 2e-6; determinism; clipping of all 14 shots, plots 1-8, zone 7 included).
First run found real clips (Giant's fist in zone 1, zone 7 pad bosses, boss orbit/push radius, low camera on Titan reveal): fixed in `Shots.lua`.
`BuildPhotoMode.lua` installed (all rows PASS), then `RemovePhotoMode.lua` run, `PreSaveFlagWorld` SAFE TO SAVE, no HFB_Photo attributes left.
UNVERIFIED (no play session was allowed): `HFB_Photo = shot` in play (client wiring, server set-ups for bag_push, carry_follow, base_rise, titan_reveal, boss shots), frame-step capture, carry_follow walking, streaming at lane speed.
