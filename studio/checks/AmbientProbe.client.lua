if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6-AMB-1 (animator-vfx, 2026-11-29; written without Studio, UNVERIFIED until the gate runs it): the REAL-PLAY probe of
-- Controllers/Ambient. A CLIENT probe for play mode, installed in EDIT mode as the LocalScript
-- StarterPlayer.StarterPlayerScripts.HFB_AmbProbe (guard line stripped, like EventGuideProbe) and removed after the run: it must never
-- ship. Studio only. It needs the kit and the zone builds to be placed (B-HUB, B-Z1) to say anything about pieces: with nothing
-- tagged every "tracked" row FAILS on purpose (nothing to look at is not a pass).
-- Workspace attribute AmbProbe = "run" (a plain Studio switch, cleared by the probe) runs the scenario ONCE, in a play session:
--   for each of the hub (206, 130) and zone 1 (40 studs past its gate): the character is held there, the camera looks down the lane,
--   3 s to stream, then 20 s of sampling EVERY RENDER FRAME of up to 40 tagged moving pieces within 45 studs of the camera (near
--   bucket) and up to 20 in the mid bucket: did each change pose, how far did it go; the controller's own stats once a second.
--   <p>_tracked   Ambient tracks pieces (movers > 0) and refused none
--   <p>_moves     >= 95% of the sampled near pieces changed pose in the window; no sampled piece is Unanchored or (Bob/Spin/Path) CanCollide
--   <p>_cost      the controller's window average ms per frame never above Config.Ambient.CAP_MS in the 20 s; peak <= 1.5 ms
--   <p>_lights    never more than 6 lights on; every light that is on is within 90 studs of the camera (sampled each frame)
--   <p>_emit      an emitter is Enabled only while the camera is within its Range (sampled each frame)
--   red           Reduced motion (FeelOptions hook): the pieces stop within 1.5 s, stats().on is false, no light or emitter is on; the
--                 hook is put back to reduced=off at the end
-- Reports Profile.TestReport "amb_hub", "amb_z1", "amb_z2" (M6-B-Z2), "amb_z3", "amb_z4" (M6-B-Z3 / Z4), "amb_z5", "amb_z6" (M6-B-Z5 / Z6; AmbProbe = "z5" or "z6" runs one zone alone for 8 s), "amb_red" { rows = { { id, ok, detail } ... } } (< 1 KB each) and prints a line.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local Players = game:GetService("Players")
local CS = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local Net = require(RS:WaitForChild("Shared"):WaitForChild("Net"))
local Config = require(RS.Shared:WaitForChild("Config"))
local Controllers = script.Parent:WaitForChild("Controllers")
local Ambient = require(Controllers:WaitForChild("Ambient"))
local C = Config.Ambient
local lp = Players.LocalPlayer

local TAGS = { "HFB_AmbSway", "HFB_AmbBob", "HFB_AmbSpin", "HFB_AmbPath" }
local rows = {}
local function row(id, ok, detail) table.insert(rows, { id, ok == true, detail ~= nil and tostring(detail):sub(1, 70) or nil }) end
local function report(name)
	local ok, json = pcall(HttpService.JSONEncode, HttpService, { rows = rows })
	if ok then Net.get("Profile", "TestReport"):FireServer({ name = name, json = json:sub(1, 1000) }) end
	print("AmbProbe " .. name .. " " .. (ok and json or "encode failed"))
	rows = {}
end

local function poseOf(i) return if i:IsA("Model") then i:GetPivot() else i.CFrame end
local function partsOf(i)
	if i:IsA("BasePart") then return { i } end
	local out = {}
	for _, d in ipairs(i:GetDescendants()) do if d:IsA("BasePart") then table.insert(out, d) end end
	return out
end

