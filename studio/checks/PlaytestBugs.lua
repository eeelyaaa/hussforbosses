if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5 playtest bugs P1, P2, P6 (scripter-p126, 2026-11-28; team/verification/m5-playtest-bugs.md). Edit mode, studio lock, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/PlaytestBugs.lua")          installs
--   then, play: run_script_in_play_mode (start_play, timeout 58) with   return require(game.ServerStorage.HFB_BugRun)()
--   set Workspace attribute HFB_BugProbeRemove = true first, then run it again           removes everything
-- Installs the client probe (LocalScript HFB_BugProbe from checks/PlaytestBugs.client.lua), the RemoteEvent BugProbe and the
-- play-mode runner (ModuleScript ServerStorage.HFB_BugRun from checks/PlaytestBugsRun.lua). Never leave them in the place.
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local SS = game:GetService("ServerStorage")
local function clear()
	for _, pair in ipairs({ { SPS, "HFB_BugProbe" }, { RS, "BugProbe" }, { SS, "HFB_BugRun" } }) do
		local x = pair[1]:FindFirstChild(pair[2])
		if x then
			x:Destroy()
		end
	end
end
clear()
local function body(path)
	local text = HttpService:GetAsync("http://127.0.0.1:34874/studio/checks/" .. path, true)
	local nl = text:find("\n", 1, true)
	return text:sub(nl + 1)
end
if workspace:GetAttribute("HFB_BugProbeRemove") == true then
	workspace:SetAttribute("HFB_BugProbeRemove", nil)
	print("PlaytestBugs: PASS removed (probe, RemoteEvent, runner)")
else
	local ev = Instance.new("RemoteEvent") ev.Name = "BugProbe" ev.Parent = RS
	local ls = Instance.new("LocalScript") ls.Name = "HFB_BugProbe" ls.Source = body("PlaytestBugs.client.lua") ls.Parent = SPS
	local ms = Instance.new("ModuleScript") ms.Name = "HFB_BugRun" ms.Source = body("PlaytestBugsRun.lua") ms.Parent = SS
	print("PlaytestBugs: PASS installed (client probe, RemoteEvent, runner)")
end
