--!strict
-- Config.Upgrades: boss upgrades (brief system 9). Owned by M2-11 (m2-contract.md section A).
--   Income at level L = base x (1 + 0.25 x (L - 1))   (Config.Income.LEVEL_MULT)
--   Cost from L to L + 1 = 30 x base x 1.3 ^ (L - 1), rounded to whole cash; cap 20.
-- Tests override at runtime; never edit this file for a test.
local Upgrades = {}

Upgrades.COST_MULT = 30
-- PACE-3 (the manager, 2026-12-01: "a little slower on everything"; requirements/pace-3-slower-economy.md): 1.3 -> 1.33. Level 1 -> 2
-- is unchanged (30 x base: the tutorial's T11 $15 / $30); Chomp Frog $30, $40, $53; 1 -> 20 totals 20,4xx x base (was 14,519).
Upgrades.COST_GROWTH = 1.33
Upgrades.LEVEL_CAP = 20

-- Cash to go from `level` to level + 1 for a boss whose level-1 income is `base`; nil at the cap.
function Upgrades.COST(base: number, level: number): number?
	if level >= Upgrades.LEVEL_CAP then
		return nil
	end
	return math.floor(Upgrades.COST_MULT * base * Upgrades.COST_GROWTH ^ (level - 1) + 0.5)
end

-- M6-SEC H1 (team/audits/m6-security.md, TEAM CALL M6-SEC-1): the zone the day-7 special's UPGRADE is priced at:
-- max(bestZone, the highest zone in zonesBeaten), 1..6. B alone (Income.bestZone) can be lowered on purpose by picking up or
-- selling the top boss; zonesBeaten never goes down (Config.Rebirth.KEPT). Its INCOME still follows B. The one rule for the
-- server's charge (Systems/Upgrades), the server's shown cost (Base.State nextCost) and the client's fallback (Ui/BossPanel).
-- Pure; bad entries in zonesBeaten are ignored.
function Upgrades.specialPriceZone(bestZone: number?, zonesBeaten: { any }?): number
	local z = math.floor(tonumber(bestZone) or 1)
	if type(zonesBeaten) == "table" then
		for _, v in ipairs(zonesBeaten) do
			if typeof(v) == "number" and v == v and v >= 1 and v <= 6 and v > z then
				z = math.floor(v)
			end
		end
	end
	return math.clamp(z, 1, 6)
end

-- TEAM CALL M6-ORC-ROO (Q-M6-SEC1 answered (c)): the day-7 special's level is capped by the highest zone the player has EVER
-- beaten (the saved zonesBeaten, which survives rebirth): SPECIAL_LEVEL_CAP[zone]; no zone beaten = SPECIAL_LEVEL_CAP_NONE.
-- A special already above its cap keeps its level and income; it only can't be upgraded until the cap passes it.
-- Reverse: remove these two values and specialLevelCap (Systems/Upgrades, Base.State and Ui/BossPanel then see no cap).
Upgrades.SPECIAL_LEVEL_CAP = { 3, 6, 10, 13, 16, 20 }
Upgrades.SPECIAL_LEVEL_CAP_NONE = 3

-- The special's level cap for a saved zonesBeaten list, and the zone whose first win opens more levels (nil when nothing
-- beyond can raise it). The one rule for the server's refusal (Systems/Upgrades), the state it sends (Base.State levelCap /
-- capped / capZone) and the panel. Pure; bad entries are ignored like specialPriceZone.
function Upgrades.specialLevelCap(zonesBeaten: { any }?): (number, number?)
	local caps = Upgrades.SPECIAL_LEVEL_CAP
	local high = 0
	if type(zonesBeaten) == "table" then
		for _, v in ipairs(zonesBeaten) do
			if typeof(v) == "number" and v == v and v >= 1 and v <= #caps and v > high then
				high = math.floor(v)
			end
		end
	end
	local cap = if high >= 1 then caps[high] else Upgrades.SPECIAL_LEVEL_CAP_NONE
	cap = math.min(cap, Upgrades.LEVEL_CAP)
	for z = high + 1, #caps do
		if math.min(caps[z], Upgrades.LEVEL_CAP) > cap then
			return cap, z
		end
	end
	return cap, nil
end

return Upgrades
