--!strict
-- Config.Specials: the rules every special shares (Champ Roo, the giant, the red panda): stars and per-special rows
-- (requirements/roadmap/m7-spec.md 1.3, 2.1, 2.3; contract requirements/m7-contract.md section 3).
-- Which TIER a special earns like is Ids.SPECIAL_TIERS (what Ids.parseCreature answers; one source). The day-7 block
-- Config.Rewards.DAY7 keeps Champ Roo's M6 keys as they are (a check asserts they agree with ROWS.sp_champ).
-- R0-2 stub (tech-lead, 2026-12-02). Nothing reads this module until W1 (scripter A: stars in Systems/Income).
local Specials = {}

Specials.STAR_STEP = 0.25 -- +25% of the special's OWN income per star ...
Specials.STARS_MAX = 4 -- ... at most four (x2 at four stars); = Config.Data.LIMITS.specialStars (a check asserts it)

-- Per special. incomeMult x the base of its tier in the owner's best placed zone (B, Income.bestZone); height on a spot (studs);
-- flag = the feature flag that must be on for the special to be granted (nil = shipped).
Specials.ROWS = {
	sp_champ = { incomeMult = 1.0, height = 9, flag = nil },
	sp_giant = { incomeMult = 1.0, height = 9, flag = "GIANT" }, -- height: W0-GD sets with the art-director
	-- the red panda Rascal Ringtail (spec 2.3; m7.5-contract.md section 5; Systems/RedPanda): earns like a Rare (Ids.SPECIAL_TIERS 3) of B
	-- x incomeMult x stars; collectEveryS = the runner's interval (hook PandaEvery), dashS = seconds between the PandaRun signal (the
	-- clients start the dash) and the collect through Income.collect (M75-PANDA, W2)
	sp_scrap = { incomeMult = 1.0, height = 6, flag = "RED_PANDA", collectEveryS = 45, dashS = 0.6 },
} :: { [string]: { incomeMult: number, height: number, flag: string?, collectEveryS: number?, dashS: number? } }

return Specials
