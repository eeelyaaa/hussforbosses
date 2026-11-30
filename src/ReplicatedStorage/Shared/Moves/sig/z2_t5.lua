--!nonstrict
-- Moves/sig/z2_t5: Dune Cobra's signature, "flares its glowing hood and strikes with a bite, then a hood-fist jab" (m6-creatures-a.md s9). A swayer
-- (swayer.lua) whose hood (Sig) rides the Upper body with the head and fists (Moves/_geo z2_t5 sigRides = "Upper": swayer.lua nestOf).
--   attack    0.45 s: 0.00 to 0.15 the upper body rears back 20 and the head 4, the hood flares (1.15 wide) and the fists move out 0.05 H; 0.15 to 0.21 a lunge of
--             0.25 H head first with the head pitching 15 down on the bite, the hood pulsing to 1.2 on the impact frame (0.21 s, impact star at the fangs: the
--             strike part is Head); FistR jabs out 0.2 H (pop 1.2) 0.12 s later (0.33 s, the second beat); back to guard by 0.45.
--   lastHeart 1.0 s: the same with a 0.2 s wind-up (impact 0.26, jab 0.38), then the 0.35 s gloat (rears up, the fists pump).
-- The hood is scaled wide, never tall (its Neon pattern is welded to it by the setup, so it flares with it).
local Swayer = require(script.Parent.Parent.swayer)
local Geo = require(script.Parent.Parent._geo)
local Lib = require(script.Parent.Parent._lib)
local K, rest, merge, sorted = Lib.K, Lib.rest, Lib.merge, Lib.sorted

local geo = Geo.creatures.z2_t5
local NEST = Swayer.nestOf(geo)

local function up(ux, hx, fp)
	return {
		Upper = { r = { ux, 0, 0 } }, Head = { r = { hx, 0, 0 } },
		FistL = { p = fp or { 0, 0, 0 } }, FistR = { p = fp or { 0, 0, 0 } },
	}
end
local function upRest()
	return { Upper = rest(), Head = rest(), FistL = rest(), FistR = rest() }
end

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local tJ = ti + 0.12
	local flare = { s = { 1.15, 1, 1.15 } }
	local lunge = { Body = { p = { 0, 0, -0.25 }, s = { 1.06, 0.94, 1.06 } } }
	local keys = {
		K(0, "Quad", merge({ Body = rest(), Sig = rest() }, upRest())),
		K(windup - 0.05, "Quad", merge({ Body = { p = { 0, -0.02, 0.05 }, s = { 1.05, 0.95, 1.05 } }, Sig = flare }, up(20, 4, { 0, 0, -0.05 }))),
		K(windup, "Quad", merge({ Body = { p = { 0, -0.02, 0.05 }, s = { 1.05, 0.95, 1.05 } }, Sig = flare }, up(20, 4, { 0, 0, -0.05 }))),
		K(windup + 0.03, "Quad", { Body = { p = { 0, 0.03, -0.1 }, s = { 0.98, 1.03, 0.98 } } }),
		K(ti, "Back", lunge),
		K(ti, "Quad", merge({ Sig = { s = { 1.2, 1, 1.2 } } }, up(-15, -15, { 0, 0, -0.06 }))),
		K(th, "Quad", merge({ Body = lunge.Body, Sig = flare }, up(-15, -15, { 0, 0, -0.06 }))),
	}
	-- the hood fist jabs: Upper is keyed with it (a child is never keyed where its parent is not)
	local hold = up(-15, -15, { 0, 0, -0.06 })
	hold.Sig = flare
	local drawn = up(-15, -15, { 0, 0, -0.06 })
	drawn.Sig = flare
	drawn.FistR = { p = { 0, 0, 0.02 } }
	table.insert(keys, K(tJ - 0.04, "Quad", drawn))
	local jab = up(-15, -15, { 0, 0, -0.06 })
	jab.Sig = flare
	jab.FistR = { p = { 0, 0, -0.2 }, s = 1.2 }
	table.insert(keys, K(tJ, "Quad", jab))
	table.insert(keys, K(endT, "Back", merge({ Body = rest(), Sig = rest() }, upRest())))
	return Lib.expand(sorted(keys), geo, NEST)
end

local pair = Lib.attackPair(strike, function(t0)
	return Swayer.gloat(geo, t0)
end, { strike = "Head", second = true })
return pair
