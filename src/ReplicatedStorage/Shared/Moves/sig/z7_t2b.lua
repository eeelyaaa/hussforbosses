--!nonstrict
-- Moves/sig/z7_t2b: Swoop Ptero (M75-MOVES), a flyer (flyer.lua: Bumble Brute's set: the hover 0.1 H above the pad, the wings snapping between two poses). Head = the long beak and
-- crest, WingL / WingR = the angular wings (pivot at the root, they flap about the forward axis, r.z), FistL / FistR = the wing hands. Personality: HOVERS, FOLDS, DIVE-BOMBS,
-- LANDS ON ITS FACE.
--   attack    0.45 s: 0.00-0.15 it climbs 0.14 H leaning back, the wings beating fast (0.06 s) then FOLDING shut (0.15 s: +-70 about the root); 0.15-0.21 the DIVE: a step
--             forward (0.3 H) and 0.08 H down, nose down 32, the wings tucked (impact 0.21 s, strike part Head); the FACE-PLANT: it stays nose-down held to 0.30 s with the head
--             shaking (roll +-8), then flaps back up to the hover by 0.45 s.
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the flyer's gloat.
local Flyer = require(script.Parent.Parent.flyer)
local Geo = require(script.Parent.Parent._geo7)
local Lib = require(script.Parent.Parent._lib)
local Z = require(script.Parent.Parent._z7)
local K, rest, R = Lib.K, Lib.rest, Z.R

local geo = Geo.z7_t2b
local function wings(v, amp) -- v +1 up, -1 down (flyer.lua's flap axis)
	return { WingL = { r = { 0, 0, -amp * v } }, WingR = { r = { 0, 0, amp * v } } }
end

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local keys = {
		K(0, "Quad", { Body = rest(), Head = rest(), FistL = rest(), FistR = rest(), WingL = rest(), WingR = rest() }),
		-- the climb, leaning back, the beak up
		K(windup - 0.05, "Quad", { Body = { p = { 0, 0.14, 0.04 }, r = { 10, 0, 0 }, s = { 0.97, 1.04, 0.97 } }, Head = R(12), FistL = R(-20), FistR = R(-20) }),
		K(windup, "Quad", { Body = { p = { 0, 0.14, 0.04 }, r = { 10, 0, 0 }, s = { 0.97, 1.04, 0.97 } }, Head = R(12), FistL = R(-20), FistR = R(-20) }),
		K(windup + 0.03, "Quad", { Body = { p = { 0, 0.05, -0.16 }, r = { -12, 0, 0 } } }),
		-- the dive lands on the impact frame, nose down 32
		K(ti, "Quad", { Body = { p = { 0, -0.08, -0.3 }, r = { -32, 0, 0 }, s = { 1.04, 0.96, 1.04 } }, Head = R(-14) }),
		-- the face-plant: held, the head shaking
		K(th, "Quad", { Body = { p = { 0, -0.08, -0.3 }, r = { -32, 0, 0 } }, Head = R(-14, 0, 8) }),
		K(th + 0.06, "Quad", { Head = R(-14, 0, -8) }),
		K(th + 0.12, "Quad", { Head = R(-10, 0, 5) }),
		K(endT, "Back", { Body = rest(), Head = rest(), FistL = rest(), FistR = rest() }),
	}
	-- the wings: beat fast through the wind-up, fold shut (the fold is +-70 down), stay tucked through the dive, open again at the end
	table.insert(keys, K(0.03, "Quad", wings(1, 45)))
	local t, v = 0.09, -1
	while t < windup - 0.04 do
		table.insert(keys, K(t, "Quad", wings(v, 45)))
		v = -v
		t += 0.06
	end
	table.insert(keys, K(windup, "Quad", wings(-1, 70)))
	table.insert(keys, K(ti, "Quad", wings(-1, 70)))
	table.insert(keys, K(th + 0.12, "Quad", wings(-1, 70)))
	table.insert(keys, K(endT, "Back", { WingL = rest(), WingR = rest() }))
	return Lib.sorted(Lib.mergeSameTime(keys))
end

local pair = Lib.attackPair(strike, function(t0)
	return Flyer.gloatKeys(t0)
end, { strike = "Head", second = false })
pair.gloat = { length = 0.35, keys = Flyer.gloatKeys(0) }
pair.cheer = pair.gloat
return pair
