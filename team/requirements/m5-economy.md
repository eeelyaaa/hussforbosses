# M5 economy tune (M5-D-1, paper)

Game-designer, 2026-11-28 (opus). Task row M5-D-1 in `m5-plan.md` (the row names the file `m5-economy-tune.md`; the
orchestrator asked for this name, and Z-2 should read this file). Nothing here ran in Studio.

**What I was asked to do (the orchestrator's brief).** The manager played the M4 build and didn't object to its pace.
Their notes (G7 in `decisions.md`, 2026-11-28) ask for longer zones and fewer bosses, not a slower game. So the target
is: **the first two hours feel at least as rewarding as M4 as built**, with the new layout as given: zones 200 x 92,
3 bosses a zone (zone 1: 4), and a captured roller respawning after 6 s.

**What moved.** One lever: **boss income in zones 2 to 6** (`Config.Zones.INCOME`; zone 1 is unchanged). Roll counts,
lives, respawn, fight numbers, upgrade costs, reward values, Rare Rush, Titan and the bag boss all stay as
`m5-design.md` wrote them. One exception: Rare Rush gains a `STAGGER_S` 15 key, so its four rollers turn over at
M4's rate.

---

## 1. What I ran

```
python tools/m5_design_numbers.py 30 --econ
```
This is a new section 7 of `tools/m5_design_numbers.py`. It is a self-contained copy of the 2-hour greedy player in
`tools/m3_feedback_model.py`, generalised so one set of code runs both sides:
- **M4 as built:** zones 120 long, an anchor + 4 rollers on a 60 s / 15 s schedule, a beaten roller stays beaten for
  you until its life ends, no fight-back, no tutorial or reward cash.
- **M5:** zones 200 long, roam `along` 34 to 196, the anchor(s) + 2 rollers (life 60, stagger 30). A capture makes the
  roller leave, and a new roll appears `RESPAWN_S` later with a fresh life. The bag boss is zone 1's second anchor and
  the first Power goal is 10. Fight lengths are scaled by section 1's fight-back model (the mean of the skilled and
  middling players, at the fight's r and the player's Speed level). Early cash: pad $25 at the first placement,
  tutorial $100 + 2x Power 10 min about 35 s later, then daily day 1 (5 min of income, at least $100). Group and
  invitee rewards are optional variants.

Both sides leave out Rare Rush, Titan, offline earnings, rebirth, pets and passes, so the comparison is like for
like. The player is a non-payer who spends half the session at the bag and buys greedily (as in M3).

**Self-check:** with M4 parameters, the copy reproduces the M3 model: income $24.3K / $933K / $26.8M a second at
minutes 30 / 60 / 120, and zone 6 at 58:59. The copy gives $23.5K / $976K / $27.2M and 60:08 (30 seeds, medians). The
small gap is roll-slot phase only.

Section 8 (rewards) and section 9 (Titan, Rare Rush) of the same run are quoted below. Sections 1 to 6 of the tool
(`python tools/m5_design_numbers.py 20`) are unchanged.

## 2. Pace: before / after (30 seeds, medians; minutes:seconds)

| | M4 as built | M5 design, untuned | **M5 tuned** | tuned / M4 |
|---|---|---|---|---|
| Income at min 5 | $48/s | $35/s | **$42/s** | 0.88 |
| min 15 | $1.33K/s | $1.27K/s | **$1.83K/s** | 1.38 |
| min 30 | $23.5K/s | $15.8K/s | **$27.7K/s** | 1.18 |
| min 60 | $976K/s | $373K/s | **$991K/s** | 1.02 |
| min 120 | $27.2M/s | $11.6M/s | **$31.1M/s** | 1.14 |
| Cash earned by min 5 / 15 / 30 | $4.5K / $275K / $8.3M | $3.5K / $275K / $5.9M | **$4.2K (+$225 rewards) / $384K / $10.5M** | 0.96 / 1.40 / 1.27 |
| Cash earned by min 60 / 120 | $529M / $42.8B | $230M / $15.8B | **$620M / $44.9B** | 1.17 / 1.05 |
| Power at min 5 / 15 / 30 | 791 / 7.8K / 85K | 1.6K / 12.6K / 92K | **1.6K / 14.4K / 122K** | |
| Power at min 60 / 120 | 2.4M / 98M | 1.7M / 47M | **2.8M / 92M** | |
| Strength / Speed at min 30 / 60 | S14 V8 / S23 V10 | S14 V7 / S21 V10 | **S15 V8 / S23 V10** | |
| First boss placed / first upgrade | 0:37 / 1:29 | 0:36 / 0:36 | **0:36 / 0:36** (the tutorial sets the real one at about 1:05) | |
| Zone 2 / 3 boss placed | 3:27 / 11:01 | 2:14 / 8:25 | **2:14 / 8:16** | |
| Zone 4 / 5 / 6 boss placed | 22:38 / 38:41 / 60:08 | 21:28 / 38:56 / 63:35 | **20:15 / 36:20 / 58:01** | |
| Share of cash spent at min 15 / 30 / 60 / 120 | 97 / 89 / 91 / 73% | 97 / 94 / 87 / 84% | **96 / 91 / 79 / 69%** | |

