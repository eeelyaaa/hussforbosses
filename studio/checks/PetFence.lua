if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Installer for the parked-pets-on-the-fence probe (release-pets-on-fence). Edit mode, holding the studio lock, after a sync of src/:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/PetFence.lua")          installs
--   set Workspace attribute HFB_PetFenceRemove = true first, then run it again       removes
-- Installs LocalScript HFB_PetFenceProbe (from checks/PetFence.client.lua), the RemoteEvent PetFenceProbe and a server listener. Set HFB_SaveOff = true
-- and arm HFB_AgentGuard before play (the stand-in profile; nothing real is read or written). Then start play, wait ~60 s, read the console for
-- "PETFENCE" lines (the last is "PETFENCE-DONE fails=<n>"), stop play, and remove. Never leave the probe in the place.
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local SSS = game:GetService("ServerScriptService")
local function clear()
	local a = SPS:FindFirstChild("HFB_PetFenceProbe") if a then a:Destroy() end
	local b = SSS:FindFirstChild("HFB_PetFenceProbeSrv") if b then b:Destroy() end
	local c = RS:FindFirstChild("PetFenceProbe") if c then c:Destroy() end
end
clear()
if workspace:GetAttribute("HFB_PetFenceRemove") == true then
	workspace:SetAttribute("HFB_PetFenceRemove", nil)
	print("PetFence: PASS removed (probe, RemoteEvent, listener)")
else
	local ev = Instance.new("RemoteEvent") ev.Name = "PetFenceProbe" ev.Parent = RS
	local text = HttpService:GetAsync("http://127.0.0.1:34874/studio/checks/PetFence.client.lua", true)
	local nl = text:find("\n", 1, true)
	local ls = Instance.new("LocalScript") ls.Name = "HFB_PetFenceProbe" ls.Source = text:sub(nl + 1) ls.Parent = SPS
	local srv = Instance.new("Script") srv.Name = "HFB_PetFenceProbeSrv"
	srv.Source = 'game.ReplicatedStorage:WaitForChild("PetFenceProbe").OnServerEvent:Connect(function(_, line) print("PETFENCE-SRV " .. tostring(line)) end)'
	srv.Parent = SSS
	print("PetFence: PASS installed (client probe, RemoteEvent, server listener)")
end
