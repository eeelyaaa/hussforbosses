if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6 PERF-F (performance-optimizer, 2026-11-30): the final performance pass's client probe. Installed as PerfHub is: Perf136 "install" (timing
-- wrappers + the server listener Perf136Srv, key m341), then this file's source replaces ReplicatedFirst.HFB_PerfProbe (guard line stripped, the
-- token __LABEL__ replaced by the session's label, e.g. before / after). Removed by Perf136 "remove" + a sync. Studio only; never ships.
-- Phone profile as PERF-H: FxQuality 1, pets phone, tutorial off, Ambient told it is a phone at quality 1.
-- Windows (each: frame dt median/p95/worst/mean, render stats mean/max, the wrapped scripts' ms a frame, Ambient.stats, loaded parts by folder):
--   join        the first 14 s from this script's start (ReplicatedFirst): worst frames, frames over 50 / 100 ms, BossMoves states
--   hub spots   PERF-H's three (hub gate, hub centre, plot 5): lights off, lights on, kit hidden, skyline hidden (its share of the triangles)
--   line        at the review line (LineSpawn) 10 s: the driver's cost while a player is there; then back at the hub centre 6 s
--   walks       a real walk (MoveTo) to zone 1, 3 and 6 mid, a window each, the skyline's share in zone 3, loaded parts by folder
local LABEL = "__LABEL__"
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
if not RunService:IsStudio() then return end
local T0 = os.clock()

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

local dts = {}
local hbFrames = 0
local joinDts = {} -- { at (s since T0), dt } for the first 20 s: the join window splits them at the character's spawn
local hbConn = RunService.RenderStepped:Connect(function(dt)
	table.insert(dts, dt)
	hbFrames += 1
	local at = os.clock() - T0
	if at < 20 then table.insert(joinDts, { at, dt }) end
end) -- as PerfHub: RenderStepped dt

local STATS = { "SceneDrawcallCount", "SceneTriangleCount", "ShadowsDrawcallCount", "UI2DDrawcallCount", "InstanceCount" }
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

local ev = RS:WaitForChild("PerfProbe", 60)
local function send(line) if ev then ev:FireServer(line) end end
local lp = Players.LocalPlayer
local function root()
	local ch = lp.Character or lp.CharacterAdded:Wait()
	return ch:WaitForChild("HumanoidRootPart", 20), ch:FindFirstChildOfClass("Humanoid")
end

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
	local sum, o50, o100 = 0, 0, 0
	for _, d in ipairs(sorted) do sum += d if d > 0.05 then o50 += 1 end if d > 0.1 then o100 += 1 end end
	local function q(p) return sorted[math.clamp(math.ceil(p * n), 1, n)] * 1000 end
	local top = {}
	for i = n, math.max(1, n - 4), -1 do table.insert(top, ("%.0f"):format(sorted[i] * 1000)) end
	return ("frames=%d meanMs=%.2f medMs=%.2f p95Ms=%.2f worstMs=%.1f top5=%s over50=%d over100=%d"):format(n, sum / n * 1000, q(0.5), q(0.95), sorted[n] * 1000, table.concat(top, ","), o50, o100)
end
local function perfLine(nF)
	local list, total = {}, 0
	for label, s in pairs(PERF.acc) do total += s table.insert(list, { label, s }) end
	table.sort(list, function(a, b) return a[2] > b[2] end)
	local out = { ("ctrlMsPerFrame=%.3f"):format(total * 1000 / math.max(nF, 1)) }
	for i, e in ipairs(list) do
		if i > 7 then break end
		table.insert(out, ("%s=%.3f/max%.2f"):format(e[1], e[2] * 1000 / math.max(nF, 1), (PERF.mx[e[1]] or 0) * 1000))
	end
	local bm = PERF.acc["BossMoves:HB"]
	if bm then table.insert(out, ("BossMovesHB=%.3f/max%.2f"):format(bm * 1000 / math.max(nF, 1), (PERF.mx["BossMoves:HB"] or 0) * 1000)) end
	return table.concat(out, ";")
end
local function counts()
	local nParts, tops = 0, {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") then
			nParts += 1
			local top = d
			while top.Parent and top.Parent ~= workspace do top = top.Parent end
			tops[top.Name] = (tops[top.Name] or 0) + 1
		end
	end
	local bits = {}
	for k, v in pairs(tops) do if v >= 40 then table.insert(bits, k .. "=" .. v) end end
	table.sort(bits)
	local zs = {}
	local z = workspace:FindFirstChild("Zones")
	if z then
		for _, zf in ipairs(z:GetChildren()) do
			local c = 0
			for _, d in ipairs(zf:GetDescendants()) do if d:IsA("BasePart") then c += 1 end end
			table.insert(zs, zf.Name .. "=" .. c)
		end
	end
	table.sort(zs)
	return ("wsParts=%d;memTotalMb=%.0f;tops=%s;zones=%s"):format(nParts, Stats:GetTotalMemoryUsageMb(), table.concat(bits, ","), table.concat(zs, ","))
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
local BM = ctl("BossMoves")
local function ambLine()
	if not (Amb and Amb.stats) then return "amb missing" end
	local s = Amb.stats()
	return ("amb on=%s movers=%d near=%d mid=%d far=%d squeeze=%d avgMs=%.3f peakMs=%.3f overDl=%s pollPeakMs=%s pieceMaxMs=%s kind=%s lightsAllowed=%s lightsOn=%d/%d breaks=%d"):format(
		tostring(s.on), s.movers, s.near, s.mid, s.far, s.squeeze, s.avgMs, s.peakMs, tostring(s.overFrames), s.pollPeakMs and ("%.3f"):format(s.pollPeakMs) or "n/a",
		s.pieceMaxMs and ("%.3f"):format(s.pieceMaxMs) or "n/a", tostring(s.pieceMaxKind), tostring(s.lightsAllowed), s.lightsOn, s.lights, s.breaks)
end
local function movesLine()
	if not BM then return "bm missing" end
	local tpl, tplPlaying, rl, rlPlaying = 0, 0, 0, 0
	for _, b in ipairs(CollectionService:GetTagged("HFB_Boss")) do
		if b:IsA("Model") and b:IsDescendantOf(workspace) then
			local zones = workspace:FindFirstChild("Zones")
			if zones and b:IsDescendantOf(zones) then
				tpl += 1
				if BM.isPlaying(b) then tplPlaying += 1 end
			end
		end
	end
	local line = workspace:FindFirstChild("ReviewLine")
	local bosses = line and line:FindFirstChild("Bosses")
	for _, b in ipairs(bosses and bosses:GetChildren() or {}) do
		rl += 1
		if BM.isPlaying(b) then rlPlaying += 1 end
	end
	local r = BM.report()
	return ("moves zoneTemplates=%d playing=%d reviewLine=%d playing=%d animated=%d walkers=%d"):format(tpl, tplPlaying, rl, rlPlaying, r.animated, r.walkers)
end

local function window(name, secs, extra)
	PERF.reset()
	if Amb and Amb._resetPeak then Amb._resetPeak() end
	dts = {}
	hbFrames = 0
	samples = {}
	task.wait(secs)
	local nF = #dts
	send(("WIN %s/%s %s | %s | %s | %s | %s | %s%s"):format(LABEL, name, frameLine(), statLine(), perfLine(nF), ambLine(), movesLine(), counts(), extra and (" | " .. extra) or ""))
end

local cam = workspace.CurrentCamera
local function place(pos, look)
	local r = root()
	if r then r.Anchored = true r.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) end
	task.spawn(pcall, function() lp:RequestStreamAroundAsync(pos, 5) end)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 70
	cam.CFrame = CFrame.lookAt(pos + Vector3.new(0, 8, 0), look)
end
local function hideAll(folders, cls)
	local held = {}
	for _, f in ipairs(folders) do
		for _, d in ipairs(f and f:GetDescendants() or {}) do
			if d:IsA(cls) and d.LocalTransparencyModifier < 1 then table.insert(held, d) d.LocalTransparencyModifier = 1 end
		end
	end
	return held
end
local function showAll(held) for _, d in ipairs(held) do if d.Parent then d.LocalTransparencyModifier = 0 end end end

-- 1. join: from this script's start to T0 + 14 s
send(("START perff %s"):format(LABEL))
PERF.reset()
local r0 = root()
local spawnAt = os.clock() - T0
task.wait(math.max(0, 14 - (os.clock() - T0)))
do
	local nF = #dts
	-- after the character spawned (+1 s for the spawn frame itself): the hitch the player sees once in the world
	local after, sum = {}, 0
	for _, e in ipairs(joinDts) do if e[1] > spawnAt + 1 then table.insert(after, e[2]) sum += e[2] end end
	table.sort(after)
	local n = #after
	local top, o50, o100 = {}, 0, 0
	for i = n, math.max(1, n - 4), -1 do table.insert(top, ("%.0f"):format(after[i] * 1000)) end
	for _, d in ipairs(after) do if d > 0.05 then o50 += 1 end if d > 0.1 then o100 += 1 end end
	local postSpawn = ("postSpawn frames=%d meanMs=%.1f top5=%s over50=%d over100=%d"):format(n, n > 0 and sum / n * 1000 or 0, table.concat(top, ","), o50, o100)
	send(("WIN %s/join %s | %s | %s | %s | %s | spawnAtS=%.1f"):format(LABEL, frameLine(), postSpawn, perfLine(nF), movesLine(), counts(), spawnAt))
end
local JOINONLY = LABEL:find("joinonly") ~= nil -- a short run: the join, then the review line only
local WALKONLY = LABEL:find("walkonly") ~= nil -- a short run: the join, then the walks only (streaming settings)
send("HOOK TutorialStep=0")
workspace:SetAttribute("HFB_FxQuality", 1)
local pets = ctl("Pets")
if pets and pets.seam then pets.seam.setPhone(true) end
if Amb then Amb._override.touch = true Amb._override.quality = 1 end
task.wait(2)

-- 2. hub spots
local ZC = Config.Zones
local G = ZC.gateZ
local spots = {
	{ "hub_gate", Vector3.new(206, 0.5, 222), Vector3.new(206, 12, G(1) + 200) },
	{ "hub_centre", Vector3.new(206, 0.5, 130), Vector3.new(206, 16, 236) },
	{ "plot5", Vector3.new(228, 0.5, 104), Vector3.new(240, 6, 60) },
}
for _, sp in ipairs((JOINONLY or WALKONLY) and {} or spots) do
	local ok, err = pcall(function()
		place(sp[2], sp[3])
		Config.Ambient.LIGHTS_ON_TOUCH = false
		task.wait(3)
		window(sp[1] .. "_off", 6)
		Config.Ambient.LIGHTS_ON_TOUCH = true
		task.wait(1)
		window(sp[1] .. "_on", 6)
		Config.Ambient.LIGHTS_ON_TOUCH = false
		local held = hideAll({ workspace:FindFirstChild("Hub"), workspace:FindFirstChild("Plots") }, "MeshPart")
		task.wait(0.5)
		window(sp[1] .. "_nokit", 4, ("hiddenMeshParts=%d"):format(#held))
		showAll(held)
		local heldSky = hideAll({ workspace:FindFirstChild("Skyline") }, "BasePart")
		task.wait(0.5)
		window(sp[1] .. "_nosky", 4, ("hiddenSkyParts=%d"):format(#heldSky))
		showAll(heldSky)
		-- the hub's own world: zones (seen through the gate), roamers and the skyline hidden
		local heldW = hideAll({ workspace:FindFirstChild("Zones"), workspace:FindFirstChild("HFB_ClientFx"), workspace:FindFirstChild("Skyline") }, "BasePart")
		task.wait(0.5)
		window(sp[1] .. "_hubonly", 4, ("hiddenParts=%d"):format(#heldW))
		showAll(heldW)
	end)
	if not ok then send(("ERR %s %s"):format(sp[1], tostring(err):sub(1, 300))) end
end

-- 3. the review line (Studio only): its cost while a player stands there, then back at the hub centre
if not WALKONLY then
	local ok, err = pcall(function()
		local line = workspace:FindFirstChild("ReviewLine")
		local ls = line and line:FindFirstChild("LineSpawn")
		if not ls then send("ERR line no LineSpawn") return end
		place(ls.Position, ls.Position + Vector3.new(30, 0, 0))
		window("line_arrive", 10)
		window("line_stay", 6)
		place(spots[2][2], spots[2][3])
		task.wait(3)
		window("hub_after_line", 6)
	end)
	if not ok then send(("ERR line %s"):format(tostring(err):sub(1, 300))) end
end

-- 4. the real walk: hub gate -> zone 1, 3, 6 mid, the camera following the character
cam.CameraType = Enum.CameraType.Custom
local r, hum = root()
if r then r.Anchored = false r.CFrame = CFrame.new(206, 3.5, 222) end
local function walkTo(target)
	local t0 = os.clock()
	while r and hum and (r.Position * Vector3.new(1, 0, 1) - target * Vector3.new(1, 0, 1)).Magnitude > 8 and os.clock() - t0 < 45 do
		hum:MoveTo(target)
		task.wait(0.5)
	end
	local walked = os.clock() - t0
	local tp = false
	if r and (r.Position * Vector3.new(1, 0, 1) - target * Vector3.new(1, 0, 1)).Magnitude > 8 then r.CFrame = CFrame.new(target) tp = true end
	return walked, tp
end
if WALKONLY then task.wait(4) window("gate_start", 4) end
for _, z in ipairs(JOINONLY and {} or { 1, 3, 6 }) do
	local ok, err = pcall(function()
		local w, tp = walkTo(Vector3.new(206, 3, G(z) + 100))
		task.wait(2)
		window(("z%d_walked"):format(z), 6, ("walkS=%.1f teleported=%s"):format(w, tostring(tp)))
		if z == 3 then
			local heldSky = hideAll({ workspace:FindFirstChild("Skyline") }, "BasePart")
			task.wait(0.5)
			window("z3_nosky", 4, ("hiddenSkyParts=%d"):format(#heldSky))
			showAll(heldSky)
		end
	end)
	if not ok then send(("ERR z%d %s"):format(z, tostring(err):sub(1, 300))) end
end
if not JOINONLY then task.wait(10) end
send(("STREAM %s/z6_after10s %s"):format(LABEL, counts()))
workspace:SetAttribute("HFB_FxQuality", nil)
if Amb then Amb._override.touch = nil Amb._override.quality = nil end
hbConn:Disconnect()
send("DONE")
