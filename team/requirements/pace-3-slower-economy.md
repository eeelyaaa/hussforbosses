# PACE-3: a slower economy (game-designer, opus, 2026-12-01)

The manager (2026-12-01, approving the change): "it's a little fast on earn money. we should probably revisit how much they give you.
my wife played for 1.5 hours or something like that, and was making already 1.4B total. we should make it a little slower on
everything if possible."
Added by the orchestrator (same numbers): tutorial affordability. Live data (Explore, SessionEnd by tutorial step, 28 days): 3 players
quit at T11 (bossUpgrade); the manager: "if you follow the tutorial when it tells you to open the upgrade screen you often don't
immediately have enough cash for the first upgrade... maybe that's an issue".

**Status: the Config number edits below are made in `src/ReplicatedStorage/Shared/Config/` (game repo). Nothing ran in Studio. The
checks listed in section 7 still expect the old numbers and will fail until a scripter updates them.** Everything here is the paper
model, not live data.

## 0. Summary

**Why the curve is fast (3 sentences).** Total cash earned is dominated by the highest zone a player has reached: boss income rises
about x8.5 per zone (zone 6's Mythic pays $3M/s at level 1, x5.75 at level 20), so once a player reaches zones 5 and 6 (model: 23 and
59 min) each minute pays more than the whole first half hour. On top of that the free gifts give about 56 minutes of 2x Power in the
first hour (tutorial 10, group 30, playtime gifts 5 + 10), which pulls zones 5 and 6 forward by about 30 minutes ($1.4B at 63 min with
them, 93 min without), and the 1M first rebirth (PACE-2, model 32 min) adds x1.5 income and x2 Power for the second climb. The 2x Cash
pass doubles all of it again ($1.4B at 51 min; both passes 42 min).

**The proposed slowdown (moderate: "a little").** A free player (no passes, with the free gifts) gets everything about 10 to 25% later.
At a fixed time the total is much lower (-40 to -75%), because the curve is exponential.

| | Today | PACE-3 | Change |
|---|---|---|---|
| Boss income, zones 1 / 2 / 3 / 4 / 5 / 6 | x1 (table) | x1 / x0.9 / x0.8 / x0.75 / x0.7 / x0.6 | zone 1 unchanged, zone 6 -40% |
| Boss level-up cost growth | 1.3 per level | **1.33** | level 1 -> 2 unchanged; 1 -> 20 costs x1.41 |
| Punch Strength costs | L2-5 150 .. 1,800, then 1,800 x 1.8^(L-5) | L2-5 unchanged, then **2,700** x 1.8^(L-5) | x1.5 from level 6 |
| Strength Multiplier, Cash Boost costs | 4,000 .. 310B; 10,000 .. 20B | **x1.5** each | |
| Tutorial pad welcome cash | $25 | **$200** | T11 and T12 affordable when pointed at (section 6) |
| Model, free player: $100M / $1.4B / $10B total earned | 32 / 63 / 115 min | 35 / 74 / 140 min | +11% / +18% / +21% |
| Model, free player: first rebirth (1M Power) | 32 min | 36 min | +12% |
| Model, free player: total earned at 60 / 90 min | $764M / $6.7B | $212M / $5.1B | -72% / -24% |
| The manager's wife (her pace: 1.4B at about 90 min) | $1.4B at 1 h 30 | about $0.3-0.5B at 1 h 30; $1.4B at about 1 h 45 | |
| Rebirths 1 to 9, model (continuous play) | 11.8 h | 14.4 h | +22%, every step still longer than the one before |

Kept as the manager decided: first rebirth at 1M and `Rebirth.REQUIRED` unchanged (1M, 20M, 100M, 350M ... 22B), the LVL-1 levels
(Strength 35, Speed 12, Run Speed 13, Steady 15, Hearts 5, Vault 7), walk 36 and the Run Speed costs, every pass and its effect, every
gift's minutes and boosts. No save schema change: income is read from Config, never saved.

**The live player will feel it** (section 4): every placed boss of zones 2 to 6 earns 10 to 40% less the moment the new build runs,
and its sell value, offline fill and the cash packs' dollar amounts with it. Nothing owned is taken away.

