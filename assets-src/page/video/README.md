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
