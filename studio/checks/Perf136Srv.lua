if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-41 (performance-optimizer, 2026-11-28): the server half of the performance measurement. Installed by
-- studio/checks/Perf136.lua into ServerScriptService as the Script HFB_PerfSrv (guard line stripped), removed by it.
-- Every 10 s: Heartbeat frames and dt, the wrapped Systems' ms per frame (_G.HFB_PERF, patched in by Perf136.lua),
-- bytes sent per remote (Net.fire / fireAll / fireNear wrapped here; wire size by Systems/Roam's estimate) and
-- Roam.stats. Once: Roam.simulate(120) (the roam server's own cost on a private copy). The client's lines
-- (RemoteEvent PerfProbe) and these go to the Studio DataStore HFB_Perf_Studio, key m341 (read and deleted from edit).
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local DSS = game:GetService("DataStoreService")
local SSS = game:GetService("ServerScriptService")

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

local store = DSS:GetDataStore("HFB_Perf_Studio")
local lines = {}
local function add(s) table.insert(lines, s) print("PERF " .. s) end
local dirty = true
local function save()
	if not dirty then return end
	dirty = false
	local ok, err = pcall(function() store:SetAsync("m341", lines) end)
	if not ok then warn("PERF save failed " .. tostring(err)) end
end

local ev = Instance.new("RemoteEvent")
ev.Name = "PerfProbe"
ev.Parent = RS
ev.OnServerEvent:Connect(function(player, line)
	if type(line) ~= "string" then return end
	add("C " .. line:sub(1, 3500))
	dirty = true
	if line == "FORCE z1" then
		task.spawn(function()
			for i, cid in ipairs({ "z5_t5", "z6_t6" }) do -- M5 G1 (M5-Z-2 patch 2): zone 1 has 2 rolling roamers now (z1_roam1..2)
				workspace:SetAttribute("HFB_ForceRoam", ("z1_roam%d=%s"):format(i, cid))
				task.wait(0.6)
			end
		end)
	elseif line == "DONE" then
		save()
	elseif line:sub(1, 5) == "HOOK " then
		-- M5 G3 (PERF-1, checks/PerfZones.client.lua): the client asks for a server hook; only these, Studio only
		local k, v = line:match("^HOOK (%w+)=(.*)$")
		local ALLOW = { TutorialStep = "number", ForceRoam = "string" }
		if k and ALLOW[k] and RunService:IsStudio() then
			workspace:SetAttribute("HFB_" .. k, if ALLOW[k] == "number" then tonumber(v) else v)
		end
	end
end)

-- bytes per remote
local Shared = RS:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local Systems = SSS:WaitForChild("Systems")
local Roam = require(Systems:WaitForChild("Roam"))
local wire = Roam.wireBytes
local sent = {}
local function account(key, payload, recipients)
	local b = (wire and wire(payload) or 0) + #key + 8
	local s = sent[key] or { n = 0, b = 0, rb = 0 }
	s.n += 1
	s.b += b
	s.rb += b * recipients
	sent[key] = s
end
local fire0, fireAll0, fireNear0 = Net.fire, Net.fireAll, Net.fireNear
Net.fire = function(f, n, player, payload) account(f .. "." .. n, payload, 1) return fire0(f, n, player, payload) end
Net.fireAll = function(f, n, payload) account(f .. "." .. n, payload, #Players:GetPlayers()) return fireAll0(f, n, payload) end
if fireNear0 then
	Net.fireNear = function(f, n, pos, radius, except, payload) account(f .. "." .. n .. "(near)", payload, 1) return fireNear0(f, n, pos, radius, except, payload) end
end

local frames, sumDt, maxDt = 0, 0, 0
RunService.Heartbeat:Connect(function(dt) frames += 1 sumDt += dt if dt > maxDt then maxDt = dt end end)

local t0 = os.clock()
local lastRoamBytes, lastRoamSends = Roam.stats.bytes, Roam.stats.sends
task.spawn(function()
	task.wait(20)
	local ok, rep = pcall(Roam.simulate, 120, { seed = 41 })
	if ok and type(rep) == "table" then
		add(("SIM roam simulate 120 s: ms=%s sends=%s entries=%s bytes=%s maxSendBytes=%s holds=%s"):format(
			tostring(rep.ms), tostring(rep.sends), tostring(rep.entries), tostring(rep.bytes), tostring(rep.maxSendBytes), tostring(rep.holds)))
	else
		add("SIM failed " .. tostring(rep))
	end
	dirty = true
end)
while true do
	PERF.reset()
	sent = {}
	frames, sumDt, maxDt = 0, 0, 0
	task.wait(10)
	local nF = frames
	local list, total = {}, 0
	for label, s in pairs(PERF.acc) do total += s table.insert(list, { label, s }) end
	table.sort(list, function(a, b) return a[2] > b[2] end)
	local sys = {}
	for i, e in ipairs(list) do if i <= 10 then table.insert(sys, ("%s=%.3f/max%.2f"):format(e[1], e[2] * 1000 / math.max(nF, 1), (PERF.mx[e[1]] or 0) * 1000)) end end
	local net, netTotal = {}, 0
	for k, s in pairs(sent) do netTotal += s.rb table.insert(net, { k, s }) end
	table.sort(net, function(a, b) return a[2].rb > b[2].rb end)
	local netBits = {}
	for i, e in ipairs(net) do if i <= 12 then table.insert(netBits, ("%s=%dmsg/%dB"):format(e[1], e[2].n, e[2].rb)) end end
	local rb, rsn = Roam.stats.bytes - lastRoamBytes, Roam.stats.sends - lastRoamSends
	lastRoamBytes, lastRoamSends = Roam.stats.bytes, Roam.stats.sends
	add(("SRV t=%d players=%d hbFrames=%d meanDtMs=%.2f maxDtMs=%.1f sysTotalMsPerFrame=%.3f | %s | net10s total=%dB (%.0f B/s) %s | roamStats sends=%d bytes=%d (%.0f B/s per player) roamers=%d"):format(
		os.clock() - t0, #Players:GetPlayers(), nF, sumDt / math.max(nF, 1) * 1000, maxDt * 1000, total * 1000 / math.max(nF, 1),
		table.concat(sys, ";"), netTotal, netTotal / 10, table.concat(netBits, ";"), rsn, rb, rb / 10, #Roam.list()))
	dirty = true
	save()
end

-- M4 integration (scripter-integ2, 2026-11-28): a Titan up in zone 1 for the whole session (the banner shows, its full aura is in the
-- zone windows). The hooks are cleared by Perf136 "remove" / the gate cleanup.
task.delay(8, function()
	workspace:SetAttribute("HFB_EventTimes", "titanLife=900,titanLeaving=30")
	workspace:SetAttribute("HFB_EventStart", "titan,zone=1,now=1")
	print("[HFB][perf] Titan forced in zone 1 for the perf run")
end)
