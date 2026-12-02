# M7 part one sound map (audio-specialist, audio-m7w2, 2026-12-02)
Adds to `m4-sound-map.md`, `m5-sound-map.md` and the M6 sound map (every key, rule and mix group stands). Events from `roadmap/m7-spec.md` 1.7, 5, 6, `m7-contract.md` 3 / 4 / 7 and `verification/m7-giant-feel.md`. The team cannot hear: every number is a measurement of a rendered file (`assets-src/audio/m7/measurements.json`). How any of it sounds is `UNVERIFIED` until the manager has listened.
**Listening page:** `assets-src/audio/m7/candidates/index.html` (14 slots, 41 candidates; default = A on each). **Files:** `assets-src/audio/m7/final/` (17 files, the upload set). **Source:** earshot learned designs (`tools/audio/m7_build.py`), so rendered sounds are ours: no licence question. No Creator Store ids (Studio was not connected), no Higgsfield (cost 0). Levelling as M5 (peak -1 dBFS, 0.4 s or longer no louder than -14 LUFS, lead silence trimmed, 60 / 150 ms fade-out).
**Nothing new has to load for the build to have sound.** Every M7 key's id is 0 until the render is uploaded, and `Config.Audio.M7.FALLBACK` plays an ALREADY-UPLOADED group-owned sound at another speed meanwhile (PROVISIONAL). The ids behind them are the M4..M6 ones that AudioM4 / AudioM6 / Assets already load, so BUG-PERM-1 (one sound the experience may not play) cannot recur from this change. Owner per id: every id here is the group Huss for Bosses (432262304) (`team/assets.md`); the 17 new renders get their owner when uploaded (see `assets-src/audio/m7/upload-list.md`).
Fairness: not a competitive mode (a shared giant and meter, no PvP). The giant's sounds are 3D at the giant, so a player hears where it is: that is the design (a roaming creature everyone fights side by side). Callouts are 2D and server-wide like the banners.

