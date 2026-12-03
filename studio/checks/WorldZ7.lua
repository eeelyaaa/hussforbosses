if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
workspace:SetAttribute("LiveWorldMode", "hide"); require(game.ServerStorage.DevSync:Clone()).run("LiveWorld.lua") -- REL75-WORLD-1: start from the built state (every flag world back in ServerStorage)
-- WorldZ7 (M75-WORLD, builder, 2026-12-02): zone 7 "Dino Studs" and the lane's end against the manager's approved plan (requirements/m7-look/zone7/board_plan.png) and the contract (m7.5-contract.md 3.1, 4).
-- Edit mode, after BuildZone7.lua, BuildLaneEnd.lua and the Hazard7Only run of BuildHazards.lua:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/WorldZ7.lua")
-- It looks at the world three ways: OFF (nothing of zone 7 in Workspace, the end wall at 1434..1436, the Big Bag on its old plinth), ON (the test hook HFB_Flag_ZONE7 = "on", FlagWorld.apply, as
-- checks/ContractM75 F does: every area, path, gate, hazard piece and landmark of the plan counted and found, coordinates swept against Config.Zones.Z7, part and triangle budgets, the z-fight sweep, the
-- stud audit, the closed room, sight lines), then OFF again (the exact M6 CFrames and parents are back). It puts every hook back to what it was and leaves no hook behind: the result is printed and in the Workspace attribute HFB_WorldZ7Log (read it, then clear it)
-- (PASS / FAIL lines and a final "N passed, M failed").
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local fails, passes, LOG = 0, 0, {}
local function check(label, ok, detail)
	if ok then passes += 1 else fails += 1 end
	local l = ("%s WorldZ7 %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or "")
	print(l)
	table.insert(LOG, l)
end
local function loadLib(name)
	local m = Instance.new("ModuleScript"); m.Name = name
	m.Source = HttpService:GetAsync("http://127.0.0.1:34874/studio/lib/" .. name .. ".lua", true)
	return require(m)
end
local StudLook, WK = loadLib("StudLook"), loadLib("WallKit")
local ZC = require(RS.Shared.Config.Zones)
local Config = require(RS.Shared.Config)
local REG, Z7 = ZC.M5.REGION, ZC.Z7
local CX = ZC.LANE.origin.X
local g = ZC.gateZ(7)
local HW = REG.ROOM_WIDTH / 2
local XL, XR = CX - HW, CX + HW
local LANE0, LANE1 = CX - 18, CX + 18
local function near(a, b, tol) return math.abs(a - b) <= (tol or 1e-3) end
local function partsOf(root) local c = 0 for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then c += 1 end end return c end
local function top(p) return p.Position.Y + p.Size.Y / 2 end
local function zlo(p) return p.Position.Z - p.Size.Z / 2 end
local function zhi(p) return p.Position.Z + p.Size.Z / 2 end
local function xlo(p) return p.Position.X - p.Size.X / 2 end
local function xhi(p) return p.Position.X + p.Size.X / 2 end

-- every flag hook this check sets, put back
local function withHook(name, value, fn)
	local key = "HFB_" .. name
	local old = workspace:GetAttribute(key)
	workspace:SetAttribute(key, value)
	local ok, err = pcall(fn)
	workspace:SetAttribute(key, old)
	if not ok then error(err, 0) end
end

local FWmod = SSS:FindFirstChild("Systems") and SSS.Systems:FindFirstChild("FlagWorld")
local FW = FWmod and require(FWmod) :: any
check("Systems/FlagWorld present (synced)", FW ~= nil)
if not FW then print("WorldZ7: cannot go on without FlagWorld"); return true end

local store = SS:FindFirstChild("FlagWorld")
local Fw = store and store:FindFirstChild("ZONE7")
check("ServerStorage.FlagWorld.ZONE7 exists", Fw ~= nil)
if not Fw then return true end
local names = {}
for _, c in ipairs(Fw:GetChildren()) do names[c.Name] = c end
check("ZONE7 holds Region, EndWall7, Z6GateEnds, GateRubble, Hazard_7 and the three directives (EndWallHide, EndGuardHide, BigBagShift)",
	names.Region and names.EndWall7 and names.Z6GateEnds and names.GateRubble and names.Hazard_7 and names.EndWallHide and names.EndGuardHide and names.BigBagShift, #Fw:GetChildren() .. " children")

-- ================================================================== OFF: the M6 world
local function snapshot()
	local n, hash = 0, 0
	local map = {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") then
			n += 1
			local p = d.Position
			hash += (p.X * 3 + p.Y * 5 + p.Z * 7) + d.Size.X + d.Size.Y * 2 + d.Size.Z * 3
		end
	end
	return n, hash
end
local nOff, hOff = snapshot()
local z6 = workspace:FindFirstChild("Zones") and workspace.Zones:FindFirstChild("Z6") and workspace.Zones.Z6:FindFirstChild("Region")
local z6End = z6 and z6.Walls:FindFirstChild("End")
local z6Guard = z6 and z6.Guards:FindFirstChild("End")
local endBody = z6End and z6End:FindFirstChild("Body_1")
local sky = workspace:FindFirstChild("Skyline")
local bag = sky and sky:FindFirstChild("BigBag")
local plinth = bag and bag:FindFirstChild("Plinth")
do
	local why = {}
	if workspace:FindFirstChild("FlagWorld") then table.insert(why, "Workspace.FlagWorld exists") end
	local tagged = CollectionService:GetTagged("HFB_Hazard")
	if #tagged < 6 then table.insert(why, "only " .. #tagged .. " tagged hazards") end
	for _, m in ipairs(tagged) do if m:GetAttribute("HazardId") == 7 and m:IsDescendantOf(workspace) then table.insert(why, "Hazard_7 is in Workspace") end end
	check("OFF: Workspace has no FlagWorld folder, no Hazard_7, no zone 7 Region (hazards 1..6 stay)", #why == 0, table.concat(why, "; "))
end
check(("OFF: zone 6's end wall is intact at Z %g..%g (the M6 wall, Zones.M5.LANE_END_Z %d), its blocker stands"):format(endBody and zlo(endBody) or -1, endBody and zhi(endBody) or -1, ZC.M5.LANE_END_Z),
	endBody ~= nil and near(zlo(endBody), ZC.M5.LANE_END_Z - 2) and near(zhi(endBody), ZC.M5.LANE_END_Z) and z6Guard ~= nil)
check(("OFF: the Big Bag stands on its old plinth Z %g..%g"):format(plinth and zlo(plinth) or -1, plinth and zhi(plinth) or -1), plinth ~= nil and near(zlo(plinth), 1456) and near(zhi(plinth), 1496))
local offBag = {}
if bag then for _, d in ipairs(bag:GetDescendants()) do if d:IsA("BasePart") then offBag[d] = d.CFrame end end end
local offEndParts = z6End and partsOf(z6End) or 0
local zoneRoot = workspace:FindFirstChild("Zones")
local z7InZones = zoneRoot and zoneRoot:FindFirstChild("Z7")
check("OFF: no Workspace.Zones.Z7 (zone 7 lives only in ServerStorage.FlagWorld.ZONE7)", z7InZones == nil)
check("OFF: every zone 7 part is in ServerStorage", partsOf(Fw) > 600 and not (function() for _, d in ipairs(Fw:GetDescendants()) do if d:IsA("BasePart") and d:IsDescendantOf(workspace) then return true end end return false end)())

-- ================================================================== ON
local on = {}
local zfPairs, zfBoxes, zfSkipped
local ok, err = pcall(function()
	withHook("Flag_ZONE7", "on", function()
		FW.apply("ZONE7")
		local W = workspace:FindFirstChild("FlagWorld") and workspace.FlagWorld:FindFirstChild("ZONE7")
		on.W = W
		check("ON: Workspace.FlagWorld.ZONE7 holds Region, EndWall7, Z6GateEnds, GateRubble, Hazard_7 (the directives stay in ServerStorage)", W ~= nil and W:FindFirstChild("Region") and W:FindFirstChild("EndWall7") and W:FindFirstChild("Z6GateEnds") and W:FindFirstChild("GateRubble") and W:FindFirstChild("Hazard_7")
			and W:FindFirstChild("EndWallHide") == nil and Fw:FindFirstChild("EndWallHide") ~= nil)
		if not W then return end
		local R, EW, GE, HZ = W.Region, W.EndWall7, W.Z6GateEnds, W.Hazard_7
		-- ---- directives: the released world changes
		local z6EndNow = workspace.Zones.Z6.Region.Walls:FindFirstChild("End")
		check(("ON: the intact M6 end wall (%d parts) and its blocker left Workspace (EndWallHide, EndGuardHide)"):format(offEndParts), (z6EndNow == nil or partsOf(z6EndNow) == 0) and workspace.Zones.Z6.Region.Guards:FindFirstChild("End") == nil)
		local shifted, nbag = true, 0
		for d, cf in pairs(offBag) do
			nbag += 1
			if not (d.Parent and d.CFrame == cf + Vector3.new(0, 0, Z7.BIG_BAG_SHIFT)) then shifted = false end
		end
		local plNow = bag and bag:FindFirstChild("Plinth")
		check(("ON: the Big Bag (%d parts: 13 of the bag, its two band-2 hills, the band-3 silhouette) moved +%d Z, plinth Z %g..%g"):format(nbag, Z7.BIG_BAG_SHIFT, plNow and zlo(plNow) or -1, plNow and zhi(plNow) or -1),
			shifted and nbag >= 14 and plNow ~= nil and near(zlo(plNow), 1656) and near(zhi(plNow), 1696))
		local hz, farZ = {}, 0
		for d in pairs(offBag) do if d.Name ~= "Plinth" then table.insert(hz, d.Name) end farZ = math.max(farZ, d.Position.Z) end
		check(("ON: the farthest bag-folder piece (the band-3 silhouette) stands at Z %g (1680 + 200 = 1880; hills at 1560 + 200 = 1760)"):format(farZ), near(farZ, 1880, 3))
		check("ON: every FlagWorld directive resolved (no FlagWorld note printed)", next(FW._notes) == nil, (function() local t = {} for k in pairs(FW._notes) do table.insert(t, k) end return table.concat(t, ";") end)())

		-- ---- the plan, area by area
		local Gt = R.Gate
		-- 2026-12-03 (the manager: "the gate is not broken at all. we need that broken"): the gate is BROKEN. World extents of a (maybe turned) part from its corners
		local function ext(p)
			local lo, hi = Vector3.new(1e9, 1e9, 1e9), Vector3.new(-1e9, -1e9, -1e9)
			for sx = -1, 1, 2 do for sy = -1, 1, 2 do for sz = -1, 1, 2 do
				local c = p.CFrame:PointToWorldSpace(Vector3.new(sx * p.Size.X / 2, sy * p.Size.Y / 2, sz * p.Size.Z / 2))
				lo = Vector3.new(math.min(lo.X, c.X), math.min(lo.Y, c.Y), math.min(lo.Z, c.Z)); hi = Vector3.new(math.max(hi.X, c.X), math.max(hi.Y, c.Y), math.max(hi.Z, c.Z))
			end end end
			return lo, hi
		end
		local function topOf(side, skip) -- highest point of a tower's body parts (not the crown, the merlons count as the body)
			local m = -1e9
			for _, d in ipairs(Gt:GetChildren()) do
				if d:IsA("BasePart") and d.Name:find("^Tower" .. side) and not d.Name:find("Foot") then local _, hi = ext(d); m = math.max(m, hi.Y) end
			end
			return m
		end
		local tl4, tr4 = Gt:FindFirstChild("TowerLeft_4"), Gt:FindFirstChild("TowerRight_4")
		local leftTop, rightTop = topOf("Left"), topOf("Right")
		local crown1, crown2 = 0, 0
		for _, d in ipairs(Gt:GetChildren()) do if d.Name:find("^Crown1_") then crown1 += 1 elseif d.Name:find("^Crown2_") then crown2 += 1 end end
		-- the opening: no part of the gate (cracks, lintel pieces, rubble-like chunks, tilted parts by their corners) is inside X 188..224 below Y 12, and the tilted lintel's low corner is not under 12
		local intrude, lintelLow = {}, 1e9
		for _, d in ipairs(Gt:GetDescendants()) do
			if d:IsA("BasePart") then
				local lo, hi = ext(d)
				if lo.X < LANE1 - 0.001 and hi.X > LANE0 + 0.001 and lo.Y < 12 - 0.001 then table.insert(intrude, d.Name) end
				if d.Name:find("^Lintel_") then lintelLow = math.min(lintelLow, lo.Y) end
			end
		end
		-- the lintel: Lintel_0, 1, 7, 8 stand, 2..6 are gone, so nothing spans X 196..216 at Y 12..16; the teeth over the gap are gone, Tooth_1 and Tooth_5 stay, Tooth_5 broken short
		local lint, gapHit = {}, 0
		for _, d in ipairs(Gt:GetChildren()) do
			if d.Name:find("^Lintel_") then lint[d.Name] = true end
			if d:IsA("BasePart") and (d.Name:find("^Lintel_") or d.Name:find("^Tooth_")) then
				local lo, hi = ext(d)
				if lo.X < 215 and hi.X > 197 then gapHit += 1 end -- (the turned Lintel_1 overhangs its slot by 0.37 on each side: it ends at X 196.4)
			end
		end
		local teeth = 0
		for _, d in ipairs(Gt:GetChildren()) do if d.Name:find("^Tooth_") then teeth += 1 end end
		local t1, t5 = Gt:FindFirstChild("Tooth_1"), Gt:FindFirstChild("Tooth_5")
		check(("PLAN 2 gate 7 BROKEN at Z %d (Zones.gateZ(7)): towers' footprints X 180..188 / 224..232, Z %d..%d (opening X %g..%g = 36 wide); both towers stand whole to Y 20 (TowerLeft_4 / TowerRight_4), the left is broken off at Y %.1f (no crown), the right is full height (Y %.1f) with its crown slipped (%d parts); the opening is clear from Y 0 to 12 (%d gate parts inside it, tilted lintel's low corner Y %.2f); lintel pieces %s, none over X 197..215 (%d), %d teeth (Tooth_5 top %.1f)"):format(
				g, g - 5, g + 3, xhi(Gt.TowerLeft_0), xlo(Gt.TowerRight_0), leftTop, rightTop, crown2, #intrude, lintelLow, (function() local t = {} for k in pairs(lint) do table.insert(t, k) end table.sort(t) return table.concat(t, ",") end)(), gapHit, teeth, t5 and top(t5) or -1),
			tl4 and tr4 and near(top(tl4), 20) and near(top(tr4), 20) and near(xhi(Gt.TowerLeft_0), LANE0) and near(xlo(Gt.TowerRight_0), LANE1) and near(xlo(Gt.TowerLeft_0), 180) and near(xhi(Gt.TowerRight_0), 232) and near(zlo(Gt.TowerLeft_0), g - 5) and near(zhi(Gt.TowerLeft_0), g + 3)
				and near(zlo(Gt.TowerRight_0), g - 5) and near(zhi(Gt.TowerRight_0), g + 3) and leftTop >= 28 and leftTop <= 30.01 and crown1 == 0 and rightTop >= 40 and crown2 >= 3 and #intrude == 0 and lintelLow >= 12 - 1e-3
				and lint.Lintel_0 and lint.Lintel_1 and lint.Lintel_7 and lint.Lintel_8 and not (lint.Lintel_2 or lint.Lintel_3 or lint.Lintel_4 or lint.Lintel_5 or lint.Lintel_6) and gapHit == 0 and teeth == 2 and t1 and t5 and near(top(t5), 17) and Gt:GetAttribute("OpeningCenterX") == CX and Gt:GetAttribute("ZoneId") == 7)
		-- cracks: ink slabs on the faces toward zone 6 (-Z) and the room (+Z), each with its back face on the tower face (so the visible face is 1 stud proud), none collides or queries
		do
			local nN, nF, bad = 0, 0, {}
			for _, d in ipairs(Gt.Cracks:GetChildren()) do
				if d.Name:find("^Crack_n_") then nN += 1; if not near(zhi(d), g - 5) then table.insert(bad, d.Name) end
				elseif d.Name:find("^Crack_f_") then nF += 1; if not near(zlo(d), g + 3) then table.insert(bad, d.Name) end end
				if d.CanCollide or d.CanQuery or d.CanTouch or not d.Anchored or not near(d.Size.Z, 1) then table.insert(bad, d.Name .. " flags") end
			end
			check(("GATE cracks: %d on the zone 6 faces (-Z), %d on the room faces (+Z), each 1 deep with its back face on the tower face (z %d / %d), nothing collides, queries or touches"):format(nN, nF, g - 5, g + 3), nN >= 6 and nF >= 6 and #bad == 0, table.concat(bad, ",", 1, math.min(#bad, 3)))
		end
		-- the rubble (ServerStorage.FlagWorld.ZONE7.GateRubble): bricks exist, none inside the lane strip (X 188..224, by corners), nothing collides, ground bricks sit on the floor, none sits inside another piece of the world
		do
			local GRb = W:FindFirstChild("GateRubble")
			local nb, hard, onLane, floating, inside = 0, 0, 0, {}, {}
			if GRb then
				local op = OverlapParams.new()
				for _, d in ipairs(GRb:GetDescendants()) do
					if d:IsA("BasePart") then
						nb += 1
						if d.CanCollide or d.CanQuery or d.CanTouch or not d.Anchored then hard += 1 end
						local lo, hi = ext(d)
						if hi.X > LANE0 + 0.001 and lo.X < LANE1 - 0.001 then onLane += 1 end
						local straight = d.CFrame.Rotation == CFrame.new().Rotation
						if straight and not d:IsDescendantOf(GRb.HalfOut) then
							if lo.Y < 1.3 then -- a ground brick: the floor under its centre is its bottom face's height
								local r = workspace:Raycast(d.Position + Vector3.new(0, 0.1 - d.Size.Y / 2 + 0.2, 0), Vector3.new(0, -3, 0))
								if not (r and math.abs(r.Position.Y - lo.Y) < 0.06) then table.insert(floating, ("%s (bottom %.2f, floor %s)"):format(d.Name, lo.Y, r and ("%.2f"):format(r.Position.Y) or "none")) end
							end
						end
						if straight then
							for _, h in ipairs(workspace:GetPartBoundsInBox(d.CFrame, d.Size - Vector3.new(0.2, 0.2, 0.2), op)) do
								if not h:IsDescendantOf(GRb) and not CollectionService:HasTag(h, "HFB_Blocker") then table.insert(inside, d.Name .. " in " .. h:GetFullName():gsub("^Workspace%.", "")); break end
							end
						end
					end
				end
			end
			check(("GATE rubble: %d bricks (> 0), %d not anchored-and-inert, %d touching the lane strip X %g..%g (none allowed), %d ground bricks not seated on the floor, %d sitting inside another piece of the world"):format(nb, hard, onLane, LANE0, LANE1, #floating, #inside),
				nb >= 30 and hard == 0 and onLane == 0 and #floating == 0 and #inside == 0, table.concat(floating, "; ", 1, math.min(#floating, 3)) .. " || " .. table.concat(inside, "; ", 1, math.min(#inside, 3)))
		end
		local noSign = Gt:FindFirstChild("Sign") == nil and Gt:FindFirstChild("SignGui", true) == nil
		local arrows = 0
		for _, d in ipairs(R:GetDescendants()) do if d:IsA("BasePart") and (d.Name:find("^Arrow") or d.Name:find("^Chevron")) then arrows += 1 end end
		check("HOUSE RULES: no gate sign board, no SignGui, no floor arrows or chevrons in zone 7", noSign and arrows == 0)
		local WL = R.Walls
		local thrL, thrR, retL, retR = WL:FindFirstChild("Throat_L"), WL:FindFirstChild("Throat_R"), WL:FindFirstChild("Return_L"), WL:FindFirstChild("Return_R")
		check(("PLAN 3 throat Z %d..%d (30 long): both throat walls (Z %g..%g) and both return walls at u 30 (inner face Z %g)"):format(g, g + 30, thrL and zlo(thrL.Body_1) or -1, thrL and zhi(thrL.Body_1) or -1, retL and zlo(retL.Body_1) or -1),
			thrL and thrR and retL and retR and near(zlo(thrL.Body_1), g + 3) and near(zhi(thrL.Body_1), g + 28) and near(zhi(retL.Body_1), g + REG.ROOM_START) and near(zhi(retR.Body_1), g + REG.ROOM_START)
				and near(xhi(thrL.Body_1), LANE0 - 1) and near(xlo(thrR.Body_1), LANE1 + 1))
		-- the hazard lane: Hazard_7 against Config.Hazards.STOMP
		local S = Config.Hazards.STOMP
		local pads, okPads = 0, true
		for k = 1, S.prints do
			local p = HZ:FindFirstChild("Print_" .. k)
			if p then pads += 1 end
			local want = Vector3.new(CX + S.ACROSS[k], p and p.Position.Y or 0, g + 15 - S.ALONG[k])
			if not (p and near(top(p), 0.6, 0.01) and (p.Position - want).Magnitude <= 0.05 and near(p.Size.X, S.print_across, 0.05) and near(p.Size.Z, S.print_along, 0.05) and p:GetAttribute("Print") == k
				and p:GetAttribute("Across") == S.ACROSS[k] and p:GetAttribute("Along") == S.ALONG[k]) then okPads = false end
		end
		check(("PLAN 3 Big Stomp: 3 footprint pads %g x %g at world (%g, %g) (%g, %g) (%g, %g), within 0.05 of Config.Hazards.STOMP"):format(S.print_across, S.print_along, CX + S.ACROSS[1], g + 15 - S.ALONG[1], CX + S.ACROSS[2], g + 15 - S.ALONG[2], CX + S.ACROSS[3], g + 15 - S.ALONG[3]), pads == 3 and okPads)
		local home = HZ:GetAttribute("TrackHome")
		local fine = HZ:GetAttribute("HazardId") == 7 and CollectionService:HasTag(HZ, "HFB_Hazard") and typeof(home) == "CFrame" and near(home.Position.X, CX) and near(home.Position.Z, g + REG.THROAT_LEN / 2) and near(home.Position.Y, 0.2) and HZ:GetAttribute("LaneWidth") == 36
		local kids = 0
		for k = 1, S.prints do if HZ:FindFirstChild("Shadow_" .. k) then kids += 1 end if HZ:FindFirstChild("Foot_" .. k) then kids += 1 end end
		check(("CONTRACT 3.1 Hazard_7: tag HFB_Hazard, HazardId 7, TrackHome (%s), LaneWidth 36, Shadow_1..3 and Foot_1..3 (%d of 6), Atomic"):format(home and ("%g, %g, %g"):format(home.Position.X, home.Position.Y, home.Position.Z) or "nil", kids),
			fine and kids == 6 and HZ.ModelStreamingMode == Enum.ModelStreamingMode.Atomic)
		local hard, footMin = 0, 1e9
		for _, d in ipairs(HZ:GetDescendants()) do
			if d:IsA("BasePart") then
				if d.CanCollide or d.CanQuery or d.CanTouch or not d.Anchored then hard += 1 end
				if d:FindFirstAncestorWhichIsA("Model") and d.Parent and d.Parent.Name:find("^Foot_") then footMin = math.min(footMin, d.Position.Y - d.Size.Y / 2) end
			end
		end
		-- 2026-12-03 (the manager: "CHECK THIS WEIRD green statue"): no static Leg; each foot carries its own leg, a blocky stepped one, inside its Foot_k Model so it moves with the foot
		local legsOk, legWhy, oldLeg, legTop = true, {}, {}, 0
		for k = 1, S.prints do
			local foot = HZ:FindFirstChild("Foot_" .. k)
			for _, nm in ipairs({ "Shin", "Knee", "Thigh", "ThighCap" }) do
				if not (foot and foot:FindFirstChild(nm) and foot[nm]:IsA("BasePart")) then legsOk = false; table.insert(legWhy, ("Foot_%d.%s"):format(k, nm)) end
			end
			local an, cap, body = foot and foot:FindFirstChild("Ankle"), foot and foot:FindFirstChild("ThighCap"), foot and foot:FindFirstChild("Body")
			if an and cap and body then legTop = (cap.Position.Y + cap.Size.Y / 2) - (body.Position.Y - body.Size.Y / 2) end
			if foot and foot:FindFirstChild("Shin") and foot:FindFirstChild("Thigh") then
				local sh, th = foot.Shin, foot.Thigh
				if not (near(sh.Size.X, 4) and near(sh.Size.Y, 14) and near(sh.Size.Z, 4) and near(th.Size.X, 6) and near(th.Size.Y, 12) and near(th.Size.Z, 6) and near(foot.Knee.Size.Y, 2) and near(cap.Size.X, 4) and near(cap.Size.Y, 2) and near(cap.Size.Z, 4)) then legsOk = false; table.insert(legWhy, "Foot_" .. k .. " sizes") end
				if not (near(foot.Shin.Position.Y - 7, an.Position.Y + 2, 0.01) and near(foot.Thigh.Position.Y - 6, foot.Knee.Position.Y + 1, 0.01)) then legsOk = false; table.insert(legWhy, "Foot_" .. k .. " stack") end
			end
		end
		for _, d in ipairs(HZ:GetDescendants()) do if d.Name == "Leg" or d.Name == "LegBand" then table.insert(oldLeg, d:GetFullName()) end end
		check(("CONTRACT 3.1 each Foot_k carries its own leg (Shin 4 x 14 x 4, Knee band, Thigh 6 x 12 x 6, ThighCap 4 x 2 x 4 stepped in) %s, no part named Leg or LegBand in Hazard_7 (%d); nothing of Hazard_7 collides, is queried or touched (%d); the feet's up pose is above the wall tops (bottom Y %g > 32); each leg is %g tall above its foot's bottom"):format(legsOk and "present and stacked" or ("BROKEN: " .. table.concat(legWhy, ",")), #oldLeg, hard, footMin, legTop),
			legsOk and #oldLeg == 0 and hard == 0 and footMin > 32 and near(legTop, 38, 0.01))
		-- the room: 170 long, 92 wide, walls 32, lane stripe 36
		local rLA, rR = WL:FindFirstChild("Room_LA"), WL:FindFirstChild("Room_R")
		local endBody = EW.Wall.Body_1
		local lane = R.Lane:FindFirstChild("Lane")
		check(("PLAN 4 the room: Z %g..%g (170 long: %d..%d), X %g..%g (92 wall to wall), lane stripe X %g..%g (36 wide), new end wall Z %g..%g = Zones.Z7.LANE_END_Z %d"):format(zhi(retL.Body_1), zhi(endBody), g + REG.ROOM_START, ZC.Z7.LANE_END_Z, xhi(rLA.Body_1), xlo(rR.Body_1), lane and xlo(lane) or -1, lane and xhi(lane) or -1, zlo(endBody), zhi(endBody), Z7.LANE_END_Z),
			near(zhi(endBody) - zhi(retL.Body_1), 170) and near(xlo(rR.Body_1) - xhi(rLA.Body_1), REG.ROOM_WIDTH) and lane and near(xhi(lane) - xlo(lane), 36) and near(zlo(endBody), Z7.LANE_END_Z - 2) and near(zhi(endBody), Z7.LANE_END_Z))
		local hOk, hs = true, {}
		for _, nm in ipairs({ "Throat_L", "Throat_R", "Return_L", "Return_R", "Room_LA", "Room_LB", "Room_R" }) do
			local f = WL:FindFirstChild(nm)
			local m = -1e9
			if f then for _, p in ipairs(f:GetChildren()) do if p.Name:find("Merlon", 1, true) then m = math.max(m, top(p)) end end end
			if not near(m, 32) then hOk = false; table.insert(hs, nm .. " " .. m) end
		end
		local em = -1e9
		for _, p in ipairs(EW.Wall:GetChildren()) do if p.Name:find("Merlon", 1, true) then em = math.max(em, top(p)) end end
		check("PLAN 4 walls 32 tall (merlon tops), the new end wall too", hOk and near(em, 32), table.concat(hs, ","))
		local end6 = {}
		for _, p in ipairs(GE:GetDescendants()) do if p:IsA("BasePart") and p.Name:find("Body") then table.insert(end6, p) end end
		table.sort(end6, function(p, q) return p.Position.X < q.Position.X end)
		local okGE = #end6 == 2
		if okGE then
			okGE = near(zlo(end6[1]), ZC.M5.LANE_END_Z - 2) and near(zhi(end6[1]), ZC.M5.LANE_END_Z) and near(zlo(end6[2]), ZC.M5.LANE_END_Z - 2) and near(xlo(end6[1]), XL - 2) and near(xhi(end6[1]), CX - 26) and near(xlo(end6[2]), CX + 26) and near(xhi(end6[2]), XR + 2)
		end
		check(("PLAN 1 and 2 zone 6's end wall cracked open at gate 7: 2 wall runs stay (Z %d..%d, X %g..%g and %g..%g), the opening X %g..%g between the towers is clear"):format(ZC.M5.LANE_END_Z - 2, ZC.M5.LANE_END_Z, end6[1] and xlo(end6[1]) or -1, end6[1] and xhi(end6[1]) or -1, end6[2] and xlo(end6[2]) or -1, end6[2] and xhi(end6[2]) or -1, LANE0, LANE1), okGE)
		-- 2026-12-03: the two wall edges facing the opening are a stepped break line (left from Y 22 / 26 / 29, right from Y 24 / 28 / 29, going away from the gap), not a straight cut
		do
			local function topIn(x0, x1)
				local m = -1e9
				for _, d in ipairs(GE:GetDescendants()) do
					if d:IsA("BasePart") and d.Transparency < 1 and not d:IsDescendantOf(GE.Guard) and xlo(d) < x1 - 0.01 and xhi(d) > x0 + 0.01 then m = math.max(m, top(d)) end
				end
				return m
			end
			local l1, l2, l3, r1, r2, r3 = topIn(176, 180), topIn(172, 176), topIn(168, 172), topIn(232, 236), topIn(236, 240), topIn(240, 242)
			check(("PLAN 2 the wall edges are ragged: left edge steps top out at Y %g / %g / %g (<= 22 / 26 / 29), right at %g / %g / %g (<= 24 / 28 / 29); 5 half-out bricks on the treads; the runs' bodies are unchanged (opening and blockers as before)"):format(l1, l2, l3, r1, r2, r3),
				l1 <= 22.01 and l2 <= 26.01 and l3 <= 29.01 and r1 <= 24.01 and r2 <= 28.01 and r3 <= 29.01 and l1 > l2 - 12 and #(W.GateRubble.HalfOut:GetChildren()) == 5)
		end
		-- the bay (left), hero A, hero B
		local bayBack, sideA, sideB = WL:FindFirstChild("BayBack_L"), WL:FindFirstChild("BaySideA_L"), WL:FindFirstChild("BaySideB_L")
		local LM, HB = R.Landmark, R.HeroB
		check(("PLAN 6 bay on the LEFT (zone 7 is odd): u %g..%g (24 wide, centred on the room), %g deep; hero A %s %g tall (56 to 58) over it"):format(sideA and zhi(sideA.Body_1) - g or -1, sideB and zlo(sideB.Body_1) - g or -1, bayBack and (XL - xhi(bayBack.Body_1)) or -1, tostring(LM:GetAttribute("Kind")), LM:GetAttribute("Height") or -1),
			bayBack ~= nil and sideA ~= nil and sideB ~= nil and near(zhi(sideA.Body_1) - g, 103) and near(zlo(sideB.Body_1) - g, 127) and near(XL - xhi(bayBack.Body_1), 16) and LM:GetAttribute("Height") >= 56 and LM:GetAttribute("Height") <= 58 and partsOf(LM) > 20)
		local lx0, lx1, lz0, lz1 = 1e9, -1e9, 1e9, -1e9
		for _, d in ipairs(LM:GetChildren()) do if d:IsA("BasePart") then lx0 = math.min(lx0, xlo(d)); lx1 = math.max(lx1, xhi(d)); lz0 = math.min(lz0, zlo(d)); lz1 = math.max(lz1, zhi(d)) end end
		check(("PLAN 6 hero A stands in the bay: X %g..%g (bay X %g..%g), Z %g..%g (u %g..%g)"):format(lx0, lx1, XL - 16, XL, lz0, lz1, lz0 - g, lz1 - g), lx1 <= XL + 0.01 and lx0 >= XL - 16 and lz0 >= g + 103 and lz1 <= g + 127)
		local ex0, ex1, ez0, ez1, eyes, eyeZ, craniumZ = 1e9, -1e9, 1e9, -1e9, 0, 1e9, 1e9
		for _, d in ipairs(HB:GetChildren()) do
			if d:IsA("BasePart") then
				ex0 = math.min(ex0, xlo(d)); ex1 = math.max(ex1, xhi(d)); ez0 = math.min(ez0, zlo(d)); ez1 = math.max(ez1, zhi(d))
				if d.Material == Enum.Material.Neon then eyes += 1; eyeZ = math.min(eyeZ, zhi(d)) end
				if d.Size.Y >= 20 and d.Size.Z >= 28 then craniumZ = math.min(craniumZ, zlo(d)) end
			end
		end
		check(("PLAN 7 hero B, the stepped skull cliff, %g tall (72): behind the right wall X %g..%g (from X %g = 206 + 60), Z %g..%g (u 160 +- 16), %d amber eyes on its gate-facing (-Z) side (eyes end at Z %g, cranium starts Z %g)"):format(HB:GetAttribute("Height") or -1, ex0, ex1, CX + 60, ez0, ez1, eyes, eyeZ, craniumZ),
			HB:GetAttribute("Height") == 72 and ex0 >= CX + 60 - 0.01 and near((ez0 + ez1) / 2, g + 160, 0.01) and eyes == 2 and eyeZ <= craniumZ + 0.01)
		-- roam area, keep-outs
		local box
		for _, b in ipairs(CollectionService:GetTagged(ZC.ROAM_AREA_TAG)) do if b:GetAttribute("Zone") == 7 and b:IsDescendantOf(workspace) then box = b end end
		check(("PLAN 5 roam area: tag %s, Zone 7, %g x %g studs, along %g..%g, half width %g (Config M5.REGION)"):format(ZC.ROAM_AREA_TAG, box and box.Size.X or -1, box and box.Size.Z or -1, box and (box.Position.Z - box.Size.Z / 2 - g) or -1, box and (box.Position.Z + box.Size.Z / 2 - g) or -1, REG.ROAM_HALF_WIDTH),
			box ~= nil and near(box.Size.X, 2 * REG.ROAM_HALF_WIDTH) and near(box.Size.Z, REG.ROAM_ALONG_MAX - REG.ROAM_ALONG_MIN) and near(box.Position.Z - box.Size.Z / 2 - g, REG.ROAM_ALONG_MIN) and near(box.Position.Z + box.Size.Z / 2 - g, REG.ROAM_ALONG_MAX) and near(box.Position.X, CX) and not box.CanCollide)
		local blocks, blocksArea = 0, 0
		for _, b in ipairs(CollectionService:GetTagged(ZC.ROAM_BLOCK_TAG)) do
			if b:IsDescendantOf(workspace) and b:GetAttribute("Zone") == 7 then blocks += 1; blocksArea += b.Size.X * b.Size.Z end
		end
		local share = box and (blocksArea / (box.Size.X * box.Size.Z)) or 1
		check(("PLAN 11 shoulder dressing only: %d tar pools with amber cubes (%d keep-outs, %.1f%% of the roam area, limit %g%%), %d ferns, %d bone piles; nothing on the lane"):format(#R.Props:GetChildren() > 0 and (function() local n = 0 for _, d in ipairs(R.Props:GetChildren()) do if d.Name:find("_Tar$") then n += 1 end end return n end)() or 0, blocks, share * 100, REG.BLOCKED_MAX * 100,
			(function() local n = 0 for _, d in ipairs(R.Props:GetChildren()) do if d.Name:find("_Frond$") then n += 1 end end return n end)(), (function() local n = 0 for _, d in ipairs(R.Props:GetChildren()) do if d.Name:find("^Bones_") and d.Name:find("_1$") then n += 1 end end return n end)()),
			blocks >= 2 and share <= REG.BLOCKED_MAX)
		local onLane = 0
		for _, d in ipairs(R.Props:GetDescendants()) do if d:IsA("BasePart") and math.abs(d.Position.X - CX) < 21 then onLane += 1 end end
		for _, d in ipairs(R.Ground:GetDescendants()) do if d:IsA("BasePart") and math.abs(d.Position.X - CX) < 21 then onLane += 1 end end
		check(("PLAN 11 nothing nearer the lane than abs(v) 21 in the props and ground cover (%d)"):format(onLane), onLane == 0)
		-- nothing solid inside the roam area above the floor (props with collision stay in the shoulder band)
		local solid = {}
		if box then
			local op = OverlapParams.new()
			for _, p in ipairs(workspace:GetPartBoundsInBox(CFrame.new(box.Position.X, 6, box.Position.Z), Vector3.new(box.Size.X - 0.2, 10, box.Size.Z - 0.2), op)) do
				if p.CanCollide and p:IsDescendantOf(W) and not (p.Name:find("^Pilaster") and p:IsDescendantOf(EW)) then table.insert(solid, p:GetFullName()) end -- (the end wall's pilasters stand 1 stud inside the box at Z 1631, as the six zones' do: the standard wall)
			end
		end
		check(("COLLISION: no solid part of zone 7 inside the roam area between Y 1 and 11 (%d)"):format(#solid), #solid == 0, table.concat(solid, ",", 1, math.min(#solid, 3)))
		-- blockers
		local nBlock, badBlock = 0, {}
		for _, root in ipairs({ R.Guards, EW:FindFirstChild("Guard"), GE:FindFirstChild("Guard") }) do
			for _, b in ipairs(root:GetChildren()) do
				nBlock += 1
				if not (b.CanCollide and not b.CanQuery and b.Transparency == 1 and CollectionService:HasTag(b, "HFB_Blocker") and top(b) >= 36) then table.insert(badBlock, b:GetFullName()) end
			end
		end
		check(("%d keep-off guards (room walls, throat, returns, bay mouth, the new end wall, zone 6's end wall pieces) tagged HFB_Blocker, CanCollide on, CanQuery off, >= 36 tall"):format(nBlock), #badBlock == 0 and nBlock >= 11, table.concat(badBlock, ",", 1, math.min(#badBlock, 3)))
		-- closed except the gate: 360 rays from the room centre
		do
			local origin = Vector3.new(CX, 10, g + 115)
			local misses, bad = 0, {}
			for deg = 0, 359 do
				local a = math.rad(deg)
				if not workspace:Raycast(origin, Vector3.new(math.sin(a), 0, math.cos(a)) * 120) then
					misses += 1
					local fromAxis, fromBack = math.min(deg, 360 - deg), math.abs(deg - 180)
					if not (fromAxis <= 26 or fromBack <= 26) then table.insert(bad, deg) end
				end
			end
			check(("the room is closed except the gate cone and the lane's end cone (%d rays reach 120 studs, %d outside the cones)"):format(misses, #bad), #bad == 0, table.concat(bad, ","))
			-- the new end wall really closes the far end: a ray down the lane from the gate hits it, not the sky
			local hit = workspace:Raycast(Vector3.new(CX, 10, g + 40), Vector3.new(0, 0, 400))
			check(("a ray down the lane from Z %d at Y 10 stops on the NEW end wall (its decoration or face, Z %g; face at %d), not the M6 wall and not open sky"):format(g + 40, hit and hit.Position.Z or -1, Z7.LANE_END_Z - 2), hit ~= nil and hit.Instance:IsDescendantOf(EW) and hit.Position.Z >= Z7.LANE_END_Z - 4.01 and hit.Position.Z <= Z7.LANE_END_Z - 2 + 0.01)
		end
		-- sight lines from gate 7 (eye Y 7): the zone's own pieces do not answer a ray (CanQuery off), so the line is tested against the walls it crosses: it must clear the wall top (Y 32) there
		do
			local eye = Vector3.new(CX, 7, g + 6)
			local function yAt(target, axis, v) local f = (v - eye[axis]) / (target[axis] - eye[axis]) return eye.Y + (target.Y - eye.Y) * f end
			local function sees(label, target, axis, v)
				local y = yAt(target, axis, v)
				check(("SIGHT from the gate (X %g, Y 7, Z %g): %s: the line to (%g, %g, %g) crosses the wall plane %s = %g at Y %.1f (wall top 32)"):format(eye.X, eye.Z, label, target.X, target.Y, target.Z, axis, v, y), y > 32)
			end
			sees("hero A (ribcage arch, left bay) shows over the left wall", Vector3.new(XL - 7, 57, g + 115), "X", XL)
			sees("hero B (skull cliff, right) shows over the right wall", Vector3.new(CX + 60 + 6, 66, g + 160 - 14), "X", XR + 2)
			sees("the Big Bag's upper body shows over the new end wall at the runway's end", Vector3.new(CX, 77, 1656 + 20), "Z", Z7.LANE_END_Z)
		end
		-- ---- coordinate sweep against Config.Zones
		do
			local bad = {}
			local function sweep(root, z0, z1, x0, x1, label)
				for _, d in ipairs(root:GetDescendants()) do
					if d:IsA("BasePart") then
						local lo, hi = d.Position - d.Size / 2, d.Position + d.Size / 2
						local rot = d.CFrame.Rotation ~= CFrame.new().Rotation
						if not rot and (zlo(d) < z0 - 0.01 or zhi(d) > z1 + 0.01 or xlo(d) < x0 - 0.01 or xhi(d) > x1 + 0.01) then table.insert(bad, label .. ":" .. d:GetFullName():gsub("^Workspace%.FlagWorld%.ZONE7%.", "")) end
					end
				end
			end
			local MX0 = (XL - 16 - 2 - 16) - 40
			sweep(R, g - 6, g + REG.ROOM_END, MX0 - 8, 2 * CX - MX0 + 8, "Region") -- g - 6: the gate's cracks stand 1 stud in front of the towers' zone 6 faces
			sweep(EW, Z7.LANE_END_Z - 6, Z7.LANE_END_Z, XL - 2, XR + 2, "EndWall7")
			sweep(GE, ZC.M5.LANE_END_Z - 5, ZC.M5.LANE_END_Z, XL - 2, XR + 2, "Z6GateEnds")
			sweep(HZ, g, g + REG.THROAT_LEN, LANE0, LANE1, "Hazard_7")
			check(("COORDINATES swept against Config.Zones (gateZ(7) %d, REGION, Z7.LANE_END_Z %d): %d parts outside their extents"):format(g, Z7.LANE_END_Z, #bad), #bad == 0, table.concat(bad, ",", 1, math.min(#bad, 4)))
		end
		-- ---- budgets
		do
			local nR, nEW, nGE, nHZ = partsOf(R), partsOf(EW), partsOf(GE), partsOf(HZ)
			local z6R = workspace.Zones.Z6.Region
			local tri = R:GetAttribute("Triangles") or 0
			local boxes = 0
			for _, d in ipairs(EW:GetDescendants()) do if d:IsA("BasePart") then boxes += 1 end end
			for _, d in ipairs(GE:GetDescendants()) do if d:IsA("BasePart") then boxes += 1 end end
			for _, d in ipairs(HZ:GetDescendants()) do if d:IsA("BasePart") then boxes += 1 end end
			print(("WorldZ7: parts Region %d, EndWall7 %d, Z6GateEnds %d (replaces %d of zone 6's), Hazard_7 %d; zone 6 Region %d"):format(nR, nEW, nGE, offEndParts, nHZ, partsOf(z6R)))
			check(("BUDGET Region %d parts <= 1000 (BuildZones' per-zone budget; zone 6 Region %d), all zone 7 pieces %d"):format(nR, partsOf(z6R), nR + nEW + nGE + nHZ), nR <= 1000 and nR + nEW + nGE + nHZ <= 1100)
			check(("BUDGET triangles about %d (Region as built, kit as modelled + 12 a box) + %d in the lane end and hazard <= 55,000 for a zone room (m6-plan Budget)"):format(tri, boxes * 12), tri + boxes * 12 <= 55000)
			local ids = {}
			for _, d in ipairs(R:GetDescendants()) do if d:IsA("MeshPart") then ids[d.MeshId] = true end end
			local nid = 0 for _ in pairs(ids) do nid += 1 end
			check(("BUDGET distinct MeshPart ids in zone 7: %d <= 6"):format(nid), nid <= 6)
			local neon = 0
			for _, d in ipairs(W:GetDescendants()) do if d:IsA("BasePart") and d.Material == Enum.Material.Neon then neon += 1 end end
			check(("BUDGET Neon parts %d <= 40"):format(neon), neon <= 40)
			check("STREAMING Region is Nonatomic like the six zones', Hazard_7 Atomic, the bays' hero parts stay in the Region", R.ModelStreamingMode == Enum.ModelStreamingMode.Nonatomic and HZ.ModelStreamingMode == Enum.ModelStreamingMode.Atomic)
		end
		-- ---- stud look
		do
			local bad, st = {}, 0
			for _, root in ipairs({ R, EW, GE }) do
				local a = StudLook.audit(root, { skip = function(d) return d.Material == Enum.Material.Neon or d:GetAttribute("HFB_Smooth") == true or d:GetAttribute("HFB_Kit") == true end })
				st += a.studded
				for _, b in ipairs(a.bad) do table.insert(bad, b:GetFullName()) end
			end
			local frac = 0
			for _, root in ipairs({ R, EW, GE }) do
				for _, d in ipairs(root:GetDescendants()) do
					if d:IsA("Part") and d.Shape == Enum.PartType.Block and d.Transparency < 1 and d.Material == Enum.Material.Plastic and not (near(d.Size.X, math.floor(d.Size.X + 0.5), 1e-3) and near(d.Size.Z, math.floor(d.Size.Z + 0.5), 1e-3)) and d.Size.Y >= 1 then frac += 1 end
				end
			end
			check(("STUD LOOK: %d studded Block parts, %d off the recipe (Plastic + legacy studs; no smooth blob, no terrain-like mesh: hills are stepped Block tiers) and %d with a fractional footprint"):format(st, #bad, frac), #bad == 0 and frac == 0, table.concat(bad, ",", 1, math.min(#bad, 3)))
			local hills = 0
			for _, d in ipairs(R.Mountains:GetChildren()) do if d:IsA("Folder") and d:GetAttribute("HFB_StepHill") then hills += 1 end end
			check(("HOUSE RULES: %d stepped fern hills (2 flat-topped studded tiers each), hero B stepped, hero A a stepped arch; no smooth hill mesh"):format(hills), hills >= 4 and (function() for _, d in ipairs(R.Mountains:GetDescendants()) do if d:IsA("MeshPart") then return false end end return true end)())
		end
		-- ---- z-fight: the whole shown world
		do
			local zf, nb, nskip = WK.zfight(0.1)
			zfPairs, zfBoxes, zfSkipped = zf, nb, nskip
			local mine, other = {}, 0
			for _, pr in ipairs(zf) do
				local a, b = pr[1]:GetFullName(), pr[2]:GetFullName()
				if a:find("FlagWorld.ZONE7", 1, true) or b:find("FlagWorld.ZONE7", 1, true) then table.insert(mine, a:gsub("^Workspace%.", "") .. " <-> " .. b:gsub("^Workspace%.", "") .. " " .. pr[3]) else other += 1 end
			end
			check(("Z-FIGHT sweep of the whole SHOWN world (%d boxes, %d rotated skipped): %d pairs involve zone 7 (the lane, the Baseplate-free floor, zone 6's wall pieces, the Big Bag included); %d elsewhere"):format(nb, nskip, #mine, other), #mine == 0, table.concat(mine, " ; ", 1, math.min(#mine, 3)))
			check("no Baseplate in the place", workspace:FindFirstChild("Baseplate") == nil)
		end
		-- ---- records for the report
		on.parts = partsOf(W)
	end)
end)
if not ok then check("ON section ran without an error", false, tostring(err)) end

-- ================================================================== OFF again: the exact M6 world
withHook("Flag_ZONE7", "off", function()
	FW.apply("ZONE7")
	local nB, hB = snapshot()
	local endBody2 = workspace.Zones.Z6.Region.Walls:FindFirstChild("End") and workspace.Zones.Z6.Region.Walls.End:FindFirstChild("Body_1")
	local back = true
	for d, cf in pairs(offBag) do if not (d.Parent and d.CFrame == cf) then back = false end end
	check(("OFF again: Workspace part count %d -> %d and the position hash match (the world is exactly the one before)"):format(nOff, nB), nB == nOff and near(hB, hOff, 1e-3), ("hash %.4f vs %.4f"):format(hB, hOff))
	check("OFF again: Workspace.FlagWorld gone, zone 6's end wall and blocker back under their old parent, every Big Bag part on its exact old CFrame",
		workspace:FindFirstChild("FlagWorld") == nil and endBody2 ~= nil and near(zlo(endBody2), ZC.M5.LANE_END_Z - 2) and workspace.Zones.Z6.Region.Guards:FindFirstChild("End") ~= nil and back and partsOf(workspace.Zones.Z6.Region.Walls.End) == offEndParts)
	local held = SS:FindFirstChild("FlagWorld") and SS.FlagWorld:FindFirstChild("_held")
	check("OFF again: ServerStorage.FlagWorld._held is empty or gone (nothing of the released world parked)", held == nil or #held:GetChildren() == 0)
	check("OFF again: ZONE7's pieces and directives are all back in ServerStorage.FlagWorld.ZONE7", Fw:FindFirstChild("Region") ~= nil and Fw:FindFirstChild("Hazard_7") ~= nil and Fw:FindFirstChild("EndWall7") ~= nil and Fw:FindFirstChild("EndWallHide") ~= nil)
end)
local leftovers = {}
for k in pairs(workspace:GetAttributes()) do if k:find("^HFB_Flag_") then table.insert(leftovers, k) end end
check("the check left no HFB_Flag_ hook behind", #leftovers == 0, table.concat(leftovers, ","))
table.insert(LOG, ("WorldZ7: %d passed, %d failed"):format(passes, fails))
print(LOG[#LOG])
workspace:SetAttribute("HFB_WorldZ7Log", table.concat(LOG, "\n")) -- read it, then clear it (workspace:SetAttribute("HFB_WorldZ7Log", nil)): nothing is left behind

-- REL75-WORLD-1: leave the place in its saved state (every Live = true flag's world shown, as a player's server makes it)
require(game.ServerStorage.DevSync:Clone()).run("LiveWorld.lua")
