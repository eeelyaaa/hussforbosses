--!nonstrict
-- Moves/sig/z7_t3: Club Tail (M75-MOVES), a tailed striker (tailed.lua's set; _geo7.lua row: the scorpion's guard, the tail arching up and back, TailB the club riding TailA;
-- LegL / LegR are separate hind legs, the fists the front paws). Personality: SPINS ONCE AND SWINGS THE CLUB (a tail gets used).
--   attack    0.45 s: the tailed template's tail (cocked up 55 / 40 in the wind-up, whipped down -42 / 34 on the swing, the club popping 1.2) with the BODY SPINNING one full
--             turn on its feet: 0.00-0.15 it winds the other way 30 and crouches, 0.15-0.21 it spins -30 -> 360 (the club comes round to the front: impact 0.21 s, strike part
--             TailB), holds, the right paw jabs at 0.33 s. The move ends on yaw 360, the same pose as 0: an overlay ends with no blend, so the turn does not unwind.
--   lastHeart 1.0 s: the same, a 0.2 s wind-up, then the gloat on the spun body (360 added to its keys).
--   walk      the set's tailed walk with the hind legs added (Z7.legWalk): the feet planted by their lowest corner.
local Tailed = require(script.Parent.Parent.tailed)
local Geo = require(script.Parent.Parent._geo7)
local Lib = require(script.Parent.Parent._lib)
local Z = require(script.Parent.Parent._z7)

local geo = Geo.z7_t3

local function strike(windup, endT)
	local keys = Tailed.strike(geo, windup, endT) -- (keys, tBop); the tail and paw keys are the template's
	local ti = windup + 0.06
	-- the body's keys: strikeBody's (0, windup - 0.05, windup, windup + 0.03, ti, ti + 0.06) and the closing rest at endT
	local function yawAt(t)
		if t <= 1e-6 then
			return 0
		elseif t <= windup + 1e-6 then
			return -30
		elseif t <= windup + 0.03 + 1e-6 then
			return 165
		end
		return 360
	end
	for _, k in ipairs(keys) do
		local b = k.pose.Body
		if b then
			local r = b.r or { 0, 0, 0 }
			k.pose.Body = { p = b.p, r = { (k.t > 1e-6) and 0 or r[1], yawAt(k.t), r[3] }, s = b.s }
		end
	end
	return keys
end

local pair = Lib.attackPair(strike, function(t0)
	return Z.afterSpin(Tailed.gloat(geo, t0), 1)
end, { strike = "TailB", second = true })
pair.gloat = { length = 0.35, keys = Tailed.gloat(geo, 0) }
pair.cheer = pair.gloat

do
	local set = Tailed.build(geo)
	pair.walk = Z.legWalk(set.walk, geo)
end
return pair
