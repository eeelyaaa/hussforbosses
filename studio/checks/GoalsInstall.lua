if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- GoalsInstall (scripter C, M7 W2): puts the zone goals, Underdog and pet prompt play-mode checks (studio/checks/ZoneGoals.lua, Underdog.lua,
-- PetPrompts.lua) into ServerStorage.TmpChecks next to CheckLib and StandIn, wrapped as `return function(...) <file> end`, as Gate.lua
-- installs the others. EDIT MODE, holding the studio lock, after Gate "install" (which makes TmpChecks with CheckLib and StandIn):
--   require(game.ServerStorage.DevSync:Clone()).run("checks/GoalsInstall.lua")
-- Then one play call per check and phase:
--   require(game.ServerStorage.TmpChecks.StandIn)(); require(game.ServerStorage.TmpChecks.ZoneGoals)({ phase = "a" })
--   require(game.ServerStorage.TmpChecks.StandIn)(); require(game.ServerStorage.TmpChecks.Underdog)({ phase = "a" })
--   require(game.ServerStorage.TmpChecks.StandIn)(); require(game.ServerStorage.TmpChecks.PetPrompts)({ phase = "a" })   (and "b")
-- Gate "cleanup" removes TmpChecks (and these modules with it).
local ServerStorage = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")
local BASE = "http://127.0.0.1:34874"
local TMP = ServerStorage:FindFirstChild("TmpChecks")
if not TMP or not TMP:FindFirstChild("CheckLib") or not TMP:FindFirstChild("StandIn") then
	print("FAIL GoalsInstall: ServerStorage.TmpChecks with CheckLib and StandIn is missing (run Gate 'install' first)")
else
	for _, name in ipairs({ "ZoneGoals", "Underdog", "PetPrompts", "CouldHave" }) do
		local old = TMP:FindFirstChild(name)
		if old then old:Destroy() end
		local m = Instance.new("ModuleScript")
		m.Name = name
		m.Source = "return function(...)\n" .. HttpService:GetAsync(BASE .. "/studio/checks/" .. name .. ".lua", true) .. "\nend\n"
		m.Parent = TMP
		print("PASS GoalsInstall: TmpChecks." .. name)
	end
end
