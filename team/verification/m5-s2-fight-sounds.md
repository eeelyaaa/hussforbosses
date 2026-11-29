# M5-S-2: the 32 M5 sound keys wired (audio-specialist role, scripter agent, 2026-11-28)

Studio: **not run** (wave-1 rule: only Z-1 holds the lock; G1 runs the check below). Repo: the game repo `projects/huss-for-bosses` only. Nothing committed. Nothing uploaded: every M5 id is 0, so the game is silent for these keys until the main session pastes ids (`assets-src/audio/m5/upload-list.md`, "After wiring").

## What changed
| File | Change |
|---|---|
| `Skins/brickbrawl/Sounds.lua`, `Skins/stub/Sounds.lua` | new table **`m5`**: the 32 keys of `requirements/m5-sound-map.md`, rows `{ ids = {take...}, volume, group, space }` (39 take slots, all 0; stub volume 0). A separate table, so `m4` stays the 83 keys / 167 files AudioM4 asserts |
| `Config/Audio.lua` | `KEYS_M5` (len, max instances, vary, prio, rolloff / rolloffOther per key), `TIER_A_M5` (11 fight keys, preloaded), `WINDUP` (key per body type, the Bag Brute's chain_rattle, align end/start, speed 0.8..1.5, tier 4+ x0.92), `COUNTER_STAGGER_DELAY_S`, `STRIKE_GATE_S` 0.34, `REVEAL_STEP`, `COUNT` (tick roll), `BADGE_GAP_S`, `TUT_STEP_GAP_S`, `STACK`, `ZONE_GAP_S`, `CHEST_RECENT_S`, `BOOST_AFTER_CHEST_S`; five `DUCK` rows (streak_day7, chest_open, reward_card, tut_done, bagboss_defeat, music x0.5) |
| `Controllers/Audio.lua` | `M5` rows looked up after `M4` (`wiredTakes`, `ensurePool`); `Audio.play` opts `from` (start TimePosition); `Audio.windupPlan` (pure); `handlers.fight.{windup,countered,hit,moved,ended}` subscribed to `Controllers/FightEvents` (guarded, pcall); kitSound branches `tab tick pop badge celebrate reveal chest_shake chest_open stamp rebirth zone_card tut_step tut_done`; net handlers `Zones.Entered`, `Rewards.Result`, `Boosts.State` (added to the netOn list); BossMoves: another player's wind-up riser (3D) and `staggered` (3D); bag boss: `bagboss_thud` replaces the body-hit set in its fight, `bagboss_defeat` replaces `hit_large` on its defeat; `_setup{ sounds5 }` |
| `studio/checks/AudioM5.lua` (new) | about 58 rows (skins, config, wind-up arithmetic, id 0, fake-wired events, limits) |
| `assets-src/audio/m5/upload-list.md` | order stands; appended "After wiring" (where ids go, partial takes stay 0) |
| `AudioM4.lua` | **not touched**. It never sees an M5 key: `Audio._setup{ sounds = ... }` without `sounds5` now means "no M5 keys" |

## Events and keys (one play per event)
- **FightEvents `windup`**: own fight, 2D: swing (body types 1 3 5), pull (2), heavy (4), flap (6 7); the Bag Brute `z1_t0` plays `chain_rattle`. Risers (swing, heavy, flap) end at `strikeAt`: `speed = clamp(1.0 / windupS, 0.8, 1.5)`, `from = max(0, 1 - remaining x speed)`, start delayed by the rest (a 1.4 s wind-up at x0.8 would end 0.15 s early without it; the map's formula plus that delay). Pull and chain start at `windupAt`. `moved`, `ended`, `countered` and `hit` stop a running or delayed riser.
- **`countered`**: `counter_sting`, then `stagger` 0.05 s later (2D); dodge mode plays `dodge` only.
- **`hit`**: `strike_hit` + `heart_break` (hearts left) or `heart_last` (the last), one pair per 0.34 s; the heart sound only when the event carries `hearts` (F-2's `hit` always does). `feel.playerHit` skips the M4 `heart_lost` once a fight-back attack was seen in this fight AND an M5 heart key is wired (otherwise unchanged).
- **BossMoves**: another player's boss `attack` `windup` plays the body type's cue 3D (10 / 80 studs) from its start at x1; `staggered` `start` plays `stagger` 3D (only when not the own fight's boss). Both are asked for only when the key is wired.
- **Bag boss**: `Fight.State started` remembers the creature; a landed beat in a `z1_t0` fight plays `bagboss_thud` (3 takes rotate) instead of `hit_small/medium/large` (+ `brick_thump` on a big third as before); `bossDefeated` of `z1_t0` plays `bagboss_defeat` at 0 instead of the `hit_large` at 0.45 s, `boss_defeat` 0.5 s later as for any boss.
- **Kit kinds** (m5-fun-ui section 5; unknown kinds ignored): `tab` ui_tab; `tick` ui_count (cash: cash_tick), at most 6 a roll, 0.06 s apart, +4 % each; `pop` and `tut_done` (a step done) ui_pop; `badge` ui_badge (1 per 2 s, none while the tutorial is active); `celebrate` reward_card; `reveal` reveal_sting x1.059 per tier above Rare (obj = tier number or `{ tier | rarity }`); `chest_shake`; `chest_open` (`streak_day7` when obj.day == 7 or a daily Result with a boss came in the last 3 s); `stamp` ui_stamp; `rebirth` rebirth_sting; `zone_card` zone_first / zone_repeat; `tut_step` (1 per 0.5 s). The fun layer never stacks more than 2 sounds inside 0.1 s.
- **Remotes (wave-2 systems, contract signals, guarded)**: `Zones.Entered` -> zone_first / zone_repeat (one sting with the Kit's `zone_card`, 1 s gate); `Rewards.Result` ok: `group` group_claim, `inviteCredit` / `inviteWelcome` invite_reward, `tutorial` tut_done (the T14 claim), `daily` + creatureId marks day 7; `Boosts.State`: a newly live boost -> boost_start (0.6 s after a chest sound), one that left -> boost_end (not in the tutorial); the first message of a session is a snapshot and plays nothing.
- Silent on purpose (as the map): `moved`, fly, buy, equip kinds (their sounds play from the results), tut arrow, alert disappearing.

## TEAM CALLs (also in `decisions.md`)
1. **M5-S2-1 no cross-key fall-backs for M5 keys** (the map's wiring need 4 listed them): id 0 is silent. A fall-back would double cues that still play: `windup_b`/`impact_b` from BossMoves (F-2 plays the `attack` move on a hit), `heart_lost` from Feel, and the Kit would make a sound on every tab and badge. The map's fall-back list stays in `m5-sound-map.md` if the manager wants it later.
2. **M5-S2-2 a new table `m5`** (skins) and `KEYS_M5` (config) instead of growing `m4` / `KEYS`: AudioM4 asserts 83 keys, 167 files and "KEYS has no key the skin's m4 lacks".
3. **M5-S2-3 the tutorial-complete sound plays from `Rewards.Result` `tutorial`** (the T14 claim, the reward), not from `Tutorial.State done` (which is also true after a Skip). Kit kind `tut_done` is the fun-ui "step done" = ui_pop.
4. **M5-S2-4 riser start delayed to land at the strike** (beyond the map's TimePosition formula) for wind-ups longer than the file / 0.8 (1.4 s, the tutorial's 2.0 s).

## G1 runs (edit mode, after one sync, holding `studio`)
1. `checks/AudioM5.lua`: expect **0 FAIL** (about 58 PASS; the last line prints the count). It needs a camera (workspace.CurrentCamera) as AudioM4 does.
2. `checks/AudioM4.lua`: expect **62 PASS / 0 FAIL** unchanged.
3. `checks/CheckSkin.lua` parts 1-2 and `python tools/check_skin.py` (both skins carry `m5`; the repo scan currently also reports `Skins/stub/init.lua: line 63: unbalanced '}'`, a file S-2 does not own: another wave-1 task's edit, to be fixed by its owner).
4. `checks/Assets.lua` (ids still 0 here, so nothing new loads; run it again after the orchestrator's paste).
Repo scans run 2026-11-28 after the changes: check_guard 0 without guard (145 scripts); check_skin 0 hits, 1 file does not lex (`Skins/stub/init.lua`, not mine); check_streaming 0; check_labels 0 problems; check_nosteal 0 hits; check_assets 193 / 193 / 0 missing. No Luau analyzer: I re-read every block and balanced `function/do/if` against `end` with the if-expression count (Audio.lua +14 if-expressions, AudioM5.lua 2, both exact).

## On-screen / on-ear list for the orchestrator (after the ids are pasted)
Hooks: `HFB_SetPower 30`, `HFB_FightWindup 2.0`, default; `HFB_AudioShow = '<key>'` plays any key once.
1. A fight, phone emulator: wind-up red ring + riser rising into the strike; release in the window: COUNTER! with the sting then the stagger; hold through: strike thud and a heart crack (last heart: the low "power down", then the loss).
2. Another player's fight (or a roamer winding up near you): the 3D cue, quieter, fades by about 80 studs.
3. The bag boss: thumps on each beat (3 takes), the defeat chain snap + thud, then the usual defeat sting.
4. The fun layer on the HUD (`HFB_SetCash 5000`, buy an upgrade; open tabs): tick, pop, badge, tab sounds, never a pile-up.
5. Wave 2: the zone card, the daily chest, group and invite claims, the tutorial.
UNVERIFIED (nobody has heard any M5 sound; agents can't): how any key sounds, the riser's end against the strike within 30 ms in play mode (the arithmetic is proven by AudioM5, the Sound.TimePosition at start in play mode is not), the 3D rolloff by ear, F-4's `staggered` move phase name (I assumed `start`, like `enrageRoar`), the Kit's `obj` payloads for `reveal`, `chest_open`, `zone_card` and `tick` (read flexibly: number or table with `tier`/`rarity`, `day`, `first`, `cash`).

## Patches wanted in others' files
- `Skins/stub/init.lua` line 63: unbalanced `}` (found by check_skin; not an audio file).
- U-1 / RU-1 / ZC-1 / T-2: emit the Kit kinds by the names above; `Kit.emitSound("tick", "cash")` for a cash count (or `{ cash = true }`); `chest_open` with `{ day = n }`; `zone_card` with `{ first = bool }`; `reveal` with the tier number.
- Optional (G1, Skin.lua schema): `Sounds.m5:table` and one row's four fields next to the `m4` entries; not needed for the check to pass.
