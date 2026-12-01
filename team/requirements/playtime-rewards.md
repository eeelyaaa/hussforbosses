# Playtime rewards ("time rewards"): the plan

Status: PLAN, written by the game-designer on 2026-12-01. Nothing built. Decision log: `decisions.md`, PTR-PLAN-1.
Feature flag: `PLAYTIME_REWARDS` (`Shared/Config/Features.lua`). Release: quiet, before M7 part one (Sat 2026-12-05 14:00 UTC).

## The manager's words (2026-12-01, the game live since today, ads about to start)
> "we should add some playtime rewards asap. like time rewards. let's plan that out with icons etc and get that ready to build and publish before m7."

Context the manager gave: the game needs "100 highly engaged players" to open to under-16s. What is built is exactly the ask: a row of gifts,
each unlocking after N minutes played, claimed by tapping. No new currency, item, product or system beyond that. Anything more is in
"Suggestions from the vault" at the end, optional.

## Questions for the manager (each has a default; the build uses the default unless the manager answers otherwise)
| # | Question | Default (built unless you say otherwise) | The alternative |
|---|---|---|---|
| Q-PTR-1 | How many gifts, and when? | **8 gifts at 2, 5, 10, 15, 20, 30, 45 and 60 minutes** | 6 gifts ending at 30 minutes (2, 5, 10, 15, 20, 30) |
| Q-PTR-2 | When does the clock reset? | **Minutes played today (UTC), added up across every session that day; resets at 00:00 UTC** | Every session starts at 0 (simpler to read, but leaving and rejoining farms the early gifts) |
| Q-PTR-3 | Does time count while a player stands still? | **No: the clock pauses after 3 minutes with no movement or action, and restarts on the next one** | Count every minute in the server (AFK players collect every gift) |
| Q-PTR-4 | Where does it live? | **A PLAYTIME tab in the Rewards screen, plus a countdown chip beside the Rewards HUD tile** | Its own new HUD tile (a seventh tile; tight on phones) |
| Q-PTR-5 | When does it go live? | **Quiet release Thu 3 Dec (UTC evening) after its gate, before M7** | Hold it and switch it on together with M7 part one on Saturday |

Paid tie-in: **none**. Nothing is sold, there is no "skip the wait" product and no gift is bigger for pass owners (the manager did not ask for one).

## 1. Loop sheet (what changes for the player)
- **Concept, one sentence (unchanged):** punch the bag to get strong, beat a boss down the lane, and carry it home to earn for you.
- **Minute to minute (unchanged):** bag, trip, place, collect, upgrade. Playtime gifts add no new action; they reward staying in that loop.
- **Most repeated actions (unchanged):** the one-tap "huss huss huss" burst, the trip, walking over pads. Plus, a few times a session: open
  Rewards, tap a green gift.
- **Progression engine (unchanged):** the gifts feed it (cash buys Strength / Speed / tracks; 2x Power speeds the bag; 2x Cash speeds income).
- **Minute 1:** tutorial; the playtime clock is already running (hidden). **Minute 2 to 3:** tutorial ends; gift 1 is ready; the Rewards "!"
  lights; first playtime claim (+cash right when Strength 2 / Speed 2 are the next buys). **Minute 5:** gift 2, 2x Power for 5 minutes, while
  pushing to zone 2. **Minute 10:** gift 3 (cash). **Minute 15:** gift 4, 2x Cash. **Minute 20:** gift 5 (cash), the brief's session length;
  the chip now reads "30:00 -> 10:00 to go": the reason to stay. **Minutes 30 / 45 / 60:** gifts 6 to 8, the 60-minute one is the big gift.
- **First-session map addition:** after `TutorialComplete`, step "First playtime gift claimed" (custom `FirstTime` mark
  `FirstPlaytimeClaimed`, section 6), taught by the Rewards "!" and the green READY chip (no text, no pop-up).

## 2. The rules

### 2.1 The ladder (Config numbers in section 3)
| # | Unlocks at (minutes played today) | Reward | Amount rule |
|---|---|---|---|
| 1 | 2 | Cash | 1 minute of income, at least $100 |
| 2 | 5 | 2x Power boost | 5 minutes |
| 3 | 10 | Cash | 2 minutes of income, at least $300 |
| 4 | 15 | 2x Cash boost | 5 minutes |
| 5 | 20 | Cash | 3 minutes of income, at least $750 |
| 6 | 30 | 2x Power boost | 10 minutes |
| 7 | 45 | Cash | 4 minutes of income, at least $2,000 |
| 8 | 60 | Cash + 2x Cash boost (the big gift) | 5 minutes of income, at least $5,000, plus 2x Cash for 10 minutes |

- **"Income"** = `Systems/Rewards.incomePerSecond(player)`, the measure the daily, group and invite rewards and the cash packs already use:
  every placed boss with its level, rebirth multiplier, the Cash track and the 2x Cash pet, **without timed boosts** (a 2x Cash gift never
  doubles the next cash gift). So every cash gift scales with the player's stage by itself: $100 floor at minute 2 of a new player, millions
  for a zone 6 player. The floors only matter in the first minutes.
- **Boosts** are the two that exist (`Config.Boosts.TIMED`: `power2x`, `income2x`), granted only through `Boosts.addTimed`. Same boost twice
  adds time, capped at 2 hours (`TIMED_CAP_S`); offline earnings ignore timed boosts (`TIMED_OFFLINE = false`). Both unchanged.
- **No bosses, spin tickets or pets** as gifts (TEAM CALL PTR-GD-1): a boss needs the crate and a uid write and competes with the daily
  day 7 special; spin tickets are a Robux currency with their own rebirth rule and are hidden for players restricted from paid random items.

### 2.2 The clock
- **What is counted:** seconds played today, `playtime.seconds`, while the player is **active** (Q-PTR-3). Saved, so it survives leaving,
  server hops and crashes (a crash loses up to the last flush plus the last autosave, about 90 s; corrected by the scripter, N-10).
