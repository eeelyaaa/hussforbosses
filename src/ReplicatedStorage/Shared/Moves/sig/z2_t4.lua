--!nonstrict
-- Moves/sig/z2_t4: Thump Camel's signature, "hip-checks with its humps, then a padded haymaker" (m6-creatures-a.md s8).
--   attack    0.45 s: 0.00 to 0.15 the body yaws 70 away (the humps toward the player) and dips, the humps lag the turn (Sig -15); 0.15 to 0.21 it yaws back
--             through and a step in, the humps swinging 25 further so they land first on the impact frame (0.21 s, the strike part is Sig); then FistR swings
--             a wide haymaker, from 60 out to the side across to 20 the other way, popping 1.2 (0.33 s, the second beat); back to guard by 0.45.
--   lastHeart 1.0 s: the same with a 0.2 s wind-up (impact 0.26, haymaker 0.38), then the 0.35 s gloat.
-- A yawed body is never also tipped (x turns about the world axis and would tip it sideways): the lean is dropped while it turns.
local Legged = require(script.Parent.Parent.legged)
local Geo = require(script.Parent.Parent._geo)
local Lib = require(script.Parent.Parent._lib)
local K, rest = Lib.K, Lib.rest

local geo = Geo.creatures.z2_t4

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local tH = ti + 0.12
	local dip = { p = { 0, -0.03, 0.04 }, r = { 0, 70, 0 }, s = { 1.06, 0.94, 1.06 } }
	local land = { p = { 0, 0, -0.2 }, r = { 0, -10, 0 }, s = { 1.08, 0.92, 1.08 } }
	local keys = {
		K(0, "Quad", { Body = rest(), Head = rest(), Sig = rest(), FistR = rest() }),
		K(windup - 0.05, "Quad", { Body = dip, Sig = { r = { 0, -15, 0 } } }),
		K(windup, "Quad", { Body = dip, Sig = { r = { 0, -15, 0 } } }),
		K(windup + 0.03, "Quad", { Body = { p = { 0, 0.03, -0.08 }, r = { 0, 30, 0 } } }),
		K(ti, "Back", { Body = land }),
		K(ti, "Quad", { Sig = { r = { 0, 25, 0 } } }),
		K(th, "Quad", { Body = land, Sig = { r = { 0, 25, 0 } } }),
		K(tH - 0.04, "Quad", { Sig = { r = { 0, -8, 0 } }, FistR = { r = { 0, -60, 0 }, p = { 0.1, 0, 0.04 } } }),
		K(tH, "Quad", { FistR = { r = { 0, 20, 0 }, s = 1.2 } }),
		K(endT, "Back", { Body = rest(), Head = rest(), Sig = rest(), FistR = rest() }),
	}
	return keys
end

local pair = Lib.attackPair(strike, function(t0)
	return Legged.gloat(geo, t0)
end, { strike = "Sig", second = true })
return Legged.finish(pair, geo)
