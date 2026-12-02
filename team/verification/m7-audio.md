# M7 W2 audio (audio-specialist, audio-m7w2, sonnet, 2026-12-02)
Sound map `requirements/m7-sound-map.md`; listening page `assets-src/audio/m7/candidates/index.html`; upload set `assets-src/audio/m7/final/` + `upload-list.md`; build `tools/audio/m7_build.py`.

## Renders (measured, not heard; `assets-src/audio/m7/measurements.json`)
17 default files (14 keys; `giant_step` 4 takes) plus 41 candidates over 14 slots, earshot learned designs, peak -1 dBFS and 0.4 s or longer clips no louder than -14 LUFS, lead silence under 6 ms on every default except `giant_keep` A (110 ms: the composite starts with a whoosh swell) and `giant_here` C. Notes the page shows per candidate: length, peak time, LUFS, lead, tail. Flags worth the manager's ear: `giant_here` A/B/C, `giant_rumble` C and `giant_climb` B end at a loud level (CUT in the measurement; a 150 ms fade hides the click); `giant_arrive` A is -21 LUFS over 2.0 s (peak at 0.03 s, a long tail); `underdog` B uses the start of earshot's crowd cheer, which swells, so only its first 1.4 s are in the file (A has no crowd voice at all).

## Checks
| Check | Result |
|---|---|
| `studio/checks/AudioM7.lua` (new, 40-odd rows: skins/keys/flags, every id loads, each event plays once with its fall-back, 3D range, step gate, win delay and stars, wired state, flags off, preload only with GIANT, clean log) | **NOT RUN: UNVERIFIED.** The Studio lock was held by guiA-m7w2 with scripterD, scripterC and scripterE queued ahead (status at 2026-12-02, my place 4th); I did not wait out the queue. The Studio MCP also reported "connection closed" at session start. |
| `studio/checks/AudioM4.lua` (62 / 0), `AudioM5.lua`, `AudioM6.lua` (59 / 0) regression | **NOT RUN: UNVERIFIED.** Expected unaffected: an M7 key is never requested by them; `_setup{ sounds = ... }` gives them an empty M7 table; `resolve` takes its old path for every non-M7 key. |
| Compile | **UNVERIFIED**: no Luau analyzer here; the code was re-read against the diff. A sync error would show first in `DevSync`. |
| Python | `tools/audio/m7_build.py` ran clean (67 files measured, 17 finals, page written: 41 candidates in 14 slots). |

Run when the lock is free (main session or the next audio turn): sync per `team/CLAUDE.md`, then `require(game.ServerStorage.DevSync:Clone()).run("checks/AudioM7.lua")`, then AudioM4, AudioM5, AudioM6; expect AudioM7 all PASS, 0 FAIL (it needs the GIANT-era skin and prints each row).

## On-screen / ear checks owed (the main session cannot hear either: the manager listens)
1. Listen to the page, pick per slot (todo "Listen to").
2. With GIANT + BOSS_HOURS on and `HFB_GiantForce = start`: the climb (silent until uploaded), a landing at 1.6 s, one sound per footfall within about 80 studs and none from the hub, the rumble once on `soon` in the hub and zone 1.
3. Win a giant fight: boss_defeat, then about 1.2 s later `giant_win`; first win the crate whoosh; later wins a step higher per star.
4. Meter full bell, UNDERDOG! and ZONE n READY each once, with the banner or strip.
5. With every flag off (Live): none of these sounds.

## Hand-off
- Upload (main session, under the pack's audio allowance, `upload-list.md`), then paste ids into `Skins/brickbrawl/Sounds.lua` `m7` and record owner and id per file in `team/assets.md`. Until then PROVISIONAL fall-backs play (all existing group-owned ids).
- No lines for other owners: nothing needed in Ids, Net or TestHooks (the hooks the sounds hang on already exist: Feel rows, BossMoves arrive / leave, Events.Announce giantHere / meterFull / underdog / titanHourStart / rushWeekendStart, Profile.Notice zoneReady, Fight.State giant). `underdog` and `zoneReady` depend on W2 scripter C landing those sends, which Net already declares.
