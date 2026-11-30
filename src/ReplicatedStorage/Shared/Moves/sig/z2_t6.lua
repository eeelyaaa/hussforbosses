--!nonstrict
-- Moves/sig/z2_t6: Sun Sphinx's signature, "its sun disc flares as it pounces and swats with a front paw-fist" (m6-creatures-a.md s10). The charger set
-- (charger.lua, the ram's) with its own attack; the disc (Sig) is detached and keyed in the Body's frame.
--   attack    0.45 s: 0.00 to 0.15 the disc flares (1.15 wide and tall) and the body crouches to 0.88 tall, FistR raised; 0.15 to 0.21 a pounce of one step with a
--             0.05 H hop landing on the impact frame (0.21 s, the strike part is FistR), FistR swatting down and across (pop 1.2, wide not tall: a taller leg
--             would reach the pad); FistL swats 0.12 s later (0.33 s, the second beat); the disc pulses to 1.2 at the impact; back to guard by 0.45.
--   lastHeart 1.0 s: the same with a 0.2 s wind-up (impact 0.26, FistL 0.38), then the 0.35 s gloat (rears up on its hind legs).
local Charger = require(script.Parent.Parent.charger)
local Geo = require(script.Parent.Parent._geo)
local Lib = require(script.Parent.Parent._lib)
local K, rest = Lib.K, Lib.rest

local geo = Geo.creatures.z2_t6

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local tL = ti + 0.12
	local crouch = { p = { 0, -0.04, 0 }, s = { 1.06, 0.88, 1.06 } }
	local land = { p = { 0, 0, -0.2 }, s = { 1.06, 0.94, 1.06 } }
	local swat = { r = { 25, 25, 0 }, p = { 0, 0, -0.1 }, s = { 1.2, 1, 1.2 } }
	local swatL = { r = { 25, -25, 0 }, p = { 0, 0, -0.1 }, s = { 1.2, 1, 1.2 } }
	local keys = {
		K(0, "Quad", { Body = rest(), Head = rest(), Sig = rest(), FistR = rest(), FistL = rest() }),
		K(windup - 0.05, "Quad", { Body = crouch, Head = { r = { -10, 0, 0 } }, Sig = { s = 1.15 }, FistR = { r = { 70, 0, 0 } } }),
		K(windup, "Quad", { Body = crouch, Head = { r = { -10, 0, 0 } }, Sig = { s = 1.15 }, FistR = { r = { 70, 0, 0 } } }),
		K(windup + 0.03, "Quad", { Body = { p = { 0, 0.05, -0.1 }, s = { 0.98, 1.03, 0.98 } } }),
		K(ti, "Back", { Body = land }),
		K(ti, "Quad", { Head = { r = { -20, 0, 0 } }, Sig = { s = 1.2 }, FistR = swat }),
		K(th, "Quad", { Body = land, Sig = { s = 1.15 }, FistR = swat, Head = { r = { -20, 0, 0 } } }),
		K(tL - 0.05, "Quad", { FistR = rest(), FistL = { r = { 70, 0, 0 } } }),
		K(tL, "Quad", { FistL = swatL }),
		K(endT, "Back", { Body = rest(), Head = rest(), Sig = rest(), FistR = rest(), FistL = rest() }),
	}
	return keys
end

return Lib.attackPair(strike, function(t0)
	return Charger.gloatKeys(geo, t0)
end, { strike = "FistR", second = true })
