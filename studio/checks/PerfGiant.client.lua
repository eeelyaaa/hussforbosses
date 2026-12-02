if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M7 W3 PerfGiant (scripter-giantwire): plan gate item 12, the real giant drawn vs not. Client half; installed like PerfHub (Perf136 "install", then this replaces ReplicatedFirst.HFB_PerfProbe, __LABEL__ g0 / g1). Windows: hub_gate, zone1_in_view (46 studs in front of the giant when present), zone1_turned_away. Studio only.
-- M6 PERF-H (performance-optimizer, 2026-11-30): the hub performance gate after the M6 redecoration (B-HUB). The client half;
-- the server half is checks/Perf136Srv.lua (PerfProbe RemoteEvent, key m341). Installed like PerfZones: Perf136 "install" (timing
-- wrappers + listener), then this file's source replaces ReplicatedFirst.HFB_PerfProbe (guard line stripped, the token __LABEL__
-- replaced by the session's label, e.g. q1 / q5 for the Studio Rendering.QualityLevel set in edit mode before play). Removed by
-- Perf136 "remove" + a sync. Studio only; never ships.
-- Phone profile as M5 PERF-1: FxQuality 1, pets phone, tutorial off. Ambient emulates a phone: _override.touch = true and
-- _override.quality = the session's level. At each spot (hub_gate, hub_centre, plot5) two windows of 6 s:
--   <spot>_off  LIGHTS_ON_TOUCH false (the shipped value)    <spot>_on  LIGHTS_ON_TOUCH true (the candidate)
-- Each window: every RenderStepped dt (median, p95, worst, mean), render stats mean/max, the patched scripts' ms per frame
-- (Ambient:HB among them), Ambient.stats(), loaded parts / instances, client memory by DeveloperMemoryTag.
-- Then a real walk (MoveTo, WalkSpeed as the game sets it) hub gate -> zone 1 mid -> zone 3 mid with a window and the loaded
-- parts per top-level folder at each (A5: is the hub streamed out after walking away?).
local LABEL = "__LABEL__"
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local RS = game:GetService("ReplicatedStorage")
if not RunService:IsStudio() then return end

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

local dts = {}
local hbFrames = 0
RunService.RenderStepped:Connect(function(dt) table.insert(dts, dt) end)
RunService.Heartbeat:Connect(function() hbFrames += 1 end)

local STATS = { "SceneDrawcallCount", "SceneTriangleCount", "ShadowsDrawcallCount", "UI2DDrawcallCount", "InstanceCount", "PrimitivesCount" }
local function stat(k) local ok, v = pcall(function() return (Stats :: any)[k] end) return ok and type(v) == "number" and v or -1 end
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
		if s and s.n > 0 then table.insert(out, ("%s=%.0f/max%.0f"):format(k:gsub("Count", ""), s.sum / s.n, s.max)) end
	end
	return table.concat(out, ";")
end
local function frameLine()
	local n = #dts
	if n == 0 then return "frames=0" end
	local sorted = table.clone(dts)
	table.sort(sorted)
	local sum = 0
	for _, d in ipairs(sorted) do sum += d end
	local function q(p) return sorted[math.clamp(math.ceil(p * n), 1, n)] * 1000 end
	return ("frames=%d hbFrames=%d meanMs=%.2f medMs=%.2f p95Ms=%.2f worstMs=%.2f"):format(n, hbFrames, sum / n * 1000, q(0.5), q(0.95), sorted[n] * 1000)
end
local function perfLine(nF)
	local list, total = {}, 0
	for label, s in pairs(PERF.acc) do total += s table.insert(list, { label, s }) end
	table.sort(list, function(a, b) return a[2] > b[2] end)
	local out = { ("ctrlMsPerFrame=%.3f"):format(total * 1000 / math.max(nF, 1)) }
	for i, e in ipairs(list) do
		if i > 6 then break end
		table.insert(out, ("%s=%.3f/max%.2f"):format(e[1], e[2] * 1000 / math.max(nF, 1), (PERF.mx[e[1]] or 0) * 1000))
	end
	return table.concat(out, ";")
end
local function counts()
	local nInst, nParts, nMesh, tops = 0, 0, 0, {}
	for _, d in ipairs(workspace:GetDescendants()) do
		nInst += 1
		if d:IsA("BasePart") then
			nParts += 1
			if d:IsA("MeshPart") then nMesh += 1 end
			local top = d
			while top.Parent and top.Parent ~= workspace do top = top.Parent end
			tops[top.Name] = (tops[top.Name] or 0) + 1
		end
	end
	local bits = {}
	for k, v in pairs(tops) do if v >= 40 then table.insert(bits, k .. "=" .. v) end end
	table.sort(bits)
	return ("wsInst=%d;wsParts=%d;meshParts=%d;memTotalMb=%.0f;tops=%s"):format(nInst, nParts, nMesh, Stats:GetTotalMemoryUsageMb(), table.concat(bits, ","))
