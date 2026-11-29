if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5 W1-FIX installer for the play-session probe (checks/W1Probe.client.lua). Edit mode, holding the studio lock, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/W1Probe.lua")          installs
--   set Workspace attribute HFB_W1ProbeRemove = true first, then run it again       removes (probe, RemoteEvent, listener)
-- Before play set HFB_SaveOff = true (the stand-in norm: the manager's profile is never loaded). Start play, wait about 30 s, read
-- "W1PROBE" lines (the last is "W1PROBE DONE fails=<n>"), stop play, clear HFB_ attributes and remove. Never leave it in the place.
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local SSS = game:GetService("ServerScriptService")
local function clear()
	local a = SPS:FindFirstChild("HFB_W1Probe") if a then a:Destroy() end
	local b = SSS:FindFirstChild("HFB_W1ProbeSrv") if b then b:Destroy() end
	local c = RS:FindFirstChild("W1Probe") if c then c:Destroy() end
end
clear()
if workspace:GetAttribute("HFB_W1ProbeRemove") == true then
	workspace:SetAttribute("HFB_W1ProbeRemove", nil)
	print("W1Probe: PASS removed (probe, RemoteEvent, listener)")
else
	local ev = Instance.new("RemoteEvent") ev.Name = "W1Probe" ev.Parent = RS
	local text = HttpService:GetAsync("http://127.0.0.1:34874/studio/checks/W1Probe.client.lua", true)
	local nl = text:find("\n", 1, true)
	local ls = Instance.new("LocalScript") ls.Name = "HFB_W1Probe" ls.Source = text:sub(nl + 1) ls.Parent = SPS
	local srv = Instance.new("Script") srv.Name = "HFB_W1ProbeSrv"
	srv.Source = 'game.ReplicatedStorage:WaitForChild("W1Probe").OnServerEvent:Connect(function(_, line) print("W1PROBE-SRV " .. tostring(line)) end)'
	srv.Parent = SSS
	print("W1Probe: PASS installed (client probe, RemoteEvent, server listener)")
end
