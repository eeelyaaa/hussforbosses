# M6 sound map (M6-AU-0): music by area, soft lane wind, boss-hit weights, bag-hit chain

Owner: audio-specialist, 2026-11-29. Adds to `m5-sound-map.md` (every M4/M5 key, group and rule stands). Spec = the manager's words (`decisions.md`, N2, N9, N10, N15, blocker 4). **The team cannot hear.** Numbers below are measurements of rendered files (`assets-src/audio/m6/measurements.json`) or facts from the public Creator Store records (`assets-src/audio/m6/store/`). How anything sounds is `UNVERIFIED` until the manager has listened.
**Listening page:** `assets-src/audio/m6/candidates/index.html` (29 candidates, 11 slots; recommended pick marked `DEFAULT` in each source line; the default applies if the manager does not pick). Slot 000a lets the manager name the glassy sound.
Cost: Higgsfield 0 credits, balance unchanged. Nothing uploaded, nothing installed, no sign-in. Tools: `tools/audio/m6_store_search.py`, `tools/audio/m6_build.py` (earshot, `.venv-audio`).

## 1. Music (Creator Store, free; referenced by id, not uploaded)
**How found and checked:** public toolbox API (`apis.roblox.com/toolbox-service/v2/assets:search` and `v1/items/details`, no sign-in), per `vault/roblox-docs/audio-permissions-and-creator-store.md`. Every id below: `audioType` Music, `fiatProduct.isFree` true, price 0, `published` true, creator verified (APMOfficial, user 7462718749, or DistrokidOfficial, user 7135127272: both Roblox's licensed partner libraries), `hasScripts` false, `visibilityStatus` 0, hash approved. Records: `store/details.json` (all 12 considered), `store/lobby_raw.json`, `store/lane_raw.json`. **Not proven:** that this game loads each one. G1 runs `ContentProvider:PreloadAsync` on every id in play, and a removed id falls to silence with an Output error (store audio can be pulled).
**What I judged from (no ears):** title, album, genre, instrument tags and the listing description only, plus length. "Same family" = same album, so lobby and corridor were composed together. Tracks are full pieces with endings: no `Looped`; the existing rotation with a 2 s crossfade plays them (a lone track crossfades into a second copy of itself). Loudness and tempo are NOT measured: the audio file is not downloadable without sign-in; the in-Studio envelope probe (G1) can read level and the track's loudest stretch.

| Slot | Id | Name (creator, album) | Len | Why it fits (from the listing) |
|---|---|---|---|---|
| LOBBY A **(default)** | 9046515443 | Just A Normal Day Underscore B (APMOfficial, The Box; Beds: Light & Playful) | 104 s | "Positive, light, mischievous"; pizzicato strings, delicate piano; an underscore made to sit under action |
| LOBBY B | 9047837288 | Playful Promenade (APMOfficial, Kaptain; Cartoons & Comedy Tunes) | 144 s | "Childish, carefree and cheerful"; pizzicato, flute, bassoon, acoustic guitar |
| LOBBY C | 140517328454242 | innocent soft funny (DistrokidOfficial, Kitty Kids Music) | 162 s | Kids genre, soft by title; album may carry pet/toy sounds |
| LOBBY D | 136954056039597 | cheerful jolly funny entertainment (same) | 82 s | Kids genre, cheerful |
| LOBBY E | 80191016555521 | playful bouncy funny upbeat kids pets (same) | 76 s | bouncy by title |
| LOBBY F | 105930077937035 | funny bouncy upbeat sunny positive (same) | 79 s | bouncy, sunny by title |
| CORRIDOR A **(default)** | 9046513297 | In A Pickle Underscore C (APMOfficial, The Box; Beds: Light & Playful) | 135 s | "Playful, quirky, suspenseful"; vibraphone, pizzicato, swing; **same album as Lobby A**, so the change at the gate is one family with more tension |
| CORRIDOR B | 1844611874 | Comedy Chase (APMOfficial, Martin Albert Sponticcia; Kids & Fun) | 166 s | tags: wood block, rattle, maraca, marimba, xylophone, vibraphone, pizzicato: toy percussion, chase by title |
| CORRIDOR C | 1845463710 | Comedy Chase (APMOfficial, Lloyd D. Thomas; COMEDY CARTOON) | 134 s | tags: glockenspiel, marimba, vibraphone, piano, organ, pizzicato, swing |
| CORRIDOR D | 99190652411254 | energetic funny fast run play fun (DistrokidOfficial, Kitty Kids Music) | 73 s | energetic and fast by title; same album as Lobby C to F |
| CORRIDOR E | 85619156985200 | jumping funny bouncing active kids (same) | 83 s | active, bouncing by title |
| CORRIDOR F | 127244946336320 | Gentlemen's Dash (Comedy Chase) (DistrokidOfficial, Midnight Jazz Society) | 127 s | swing-jazz chase; a different family (a jazz band) |
Note: the auto tags on some APM listings include "Christmas_music" and "Foghorn"; these are machine tags (descriptions say playful/quirky), but a listen is the check. Kitty Kids albums are for pets and kids: the manager should confirm no animal sounds in C to F.
Pairs that match by album: Lobby A + Corridor A (The Box), Lobby C to F + Corridor D, E (Kitty Kids).

## 2. Soft lane wind (N2, N9)
Today: wind beds are `bed_hub` (earshot wind/open) and the lane zones' `bed_z1` (wind/trees), `bed_z2` (wind/gale), `bed_z4` (wind/mountain), all 30 s, -22 LUFS, Volume 0.10, always on. New: **one `lane_wind` loop**, softer, only while the player runs on the lane.
| Cand | Source | Len | Peak | LUFS | Notes |
|---|---|---|---|---|---|
| A | the uploaded M4 `bed_z1` (id 136562055887312) at Volume 0.05 (-6 dB) | 30 s | -2.9 | -22.0 | no upload; still the old whistle character |
| **B (default)** | earshot wind/trees, low-passed 1.3 kHz | 24 s | -13.9 | -26.0 | 4 dB under the old beds before volume; rolled-off highs |
| C | earshot wind/open, low-passed 800 Hz | 24 s | -6.9 | -26.0 | lowest, roundest; loudest stretch is a gust at 17 s |
Seam (level of last 50 ms minus first 50 ms): A -6.2 dB, B -4.3 dB, C -3.0 dB: these are slow gusts inside a loop, the earshot loops are built seamless; G1's play check reads the wrap. The manager's ear decides.

## 3. Boss hits on the player (N15)
**Which key was the glass:** the strike's player-side cues are `strike_hit` (id 101771723513091, earshot hurt/thud) and `heart_break` (79319785708219, earshot **bulb/burst**, 0.40 s). `heart_break` is the glass-like one (a bulb bursting; `glass/break` was its candidate B), and it plays on every strike. My reading: **retire `heart_break` from the strike event**; slot 000a asks the manager to confirm which one. Weights 1 to 4 are GD-1's (one table drives feel and sound, TEAM CALL M6-PL-7); the manager's "small / big / huge" = weights 1 / 3 / 4, 2 in between. Each weight is a composite: low layer (sub or boom) + body + click + debris (rock crumble from weight 2/3 up), 3 takes each (rotate, never the same take twice). Every file has a sharp click in the first 60 ms so a phone speaker (little below 200 Hz) still carries it. Files are all at one loudness (peak -1, 0.4 s or longer at about -14 to -17 LUFS); **the ladder is carried by Volume, length and layers**, so weights stay in order whatever the speaker.
| Key | Weight | Default design (earshot) | Len s | Peak (dBFS) at s | LUFS | Volume | Rank |
|---|---|---|---|---|---|---|---|
| `hit_weight1` x3 | 1 small | hit/punch + thump/book | 0.34 | -1.0 at 0.020 | (<0.4 s) | 0.40 | M |
| `hit_weight2` x3 | 2 medium | impact/slam + hit/punch + knock/wood (debris) | 0.53 to 0.55 | -1.4 at 0.058 | -14.0 | 0.50 | M |
| `hit_weight3` x3 | 3 big | boom/deep + hit/drop + cajon/bass + break/rock (debris) | 0.90 | -1.0 at 0.074 | -15.5 | 0.62 | M |
| `hit_weight4` x3 | 4 huge, rare, Titan | pro_impact/short + slam/title + boom/door + kick/deep + break/rock | 1.20 | -1.0 at 0.072 | -14.1 | 0.78 | M |
Candidate B of each is on the page (weight 1: hit/drop + knock/wood; 2 (default): A is hit/drop + boom/short + hit/wood, 0.3 s, too short for its rung so B is the default; 3: pro_impact/short + hit/drop + rock; 4: pro_impact/deep + impact/car + rock). No tail is cut (all clean), all lead under 20 ms (`measurements.json`).
Takes: the three takes differ per file (different seeds); lengths per take in `measurements.json`.

## 4. Bag hit chain (N10)
`bag_hit_chain` is **three layers, one per huss of the burst**, played on top of the existing bag-tier thud (not instead): huss 1 a small accent, huss 2 accent + low thump, huss 3 (the end of the chain) body + sub + knock.
| File | Huss | Design | Len s | Peak | Volume |
|---|---|---|---|---|---|
| `bag_hit_chain_1` | 1 | thump/soft | 0.09 | -1.0 at 0.024 | 0.30 |
| `bag_hit_chain_2` | 2 | thump/book + hit/wood | 0.30 | -1.0 at 0.023 | 0.38 |
| `bag_hit_chain_3` | 3 | boom/short + hit/drop + thump/door | 0.28 | -1.0 at 0.037 | 0.48 |
Perfect grade: the same layers x1.15 Volume; Auto Punch's quieter chain: x0.5 (the fatigue rule's -6 dB). Plays on the thud's own trigger (one per landed huss, nothing new to hear for another player: the other-player punch is already 0.20).

