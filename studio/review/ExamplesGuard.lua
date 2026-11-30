if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Script HFB_BaseExamplesGuard (ServerScriptService), built by studio/BuildBaseExamples.lua (M6-BX, the manager's "build it off to the side so I can see
-- what it looks like"). Live server: deletes Workspace.BaseExamples and itself, FIRST, whatever the place marker says (the M6-SEC L1 rule of
-- review/Guard.lua: the installer drops line 1, so nothing above the purge reads the workspace or can error). Studio: the two hold-prompt pads.
local RunService = game:GetService("RunService")
local function purge()
	local r = workspace:FindFirstChild("BaseExamples")
	if r then r:Destroy() end
	script:Destroy()
end
if not RunService:IsStudio() then purge() return end
local root = workspace:WaitForChild("BaseExamples", 10)
if not root then return end
local last = {}
-- A held ProximityPrompt does it: touching a pad never teleports anyone.
local function hook(pad, target)
	if not (pad and target) then return end
	local prompt = pad:WaitForChild("Prompt", 5)
	if not prompt then return end
	prompt.Triggered:Connect(function(plr)
		if last[plr] and os.clock() - last[plr] < 2 then return end
		last[plr] = os.clock()
		local char = plr.Character
		if char and char:FindFirstChild("HumanoidRootPart") then char:PivotTo(target.CFrame + Vector3.new(0, 4, 0)) end
	end)
end
hook(root:FindFirstChild("GoPad"), root:FindFirstChild("ArriveSpawn"))
hook(root:FindFirstChild("ReturnPad"), root:FindFirstChild("HomeSpawn"))
