# M5 sound map (M5-S-1)

Owner: audio-specialist, 2026-11-28. Adds to `requirements/m4-sound-map.md` (every M4 key, rule and mix group stands; this file only adds). Sources of the events: `requirements/m5-design.md` sections 1.7 (fight-back), 3 (bag boss), 4 to 5 (rewards), 6 (alerts), 8 (tutorial), the zone card (`m5-plan.md` M5-ZC-1) and **`requirements/m5-fun-ui.md` section 5, which exists: its key names are used exactly** (`ui_tab`, `ui_count`, `ui_pop`, `ui_badge`, `ui_stamp`, `reward_card`, `reveal_sting`, `chest_shake`, `chest_open`, `rebirth_sting`, `tut_step`). Its kinds with no key of their own map as in TEAM CALL 6.
The team cannot hear: every number is a measurement of a rendered file (`assets-src/audio/m5/measurements.json`). How any of it sounds is `UNVERIFIED` until the manager has listened.

**Listening page:** `assets-src/audio/m5/candidates/index.html` (open in a browser). First section **"Now in the game"** (`000a` to `000d`): the 29 uploaded M4 sounds with their Roblox asset ids, listen-only, so the manager can judge them in one place and name any key to change. Then 32 M5 slots (67 candidates; 17 slots have three, 1 have two, the rest one). Each slot marks its default `[DEFAULT]` = A, so the build does not wait: `assets-src/audio/m5/final/` (39 files as `<key>_<n>.wav`) is the upload set.
**Sources:** earshot (`.venv-audio/`, learned designs, rendered by `tools/audio/m5_build.py`; the page for the uploaded set by `tools/audio/m5_nowpage.py`; rendered sounds are ours, so no licence question). **No Higgsfield** (nothing needed it: cost 0, balance unchanged), **no Creator Store ids** (needs Studio, not used). Levelling as M4: peak -1 dBFS, clips of 0.4 s or more no louder than -14 LUFS, lead silence under -45 dB removed, a 60 ms fade-out under 0.5 s and 150 ms from 0.5 s (30 ms on the wind-up risers). `scripts/listening_page.py` gained a slot-level `listen_only` flag for the first section.

## Decisions made without asking (TEAM CALLs, also in `decisions.md`)
1. **Wind-up cues are four files by body type, not seven** (plan row: "wind-up per body type (4)"): `windup_swing` = body types 1, 3, 5; `windup_pull` = 2; `windup_heavy` = 4; `windup_flap` = 6, 7 (grouped by the M4 designs). The Bag Brute (body type 5) plays `chain_rattle` instead of `windup_swing`. The M4 0.12 s `windup_b*` stay for BossFx's own kick and as the fall-back.
2. **Wind-ups last 0.6 to 1.4 s (2.0 s in the tutorial), so the cue is a 1.0 s riser aligned to the strike**: the wiring starts it so that its END meets `strikeAt` (`TimePosition = max(0, 1.0 - windupS x speed)`, speed = clamp(1.0 / windupS, 0.8, 1.5)). The telegraph is colour + shape + sound, so a muted phone still reads (m5-design 1.5). `windup_pull` and `chain_rattle` are not risers: they start at `windupAt`.
3. **Heart lost splits in three**: `heart_break` (a strike, 2 or more hearts left, with `strike_hit`), `heart_last` (the last heart; `fight_lost` 0.05 s later as in M4), and the M4 `heart_lost` stays as the fall-back (no non-strike loss exists once F-1 retires `stall` and `one`).
4. **`counter_sting` sits in Gameplay at 0.55, above `strike_hit` 0.50**: the counter is the reward the player was asked to find. Priority: counter > strike > heart > wind-up.
5. **Fewer files via pitch**: `tut_step`, `ui_count`, `ui_badge`, `ui_tab`, `ui_pop`, `ui_stamp` are one file each with +-4 % speed; only sounds heard several times in a row have 2 or 3 takes (`strike_hit`, `heart_break`, `counter_sting`, `stagger`, `chain_rattle` 2; `bagboss_thud` 3).
6. **The fun layer follows `m5-fun-ui.md` section 5, not my first draft** (the file was not there when I started, then it landed): no `buy_burst` (it says `buy` = `upgrade_buy`, already played, do not play twice), no `ui_bounce` (it has no kind for it: a bounce is silent, a press has `ui_press`), no `number_roll` (its `tick` is `ui_count`, a single tick the wiring steps up 4 % per tick, at most 6 a roll), no separate panel pop (its `open` is `ui_open`). The daily claim is its `chest_shake` then `chest_open`; its `ui_pop` is a small pop (bar full, button turning affordable, pip filling, a tutorial step done); `tut_step` is the strip's line changing. `tut_done` (T14 complete, the reward) is mine and is not in that table.
7. **No music, no loops added.** `music` stays 0 until the licence answer (unchanged from M4).

