if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Name board check (scripter-nameboard, 2026-12-01; team/verification/release-name-board.md). Edit mode, studio lock held, after a sync, with
-- HFB_SaveOff = true and HFB_AgentGuard armed (the stand-in profile; never the manager's):
--   require(game.ServerStorage.DevSync:Clone()).run("checks/NameBoard.lua")     installs the client probe and the server probe
--   set Workspace.NameBoardRemove = true, run it again                          removes them
-- Then start play, wait about 40 s, read the console for "NAMEBOARD" lines (last: "NAMEBOARD-DONE fails=<n>"), stop play, remove.
local HttpService = game:GetService("HttpService")
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local function clear()
	local e = RS:FindFirstChild("NameBoardProbe") if e then e:Destroy() end
	local a = SPS:FindFirstChild("HFB_NameBoardProbe") if a then a:Destroy() end
	local b = SSS:FindFirstChild("HFB_NameBoardProbeSrv") if b then b:Destroy() end
end
clear()
if workspace:GetAttribute("NameBoardRemove") == true then
	workspace:SetAttribute("NameBoardRemove", nil)
	print("NameBoard: PASS removed (client probe, server probe)")
else
	local ev = Instance.new("RemoteEvent") ev.Name = "NameBoardProbe" ev.Parent = RS
	local function src(f)
		local text = HttpService:GetAsync("http://127.0.0.1:34874/studio/checks/" .. f, true)
		return text:sub(text:find("\n", 1, true) + 1)
	end
	local ls = Instance.new("LocalScript") ls.Name = "HFB_NameBoardProbe" ls.Source = src("NameBoard.client.lua") ls.Parent = SPS
	local s = Instance.new("Script") s.Name = "HFB_NameBoardProbeSrv" s.Source = src("NameBoard.server.lua") s.Parent = SSS
	print("NameBoard: PASS installed (client probe, server probe)")
end
