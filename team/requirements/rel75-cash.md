# REL75-CASH: cash earning 1.5x harder (game-designer, opus, 2026-12-03)

The manager (2026-12-03), to ship with the M7.5 release on Friday 2026-12-04 9:00 AM Pacific: "the game is too easy. people aren't
encouraged to spend money. I think because cash is earned too easily. what if we made cash earning 1.5x harder than what it is now.
just to slow stuff down a tad."

**TEAM CALL REL75-CASH-1 (the main session's reading, kept):** every way a player EARNS cash by playing pays 1/1.5 (x0.6667) of what it
pays today; prices are unchanged; cash a player already holds is unchanged; what Robux buys is not made worse.
**Refinements, each its own TEAM CALL below:** reward floors stay (REL75-CASH-2), bought bosses scale like every boss (REL75-CASH-3),
cash packs keep today's dollars (REL75-CASH-4).

Status: spec only. Nothing edited in `src/`, nothing ran in Studio. The numbers in section 4 are the paper model (a scratch copy of
`tools/ptr_econ.py` brought to today's Config, 21 seeds, medians), not live data.

## 0. The mechanism in three lines

1. One new value, `Config.Income.EARN_SCALE = 1 / 1.5`, in `src/ReplicatedStorage/Shared/Config/Income.lua`.
2. Applied once on the server, at the last line of `Income.perSecond` (`Systems/Income.lua`), the one function every boss's cash a second
   goes through (pads, collect, Auto Collect, the panda, offline, sell value, the rewards' "minutes of income", the panels' income).
   `Income.baseOf` / `baseFor` stay unscaled, because upgrade prices and the tutorial's welcome cash are computed from them.
3. Cash packs divide it back out (`Shop.amountFor`), so a pack pays today's dollars. Four client display spots that read
   `Config.Zones.INCOME` directly multiply by it. Revert = `EARN_SCALE = 1` (and the four pack strings back).

## 1. Every cash source, from the code

"Scales" = earned by play, follows the dial. "Stays" = fixed amount or bought, unchanged. "Multiplier" = a factor that then applies
to the lower base, unchanged itself.

| # | Source | File and value | Path to cash | Verdict |
|---|---|---|---|---|
| 1 | Boss income on pads, every zone and tier (z1 $0.5..60/s ... z6 $30K..1.8M/s; zone 7 $200K..12M/s) | `Config/Zones.lua` `INCOME` (+ `Z7` rows merged at load) | `Income.perSecond` -> `rate` -> `settleOp` | **Scales** (the dial) |
| 2 | Boss level | `Config/Income.lua` `LEVEL_MULT` 1 + 0.25 (L-1) | inside `perSecond` | Multiplier |
| 3 | Rarity | the tier column of `Zones.INCOME` | inside `perSecond` | Scales with 1 |
| 4 | Rebirth | `Config/Rebirth.lua` `INCOME_MULT` 1 + 0.5 n | `Income.mult` | Multiplier |
| 5 | Cash Boost track | `Config/Training.lua` `cash` x1.00 .. x1.50 (costs 15K .. 30B) | `Boosts` income | Multiplier; costs stay |
| 6 | 2x Cash pass (pet_cash) | `Config/Pets.lua` `pet_cash = { income = { mult = 2 } }` | `Boosts` income | Multiplier (Robux): still doubles |
| 7 | Timed 2x Cash (daily day 5, playtime gifts 4 and 8, inviter) | `Config/Boosts.lua` `income2x` mult 2 | `Boosts` income | Multiplier |
| 8 | Titan variant | `Config/Events.lua` `TITAN.INCOME_MULT = 5` | `Income.variantMult` inside `perSecond` | Multiplier |
| 9 | Specials (Champ Roo, giant, red panda): tier of B x `incomeMult` x (1 + 0.25 x stars) | `Config/Specials.lua`, `Config/Rewards.lua` `DAY7` | `baseOf` -> `perSecond` | Scales with 1 |
| 10 | Offline earnings (pad fill up to the cap: 2 h, Pad Vault to 8 h, Vault Hamster +4 h) | `Config/Base.lua` `PAD_CAP_S = 7200`; `Systems/Offline.lua` | `Income.onPad` | **Scales** (automatic); cap hours stay |
| 11 | Sell value, carried or placed: 20 x income now (no timed boosts) | `Config/Base.lua` `SELL_MULT = 20`; `Base.sellValue` | `perSecond` | **Scales** (automatic) |
| 12 | Daily track cash: 5/10/20/30/30 min of income, floors $100/250/750/2,000/5,000 | `Config/Rewards.lua` `DAILY` | `Rewards.cashFor(Rewards.incomePerSecond, ...)` | Minutes part **scales** (automatic); floors **stay** (REL75-CASH-2) |
| 13 | Playtime gifts: 1/2/3/4/5 min of income, floors $100/300/750/2,000/5,000 | `Config/PlaytimeRewards.lua` `GIFTS`, `CASH_SCALE = 1.0` | `Rewards.cashFor` | Same as 12. `CASH_SCALE` stays 1.0 (not a second dial) |
| 14 | Group reward: 15 min of income, floor $1,000 | `Config/Rewards.lua` `GROUP` | `Rewards.cashFor` | Same as 12 |
| 15 | Inviter: 10 min of income, floor $1,000 | `Config/Rewards.lua` `INVITE.INVITER_*` | `Rewards.cashFor` | Same as 12 |
| 16 | Invitee welcome $500 | `Config/Rewards.lua` `INVITE.INVITEE_CASH` | fixed | Stays (once per account) |
| 17 | Tutorial T14 claim $100 | `Config/Tutorial.lua` `REWARD.cash` | fixed | Stays (once per account) |
| 18 | Tutorial welcome pad cash: max($200, the first boss's level-2 cost + Strength 2) | `Config/Tutorial.lua` `PAD_WELCOME_CASH = 200`; `Systems/Base.lua` tryPlace | fixed, sized from PRICES | **Stays**: it is what makes T11 and T12 affordable (section 4.3) |
| 19 | Zone goals, giant / Boss Hours, Underdog, Huss Meter, Rush Weekend, Rare Rush, Titan Hour, calendar | `Config/ZoneGoals.lua`, `Giant.lua`, `Underdog.lua`, `Meter.lua`, `Events.lua`, `Calendar.lua` | no cash: bosses, stars, odds, Power boosts | Nothing to change. The giant and the Titans earn through 1 |
| 20 | Red panda runner | `Systems/RedPanda.lua` (collects the fullest pad via `Income.collect`) | collects only; creates nothing | Nothing to change. Its own pad (a special) scales through 1 |
| 21 | Auto Collect pass | `Systems/AutoCollect.lua` -> `Income.collectAll` | collects only | Nothing to change |
| 22 | Cash packs: 15 min / 1 h / 4 h / 12 h of income (no timed boosts), at least $2,500 / 10K / 40K / 120K | `Config/Shop.lua` `PACKS`; `Systems/Shop.lua` `amountFor`; granted bought (`Receipts`) | Robux | **Stays in dollars** (REL75-CASH-4) |
| 23 | Starter Pack $5,000 bought cash + z1_t4 Headbutt Ram | `Config/Shop.lua` `STARTER_CASH`, `STARTER_CREATURE` | Robux | Cash stays; the Ram earns like every boss (REL75-CASH-3) |
| 24 | Lucky Spin bosses | `Systems/Spin.lua` (tickets bought) | Robux | Odds and tickets stay; bosses earn like every boss (REL75-CASH-3) |
| 25 | Admin / creator gifts, Studio hooks | `Systems/AdminGift.lua`, `Session.set` | not a player source | Nothing to change |

No source repeats without limit beyond what it did before (the dial only lowers amounts).

## 2. What the scripter builds (one pass)

### 2.1 Server
1. `src/ReplicatedStorage/Shared/Config/Income.lua`: add
   ```lua
   -- REL75-CASH (the manager, 2026-12-03: "made cash earning 1.5x harder"; requirements/rel75-cash.md): every boss's cash a second
   -- x this, applied once in Systems/Income.perSecond. Prices, costs and welcome cash read the unscaled base. Revert: 1.
   Income.EARN_SCALE = 1 / 1.5
   ```
   and add `x EARN_SCALE` to the formula comment on line 3.
2. `src/ServerScriptService/Systems/Income.lua` `Income.perSecond` (line 142): the return becomes
   `base * Config.Income.EARN_SCALE * Config.Income.LEVEL_MULT(level) * Income.variantMult(variant)`. Update the header formula (line 6).
   Do NOT touch `baseOf` / `baseFor` (read by `Systems/Upgrades.lua:33` for prices, `Base.payload` `nextCost`, the tutorial welcome in
   `Base.tryPlace`). `Base.lua:704` (top earner) compares two `perSecond` values: unaffected.
3. `src/ServerScriptService/Systems/Shop.lua` `Shop.amountFor` (line 302):
   `math.max(pack.min, math.floor(Shop.incomePerSecond(player) * pack.seconds / Config.Income.EARN_SCALE + 1e-6))`, with a comment
   (REL75-CASH-4). The `+ 1e-6` stops a float like 61,199.99999 (x 2/3 then / 2/3) flooring a dollar under today's amount.
   Leave `Shop.incomePerSecond` as it is (the Pets checks read it as the player's real income).
4. Nothing in `Rewards`, `PlaytimeRewards`, `Offline`, `RedPanda`, `AutoCollect`, `Base.sellValue`, `Tutorial`, `Receipts`, `StarterPack`:
   they follow through `perSecond` or are fixed on purpose.

### 2.2 Client (four display spots that read `Config.Zones.INCOME` directly)
5. `src/StarterPlayer/StarterPlayerScripts/Ui/ScreenFun.lua` lines 210-225 (the NEW BOSS reveal, also the spin and daily reveals):
   multiply `income` by `Config.Income.EARN_SCALE` after the special's lookup, and format the rate as `Ui/BossPanel.lua` line 86 does
   (two decimals below $1,000), so a Bag Brute reads "$0.33/s", not "$0/s" (`Counters.short` rounds to whole dollars).
6. `src/StarterPlayer/StarterPlayerScripts/Ui/StarterOffer.lua` line 77-78: `income * Config.Income.EARN_SCALE`, same two-decimal rule
   ("earns $5.33/s"; today "$8/s").
7. `src/StarterPlayer/StarterPlayerScripts/Controllers/Base.lua` line 738 (`incomeFactor`'s no-boss fallback):
   `Config.Income.REBIRTH_MULT(myRebirths) * Config.Income.EARN_SCALE`. Leave `baseIncomeAt` / `baseIncome` unscaled (they feed the
   special's price and the factor ratio on line 732, which picks up the scale from the server's income by itself).
8. `src/StarterPlayer/StarterPlayerScripts/Ui/BossPanel.lua` line 77 (the price fallback when the server sent no `nextCost`): price from
   the Config row, `Config.Upgrades.COST(Config.Zones.INCOME[i.creatureId], i.level)`, not from `i.income` (which now carries the scale,
   and already carried rebirth and pass multipliers). Fallback only; the server always sends `nextCost`.
9. `src/ReplicatedStorage/Skins/brickbrawl/Names.lua` lines 488-491 (REL75-CASH-4): "22 minutes of your boss income.", "90 minutes of your
   boss income.", "6 hours of your boss income.", "18 hours of your boss income." (22.5 min rounds down: the pack never gives less than it
   says.)

Leave alone: `Controllers/Arrow.lua` 108 and `Config/Funnel.lua` (a price), `Rewards.cashFor` floors, `PlaytimeRewards.CASH_SCALE`.

### 2.3 Rounding
No new rounding on the server. Cash and pad cash are already fractional today (a level-2 Bag Brute earns $0.625/s); `Rewards.cashFor`
and `Shop.amountFor` already floor; sell values stay fractional as today and `Base.State` carries the same value the sale pays (shown =
granted, `vault/patterns/shown-equals-granted-pure-function-and-key.md`, own-dev). Displays: whole dollars through `Counters.short` as
today, except the two rate spots in 2.2 (5, 6).

### 2.4 Cash already on pads and offline time across the update (TEAM CALL REL75-CASH-5)
- A pad holds settled `padCash` plus an unsettled stretch since `padStamp`. The new server settles that stretch at the new rate when it
  is next read. Settled cash is never reduced: `settleOp` keeps `max(padCash, cap)` when the (now lower) cap is below what the pad holds.
- A player away across the publish has the whole time away paid at the new rate (the same as PACE-3, `pace-3-slower-economy.md` 3.6).
- **Recommended: accept both.** The alternative (pay the stretch before the publish at the old rate) needs a switch time in Config and a
  two-rate settle in `settleOp`, `onPad` and Offline for a one-time effect of at most one pad cap of income; not worth the risk the night
  before a release. Old servers pay the old rate until the manager's "Shut Down All Servers" (release step 10).
- No save change: income is read from Config every time, never saved. **No save version bump.**

## 3. What must NOT change
Prices and costs: `Config.Upgrades` (`COST_MULT` 30, `COST_GROWTH` 1.33), `Config.Bag` `STRENGTH_COST` / `SPEED_COST`, every
`Config.Training` track cost, the Pad Vault hours. `Rebirth.REQUIRED` (2M .. 22B Power), `INCOME_STEP`, `BAG_MULT_STEP`. Power and every
bag number. `Zones.INCOME` and `Z7.INCOME` tables (the dial is separate, so the tables stay readable and PACE-3's history stays true).
`Tutorial.PAD_WELCOME_CASH`, `Tutorial.REWARD`, `INVITEE_CASH`, `Shop.STARTER_CASH`, `Shop.PACKS` (seconds and mins), every Robux price,
every pass effect. Cash on hand, `boughtCash`. The save shape (no schema change, no version bump).

## 4. The effect in numbers

Paper model: a greedy non-paying bot with the free gifts (tutorial, group, daily day 1, the 8 playtime gifts), one continuous session,
today's Config (PACE-3 income, growth 1.33, 2M first rebirth, welcome $200), reward floors kept. Not modelled: Titans, offline, pets
other than 2x Cash, rebirths after the first, zone 7. A real phone player is x1.7 to x3 slower than the bot (PACE-1).

### 4.1 Time to milestones (free player; medians, mm:ss of played time)
| Milestone | Today | x1/1.5 | Change |
|---|---|---|---|
| First boss upgrade, Strength 2 and 3 (tutorial, paid by the welcome cash) | 0:27 | 0:27 | none |
| Strength 4 ($900, the first buy from own income) | 2:33 | 3:41 | +45% |
| Strength 5 / 6 / 8 / 10 | 5:13 / 7:39 / 10:03 / 14:17 | 6:05 / 8:49 / 12:03 / 15:51 | +17% / +15% / +20% / +11% |
| First zone 3 / 4 / 5 / 6 boss placed | 6:12 / 15:40 / 25:39 / 43:48 | 6:17 / 17:30 / 28:52 / 49:19 | +2% / +12% / +13% / +13% |
| $1M / $100M / $1B total earned | 15:13 / 36:27 / 52:07 | 16:48 / 43:54 / 60:01 | +10% / +20% / +15% |
| **First rebirth (2M Power)** | **43:59** | **48:47** | **+11%** |
| With the 2x Cash pass: first rebirth | 35:02 | 39:20 | +12% (pass saves about 9 min today, about 10 after) |

The other reading (lesson 2026-12-01, PACE-3: say both): at a fixed time the total earned drops much more, because the curve is
exponential: -35% at 5 min, -48% at 15, -60% at 30, -62% at 60, -66% at 90 (income at 30 min $113K/s today, $40K/s after). So the
manager's "1.5x harder" is exact for any single earning (every pad, sale, reward minute, offline hour is x0.667), and it shows up as
+10 to 20% longer to each milestone, because Power, walking and fights are not cash and do not slow down. That is "a tad" in time.

### 4.2 Cash packs and the 2x Cash pass (the manager's goal)
| Pack | R$ | Today: in play time | After (REL75-CASH-4): same dollars, in play time | Min |
|---|---|---|---|---|
| Small | 29 | 15 min of income | **22.5 min** | $2,500 |
| Medium | 79 | 1 h | **1.5 h** | $10,000 |
| Large | 199 | 4 h | **6 h** | $40,000 |
| Huge | 399 | 12 h | **18 h** | $120,000 |
Each pack buys exactly the upgrades it bought yesterday at the same income, and is worth 1.5x as much play time: proportionally more
attractive, which is the manager's aim. For a new player the floors decide: $2,500 at minute 5 is about 37 min of play after ($67/s),
22 min today. The 2x Cash pass still doubles income and saves a little more time than before (4.1). Fairness line: paid advantages are
allowed in this game (`team/CLAUDE.md`), so nothing to raise.

### 4.3 Tutorial and first-session beats (checked, no problem)
- T9 welcome = max($200, level-2 cost + Strength 2 cost) is computed from PRICES and the unscaled base, so it is unchanged. T11 (the boss
  upgrade, $15 Bag Brute / $30 Chomp Frog) and T12 (Strength 2, $150) stay affordable the moment they are pointed at
  (`studio/checks/Tutorial.lua` d4-d6b, `WelcomeCash.lua`). T14 still pays $100.
- `Controllers/Arrow.lua` waits on the cash pad until the wallet holds the first upgrade ($30): the pad's own income is now $0.67/s, but
  the welcome $200 already covers it; unchanged.
- The `FirstSession` check reads funnel marks only; no cash numbers.
- The first purchase from the player's own income (Strength 4) is the only beat that takes the full x1.5 (2:33 to 3:41). Expected.

## 5. Player-facing text
| Text | File:line | After the change |
|---|---|---|
| Cash pack descriptions "15 minutes / 1 hour / 4 hours / 12 hours of your boss income." | `Skins/brickbrawl/Names.lua:488-491` | **Would understate** under REL75-CASH-4: change to 22 minutes / 90 minutes / 6 hours / 18 hours (2.2 item 9) |
| Starter Offer "earns $8/s" | `Ui/StarterOffer.lua:77` (Config) | becomes false unless scaled: 2.2 item 6 |
| NEW BOSS reveal "$X/s" | `Ui/ScreenFun.lua:210-225` (Config) | becomes false unless scaled: 2.2 item 5 |
| Boss panel income, sell, precious card, swap, rebirth "x{income}", Titan "{income}x", daily/playtime "+{cash}", shop pack amounts, offline summary | server-sent values or multipliers | stay true by themselves |
| Creator Dashboard: the four cash packs' and the Starter Pack's descriptions | dashboard (not in the repo; the pack brief wrote "15 minutes ... of income" and "earns $8 a second") | **UNVERIFIED**: the main session reads them; any that state minutes, hours or $8 a second need the new figures (a dashboard edit the pack did not approve: `manager-todo.md`) |
| Referral Rewards banner "10 minutes of income (at least $1,000)" (`manager-todo.md` line 438, if the manager set it) | Creator Hub | stays true (minutes of income, floor kept: REL75-CASH-2) |
| `pack/brief.md` lines 667-670 and 887 (pack rows) | the approved pack | not edited; the main session records REL75-CASH-4 in `decisions.md` |

**Update note (`release-m75.md` section 8): recommend one honest line**, added at the end:
> Bosses now earn cash more slowly, so every upgrade counts for more.

Reason: every existing player sees their $/s drop by a third on the first join (the HUD, the panels, the pads); unexplained, it reads as
a bug and costs trust. The line names no product (the note's own rule: nothing sold). If the manager prefers silence, that is allowed:
no Roblox rule requires announcing a balance change. Policy: the one rule that touches this is honest offer wording (no false claims about
what a purchase gives; `vault/patterns/honest-offer-wording-true-dates-no-permanent-sale.md`, docs, `vault/roblox-docs/monetization-presenting-offers.md`
checked 2026-11-19); items 5, 6 and 9 keep every in-game claim true. No conflict.

## 6. Checks to rebase (grep of `studio/checks/`, so they do not surface one at a time)
Expect these to FAIL until rebased (they assert today's income as a literal or as the raw `Zones.INCOME` row):
| File:line | What it asserts | Rebase to |
|---|---|---|
| `Base.lua:176-179` | carried / spot sale of z1_t2 = $40, income 4/s during 2x | $26.67 (40 x EARN_SCALE), income 2.67 (use `near`) |
| `Base.lua:375` | its own bot's upgrade gain from `Zones.INCOME` x 0.25 | x `EARN_SCALE` (drift, not a fail) |
| `ContractM6.lua:275` | `perSecond(SPECIAL, 1) == 8` | `near(..., 8 x EARN_SCALE)`; the $240 upgrade stays |
| `ContractM7.lua:176` | rate = `INCOME.z4_t4 x 1.75 x LEVEL_MULT(2)` | x `EARN_SCALE` |
| `Events.lua:136, 139, 319` | Titan income / sale / rate = base x 5 (x mult) | x `EARN_SCALE` |
| `GiantA.lua:304-306` | four-star giant rate = 2 x `baseOf` | x `EARN_SCALE` |
| `Rewards.lua:552-560` | GD-1 table $/s 8 .. 240K and sell 160 .. 4.8M; `perSecond == INC` | $/s and sell x `EARN_SCALE`; upgrade column unchanged |
| `Rewards.lua:586-587, 654, 728` | special rate / sell = `INC x m`; `perSecond == 72` | x `EARN_SCALE` (72 -> 48) |
| `Zone7Tables.lua:182-183` | `perSecond("z7_t6", 1) == 12e6` | 8e6 (`baseOf` rows unchanged) |
| `Robux.lua:148-150` | pack = 15 min of `Shop.incomePerSecond` | `seconds / EARN_SCALE` (dollars unchanged) |
| `Curves.lua` 66-69, 143, 579, 638 and its time bands | its bot earns from raw `Zones.INCOME` | scale its EARNING only (not its price formula), then re-baseline the bands from a fresh run (slower is the intent) |
Run and read (they compute from the same functions; expect PASS, numbers lower): `Offline`, `AutoCollect`, `RedPanda`, `Training`,
`Upgrades`, `PlaytimeRewards`, `Rewards` (rest), `Pets`, `M6BugsServer`, `RelCarry`, `PetPrompts`, `Rotation`, `E2E`, `Tutorial`,
`WelcomeCash`, `FirstSession`, `HudViews` (arrow cost $30 unchanged), `ContractM75`, `Zone7Roll` (its EV income line), `Accept7`, the
save checks (v6 and later load; no schema change), the client screen checks that show a reveal or the Starter Offer.
Any other check with a literal dollar amount that came from income will fail the same way: fix it the same way.

## 7. Measurements to report against this sheet (scripter, holding `studio`)
1. `Income.perSecond`: z1_t1 L1 0.6667, z1_t0 0.3333, z6_t6 1.2M, z7_t6 8M. `Upgrades.cost("z1_t1", 1)` = 30, `("z6_t1", 1)` = 900,000 (unchanged).
2. Sell of a placed z1_t2 L1, no passes: $26.67. A z6_t1 L1: $400,000.
3. `Shop.amountFor(small)` with one z3_t1 L1 placed, no passes: $61,200 (= today's).
4. Offline: `ClockOffset` 2 h on one z5_t1 L1 pad: $21.12M (today $31.68M).
5. Wiped profile through the tutorial with a Chomp Frog: cash at T11 >= $200, at T12 >= $150 (the Strength row's BUY enabled).
6. The Starter Offer reads "$5.33/s"; a Bag Brute reveal reads "$0.33/s".

## 8. Decisions (for the main session to log in `decisions.md`; not written by me)
- **REL75-CASH-1** as above; mechanism `Config.Income.EARN_SCALE` in `Income.perSecond`.
- **REL75-CASH-2: reward floors stay** (daily, playtime, group, inviter `min`). The "minutes of income" part scales by itself. Floors only
  decide in a new player's first minutes, two of them are stated to players ("at least $1,000"), and one `Rewards.cashFor` change would
  touch every reward card. Refines "every way pays 1/1.5" for the floors only. Reversible.
- **REL75-CASH-3: bought bosses (Starter Pack Ram, spin bosses) earn x0.667 like every boss.** This refines "what Robux buys is not made
  worse": the bought cash, the tickets and the odds are untouched, and the boss keeps its rank among the player's bosses. Exempting them
  would need the `bought` mark in `perSecond`, `sellValue` and two client paths that derive multipliers from ratios (`incomeFactor`,
  `BossPanel.baseIncome`): a second rule the night before a release. If the main session prefers the exemption, it is code in those four
  places plus the checks; say so and I will spec it.
- **REL75-CASH-4: cash packs pay today's dollars** (`seconds / EARN_SCALE`), so 22.5 min / 1.5 h / 6 h / 18 h of the new income; the four
  shop strings change to match. This is the reading's "not made worse" and the manager's "encouraged to spend".
- **REL75-CASH-5: pads and offline time across the publish settle at the new rate**; nothing already settled is reduced.
- Patterns applied: `vault/patterns/sources-sinks-and-expected-value.md` (docs: every source listed, packs counted as a source);
  `vault/patterns/honest-offer-wording-true-dates-no-permanent-sale.md` (docs: pack text); `vault/patterns/shown-equals-granted-pure-function-and-key.md`
  (own-dev: displays read the same function as grants); `vault/patterns/first-run-pays-for-the-first-upgrades.md` (unverified: welcome
  cash kept whole).

## 9. What only live data settles
- Robux: cash pack and 2x Cash purchases per DAU, before against after (the manager's goal). `/retro` after a week.
- The first-rebirth funnel by played time (`Rebirth: Eligible`, `FirstRebirth`): expect about +10%.
- Day-1 retention and session length: the tutorial is untouched, but Strength 4 comes about a minute later. If the first 15 minutes lose
  players, the dial can go to 0.8 without touching anything else.
- Analytics economy sources (`pad_collect`, `auto_collect`, `sell_boss`, `offline`, rewards) drop by a third from the publish date: note the
  date for `/retro`. The weekly MOST CASH EARNED board mixes both rates until Monday's reset (UTC).
- Playtest questions for the manager: (1) After the tutorial, does the wait for the next Strength level feel like a pause or a wall?
  (2) Does a returning save's lower $/s read as a bug without the update line? (3) Does the shop's Small Cash Pack feel worth 29 R$ now?

No question for the manager: every choice above is a TEAM CALL that one value or one string reverses.
