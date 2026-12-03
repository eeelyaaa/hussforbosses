if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Board Power check (gui-m75improve, 2026-12-02; team/verification/m75-board-power.md). Edit mode, studio lock held, after a sync, with
-- HFB_SaveOff = true and HFB_AgentGuard armed (the stand-in profile; never the manager's):
--   require(game.ServerStorage.DevSync:Clone()).run("checks/BoardPower.lua")     installs the client probe and the server probe
--   set Workspace.BoardPowerRemove = true, run it again                          removes them
-- Then start play, wait about 40 s, read the console for "BOARDPOWER" lines (last: "BOARDPOWER-DONE fails=<n>"), stop play, remove.
local HttpService = game:GetService("HttpService")
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local function clear()
	local e = RS:FindFirstChild("BoardPowerProbe") if e then e:Destroy() end
	local a = SPS:FindFirstChild("HFB_BoardPowerProbe") if a then a:Destroy() end
	local b = SSS:FindFirstChild("HFB_BoardPowerProbeSrv") if b then b:Destroy() end
end
clear()
if workspace:GetAttribute("BoardPowerRemove") == true then
	workspace:SetAttribute("BoardPowerRemove", nil)
	print("BoardPower: PASS removed (client probe, server probe)")
else
	local ev = Instance.new("RemoteEvent") ev.Name = "BoardPowerProbe" ev.Parent = RS
	local function src(f)
		local text = HttpService:GetAsync("http://127.0.0.1:34874/studio/checks/" .. f, true)
		return text:sub(text:find("\n", 1, true) + 1)
	end
	local ls = Instance.new("LocalScript") ls.Name = "HFB_BoardPowerProbe" ls.Source = src("BoardPower.client.lua") ls.Parent = SPS
	local s = Instance.new("Script") s.Name = "HFB_BoardPowerProbeSrv" s.Source = src("BoardPower.server.lua") s.Parent = SSS
	print("BoardPower: PASS installed (client probe, server probe)")
end