## 1. How the model works (and what it leaves out)

`tools/ptr_econ.py`'s greedy bot (`p_run`), copied into a scratch wrapper and extended with: greedy rebirths (the moment Power reaches
`Rebirth.REQUIRED[n]`, at the base; reset per `Rebirth.RESET`: Power, cash, bag and track levels, bosses; then x(1+n) bag Power,
x(1 + 0.5n) income, +1 spot per rebirth up to 15), the 2x Cash and 2x Power passes, and **total earned = income + sells + reward cash**
(the measure of the weekly MOST CASH EARNED board, TEAM CALL LB-3). The bot never loses a fight, never idles, buys the cheapest thing
it can afford (Strength at half weight, boss levels while they pay back in 10 min), and plays one continuous session from a new
account with the day-1 gifts: tutorial ($100 + 10 min 2x Power), group ($ + 30 min 2x Power), daily day 1, the 8 playtime gifts.
Left out: Titan (x5 income) and Rare Rush, offline earnings, the starter pack, pets other than 2x Power and 2x Cash, wrong turns.
21-31 seeds, medians. Snapshot medians (income/s, Power at a minute mark) jump around a rebirth, so the times to a milestone are the
steadier numbers. A real player is slower than the bot: PACE-1 guessed x1.7 to x3; the wife's 1.4B in about 90 minutes is x1.4 of
the bot (63 min), so she plays fast for this game (or owns 2x Cash, or caught a Titan).

## 2. The current curve

### 2.1 Total cash earned at each checkpoint (model, medians)

| Player | 15 min | 30 min | 60 min | 90 min | 180 min |
|---|---|---|---|---|---|
| Free gifts, no passes | $1.15M | $77.6M | $764M | $6.71B | $52.4B |
| No gifts, no passes | $276K | $10.2M | $208M | $968M | $35.5B |
| Gifts + 2x Cash | $5.12M | $141M | $4.43B | $16.5B | $180B |
| Gifts + 2x Power | $2.52M | $66.9M | $1.98B | $8.88B | $83.8B |
| Gifts + 2x Cash + 2x Power | $13.3M | $120M | $4.37B | $27.3B | $220B |

### 2.2 When things happen (free gifts, no passes)

| Milestone | Model | Real (x1.4 - x3, est.) |
|---|---|---|
| 10K / 100K / 1M Power (1M = first rebirth) | 10 / 19 / 32 min | 1M: 45 min - 1 h 35 |
| First zone 4 / 5 / 6 boss placed | 15 / 23 / 59 min | |
| Income at 15 / 30 / 60 min | $11K/s, $205K/s, $2.4M/s | |
| $100M / $1.4B / $10B earned | 32 / 63 / 115 min | $1.4B: 1 h 30 - 3 h 10 |
| Rebirths (time of each) | 32 min, 1.23 h, 2.25 h, 3.31 h, 4.54 h, 5.99 h, 7.56 h, 9.49 h, 11.84 h, 14.91 h | |

Strength reaches about 18 at 30 min and 21 at the first rebirth's second climb; Power at 60 min about 2M (after one rebirth).

### 2.3 The two readings of "making 1.4B total"

- **Total earned (fits).** The MOST CASH EARNED board (income, offline, sells, rewards; not Robux cash). The bot reaches $1.4B at
  63 min with the gifts, 93 min without, 51 min with 2x Cash. 90 minutes for a person is a quick but ordinary pace.
- **Income rate (does not fit 1.5 h).** $1.4B an hour = $390K/s: the bot reaches it at about 32 min (a person about 45 min - 1 h 35).
  $1.4B a minute = $23M/s: the bot only at 2.5 to 3 h (zone 6 Mythics, levelled, after rebirths). $1.4B a second never.

### 2.4 Which multipliers stack

