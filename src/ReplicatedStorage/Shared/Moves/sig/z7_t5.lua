--!nonstrict
-- Moves/sig/z7_t5: Tower Neck (M75-MOVES), a rearing swayer (swayer.lua: Bit Shark's rig). Upper = the neck and chest (pivot at the shoulders, 0.44 H up), Head and the
-- fists ride Upper (authored local, made flat by Lib.expand); LegL / LegR are the four-square legs. Personality: REARS UP AND BRINGS THE NECK DOWN LIKE A HAMMER.
--   attack    0.45 s: 0.00-0.15 the neck rears BACK 40 (the head cocked a further 18 up, towering), the body settles 0.02 H and draws back; 0.15-0.21 the hammer: the neck swings
--             forward and DOWN 38 past rest (the head drives down 20 more, the body surges 0.15 H: impact 0.21 s, strike part Head, BossFx puff); held to 0.27, recovers by 0.45.
--             The head is never scaled (style guide): the blow is its own turn and the neck's.
--   lastHeart 1.0 s: the same, a 0.2 s wind-up, then the swayer's gloat.
--   walk      the swayer's walk with the legs added (Z7.legWalk).
local Swayer = require(script.Parent.Parent.swayer)
local Geo = require(script.Parent.Parent._geo7)
local Lib = require(script.Parent.Parent._lib)
local Z = require(script.Parent.Parent._z7)
local K, rest = Lib.K, Lib.rest

local geo = Geo.z7_t5
local NEST = Swayer.nestOf(geo)

local function up(ux, hx, fp)
	return {
		Upper = { r = { ux, 0, 0 } }, Head = { r = { hx, 0, 0 } },
		FistL = { p = fp or { 0, 0, 0 } }, FistR = { p = fp or { 0, 0, 0 } },
	}
end

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local function body(p, s)
		return { Body = { p = p, s = s } }
	end
	local function merge(a, b)
		return Lib.merge(a, b)
	end
	local keys = {
		K(0, "Quad", merge({ Body = rest() }, { Upper = rest(), Head = rest(), FistL = rest(), FistR = rest() })),
		K(windup - 0.05, "Quad", merge(body({ 0, -0.02, 0.05 }, { 1.05, 0.95, 1.05 }), up(40, 18))),
		K(windup, "Quad", merge(body({ 0, -0.02, 0.05 }, { 1.05, 0.95, 1.05 }), up(40, 18))),
		-- mid-swing: the neck on its arc (the flat blend is a chord between keys)
		K(windup + 0.03, "Quad", merge(body({ 0, 0.02, -0.06 }, { 0.98, 1.03, 0.98 }), up(0, 0))),
		K(ti, "Quad", merge(body({ 0, 0, -0.15 }, { 1.06, 0.94, 1.06 }), up(-38, -20, { 0, 0, -0.06 }))),
		K(th, "Quad", merge(body({ 0, 0, -0.15 }, { 1.04, 0.96, 1.04 }), up(-34, -16, { 0, 0, -0.06 }))),
		K(endT, "Back", merge({ Body = rest() }, { Upper = rest(), Head = rest(), FistL = rest(), FistR = rest() })),
	}
	return Lib.expand(Lib.sorted(keys), geo, NEST)
end

local pair = Lib.attackPair(strike, function(t0)
	return Swayer.gloat(geo, t0)
end, { strike = "Head", second = false })
pair.gloat = { length = 0.35, keys = Swayer.gloat(geo, 0) }
pair.cheer = pair.gloat

do
	local set = Swayer.build(geo)
	pair.walk = Z.legWalk(set.walk, geo)
end
return pair
