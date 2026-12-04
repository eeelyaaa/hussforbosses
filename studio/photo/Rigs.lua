if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- ModuleScript HFB_PhotoMode (StarterPlayerScripts), built by studio/BuildPhotoMode.lua. STUDIO ONLY (the server guard script removes it on a live server).
-- Pure camera maths and the per-shot variants for the release-art photo helper (team/verification/m6-photo-mode.md). No world access here:
-- the client script (HFB_PhotoModeClient) finds the subjects and calls PhotoMode.solve. The probe of studio/checks/PhotoMode.lua reads
-- PhotoMode.state to assert the framing.
-- FRAMING RULE (the manager, 2026-11-30): the capture keeps the LEFT 72% of the viewport and drops the TOP 12% (another window covers the right side
-- and Roblox's own buttons sit top-left); the page crop inside that is 16:9. Every shot is composed for that sub-rectangle: the subject centre is put at
-- the centre of the safe 16:9 box (a lens offset, not a roll), and the camera distance is fitted so every required point lies inside the box.
local PhotoMode = {}

PhotoMode.SAFE = { x0 = 0, x1 = 0.90, y0 = 0.02, y1 = 1 } -- 2026-11-30 HQ capture: Studio maximised, the Claude window covers only the right 9%. Was x1 0.72, y0 0.12 (small window). For the centred bagpower take of video v5 it was x1 0.55, y0 0.09 (HUD and avatar inside one 1216 x 684 box)

-- the shots (plan: team/requirements/release-art.md section 2): base = S4, punch = S2, fight = S3, icon = S1, carry = S6
PhotoMode.SHOTS = { "base", "punch", "fight", "icon", "carry", "flythrough", "bosses", "bagpower", "shot" }
PhotoMode.FOV = { base = 70, punch = 50, fight = 60, icon = 50, carry = 60, flythrough = 70, bosses = 42, bagpower = 50 }
-- the icon is cropped square from the middle of the box: its fit box is that square
PhotoMode.SQUARE = { icon = true }
-- margin kept inside the fit box (fraction of the box)
PhotoMode.MARGIN = { base = 0.04, punch = 0.05, fight = 0.05, icon = 0.08, carry = 0.05, bosses = 0.07, bagpower = 0.06 }

-- Variants: az = degrees from BEHIND the subject's forward direction f, turning toward the subject's right (90 = its right side, 180 = in front of it),
-- el = degrees above the aim point. sign = nil: the client picks the side that faces the yard (base, punch, carry), or the fixed sign here.
-- base: f = into the plot (so az 0 is the view from the yard); punch: f = avatar toward the bag; fight / icon: f = avatar toward the boss;
-- carry: f = the way the avatar faces (towards the hub; the Rolling Log crosses 9 studs ahead of it).
PhotoMode.VARIANTS = {
	base = { { az = 0, el = 24 }, { az = 38, el = 16 }, { az = 42, el = 7, flip = true } },
	punch = { { az = 115, el = 8, yard = true }, { az = 90, el = 4, yard = true }, { az = 65, el = -2, yard = true } },
	fight = { { az = -25, el = 6 }, { az = -90, el = 8 }, { az = -60, el = 2 } },
	icon = { { az = 130, el = -2 }, { az = 100, el = 0 }, { az = 155, el = -4 } },
	carry = { { az = 125, el = 4 }, { az = -125, el = 3 }, { az = 100, el = -1 } },
	-- bagpower: f = avatar toward the bag. V1 front three-quarter, low, close; V2 side profile with the camera a little toward the bag's side so the swing comes at it;
	-- V3 over the shoulder (the counter is the HUD's, top left, so the frame keeps the bag and the avatar's back)
	bagpower = { { az = 128, el = 3, yard = true }, { az = 98, el = 1, yard = true }, { az = 22, el = 9, yard = true } },
	-- bosses: f = the creature's facing (toward the hub, -Z). Low three-quarter from the front; V2 adds the rise and the push-in (the client); V3 the other side
	bosses = { { az = 150, el = 1 }, { az = 150, el = 4, rise = true }, { az = -150, el = 2 } },
}

-- the live state the client keeps (read by the probe)
PhotoMode.state = { shot = nil, variant = 1, nudge = 0, ready = false, subjects = {}, cf = nil, fov = nil, dist = nil, viewport = nil }

-- The 16:9 box (normalised viewport coordinates) inside SAFE, centred on it; `square` = the square of the box's height, centred in it.
function PhotoMode.box(vw: number, vh: number, square: boolean?): (number, number, number, number)
	local S = PhotoMode.SAFE
	local sw, sh = (S.x1 - S.x0) * vw, (S.y1 - S.y0) * vh
	local w = math.min(sw, sh * 16 / 9)
	local h = w * 9 / 16
	if square then
		w = h
	end
	local cx, cy = (S.x0 + S.x1) / 2 * vw, (S.y0 + S.y1) / 2 * vh
	return (cx - w / 2) / vw, (cx + w / 2) / vw, (cy - h / 2) / vh, (cy + h / 2) / vh
end

-- A camera at `eye` whose view of `aim` lands at the centre of the box (a lens offset: rotation only, no roll about the view axis to speak of).
function PhotoMode.camCF(eye: Vector3, aim: Vector3, fov: number, vw: number, vh: number, square: boolean?): CFrame
	local x0, x1, y0, y1 = PhotoMode.box(vw, vh, square)
	local cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
	local F = (vh / 2) / math.tan(math.rad(fov) / 2)
	local dcam = Vector3.new((cx * vw - vw / 2) / F, -(cy * vh - vh / 2) / F, -1).Unit
	local look = (aim - eye).Unit
	local B = CFrame.lookAt(Vector3.zero, look)
	local A = CFrame.lookAt(Vector3.zero, dcam)
	return CFrame.new(eye) * (B * A:Inverse())
end

-- Normalised viewport position of a world point for a camera cf (same maths as WorldToViewportPoint, vertical FOV); nil when behind.
function PhotoMode.project(cf: CFrame, fov: number, vw: number, vh: number, p: Vector3): (number?, number?)
	local c = cf:PointToObjectSpace(p)
	if c.Z >= -0.01 then
		return nil, nil
	end
	local t = math.tan(math.rad(fov) / 2)
	return 0.5 + 0.5 * c.X / (-c.Z * t * vw / vh), 0.5 - 0.5 * c.Y / (-c.Z * t)
end

local function dirFor(f: Vector3, azDeg: number, elDeg: number): Vector3
	local right = f:Cross(Vector3.yAxis)
	local az, el = math.rad(azDeg), math.rad(elDeg)
	local h = (-f) * math.cos(az) + right * math.sin(az)
	return (h * math.cos(el) + Vector3.yAxis * math.sin(el)).Unit
end
PhotoMode.dirFor = dirFor

local function allInside(cf: CFrame, fov: number, vw: number, vh: number, pts: { Vector3 }, x0: number, x1: number, y0: number, y1: number, m: number): boolean
	local mx, my = (x1 - x0) * m, (y1 - y0) * m
	for _, p in ipairs(pts) do
		local nx, ny = PhotoMode.project(cf, fov, vw, vh, p)
		if not nx or nx < x0 + mx or nx > x1 - mx or ny < y0 + my or ny > y1 - my then
			return false
		end
	end
	return true
end

-- The smallest distance (0.5 steps) from `aim` along `dir` at which every point lies inside the box with the margin.
function PhotoMode.fit(pts: { Vector3 }, aim: Vector3, dir: Vector3, fov: number, vw: number, vh: number, square: boolean?, margin: number): number
	local x0, x1, y0, y1 = PhotoMode.box(vw, vh, square)
	local d = 4
	while d < 400 do
		local cf = PhotoMode.camCF(aim + dir * d, aim, fov, vw, vh, square)
		if allInside(cf, fov, vw, vh, pts, x0, x1, y0, y1, margin) then
			return d
		end
		d += 0.5
	end
	return 400
end

local function bounds(pts: { Vector3 }): Vector3
	local lo, hi = pts[1], pts[1]
	for _, p in ipairs(pts) do
		lo = Vector3.new(math.min(lo.X, p.X), math.min(lo.Y, p.Y), math.min(lo.Z, p.Z))
		hi = Vector3.new(math.max(hi.X, p.X), math.max(hi.Y, p.Y), math.max(hi.Z, p.Z))
	end
	return (lo + hi) / 2
end

-- ctx = { required = { Vector3... }, optional = { Vector3... }?, focus = Vector3?, f = Vector3 (flat unit), yardDir = Vector3? (flat unit pointing to the yard) }
-- Returns { cf, fov, eye, aim, dist, fitted }.
function PhotoMode.solve(shot: string, variant: number, nudge: number, ctx: any, vw: number, vh: number, prevFit: number?): any
	local v = PhotoMode.VARIANTS[shot][variant] or PhotoMode.VARIANTS[shot][1]
	local fov = PhotoMode.FOV[shot]
	local square = PhotoMode.SQUARE[shot] == true
	local margin = PhotoMode.MARGIN[shot]
	local f = ctx.f
	local az = v.az
	if v.yard and ctx.yardDir then
		-- the side whose camera sits nearer the yard
		local a = dirFor(f, math.abs(az), 0)
		local b = dirFor(f, -math.abs(az), 0)
		az = if a:Dot(ctx.yardDir) >= b:Dot(ctx.yardDir) then math.abs(az) else -math.abs(az)
	end
	if v.flip then
		az = -az
	end
	local dir = dirFor(f, az, v.el)
	local aim = ctx.focus or bounds(ctx.required)
	local fitted = PhotoMode.fit(ctx.required, aim, dir, fov, vw, vh, square, margin)
	if ctx.optional and #ctx.optional > 0 then
		local all = table.clone(ctx.required)
		for _, p in ipairs(ctx.optional) do
			table.insert(all, p)
		end
		local dAll = PhotoMode.fit(all, aim, dir, fov, vw, vh, square, margin)
		if dAll <= fitted * (ctx.optionalMax or 1.8) then
			fitted = dAll
		end
	end
	-- hysteresis: keep the previous fit unless the new one differs by more than 1 stud (animation jitter in the points)
	if prevFit and math.abs(prevFit - fitted) <= 1 then
		fitted = prevFit
	end
	local dist = math.max(3, fitted * (1.1 ^ nudge))
	local eye = aim + dir * dist
	return { cf = PhotoMode.camCF(eye, aim, fov, vw, vh, square), fov = fov, eye = eye, aim = aim, dist = dist, fitted = fitted }
end

-- ================================================================ cinematic shots (the manager, 2026-11-30: camera cutscenes across the world, the bosses fast, the bag with the power effects)
-- The map (measured in Studio 2026-11-30): hub walls X 0..412, Z 16..235 (wall tops about Y 40), lane axis X 206, zone n's gate at Z 236 + 200 (n-1)
-- (Config.Zones.gateZ), walls Y 32, the gate lintels hang about Y 11..17 over the lane (a camera under Y 9 or over Y 20 clears them), the hub gantry beam
-- Y 11..20 at Z 169, the Big Bag stands behind zone 6's end wall (Z 1433) at about (206, 46..118, 1476).
PhotoMode.GATE = function(n: number): number return 236 + 200 * (n - 1) end
PhotoMode.LANE_X = 206
PhotoMode.FLOOR_Y = 0.4

-- centripetal Catmull-Rom through p1 -> p2 (p0 and p3 are the neighbours), t in 0..1
local function crSeg(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: number): Vector3
	local function k(a: Vector3, b: Vector3): number return math.max((b - a).Magnitude, 1e-3) ^ 0.5 end
	local t0 = 0
	local t1 = t0 + k(p0, p1)
	local t2 = t1 + k(p1, p2)
	local t3 = t2 + k(p2, p3)
	local u = t1 + (t2 - t1) * t
	local a1 = p0 * ((t1 - u) / (t1 - t0)) + p1 * ((u - t0) / (t1 - t0))
	local a2 = p1 * ((t2 - u) / (t2 - t1)) + p2 * ((u - t1) / (t2 - t1))
	local a3 = p2 * ((t3 - u) / (t3 - t2)) + p3 * ((u - t2) / (t3 - t2))
	local b1 = a1 * ((t2 - u) / (t2 - t0)) + a2 * ((u - t0) / (t2 - t0))
	local b2 = a2 * ((t3 - u) / (t3 - t1)) + a3 * ((u - t1) / (t3 - t1))
	return b1 * ((t2 - u) / (t2 - t1)) + b2 * ((u - t1) / (t2 - t1))
end

local function splineAt(pts: { Vector3 }, tau: number): Vector3
	local n = #pts
	local seg = math.clamp(math.floor(tau), 1, n - 1)
	local t = tau - seg
	local p0 = pts[seg - 1] or (pts[seg] * 2 - pts[seg + 1])
	local p3 = pts[seg + 2] or (pts[seg + 1] * 2 - pts[seg])
	return crSeg(p0, pts[seg], pts[seg + 1], p3, t)
end

-- speed profile: a plateau with smoothstep ramps at both ends (the ramp is 12% of the time, 0.5 to 1.6 s)
local function ramp(T: number): number return math.clamp(T * 0.12, 0.5, 1.6) end
local function vel(t: number, T: number): number
	local ta = ramp(T)
	local x = math.clamp(math.min(t / ta, (T - t) / ta, 1), 0, 1)
	return x * x * (3 - 2 * x)
end

-- Path = { P (eye points), L (look points), T, length, at(t) -> eye, look, progress, roll }.
-- Arc-length on the eye spline; the look spline is read at the same parameter, so the two tracks stay together.
-- TILT (the manager, 2026-11-30: "add camera tilt too"; HFB_PhotoTilt, default 1, 0 = none, 2 = double): opts = { tilt = number, rollMax = degrees at tilt 1 }.
--   pitch: the look point's height is blended toward the eye's height (0 = a level look, 1 = as designed, 2 = double the designed pitch);
--   roll: a bank (radians, + = the camera's up tips to the right, into a right turn) from the camera's yaw rate along the path, box-blurred over
--   ROLL_BLUR studs, squashed with tanh (gain set by the median yaw rate) so it never passes rollMax * tilt, slew-limited to ROLL_SLEW degrees per second,
--   blurred again, eased in and out over the first and last 4% of the length.
--   With no opts (variant 3) the look is exactly the designed one and there is no roll.
local ROLL_BLUR = 70
local ROLL_SLEW = 10 -- degrees per second, on average
function PhotoMode.makePath(P: { Vector3 }, L: { Vector3 }, T: number, opts: any?): any
	local STEPS = 40
	local tauT, lenT = { 1 }, { 0 }
	local prev = splineAt(P, 1)
	local total = 0
	for seg = 1, #P - 1 do
		for i = 1, STEPS do
			local tau = seg + i / STEPS
			local q = splineAt(P, tau)
			total += (q - prev).Magnitude
			prev = q
			table.insert(tauT, tau)
			table.insert(lenT, total)
		end
	end
	-- time -> distance fraction (numeric integral of the profile)
	local N = 400
	local cum = { 0 }
	for i = 1, N do
		cum[i + 1] = cum[i] + vel((i - 0.5) / N * T, T)
	end
	local sum = cum[N + 1]
	local function frac(t: number): number
		local x = math.clamp(t / T, 0, 1) * N
		local i = math.min(math.floor(x), N - 1)
		return (cum[i + 1] + (cum[i + 2] - cum[i + 1]) * (x - i)) / sum
	end
	local function tauAt(d: number): number
		local lo, hi = 1, #lenT
		while hi - lo > 1 do
			local mid = (lo + hi) // 2
			if lenT[mid] <= d then lo = mid else hi = mid end
		end
		local span = lenT[hi] - lenT[lo]
		return tauT[lo] + (tauT[hi] - tauT[lo]) * (if span > 1e-6 then (d - lenT[lo]) / span else 0)
	end
	local tilt = opts and opts.tilt or nil
	local rolls: { number }? = nil
	local M = 600
	if tilt and tilt > 0 and opts.rollMax and total > 1 then
		local ds = total / M
		local hd = {}
		for i = 0, M do
			local tau = tauAt(total * i / M)
			local e, l = splineAt(P, tau), splineAt(L, tau)
			local h = Vector3.new(l.X - e.X, 0, l.Z - e.Z)
			hd[i] = if h.Magnitude > 1e-3 then h.Unit else (hd[i - 1] or Vector3.zAxis)
		end
		local rate = { [0] = 0 }
		for i = 1, M do
			rate[i] = -(hd[i - 1]:Cross(hd[i])).Y / ds -- radians per stud, + = turning right
		end
		local r = math.max(1, math.floor(ROLL_BLUR / ds + 0.5))
		for _ = 1, 2 do
			local out = {}
			for i = 0, M do
				local a, n = 0, 0
				for j = math.max(0, i - r), math.min(M, i + r) do a += rate[j] n += 1 end
				out[i] = a / n
			end
			rate = out
		end
		-- the gain is set by the typical (median) yaw rate, so the lane's gentle lateral moves reach a visible bank; the hub sweep's sharper turns saturate (tanh)
		local mags = {}
		for i = 0, M do mags[i + 1] = math.abs(rate[i]) end
		table.sort(mags)
		local ref = math.max(mags[(M + 1) // 2] * 1.0, 1e-9)
		local raw = {}
		for i = 0, M do raw[i] = math.rad(opts.rollMax) * math.tanh(rate[i] / ref) end
		-- slew limit (forward and backward) to ROLL_SLEW degrees per second at the path's mean speed, then one more blur: no snap, no step in the rate
		local step = math.rad(ROLL_SLEW) * ds * T / total
		for i = 1, M do raw[i] = math.clamp(raw[i], raw[i - 1] - step, raw[i - 1] + step) end
		for i = M - 1, 0, -1 do raw[i] = math.clamp(raw[i], raw[i + 1] - step, raw[i + 1] + step) end
		local r2 = math.max(1, math.floor(ROLL_BLUR / 2 / ds + 0.5))
		rolls = {}
		for i = 0, M do
			local acc, n = 0, 0
			for j = math.max(0, i - r2), math.min(M, i + r2) do acc += raw[j] n += 1 end
			local x = math.clamp(math.min(i / M, 1 - i / M) / 0.04, 0, 1)
			rolls[i] = acc / n * x * x * (3 - 2 * x)
		end
	end
	local path = { P = P, L = L, T = T, length = total }
	function path.at(t: number): (Vector3, Vector3, number, number)
		local f = frac(t)
		local tau = tauAt(f * total)
		local eye, look = splineAt(P, tau), splineAt(L, tau)
		local roll = 0
		if tilt then
			look = Vector3.new(look.X, eye.Y + tilt * (look.Y - eye.Y), look.Z)
			if rolls then
				local x = math.clamp(f, 0, 1) * M
				local i = math.min(math.floor(x), M - 1)
				roll = (rolls[i] + (rolls[i + 1] - rolls[i]) * (x - i)) * tilt
			end
		end
		return eye, look, f, roll
	end
	return path
end

-- The camera CFrame for a path sample: a plain look-at, with the up vector tipped toward the right by `roll` radians (a bank into a right turn).
function PhotoMode.flyCF(eye: Vector3, look: Vector3, roll: number?): CFrame
	local base = CFrame.lookAt(eye, look, Vector3.yAxis)
	if not roll or roll == 0 then return base end
	return CFrame.lookAt(eye, look, base.UpVector * math.cos(roll) + base.RightVector * math.sin(roll))
end

-- The control points of the three flythrough variants. Returns P, L (Vector3 lists). Heights are chosen against the measured geometry (see above).
function PhotoMode.flyPoints(variant: number): ({ Vector3 }, { Vector3 })
	local X = PhotoMode.LANE_X
	local P, L = {}, {}
	local function add(px: number, py: number, pz: number, lx: number, ly: number, lz: number)
		table.insert(P, Vector3.new(px, py, pz))
		table.insert(L, Vector3.new(lx, ly, lz))
	end
	local G = PhotoMode.GATE
	if variant == 3 then
		-- a slow orbit of the hub: an ellipse inside the walls, above the plots, looking at the middle of the hub
		for k = 0, 12 do
			local th = math.rad(-90 + 30 * k)
			add(X + 150 * math.cos(th), 31 + 3 * math.sin(th), 126 + 74 * math.sin(th), X, 7, 126)
		end
		return P, L
	end
	if variant == 2 then
		-- the opening sweep (2026-11-30, the manager: lower): Y 55 over the back wall, a slow arc down to Y 22 at the end of the hub (it hands over to V1),
		-- then down the lane just over the gate lintels (they hang Y 11..17, so Y 22+ clears them with the 1.5 sphere), ends at Y 30 on the Big Bag.
		-- The look track starts about 10 degrees down and levels out toward the lane.
		add(X, 55, -60, X, 14, 180)
		add(X - 10, 53, 14, X, 10, 200)
		add(X - 24, 38, 100, X, 8, 260)
		add(X - 6, 28, 170, X, 8, 300)
		add(X + 10, 22, 235, X, 10, 340)
		for n = 1, 6 do
			add(X + (if n % 2 == 0 then -14 else 14), 23, G(n) + 60, X, 10, G(n) + 210)
			add(X, 24, G(n) + 160, X, 10, G(n) + 310)
		end
		P[#P] = Vector3.new(X, 30, 1385)
		L[#L] = Vector3.new(X, 66, 1476)
		return P, L
	end
	-- variant 1 (2026-11-30, the manager: lower, closer to the road): high behind the hub looking down the lane, a sweep over the hub that comes down to
	-- road height, then the lane at Y 5.2 to 5.8 (the floor is Y 0.4) through all six gates (the lintels' underside is about Y 11), the look about 2.5 degrees down
	add(X, 84, -45, X, 10, 175)
	add(X, 76, -2, X, 8, 170)
	add(X - 22, 30, 56, X - 62, 6, 150)
	add(X - 26, 15.5, 112, X - 74, 4, 166)
	add(X, 6.5, 160, X, 2, 250)
	add(X, 5.2, 205, X, 1.5, 330)
	for n = 1, 6 do
		local g = G(n)
		local sx = if n % 2 == 0 then 9 else -9
		add(X, 5.2, g + 2, X, 0, g + 120)
		add(X + sx, 5.8, g + 100, X, 0.5, g + 215)
	end
	-- the last zone ends on the Big Bag: lift over the end of the lane, look up at it
	P[#P - 1] = Vector3.new(X, 5.2, G(6) + 2)
	P[#P] = Vector3.new(X + 8, 7, G(6) + 100)
	L[#L - 1] = Vector3.new(X, 22, 1440)
	L[#L] = Vector3.new(X, 50, 1476)
	add(X, 11, 1395, X, 70, 1476)
	add(X, 15, 1412, X, 76, 1476)
	return P, L
end

-- tilt: HFB_PhotoTilt (default 1). Variant 3 is left as it was (no tilt, no roll).
PhotoMode.ROLL_MAX = { [1] = 6.5, [2] = 5 } -- degrees at tilt 1; the real bank stays under it
function PhotoMode.flyPath(variant: number, seconds: number, tilt: number?): any
	local P, L = PhotoMode.flyPoints(variant)
	local opts = nil
	if variant ~= 3 then opts = { tilt = tilt or 1, rollMax = PhotoMode.ROLL_MAX[variant] } end
	return PhotoMode.makePath(P, L, seconds, opts)
end

-- the ten of the bosses shot: one or two a zone, zone by zone down the lane (so the streaming follows), small charming ones and the Titan-scale ones.
-- u = studs inside the zone from its gate, dx = from the lane axis
PhotoMode.BOSSES = { -- 2026-11-30: sixteen for video v5 (the manager: "just show more bosses"); the first ten were the original list
	{ id = "z1_t1", zone = 1, u = 95, dx = 0 },
	{ id = "z1_t3", zone = 1, u = 122, dx = -3 },
	{ id = "z1_t5", zone = 1, u = 150, dx = 4 },
	{ id = "z2_t2", zone = 2, u = 95, dx = -3 },
	{ id = "z2_t4", zone = 2, u = 122, dx = 3 },
	{ id = "z2_t6", zone = 2, u = 150, dx = 0 },
	{ id = "z3_t2", zone = 3, u = 95, dx = 3 },
	{ id = "z3_t4", zone = 3, u = 122, dx = -3 },
	{ id = "z3_t6", zone = 3, u = 150, dx = 0 },
	{ id = "z4_t1", zone = 4, u = 95, dx = 0 },
	{ id = "z4_t3", zone = 4, u = 122, dx = 3 },
	{ id = "z4_t6", zone = 4, u = 150, dx = 0 },
	{ id = "z5_t3", zone = 5, u = 90, dx = -3 },
	{ id = "z5_t6", zone = 5, u = 125, dx = 0 },
	{ id = "z6_t3", zone = 6, u = 90, dx = 3 },
	{ id = "z6_t6", zone = 6, u = 125, dx = 0 },
}

return PhotoMode
