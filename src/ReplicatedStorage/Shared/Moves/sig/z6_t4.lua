--!nonstrict
-- Moves/sig/z6_t4: Nebula Ray (m6-creatures-c.md s9), a rearing swayer (swayer.lua: the glide walk on the coil, the pad extras). Body = the coiled spring tail
-- (it stands on it), Upper = the flat diamond disc, Head = the front lobe with the horn-fins, FistL / FistR = the OUTER WINGS (their tips curl into the fists),
-- riding Upper (Lib.expand). The wings ripple: pitch +-6 a quarter cycle behind Upper's sway. Personality: THE SPRING.
--   guard     the swayer's sway (Body +-6 on a 1.0 s Sine) plus THE SPRING: two bounces a second, the coil (Body) squashing 0.92 tall at each landing and stretching
--             1.06 at each top (0.03 H up), the disc riding up and down with it (Body scale carries Upper's pivot), the wings rippling a quarter cycle late.
--   attack    0.45 s "folds its wings forward and claps both wingtip fists together": 0.00-0.15 Upper rears back 20, the wings spread back (yaw 30 out), the coil
--             squashes 0.85; 0.15-0.21 the coil springs (1.1 tall), a lunge of 0.2 H, both wing fists swing forward and in (yaw 70) and clap together at the player's
--             chest (impact 0.21 s, strike part FistR, both pop 1.2); 0.33 s a smaller clap (yaw 55, pop 1.1).
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the gloat: three big bounces on the spring, the wings fanning.
local Swayer = require(script.Parent.Parent.swayer)
local Geo = require(script.Parent.Parent._geo)
local Lib = require(script.Parent.Parent._lib)
local K, rest, merge = Lib.K, Lib.rest, Lib.merge

local geo = Geo.creatures.z6_t4
local NEST = Swayer.nestOf(geo)

-- the wings: yaw > 0 folds the tips forward and in (FistL at -x turns with a negative yaw), pitch about x
local function wingsP(yaw, pitch, s, p)
	return { FistL = { r = { pitch or 0, -yaw, 0 }, s = s, p = p }, FistR = { r = { pitch or 0, yaw, 0 }, s = s, p = p } }
end
local function upper(ux, hx)
	return { Upper = { r = { ux, 0, 0 } }, Head = { r = { hx or 0, 0, 0 } } }
end

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local t2 = ti + 0.12
	local coilSquash = { p = { 0, 0, 0.04 }, s = { 1.08, 0.85, 1.08 } }
	local keys = {
		K(0, "Quad", merge(merge({ Body = rest() }, upper(0)), wingsP(0))),
		K(windup - 0.05, "Quad", merge(merge({ Body = coilSquash }, upper(20, 4)), wingsP(-30, 6))),
		K(windup, "Quad", merge(merge({ Body = coilSquash }, upper(20, 4)), wingsP(-30, 6))),
		-- the spring lets go
		K(windup + 0.03, "Quad", merge(merge({ Body = { p = { 0, 0.04, -0.1 }, s = { 0.95, 1.1, 0.95 } } }, upper(4)), wingsP(20, 0))),
		K(ti, "Quad", merge(merge({ Body = { p = { 0, 0.01, -0.2 }, s = { 1.04, 0.96, 1.04 } } }, upper(-10, -4)), wingsP(70, -10, 1.2, { 0, 0, -0.04 }))),
		K(th, "Quad", merge(merge({ Body = { p = { 0, 0, -0.2 }, s = { 1.02, 0.98, 1.02 } } }, upper(-8, -4)), wingsP(35, -4))),
		K(t2, "Quad", merge(merge({ Body = { p = { 0, 0.01, -0.2 }, s = { 1.03, 0.97, 1.03 } } }, upper(-8, -4)), wingsP(55, -8, 1.1, { 0, 0, -0.03 }))),
		K(t2 + 0.05, "Quad", merge(upper(-6, -2), wingsP(20, 0))),
		K(endT, "Back", merge(merge({ Body = rest() }, upper(0)), wingsP(0))),
	}
	return Lib.expand(Lib.sorted(keys), geo, NEST)
end

-- the gloat at t0: three big bounces on the spring, the wings fanning up and down with them
local function gloat(t0)
	local keys = { K(t0, "Quad", merge(merge({ Body = rest() }, upper(0)), wingsP(0))) }
	for i = 0, 2 do
		local t = t0 + 0.02 + i * 0.1
		table.insert(keys, K(t + 0.04, "Quad", merge(merge({ Body = { p = { 0, 0.05, 0 }, s = { 0.95, 1.1, 0.95 } } }, upper(8, 6)), wingsP(-15, 10))))
		table.insert(keys, K(t + 0.09, "QuadIn", merge(merge({ Body = { p = { 0, 0, 0 }, s = { 1.08, 0.88, 1.08 } } }, upper(0)), wingsP(5, -8))))
	end
	table.insert(keys, K(t0 + 0.35, "Back", merge(merge({ Body = rest() }, upper(0)), wingsP(0))))
	return Lib.expand(Lib.sorted(keys), geo, NEST)
end

local pair = Lib.attackPair(strike, gloat, { strike = "FistR", second = true })
pair.gloat = { length = 0.35, keys = gloat(0) }
pair.cheer = pair.gloat

-- the guard (1.0 s, 24 samples): the sway, the spring (two bounces), the wings rippling a quarter of the sway's cycle late, fists held up a little
pair.guard = {
	length = 1.0, loop = true, blendIn = 0.12,
	keys = Lib.expand(Lib.cycle(24, function(ph)
		local c = Lib.cos(ph, 1)
		-- the spring: 0 at a landing (ph 0, 0.5), 1 at the top (0.25, 0.75); squash at the landing, stretch at the top
		local up = Lib.bob2(ph)
		local sy = 0.92 + 0.14 * up
		local sx = 1.04 - 0.07 * up
		local rip = 6 * Lib.sin(ph, 1, 0.25)
		return {
			Body = { r = { 0, 0, 6 * c }, p = { 0, 0.03 * up, 0 }, s = { sx, sy, sx } },
			Upper = { r = { 0, 0, -1.5 * c } },
			Head = { r = { 0, 0, 0 } },
			FistL = { r = { rip, 0, 0 }, p = { 0, 0.01, -0.02 } },
			FistR = { r = { rip, 0, 0 }, p = { 0, 0.01, -0.02 } },
		}
	end), geo, NEST),
}
-- the walk (the swayer's glide on the coil) with the wings rippling: the swayer's walk keys the fists +-10 about x already (Lib.cycle 12); the ripple is that swing
-- a quarter cycle late, so it is written here in full
pair.walk = {
	length = 1.0, loop = true, blendIn = 0.2,
	keys = Lib.expand(Lib.cycle(12, function(ph)
		local sn, bob, lag = Lib.sin(ph, 1), Lib.bob2(ph), Lib.sin(ph, 1, 0.12)
		return {
			Body = { p = { 0.02 * sn, 0.015 * bob, 0 }, r = { 0, 8 * Lib.sin(ph, 1, 0.06), 0 }, s = { 1.02 - 0.03 * bob, 0.96 + 0.06 * bob, 1.02 - 0.03 * bob } },
			Upper = { r = { -4, 0, 7 * lag } },
			Head = { r = { 0, -6 * lag, 0 } },
			FistL = { r = { 8 * Lib.sin(ph, 1, 0.25), 0, 0 } },
			FistR = { r = { 8 * Lib.sin(ph, 1, 0.25), 0, 0 } },
		}
	end), geo, NEST),
}
return pair
