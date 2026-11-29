> 2026-11-28 (M5-S-1): tier A is uploaded. Upload order now: the M5 set first, then tiers B and C below: see `assets-src/audio/m5/upload-list.md` (exact lists, true counts 29 + 109).

# M4 upload list (audio-specialist, 2026-11-28)
Files are in `assets-src/audio/m4/final/` as `<key>_<n>.wav`. Cap: see "Cap" below (UNVERIFIED for today). Upload by tier; stop when the session or the cap says so; each tier works without the next.

## TIER A (30 files: one default variant each, carries the game)
The huss grades (one / two / three) are already uploaded and need nothing.
Hit and feedback: `perfect_sting_1`, `hit_small_1`, `hit_medium_1`, `hit_large_1`, `heart_lost_1`, `fight_start_1`, `fight_lost_1`, `boss_defeat_1`, `pop_lift_1`, `hazard_hit_1`
Economy and UI: `upgrade_buy_1`, `cash_collect_1`, `cash_tick_1`, `cash_big_1`, `ui_press_1`, `ui_open_1`, `ui_close_1`, `ui_refuse_1`, `pet_equip_1`
Place and carry: `brick_thump_1` (carry place / bossPlaced), `carry_step_1`
Events: `titan_arrive_1`, `rush_start_1`, `announce_1`
Boss body and voice (zone 1, body type 1; the others reuse them at other pitches until Tier B): `voice_z1_1`, `windup_b1_1`, `impact_b1_1`, `step_b1_1`
Ambience and music: `bed_hub_1`, `music_1` (conditional: only if the licence question allows it; the manager has not confirmed Higgsfield music for a shipped game. Without it Tier A is 29 files and music waits for a Creator Store track).

## TIER B (next 30)
`ui_toggle_1`, `ui_hover_1`, `heartbeat_1`, `heartbeat_2` (both needed: lub then dub), `rush_end_1`, `titan_soon_1`, `titan_leaving_1`, `titan_step_1`, `pet_chirp_1`, `coin_run_1`, `crate_knock_1`, `pop_deflate_1`, `brick_snap_1`, `enrage_roar_1`, `bed_z1_1`..`bed_z6_1` (6), `voice_z2_1`..`voice_z6_1` (5), `windup_b2_1`, `impact_b2_1`, `step_b2_1`, `thud_bag2_1`.

## TIER C (the remaining 107 files)
All other takes (`_2`, `_3` ... of every key), keys for body types 3 to 7, `thud_bag3..6`, `element_z1..6`, `music_alt_1`.

## Can Roblox pitch / volume variation stand in for the extra `_n` takes?
- Yes, one file is enough: `perfect_sting`, `boss_defeat`, `titan_*`, `rush_*`, `announce`, `upgrade_buy`, `cash_collect`, `cash_big`, `coin_run`, `pet_equip`, `ui_*`, `heart_lost`, `fight_*`, `enrage_roar`, `pop_*`, beds, music. These are single events or one per press.
- Mostly: `hit_*`, `thud_bag*`, `brick_*`, `cash_tick`, `windup_*`, `impact_*`, `element_z*`, `hazard_hit`, `crate_knock`. Alternate `PlaybackSpeed` 0.96 / 1.00 / 1.04 and +-1 dB; repeats are more noticeable on the most repeated ones (hit_small, thud) than on rare ones.
- Weakest without takes: `step_b*`, `carry_step`, `titan_step`, `pet_chirp`, `voice_z*` (steady repeats). Upload at least 2 takes of the steps when Tier A is done; pitch spread +-5 %.
- Never vary: F and the single huss (beat timing), `heartbeat`.

## Free Creator Store sound instead (no upload; for a later Studio search, never guess an id)
Search `Roblox`, `ProSoundEffects`, `APMOfficial`; probe each in Studio before use:
`music` (APMOfficial / Roblox, preferred over Higgsfield for the licence), `ui_press`, `ui_open`, `ui_close`, `ui_refuse`, `ui_toggle`, `ui_hover` (Roblox UI sets), `cash_tick`, `cash_collect`, `cash_big`, `coin_run` (coins), `upgrade_buy`, `pet_equip`, `rush_start`, `rush_end`, `titan_arrive`, `titan_soon`, `titan_leaving`, `announce`, `boss_defeat`, `fight_start`, `fight_lost`, `hit_small`, `hit_medium`, `hit_large`, `enrage_roar`, `crate_knock`, `pop_lift`, `pop_deflate`, `bed_hub`, `bed_z1`..`bed_z6` (wind, shore, drone loops). Not store candidates: huss, `step_b*`, `windup_b*`, `impact_b*`, `voice_z*`, `element_z*` (toy-specific). Store sounds can be pulled; keep our file as the fallback.

## `Sounds.lua` fallback when a key has id 0 (for the wiring task)
1. A key is `{ ids = { n... }, volume, group, space }`. Missing key, empty `ids`, or every id 0 means not wired: play nothing, no warning, no error, no empty `Sound` created.
2. Pick the next take from the non-zero ids only; with one id, reuse it (speed 0.96 / 1.00 / 1.04 rotation, never a repeat at the same speed).
3. Preload only non-zero ids; a failed preload marks that id dead and the key falls back to its other takes, then silence. Log once per key in Studio only, never in a live server.
4. Keys that reuse others: `thud_bag2..6` fall back to `thud.bag1`; `voice_z2..6` to `voice_z1`; `windup_b2..7`, `impact_b2..7`, `step_b2..7` to body type 1 at pitch x1.0 ..x0.9 by type; `element_z*` to silence; `perfect_sting` to the existing `sting`; `music` to silence; beds to `bed_hub` only for zones 1 to 6 if that bed exists, else silence.
5. Never fall back across families (no UI sound for a hit, no cash sound for an event).

## Cap
Roblox digest `vault/roblox-docs/audio-permissions-and-creator-store.md` line 36 (source https://create.roblox.com/docs/audio/assets, checked 2026-11-20): 2,000 audio imports per 30 days for ID-verified accounts, 100 for unverified. UNVERIFIED today (not re-fetched; re-check due about 2027-02-20) and unknown whether group-owned uploads count against the uploader's account. Either way 167 is within 2,000 and over 100: if the uploader is unverified, Tier A+B (60) fits and Tier C does not.
