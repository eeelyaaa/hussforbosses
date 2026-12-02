--!strict
-- Config.Underdog: the UNDERDOG! callout (requirements/roadmap/m7-spec.md 6.4; contract requirements/m7-contract.md section 3).
-- The ratio is NOT here: one source, Config.Data.HISTORY.UNDERDOG_RATIO (2; the save's stats.underdogs uses the same number).
-- No reward: nothing to farm. R0-2 stub (tech-lead, 2026-12-02). Flag UNDERDOG. Nothing reads this module until W2.
local Underdog = {}

Underdog.PLAYER_GAP_S = 300 -- one server-wide banner per player per 5 minutes (the winner's own always plays)
Underdog.SERVER_GAP_S = 20 -- one Underdog banner per server per 20 s; extra ones are DROPPED, not queued
Underdog.NOT_FOR = { "giant", "tutorial" } -- the giant (always 1.5x) and the tutorial's fights never count
Underdog.RATIO_SENT_X = 10 -- Events.Announce count = floor(ratio x 10) (the client shows one decimal)

return Underdog
