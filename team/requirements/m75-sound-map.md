# M7.5 sound map: Zone 7 (Dino Studs), Big Stomp, Stampede, Rascal Ringtail, bag 7 (audio-specialist, M75-SM, 2026-12-02)
Adds to `m4-sound-map.md`, `m5-sound-map.md`, `m6-sound-map.md` and `m7-sound-map.md` (every key, rule and mix group stands). Events from `roadmap/m7-spec.md` 2.3 and 3.2 to 3.5, `m7-zone7-creatures.md` and `requirements/m7.5-plan.md`. Wiring is M75-SND (W2); this file and the candidates are the spec. The team cannot hear: every number is a measurement (`assets-src/audio/m75/measurements.json`, summary `verification/m75-sound-candidates.md`). How any of it sounds is `UNVERIFIED` until the manager has listened.
**Listening page:** `assets-src/audio/m75/candidates/index.html` (15 slots, 45 candidates; the default is A on each, used until the manager picks). **Files:** `assets-src/audio/m75/final/` (20 files, the upload set). **Recipe:** `tools/audio/m75_build.py` (earshot learned designs, same trim and level as M5/M7: peak -1 dBFS, 0.4 s or longer no louder than -14 LUFS, lead silence trimmed, 60 / 150 ms fade-out; beds -22 LUFS). Rendered sounds are ours: no licence question. No Creator Store ids (Studio MCP is not connected, so no envelope probe could be run on a store id), no Higgsfield (0 credits spent, 1.99 left).
**Nothing new has to load for the build to have sound.** Every new key's id is 0 until its render is uploaded; the fall-back column plays an ALREADY-UPLOADED group-owned sound at another speed meanwhile (PROVISIONAL, `Config.Audio.M75.FALLBACK` in the same shape as `M7.FALLBACK`), so BUG-PERM-1 cannot recur from this change. Owner per id: Huss for Bosses group (432262304); the 20 renders get theirs when uploaded (`assets-src/audio/m75/upload-list.md`).
Fairness: not a competitive mode. The stomp is a 3D world sound, so everyone in range hears the same warning and the same foot: that is the design (the warning is the sound a player has to react to). The Stampede loop and its scatter are 2D and own-player only (nobody can hear another's pack). Panda sounds are 3D at the panda, so a visitor hears a small animal on someone's plot only close by.

## Cues (15 new keys, 20 files; plus 8 reuses below)
Flag = the `Config.Features` flag the key sits behind (`ZONE7`, `STOMP`/`STAMPEDE` as the contract names them, the panda behind its own special flag; a key off plays nothing and its preload is skipped). Vol = starting `Sound.Volume` in `Sounds.lua` `m75` (the manager's ear tunes). Loud = loudness target of the file (LUFS needs 0.4 s or more; shorter files are peak -1 dBFS). Rank M = must-have, N = nice. Take counts: `n` files, never the same take twice in a row.

| Key | When it fires | Group | Vol | Space and range | Max / prio | File: length, level (default A) | Source | Fall-back until uploaded | Rank |
|---|---|---|---|---|---|---|---|---|---|
| `bed_z7` | Zone 7 area entered (`Audio.setZone(7)`, same signal as the other beds), crossfade 1.5 s as `bed_z1..z6` | Ambience | 0.10 | 2D loop | 1 per zone, 2 in a crossfade / never ducked | 30.0 s, -22.0 LUFS, seamless loop | earshot render (jungle/night: insects and frogs) | the rule for `bed_z1..6`: `bed_hub` | M |
| `gate7_open` | the end wall cracks open when `ZONE7` is shown (FlagWorld show; once per server per flag change, never replayed for a player joining after) | Gameplay | 0.70 | 3D at the wall, 25 / 160 studs | 1 / 85 | 2.0 s, -20.6 LUFS, peak -1.0 at 0.46 s | earshot render (rumble then rock break) | `chest_shake` x0.5 | M |
| `stomp_warn` | the shadow starts on a footprint pad: plays 0.9 s and ends at its loudest as the foot lands | Gameplay | 0.40 | 3D at the pad, 12 / 100 | 1 / 70 (pads are 1.2 s apart, so never two) | 0.90 s, -14.0 LUFS, peak -2.2 at 0.87 s (rises to the end), ends cut at its loudest on purpose | earshot render (sub swell) | `windup_heavy` at speed 1.1 (a 1 s rise) | M |
| `stomp_foot` | the foot comes down on a pad (the stomp moment, 3 per 3.6 s pattern, 1.2 s apart) | Gameplay | 0.60 | 3D at the pad, 15 / 100 | 2 / 85 | 2 takes, 0.31 s each, peak -1.0 at 0.12 s | earshot render (boom/deep) | `brick_thump` x0.5 | M |
| (reuse) stomp hit | a carried boss hit by the foot: the existing hazard hit | Gameplay | `hazard_hit` row | 2D own | - | - | **reuse `hazard_hit`** (uploaded 140097614664275) | already plays | M |
| `stampede_start` | pickup of a boss inside zone 7's room: the pack arrives (Player attribute `Stampede` goes true) | Gameplay | 0.45 | 2D own | 1 / 70 | 1.15 s, -14.0 LUFS, peak -1.4 at 0.36 s | earshot render (patter and a yip) | `boost_start` x1.1 | M |
| `stampede_loop` | while the attribute is true: starts 0.9 s after `stampede_start`, `Looped`; stops with a 0.15 s volume fade the moment the attribute goes false (hit, placed, carry ended) | Gameplay | 0.12 | 2D own loop | 1 / 40 | 2.40 s, -24.1 LUFS, 8 ms fades at the seam (seam is a periodic run: loop point UNVERIFIED by ear) | earshot render (hoof run) | silent (no good stand-in) | N |
| `stampede_scatter` | the first hazard hit scatters the pack: the "PACK LOST" moment, only on a hit (not on placing, not when the carry ends otherwise); with `hazard_hit` the same frame | Gameplay | 0.45 | 2D own | 1 / 80 | 0.68 s, -14.0 LUFS, peak -3.7 | earshot render (yelps and a squeak) | `pop_deflate` (uploaded 98127888560341) | M |
| `voice_z7` | zone 7 creature voice, the call / grunt / defeat / gloat uses of `voice_z1..6` (same speed and volume by tier and use; 3 takes rotate) | Gameplay | 0.40 | 3D at the creature, 10 / 80 (2D in your own fight) | 1 per creature, 3 in all, -3 dB while F plays | 3 takes, 0.39 to 0.40 s, peak -1.0 | earshot render (duck/quack: a honk, toy-like) | the generated rule: `voice_z1` | N |
| `element_z7` | on a signature impact of a zone 7 creature, a stone or bone click under `impact_b<type>` (the M4 element layer) | Gameplay | 0.35 | 3D at the creature | 1 per impact | 2 takes, 0.15 s, peak -1.0 | earshot render (break/rock) | silence (the M4 rule for `element_z*`) | N |
| `sig_rattle` | Spike Stego's plates rattle down its back before the tail whip (its signature wind-up); other creatures none | Gameplay | 0.40 | 3D at the creature, 10 / 80 | 1 / 55 | 0.65 s, -14.0 LUFS, peak -3.5 | earshot render (six dry knocks, dominoes) | `chain_rattle` (uploaded 80455625679753) x1.3 | N |
| `rex_collapse` | Rumble Rex defeated: it falls apart into a pile of bricks and one glove waves. Starts with the collapse animation; `boss_defeat`, `hit_large` and `pop_lift` keep their schedule (M4 `bossDefeated`) | Gameplay | 0.70 | 3D at the creature, 20 / 120 | 1 / 88 | 1.82 s, -14.8 LUFS, peak -1.0 at 0.61 s; the squeak (waving glove) is near 1.25 s | earshot render (composite of rocks, crate, knocks, squeak) | `bagboss_defeat` x1.0 (uploaded 70546438753019) | M |
| `panda_scary` | Rascal Ringtail's Big Scary: rears up, wobbles, tips over, springs up (about every 14 s, only while placed and live) | Gameplay | 0.40 | 3D at the panda, 10 / 60 | 1 per panda / 50 | 1.26 s, -14.0 LUFS, peak -2.9 at 0.63 s | earshot render (composite) | `pet_chirp` x1.4 (uploaded 135246277662015) | N |
| `panda_dash` | the runner leaves for a pad and again when it returns (twice per collect; one Play per dash) | Gameplay | 0.35 | 3D at the panda, 10 / 60 | 2 / 50 | 0.31 s, peak -1.0 at 0.05 s | earshot render (whoosh/fast) | `windup_swing` x1.3 (uploaded 101440895296554) | N |
| `panda_slap` | the mitt hits the pad and the cash pops: at the moment of the server collect (one per collect) | Gameplay | 0.45 | 3D at the pad, 10 / 60 | 1 / 70 | 0.26 s, peak -1.0 at 0 s (starts at the slap) | earshot render (hit/slap) | `hit_small` x1.2 (uploaded 99826381498558) | M |
| (reuse) runner's cash | the owner's cash arriving: the existing collect | Gameplay | `cash_collect` row | 2D own | - | - | **reuse `cash_collect`** (uploaded 132940986460221), same trigger as a walked-over pad | already plays | M |
| `thud_bag7` | each landed beat on a bag 7 (Strength 31 to 35), the tier rule of `thud_bag2..6` (2 at once, takes rotate) | Gameplay | 0.45 | 2D own (3D 0.20 for others' third thud) | 8 / 60 | 2 takes, 0.31 s, peak -1.0 | earshot render (boom/deep with a dry knock) | the generated rule: `thud.bag1` (the tiers 3 to 6 never got their uploads either) | N |

## Reuses (8 rows, no new file)
| Event | Reuse | Rule |
|---|---|---|
| Zone 7 first-entry sting | `zone_first` (the zone card's sting, id 102868997347663), unchanged | `Profile` zone card, first time in a zone; zone 7 is "one more zone": no new key, no pitch change (one rule) |
| Zone 7 later visits | `zone_repeat` | as zones 1 to 6 |
| "ZONE 7 READY!" (25M Power) | `zone_ready` (M7 render, 17 pending) | the M7 key is zone-number-free; its upload covers zone 7 |
| Zone 7 lane music | **`music_lane` (id 9046513297) unchanged: the lane track plays in every zone from 1 up** | see TEAM CALL M75-SM-1 |
| Lane wind while running | `lane_wind` unchanged | the M6 rule; `bed_z7` is the zone's own bed under it |
| Zone 7 hit weights | `hit_weight1..4` unchanged (the creature's weight, not the zone's) | no zone 7 row: a weight is a weight |
| The creatures' fight sounds | `windup_b<type>` and `impact_b<type>` by body type, `fight_start`, `bossHit`, `bossDefeated` chain (M4 sound map) | the ten creatures use body types 1 to 6; nothing zone-specific except `voice_z7`, `element_z7` and Spike Stego's rattle. Note: the ids of types 3 to 7 are not uploaded (the M4 generated rule plays body type 1 at a pitch step) |
| Panda shadow-boxing when its owner wins nearby | `hit_small` at x1.3, 3D, at most one per 0.5 s (or silent in the first build) | optional; nobody asked for a new sound for it |

## Silent on purpose
| Event | Decision | Why |
|---|---|---|
| The ten creatures' other personality moves (Nip Raptor's snaps, Club Tail's spin, Sail Back's flash, Triple Horn's hide, Tower Neck's rear, Rex's jab) | no per-move sound | the scheme gives sound per body type and zone, not per creature; the fight-back's wind-up and impact already carry them. Adding one file per move is 6 more uploads for a nice-to-have. `sig_rattle` is the one exception because the rattle IS the warning of the attack |
| The Stampede raptors' own voices | none | the loop and the start yip are the pack; three more voices would stack under the music |
| The panda's idle | none | only its three moves above (REL-AUDIO-1: the manager removed boss walk sounds) |
| Big Bag sway at the lane end | none | not asked; the thud is the bag's moment |
| `zoneEntered` | silent (M4 rule 4); the bed crossfade is the change | unchanged |

## Where it plays (hand-off table for M75-SND)
| Key | Space | Start | Stop | Rule |
|---|---|---|---|---|
| `bed_z7` | 2D | on `Audio.setZone(7)`, crossfade 1.5 s | on leaving, crossfade 1.5 s | the existing bed table gets a 7th row; ZONE7 off: no row |
| `gate7_open` | 3D | the wall animation's first frame | plays out | once per flag-change per server; only with `ZONE7` on |
| `stomp_warn` / `stomp_foot` | 3D at the pad part | from the hazard visual's own callbacks (shadow start, foot down), never a second timer | `stomp_warn` stops if the pad is disabled; never plays beyond range (no voice taken) | one `stomp_warn` per pad per cycle; `stomp_foot` rotates its two takes |
| `stampede_start` / `stampede_loop` / `stampede_scatter` | 2D | on the own player's `Stampede` attribute true | loop stops (0.15 s fade) on false; scatter only when it ended by a hazard hit | one start per pickup; no loop without the attribute; never two loops |
| `voice_z7`, `element_z7`, `sig_rattle` | 3D | as the `voice_z1..6` rows (BossFx / Fight hooks) | - | `element_z7` only on signature impacts |
| `rex_collapse` | 3D | the collapse animation's start | - | once per defeat |
| `panda_scary` / `panda_dash` / `panda_slap` | 3D | the panda's own animation callbacks; slap at the collect moment | - | one per move; no panda sound while its owner is not in the server |
| `thud_bag7` | 2D own | as `thud_bag<t>` | - | strength 31 to 35 |

Ducking (music x0.5): `rex_collapse` 2.0 s (the moment worth filming plays alone), `gate7_open` 2.0 s. Ambience is never ducked (the M4 rule). Everything sits in an existing group (`Gameplay` 8-voice cap, `Ambience`); no new `SoundGroup`; Settings' Effects and Music sliders drive them as before.

## TEAM CALLs (also in `decisions.md`)
- **M75-SM-1** Zone 7 keeps `music_lane`. The brief asks for no new track, no music commission is allowed this wave, and the lane track already plays from zone 1 to 6 at the same level. The change the player hears at the wall is the new bed and the gate sound. A second lane track later is a manager question (the store id list is in `assets-src/audio/m6/store/`).
- **M75-SM-2** Creature sounds follow the scheme (voice and element per zone, impact and wind-up per body type); one extra render (`sig_rattle`) for the one move that is a warning.
- **M75-SM-3** `thud_bag7` is rendered (2 takes) although its tiers 3 to 6 were never uploaded; if the main session wants the files back, `thud.bag1` covers it by rule.
- **M75-SM-4** The stampede loop is a short periodic loop with 8 ms seam fades, not an earshot seamless loop (earshot's loop mode only applies to designs made as loops). The loop point is something only an ear can pass.

## Questions for the manager (`manager-todo.md`, Listen to; nothing waits on them)
Per slot on the page: which candidate. Plus: (1) bed_z7 A is insects and frogs: does it say lost valley or swamp; (2) does the stomp's foot get tiring at three per 3.6 s; (3) is a honk the right voice for a dinosaur (voice_z7 A) or a growl (B); (4) is the pack's loop low enough under the music.
