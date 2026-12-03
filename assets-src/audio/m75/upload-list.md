# M7.5 upload list (audio-specialist, M75-SM then M75-SND, 2026-12-02): 20 files, group 432262304, licence box ticked, grant the experience
Uploads are the main session's. Files in `assets-src/audio/m75/final/` (wav, stereo, the defaults = A on the listening page `candidates/index.html`). If the manager picks another candidate, upload `candidates/<NN slot>/<letter>_<n>.wav` instead; names follow `<key>_<n>`. Spec: `requirements/m75-sound-map.md`. **The ordered list across M7 and M7.5 is `assets-src/audio/upload-queue-2026-12-02.md`: use that one to upload in one sitting.**

## Where each id goes
`Skins/brickbrawl/Sounds.lua`, table `m75`: paste the uploaded asset id over the `0` at the take's position (`ids[n]`). Nothing else changes: a key stops using its PROVISIONAL fall-back the moment an id in its row is non-zero (take rows with some ids still 0 simply rotate the uploaded takes). The stub skin stays all 0 and volume 0. Loop keys (`bed_z7`, `stampede_loop`) are set `Looped` in code.

### Must-have (9 files)
| File (`assets-src/audio/m75/final/`) | Key | Take n | Paste into | Measured |
|---|---|---|---|---|
| `bed_z7_1.wav` | `bed_z7` | 1 | `m75.bed_z7.ids[1]` | 30.0 s loop, -22.0 LUFS |
| `gate7_open_1.wav` | `gate7_open` | 1 | `m75.gate7_open.ids[1]` | 2.0 s |
| `stomp_warn_1.wav` | `stomp_warn` | 1 | `m75.stomp_warn.ids[1]` | 0.90 s, ends at its loudest |
| `stomp_foot_1.wav` | `stomp_foot` | 1 | `m75.stomp_foot.ids[1]` | 0.31 s |
| `stomp_foot_2.wav` | `stomp_foot` | 2 | `m75.stomp_foot.ids[2]` | 0.31 s |
| `stampede_start_1.wav` | `stampede_start` | 1 | `m75.stampede_start.ids[1]` | 1.15 s |
| `stampede_scatter_1.wav` | `stampede_scatter` | 1 | `m75.stampede_scatter.ids[1]` | 0.68 s |
| `rex_collapse_1.wav` | `rex_collapse` | 1 | `m75.rex_collapse.ids[1]` | 1.82 s |
| `panda_slap_1.wav` | `panda_slap` | 1 | `m75.panda_slap.ids[1]` | 0.26 s |

### Nice-to-have (11 files)
| File | Key | Take n | Paste into | Measured |
|---|---|---|---|---|
| `stampede_loop_1.wav` | `stampede_loop` | 1 | `m75.stampede_loop.ids[1]` | 2.40 s loop (set Looped in code) |
| `panda_dash_1.wav` | `panda_dash` | 1 | `m75.panda_dash.ids[1]` | 0.31 s |
| `panda_scary_1.wav` | `panda_scary` | 1 | `m75.panda_scary.ids[1]` | 1.26 s |
| `voice_z7_1.wav` | `voice_z7` | 1 | `m75.voice_z7.ids[1]` | 0.39 s |
| `voice_z7_2.wav` | `voice_z7` | 2 | `m75.voice_z7.ids[2]` | 0.40 s |
| `voice_z7_3.wav` | `voice_z7` | 3 | `m75.voice_z7.ids[3]` | 0.40 s |
| `element_z7_1.wav` | `element_z7` | 1 | `m75.element_z7.ids[1]` | 0.15 s |
| `element_z7_2.wav` | `element_z7` | 2 | `m75.element_z7.ids[2]` | 0.15 s |
| `thud_bag7_1.wav` | `thud_bag7` | 1 | `m75.thud_bag7.ids[1]` | 0.31 s |
| `thud_bag7_2.wav` | `thud_bag7` | 2 | `m75.thud_bag7.ids[2]` | 0.31 s |
| `sig_rattle_1.wav` | `sig_rattle` | 1 | `m75.sig_rattle.ids[1]` | 0.65 s |

Playing while an id is 0 (all of them today): `bed_z7` -> `bed_hub`; `gate7_open` -> `chest_shake` x0.5; `stomp_warn` -> `windup_heavy` x1.1; `stomp_foot` -> `brick_thump` x0.5;
`stampede_start` -> `boost_start` x1.1; `stampede_loop` silent; `stampede_scatter` -> `pop_deflate`; `voice_z7` -> `voice_z1`; `element_z7` silent; `sig_rattle` -> `chain_rattle` x1.3;
`rex_collapse` -> `bagboss_defeat`; `panda_scary` -> `pet_chirp` x1.4; `panda_dash` -> `windup_swing` x1.3; `panda_slap` -> `hit_small` x1.2; `thud_bag7` -> the M1 thud set (`Config.Audio.M75.FALLBACK`).
Reuses that cost no slot: `hazard_hit` (stomp hit), `cash_collect` (the runner's cash), `zone_first`, `zone_repeat`, `zone_ready` (in M7's 17), `music_lane`, `lane_wind`, `hit_weight1..4`, `windup_b` / `impact_b` by body type.
Cheapest cuts if the quota must stretch: `voice_z7` (3 files) and `thud_bag7` (2). Never upload before the manager's picks or the build's upload allowance (`approval.md`).

## After each upload
Record id, source (earshot render, `tools/audio/m75_build.py`), uploader and the group owner in `team/assets.md`; read the owner back (`GetProductInfo` creator = group 432262304) and run `ContentProvider:PreloadAsync` (status Success); paste the id; then run `studio/checks/AudioM75.lua` (it loads every non-zero id in the skin and every id in the place) and `AudioM7.lua`.
Measurements per file: `assets-src/audio/m75/measurements.json` and `team/verification/m75-sound-candidates.md`.
