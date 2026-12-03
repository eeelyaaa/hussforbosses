# Audio upload queue, 2026-12-02 (audio-specialist, M75-SND): M7's 17 pending renders and M7.5's 20, one ordered list
For the main session's one sitting. All files are earshot renders of ours (no licence question), upload to group 432262304 with the licence box ticked, then grant the experience. Upload only after the manager's picks or under the build's upload allowance (`approval.md`); the defaults are A on each listening page (`assets-src/audio/m7/candidates/index.html`, `assets-src/audio/m75/candidates/index.html`).

## Quota arithmetic
- Audio quota 1,894 of 2,000 used until 2026-12-12 (`build-state.md`): **106 left before these**.
- M7 part one: 17 files -> 89 left. M7.5: 20 files -> **69 left** after both (37 files in all).
- Must-have first, cut from the bottom: the first 23 rows (8 M7 giant-room files + 9 M7.5 must-haves + 6 M7 callouts) cost 23 and leave 83. Rows 24 to 37 are the nice-to-have and the last M7 group: each has an uploaded fall-back or silence meanwhile, so a short quota drops them, not the top.
- The cheapest cuts are `voice_z7` (3 files) and `thud_bag7` (2): the family rules play `voice_z1` and the M1 thud set.
- If the quota must hold a reserve for re-takes after the manager's picks, the 69 left is the reserve.

