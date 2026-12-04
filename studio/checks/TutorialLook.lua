if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- TUT-ZONE1-2 (gui-look, 2026-12-02): the tutorial camera turn (Controllers/TutorialLook) in a REAL play session, read from the CLIENT. Installer for the probe
-- checks/TutorialLook.client.lua. Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/TutorialLook.lua")                   installs (arms HFB_AgentGuard like every checks/ run)
--   set Workspace attribute HFB_TutorialLookRemove = true, run it again                           removes (probe, RemoteEvent, listener)
-- Before play: HFB_SaveOff = true, HFB_TutorialReset = true, HFB_AgentGuard set LAST and read back (test-hooks.md). Lines print as "TLOOK <line>".
-- 2026-12-04 (the turn flipped back on a Follow camera): set HFB_TutorialLookFollow = true before installing to install checks/TutorialLookFollow.client.lua
-- instead, with StarterPlayer.DevComputerCameraMovementMode = Follow for the run (the camera a phone gets by default). The remove run puts UserChoice back
-- (the place's value, read 2026-12-04) and clears HFB_TutorialLookFollow.
local RS = game:GetService("ReplicatedStorage")
local RF = game:GetService("ReplicatedFirst")
local SSS = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")
local function clear()
	local a = RF:FindFirstChild("HFB_TutorialLookProbe") if a then a:Destroy() end
	local b = SSS:FindFirstChild("HFB_TutorialLookSrv") if b then b:Destroy() end
	local c = RS:FindFirstChild("TutorialLookProbe") if c then c:Destroy() end
end
clear()
if workspace:GetAttribute("HFB_TutorialLookRemove") == true then
	workspace:SetAttribute("HFB_TutorialLookRemove", nil)
	local SP = game:GetService("StarterPlayer")
	if workspace:GetAttribute("HFB_TutorialLookFollow") == true or SP.DevComputerCameraMovementMode == Enum.DevComputerCameraMovementMode.Follow then
		SP.DevComputerCameraMovementMode = Enum.DevComputerCameraMovementMode.UserChoice
	end
	workspace:SetAttribute("HFB_TutorialLookFollow", nil)
	print("TutorialLook: PASS removed (probe, RemoteEvent, listener; DevComputerCameraMovementMode " .. tostring(SP.DevComputerCameraMovementMode) .. ")")
else
	local ev = Instance.new("RemoteEvent") ev.Name = "TutorialLookProbe" ev.Parent = RS
	local follow = workspace:GetAttribute("HFB_TutorialLookFollow") == true
	local text = HttpService:GetAsync("http://127.0.0.1:34874/studio/checks/" .. (if follow then "TutorialLookFollow" else "TutorialLook") .. ".client.lua", true)
	if follow then
		game:GetService("StarterPlayer").DevComputerCameraMovementMode = Enum.DevComputerCameraMovementMode.Follow
	end
	local nl = text:find("\n", 1, true)
	local ls = Instance.new("LocalScript") ls.Name = "HFB_TutorialLookProbe" ls.Source = text:sub(nl + 1) ls.Parent = RF
	local srv = Instance.new("Script") srv.Name = "HFB_TutorialLookSrv"
	srv.Source = [[
if not game:GetService("RunService"):IsStudio() then return end
local ALLOW = { SetCash = "number", SetPower = "number", TutorialStep = "number", GrantBoss = "string" }
game.ReplicatedStorage:WaitForChild("TutorialLookProbe").OnServerEvent:Connect(function(plr, line)
	line = string.sub(tostring(line), 1, 1000)
	print("TLOOK " .. line)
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
	print("TutorialLook: PASS installed (" .. (if follow then "FOLLOW-camera probe, DevComputerCameraMovementMode Follow" else "client probe") .. " in ReplicatedFirst, RemoteEvent, server listener)")
end
