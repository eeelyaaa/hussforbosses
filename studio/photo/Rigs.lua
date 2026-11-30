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
PhotoMode.SHOTS = { "base", "punch", "fight", "icon", "carry" }
PhotoMode.FOV = { base = 70, punch = 50, fight = 60, icon = 50, carry = 60 }
-- the icon is cropped square from the middle of the box: its fit box is that square
PhotoMode.SQUARE = { icon = true }
-- margin kept inside the fit box (fraction of the box)
PhotoMode.MARGIN = { base = 0.04, punch = 0.05, fight = 0.05, icon = 0.08, carry = 0.05 }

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

return PhotoMode
