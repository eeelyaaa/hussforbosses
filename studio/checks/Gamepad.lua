if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- REL-CONSOLE (scripter-console, 2026-12-01; team/verification/release-console-controls.md): the gamepad check. EDIT mode, holding the studio
-- lock, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/Gamepad.lua")       installs StarterPlayerScripts.HFB_PadProbe (from Gamepad.client.lua)
--                                                                               and sets HFB_PadRun, HFB_ForceInput = "gamepad", HFB_SaveOff,
--                                                                               HFB_TutorialReset (HFB_AgentGuard is armed by the run)
--   then Play: the probe runs once (about 60 s) and reports rows as Profile.TestReport pad<n>, the totals as "padend" (the server's log)
--   workspace:SetAttribute("HFB_PadRemove", true) first, then the same run       removes the probe and clears those attributes (never leave it)
-- The rows and what they can and can not prove are in Gamepad.client.lua's header.
local HttpService = game:GetService("HttpService")
local StarterPlayer = game:GetService("StarterPlayer")
local BASE = "http://127.0.0.1:34874/studio/checks/"
local GUARD = 'if workspace:GetAttribute("HussForBosses")'
local sps = StarterPlayer.StarterPlayerScripts
local old = sps:FindFirstChild("HFB_PadProbe")
if old then old:Destroy() end
if workspace:GetAttribute("HFB_PadRemove") == true then
	for _, a in ipairs({ "HFB_PadRemove", "HFB_PadRun", "HFB_ForceInput", "HFB_SaveOff", "HFB_TutorialReset" }) do
		workspace:SetAttribute(a, nil)
	end
	print("Gamepad: PASS removed HFB_PadProbe and cleared HFB_PadRun, HFB_ForceInput, HFB_SaveOff, HFB_TutorialReset")
else
	local src = HttpService:GetAsync(BASE .. "Gamepad.client.lua", true)
	if src:sub(1, #GUARD) == GUARD then
		local nl = src:find("\n", 1, true)
		src = nl and src:sub(nl + 1) or ""
	end
	local ls = Instance.new("LocalScript")
	ls.Name = "HFB_PadProbe"
	ls.Source = src
	ls.Parent = sps
	workspace:SetAttribute("HFB_PadRun", true)
	workspace:SetAttribute("HFB_ForceInput", "gamepad")
	workspace:SetAttribute("HFB_SaveOff", true)
	workspace:SetAttribute("HFB_TutorialReset", true)
	print("Gamepad: PASS installed HFB_PadProbe; HFB_PadRun, HFB_ForceInput=gamepad, HFB_SaveOff, HFB_TutorialReset set: press Play")
end
