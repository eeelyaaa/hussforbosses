if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- REL-PLAY (qa-playthrough, 2026-11-30): installs the scripted playthrough. EDIT mode, holding the studio lock, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/PlaythroughInstall.lua")           installs (arms HFB_AgentGuard like every checks/ run)
--   workspace:SetAttribute("HFB_PtRemove", true) first, then the same run                       removes everything (never leave it in the place)
-- Installs: ServerStorage.TmpChecks (CheckLib, Playthrough), StarterPlayerScripts.HFB_CheckProbe (the carry probe, from CheckProbe.lua) and
-- StarterPlayerScripts.HFB_PtProbe (from Playthrough.client.lua). Then set in EDIT mode before each Play (the manager's profile is never read):
--   HFB_SaveOff = true, HFB_TutorialReset = true      (HFB_AgentGuard is armed by this run)
local HttpService = game:GetService("HttpService")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local BASE = "http://127.0.0.1:34874/studio/checks/"
local GUARD = 'if workspace:GetAttribute("HussForBosses")'
local function fetch(n) return HttpService:GetAsync(BASE .. n .. ".lua", true) end
local function strip(src)
	if src:sub(1, #GUARD) == GUARD then
		local nl = src:find("\n", 1, true)
		return nl and src:sub(nl + 1) or ""
	end
	return src
end
local sps = StarterPlayer.StarterPlayerScripts
local function clear()
	for _, n in ipairs({ "HFB_CheckProbe", "HFB_PtProbe" }) do
		local o = sps:FindFirstChild(n)
		if o then o:Destroy() end
	end
	local t = ServerStorage:FindFirstChild("TmpChecks")
	if t then t:Destroy() end
end
clear()
if workspace:GetAttribute("HFB_PtRemove") == true then
	workspace:SetAttribute("HFB_PtRemove", nil)
	print("PlaythroughInstall: PASS removed (TmpChecks, HFB_CheckProbe, HFB_PtProbe)")
	return
end
local folder = Instance.new("Folder")
folder.Name = "TmpChecks"
for _, name in ipairs({ "CheckLib", "Playthrough" }) do
	local m = Instance.new("ModuleScript")
	m.Name = name
	m.Source = "return function(...)\n" .. fetch(name) .. "\nend\n"
	m.Parent = folder
end
folder.Parent = ServerStorage
for _, p in ipairs({ { "HFB_CheckProbe", "CheckProbe" }, { "HFB_PtProbe", "Playthrough.client" } }) do
	local ls = Instance.new("LocalScript")
	ls.Name = p[1]
	ls.Source = strip(fetch(p[2]))
	ls.Parent = sps
end
print("PlaythroughInstall: PASS installed TmpChecks.CheckLib, TmpChecks.Playthrough, HFB_CheckProbe, HFB_PtProbe")