"M5 design, untuned" is `m5-design.md` as written, now with the capture respawn, the bag boss and the early cash
modelled. Its section 2.4 re-run had none of the three and showed $8.8K/s at minute 30. Even with them, minute-60
income falls to 0.38 of M4's and zone 6 comes 3.5 minutes later. The tuned set gets it back. Minute 5 is the one mark
below M4 (-12% income, -4% cash once the $225 is counted). But Power is 2x M4's at minute 5 (tutorial boost, goal 10),
and zone 2 comes 1:13 sooner.

Spread across seeds for the tuned set (p10 / p50 / p90): zone 3 at 7:08 / 8:17 / 9:35, zone 6 at 54:46 / 58:02 /
60:39, and minute 30 income $20.0K / $27.7K / $52.4K.

**Power pace to each zone** (time until Power reaches the zone's Common Power, so its green bosses are open):

| Zone (Power) | 1 (25) | 2 (250) | 3 (2,500) | 4 (25K) | 5 (250K) | 6 (2.5M) |
|---|---|---|---|---|---|---|
| M4 as built | 0:07 | 2:18 | 9:25 | 21:41 | 38:03 | 60:42 |
| **M5 tuned** | 0:37 (bag boss first at 10) | **1:14** | **6:19** | **19:01** | **36:13** | **58:46** |

**Optional rewards (variants of the tuned set):**
- Joining the group (+$1,000 and 2x Power 30 min at the tutorial's end): zone 6 at 48:03, income at minute 30
  $66K/s.
- An invited player (+$500 and 2x Power 15 min): zone 6 at 53:13.
- A non-member who wasn't invited is the baseline above.

## 3. The lever, and why this one

The new income table (`Config.Zones.INCOME`, level 1, $/s). Zone 1 is unchanged. Zones 2 to 6 are multiplied by about
1.25 / 1.42 / 1.6 / 1.79 / 1.79, rounded to two significant figures:

| Zone | t1 Common | t2 Uncommon | t3 Rare | t4 Epic | t5 Legendary | t6 Mythic | was (t1 .. t6) |
|---|---|---|---|---|---|---|---|
| 1 | 1 | 2 | 4 | 8 | 20 | 60 | unchanged |
| 2 | **10** | **20** | **40** | **80** | **200** | **600** | 8, 16, 32, 64, 160, 480 |
| 3 | **85** | **170** | **340** | **680** | **1,700** | **5,000** | 60, 120, 240, 480, 1,200, 3,600 |
| 4 | **720** | **1,450** | **2,900** | **5,800** | **14,500** | **43,000** | 450, 900, 1,800, 3,600, 9,000, 27,000 |
| 5 | **6,300** | **12,500** | **25,000** | **50,000** | **125,000** | **375,000** | 3,500 .. 210,000 |
| 6 | **50,000** | **100,000** | **200,000** | **400,000** | **1,000,000** | **3,000,000** | 28,000 .. 1,680,000 |
| bag boss `z1_t0` | 0.5 | | | | | | new (m5-design 3) |

Why it rises with the zone: the longer zones cost the most where trips are longest. A zone 6 round trip for a new
player grows from about 79 s to 122 s (`m5-design.md` 2.2), and losing two rollers costs rare finds in every zone.

Levers I tried and didn't pick (same run, the "sensitivity" block, and `m5-design.md` 2.4):
- **ROLLING 3** (4 live a zone, 5 in zone 1) with the old income: $20K/s at minute 30, $487K/s at minute 60, zone 6 at
  60:37. That is still under M4 from minute 30 on, and it gives back the bosses the manager asked to have fewer of.
  It stays the playtest lever only if the rooms feel empty (Q-M5-2), not as an income lever.
- **Shorter roller life** (40 s / stagger 20) on the tuned table: within noise ($30.7K vs $27.7K at minute 30, zone 6
  58:25 vs 58:01). It isn't worth the extra churn on screen, so life stays 60 / 30.
- **Upgrade costs:** cutting them would also have to cut every sink, and the brief's Strength curve gates the zones.
  Income alone keeps the spend share where M3/M4 had it (section 5).
- **Respawn** 3 / 6 / 12 s and **no capture at all**: all within noise for one player (zone 6 57:42 to 58:42). The
  respawn time is about how the room feels with other players, not about income (section 4).
- **No early cash** (tutorial, pad, daily day 1): zone 2 at 3:27 and zone 3 at 12:09, against 2:14 and 8:16. The
  early rewards are what make the first ten minutes faster than M4. Keep them as designed.

What follows from it (no extra edits): boss upgrade costs (`30 x base x 1.3^(L-1)`), the swap value (`20 x income`),
cash packs, offline earnings and the pad cap all scale with the base income. The spin and the Starter Pack give the
same creatures, so a spun zone 4 to 6 boss is worth 1.6 to 1.8x more than before (it helps the buyer; the brief's
fairness line allows paid advantage).

## 4. Respawn: per server or per player (recommendation: per server, 6 s)

**Rollers are captured and respawn per server**, as M5-GD-3 says: the first win takes the roller, it leaves for
everyone once running fights end, and a new roll appears 6 s later at least 20 studs from every player. **Anchors stay
per player** (they vanish for the winner and come back in 10 s).

Why:
- For one player it makes no difference to income (section 3).
- A per-player roster would mean each client sees different bosses in the same room. That breaks the watcher rule
  (other players see your fight), and it brings back the faded "beaten by you" copy that "if captured it respawns" is
  there to replace.
- Crowding is mild. Each zone 1 player always has two per-player anchors, 8 players spread over 6 zones, a fight
  always finishes and wins its own copy, and a captured roller is back in 6 s. At about 4 captures a minute per slot,
  two slots cover four zone 1 players doing a trip each 35 s.

If the playtest shows players fighting over rollers, the lever is `RESPAWN_S` 3 (no income effect), then ROLLING 3.

## 5. Upgrade costs: unchanged

`Config.Bag.STRENGTH_COST`, `SPEED_COST`, `Config.Training.TRACKS[*].COST` and `Config.Upgrades` are not touched.

The spend share with the tuned table is 96 / 91 / 79 / 69% at minutes 15 / 30 / 60 / 120. M4's is 97 / 89 / 91 / 73%,
and `m3-feedback-design.md` section 3 aimed at 81 to 94% through the mid-game. Minute 60 sits just under that band
(79%) because income runs 2% ahead of M4 there. On both sides, Strength 30 and Speed 10 are bought out by minute 120;
past that, Multiplier, Cash Boost, Hearts and boss levels are the sinks.

## 6. Fight length targets per band, with the counter (unchanged from m5-design 1.3)

Tool section 1. A skilled player perfects when there's time; a middling player releases two hussies on free slots
and taps on every attack. Seconds / releases.

| Band (r) | wind-up | Speed 1, skilled | Speed 1, middling | Speed 4, skilled / middling | Speed 7, skilled / middling | Speed 10 + 3 rebirths, skilled / middling | today (no attacks), Speed 1 skilled / middling |
|---|---|---|---|---|---|---|---|
| easy (0.4) | 1.40 s | 2.2 s, 1 | 3.5 s, 2 | 2.0 / 3.2 | 1.8 / 2.9 | 1.6 / 2.5 | 2.2 / 2.2 |
| fair (1.0) | 1.20 | 2.2, 1 | 6.7, 4 | 2.0 / 6.0 | 1.8 / 5.4 | 1.6 / 4.8 | 4.2 / 6.2 |
| hard (1.4) | 1.00 | 4.2, 2 | 9.9, 6 | 3.8 / 8.9 | 3.4 / 8.0 | 2.9 / 7.0 | 4.2 / 8.1 |
| veryHard (1.9) | 0.85 | 7.3, 4 | 13.1, 8 | 3.8 / 11.8 | 3.4 / 10.5 | 2.9 / 9.2 | 6.2 / 10.1 |
| brutal (2.8) | 0.70 | 9.9, 6 | 17.3, 11 | 6.7 / 15.7 | 4.9 / 14.1 | 4.2 / 12.5 | 8.1 / 14.0 |
| impossible (4.0) | 0.60 | 16.2, 10 | 23.6, 15 | 14.7 / 21.4 | 7.9 / 19.2 | 5.6 / 16.9 | 10.1 / 19.9 |

Targets for the checks (FightBack, Curves phase b with `HFB_FightAttack` on):
- Green fights (r 1.0 or less): **2 to 7 s**.
- Every fight has at least 1 attack.
- The longest middling fight stays under `FIGHT_EXTEND_MAX_S` (30 s).
- A perfect counter can be landed from Speed 1 (easy, fair), 2 (hard), 4 (veryHard), 7 (brutal) and 8 (impossible).

In the economy run, fight-back changes trip time by under 0.5 s, because the greedy player only fights green bosses.

## 7. The punching-bag boss (unchanged from m5-design 3)

| | Value |
|---|---|
| Power | **10** (health 100 at `HEALTH_PER_POWER` 10) |
| Income | **$0.50/s** at level 1; it stays below the other zone 1 bosses |
| First upgrade | **$15** (`COST(0.5, 1)`); the tutorial's T11 buys it out of the $25 pad cash |
| Swap value | $10 (20 x income), when it is the lowest of 10 placed |
| Fights | tutorial wind-up 2.0 s; afterwards the fair band at Power 10 to 19, easy from Power 20 |
| Respawn | anchor, per player, `ANCHOR_BACK_S` 10 |
| In the run | the first boss placed at 0:36 in every seed; replaced by about minute 4 (10 spots fill by minute 15) |

## 8. Rewards, re-checked in minutes of income (values unchanged)

Every reward is a number of minutes of the player's current income, with a floor, so the income table scales it. Tool
section 8, tuned income:

| Stage | Income | Daily d1 / d2 / d4 / d6 | d7 cash | Group | Inviter | Small pack |
|---|---|---|---|---|---|---|
| Min 5 | $42/s | $12.6K / $25K / $50K / $75K | $75K | $37.7K | $25K | $37.7K |
| Min 30 | $27.7K/s | $8.3M / $16.6M / $33M / $50M | $50M | $25M | $16.6M | $25M |
| Min 60 | $991K/s | $297M / $595M / $1.19B / $1.78B | $1.78B | $892M | $595M | $892M |

- A new player's early cash is tutorial $100, pad $25 and daily day 1 $100: $225. That buys Speed 2 ($100) and
  Strength 2 ($150), or the bag boss's upgrade and Speed 2. All the floors stay.
- The day 7 Epic of zone 6 now earns $400K/s at level 1 (was $224K).
- The group reward stays at 15 min + 2x Power 30 min, worth about 10 minutes of progress over two hours (section 2).
  I tried 2x Power for 15 minutes: zone 6 at 53:18 instead of 48:03. I kept 30 (TEAM CALL M5-D1-3).
- The invitee's welcome gift is worth about 5 minutes over two hours.

## 9. Rare Rush and Titan, re-checked (values unchanged; one key added)

- **Titan** (5x income, 2x Power, tiers 4/5/6 at 60/30/10%): its expected income at level 1 against tuned income is
  46% at minute 15 (zone 2 Titan), 26% at minute 30 (zone 3), 6% at minute 60 (zone 4) and 14% at minute 120
  (zone 6). M4's figures are 51 / 21 / 4 / 9%. It stays a real find and gets no bigger. No change.
- **Rare Rush:** one roll in the rushed zone is worth x6.0 (zone 1) down to x1.9 (zone 6) of a normal roll, about as
  in M4. For it to show as many rolls as M4's rush (16 in its 3 minutes), the four rush rollers need M4's 15 s stagger
  while it runs: **`Events.RUSH.STAGGER_S` = 15** (new key), alongside `ROLLING` 4 from m5-design 2.3. Without it, the
  rush shows about 10 rolls.

## 10. Patch list for `Config/*.lua` (the tech-lead applies these in the M5 contract; Z-2 reads them)

| File | Key | Value |
|---|---|---|
| `Config/Zones.lua` | `INCOME.z2_t1 .. z2_t6` | 10, 20, 40, 80, 200, 600 |
| | `INCOME.z3_t1 .. z3_t6` | 85, 170, 340, 680, 1700, 5000 |
| | `INCOME.z4_t1 .. z4_t6` | 720, 1450, 2900, 5800, 14500, 43000 |
| | `INCOME.z5_t1 .. z5_t6` | 6300, 12500, 25000, 50000, 125000, 375000 |
| | `INCOME.z6_t1 .. z6_t6` | 50000, 100000, 200000, 400000, 1000000, 3000000 |
| | `INCOME.z1_t1 .. z1_t6` | unchanged (1, 2, 4, 8, 20, 60) |
| | `INCOME.z1_t0` / `POWER.z1_t0` | 0.5 / 10 (as m5-design 3; the contract's id) |
| | `POWER.*` | unchanged |
| | `ROAM.ROLLING` / `LIFE_S` / `STAGGER_S` | 2 / 60 / 30 (as the contract) |
| | `ROAM.RESPAWN_S` / `ANCHOR_BACK_S` / `SPAWN_AWAY` | 6 / 10 / 20 (as the contract); respawn **per server** |
| | `ROAM.FALLBACK` | `{ ROLLING = 2, LIFE_S = 60 }` (the old 3/45 fallback would add bosses; the performance lever is now FLOOR_CELL / streaming radius) |
| | the header comment on `INCOME` | "M5-D-1 (m5-economy.md section 3): the brief's table, zones 2 to 6 scaled x1.25 .. x1.79 for the 200-stud zones" |
| `Config/Events.lua` | `RUSH.ROLLING` | 4 (as m5-design 2.3) |
| | `RUSH.STAGGER_S` | **15** (new, section 9) |
| | `TITAN.*` | unchanged |
| `Config/Fight.lua` | `ATTACK.*` | as m5-design 1.3, unchanged |
| `Config/Upgrades.lua`, `Config/Training.lua`, `Config/Bag.lua` (costs) | | unchanged |
| `Config/Income.lua`, `Config/Shop.lua` (`PACKS`), `Config/Rebirth.lua` | | unchanged |
| `Config/Rewards` (contract block) | daily / group / invite / tutorial values | as m5-design 4, 5, 8, unchanged |

Checks that hard-code the brief's zone 2 to 6 incomes must read `Config.Zones.INCOME` (G1 item for the integration
scripter).

## 11. `Curves` expectations (paste into `studio/checks/Curves.lua`)

Phase c is an M2-era 30-minute run (walk 16, 120-stud zones, 3 rollers on 45 s). For M5 it needs the tool's policy:
- hub 160 studs, then 200 a zone, bosses `along` 34 to 196
- 2 rollers + capture respawn
- the bag boss as a second zone 1 anchor, first goal 10
- walk 24 / carry 18 plus the tracks; Z-1's measured walk times replace the paper distances when they exist

One Studio run is one seed, so the bands below are the paper's p10 to p90, widened by 0.8 and 1.25.

```lua
-- M5-D-1 targets (requirements/m5-economy.md section 11). Paper: `python tools/m5_design_numbers.py 30 --econ`,
-- "M5 TUNED", 30 seeds: { p10, p50, p90 }. PASS when inside [p10 x 0.8, p90 x 1.25]; NOTE the ratio to p50.
-- m4 = the same model with M4 as built (the floor: M5 must not be slower than the build the manager played).
local M5_ECON = {
	config = { -- read back from Config before the run; a stale sync fails here
		["Zones.INCOME.z1_t1"] = 1, ["Zones.INCOME.z2_t1"] = 10, ["Zones.INCOME.z3_t1"] = 85,
		["Zones.INCOME.z4_t1"] = 720, ["Zones.INCOME.z5_t1"] = 6300, ["Zones.INCOME.z6_t1"] = 50000,
		["Zones.INCOME.z6_t6"] = 3000000, ["Zones.INCOME.z1_t0"] = 0.5, ["Zones.POWER.z1_t0"] = 10,
		["Zones.ROAM.ROLLING"] = 2, ["Zones.ROAM.LIFE_S"] = 60, ["Zones.ROAM.STAGGER_S"] = 30,
		["Zones.ROAM.RESPAWN_S"] = 6, ["Events.RUSH.ROLLING"] = 4, ["Events.RUSH.STAGGER_S"] = 15,
	},
	milestones = { -- seconds from join
		FirstBossPlaced = { 31, 36, 45 },
		Zone2BossPlaced = { 114, 134, 240 },
		Zone3BossPlaced = { 428, 497, 575 },
		Zone4BossPlaced = { 1107, 1216, 1348 },
		Zone5BossPlaced = { 2035, 2180, 2428 },
		Zone6BossPlaced = { 3286, 3482, 3639 },
	},
	income = { -- $/s of placed bosses at the mark (seconds)
		[300] = { 31, 42, 91 },
		[900] = { 1349, 1834, 2949 },
		[1800] = { 20034, 27704, 52437 },
		[3600] = { 715344, 990990, 2234732 },
		[7200] = { 22828438, 31102500, 48647500 },
	},
	power = { -- Power at the mark
		[300] = { 1369, 1595, 1968 },
		[900] = { 12411, 14350, 18891 },
		[1800] = { 91092, 122183, 154508 },
		[3600] = { 2129933, 2803392, 3773841 },
		[7200] = { 74756579, 91518493, 109981505 },
	},
	powerToZone = { Power2 = { 66, 74, 99 }, Power3 = { 359, 379, 428 }, Power4 = { 1032, 1141, 1235 },
		Power5 = { 2045, 2173, 2293 }, Power6 = { 3345, 3526, 3714 } },
	m4 = {
		milestones = { FirstBossPlaced = 37, Zone2BossPlaced = 208, Zone3BossPlaced = 662, Zone4BossPlaced = 1359,
			Zone5BossPlaced = 2321, Zone6BossPlaced = 3608 },
		income = { [300] = 48, [900] = 1327, [1800] = 23529, [3600] = 975975, [7200] = 27242600 },
	},
	-- the floor rule, checked on the run's own numbers: each milestone reached by 30 min <= m4 x 1.10, and income at 15
	-- and 30 min >= m4 x 0.85 (minute 5 is NOTE only: paper 0.88)
	M4_SLOWER_MAX = 1.10,
	M4_INCOME_MIN = 0.85,
}
```

Phase c runs 30 minutes, so it checks milestones up to zone 4 and income at 300, 900 and 1800. The 60 and 120 minute
rows are for G2's long run, if one is made, and for `/retro` against live numbers.

## 12. Disagreement, said once

The brief's pace table (`pack/brief.md`: zone 3 at 11 min, zone 4 at 30, 5 at 1 h, 6 at 2 h) and the plan's D-1 row
("every zone within 20% of the brief target") are **not met**. Zones 4 to 6 come at 20 / 36 / 58 minutes. M4 as built
was just as far ahead (23 / 39 / 60), and the manager played it without objecting. The orchestrator's brief for this
task is the M4 pace, so I followed that (TEAM CALL M5-D1-1). If the manager wants the brief's slower line instead, the
untuned M5 is the nearer start: put zones 2 to 6 back to the brief's table, and zone 6 lands at about 64 minutes
(Q-M5-9). Minute-30 income is 1.18x M4 and well above the plan's "at least half of M3".

## 13. Assumptions, and what only the playtest settles

- The model player is efficient. It never idles, spends half its time at the bag, and buys the cheapest thing first.
  A real new player will be slower on both sides. The ratios to M4 are the claim, not the minutes.
- Walk times are paper ones (base layout distances, 24 / 18 studs a second). Z-1's measured times go into Curves at G1.
- Multi-player crowding on rollers isn't modelled (section 4).
- Only the playtest can say:
  - whether three bosses in a 170-stud room feel empty or calm
  - whether finding a zone 4+ boss feels as good as in M4 now that it pays more
  - whether the group reward's 2x Power 30 min makes members outrun friends who aren't in it
- After release, `/retro` should read `Zone2BossPlaced` .. `Zone6BossPlaced` and the onboarding funnel against these
  medians.

## Patterns applied

- `vault/patterns/sources-sinks-and-expected-value.md` (docs): every source and sink on one sheet, expected value
  for Titan and Rare Rush, earn rates on paper before Studio.
- `vault/patterns/end-the-first-session-wanting-more.md` (docs): zone 2 sooner, the next zone always in sight.
- `vault/patterns/earn-the-return-without-manufactured-loss.md` (multi-source): no reward values cut.
- Suggestions from the vault: none new; the ones in `m5-design.md` stand.
