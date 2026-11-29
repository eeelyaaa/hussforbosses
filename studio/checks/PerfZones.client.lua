if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5 PERF-1 (scripter-g3, 2026-11-29): the per-place performance measurement after the world fill (m5-plan.md "Budget",
-- PERF-1). The client half; the server half is checks/Perf136Srv.lua (PerfProbe RemoteEvent, key m341, a Titan in zone 1,
-- "FORCE z1", "HOOK TutorialStep=n"). Installed by hand: Perf136 "install" (the timing wrappers and the listener), then this
-- file's source replaces ReplicatedFirst.HFB_PerfProbe (guard line stripped). Removed by Perf136 "remove" + a sync.
-- Phone profile throughout (FxQuality 1, pets phone). Camera Scriptable at each place, the character stands there (the
-- streaming focus). Each place: one 4 s window with everything, then one with the roaming boss models detached on this
-- client (their auras go with them) = the world-only line; bosses = the difference.
--   hub_centre, hub_gate (looking down the lane), z1..z6 (from 40 studs into the room, down the lane), z1_forced (the two
--   rolling zone-1 roamers forced to tier 5 / 6), titan (8 studs from the Titan), pets8 (8 players' followers at the hub),
--   tutorial (the overlay at T3, two holes), then 300 s of walking hub -> zone 6 -> hub (memory, instances, a sample / 30 s).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

if not _G.HFB_PERF then
	local P = { acc = {}, n = {}, mx = {} }
	local function rec(label, t0)
		local d = os.clock() - t0
		P.acc[label] = (P.acc[label] or 0) + d
		P.n[label] = (P.n[label] or 0) + 1
		if d > (P.mx[label] or 0) then P.mx[label] = d end
	end
	function P.w(label, sig, fn) return sig:Connect(function(...) local t0 = os.clock() fn(...) rec(label, t0) end) end
	function P.b(label, rs, name, prio, fn) return rs:BindToRenderStep(name, prio, function(...) local t0 = os.clock() fn(...) rec(label, t0) end) end
	function P.reset() P.acc = {} P.n = {} P.mx = {} end
	_G.HFB_PERF = P
end
local PERF = _G.HFB_PERF

local ev = RS:WaitForChild("PerfProbe", 60)
local function send(line) if ev then ev:FireServer(line) end end
local lp = Players.LocalPlayer
local function root()
	local ch = lp.Character or lp.CharacterAdded:Wait()
	return ch:WaitForChild("HumanoidRootPart", 20), ch:FindFirstChildOfClass("Humanoid")
end

local frames, sumDt, maxDt = 0, 0, 0
RunService.RenderStepped:Connect(function(dt) frames += 1 sumDt += dt if dt > maxDt then maxDt = dt end end)

local STATS = { "SceneDrawcallCount", "SceneTriangleCount", "ShadowsDrawcallCount", "UI2DDrawcallCount", "InstanceCount", "PrimitivesCount", "DataReceiveKbps", "DataSendKbps" }
local function stat(k) local ok, v = pcall(function() return (Stats :: any)[k] end) return ok and type(v) == "number" and v or -1 end
-- render stats move frame to frame: the window's max and mean of each, sampled every frame
local samples = {}
RunService.RenderStepped:Connect(function()
	for _, k in ipairs(STATS) do
		local v = stat(k)
		local s = samples[k]
		if not s then s = { n = 0, sum = 0, max = -1 } samples[k] = s end
		s.n += 1 s.sum += v if v > s.max then s.max = v end
	end
end)
local function statLine()
	local out = {}
	for _, k in ipairs(STATS) do
		local s = samples[k]
		if s and s.n > 0 then table.insert(out, ("%s=%.0f/max%.0f"):format(k, s.sum / s.n, s.max)) end
	end
	return table.concat(out, ";")
end
local function perfLine(nF)
	local list, total = {}, 0
	for label, s in pairs(PERF.acc) do total += s table.insert(list, { label, s }) end
	table.sort(list, function(a, b) return a[2] > b[2] end)
	local out = { ("ctrlMsPerFrame=%.3f"):format(total * 1000 / math.max(nF, 1)) }
	for i, e in ipairs(list) do
		if i > 6 then break end
		table.insert(out, ("%s=%.3f"):format(e[1], e[2] * 1000 / math.max(nF, 1)))
	end
	return table.concat(out, ";")
end
local function counts()
	local nInst, nParts = 0, 0
	for _, d in ipairs(workspace:GetDescendants()) do nInst += 1 if d:IsA("BasePart") then nParts += 1 end end
	local pg = lp:FindFirstChild("PlayerGui")
	local nGui = pg and #pg:GetDescendants() or 0
	return ("wsInst=%d;wsParts=%d;guiInst=%d;memMb=%.0f"):format(nInst, nParts, nGui, Stats:GetTotalMemoryUsageMb())
end
local Controllers = lp:WaitForChild("PlayerScripts"):WaitForChild("Controllers", 30)
local function ctl(name)
	local m = Controllers and Controllers:FindFirstChild(name)
	if not m then return nil end
	local ok, r = pcall(require, m)
	return ok and r or nil
end
local function window(name, secs, extra)
	PERF.reset()
	frames, sumDt, maxDt = 0, 0, 0
	samples = {}
	task.wait(secs)
	local nF = frames
	send(("WIN %s frames=%d meanDtMs=%.2f | %s | %s | %s%s"):format(name, nF, sumDt / math.max(nF, 1) * 1000, statLine(), perfLine(nF), counts(), extra and (" | " .. extra) or ""))
end

local cam = workspace.CurrentCamera
local function place(pos, look)
	local r = root()
	if r then r.Anchored = true r.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) end
	task.spawn(pcall, function() lp:RequestStreamAroundAsync(pos, 5) end) -- never blocks the timeline
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 70
	cam.CFrame = CFrame.lookAt(pos + Vector3.new(0, 8, 0), look)