## Order
`Paste into` is in `Skins/brickbrawl/Sounds.lua`: `m7` rows for M7 files, `m75` rows for M7.5 files; `ids[n]` = take n (the file's number). The stub skin stays 0.
| # | File | Key | Take n | Paste into | Rank |
|---|---|---|---|---|---|
| 1 | `assets-src/audio/m7/final/giant_arrive_1.wav` | `giant_arrive` | 1 | `m7.giant_arrive.ids[1]` | M7 must |
| 2 | `assets-src/audio/m7/final/giant_step_1.wav` | `giant_step` | 1 | `m7.giant_step.ids[1]` | M7 must |
| 3 | `assets-src/audio/m7/final/giant_step_2.wav` | `giant_step` | 2 | `m7.giant_step.ids[2]` | M7 must |
| 4 | `assets-src/audio/m7/final/giant_step_3.wav` | `giant_step` | 3 | `m7.giant_step.ids[3]` | M7 must |
| 5 | `assets-src/audio/m7/final/giant_step_4.wav` | `giant_step` | 4 | `m7.giant_step.ids[4]` | M7 must |
| 6 | `assets-src/audio/m7/final/giant_slam_1.wav` | `giant_slam` | 1 | `m7.giant_slam.ids[1]` | M7 must |
| 7 | `assets-src/audio/m7/final/giant_down_1.wav` | `giant_down` | 1 | `m7.giant_down.ids[1]` | M7 must |
| 8 | `assets-src/audio/m7/final/giant_climb_1.wav` | `giant_climb` | 1 | `m7.giant_climb.ids[1]` | M7 must |
| 9 | `assets-src/audio/m75/final/bed_z7_1.wav` | `bed_z7` | 1 | `m75.bed_z7.ids[1]` | M7.5 must |
| 10 | `assets-src/audio/m75/final/gate7_open_1.wav` | `gate7_open` | 1 | `m75.gate7_open.ids[1]` | M7.5 must |
| 11 | `assets-src/audio/m75/final/stomp_warn_1.wav` | `stomp_warn` | 1 | `m75.stomp_warn.ids[1]` | M7.5 must |
| 12 | `assets-src/audio/m75/final/stomp_foot_1.wav` | `stomp_foot` | 1 | `m75.stomp_foot.ids[1]` | M7.5 must |
| 13 | `assets-src/audio/m75/final/stomp_foot_2.wav` | `stomp_foot` | 2 | `m75.stomp_foot.ids[2]` | M7.5 must |
| 14 | `assets-src/audio/m75/final/stampede_start_1.wav` | `stampede_start` | 1 | `m75.stampede_start.ids[1]` | M7.5 must |
| 15 | `assets-src/audio/m75/final/stampede_scatter_1.wav` | `stampede_scatter` | 1 | `m75.stampede_scatter.ids[1]` | M7.5 must |
| 16 | `assets-src/audio/m75/final/rex_collapse_1.wav` | `rex_collapse` | 1 | `m75.rex_collapse.ids[1]` | M7.5 must |
| 17 | `assets-src/audio/m75/final/panda_slap_1.wav` | `panda_slap` | 1 | `m75.panda_slap.ids[1]` | M7.5 must |
| 18 | `assets-src/audio/m7/final/giant_rumble_1.wav` | `giant_rumble` | 1 | `m7.giant_rumble.ids[1]` | M7 must |
| 19 | `assets-src/audio/m7/final/giant_here_1.wav` | `giant_here` | 1 | `m7.giant_here.ids[1]` | M7 must |
| 20 | `assets-src/audio/m7/final/giant_win_1.wav` | `giant_win` | 1 | `m7.giant_win.ids[1]` | M7 must |
| 21 | `assets-src/audio/m7/final/meter_full_1.wav` | `meter_full` | 1 | `m7.meter_full.ids[1]` | M7 must |
| 22 | `assets-src/audio/m7/final/underdog_1.wav` | `underdog` | 1 | `m7.underdog.ids[1]` | M7 must |
| 23 | `assets-src/audio/m7/final/zone_ready_1.wav` | `zone_ready` | 1 | `m7.zone_ready.ids[1]` | M7 must |
| 24 | `assets-src/audio/m75/final/stampede_loop_1.wav` | `stampede_loop` | 1 | `m75.stampede_loop.ids[1]` | M7.5 nice |
| 25 | `assets-src/audio/m75/final/panda_dash_1.wav` | `panda_dash` | 1 | `m75.panda_dash.ids[1]` | M7.5 nice |
| 26 | `assets-src/audio/m75/final/panda_scary_1.wav` | `panda_scary` | 1 | `m75.panda_scary.ids[1]` | M7.5 nice |
| 27 | `assets-src/audio/m75/final/voice_z7_1.wav` | `voice_z7` | 1 | `m75.voice_z7.ids[1]` | M7.5 nice |
| 28 | `assets-src/audio/m75/final/voice_z7_2.wav` | `voice_z7` | 2 | `m75.voice_z7.ids[2]` | M7.5 nice |
| 29 | `assets-src/audio/m75/final/voice_z7_3.wav` | `voice_z7` | 3 | `m75.voice_z7.ids[3]` | M7.5 nice |
| 30 | `assets-src/audio/m75/final/element_z7_1.wav` | `element_z7` | 1 | `m75.element_z7.ids[1]` | M7.5 nice |
| 31 | `assets-src/audio/m75/final/element_z7_2.wav` | `element_z7` | 2 | `m75.element_z7.ids[2]` | M7.5 nice |
| 32 | `assets-src/audio/m75/final/thud_bag7_1.wav` | `thud_bag7` | 1 | `m75.thud_bag7.ids[1]` | M7.5 nice |
| 33 | `assets-src/audio/m75/final/thud_bag7_2.wav` | `thud_bag7` | 2 | `m75.thud_bag7.ids[2]` | M7.5 nice |
| 34 | `assets-src/audio/m75/final/sig_rattle_1.wav` | `sig_rattle` | 1 | `m75.sig_rattle.ids[1]` | M7.5 nice |
| 35 | `assets-src/audio/m7/final/giant_keep_1.wav` | `giant_keep` | 1 | `m7.giant_keep.ids[1]` | M7 nice |
| 36 | `assets-src/audio/m7/final/giant_yawn_1.wav` | `giant_yawn` | 1 | `m7.giant_yawn.ids[1]` | M7 nice |
| 37 | `assets-src/audio/m7/final/giant_leave_1.wav` | `giant_leave` | 1 | `m7.giant_leave.ids[1]` | M7 nice |

## After each upload (as both lists say)
Record id, source (`tools/audio/m7_build.py` / `m75_build.py`), uploader and group owner in `team/assets.md`; read the owner back (`GetProductInfo` creator = group 432262304); `ContentProvider:PreloadAsync` status Success; paste the id. After the last one run `studio/checks/AudioM7.lua`, `AudioM75.lua` (both load every non-zero id) and the M4 to M6 checks. A key with an id of 0 never requests a load: it plays its PROVISIONAL fall-back (`Config.Audio.M7.FALLBACK`, `Config.Audio.M75.FALLBACK`) or the family rule, so a partial upload is safe in any order.
Per-file details: `assets-src/audio/m7/upload-list.md`, `assets-src/audio/m75/upload-list.md`, measurements in each folder's `measurements.json`.
