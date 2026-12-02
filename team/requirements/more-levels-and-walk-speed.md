# More levels and walk speed x1.5 (LVL-PLAN-1, game-designer, 2026-12-01)

The manager, in their words: "oh one more thing. walkspeed feels a little slow. let's make it 1.5x whatever it is now. and make more
upgrades. also make more levels for all the bag/punching/speed/cash upgrades. basically few extra levels to everything. this should be
for nows update. try to include all of this. tonight at 9pm when we check the stats I will want to publish this new stuff"

Spec only. Nothing was changed in Config, code or Studio. Numbers checked against `Config.Carry`, `Boosts`, `Training`, `Bag`, `Punch`,
`Pets`, `Hazards`, `Zones`, `Systems/Carry` and the paper model (`tools/ptr_econ.py` through a scratch wrapper, 20 seeds, medians).

## Summary

**New speeds (studs a second).** Every number that sets speed today is multiplied by exactly 1.5. Then Run Speed gets 4 new levels
at a smaller step (+1.5 each instead of +2.25) so the top end does not run away on a phone.

| | Today | New (each old level exactly x1.5) | New top (with the 4 added levels) |
|---|---|---|---|
| New player, walking | 24 | **36** | |
| New player, carrying (75%) | 18 | **27** | |
| Run Speed maxed (old max, level 9) | 36 | **54** | **60** (level 13) |
| With Rocket Duck (x1.25), new player | 30 | **37.5** | |
| With Rocket Duck, Run Speed maxed | 45 | **67.5** | **75** |

**Levels added per track.**