## Event -> key -> trigger -> mix
Flag = the `Config.Features` flag the key sits behind (`Config.Audio.M7.FLAGS`; a key off plays nothing, and the tier A preload of the giant keys runs only with GIANT). Vol = starting `Sound.Volume` in `Skins/brickbrawl/Sounds.lua` `m7` (the manager's ear tunes it). Rank M = must-have, N = nice.

| Key | Event (spec name) | Trigger (who calls) | Group | Vol | Space and range | Max / prio | Flag | Fall-back until uploaded (PROVISIONAL) | Rank |
|---|---|---|---|---|---|---|---|---|---|
| `giant_rumble` | `giantRumble`, the 60 s warning (hub and zone 1 only: Controllers/Giant decides) | Feel.onEvent `giantRumble` (3 times over 1.2 s: one voice, so the repeats are dropped and it plays once, 1.8 s) | Events | 0.45 | 2D own | 1 / 60 | GIANT | `chest_shake` x0.5 (a 0.5 s rumble stretched to 1 s) | M |
| `giant_climb` | arrival 0 to 1.6 s: hauls itself over the wall | BossMoves `arrive` / `start` for CreatureId `sp_giant` | Gameplay | 0.50 | 3D, 20 / 160 studs | 1 / 70 | GIANT | none (silent) | N |
| `giant_arrive` | `giantArrive`, the landing at 1.6 s | Feel `giantArrive` (info.at = the landing point) | Gameplay | 0.80 | 3D, 25 / 160 | 1 / 88 | GIANT | `hit_weight4` x0.6 | M |
| `giant_step` | `giantStep`, weight 4, heard to 80 studs | Feel `giantStep` (info.at = the feet), at most one per 0.2 s | Gameplay | 0.55 | 3D, 12 / 80 (spec) | 2 / 60 | GIANT | `brick_thump` x0.55 | M |
| `giant_slam` | `giantSlam`, the two-fist slam | Feel `giantSlam` | Gameplay | 0.65 | 3D, 10 / 80 | 1 / 80 | GIANT | `brick_thump` x0.45 | M |
| `giant_down` | `giantDown`, the topple after a win | Feel `giantDown` | Gameplay | 0.75 | 3D, 20 / 120 | 1 / 88 | GIANT | `bagboss_defeat` x0.8 | M |
| `giant_keep` | `giantKeep`, first win: it shrinks into a crate | Feel `giantKeep` | Gameplay | 0.50 | 2D own | 1 / 80 | GIANT | `chest_open` | N |
| `giant_yawn` | hour end, 0 to 1.2 s: the yawn | BossMoves `leave` / `start` for `sp_giant` | Gameplay | 0.45 | 3D, 20 / 120 | 1 / 60 | GIANT | none (silent) | N |
| `giant_leave` | `giantLeave`, the leap at 1.9 s | Feel `giantLeave` | Gameplay | 0.50 | 3D, 20 / 120 | 1 / 60 | GIANT | `titan_leaving` x0.7 | N |
| `giant_here` | the Boss Hour start callout | Events.Announce `giantHere` (with the banner) | Events | 0.55 | 2D, whole server | 1 / 70 | BOSS_HOURS | `titan_arrive` x0.85 | M |
| `giant_win` | the win over the reveal; a tone step higher per star above the first (spec `giantStar`) | Fight.State `win` with `giant`, `WIN_DELAY_S` 1.2 s later (after boss_defeat's sting) | Gameplay | 0.60 | 2D own | 1 / 88 | GIANT | `streak_day7` | M |
| `meter_full` | `meterFull` | Events.Announce `meterFull` | Events | 0.50 | 2D, whole server | 1 / 75 | HUSS_METER | `boost_start` | M |
| `underdog` | UNDERDOG! callout | Events.Announce `underdog` (the server's own gaps drop extras) | Events | 0.50 | 2D, whole server | 1 / 75 | UNDERDOG | `reveal_sting` | M |
| `zone_ready` | "ZONE n READY!" | Profile.Notice `zoneReady` (once per zone per player, ever; never in the tutorial: the server decides) | Events | 0.40 | 2D own | 1 / 60 | ZONE_GOALS | `invite_reward` x1.15 | M |
| (reuse) | Titan Hour start | Events.Announce `titanHourStart` | Events | `titan_soon` row | 2D | - | CALENDAR | plays `titan_soon` x0.9 (reuse, no new file) | N |
| (reuse) | Rush Weekend start | Events.Announce `rushWeekendStart` | Events | `rush_start` row | 2D | - | CALENDAR | plays `rush_start` (reuse) | N |

Ducking (music x0.5): `giant_here` 2.2 s, `giant_arrive` 2.0 s, `giant_down` 2.0 s, `giant_win` 1.8 s, `meter_full` 1.4 s, `underdog` 1.4 s. Ambience is never ducked (the M4 rule).

## Silent on purpose, or covered by an existing sound
| Event | Decision | Why |
|---|---|---|
| `giantAttack` (the wind-up) and `giantCounter` | no new key | the fight-back already plays the body-type wind-up riser (`windup_heavy`, aligned to the strike) and `counter_sting` + `stagger` (M5); the giant's moves go through the same hooks. A giant-only riser is a later swap in `Config.Audio.WINDUP.byBodyType` if the manager's ear wants it |
| The player's own blow from the giant | `hit_weight4` (M6) already plays on `playerHit` at weight 4 (Feel.GIANT.HIT_WEIGHT) | `giant_slam` is the ground thud in the room (3D) and plays on top of it for the fighter; if that reads as too much, the question below says which to turn down |
| `giantStar` (wins 2 to 5) | `giant_win` at a rising pitch | one key, one rule |
| `meterTick`, `meterNear`, `meterRest` | silent for now (nice-to-have, not in this task) | a tick on every release would sound under the huss itself; the full bell is the moment |
| The giant's walk and idle | only `giant_step` at weight 4 | the manager removed boss walk sounds (REL-AUDIO-1); the giant's footfall is the spec's `giantStep`, rate-limited to one per 0.2 s |
| Bag 7 thud | not built | waits (the manager's bag 7 look) |
| Music | unchanged | not asked |

## Rules the wiring follows
Play on change, once per event (an announce is one sound; the rumble's three Feel repeats are one voice); one sound per press is untouched (nothing here plays on a press); the giant's 3D sounds never start when the listener is beyond their range (no voice taken); a key whose own id is 0 and has no fall-back stays silent without an Instance or a warning; every sound sits in an existing group (`Gameplay` 8-voice cap, `Events`), no new `SoundGroup`; Settings' Effects slider drives them.

## Questions for the manager (`manager-todo.md`, Listen to; nothing waits on them)
Per slot, on the page: which candidate; plus (1) is the giant's landing too loud against everything else (it is the loudest key, 0.80); (2) does the slam on top of your own weight-4 hit read as one blow or two; (3) A of the yawn is a person's yawn (the only design earshot has): does it fit a toy giant.
