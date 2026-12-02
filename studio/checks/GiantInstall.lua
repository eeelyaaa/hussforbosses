if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- GiantInstall (scripter A, M7 W1): puts the giant's play-mode check (studio/checks/GiantA.lua) into ServerStorage.TmpChecks next to
-- CheckLib and StandIn, wrapped as `return function(...) <file> end`, as Gate.lua installs the others. EDIT MODE, holding the studio lock,
-- after Gate "install" (which makes TmpChecks with CheckLib and StandIn):
--   require(game.ServerStorage.DevSync:Clone()).run("checks/GiantInstall.lua")
-- Then one play call per phase (a, b, c, d), each in a fresh play session:
--   require(game.ServerStorage.TmpChecks.StandIn)(); require(game.ServerStorage.TmpChecks.GiantA)({ phase = "a" })
-- Gate "cleanup" removes TmpChecks (and this module with it).
local ServerStorage = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")
local BASE = "http://127.0.0.1:34874"
local TMP = ServerStorage:FindFirstChild("TmpChecks")
if not TMP or not TMP:FindFirstChild("CheckLib") or not TMP:FindFirstChild("StandIn") then
	print("FAIL GiantInstall: ServerStorage.TmpChecks with CheckLib and StandIn is missing (run Gate 'install' first)")
else
	for _, name in ipairs({ "GiantA" }) do
		local old = TMP:FindFirstChild(name)
		if old then old:Destroy() end
		local m = Instance.new("ModuleScript")
		m.Name = name
		m.Source = "return function(...)\n" .. HttpService:GetAsync(BASE .. "/studio/checks/" .. name .. ".lua", true) .. "\nend\n"
		m.Parent = TMP
		print("PASS GiantInstall: TmpChecks." .. name)
	end
end
