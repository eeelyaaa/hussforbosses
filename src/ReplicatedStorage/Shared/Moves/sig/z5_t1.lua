--!nonstrict
-- Moves/sig/z5_t1: Cinder Newt (m6-creatures-c.md s1), the scorpion's rig (tailed.lua's guard, walk and pad extras; its _geo.lua row has its own pivots, which are the
-- scorpion's x 20/28 within 0.02 H, and the scorpion's guard). The paddle tail (TailB) rides the tail root (TailA). Personality: THE FUSE, the ember row along the
-- spine and the paddle (Body_Neon1..3, TailB_Neon1..2) lit one after another every 2 s by BossFx (Config.BossFx.FUSE_RUN), fast before the signature.
--   idle      the set's, plus THE COCKY LOOK twice a loop: the flat head tips up 10 and rolls 8 (a smug chin-up), the paddle gives one slow proud swish.
--   attack    0.45 s "flicks its tail and throws a spray of ember cubes": 0.00-0.15 the body dips, the tail coils back (TailA +20, TailB +30 on its guard: BossFx runs the
--             fuse fast on the wind-up); 0.15-0.21 the paddle flicks over the body so its tip lands at the player's chest (impact 0.21 s, strike part TailB; BossFx's 6
--             ember cubes, Effects creatureFx.z5_t1.puff); 0.33 s FistR jabs 0.25 H (pop 1.2).
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the gloat: it rears its head back twice (the whole row flashes lit twice: BossFx on the gloat).
local Tailed = require(script.Parent.Parent.tailed)
local Geo = require(script.Parent.Parent._geo)
local Lib = require(script.Parent.Parent._lib)
local K, rest = Lib.K, Lib.rest

local geo = Geo.creatures.z5_t1
local NEST = { parent = "TailA", children = { "TailB" } }
local gA, gB = geo.guard.A, geo.guard.B
local OPTS = {
	-- absolute tail angles (TailB local to TailA): coiled back 20 / 30 past the guard, then flung over the body with a flick of the paddle
	windA = { gA[1] + 20, 0, 0 }, windB = { gB[1] + 30, 0, 0 }, hitA = { -46, 0, 0 }, hitB = { 30, 0, 0 }, stab = 12,
}

-- the tail's deviation from its guard (as tailed.lua keys it)
local function tail(a, b, yaw)
	return { TailA = { r = { a - gA[1], yaw or 0, 0 } }, TailB = { r = { b - gB[1], 0, 0 } } }
end

-- the gloat at t0: rears the head back (pitch up 22) twice with a hop, the paddle held high and quivering
local function gloat(t0)
	local function k(t, ease, up)
		local pose = up and tail(30, 24) or tail(gA[1], gB[1])
		pose.Body = up and { p = { 0, 0.03, 0.02 }, r = { 6, 0, 0 } } or rest()
		pose.Head = up and { r = { 22, 0, 6 } } or rest()
		pose.FistL = up and { p = { 0, 0.05, 0 } } or rest()
		pose.FistR = up and { p = { 0, 0.05, 0 } } or rest()
		return K(t, ease, pose)
	end
	return Lib.expand({
		k(t0, "Quad", false),
		k(t0 + 0.06, "Quad", true),
		K(t0 + 0.13, "Quad", Lib.merge(tail(26, 30), { Head = { r = { 8, 0, -4 } }, Body = { p = { 0, 0.01, 0 } } })),
		k(t0 + 0.2, "Quad", true),
		k(t0 + 0.35, "Back", false),
	}, geo, NEST)
end

local attack = { length = 0.45, impactAt = 0.21, impact2At = 0.33, strike = "TailB", keys = Tailed.strike(geo, 0.15, 0.45, OPTS) }
local lastKeys = Tailed.strike(geo, 0.2, 0.65, OPTS)
for _, key in ipairs(gloat(0.65)) do
	table.insert(lastKeys, key)
end
local lastHeart = { length = 1.0, impactAt = 0.26, impact2At = 0.38, strike = "TailB", keys = Lib.sorted(Lib.mergeSameTime(lastKeys)) }
local g = { length = 0.35, keys = gloat(0) }

