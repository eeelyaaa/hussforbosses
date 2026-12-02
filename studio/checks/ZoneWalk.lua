if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- ZoneWalk (M5-Z-1, builder-z1, 2026-11-28): PLAY MODE, server side (Studio MCP run_script_in_play_mode; paste it with MODE and ZONES set first; the loader
-- refuses in play mode, so this file has no guard line and uses no loader). Everything from Config.Zones.M5 (never literals).
--   MODE = "walk": walks the real character at Config.Carry.WALK (36 since LVL-1) along the lane centre (X 206) from the hub exit (Z 234) through zones ZONES (default {1..6}),
--           one leg per zone (gate to the next gate, zone 6 to 4 studs before the end wall), prints seconds per leg and the running total. Under 60 s of
--           play per call: use ZONES = {1, 2, 3} then {4, 5, 6}.
--   MODE = "jump": for each zone in ZONES, pushes the character into the room's left wall, right wall, the bay side, and (zone 6 only) the end wall,
--           jumping every 0.35 s for 2.5 s, and prints the worst X / Y reached: it must stay inside the walls (jump tests: no escape over a wall, bay
--           mouth or planter) and under 20 studs high.
-- The character is put back at the hub exit after. Sets and clears nothing else; never touches the data profile.
local MODE = MODE or "walk"
local ZONES = ZONES or { 1, 2, 3, 4, 5, 6 }
local Players = game:GetService("Players")
local ZC = require(game:GetService("ReplicatedStorage").Shared.Config.Zones)
local WALK = require(game:GetService("ReplicatedStorage").Shared.Config.Carry).WALK -- LVL-1: 36 (was the literal 24)
local FA, REG = ZC.M5.FALLBACK_AREA, ZC.M5.REGION
local CX = ZC.LANE.origin.X
local plr = Players:GetPlayers()[1]
local char = plr and (plr.Character or plr.CharacterAdded:Wait())
local hum = char:WaitForChild("Humanoid")
local root = char:WaitForChild("HumanoidRootPart")
local function gateZ(n) return FA.GATE_FIRST + FA.GATE_STEP * (n - 1) end
local function put(x, z)
	char:PivotTo(CFrame.new(x, 4, z))
	root.AssemblyLinearVelocity = Vector3.zero
	task.wait(0.35)
end
if MODE == "walk" then
	hum.WalkSpeed = WALK
	-- M5 G5: start at the first listed zone's gate (from the hub exit, ZONES {4, 5, 6}'s first leg was 800 studs and ran out of its 30 s)
	put(CX, if ZONES[1] == 1 then 234 else gateZ(ZONES[1]))
	local total, t00 = 0, os.clock()
	for _, n in ipairs(ZONES) do
		local a = gateZ(n)
		local b = (n < 6) and gateZ(n + 1) + 1 or ZC.M5.LANE_END_Z - 4
		local t0 = os.clock()
		-- Humanoid:MoveTo gives up after 8 s, so it is re-issued until the root passes the leg's end
		while root.Position.Z < b - 1 and os.clock() - t0 < 30 do
			hum:MoveTo(Vector3.new(CX, 3, b))
			task.wait(0.25)
		end
		local done = root.Position.Z >= b - 1
		local dt = os.clock() - t0
		total += dt
		print(("%s ZoneWalk zone %d leg Z %d -> %d (%d studs) at %s: %s, at Z %.0f"):format(done and "PASS" or "FAIL", n, a, b, b - a, tostring(WALK), done and ("%.1f s"):format(dt) or "did not arrive", root.Position.Z))
		if not done then break end
	end
	print(("ZoneWalk total for zones %s: %.1f s"):format(table.concat(ZONES, ","), total))
else
	hum.WalkSpeed = WALK
	for _, n in ipairs(ZONES) do
		local g = gateZ(n)
		local XL, XR = CX - REG.ROOM_WIDTH / 2, CX + REG.ROOM_WIDTH / 2
		local z = g + (REG.ROOM_START + REG.ROOM_END) / 2
		local cases = {
			{ "left wall", Vector3.new(XL + 5, 4, z - 30), Vector3.new(XL - 40, 3, z - 30), function(p) return p.X >= XL - 1 end },
			{ "right wall", Vector3.new(XR - 5, 4, z - 30), Vector3.new(XR + 40, 3, z - 30), function(p) return p.X <= XR + 1 end },
			{ "bay side", Vector3.new((n % 2 == 1) and XL + 5 or XR - 5, 4, z), Vector3.new((n % 2 == 1) and XL - 40 or XR + 40, 3, z), function(p) return (n % 2 == 1) and p.X >= XL - 1 or p.X <= XR + 1 end },
		}
		if n == 6 then table.insert(cases, { "end wall", Vector3.new(CX, 4, g + REG.ROOM_END - 8), Vector3.new(CX, 3, g + REG.ROOM_END + 40), function(p) return p.Z <= g + REG.ROOM_END - 1 end }) end
		for _, cs in ipairs(cases) do
			put(cs[2].X, cs[2].Z)
			local t0, maxY, worst, ok = os.clock(), 0, root.Position, true
			while os.clock() - t0 < 2.5 do
				hum:MoveTo(cs[3])
				hum.Jump = true
				task.wait(0.35)
				local p = root.Position
				maxY = math.max(maxY, p.Y)
				if not cs[4](p) then ok = false end
				worst = p
			end
			print(("%s ZoneWalk jump zone %d %s: max height %.1f, ended at (%.0f, %.0f), %s"):format(ok and maxY < 20 and "PASS" or "FAIL", n, cs[1], maxY, worst.X, worst.Z, ok and "inside the walls" or "ESCAPED"))
		end
	end
end
put(CX, 234)
print("ZoneWalk done " .. MODE)
