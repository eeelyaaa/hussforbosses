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
-- PTR-2 (scripter, TEAM CALL PTR-S-3): how many recent quotes a player keeps, so a claim made with the key of a State sent a moment
-- before a newer one (an unlock, a pause) is still honoured at its own amounts instead of answering 'stale'.
PlaytimeRewards.QUOTES_KEPT = 3

return PlaytimeRewards
