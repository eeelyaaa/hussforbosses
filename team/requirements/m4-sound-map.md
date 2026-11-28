# M4 sound map (M4-01)

Owner: audio-specialist, 2026-11-28. Spec: `pack/sound-direction.md` as updated by what changed since the pack: **no stealing or shield sounds** (F8; every steal, shield, alert, ratchet and Iron Grip row is gone and nothing replaces it), the **release huss** (tap = one, near = two, perfect = three; the manager's "huss huss huss" recording is already uploaded; two hussies = two single-huss sounds, TEAM CALL in `verification/m3-04-huss-client.md`), **roaming bosses**, **auras**, the **Feel layer** (`requirements/m3-feel.md`, 20 events), **pets**, **upgrades** and **events** (`Config.Events`).
The team cannot hear: every number below is a measurement of a file (`assets-src/audio/m4/measurements.json`); how any of it sounds is `UNVERIFIED` until the manager has listened.

**Listening page:** `assets-src/audio/m4/candidates/index.html` (84 slots, 103 candidates; open it in a browser). Each slot marks its default `[DEFAULT]`, so the build does not wait: the orchestrator uploads `assets-src/audio/m4/final/` (the default candidate's takes, 167 files). The manager's pick replaces a default later by renaming nothing but the key's id.
**Sources:** earshot (installed in `.venv-audio/`, learned designs, several takes, rendered by `tools/audio/m4_build.py`; rendered sounds are ours) for every effect and ambience bed; Higgsfield `elevenlabs_music_v2_5` for the two music candidates. **No Creator Store ids**: finding and probing a store id needs Studio, which this task does not touch, and an id is never guessed. Creator Store stays the fallback for any slot the manager rejects (a follow-up for the main session, holding `studio`).
**Higgsfield spend this task:** 8.72 credits (two 30 s tracks at 4.36), balance 32.96 -> 24.24. Under the 10 credit ceiling. Everything else cost nothing.

## Decisions made without asking (TEAM CALLs, also in `decisions.md`)
1. Release huss: no new huss sounds. Tap and far release = one single (02 A / 01 A strict alternation, as built); near release = two singles (02 A then 01 A); perfect = F. No candidates are offered for these (the manager picked them on 2026-11-25); slot `00` on the page only lets the manager hear them beside the new hits.
2. `hussOver` (the bar ran out) is silent: a single huss already plays at release; a second sound would make a one-huss hit sound like two events.
3. `bossWindup` (the screen-edge warning) has no sound of its own: the body type's wind-up cue (`windup_b<n>`) is its sound.
4. `zoneEntered` is silent (pack: "walking through a zone gate: silent; the ambience bed crossfades").
5. Boss voices: one rendered voice per zone (`voice_z1..6`, 3 takes) is used for the call, grunt, defeat and gloat by speed and volume (pack tier table), not 3 files each. Fewer files; the manager can ask for separate ones.
6. Music is Higgsfield only (two candidates). Higgsfield music licence for a shipped Roblox game was never confirmed by the manager (`vault/roblox-docs/audio-tools-earshot-higgsfield.md`). The orchestrator uploads default A under "YES to everything" for audio; if that was not meant to cover Higgsfield music, skip `music` and Music plays nothing until the manager picks a store track. Flagged in `manager-todo.md`.

## Mix groups (SoundService `SoundGroup`s, the existing "Burst" and "Effects" groups stay)
`UI` (0.30), `Gameplay` (the existing Burst and Effects groups sit inside it), `Pets`, `Events`, `Ambience`, `Music`. Settings: Music slider drives `Music` and `Ambience`; Effects slider drives all the others; saved already (`settings.music`, `settings.effects`). Never more than 3 UI sounds and 8 Gameplay voices at once. Priority when two collide: F and the Perfect sting, then heart-lost and heartbeat, then hits, then boss voices and attacks, then cash and UI, then others' sounds and roaming steps, then ambience, then music.

## The keys: event -> key -> source -> loudness -> group -> volume -> space -> instances -> rolloff and ducking
Loudness: every one-shot is gain-levelled to peak -1 dBFS and no louder than -14 LUFS (clips under 0.4 s read no LUFS: peak is the figure); beds -22 LUFS; music -16 LUFS. "Cands" = candidates on the page; "Takes" = files per key (never the same take twice in a row, speed +-2 %). Length, peak, LUFS are of take 1. Volume is a start value for the manager's ear.

| Key | Event | Cands | Takes | Source | Len s | Peak dBFS | LUFS | Group | Volume | Space | Max instances | Rolloff and ducking |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `perfect_sting` | hussThree: a perfect release (replaces the stand-in) | 3 | 2 | earshot tick/glass | 0.50 | -1.0 | -16.4 | Gameplay | 0.40 | 2D own | 1 | -; music x0.5 for 0.8 s |
| `hit_medium` | bossHit: each punch that lands on a boss, medium (Good: small, Perfect: medium) | 3 | 3 | earshot hit/drop | 0.24 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 2D own fight / 3D at the boss when another player fights it (0.20) | 2 at once | 3D: 8 / 60 studs, linear |
| `boss_defeat` | bossDefeated: the defeat sting as the boss flashes white | 3 | 2 | earshot success/triad | 1.00 | -5.6 | -14.0 | Gameplay | 0.60 | 2D own (3D 0.25 for onlookers) | 1 | 8 / 70; music x0.5 for 1.2 s |
| `titan_arrive` | Titan arrival stinger (server announcement, 2D, once) | 3 | 1 | earshot gong/hit | 2.00 | -5.2 | -14.0 | Events | 0.60 | 2D, the whole server | 1 | -; music x0.5 for 2.2 s |
| `rush_start` | Rare Rush starts (server announcement, 2D) | 3 | 1 | earshot notify/motif | 1.00 | -9.6 | -14.0 | Events | 0.50 | 2D, the whole server | 1 | -; music x0.5 for 1.2 s |
| `pet_equip` | petEquipped: a pet is equipped | 3 | 1 | earshot success/fifth | 0.80 | -8.0 | -14.0 | Pets | 0.45 | 2D own | 1 | - |
| `upgrade_buy` | upgradeBought: a Strength, Speed or boss upgrade bought (the server's yes) | 3 | 1 | earshot success/rise | 0.80 | -6.2 | -14.0 | Gameplay | 0.45 | 2D | 2 | - |
| `ui_press` | Any kit button press (one sound per press) | 3 | 1 | earshot tap/tone | 0.20 | -1.8 | (<0.4 s) | UI | 0.30 | 2D | 3 UI at once, 1 per press | - |
| `music` | Hub and lane music (rotation; the build crossfades 2 s) | 2 | 1 | Higgsfield elevenlabs_music_v2_5 (A, B) | 30.04 | -3.6 | -16.0 | Music | 0.12 | 2D | 1 (rotation, 2 s crossfade) | -; ducks: x0.5 in a fight, x0.25 under spin, 0 under rebirth, x0.5 under stingers |
| `ui_open` | Panel opens | 1 | 1 | earshot open/lift | 0.40 | -9.8 | -14.0 | UI | 0.30 | 2D | 3 UI at once, 1 per press | - |
| `ui_close` | Panel closes | 1 | 1 | earshot close/drop | 0.35 | -1.4 | (<0.4 s) | UI | 0.30 | 2D | 3 UI at once, 1 per press | - |
| `ui_refuse` | refusal / greyed press | 1 | 1 | earshot error/double | 0.30 | -1.1 | (<0.4 s) | UI | 0.30 | 2D | 3 UI at once, 1 per press | - |
| `ui_toggle` | Settings toggle | 1 | 1 | earshot toggle/up | 0.20 | -1.0 | (<0.4 s) | UI | 0.30 | 2D | 3 UI at once, 1 per press | - |
| `ui_hover` | Hover (desktop only) | 1 | 1 | earshot hover/tone | 0.10 | -2.3 | (<0.4 s) | UI | 0.12 | 2D | 1 (one per 0.06 s; never on touch) | - |
| `hit_small` | bossHit small | 1 | 3 | earshot knock/soft | 0.20 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 2D own fight / 3D at the boss when another player fights it (0.20) | 2 at once | 3D: 8 / 60 studs, linear |
| `hit_large` | bossHit large / bossHitPerfect / bagHitBig low layer | 1 | 3 | earshot boom/short | 0.29 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 2D own fight / 3D at the boss when another player fights it (0.20) | 2 at once | 3D: 8 / 60 studs, linear |
| `brick_thump` | bossPlaced thump / the third thud's low layer | 1 | 2 | earshot thump/door | 0.19 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 3D at the object | 2 | 8 / 60 studs |
| `brick_snap` | new bag tier / small snaps | 1 | 2 | earshot knock/snap | 0.14 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 3D at the object | 2 | 8 / 60 studs |
| `pop_lift` | carryPickup, Pick Up, grab: the lift pop; also the defeat pop | 1 | 2 | earshot pop/pluck | 0.29 | -1.0 | (<0.4 s) | Gameplay | 0.40 | 2D own | 1 | - |
| `pop_deflate` | dropped boss lost (5 s ran out) | 1 | 1 | earshot pop/bubble | 0.25 | -1.0 | (<0.4 s) | Gameplay | 0.40 | 2D own | 1 | - |
| `crate_knock` | delivery crate | 1 | 2 | earshot knock/hollow | 0.25 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 3D at the object | 2 | 8 / 60 studs |
| `carry_step` | carry footsteps and the landing step | 1 | 6 | earshot land/wood | 0.30 | -1.0 | (<0.4 s) | Gameplay | 0.30 | 3D at the carrier | 2 (1 per step) | 6 / 45 studs |
| `hazard_hit` | hazardHit: a hazard knocks the carried boss off | 1 | 2 | earshot boom/door | 0.29 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 2D own | 1 | - |
| `heart_lost` | playerHit: a heart lost (two-note drop, 2D) | 1 | 1 | earshot error/fall | 0.45 | -11.4 | -14.0 | Gameplay | 0.50 | 2D own | 1 (at most one per 0.34 s, as the red edge) | - |
| `heartbeat` | heartbeat: one heart left, lub then dub, 0.85 s apart | 1 | 2 | earshot kick/soft | 0.20 | -1.0 | (<0.4 s) | Gameplay | 0.30 | 2D own | 1 (lub then dub 0.85 s apart is scheduled by Audio) | -; stops with the heartbeat effect |
| `fight_start` | Fight starts (boss call plays with it) | 1 | 1 | earshot notify/lift | 0.60 | -9.2 | -14.0 | Gameplay | 0.50 | 2D own | 1 | -; music x0.5 for the fight (set by Fight) |
| `fight_lost` | Fight lost: a short toy tumble | 1 | 1 | earshot person/fall | 0.90 | -1.0 | -15.3 | Gameplay | 0.50 | 2D own | 1 | -; music returns after it |
| `enrage_roar` | BossFx enrage (tier 4+): a roar burst | 1 | 2 | earshot whoosh/heavy | 0.70 | -2.2 | -14.1 | Gameplay | 0.45 | 3D at the boss | 1 per boss, 2 total | 10 / 90 studs |
| `cash_tick` | incoming cash tick / boss number turns green | 1 | 3 | earshot tick/metal | 0.25 | -1.0 | (<0.4 s) | Gameplay | 0.25 | 2D own | 1 (at most one per 5 s for the green number, one per 10 s for the dot) | - |
| `cash_collect` | incomeCollect, collect a pad | 1 | 1 | earshot success/done | 0.70 | -6.4 | -14.0 | Gameplay | 0.50 | 2D own | 1 (coin_run alongside) | -; music x0.5 under cash_big |
| `cash_big` | buy figure: pass, pack, offline earnings | 1 | 1 | earshot purchase/chime | 1.20 | -6.4 | -14.0 | Gameplay | 0.50 | 2D own | 1 (coin_run alongside) | -; music x0.5 under cash_big |
| `coin_run` | offline earnings / cash pack coin run | 1 | 1 | earshot coins/floor | 0.80 | -1.0 | -17.2 | Gameplay | 0.50 | 2D own | 1 (coin_run alongside) | -; music x0.5 under cash_big |
| `pet_chirp` | pet idle chirp (own pet only; at most one per 20 s) | 1 | 4 | earshot pluck/kalimba_soft | 0.30 | -1.0 | (<0.4 s) | Pets | 0.15 | 3D at the owner's own pet only | 1 (at most one per 20 s per player) | 6 / 40 studs |
| `titan_soon` | titanSoon: 30 s warning banner | 1 | 1 | earshot notify/lift | 0.80 | -8.5 | -14.0 | Events | 0.40 | 2D, the whole server | 1 (the banner queue plays one at a time, 4 s each) | - |
| `titan_leaving` | titanLeaving banner | 1 | 1 | earshot receive/drop | 0.50 | -9.9 | -14.0 | Events | 0.40 | 2D, the whole server | 1 (the banner queue plays one at a time, 4 s each) | - |
| `rush_end` | Rare Rush ends | 1 | 1 | earshot notify/pair | 0.90 | -4.0 | -14.0 | Events | 0.40 | 2D, the whole server | 1 (the banner queue plays one at a time, 4 s each) | - |
| `announce` | server announcement banner (titanBeaten, titanMore) | 1 | 1 | earshot notify/single | 0.60 | -3.8 | -14.0 | Events | 0.40 | 2D, the whole server | 1 (the banner queue plays one at a time, 4 s each) | - |
| `titan_step` | Titan footstep (heavier than a boss step) | 1 | 3 | earshot boom/deep | 0.33 | -1.0 | (<0.4 s) | Gameplay | 0.50 | 3D at the Titan | 1 per footfall | 12 / 110 studs |
| `thud_bag2` | bag tier 2 thud (Strength 6 to 10) | 1 | 3 | earshot hit/drop | 0.23 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 2D own (3D 0.20 for others' third thud) | 2 at once | 8 / 60 |
| `thud_bag3` | bag tier 3 thud (Strength 11 to 15) | 1 | 3 | earshot hit/wood | 0.25 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 2D own (3D 0.20 for others' third thud) | 2 at once | 8 / 60 |
| `thud_bag4` | bag tier 4 thud (Strength 16 to 20) | 1 | 3 | earshot ice/crack | 0.25 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 2D own (3D 0.20 for others' third thud) | 2 at once | 8 / 60 |
| `thud_bag5` | bag tier 5 thud (Strength 21 to 25) | 1 | 3 | earshot boom/short | 0.25 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 2D own (3D 0.20 for others' third thud) | 2 at once | 8 / 60 |
| `thud_bag6` | bag tier 6 thud (Strength 26 to 30) | 1 | 3 | earshot boom/deep | 0.25 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 2D own (3D 0.20 for others' third thud) | 2 at once | 8 / 60 |
| `step_b1` | BossMoves walk 'step', body type 1 | 1 | 3 | earshot thump/door | 0.19 | -1.0 | (<0.4 s) | Gameplay | 0.30 | 3D at the boss's feet | 4 steps at once in all, 1 per boss per 0.25 s | 8 / 70 studs |
| `step_b2` | BossMoves walk 'step', body type 2 | 1 | 3 | earshot land/wood | 0.25 | -1.0 | (<0.4 s) | Gameplay | 0.30 | 3D at the boss's feet | 4 steps at once in all, 1 per boss per 0.25 s | 8 / 70 studs |
| `step_b3` | BossMoves walk 'step', body type 3 | 1 | 3 | earshot step/twigs | 0.25 | -1.0 | (<0.4 s) | Gameplay | 0.30 | 3D at the boss's feet | 4 steps at once in all, 1 per boss per 0.25 s | 8 / 70 studs |
| `step_b4` | BossMoves walk 'step', body type 4 | 1 | 3 | earshot hit/wood | 0.25 | -1.0 | (<0.4 s) | Gameplay | 0.30 | 3D at the boss's feet | 4 steps at once in all, 1 per boss per 0.25 s | 8 / 70 studs |
| `step_b5` | BossMoves walk 'step', body type 5 | 1 | 3 | earshot step/lawn | 0.25 | -1.0 | (<0.4 s) | Gameplay | 0.30 | 3D at the boss's feet | 4 steps at once in all, 1 per boss per 0.25 s | 8 / 70 studs |
| `step_b6` | BossMoves walk 'step', body type 6 | 1 | 3 | earshot whoosh/stick | 0.25 | -1.0 | (<0.4 s) | Gameplay | 0.30 | 3D at the boss's feet | 4 steps at once in all, 1 per boss per 0.25 s | 8 / 70 studs |
| `step_b7` | BossMoves walk 'step', body type 7 | 1 | 3 | earshot pop/soft | 0.25 | -1.0 | (<0.4 s) | Gameplay | 0.30 | 3D at the boss's feet | 4 steps at once in all, 1 per boss per 0.25 s | 8 / 70 studs |
| `windup_b1` | BossFx windup, body type 1 (0.12 s) | 1 | 2 | earshot swish/soft | 0.12 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 3D at the boss (2D if it is the player's own fight) | 2 per boss, 6 in all | 10 / 80 studs |
| `windup_b2` | BossFx windup, body type 2 (0.12 s) | 1 | 2 | earshot zip_tie/pull | 0.12 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 3D at the boss (2D if it is the player's own fight) | 2 per boss, 6 in all | 10 / 80 studs |
| `windup_b3` | BossFx windup, body type 3 (0.12 s) | 1 | 2 | earshot swish/flick | 0.12 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 3D at the boss (2D if it is the player's own fight) | 2 per boss, 6 in all | 10 / 80 studs |
| `windup_b4` | BossFx windup, body type 4 (0.12 s) | 1 | 2 | earshot step/powder | 0.12 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 3D at the boss (2D if it is the player's own fight) | 2 per boss, 6 in all | 10 / 80 studs |
| `windup_b5` | BossFx windup, body type 5 (0.12 s) | 1 | 2 | earshot swish/cane | 0.12 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 3D at the boss (2D if it is the player's own fight) | 2 per boss, 6 in all | 10 / 80 studs |
| `windup_b6` | BossFx windup, body type 6 (0.12 s) | 1 | 2 | earshot wings/flap | 0.12 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 3D at the boss (2D if it is the player's own fight) | 2 per boss, 6 in all | 10 / 80 studs |
| `windup_b7` | BossFx windup, body type 7 (0.12 s) | 1 | 2 | earshot pop/pluck | 0.12 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 3D at the boss (2D if it is the player's own fight) | 2 per boss, 6 in all | 10 / 80 studs |
| `impact_b1` | BossFx impact, body type 1 (0.2 s) | 1 | 2 | earshot hit/punch | 0.20 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 3D at the boss (2D if own fight) | 2 per boss, 6 in all | 10 / 80 studs |
| `impact_b2` | BossFx impact, body type 2 (0.2 s) | 1 | 2 | earshot slapstick/crack | 0.20 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 3D at the boss (2D if own fight) | 2 per boss, 6 in all | 10 / 80 studs |
| `impact_b3` | BossFx impact, body type 3 (0.2 s) | 1 | 2 | earshot whip/crack | 0.20 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 3D at the boss (2D if own fight) | 2 per boss, 6 in all | 10 / 80 studs |
| `impact_b4` | BossFx impact, body type 4 (0.2 s) | 1 | 2 | earshot hit/wood | 0.20 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 3D at the boss (2D if own fight) | 2 per boss, 6 in all | 10 / 80 studs |
| `impact_b5` | BossFx impact, body type 5 (0.2 s) | 1 | 2 | earshot whoosh/plank | 0.20 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 3D at the boss (2D if own fight) | 2 per boss, 6 in all | 10 / 80 studs |
| `impact_b6` | BossFx impact, body type 6 (0.2 s) | 1 | 2 | earshot hit/slap | 0.20 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 3D at the boss (2D if own fight) | 2 per boss, 6 in all | 10 / 80 studs |
| `impact_b7` | BossFx impact, body type 7 (0.2 s) | 1 | 2 | earshot hit/slap | 0.20 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 3D at the boss (2D if own fight) | 2 per boss, 6 in all | 10 / 80 studs |
| `voice_z1` | zone 1 boss voice: call, grunt, defeat, gloat (speed and volume by tier and use) | 1 | 3 | earshot chirp/robin | 0.50 | -5.5 | -14.0 | Gameplay | 0.40 | 3D at the boss (2D if own fight) | 1 per boss, 3 in all; -3 dB while F plays | 10 / 80 studs |
| `voice_z2` | zone 2 boss voice: call, grunt, defeat, gloat (speed and volume by tier and use) | 1 | 3 | earshot dog/small | 0.50 | -2.2 | -14.0 | Gameplay | 0.40 | 3D at the boss (2D if own fight) | 1 per boss, 3 in all; -3 dB while F plays | 10 / 80 studs |
| `voice_z3` | zone 3 boss voice: call, grunt, defeat, gloat (speed and volume by tier and use) | 1 | 3 | earshot cat/meow | 0.50 | -2.2 | -14.0 | Gameplay | 0.40 | 3D at the boss (2D if own fight) | 1 per boss, 3 in all; -3 dB while F plays | 10 / 80 studs |
| `voice_z4` | zone 4 boss voice: call, grunt, defeat, gloat (speed and volume by tier and use) | 1 | 3 | earshot owl/hoot | 0.50 | -5.5 | -14.0 | Gameplay | 0.40 | 3D at the boss (2D if own fight) | 1 per boss, 3 in all; -3 dB while F plays | 10 / 80 studs |
| `voice_z5` | zone 5 boss voice: call, grunt, defeat, gloat (speed and volume by tier and use) | 1 | 3 | earshot frog/croak | 0.50 | -1.8 | -14.0 | Gameplay | 0.40 | 3D at the boss (2D if own fight) | 1 per boss, 3 in all; -3 dB while F plays | 10 / 80 studs |
| `voice_z6` | zone 6 boss voice: call, grunt, defeat, gloat (speed and volume by tier and use) | 1 | 3 | earshot laser/chip | 0.36 | -1.0 | (<0.4 s) | Gameplay | 0.40 | 3D at the boss (2D if own fight) | 1 per boss, 3 in all; -3 dB while F plays | 10 / 80 studs |
| `element_z1` | zone 1 element layer on a signature impact (0.15 s) | 1 | 2 | earshot step/twigs | 0.15 | -1.0 | (<0.4 s) | Gameplay | 0.35 | 3D at the boss | 1 per impact | 10 / 80 studs |
| `element_z2` | zone 2 element layer on a signature impact (0.15 s) | 1 | 2 | earshot step/pebbles | 0.15 | -1.0 | (<0.4 s) | Gameplay | 0.35 | 3D at the boss | 1 per impact | 10 / 80 studs |
| `element_z3` | zone 3 element layer on a signature impact (0.15 s) | 1 | 2 | earshot floor/creak | 0.15 | -1.0 | (<0.4 s) | Gameplay | 0.35 | 3D at the boss | 1 per impact | 10 / 80 studs |
| `element_z4` | zone 4 element layer on a signature impact (0.15 s) | 1 | 2 | earshot ice/crack | 0.15 | -1.1 | (<0.4 s) | Gameplay | 0.35 | 3D at the boss | 1 per impact | 10 / 80 studs |
| `element_z5` | zone 5 element layer on a signature impact (0.15 s) | 1 | 2 | earshot water/sizzle | 0.15 | -1.0 | (<0.4 s) | Gameplay | 0.35 | 3D at the boss | 1 per impact | 10 / 80 studs |
| `element_z6` | zone 6 element layer on a signature impact (0.15 s) | 1 | 2 | earshot zap/laser | 0.15 | -1.0 | (<0.4 s) | Gameplay | 0.35 | 3D at the boss | 1 per impact | 10 / 80 studs |
| `bed_hub` | 2D ambience bed, hub (looped, crossfaded 1.5 s) | 1 | 1 | earshot wind/open | 30.00 | -4.8 | -22.0 | Ambience | 0.10 | 2D loop | 1 per zone, 2 during a 1.5 s crossfade | -; never ducked |
| `bed_z1` | 2D ambience bed, z1 (looped, crossfaded 1.5 s) | 1 | 1 | earshot wind/trees | 30.00 | -2.9 | -22.0 | Ambience | 0.10 | 2D loop | 1 per zone, 2 during a 1.5 s crossfade | -; never ducked |
| `bed_z2` | 2D ambience bed, z2 (looped, crossfaded 1.5 s) | 1 | 1 | earshot wind/gale | 30.00 | -5.8 | -22.0 | Ambience | 0.10 | 2D loop | 1 per zone, 2 during a 1.5 s crossfade | -; never ducked |
| `bed_z3` | 2D ambience bed, z3 (looped, crossfaded 1.5 s) | 1 | 1 | earshot waves/sand | 30.00 | -8.7 | -22.0 | Ambience | 0.10 | 2D loop | 1 per zone, 2 during a 1.5 s crossfade | -; never ducked |
| `bed_z4` | 2D ambience bed, z4 (looped, crossfaded 1.5 s) | 1 | 1 | earshot wind/mountain | 30.00 | -8.0 | -22.0 | Ambience | 0.10 | 2D loop | 1 per zone, 2 during a 1.5 s crossfade | -; never ducked |
| `bed_z5` | 2D ambience bed, z5 (looped, crossfaded 1.5 s) | 1 | 1 | earshot rumble/quake | 30.00 | -8.6 | -22.0 | Ambience | 0.10 | 2D loop | 1 per zone, 2 during a 1.5 s crossfade | -; never ducked |
| `bed_z6` | 2D ambience bed, z6 (looped, crossfaded 1.5 s) | 1 | 1 | earshot drone/dark | 33.47 | -12.8 | -22.0 | Ambience | 0.10 | 2D loop | 1 per zone, 2 during a 1.5 s crossfade | -; never ducked |

## Existing keys that are kept (already uploaded, `Skins/brickbrawl/Sounds.lua`)
`burstVoice` (F, three hussies), `singleHuss[1..2]` (02 A, 01 A, x1.25), `thud.bag1` (stand-in, 3 takes), `swish` (not played since M3: no Miss exists), `sting` (the stand-in tick; replaced by `perfect_sting` when the pick is uploaded, nothing else changes). New `thud_bag2..6` follow the pack's tier table (Strength 6-10, 11-15, ...); until uploaded, tiers 2 to 6 use `thud.bag1`.

## Event -> sound (every Feel row, every M4 event)
Rank: M = must-have, N = nice-to-have (can ship after the gate). `own` = own player, 2D. Keys in the first column of the table above.

### Release huss and bag (Feel rows)
| Event | Sound | Rank |
|---|---|---|
| `hussThree` (perfect release) | `burstVoice` (F) + `perfect_sting` at the same instant; three thuds +2 dB | M |
| `hussNear` (two hussies) | `singleHuss` 02 A then 01 A at the two beat times; no F, no sting | M |
| `hussTap` (one huss) | `singleHuss` alternating; no sting | M |
| `hussOver` | silent (decision 2) | - |
| `bagHit` (each landed beat on the own bag) | the tier's `thud_bag<t>` (`thud.bag1` for tier 1), takes rotate | M |
| `bagHitBig` (beat 3 of a three) | tier thud at x0.90 speed +3 dB plus `brick_thump` | M |
| bag tier changes | `brick_snap`, 3D at the bag | N |

### Fights, being hit, bosses (Feel rows, BossFx kinds, BossMoves)
| Event | Sound | Rank |
|---|---|---|
| Fight starts | `fight_start` plus the boss's `voice_z<zone>` call at its tier pitch (pack table); music x0.5 | M |
| `bossHit` (each landed punch) | `hit_small` (Good) or `hit_medium` (Perfect-grade); the zone grunt (`voice_z`) on punch 1 only | M |
| `bossHitPerfect` (beat 3 of a three) | `hit_large` plus `brick_thump`; grunt x0.88 +3 dB | M |
| `bossWindup` / BossFx `windup` | `windup_b<body type>` at the tier's attack pitch (pack table), 3D at the boss | M |
| BossFx `impact` (attack, lastHeart) | `impact_b<body type>`; on a signature move also `element_z<zone>`; second beat at x1.10 -4 dB, no third | M |
| `playerHit` (a heart lost) | `heart_lost` on the impact frame (the impact itself plays from the row above) | M |
| `heartbeat` (one heart left) | `heartbeat` take 1 (lub) then take 2 (dub, 0.18 s later, -3 dB), every 0.85 s, stops with the effect; own fight only | N |
| `lastHeart` | `impact_b` +2 dB x0.92 speed, then `fight_lost` 0.05 s after; no `heart_lost` (pack) | M |
| Fight lost / Run | `fight_lost`; music returns | M |
| BossFx `enrage` (tier 4+) | `enrage_roar`, 3D at the boss | N |
| `bossDefeated` | `voice_z` defeat (0 s), `hit_large` (0.45 s), `boss_defeat` (0.50 s), `pop_lift` (about 0.80 s) | M |
| BossFx `defeat`, `cheer` kinds | covered by the row above; `cheer` silent | - |
| Aura idle (tier 4+ particles) | silent on purpose: a constant state, up to 20 of them in earshot | - |

### Roaming bosses and Titan
| Event | Sound | Rank |
|---|---|---|
| `BossMoves.onMove` `walk` / `step` of a roaming boss | `step_b<body type>` 3D at the boss: one per footfall, within 70 studs only, at most one per boss per 0.25 s, at most 4 at once in all. Tier 4+ bosses play it x0.92 speed | M |
| A boss walking out of range | silent (rolloff) | - |
| Titan footstep | `titan_step`, 3D, 12 / 110 studs | N |
| Titan arrives (`Events` roamer spawned) | `titan_arrive`, 2D, the whole server, once; music x0.5 for 2.2 s | M |
| `titanSoon` (30 s before) / `titanLeaving` | `titan_soon` / `titan_leaving` with the banner | N |
| `titanBeaten` / `titanMore` banner | `announce` (the beaten fighter also hears `boss_defeat`) | N |
| Rare Rush starts / ends | `rush_start` / `rush_end`, 2D, whole server | M / N |
| Carried boss: pickup / hazard hit / landing | `pop_lift` / `hazard_hit` plus the zone grunt / one `carry_step` +3 dB | M |
| Carry footsteps | `carry_step` 3D at the carrier | N |
| Dropped boss lost (5 s) | `pop_deflate` | N |

### Upgrades, pets, base, UI
| Event | Sound | Rank |
|---|---|---|
| `upgradeBought` (Upgrades.Result ok, buyStrength, buySpeed) | `upgrade_buy`, once, on the server's yes | M |
| `petEquipped` | `pet_equip` | M |
| Pet idle | `pet_chirp`, 3D at the own pet only, at most one per 20 s per player, never in a fight, never at another player's pet | N |
| `bossPlaced` | `brick_thump` and `cash_tick` | M |
| `incomeCollect` | `cash_collect` (several pads in a row: speed steps up 4 % per pad, resets after 1.5 s) | M |
| Offline earnings collected / cash pack bought / pass bought | `cash_big` (+ `coin_run` for earnings and packs) | M |
| Boss number turns green; "level affordable" dot | `cash_tick`, at most once per 5 s / 10 s | N |
| Delivery crate arrives | `crate_knock`, 3D | N |
| Pick Up / grab | `pop_lift` | M |
| Spin tick | `ui_press` at x1.3 speed, slowing with the wheel; reveal = `upgrade_buy` stepped x0.9..x1.4 by tier | N |
| Any panel opens / closes | `ui_open` / `ui_close` | M |
| Any button press | `ui_press` (one sound per press; a press that also plays a result sound plays only the result) | M |
| Settings toggle | `ui_toggle` | N |
| `refusal` (any ok = false, greyed press) | `ui_refuse`, at most one per 0.5 s | M |
| Hover (mouse only) | `ui_hover`, never on touch | N |
| `zoneEntered` | silent (bed crossfades 1.5 s) | - |
| `carryPickup`, `bossPlaced` camera dips | covered above | - |

### Ambience and music
| Zone | Bed key | Design | Point sources (nice-to-have, after the builder places props) |
|---|---|---|---|
| Hub / base | `bed_hub` | earshot wind/open | bags punched (the thuds), crate |
| 1 Brick Meadow | `bed_z1` | wind/trees | bush rustle |
| 2 Sand Blocks | `bed_z2` | wind/gale | flapping cloth |
| 3 Pirate Plates | `bed_z3` | waves/sand | creaking wood, gulls |
| 4 Ice Blocks | `bed_z4` | wind/mountain | ice creak, drip |
| 5 Lava Bricks | `bed_z5` | rumble/quake | bubbling |
| 6 Space Baseplate | `bed_z6` | drone/dark | console beep |
One 2D bed per zone, crossfaded 1.5 s on the zone change (Feel's `zoneEntered` poll, 2 a second, is the trigger). Point sources and the six hazard loops are **not in M4-01** (hazard sound design stays M5 unless the manager asks): `UNVERIFIED`, nice-to-have.
`music`: starts at the first spawn from `ReplicatedFirst/Music.client.lua`, one track at a time (A first, B if kept, 2 s crossfade), ducking as in the key table; never restarts on respawn or a window.

## Silent on purpose (reason each)
`hussOver` (single huss already plays), `bossWindup` edge band (windup cue is its sound), `zoneEntered`, aura particles idle, BossFx `cheer`, a placed boss's idle, power numbers, damage numbers (the hit answers), hold-bar fill (a state), pad countdowns, the zone strip, other players' UI/purchases/upgrades/pets, hover on touch, pads reaching their cap, walking with no boss (Roblox defaults).

## Fairness
No steal or shield sounds exist. New cues: all own-player 2D except boss steps, wind-ups, impacts and voices (3D, they tell a nearby player where a boss is, which the boss's body already shows within 70 to 80 studs). Event stingers (Titan, Rush) go to the whole server on purpose, as the banner does. Pets are heard by their owner only.

## Wiring needs (the wiring task, M4-05; no code written here)
1. Upload `assets-src/audio/m4/final/` (167 files) to group 432262304 with the license agreement ticked, experience granted; record ids in `team/assets.md` (file `<key>_<n>.wav` -> id). Beds are 5.3 MB each, music 5.3 MB; all under 20 MB.
2. Add to `Skins/brickbrawl/Sounds.lua`, one table per key: `m4 = { <key> = { id1, id2, ... } }` in take order (`music` = { A }, `music_alt`), plus per-key `volume`, `group`, `space` from the key table. Controllers read Feel through `Feel.onEvent(name, info)` or an Audio `feel(name, info)` function (`m3-feel.md`, "For M4").
3. Boss sounds: BossFx/BossMoves events with the body type (1..7) and the zone (1..6) and tier from the creature id; pitches from the pack's tier table.
4. Mix: new `SoundGroup`s above; ducking via a Music group volume tween (x0.5, x0.25, 0).
5. Verify (the wiring task, `studio` lock): every id preloads, one play per event, nothing stacks, groups and volumes, console clean. How it sounds stays `UNVERIFIED`.
