if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- TmpInstall (REL75, scripter-rel75, 2026-12-03): one installer for any list of play-mode checks, so a release run does not need the seven
-- per-wave installers. EDIT MODE, holding the studio lock, after Gate "install" (TmpChecks with CheckLib and StandIn):
--   workspace:SetAttribute("TmpInstall", "LiveM75,Bag7,Stampede"); require(game.ServerStorage.DevSync:Clone()).run("checks/TmpInstall.lua")
-- Each name = studio/checks/<name>.lua, wrapped `return function(...) <file> end` into ServerStorage.TmpChecks.<name> (as Gate.lua does).
-- A name ending in ".client" goes to StarterPlayerScripts as the LocalScript HFB_<name without .client> (guard line stripped); remove
-- those with TmpInstall = "-remove". Gate "cleanup" removes TmpChecks.
local ServerStorage = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local BASE = "http://127.0.0.1:34874/studio/checks/"
local GUARD = 'if workspace:GetAttribute("HussForBosses")'
local raw = workspace:GetAttribute("TmpInstall")
workspace:SetAttribute("TmpInstall", nil)
if raw == "-remove" then
	local n = 0
	for _, c in ipairs(SPS:GetChildren()) do
		if c:GetAttribute("TmpInstall") == true then c:Destroy(); n += 1 end
	end
	print(("PASS TmpInstall: removed %d client probes"):format(n))
elseif type(raw) ~= "string" or raw == "" then
	print("FAIL TmpInstall: set Workspace.TmpInstall to a comma list first")
else
	local TMP = ServerStorage:FindFirstChild("TmpChecks")
	if not TMP or not TMP:FindFirstChild("CheckLib") then
		print("FAIL TmpInstall: ServerStorage.TmpChecks with CheckLib is missing (Gate 'install' first)")
	else
		for name in raw:gmatch("[^,%s]+") do
			local ok, src = pcall(HttpService.GetAsync, HttpService, BASE .. name .. ".lua", true)
			if not ok then
				print("FAIL TmpInstall: " .. name .. " " .. tostring(src))
			elseif name:sub(-7) == ".client" then
				local probe = "HFB_" .. name:sub(1, -8)
				local old = SPS:FindFirstChild(probe)
				if old then old:Destroy() end
				if src:sub(1, #GUARD) == GUARD then
					local nl = src:find("\n", 1, true)
					src = nl and src:sub(nl + 1) or ""
				end
				local ls = Instance.new("LocalScript")
				ls.Name = probe
				ls.Source = src
				ls:SetAttribute("TmpInstall", true)
				ls.Parent = SPS
				print("PASS TmpInstall: StarterPlayerScripts." .. probe)
			else
				local old = TMP:FindFirstChild(name)
				if old then old:Destroy() end
				local m = Instance.new("ModuleScript")
				m.Name = name
				m.Source = "return function(...)\n" .. src .. "\nend\n"
				m.Parent = TMP
				print("PASS TmpInstall: TmpChecks." .. name)
			end
		end
	end
end