end
local function memLine()
	local list = {}
	for _, tag in ipairs(Enum.DeveloperMemoryTag:GetEnumItems()) do
		local ok, v = pcall(function() return Stats:GetMemoryUsageMbForTag(tag) end)
		if ok and type(v) == "number" and v >= 1 then table.insert(list, { tag.Name, v }) end
	end
	table.sort(list, function(a, b) return a[2] > b[2] end)
	local out = {}
	for _, e in ipairs(list) do table.insert(out, ("%s=%.0f"):format(e[1], e[2])) end
	return "mem " .. table.concat(out, ",")
end

local Controllers = lp:WaitForChild("PlayerScripts"):WaitForChild("Controllers", 30)
local function ctl(name)
	local m = Controllers and Controllers:FindFirstChild(name)
	if not m then return nil end
	local ok, r = pcall(require, m)
	return ok and r or nil
end
local Config = require(RS.Shared.Config)
local Amb = ctl("Ambient")
local function ambLine()
	if not (Amb and Amb.stats) then return "amb missing" end
	local s = Amb.stats()
	return ("amb on=%s movers=%d near=%d mid=%d far=%d squeeze=%d avgMs=%.3f peakMs=%.3f moved=%d lightsAllowed=%s lightsOn=%d/%d emitsOn=%d/%d breaks=%d rej=%d"):format(
		tostring(s.on), s.movers, s.near, s.mid, s.far, s.squeeze, s.avgMs, s.peakMs, s.movedLastFrame, tostring(s.lightsAllowed), s.lightsOn, s.lights, s.emitsOn, s.emits, s.breaks, s.rejected)
end

local function window(name, secs, extra)
	PERF.reset()
	if Amb and Amb._resetPeak then Amb._resetPeak() end
	dts = {}
	hbFrames = 0
	samples = {}
	task.wait(secs)
	local nF = #dts
	send(("WIN %s/%s %s | %s | %s | %s | %s%s"):format(LABEL, name, frameLine(), statLine(), perfLine(nF), ambLine(), counts(), extra and (" | " .. extra) or ""))
	send(("MEM %s/%s %s"):format(LABEL, name, memLine()))
end

local cam = workspace.CurrentCamera
local G = Config.Zones.gateZ
local function giantModel()
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Model") and d:GetAttribute("CreatureId") == "sp_giant" and d.Name ~= "Boss_sp_giant" then return d end
	end
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Model") and d:GetAttribute("CreatureId") == "sp_giant" and not d:FindFirstAncestor("Pads") then return d end
	end
	return nil
end
local function place(pos, look)
	local r = root()
	if r then r.Anchored = true r.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) end
	task.spawn(pcall, function() lp:RequestStreamAroundAsync(pos, 5) end)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 70
	cam.CFrame = CFrame.lookAt(pos + Vector3.new(0, 8, 0), look)
end
task.wait(10)
send(("START giantperf %s"):format(LABEL))
send("HOOK TutorialStep=0")
workspace:SetAttribute("HFB_FxQuality", 1)
local pets = ctl("Pets")
if pets and pets.seam then pets.seam.setPhone(true) end
if Amb then Amb._override.touch = true Amb._override.quality = 5 end
task.wait(6) -- (the giant, when forced, has landed by now: arrival 2.5 s)
local gm = giantModel()
send(("GIANT present=%s parent=%s pos=%s"):format(tostring(gm ~= nil), gm and gm.Parent and gm.Parent.Name or "-", gm and tostring(gm:GetPivot().Position) or "-"))
local function trisOfGiant()
	if not gm then return 0 end
	local n = 0
	for _, d in ipairs(gm:GetDescendants()) do if d:IsA("MeshPart") then n += 1 end end
	return n
end
-- hub gate looking down the lane into zone 1
local ok1, e1 = pcall(function()
	place(Vector3.new(206, 0.5, 222), Vector3.new(206, 12, G(1) + 200))
	task.wait(3)
	window("hub_gate", 8)
end)
if not ok1 then send("ERR hub_gate " .. tostring(e1):sub(1, 200)) end
-- zone 1, 40 studs in front of the giant if there is one, else the same spot as the with-giant run would use (zone 1 mid, looking at the far half)
local ok2, e2 = pcall(function()
	gm = giantModel()
	local target = gm and gm:GetPivot().Position or Vector3.new(206, 3, G(1) + 150)
	local from = target + Vector3.new(0, 0, -46)
	place(Vector3.new(from.X, 3, from.Z), target + Vector3.new(0, 12, 0))
	task.wait(3)
	gm = giantModel()
	send(("ZONE1 giant=%s meshParts=%d at=%s"):format(tostring(gm ~= nil), trisOfGiant(), tostring(target)))
	window("zone1_in_view", 8)
	-- turned away from the giant (it is loaded, not in view)
	cam.CFrame = CFrame.lookAt(from + Vector3.new(0, 8, 0), from + Vector3.new(0, 8, 0) - Vector3.new(0, 0, 60))
	task.wait(1)
	window("zone1_turned_away", 6)
end)
if not ok2 then send("ERR zone1 " .. tostring(e2):sub(1, 200)) end
workspace:SetAttribute("HFB_FxQuality", nil)
if Amb then Amb._override.touch = nil Amb._override.quality = nil end
send("DONE")
