if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- ModuleScript HFB_Shots (StarterPlayerScripts), built by studio/BuildPhotoMode.lua. STUDIO ONLY. The shot list of the promo camera rig (CamRig.lua) as DATA.
-- Shots.build(name, ctx) -> a CamRig shot. Lane shots need no ctx; the others take what the client measured in the world (see META.needs):
--   ctx.zones    7 or 6: how many zones are live (Config.Features.FLAGS.ZONE7.Live; the helper passes it). Default 7 (ZONE7 is Live since 2026-12-03).
--   ctx.subject  { center = Vector3 (the middle of the boss's box), size = Vector3, facing = Vector3 (flat unit; default -Z, the way lane bosses face: toward the hub) }
--   ctx.plot     { o, ex, ey } the player's base frame (Carry.plotFrame: o = plot-local (0, 0), ex = across, ey = deep), plus ctx.avatar / ctx.bag / ctx.yard
--   ctx.target   function(t) -> CFrame of the carrying avatar (live)
-- Map numbers (studio/photo/Rigs.lua, measured 2026-11-30; Config.Zones; studio/BuildLaneEnd.lua): lane axis X 206, floor Y 0.4, gate n at Z 236 + 200 (n - 1),
-- the lane's end wall at Z 1436 (6 zones) or 1636 (zone 7 live), gate lintels hang about Y 11..17 over the lane and the hub gantry beam is Y 11..20 at Z 169, so
-- every lane shot flies at Y 5 to 7.5 (with the rig's 1.5 stud clearance sphere it stays under Y 9).
local Shots = {}

Shots.LANE_X = 206
function Shots.G(n: number): number return 236 + 200 * (n - 1) end
function Shots.laneEnd(zones: number): number return if zones >= 7 then 1636 else 1436 end

-- name -> { duration, needs, setup (the server's set-up kind), avatar (the player's avatar stays on screen) }
Shots.META = {
	lane_low = { duration = 8, needs = "none", setup = "flythrough", avatar = false },
	lane_zone1 = { duration = 4, needs = "none", setup = "flythrough", avatar = false },
	lane_zone2 = { duration = 4, needs = "none", setup = "flythrough", avatar = false },
	lane_zone3 = { duration = 4, needs = "none", setup = "flythrough", avatar = false },
	lane_zone4 = { duration = 4, needs = "none", setup = "flythrough", avatar = false },
	lane_zone5 = { duration = 4, needs = "none", setup = "flythrough", avatar = false },
	lane_zone6 = { duration = 4, needs = "none", setup = "flythrough", avatar = false },
	lane_zone7 = { duration = 4, needs = "none", setup = "flythrough", avatar = false, zone7 = true },
	bag_push = { duration = 5, needs = "bag", setup = "punch", avatar = true },
	boss_orbit = { duration = 5, needs = "boss", setup = "bossview", avatar = false },
	boss_push = { duration = 3, needs = "boss", setup = "bossview", avatar = false },
	boss_spin = { duration = 5, needs = "boss", setup = "bossview", avatar = false }, -- a full circle; every boss stands on SPIN_SPOT so takes of different bosses cut together
	carry_follow = { duration = 6, needs = "target", setup = "carry", avatar = true },
	base_rise = { duration = 6, needs = "plot", setup = "base", avatar = true },
	titan_reveal = { duration = 6, needs = "titan", setup = "titan", avatar = false },
}
Shots.ORDER = { "lane_low", "lane_zone1", "lane_zone2", "lane_zone3", "lane_zone4", "lane_zone5", "lane_zone6", "lane_zone7", "bag_push", "boss_orbit", "boss_push", "boss_spin", "carry_follow", "base_rise", "titan_reveal" }

-- the shots that exist for this many live zones (zone 7's pass only when zone 7 is live)
function Shots.names(zones: number?): { string }
	local out = {}
	for _, n in ipairs(Shots.ORDER) do
		if not (Shots.META[n].zone7 and (zones or 7) < 7) then table.insert(out, n) end
	end
	return out
end

local function flat(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end
local function rotY(v: Vector3, deg: number): Vector3 return CFrame.Angles(0, math.rad(deg), 0):VectorToWorldSpace(v) end
local function pt(x: number, y: number, z: number): Vector3 return Vector3.new(x, y, z) end

-- ---------------------------------------------------------------- the lane
local function laneLow(zones: number): any
	local X, G = Shots.LANE_X, Shots.G
	local pts = { pt(X - 8, 7, 128), pt(X, 6.5, 172), pt(X + 4, 5.6, 216) }
	for n = 1, zones do
		local s = if n % 2 == 0 then 1 else -1
		table.insert(pts, pt(X + s * 8, 5.6, G(n) + 6))
		table.insert(pts, pt(X - s * 8, 6.2, G(n) + 110))
	end
	table.insert(pts, pt(X, 6.4, Shots.laneEnd(zones) - 60))
	return {
		name = "lane_low", kind = "path", duration = 8, points = pts, lookAhead = 90, lookOffset = pt(0, -1.2, 0),
		easeIn = 0.1, easeOut = 0.16, bank = { amount = 7, smooth = 70 },
		fov = { { u = 0, v = 62 }, { u = 1, v = 80 } },
	}
end

local function laneZone(n: number): any
	local X, g = Shots.LANE_X, Shots.G(n)
	local s = if n % 2 == 1 then 1 else -1 -- zone 1: the Giant's fist stands at X 214..222 about 35 studs in, so the camera is on the left there
	local reach = if n == 7 then 75 else 105 -- zone 7: its pad bosses stand across the lane from 90 studs in
	return {
		name = "lane_zone" .. n, kind = "path", duration = 4, lookAhead = 45, lookOffset = pt(0, -0.8, 0),
		points = { pt(X + s * 10, 6, g - 70), pt(X, 5.6, g - 10), pt(X - s * 8, 6, g + 40), pt(X + s * 2, 6.4, g + reach) },
		easeIn = 0.14, easeOut = 0.26, bank = { amount = 6, smooth = 50 },
		fov = { { u = 0, v = 58 }, { u = 1, v = 68 } },
	}
end

-- ---------------------------------------------------------------- the bag
local function bagPush(ctx: any): any
	local a = ctx.avatar
	local d = flat(ctx.bag - a).Unit
	local side = d:Cross(Vector3.yAxis)
	if ctx.yard and side:Dot(ctx.yard) < 0 then side = -side end
	local from = (side * 0.94 + d * 0.34).Unit
	local sweep = if rotY(from, 15):Dot(d) > rotY(from, -15):Dot(d) then 15 else -15 -- drift toward the bag side, so the swing comes at the lens
	return {
		name = "bag_push", kind = "orbit", duration = 5, easeIn = 0.1, easeOut = 0.3,
		orbit = { center = a + pt(0, 1.2, 0), from = from, angle = { 0, sweep }, radius = { 17, 7 }, height = { 2.4, 1.7 }, look = d * 1.6 + pt(0, 0.2, 0) },
		fov = { { u = 0, v = 56 }, { u = 0.8, v = 44 }, { u = 1, v = 44 } },
		punch = { { u = 0.84, amount = 16, attack = 0.08, decay = 0.4 } },
	}
end

-- ---------------------------------------------------------------- bosses
local function subjectOf(ctx: any): (Vector3, Vector3, Vector3, number, number)
	local s = ctx.subject
	local f = flat(s.facing or -Vector3.zAxis)
	f = if f.Magnitude > 1e-3 then f.Unit else -Vector3.zAxis
	return s.center, s.size, f, math.max(s.size.X, s.size.Z), s.size.Y
end

local function bossOrbit(ctx: any): any
	local c, _, f, hd, H = subjectOf(ctx)
	local r0 = math.min(hd * 0.5 + H * 0.9 + 5, 38) -- inside the lane room (walls 46 from the axis)
	return {
		name = "boss_orbit", kind = "orbit", duration = 5, easeIn = 0.2, easeOut = 0.2,
		orbit = { center = c, from = rotY(f, -25), angle = { 0, 90 }, radius = { r0, r0 * 0.92 }, height = { math.max(-H * 0.3, -H / 2 + 2.6), H * 0.42 }, look = pt(0, H * 0.12, 0), lookTo = pt(0, H * 0.22, 0) },
		fov = { { u = 0, v = 46 }, { u = 1, v = 54 } },
	}
end

-- boss_spin (the manager, 2026-12-04: "go fully around the boss, and the boss switches while the camera keeps going around"): one full circle at a
-- steady speed, the same angle at the same time for every boss, each framed by its own size. Record it once per boss and cut between the takes.
Shots.SPIN_SPOT = { zone = 3, u = 150, dx = 0 }
local function bossSpin(ctx: any): any
	local c, _, f, hd, H = subjectOf(ctx)
	local r = math.min(hd * 0.5 + H * 0.9 + 5, 38)
	return {
		name = "boss_spin", kind = "orbit", duration = 5, easeIn = 0.04, easeOut = 0.04,
		orbit = { center = c, from = rotY(f, -25), angle = { 0, 360 }, radius = { r, r }, height = { H * 0.1, H * 0.1 }, look = pt(0, H * 0.14, 0) },
		fov = { { u = 0, v = 50 }, { u = 1, v = 50 } },
	}
end

local function bossPush(ctx: any): any
	local c, _, f, hd, H = subjectOf(ctx)
	return {
		name = "boss_push", kind = "orbit", duration = 3, easeIn = 0.05, easeOut = 0.45,
		orbit = { center = c, from = rotY(f, 8), angle = { 0, 0 }, radius = { math.min(hd * 0.5 + H * 1.9 + 8, 55), hd * 0.5 + H * 0.45 + 3.2 }, height = { H * 0.12, H * 0.3 }, look = pt(0, H * 0.3, 0) },
		fov = { { u = 0, v = 52 }, { u = 0.85, v = 40 }, { u = 1, v = 40 } },
	}
end

local function titanReveal(ctx: any): any
	local c, _, f, hd, H = subjectOf(ctx)
	local feet = c - pt(0, H / 2, 0)
	local side = f:Cross(Vector3.yAxis)
	local r0 = hd * 0.5 + H * 0.55 + 6
	return {
		name = "titan_reveal", kind = "path", duration = 6, easeIn = 0.15, easeOut = 0.3,
		points = {
			{ pos = feet + f * r0 - side * (hd * 0.12) + pt(0, 2.8, 0), look = feet + pt(0, H * 0.12, 0) },
			{ pos = feet + f * (r0 * 0.93) + pt(0, 3.0, 0), look = feet + pt(0, H * 0.5, 0) },
			{ pos = feet + f * (r0 * 0.85) + side * (hd * 0.1) + pt(0, 3.4, 0), look = feet + pt(0, H * 0.95, 0) },
		},
		fov = { { u = 0, v = 52 }, { u = 1, v = 66 } },
	}
end

-- ---------------------------------------------------------------- carry and base
local function carryFollow(ctx: any): any
	return {
		name = "carry_follow", kind = "follow", duration = 6, easeIn = 0.05, easeOut = 0.05,
		follow = { target = ctx.target, offset = pt(4.2, 3.4, 8.5), offsetTo = pt(5.4, 2.9, 6.5), look = pt(0, 4, -2) },
		shake = { amp = 0.1, roll = 0.35, freq = 2.2, seed = 3, fade = 0.5 },
		fov = { { u = 0, v = 56 }, { u = 1, v = 52 } },
	}
end

local function baseRise(ctx: any): any
	local o, ex, ey = ctx.plot.o, ctx.plot.ex, ctx.plot.ey
	local function w(x: number, y: number, h: number): Vector3 return o + ex * x + ey * y + pt(0, h, 0) end
	return {
		name = "base_rise", kind = "path", duration = 6, easeIn = 0.2, easeOut = 0.25,
		points = {
			{ pos = w(25, -46, 5), look = w(25, 28, 5) },
			{ pos = w(25, -34, 18), look = w(25, 34, 3) },
			{ pos = w(25, -20, 40), look = w(25, 44, 0) },
		},
		fov = { { u = 0, v = 64 }, { u = 1, v = 56 } },
	}
end

function Shots.build(name: string, ctx: any?): any
	ctx = ctx or {}
	local zones = ctx.zones or 7
	if name == "lane_low" then return laneLow(zones) end
	local z = tonumber(name:match("^lane_zone(%d)$"))
	if z then
		assert(z <= zones, "Shots: zone " .. z .. " is not live")
		return laneZone(z)
	end
	if name == "bag_push" then return bagPush(ctx) end
	if name == "boss_orbit" then return bossOrbit(ctx) end
	if name == "boss_push" then return bossPush(ctx) end
	if name == "boss_spin" then return bossSpin(ctx) end
	if name == "titan_reveal" then return titanReveal(ctx) end
	if name == "carry_follow" then return carryFollow(ctx) end
	if name == "base_rise" then return baseRise(ctx) end
	error("Shots: unknown shot '" .. tostring(name) .. "'", 0)
end

-- where a lane boss of this id stands (as PhotoMode.BOSSES / the helper's prepare): zone from the id, `u` studs inside the gate. Used when the id is not in that list.
function Shots.bossSpot(id: string, u: number?): Vector3?
	local zone = tonumber(id:match("^z(%d)_t%d"))
	if not zone then return nil end
	return Vector3.new(Shots.LANE_X, 0.4, Shots.G(zone) + (u or 110))
end

return Shots
