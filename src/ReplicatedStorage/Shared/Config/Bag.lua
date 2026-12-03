--!strict
-- Config.Bag: the punching bag, Punch Strength and Punch Speed (brief systems 2 and 3; m2-contract.md C "Bag").
-- Owned by M2-10. Tests override at runtime; never edit this file for a test.
local Bag = {}

Bag.DEFAULT_STRENGTH = 1
Bag.DEFAULT_SPEED = 1
Bag.STRENGTH_MAX = 35 -- brief system 2: "Punch Strength: 30 levels"; LVL-1 (the manager, 2026-12-01: "few extra levels"): 35
Bag.SPEED_MAX = 12 -- brief system 2: "Punch Speed: 10 levels"; LVL-1: 12 (ring 0.37, 0.34 s)
-- Studs from the BagPad's centre that count as "on the own bag pad" (server test; contract E).
Bag.PAD_RADIUS = 5
-- Bag.BuyStrength / BuySpeed: within this many studs (ground plane) of the own BagPad's centre (contract C).
Bag.PAD_RANGE = 14
Bag.START_POWER = 0

-- Power one Good punch-unit adds at a Strength level (brief system 2).
function Bag.STRENGTH_VALUE(level: number): number
	return 1.35 ^ (level - 1)
end

-- Cost of buying level L (index L; level 1 is free), brief system 2's tables as printed (from level 5:
-- 1,800 x 1.8 ^ (L - 5) rounded to two figures). Totals 9.67B (Strength) and 8.63M (Speed) to the brief's 30 / 10;
-- LVL-1 adds Strength 31..35 (same rule: 7.8B .. 82B, total 184.47B) and Speed 11, 12 (26M, 100M; total 134.63M).
-- PACE-3 (the manager, 2026-12-01: "a little slower on everything"; requirements/pace-3-slower-economy.md): levels 2..5 unchanged
-- (150, 400, 900, 1,800: the first minutes and the tutorial's T12 row), from level 6: 2,700 x 1.8 ^ (L - 5) rounded to two
-- figures (x1.5 of the old rule 1,800 x 1.8 ^ (L - 5)). Total 273.59B (was 184.47B). Was: 3,200, 5,800 .. 4.3B, 7.8B .. 82B.
Bag.STRENGTH_COST = {
	0, 150, 400, 900, 1800, 4900, 8700, 16000, 28000, 51000,
	92000, 170000, 300000, 540000, 960000, 1.7e6, 3.1e6, 5.6e6, 10e6, 18e6,
	33e6, 59e6, 110e6, 190e6, 340e6, 620e6, 1.1e9, 2.0e9, 3.6e9, 6.5e9,
	12e9, 21e9, 38e9, 68e9, 120e9,
}
Bag.SPEED_COST = { 0, 100, 400, 1600, 6500, 26000, 100000, 400000, 1.6e6, 6.5e6, 26e6, 100e6 } -- 11, 12: LVL-1

-- The bag model changes every five Strength levels: six tiers (LVL-1: 31..35 stay tier 6, the clamp) (Ids.BAGS; the look is the skin's, by tier id).
-- M75-BAG7S (contract section 6): a seventh bag for Strength 31..35 while the BAG7 flag is on (7A Fossil Bag, PROVISIONAL).
-- TIER_MAX is the most tiers that exist; Bag.tierMax() is how many are live here now (7 on, 6 off).
Bag.LEVELS_PER_TIER = 5
Bag.TIER_MAX = 7
Bag.LIVE_TIER_MAX = 6 -- what the game has with BAG7 off (today)
Bag.BAG7_FLAG = "BAG7"

local RunService = game:GetService("RunService")

-- Features is a sibling module (Config requires both; Features requires Config only lazily), required at call time.
local function features(): any
	return require(script.Parent.Features) :: any
end

-- Is the seventh bag live here? Server / edit mode: Features.on (the Studio hook included); a running client: Features.client
-- (the server's published copy, for drawing only). `on` forces the answer (pure checks).
function Bag.bag7On(on: boolean?): boolean
	if on ~= nil then
		return on == true
	end
	local F = features()
	if RunService:IsServer() or not RunService:IsRunning() then
		return F.on(Bag.BAG7_FLAG) == true
	end
	return F.client(Bag.BAG7_FLAG) == true
end

-- How many bag tiers exist now: 7 while BAG7 is on, else 6.
function Bag.tierMax(on: boolean?): number
	return if Bag.bag7On(on) then Bag.TIER_MAX else Bag.LIVE_TIER_MAX
end

-- The bag tier for a Strength level, clamped to `tierMax` (default Bag.tierMax()). Levels 31..35 are tier 7 on, 6 off.
function Bag.TIER(strengthLevel: number, tierMax: number?): number
	local cap = if typeof(tierMax) == "number" then math.clamp(math.floor(tierMax), 1, Bag.TIER_MAX) else Bag.tierMax()
	return math.clamp(math.ceil(strengthLevel / Bag.LEVELS_PER_TIER), 1, cap)
end

-- The cost of the next level, or nil at the cap.
function Bag.nextStrengthCost(level: number): number?
	return if level < Bag.STRENGTH_MAX then Bag.STRENGTH_COST[level + 1] else nil
end
function Bag.nextSpeedCost(level: number): number?
	return if level < Bag.SPEED_MAX then Bag.SPEED_COST[level + 1] else nil
end

return Bag
