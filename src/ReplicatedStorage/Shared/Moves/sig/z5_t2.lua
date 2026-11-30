--!nonstrict
-- Moves/sig/z5_t2: Ash Bat (m6-creatures-c.md s2), a flyer (Bumble Brute's set) whose big ears (Sig) ride the HEAD and trail (_geo.lua trail: yaw +-8, lag 0.12;
-- flyer.lua makes them flat). Its big wings beat slower (two snapped poses every 0.16 s in the guard: geo.flapStep 0.08). Personality: THE DROWSY GRUMP.
--   idle      the set's, plus THE NOD-OFF once a loop (3.6 s): the head droops 15 over 0.4 s (Sine, slow), snaps back up in 0.06 s, and the ears flick (+-8, twice).
--   pad4      a longer nod-off (the pad extra): it droops twice, the second time deeper (25) and the body sinks 0.03 H with it, then jolts awake (a 0.04 H hop, the ears
--             flicking three times, the wings beating once).
--   attack    0.45 s "swoops in, wraps its wings and nips with its tiny fangs": 0.00-0.15 it rises 0.1 H, the wings go up and back, the head pulls back 15; 0.15-0.21 a
--             dive a step forward and 0.06 H down, the wings wrap forward round the player (WingL / WingR yaw 70 inward), the head pitches 25 down and pushes 0.1 H
--             forward so the fangs land at the player's chest (impact 0.21 s, strike part Head); 0.33 s FistR jabs 0.25 H (pop 1.2).
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the gloat: wings spread wide, a slow sleepy nod, the ears flick twice.
local Flyer = require(script.Parent.Parent.flyer)
local Geo = require(script.Parent.Parent._geo)
local Lib = require(script.Parent.Parent._lib)
local K, rest = Lib.K, Lib.rest

local geo = Geo.creatures.z5_t2

