if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- TUT-ZONE1 (gui-designer gui-tut5, 2026-12-01): the tutorial's ground trail in a REAL play session, read from the CLIENT. Installer for the probe
-- checks/TutorialTrail.client.lua. Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/TutorialTrail.lua")                   installs (arms HFB_AgentGuard like every checks/ run)
--   set Workspace attribute HFB_TutorialTrailRemove = true, run it again                           removes (probe, RemoteEvent, listener)
-- Before play: HFB_SaveOff = true, HFB_TutorialReset = true, HFB_AgentGuard set LAST and read back (test-hooks.md). Lines print as "TTRAIL <line>".
local RS = game:GetService("ReplicatedStorage")
local RF = game:GetService("ReplicatedFirst")
local SSS = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")
local function clear()
	local a = RF:FindFirstChild("HFB_TutorialTrailProbe") if a then a:Destroy() end
	local b = SSS:FindFirstChild("HFB_TutorialTrailSrv") if b then b:Destroy() end
	local c = RS:FindFirstChild("TutorialTrailProbe") if c then c:Destroy() end
end
clear()
if workspace:GetAttribute("HFB_TutorialTrailRemove") == true then
	workspace:SetAttribute("HFB_TutorialTrailRemove", nil)
	print("TutorialTrail: PASS removed (probe, RemoteEvent, listener)")
else
	local ev = Instance.new("RemoteEvent") ev.Name = "TutorialTrailProbe" ev.Parent = RS
	local text = HttpService:GetAsync("http://127.0.0.1:34874/studio/checks/TutorialTrail.client.lua", true)
	local nl = text:find("\n", 1, true)
	local ls = Instance.new("LocalScript") ls.Name = "HFB_TutorialTrailProbe" ls.Source = text:sub(nl + 1) ls.Parent = RF
	local srv = Instance.new("Script") srv.Name = "HFB_TutorialTrailSrv"
	srv.Source = [[
if not game:GetService("RunService"):IsStudio() then return end
local ALLOW = { SetCash = "number", SetPower = "number", TutorialStep = "number", GrantBoss = "string" }
game.ReplicatedStorage:WaitForChild("TutorialTrailProbe").OnServerEvent:Connect(function(plr, line)
	line = string.sub(tostring(line), 1, 1000)
	print("TTRAIL " .. line)
	local hook, val = string.match(line, "^CMD (%w+)=(.+)$")
	if hook and ALLOW[hook] == "number" and tonumber(val) then
		workspace:SetAttribute("HFB_" .. hook, tonumber(val))
	elseif hook and ALLOW[hook] == "string" then
		workspace:SetAttribute("HFB_" .. hook, val)
	end
	local tp = string.match(line, "^TELEPORT (.+)$")
	if tp then
		local x, y, z = string.match(tp, "^(%-?[%d%.]+),(%-?[%d%.]+),(%-?[%d%.]+)$")
		local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if hrp and x then hrp.CFrame = CFrame.new(tonumber(x), tonumber(y), tonumber(z)) end
	end
end)]]
	srv.Parent = SSS
	print("TutorialTrail: PASS installed (client probe in ReplicatedFirst, RemoteEvent, server listener)")
end
