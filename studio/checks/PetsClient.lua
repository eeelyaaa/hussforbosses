if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-F9-5 installer for the pet follow probe. Edit mode, holding the studio lock, after a sync of src/ and studio/SetupPets.lua:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/PetsClient.lua")          installs
--   set Workspace attribute HFB_PetsClientRemove = true first, then run it again     removes (also removes the RemoteEvent and the server listener)
-- Installs the client probe (LocalScript HFB_PetsProbe from checks/PetsClient.client.lua), the RemoteEvent PetsProbe and a server listener
-- (Script HFB_PetsProbeSrv). Then start play (start_stop_play), wait ~40 s, read the console for "PETSPROBE" lines (the last is
-- "PETSPROBE-DONE fails=<n>"), stop play, and remove. Never leave the probe in the place.
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local SSS = game:GetService("ServerScriptService")
local function clear()
	local a = SPS:FindFirstChild("HFB_PetsProbe") if a then a:Destroy() end
	local b = SSS:FindFirstChild("HFB_PetsProbeSrv") if b then b:Destroy() end
	local c = RS:FindFirstChild("PetsProbe") if c then c:Destroy() end
end
clear()
if workspace:GetAttribute("HFB_PetsClientRemove") == true then
	workspace:SetAttribute("HFB_PetsClientRemove", nil)
	print("PetsClient: PASS removed (probe, RemoteEvent, listener)")
else
	local ev = Instance.new("RemoteEvent") ev.Name = "PetsProbe" ev.Parent = RS
	local text = HttpService:GetAsync("http://127.0.0.1:34874/studio/checks/PetsClient.client.lua", true)
	local nl = text:find("\n", 1, true)
	local ls = Instance.new("LocalScript") ls.Name = "HFB_PetsProbe" ls.Source = text:sub(nl + 1) ls.Parent = SPS
	local srv = Instance.new("Script") srv.Name = "HFB_PetsProbeSrv"
	srv.Source = 'game.ReplicatedStorage:WaitForChild("PetsProbe").OnServerEvent:Connect(function(_, line) print("PETSPROBE-SRV " .. tostring(line)) end)'
	srv.Parent = SSS
	print("PetsClient: PASS installed (client probe, RemoteEvent, server listener)")
end
