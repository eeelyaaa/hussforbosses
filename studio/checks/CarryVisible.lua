if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Carry seen by other players + name board fit + no carry slowdown (scripter-carry-visible, 2026-12-01; REL-CARRY-12, REL-NB-3,
-- REL-CARRY-13; team/verification/release-carry-visible.md). Edit mode, studio lock held, after a sync, with HFB_SaveOff = true and
-- HFB_AgentGuard armed (the stand-in profile; never the manager's):
--   require(game.ServerStorage.DevSync:Clone()).run("checks/CarryVisible.lua")    installs the client probe and the server probe
--   set Workspace.CarryVisibleRemove = true, run it again                         removes them
-- Then start play, wait about 45 s, read the console for "CARRYVIS" lines (last: "CARRYVIS-DONE"), stop play, remove.
local HttpService = game:GetService("HttpService")
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local function clear()
	local e = RS:FindFirstChild("CarryVisibleProbe") if e then e:Destroy() end
	local a = SPS:FindFirstChild("HFB_CarryVisibleProbe") if a then a:Destroy() end
	local b = SSS:FindFirstChild("HFB_CarryVisibleProbeSrv") if b then b:Destroy() end
end
clear()
if workspace:GetAttribute("CarryVisibleRemove") == true then
	workspace:SetAttribute("CarryVisibleRemove", nil)
	print("CarryVisible: PASS removed (client probe, server probe)")
else
	local ev = Instance.new("RemoteEvent") ev.Name = "CarryVisibleProbe" ev.Parent = RS
	local function src(f)
		local text = HttpService:GetAsync("http://127.0.0.1:34874/studio/checks/" .. f, true)
		return text:sub(text:find("\n", 1, true) + 1)
	end
	local ls = Instance.new("LocalScript") ls.Name = "HFB_CarryVisibleProbe" ls.Source = src("CarryVisible.client.lua") ls.Parent = SPS
	local s = Instance.new("Script") s.Name = "HFB_CarryVisibleProbeSrv" s.Source = src("CarryVisible.server.lua") s.Parent = SSS
	print("CarryVisible: PASS installed (client probe, server probe)")
end
