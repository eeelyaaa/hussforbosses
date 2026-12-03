if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- StompInstall (M75-HZ, scripter B): puts the play-mode checks StompPlay and Stampede into ServerStorage.TmpChecks (next to CheckLib and
-- StandIn, wrapped `return function(...) <file> end` as Gate.lua does), and the client probe StarterPlayerScripts.HFB_StompProbe with its
-- RemoteEvent ReplicatedStorage.StompProbe. EDIT MODE, holding the studio lock, after Gate "install":
--   require(game.ServerStorage.DevSync:Clone()).run("checks/StompInstall.lua")
-- Remove (the probe and the event; Gate "cleanup" removes TmpChecks): set Workspace.StompInstallRemove = true and run it again.
local ServerStorage = game:GetService("ServerStorage")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local BASE = "http://127.0.0.1:34874"
local function fetch(f) return HttpService:GetAsync(BASE .. "/studio/checks/" .. f, true) end
local function clearProbe()
	local e = RS:FindFirstChild("StompProbe") if e then e:Destroy() end
	local a = SPS:FindFirstChild("HFB_StompProbe") if a then a:Destroy() end
end
clearProbe()
if workspace:GetAttribute("StompInstallRemove") == true then
	workspace:SetAttribute("StompInstallRemove", nil)
	local TMP = ServerStorage:FindFirstChild("TmpChecks")
	for _, n in ipairs({ "StompPlay", "Stampede" }) do
		local m = TMP and TMP:FindFirstChild(n)
		if m then m:Destroy() end
	end
	print("PASS StompInstall: removed (probe, event, TmpChecks.StompPlay / Stampede)")
else
	local TMP = ServerStorage:FindFirstChild("TmpChecks")
	if not TMP or not TMP:FindFirstChild("CheckLib") or not TMP:FindFirstChild("StandIn") then
		print("FAIL StompInstall: ServerStorage.TmpChecks with CheckLib and StandIn is missing (run Gate 'install' first)")
	else
		for _, name in ipairs({ "StompPlay", "Stampede" }) do
			local old = TMP:FindFirstChild(name)
			if old then old:Destroy() end
			local m = Instance.new("ModuleScript")
			m.Name = name
			m.Source = "return function(...)\n" .. fetch(name .. ".lua") .. "\nend\n"
			m.Parent = TMP
			print("PASS StompInstall: TmpChecks." .. name)
		end
		local ev = Instance.new("RemoteEvent") ev.Name = "StompProbe" ev.Parent = RS
		local src = fetch("StompProbe.client.lua")
		local ls = Instance.new("LocalScript") ls.Name = "HFB_StompProbe" ls.Source = src ls.Parent = SPS
		print("PASS StompInstall: client probe HFB_StompProbe + ReplicatedStorage.StompProbe")
	end
end
