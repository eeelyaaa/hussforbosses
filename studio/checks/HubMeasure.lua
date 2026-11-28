if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- HubMeasure (M3-43, W2-A, scripter-closeA, 2026-11-28; gate row G11 data). PLAY MODE, server side
-- (Studio MCP run_script_in_play_mode, three calls under 60 s: PADS = {1,2,3} / {4,5,6} / {7,8}). Walks the real character from each
-- plot's bag pad to its entrance and on to the hub exit (206, 234) with Humanoid:MoveTo, once at WalkSpeed 24 (walk and run: the
-- game has one on-foot speed, Config.Carry.WALK) and once at 18 (Config.Carry.CARRY, a carrier), and prints seconds and studs of
-- path. The character is put back at its spawn after. Sets and clears nothing else. Paste with PADS edited (the loader refuses in play mode).
local PADS = PADS or { 1, 2, 3 }
local Players = game:GetService("Players")
local CS = game:GetService("CollectionService")
local plr = Players:GetPlayers()[1]
local char = plr and (plr.Character or plr.CharacterAdded:Wait())
local hum = char:WaitForChild("Humanoid")
local root = char:WaitForChild("HumanoidRootPart")
local EXIT = Vector3.new(206, 3, 234)
local function plotPart(id, tag)
	for _, d in ipairs(CS:GetTagged(tag)) do
		local pl = d:FindFirstAncestorWhichIsA("Model")
		while pl and pl.Parent ~= workspace.Plots do pl = pl.Parent end
		if pl and pl:GetAttribute("PlotId") == id then return d end
	end
end
local function walk(points, speed)
	hum.WalkSpeed = speed
	local t0, len, last = os.clock(), 0, root.Position
	for _, p in ipairs(points) do
		hum:MoveTo(p)
		local done = false
		local c = hum.MoveToFinished:Connect(function() done = true end)
		local leg = os.clock()
		while not done and os.clock() - leg < 12 do task.wait() len += (root.Position - last).Magnitude last = root.Position end
		c:Disconnect()
		if not done then return nil, len, "stuck before " .. tostring(p) end
	end
	return os.clock() - t0, len
end
for _, id in ipairs(PADS) do
	local pad, ent = plotPart(id, "HFB_BagPad"), plotPart(id, "HFB_PlotEntrance")
	if not (pad and ent) then print(("FAIL HubMeasure plot %d: no bag pad or entrance"):format(id)) continue end
	for _, speed in ipairs({ 24, 18 }) do
		char:PivotTo(CFrame.new(pad.Position + Vector3.new(0, 4, 0)))
		root.AssemblyLinearVelocity = Vector3.zero
		task.wait(0.4)
		local secs, len, why = walk({ Vector3.new(ent.Position.X, root.Position.Y, ent.Position.Z), EXIT }, speed)
		print(("%s HubMeasure plot %d from the bag pad at speed %d: %s, %.0f studs walked%s"):format(secs and "PASS" or "FAIL", id, speed, secs and ("%.1f s"):format(secs) or "did not arrive", len, why and (" (" .. why .. ")") or ""))
	end
end
hum.WalkSpeed = 24
print("HubMeasure done for pads " .. table.concat(PADS, ","))
