if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- ModuleScript HFB_CamRig (StarterPlayerScripts), built by studio/BuildPhotoMode.lua. STUDIO ONLY (the photo helper's purge removes it on a live server).
-- The promo camera rig (vault/proposals/2026-12-03-video-producer.md V1, V2). A PURE module: no workspace, no clock, no random. A shot is DATA and
--   CamRig.sample(shot, t, aspect?) -> CFrame, fov
-- depends only on t (seconds from the shot's start; follow shots also on their target function), so a shot can be played in real time, slowed by a factor
-- (the caller scales t) or stepped frame by frame (t = frame / fps).
--
-- SHOT (a plain table; every field except `kind` and `duration` is optional):
--   name, duration (s), kind = "path" | "orbit" | "follow"
--   easeIn, easeOut  fractions of the duration (0..0.5 each) spent speeding up / slowing down; progress p(x) has a trapezoid speed profile whose ramps are
--                    smoothsteps (closed form below). 0 and 0 = constant speed. Default 0.12 and 0.12.
--   fov              { { u = 0..1, v = degrees, ease = "smooth"|"linear"? }, ... }  keys over the duration (u = fraction of the duration), eased between keys
--   punch            { { u, amount = degrees (+ widens, - tightens), attack = s, decay = s }, ... }  a smooth bump added to the field of view
--   shake            { amp = studs, roll = degrees, freq = Hz, seed = number, fade = s }  deterministic: sums of sines, bounded, no engine noise
--   rot90            true: the camera is rolled 90 degrees (see ROT90 below)
--  path:   points = { { pos = Vector3, look = Vector3? }, ... }  (a bare Vector3 is a point with no look). Centripetal Catmull-Rom through the positions,
--          arc-length reparameterised, so before easing the camera moves at a constant speed. Aim: if EVERY point has a `look`, a second spline through the looks
--          (same parameter as the eye); otherwise the point `lookAhead` studs further along the path (beyond the ends: along the end tangent).
--          lookOffset = Vector3 added to the aim. bank = { amount = degrees (the clamp), smooth = studs (blur window, default 60), ref = rad/stud? }.
--  orbit:  orbit = { center = Vector3, from = Vector3 (flat direction centre -> camera at angle 0), angle = { a0, a1 } degrees about +Y (right-handed, so
--          positive = counter-clockwise seen from above), radius = { r0, r1 }, height = { h0, h1 } (camera Y above the centre), look = Vector3 offset from the centre,
--          lookTo = Vector3? (offset at the end) }
--  follow: follow = { target = function(t) -> CFrame (the moving subject), offset = Vector3, offsetTo = Vector3?, look = Vector3, lookTo = Vector3? }
--          offsets are in the subject's yaw-only frame: x right, y up, z BEHIND (the subject faces -Z).
--
-- ROLL AND BANK. Roll is a rotation about the view axis. bank > 0 means banking INTO a right turn (the camera's up tips toward its right), which is a
-- rotation of the camera about local Z by -bank (Roblox: +Z points back at the viewer; a positive rotation about it is counter-clockwise on screen).
--
-- ROT90 (the vertical picture from a landscape viewport). Capture a landscape viewport (ideally exactly 16:9, for example a 1920 x 1080 emulator device),
-- then turn the video 90 degrees CLOCKWISE in the edit (ffmpeg: transpose=1). The camera is therefore rolled 90 degrees clockwise as seen from behind
-- (rotation about local Z by -90 degrees): world-up then lies along the viewport's LEFT, and a clockwise turn of the picture brings it back to the top.
--   Field of view. Roblox's FieldOfView (FieldOfViewMode.Vertical, which the helper sets explicitly) spans the viewport's HEIGHT H, its short side. A shot's `fov`
--   is defined as the angle across the SHORT SIDE of the finished picture: the height of a landscape picture and, after the turn, the WIDTH of the portrait one.
--   The portrait picture is 9:16, so it takes a landscape crop of 16:9 out of the viewport (aspect A = W / H):
--     A >= 16/9: crop the long side (W' = H * 16/9). The short side H is whole, so FieldOfView = fov.
--     A <  16/9: crop the short side (H' = W * 9/16 < H), and the angle across H' must be fov:
--                tan(FieldOfView / 2) = tan(fov / 2) * H / H' = tan(fov / 2) * (16/9) / A.
--   Both cases: FieldOfView = 2 atan(tan(fov/2) * max(1, (16/9) / A)). The same formula serves a landscape 16:9 picture cut from a wider or narrower viewport.
--   The portrait picture's long side then spans 2 atan(tan(fov/2) * 16/9) (102 degrees at fov 70), as a landscape 16:9 picture does across its width.
--   Bank and shake are rotations about the view axis and the 90 degrees is one more about the same axis, so they add (the rotations commute): rot90 with banking
--   gives the banked horizon of the plain shot, turned. Shake offsets are taken in the UNROLLED camera's right/up, which after the turn are the finished picture's axes.
local CamRig = {}

local HALF_PI = math.pi / 2
local FOV_MIN, FOV_MAX = 20, 100 -- the shot's fov is held in this range (the finished picture's short-side angle)

-- ---------------------------------------------------------------- small helpers
local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function lerp(a: number, b: number, x: number): number return a + (b - a) * x end

local function flat(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end

-- Progress p(x), x = t / duration, p(0) = 0, p(1) = 1, with ramps of fraction a (start) and b (end): speed rises as a smoothstep over a, holds, falls over b.
-- The area under a smoothstep ramp of length a is a/2 (the integral of 3u^2 - 2u^3 is u^3 - u^4 / 2), so the plateau speed is vmax = 1 / (1 - (a + b) / 2).
function CamRig.progress(x: number, a: number, b: number): number
	x = math.clamp(x, 0, 1)
	a, b = math.clamp(a, 0, 0.5), math.clamp(b, 0, 0.5)
	local vmax = 1 / (1 - (a + b) / 2)
	if a > 0 and x < a then
		local u = x / a
		return vmax * a * (u ^ 3 - u ^ 4 / 2)
	elseif b > 0 and x > 1 - b then
		local w = (1 - x) / b
		return 1 - vmax * b * (w ^ 3 - w ^ 4 / 2)
	end
	return vmax * (a / 2 + (x - a))
end

-- ---------------------------------------------------------------- centripetal Catmull-Rom (Barry-Goldman pyramid, knots t_{i+1} = t_i + |P_{i+1} - P_i|^0.5)
local function segment(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, x: number): Vector3
	local t1 = math.max((p1 - p0).Magnitude, 1e-4) ^ 0.5
	local t2 = t1 + math.max((p2 - p1).Magnitude, 1e-4) ^ 0.5
	local t3 = t2 + math.max((p3 - p2).Magnitude, 1e-4) ^ 0.5
	local u = t1 + (t2 - t1) * x
	local a1 = p0 * ((t1 - u) / t1) + p1 * (u / t1)
	local a2 = p1 * ((t2 - u) / (t2 - t1)) + p2 * ((u - t1) / (t2 - t1))
	local a3 = p2 * ((t3 - u) / (t3 - t2)) + p3 * ((u - t2) / (t3 - t2))
	local b1 = a1 * ((t2 - u) / t2) + a2 * (u / t2)
	local b2 = a2 * ((t3 - u) / (t3 - t1)) + a3 * ((u - t1) / (t3 - t1))
	return b1 * ((t2 - u) / (t2 - t1)) + b2 * ((u - t1) / (t2 - t1))
end

-- a curve through `pts` (>= 2), parameter tau in [1, #pts]; the end ghosts are reflections, so the end tangents point along the end chords
local function curve(pts: { Vector3 }): (number) -> Vector3
	local n = #pts
	return function(tau: number): Vector3
		local i = math.clamp(math.floor(tau), 1, n - 1)
		local p0 = pts[i - 1] or (pts[i] * 2 - pts[i + 1])
		local p3 = pts[i + 2] or (pts[i + 1] * 2 - pts[i])
		return segment(p0, pts[i], pts[i + 1], p3, tau - i)
	end
end

-- ---------------------------------------------------------------- compile a path shot: arc-length table, bank table
local STEPS = 256 -- table steps per segment (short, tight paths such as the Titan reveal need the fine table to hold the 2% speed line)
local compiled: { [any]: any } = setmetatable({}, { __mode = "k" })

local function compilePath(shot: any): any
	local P, L, allLook = {}, {}, true
	for _, pt in ipairs(shot.points) do
		if typeof(pt) == "Vector3" then
			table.insert(P, pt)
			allLook = false
		else
			table.insert(P, pt.pos)
			if pt.look then table.insert(L, pt.look) else allLook = false end
		end
	end
	assert(#P >= 2, "CamRig: a path needs two points")
	local c = {}
	c.eyeAt = curve(P)
	c.lookAt = if allLook and #L == #P then curve(L) else nil
	local tauT, lenT = { 1 }, { 0 }
	local prev, total = c.eyeAt(1), 0
	for seg = 1, #P - 1 do
		for i = 1, STEPS do
			local tau = seg + i / STEPS
			local q = c.eyeAt(tau)
			total += (q - prev).Magnitude
			prev = q
			table.insert(tauT, tau)
			table.insert(lenT, total)
		end
	end
	c.length = total
	local function tauAt(s: number): number
		local lo, hi = 1, #lenT
		while hi - lo > 1 do
			local mid = (lo + hi) // 2
			if lenT[mid] <= s then lo = mid else hi = mid end
		end
		local span = lenT[hi] - lenT[lo]
		return tauT[lo] + (tauT[hi] - tauT[lo]) * (if span > 1e-9 then (s - lenT[lo]) / span else 0)
	end
	c.tauAt = tauAt
	local startT = (c.eyeAt(1 + 1e-3) - c.eyeAt(1)).Unit
	local endT = (c.eyeAt(#P) - c.eyeAt(#P - 1e-3)).Unit
	-- position at distance s; past the ends it goes straight on along the end tangent (so a look-ahead beyond the end stays smooth)
	function c.posAt(s: number): Vector3
		if s <= 0 then return P[1] + startT * s end
		if s >= total then return P[#P] + endT * (s - total) end
		return c.eyeAt(tauAt(s))
	end
	-- bank table: signed turn rate about +Y (+ = turning right) per stud, blurred, normalised with tanh, tapered at both ends
	local bank = shot.bank
	if bank and (bank.amount or 0) > 0 and total > 1 then
		local M = math.max(64, math.ceil(total / 2))
		local ds = total / M
		local hd = {}
		for i = 0, M do
			local s = total * i / M
			local h = flat(c.posAt(s + 1) - c.posAt(s - 1))
			hd[i] = if h.Magnitude > 1e-6 then h.Unit else (hd[i - 1] or Vector3.zAxis)
		end
		local rate = { [0] = 0 }
		for i = 1, M do rate[i] = -(hd[i - 1]:Cross(hd[i])).Y / ds end
		local r = math.max(1, math.floor((bank.smooth or 60) / ds / 2 + 0.5))
		for _ = 1, 2 do
			local out = {}
			for i = 0, M do
				local acc, n = 0, 0
				for j = math.max(0, i - r), math.min(M, i + r) do acc += rate[j] n += 1 end
				out[i] = acc / n
			end
			rate = out
		end
		local ss = 0
		for i = 0, M do ss += rate[i] ^ 2 end
		local ref = bank.ref or math.sqrt(ss / (M + 1))
		local amount = math.rad(bank.amount)
		local tab = {}
		for i = 0, M do
			local x = math.min(i / M, 1 - i / M) / 0.04
			tab[i] = if ref > 1e-9 then amount * math.tanh(rate[i] / ref) * smooth(x) else 0
		end
		c.bankTab, c.bankM = tab, M
	end
	return c
end

local function compile(shot: any): any
	local c = compiled[shot]
	if not c then
		c = if shot.kind == "path" then compilePath(shot) else {}
		compiled[shot] = c
	end
	return c
end

local function bankAtS(c: any, s: number): number
	local tab, M = c.bankTab, c.bankM
	if not tab then return 0 end
	local x = math.clamp(s / c.length, 0, 1) * M
	local i = math.min(math.floor(x), M - 1)
	return lerp(tab[i], tab[i + 1], x - i)
end

-- ---------------------------------------------------------------- fov track, punch, shake
local function fovAt(shot: any, t: number): number
	local u = math.clamp(t / shot.duration, 0, 1)
	local keys = shot.fov
	local v = 60
	if keys and #keys > 0 then
		v = keys[#keys].v
		if u <= keys[1].u then
			v = keys[1].v
		else
			for i = 1, #keys - 1 do
				local a, b = keys[i], keys[i + 1]
				if u <= b.u then
					local x = (u - a.u) / math.max(b.u - a.u, 1e-6)
					v = lerp(a.v, b.v, if (b.ease or a.ease) == "linear" then x else smooth(x))
					break
				end
			end
		end
	end
	for _, pk in ipairs(shot.punch or {}) do
		local tp = pk.u * shot.duration
		local at, dc = math.max(pk.attack or 0.1, 1e-3), math.max(pk.decay or 0.35, 1e-3)
		local env = 0
		if t >= tp - at and t < tp then env = smooth((t - (tp - at)) / at)
		elseif t >= tp and t < tp + dc then env = 1 - smooth((t - tp) / dc) end
		v += pk.amount * env
	end
	return math.clamp(v, FOV_MIN, FOV_MAX)
end

-- bounded smooth noise in [-1, 1]: three sines at incommensurate rates with phases from the seed
local function wave(t: number, f: number, seed: number): number
	local a = math.sin(2 * math.pi * f * t + seed * 1.7 + 0.3)
	local b = 0.6 * math.sin(2 * math.pi * f * 2.31 * t + seed * 4.1 + 1.1)
	local c = 0.3 * math.sin(2 * math.pi * f * 3.73 * t + seed * 2.9 + 2.3)
	return (a + b + c) / 1.9
end

local function shakeAt(shot: any, t: number): (number, number, number)
	local sh = shot.shake
	if not sh then return 0, 0, 0 end
	local fade = math.max(sh.fade or 0.3, 1e-3)
	local w = smooth(t / fade) * smooth((shot.duration - t) / fade)
	local f, seed = sh.freq or 2, sh.seed or 1
	return (sh.amp or 0) * w * wave(t, f, seed), (sh.amp or 0) * w * wave(t, f, seed + 11), math.rad(sh.roll or 0) * w * wave(t, f * 0.8, seed + 23)
end

-- ---------------------------------------------------------------- evaluate
-- the portrait/landscape field-of-view conversion (see ROT90 above)
function CamRig.cameraFov(fovShort: number, aspect: number): number
	return math.clamp(math.deg(2 * math.atan(math.tan(math.rad(fovShort) / 2) * math.max(1, (16 / 9) / aspect))), 1, 120)
end

-- the full state at t: { eye, aim, bank, roll, fov (the shot's short-side angle), s (distance along the path), p (eased progress) }
function CamRig.eval(shot: any, t: number): any
	local T = shot.duration
	t = math.clamp(t, 0, T)
	local p = CamRig.progress(t / T, shot.easeIn or 0.12, shot.easeOut or 0.12)
	local eye, aim, bank, s = Vector3.zero, Vector3.zero, 0, 0
	if shot.kind == "path" then
		local c = compile(shot)
		s = p * c.length
		eye = c.posAt(s)
		if c.lookAt then
			aim = c.lookAt(c.tauAt(s))
		else
			aim = c.posAt(s + (shot.lookAhead or 40))
		end
		aim += shot.lookOffset or Vector3.zero
		bank = bankAtS(c, s)
	elseif shot.kind == "orbit" then
		local o = shot.orbit
		local ang = math.rad(lerp(o.angle[1], o.angle[2], p))
		local dir = flat(o.from).Unit
		local rot = CFrame.Angles(0, ang, 0)
		eye = o.center + rot:VectorToWorldSpace(dir) * lerp(o.radius[1], o.radius[2], p) + Vector3.new(0, lerp(o.height[1], o.height[2], p), 0)
		aim = o.center + (o.look or Vector3.zero):Lerp(o.lookTo or o.look or Vector3.zero, p)
		bank = math.rad(o.bank or 0)
	else -- follow
		local f = shot.follow
		local cfT = f.target(t)
		local fwd = flat(cfT.LookVector)
		fwd = if fwd.Magnitude > 1e-4 then fwd.Unit else -Vector3.zAxis
		local frame = CFrame.lookAt(cfT.Position, cfT.Position + fwd)
		eye = frame:PointToWorldSpace(f.offset:Lerp(f.offsetTo or f.offset, p))
		aim = frame:PointToWorldSpace((f.look or Vector3.zero):Lerp(f.lookTo or f.look or Vector3.zero, p))
		bank = math.rad(f.bank or 0)
	end
	local sx, sy, sr = shakeAt(shot, t)
	return { eye = eye, aim = aim, bank = bank, roll = bank + sr, shakeX = sx, shakeY = sy, fov = fovAt(shot, t), s = s, p = p }
end

-- The camera: CFrame and FieldOfView (vertical mode) at time t for a viewport of width/height `aspect` (default 16/9).
function CamRig.sample(shot: any, t: number, aspect: number?): (CFrame, number)
	local e = CamRig.eval(shot, t)
	local up = Vector3.yAxis
	if math.abs((e.aim - e.eye).Unit:Dot(up)) > 0.999 then up = Vector3.zAxis end
	local cf = CFrame.lookAt(e.eye, e.aim, up) * CFrame.Angles(0, 0, -e.roll) -- bank and shake roll: about the view axis
	cf = cf + cf.RightVector * e.shakeX + cf.UpVector * e.shakeY -- shake offsets in the unrolled-by-90 camera's own axes
	if shot.rot90 then
		cf = cf * CFrame.Angles(0, 0, -HALF_PI) -- clockwise as seen from behind; turn the video clockwise afterwards
	end
	return cf, CamRig.cameraFov(e.fov, aspect or 16 / 9)
end

-- ---------------------------------------------------------------- helpers for callers and checks
function CamRig.pathLength(shot: any): number
	return if shot.kind == "path" then compile(shot).length else 0
end

-- a copy with the options changed (the original, and its compiled tables, are left alone)
function CamRig.with(shot: any, changes: { [string]: any }): any
	local c = table.clone(shot)
	for k, v in pairs(changes) do c[k] = if v == false then nil else v end
	return c
end

-- the shot as the maths see it before any decoration: constant speed (no easing), no shake, no rot90
function CamRig.plain(shot: any): any
	return CamRig.with(shot, { easeIn = 0, easeOut = 0, shake = false, rot90 = false, punch = false })
end

-- normalised viewport position of a world point (vertical field of view, viewport aspect = width / height); nil when behind the camera
function CamRig.project(cf: CFrame, fov: number, aspect: number, p: Vector3): (number?, number?)
	local c = cf:PointToObjectSpace(p)
	if c.Z >= -1e-4 then return nil, nil end
	local tn = math.tan(math.rad(fov) / 2)
	return 0.5 + 0.5 * c.X / (-c.Z * tn * aspect), 0.5 - 0.5 * c.Y / (-c.Z * tn)
end

-- A landscape viewport point (nx, ny in 0..1, origin top left) as it lands in the finished 9:16 portrait picture: crop to 16:9, turn clockwise.
function CamRig.portraitPoint(nx: number, ny: number, aspect: number): (number, number)
	if aspect > 16 / 9 then nx = (nx - 0.5) * aspect / (16 / 9) + 0.5 else ny = (ny - 0.5) * (16 / 9) / aspect + 0.5 end
	return 1 - ny, nx
end

return CamRig