- **Day:** `Systems/Rewards.today()` (UTC day from the server clock, `floor(os.time() / 86400)`; the Studio hook `HFB_DailyDay` moves it, so
  the same hook tests both). When the saved `playtime.day` is not today: seconds go to 0 and every gift is locked again (Q-PTR-2).
- **Active** = in the last `IDLE_S` (180 s) the server saw at least one of: (a) the character's root moved 4 studs or more between two
  5-second samples; (b) any client remote accepted by `Net.onServerEvent` (it passed shape and rate). Auto Punch by itself is not activity (it
  runs with the player standing still). Roblox's own idle kick (about 20 minutes) still applies. While not active the clock stops, and the
  server sends `active = false` so the chip freezes honestly.
- **Tutorial:** time **counts** from the first second (COUNT_IN_TUTORIAL), but **nothing can be claimed and no "!" or chip shows until
  `tutorialDone`** (CLAIM_IN_TUTORIAL false; the Alerts tutorial gate already does the badge). A new player finishes the tutorial at about
  1:05 to 2:00 and finds gift 1 ready or nearly ready.
- **The server counts with `os.clock()` deltas** each 5 s tick, each delta clamped to at most 1.5 x TICK_S (a stalled server never adds a
  burst), and the total clamped to 86,400. The client never sends a time.

### 2.3 Claiming
- Tap a READY gift (or A on it). One gift per claim, any order. Refused during a **fight** (`state`) and before `tutorialDone` (`state`);
  allowed while carrying (TEAM CALL PTR-GD-2: the gifts are cash and boosts, nothing goes to the crate; the daily keeps its own stricter rule).
