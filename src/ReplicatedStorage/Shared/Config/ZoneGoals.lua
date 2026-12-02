--!strict
-- Config.ZoneGoals: the next-zone chip, "ZONE n READY" and TOO STRONG (requirements/roadmap/m7-spec.md 6.1 to 6.3; contract
-- requirements/m7-contract.md section 3). Thresholds are NOT copied here: zone n's threshold is Config.Zones.POWER of its anchor
-- (Ids.creature(n, 1)); past the last live zone the chip shows Config.Rebirth.REQUIRED[rebirths + 1]. No zone is locked.
-- R0-2 stub (tech-lead, 2026-12-02). Flag ZONE_GOALS. Nothing reads this module until W2.
local ZoneGoals = {}

ZoneGoals.FIRST_GOAL_ZONE = 2 -- zone 1 has no READY (the tutorial teaches it)
ZoneGoals.READY_FLAG = "ZoneReady" -- profile.flags["ZoneReady" .. n] = true, once per zone per player, ever
ZoneGoals.ARROW_S = 60 -- the guide arrow points at the gate until the player enters or this passes
ZoneGoals.WAIT_FOR = { "fight", "carry", "prompt" } -- READY waits for these to end; never in the tutorial
ZoneGoals.TOO_STRONG_BAND = "impossible" -- Ids.BANDS: more than 3x the player's Power; the fight still starts, no confirm

return ZoneGoals
