--!strict
-- Config.Upgrades: boss upgrades (brief system 9). Owned by M2-11 (m2-contract.md section A).
--   Income at level L = base x (1 + 0.25 x (L - 1))   (Config.Income.LEVEL_MULT)
--   Cost from L to L + 1 = 30 x base x 1.3 ^ (L - 1), rounded to whole cash; cap 20.
-- Tests override at runtime; never edit this file for a test.
local Upgrades = {}

Upgrades.COST_MULT = 30
Upgrades.COST_GROWTH = 1.3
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

return Upgrades
