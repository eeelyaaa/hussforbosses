if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Camera rig check, EDIT MODE (studio/photo/CamRig.lua + Shots.lua; verification/video-camera-rig.md). Loads both modules from the sync server (no install needed), then:
--   speed        constant within 2% before easing (every path shot, shake and easing taken off, 240 Hz)
--   C1           no jump in position, rotation or field of view between consecutive 240 Hz samples (second differences under a tolerance), full shot, rot90 off and on
--   bank         never over its clamp; the camera's own roll matches the bank; the sign is "into the turn" (checked on a right-hand curve)
--   fov          20..100 everywhere (16:9, and a 21:9 and a 4:3 viewport with rot90 on)
--   rot90        the camera is the plain camera rolled 90 degrees clockwise; a known point projects where the maths say, for banked, orbiting and shaking shots, at four aspects
--   determinism  the same t gives the same CFrame and fov (also from a fresh copy, and after sampling other times)
--   clipping     every shot is swept with sphere casts (1.5 studs), checked for being inside visible parts, ground clearance and, for boss shots, distance to the subject's box
-- Run:  require(game.ServerStorage.DevSync:Clone()).run("checks/CamRig.lua")     (after a DevSync sync; HttpService is not needed to be on, the sync works from the MCP)
local HttpService = game:GetService("HttpService")
local BASE = "http://127.0.0.1:34874/studio/photo/"
local function load(file: string): any
	local m = Instance.new("ModuleScript")
	m.Name = "CamRigCheck_" .. file
	m.Source = HttpService:GetAsync(BASE .. file, true)
	return require(m)
end
local CamRig, Shots = load("CamRig.lua"), load("Shots.lua")

