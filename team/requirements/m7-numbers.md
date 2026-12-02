# M7 numbers: the spec re-checked against today's economy (W0-GD)

Game-designer (opus), 2026-12-02. For scripter A (giant, Boss Hours, Titan Hours), scripter B (meter, `SPECIAL_LEVEL_CAP`), scripter C
(zone goals, Underdog, pet prompts), the P2 owners (zone 7, red panda), the tech-lead (Config stubs) and whoever re-baselines
`studio/checks/Curves.lua`. Source: `roadmap/m7-spec.md` (written 2026-11-30), re-read against Config as it is today, after PACE-2
(first rebirth 1M, `first-rebirth-pacing.md`), LVL-1 (new maximums: Strength 35, Speed 12, walk 36, Hearts 5, Vault 7), PACE-3
(the slower economy, `pace-3-slower-economy.md`), REL-FIGHT-1 (over-powered fights deal less damage), REL-BOSS-1/2/3 (bosses first
come first served, Titan exempt, respawn 3 s) and the Auto Collect pass.

**Status: paper.** Nothing ran in Studio. The model is the PACE-3 bot extended for M7 (section 4); a real player is slower than the bot
(PACE-3 measured x1.4 for a fast player), so read times as relative, not absolute. Where this file and the spec differ, this file wins
for numbers; the spec still holds every rule this file does not touch. Config keys are the R0-2 stubs (`m7-contract.md` section 3).

Legend: **OK** = confirmed as the spec / stub has it. **CHANGED** = corrected here (old -> new, and why). **ASK** = the manager's
call; the build uses the default and the question is in `manager-todo.md` (Q-M7-GD-n).

---

## 1. Part one: every number

### 1.1 The giant (`Config.Giant`, `Config.Specials`)

| Number | Value | Status | Note |
|---|---|---|---|
| Power | `max(40, 1.5 x player Power)`, read once at fight start | OK | The manager accepted "1.5 x the fighter's own, floor 40" with the idea. The floor only bites under Power 27, which a player passes within a minute or two of finishing the tutorial (model: Power ~1,800 at minute 5) |
| Band | always `hard` | OK | |
| Damage cut (REL-FIGHT-1, `Fight.overPowerMult`) | read at **r = 1.5** for every giant fight: x0.363 | **CHANGED** (new rule; the spec predates REL-FIGHT-1 being applied to it) | Read at the real ratio, the floor turns into a wall: at Power 12 the real ratio is 3.3, the cut x0.05, the fight 186 s for a skilled player (clock 30). Read at 1.5 it is 25 s skilled. For Power 27 and up nothing changes |
| Fight length (paper, `tools/m5_design_numbers.py` fight model with the cut) | skilled 12 s / 6 releases at Speed 1, 6.5 s at Speed 12; middling 26 s at Speed 1, 17 s at Speed 12 | info | Inside the 30 s clock. A middling player who taps through attacks also pays hearts in the hard band (Q1's rule), so wins will mostly come from players who time the counter. Losing costs nothing and retries are free for ten minutes |
| Clock | 30 s, the usual | OK | |
| One win per player per Boss Hour | saved `events.giant.window` | OK | |
| Shared like the Titan (REL-BOSS-2) | many fight at once, never captured, no `taken` | **CHANGED** (made explicit) | REL-BOSS-1 made every roamer exclusive after the spec was written. Without the Titan's exemption the first fighter would block everyone and the first winner would remove the giant for the server. `Roam.hold` not exclusive, `Roam.isTaken` false, never captured, for roamer `z1_giant`, exactly as REL-BOSS-2 does for kind `titan` |
| First win | the giant to the crate as a special, earns like an Epic (tier 4) of the best placed zone x `Specials.ROWS.sp_giant.incomeMult` 1.0, Champ Roo's level cap and price rule, kept through rebirth | **ASK** (Q-M7-GD-1) | The largest PACE-3 conflict in M7, see 4.3. Default: as accepted (the manager's words) |
| Stars, wins 2 to 5 | +25% of the giant's own income each (`STAR_STEP 0.25`, `STARS_MAX 4`, x2 at four) | OK | Same ask covers it |
| Win 6 and later | `power2x` +600 s under `Boosts.TIMED_CAP_S` 7,200 | OK | At most 10 minutes in each 60. Adds TIME to the same `power2x` the gifts and the meter use; they never multiply each other |
| Sold and won again | comes back with its stars, in place of that win's star or boost | OK (proposal kept) | Sale value 20 s of income, once an hour at most |
| `LOOP_POINTS` | 6 | set | Waypoints of the fixed loop in the far half (along 110 to 190); the scripter fits them to the room's keep-outs |
| `WALK_SPEED` | 3 studs/s | set | The Titan's row |
| `ROOM_HEIGHT` | 28 studs | set | Twice a Mythic (every tier 6 is 14 in `Skins/brickbrawl/Models`); the animator and the triangle budget may lower it, never below 21 (1.5 x Mythic, so it still reads as the biggest thing in the game) |
| `SPOT_HEIGHT` | 9 studs | set | Champ Roo's |
| `LEAVE_S` | 2.5 s | set | Matches `ARRIVE_S` |

