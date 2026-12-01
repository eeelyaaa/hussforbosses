if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- ModuleScript HFB_PhotoMode (StarterPlayerScripts), built by studio/BuildPhotoMode.lua. STUDIO ONLY (the server guard script removes it on a live server).
-- Pure camera maths and the per-shot variants for the release-art photo helper (team/verification/m6-photo-mode.md). No world access here:
-- the client script (HFB_PhotoModeClient) finds the subjects and calls PhotoMode.solve. The probe of studio/checks/PhotoMode.lua reads
-- PhotoMode.state to assert the framing.
-- FRAMING RULE (the manager, 2026-11-30): the capture keeps the LEFT 72% of the viewport and drops the TOP 12% (another window covers the right side
-- and Roblox's own buttons sit top-left); the page crop inside that is 16:9. Every shot is composed for that sub-rectangle: the subject centre is put at
-- the centre of the safe 16:9 box (a lens offset, not a roll), and the camera distance is fitted so every required point lies inside the box.
local PhotoMode = {}

PhotoMode.SAFE = { x0 = 0, x1 = 0.72, y0 = 0.12, y1 = 1 }

-- the shots (plan: team/requirements/release-art.md section 2): base = S4, punch = S2, fight = S3, icon = S1, carry = S6
PhotoMode.SHOTS = { "base", "punch", "fight", "icon", "carry", "flythrough", "bosses", "bagpower" }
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

-- Path = { P (eye points), L (look points), T, length, at(t) -> eye, look, progress }.
-- Arc-length on the eye spline; the look spline is read at the same parameter, so the two tracks stay together; no roll (the up vector is Y).
function PhotoMode.makePath(P: { Vector3 }, L: { Vector3 }, T: number): any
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
	local path = { P = P, L = L, T = T, length = total }
	function path.at(t: number): (Vector3, Vector3, number)
		local f = frac(t)
		local tau = tauAt(f * total)
		return splineAt(P, tau), splineAt(L, tau), f
	end
	return path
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
		-- the high establishing sweep: over the back wall, then high down the lane to the Big Bag
		add(X, 104, -125, X, 10, 190)
		add(X, 76, 12, X, 8, 200)
		add(X - 14, 58, 120, X, 6, 270)
		add(X, 54, 215, X, 6, 340)
		for n = 1, 6 do
			add(X + (if n % 2 == 0 then 10 else -10), 50, G(n) + 60, X, 6, G(n) + 210)
			add(X, 52, G(n) + 160, X, 6, G(n) + 310)
		end
		P[#P] = Vector3.new(X, 56, 1385)
		L[#L] = Vector3.new(X, 66, 1476)
		return P, L
	end
	-- variant 1: high behind the hub looking down the lane, a low sweep over the hub, then the lane at run height through all six gates
	add(X, 84, -100, X, 10, 175)
	add(X, 62, -6, X, 8, 170)
	add(X - 22, 30, 56, X - 62, 6, 150)
	add(X - 28, 15, 112, X - 74, 8, 166)
	add(X, 9, 160, X, 9, 250)
	add(X, 8, 205, X, 9, 330)
	for n = 1, 6 do
		local g = G(n)
		local sx = if n % 2 == 0 then 9 else -9
		add(X, 8, g + 2, X, 9, g + 120)
		add(X + sx, 12.5, g + 100, X, 9.5, g + 215)
	end
	-- the last zone ends on the Big Bag: lift over the end of the lane, look up at it
	P[#P - 1] = Vector3.new(X, 8, G(6) + 2)
	P[#P] = Vector3.new(X + 9, 14, G(6) + 100)
	L[#L - 1] = Vector3.new(X, 22, 1440)
	L[#L] = Vector3.new(X, 50, 1476)
	add(X, 24, 1395, X, 70, 1476)
	add(X, 30, 1412, X, 76, 1476)
	return P, L
end

function PhotoMode.flyPath(variant: number, seconds: number): any
	local P, L = PhotoMode.flyPoints(variant)
	return PhotoMode.makePath(P, L, seconds)
end

-- the ten of the bosses shot: one or two a zone, zone by zone down the lane (so the streaming follows), small charming ones and the Titan-scale ones.
-- u = studs inside the zone from its gate, dx = from the lane axis
PhotoMode.BOSSES = {
	{ id = "z1_t1", zone = 1, u = 95, dx = 0 }, -- Chomp Frog (small)
	{ id = "z1_t5", zone = 1, u = 150, dx = 4 }, -- Timber Bear
	{ id = "z2_t2", zone = 2, u = 95, dx = -3 }, -- Snap Scorpion
	{ id = "z2_t6", zone = 2, u = 150, dx = 0 }, -- Sun Sphinx (Titan scale)
	{ id = "z3_t2", zone = 3, u = 95, dx = 3 }, -- Plunder Parrot (small)
	{ id = "z3_t6", zone = 3, u = 150, dx = 0 }, -- Tidal Kraken (Titan scale)
	{ id = "z4_t1", zone = 4, u = 95, dx = 0 }, -- Waddle Penguin (small)
	{ id = "z4_t6", zone = 4, u = 150, dx = 0 }, -- Aurora Owl (Titan scale)
	{ id = "z5_t6", zone = 5, u = 120, dx = 0 }, -- Magma Hydra (Titan scale)
	{ id = "z6_t6", zone = 6, u = 120, dx = 0 }, -- Star Golem (Titan scale)
}

return PhotoMode
