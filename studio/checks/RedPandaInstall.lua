if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- RedPandaInstall (M75-PANDA, scripter C, 2026-12-02): puts the play-mode checks RedPanda, Rotation, AutoCollect and FlagsOffM7 (studio/checks/)
-- into ServerStorage.TmpChecks next to CheckLib and StandIn (wrapped `return function(...) <file> end`, as Gate.lua does), and the
-- client half of FlagsOffM7 as StarterPlayerScripts.HFB_LiveSafetyProbe (its guard line stripped: a client may run before the attribute
-- replicates). EDIT MODE, holding the studio lock, after Gate "install":
--   require(game.ServerStorage.DevSync:Clone()).run("checks/RedPandaInstall.lua")
-- Then one fresh play session per call:
--   require(game.ServerStorage.TmpChecks.StandIn)(); require(game.ServerStorage.TmpChecks.RedPanda)({ phase = "a" })   (b, c; "off" with
--   the Live flag set, in the FlagsOffM7 session)
-- Remove the probe (Gate "cleanup" removes TmpChecks): set Workspace.RedPandaInstallRemove = true and run it again.
local ServerStorage = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local BASE = "http://127.0.0.1:34874"
local function fetch(f) return HttpService:GetAsync(BASE .. "/studio/checks/" .. f, true) end
local PROBE = "HFB_LiveSafetyProbe"
local function clearProbe() local a = SPS:FindFirstChild(PROBE) if a then a:Destroy() end end

if workspace:GetAttribute("RedPandaInstallRemove") == true then
	workspace:SetAttribute("RedPandaInstallRemove", nil)
	clearProbe()
	print("PASS RedPandaInstall: removed the client probe " .. PROBE)
else
	local TMP = ServerStorage:FindFirstChild("TmpChecks")
	if not TMP or not TMP:FindFirstChild("CheckLib") or not TMP:FindFirstChild("StandIn") then
		print("FAIL RedPandaInstall: ServerStorage.TmpChecks with CheckLib and StandIn is missing (run Gate 'install' first)")
	else
		for _, name in ipairs({ "RedPanda", "Rotation", "AutoCollect", "FlagsOffM7" }) do
			local old = TMP:FindFirstChild(name)
			if old then old:Destroy() end
			local m = Instance.new("ModuleScript")
			m.Name = name
			m.Source = "return function(...)\n" .. fetch(name .. ".lua") .. "\nend\n"
			m.Parent = TMP
			print("PASS RedPandaInstall: TmpChecks." .. name)
		end
		clearProbe()
		local src = fetch("LiveSafetyProbe.client.lua")
		local nl = string.find(src, "\n", 1, true)
		local ls = Instance.new("LocalScript")
		ls.Name = PROBE
		ls.Source = if nl then string.sub(src, nl + 1) else src
		ls.Parent = SPS
		print("PASS RedPandaInstall: client probe " .. PROBE .. " (remove it after the FlagsOffM7 run)")
	end
end