### 1.2 Boss Hours (`Config.Events.BOSS_HOURS`)

| Number | Value | Status |
|---|---|---|
| `START_UNIX` 1796479200 | Saturday 2026-12-05 14:00:00 UTC (checked) | OK |
| `END_UNIX` 1797249600 | Monday 2026-12-14 12:00:00 UTC (checked); the card says "ends Sunday 13 December" | OK |
| Hours | (END - START) / 3600 = **214**, the last one starts 2026-12-14 11:00 UTC | OK |
| `EVERY_S` 3600, `LIVE_S` 600, `LATE_START_MIN_S` 30, `SOON_S` 60, `LEAVING_S` 60 | as spec 1.1 / 1.5 | OK |

### 1.3 Titan Hours and Rush Weekend (`Config.Events.GLOBAL.TITAN_HOUR`, `Config.Events.RUSH_WEEKEND`)

| Number | Value | Status | Note |
|---|---|---|---|
| `WINDOWS_UTC` | { 3600, 39600, 68400 } (01:00, 11:00, 19:00 UTC) | OK (proposal; the manager's audience decides) | |
| `LEN_S` | 3600 | OK | First knob if `BossCaptured kind=titan` per player per day more than triples after release: 3600 -> 1800 |
| `ROLL_CHANCE` 1/5, `MIN_GAP_S` 300 | | OK | The gap counts from the last Titan's SPAWN (`Systems/Events` `lastTitanAt`) and one Titan at a time: a cycle of about 5.5 min life + 5 min wait = **about 5.7 Titans an hour** in a window (1.5 to 2 in a normal hour) |
| Seam | `Systems/Events` `titanRule` still returns the normal rule (it predates the windows) | note | Scripter A fills it under CALENDAR |
| Titan value | EV at level 1 = **84 x the zone's Common** (60% Epic, 30% Legendary, 10% Mythic, x5): zone 6 $2.52M/s (was $4.2M before PACE-3), zone 5 $367K/s | OK | PACE-3 scaled it through `Zones.INCOME`; nothing to change |
| Rush Weekend | Saturday 00:00 to Monday 06:00 UTC (`START_WDAY` 7, `LEN_S` 54 h), a Rare Rush every 10 +/- 2 min | OK | During a rush the rushed zone's roll EV is x5.7 (zone 1) down to x1.9 (zone 6). Not in the model (weekends only, random zone). Watch item, section 6 |

### 1.4 The Server Huss Meter (`Config.Meter`)

| Number | Spec / stub | Now | Status | Why |
|---|---|---|---|---|
| `TARGET` by players present | 150, 280, 400, 510, 610, 700, 780, 850 | **300, 560, 800, 1020, 1220, 1400, 1560, 1700** | **CHANGED** (TEAM CALL M7-GD-2; Q-M7-GD-2 offers the way back) | The spec's fill times assumed Speed 10 (59 releases a minute); LVL-1 made Speed 12 (63 a minute) and the PACE-3 bot fills 150 in about 3 minutes. At the spec's numbers the meter adds **+70 minutes of 2x Power in a 3-hour session** (the free gifts give 56) and pulls rebirths 2 and 3 forward 12 to 13%: it alone undoes half of PACE-3's slowdown there (section 4.2). The manager asked on 2026-12-01 for "a little slower on everything" |
| `REWARD` | power2x 300 s | **power2x 180 s** | **CHANGED** (same call) | The strongest lever in the paper runs (section 4.2) |
| `REST_S` | 600 | 600 | OK | |
| `COUNT` three 2, two 1, one 1; `AUTO` 1 | | | OK | An idle Auto Punch owner fills a lone server in about 5 min at Speed 12 (300 / 63 a minute): with the new numbers that is 3 min of 2x in every ~15, +20% Power to an AFK player. Acceptable: it is a gift to everyone present |
| `NEAR_FRAC` 0.9, `PUBLISH_S` 1 | | | OK | |
| `TUBE_HEIGHT` | 0 | **16 studs** | set | Eight 2-stud bricks; sized in studs so it shrinks with distance (the manager's rule). The builder may change it for the hub's sight lines |
| Target can go down mid-fill, never up | | | OK | |

What a player sees with the new numbers (real-player pace, 15 to 30 counts a minute each, the spec's estimate updated for Speed 12):
solo 10 to 20 min to fill; 4 players 9 to 17 min; 8 players 7 to 14 min; then 10 min resting. 2x Power is up about 10 to 15% of
the time for a real player, at most about 23% for a server that fills as fast as the bot. The bot (section 4.2): 11 to 12 fills in
3 hours, +33 to 36 minutes of 2x Power.

### 1.5 Zone goals, TOO STRONG, Underdog (`Config.ZoneGoals`, `Config.Underdog`, `Config.Data.HISTORY.UNDERDOG_RATIO`)

| Number | Value | Status | Note |
|---|---|---|---|
| READY thresholds | each zone's Common Power, read from `Zones.POWER`: 250 · 2,500 · 25,000 · 250,000 · 2,500,000 · (zone 7) 25,000,000 | OK | Ratio 1.0 (fair band) at the threshold. Past the last live zone the chip shows `Rebirth.REQUIRED[rebirths + 1]` (now 1M, 20M, 100M ...: PACE-2) |
| `FIRST_GOAL_ZONE` 2, `ARROW_S` 60 | | OK | |
| TOO STRONG | spec: above 3x (`TOO_STRONG_BAND "impossible"`) | **CHANGED: above 2.5x** (TEAM CALL M7-GD-3) | REL-FIGHT-1's cut makes perfect play run out of clock from about 2.5x (its own measurement: r 2.5 at Speed 1, r 3 at Speed 10). Between 2.5x and 3x the old rule showed no warning on fights nobody without a damage pet can win. Key: replace `TOO_STRONG_BAND` with `TOO_STRONG_RATIO = 2.5` (the band colour of the ring is unchanged; only the words) |
| Underdog ratio | 2.0 (`UNDERDOG_RATIO`, one source) | OK | With the cut a 2.0x win needs Speed 6+ and timed counters (paper: 15 s skilled at Speed 12, 39 s at Speed 1): rare, which is what makes it a callout |
| `PLAYER_GAP_S` 300, `SERVER_GAP_S` 20 | | OK | |
| Not counted | the giant, the tutorial | OK | |

### 1.6 Pet prompts (`Config.PetPrompts`)

Every cap confirmed: 1 per session, 1 per UTC day, 3 days per tile, never in the first session, before the tutorial is done, in the
first 300 s of a session, during a fight, a carry or another prompt, if owned, if the pass id is a stand-in or the price did not load.
`fightLost`: out of hearts, boss under 40%, band fair / hard / veryHard, second such loss this session: OK (a heart loss, not a
timeout, so two more hearts really were the limit). `offlineCapped`: away longer than the cap by 1,800 s: OK. **OK, nothing changed.**

### 1.7 `SPECIAL_LEVEL_CAP`

`{ 3, 6, 9, 12, 15, 18, 20 }`: OK, with TEAM CALL M7-CT-3's timing (no flag; Live in the first publish after W1, before the first
possible Champ Roo, about 6 December; if that publish misses it, keep `{ 3, 6, 10, 13, 16, 20, 20 }`). The cap now matters more than the
spec thought: it is the giant's only brake on levels (section 4.3).

### 1.8 Day-7 rotation (part one: the rule)

`ROTATION { sp_champ, sp_scrap }`, `ROTATION_FLAG { sp_scrap = RED_PANDA }`, `FULL_STARS_ROW { boss, tier 4, level 1 }`: OK.
Week arithmetic `ROTATION[(daily.weeks mod #active) + 1]`: OK.

---

## 2. Part two: zone 7 and the red panda

### 2.1 Zone 7 tables (`Config.Zones.Z7`, inert until P2-W1)

| Table | Spec / stub | Now | Status |
|---|---|---|---|
| `POWER` | 25M, 40M, 65M, 100M, 150M, 225M (x10 over zone 6; `b` creatures share their tier) | same | OK |
| `INCOME` | 400K, 800K, 1.6M, 3.2M, 8M, 24M (x8 over zone 6 **before** PACE-3) | **200,000 · 400,000 · 800,000 · 1,600,000 · 4,000,000 · 12,000,000** (the four `b` rows the same as their tier) | **CHANGED** |
| `ROLL_ODDS[7]` | 26, 24, 22, 17, 8.5, 2.5 (100) | same | OK |
| `ZONE_MIX` 7 x 7 | every row checked: 100.000 each; zone 1 never shows a zone 7 visitor; zone 6 shows one 3% of the time | same | OK |
| Gate | `Zones.gateZ(7)` = 236 + 200 x 6 = 1436; room 1466 to 1636; `LANE_END_Z` 1636; Big Bag +200 | same | OK |
| `READY_POWER` | 25,000,000 | same | OK |

**Why the income changes.** PACE-3 cut zones 2 to 6 by x0.9 / 0.8 / 0.75 / 0.7 / 0.6, so the step between zones fell from about x8 to
x6.8 (zone 5 to 6: 4,400 -> 30,000). The spec's zone 7 is x8 over the OLD zone 6, which is x13 over today's: the first zone 7 Common
would pay as much as a level-17 zone 6 Mythic. Continuing PACE-3's trend (factor x0.5 at zone 7, the same x6.7 step as zones 5 to 6)
gives the row above; the tier shape (1, 2, 4, 8, 20, 60) is unchanged.
- First upgrade of a zone 7 Common: 30 x 200,000 = **$6,000,000** (spec: $12M). Level 1 -> 20 of a zone 7 Mythic: 20,411 x 12M = $245B.
- A zone 7 Titan: EV 84 x 200,000 = **$16.8M/s** at level 1; a Mythic zone 7 Titan **$60M/s** (spec: $120M/s).

### 2.2 Other part-two numbers

| Item | Status | Now |
|---|---|---|
| Hazard Big Stomp (`Hazards.STOMP` prints 3, 12 across, 8 along, warn 0.9, down 0.5, step 1.2) | OK | Staggered along the 30-stud throat, one print per slice: 24 of the 36-stud opening is always clear (`MIN_WAY` 3) |
| The Stampede's speeds | **CHANGED (numbers only; the rule stands)** | Base carrier today runs 36 and carries at 27 (LVL-1). Stampede `carryShare +0.25`, `walk x1.25` gives **45 studs/s** (spec said 30 from 18). Rocket Duck owner: 56. Highest (walk track 13 + duck): 75 x 1.25 = 94, clamped by `Boosts.KEYS.walk.max` **80**. Carry's checks and `Hazards.toleranceFor` must pass at **80** (spec said 37.5). Hub to zone 7's room middle is about 1,475 studs: 55 s at 27, 33 s with the pack |
| `specialPriceZone` clamp | OK | 1 to 7 |
| Spin | OK | Zone 7 not added (policy) |
| Spec 3.6, rebirth commentary | **CHANGED (text)** | Written for a 10M first rebirth. Today `Rebirth.REQUIRED` = 1M, 20M, 100M, 350M ... 22B and Power resets each rebirth: zone 7's Common (25M) is first in reach on the run toward rebirth 3 (100M), its Mythic (225M) between rebirth 3 and 4 (350M). Zone 7 is a live target for rebirths 2 to 4; later runs out-power it, as they out-power zone 6 today. A first-run player (rebirth at 1M) never sees zone 7 Power |
| "The longest track ends at $503B" | **CHANGED (text)** | Strength Multiplier is $750.3B total since PACE-3 |
| Red panda: earns like a Rare (tier 3) of the best zone; one pad every 45 s (`collectEveryS` 45) | OK, **ASK** about the role (Q-M7-GD-4) | The spec chose the runner because "nothing in the shop sells collecting". Since 2026-12-01 the Auto Collect pass (R$ 99) does: all pads every 10 s. Default: keep the runner (a free, smaller taste of what the pass does: the "basic version free, better one sold" pattern, `sell-speed-and-expression-keep-basics-free.md`, multi-source); for a pass owner it simply has nothing to fetch. Pace effect: none for an active player (pads hold 2 h) |

The part-two economy paper run (P2-W2) uses the corrected income row above.

---

## 3. Edge cases (spec 1.5), re-checked

| Case | Rule | Status |
|---|---|---|
| Leave or disconnect mid-fight | No win; the hour is not used up; rejoin within the ten minutes and fight again | OK |
| Two clients | Both draw from the server's synced clock: same seconds left within a second. Each has their own fight and their own "beaten" look; nobody's fight blocks another's (REL-BOSS-2 exemption, 1.1) | OK + made explicit |
| Server starts mid-hour | Giant shown only with more than `LATE_START_MIN_S` 30 s left, with the right time left; otherwise waits for the next hour | OK |
| Server starts after `END_UNIX` | Never shows the giant; the chip shows Titan Hours | OK |
| Rejoin, or hop servers, after a win in the same hour | Refused `wonThisHour`, read from the save (`events.giant.window`) | OK |
| The win's save write fails | Nothing granted and the hour not used (grant and mark are one mutate under claim Events) | OK |
| Rebirth | The giant is re-placed like Champ Roo; `specials` and `events` are in `Rebirth.KEPT` (checked). With PACE-2 the first rebirth comes at 1M (bot: 36 min), so most event players rebirth with the giant on the plot: right after, its income follows B = the best OTHER placed zone, so it drops to a zone 1 Epic until the player places bosses again. Its levels stay | OK + note |
| Hour ends during a fight | The fight finishes; a win counts for the hour it STARTED in (the Titan's rule); new fights refused `closed` | OK |
| The event ends during a fight (hour 213) | Same: finishes, counts | added |
| Fight the giant while carrying | Same rule as any fight: refused `carrying` at the carry limit (1 without CARRY_STACK); under the limit it starts. The win puts nothing on the head (it goes to the crate) | added |
| Crate or plot full | The giant waits in the crate like any delivery | OK |
| A Titan, a Titan Hour or a Rare Rush at the same time | All run. Titan Hours start on the hour like Boss Hours (01:00, 11:00, 19:00): the chip shows the giant first (priority giant, titanHour, rushWeekend) | OK |
| A player still in the tutorial | Refused `tutorial` ("Beat your first boss first.") | OK |
| Clock tests | Studio hook `CalendarOffset` moves the server clock for every rule above; the giant's check walks a whole hour by hook | note |

Meter edge cases (spec 5): OK as written. The reward is the new 180 s.

---

## 4. The paper re-run: what M7 adds against PACE-3

### 4.1 The model

The PACE-3 bot (`pace3.py`, `ptr_econ.p_run` + greedy rebirths, the day-1 gifts, total earned = income + sells + reward cash) with
PACE-3's Config, `RESPAWN_S` 3, 31 seeds, medians, one continuous 3-hour session from a new account, start time of day random. Added:
- **Titans**, built behaviour (1/15 a minute after a 15 min gap, sure at 40, life 5 min, tier 60/30/10 of the highest zone beaten,
  Power x2, income x5), fought only when winnable, as any trip. PACE-3 left them out; they are live today, so they are in the
  baseline here.
- **Titan Hours**: 1/5 a minute, 5 min gap, inside the three windows.
- **The meter**: the bot's own paid releases at the bag (Perfect 2, else 1, share of Perfects from the model's 6.7 Power a burst)
  plus each other player at the bot's average (half the time at the bag); target by player count; reward added to `power2x`.
- **The giant**: every Boss Hour the bot walks to zone 1, fights (1.5x, hard, cut at 1.5) and always wins (upper bound). Win 1: the
  special, Epic of B, upgraded by the bot's usual rule (pays back within 10 min) up to the zone cap, kept through rebirth. Wins 2-5:
  stars. Win 6+: 10 min of 2x Power.
- **The carry stack** (2 from rebirth 1, 3 from rebirth 2): after the first win of a trip the bot adds the best other boss of the same
  zone if it raises the trip's cash per second (one more fight plus 45 studs of walking).

Paths: the model is in the session scratchpad (`m7/m7econ.py`, `m7/final7.py`), not in the repo (no code in this task).

### 4.2 Results (free player, gifts on, no passes)

Baseline A = PACE-3 as built plus today's Titans. PACE-3's own slowdown, for scale: $1.4B 63 -> 74 min (+18%), $10B +21%, rebirths 1
to 9 +22%.

| Run | $1.4B earned | $10B earned | Rebirth 1 / 2 / 3 | 2x Power min in 3 h | vs A |
|---|---|---|---|---|---|
| A. Baseline (no M7) | 75:01 | 138:43 | 36:21 / 89:54 / 157:00 | 56 (the gifts) | |
| B. + Titan Hours | 74:17 | 137:57 | 35:49 / 89:36 / 156:29 | 56 | -1% |
| Meter, **spec numbers**, solo | 72:02 | 128:40 | 36:29 / 78:54 / 138:54 | 125 | -4% / -7% / reb 2-3 **-12%** |
| C. Meter, **corrected**, solo / 4 / 8 players | 72:08 | 134:08 / 133:06 / 132:50 | 36:21 / 84:01 / 148:38 (4 p) | 89 to 92 | -4% / -4% / reb 2-3 -6% |
| D. Carry stack only | 73:45 | 137:22 | 36:21 / 89:24 / 156:47 | 56 | -1 to -2% |
| E. **After the event**: Titan Hours + corrected meter (4 p) | 70:55 | 132:02 | 35:49 / 83:51 / 147:11 | 91 | -5% / -5% / -7% |
| F. E + carry stack | 69:32 | 129:12 | 35:49 / 82:56 / 146:14 | 90 | **-7%** |
| G. **Event week**: F + the giant **as accepted** | **60:01** | **99:14** | 32:31 / 66:32 / 115:41 | 92 | **-20% / -28% / -26%** |
| H. F + giant, Epic, **no level-ups** (stars only) | 62:44 | 114:09 | 33:50 / 72:24 / 129:25 | 92 | -16% / -18% |
| I. F + giant, **Rare**, no level-ups | 66:27 | 121:39 | 34:20 / 76:29 / 135:09 | 91 | -11% / -12% |
| J. Event week, spec meter, giant as accepted | 60:01 | 95:49 | 32:31 / 66:32 / 108:56 | 126 | -20% / -31% |

What each piece adds per hour, in plain terms:
- **Titan Hours: almost nothing to a new player** (-1%). A Titan's zone is the highest any present player has beaten and its Power is
  x2 of a tier 4 to 6 creature, so most Titans are out of a climbing player's reach. Its value goes to strong players. Watch, don't cut.
- **The meter at the spec's numbers: +70 min of 2x Power per 3 h**, more than the free gifts (56). Corrected: +35. Power per hour at the
  bag rises about 19% on average (corrected), about 39% (spec).
- **The carry stack: 43 -> 69 bosses captured per hour** after the first rebirth (+60% captures), but only -1 to -2% on the milestones:
  income is set by the best boss held, not by how many are caught.
- **The giant as accepted: 30 to 90% of a new player's whole income in the first 90 minutes** (six seeds traced), levelled to 7 within
  the first hour. It is a free Epic of the player's best zone that the player can level from the first hour (Champ Roo arrives on day
  7), and its levels survive every rebirth.

### 4.3 Does M7 undo PACE-3?

- **After the event, with this file's corrections: no.** Titan Hours, the corrected meter and the carry stack together give back about
  7% of the 18 to 22% PACE-3 took, so about two thirds of the slowdown stays. With the spec's meter it would give back about 10% on cash
  and 13 to 15% on rebirths 2 and 3: half of it. That is why the meter numbers changed (1.4).
- **During the event, with the giant as accepted: yes, fully.** $1.4B comes at 60 min (PACE-3: 74, before PACE-3: 63); $10B at 99 min
  (before PACE-3: 115). The giant also stays after the event for everyone who won it, so the effect does not end on 14 December.
  This is the manager's accepted design meeting the manager's later "a little slower on everything"; two of the manager's own
  instructions pull against each other, so it is a question, not a team call: **Q-M7-GD-1**. Options, each one value in Config:
  (a) as accepted (the default the build uses); (b) no level-ups for the giant, the stars are its growth (H: -16%); (c) earns like a
  Rare, no level-ups (I: -11%); (d) earns like a Rare, levels as Roo (-18%, measured on A alone, without the meter and stack). The GIANT flag is off on Live until its release, so the
  answer can land any time before Saturday 14:00 UTC.
- Rush Weekend is not in the model. During a rush the player's zone is the rushed one about a quarter of the time; expect a few percent on
  weekends only.

---

## 5. Curves/m5 re-baseline (for the scripter: `studio/checks/Curves.lua`, `M5_ECON`)

The gate item "income at 120 min 16.6M/s vs band from 18.3M" is PACE-3 working, not a fault: the bands were cut from the pre-PACE-3
paper run. New bands come from a Python mirror of the check's own port (`econRun` in `Curves.lua`, line for line: its 30-level
Strength and 10-level Speed lists, its track lists, walk from Config, no fight-length ratio, `RESPAWN_S` 3, welcome $25 as the port has
it, Config's PACE-3 income and `COST_GROWTH` 1.33). It reproduces the Studio result: median income at 120 min **$16,675,000/s**
(Studio run: 16.6M). The tool itself re-run with the PACE-3 values (`tools/m5_design_numbers.py` section 7, "M5 TUNED", income,
costs and 1.33 patched in a copy) agrees: median $16.7M (respawn 6) and $17.7M (respawn 3). 30 seeds, `{ p10, p50, p90 }`; the
check's band stays `[p10 x 0.8, p90 x 1.25]`.

```lua
milestones = {
	FirstBossPlaced = { 24, 28, 33 },
	Zone2BossPlaced = { 115, 133, 220 },
	Zone3BossPlaced = { 388, 429, 543 },
	Zone4BossPlaced = { 1043, 1142, 1252 },
	Zone5BossPlaced = { 2121, 2193, 2315 },
	Zone6BossPlaced = { 3335, 3571, 3766 },
},
income = {
	[300] = { 53, 72, 134 },
	[900] = { 1798, 2688, 3846 },
	[1800] = { 19579, 30187, 43010 },
	[3600] = { 583050, 824200, 1309750 },
	[7200] = { 11410000, 16675000, 27187500 }, -- band [9,128,000, 33,984,375]
},
power = {
	[300] = { 1518, 1795, 2078 },
	[900] = { 12507, 13787, 18269 },
	[1800] = { 89953, 109191, 133506 },
	[3600] = { 1786774, 2168552, 2613434 },
	[7200] = { 61288075, 71099438, 89702673 },
},
powerToZone = { Power2 = { 73, 80, 98 }, Power3 = { 333, 361, 388 }, Power4 = { 1070, 1153, 1220 },
	Power5 = { 2137, 2227, 2353 }, Power6 = { 3571, 3729, 3913 } },
m4 = { -- the same port with M4 as built (it shares the PACE-3 cost lists), medians
	milestones = { FirstBossPlaced = 31, Zone2BossPlaced = 178, Zone3BossPlaced = 612, Zone4BossPlaced = 1300,
		Zone5BossPlaced = 2249, Zone6BossPlaced = 3532 },
	income = { [300] = 80, [900] = 1960, [1800] = 27082, [3600] = 1046500, [7200] = 24766000 },
},
```

The floor rules still pass on paper: milestones by minute 30 at or under M4 x 1.10 (first boss 28 vs 31, zone 2 133 vs 178, zone 3 429
vs 612); income at 15 and 30 min at or over M4 x 0.85 (2,688 vs 1,666; 30,187 vs 23,020). Minute 5 NOTE: 72 vs 80 (ratio 0.90).
If the scripter makes the port grant `Config.Tutorial.PAD_WELCOME_CASH` ($200) instead of the literal 25, the medians move inside the
bands (income at 120 min 17.8M; first boss 28 s): the table above still applies.

---

## 6. Watch after release (what only live data settles)

1. **The giant's share of income** for players who won it: `BossCaptured`-style data does not show it; the M6 watch (specials above 40%
   of income at day 28 is a finding) now applies from day 1 of the event. The paper says 30 to 90% in the first 90 minutes if Q-M7-GD-1
   stays (a).
2. **Meter fill time by server size** (`MeterFilled` value = seconds, field players): the corrected numbers expect 7 to 20 minutes. If
   real fills take over 25 minutes in full servers, lower `TARGET` before touching the reward.
3. **Titans per player per day** (`BossCaptured kind=titan`): the knob is `TITAN_HOUR.LEN_S`.
4. **First-rebirth and rebirth-2 funnel by played time**, before and after part one: PACE-3 expected first rebirth +10-15%; M7 should not
   take more than about 5% of it back after the event.
5. Weekend income vs weekday (Rush Weekend).

## 7. Patterns applied

`sources-sinks-and-expected-value.md` (docs): every reward re-priced against today's income, EV for Titans and rushes.
`earn-the-return-without-manufactured-loss.md` (multi-source, caution): the giant's question is framed as pace, not as taking anything
away. `sell-speed-and-expression-keep-basics-free.md` (multi-source): the red panda's runner beside the Auto Collect pass.
`first-run-pays-for-the-first-upgrades.md` (unverified, candidate): unchanged by M7 (zone 1 and the tutorial are untouched).
**Unverified, said out loud:** the meter's target curve and reward size, the Titan Hour value for new players, the stack's effect on
shared zones. Only live numbers settle them.