## 5. Wiring spec for AU-1 (no code written here)
**Keys to add** (`Skins/brickbrawl/Sounds.lua`, `m6 = {...}` table in the m4 row shape; stub skin same keys, ids 0, volume 0):
`music_lobby = { ids = { 9046515443 }, volume = 0.12, group = "Music", space = "2D" }` (the pick; store id, not an upload; a second id may follow as the rotation partner), `music_lane = { ids = { 9046513297 }, volume = 0.13, ... }`, `lane_wind = { ids = { <upload> }, volume = 0.06, group = "Ambience", space = "2D" }`, `hit_weight1..4 = { ids = { t1, t2, t3 }, volume = 0.40 / 0.50 / 0.62 / 0.78, group = "Gameplay", space = "2D" }`, `bag_hit_chain = { ids = { l1, l2, l3 }, ... }` read by layer (huss number), not rotated; the three volumes above scale per layer.
**Where music changes:** the client already knows the area: `Audio.setZone(z)` is driven by `ZoneLighting.onZone` (0 = hub, 1 to 6 = zones past the gate; same signal as the bed crossfade). `Music.client.lua` takes an `area` from the same signal: **hub (0) = `music_lobby`; any zone >= 1 = `music_lane`**; crossfade at that change over `Config.Audio.MUSIC_CROSSFADE_S` = 2 s (the existing tween); the track never restarts on respawn, a window opening or a re-entry of the same area (`rk == current` returns early, as the bed does); a respawn in the hub plays lobby. Ducking unchanged (x0.5 in a fight and under stingers, x0.25 spin, 0 under rebirth). Both pick ids go in `Config`-free skin rows, the area rule in `Config.Audio.MUSIC_AREAS = { [0] = "music_lobby", default = "music_lane" }`.
**Wind:** `bed_hub` off (silent in the hub). Lane zones 1, 2, 4 (the wind beds): `bed_z1`, `bed_z2`, `bed_z4` are replaced by `lane_wind` on the lane (other beds, waves/rumble/drone, keep their level, TEAM CALL M6-PL-6). `lane_wind` runs only while the player **runs** above the run threshold: fade in 0.6 s to Volume 0.06; fade out 1.0 s when still, in a fight, or carrying-stopped; never restarts while it is up; decided at render per 0.25 s as AU-1's check logs. If the manager picks wind A: the same gate on `bed_z1` at 0.05.
**Hits:** `Fight.Attack` `hit` on the own player: play `hit_weight<w>` (GD-1's weight, one table) instead of `heart_break`; weight 1 also plays `strike_hit` x0.8; the red edge, `heart_last` (last heart only) and the boss's own `impact_b<type>` stay; once per 0.34 s as today; priority counter > strike > heart > wind-up. `heart_break` stays uploaded and wired as the fall-back while a `hit_weight` id is 0 (the old rule: not wired = fall to the old cue, never to another family).
**Fall-backs while an id is 0:** `hit_weight<w>` -> `heart_break` + `strike_hit` (today's sound); `bag_hit_chain` -> silence; `lane_wind` -> `bed_z1` at 0.05; `music_lobby` / `music_lane` -> existing `music` (0 = silent). A music id that fails to preload marks that id dead and the track falls to the other area track, then silence.

## 6. Silent on purpose
Wind in the hub and when still (no wind where nothing runs); no separate fight track (ducking covers it); no new sound for hits the player lands (existing grades); `strike_hit` alone is not enough for weight 2 and up (the manager asked for more).

## 7. Fairness
No competitive mode. All new cues are 2D for the player whose screen shows the event; music and wind are per-listener; no cue reveals another player's state.

## 8. Needs from the main session
- **Upload (16 files)** per `assets-src/audio/m6/upload-list.md`: `hit_weight1..4_{1,2,3}`, `bag_hit_chain_{1,2,3}`, `lane_wind_1`; group 432262304, licence box, grant the experience; ids to `team/assets.md`.
- **G1 load test:** `ContentProvider:PreloadAsync` on both default music ids (and any other the manager picks) and read `TimeLength`; envelope probe the music for loudness.
- **UNVERIFIED:** every sound's quality and whether these are "softer" and "more intense" (manager's ear); music loudness and loop ends; that the glass sound is `heart_break`; that the four store records still load in the game.
