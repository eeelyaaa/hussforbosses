# Promo video (orchestrator, 2026-11-30)

Music: `music/kiravale-gaming-music-593659.mp3`, supplied by the manager ("don't make the music. just use this"). Its licence is the manager's to confirm.
Measured (numpy; earshot's listening commands need an extra install): 88.4 s, about 129.2 bpm (beat 0.464 s, bar 1.857 s), -8.6 LUFS.
Shape: a build with single hits at 6.71, 10.87, 14.79 and 18.25 s; the drop at 22.18 s; full energy to 52 s; a break 52-56 s; second drop at 56 s.
Cut plan (video time = music time - 6.71 s): clips change at 0.00, 4.16, 8.08, 11.54; the drop at 15.47; then a cut every half bar or bar
(15.47, 17.33, 18.26, 19.19, 20.11, 21.04, 21.97); end card 23.8 to 26.5 with the music fading.
Capture: ffmpeg gdigrab of the Studio viewport's clean area (x 843, y 291, 984 x 554) at 30 fps, real gameplay posed by the photo helper.

## Cut v1 (2026-11-30 15:10): `promo-v1-1280x720.mp4`, 26.6 s
Clips in `clips/` (ffmpeg gdigrab, 984 x 554 at 30 fps, real gameplay posed by the photo helper, HUD off, the default boy). Music from 6.71 s, faded out at the end.
| Video time | Clip | Music |
|---|---|---|
| 0.00 - 4.16 | punch at the bag, wide | first hit |
| 4.16 - 8.08 | the base from above | second hit |
| 8.08 - 11.54 | punch at the bag, second angle | third hit |
| 11.54 - 15.47 | the Titan Bit Shark fight starts, over the shoulder | fourth hit, the build |
| 15.47 - 21.04 | Titan fight, five fast cuts between two angles | the drop, a cut every bar or half bar |
| 21.04 - 23.83 | the Titan is beaten | |
| 23.83 - 26.63 | end card: the fight picture with the HUSS FOR BOSSES wordmark | fade out |
Upscaled from 984 x 554 to 1280 x 720 (the Claude window covers the rest of the viewport during capture). No game sound: music only, as the manager asked.
Not in it: walking into a zone, the carry home, placing a boss, the HUD and hold bar. `base_v2.mp4` is unusable (the camera looks at an awning).

## Cut v2 (2026-11-30 18:20): `promo-v2-1920x1080.mp4`, 26.6 s, from the manager's own recording
Source: `C:\Users\elya\Videos\2026-11-30 15-38-12.mkv` (1920 x 1080, 60 fps, 180 s, real play with the HUD on; not copied into the repo).
What is in the recording: 0-30 s Bag Brute fight, carry home, place, boss panel; 30-48 Upgrades, Pets, Rewards; 48-77 the bag with power climbing (best 70-77);
79-85 the hub from above; 87-99 zone 1 lane; 96-110 zone 2; 105-120 zones 3-4, Roll Beetle won and dropped; 120-140 ice zone, Prickle Gecko won and dropped;
144-153 a close fight with Waddle Penguin (hearts, COUNTER); 156-180 walking back.
| Video time | Clip |
|---|---|
| 0.00 - 4.16 | the manager's recording 72.5 s: bag punching, power 327 -> 485, PERFECT |
| 4.16 - 8.08 | recording 80.0 s: the hub from above |
| 8.08 - 11.54 | recording 91.0, 97.5, 121.5 s: zone 1, zone 2 and the ice zone, a bar third each |
| 11.54 - 15.47 | recording 145.0 s: the close Waddle Penguin fight |
| 15.47 - 23.83 | the Titan Bit Shark fight and win (orchestrator's captures, as v1) |
| 23.83 - 26.63 | end card |
Known mismatch: the manager's avatar is in the first 15 s, the default boy in the shark fight. The shark clips are upscaled from 984 x 554.
Next (the manager's ask): cinematic camera moves through the whole map, ten bosses shown fast, the bag from a better angle with the power effects on screen:
a `flythrough`, `bosses` and `bagpower` mode is being added to the photo helper; then re-record and cut v3.

## Cut v3 (2026-11-30 20:11): `promo-v3-1920x1080.mp4`, 31.2 s, built by `src/build_v3.sh`
The manager's ask after v1: a cinematic camera through the whole map, ten bosses shown fast, the bag from a better angle with the power effects on screen, the shark fight as it was.
New captures (photo helper's cinematic shots, the default boy, cursor parked off the viewport): `clips/fly_v1.mp4` (down the lane through all six zones), `fly_v2.mp4` (high sweep),
`fly_v3.mp4` (hub orbit, not used), `boss_v1.mp4` / `boss_v3.mp4` (ten bosses, 0.93 s each, two sides), `bagpower_v2.mp4` (bag side view, HUD on, distance and height nudged by hand).
| Video time | Clip | Music |
|---|---|---|
| 0.00 - 4.16 | high sweep from the hub (fly_v2, 1.5x) | first hit |
| 4.16 - 11.54 | down the lane through zones 1 to 6 to the Big Bag (fly_v1, 1.37x) | second and third hits |
| 11.54 - 15.47 | the bag: Power 612 -> 637, hold bar, PERFECT (the Studio-only NOT SAVING label removed with delogo) | fourth hit, the build |
| 15.47 - 20.14 | ten bosses, one per beat (14 frames each, alternating sides) | the drop |
| 20.14 - 31.20 | the Titan Bit Shark fight, the win and the end card, as v2 from 15.47 | fade out over the last 2.5 s |
Known: the bagpower shot's scripted framing was too wide on screen (the whole bag stand must fit), so the avatar is small; the shark clips are upscaled and carry a small cursor.
The whole video is the default boy now; nothing from the manager's recording is in v3.

## Cut v4 (2026-11-30 22:11): `promo-v4-1920x1080-60fps.mp4`, 29.9 s, built by `src/build_v4.sh`
The manager after v3: "the map flythrough it should be a little lower closer to the road. add camera tilt too." and "the video was low quality. if you can make it higher somehow."
Every clip re-recorded with Studio maximised: `clips/hq/` (gitignored), 2016 x 744 at 60 fps, cropped to 1322 x 744 and scaled 1.45x to 1080p (v3 was 984 x 554 at 30 fps, scaled 1.95x).
Same cut plan as v3 with the new flythrough (V1 at Y 5 to 7 with pitch and banking, V2 from Y 55 down to 22), the shark fight recorded again from two angles
(one cut fewer, end card 2.3 s, so the whole video is under 30 s). The bag shot is cut to the avatar, bag and HUSS button; the Power and cash counters are laid back in at the top left.
The photo helper's framing box (`studio/photo/Rigs.lua` SAFE) is now x 0 to 0.90, y 0.02 to 1 for a maximised Studio.

## Cut v5 (2026-11-30 22:20): `promo-v5-1920x1080-60fps.mp4`, 29.0 s, built by `src/build_v5.sh`
The manager after v4: "instead of going down the thing twice in the beginning. do it as one long clip. going from lobby area all the way to the punching bag",
"center him punching it. why is it all the way on the left", "clip of him fighting shark is a little too long. maybe include something else or just show more bosses".
| Video time | Clip |
|---|---|
| 0.00 - 11.54 | ONE flythrough take, lobby to the Big Bag (`hq/fly_v1.mp4`, 12 s played in 11.54) |
| 11.54 - 15.47 | the bag with the avatar and bag in the middle and the real HUD in frame (`hq/bagpower_c.mp4`: the photo box set to x 0..0.55, y 0.09..1, camera nudged by hand) |
| 15.47 - 22.94 | sixteen bosses, one per beat (`hq/boss16_v1.mp4`, `boss16_v3.mp4`; the photo helper's list went from ten to sixteen) |
| 22.94 - 26.65 | the Titan Bit Shark: two beats of the fight, then the win and the capture |
| 26.65 - 28.98 | end card, music fades |

## Cut v6 (2026-12-01 09:02): `promo-v6-2560x1440-60fps.mp4`, 29.0 s, built by `src/build_v6.sh`
The manager: "can we try adding a black outline to all the bosses ... maybe we can record the video with that", "I want the video to be in 1440 instead of 1080 if possible".
The v5 cut with every clip recorded again (`clips/hq2/`, gitignored) with `BOSS_OUTLINE` on. Exported at 2560 x 1440, 60 fps. The monitor is 1080 pixels tall and
Studio's viewport gives 744 lines, so the picture is 1322 x 744 scaled 1.94x: a 1440p file, not 1440p detail. The end card is still the 1080p one from v2.
`captures/outline-off-vs-on.png`: the same boss without and with the outline.

## Roblox's page video limits (read from the upload form by the manager, 2026-12-01)
3 uploads a month; .mp4 or .mov; at most 100 MB, 60 seconds, 1920 x 1080, at least 640 x 360; 16:9; recommended 15 Mbps. The 2560 x 1440 file was refused
("Video resolution exceeds maximum limit of 1920x1080"). Upload `promo-v6-1920x1080-60fps.mp4` (`src/build_v6_1080.sh`: the same cut, 13.7 Mbps, 51 MB, 29.0 s).