| Factor | Size | Effect on the curve |
|---|---|---|
| Zone income step | about x8.5 per zone (z6_t6 $3M/s) | the main one: total earned is set by the best zone held |
| Boss level | x1 -> x5.75 (L20), cost 30 x base x 1.3^(L-1) | a level pays back in 120 x 1.3^(L-1) s: L2 in 2 min, L10 in 21 min |
| Spots | 10, +1 per rebirth to 15, +2 pass | |
| Cash Boost track | up to x1.5 | |
| Rebirth | income x(1 + 0.5n), bag Power x(1 + n) | the second climb is about 30% faster than the first |
| Free 2x Power | about 56 min in hour 1 (tutorial 10, group 30, gifts 5 + 10), + daily day 3 15 min | $1.4B at 63 vs 93 min |
| Free 2x Cash | 15 min in hour 1 (gifts 15 min and 60 min), + daily day 5 | small |
| 2x Cash pass | x2 income | $1.4B at 51 min |
| 2x Power pass | x2 bag Power | $1.4B at 54 min |
| Titan (not modelled) | x5 income on one boss | one Titan of zone 5-6 is worth hours of a Common |
| Offline (not modelled) | 2 h of income per pad (up to 8 h with Vault, +4 h pet) | a returning player's first collect |
| Sells | 20 x the boss's income | about 5-10% of total earned in the model |

## 3. The proposal

Principles: slow the whole curve a little; keep the first minutes and the tutorial exactly as they are (zone 1, the first four
Strength levels, the first boss level); slow both cash and Power; keep every decision the manager made this week. Not a new system,
only numbers. Option sizes were compared in the model (12 variants); this set gives about +20% on cash milestones for the lowest number
of changed values.

### 3.1 Exact Config changes (made)

| File | Key | Old | New |
|---|---|---|---|
| `Config/Zones.lua` | `INCOME` z2_t1..t6 | 10, 20, 40, 80, 200, 600 | **9, 18, 36, 72, 180, 540** (x0.9) |
| `Config/Zones.lua` | `INCOME` z3_t1..t6 | 85, 170, 340, 680, 1700, 5000 | **68, 140, 270, 540, 1400, 4000** (x0.8) |
| `Config/Zones.lua` | `INCOME` z4_t1..t6 | 720, 1450, 2900, 5800, 14500, 43000 | **540, 1100, 2200, 4400, 11000, 32000** (x0.75) |
| `Config/Zones.lua` | `INCOME` z5_t1..t6 | 6300, 12500, 25000, 50000, 125000, 375000 | **4400, 8800, 18000, 35000, 88000, 260000** (x0.7) |
| `Config/Zones.lua` | `INCOME` z6_t1..t6 | 50000, 100000, 200000, 400000, 1e6, 3e6 | **30000, 60000, 120000, 240000, 600000, 1.8e6** (x0.6) |
| `Config/Zones.lua` | `INCOME` z1_*, z1_t0, sp_champ | 1 .. 60, 0.5, 8 | unchanged |
| `Config/Upgrades.lua` | `COST_GROWTH` | 1.3 | **1.33** |
| `Config/Bag.lua` | `STRENGTH_COST[6..35]` | 3200, 5800, 10000, 19000, 34000, 61000, 110000, 200000, 360000, 640000, 1.2e6, 2.1e6, 3.7e6, 6.7e6, 12e6, 22e6, 39e6, 71e6, 130e6, 230e6, 410e6, 740e6, 1.3e9, 2.4e9, 4.3e9, 7.8e9, 14e9, 25e9, 46e9, 82e9 | **4900, 8700, 16000, 28000, 51000, 92000, 170000, 300000, 540000, 960000, 1.7e6, 3.1e6, 5.6e6, 10e6, 18e6, 33e6, 59e6, 110e6, 190e6, 340e6, 620e6, 1.1e9, 2.0e9, 3.6e9, 6.5e9, 12e9, 21e9, 38e9, 68e9, 120e9** (rule: 2,700 x 1.8^(L-5), two figures; total 273.59B, was 184.47B) |
| `Config/Bag.lua` | `STRENGTH_COST[1..5]` | 0, 150, 400, 900, 1800 | unchanged |
| `Config/Training.lua` | `TRACKS.mult.COST` | 4000, 10000, 27000, 70000, 180000, 480000, 1.2e6, 3.2e6, 8.4e6, 22e6, 56e6, 150e6, 380e6, 990e6, 2.6e9, 6.7e9, 17e9, 45e9, 120e9, 310e9 | **6000, 15000, 40000, 100000, 270000, 720000, 1.8e6, 4.8e6, 13e6, 33e6, 84e6, 220e6, 570e6, 1.5e9, 3.9e9, 10e9, 26e9, 68e9, 180e9, 460e9** (total 750.3B) |
| `Config/Training.lua` | `TRACKS.cash.COST` | 10000, 50000, 250000, 1.2e6, 6.2e6, 31e6, 160e6, 780e6, 3.9e9, 20e9 | **15000, 75000, 380000, 1.8e6, 9.3e6, 46e6, 240e6, 1.2e9, 5.8e9, 30e9** (total 37.3B) |
| `Config/Tutorial.lua` | `PAD_WELCOME_CASH` | 25 | **200** (section 6) |

