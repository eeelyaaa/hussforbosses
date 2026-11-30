--!strict
-- Shared/Weights (M6-CT-1, requirements/m6-contract.md section 3; m6-design.md s2 and s3, GD-1): the arithmetic the feel layer
-- (M6-FE-1) and the sound layer (M6-AU-1) must agree on, in ONE place (TEAM CALL M6-PL-7: one table both read). Pure: no
-- services, no yields, no state. Numbers are Config.Feel.HIT_WEIGHT / BAG_HIT / BAG_CHAIN; nothing is copied here.
--
--   Weights.hit(creatureId, variant?)  -> info { weight 1..4, tier, rarity, sizeRatio, titan } (nil for a bad id)
--   Weights.row(weight)                -> Config.Feel.HIT_WEIGHT.ROWS[weight] (clamped 1..4)
--   Weights.bagAmp(chain, auto?)       -> 1 + STEP x (min(chain, CAP) - 1), >= 1; Auto Punch capped at AUTO_CAP_AMP
--   Weights.bagLayers(chain)           -> bag_hit_chain layers 0..3 (0 when chain < 1)
--   Weights.bagPitch(chain)            -> PlaybackSpeed multiplier, 1 + 2% per chain step above 1, at most +10%
--   Weights.bagBeat(grade, beat, chain, auto?) -> { flash, shake, swing, dust, cubes, trauma } for one beat, amp applied, capped
-- Test hooks (checks only, Studio): HFB_HitWeight forces the weight in hit(); HFB_BagChain forces the chain the callers pass
-- (the CALLERS read it: Controllers/Feel and Controllers/Audio, via Weights.forcedChain()).
local Shared = script.Parent
local Config = require(Shared.Config)
local Ids = require(Shared.Ids)
local TestHooks = require(Shared.TestHooks)

local Weights = {}

local function clampW(w: number): number
	return math.clamp(math.floor(w + 0.5), 1, 4)
end

-- The height a creature stands at in a fight, before the Titan scale (m6-design.md s2.1).
function Weights.height(creatureId: string): number?
	local HW = (Config :: any).Feel.HIT_WEIGHT
	if Ids.isSpecial(creatureId) then
		return HW.SPECIAL_H
	end
	local _, tier = Ids.parseCreature(creatureId)
	if tier == nil then
		return nil
	end
	if tier == 0 then
		return HW.STARTER_H
	end
	return HW.TIER_H[tier]
end

function Weights.hit(creatureId: any, variant: any): { weight: number, tier: number, rarity: string, sizeRatio: number, titan: boolean }?
	if typeof(creatureId) ~= "string" then
		return nil
	end
	local C = Config :: any
	local HW = C.Feel.HIT_WEIGHT
	local h = Weights.height(creatureId)
	local _, tier = Ids.parseCreature(creatureId)
	local rarity = Ids.rarityOf(creatureId)
	if h == nil or tier == nil or rarity == nil then
		return nil
	end
	local titan = variant == "titan"
	if titan then
		h *= C.Events.TITAN.SCALE
	end
	local ratio = h / HW.AVATAR_H
	local sizeStep = 0
	for _, at in ipairs(HW.SIZE_STEPS) do
		if ratio >= at then
			sizeStep += 1
		end
	end
	local rareStep = HW.RARE_STEP[rarity] or 0
	local titanStep = if titan then HW.TITAN_STEP else 0
	local w = clampW(1 + sizeStep + rareStep + titanStep)
	local forced = TestHooks.get("HitWeight")
	if typeof(forced) == "number" then
		w = clampW(forced)
	end
	return { weight = w, tier = tier :: number, rarity = rarity :: string, sizeRatio = ratio, titan = titan }
end

function Weights.row(weight: number): any
	return (Config :: any).Feel.HIT_WEIGHT.ROWS[clampW(weight)]
end

-- The chain a check forced with HFB_BagChain (an int >= 0), else nil. Controllers/Feel and Controllers/Audio use it in place of
-- their own counter while it is set; the test clears it.
function Weights.forcedChain(): number?
	local v = TestHooks.get("BagChain")
	if typeof(v) == "number" and v >= 0 then
		return math.floor(v)
	end
	return nil
end

function Weights.bagAmp(chain: number, auto: boolean?): number
	local BC = (Config :: any).Feel.BAG_CHAIN
	if chain < 1 then
		return 1
	end
	local amp = 1 + BC.STEP * (math.min(math.floor(chain), BC.CAP) - 1)
	if auto then
		amp = math.min(amp, BC.AUTO_CAP_AMP)
	end
	return amp
end

function Weights.bagLayers(chain: number): number
	local BC = (Config :: any).Feel.BAG_CHAIN
	for _, r in ipairs(BC.SOUND_LAYERS) do
		if chain >= r[1] and chain <= r[2] then
			return r[3]
		end
	end
	return 0
end

function Weights.bagPitch(chain: number): number
	local BC = (Config :: any).Feel.BAG_CHAIN
	if chain <= 1 then
		return 1
	end
	return 1 + math.min(BC.SOUND_PITCH_STEP * (math.floor(chain) - 1), BC.SOUND_PITCH_MAX)
end

-- One beat's reaction on the bag (m6-design.md s3.1 / s3.2): the grade row x the beat's share x the chain amp, each capped.
-- grade: 'tap' | 'near' | 'perfect'; beat 1..3. The swing returned is the IMPULSE; the caller clamps the running total to SWING.MAX_DEG.
function Weights.bagBeat(grade: string, beat: number, chain: number, auto: boolean?): { flash: number, shake: number, swing: number, dust: number, cubes: number, trauma: number }?
	local BH = (Config :: any).Feel.BAG_HIT
	local g = BH.GRADE[grade]
	local share = BH.BEAT_MULT[math.clamp(math.floor(beat), 1, 3)]
	if g == nil or share == nil then
		return nil
	end
	local amp = Weights.bagAmp(math.max(chain, 1), auto)
	local k = share * amp
	return {
		flash = math.min(g.flash * k, BH.CAPS.flash),
		shake = math.min(g.shake * k, BH.CAPS.shake),
		swing = g.swing * k,
		dust = math.min(math.floor(g.dust * amp + 0.5), BH.CAPS.dustPerBeat),
		cubes = if beat >= 3 then g.cubes else 0,
		trauma = if beat >= 3 then math.min(g.trauma * amp, BH.CAPS.trauma) else 0,
	}
end

return Weights