local function wings(up, yaw)
	-- up: the flap (+1 up, as flyer.lua's), yaw: degrees, + wraps the tips forward (WingL turns -yaw, WingR +yaw)
	return { WingL = { r = { 0, -yaw, -50 * up } }, WingR = { r = { 0, yaw, 50 * up } } }
end
local function ears(v)
	return { r = { 0, 8 * v, 0 } }
end

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local tJ = ti + 0.12
	local keys = {
		K(0, "Quad", Lib.merge({ Body = rest(), Head = rest(), Sig = rest(), FistR = rest() }, wings(0, 0))),
		K(windup - 0.05, "Quad", Lib.merge({ Body = { p = { 0, 0.1, 0.04 }, r = { 8, 0, 0 }, s = { 0.97, 1.04, 0.97 } }, Head = { r = { 15, 0, 0 } }, Sig = ears(-1) }, wings(1, -20))),
		K(windup, "Quad", Lib.merge({ Body = { p = { 0, 0.1, 0.04 }, r = { 8, 0, 0 }, s = { 0.97, 1.04, 0.97 } }, Head = { r = { 15, 0, 0 } }, Sig = ears(-1) }, wings(1, -20))),
		K(windup + 0.03, "Quad", Lib.merge({ Body = { p = { 0, 0.03, -0.12 }, r = { -4, 0, 0 } } }, wings(0.4, 30))),
		-- the wrap and the nip: the head pitched 25 down and pushed 0.1 H forward (the fangs at the chest), the ears whipping back
		K(ti, "Quad", Lib.merge({ Body = { p = { 0, -0.06, -0.25 }, r = { -10, 0, 0 } }, Head = { r = { -25, 0, 0 }, p = { 0, -0.02, -0.1 } }, Sig = ears(1) }, wings(-0.2, 70))),
		K(th, "Quad", Lib.merge({ Body = { p = { 0, -0.06, -0.25 }, r = { -10, 0, 0 } }, Head = { r = { -20, 0, 0 }, p = { 0, -0.02, -0.08 } }, Sig = ears(-0.5), FistR = rest() }, wings(-0.2, 66))),
		K(tJ - 0.04, "Quad", { FistR = { r = { 30, 0, 0 }, p = { 0, 0.02, 0.04 } }, Head = { r = { -8, 0, 0 } }, Sig = ears(0.3) }),
		K(tJ, "Quad", Lib.merge({ FistR = { p = { 0, 0, -0.25 }, s = 1.2 } }, wings(0.3, 20))),
		K(endT, "Back", Lib.merge({ Body = rest(), Head = rest(), Sig = rest(), FistR = rest() }, wings(0, 0))),
	}
	return keys
end

-- the gloat at t0: wings spread wide, a slow sleepy nod (the head down 12 and back), the ears flicking twice
local function gloat(t0)
	return {
		K(t0, "Quad", Lib.merge({ Head = rest(), Sig = rest(), Body = rest() }, wings(0, 0))),
		K(t0 + 0.06, "Quad", Lib.merge({ Head = { r = { 4, 0, 0 } }, Sig = ears(1), Body = { p = { 0, 0.02, 0 } } }, wings(1, -25))),
		K(t0 + 0.12, "Quad", { Sig = ears(-1) }),
		K(t0 + 0.18, "Sine", { Head = { r = { -12, 0, 0 } }, Sig = ears(1) }),
		K(t0 + 0.24, "Quad", { Sig = ears(-1) }),
		K(t0 + 0.28, "Sine", { Head = { r = { -4, 0, 0 } }, Sig = rest() }),
		K(t0 + 0.35, "Back", Lib.merge({ Head = rest(), Sig = rest(), Body = rest() }, wings(0, 0))),
	}
end

local pair = Lib.attackPair(strike, gloat, { strike = "Head", second = true })
pair.gloat = { length = 0.35, keys = gloat(0) }
pair.cheer = pair.gloat
-- the ears ride the head: flat poses for the moves built here (the set's own moves are flat already)
Flyer.finish(pair, geo)

-- THE NOD-OFF inserted into a copy of a base loop (already flat): at each time the head's own pose plus the droop, the ears made flat on that head pose with their flick
local function nodOff(mv, t0, deep, sink)
	local seq = {
		{ 0, 0, 0 }, { 0.4, -deep, 0 }, { 0.46, 2, 1 }, { 0.52, 0, -1 }, { 0.58, 0, 0.6 }, { 0.66, 0, 0 },
	}
	for _, s in ipairs(seq) do
		local t = t0 + s[1]
		local base = Lib.sampleAt(mv, "Head", t) or rest()
		local hp = { p = base.p, r = { (base.r and base.r[1] or 0) + s[2], 0, 0 } }
		table.insert(mv.keys, K(t, s[1] == 0.4 and "Sine" or "Quad", { Head = hp, Sig = Lib.follow(geo, "Head", "Sig", hp, ears(s[3])) }))
		if sink and s[1] == 0.4 then
			local b = Lib.sampleAt(mv, "Body", t) or rest()
			local bp = b.p or { 0, 0, 0 }
			table.insert(mv.keys, K(t, "Sine", { Body = { p = { bp[1], bp[2] - sink, bp[3] }, r = b.r, s = b.s } }))
		end
	end
	-- the loop's own head and ear keys inside the nod are dropped (the nod replaces them)
	for i = #mv.keys, 1, -1 do
		local k = mv.keys[i]
		local inside = k.t > t0 + 1e-4 and k.t < t0 + 0.66 - 1e-4 and math.abs(k.t - (t0 + 0.4)) > 1e-4 and math.abs(k.t - (t0 + 0.46)) > 1e-4
			and math.abs(k.t - (t0 + 0.52)) > 1e-4 and math.abs(k.t - (t0 + 0.58)) > 1e-4
		if inside and (k.pose.Head or k.pose.Sig) then
			k.pose.Head, k.pose.Sig = nil, nil
			if next(k.pose) == nil then
				table.remove(mv.keys, i)
			end
		end
	end
	mv.keys = Lib.sorted(Lib.mergeSameTime(mv.keys))
	return mv
end

do
	local set = require(script.Parent.Parent).get(6, "z5_t2")
	pair.idle = nodOff(Lib.copyMove(set.idle), 1.7, 15, nil)
	-- pad4: the long nod-off, an overlay on the half idle (deviations from it): droop 15, a twitch, droop 25 and sink, jolt awake
	local keys = {
		K(0, "Quad", Lib.merge({ Head = rest(), Sig = rest(), Body = rest() }, wings(0, 0))),
		K(0.5, "Sine", { Head = { r = { -15, 0, 0 } } }),
		K(0.7, "Quad", { Head = { r = { -6, 0, 0 } }, Sig = ears(0.5) }),
		K(1.3, "Sine", { Head = { r = { -25, 0, 0 } }, Sig = ears(-0.3), Body = { p = { 0, -0.03, 0 } } }),
		K(1.36, "Quad", Lib.merge({ Head = { r = { 4, 0, 0 } }, Sig = ears(1), Body = { p = { 0, 0.04, 0 } } }, wings(1, -10))),
		K(1.42, "Quad", Lib.merge({ Sig = ears(-1) }, wings(-1, 0))),
		K(1.48, "Quad", { Sig = ears(1), Head = rest() }),
		K(1.54, "Quad", { Sig = ears(-1) }),
		K(1.62, "Quad", Lib.merge({ Sig = ears(0), Body = rest() }, wings(0, 0))),
		K(2.2, "Back", Lib.merge({ Head = rest(), Sig = rest(), Body = rest() }, wings(0, 0))),
	}
	local pad4 = { length = 2.2, keys = Lib.sorted(keys) }
	Flyer.finish({ pad4 = pad4 }, geo)
	pair.pad4 = pad4
end
return pair