Boss level costs at base 1 (Chomp Frog), 1.33: L1->2 $30, then $40, $53, $71, $94 (L5), $391 (L10), $1,626 (L15), $5,087 (L19);
1 -> 20 totals 20,413 x base (was 14,519). With the lower zone base the dollar price of a zone 6 level barely moves, but each level adds
40% less income, so a level pays back in 120 x 1.33^(L-1) s instead of 120 x 1.3^(L-1) at a higher rate: slower to level up.

**Not changed, on purpose:** `Income.LEVEL_MULT` (0.25 a level: would cut every levelled boss again), `Rebirth.INCOME_STEP` / `BAG_MULT_STEP`
(would cut every rebirthed player), `Bag.STRENGTH_VALUE` 1.35 (would make every owned Strength level punch weaker), Punch Speed, Run
Speed, Carry Speed, Steady Hands, Hearts and Pad Vault costs (movement the manager just tuned and liked; the rest barely moves the
curve), the free gifts' boosts and minutes, Titan x5, pass effects.

### 3.2 The new curve (model, medians)

Total cash earned:

| Player | | 15 min | 30 min | 60 min | 90 min | 180 min |
|---|---|---|---|---|---|---|
| Free gifts, no passes | today | $1.15M | $77.6M | $764M | $6.71B | $52.4B |
| | PACE-3 | $936K | $43.7M | $212M | $5.08B | $29.0B |
| No gifts, no passes | today | $276K | $10.2M | $208M | $968M | $35.5B |
| | PACE-3 | $245K | $5.74M | $190M | $301M | $17.3B |
| Gifts + 2x Cash | today | $5.12M | $141M | $4.43B | $16.5B | $180B |
| | PACE-3 | $3.46M | $133M | $2.94B | $10.5B | $99.9B |
| Gifts + both passes | today | $13.3M | $120M | $4.37B | $27.3B | $220B |
| | PACE-3 | $7.4M | $102M | $2.59B | $19.5B | $125B |

Times to milestones:

| Milestone | Free gifts, no passes | No gifts | 2x Cash | Both passes |
|---|---|---|---|---|
| $100M earned | 32:00 -> 35:24 | 43:30 -> 48:49 | 22:18 -> 26:11 | 19:14 -> 20:36 |
| $1.4B earned | 63:01 -> **74:07** (+18%) | 92:46 -> 105:58 | 50:45 -> 58:04 | 41:58 -> 46:15 |
| $10B earned | 115:25 -> 139:35 (+21%) | 147:27 -> 169:58 | (noisy) | 66:09 -> 80:07 |
| 1M Power (first rebirth) | 31:47 -> **35:30** (+12%) | 48:44 -> 54:58 | 23:41 -> 27:34 | 19:08 -> 20:33 |
| First zone 5 / zone 6 boss | 23:00 / 58:49 -> 25:11 / 68:07 | 37:09 / 86:36 -> 40:33 / 96:02 | | |

**Target per checkpoint** (what a 90-minute player should have, this is the bar for the live check, section 8): a free player who
plays like the wife (x1.4 of the bot) should be at **about $0.3-0.5B earned at 1 h 30** (today $1.4B) and reach $1.4B at **about
1 h 45**; a typical phone player (x2-3 of the bot) at about $30M-$200M at 1 h 30. First rebirth for a free player: model 36 min,
a person about 50 min - 1 h 45 (today 45 min - 1 h 35).

### 3.3 Rebirth table (unchanged thresholds), model times per step

