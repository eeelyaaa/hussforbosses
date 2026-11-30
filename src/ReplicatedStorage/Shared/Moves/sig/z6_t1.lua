--!nonstrict
-- Moves/sig/z6_t1: Moon Mite (m6-creatures-c.md s6), a squat stomper (squat.lua: the guard's hop each ring, hits, defeat, pad extras); Sig = the two antennae, which
-- share the Head's hinge (squat.lua keys them with the Head) and TRAIL: pitch +-15 lagging 0.12, whipping on every hop. Personality: THE CYCLOPS GLARE.
-- THE SQUINT (TEAM CALL CRS3-2): the sheet asks for a Head squash (1.04 wide, 0.85 tall); the pack's style guide says "the head is never scaled" (s5, and
-- Moves.check holds Head at scale 1), so the squint is the single brow coming DOWN over the eye: the head tips 9 forward for 0.12 s while the dome squashes
-- (Body 1.04 wide, 0.92 tall) and the antennae flatten back 20. Every 2.5 s in the idle and on every wind-up.
--   walk      the Roll Beetle's (the scorpion's recipe without a tail: two bobs of 0.02 H a cycle, yaw +-6, the head leaning 6, the fists +-18), quick little steps,
--             the antennae whipping +-15 twice a cycle, lagging 0.12.
--   attack    0.45 s "squints its one big eye and headbutts, antennae whipping": 0.00-0.15 the squint, the body rocks back 15, the antennae swing back 30; 0.15-0.21 a
--             hop forward half a step and 0.08 H up, the dome's front lands at the player's chest (impact 0.21 s, strike part Head), the antennae whip forward
--             lagging; 0.33 s FistR jabs 0.25 H (pop 1.2).
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the gloat: the antennae spin round twice (yaw 720, stepped 45 every 0.02 s), a happy hop.
local Squat = require(script.Parent.Parent.squat)
local Lib = require(script.Parent.Parent._lib)
local K, rest = Lib.K, Lib.rest

local function face(hx, sx, hp)
	-- the head and the antennae on the one hinge; sx = the antennae's own extra pitch (their trail)
	return { Head = { r = { hx, 0, 0 }, p = hp }, Sig = { r = { hx + sx, 0, 0 }, p = hp } }
end

local function strike(windup, endT)
	local ti, th = windup + 0.06, windup + 0.12
	local tJ = ti + 0.12
	local squint = { p = { 0, -0.02, 0.04 }, r = { 15, 0, 0 }, s = { 1.04, 0.92, 1.04 } }
	local keys = {
		K(0, "Quad", Lib.merge({ Body = rest(), FistR = rest() }, face(0, 0))),
		-- the squint snaps (the brow down in 0.05 s), the rock back and the antennae build to the hold (a wind-up that reads as building, FightBackFx)
		K(0.05, "Quad", Lib.merge({ Body = { p = { 0, -0.01, 0.01 }, r = { 4, 0, 0 }, s = { 1.03, 0.94, 1.03 } } }, face(-9, 8))),
		K(windup - 0.05, "Quad", Lib.merge({ Body = squint }, face(-9, 30))),
		K(windup, "Quad", Lib.merge({ Body = squint }, face(-9, 30))),
		-- the hop: up 0.08 H and half a step in, pitching forward so the dome's front leads
		K(windup + 0.03, "Quad", Lib.merge({ Body = { p = { 0, 0.08, -0.06 }, r = { -10, 0, 0 }, s = { 0.97, 1.04, 0.97 } } }, face(-6, 20))),
		K(ti, "Quad", Lib.merge({ Body = { p = { 0, 0.02, -0.12 }, r = { -14, 0, 0 }, s = { 1.06, 0.94, 1.06 } } }, face(-4, -10))),
		K(th, "Quad", Lib.merge({ Body = { p = { 0, 0, -0.12 }, r = { -6, 0, 0 }, s = { 1.04, 0.96, 1.04 } } }, face(-2, -30))),
		K(th + 0.06, "Quad", face(0, 12)),
		K(tJ - 0.04, "Quad", { FistR = { p = { 0, 0, 0.03 } } }),
		K(tJ, "Quad", Lib.merge({ FistR = { p = { 0, 0, -0.25 }, s = 1.2 } }, face(0, -6))),
		K(endT, "Back", Lib.merge({ Body = rest(), FistR = rest() }, face(0, 0))),
	}
	return keys
end

