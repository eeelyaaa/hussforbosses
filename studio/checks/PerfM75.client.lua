if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M75-PERF (performance-optimizer `perf-m75`, 2026-12-03): the CLIENT probe of the M7.5 performance pass. Installed by checks/PerfM75.lua
-- "install" over Perf136's ReplicatedFirst.HFB_PerfProbe (guard line stripped, __LABEL__ = on / off). Same method as M6 PERF-H / PERF-F and
-- M7's PerfGiant (timing wrappers from Perf136, phone profile: FxQuality 1, pets phone, Ambient told touch + quality 5; camera Scriptable
-- at eye height, FieldOfView 70) so the numbers compare. Lines go through PerfProbe to Perf136's listener (key m341).
-- Windows: hub_gate (the M6 / M7 spot); a real walk zone 6 mid -> zone 7 room mid (MoveTo, loaded parts and zone 7's parts each second);
-- gate7_view (eye height 10 studs before gate 7, down the room); z7_room (room mid, stomp pads drawn); stampede_run (the pack, own carry)
-- and stampede_scatter; power_idle / power_10hz (Stat_power written 10 a second by the helper, the boards' Power rows); a microbench of
-- the Power row's text write; the client's Player attribute changes per name in every window; sounds and memory; zone 7 presence on this client.
-- Studio only; never ships.
local LABEL = "__LABEL__"
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local SoundService = game:GetService("SoundService")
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
RunService.RenderStepped:Connect(function(dt) table.insert(dts, dt) end)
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
-- every Player attribute change this client receives, per name
local attrs = {}
local function watchP(pl) pl.AttributeChanged:Connect(function(name) attrs[name] = (attrs[name] or 0) + 1 end) end
for _, pl in ipairs(Players:GetPlayers()) do watchP(pl) end
Players.PlayerAdded:Connect(watchP)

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
	return ("frames=%d meanMs=%.2f medMs=%.2f p95Ms=%.2f worstMs=%.2f"):format(n, sum / n * 1000, q(0.5), q(0.95), sorted[n] * 1000)
end
local function perfLine(nF)
	local list, total = {}, 0
	for label, s in pairs(PERF.acc) do total += s table.insert(list, { label, s }) end
	table.sort(list, function(a, b) return a[2] > b[2] end)
	local out = { ("ctrlMsPerFrame=%.3f"):format(total * 1000 / math.max(nF, 1)) }
	for i, e in ipairs(list) do
		if i > 8 then break end
		table.insert(out, ("%s=%.3f/max%.2f"):format(e[1], e[2] * 1000 / math.max(nF, 1), (PERF.mx[e[1]] or 0) * 1000))
	end
	-- the M7.5 controllers by name even when outside the top 8
	for _, k in ipairs({ "Hazards:RS", "Stampede:RS", "CarryOthers:RS", "BossMoves:HB" }) do
		if PERF.acc[k] then table.insert(out, ("[%s=%.3f/max%.2f]"):format(k, PERF.acc[k] * 1000 / math.max(nF, 1), (PERF.mx[k] or 0) * 1000)) end
	end
	return table.concat(out, ";")
end
local function z7Parts()
	local fw = workspace:FindFirstChild("FlagWorld")
	local z = fw and fw:FindFirstChild("ZONE7")
	if not z then return 0, 0 end
	local n, tpl = 0, 0
	for _, d in ipairs(z:GetDescendants()) do
		if d:IsA("BasePart") then
			n += 1
			if d:FindFirstAncestor("Z7Templates") then tpl += 1 end
		end
	end
	return n, tpl
end
local function z7Creatures()
	local n = 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Model") then
			local c = d:GetAttribute("CreatureId")
			if type(c) == "string" and c:match("^z7_") and not d:FindFirstAncestor("Z7Templates") then n += 1 end
		end
	end
	return n
end
local function counts()
	local nInst, nParts = 0, 0
	for _, d in ipairs(workspace:GetDescendants()) do
		nInst += 1
		if d:IsA("BasePart") then nParts += 1 end
	end
	local zp, zt = z7Parts()
	return ("wsInst=%d;wsParts=%d;z7Parts=%d(templates %d);z7CreaturesOut=%d"):format(nInst, nParts, zp, zt, z7Creatures())
end
local function attrLine(secs)
	local bits = {}
	for k, v in pairs(attrs) do table.insert(bits, ("%s=%d(%.1f/s)"):format(k, v, v / secs)) end
	table.sort(bits)
	return "attrs " .. table.concat(bits, ",")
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

local function window(name, secs, extra)
	PERF.reset()
	dts = {}
	samples = {}
	attrs = {}
	task.wait(secs)
	send(("WIN %s/%s %s | %s | %s | %s | %s%s"):format(LABEL, name, frameLine(), statLine(), perfLine(#dts), counts(), attrLine(secs), extra and (" | " .. extra) or ""))
end

local cam = workspace.CurrentCamera
local G = Config.Zones.gateZ
local X = Config.Zones.LANE.origin.X
local function look(pos, at)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 70
	cam.CFrame = CFrame.lookAt(pos, at)
end
local function place(pos, at, anchored)
	local r = root()
	if r then r.Anchored = anchored ~= false r.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) end
	pcall(function() lp:RequestStreamAroundAsync(pos, 5) end)
	if at then look(pos + Vector3.new(0, 8, 0), at) end
end

task.wait(10)
local FF = RS:FindFirstChild("FeatureFlags")
local fl = {}
for _, f in ipairs({ "ZONE7", "RED_PANDA", "BAG7" }) do table.insert(fl, f .. "=" .. tostring(FF and FF:GetAttribute(f))) end
send(("START m75perf %s flags(client copy) %s gate7Z=%d"):format(LABEL, table.concat(fl, " "), G(7)))
local z7on = FF and FF:GetAttribute("ZONE7") == true
send("HOOK TutorialStep=0")
workspace:SetAttribute("HFB_FxQuality", 1)
local pets = ctl("Pets")
if pets and pets.seam then pets.seam.setPhone(true) end
if Amb then Amb._override.touch = true Amb._override.quality = 5 end
task.wait(3)

-- zone 7 on this client at all (the flag-off rule: nothing)
local function presence()
	local found = {}
	for _, root0 in ipairs({ workspace, RS, game:GetService("ReplicatedFirst"), game:GetService("StarterGui"), game:GetService("Lighting"), lp:FindFirstChild("PlayerGui") }) do
		if root0 then
			for _, d in ipairs(root0:GetDescendants()) do
				local c = d:IsA("Model") and d:GetAttribute("CreatureId")
				if d.Name == "Z7Templates" or d.Name == "Hazard_7" or d.Name == "FlagWorld" or (type(c) == "string" and (c:match("^z7_") or c == "sp_scrap")) then
					table.insert(found, d:GetFullName())
				end
			end
		end
	end
	return #found, table.concat(found, ","):sub(1, 400)
end
local nPres, which = presence()
send(("PRESENCE %s zone7/panda instances on this client=%d %s"):format(LABEL, nPres, which))
local Au = ctl("Audio")
local function audioLine()
	local nS = 0
	for _, d in ipairs(game:GetDescendants()) do if d:IsA("Sound") then nS += 1 end end
	local snap = Au and Au.snapshot and Au.snapshot()
	local nLoad = 0
	if Au and Au.loadReport then for _ in pairs(Au.loadReport) do nLoad += 1 end end
	local m75keys = {}
	for k in pairs(Config.Audio.KEYS_M75 or {}) do
		local okW = Au and Au.isWired and Au.isWired(k)
		table.insert(m75keys, k .. (okW and "+" or "-"))
	end
	table.sort(m75keys)
	return ("AUDIO %s sounds(all on client)=%d made=%s loadReport=%d m75wired %s"):format(LABEL, nS, snap and ("sounds " .. snap.made.sounds .. " parts " .. snap.made.parts) or "?", nLoad, table.concat(m75keys, " "))
end
send(audioLine())

-- 1 hub gate (M6 / M7 spot)
local ok1, e1 = pcall(function()
	place(Vector3.new(X, 0.5, 222), Vector3.new(X, 12, G(1) + 200))
	task.wait(3)
	window("hub_gate", 6)
end)
if not ok1 then send("ERR hub_gate " .. tostring(e1):sub(1, 200)) end

-- 2 real walk zone 6 mid -> zone 7 room mid (or zone 6's end wall when off)
local ok2, e2 = pcall(function()
	local r, h = root()
	local from = Vector3.new(X, 0.5, G(6) + 115)
	place(from, nil, true)
	cam.CameraType = Enum.CameraType.Custom
	task.wait(4)
	r.Anchored = false
	local goal = if z7on then Vector3.new(X, 0.5, G(7) + 115) else Vector3.new(X, 0.5, G(7) - 8)
	local trace = {}
	local t0 = os.clock()
	h:MoveTo(goal)
	local nextMove = os.clock() + 7
	while os.clock() - t0 < 30 do
		task.wait(1)
		if os.clock() > nextMove then h:MoveTo(goal) nextMove = os.clock() + 7 end
		local zp = z7Parts()
		local n = 0
		for _, d in ipairs(workspace:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
		table.insert(trace, ("%.0fs z=%.0f parts=%d z7=%d"):format(os.clock() - t0, r.Position.Z, n, zp))
		if (r.Position - goal).Magnitude < 8 then break end
	end
	send(("WALK %s z6mid->%s ws=%s %.1fs: %s"):format(LABEL, z7on and "z7mid" or "z6end", tostring(h.WalkSpeed), os.clock() - t0, table.concat(trace, "; ")))
	window("after_walk_custom_cam", 5)
end)
if not ok2 then send("ERR walk " .. tostring(e2):sub(1, 200)) end

-- 3 gate 7 view (eye height, 10 studs before the gate, down the room)
local ok3, e3 = pcall(function()
	place(Vector3.new(X, 0.5, G(7) - 10), Vector3.new(X, 8, G(7) + 170))
	task.wait(3)
	window("gate7_view", 6, "z7CreaturesNow=" .. z7Creatures())
end)
if not ok3 then send("ERR gate7 " .. tostring(e3):sub(1, 200)) end

if z7on then
	-- 4 room mid, looking back over the stomp throat to the gate
	local ok4, e4 = pcall(function()
		place(Vector3.new(X, 0.5, G(7) + 100), Vector3.new(X, 6, G(7) + 5))
		task.wait(3)
		window("z7_room_to_throat", 6)
		place(Vector3.new(X, 0.5, G(7) + 15), Vector3.new(X, 6, G(7) + 30))
		task.wait(2)
		window("z7_on_stomp_throat", 6)
	end)
	if not ok4 then send("ERR room " .. tostring(e4):sub(1, 200)) end
	-- 5 the Stampede: own pack while walking in the room, then the scatter
	local ok5, e5 = pcall(function()
		local r, h = root()
		place(Vector3.new(X, 0.5, G(7) + 60), nil, true)
		cam.CameraType = Enum.CameraType.Custom
		task.wait(2)
		r.Anchored = false
		window("stampede_before", 4)
		send("M75 STAMPEDE on")
		task.wait(1)
		task.spawn(function()
			for i = 1, 4 do
				h:MoveTo(Vector3.new(X + (i % 2 == 0 and 20 or -20), 0.5, G(7) + 60 + (i % 2 == 0 and 50 or 0)))
				task.wait(2)
			end
		end)
		local St = ctl("Stampede")
		window("stampede_run", 7)
		local snap = St and St.snapshot and St.snapshot()
		send("M75 STAMPEDE lost")
		window("stampede_scatter", 4)
		send("M75 STAMPEDE off")
		send(("STAMPEDE %s snapshotFn=%s"):format(LABEL, tostring(snap ~= nil)))
	end)
	if not ok5 then send("ERR stampede " .. tostring(e5):sub(1, 200)) end
end

-- 6 the Power row: idle vs Stat_power 10 a second (camera on the own plot's board from the hub)
local ok6, e6 = pcall(function()
	local NB = ctl("NameBoards")
	place(Vector3.new(X, 0.5, 130), Vector3.new(X, 6, 60))
	local boards, mine = {}, nil
	for _ = 1, 24 do -- the plots stream back in after the zone 7 walk
		boards = CollectionService:GetTagged("HFB_NameBoard")
		for _, b in ipairs(boards) do
			local cur = b.Parent
			while cur and cur ~= workspace do
				if cur:GetAttribute("OwnerUserId") == lp.UserId then mine = b end
				cur = cur.Parent
			end
		end
		if mine then break end
		task.wait(0.5)
	end
	if mine then
		local bp = mine.Position
		place(Vector3.new(X, 0.5, 130), bp)
		look(bp + (Vector3.new(X, bp.Y, 130) - bp).Unit * 30 + Vector3.new(0, 2, 0), bp)
	else
		place(Vector3.new(X, 0.5, 130), Vector3.new(X, 6, 60))
	end
	task.wait(3)
	local rows = (mine and NB and NB.powerLabels) and NB.powerLabels(mine) or {}
	window("power_idle", 5, ("boards=%d mine=%s rows=%d text=%s"):format(#boards, tostring(mine ~= nil), #rows, rows[1] and rows[1].Text or "-"))
	send("M75 POWER 10 6")
	window("power_10hz", 6, ("rows=%d text=%s"):format(#rows, rows[1] and rows[1].Text or "-"))
	-- microbench: the work one Power change does on this client per board (the row texts), 500 writes
	if #rows > 0 then
		local t0 = os.clock()
		for i = 1, 500 do
			for _, l in ipairs(rows) do l.Text = tostring(12000 + i) end
		end
		local ms = (os.clock() - t0) * 1000
		task.wait(1)
		send(("POWERBENCH %s 500 changes x %d rows: %.3f ms (%.4f ms per change)"):format(LABEL, #rows, ms, ms / 500))
		NB.apply(mine)
	end
end)
if not ok6 then send("ERR power " .. tostring(e6):sub(1, 200)) end

send("M75 BENCH")
task.wait(1)
send(audioLine())
send(("MEM %s %s"):format(LABEL, memLine()))
workspace:SetAttribute("HFB_FxQuality", nil)
if Amb then Amb._override.touch = nil Amb._override.quality = nil end
cam.CameraType = Enum.CameraType.Custom
send("DONE")
