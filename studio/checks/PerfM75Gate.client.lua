if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- PerfM75Gate (scripter `scripter-m75gate`, 2026-12-03): the before / after probe of M75-PERF Finding 1 (the first-sight stall of a
-- creature whose moves are not built yet). CLIENT, installed (guard line stripped) as StarterPlayerScripts.HFB_PerfGateProbe by the
-- caller's run_code, AFTER Perf136 "install" has patched the timing wrappers into the synced scripts (its own probe and listener are
-- deleted at once: only the wrappers are used). Lines go to ReplicatedStorage.HFB_PerfGateEv (made by the play script), which prints them.
-- Windows (each resets the wrappers' max):
--   z6_mid    teleport to zone 6's room mid (the Kraken z6_t2's zone), camera down the room, 8 s
--   z7_throat teleport to the stomp throat (gate 7 + 15), camera down the room (the audit's 328 ms spot), 10 s
--   z7_room   room mid, 6 s
-- Each line: the longest single call of BossVisuals:RS, BossMoves:HB, the three worst labels, the worst frame, the z7 roamers drawn, and
-- Moves.warmStats (the warm's longest chunk between yields, when the code has it). Studio only; never ships.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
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
local ev = RS:WaitForChild("HFB_PerfGateEv", 60)
local function send(s) if ev then ev:FireServer(s) end end
local lp = Players.LocalPlayer
local Config = require(RS.Shared.Config)
local Moves = require(RS.Shared.Moves)
local G = Config.Zones.gateZ
local X = Config.Zones.LANE.origin.X
local cam = workspace.CurrentCamera
local dts = {}
RunService.RenderStepped:Connect(function(dt) table.insert(dts, dt) end)

local function root()
	local ch = lp.Character or lp.CharacterAdded:Wait()
	return ch:WaitForChild("HumanoidRootPart", 20)
end
local function place(pos, at)
	local r = root()
	if r then r.Anchored = true r.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) end
	pcall(function() lp:RequestStreamAroundAsync(pos, 5) end)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 70
	cam.CFrame = CFrame.lookAt(pos + Vector3.new(0, 8, 0), at)
end
local function drawn(prefix)
	local n, ids = 0, {}
	local fx = workspace:FindFirstChild("HFB_ClientFx")
	for _, d in ipairs((fx or workspace):GetDescendants()) do
		if d:IsA("Model") then
			local c = d:GetAttribute("CreatureId")
			if type(c) == "string" and c:sub(1, #prefix) == prefix and not d:FindFirstAncestor("Z7Templates") then
				n += 1
				ids[c] = true
			end
		end
	end
	local l = {}
	for c in pairs(ids) do table.insert(l, c) end
	table.sort(l)
	return n, table.concat(l, ",")
end
local function warmLine(prefix)
	if type(Moves.warmStats) ~= "table" then return "warmStats=none(old code)" end
	local l, worst = {}, 0
	for pk, s in pairs(Moves.warmStats) do
		if pk:find(prefix, 1, true) then
			table.insert(l, ("%s max%.1f tot%.0f y%d"):format(pk, s.maxMs, s.totalMs, s.yields))
			worst = math.max(worst, s.maxMs)
		end
	end
	table.sort(l)
	return ("warmWorstChunkMs=%.1f [%s]"):format(worst, table.concat(l, "; "))
end
local function window(name, secs, prefix)
	PERF.reset()
	dts = {}
	task.wait(secs)
	local list = {}
	for label, v in pairs(PERF.mx) do table.insert(list, { label, v }) end
	table.sort(list, function(a, b) return a[2] > b[2] end)
	local top = {}
	for i = 1, math.min(3, #list) do table.insert(top, ("%s=%.1f"):format(list[i][1], list[i][2] * 1000)) end
	local worstF = 0
	for _, d in ipairs(dts) do worstF = math.max(worstF, d) end
	local n, ids = drawn(prefix)
	send(("PERFGATE %s BossVisuals:RS max=%.1fms BossMoves:HB max=%.1fms top3 %s | worstFrame=%.1fms frames=%d | drawn %s*=%d (%s) | %s"):format(
		name, (PERF.mx["BossVisuals:RS"] or 0) * 1000, (PERF.mx["BossMoves:HB"] or 0) * 1000, table.concat(top, " "), worstF * 1000, #dts,
		prefix, n, ids, warmLine(prefix)))
end

task.wait(8)
local FF = RS:FindFirstChild("FeatureFlags")
send(("PERFGATE START wrappers=%s ZONE7(client)=%s gate6=%d gate7=%d"):format(tostring(next(PERF.n) ~= nil), tostring(FF and FF:GetAttribute("ZONE7")), G(6), G(7)))
local ok, err = pcall(function()
	place(Vector3.new(X, 0.5, G(6) + 85), Vector3.new(X, 6, G(6) + 170))
	window("z6_mid", 8, "z6_")
	place(Vector3.new(X, 0.5, G(7) + 15), Vector3.new(X, 6, G(7) + 120))
	window("z7_throat", 10, "z7_")
	place(Vector3.new(X, 0.5, G(7) + 100), Vector3.new(X, 6, G(7) + 5))
	window("z7_room", 6, "z7_")
end)
if not ok then send("PERFGATE ERR " .. tostring(err):sub(1, 200)) end
cam.CameraType = Enum.CameraType.Custom
send("PERFGATE DONE")
