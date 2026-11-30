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
