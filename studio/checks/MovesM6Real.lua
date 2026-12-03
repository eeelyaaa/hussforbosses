if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- MovesM6Real installer (M6-MO-1): puts the real-play probe checks/MovesM6Real.client.lua in StarterPlayerScripts (LocalScript HFB_MovesM6Probe), the RemoteEvent
-- MovesM6Probe and a server listener. Edit mode, holding the studio lock, after a sync of src/ and studio/ and after SetupBosses.lua:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/MovesM6Real.lua")          installs
--   set Workspace attribute HFB_MovesM6Remove = true first, then run it again           removes (also the RemoteEvent and the listener)
-- Then start play (start_stop_play), wait about 120 s, read the console for "M6PROBE" lines (the last is "M6PROBE-DONE fails=<n>"), stop play at once, remove.
-- Never leave the probe in the place.
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local SSS = game:GetService("ServerScriptService")
local function clear()
	local a = SPS:FindFirstChild("HFB_MovesM6Probe") if a then a:Destroy() end
	local b = SSS:FindFirstChild("HFB_MovesM6ProbeSrv") if b then b:Destroy() end
	local c = RS:FindFirstChild("MovesM6Probe") if c then c:Destroy() end
end
clear()
if workspace:GetAttribute("HFB_MovesM6Remove") == true then
	workspace:SetAttribute("HFB_MovesM6Remove", nil)
	print("MovesM6Real: PASS removed (probe, RemoteEvent, listener)")
else
	local ev = Instance.new("RemoteEvent") ev.Name = "MovesM6Probe" ev.Parent = RS
	local text = HttpService:GetAsync("http://127.0.0.1:34874/studio/checks/MovesM6Real.client.lua", true)
	local nl = text:find("\n", 1, true)
	-- M6-CR-S2: which batch the probe walks: set ONLY_BATCH here ("A", "B", "B1", "B2", "C", "C1", "C2" or "all"; 20 creatures take about 4 minutes).
	-- (M6-CR-S3: the halves C1 / C2 fit one MCP play call each; the installer is fetched fresh on every run, so edit this line between two installs)
	-- REL75: Workspace attribute MovesM6Batch (cleared here) picks the batch for one install; unset = "C2" as before
	local ONLY_BATCH = workspace:GetAttribute("MovesM6Batch") or "C2"
	workspace:SetAttribute("MovesM6Batch", nil)
	local body = text:sub(nl + 1):gsub('local ONLY = "all"', 'local ONLY = "' .. ONLY_BATCH .. '"', 1)
	local ls = Instance.new("LocalScript") ls.Name = "HFB_MovesM6Probe" ls.Source = body ls.Parent = SPS
	local srv = Instance.new("Script") srv.Name = "HFB_MovesM6ProbeSrv"
	srv.Source = 'game.ReplicatedStorage:WaitForChild("MovesM6Probe").OnServerEvent:Connect(function(_, line) print("M6PROBE " .. tostring(line)) end)'
	srv.Parent = SSS
	print("MovesM6Real: PASS installed (client probe, RemoteEvent, server listener)")
end