-- the gloat at t0: a happy hop, the antennae spinning round twice in 45 degree steps (a hold and a step 2 ms apart each), the eye squinting shut on the landing
local function gloat(t0)
	local keys = {
		K(t0, "Quad", Lib.merge({ Body = rest() }, { Head = rest() })),
		K(t0 + 0.1, "Quad", { Body = { p = { 0, 0.06, 0 }, s = { 0.97, 1.04, 0.97 } }, Head = { r = { 6, 0, 0 } } }),
		K(t0 + 0.22, "QuadIn", { Body = { s = { 1.06, 0.92, 1.06 } }, Head = { r = { -8, 0, 0 } } }),
		K(t0 + 0.35, "Back", { Body = rest(), Head = rest() }),
	}
	local a = 0
	table.insert(keys, K(t0 + 0.01, "Linear", { Sig = { r = { 0, 0, 0 } } }))
	for i = 1, 16 do
		local t = t0 + 0.01 + i * 0.02
		table.insert(keys, K(t - 0.002, "Linear", { Sig = { r = { 0, a, 0 } } }))
		a = a + 45
		table.insert(keys, K(t, "Linear", { Sig = { r = { 0, a, 0 } } }))
	end
	table.insert(keys, K(t0 + 0.35, "Quad", { Sig = { r = { 0, 720, 0 } } }))
	return keys
end

local pair = Lib.attackPair(strike, gloat, { strike = "Head", second = true })
pair.gloat = { length = 0.35, keys = Lib.sorted(gloat(0)) }
pair.cheer = pair.gloat

-- the squint, on top of a loop's own pose at t0 (the idle carries the bob in Body / Head / Sig p): the head tips 9, the dome squashes, the antennae flatten 20
local function squintInto(mv, t0)
	local seq = { { 0, 0, 0 }, { 0.04, 1, 1 }, { 0.16, 1, 1 }, { 0.24, 0, -0.4 }, { 0.36, 0, 0 } }
	for _, s in ipairs(seq) do
		local t = t0 + s[1]
		local b = Lib.sampleAt(mv, "Body", t) or rest()
		local h = Lib.sampleAt(mv, "Head", t) or rest()
		local bs = b.s or { 1, 1, 1 }
		local w = s[2]
		table.insert(mv.keys, K(t, "Quad", {
			Body = { p = b.p, r = b.r, s = { bs[1] + 0.04 * w, bs[2] - 0.08 * w, bs[3] + 0.04 * w } },
			Head = { p = h.p, r = { -9 * w, 0, 0 } },
			Sig = { p = h.p, r = { -9 * w + 20 * s[3], 0, 0 } },
		}))
	end
	for i = #mv.keys, 1, -1 do
		local k = mv.keys[i]
		local own = false
		for _, s in ipairs(seq) do if math.abs(k.t - (t0 + s[1])) < 1e-6 and k.pose.Body and k.pose.Head and k.pose.Sig and k.ease == "Quad" then own = true end end
		if not own and k.t > t0 + 1e-6 and k.t < t0 + 0.36 - 1e-6 and (k.pose.Body or k.pose.Head or k.pose.Sig) then
			k.pose.Body, k.pose.Head, k.pose.Sig = nil, nil, nil
			if next(k.pose) == nil then table.remove(mv.keys, i) end
		end
	end
	mv.keys = Lib.sorted(Lib.mergeSameTime(mv.keys))
	return mv
end

do
	local idle = Lib.copyMove(Squat.idle)
	for _, t0 in ipairs({ 0.9, 3.4, 5.9 }) do
		squintInto(idle, t0)
	end
	pair.idle = idle
end

-- the walk: the Roll Beetle's (sig/z2_t1), the antennae whipping twice a cycle
pair.walk = {
	length = 1.0, loop = true, blendIn = 0.2,
	keys = Lib.cycle(12, function(ph)
		local sn, cs, bob = Lib.sin(ph, 1), Lib.cos(ph, 1), Lib.bob2(ph)
		return {
			Body = { p = { 0, 0.02 * bob, 0 }, r = { 0, 6 * sn, 0 } },
			Head = { r = { -6, 0, 0 }, p = { 0, -0.01 * bob, 0 } },
			Sig = { r = { -6 + 15 * Lib.sin(ph, 2, 0.12), 0, 0 }, p = { 0, -0.01 * bob, 0 } },
			FistL = { r = { 18 * cs, 0, 0 } },
			FistR = { r = { -18 * cs, 0, 0 } },
		}
	end),
}
return pair