- **Shown = granted:** the state carries a `quoteKey` (as the daily's quote, valid `QUOTE_S` = 300 s). A claim grants exactly the amounts in
  that quote; a stale key gets `stale` plus a fresh state, and the client retries once by itself.
- **Unclaimed gifts on leaving:** they stay unlocked and claimable for the rest of that UTC day, in any server.
- **Unclaimed gifts at the day change (TEAM CALL PTR-GD-3, "nothing unlocked is ever lost"):** a gift that was unlocked and not claimed when
  the UTC day turns is granted automatically, once: at the moment of the turn if the player is online (the 30 s day tick), or at the next
  join. Amount = its rule at that moment's income. One toast: "Gifts from yesterday: +$X" (plus "2x ... added" when a boost was in it).
  This keeps the reset from taking anything away (pattern: earn the return without manufactured loss).
- **All 8 claimed:** the tab shows "All gifts claimed! New gifts in 6h 12m" (an accurate countdown to 00:00 UTC, which is the real reset).

### 2.4 The "!" badge rule (for the agent fixing the badge today, REL-RWD-2)
The Rewards "!" lights **only when the server says something can be claimed right now**. For playtime that is `state.playtime.claimable > 0`,
which the server sets only when: the flag is on for this environment, `tutorialDone` is true, and at least one gift is unlocked (seconds today
>= its `at`) and not claimed. It **never** lights for a gift that is still counting down, never during the tutorial, never when the flag is
off. It goes off on the claim that empties the ready set (the claim re-sends state). Opening the screen does not clear it (Rewards keeps
`clearOnOpen = false`): a ready gift is a real thing to do. In `Ui/Alerts.rewardsCondition` this is one more OR term:
`(rule.playtime and rw.playtime)`, with `Config.Alerts.REWARDS.playtime = true` and `rw.playtime = p.claimable > 0` fed from Playtime.State.

### 2.5 Economy check (PTR-ECON, 2026-12-01: the paper MODEL, not live data)
**This is still a model.** Numbers come from `python tools/ptr_econ.py 30` (30 seeds, medians; about 7 minutes): a copy of the
M5 TUNED greedy non-payer in `tools/m5_design_numbers.py` (section 7, `e_run`) with switches for the ladder, sessions per UTC day,
the whole daily track, offline pad earnings and the 2x Cash boost. With every switch off it reproduces `e_run` exactly (income at
5/15/30/60/120 min and zone 6 identical; printed as the self-check). `m5_design_numbers.py` itself is unchanged. Both sides of every
row carry the daily track days 1 to 7 (day 7's Epic boss left out). "First rebirth" = bag Power reaches `Config.Rebirth.REQUIRED[1]`
= 10M. Gifts are claimed the second they unlock, never before the first boss is placed (the model's stand-in for `tutorialDone`);
timed boosts expire when the day's session ends (they run on the wall clock). The model leaves out Rare Rush, Titan, rebirth itself,
pets, passes and the group and invite rewards, so its **absolute** times run fast against the brief (first rebirth 3 to 4 hours);
read the **change**, not the clock. Real players also idle, miss gifts and play worse than the greedy bot: live numbers come from
the funnel and `/retro`, nothing else.

**Played time (h:mm) to each milestone, before / after the ladder (offline earnings off, as the M5 model; CASH_SCALE 1.0)**

| Milestone | 1 h a day: before | after | change | 20 min a day: before | after | change |
|---|---|---|---|---|---|---|
| First boss placed | 0:00:36 | 0:00:36 | 0 | 0:00:36 | 0:00:36 | 0 |
| Zone 2 boss placed | 0:02:14 | 0:02:14 | 0 | 0:02:14 | 0:02:14 | 0 |
| Zone 3 | 0:08:16 | 0:07:56 | -4% | 0:08:16 | 0:07:56 | -4% |
| Zone 4 | 0:20:15 | 0:18:01 | -11% | 0:20:15 | 0:18:01 | -11% |
| Zone 5 | 0:36:20 | 0:30:54 | -15% | 0:33:53 | 0:27:41 | -18% |
| Zone 6 | 0:58:01 | 0:48:12 | -17% | 0:49:43 | 0:43:59 | -12% |
| **First rebirth (Power 10M)** | **1:14:21** | **1:04:29** | **-13%** | **1:05:16** | **0:54:28** | **-17%** |

- In days: the 1 h player rebirths on day 2 either way (about 10 minutes into it instead of 14). The 20 min player moves from day 4
  (5 minutes in) to day 3 (14 minutes in): one day sooner.
- With offline earnings on (2 hours of pad income added between days), the ladder matters less: first rebirth -6% (1 h a day,
  1:06:00 -> 1:01:54) and -4% (20 min a day, 0:44:14 -> 0:42:38). One continuous run (no day breaks): 1:17:43 -> 1:05:12, -16%.
- **First session of the 1 h player** (cash received = boss income + every reward; greedy spending, so cash on hand is small):
  minute 30: $10.5M -> $24.1M received (+129%), income $27.7K/s -> $64.9K/s, Power 122K -> 248K.
  minute 60: $1.22B -> $3.95B (+224%), income $991K/s -> $2.51M/s, Power 2.8M -> 6.45M.
  Cash runs well ahead (2x Cash doubles the income it compounds on); Power, the gate to zones and rebirth, runs about 2x ahead at
  minute 60, which is why milestones move only 11 to 17%.

**Decision rule (2.5 of the approved plan): first rebirth earlier by more than 20%? No (-13% and -17%). `CASH_SCALE` stays 1.0.**
- Most of the speed-up comes from the boosts, which `CASH_SCALE` does not touch: with CASH_SCALE 0 (boosts only) first rebirth is
  still -10% (1 h) and -11% (20 min); 0.5 gives -13% / -14%; 1.0 gives -13% / -17%; 1.5 gives -15% / -19%. So `CASH_SCALE` is a
  weak lever; if live data ever shows the ladder running fast, the boost lengths are the stronger one (a plan change, the manager's).
- The 20 min player is the closest to the line (-17%): the daily card each new UTC day plus gifts 1 to 5 are a larger share of a
  short day. Watch the day of the first rebirth for short-session players at `/retro`.

**The floors against a brand-new player (1 h player, day 1, medians)**

| Gift | At | Rule (minutes of income) | Floor | Floor decides | Cash received before it | Verdict |
|---|---|---|---|---|---|---|
| 1 | 2:00 | $188 (income about $3/s) | $100 | 40% of seeds | $455 | **Fair**: about a fifth of all cash so far, the price of Speed 2 ($100); the one gift where the floor matters |
| 3 | 10:00 | $53K | $300 | never | $68K | **Small**: 0.6% of the rule; never binds for a new player |
| 5 | 20:00 | $2.1M | $750 | never | $4.2M | **Small**: never binds |
| 7 | 45:00 | $116M | $2,000 | never | $239M | **Small**: never binds |
| 8 | 60:00 | $752M (+ 2x Cash 10 min) | $5,000 | never | $1.59B | **Small**: never binds |

- So a new player's first gifts are **not** mostly floor in the model: only gift 1 is, in 40% of runs. Income grows so fast that by
  minute 10 the rule is 180x the floor. A real new player earning 10x less than the bot still clears every floor from gift 3 on.
- The floors do their job where income is near zero: gift 1 for a slow starter, and the first gifts after a **rebirth** (the reset
  takes every boss that was not bought, so income restarts near 0; $100 to $5,000 then is small to fair against the new run's first
  upgrades). No floor change.
- The big gift's 2x Cash 10 min pays only if the player stays past minute 60; a player who leaves at 60:00 loses it when it runs out
  (the model counts it that way). As designed; noted for the playtest.
- **The whole ladder in one day = 15 minutes of income in cash + 15 minutes of 2x Cash + 15 minutes of 2x Power** (unchanged). The
  daily track pays 95 minutes of income in cash over 7 days, so the ladder about doubles the free daily cash for a 1 h player and is
  the smaller of the two for a 20 min player (gifts 1 to 5 = 6 minutes of income).
- **Unlimited repetition checked:** each gift once per UTC day per account, saved; rejoining and hopping continue the same day's clock.
- **Alts:** a second account plays its own clock; nothing transfers between accounts. Not a risk.

## 3. Config: `Shared/Config/PlaytimeRewards.lua` (read as `Config.PlaytimeRewards`; ids only)
```lua
--!strict
-- Config.PlaytimeRewards: the playtime gifts (requirements/playtime-rewards.md). Ids only; words in Skins/<skin>/Names (ui.playtime).
-- Tests override at runtime; never edit this file for a test. Flag: Config.Features.PLAYTIME_REWARDS.
local PlaytimeRewards = {}

-- The ladder. at = seconds played today. kind: "cash" = `minutes` of income (Systems/Rewards.incomePerSecond, no timed boosts), at least
-- `min`; "boost" = Config.Boosts.TIMED[boost] for `seconds`; "both" = the cash and the boost in one claim. big = the last gift's look.
PlaytimeRewards.GIFTS = {
	{ at = 2 * 60, kind = "cash", minutes = 1, min = 100 },
	{ at = 5 * 60, kind = "boost", boost = "power2x", seconds = 5 * 60 },
	{ at = 10 * 60, kind = "cash", minutes = 2, min = 300 },
	{ at = 15 * 60, kind = "boost", boost = "income2x", seconds = 5 * 60 },
	{ at = 20 * 60, kind = "cash", minutes = 3, min = 750 },
	{ at = 30 * 60, kind = "boost", boost = "power2x", seconds = 10 * 60 },
	{ at = 45 * 60, kind = "cash", minutes = 4, min = 2000 },
	{ at = 60 * 60, kind = "both", minutes = 5, min = 5000, boost = "income2x", seconds = 10 * 60, big = true },
}
PlaytimeRewards.CASH_SCALE = 1.0 -- every gift's `minutes` x this (PTR-ECON's one lever)
PlaytimeRewards.RESET = "utcDay" -- "utcDay" (Q-PTR-2 default) | "session"
PlaytimeRewards.TICK_S = 5 -- the server's counting step (os.clock deltas, each clamped to TICK_S x MAX_TICK_MULT)
PlaytimeRewards.MAX_TICK_MULT = 1.5
PlaytimeRewards.IDLE_S = 180 -- no movement or accepted remote for this long = not active, the clock stops (Q-PTR-3); 0 = always count
PlaytimeRewards.MOVE_STUDS = 4 -- root movement between two TICK_S samples that counts as activity
PlaytimeRewards.FLUSH_S = 30 -- seconds are written to the profile this often (and at an unlock, a claim and the leave)
PlaytimeRewards.MAX_SECONDS = 86400
PlaytimeRewards.COUNT_IN_TUTORIAL = true
PlaytimeRewards.CLAIM_IN_TUTORIAL = false
PlaytimeRewards.CLAIM_IN_FIGHT = false
PlaytimeRewards.CLAIM_WHILE_CARRYING = true -- TEAM CALL PTR-GD-2
PlaytimeRewards.CARRY_OVER = "autoGrant" -- an unlocked, unclaimed gift at the day change: "autoGrant" (TEAM CALL PTR-GD-3) | "lose"
PlaytimeRewards.QUOTE_S = 300 -- a claim within this of its state's quote grants the quoted amounts, else 'stale' + a fresh state
PlaytimeRewards.STATE_DEBOUNCE_S = 1
PlaytimeRewards.CLAIM_RATE = 2 -- PlaytimeRewards.Claim per second (Net rate)
PlaytimeRewards.STATE_RATE = 2 -- PlaytimeRewards.State c2s per second (Net rate)

return PlaytimeRewards
```
Display text lives in `Skins/brickbrawl/Names.lua` under `ui.playtime` (section 4.6) and in the stub skin (CheckSkin needs both).

## 4. Server authority and saving

### 4.1 One new system: `Systems/PlaytimeRewards.lua` (claim "PlaytimeRewards")
A new module, not more code in `Systems/Rewards.lua` (1,100 lines, and under edit today for REL-RWD-2). It **reads** from Rewards only its
exported helpers: `Rewards.today()`, `Rewards.nextDayAt()`, `Rewards.cashFor()`, `Rewards.incomePerSecond()`. Boosts only through
`Boosts.addTimed`. Cash only through `Session.ops.addCash(x, cash, false)` (earned cash, not bought cash). Started from `Main.server.lua`
like the others, and **only when `Features.on("PLAYTIME_REWARDS")`**; while off it starts no loop, sends no state, and its remotes refuse.
- **Tick** (every TICK_S): for each player with a live profile: roll the day if needed (2.3 carry-over, then reset); if active, add the clamped
  `os.clock()` delta to an in-memory counter; when the counter passes a gift's `at`, flush at once and send state (an unlock);
  otherwise flush every FLUSH_S. On `PlayerRemoving`, flush before the leave save (use Session's pre-leave hook if it has one; if not, the
  builder adds the flush to the leave path, or accepts losing up to 30 s and says so in the record).
- **Activity:** one server-only callback, `Net.onActivity(fn)`, fired by `Net.onServerEvent`'s dispatcher after a remote passes its shape
  and rate checks (one line in `Shared/Net.lua`, server side only); plus the movement sample in the tick. The activity time is memory only.

### 4.2 Remotes (`Shared/Net.lua`, new family `PlaytimeRewards`; payload comments on every entry; to the `roblox-networking` skill)
| Remote | Dir | Payload | Server validation and rules |
|---|---|---|---|
| `State` | both | c2s `{}` ("the tab opened, send me a fresh one"), rate STATE_RATE. s2c `{ enabled: boolean, day: number, seconds: number, active: boolean, held: boolean (tutorial), claimable: number, gifts: { { index: number, at: number, kind: 'cash'\|'boost'\|'both', cash: number?, boost: string?, seconds: number?, state: 'locked'\|'ready'\|'claimed' } } (8), quoteKey: string, expiresAt: number, nextDayAt: number, nowUnix: number }` | c2s: any extra keys ignored; flag off -> nothing sent. s2c on join, on unlock, on claim, on active change, on the day change, debounced STATE_DEBOUNCE_S. Amounts computed by the server from income now |
| `Claim` | c2s | `{ index: integer 1..#GIFTS, quoteKey: string (1..64) }`, rate CLAIM_RATE | Order of refusals, each answered on `Result`: `bad` (shape: `Net.isInt(index, 1, #GIFTS)`, `Net.isShortString(quoteKey, 64)`), `off` (flag), `state` (no profile, tutorial not done, in a fight, a claim already in progress), `stale` (key unknown, expired, or day changed: a fresh State follows), `notYet` (seconds today < at), `claimed` (bit set). Grant: ONE `Session.mutate` that re-checks day and bit on the record copy, sets the bit and adds the cash; then `Boosts.addTimed` with no yield in between (as the daily). A failed write grants nothing and sets nothing (`save`) |
| `Result` | s2c | `{ action: 'claim'\|'carryOver', ok: boolean, index: number?, reason: string?, cash: number?, boost: string?, seconds: number? }` | The client's only source for the claim moment |

No other remote. The client never sends a time, an amount or an activity flag.

### 4.3 Save: schema v6 -> **v7** (to the `roblox-data` skill; data-engineer)
- **New key** `playtime = { day = 0, seconds = 0, claimed = 0 }`: `day` = UTC day the counter belongs to (int >= 0); `seconds` = active
  seconds played that day (int 0..86400); `claimed` = bitmask of claimed gifts (int 0..2^#GIFTS - 1, bit i-1 = gift i, `bit32`).
- `Schema.VERSION = 7`; the key in `Schema.DEFAULTS`, in `Schema.PROTECTED`, in `Schema.CLAIMS.PlaytimeRewards = { playtime = true }`, in the
  reconcile list of fixed-field tables (with `daily`, `invites`, `stats`, `book`), in the validator (types and ranges above; a bad value fails
  validation like `daily`), and in `Config.Rebirth.KEPT` (a rebirth never resets today's clock or claims).
- **Migration** `Migrations.steps[6]`: if `rec.playtime == nil` then `rec.playtime = { day = 0, seconds = 0, claimed = 0 }`. Nothing deleted,
  nothing renamed. Test on a Studio check-store v6 record (an empty v6, and a v6 holding a Champ Roo and M7's v6 keys) before anything else.
- **Why a bump and not "reconcile fills it":** `Schema.reconcile` drops keys the schema does not know, so a v6 server would silently delete
  `playtime`. With v7, an old v6 server answers `newer` for a v7 record (temp profile, never written: the documented path).
- **Release note for the manager:** after publishing, use "Migrate to latest update" (Creator Hub) so no player sits on an old v6 server with a
  temporary profile. Rollback (Migrations rule 4): DataStore keeps hourly versions for 30 days; the steps go in `manager-todo.md` with the release.
- **M7 is built on the same code line and is on v6.** Whatever lands second rebases on v7 (M7's R0 checks that assert `VERSION == 6` are
  updated to `>= 6` or `7`). The producer tells the M7 orchestrator before W1.

### 4.4 Exploit cases (qa-exploit-reviewer reads `Systems/PlaytimeRewards` before the flag turns on)
| Case | Why it fails |
|---|---|
| Rejoin or server hop to reset the clock | The clock and the claimed bits are saved per UTC day; a new server continues them |
| Client clock or time-zone tricks | The client sends no time. Day = server `os.time()`; seconds = server `os.clock()` deltas, each clamped (1.5 x TICK_S), total clamped |
| Double claim (two fast taps, two servers) | `claimBusy` per player; the bit is checked again inside the `Session.mutate` on the record copy; the session lock keeps one server per save |
| Claim spam / bad payloads | Net rate 2/s; shape check first (`bad`); every refusal writes nothing |
| Claiming a gift not yet reached | `notYet`: the server's own seconds decide |
| Claim at the day change (claim yesterday's gift today) | The quote holds its day; a quote from another day is `stale`; the carry-over grants yesterday's unclaimed gifts once, guarded by the day inside the mutate |
| Anti-AFK tools (fake activity) | Possible (a client can fire a harmless remote every 2 minutes). Bounded: 8 gifts a day, worth 15 minutes of income. Accepted and stated |
| Flag off on Live, client fires the remotes anyway | `off`, nothing written; the system has no loop running |
| Save write fails | `save`, nothing granted, bit not set; the player can claim again |

## 5. Release
- **Flag:** `PLAYTIME_REWARDS = { Studio = true, Live = false }` in `Shared/Config/Features.lua`, read through `Config.Env`, forced in Studio by
  the hook `HFB_Flag_PLAYTIME_REWARDS` ("on" | "off"), enforced on the server (team rule; `m7-plan.md` W0-FLAGS).
- **`Features.lua` does not exist yet** (W0-FLAGS is M7's first task and is not built; `requirements/m7-flags.md` is not written). This feature
  needs it first, so task PTR-0 builds W0-FLAGS **to the m7-plan spec as written**: the module, `Features.on(name)` on the server, the read-only
  copy for clients, the hook, refusing remotes, and `studio/checks/Features.lua` with its `GATES` table. It lists `PLAYTIME_REWARDS` and the
  M7 names from the m7-plan list, **every one `Live = false`**. If M7's W0-FLAGS lands first, PTR-0 shrinks to adding one line. Either way this
  release changes **only** `PLAYTIME_REWARDS.Live`, never an M7 flag.
- **Quiet release** (roadmap 1b: not an event; at most one line in the next update note, "Playtime gifts: play to unlock 8 gifts a day").
- **Proposed dates:** build Wed 2 Dec; gate Thu 3 Dec; the main session saves the place and tells the manager it is ready on Thu 3 Dec; the
  manager publishes Thu 3 Dec or Fri 4 Dec, before M7 part one (Sat 5 Dec 14:00 UTC). If the gate misses Friday, it ships with M7's publish,
  still as its own flag.
- **The gate (bug-fix-build style, `release-readiness.md` "Bug-fix builds", plus this feature's rows):**
  1. The regression gate's play and edit lists: no new failure.
  2. Save checks: v6 records (empty; with Champ Roo and M7's v6 keys) load as v7 with `playtime` defaulted; a v7 record on v6 code answers
     `newer` (temp profile, nothing written); reconcile keeps `playtime`.
  3. The flag check: `PLAYTIME_REWARDS` is the only flag with `Live = true`, and its `GATES` entry names `verification/playtime-rewards.md`.
     Every M7 flag `Live = false`.
  4. The feature's scripted checks (task list) pass; the security read finds no CRITICAL or HIGH.
  5. The main session's on-screen looks at phone, tablet, desktop and the controller (or UNVERIFIED listed).
  6. Place saved; local commit in the game repo. Publishing and "Migrate to latest update" are the manager's.
- **Code-line risk:** M7 W1 (Wed) lands server code on the same line. The release is cut from a commit whose regression gate passes; if M7
  work in flight breaks it, the producer picks the last commit before it (the M7 code is flagged off either way).

## 6. UI spec (gui-designer, from the UI kit; `Ui/Rewards.lua` and `Ui/Hud.lua` / `Ui/Alerts.lua`)

### 6.1 Where (Q-PTR-4 default)
- **A tab bar at the top of the Rewards screen:** `Kit.TabBar` with two tabs, **DAILY** (everything on the screen today, unchanged) and
  **PLAYTIME** (new). The screen keeps its 640 design-px width. Built only when the client's flag copy is on; with the flag off the screen is
  byte-for-byte today's (no tab bar).
- **Which tab opens:** DAILY if today's daily is claimable; else PLAYTIME if a gift is ready; else the tab used last in this session.
- **A small "!" on the PLAYTIME tab** while `claimable > 0` (Kit.Badge, 22 px, the same red as the HUD badge), and on DAILY while the daily or a
  card is claimable, so the player knows which tab has it.
- **The HUD countdown chip:** a `Kit.Chip` (Config.UiScreens.CHIP values: H 22, icon 20) hung to the **left** of the Rewards tile, vertically
  centred, its right edge 4 design px from the tile; hidden while the Sell / DROP column shows (it would sit there), in a fight, in the
  tutorial, and when all 8 are claimed. Content: the `timer` icon and the time to the next gift (`3:12`, mm:ss under an hour). When a gift is
  ready: `cashGreen` fill, the word **GIFT!** and one Kit hop (the shared 3.0 s beat, as the badge). While not active: the icon and time
  greyed and frozen. Tapping the chip opens Rewards on the PLAYTIME tab (it is a button; touch size from `U.touchMin`).

### 6.2 The PLAYTIME tab layout (design px, 874 x 402 frame; must also fit the 640 x 300 text floor)
- **Top line (26 tall):** "Played today: 12m" on the left, "Next gift in 3:12" on the right (or "All gifts claimed! New gifts in 6h 12m").
  While held by the tutorial: "Finish the tutorial to open gifts". While paused: "Paused: move to keep the clock going".
- **Progress track (6 tall)** under the line, the daily strip's look: done part `plateBlue`, the rest `pipEmpty`, filled to seconds / 3600.
- **Gifts: 2 rows of 4 tiles**, each 132 x 92, 8 gap (4 x 132 + 3 x 8 = 552, centred in the 608 body). Row 1 gifts 1 to 4, row 2 gifts 5 to 8.
  Height: 26 + 6 + 8 + 92 + 8 + 92 + lip and gap = about 240, shorter than the DAILY tab, so the modal does not grow.
- **Tile contents** (top to bottom): the time label "2 MIN" (`TY.small`, outlined), the reward icon 44 px, the amount line (bare, as the daily
  tiles: "+$1.2K", "2x Power 5m", "2x Cash 5m"; gift 8 shows "+$X" and a second line "+2x Cash 10m"). Compact cash as `compactCash`.

### 6.3 Tile states
| State | Look | Input |
|---|---|---|
| Locked, later | `panelGrey`, icon at 0.5 alpha with a `locked` icon 20 px on its corner, amount shown (today's values from the state), label "30 MIN" | A / tap: the tile shakes (Kit.shake 4, 3) and a toast "Ready in 18:40" (info) |
| Locked, next | `panelGrey` with a `plateBlue` outline, the `timer` icon 20 px beside the label, the label is the live countdown "3:12" (client ticks each second from the state while `active`; resynced on every State) | as Locked |
| Ready | `cashGreen` fill, raised 10 px with its lip (the daily's today tile), the word CLAIM under the amount; the lowest-numbered ready tile hops (`Kit.attention` priority 80, mode "hop", the daily's numbers); others ready do not move | A / tap: claim |
| Claiming | the button disabled until the Result (6 s safety, as `claimDaily`) | none |
| Claimed | the tile dims (`Kit.shade(panelGrey, 0.9)`), the `done` icon 44 px, "CLAIMED" stamp | none |
| Gift 8 (big) | the `rewards` gift icon instead of the cash icon, a gold (`shopGold`) outline in every state | as its state |

### 6.4 The claim moment (reuse `claimMoment` from the daily: same code, same timings, 1.5 s, a tap skips to the end)
`chestClosed` shakes (sound `chest_shake`) -> `chestOpen` slams with a burst (`chest_open`; burst colours cash green and white for cash, plate
blue and white for a boost) -> the reward icon rises 34 px and its amount counts up (`Kit.countTo` with ticks, sound `cash_tick`) -> six cash
icons fly to the cash plate (cash), or the boost icon flies to the boost chip (`Kit.fly`, sound kind `fly`) -> the tile stamps CLAIMED
(`ui_stamp`). Gift 8 adds `Kit.celebrate` (sound kind `celebrate`, as the rarity reveal) after the stamp. Reduced motion: the result appears,
the stamp, no shake or flyers (as the daily). The carry-over toast is a plain `good` toast.
**Sounds:** every cue above exists in `Skins/brickbrawl/Sounds.lua` or the Kit's sound kinds. **No new sound is needed.** Optional for the
audio-specialist's Feel pass: a short soft chime when a gift unlocks during play (today the badge's own `badge` sound plays when the "!"
appears; that is the default).

### 6.5 Devices (all four required)
- **Phone (874 x 402, and the 640 x 300 text floor):** the 2 x 4 grid at 132 x 92 holds; the amount line uses `compactCash` when it would not
  fit; the HUD chip measured against the right column at 640 x 300 (no overlap with Rebirth or Settings, nothing under the jump button).
- **Tablet (iPad sizes):** same layout, scaled by the Kit; chip checked against the tablet HUD (the tutorial banner sat near the cash counter
  there today).
- **Desktop:** same; hover on a tile uses the Kit button hover; the chip is clickable.
- **Console / gamepad:** L1 opens the HUD menu (exists); the Rewards slot is reachable with the D-pad, A opens it. In the screen: the tab bar is
  the first selection row (D-pad left / right between DAILY and PLAYTIME, A selects), D-pad down enters the grid; the grid is 2 x 4 and the
  D-pad walks it (NextSelection links set per tile, wrap off); A claims a ready tile (a locked one shakes), B closes the screen. Prompts show
  the glyph of the input in use, as every screen does. Text readable from a sofa: nothing on this tab under `TY.small`.
  `docs/controls.md` gets one row per new action (open Playtime tab, move between gifts, claim) with the keyboard/mouse, touch and gamepad
  columns filled.

### 6.6 Text strings (`Names.ui.playtime`, brickbrawl; the stub skin mirrors the keys)
`tabDaily = "DAILY"`, `tabPlaytime = "PLAYTIME"`, `played = "Played today: {time}"`, `nextIn = "Next gift in {time}"`, `at = "{m} MIN"`,
`claim = "CLAIM"`, `claimed = "CLAIMED"`, `chipReady = "GIFT!"`, `allDone = "All gifts claimed! New gifts in {time}"`,
`held = "Finish the tutorial to open gifts"`, `paused = "Paused: move to keep the clock going"`, `readyIn = "Ready in {time}"`,
`cash = "+{cash}"`, `boostPower = "2x Power {n}m"`, `boostCash = "2x Cash {n}m"`, `carryOver = "Gifts from yesterday: +{cash}"`,
`reasonNotYet = "Not ready yet."`, `reasonClaimed = "Already claimed."`, `reasonState = "Not right now."`, `reasonSave = "Couldn't save. Try again."`,
`timeMS = "{m}:{s}"`, `timeHM = "{h}h {m}m"`, `timeM = "{m}m"`.
Plain wording for a young audience: no "hurry", "last chance" or "don't miss"; every countdown is accurate (it pauses when the clock pauses,
and the day-reset countdown ends when gifts really reset). `vault/roblox-docs/monetization-presenting-offers.md` (checked 2026-11-19).

## 7. Icons
House style (from `assets-src/icons/` and `assets-src/icons/m5/_sheet-raw.png`): chunky pixel / voxel "Brick Brawl" sticker icons, a thick
black outline, a white sticker border, saturated flat colours with a light stud grid on the faces, read at 48 px.

| # | Icon | Where | Size | Shows | Reuse? |
|---|---|---|---|---|---|
| 1 | PLAYTIME tab icon | the tab bar | 28 px | a stopwatch | **Reuse `Icons.timer`** (90427216800712) |
| 2 | HUD chip clock | the countdown chip | 20 px | a stopwatch | **Reuse `Icons.timer`** (check legibility at 20 px on the phone look; it is a bold red ring and reads) |
| 3 | Next-gift clock | the next locked tile | 20 px | a stopwatch | **Reuse `Icons.timer`** |
| 4 | Cash gift | gifts 1, 3, 5, 7 | 44 px | cash | **Reuse `Icons.cash`** |
| 5 | 2x Power gift | gifts 2, 6 | 44 px | the 2x Power boost | **Reuse `Icons.power2x`** |
| 6 | 2x Cash gift | gift 4 | 44 px | the 2x Cash boost | **Reuse `Icons.cash2x`** |
| 7 | The big gift | gift 8 | 44 px | a red gift box with a gold bow | **Reuse `Icons.rewards`** (127656041440349) |
| 8 | Claim moment | the claim | 44 px | closed and open chest | **Reuse `Icons.chestClosed` / `Icons.chestOpen`** |
| 9 | Locked corner | locked tiles | 20 px | a padlock | **Reuse `Icons.locked`** |
| 10 | Claimed | claimed tiles | 44 px | a tick | **Reuse `Icons.done`** |
| 11 | OPTIONAL: "playtime gift" | the tab and the chip, instead of the plain stopwatch | 28 / 20 px | the red gift box with a small stopwatch on its front corner | New, **skippable** (rows 1 and 2 cover it) |

**Count: 10 reused, 0 required new, 1 optional new.** Generations needed: **0**. With the optional one: **1** generation (estimate its credit cost
first; the balance is about 2 credits). If it is made, it is cut and outlined like the M5 sheet, put through FigCraft, uploaded to the group,
added to `Icons.lua` as `playtimeGift` and to `team/assets.md`.
**Higgsfield prompt for #11 (only if the manager wants it):**
> Single game UI icon, chunky pixel-voxel sticker style, a bright red gift box with a yellow ribbon and bow, a small red-and-white stopwatch
> overlapping the bottom-right corner of the box, thick black outline around every shape, white sticker border around the whole icon,
> flat saturated colours with a faint square stud grid on the faces, small yellow four-point sparkle top right, centred, front view, no
> text, no shadow, plain light grey background, readable at 48 pixels.

No icon shows anything that is not in the game (cash, the two boosts, the gift and chest the Rewards screen already uses).

## 8. Analytics (fits `Config.Analytics`; names are frozen once live, so these are final)
- **Recurring funnel `Playtime`** (the 9th of 10, with Onboarding; M7 adds none), session `"<userId>-<utcDay>"`, steps = unlocks measured
  by the server, in order: `Reached2m`, `Reached5m`, `Reached10m`, `Reached15m`, `Reached20m`, `Reached30m`, `Reached45m`, `Reached60m`. This
  is the active-minutes distribution per day: the number the "highly engaged" goal is about.
- **Custom event `PlaytimeClaimed`** (16 of 100): value = gift index (1..8); fields `how` (`tap` | `carryOver`), `rebirthBucket`
  (`Analytics.BUCKETS`). Logged once per grant.
- **Economy SKUs** (Source, `TimedReward`, Cash): `playtime_g1`, `playtime_g3`, `playtime_g5`, `playtime_g7`, `playtime_g8` (the cash part).
- **First time:** add `FirstPlaytimeClaimed` to `Analytics.FIRST_TIME` (value = minutes into that session).
- **Not logged:** pauses and every tick (rate budget). `tools/check_analytics.py` is updated to accept the new names.

## 9. Tasks for the build (one pass)
| Id | Task | Role (model) | Depends on | Files |
|---|---|---|---|---|
| PTR-0 | `Features.lua` per W0-FLAGS spec, `PLAYTIME_REWARDS` + M7 names all `Live = false`, hook, client copy, `studio/checks/Features.lua` with `GATES`; or one line if W0-FLAGS already landed | tech-lead + scripter (opus) | - | `Shared/Config/Features.lua`, `studio/checks/Features.lua`, `Shared/TestHooks.lua`, `test-hooks.md` |
| PTR-1 | Save v7: key, defaults, PROTECTED, CLAIMS, reconcile list, validator, `Rebirth.KEPT`, `Migrations.steps[6]`, its check (v6 -> v7, v7 on v6 code = newer) | data-engineer (opus) | - | `Data/Schema.lua`, `Data/Migrations.lua`, `Config/Rebirth.lua`, `studio/checks/Saving*.lua` |
| PTR-2 | `Config/PlaytimeRewards.lua` (section 3), `Net.lua` family + `Net.onActivity`, `Systems/PlaytimeRewards.lua` (tick, activity, day roll, carry-over, State, Claim, Result), analytics names, `Main.server.lua` start behind the flag | scripter (opus) | PTR-0, PTR-1 | as named |
| PTR-3 | The PLAYTIME tab, tile states, claim moment reuse, the HUD chip, Alerts term, tab badges, `Names.ui.playtime` (+ stub), `docs/controls.md` rows | gui-designer (sonnet) | PTR-2's Net payloads (can start on a stub State); **after REL-RWD-2 lands** (same files) | `Ui/Rewards.lua`, `Ui/Hud.lua`, `Ui/Alerts.lua`, `Config/Alerts.lua`, `Skins/*/Names.lua`, `docs/controls.md` |
| PTR-ECON | Re-run `tools/m5_design_numbers.py` with the ladder (1 h a day, 20 min a day; first rebirth time before and after); set `CASH_SCALE` if the first rebirth moves more than 20% | game-designer (opus) | - | `requirements/playtime-rewards.md` section 2.5 |
| PTR-SEC | Security read of `Systems/PlaytimeRewards` and the remotes against section 4.4 | qa-exploit-reviewer (opus) | PTR-2 | `audits/playtime-rewards-security.md` |
| PTR-GATE | Run section 5's gate, write `verification/playtime-rewards.md`, save the place, local commit; tell the manager it is ready | main session + producer (sonnet) | all | - |

**In parallel:** PTR-0, PTR-1 and PTR-ECON at once; then PTR-2 (needs 0 and 1) while PTR-3 starts on a stub state; PTR-SEC after PTR-2.

**Scripted checks** (`studio/checks/PlaytimeRewards.lua`, PASS / FAIL lines; hooks: `HFB_DailyDay`, `HFB_Flag_PLAYTIME_REWARDS`, a new
`HFB_PlaytimeSeconds` that sets today's seconds, listed in `test-hooks.md`):
a. Flag off: no State sent, Claim answers `off`, no tab or chip built, the system has no loop. Flag on: State on join.
b. Seconds grow only while active: still for IDLE_S -> stops; one remote or a 4-stud move -> resumes. Tick delta clamped.
c. Each gift unlocks at its `at`; `notYet` before; claim grants the quoted cash (= `cashFor(income, minutes x CASH_SCALE, min)`) and boost
   time; second claim `claimed`; 20 claims in a second -> one grant.
d. Rejoin (a new session with the same saved record) keeps seconds and bits; `HFB_DailyDay` + 1 -> carry-over grants the unlocked unclaimed
   gifts once, then resets to 0 / all locked.
e. Tutorial: seconds count, Claim `state`, `claimable` 0 until `tutorialDone`.
f. Fight: Claim `state`; carrying: Claim ok.
g. Save: a forced write failure grants nothing and sets no bit. v6 -> v7 load; v7 on v6 code = `newer`. Rebirth keeps `playtime`.
h. Badge: `Alerts` lights only with `claimable > 0`; never in the tutorial; off after the last ready claim (extend `RewardsBadge.lua`).
i. UI: ScreensRewards / TextFit rows for the PLAYTIME tab at 874 x 402 and 640 x 300 (no clipped text, no overlap), the chip against the HUD
   columns, gamepad selection links (Gamepad check), CheckSkin, check_skin, check_guard, check_analytics.

**On-screen checks for the main session** (computer use, holding `computer` then `studio`): the tab and the chip on the phone emulator
(874 x 402), tablet (iPad Air), desktop window; a claim moment on each kind (cash, boost, the big gift); the chip greying when standing still;
the controller path (L1, D-pad to Rewards, A, D-pad across tabs and the grid, A claims, B closes) in the Controller Emulator, or UNVERIFIED with
the steps for the manager.

**UNVERIFIED until the published game:** the real UTC day change in a live server with real players; a v7 publish with "Migrate to latest
update" and an old v6 server's temp profile; analytics arriving in the Creator Dashboard (funnel, custom event, SKUs); performance of the tick
in a full 8-player server on a phone; a real console. These go into `two-device-checklist.md`.

**Quality passes:** Function (PTR-2, PTR-3), Friction (gui-designer and game-designer: a new player on a phone finds and claims gift 1 with no
explanation), Feel (the reused claim moment; audio-specialist confirms the cues fire), Look (art-director against the style guide), the
manager's playtest (whether the pace of gifts feels right: questions below).

**Questions for the manager's playtest:** Did you notice the first gift without being told? Did the countdown make you want to stay to the next
one? Is 60 minutes for the last gift too far? Did any gift feel too small to bother?

## 10. Assumptions and what only data can settle
- Income figures are the M5 paper run's, not live numbers; live players are slower. The ladder's minutes are guesses at session length; the
  `Playtime` funnel's drop-off between steps will say whether 30 / 45 / 60 are reachable. Revisit at the first `/retro`.
- Whether an idle pause of 3 minutes is right (too short punishes players reading the shop; too long counts AFK) shows in the funnel and in
  how often state flips to `active = false` (debug print in Studio only).

## Suggestions from the vault (optional; the manager picks; none is in the plan above)
- **A streak that rewards without punishing a miss** (`vault/patterns/earn-the-return-without-manufactured-loss.md`, multi-source, promoted):
  the daily track already pauses on a missed day; the playtime ladder already carries unlocked gifts over. No more is suggested here.
- **Show the next gift on the end-of-session moment** (`vault/patterns/end-the-first-session-wanting-more.md`, docs, promoted): when a player
  opens Settings or the leave path, nothing changes today; a one-line "Next gift at 30 min" on the Rewards screen is all the design does.
  A leave-time reminder is possible but not proposed (it reads as pressure to a young audience).
- **A reward panel that counts up and names the outcome** (`vault/patterns/run-result-panel-count-up-named-outcome-personal-best.md`,
  **unverified**): the reused claim moment already counts up; a "best day: 60 min" line would be new and is not built.
