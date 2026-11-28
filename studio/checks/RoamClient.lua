if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-F5-3 installer for the roam client probe. Edit mode, holding the studio lock, after a sync of src/ (and studio/):
--   require(game.ServerStorage.DevSync:Clone()).run("checks/RoamClient.lua")          installs
--   set Workspace attribute HFB_RoamClientRemove = true first, then run it again       removes (also the RemoteEvent and the server listener)
-- Installs the client probe (LocalScript HFB_RoamProbe from checks/RoamClient.client.lua), the RemoteEvent RoamProbe and a server
-- listener (Script HFB_RoamProbeSrv). Then start play (start_stop_play), wait about 55 s, read the console for "ROAMPROBE" lines (the
-- last is "ROAMPROBE-DONE fails=<n>"), stop play at once, clear HFB_ attributes and remove. Never leave the probe in the place.
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local SSS = game:GetService("ServerScriptService")
local function clear()
	local a = SPS:FindFirstChild("HFB_RoamProbe") if a then a:Destroy() end
	local b = SSS:FindFirstChild("HFB_RoamProbeSrv") if b then b:Destroy() end
	local c = RS:FindFirstChild("RoamProbe") if c then c:Destroy() end
end
clear()
if workspace:GetAttribute("HFB_RoamClientRemove") == true then
	workspace:SetAttribute("HFB_RoamClientRemove", nil)
	print("RoamClient: PASS removed (probe, RemoteEvent, listener)")
else
	local ev = Instance.new("RemoteEvent") ev.Name = "RoamProbe" ev.Parent = RS
	local text = HttpService:GetAsync("http://127.0.0.1:34874/studio/checks/RoamClient.client.lua", true)
	local nl = text:find("\n", 1, true)
	local ls = Instance.new("LocalScript") ls.Name = "HFB_RoamProbe" ls.Source = text:sub(nl + 1) ls.Parent = SPS
	local srv = Instance.new("Script") srv.Name = "HFB_RoamProbeSrv"
	srv.Source = 'game.ReplicatedStorage:WaitForChild("RoamProbe").OnServerEvent:Connect(function(_, line) print("ROAMPROBE-SRV " .. tostring(line)) end)'
	srv.Parent = SSS
	print("RoamClient: PASS installed (client probe, RemoteEvent, server listener)")
end