-- the idle: the set's (built from this creature's row), plus the cocky look at 2.2 s and 5.4 s: chin up 10 and a roll of 8 held 0.5 s, the paddle swishing once
local idle
do
	local set = Tailed.build(geo)
	idle = Lib.copyMove(set.idle)
	for _, t0 in ipairs({ 2.2, 5.4 }) do
		local look = {
			{ t0, rest(), 0 }, { t0 + 0.15, { r = { 10, 0, 8 } }, 14 }, { t0 + 0.65, { r = { 10, 0, 8 } }, -10 }, { t0 + 0.85, rest(), 0 },
		}
		local keys = {}
		for _, l in ipairs(look) do
			local t, hp, swish = l[1], l[2], l[3]
			local base = Lib.sampleAt(idle, "Head", t) or rest()
			local p = base.p or { 0, 0, 0 }
			-- the tail: its idle sway at that time, plus the swish (yaw of the root): authored as the deviation, expanded below
			table.insert(keys, K(t, "Sine", Lib.merge({ Head = { p = p, r = hp.r or { 0, 0, 0 } } }, tail(gA[1], gB[1], swish))))
		end
		-- the idle's own tail keys near the look are replaced by these (the idle is flat already: expand only these, then drop the idle's tail keys inside the window)
		Lib.expand(keys, geo, NEST)
		for i = #idle.keys, 1, -1 do
			local k = idle.keys[i]
			if k.t > t0 - 1e-6 and k.t < t0 + 0.85 + 1e-6 and (k.pose.TailA or k.pose.TailB or k.pose.Head) then
				k.pose.TailA, k.pose.TailB, k.pose.Head = nil, nil, nil
				if next(k.pose) == nil then
					table.remove(idle.keys, i)
				end
			end
		end
		for _, k in ipairs(keys) do
			table.insert(idle.keys, k)
		end
	end
	idle.keys = Lib.sorted(Lib.mergeSameTime(idle.keys))
end

-- the counter reaction: the set's stagger with a Quad recovery and a 0.04 H hold lift (as swayer.lua's): the long paddle, tipped back on the guard's tail angle, went
-- 0.15 studs under the pad on the Back overshoot of the recovery (FightBackFx play run, 2026-11-30)
-- The big hit: tailed.lua's, but the paddle is flung UP (TailA -12, TailB -10 on the guard) as the body tips back 12: the set's tail swing down (30 / 24) on top of
-- the guard's tail angle put the paddle 0.037 H under the pad at the peak (an edit-mode sum of guard + stagger, 2026-11-30). The stagger is built from this hit.
local hitBig
do
	local lift = geo.back * math.sin(math.rad(12))
	local function all(a, b)
		return Lib.merge({ Body = rest(), Head = rest() }, { TailA = { r = { a, 0, 0 } }, TailB = { r = { b, 0, 0 } } })
	end
	hitBig = {
		length = 0.3, flashAt = 0, impactAt = 0, perfectScale = 1.25,
		keys = Lib.expand(Lib.sorted({
			K(0, "Quad", Lib.merge({ FistL = rest(), FistR = rest() }, all(0, 0))),
			K(0.06, "Quad", Lib.merge({
				Body = { p = { 0, lift, 0.2 }, r = { 12, 0, 0 }, s = { 1.1, 0.9, 1.1 } },
				FistL = { p = { 0, -0.1, 0 } }, FistR = { p = { 0, -0.1, 0 } }, Head = { r = { 20, 0, 0 } },
			}, { TailA = { r = { -12, 0, 0 } }, TailB = { r = { -10, 0, 0 } } })),
			K(0.15, "Quad", Lib.merge({ Body = { p = { 0, 0, 0.2 }, r = { -6, 0, 0 }, s = 1 }, Head = rest() }, { TailA = { r = { -6, 0, 0 } }, TailB = { r = { -4, 0, 0 } } })),
			K(0.16, "Quad", { FistL = { p = { 0, -0.1, 0 } }, FistR = { p = { 0, -0.1, 0 } } }),
			K(0.3, "Back", Lib.merge({ FistL = rest(), FistR = rest(), Body = rest() }, { TailA = rest(), TailB = rest() })),
		}), geo, NEST),
	}
end
local staggered = Lib.stagger(hitBig, { outEase = "Quad", holdLift = 0.04 })

return { attack = attack, lastHeart = lastHeart, gloat = g, cheer = g, idle = idle, hitBig = hitBig, staggered = staggered }
