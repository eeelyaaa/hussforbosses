# M6-AU-1: sound wiring (audio-specialist, 2026-11-29)
Nothing synced, no Studio lock, no sound played. Nobody on the team can hear; every statement about how it SOUNDS is UNVERIFIED until the manager listens.

## What changed (game repo only)
- `src/ReplicatedFirst/Music.client.lua`: music by area. `music_lobby` (9046515443, store) in the hub, `music_lane` (9046513297, store) on the lane. Area = SoundService attribute `HFB_Area` (written by `Audio.setZone`), hook `HFB_MusicArea` overrides. Change of area: 2 s crossfade (old fades then PAUSES, new resumes where it was, so re-entry never restarts). Each track = two copies crossfading near its end (full tracks, not Looped). Load test inside: a failed PreloadAsync status or zero length marks the track dead, its area then plays the other track, both dead = silence (a warn in Studio). With no m6 music wired it falls back to the old m4 rotation, ids 0 = nothing made.
- `Controllers/Audio.lua`: key lookup KEYS -> KEYS_M5 -> KEYS_M6 and skin m4 -> m5 -> m6 (`rowOf` / `cfgOf`, `_setup{ sounds6 }`); `setZone` publishes the area, hub bed off, `bed_z1/z2/z4` replaced by `lane_wind` (when wired; zones 3, 5, 6 beds keep); wind Sound gated by `Audio.windGate(speed, area, inFight)` (lane, not in a fight, flat root speed >= 6), fade in 0.6 s to the row volume, out 1.0 s then Pause (never restarted while up), decided every 0.25 s; fall-back `bed_z1` at 0.05 when `lane_wind` is 0. `handlers.feel.playerHit(info)` and `handlers.fight.hit` play `hit_weight<info.weight>` (3 rotated takes) once per STRIKE_GATE_S, weight 1 also `strike_hit` x0.8, `heart_break` under it at HEART_SOUND_DB (-12 dB), `heart_last` unchanged, music duck by `Weights.row(w).duck` (weights 3: -3 dB 0.35 s, 4: -5 dB 0.5 s); fall-back (id 0) = today's strike_hit + heart_break. `bag_hit_chain` on every own bag beat: layer = min(beat, `Weights.bagLayers(chain)`), pitch `Weights.bagPitch`, x1.15 perfect, x0.5 Auto Punch, layer volumes .30 / .38 / .48; own chain counter (WINDOW_S), `HFB_BagChain` overrides. `handlers.feel.bossSold`: `cash_collect`, one per 0.25 s (needs FE-1's `bossSold` Feel row to fire it).
- `Config/Audio.lua`, `Skins/*/Sounds.lua`: no edit needed (the AU-0 / CT-1 values and the 16 ids were already in). `special_reveal` stays id 0 (silent; no sound chosen).
- New: `studio/checks/AudioM6.lua` (edit mode, dry), `studio/checks/AudioM6Probe.client.lua` (real play).
- Repo scans: check_guard (182 studio scripts incl. new ones, 0), check_skin 0 hits, check_streaming 0, check_labels 0, check_nosteal 0, check_assets 298/298, check_analytics 0 problems. Luau re-read by eye; no parser here, so a syntax slip would show only at the first sync.

## Mix (arithmetic, not heard)
Music rows .12 / .13 on the Music group (also ducked x0.5 in fights, under stingers); effects 0.30 to 0.78; wind .06 on Ambience. Effect files are -14 to -17 LUFS (AU-0 measurements); music loudness is NOT measured (store file not downloadable): the probe `AudioM6Probe=read` shows live Volumes, and the envelope probe from G1 should read the two tracks' level.

## Gate runs (G1, with the studio lock)
1. After sync: `AudioM6.lua` expects 0 failed (about 60 rows). AudioM4 62/0 and AudioM5 47/0 must stay (they pass `sounds = {}` so M6 is empty and setZone is unchanged).
2. Real play, client probe `AudioM6Probe.client.lua` (install as `StarterPlayerScripts.HFB_AudioM6Probe`, guard line stripped; set workspace attribute `AudioM6Probe`):
   - `load`: PreloadAsync of the two store music ids (expect `Success/<104>s` lobby, `<135>s` lane) and the 16 effect ids (all `Success`; lengths near the AU-0 table). A failed store id: the music then falls to the other track, say so.
   - `sample` (with `AudioM6Probe_S` = 40): stand in the hub 8 s, walk through the gate, run 8 s, stop 6 s, run 6 s. Expect rows: hub `Music_hub_*` playing, `w0`; after the gate `Music_lane_*` plays and hub's goes away over 2 s; wind `w1` with Volume rising to 0.06 only while speed >= 6, `w0` while still; walking back to the hub: lane track pauses, hub resumes at its old place (TimePosition keeps), never at 0.
   - `hit:1` .. `hit:4` (needs Feel/Audio running; no fight needed): `hit_weight<w>` Volume 0.40 / 0.50 / 0.62 / 0.78, `strike_hit` only for 1; `read` right after for duck (Music group 0.707 / 0.56 after 3 / 4).
   - `bag:1`, `bag:3`, `bag:5`: voices bag_hit_chain takes 1,1,1 / 1,2,2 / 1,2,3.
   - In a real fight: wind off while fighting (row `w0`).
3. `HFB_MusicArea=lane` in the hub: lane track and wind-capable lane state; clear it: back to hub.

## UNVERIFIED (manager's ear, on the listening page `assets-src/audio/m6/candidates/index.html`)
- Whether the lobby track and the corridor track read as calm vs a little more intense, and whether the change at the gate sounds like one family.
- Whether the crossfade of a full track into its second copy near its end has an audible seam; whether the stored music sits under the effects (raise or lower `volume` in Skins `m6` music rows).
- Whether the wind is soft enough (candidate B default; A and C on the page), and the run gate feels right (RUN_SPEED 6, fades 0.6 / 1.0).
- Whether weight 3 and 4 hits are "more intense than a glass sound": listen with `HFB_HitWeight` 1 to 4; heart_break is kept at -12 dB under them, the manager's slot 000a decides whether it goes entirely.
- That `bossSold` (from FE-1) and `special_reveal` (silent) are what they want.

## Patches wanted in other files
- `studio/checks/Assets.lua` store patch for the two music ids is OWN-1's (contract); nothing from me.
- FE-1 must emit `Feel.play("bossSold")` for the cash sound to occur; and `playerHit` info must carry `weight` (INFO_M6) so the sound matches the shake.
