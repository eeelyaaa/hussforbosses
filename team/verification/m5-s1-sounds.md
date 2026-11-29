# M5-S-1 sound additions (audio-specialist, 2026-11-28)

Scope: sounds for the M5 features, measured; a listening page for the manager (new section first: the 29 uploaded sounds); an upload list. No upload, no `Sounds.lua` or `Config/Audio.lua` edit, no Studio, no commit.

## What was done
- `tools/audio/m5_build.py` renders 32 keys with earshot (learned designs; two composites mixed with ffmpeg for the bag boss defeat), trims, levels (peak -1 dBFS; 0.4 s or longer no louder than -14 LUFS; lead silence removed; 60 or 150 ms fade-out), writes `assets-src/audio/m5/candidates/` (67 candidates in 32 slots), `assets-src/audio/m5/final/` (39 files = default A, all takes) and `assets-src/audio/m5/measurements.json` (length, peak, peak time, LUFS, lead, tail for every file).
- `tools/audio/m5_nowpage.py` builds the first section from `verification/m5-uploads.md`: `000a` to `000d`, 29 sounds with their Roblox asset ids, listen-only. `scripts/listening_page.py` (ro-team repo) gained a slot-level `listen_only` flag (no pick buttons, nothing added to the picks box).
- Page: `assets-src/audio/m5/candidates/index.html` (96 candidates in 36 slots). Map: `team/requirements/m5-sound-map.md`. Upload list: `assets-src/audio/m5/upload-list.md` (the M4 list points to it).
- Keys: `m5-fun-ui.md` section 5 existed by the time I wrote the map, so its names were used (`ui_tab`, `ui_count`, `ui_pop`, `ui_badge`, `ui_stamp`, `reward_card`, `reveal_sting`, `chest_shake`, `chest_open`, `rebirth_sting`, `tut_step`); my first draft's `buy_burst`, `ui_bounce`, `number_roll`, `daily_claim`, `claim_stamp` were dropped or renamed.
- Higgsfield: not used. Cost 0, balance unchanged. Creator Store: not used (no Studio).

## Measured (all from the files; run `python tools/audio/m5_build.py` to reproduce)
- Every default is levelled to peak -1.0 dBFS or lower and, from 0.4 s, no louder than -14.0 LUFS. Lead silence of every default is under 20 ms after the lead trim.
- Tails: all defaults end clean except `windup_swing`, `windup_heavy` (risers, end at the peak on purpose, 30 ms fade) and `rebirth_sting` (a swell cut at 2.5 s, 150 ms fade). Non-default candidates reading CUT: `reveal_sting` C, `rebirth_sting` B, `ui_pop` C.
- Very short files (earshot's own length for the design): `ui_count` 0.04 s, `ui_tab` 0.07 s, candidate `bagboss_thud` B 0.06 s (a click, probably too thin; it is not the default).
- The M4 numbers for the 29 uploaded sounds on the page are from `assets-src/audio/m4/measurements.json` (take 1).
- earshot said "same design as ..." for two repeats (`chain/rattle` in `chain_rattle` and the defeat composite; `bag/drop`): it rendered a different recording each time, so no clone; nothing was "nearest sound it has" (no design was substituted).

## UNVERIFIED (only the manager can judge, or needs Studio)
- How any new sound sounds, and how the 29 uploaded ones sound in context. Questions are on the page, per slot.
- That the wind-up riser's end meets `strikeAt` (needs the wiring and a play-mode read of `TimePosition`).
- That the 3D rolloffs and instance caps in the map hold (wiring tasks).
- The audio upload cap for today (1,962 left by the last count; 174 files listed).

## Wiring list (key -> file -> where)
File `assets-src/audio/m5/final/<key>_<n>.wav`; after the upload, the ids go into `Skins/brickbrawl/Sounds.lua` (rows in take order, with `volume`, `group`, `space` from the Volume, Group and Space columns of `requirements/m5-sound-map.md`; `Skins/stub/Sounds.lua` the same with 0) and the structure (rolloff, caps, variation, alignment, ducking, fall-backs, `windupFor`) in `Config/Audio.lua`; see the map's wiring section for the full list. The keys: windup_swing, windup_pull, windup_heavy, windup_flap, chain_rattle, counter_sting, strike_hit, heart_break, heart_last, stagger, dodge, chest_shake, chest_open, streak_day7, group_claim, invite_reward, boost_start, boost_end, ui_stamp, reward_card, reveal_sting, rebirth_sting, tut_step, tut_done, zone_first, zone_repeat, bagboss_thud, bagboss_defeat, ui_pop, ui_tab, ui_count, ui_badge.

## Discrepancy for the main session
The plan says 30 + 107 files for M4 tiers B and C; the folder has 29 + 109 (`upload-list.md`, "Counts").
