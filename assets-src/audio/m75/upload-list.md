# M7.5 upload list (audio-specialist, M75-SM, 2026-12-02): 20 files, group 432262304, licence box ticked, grant the experience
Uploads are the main session's. Files in `assets-src/audio/m75/final/` (wav, stereo, the defaults = A on the listening page `candidates/index.html`). If the manager picks another candidate, upload `candidates/<NN slot>/<letter>_<n>.wav` instead; names follow `<key>_<n>`. Spec: `requirements/m75-sound-map.md`.

## Quota
Audio quota 1,894 of 2,000 used until 2026-12-12 (`build-state.md`): 106 left.
- M7 part one, 17 pending (`assets-src/audio/m7/upload-list.md`): 106 - 17 = 89 left.
- M7.5, all 20 files: 89 - 20 = **69 left**. Must-have only (9 files): 80 left.
- Nothing is dropped to fit; the 69 spare covers re-takes after the manager's picks and M8. If the main session wants a larger reserve, the order below is the cut order from the bottom (the last 11 are nice-to-have and have an uploaded fall-back or silence).
- Reuses that cost no slot: `hazard_hit` (stomp hit), `cash_collect` (the runner's cash), `zone_first`, `zone_repeat`, `zone_ready` (in M7's 17), `music_lane`, `lane_wind`, `hit_weight1..4`, `windup_b` / `impact_b` by body type. Cheapest cut if needed: `voice_z7` (3 files; the generated rule plays `voice_z1`) and `thud_bag7` (2; the rule plays `thud.bag1`).

## Order (must-have first)
1. Must-have, 9 files: `bed_z7_1`, `gate7_open_1`, `stomp_warn_1`, `stomp_foot_1`, `stomp_foot_2`, `stampede_start_1`, `stampede_scatter_1`, `rex_collapse_1`, `panda_slap_1`.
2. Nice-to-have, 11 files: `stampede_loop_1`, `panda_dash_1`, `panda_scary_1`, `voice_z7_1`, `voice_z7_2`, `voice_z7_3`, `element_z7_1`, `element_z7_2`, `thud_bag7_1`, `thud_bag7_2`, `sig_rattle_1`.
Only upload after the manager's picks or under the build's upload allowance (`approval.md`); the default is A on each slot.

## After each upload
Record id, source (earshot render, `tools/audio/m75_build.py`), uploader and the group owner in `team/assets.md`; read the owner back (`GetProductInfo` creator = group 432262304) and run `ContentProvider:PreloadAsync` (status Success); then paste the ids into `Skins/brickbrawl/Sounds.lua` `m75` (a key's `ids` in take order: `stomp_foot` 2, `voice_z7` 3, `element_z7` 2, `thud_bag7` 2). A key stops using its fall-back the moment its id is non-zero. Then run `studio/checks/AudioM75.lua` (M75-SND writes it; it loads every non-zero id). Loop keys (`bed_z7`, `stampede_loop`) are set `Looped` in code.
Measurements per file: `assets-src/audio/m75/measurements.json` and `team/verification/m75-sound-candidates.md`.
