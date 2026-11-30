if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6-AMB-1 check (animator-vfx, 2026-11-29; written without Studio, UNVERIFIED until the gate runs it). EDIT mode, studio lock held,
-- after a sync:  require(game.ServerStorage.DevSync:Clone()).run("checks/Ambient.lua")
-- Drives Controllers/Ambient in manual mode (Ambient.start{ manual = true }, fake time, a fake camera, the override seams) on stand-in
-- tagged parts in a throwaway folder (the kit and the builds do not exist yet). Proves, one row each: every motion kind moves as the
-- spec 2.5 table says and within its numbers (sway angle and fixed hinge, bob amplitude, spin rate and fixed pivot, the five path
-- modes, flow wraps, flicker steps, emitters by range); the distance buckets and their update rates (near 15, mid 8, far 4, out
-- frozen); the lights rule of spec 2.6 (6 nearest within 90, off at graphics level 1-3, off on touch until LIGHTS_ON_TOUCH, off at
-- FxQuality 0 and under Reduced motion); Reduced motion and FxQuality 0 put every piece back at its built pose; streaming in, out
-- and destroyed pieces; a collider or an unanchored part on a Bob/Spin/Path tag is refused and does not move; wrong numbers are
-- clamped; and the cost: ~900 pieces with every zone's worth loaded, spread out and then all within 40 studs, run 600 frames each:
-- the average controller time per frame is <= Config.Ambient.CAP_MS (0.4) and no frame moves more than MAX_PER_FRAME pieces.
-- (This measures desktop edit-mode time. The phone number is the real-play probe's job, checks/AmbientProbe.client.lua.)
-- The check builds Workspace.HFB_AmbCheck, destroys it at the end, and leaves no tag, part or light behind.
local RS = game:GetService("ReplicatedStorage")
local CS = game:GetService("CollectionService")
local SP = game:GetService("StarterPlayer").StarterPlayerScripts
local Config = require(RS.Shared.Config)
local Ambient = require(SP.Controllers.Ambient)
local C = Config.Ambient

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then passed += 1 else failed += 1 end
	print(("Ambient: %s %s%s"):format(ok and "PASS" or "FAIL", what, detail ~= nil and (" [" .. tostring(detail) .. "]") or ""))
end
local function near(a, b, tol) return math.abs(a - b) <= tol end

local TAG = { Sway = "HFB_AmbSway", Bob = "HFB_AmbBob", Spin = "HFB_AmbSpin", Path = "HFB_AmbPath", Flow = "HFB_AmbFlow",
	Flicker = "HFB_AmbFlicker", Emit = "HFB_AmbEmit", Light = "HFB_AmbLight" }

local root = Instance.new("Folder")
root.Name = "HFB_AmbCheck"
root.Parent = workspace
-- M6-G2: the world is tagged now (the M6 builds: 416 pieces); the check judges only its own stand-ins (Ambient._scope) and counts what it leaves against the
-- tagged pieces that were there before it ran
Ambient._scope = root
local worldTagged = 0
for _, tg in pairs(TAG) do worldTagged += #CS:GetTagged(tg) end

local T = 100
local function begin(camPos)
	Ambient._reset()
	T = 100
	Ambient._setTime(T)
	Ambient._setCamera(camPos or Vector3.new(0, 10, 30))
	Ambient._override = { reduced = false, fx = 1, quality = 0, touch = false }
end
local function advance(seconds, fps, fn)
	local dt = 1 / fps
	for _ = 1, math.floor(seconds * fps + 0.5) do
		T += dt
		Ambient._setTime(T)
		Ambient.step(dt)
		if fn then fn() end
	end
end
local function mk(parent, pos, tag, attrs, props)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.Size = Vector3.new(2, 2, 2)
	p.Position = pos
	for k, v in pairs(props or {}) do (p :: any)[k] = v end
	for k, v in pairs(attrs or {}) do p:SetAttribute(k, v) end
	p.Parent = parent
	if tag then CS:AddTag(p, tag) end
	return p
end
local function flush() task.wait(0.05) end -- tag signals are deferred: let them run
local function folder()
	local f = Instance.new("Folder")
	f.Parent = root
	return f
end
local function angleBetween(a: CFrame, b: CFrame)
	return math.deg(math.acos(math.clamp(a.UpVector:Dot(b.UpVector), -1, 1)))
end

local ok, err = pcall(function()
	-- config -----------------------------------------------------------------------------------------------------------------
	local clean = true
	local function scan(t) for _, v in pairs(t) do if typeof(v) == "Color3" or typeof(v) == "Instance" or (type(v) == "string" and v:find("rbxassetid")) then clean = false elseif type(v) == "table" then scan(v) end end end
	scan(C)
	check(clean and #C.HZ == 3 and C.HZ[1] > C.HZ[2] and C.HZ[2] > C.HZ[3] and C.NEAR_STUDS < C.MID_STUDS and C.MID_STUDS < C.FAR_STUDS, "Config.Ambient: no colour or asset literal; three bucket rates falling with distance")
	check(C.FAR_STUDS == 120 and C.MAX_PER_FRAME == 80 and C.LIGHT.MAX_ON == 6 and C.LIGHT.RADIUS == 90 and C.LIGHTS_ON_TOUCH == false and C.CAP_MS <= 0.4, "the spec's numbers: 120 studs, 80 pieces a frame, 6 lights within 90, lights off on touch, cap 0.4 ms")

	-- sway -------------------------------------------------------------------------------------------------------------------
	do
		begin()
		local f = folder()
		local hinge = Vector3.new(0, 12, 0)
		local p = mk(f, Vector3.new(0, 10, 0), TAG.Sway, { Hinge = hinge, Axis = Vector3.new(1, 0, 0), Deg = 3, Period = 2.4 })
		local big = mk(f, Vector3.new(10, 10, 0), TAG.Sway, { Hinge = Vector3.new(10, 12, 0), Axis = Vector3.new(0, 0, 1), Deg = 999, Period = 2.4 })
		local base, baseBig = p.CFrame, big.CFrame
		Ambient.start({ manual = true })
		local mx, mxBig, hingeDrift = 0, 0, 0
		local rel = base:PointToObjectSpace(hinge)
		advance(6, 60, function()
			mx = math.max(mx, angleBetween(base, p.CFrame))
			mxBig = math.max(mxBig, angleBetween(baseBig, big.CFrame))
			hingeDrift = math.max(hingeDrift, (p.CFrame * rel - hinge).Magnitude)
		end)
		check(mx >= 2.7 and mx <= 3.02, "sway: the peak angle is Deg (3) about the hinge", ("%.2f"):format(mx))
		check(hingeDrift < 0.02, "sway: the hinge point does not move", ("%.4f"):format(hingeDrift))
		check(mxBig <= C.MAX_SWAY_DEG + 0.05 and mxBig > 1, "sway: Deg 999 is clamped to MAX_SWAY_DEG", ("%.2f"):format(mxBig))
		check(near(p.Position.X, 0, 0.2), "sway: the part stays where it was built (X)", p.Position.X)
		Ambient._reset()
		check((p.CFrame.Position - base.Position).Magnitude < 1e-3 and angleBetween(base, p.CFrame) < 0.01, "reset puts a swaying part back at its built pose")
		f:Destroy()
	end

	-- bob and spin (a part and a model) --------------------------------------------------------------------------------------
	do
		begin()
		local f = folder()
		local b = mk(f, Vector3.new(0, 10, 0), TAG.Bob, { Amp = 0.8, Period = 4 })
		local m = Instance.new("Model")
		m.Parent = f
		for i = -1, 1 do mk(m, Vector3.new(20 + i * 3, 10, 0), nil) end
		CS:AddTag(m, TAG.Spin)
		local pivot = Vector3.new(20, 10, 0)
		m:SetAttribute("Pivot", pivot)
		m:SetAttribute("Axis", Vector3.new(0, 0, 1))
		m:SetAttribute("DegPerSec", 20)
		local mBase = m:GetPivot()
		local bBase = b.CFrame
		Ambient.start({ manual = true })
		local lo, hi, dxz = 1e9, -1e9, 0
		advance(8, 60, function()
			local dy = b.Position.Y - bBase.Position.Y
			lo, hi = math.min(lo, dy), math.max(hi, dy)
			dxz = math.max(dxz, Vector3.new(b.Position.X, 0, b.Position.Z).Magnitude)
		end)
		check(hi >= 0.74 and hi <= 0.81 and lo <= -0.74 and lo >= -0.81, "bob: moves up and down by Amp (0.8)", ("%.2f / %.2f"):format(lo, hi))
		check(dxz < 0.01, "bob: no sideways drift", dxz)
		-- spin: the rate over 1 s, and the pivot stays put
		local a0 = m:GetPivot()
		advance(1, 60)
		local turned = math.deg(math.acos(math.clamp(a0.RightVector:Dot(m:GetPivot().RightVector), -1, 1)))
		check(near(turned, 20, 1.6), "spin: DegPerSec 20 turns about 20 degrees in a second (model)", ("%.1f"):format(turned))
		local rel = mBase:PointToObjectSpace(pivot)
		check((m:GetPivot() * rel - pivot).Magnitude < 0.02, "spin: the pivot point does not move")
		Ambient._reset()
		check((b.CFrame.Position - bBase.Position).Magnitude < 1e-3 and (m:GetPivot().Position - mBase.Position).Magnitude < 1e-3, "reset puts a bobbing part and a spinning model back")
		f:Destroy()
	end

	-- the five path modes -----------------------------------------------------------------------------------------------------
	do
		begin(Vector3.new(0, 10, -5))
		local f = folder()
		local homeC, homeF, homeH, homeL, homeJ = Vector3.new(0, 20, 0), Vector3.new(30, 5, 0), Vector3.new(-30, 8, 0), Vector3.new(0, 2, -30), Vector3.new(30, 1, -30)
		local c = mk(f, homeC, TAG.Path, { Path = "circle", Home = homeC, Radius = 10, Speed = 8 })
		local fl = mk(f, homeF, TAG.Path, { Path = "flutter", Home = homeF, Radius = 6, Speed = 3 })
		local h = mk(f, homeH, TAG.Path, { Path = "hop", Home = homeH, Pause = 1 })
		local l = mk(f, homeL, TAG.Path, { Path = "line", Home = homeL, Span = Vector3.new(10, 0, 0), Speed = 2, Pause = 1 })
		local j = mk(f, homeJ, TAG.Path, { Path = "jump", Home = homeJ, Pause = 2 })
		Ambient.start({ manual = true })
		local cMin, cMax, cY = 1e9, 0, 0
		local fMax, fY, fTurn = 0, 0, {}
		local hMax, hDrift = 0, 0
		local lMin, lMax = 1e9, -1e9
		local jMax, jHidden, jShown = 0, 0, 0
		advance(30, 60, function()
			if T - 100 < 0.3 then return end -- the first updates are staggered over 1/15 s
			local d = Vector3.new(c.Position.X - homeC.X, 0, c.Position.Z - homeC.Z).Magnitude
			cMin, cMax = math.min(cMin, d), math.max(cMax, d)
			cY = math.max(cY, math.abs(c.Position.Y - homeC.Y))
			local fd = Vector3.new(fl.Position.X - homeF.X, 0, fl.Position.Z - homeF.Z).Magnitude
			fMax = math.max(fMax, fd)
			fY = math.max(fY, math.abs(fl.Position.Y - homeF.Y))
			fTurn[math.floor(math.deg(math.atan2(fl.CFrame.LookVector.X, fl.CFrame.LookVector.Z)) / 30)] = true
			hMax = math.max(hMax, h.Position.Y - homeH.Y)
			hDrift = math.max(hDrift, Vector3.new(h.Position.X - homeH.X, 0, h.Position.Z - homeH.Z).Magnitude)
			local lx = l.Position.X - homeL.X
			lMin, lMax = math.min(lMin, lx), math.max(lMax, lx)
			if j.Transparency >= 1 then jHidden += 1 else jShown += 1 jMax = math.max(jMax, j.Position.Y - homeJ.Y) end
		end)
		check(cMin > 9.98 and cMax < 10.02 and cY <= 0.51, "path circle: stays on a ring of Radius 10 round Home, bobs 0.5", ("%.2f-%.2f y%.2f"):format(cMin, cMax, cY))
		check(fMax <= 6.05 and fMax > 1 and fY <= 0.51, "path flutter: wanders inside Radius 6 of Home with a jitter of 1 stud", ("r%.2f y%.2f"):format(fMax, fY))
		local turns = 0
		for _ in pairs(fTurn) do turns += 1 end
		check(turns >= 3, "path flutter: it turns as it goes", turns)
		check(hMax > 0.3 and hMax <= 0.41 and hDrift < 0.01, "path hop: stays at Home and hops 0.4 high", ("%.2f drift %.3f"):format(hMax, hDrift))
		check(lMin <= 0.05 and lMax >= 9.95 and lMin >= -0.01 and lMax <= 10.01, "path line: runs Home to Home + Span and back", ("%.2f..%.2f"):format(lMin, lMax))
		check(near(jMax, C.JUMP_HEIGHT, 0.12) and jHidden > 200 and jShown > 30, "path jump: 2.5 studs high, hidden between jumps", ("peak %.2f hidden %d shown %d"):format(jMax, jHidden, jShown))
		Ambient._reset()
		check(j.Transparency == 0, "reset: the jumping piece is visible again", j.Transparency)
		f:Destroy()
	end

	-- flow, flicker, emitters ------------------------------------------------------------------------------------------------
	do
		begin()
		local f = folder()
		local water = mk(f, Vector3.new(0, 1, 0), TAG.Flow, { SpeedU = 0.4, SpeedV = 0.15 })
		local tex = Instance.new("Texture")
		tex.Name = "Flow"
		tex.StudsPerTileU, tex.StudsPerTileV = 8, 8
		tex.Parent = water
		local dry = mk(f, Vector3.new(6, 1, 0), TAG.Flow, { SpeedU = 0.4, SpeedV = 0.15 })
		local lamp = mk(f, Vector3.new(0, 5, 6), TAG.Flicker, { Low = 0.1, High = 0.6, Hz = 2 }, { Transparency = 0.3, Material = Enum.Material.Neon })
		local holder = mk(f, Vector3.new(0, 20, 0), TAG.Emit, { Range = 50 })
		local em = Instance.new("ParticleEmitter")
		em.Enabled = true
		em.Parent = holder
		Ambient.start({ manual = true })
		local uMin, uMax, changes, last = 1e9, -1e9, 0, nil
		local seen = {}
		advance(40, 60, function()
			uMin, uMax = math.min(uMin, tex.OffsetStudsU), math.max(uMax, tex.OffsetStudsU)
			if last and tex.OffsetStudsU ~= last then changes += 1 end
			last = tex.OffsetStudsU
			if T - 100 > 0.3 and T - 100 < 4 then seen[("%.2f"):format(lamp.Transparency)] = true end
		end)
		check(uMin >= 0 and uMax < 8 and uMax > 6 and changes > 200, "flow: the Flow texture scrolls and wraps inside its tile", ("%.2f..%.2f"):format(uMin, uMax))
		check(dry.Parent ~= nil and Ambient.stats().movers >= 2, "flow: a piece with no Flow child is tracked at no cost and does not error")
		local vals = 0
		for _ in pairs(seen) do vals += 1 end
		check(vals == 2 and seen["0.10"] and seen["0.60"], "flicker: Transparency steps between Low and High only", vals)
		check(em.Enabled, "emit: on while the camera is within Range")
		Ambient._setCamera(Vector3.new(0, 10, 300))
		advance(1, 60)
		check(not em.Enabled, "emit: off beyond Range")
		Ambient._setCamera(Vector3.new(0, 10, 30))
		advance(1, 60)
		Ambient._override.reduced = true
		Ambient._setCamera(Vector3.new(0, 10, 31))
		advance(0.5, 60)
		check(not em.Enabled and near(lamp.Transparency, 0.3, 0.001) and tex.OffsetStudsU == 0, "Reduced motion: emitter off, flicker and flow back at the built values")
		Ambient._reset()
		f:Destroy()
	end

	-- buckets and update rates ------------------------------------------------------------------------------------------------
	do
		begin(Vector3.new(0, 10, 0))
		local f = folder()
		local ps = {}
		for i, d in ipairs({ 20, 60, 100, 150 }) do
			ps[i] = mk(f, Vector3.new(d, 10, 0), TAG.Sway, { Hinge = Vector3.new(d, 12, 0), Axis = Vector3.new(0, 0, 1), Deg = 4, Period = 2.4 })
		end
		Ambient.start({ manual = true })
		advance(0.3, 60)
		local s = Ambient.stats()
		check(s.near == 1 and s.mid == 1 and s.far == 1 and s.out == 1, "buckets: pieces at 20 / 60 / 100 / 150 studs are near / mid / far / out", ("%d %d %d %d"):format(s.near, s.mid, s.far, s.out))
		local count, last = { 0, 0, 0, 0 }, {}
		for i, p in ipairs(ps) do last[i] = p.CFrame end
		advance(2, 60, function()
			for i, p in ipairs(ps) do
				if p.CFrame ~= last[i] then count[i] += 1 last[i] = p.CFrame end
			end
		end)
		check(count[1] >= 26 and count[1] <= 34, "update rate: near 15 a second", count[1] .. " in 2 s")
		check(count[2] >= 13 and count[2] <= 19, "update rate: mid 8 a second", count[2] .. " in 2 s")
		check(count[3] >= 5 and count[3] <= 11, "update rate: far 4 a second", count[3] .. " in 2 s")
		check(count[4] == 0, "update rate: out of range, frozen", count[4])
		f:Destroy()
	end

	-- the lights rule ---------------------------------------------------------------------------------------------------------
	do
		begin(Vector3.new(0, 10, 0))
		local f = folder()
		local ls, lp = {}, {}
		for i, d in ipairs({ 5, 10, 15, 20, 25, 30, 35, 80, 95, 200 }) do
			local p = mk(f, Vector3.new(d, 10, 0), TAG.Light)
			local pl = Instance.new("PointLight")
			pl.Enabled, pl.Shadows = true, true
			pl.Parent = p
			ls[i], lp[i] = pl, p
		end
		Ambient.start({ manual = true })
		local function onCount() local n = 0 for _, l in ipairs(ls) do if l.Enabled then n += 1 end end return n end
		local function settle(cam) Ambient._setCamera(cam or Vector3.new(0, 10, 0)) advance(0.2, 60) end
		settle()
		local firstSix = true
		for i = 1, 6 do if not ls[i].Enabled then firstSix = false end end
		check(onCount() == 6 and firstSix and not ls[7].Enabled and not ls[9].Enabled, "lights: the 6 nearest within 90 studs are on, no others", onCount())
		check(not ls[1].Shadows, "lights: the controller forces Shadows off")
		Ambient._override.quality = 2
		settle(Vector3.new(0, 10, 1))
		check(onCount() == 0, "lights: off at graphics level 2")
		Ambient._override.quality = 5
		settle(Vector3.new(0, 10, 0))
		check(onCount() == 6, "lights: on at graphics level 5")
		Ambient._override.touch = true
		settle(Vector3.new(0, 10, 1))
		check(onCount() == 0, "lights: off on a touch device while LIGHTS_ON_TOUCH is false")
		C.LIGHTS_ON_TOUCH = true
		settle(Vector3.new(0, 10, 0))
		check(onCount() == 6, "lights: on for touch once LIGHTS_ON_TOUCH is true")
		C.LIGHTS_ON_TOUCH = false
		Ambient._override.touch = false
		Ambient._override.fx = 0
		settle(Vector3.new(0, 10, 1))
		check(onCount() == 0 and not Ambient.stats().on, "lights: off at FxQuality 0")
		Ambient._override.fx = 1
		Ambient._override.reduced = true
		settle(Vector3.new(0, 10, 0))
		check(onCount() == 0, "lights: off under Reduced motion")
		Ambient._override.reduced = false
		settle(Vector3.new(0, 10, 1))
		check(onCount() == 6, "lights: back on when the switches clear")
		settle(Vector3.new(120, 10, 0))
		local inRange = 0
		for i, l in ipairs(ls) do if l.Enabled and math.abs(lp[i].Position.X - 120) > 90 then inRange += 1 end end
		check(inRange == 0, "lights: none farther than 90 studs from the camera is ever on")
		f:Destroy()
	end

	-- Reduced motion and FxQuality 0 rest every piece ---------------------------------------------------------------------------
	do
		begin()
		local f = folder()
		local a = mk(f, Vector3.new(0, 10, 0), TAG.Sway, { Hinge = Vector3.new(0, 12, 0), Axis = Vector3.new(1, 0, 0), Deg = 5 })
		local b = mk(f, Vector3.new(6, 10, 0), TAG.Bob, { Amp = 1, Period = 2 })
		local ba, bb = a.CFrame, b.CFrame
		Ambient.start({ manual = true })
		advance(1, 60)
		check(a.CFrame ~= ba and b.CFrame ~= bb, "pieces move with the switches clear")
		Ambient._override.reduced = true
		Ambient._setCamera(Vector3.new(0, 10, 31))
		advance(1, 60)
		check(a.CFrame == ba and b.CFrame == bb and not Ambient.active(), "Reduced motion: every piece is back at its built pose and stays")
		Ambient._override.reduced = false
		Ambient._override.fx = 0
		Ambient._setCamera(Vector3.new(0, 10, 32))
		advance(1, 60)
		check(a.CFrame == ba and b.CFrame == bb, "FxQuality 0: the same")
		Ambient._override.fx = 1
		Ambient._setCamera(Vector3.new(0, 10, 33))
		advance(1, 60)
		check(a.CFrame ~= ba and Ambient.active(), "the motion comes back when the switches clear")
		f:Destroy()
	end

	-- streaming in and out, refusals ----------------------------------------------------------------------------------------------
	do
		begin()
		local f = folder()
		Ambient.start({ manual = true })
		check(Ambient.count() == 0, "start with nothing tagged: nothing tracked")
		local p = mk(f, Vector3.new(0, 10, 0), TAG.Sway, { Hinge = Vector3.new(0, 12, 0), Axis = Vector3.new(1, 0, 0), Deg = 5 })
		local base = p.CFrame
		flush()
		advance(1, 60)
		check(Ambient.count() == 1 and p.CFrame ~= base, "a piece streamed in after start is tracked and moves")
		CS:RemoveTag(p, TAG.Sway)
		flush()
		check(Ambient.count() == 0 and p.CFrame == base, "tag removed: untracked and put back at its built pose")
		CS:AddTag(p, TAG.Sway)
		flush()
		advance(0.5, 60)
		check(Ambient.count() == 1, "tag added back: tracked again")
		p:Destroy()
		flush()
		advance(0.5, 60)
		check(Ambient.count() == 0, "a destroyed piece (streamed out) is dropped without error")
		local rej0 = Ambient.stats().rejected
		local solid = mk(f, Vector3.new(10, 10, 0), TAG.Bob, { Amp = 1, Period = 2 }, { CanCollide = true })
		local loose = mk(f, Vector3.new(14, 10, 0), TAG.Bob, { Amp = 1, Period = 2 }, { Anchored = false })
		local bs = solid.CFrame
		flush()
		advance(1, 60)
		check(Ambient.stats().rejected == rej0 + 2 and solid.CFrame == bs and Ambient.count() == 0, "a collider or an unanchored part on a Bob tag is refused and never moves")
		local both = mk(f, Vector3.new(18, 10, 0), TAG.Bob, { Amp = 1, Period = 2 })
		flush()
		CS:AddTag(both, TAG.Spin)
		flush()
		check(Ambient.count() == 1, "a second moving tag on one instance is refused")
		f:Destroy()
	end

	-- cost ----------------------------------------------------------------------------------------------------------------------
	local function population(f, spread, cam)
		local rng = Random.new(7)
		local function pos(y) return Vector3.new(cam.X + rng:NextNumber(-spread, spread), y, cam.Z + rng:NextNumber(-spread, spread)) end
		for i = 1, 560 do
			local p = pos(10)
			mk(f, p, TAG.Sway, { Hinge = p + Vector3.new(0, 2, 0), Axis = (i % 2 == 0) and Vector3.new(1, 0, 0) or Vector3.new(0, 0, 1), Deg = 3, Period = 3.6 })
		end
		for _ = 1, 70 do mk(f, pos(8), TAG.Bob, { Amp = 0.8, Period = 5 }) end
		for _ = 1, 12 do
			local m = Instance.new("Model")
			m.Parent = f
			local c = pos(30)
			for k = 1, 3 do mk(m, c + Vector3.new(k * 3, 0, 0), nil) end
			m:SetAttribute("Pivot", c)
			m:SetAttribute("DegPerSec", 20)
			CS:AddTag(m, TAG.Spin)
		end
		local modes = { "circle", "flutter", "hop", "line", "jump" }
		for i = 1, 80 do
			local p = pos(6)
			mk(f, p, TAG.Path, { Path = modes[i % 5 + 1], Home = p, Radius = 8, Speed = 3, Span = Vector3.new(8, 0, 0), Pause = 3 })
		end
		for _ = 1, 30 do
			local w = mk(f, pos(0.5), TAG.Flow, { SpeedU = 0.4, SpeedV = 0.15 })
			local t = Instance.new("Texture")
			t.Name = "Flow"
			t.Parent = w
		end
		for _ = 1, 30 do mk(f, pos(5), TAG.Flicker, { Low = 0, High = 0.5, Hz = 3 }) end
		for _ = 1, 12 do
			local h = mk(f, pos(30), TAG.Emit, { Range = 100 })
			Instance.new("ParticleEmitter").Parent = h
		end
		for _ = 1, 60 do
			local l = mk(f, pos(6), TAG.Light)
			Instance.new("PointLight").Parent = l
		end
	end
	for _, sc in ipairs({ { "spread over the map (every zone loaded)", 350 }, { "all within 40 studs (worst case)", 40 } }) do
		local cam = Vector3.new(0, 10, 0)
		begin(cam)
		local f = folder()
		population(f, sc[2], cam)
		Ambient.start({ manual = true })
		advance(1, 60) -- settle
		local maxMoved = 0
		advance(10, 60, function()
			local s = Ambient.stats()
			if s.movedLastFrame > maxMoved then maxMoved = s.movedLastFrame end
		end)
		-- timed pass, no stats() inside the loop
		local sum, peak = 0, 0
		local dt = 1 / 60
		for _ = 1, 600 do
			T += dt
			Ambient._setTime(T)
			local c0 = os.clock()
			Ambient.step(dt)
			local ms = (os.clock() - c0) * 1000
			sum += ms
			if ms > peak then peak = ms end
		end
		local avg = sum / 600
		local s = Ambient.stats()
		check(avg <= C.CAP_MS, ("cost, %s: %d pieces, average %.3f ms a frame (cap %.1f), peak %.2f ms"):format(sc[1], Ambient.count(), avg, C.CAP_MS, peak), ("squeeze %d, breaks %d, near/mid/far/out %d/%d/%d/%d"):format(s.squeeze, s.breaks, s.near, s.mid, s.far, s.out))
		check(maxMoved <= C.MAX_PER_FRAME, ("cost, %s: never more than %d pieces moved in a frame"):format(sc[1], C.MAX_PER_FRAME), maxMoved)
		check(s.lightsOn <= C.LIGHT.MAX_ON, "cost: at most 6 lights on with 60 built", s.lightsOn)
		f:Destroy()
	end
end)
if not ok then
	check(false, "the check ran to the end", tostring(err))
end
pcall(Ambient._reset)
Ambient._scope = nil
root:Destroy()
local left = -worldTagged
for _, tag in pairs(TAG) do left += #CS:GetTagged(tag) end
check(left == 0 and workspace:FindFirstChild("HFB_AmbCheck") == nil, "nothing of the check is left in Workspace or tagged", left)
print(("Ambient: %d passed, %d failed"):format(passed, failed))
