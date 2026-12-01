if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Boss outline + Power-icon label check (vfx-outline, 2026-12-01; team/verification/release-boss-outline.md). Edit mode, studio lock held,
-- after a sync, with HFB_SaveOff = true and HFB_AgentGuard armed (the stand-in profile; never the manager's):
--   require(game.ServerStorage.DevSync:Clone()).run("checks/BossOutline.lua")          installs the client probe + RemoteEvent + listener
--   set Workspace.HFB_BossOutlineRemove = true, run it again                          removes them
-- Then start play, wait about 70 s, read the console for "BOSSOUTLINE" lines (last: "BOSSOUTLINE-DONE fails=<n>"), stop play, remove.
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local SSS = game:GetService("ServerScriptService")
local function clear()
	local a = SPS:FindFirstChild("HFB_OutlineProbe") if a then a:Destroy() end
	local b = SSS:FindFirstChild("HFB_OutlineProbeSrv") if b then b:Destroy() end
	local c = RS:FindFirstChild("OutlineProbe") if c then c:Destroy() end
end
clear()
if workspace:GetAttribute("HFB_BossOutlineRemove") == true then
	workspace:SetAttribute("HFB_BossOutlineRemove", nil)
	print("BossOutline: PASS removed (probe, RemoteEvent, listener)")
else
	local ev = Instance.new("RemoteEvent") ev.Name = "OutlineProbe" ev.Parent = RS
	local text = HttpService:GetAsync("http://127.0.0.1:34874/studio/checks/BossOutline.client.lua", true)
	local nl = text:find("\n", 1, true)
	local ls = Instance.new("LocalScript") ls.Name = "HFB_OutlineProbe" ls.Source = text:sub(nl + 1) ls.Parent = SPS
	local srv = Instance.new("Script") srv.Name = "HFB_OutlineProbeSrv"
	srv.Source = 'game.ReplicatedStorage:WaitForChild("OutlineProbe").OnServerEvent:Connect(function(_, line) if line == "GRANT" then workspace:SetAttribute("HFB_GrantBoss", "z1_t1") else print("BOSSOUTLINE-SRV " .. tostring(line)) end end)'
	srv.Parent = SSS
	print("BossOutline: PASS installed (client probe, RemoteEvent, server listener)")
end