local function root() local ch = lp.Character or lp.CharacterAdded:Wait() return ch:WaitForChild("HumanoidRootPart", 20) end
local cam = workspace.CurrentCamera
local function place(pos, look)
	local r = root()
	if r then r.Anchored = true r.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) end
	task.spawn(pcall, function() lp:RequestStreamAroundAsync(pos, 5) end)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 70
	cam.CFrame = CFrame.lookAt(pos + Vector3.new(0, 8, 0), look)
end

-- pick the sample: up to nNear pieces within 45 studs and nMid within 45..85 of the camera, spread over the kinds
local function pick(nNear, nMid)
	local cp = cam.CFrame.Position
	local near, mid = {}, {}
	for _, tag in ipairs(TAGS) do
		for _, i in ipairs(CS:GetTagged(tag)) do
			if i:IsDescendantOf(workspace) then
				local d = (poseOf(i).Position - cp).Magnitude
				if d <= C.NEAR_STUDS and #near < nNear then table.insert(near, i)
				elseif d > C.NEAR_STUDS and d <= C.MID_STUDS and #mid < nMid then table.insert(mid, i) end
			end
		end
	end
	return near, mid
end

local function sampleWindow(secs, near, mid)
	local first, last, changed = {}, {}, {}
	local maxExc = {}
	for _, i in ipairs(near) do first[i] = poseOf(i) last[i] = first[i] changed[i] = 0 maxExc[i] = 0 end
	for _, i in ipairs(mid) do first[i] = poseOf(i) last[i] = first[i] changed[i] = 0 maxExc[i] = 0 end
	local emitters, lights = {}, {}
	for _, i in ipairs(CS:GetTagged("HFB_AmbEmit")) do local em = i:FindFirstChildWhichIsA("ParticleEmitter", true) if em and i:IsA("BasePart") then table.insert(emitters, { i, em, tonumber(i:GetAttribute("Range")) or C.DEFAULT.EMIT_RANGE }) end end
	for _, i in ipairs(CS:GetTagged("HFB_AmbLight")) do local li = i:FindFirstChildWhichIsA("PointLight", true) if li and i:IsA("BasePart") then table.insert(lights, { i, li }) end end
	local lightBad, lightMaxOn, emitBad, sumCostMax = 0, 0, 0, 0
	local costMax, peak = 0, 0
	local framesN = 0
	local nextStat = os.clock() + 1
	Ambient._resetPeak()
	local conn = RunService.RenderStepped:Connect(function()
		framesN += 1
		for i, f0 in pairs(first) do
			local cf = poseOf(i)
			if cf ~= last[i] then changed[i] += 1 last[i] = cf end
			local e = (cf.Position - f0.Position).Magnitude + math.abs(1 - cf.UpVector:Dot(f0.UpVector)) * 10
			if e > maxExc[i] then maxExc[i] = e end
		end
		local cp = cam.CFrame.Position
		local on = 0
		for _, l in ipairs(lights) do
			if l[2].Enabled then
				on += 1
				if (l[1].Position - cp).Magnitude > C.LIGHT.RADIUS + 3 then lightBad += 1 end
			end
		end
		if on > lightMaxOn then lightMaxOn = on end
		for _, e in ipairs(emitters) do
			if e[2].Enabled and (e[1].Position - cp).Magnitude > e[3] + 3 then emitBad += 1 end
		end
		if os.clock() >= nextStat then
			nextStat += 1
			local s = Ambient.stats()
			if s.avgMs > costMax then costMax = s.avgMs end
			if s.peakMs > peak then peak = s.peakMs end
		end
	end)
	task.wait(secs)
	conn:Disconnect()
	return { first = first, changed = changed, maxExc = maxExc, lightBad = lightBad, lightMaxOn = lightMaxOn, emitBad = emitBad, costMax = costMax,
		peak = peak, frames = framesN, nLights = #lights, nEmit = #emitters }
end

local function runPlace(name, pos, look, secs)
	place(pos, look)
	task.wait(3)
	local near, mid = pick(40, 20)
	local s0 = Ambient.stats()
	local w = sampleWindow(secs or 20, near, mid)
	local s = Ambient.stats()
	row(name .. "_tracked", s.movers > 0 and s.rejected == 0, ("movers %d near %d mid %d far %d out %d refused %d"):format(s.movers, s.near, s.mid, s.far, s.out, s.rejected))
	local moved, total, bad = 0, 0, 0
	for _, i in ipairs(near) do
		total += 1
		if w.changed[i] > 0 then moved += 1 end
	end
	for _, i in ipairs(near) do
		for _, p in ipairs(partsOf(i)) do
			if not p.Anchored then bad += 1 end
			if p.CanCollide and (i:HasTag("HFB_AmbBob") or i:HasTag("HFB_AmbSpin") or i:HasTag("HFB_AmbPath")) then bad += 1 end
		end
	end
	local ex = 0
	for _, i in ipairs(near) do ex = math.max(ex, w.maxExc[i]) end
	row(name .. "_moves", total > 0 and moved >= math.ceil(total * 0.95) and bad == 0, ("%d/%d moved, maxExc %.2f, bad %d, %d fr"):format(moved, total, ex, bad, w.frames))
	row(name .. "_cost", w.costMax <= C.CAP_MS and w.peak <= 1.5 and w.frames > 0, ("avg<=%.3f ms peak %.2f sq %d br %d"):format(w.costMax, w.peak, s.squeeze, s.breaks - s0.breaks))
	row(name .. "_lights", w.lightMaxOn <= C.LIGHT.MAX_ON and w.lightBad == 0, ("max on %d of %d, bad %d"):format(w.lightMaxOn, w.nLights, w.lightBad))
	row(name .. "_emit", w.emitBad == 0, ("%d emitters, bad frames %d"):format(w.nEmit, w.emitBad))
	report("amb_" .. name)
	return near
end

local function run()
	task.wait(1)
	local G = Config.Zones.gateZ
	local hubNear = runPlace("hub", Vector3.new(206, 0.5, 130), Vector3.new(206, 16, 236))
	local z1Near = runPlace("z1", Vector3.new(206, 0.5, G(1) + 40), Vector3.new(206, 10, G(1) + 200))
	-- M6-B-Z2: the same window in zone 2 (40 studs past its gate), reported as amb_z2 (a no-op row set fails by design when zone 2 is not built)
	runPlace("z2", Vector3.new(206, 0.5, G(2) + 40), Vector3.new(206, 10, G(2) + 200))
	-- M6-B-Z3 / Z4: the same window in zones 3 and 4, reported as amb_z3 / amb_z4 (a no-op row set fails by design when the zone is not built)
	runPlace("z3", Vector3.new(206, 0.5, G(3) + 40), Vector3.new(206, 10, G(3) + 200))
	runPlace("z4", Vector3.new(206, 0.5, G(4) + 40), Vector3.new(206, 10, G(4) + 200))
	-- M6-B-Z5 / Z6: zones 5 and 6 (amb_z5 / amb_z6)
	runPlace("z5", Vector3.new(206, 0.5, G(5) + 40), Vector3.new(206, 10, G(5) + 200))
	runPlace("z6", Vector3.new(206, 0.5, G(6) + 40), Vector3.new(206, 10, G(6) + 200))
	-- Reduced motion, at zone 1 (or the hub when zone 1 had no pieces)
	local use = #z1Near > 0 and z1Near or hubNear
	workspace:SetAttribute("HFB_FeelOptions", "reduced=on")
	task.wait(1.5)
	local before = {}
	for _, i in ipairs(use) do before[i] = poseOf(i) end
	task.wait(1)
	local still = 0
	for _, i in ipairs(use) do if poseOf(i) == before[i] then still += 1 end end
	local s = Ambient.stats()
	row("red", #use > 0 and still == #use and not s.on and s.lightsOn == 0 and s.emitsOn == 0, ("%d/%d still, on=%s lights %d emit %d"):format(still, #use, tostring(s.on), s.lightsOn, s.emitsOn))
	workspace:SetAttribute("HFB_FeelOptions", "reduced=off")
	task.wait(1)
	row("red_back", #use == 0 or Ambient.stats().on, "motion allowed again: " .. tostring(Ambient.stats().on))
	report("amb_red")
	local r = root()
	if r then r.Anchored = false end
	cam.CameraType = Enum.CameraType.Custom
end

workspace:GetAttributeChangedSignal("AmbProbe"):Connect(function()
	local mode = workspace:GetAttribute("AmbProbe")
	if mode == "sky" then -- M6-B-SKY: the skyline's two moving models (flock, balloon) exist on the client (Persistent) and move once the camera is within Config.Ambient.FAR_STUDS
		workspace:SetAttribute("AmbProbe", nil)
		table.clear(rows)
		local ok, err = pcall(function()
			task.wait(1)
			place(Vector3.new(330, 0.5, 20), Vector3.new(330, 118, -20)) -- the character stays at the hub's side; the camera is what the controller reads
			cam.CFrame = CFrame.lookAt(Vector3.new(330, 112, 40), Vector3.new(330, 120, -60))
			task.wait(4)
			local sky = workspace:FindFirstChild("Skyline")
			local fl, bl = sky and sky:FindFirstChild("Flock", true), sky and sky:FindFirstChild("Balloon", true)
			row("sky_there", fl ~= nil and bl ~= nil and sky.ModelStreamingMode == Enum.ModelStreamingMode.Persistent, ("flock %s balloon %s"):format(tostring(fl ~= nil), tostring(bl ~= nil)))
			if fl and bl then
				-- the controller buckets a piece by its Home (a Path) or its own position (a Bob): the flock is read with the camera near its Home, the balloon near itself
				local function mover(m, camPos, look)
					cam.CFrame = CFrame.lookAt(camPos, look)
					task.wait(2)
					local p0 = m:GetPivot().Position
					task.wait(6)
					return (m:GetPivot().Position - p0).Magnitude
				end
				local fd = mover(fl, Vector3.new(206, 112, 60), Vector3.new(326, 110, 120))
				local bd = mover(bl, Vector3.new(330, 112, 40), Vector3.new(330, 120, -60))
				local s = Ambient.stats()
				row("sky_moves", fd > 1 and bd > 0.2, ("flock %.1f studs (camera 60 from Home), balloon %.2f studs in 6 s"):format(fd, bd))
				local bad = 0
				for _, m in ipairs({ fl, bl }) do for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") and (p.CanCollide or not p.Anchored) then bad += 1 end end end
				row("sky_clean", bad == 0 and s.rejected == 0, ("bad %d refused %d"):format(bad, s.rejected))
			end
			report("amb_sky")
			local r = root()
			if r then r.Anchored = false end
			cam.CameraType = Enum.CameraType.Custom
		end)
		if not ok then row("error", false, err) report("amb_err") end
	elseif mode == "z5" or mode == "z6" then -- one zone only, an 8 s window (M6-B-Z5 / Z6)
		workspace:SetAttribute("AmbProbe", nil)
		table.clear(rows)
		local ok, err = pcall(function()
			task.wait(1)
			local G = Config.Zones.gateZ
			local n = tonumber(mode:sub(2))
			runPlace(mode, Vector3.new(206, 0.5, G(n) + 40), Vector3.new(206, 10, G(n) + 200), 8)
			local r = root()
			if r then r.Anchored = false end
			cam.CameraType = Enum.CameraType.Custom
		end)
		if not ok then row("error", false, err) report("amb_err") end
	elseif mode == "run" then
		workspace:SetAttribute("AmbProbe", nil)
		table.clear(rows)
		local ok, err = pcall(run)
		if not ok then row("error", false, err) report("amb_err") end
	end
end)
