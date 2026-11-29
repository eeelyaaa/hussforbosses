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

-- ============ M5-Z-1: the lane walk (hub gate to zone 6's far wall), zones laid out by Config.Zones.M5 ============
-- Set WALK_ZONES = {2, 6} (a number of zones' rooms to time, each walked from the gate + room start to the room end on the lane centre, no hazard
-- in a room) before running; skipped when WALK_ZONES is nil. Prints the seconds and the studs; the full gate-to-far-wall time at 24 = studs / measured speed.
if WALK_ZONES then
	local ZC = require(game:GetService("ReplicatedStorage").Shared.Config.Zones)
	local FA, REG = ZC.M5.FALLBACK_AREA, ZC.M5.REGION
	for _, n in ipairs(WALK_ZONES) do
		local g = FA.GATE_FIRST + FA.GATE_STEP * (n - 1)
		local a, b = Vector3.new(206, 3, g + REG.ROOM_START + 2), Vector3.new(206, 3, g + REG.ROOM_END - 4)
		char:PivotTo(CFrame.new(a))
		root.AssemblyLinearVelocity = Vector3.zero
		task.wait(0.5)
		local secs, len, why = walk({ b }, 24)
		print(("%s HubMeasure M5 zone %d room (Z %d to %d, %d studs) at speed 24: %s, %.0f studs walked%s"):format(secs and "PASS" or "FAIL", n, a.Z, b.Z, b.Z - a.Z, secs and ("%.1f s"):format(secs) or "did not arrive", len, why and (" (" .. why .. ")") or ""))
	end
	local far = ZC.M5.LANE_END_Z - 4
	print(("HubMeasure M5: hub gate (Z 234) to zone 6's far wall (Z %d) = %d studs = %.1f s at 24, %.1f s at 18, %.1f s at 36 (distance / speed)"):format(far, far - 234, (far - 234) / 24, (far - 234) / 18, (far - 234) / 36))
end