end

local bv = ctl("BossVisuals")
-- hide every drawn roaming boss model (and the client fx folder: auras, tags) on this client for a window, by
-- LocalTransparencyModifier 1 (a fully transparent part is not drawn); BossVisuals keeps its models. Returns a restore function.
local function detachBosses()
	local held = {}
	local function hideTree(root)
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("BasePart") and d.LocalTransparencyModifier < 1 then table.insert(held, d) d.LocalTransparencyModifier = 1 end
		end
	end
	local n = 0
	if bv and bv.roamIds then
		for _, id in ipairs(bv.roamIds()) do
			local m = bv.roamBoss(id)
			if m then n += 1 hideTree(m) end
		end
	end
	local fx = bv and bv.fx and bv.fx()
	if fx then hideTree(fx) end
	return n, function()
		for _, d in ipairs(held) do if d.Parent then d.LocalTransparencyModifier = 0 end end
	end
end
local measure0
local function measure(name, pos, look, extra)
	local ok, err = pcall(measure0, name, pos, look, extra)
	if not ok then send(("ERR %s %s"):format(name, tostring(err):sub(1, 300))) end
end
measure0 = function(name, pos, look, extra)
	place(pos, look)
	task.wait(2.5)
	local drawn = 0
	if bv and bv.roamIds then
		for _, id in ipairs(bv.roamIds()) do
			local st = bv.roamState(id)
			if st and st.drawn then drawn += 1 end
		end
	end
	window(name, 4, ("bossesDrawn=%d%s"):format(drawn, extra and (" " .. extra) or ""))
	local n, restore = detachBosses()
	task.wait(0.3)
	window(name .. "_world", 3, ("detached=%d"):format(n))
	restore()
end

task.wait(10)
send("START perfzones " .. HttpService:GenerateGUID(false))
send("HOOK TutorialStep=0") -- the SaveOff profile is fresh (tutorial at T1): off for the world windows
workspace:SetAttribute("HFB_FxQuality", 1)
local pets = ctl("Pets")
if pets and pets.seam then pets.seam.setPhone(true) end
task.wait(2)

local ZC = require(RS.Shared.Config).Zones
local function G(n) return ZC.gateZ(n) end
measure("hub_centre", Vector3.new(206, 0.5, 130), Vector3.new(206, 16, 236))
measure("hub_gate", Vector3.new(206, 0.5, 222), Vector3.new(206, 12, G(1) + 200))
for n = 1, 6 do
	measure("z" .. n, Vector3.new(206, 0.5, G(n) + 40), Vector3.new(206, 10, G(n) + 200))
end
-- zone 1 with its two rolling roamers forced to tier 5 and 6 (the G2 line: 124k)
send("FORCE z1")
task.wait(3)
measure("z1_forced", Vector3.new(206, 0.5, G(1) + 40), Vector3.new(206, 10, G(1) + 200))
-- the Titan (Perf136Srv starts one in zone 1 at t = 8 s)
local titanId
if bv and bv.roamIds then
	for _, id in ipairs(bv.roamIds()) do
		local m = bv.roamBoss(id)
		if m and (m:GetAttribute("Variant") == "titan" or tostring(id):find("titan")) then titanId = id end
	end
