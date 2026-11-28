# M4-01: sound map, candidates, listening page (audio-specialist, 2026-11-28)
No Studio, no upload, no `Sounds.lua` edit, nothing installed. Tools: earshot (`.venv-audio/`, doctor.sh: OK; listen extra not installed, so `earshot match` was not used), `tools/audio/m4_build.py` (new, renders and levels everything from one manifest), `tools/audio/measure.py`, `scripts/listening_page.py`, Higgsfield `elevenlabs_music_v2_5`.

## What was made (measured, not heard)
- 83 keys: 82 earshot (learned designs, 1 to 6 takes each, 8 to 12 ms fades, trimmed to each slot's maximum length) and `music` (Higgsfield, 2 candidates, 30.04 s, -16.0 LUFS, peaks -3.6 / -3.0 dBFS).
- Candidates: 9 slots with 2 to 3 candidates (perfect_sting, hit_medium, boss_defeat, titan_arrive, rush_start, pet_equip, upgrade_buy, ui_press, music), 74 single-design slots, and slot `00` (the three existing huss files, unchanged). Page: 84 slots, 103 candidates: `assets-src/audio/m4/candidates/index.html`.
- Upload set: `assets-src/audio/m4/final/`, 167 files (the default candidate's takes, plus `music_alt_1.wav`), 84 distinct keys. Measurements for all 354 rendered files: `assets-src/audio/m4/measurements.json`.

## Checks run on the files (all pass unless noted)
| Check | Result |
|---|---|
| Final one-shots at or under -14 LUFS (clips of 0.4 s or more) | 0 over |
| Final peak at or under -0.9 dBFS | 0 over (all -1.0 or lower) |
| Beds at -22 LUFS | 7 of 7 at -22.0 |
| Music at -16 LUFS | 2 of 2 |
| Longest one-shot | titan_arrive A 2.0 s; windups 0.12 s, impacts 0.20 s, element layers 0.15 s (as the pack's limits) |
| Lead to -30 dB under the loudest 5 ms, over 30 ms (non-bed finals) | 8 files: titan_arrive A 36 ms, hit_large 1 33 ms, fight_lost 164 ms, enrage_roar 2 31 ms, voice_z2 take 2 and 3 about 52 ms, voice_z4 takes 1 and 3 about 35 ms. None is tap-timed except `hit_large` (33 ms, a hit that lands on a beat: within the 20 ms-per-frame budget at 30 fps; flagged for the sync test M4-07). `titan_arrive` C is a riser (0.95 s of build-up by design, not the default) |
| Tail | the last 8 samples sit at -37 to -180 dBFS on every non-loop file; `measure.py`'s `tail_cut_hard` flag fires on almost all because it reads the last 10 ms, which is inside the fade. Not an audible-end finding. Beds are loops (the seam is earshot's own, not re-checked) and `bed_z6` came out 33.47 s rather than 30 |
| Never the same take twice | a Skin/Audio rule for the wiring task, not tested here |

## Not verified (needs the manager, or Studio)
- How any of it sounds: every sound, the music, the huss next to the new hits. `UNVERIFIED` until the manager has listened to the page.
- Whether earshot's invented-hit and animal designs fit a toy boss. Its own README rates its invented punches poorly; the `hit_*`, `voice_z*` and `windup_b6` picks use the nearest catalogue designs, not custom ones. Per-take earshot answer lines (including any "nearest sound it has" note) were not kept from the render (the run was backgrounded); `earshot match` needs the listen extra, not installed.
- Loops: beds were not checked for a seam in Studio.
- Ids, preload, triggers, mix groups: nothing is uploaded or wired. The wiring task (M4-05) proves those.
- Creator Store alternatives: none searched (needs Studio and the lock). A fallback for any rejected slot.
- Higgsfield music licence for a shipped Roblox game: unsettled; flagged in `manager-todo.md` and `decisions.md` (M4-01-2).

## Spend
Higgsfield: 2 x 4.36 = 8.72 credits (`elevenlabs_music_v2_5`, 30 s each). Balance before 32.96; after 24.24 (not re-read from the balance call). The estimate was taken with `estimate_audio_cost` before the first generation.

## On-screen list for the main session
None (nothing in Studio). The manager's listen: open `assets-src/audio/m4/candidates/index.html`.

## Upload cap (follow-up, 2026-11-28)
2,000 audio imports per 30 days for ID-verified accounts, 100 for unverified: `vault/roblox-docs/audio-permissions-and-creator-store.md` line 36, source https://create.roblox.com/docs/audio/assets, checked 2026-11-20. UNVERIFIED for today (not re-fetched), and not confirmed whether group uploads count against the uploader. Tiers (A 30, B 30, C 107), the pitch/volume stand-ins, the Creator Store list and the id-0 fallback are in `assets-src/audio/m4/upload-list.md`.
