if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- W2DInstall (scripter D, M7 W2): puts the play-mode checks Accept7, Rotation and FlagWorld (studio/checks/) into ServerStorage.TmpChecks next to
-- CheckLib and StandIn, wrapped as `return function(...) <file> end`, as Gate.lua installs the others. EDIT MODE, holding the studio lock,
-- after Gate "install" (which makes TmpChecks with CheckLib and StandIn):
--   require(game.ServerStorage.DevSync:Clone()).run("checks/W2DInstall.lua")
-- Then one play call per check, each in a fresh play session:
--   require(game.ServerStorage.TmpChecks.StandIn)(); require(game.ServerStorage.TmpChecks.Rotation)({ phase = "a" })  (Accept7: { phase = "play" })
-- Gate "cleanup" removes TmpChecks (and this module with it).
local ServerStorage = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")
local BASE = "http://127.0.0.1:34874"
local TMP = ServerStorage:FindFirstChild("TmpChecks")
if not TMP or not TMP:FindFirstChild("CheckLib") or not TMP:FindFirstChild("StandIn") then
	print("FAIL W2DInstall: ServerStorage.TmpChecks with CheckLib and StandIn is missing (run Gate 'install' first)")
else
	for _, name in ipairs({ "Accept7", "Rotation", "FlagWorld" }) do
		local old = TMP:FindFirstChild(name)
		if old then old:Destroy() end
		local m = Instance.new("ModuleScript")
		m.Name = name
		m.Source = "return function(...)\n" .. HttpService:GetAsync(BASE .. "/studio/checks/" .. name .. ".lua", true) .. "\nend\n"
		m.Parent = TMP
		print("PASS W2DInstall: TmpChecks." .. name)
	end
end
