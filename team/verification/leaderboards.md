# Weekly leaderboards: verification (server side)

The manager, 2026-12-01: "now lets add 3 different leaderboards that we can publish right away. time played, most power, and most cash
earned. this week. work on it now." Server built by scripter-leaderboards (opus), 2026-12-01; the hub boards and their display by
builder-leaderboards. Flag `LEADERBOARDS` is **off for Live** (`Shared/Config/Features.lua`); the main session flips it after the gate.
This file holds no gate line yet: the main session adds `GATE: PASS` only when the gate (server rows below, the display's rows and the
on-screen checks) has passed (`tools/check_features.py` reads it).

## Contract

Remote: `ReplicatedStorage.Remotes.Leaderboards.State` (`Net.get("Leaderboards", "State")`), family `Leaderboards`, kind event, dir both.
It is the whole family: no c2s remote changes a score.

- **s2c, to the owner**, sent: at join (after the player's own three values are read), after every refresh of the server's cached top
  lists (one send per refresh per player; a refresh every 90 s + 0..30 s random), at the week rollover (with the next refresh, about 5 s
  later), and as the answer to the c2s request. Flag off: never sent.
  ```
  { weekId: number, endsAt: number, boards: { time: B, power: B, cash: B, bosses: B } }
  B = { top: { { rank: number, userId: number, name: string, value: number } },   -- 0..10 rows, rank order 1..n
        you: { value: number, rank: number?, beyond: boolean } }
  ```
  - `weekId` = `floor((unix - 345600) / 604800)`: UTC weeks from Monday 00:00. `endsAt` = unix seconds (os.time) of the next Monday
    00:00 UTC, when every board resets (a new week = new stores).
  - `value` = a whole number 0..2^53. `time` = seconds played this week; `power` = the highest Power held this week; `cash` = cash
    earned this week; `bosses` = bosses captured this week (a whole count). The client formats power and cash with `Counters.short` (the HUD's rule), time as hours and minutes.
  - `name` = the player's display name, or `""` when it could not be resolved (banned or deleted account, the name service down, no
    earlier name cached): **the client shows the skin's fallback word for `""`** (the only change from the brief's draft, which said
    "Player": a display word belongs in the skin, team/CLAUDE.md "Rules for this game").
  - `you.value` = this player's LIVE value as this server knows it now (the store's last known value + what it has not written yet), so
    the "YOU" row moves as they play and can be ahead of the same player's row in `top` by up to one flush (60 s).
  - Own rank (the manager, 2026-12-01: "maybe at bottom it shows the rank of the player themselves"): each refresh fetches the top **100**
    of each board (one `GetSortedAsync` page of 100), sends only the first 10 rows in `top` (only those are named), and sets
    `you.rank` (1..100) when the player is within the 100. The rank comes from the cached list, so it can lag the live `you.value` by one
    refresh (up to 120 s); that is expected.
  - `you.beyond = true` when the player's value is above 0 and they are not in a FULL fetch of 100: the board shows "100+".
    `you.value = 0`: no rank, `beyond = false`. A value above 0 that is absent from a list SHORTER than 100 (its first write has not
    landed yet): no rank, `beyond = false`, until the next refresh (a small deviation from "not in the 100 = beyond": with fewer than 100
    players on the board the player is not really past 100).
  - `userId < 0` only for Studio stand-ins and the `HFB_LbFake` hook (no avatar thumbnail for those).
- **c2s** `{}` (extra keys ignored): "send me the board again". Net rate 1/s, and at most one answer per player per 10 s
  (`Config.Leaderboards.REQUEST_COOLDOWN_S`); re-sends the cached payload, reads nothing. Marked `passive` in Net: it is not activity
  for the playtime clock (so a poll can never keep the time board counting). The display does not need it (it sends nothing). Flag off:
  no answer.

