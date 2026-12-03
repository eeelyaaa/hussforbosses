if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M75-PERF (performance-optimizer `perf-m75`, 2026-12-03): the server helper of the M7.5 performance pass. Installed by checks/PerfM75.lua
-- ("install") as ServerScriptService.HFB_PerfM75Srv beside Perf136's listener, removed by its "remove". Studio only; never ships.
-- It answers the client probe's "M75 ..." lines on Perf136's PerfProbe RemoteEvent:
--   M75 STAMPEDE on|lost|off  writes the two attributes the server's Carry writes (Stampede, StampedeLostAt) on the asking player, so the
--                             client's pack, lines and scatter draw (the carry itself is not needed by Controllers/Stampede)
--   M75 POWER <hz> <secs>     writes Stat_power on the asking player <hz> times a second for <secs> (then the old value): the board's Power row
--   M75 BENCH                 times RedPanda.tick (400 calls), counts the roamers per zone, reads the flags
-- and it counts EVERY Player attribute write the server makes (AttributeChanged on the server) per name per 10 s window.
-- Lines go to the Studio DataStore HFB_Perf_Studio, key m75srv (read by PerfM75 "read").
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local DSS = game:GetService("DataStoreService")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end

local store = DSS:GetDataStore("HFB_Perf_Studio")
local lines = {}
local function add(s)
	table.insert(lines, s)
	print("PERFM75 " .. s)
	task.spawn(function() pcall(function() store:SetAsync("m75srv", lines) end) end)
end

local Config = require(RS.Shared.Config)
local Systems = SSS:WaitForChild("Systems")
local function sys(name) local ok, m = pcall(require, Systems:WaitForChild(name, 10)) return ok and m or nil end
local Roam, RedPanda, Zones = sys("Roam"), sys("RedPanda"), sys("Zones")

-- attribute writes per name
local counts = {}
local function watch(pl)
	pl.AttributeChanged:Connect(function(name)
		counts[name] = (counts[name] or 0) + 1
	end)
end
for _, pl in ipairs(Players:GetPlayers()) do watch(pl) end
Players.PlayerAdded:Connect(watch)

local flags = {}
for _, f in ipairs({ "ZONE7", "RED_PANDA", "BAG7" }) do table.insert(flags, f .. "=" .. tostring(Config.Features.on(f))) end
add("START flags " .. table.concat(flags, " ") .. " hooks " .. tostring(workspace:GetAttribute("HFB_SaveOff")) .. "/" .. tostring(workspace:GetAttribute("HFB_AgentGuard")))

local ev = RS:WaitForChild("PerfProbe", 60)
if ev then
	ev.OnServerEvent:Connect(function(player, line)
		if type(line) ~= "string" or line:sub(1, 4) ~= "M75 " then return end
		local cmd, a, b = line:match("^M75 (%u+)%s*(%S*)%s*(%S*)")
		if cmd == "STAMPEDE" then
			if a == "on" then
				player:SetAttribute("StampedeLostAt", nil)
				player:SetAttribute("Stampede", true)
			elseif a == "lost" then
				player:SetAttribute("StampedeLostAt", Zones and Zones.now() or workspace:GetServerTimeNow())
				player:SetAttribute("Stampede", nil)
			else
				player:SetAttribute("Stampede", nil)
				player:SetAttribute("StampedeLostAt", nil)
			end
			add(("STAMPEDE %s for %d"):format(a, player.UserId))
		elseif cmd == "POWER" then
			local hz, secs = tonumber(a) or 10, tonumber(b) or 6
			task.spawn(function()
				local old = player:GetAttribute("Stat_power")
				local base = (typeof(old) == "number" and old or 0)
				local n = 0
				local t0 = os.clock()
				while os.clock() - t0 < secs do
					n += 1
					player:SetAttribute("Stat_power", base + n * 137)
					task.wait(1 / hz)
				end
				player:SetAttribute("Stat_power", old)
				add(("POWER wrote Stat_power %d times in %.1f s"):format(n, os.clock() - t0))
			end)
		elseif cmd == "BENCH" then
			local out = {}
			if RedPanda then
				local t0 = os.clock()
				for _ = 1, 400 do RedPanda.tick() end
				table.insert(out, ("RedPanda.tick x400 %.3f ms (%.4f ms each; enabled=%s running=%s players=%d)"):format(
					(os.clock() - t0) * 1000, (os.clock() - t0) * 1000 / 400, tostring(RedPanda.enabled()), tostring(RedPanda.running()), #Players:GetPlayers()))
			end
			if Roam then
				local per = {}
				for _, id in ipairs(Roam.list()) do
					local z = id:match("^z(%d+)_") or "?"
					per[z] = (per[z] or 0) + 1
				end
				local bits = {}
				for z, n in pairs(per) do table.insert(bits, "z" .. z .. "=" .. n) end
				table.sort(bits)
				table.insert(out, ("roamers %d: %s"):format(#Roam.list(), table.concat(bits, ",")))
			end
			add("BENCH " .. table.concat(out, " | "))
		end
	end)
end

while true do
	counts = {}
	task.wait(10)
	local bits = {}
	for k, v in pairs(counts) do table.insert(bits, ("%s=%d"):format(k, v)) end
	table.sort(bits)
	add(("ATTR10s players=%d %s"):format(#Players:GetPlayers(), table.concat(bits, ",")))
end