## The keys: event -> key -> source -> group -> volume -> space -> instances -> rolloff and ducking
"Cands" = candidates on the page; "Takes" = files per key (never the same take twice in a row). Length, peak, LUFS are of take 1 of the default; (<0.4 s) = LUFS not readable, peak is the figure. Volume is a start value for the manager's ear. Rank M = must-have, N = nice-to-have. T1 = upload tier M5-1, T2 = M5-2. `rebirth_sting`, `windup_swing` and `windup_heavy` end at their loudest by design (a swell and two risers; the measurement reads CUT, a 150 ms / 30 ms fade hides the click).

| Key | Event | Cands | Takes | Source (default) | Len s | Peak dBFS | LUFS | Group | Volume | Space | Max instances | Rolloff and ducking | Rank | Tier |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `windup_swing` | Boss wind-up cue, swinging bodies (types 1, 3, 5): plays from windupAt, speed fitted to the wind-up | 3 | 1 | earshot rise/tension | 1.00 | -1.0 | -14.6 | Gameplay | 0.45 | 3D at the boss; 2D own fight | 1 per boss, 3 in all | 10 / 80 studs | M | T1 |
| `windup_pull` | Boss wind-up cue, stretching bodies (type 2) | 1 | 1 | earshot zip_tie/pull, cut to 1.0 s | 0.51 | -1.0 | -14.3 | Gameplay | 0.45 | 3D at the boss; 2D own fight | 1 per boss, 3 in all | 10 / 80 | M | T1 |
| `windup_heavy` | Boss wind-up cue, heavy bodies (type 4) | 1 | 1 | earshot rise/reverse | 1.00 | -1.3 | -14.0 | Gameplay | 0.45 | 3D at the boss; 2D own fight | 1 per boss, 3 in all | 10 / 80 | M | T1 |
| `windup_flap` | Boss wind-up cue, winged and light bodies (types 6, 7) | 1 | 1 | earshot wings/flap, cut to 1.0 s | 1.00 | -1.0 | -18.4 | Gameplay | 0.45 | 3D at the boss; 2D own fight | 1 per boss, 3 in all | 10 / 80 | M | T1 |
| `chain_rattle` | Bag Brute wind-up: the chain rattles as it swings back | 1 | 2 | earshot chain/rattle, cut to 0.9 s | 0.90 | -8.2 | -14.0 | Gameplay | 0.40 | 3D at the Bag Brute; 2D own fight | 1 per boss | 10 / 80 | M | T1 |
| `counter_sting` | Fight.Attack countered: a counter lands, the boss is staggered (with the COUNTER! pop) | 3 | 2 | earshot clash/sword | 0.50 | -1.0 | -17.5 | Gameplay | 0.55 | 2D own | 1 | -; the 60 ms hit stop is a Feel row | M | T1 |
| `strike_hit` | Fight.Attack hit: the boss's strike lands on the player (plays with the heart break; the red edge flash) | 3 | 2 | earshot hurt/thud | 0.35 | -1.0 | (<0.4 s) | Gameplay | 0.50 | 2D own | 1 (at most one per 0.34 s, as the red edge) | - | M | T1 |
| `heart_break` | A heart lost to a strike (replaces heart_lost for the fight-back hit; hearts left 2 or more) | 3 | 2 | earshot bulb/burst | 0.40 | -1.0 | -15.8 | Gameplay | 0.45 | 2D own | 1 (shares the 0.34 s gate with strike_hit) | - | M | T1 |
| `heart_last` | The last heart lost (fight lost follows 0.05 s later, as in M4) | 1 | 1 | earshot power_down/fall, cut to 0.6 s | 0.60 | -9.1 | -14.0 | Gameplay | 0.50 | 2D own | 1 | -; fight_lost follows 0.05 s later | M | T1 |
| `stagger` | Boss staggered after a counter (the step back and fists dropped, 0.4 s) | 3 | 2 | earshot jump/spring | 0.71 | -1.0 | -17.8 | Gameplay | 0.45 | 3D at the boss; 2D own fight | 1 per boss | 10 / 80 | M | T1 |
| `dodge` | ATTACK.MODE = dodge only: a strike dodged (fallback mode; silent in counter mode) | 1 | 1 | earshot swish/fast | 0.50 | -1.5 | -14.0 | Gameplay | 0.35 | 2D own | 1 | -; MODE=dodge only | N | T2 |
| `chest_shake` | Daily claim: the chest card shakes before it opens (Kit chest_shake) | 2 | 1 | earshot rumble/quake, cut to 0.5 s | 0.50 | -4.2 | -14.0 | UI | 0.35 | 2D own | 1 | - | N | T2 |
| `streak_day7` | Day 7 claimed (the Epic boss to the crate): bigger than the daily claim | 3 | 1 | earshot win/fanfare | 1.60 | -5.7 | -14.0 | Gameplay | 0.60 | 2D own | 1 | -; music x0.5 for 1.7 s | M | T1 |
| `chest_open` | Daily claim, days 1 to 6: the chest opens and the reward flies to the cash (Kit chest_open) | 3 | 1 | earshot chest/open | 0.90 | -1.4 | -14.0 | Gameplay | 0.50 | 2D own | 1 | -; music x0.5 for 1.0 s | M | T1 |
| `group_claim` | Group reward claimed | 1 | 1 | earshot checkpoint/chime | 0.80 | -9.6 | -14.0 | Gameplay | 0.45 | 2D own | 1 (1 claim per 10 s by the server) | - | N | T2 |
| `invite_reward` | Invite reward received (friend joined and placed a boss; inviter credited) | 1 | 1 | earshot heal/chime | 0.80 | -5.6 | -14.0 | Gameplay | 0.45 | 2D own | 1 | - | N | T2 |
| `boost_start` | A timed boost starts (2x Power or 2x Cash chip appears) | 1 | 1 | earshot power_up/synth, cut to 1.1 s | 1.10 | -7.7 | -14.0 | Gameplay | 0.40 | 2D own | 1 | - | N | T2 |
| `boost_end` | A timed boost ends (chip leaves) | 1 | 1 | earshot power_down/synth, cut to 0.5 s | 0.50 | -5.1 | -14.0 | Gameplay | 0.30 | 2D own | 1 | -; silent while the tutorial runs | N | T2 |
| `ui_stamp` | CLAIMED / OWNED / MAX stamp slams onto a card (Kit stamp) | 1 | 1 | earshot stamp/press | 0.30 | -1.0 | (<0.4 s) | UI | 0.35 | 2D own | 1 (counts in the 2 sounds / 0.1 s rule) | - | N | T2 |
| `reward_card` | Kit.celebrate opens: the reward card moment | 3 | 1 | earshot success/click | 0.31 | -1.0 | (<0.4 s) | Gameplay | 0.40 | 2D own | 1 | -; music x0.5 for 0.8 s | M | T1 |
| `reveal_sting` | Rarity reveal slam; plays one tone step higher per tier above Rare (speed x1.059 per step) | 3 | 1 | earshot slam/title | 0.48 | -1.0 | -14.7 | Gameplay | 0.50 | 2D own | 1 | -; speed x1.059 per tier above Rare | M | T1 |
| `rebirth_sting` | The rebirth card (music is already ducked to 0 under rebirth, so this plays alone) | 3 | 1 | earshot swell/gong, cut to 2.5 s | 2.50 | -5.2 | -14.0 | Gameplay | 0.60 | 2D own | 1 | -; music is already 0 under rebirth | M | T1 |
| `tut_step` | Tutorial strip: the line changes to the next step (Kit tut_step). A step done is ui_pop | 3 | 1 | earshot tock/glass | 0.20 | -1.0 | (<0.4 s) | UI | 0.35 | 2D own | 1 (never two inside 0.5 s) | - | M | T1 |
| `tut_done` | Tutorial complete (T14): reward $100 + 2x Power 10 min | 3 | 1 | earshot level_up/fanfare | 1.40 | -5.2 | -14.0 | Gameplay | 0.55 | 2D own | 1 (once per profile) | -; music x0.5 for 1.5 s | M | T1 |
| `zone_first` | Zone card, first time in a zone (4 s card) | 3 | 1 | earshot startup/rise, cut to 1.3 s | 1.30 | -5.9 | -14.0 | Events | 0.45 | 2D own | 1 (queue: card first) | - | M | T1 |
| `zone_repeat` | Zone banner, later visits (2 s banner) | 1 | 1 | earshot notify/pop | 0.40 | -1.0 | -15.0 | Events | 0.30 | 2D own | 1 (20 s debounce is the server's) | - | N | T2 |
| `bagboss_thud` | Bag Brute hit: a thump (leather, heavier than the bag tiers) | 3 | 3 | earshot thump/book | 0.16 | -1.0 | (<0.4 s) | Gameplay | 0.45 | 2D own fight / 3D 0.20 for others | 2 at once | 8 / 60 studs, linear | M | T1 |
| `bagboss_defeat` | Bag Brute defeated: the chain snaps, the bag thuds down and flops | 3 | 1 | composite: earshot chain/rattle then heavy_drop/floor at 0.30 s | 1.74 | -1.0 | -16.4 | Gameplay | 0.60 | 2D own; 3D 0.25 for onlookers | 1 | 8 / 70; music x0.5 for 1.2 s | M | T1 |
| `ui_pop` | Kit pop: a bar full, a button turning affordable, a pip filling, and the tutorial's step done | 3 | 1 | earshot like/pop | 0.30 | -1.0 | (<0.4 s) | UI | 0.25 | 2D | 3 UI at once | - | N | T2 |
| `ui_tab` | Kit tab: a tab change | 1 | 1 | earshot click/tink | 0.07 | -1.0 | (<0.4 s) | UI | 0.25 | 2D | 3 UI at once, 1 per press | - | N | T2 |
| `ui_count` | Kit tick: one step of a non-cash count-up (at most 6 a roll; wiring steps the speed up 4 % per tick) | 3 | 1 | earshot tick/soft | 0.04 | -1.0 | (<0.4 s) | UI | 0.20 | 2D | 1 per tick, at most 6 a roll, 0.06 s apart | - | N | T2 |
| `ui_badge` | Kit badge: a red '!' appears on a tile (at most one per 2 s; none in the tutorial) | 1 | 1 | earshot pop/soft | 0.15 | -1.0 | (<0.4 s) | UI | 0.20 | 2D | 1 (at most one per 2 s; none in the tutorial) | - | N | T2 |

All M5 keys use the existing groups (`Gameplay`, `UI`, `Events`); no new `SoundGroup`. `Gameplay` keeps its 8-voice cap and `UI` its 3; "a moment's steps never stack more than two sounds inside 0.1 s" (m5-fun-ui section 5).

## Event -> sound
| Event | Sound | Rank |
|---|---|---|
| `Fight.Attack` `windup` (own fight) | the body type's `windup_*` (TEAM CALL 1), 2D, end aligned to `strikeAt`; tier 4+ bosses x0.92 | M |
| `windup` seen by another player (watcher rule, one reaction per 0.3 s) | same key, 3D at the boss, 10 / 80 studs | M |
| Bag Brute `windup` | `chain_rattle` from `windupAt` (m5-design section 3), instead of `windup_swing` | M |
| `Fight.Attack` `countered` | `counter_sting` at the release instant, then `stagger` at the boss (+0.05 s); the "COUNTER!" pop and the 60 ms hit stop are Feel rows | M |
| `Fight.Attack` `hit` | `strike_hit` + `heart_break` (2 or more hearts left) or `heart_last` (the last). `strike_hit` is the player's side of the blow; the boss's own `impact_b<type>` from M4 plays as before | M |
| Dodge mode only (`MODE = dodge`), not holding at `strikeAt` | `dodge` | N |
| `Fight.Attack` `moved` | silent (a position change, no player event) | - |
| Daily claim, days 1 to 6 | `chest_shake` as the card shakes, `chest_open` as it opens and the reward flies (0.35 s later), then `ui_stamp` as CLAIMED lands | M / N |
| Daily claim, day 7 | `chest_shake`, then `streak_day7` instead of `chest_open`, then `ui_stamp` | M |
| Group reward claimed | `group_claim`, then `ui_stamp` (the Roblox JOIN prompt has its own sound, not ours; a failed claim = `ui_refuse`) | N |
| Invite reward received | `invite_reward` | N |
| Timed boost starts / ends | `boost_start` / `boost_end` (silent during the tutorial; a day 3 or 5 claim plays the chest sounds only, `boost_start` 0.6 s later) | N |
| Tutorial line changes to the next step | `tut_step`, at most one per 0.5 s | M |
| A tutorial step done | `ui_pop` (m5-fun-ui section 5) | N |
| Tutorial complete (T14) | `tut_done` (the reward cash plays `cash_collect` 0.5 s later; badges and the Starter offer wait, as designed) | M |
| Zone pop-up, first time in a zone | `zone_first` (the card is first in the queue; the event banner waits) | M |
| Zone banner, repeat entry | `zone_repeat` | N |
| Alert "!" appears on a tile | `ui_badge`, at most one per 2 s, never in the tutorial, never when the tile is open | N |
| Bag Brute hit (each landed beat) | `bagboss_thud` (3 takes rotate; the bag tier thud family is not used on this boss) | M |
| Bag Brute defeated | `bagboss_defeat` (chain snap, then thud) at the flop, then `boss_defeat` 0.5 s later as for any boss | M |
| Fun layer: tab changes | `ui_tab` | N |
| Fun layer: bar full, button turning affordable, pip filling | `ui_pop` | N |
| Fun layer: a non-cash number counts up | `ui_count` ticks, at most 6 a roll, 0.06 s apart, speed +4 % each; cash counts use `cash_tick` | N |
| `Kit.celebrate` opens | `reward_card` | M |
| Rarity reveal slam | `reveal_sting`, speed x1.059 per tier above Rare | M |
| The rebirth card | `rebirth_sting` | M |
| Panel pop-open, tile bounce, flyers leaving, equip, buy | `ui_open`, silent, `coin_run` (cash only), `pet_equip`, `upgrade_buy`: all existing (m5-fun-ui section 5: one sound per press, nothing played twice) | - |

## Silent on purpose (reason each)
Tutorial arrow, hole and Skip (a state and a press: `ui_press` covers Skip); the COUNTER! word and the red edge flash (they have `counter_sting` and `strike_hit`); hearts plate pulse (a state); the hold bar emptied by a hit (`strike_hit` is its sound); Bag Brute idle sway and its roaming steps (`step_b5` already); zone card dismissed (nothing happened); alert "!" disappearing; boost chip countdown; the 7-day strip scrolling; Rewards tile opening (`ui_open`); referral inbox and group membership checks (server only, nothing visible); `moved`; tile bounces (no kind, the press has its sound).

## Fairness
No competitive mode. The fight-back cues other players can hear (wind-up, chain rattle, stagger) are the boss's own, 3D, 10 / 80 studs, like the M4 boss cues: they tell a nearby player which boss is acting, which its body already shows. Counter, strike, heart, reward, tutorial, zone and fun-layer cues are 2D and play only for the player whose screen shows the event. `counter_sting` is not played to watchers, so a counter's timing is not given away. The group and invite sounds reveal nothing about another player.

## Wiring needs (M5-S-2 and M5-S-3; no code written here; upload not done)
1. **Upload** `assets-src/audio/m5/final/` by the tiers in `assets-src/audio/m5/upload-list.md` (the M5 set first, then the remaining M4 tiers B and C); grant the experience; record file -> id in `team/assets.md` and `verification/m5-uploads.md`.
2. **Ids and per-key config** go into the skin: `Skins/brickbrawl/Sounds.lua`, one row per key in the same shape as the `m4` table: `key = { ids = { take1, take2, ... }, volume = <Volume column>, group = "<Group column>", space = "2D" | "3D" }` (add the rows to the existing `m4` table, which needs no new reader; or an `m5` table if the wiring task prefers one). `Skins/stub/Sounds.lua` gets the same keys with ids 0 and volume 0. Rolloff, max instances, variation, priority, ducking, the alignment mode and the fall-backs are structure: `Config/Audio.lua`.
3. **`Config/Audio.lua` additions:** `windupFor = { [1] = "windup_swing", [2] = "windup_pull", [3] = "windup_swing", [4] = "windup_heavy", [5] = "windup_swing", [6] = "windup_flap", [7] = "windup_flap" }` with `bagBoss = "chain_rattle"`; `align = "end"` for `windup_swing`, `windup_heavy`, `windup_flap` and `"start"` for `windup_pull`, `chain_rattle` (if the manager picks swing candidate B or C, which peak early, switch that one to `"start"`); speed variation +-4 % on `tut_step`, `ui_count` (+4 % per tick within a roll), `ui_badge`, `ui_tab`, `ui_pop`, `ui_stamp`; rolloff and caps from the table; duck x0.5 as the table says (the M4 ducking tween). `Controllers/Audio.kitSound` gets the branches for the kinds in m5-fun-ui section 5 (`tab`, `tick`, `pop`, `badge`, `celebrate`, `reveal`, `chest_shake`, `chest_open`, `stamp`, `rebirth`, `zone_card`, `tut_step`, `tut_done`).
4. **Fall-backs while a key's id is 0** (the M4 rule: not wired = silent, never across families): `windup_*` and `chain_rattle` -> `windup_b<type>`; `strike_hit` -> `impact_b<type>`; `heart_break` -> `heart_lost`; `heart_last` -> `heart_lost` x0.85; `counter_sting`, `stagger`, `dodge` -> silence; `bagboss_thud` -> `thud.bag1`; `bagboss_defeat` -> `boss_defeat` x0.9; `chest_shake` -> `crate_knock`; `chest_open`, `streak_day7`, `group_claim`, `invite_reward`, `tut_done` -> `cash_big`; `reward_card`, `rebirth_sting` -> `boss_defeat`; `reveal_sting` -> `perfect_sting`; `boost_start` -> `upgrade_buy`; `tut_step`, `ui_tab`, `ui_badge` -> `ui_toggle`; `ui_pop` -> `pop_lift`; `ui_count` -> `cash_tick`; `ui_stamp` -> `brick_snap`; `zone_first`, `zone_repeat` -> `announce` (the Kit ones follow m5-fun-ui section 5's "until the key exists" column); the rest silence.
5. **Triggers from the client events** (F-2 raises `windup`, `countered`, `hit`, `moved`): `Audio` reads them like the Feel rows; one play per event; a `hit` plays the heart sound only if `Fight.Heart` says a heart was lost (the server's word), once per 0.34 s.
6. **Verify** (the wiring tasks, `studio` lock): every id preloads, one play per event, nothing stacks, groups and volumes, console clean, and the riser's end meets `strikeAt` within 30 ms (read `windupAt`, `strikeAt` and `Sound.TimePosition` at start). How it sounds: `UNVERIFIED` until the manager has listened.
