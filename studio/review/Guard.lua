if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Script HFB_ReviewLineGuard (ServerScriptService), built by studio/BuildReviewLine.lua.
-- Live server: removes the review line and its scripts (it must never exist there). Studio: the teleport pads (hold prompts).
-- M6-SEC L1 (TEAM CALL M6-SEC-3): the live purge must not depend on the place marker. Line 1 above is the studio/ guard line
-- (tools/check_guard.py requires it in every studio/ file); BuildReviewLine's installer DROPS it and refuses to install if the
-- first line is anything else, so the installed script starts here and the purge below is its first action on a live server.
-- Nothing above `if not RunService:IsStudio()` may read the workspace or error. BuildReviewLine runs this source in a sandbox
-- (no marker, not Studio) and checks it purges.
local RunService = game:GetService("RunService")
local function purge()
	local r = workspace:FindFirstChild("ReviewLine")
	if r then r:Destroy() end
	for _, n in ipairs({ "HFB_ReviewLine", "HFB_ReviewLineDriver" }) do
		local s = game.StarterPlayer.StarterPlayerScripts:FindFirstChild(n)
		if s then s:Destroy() end
	end
	script:Destroy()
end
if not RunService:IsStudio() then purge() return end
local root = workspace:WaitForChild("ReviewLine", 10)
if not root then return end
local last = {}
-- A held ProximityPrompt does it: touching a pad never teleports anyone (the manager walks the hub while play-testing).
local function hook(pad, target)
	local prompt = pad:WaitForChild("Prompt", 5)
	if not prompt then return end
	prompt.Triggered:Connect(function(plr)
		if last[plr] and os.clock() - last[plr] < 2 then return end
		last[plr] = os.clock()
		local char = plr.Character
		if char and char:FindFirstChild("HumanoidRootPart") then char:PivotTo(target.CFrame + Vector3.new(0, 4, 0)) end
	end)
end
hook(root.GoPad, root.LineSpawn)
hook(root.ReturnPad, root.HomeSpawn)
-- M6-ORC-REV2 (the manager, 2026-11-30: "tell me how to look at all the models in a line when I press play set the attributes for me"):
-- while Workspace.HFB_StartAtReviewLine is true, every spawn in Studio starts at the line instead of the hub. The return pad still goes home.
local Players = game:GetService("Players")
local TestHooks = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("TestHooks"))
local function atSpawn(plr, char)
	if TestHooks.get("StartAtReviewLine") ~= true then return end
	local hrp = char:WaitForChild("HumanoidRootPart", 10)
	if not hrp then return end
	task.wait(1.5) -- after the game's own spawn placement (the plot spawn)
	if plr.Character == char then char:PivotTo(root.LineSpawn.CFrame + Vector3.new(0, 4, 0)) end
end
local function watch(plr)
	plr.CharacterAdded:Connect(function(char) atSpawn(plr, char) end)
	if plr.Character then task.spawn(atSpawn, plr, plr.Character) end
end
Players.PlayerAdded:Connect(watch)
for _, plr in ipairs(Players:GetPlayers()) do watch(plr) end
