--!strict
-- Config.Leaderboards: the three weekly boards (scripter-leaderboards, 2026-12-01; team/verification/leaderboards.md).
-- Ids and numbers only; the boards' words are in Skins/<skin>/Names (the display agent's). Flag: Config.Features.LEADERBOARDS.
-- Tests override at runtime; never edit this file for a test.
local Leaderboards = {}

-- The board ids, in display order (the payload's boards keys). TEAM CALLs LB-1..3 define them (team/decisions.md).
Leaderboards.BOARDS = { "time", "power", "cash", "bosses" } -- bosses = bosses captured this week (TEAM CALL LB-4, 2026-12-01)

-- The week: the UTC week, Monday 00:00 UTC to the next Monday. weekId = floor((unix - WEEK_EPOCH) / WEEK_S); the epoch is
-- Monday 1970-01-05 00:00 UTC (unix 345600; 1970-01-01 was a Thursday). A new week = a new weekId = new stores (the reset).
Leaderboards.WEEK_EPOCH = 4 * 86400
Leaderboards.WEEK_S = 7 * 86400

-- OrderedDataStore name: "HFB_<Config.Env>_<STORE_BASE>_<board>_<weekId>" (e.g. HFB_Live_LB_cash_2917). Key: KEY_PREFIX .. userId
-- (the user id stays a plain substring, like the save's keys, so erasure requests match).
Leaderboards.STORE_BASE = "LB"
Leaderboards.KEY_PREFIX = "player_"

Leaderboards.TOP_N = 10 -- rows sent (and named) per board
Leaderboards.RANK_N = 100 -- rows fetched per board per refresh (one GetSortedAsync page): the player's own rank when within them, else "100+" (you.beyond)
Leaderboards.TICK_S = 5 -- the server's sampling step (time and power)
Leaderboards.MAX_TICK_MULT = 1.5 -- a time sample adds at most (wall seconds since the last sample + TICK_S) x this (playtime source), or TICK_S x this (connected)
Leaderboards.FLUSH_S = 90 -- each player's pending increments are written this often (and at leave, rollover, shutdown); 60 -> 90 with the 4th board (budget)
Leaderboards.REFRESH_S = 90 -- each server fetches the three top lists this often
Leaderboards.REFRESH_JITTER_S = 30 -- + a random 0..this, per server, on the first fetch and each refresh (servers do not align)
Leaderboards.REQUEST_COOLDOWN_S = 10 -- the c2s State request: at most one answered per player per this many seconds
Leaderboards.NAME_CACHE_S = 6 * 3600 -- a resolved display name is kept this long
Leaderboards.READ_RETRY_S = 30 -- a failed join read of a player's own values is tried again after this
Leaderboards.SHUTDOWN_WAIT_S = 15 -- BindToClose waits at most this for the last flushes
-- The largest value stored: 2^53, the largest whole number a Luau number holds exactly. Values are floor()ed and clamped to
-- 0..VALUE_MAX before every write (TEAM CALL LB-S-2: a plain integer, no log scale; cash in this game stays far below it).
Leaderboards.VALUE_MAX = 2 ^ 53
-- time: "playtime" = the playtime rewards' active clock (Systems/PlaytimeRewards.secondsToday deltas; idle 180 s stops it) while
-- PLAYTIME_REWARDS is on; "connected" = wall time in the server. TEAM CALL LB-1.
Leaderboards.TIME_SOURCE = "playtime"

return Leaderboards
