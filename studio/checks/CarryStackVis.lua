if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- CarryStackVis (scripter E, M7 W2): installs the client probe checks/CarryStackVis.client.lua (StarterPlayerScripts.HFB_CarryStackVisProbe)
-- and its RemoteEvent ReplicatedStorage.CarryStackVisProbe. EDIT MODE, studio lock held. Set Workspace.CarryStackVisRemove = true and run
-- again to remove them. The server half is one play call (team/verification/m7-carry-stack.md): it puts 3 on the head (Carry.begin,
-- testLimit 3), sets Workspace.CarryStackVisStep own3 / ownDrop / others / done and prints the probe's STACKVIS lines.
local HttpService = game:GetService("HttpService")
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local RS = game:GetService("ReplicatedStorage")
local function clear()
	local e = RS:FindFirstChild("CarryStackVisProbe") if e then e:Destroy() end
	local a = SPS:FindFirstChild("HFB_CarryStackVisProbe") if a then a:Destroy() end
end
clear()
if workspace:GetAttribute("CarryStackVisRemove") == true then
	workspace:SetAttribute("CarryStackVisRemove", nil)
	print("CarryStackVis: PASS removed (client probe, remote)")
else
	local ev = Instance.new("RemoteEvent") ev.Name = "CarryStackVisProbe" ev.Parent = RS
	local text = HttpService:GetAsync("http://127.0.0.1:34874/studio/checks/CarryStackVis.client.lua", true)
	local ls = Instance.new("LocalScript") ls.Name = "HFB_CarryStackVisProbe" ls.Source = text:sub(text:find("\n", 1, true) + 1) ls.Parent = SPS
	print("CarryStackVis: PASS installed (client probe, remote)")
end