Flag: `Config.Features.LEADERBOARDS` (server `Features.on`, the client's copy `Features.client("LEADERBOARDS")` for drawing).
Numbers: `Shared/Config/Leaderboards.lua` (ids and numbers only). Words: the skin (builder-leaderboards).

## Definitions (TEAM CALLs LB-1..3, `decisions.md`)
- `time`: deltas of the playtime rewards' active clock (`PlaytimeRewards.secondsToday`), so the same idle rule applies: no movement of
  4 studs and no accepted remote for 180 s stops it (AFK does not count); while `PLAYTIME_REWARDS` is off, plain connected seconds.
- `power`: the highest Power seen this week, from every Profile `power` change and a 5 s sample. A rebirth does not lower it.
- `bosses` (TEAM CALL LB-4, added 2026-12-01 on the manager's "maybe add a fourth leaderboard with some kind of stat too"): +1 each time
  the player wins a fight and its boss goes onto their head (`Fight.onEnd` "win" and `Carry.get` = carrying, origin "fight", the same
  creature; counted once per carried uid, so a re-grab after a drop never counts again). A Titan win counts as one. A boss from a reward,
  spin, pack, the crate, a spot or a test hook (GrantBoss) never passes through a fight win and does not count; selling or dropping it
  later does not subtract. No edit to Fight or Carry (both public API).
  **What the board rewards (for the manager):** the fastest legitimate rate, from the config (not measured): a player far above a boss's
  Power wins it in one release huss (about 1 to 2 s), presses DROP (instant; a carried boss blocks the next fight), and walks to the
  next live boss of the zone (3 to 4 live per zone, a captured one back in 3 s, `Config.Zones` RESPAWN_S; walk 24 studs/s): about one
  capture every 5 to 6 s, 10 to 12 a minute, 600 to 700 an hour, on the weakest zone-1 boss. Farming that is real play (allowed);
  dropping the boss throws its income away, so it trades base growth for rank.
- `cash`: every applied profile change whose cash rose more than its `boughtCash` rose (`Session.onEarned`, a new public hook in
  `Data/Session`): income collected, offline income, sells, daily and playtime rewards, tutorial cash. Robux cash (cash packs, the starter
  pack's cash) raises both alike and never counts; spends never subtract.

## Stores and writes
- One OrderedDataStore per board per week: `HFB_<Env>_LB_<board>_<weekId>` (Live this week: `HFB_Live_LB_time_2969`,
  `HFB_Live_LB_power_2969`, `HFB_Live_LB_cash_2969`, `HFB_Live_LB_bosses_2969`; week 2969 ends Monday 2026-12-07 00:00 UTC). Studio: `HFB_Studio_LB_...`; in Studio
  with `HFB_SaveOff` or `HFB_AgentGuard` set, a memory stand-in instead (nothing written anywhere).
- Key `player_<userId>` (the user id a plain substring like the save's keys, for erasure requests; deviation from "key = the user id").
- Writers, one path per value: time, cash and bosses = `IncrementAsync(key, whole delta)` of what THIS server counted and has not sent (never a
  total, so a stale server can't overwrite and a player on two servers in a row adds up); power = `UpdateAsync` that only raises (returns
  nil = cancel when the stored value is already as high). The fraction left over is kept for the next flush.
- When: every 90 s per player (`FLUSH_S` 60 -> 90 with the fourth board, for the budget) (first flush staggered at random), at leave (background, 3 tries 3 s apart), at the week rollover (the old
  week's bucket to the old week's stores, 3 tries), at shutdown (BindToClose waits up to 15 s). A failed write keeps the delta for the
  next flush; the most a crash can lose is the last unflushed 90 s.
- Reads: each player's three values once at join (display only; retried every 30 s if it failed); the three top-10 lists per server
  every 90 s + 0..30 s jitter; names through `UserService:GetUserInfosByUserIdsAsync` for ids not cached (6 h), players in the server
  by their `DisplayName`.

## Budget maths (per server, defaults; `roblox-data` limits table; 8 players a server; FOUR boards)
| Request | Budget per minute | Our use per minute at 8 players | At 1 player |
|---|---|---|---|
| Ordered write (Increment, Update) | 30 + 5 x 8 = **70** | flushes every 90 s: 8 x up to 4 (time, cash, bosses; power only if the peak rose) x 60/90 = **21.3**; everyone leaving in the same minute 8 x 4 = **32**; total **53.3** (76%) | 2.7 + 4 = 6.7 of 35 |
| Ordered list (GetSortedAsync, one page of 100 per board) | 5 + 2 x 8 = **21** | 4 boards / 90..120 s = **2.7** (a page of 100 is still one request) | 2.7 of 7 |
| Ordered read (GetAsync) | 60 + 40 x 8 = **380** | joins: 4 per join, 8 joins = **32** | 4 of 100 |
With a 60 s flush it would have been 32 + 32 = 64 of 70 (91%), too tight for a rollover in a busy minute, so the flush interval went
to 90 s (nothing dropped). A write is only made for a board with a whole delta (bosses usually 0 or a few), so real use is lower.
- Per key: at most one write per key per 60 s from a server, plus one at leave; Roblox allows one write per key per 6 s.
- Before each call the server reads `GetRequestBudgetForRequestType` (ordered write / read / list, by whichever enum name the engine
  has) and skips the call (kept for the next flush) when it is under 1: a throttled server never queues a backlog.
- Name lookups: one batched call per refresh for the ids not cached, only for the 10 rows shown per board (at most 40, usually 0).
- Payload: still 10 rows per board (about 2 KB as JSON with 10 fake rows); the 100 are kept on the server only.
- Experience-wide: 3 lists per server per 90 s; at 100 servers 200 lists a minute across the game, well under the ordered list
  experience limit (5 + 2 x CCU).

## Values
Whole numbers, `floor`, clamped to 0..2^53 (`Config.Leaderboards.VALUE_MAX`), the largest integer a Luau number holds exactly
(TEAM CALL LB-S-2). No log scale: cash in this game is far below 2^53 (9.0e15); the HUD shortens with K/M/B/T and the board uses the
same `Counters.short`.

## Test hooks (`team/test-hooks.md`)
`HFB_LbWeek` (a week id; next week = rollover now), `HFB_LbFake` (1..10 fake rows per board; nothing written), `HFB_LbRefresh` (fetch
and send now). Feature flag hook `HFB_Flag_LEADERBOARDS`.

## Server checks: `studio/checks/Leaderboards.lua` (edit mode, stand-ins, memory boards)
Rows, by the brief's exploit and abuse cases:
| Case | Row |
|---|---|
| a client cannot raise a score | F1, F2 (the only c2s re-sends; a payload with values changes nothing; 10 s cooldown) |
| bought cash does not count | E2 (cash pack), E3 (starter pack), E4 (spends), E5 (mixed mutate) |
| AFK farming of time | C2 (idle 180 s stops it, with the playtime clock), C3 (a clock jump clamped), C4 (stalled tick clamped); Net `passive` (A1) |
| a rebirth does not lower power | D2, D3, D4 (store only rises) |
| rejoin and server hop do not double count | G1, G2, G3, G4 |
| unresolved name does not break the list | H1, H2 |
| bosses: a client cannot add a capture | F2 (no c2s writes), S1..S4 (only a server fight win with the boss on the head counts; loss, run, crate/spot/granted, another creature, nothing on the head: 0) |
| bosses: Titan = 1, a re-grab or second call does not double, a late carry still counts | S2, S5, S6 |
| bosses: flush and rejoin do not double count | S7, S8, S9 (and G1..G4 for the shared write path) |
| the player's own rank | R1 (rank 11, names asked for the 10 shown only), R2 (rank 100), R3 (101+: beyond), R4 (value 0), R5, R6 (short list) |
| week rollover while online | I1, I2, I3, I4 |
| DataStore failure | J1 (last list kept), J2, J3 (deltas kept, sent next flush) |
| flag off | B1 |
| contract, week maths, clamp, payload, hooks, budget | A1..A5, K1..K5 |

Results: see "Check results" below.

## Check results (scripter-leaderboards, 2026-12-01, Studio MCP, `studio` lock held)
One DevSync (223 files). `HFB_AgentGuard` armed, `HFB_SaveOff = true` before every Play, stand-in stores only (the gate's StandIn and
the PlayersCheck store; the boards on the memory stand-in); the manager's profile never loaded.
| Check | Result | Notes |
|---|---|---|
| `checks/Leaderboards.lua` (edit) | **48/0**, three runs | every row above |
| `checks/Leaderboards.lua` after the own-rank change (top 100, `you.beyond`) | **54/0** | R1..R6 new; Features 14/0 again |
| `checks/Leaderboards.lua` with the fourth board `bosses` (FLUSH_S 90) | **63/0** | S1..S9 new, K1/K4 for four boards; Features 14/0 |
| CoreLoop/a, CoreLoop/b (play, GateRun, SaveOff, stand-in store) | 20/0, 36/0 | the real fight win in it: `Fight.stats.ended.win` +1, `captures` +1, the player's `boards.bosses.you.value` = 1 |
| `checks/Features.lua` (edit) | 14/0 | LEADERBOARDS flag audited |
| `checks/PlaytimeRewards.lua` (edit) | 45/0 | A0 now `FAMILY_COUNT >= 18` (LB-S-7) |
| Saving/a (play, GateRun) | 60/0 rows (+1 gate row "hook left armed: HFB_WorldHubLog") | that attribute was left by another agent's WorldHub run before mine, the same known row as in `release-2026-12-01-gate.md`; cleared at the end |
| Base/a, Base/b (play, GateRun: places, sells, collects, income) | 39/0, 15/0 | the earned-cash hook in every mutate broke nothing |
| Live loop (play, SaveOff) | pass | `enabled=true loop=true tracked=true sends=2 refreshes=2 weekId=2969 endsAt=1796601600 you.time=5`, remote `Remotes.Leaderboards.State` exists, memory backend in use |
| `tools/check_features.py`, `check_guard.py`, `check_skin.py` | 0 problems, 0 without guard, 0 hits | |
End state: Workspace attributes `HussForBosses` only; no TmpChecks, no FeatureFlags folder; nothing saved, published or committed.

## UNVERIFIED until the published game
- The bosses rate stated above (5 to 6 s a capture) is from the config, not measured in play.
- Real OrderedDataStores: the lists across servers (two servers, two accounts), `IncrementAsync` / `UpdateAsync` returns, throttling
  under the budget, the real `GetUserInfosByUserIdsAsync` answers. The checks use the memory stand-in.
- A real week rollover at Monday 00:00 UTC on a live server (checked with `HFB_LbWeek` only).
- BindToClose flushing on a real server shutdown.
Test plan (two devices, after the flag is on for Live): play 3 minutes on account A in server 1, collect income, rebirth if possible;
join account B in another server; after 2 minutes both boards show A and B with time about 3 min, A's peak Power, A's earned cash; buy a
cash pack on B (if wanted) and see B's cash row not move; A leaves and joins B's server: A's time continues, not doubled.

## Release gate, 2026-12-01 evening (main session)
- Server rows: `checks/Leaderboards.lua` 63/0; in the evening regression gate Leaderboards and LeaderboardsUi 0 fail, Features 14/0,
  Saving a to e, CoreLoop a and b, Base a and b all 0 fail (`release-2026-12-01-evening-gate.md`).
- On screen (main session, play mode, stand-in profile, `HFB_LbFake = 10`, 20:19): all four boards stand on the old stall spots and
  read TIME PLAYED, MOST POWER, MOST CASH EARNED, BOSSES CAPTURED; five rows each, "THIS WEEK", "Resets in 4d 19h", the gold own
  row ("No score yet" on a fresh profile). The bosses board seen close up for the first time.
- Still UNVERIFIED until the published game: everything in the section above (real OrderedDataStores across servers, the week
  rollover, BindToClose). The two-device plan above stands.

GATE: PASS (with the unverified items above; flag on for Live for the manager's evening publish of 2026-12-01)
