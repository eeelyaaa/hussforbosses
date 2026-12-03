--!strict
-- Config.Underdog: the UNDERDOG! callout (requirements/roadmap/m7-spec.md 6.4; contract requirements/m7-contract.md section 3; numbers
-- requirements/m7-numbers.md 1.5: all OK). The ratio is NOT here: one source, Config.Data.HISTORY.UNDERDOG_RATIO (2; the save's
-- stats.underdogs uses the same number, through History.infoFrom). No reward: nothing to farm.
-- R0-2 stub (tech-lead); filled by scripter C, M7 W2 (2026-12-02). Flag UNDERDOG. Server: Systems/Underdog.
local Underdog = {}

Underdog.PLAYER_GAP_S = 300 -- one server-wide banner per player per 5 minutes (the winner's own always plays)
Underdog.SERVER_GAP_S = 20 -- one Underdog banner per server per 20 s; extra ones are DROPPED, not queued
Underdog.NOT_FOR = { "giant", "tutorial" } -- the giant (always POWER_MULT x, 2 since M7R2-H) and the tutorial's fights never count
Underdog.RATIO_SENT_X = 10 -- Fight.State underdog and Events.Announce count = floor(ratio x 10) (the client shows one decimal)
Underdog.COUNT_MAX = 999 -- the sent number is clamped here (99.9x); the ratio itself is capped by Fight at 1e6

return Underdog