local fails, total = 0, 0
local function check(label: string, ok: boolean, detail: string?)
	total += 1
	print(("CamRig: %s %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" (" .. detail .. ")") or ""))
	if not ok then fails += 1 end
end
local function f2(x: number): string return ("%.4g"):format(x) end

local HZ = 240
local zones = 7
do
	local ok, live = pcall(function() return require(game.ReplicatedStorage.Shared.Config).Features.FLAGS.ZONE7.Live end)
	if ok and live == false then zones = 6 end
end

-- ---------------------------------------------------------------- the world the shots are built against
local X, G = Shots.LANE_X, Shots.G
local function subjectAt(zone: number, u: number, size: Vector3): any
	return { center = Vector3.new(X, 0.4 + size.Y / 2, G(zone) + u), size = size, facing = -Vector3.zAxis }
end
local SUBJECTS = {
	small = subjectAt(1, 95, Vector3.new(7, 8, 7)),
	mid = subjectAt(3, 122, Vector3.new(11, 15, 10)),
	big = subjectAt(6, 125, Vector3.new(22, 34, 20)),
	titan = subjectAt(3, 120, Vector3.new(34, 62, 30)), -- a Titan-scale creature; the live size is measured by the client
}

local function plotFrame(plot: Model): (Vector3?, Vector3?, Vector3?) -- Systems/Carry.plotFrame, as the helper's client reads it
	local s1, s2, s9 = plot:FindFirstChild("Spot_1"), plot:FindFirstChild("Spot_2"), plot:FindFirstChild("Spot_9")
	if not (s1 and s2 and s9) then return nil, nil, nil end
	local function fl(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end
	local ex = (fl((s2 :: BasePart).Position - (s1 :: BasePart).Position) / 40).Unit
	local ey = (fl((s9 :: BasePart).Position - (s1 :: BasePart).Position) / 40).Unit
	return fl((s1 :: BasePart).Position) - ex * 5 - ey * 22, ex, ey
end

-- every (shot, label, shot data) the check covers
local cases: { { name: string, label: string, shot: any, subject: any? } } = {}
local function add(name: string, label: string, shot: any, subject: any?) table.insert(cases, { name = name, label = label, shot = shot, subject = subject }) end
local walker = function(t: number): CFrame
	local p = Vector3.new(X, 3.4, 257 - 16 * t) -- the avatar walking toward the hub at WalkSpeed 16 from 9 studs inside zone 1
	return CFrame.lookAt(p, p - Vector3.zAxis)
end
local plotsOk = false
do
	local root = workspace:FindFirstChild("Plots")
	local seen = 0
	for _, name in ipairs(Shots.names(zones)) do
		local meta = Shots.META[name]
		if meta.needs == "none" then
			add(name, name, Shots.build(name, { zones = zones }))
		elseif meta.needs == "boss" then
			for k, sub in pairs(SUBJECTS) do
				if k ~= "titan" then add(name, name .. "/" .. k, Shots.build(name, { zones = zones, subject = sub }), sub) end -- the Titan-scale body has its own shot (titan_reveal)
			end
		elseif meta.needs == "titan" then
			add(name, name, Shots.build(name, { zones = zones, subject = SUBJECTS.titan }), SUBJECTS.titan)
		elseif meta.needs == "target" then
			add(name, name, Shots.build(name, { zones = zones, target = walker }))
		elseif root then
			for _, plot in ipairs(root:GetChildren()) do
				local o, ex, ey = plotFrame(plot :: Model)
				local sp = plot:FindFirstChild("SpawnPoint") :: BasePart?
				local pad = plot:FindFirstChild("BagPad") :: BasePart?
				local bag = plot:FindFirstChild("Bag") :: Model?
				if o and sp and pad and bag then
					seen += 1
					local floorY = sp.Position.Y + sp.Size.Y / 2
					local ctx = { zones = zones, plot = { o = o + Vector3.new(0, floorY, 0), ex = ex, ey = ey }, avatar = pad.Position + Vector3.new(0, pad.Size.Y / 2 + 3, 0), bag = bag:GetBoundingBox().Position, yard = -ey }
					if meta.needs == "plot" or meta.needs == "bag" then add(name, name .. "/" .. plot.Name, Shots.build(name, ctx)) end
				end
			end
		end
	end
	plotsOk = seen >= 8
	check("the world has the eight plots the base and bag shots are built on", plotsOk, ("%d plots found"):format(seen))
end

-- ---------------------------------------------------------------- shot list
do
	local bad = {}
	for _, c in ipairs(cases) do
		local d = c.shot.duration
		if d < 3 or d > 8 then table.insert(bad, c.label .. "=" .. d) end
	end
	check("every shot lasts 3 to 8 s", #bad == 0, table.concat(bad, ","))
	local names = Shots.names(zones)
	local has7 = table.find(names, "lane_zone7") ~= nil
	check("lane_zone7 is in the list exactly when zone 7 is Live", has7 == (zones == 7), ("zones = %d (Config.Features.FLAGS.ZONE7.Live)"):format(zones))
	local list = {}
	for _, n in ipairs(names) do table.insert(list, ("%s %.0f s"):format(n, Shots.META[n].duration)) end
	print("CamRig: shots: " .. table.concat(list, ", "))
	check("the carry_follow case is covered by a synthetic walker", table.find(names, "carry_follow") ~= nil)
end

-- ---------------------------------------------------------------- sampling helpers
local function angleBetween(a: CFrame, b: CFrame): number
	local _, ang = a:ToObjectSpace(b):ToAxisAngle()
	return ang
end

-- ---------------------------------------------------------------- speed
do
	local worst, worstAt = 0, ""
	local n = 0
	for _, c in ipairs(cases) do
		if c.shot.kind == "path" then
			n += 1
			local plain = CamRig.plain(c.shot)
			local want = CamRig.pathLength(plain) / plain.duration
			local steps = math.floor(plain.duration * HZ)
			-- speed over 12-sample windows (0.05 s): Vector3 is float32, so on a slow, short path (the Titan reveal, 1 stud/s at X 206 Z 636) one 1/240 s step is
			-- only 0.004 studs and the rounding of the position alone is about 1% of it; over a window it is 12 times smaller
			local W = 12
			for i = W, steps do
				local e0, e1 = CamRig.eval(plain, (i - W) / HZ).eye, CamRig.eval(plain, i / HZ).eye
				local v = (e1 - e0).Magnitude * HZ / W
				local dev = math.abs(v - want) / want
				if dev > worst then worst, worstAt = dev, ("%s t=%.3f"):format(c.label, i / HZ) end
			end
		end
	end
	check("constant speed within 2% before easing, every path shot at 240 Hz", worst <= 0.02 and n > 0, ("%d path shots, worst deviation %.2f%% at %s"):format(n, worst * 100, worstAt))
end

-- ---------------------------------------------------------------- C1 continuity (second differences: a jump shows, a smooth ramp does not)
-- a visible pop is a fraction of a degree or a stud in one 1/240 s step; the eased ramps and the FOV punch's edge are smooth but steep, so the limits sit above them
local TOL_POS, TOL_ROT, TOL_FOV = 0.05, math.rad(0.25), 0.35
do
	for _, rot in ipairs({ false, true }) do
		local worstP, worstR, worstF, atP, atR, atF = 0, 0, 0, "", "", ""
		for _, c in ipairs(cases) do
			local shot = CamRig.with(c.shot, { rot90 = rot })
			local steps = math.floor(shot.duration * HZ)
			local cf0, f0 = CamRig.sample(shot, 0)
			local cf1, f1 = CamRig.sample(shot, 1 / HZ)
			local a0 = angleBetween(cf0, cf1)
			for i = 2, steps do
				local cf2, f2v = CamRig.sample(shot, i / HZ)
				local dp = (cf2.Position - 2 * cf1.Position + cf0.Position).Magnitude
				local a1 = angleBetween(cf1, cf2)
				local dr = math.abs(a1 - a0)
				local df = math.abs(f2v - 2 * f1 + f0)
				if dp > worstP then worstP, atP = dp, ("%s t=%.3f"):format(c.label, i / HZ) end
				if dr > worstR then worstR, atR = dr, ("%s t=%.3f"):format(c.label, i / HZ) end
				if df > worstF then worstF, atF = df, ("%s t=%.3f"):format(c.label, i / HZ) end
				cf0, cf1, f0, f1, a0 = cf1, cf2, f1, f2v, a1
			end
		end
		local tag = if rot then " (rot90)" else ""
		check("C1: no position jump" .. tag, worstP <= TOL_POS, ("worst second difference %s studs at %s, limit %s"):format(f2(worstP), atP, f2(TOL_POS)))
		check("C1: no rotation jump" .. tag, worstR <= TOL_ROT, ("worst %s deg at %s, limit %s"):format(f2(math.deg(worstR)), atR, f2(math.deg(TOL_ROT))))
		check("C1: no field of view jump" .. tag, worstF <= TOL_FOV, ("worst %s deg at %s, limit %s"):format(f2(worstF), atF, f2(TOL_FOV)))
	end
end

-- ---------------------------------------------------------------- bank
do
	local worst, n = 0, 0
	local mismatch = 0
	for _, c in ipairs(cases) do
		local b = c.shot.bank
		if c.shot.kind == "path" and b then
			n += 1
			local clamp = math.rad(b.amount)
			local plain = CamRig.plain(c.shot)
			for i = 0, math.floor(plain.duration * HZ) do
				local t = i / HZ
				local e = CamRig.eval(plain, t)
				worst = math.max(worst, math.abs(e.bank) / clamp)
				local cf = CamRig.sample(plain, t)
				local look = cf.LookVector
				local measured = math.asin(math.clamp(-cf.RightVector.Y / math.max(math.sqrt(1 - look.Y ^ 2), 0.05), -1, 1))
				if math.abs(measured - e.bank) > math.rad(0.05) then mismatch += 1 end
			end
		end
	end
	check("bank never passes its clamp", worst <= 1 + 1e-9 and n > 0, ("%d banked shots, peak %.1f%% of the clamp"):format(n, worst * 100))
	check("the camera's own roll equals the bank (so the bank is what is on screen)", mismatch == 0, ("%d samples off"):format(mismatch))
	-- sign: a curve to the right (heading -Z, then +X) banks the camera's right side DOWN
	local curve = { kind = "path", duration = 4, easeIn = 0, easeOut = 0, lookAhead = 20, bank = { amount = 8, smooth = 20 },
		points = { Vector3.new(0, 5, 0), Vector3.new(0, 5, -60), Vector3.new(30, 5, -105), Vector3.new(90, 5, -120), Vector3.new(150, 5, -120) } }
	local e = CamRig.eval(curve, 2)
	local cf = CamRig.sample(curve, 2)
	check("a right-hand curve banks into the turn (bank > 0, the camera's right side drops)", e.bank > math.rad(1) and cf.RightVector.Y < 0, ("bank %.2f deg, right.Y %.3f"):format(math.deg(e.bank), cf.RightVector.Y))
	local left = { kind = "path", duration = 4, easeIn = 0, easeOut = 0, lookAhead = 20, bank = { amount = 8, smooth = 20 },
		points = { Vector3.new(0, 5, 0), Vector3.new(0, 5, -60), Vector3.new(-30, 5, -105), Vector3.new(-90, 5, -120), Vector3.new(-150, 5, -120) } }
	check("a left-hand curve banks the other way", CamRig.eval(left, 2).bank < -math.rad(1) and CamRig.sample(left, 2).RightVector.Y > 0)
end

-- ---------------------------------------------------------------- fov range
do
	local lo, hi = math.huge, -math.huge
	local at = ""
	for _, c in ipairs(cases) do
		for i = 0, math.floor(c.shot.duration * HZ) do
			local _, f = CamRig.sample(c.shot, i / HZ)
			if f < lo then lo = f end
			if f > hi then hi = f at = c.label end
		end
	end
	check("field of view stays within 20..100 (16:9, every shot)", lo >= 20 - 1e-6 and hi <= 100 + 1e-6, ("min %.2f, max %.2f (%s)"):format(lo, hi, at))
	local lo2, hi2 = math.huge, -math.huge
	for _, c in ipairs(cases) do
		local s = CamRig.with(c.shot, { rot90 = true })
		for i = 0, math.floor(s.duration * 30) do
			for _, a in ipairs({ 21 / 9, 4 / 3 }) do
				local _, f = CamRig.sample(s, i / 30, a)
				lo2, hi2 = math.min(lo2, f), math.max(hi2, f)
			end
		end
	end
	check("rot90 on a 21:9 and a 4:3 viewport: FieldOfView stays within 20..100 as well", lo2 >= 20 - 1e-6 and hi2 <= 100 + 1e-6, ("min %.2f, max %.2f"):format(lo2, hi2))
end

-- ---------------------------------------------------------------- rot90
do
	-- 1. a known point, by hand: camera at the origin looking down -Z, fov 60, 16:9. The point 5 studs above the axis at 20 studs lands LEFT of the centre
	local still = { kind = "follow", duration = 1, easeIn = 0, easeOut = 0, fov = { { u = 0, v = 60 } },
		follow = { target = function(_: number) return CFrame.new() end, offset = Vector3.zero, look = Vector3.new(0, 0, -10) } }
	local P = Vector3.new(0, 5, -20)
	local cfP, fP = CamRig.sample(still, 0, 16 / 9)
	local nx0, ny0 = CamRig.project(cfP, fP, 16 / 9, P)
	check("plain camera: a point above the axis is above the centre", nx0 ~= nil and math.abs(nx0 - 0.5) < 1e-6 and ny0 < 0.5, ("(%.4f, %.4f)"):format(nx0 or -1, ny0 or -1))
	local rot = CamRig.with(still, { rot90 = true })
	local cfR, fR = CamRig.sample(rot, 0, 16 / 9)
	local nx, ny = CamRig.project(cfR, fR, 16 / 9, P)
	local wantNx = 0.5 - 0.5 * (5 / 20) / (math.tan(math.rad(30)) * 16 / 9) -- 0.3782
	check("rot90: world-up lies along the viewport's left (point above the axis: nx 0.3782, ny 0.5)", nx ~= nil and math.abs(nx - wantNx) < 1e-6 and math.abs(ny - 0.5) < 1e-6 and math.abs(fR - 60) < 1e-6, ("(%.4f, %.4f), FieldOfView %.3f"):format(nx or -1, ny or -1, fR))
	local px, py = CamRig.portraitPoint(nx, ny, 16 / 9)
	check("rot90: turned clockwise it is the top centre of the portrait picture (0.5, 0.5 - 0.5 x 5/20/(tan 30 x 16/9))", math.abs(px - 0.5) < 1e-6 and math.abs(py - wantNx) < 1e-6, ("(%.4f, %.4f)"):format(px, py))
	-- 2. rotation is the plain rotation rolled by -90 about the view axis, for every shot at a few times
	local bad, worstRot = 0, 0
	for _, c in ipairs(cases) do
		local r = CamRig.with(c.shot, { rot90 = true })
		local p = CamRig.with(c.shot, { rot90 = false })
		for _, k in ipairs({ 0.05, 0.3, 0.55, 0.9 }) do
			local t = c.shot.duration * k
			local a = CamRig.sample(r, t)
			local b = CamRig.sample(p, t)
			local err = math.max((a.Position - b.Position).Magnitude, (a.LookVector - b.LookVector).Magnitude, (a.RightVector + b.UpVector).Magnitude, (a.UpVector - b.RightVector).Magnitude)
			worstRot = math.max(worstRot, err)
			if err > 1e-5 then bad += 1 end
		end
	end
	check("rot90: the camera is the plain camera rolled 90 degrees clockwise (same position and look, right = -up, up = right), banked and shaken shots included", bad == 0, ("worst error %.2g"):format(worstRot))
	-- 3. projection: a point in the unrolled portrait camera's view lands where the turned landscape picture puts it, at four viewport aspects
	local worst = 0
	local maxAt = ""
	for _, A in ipairs({ 16 / 9, 21 / 9, 4 / 3, 2016 / 744 }) do
		for _, c in ipairs(cases) do
			for _, k in ipairs({ 0.2, 0.5, 0.8 }) do
				local t = c.shot.duration * k
				local e = CamRig.eval(c.shot, t)
				local cfB = CamRig.sample(CamRig.with(c.shot, { rot90 = false }), t, A)
				local cfV, fovV = CamRig.sample(CamRig.with(c.shot, { rot90 = true }), t, A)
				local tn = math.tan(math.rad(e.fov) / 2)
				for _, q in ipairs({ { 0.5, 0.5 }, { -0.6, 0.7 }, { 0.7, -0.8 }, { -0.4, -0.3 } }) do
					local D = 30
					local lx, ly = q[1] * D * tn, q[2] * D * tn * 16 / 9 -- inside the portrait frame: x within the short side, y within the long side
					local pw = cfB:PointToWorldSpace(Vector3.new(lx, ly, -D))
					local wantX, wantY = 0.5 + 0.5 * lx / (D * tn), 0.5 - 0.5 * ly / (D * tn * 16 / 9)
					local lnx, lny = CamRig.project(cfV, fovV, A, pw)
					if lnx then
						local gx, gy = CamRig.portraitPoint(lnx, lny, A)
						local err = math.max(math.abs(gx - wantX), math.abs(gy - wantY))
						if err > worst then worst, maxAt = err, ("%s A=%.2f t=%.2f"):format(c.label, A, t) end
					else
						worst, maxAt = 1, "behind the camera: " .. c.label
					end
				end
			end
		end
	end
	check("rot90: points projected through the rolled landscape camera, cropped to 16:9 and turned clockwise, equal the unrolled 9:16 camera's (aspects 16:9, 21:9, 4:3, 2016x744; banked, orbit and shake shots)", worst < 1e-5, ("worst error %.2g at %s"):format(worst, maxAt))
end

-- ---------------------------------------------------------------- determinism
do
	local bad = 0
	local seed = 12345
	local function rnd(): number seed = (seed * 1103515245 + 12345) % 2147483648 return seed / 2147483648 end
	for _, c in ipairs(cases) do
		local fresh = CamRig.with(c.shot, {}) -- a new table: compiled again from the data
		for _ = 1, 20 do
			local t = rnd() * c.shot.duration
			local a, fa = CamRig.sample(c.shot, t)
			CamRig.sample(c.shot, rnd() * c.shot.duration) -- another time in between
			local b, fb = CamRig.sample(c.shot, t)
			local d, fd = CamRig.sample(fresh, t)
			if a ~= b or fa ~= fb or a ~= d or fa ~= fd then bad += 1 end
		end
	end
	check("determinism: the same t gives the same CFrame and fov (repeated, after other times, from a fresh copy)", bad == 0, ("%d samples differ"):format(bad))
end

-- ---------------------------------------------------------------- clipping
do
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = {}
	for _, n in ipairs({ "HFB_PhotoBosses", "HFB_ClientFx", "Camera" }) do
		local o = workspace:FindFirstChild(n)
		if o then table.insert(ignore, o) end
	end
	params.FilterDescendantsInstances = ignore
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	local RADIUS, CLEAR = 1.5, 1.8
	local function visible(p: BasePart): boolean return p.Transparency < 0.9 end
	-- a sweep that skips invisible parts (blockers, trigger boxes): the first visible hit, or nil
	local function sweep(from: Vector3, to: Vector3): (RaycastResult?)
		local d = to - from
		if d.Magnitude < 1e-3 then return nil end
		for _ = 1, 16 do
			local hit = workspace:Spherecast(from, RADIUS, d, params)
			if not hit then return nil end
			if visible(hit.Instance :: BasePart) then return hit end
			table.insert(ignore, hit.Instance)
			params.FilterDescendantsInstances = ignore
		end
		return nil
	end
	local function inside(pos: Vector3): BasePart?
		overlap.FilterDescendantsInstances = ignore
		for _, p in ipairs(workspace:GetPartBoundsInRadius(pos, 1.2, overlap)) do
			if visible(p) and p.CanQuery then return p end
		end
		return nil
	end
	local function ground(pos: Vector3): number?
		local from = pos
		for _ = 1, 16 do
			local hit = workspace:Raycast(from, Vector3.new(0, -60, 0), params)
			if not hit then return nil end
			if visible(hit.Instance :: BasePart) then return pos.Y - hit.Position.Y end
			table.insert(ignore, hit.Instance)
			params.FilterDescendantsInstances = ignore
		end
		return nil
	end
	local function boxDistance(p: Vector3, s: any): number
		local half = s.size / 2
		local d = p - s.center
		local out = Vector3.new(math.max(math.abs(d.X) - half.X, 0), math.max(math.abs(d.Y) - half.Y, 0), math.max(math.abs(d.Z) - half.Z, 0))
		return out.Magnitude
	end
	local perShot: { [string]: { n: number, bad: { string }, minClear: number, minBox: number } } = {}
	for _, c in ipairs(cases) do
		local rec = perShot[c.name] or { n = 0, bad = {}, minClear = math.huge, minBox = math.huge }
		perShot[c.name] = rec
		local dt = 1 / 30
		local prev = CamRig.sample(c.shot, 0).Position
		local steps = math.floor(c.shot.duration / dt)
		for i = 0, steps do
			local t = math.min(c.shot.duration, i * dt)
			local pos = CamRig.sample(c.shot, t).Position
			rec.n += 1
			local why
			if i > 0 then
				local h = sweep(prev, pos)
				if h then why = ("sphere sweep hits %s at (%.0f, %.0f, %.0f)"):format(h.Instance:GetFullName(), h.Position.X, h.Position.Y, h.Position.Z) end
			end
			if not why then
				local p = inside(pos)
				if p then why = "inside " .. p:GetFullName() end
			end
			local g = ground(pos)
			if g then rec.minClear = math.min(rec.minClear, g) end
			if not why and g and g < CLEAR then why = ("ground clearance %.2f under %.1f"):format(g, CLEAR) end
			if not why and c.subject then
				local bd = boxDistance(pos, c.subject)
				rec.minBox = math.min(rec.minBox, bd)
				if bd < 2 then why = ("%.2f studs from the subject's box"):format(bd) end
			end
			if why and #rec.bad < 4 then table.insert(rec.bad, ("%s t=%.2f: %s"):format(c.label, t, why)) end
			prev = pos
		end
	end
	for _, name in ipairs(Shots.names(zones)) do
		local r = perShot[name]
		if r then
			check("clipping: " .. name .. " clear of geometry and ground (sweeps, overlap, clearance)", #r.bad == 0,
				if #r.bad == 0 then ("%d samples, min ground clearance %s, min distance to subject %s"):format(r.n, if r.minClear == math.huge then "none below" else f2(r.minClear), if r.minBox == math.huge then "n/a" else f2(r.minBox))
				else table.concat(r.bad, " | "))
		end
	end
end

print(("CamRig: %s, %d checks, %d failed"):format(fails == 0 and "ALL PASS" or "FAIL", total, fails))
