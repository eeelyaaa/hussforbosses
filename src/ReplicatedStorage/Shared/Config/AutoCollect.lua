--!strict
-- Config.AutoCollect: the Auto Collect pass (R$ 99; requirements/auto-collect-pass.md, 2026-12-01). Behind the feature flag
-- Config.Features AUTO_COLLECT. Read as Config.AutoCollect (Config/init requires every child). Tests override at runtime;
-- never edit this file for a test.
local AutoCollect = {}

-- The pass key (Ids.PASSES; its Roblox id is Config.Shop.IDS.pass_auto_collect, 0 = stand-in, no call).
AutoCollect.PASS = "pass_auto_collect"
-- One server loop: every EVERY_S seconds each owner in the server has every pad of their placed bosses collected (one mutate).
AutoCollect.EVERY_S = 10
-- While a "While you were away" summary is pending, nothing is auto collected; once it is this old the server pays it through
-- Offline.collect (the one offline path: it cannot pay twice) and the panel closes as on a Collect press.
AutoCollect.OFFLINE_WAIT_S = 30
-- Nothing is auto collected before the player's first walk-over collect (funnel flag FirstCashCollected): the tutorial's pad
-- step still teaches walking over a pad.
AutoCollect.NEEDS_FIRST_COLLECT = true
-- Client feedback limits (Base.AutoCollected): at most one "+$N" pop at the counter per FEEDBACK_MIN_S, the collect sound at
-- most once per SOUND_MIN_S. The server sends one event per tick with amount > 0; the client applies these.
AutoCollect.FEEDBACK_MIN_S = 10
AutoCollect.SOUND_MIN_S = 60
-- Analytics: the auto_collect economy source is summed per player and sent at most once per ANALYTICS_EVERY_S (and on leave).
AutoCollect.ANALYTICS_EVERY_S = 60
-- A player's collects are at least this fraction of EVERY_S apart (the loop's ticks and the one at a purchase together).
AutoCollect.MIN_GAP_FRACTION = 0.9

return AutoCollect