| Rebirth | Needs | Step today | Step PACE-3 |
|---|---|---|---|
| 1 | 1M | 32 min | 36 min |
| 2 | 20M | 42 | 53 |
| 3 | 100M | 61 | 70 |
| 4 | 350M | 63 | 77 |
| 5 | 900M | 74 | 87 |
| 6 | 2B | 87 | 107 |
| 7 | 4B | 94 | 123 |
| 8 | 7.5B | 116 | 140 |
| 9 | 13B | 141 | 171 |
| 10 | 22B | 184 (all ten: 14.9 h) | over 95 (beyond the 16 h run) |

Still "progressively harder" (each step longer than the one before). This bot plays one continuous session with day-1 gifts; PACE-2's
own table (pure play from a reset) is a different measure and both are paper.

### 3.4 Upgrade cost tables and the new max levels

New top prices: Strength 35 $120B (was $82B), total to max 273.6B; Strength Multiplier level 21 $460B (total 750B); Cash Boost level 11
$30B (total 37.3B); boss level 19 -> 20 = 30 x base x 1.33^18 = 5,087 x base (was 3,374 x base). The LVL-1 maxes are unchanged. Nobody
reaches the Multiplier's or Cash Boost's top before many hours, as before.

### 3.5 Pass value

2x Cash, 2x Power and the pets still double what they doubled: the share of time a pass saves is the same or a little larger (a free
player stretches +12-21%, a payer +7-15%, because the doubling carries them over the same costs faster). Prices are the manager's and are
untouched. The cash packs (`Shop.PACKS`) pay minutes of the player's income: the same in time, fewer dollars, since income is lower.
The starter pack's $5,000 and its zone 1 Epic are unchanged (zone 1).

### 3.6 Offline earnings

Pads fill at the boss's income up to the pad cap (2 h; Pad Vault up to 8 h; Vault Hamster +4 h), and the cap is unchanged, so offline
earnings fall exactly with income: zone 2 -10% ... zone 6 -40%. Example: 10 zone 6 Mythics at level 1 for 2 h: $216B today, $130B with
PACE-3. A player who left before the change and returns after it is paid at the new rate for the whole time away (the pad is settled
when it is read, from Config). Offline earnings still ignore timed boosts.

## 4. What a live player will feel (for the manager)

Nothing owned is taken away: cash on hand, Power, levels, every boss, rebirths, passes and pets stay. But:

| Change | Who | How it feels |
|---|---|---|
| Boss income -10% (zone 2) ... -40% (zone 6), at once | everyone with bosses above zone 1 | "my bosses earn less": the HUD income number drops on the first join after the publish |
| Sell value (20 x income) | same | a boss sells for 10-40% less |
| Titans (x5 of the row) and Champ Roo (tier 4 of the best zone) | owners | same percentage |
| Offline earnings | anyone away across the publish | the time away is paid at the new rate |
| Cash packs bought with Robux | buyers | same minutes of income, fewer dollars than yesterday's pack |
| Next Strength level (from 6), Multiplier, Cash Boost (x1.5), boss levels 3+ | everyone | "my next upgrade costs more" |
| Weekly MOST CASH EARNED board | this week's board | players who earned before the publish had the faster rates; it resets Monday (UTC) |

The biggest single item is a zone 6 Mythic at level 20: $17.25M/s today, $10.35M/s after. A gentler version that keeps owned bosses
whole would need code (an income scale only for bosses caught after the change, a saved field); it is not proposed (no save change).
If the manager wants no felt loss at all, the alternative is to leave `Zones.INCOME` alone and take the slowdown only from costs
(about half the effect: $1.4B at about 69 min instead of 74).

## 5. Risks

1. **Felt loss** (section 4). The manager decides whether to say a line in the update note ("the economy was rebalanced").
2. **Payers slow less than free players.** Doubling passes carry over the same costs; the gap between paid and free grows a little. Within
   the fairness line (paid advantages allowed).