end
local tm = titanId and bv.roamBoss(titanId)
if tm then
	local tp = tm:GetPivot().Position
	measure("titan", Vector3.new(tp.X, 0.5, tp.Z - 30), tp, "titan=" .. tostring(titanId))
else
	send("WIN titan missing (no titan roamer drawn)")
end
-- 8 players' pets at the hub (7 fake owners through the Pets seam + the local player)
local fakeRoots = {}
local petNote = "pets seam missing"
if pets and pets.seam then
	local all = { "pet_power", "pet_cash", "pet_zoom", "pet_brawler", "pet_guard", "pet_focus", "pet_vault" }
	local rows = { [lp.UserId] = { shown = { "pet_power", "pet_cash", "pet_zoom" }, owned = all } }
	for i = 2, 8 do
		local a = i / 8 * math.pi * 2
		local part = Instance.new("Part") part.Anchored = true part.CanCollide = false part.CanQuery = false part.Transparency = 1
		part.Size = Vector3.new(2, 2, 1) part.CFrame = CFrame.new(206 + math.cos(a) * 20, 3, 150 + math.sin(a) * 20) part.Name = "HFB_PerfFakeRoot" part.Parent = workspace
		fakeRoots[i] = part
		local uid = -1000 - i
		pets.seam.registerRoot(uid, part)
		rows[uid] = { shown = { all[(i % 7) + 1], all[((i + 1) % 7) + 1], all[((i + 2) % 7) + 1] }, owned = all }
	end
	pets.seam.setRows(rows)
	pets.seam.pick()
	petNote = "pets rows=8"
end
local r0 = root()
if r0 then r0.Anchored = false end
place(Vector3.new(206, 0.5, 120), Vector3.new(206, 4, 150))
task.wait(3)
local np = 0
if pets and pets.seam then for _ in pairs(pets.seam.records()) do np += 1 end end
window("pets8", 5, petNote .. " active=" .. np)
if pets and pets.seam then pets.seam.clear() end
for _, p in pairs(fakeRoots) do p:Destroy() end
-- the tutorial overlay (T3: dim + two holes over the Huss button and the hold bar), at the plot
local plots = workspace:FindFirstChild("Plots")
send("HOOK TutorialStep=3")
task.wait(2)
cam.CameraType = Enum.CameraType.Custom
local r1 = root()
if r1 then r1.Anchored = false end
task.wait(2)
local pg = lp:FindFirstChild("PlayerGui")
local tg = pg and pg:FindFirstChild("HFB_Tutorial")
local nT, vT = 0, 0
if tg then for _, d in ipairs(tg:GetDescendants()) do nT += 1 if d:IsA("GuiObject") and d.Visible then vT += 1 end end end
window("tutorial", 4, ("overlay=%s inst=%d visible=%d"):format(tostring(tg and tg.Enabled), nT, vT))
send("HOOK TutorialStep=0")
task.wait(1)

-- 300 s of walking the strip hub -> zone 6 -> hub
local route = { Vector3.new(206, 3, 150) }
for z = 1, 6 do table.insert(route, Vector3.new(206, 3, G(z) + 100)) end
for z = 5, 1, -1 do table.insert(route, Vector3.new(206, 3, G(z) + 100)) end
table.insert(route, Vector3.new(206, 3, 150))
local t0 = os.clock()
local nextSample = t0 + 30
local k = 1
send("ROAMSTART " .. counts())
PERF.reset() frames, sumDt, maxDt = 0, 0, 0 samples = {}
while os.clock() - t0 < 300 do
	k = k % #route + 1
	local r, hum = root()
	if hum and r then
		r.Anchored = false
		hum:MoveTo(route[k])
		local legStart = os.clock()
		while os.clock() - legStart < 20 and (r.Position - route[k]).Magnitude > 8 and os.clock() - t0 < 300 do
			task.wait(0.5)
			if os.clock() >= nextSample then
				nextSample += 30
				local nF = frames
				send(("ROAM t=%d frames=%d meanDtMs=%.2f | %s | %s | %s"):format(os.clock() - t0, nF, sumDt / math.max(nF, 1) * 1000, statLine(), perfLine(nF), counts()))
				PERF.reset() frames, sumDt, maxDt = 0, 0, 0 samples = {}
			end
			hum:MoveTo(route[k])
		end
		if (r.Position - route[k]).Magnitude > 8 then r.CFrame = CFrame.new(route[k]) end
	else
		task.wait(1)
	end
end
workspace:SetAttribute("HFB_FxQuality", nil)
send("ROAMEND " .. counts())
send("DONE")