| Track | Max now | Max new | Added | Why not more |
|---|---|---|---|---|
| Punch Strength (bag) | 30 | **35** | +5 | |
| Punch Speed (bag) | 10 | **12** | +2 | the ring cannot get much shorter: below 0.34 s a hold is too close to a tap (section B.2) |
| Run Speed | 9 | **13** | +4 | flattened step, top speed on a phone (section A.4) |
| Carry Speed | 6 | 6 | 0 | already carries at 100% of run speed; more than 100% would carry faster than running. Every new Run Speed level lifts carrying too |
| Steady Hands | 11 | **15** | +4 | |
| Extra Hearts | 4 | **5** | +1 | the fight plate fits 9 hearts at most (7 + Heart Hedgehog's 2) |
| Strength Multiplier | 21 | 21 | 0 | nobody reaches its max: the last level alone is $310B (question 3) |
| Cash Boost | 11 | 11 | 0 | nobody reaches its max: the last level is $20B, about 20 h of first-cycle income (question 3) |
| Pad Vault | 5 | **7** | +2 | |

**Pacing.** Time to the first rebirth (1M, PACE-2) in the paper model: **38.7 to 36.4 min** with the day's gifts (1 h a day), **49.6 to
46.6 min** of pure play (-6%). The walk speed does all of that; the extra levels barely move it (+0.4 min: the model spends a little on the
new Run Speed levels). **Later rebirths: the new levels (mostly Strength 31 to 35) flatten rebirths 4 to 10 under PACE-2's table
(the 8th would come out shorter than the 7th), so the build also raises `Rebirth.REQUIRED[4..10]` to 350M, 900M, 2B, 4B, 7.5B, 13B,
22B** (rebirths 1 to 3 unchanged): every step rises again (46 to 144 min, 13.1 h in all). Section B.4.

**The three biggest risks.**
1. **Old servers reading new saves.** `Data/Schema.validate` rejects `strengthLevel` above `Config.Bag.STRENGTH_MAX` (and the same for
   Speed and every track's max). A player who buys Strength 31 on a new server and then lands on an old one fails validation there. The
   publish must restart every server (Creator Hub: "Restart servers for updates" / shut down all servers), not let old servers run on.
2. **Top speed on a phone (60 to 75 studs/s).** Straight runs are fine; stopping at a boss's fight ring or a base spot is not. A
   0.25 s thumb reaction at 75 studs/s is about 19 studs of overshoot, more than a fight ring's radius (about 8 to 12). Hazards get
   easier, not harder, with speed (A.3). Needs the manager's look on a phone-size view before it ships.
3. **Streaming at speed on phones.** `StreamingTargetRadius` 384: at 75 studs/s that is about 5 s of road ahead, a zone every 2.7 s.
   A phone that streams a smaller radius may show rooms and bosses popping in late. Studio cannot prove it; it is UNVERIFIED until a
   real phone runs the lane.

**Questions for the manager (the build uses the defaults).**
1. **Run Speed's top.** Default: the 4 new levels add +1.5 each, so the top is 60 (75 with Rocket Duck). Say "full steps" for +2.25 each
   (63, 78.75 with the duck) or "smaller" for +1 each (58, 72.5).
2. **Punch Speed gets only 2 new levels** (ring 0.37 s and 0.34 s). Default: 2. A third (0.31 s) would make a hold land only 0.13 s
   after a tap and the Perfect zone very thin. Say "three" to add it anyway.
3. **Strength Multiplier and Cash Boost get none.** Nobody reaches their max (their last levels cost $310B and $20B). Default: leave
   them. Say "add them too" and each gets +3 on its curve: Multiplier x2.05 / 2.10 / 2.15 at $810B, $2.1T, $5.5T; Cash Boost
   x1.55 / 1.60 / 1.65 at $100B, $500B, $2.5T.

How "bag/punching/speed/cash upgrades" was read: bag and punching = Punch Strength and Punch Speed; speed = Run Speed (and Carry Speed,
which cannot extend); cash = the upgrades bought with cash on the Upgrades screen. "A few extra levels to everything" covers the rest.

---

## A. Walk speed x1.5

### A.1 Every number that sets how fast a player moves

Speed today = `Boosts.walk` = (`Carry.WALK` + Run Speed add) x Rocket Duck 1.25, clamped to `Boosts.KEYS.walk.max`. Carrying =
that x `carryShare` (`Carry.CARRY / Carry.WALK` + Carry Speed add, +0.25 with the duck, clamped to 1), because `Carry.SLOWDOWN = true`
(REL-CARRY-14). No timed boost touches speed (`Boosts.TIMED` has Power and income only). Fights set WalkSpeed 0 and restore it
(`Systems/Fight` freeze), so they follow on their own.

| Where | Key | Today | New | Note |
|---|---|---|---|---|
| `Config.Carry` | `WALK` | 24 | **36** | base walk; comment: "1.5x of the old 24 (LVL-PLAN-1)" |
| `Config.Carry` | `CARRY` | 18 | **27** | keeps the base share 27 / 36 = 0.75 exactly |
| `Config.Carry` | `FAST_CARRY` | 24 | **36** | full run speed at the base (nothing should read it now, kept consistent) |
| `Config.Training.TRACKS.walk` | `perLevel` | 1.5 | **2.25** | levels 1 to 9 are exactly 1.5x today's: 36, 38.25, 40.5, 42.75, 45, 47.25, 49.5, 51.75, 54 |
| `Config.Training.TRACKS.walk` | new `ADD` | (none) | see A.4 | levels 10 to 13 add +1.5 each (55.5, 57, 58.5, 60) |
| `Config.Training.TRACKS.carry` | `perLevel` | 0.05 | 0.05 | a share, so it scales on its own |
| `Config.Pets.BENEFITS.pet_zoom` | `walk.mult` | 1.25 | 1.25 | a multiplier, scales on its own |
| `Config.Boosts.KEYS.walk` | `max` | 60 | **80** | must rise: 54 x 1.25 = 67.5 and 60 x 1.25 = 75 would clamp at 60. Comment: "36 + run add (60 at level 13), x1.25 with pet_zoom: highest 75" |
| `Config.Boosts.KEYS.carryShare` | `base` | CARRY / WALK | unchanged | still 0.75 |

Check: a player at any Run Speed level L <= 9, with or without the duck, walking or carrying at any Carry level, moves exactly 1.5x
today's speed, because the base, the per-level add and the carry base are all x1.5 and every other factor is a ratio.

`Training.boostAdd` today is `(L - 1) x perLevel`. The walk track needs a table for its last levels. Add an optional `ADD` list to a
track (the add at each level, index = level) and have `boostAdd` return `t.ADD[level]` when it exists:

```
walk = { max = 13, boostKey = "walk", perLevel = 2.25,
	ADD = { 0, 2.25, 4.5, 6.75, 9, 11.25, 13.5, 15.75, 18, 19.5, 21, 22.5, 24 },
	COST = { 300, 900, 2700, 8100, 24000, 73000, 220000, 660000, 2.0e6, 5.9e6, 18e6, 53e6 } },
```

The Upgrades screen's NOW -> NEXT reads Boosts (`Ui/Upgrades` ~line 200): make sure it reads through `Training.boostAdd`, not
`perLevel` directly (scripter: grep `perLevel` in `Ui/` and `Systems/`; every reader goes through `boostAdd`).

### A.2 What was tuned to the old speed, and whether it changes

| Thing | Today | Verdict | New value |
|---|---|---|---|
| **Hazard timings** (log 3 s / 1 s, cactus 14 studs/s every 6 s, anchor 3 s, ice 20 studs/s, lava sweep 4 s, meteor lap 4 s) | tuned for 18 to 45 | **no change** | see A.3 |
| **Hazard tolerance** `Hazards.toleranceFor` | 1.5 x speed / 18, speed clamped at 60 | **change the clamp only** | `math.min(carrySpeed, 80)` (literal 60 -> 80). Keeps the rule "about 83 ms of slack at any speed": 2.25 at 27, 4.5 at 54, 6.25 at 75. `TOLERANCE_REF_SPEED` stays 18 and `HAZARD_TOLERANCE` 1.5 |
| **Movement check** (`Carry.STEP_MULT` 2, `STEP_PAD` 4, `WINDOW_MULT` 1.25, `WINDOW_PAD` 2) | multiplies `Carry.speed(player)` | **no change** | Limits follow the speed: at 75 a step may be 75 x dt x 2 + 4 (6.5 studs at 60 Hz), a second 95.75 studs. Honest carriers stay inside; a teleport (tens to hundreds of studs in one step) is still caught. This check runs only while carrying; there is no walking speed check today, and none is added |
| `Carry.WALK_IN_GRAB` 3, `GRAB_RANGE` 12, `DROP_PUSH` 6, `BASE_MARGIN` 0.5 | | no change | at 75 studs/s a server tick is 1.25 studs, inside the 3-stud grab radius |
| **Run animation** | Roblox's default Animate (no custom one in `src/`) scales the run cycle with speed | no change in code | legs cycle 1.5x faster. Look item for the manager: at 60 to 75 it may look frantic |
| **Camera** | Roblox default follow camera; the fight camera is frozen with WalkSpeed 0 | no change | |
| **Footsteps while carrying** `Audio.CARRY_STEP_S` 0.36 x 24 / WalkSpeed | the 24 is a reference speed | **no change** | steps get 1.5x quicker, which is right. Wind bed `RUN_SPEED` 6: no change |
| **Streaming** (`studio/SetStreamingModes.lua`: target 384, min 64) | | no change tonight | risk 3; on-screen and real-phone check (C.4) |
| **Tutorial** walk steps | no walking timeouts; `IDLE_PULSE_S` 45 counts no progress, not distance | no change | the first session simply gets shorter (first boss placed sooner) |
| **Boss roaming** (`Zones.ROAM.SPEED` 3 to 5, Titan 3, bag boss 3) | players were already 5x faster | no change | nothing was meant to be escapable |
| **Boss life vs travel** (`LIFE_S` 60, `STAGGER_S` 30, `RESPAWN_S` 3) | hub to zone 6's room is about 1,100 studs: 46 s at 24, 31 s at 36, 20 s at 54, 15 s at 75 | no change | more bosses are reachable inside their life. Faster players (and Rocket Duck owners) win more capture races, as they already did |
| **Fight time** (`Fight.TIME.LIMIT_S` 30) | | no change | |
| **Pet followers** (`Pets.FOLLOW_*`) | follow the owner | look item | check they keep up at 75 (C.4) |
| **Paper model** `tools/ptr_econ.py` and `tools/m5_design_numbers.py` `walk()` | `24 + 1.5 x (L - 1)` | **change** | `36 + 2.25 x (L - 1)` for L <= 9, then `54 + 1.5 x (L - 9)`; `M.E_UP['walk']` gets the 4 new costs |
| `studio/checks/ZoneWalk.lua` | literal 24 | change | read `Config.Carry.WALK` |
| `studio/checks/Curves.lua` | walk 24 / carry 18 and a FirstBossPlaced band 31 / 36 / 45 s | change | read Config; expect FirstBossPlaced to come in under the old band floor (faster trips): re-baseline the band from a fresh run, do not treat "too fast" as a bug |
| `team/pack/brief.md` "walk 16, carry 12" | the manager's original pack | not edited | logged in decisions as superseded |

### A.3 Hazards at the slowest and fastest player

Lane throat: 36 wide, 30 long, one hazard per zone. Time inside the throat: new player carrying at 27: 1.1 s (was 1.67 s at 18); maxed
carrier with the duck at 75: 0.4 s (was 0.67 s at 45).

- **Slowest (27 carrying).** Every hazard is easier than today: less time exposed, and none moves faster than the player any more except
  the ice block (20 studs/s, sideways only). Waiting for a gap works as before (the gaps are the same seconds long).
- **Fastest (75).** The hazards become close to trivial: a 0.4 s dash with 6.25 studs of slack. Nothing becomes impossible: moving
  faster only shortens exposure, and every hazard shows its pose 0.6 s ahead (`WARN_S`), which at 75 is 45 studs, more than the throat.
  The one new risk is the reverse of fairness: with 100 to 200 ms of ping the server sees a fast player 7 to 15 studs behind where their
  screen shows them, so a sweep can hit the server's position after the player saw themselves clear. The tolerance's x speed rule is what
  covers that; keep it (A.2). Watch for "hit behind me" in the two-device test.
- **No hazard timing changes.** Making hazards harder for fast players would undo what the player paid cash (and Robux) for.

### A.4 Is 54 to 75 controllable with a thumbstick?

From the map: throat 36 x 30, rooms 92 wide x 170 long, base plot 50 x 92, fight ring = boss half-width + 6 (about 8 to 12 studs).
Roblox's touch thumbstick is analog, so a light push walks slower; Humanoids stop almost at once on release.

- **36 to 54 (every old level, x1.5):** fine. A room is 3 to 5 s end to end; a 0.25 s reaction overshoots 9 to 14 studs, about one
  fight ring, which the boss's notice (it stops and faces a player within ring + 4) absorbs.
- **60 to 75 (new top, and with the duck):** straight runs are fine; stopping is not. 15 to 19 studs of overshoot is more than a fight
  ring, and the base plot is crossed in 1.2 s. Players will run past bosses and spots and turn back.
- **So the added levels are flattened** (+1.5, not +2.25): top 60 / 75 instead of 63 / 78.75. The manager's x1.5 at the base and on
  every existing level stays exactly as asked. If 75 feels too fast in the manager's look, lower only the added levels (question 1),
  never the base.

## B. More levels

### B.1 Every track today

| Track | Key | Max | Effect at max | Total cost to max |
|---|---|---|---|---|
| Punch Strength | `Bag.STRENGTH_MAX`, `STRENGTH_COST` | 30 | 1.35^29 = x6,018 Power per huss | $9.67B |
| Punch Speed | `Bag.SPEED_MAX`, `SPEED_COST`, `Punch.HOLD_T` / `RING` | 10 | ring 0.41 s, cycle 1.02 s | $8.63M |
| Run Speed | `Training.TRACKS.walk` | 9 | 36 (new: 54) | $989K |
| Carry Speed | `carry` | 6 | carry share 100% | $172.5K |
| Steady Hands | `focus` | 11 | Perfect zone x1.30 | $32.8M |
| Extra Hearts | `hearts` | 4 | 6 hearts | $404M |
| Strength Multiplier | `mult` | 21 | Power x2.00 | $503B |
| Cash Boost | `cash` | 11 | income x1.50 | $24.9B |
| Pad Vault | `vault` | 5 | pad cap 6 h | $43.3M |

Boss upgrades (`Config.Upgrades`, per boss) were left out: they are per boss, not a track the manager named, and capped by their own
rule. Rebirth resets every track above (`Rebirth.RESET`), so the new levels live inside each rebirth cycle.

### B.2 The new levels

**Punch Strength: 30 -> 35 (+5).** Value 1.35^(L-1) continues; cost continues the brief's rule 1,800 x 1.8^(L-5), two figures.

| Level | 31 | 32 | 33 | 34 | 35 |
|---|---|---|---|---|---|
| Power per huss | x8,125 | x10,969 | x14,807 | x19,990 | x26,987 |
| Price | $7.8B | $14B | $25B | $45B | $82B |

`STRENGTH_COST` gets `7.8e9, 14e9, 25e9, 45e9, 82e9` (35 entries). Total to 35: $183.47B (9,669,146,250 + 173.8B). The bag model stays
the tier 6 bag past 30 (`Bag.TIER` clamps at 6): no new bag art tonight.

**Punch Speed: 10 -> 12 (+2).** Ring (= hold target T): 11 = **0.37 s**, 12 = **0.34 s** (cycle 0.98 s, 0.95 s; +4% and +7% Power/s over
level 10). Prices **$26M** and **$100M** (the table's x4). Add to `Punch.HOLD_T` AND `Punch.RING` (the bag panel reads `RING`), and
`SPEED_COST`. Why only 2: a hold below `TAP_MAX_S` 0.18 s is a tap, and the fit rule keeps the two-huss window at most
T - 0.18 - 0.05. At 0.34 s that is 110 ms (180 ms at level 10); at 0.31 s it would be 80 ms and a hold would end only 0.13 s after a
tap. The fit rule already clamps the windows, so nothing breaks; it just gets fiddly. Effect on the zones: the clamp only bites under
about 120K Power, and a player who can pay $26M is far above that.

**Run Speed: 9 -> 13 (+4).** Speeds 55.5, 57, 58.5, 60 (with the duck 69.4, 71.3, 73.1, 75). Prices **$2.0M, $5.9M, $18M, $53M**
(the track's x3). Total to 13: $79.9M. Spec in A.1.

**Carry Speed: no levels.** Share is 100% at level 6 (`carryShare` clamps at 1). Carrying faster than running is not a sensible
upgrade. The nearest honest thing is already there: every new Run Speed level makes carrying faster too.

**Steady Hands: 11 -> 15 (+4).** Perfect zone x1.33, 1.36, 1.39, 1.42 (`perLevel` 0.03 continues; with Zen Panda x1.775). Prices
**$59M, $165M, $460M, $1.3B** (x2.8). Total to 15: $2.02B. It cannot outgrow the ring: `Punch.zone`'s fit rule caps the windows at any
Speed level, and above about 16K Power (any player who can pay $59M) the cap is never reached.

**Extra Hearts: 4 -> 5 (+1).** Level 5 = **7 hearts**, price **$40B** (x100, as the last step). `Boosts.KEYS.hearts.max` **8 -> 9**,
so Heart Hedgehog keeps its full +2 (7 + 2 = 9). Not more: `FightOverlay.layoutHearts` fits 9 at heart cell 3 exactly
(9 x 21 + 8 x 2 = 205 = `HEART_ROOM`); a 10th would drop to cell 2 (tiny hearts). Update the overlay's "three to eight" comment.

**Strength Multiplier, Cash Boost: no levels** (question 3). Their maxes are out of anyone's reach, so no player sees MAX there.

**Pad Vault: 5 -> 7 (+2).** Pad cap 7 h, 8 h (`perLevel` 3600 continues). Prices **$500M, $6.5B** (about x12.5). With Vault Hamster
(+4 h) the top is 12 h, so `Boosts.KEYS.padCap.max` **36000 -> 43200**. Offline earnings rise for those players (8 h of pad income
instead of 6): a real source change, but only for players past $43M of Vault already.

### B.3 Where a max is written down

- Config: `Bag.STRENGTH_MAX`, `SPEED_MAX`, `STRENGTH_COST`, `SPEED_COST`; `Punch.HOLD_T`, `Punch.RING`; `Training.TRACKS[*].max` /
  `COST` (and the `strength` / `speed` rows' `max = 30` / `10` in `Training.TRACKS`, which mirror Bag); `Boosts.KEYS.walk.max`,
  `hearts.max`, `padCap.max`; comments in `Boosts`, `Training`, `Bag`, `Systems/Bag` ("30 levels", "10 levels").
- Save: `Data/Schema.validate` and `Session` test hooks read the Config maxes at call time. Raising a max is safe for every existing save
  (nobody is above the old max). Risk 1 (old servers) is the only save issue.
- UI: `Ui/Upgrades` reads the cap from Config. Pips show when (max - 1) <= `UiScreens.PIP_MAX` 10, else a bar with "LEVEL n / max". Run
  Speed (12 purchases), Punch Speed (11) and Steady Hands (14) switch from pips to the bar; Hearts (4) and Vault (6) stay pips. That is
  the existing bar, already used by Strength: nothing to design, but look at it (C.4). The HUD's Run Speed chip shows while Run Speed is
  not maxed, so players at the old max see it again: intended. Number shortening has K, M, B, T (`Names.ui.suffix`): enough.
- Checks with the old tables: `studio/checks/Bag.lua` (30 levels, x6,000, $9,669,146,250; 10 levels, $8,634,600), `Training.lua`
  (line 101 table `walk {9, 989000, 24}`, focus, hearts, vault; "walk 36 / 45", "hearts 8 (cap)", "padCap 21,600 / 36,000", the 25.5 ..
  36 WalkSpeed row, carry 36, tolerance 1.5 / 3.0 / 3.75), `WalkSpeed.lua` (24 / 18 / 24, 30), `Pets.lua` (walk 24, 30), `Hazards.lua`
  (the rate row's 24 and 18 x 1.25), `CoreLoop.lua` (line 259 reads `Carry.CARRY`, fine), `ScreensUp.lua` (pips for walk and speed),
  `ZoneWalk.lua`, `Curves.lua`, `RelCarry.lua`, `CarryVisible.*`, `SpeedChip.lua` (maxed state at the new max). The scripter greps
  `studio/checks` for `24`, `36`, `45`, `18`, `STRENGTH_MAX`, `SPEED_MAX`, `21600`, `36000` and fixes each to read Config where it can.
- Brief: `team/pack/brief.md` (30 and 10 levels, walk 16) is the manager's pack and is not edited; the decision line supersedes it.

### B.4 Pacing

First rebirth (1M): see the summary. A first-rebirth player has about Strength 19, Speed 10, Steady 9, Multiplier 9 (PACE-2), so the
new top levels are not on their path; only the 4 new Run Speed levels are affordable then ($79M total against about $270K/s).

Later rebirths (pure play from a reset profile, the rebirth's x(1 + n) bag Power and x(1 + 0.5n) income, PACE-2's method, 12 seeds,
minutes per step):

| Run | Rebirth 1 .. 10, minutes per step | Total |
|---|---|---|
| Today's speed and levels, PACE-2 table (reproduces PACE-2) | 50, 57, 62, 71, 80, 92, 99, 108, 126, 156 | 15.0 h |
| x1.5 speed, old levels, PACE-2 table | 45, 52, 57, 63, 71, 77, 86, 96, 111, 141 | 13.3 h |
| **x1.5 speed + new levels, PACE-2 table** | 46, 53, 56, 58, 59, 60, 62, **61**, 65, 70 | 9.8 h |
| **x1.5 + new levels, adjusted table (below)** | 46, 53, 56, 60, 67, 73, 84, 94, 114, 144 | 13.1 h |

**The new levels break "progressively harder" with PACE-2's table.** The speed alone keeps every step rising (all about 10% shorter). But
Strength 31 to 35 (up to x4.5 bag Power) and the other new levels flatten rebirths 4 to 10 to about an hour each, and the 8th comes out
shorter than the 7th. The manager's rule ("make it progressively harder with further rebirths") is the one to keep, so the thresholds
from the 4th on must rise with the levels. **Adjusted table (ship it in the same build; default):**

`Config.Rebirth.REQUIRED = { 1e6, 20e6, 100e6, 350e6, 900e6, 2e9, 4e9, 7.5e9, 13e9, 22e9 }`

Rebirths 1 to 3 are PACE-2's unchanged (the first stays 1M). Every step rises, the shape is PACE-2's (gently first, steeper from the
9th), and the total (13.1 h of model play) sits between today's 15.0 h and the speed-only 13.3 h. Same model caveats as PACE-2 (a bot
that never loses a fight, keeps nothing through a rebirth). Files that read the table follow Config (PACE-2's list: `Ui/Rebirth.lua`
FALLBACK_REQUIRED, `studio/checks/Rebirth.lua`). Rule for later tuning: if a step comes out shorter than the one before, raise that
`REQUIRED[n]`; do not cut the levels.

### B.5 Existing players and paid items

- Nobody loses a level, a purchase or a stat. A player at an old max sees new levels to buy (and MAX turns back into a price).
- Everyone walks 1.5x faster at once, including players mid-carry (the speed applies on the next `Boosts` read).
- Paid texts: Rocket Duck "1.25x SPEED", "Run faster, and carry a boss at full run speed.", shop card "Carry at full run speed on the
  lane.": all still true (a multiplier, no studs-per-second value). Heart Hedgehog "+2 hearts": still true (that is why hearts max goes
  to 9). Vault Hamster "+4 h": still true (padCap max 43200). **No pass or product text changes.** The main session should glance at the
  Creator Dashboard descriptions of the Fast Carry / Rocket Duck pass for a number before publishing (not readable from here).

## C. Build task list

Order (one scripter on sonnet is enough; the Config part is exact values):

1. **Config** (one commit-sized change): `Carry.lua` (WALK 36, CARRY 27, FAST_CARRY 36), `Training.lua` (walk row from A.1 with `ADD`,
   focus 15, hearts 5, vault 7, the strength / speed mirror rows 35 / 12, comments), `Bag.lua` (STRENGTH_MAX 35, SPEED_MAX 12, both cost
   tables, comments), `Punch.lua` (HOLD_T and RING + 0.37, 0.34), `Boosts.lua` (walk max 80, hearts max 9, padCap max 43200, comments),
   `Hazards.lua` (toleranceFor clamp 60 -> 80, comment), `Rebirth.lua` (REQUIRED[4..10] from B.4, comment naming LVL-PLAN-1) and
   `Ui/Rebirth.lua` FALLBACK_REQUIRED to match.
2. **Code**: `Training.boostAdd` reads `ADD` when present; check every `perLevel` reader goes through it (server and `Ui/Upgrades`).
   `FightOverlay` comment (up to 9). `Systems/Bag` header comment.
3. **Checks**: update the tables listed in B.3; new rows: walk 13 levels / $79.9M / top 60, with the duck 75; Strength 35 / $183.47B /
   x26,987; Speed 12 / ring 0.34; focus 15 / $2.02B / 1.42; hearts 5 / 7 hearts, 9 with the pet; vault 7 / 8 h, 12 h with the pet;
   tolerance 2.25 at 27, 4.5 at 54, 6.25 at 75. Paper model: `walk()` in both tools, `E_UP`, `E_SCOST`, `E_VCOST`, `E_HOLD_T`.
4. **Run**: `CheckAll` (or at least Bag, Training, WalkSpeed, Pets, Hazards, CoreLoop, RelCarry, CarryVisible, ScreensUp, SpeedChip,
   ZoneWalk, Curves) in Studio, holding `studio`; `python tools/check_streaming.py`; `python tools/ptr_econ.py` runs.
5. **On screen (main session, `computer` then `studio`)**:
   - Play at 640x300 (phone) and 1280x720: walk at 36; set Run Speed 13 + Rocket Duck (75) and run the hub to zone 6 down the lane
     centre and along a wall, through every throat with its hazard live; carry a boss home from zone 6 at 27 (new player) and at 75.
     Look for: rooms and bosses popping in late, pets left behind, the run animation, hazard hits that look like "behind me".
   - Stop at a roaming boss's ring and at a base spot at 54 and at 75 with the touch thumbstick (emulator): how far past do you go.
   - Upgrades screen at 640x300: Run Speed, Punch Speed, Steady Hands rows as bars ("LEVEL 9 / 13"), MAX gone for a player at the old
     max, the NOW -> NEXT numbers (54 -> 55.5), the HUD speed chip back for that player.
   - A fight with 9 hearts (hearts 5 + Heart Hedgehog) at 640x300: the row fits beside the health number.
   - Gamepad: nothing new to bind; run the lane with the stick at 75 once.
6. **Publish (manager)**: restart all servers on publish (risk 1). **Recommend the manager look before it ships:** the run at 75 on a
   phone-size view, and the bars on the Upgrades screen.

**UNVERIFIED after Studio** (into the two-device checklist): streaming at 60 to 75 on a real phone; thumbstick control on a real phone;
the hazard "hit behind me" under real ping; an old-server / new-save mix if servers are not restarted.

## What only real data can settle

Whether 36 feels right (the manager's playtest), whether players reach the new Run Speed levels in their first session (Analytics
`upg_walk` sink by level), and whether the first rebirth moves the way the model says (the Rebirth funnel's FirstRebirth step).

Vault patterns applied: none (the vault has no pattern on movement speed or level caps; checked `vault/patterns/INDEX.md` titles on
progression and pacing). Assumptions: the model's trips scale with speed only (fight and bag time unchanged); a real player is x1.7 to
x3 slower than the model (PACE-1).