3. **First rebirth +12% (model 32 -> 36 min)** right after the manager made it shorter on purpose (PACE-2, 10M -> 1M). It stays far
   below the old 65 min. If it should not move at all, `Rebirth.REQUIRED[1]` could go to 0.8M; not done (the manager's number).
4. **Paper only.** The bot is greedy and perfect; Titans and offline earnings are out of it. The live check (section 8) decides.
5. **Checks fail until updated** (section 7): any agent that syncs `src/` now sees Bag, Upgrades and ContractM5 checks fail on the old
   expectations. That is expected, not a regression.
6. **Old servers.** Nothing in the save changes, so an old server reading a new save is fine; it just pays the old rates until restarted.

## 6. Tutorial affordability

The steps (`Config.Tutorial.STEPS`, T = the row's index): T9 `place` (the first boss pad gets `PAD_WELCOME_CASH`, once per account),
T10 `collect` (walk over the pad), **T11 `bossUpgrade`** (target `placedBoss>bossPanel.upgrade`; done when a placed boss is level 2+),
**T12 `upgradesScreen`** (target `tile.upgrades>upgrades.strength`, the Punch Strength row; done when the screen is opened and closed or
after 8 s), T13 Pets / Rebirth tiles (no purchase), T14 claim ($100 + 10 min 2x Power). A new account starts with $0 cash; the bag gives
Power, not cash, so the only cash before T11 is the first pad.

Cash at each step, by the boss the player caught (T5 completes on a fight with ANY boss; the target is the Bag Brute, the fallbacks
Chomp Frog and any free zone 1 boss). Pad income during the walk from spot to pad: a few seconds.

| First boss (income) | Level 2 cost (T11) | Cash at T11 today ($25 + a few s) | T11 today | Cash at T12 today | Strength L2 $150 today | Cash at T11 / T12 with $200 | T11 / T12 with $200 |
|---|---|---|---|---|---|---|---|
| Bag Brute z1_t0 ($0.5/s) | $15 | about $26-28 | yes | about $11-13 | **no** | $201-203 / $186-188 | yes / yes |
| Chomp Frog z1_t1 ($1/s) | $30 | about $27-29 | **no** (needs 5 s of pad income first) | - | **no** | $202-204 / $172-174 | yes / yes |
| z1_t2 ($2/s, Power 40: rare at T5) | $60 | about $29-33 | **no** (17 s) | - | no | $204 / $144 | yes / Speed $100 yes, Strength no |
| z1_t3 ($4/s, Power 65: very rare) | $120 | about $33-41 | no (24 s) | - | no | $208 / $88 | yes / no |

**So today:** a Chomp Frog catch points at a boss upgrade the player usually cannot afford (the 3 quitters at T11 fit this), and T12
always points at a Strength row ($150) the player cannot afford ($11-13 left). PACE-3's other changes do not touch any of this (zone 1
income, the level 1 -> 2 cost and Strength 2..5 are unchanged).

**Change (made): `Config.Tutorial.PAD_WELCOME_CASH` 25 -> 200.** With the two bosses a tutorial player realistically catches (Bag Brute,
Chomp Frog), both T11 and T12 are affordable the moment each is pointed at, and $20-35 is left. T14's $100 then follows. Cost to the
economy: $175 once per account (Strength 2 about a minute earlier); nothing in the pacing moves. Players past T9 already got their $25
(`welcomePadCash` true) and get nothing more; a player mid-tutorial before T9 gets the $200. The analytics source `tutorial_pad_cash`
logs 200 per new account from the change date.

Optional hardening (code, NOT made: `Systems/Base` is being edited by another agent tonight): make the welcome cover any first boss,
`welcome = max(PAD_WELCOME_CASH, Upgrades.COST(income of the placed boss, 1) + Bag.STRENGTH_COST[2])`, in `Systems/Base` where it adds
`PAD_WELCOME_CASH` (around line 398). Only matters for the rare z1_t2+ catch.

Pattern applied: `vault/patterns/first-run-pays-for-the-first-upgrades.md` (unverified, candidate): the first run pays for the first
upgrades. The live funnel (SessionEnd at T11 and T12) is what verifies it.

## 7. Checks a scripter must run and update

Update the expectations (they assert the old numbers):
| File | Line(s) | Now | Change to |
|---|---|---|---|
| `studio/checks/Bag.lua` | 49 | L6 3,200, L15 640,000, L30 4.3B, L31 7.8B, L35 82B, total 184,469,146,250 | L6 4,900, L15 960,000, L30 6.5B, L31 12B, L35 120B, total 273,592,573,850 (L2 150, L5 1,800 unchanged) |
| `studio/checks/Bag.lua` | 52-56 | rule `1800 * 1.8 ^ (lv - 5)` | `2700 * 1.8 ^ (lv - 5)` (lv 6..35), label to match |
| `studio/checks/Upgrades.lua` | 41 (rows) | costs 30, 39, 50.7, 85.7, 318, 1181, 3374 | 30, 39.9, 53.07, 93.87, 391.4, 1625.6, 5087 (exact 30 x 1.33^(L-1)); label "30 .. 5,087" |
| `studio/checks/Upgrades.lua` | 51-53 | `1.3 ^`, total 14,519; Chomp $30, $39, $51 | `Config.Upgrades.COST_GROWTH ^`, total 20,411 (rounded sum 20,413, within 10); Chomp $30, $40, $53 |
| `studio/checks/ContractM5.lua` | 146-148 | "pad $25", `T.PAD_WELCOME_CASH == 25` | "pad $200", `== 200` |
| `studio/checks/Curves.lua` | 66-68, 121-122, 228 | the old INCOME rows, mult / cash cost lists, literal `1.3 ^` | the new values (section 3.1); `1.33` or Config; then re-baseline its time bands from a fresh run (slower is the intent, not a bug) |
| `studio/checks/Tutorial.lua` | 309, 312 (labels only) | "$25" | "$200" (the code reads `PAD_WELCOME_CASH`) |
| `tools/m5_design_numbers.py` | `E_SCOST`, `M5_INCT`, `E_UP['mult']`, `E_UP['cash']`; `tools/ptr_econ.py` `at_base` literal `1.3` | old | the new values (keeps the paper model honest) |

Run (they read Config; expect pass, look at the printed numbers): `Base`, `Events` (Titan x5 of the new row), `Rewards` (daily cash =
minutes of income, the special's tier-4 row), `HudViews` (the arrow's first upgrade = COST(z1_t1) = $30, unchanged), `ContractM6` (C11:
special = z1_t4 row, unchanged), `Tutorial` (phases d-e: T9 pad >= $200, T11 and T12 with a Bag Brute; add: at T12 `cash >=
STRENGTH_COST[2]`), `Playthrough` (3i), `Levels`, `ScreensUp` (prices read from Config), `Robux` / shop (cash pack amounts), the save
checks (no schema change: v7 loads), `Curves` after its update.

Studio play-mode measurements to report against this sheet (game-designer or scripter, holding `studio`):
1. A wiped profile through the tutorial with the Bag Brute and again with Chomp Frog: cash at T11 and T12 (expect about $201 / $186 and
   $202 / $172), and that the Strength row's BUY is enabled when T12 points at it.
2. Income/s with the `PassOwned` hook off for one placed boss of each zone at level 1: z2_t1 $9, z3_t1 $68, z4_t1 $540, z5_t1 $4,400,
   z6_t1 $30,000, z6_t6 $1.8M.
3. Boss panel next-level cost for z6_t1 at level 1, 2, 10: $900,000, $1,197,000, about $11.7M (30 x 30,000 x 1.33^(L-1)).
4. A sell of a placed z6_t1 at level 1: $600,000.
5. Offline: `ClockOffset` 2 h on a z5_t1 pad: $31.68M.

## 8. What only live data settles

- The live MOST CASH EARNED board after a week: the top non-payer's total per hour played (time board) should fall by about half
  against this week's.
- The first-rebirth funnel (`Rebirth: Eligible`, `FirstRebirth`) by played time: expect about +10-15%.
- Session length and day-1 retention: slower should not mean more quitting in the first 30 minutes (zone 1 and the first upgrades are
  unchanged). If they drop, revert `Zones.INCOME` first (one table) and keep the cost changes.
- Tutorial SessionEnd at T11 and T12 should fall to about zero.

Questions for the manager's playtest (feel, which agents cannot judge): does the first 15 minutes feel the same? Does the climb to zone
5 and 6 feel like work or like a wall? Does the income drop on existing bosses feel like a loss worth explaining in the update note?
