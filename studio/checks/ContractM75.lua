if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- ContractM75 (M75-CT, tech-lead, 2026-12-02; requirements/m7.5-contract.md; evidence team/verification/m75-contract.md). EDIT MODE,
-- after a sync (a synced module is a fresh instance, so a plain require is fresh), holding the studio lock:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ContractM75.lua")
-- Prints "ContractM75: PASS|FAIL|PENDING <row>" and a summary line. PENDING = a later wave's line that is not in yet (named owner); it is
-- not a failure until the wave that owns it has merged (W1 end: S1, H1; W2 end: H2). No play, no profile. It sets the hooks
-- HFB_Flag_ZONE7 and HFB_Flag_SEASON for a moment and puts each back to the value it had; the FlagWorld probe (F) makes three
-- parts far from the world and destroys them.
--   A  the switch (contract 1): Config.Zones.count / zone7On / isLive / liveZones / mixRow / oddsRow / laneEndZ / bigBagShift, off and
--      on, by argument and by the HFB_Flag_ZONE7 hook; count 6 with the flag off and 7 on
--   B  zone 7's tables (contract 2, m7-numbers 2.1): POWER, INCOME (the corrected row), ROLL_ODDS[7], ZONE_MIX 7 x 7 (every row 100,
--      zone 1 never shows a zone 7 visitor), SECOND_TIERS = Ids', READY_POWER, LANE_END_Z = gate 7 + ROOM_END, every Z7 id resolves
--   C  nothing of the six-zone game changed, byte for byte: ROLL_ODDS, ZONE_MIX, POWER, INCOME (the 36, z1_t0, sp_champ, sp_giant);
--      POWER / INCOME carry no z7 key, or (after M75-ZONES's merge, S1) exactly the Z7 rows; Ids.ZONES / ROLLABLE / rollable(6)
--   D  the Lucky Spin untouched: SpinTable.ODDS 40/28/17/10/4/1, pick() at fixed points, Systems/Spin still validates zone 1..6
--   E  flags (contract 8): ZONE7, RED_PANDA, BAG7 exist, Studio on, Live ON since REL75 (2026-12-03, the manager), GATES -> team/verification/m75-gate.md; audit clean
--   F  FlagWorld's directive kinds (contract 4): Shift with Parts "*" (nested parts move and come back to the exact CFrame), Hide "*"
--   G  Big Stomp's row (contract 3): Config.Hazards.STOMP geometry: in the throat, prints never share an along slice, 24 of 36 clear
--   H  hooks the contract names (contract 7): StompForce (W1, M75-HZ via scripter A), PandaEvery (W2, M75-PANDA)
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")

local passed, failed, pending = 0, 0, 0
local function C(label, ok, detail)
	if ok then passed += 1 else failed += 1 end
	print(("ContractM75: %s %s%s"):format(ok and "PASS" or "FAIL", label, (detail ~= nil) and (" | " .. tostring(detail)) or ""))
end
local function P(label, owner)
	pending += 1
	print(("ContractM75: PENDING %s (owner: %s)"):format(label, owner))
end
local function try(label, fn)
	local ok, err = pcall(fn)
	if not ok then C(label .. " (errored)", false, err) end
end
local function j(v)
	local ok, s = pcall(HttpService.JSONEncode, HttpService, v)
	return ok and s or tostring(v)
end
local function sum(row) local s = 0; for _, v in ipairs(row) do s += v end; return s end
local function same(a, b) return j(a) == j(b) end

local Config = require(RS.Shared.Config) :: any
local Ids = require(RS.Shared.Ids) :: any
local Z = Config.Zones
local F = Config.Features

-- set a workspace hook for a moment and put back exactly what was there
local function withHook(name, value, fn)
	local key = "HFB_" .. name
	local old = workspace:GetAttribute(key)
	workspace:SetAttribute(key, value)
	local ok, err = pcall(fn)
	workspace:SetAttribute(key, old)
	if not ok then error(err, 0) end
end

-- ---------------------------------------------------------------- A. the switch
try("A", function()
	C("A1 the switch exists in Config.Zones (zone7On, count, isLive, liveZones, mixRow, oddsRow, laneEndZ, bigBagShift)",
		type(Z.zone7On) == "function" and type(Z.count) == "function" and type(Z.isLive) == "function" and type(Z.liveZones) == "function"
			and type(Z.mixRow) == "function" and type(Z.oddsRow) == "function" and type(Z.laneEndZ) == "function" and type(Z.bigBagShift) == "function"
			and Z.ZONE7_FLAG == "ZONE7")
	C("A2 off: count 6, liveZones 1..6, laneEndZ 1436 (= M5.LANE_END_Z), bigBagShift 0, isLive(7) false",
		Z.count(false) == 6 and same(Z.liveZones(false), { 1, 2, 3, 4, 5, 6 }) and Z.laneEndZ(false) == Z.M5.LANE_END_Z and Z.laneEndZ(false) == 1436
			and Z.bigBagShift(false) == 0 and Z.isLive(7, false) == false and Z.isLive(6, false) == true and Z.isLive(0, false) == false and Z.isLive(2.5, false) == false)
	C("A3 on: count 7, liveZones 1..7, laneEndZ 1636, bigBagShift 200, isLive(7) true, isLive(8) false",
		Z.count(true) == 7 and #Z.liveZones(true) == 7 and Z.laneEndZ(true) == 1636 and Z.bigBagShift(true) == 200 and Z.isLive(7, true) and not Z.isLive(8, true))
	local okOff = true
	for z = 1, 6 do
		if Z.mixRow(z, false) ~= Z.ZONE_MIX[z] or Z.oddsRow(z, false) ~= Z.ROLL_ODDS[z] then okOff = false end
	end
	C("A4 off: mixRow / oddsRow ARE the shipped rows (same tables) for 1..6; nil for 7", okOff and Z.mixRow(7, false) == nil and Z.oddsRow(7, false) == nil)
	local okOn = true
	for z = 1, 7 do
		if Z.mixRow(z, true) ~= Z.Z7.ZONE_MIX[z] then okOn = false end
		if z <= 6 and Z.oddsRow(z, true) ~= Z.ROLL_ODDS[z] then okOn = false end
	end
	C("A5 on: mixRow = the seven-column Z7 rows for 1..7; oddsRow = the shipped rows for 1..6 and Z7.ROLL_ODDS for 7", okOn and Z.oddsRow(7, true) == Z.Z7.ROLL_ODDS and Z.mixRow(8, true) == nil)
	local hookOff, hookOn = -1, -1
	withHook("Flag_ZONE7", "off", function() hookOff = Z.count() end)
	withHook("Flag_ZONE7", "on", function() hookOn = Z.count() end)
	C("A6 the server's answer follows the flag: HFB_Flag_ZONE7 off -> count() 6, on -> 7; unset = the configured Studio value", hookOff == 6 and hookOn == 7
		and Z.count() == (if F.on("ZONE7") then 7 else 6), ("off %s on %s now %s"):format(tostring(hookOff), tostring(hookOn), tostring(Z.count())))
	-- REL75 (2026-12-03): ZONE7 is Live now; the six-zone game stays reachable only by forcing the flag off (A6's hook row)
	C("A7 Live's answer is ON since REL75: Features.configured('ZONE7', 'Live') true, so a Live server counts 7 (forced off by hook it counts 6: A6)", F.configured("ZONE7", "Live") == true)
end)

-- ---------------------------------------------------------------- B. zone 7's tables
try("B", function()
	local Z7 = Z.Z7
	local P7 = { 25e6, 40e6, 65e6, 100e6, 150e6, 225e6 }
	local I7 = { 200000, 400000, 800000, 1.6e6, 4e6, 12e6 } -- m7-numbers 2.1 (TEAM CALL M75-2)
	local okP, okI = true, true
	for t = 1, 6 do
		for _, id in ipairs(Ids.tierCreatures(7, t)) do
			if Z7.POWER[id] ~= P7[t] then okP = false end
			if Z7.INCOME[id] ~= I7[t] then okI = false end
		end
	end
	local nP, nI = 0, 0
	for _ in pairs(Z7.POWER) do nP += 1 end
	for _ in pairs(Z7.INCOME) do nI += 1 end
	C("B1 Z7.POWER: 25M, 40M, 65M, 100M, 150M, 225M; the four b rows as their tier; ten rows", okP and nP == 10)
	C("B2 Z7.INCOME is m7-numbers 2.1: 200K, 400K, 800K, 1.6M, 4M, 12M; the b rows as their tier; ten rows (the stale spec row is gone)", okI and nI == 10, j(Z7.INCOME))
	C("B3 Z7.ROLL_ODDS = 26, 24, 22, 17, 8.5, 2.5 (100)", same(Z7.ROLL_ODDS, { 26, 24, 22, 17, 8.5, 2.5 }) and math.abs(sum(Z7.ROLL_ODDS) - 100) < 1e-9)
	local rowsOk, bad = #Z7.ZONE_MIX == 7, {}
	for z, row in ipairs(Z7.ZONE_MIX) do
		if #row ~= 7 or math.abs(sum(row) - 100) > 1e-9 then rowsOk = false; table.insert(bad, z .. "=" .. sum(row)) end
	end
	C("B4 Z7.ZONE_MIX is 7 x 7 and every row totals 100", rowsOk, table.concat(bad, ","))
	C("B5 zone 1 never shows a zone 7 visitor (ZONE_MIX[1][7] = 0); zone 6 shows one 3%; zone 7's own share 68.8", Z7.ZONE_MIX[1][7] == 0 and Z7.ZONE_MIX[6][7] == 3 and Z7.ZONE_MIX[7][7] == 68.8)
	C("B6 SECOND_TIERS { 1, 2, 3, 4 } = Ids.SECOND_TIERS[7]; SECOND_SHARE 0.5", same(Z7.SECOND_TIERS, { 1, 2, 3, 4 }) and same(Ids.SECOND_TIERS[7], Z7.SECOND_TIERS) and Z7.SECOND_SHARE == 0.5)
	C("B7 READY_POWER = POWER.z7_t1 (25M); LANE_END_Z = gateZ(7) + ROOM_END (1436 + 200); BIG_BAG_SHIFT 200",
		Z7.READY_POWER == Z7.POWER.z7_t1 and Z7.LANE_END_Z == Z.gateZ(7) + Z.M5.REGION.ROOM_END and Z.gateZ(7) == 1436 and Z7.BIG_BAG_SHIFT == 200)
	local okIds, badIds = #Ids.CREATURES_Z7 == 10, {}
	for _, id in ipairs(Ids.CREATURES_Z7) do
		local zz, tt = Ids.parseCreature(id)
		if zz ~= 7 or not tt or Z7.POWER[id] == nil or Z7.INCOME[id] == nil or Ids.portraitKey(id) == nil then okIds = false; table.insert(badIds, id) end
	end
	C("B8 the ten ids (z7_t1..t6, z7_t1b..t4b) parse to zone 7, have POWER and INCOME rows and a portrait key", okIds, table.concat(badIds, ","))
	C("B9 the b form only where it exists: z7_t5b, z7_t6b, z6_t1b are nil; z7_t2b -> 7, 2, 2", Ids.parseCreature("z7_t5b") == nil and Ids.parseCreature("z7_t6b") == nil
		and Ids.parseCreature("z6_t1b") == nil and select(3, Ids.parseCreature("z7_t2b")) == 2)
end)

-- ---------------------------------------------------------------- C. the six-zone game, byte for byte
try("C", function()
	local ODDS6 = { { 50, 28, 14, 6, 1.7, 0.3 }, { 46, 28, 15, 8, 2.5, 0.5 }, { 42, 28, 16, 10, 3.3, 0.7 }, { 38, 27, 18, 12, 4, 1 }, { 34, 26, 20, 13, 5.5, 1.5 }, { 30, 25, 21, 15, 7, 2 } }
	local MIX6 = { { 96.375, 3, 0.5, 0.1, 0.02, 0.005 }, { 20, 76.38, 3, 0.5, 0.1, 0.02 }, { 7, 20, 69.4, 3, 0.5, 0.1 }, { 2.5, 7, 20, 67, 3, 0.5 }, { 1, 2.5, 7, 20, 66.5, 3 }, { 0.5, 1, 2.5, 7, 20, 69 } }
	local POW6 = {
		z1_t1 = 25, z1_t2 = 40, z1_t3 = 65, z1_t4 = 100, z1_t5 = 150, z1_t6 = 225, z2_t1 = 250, z2_t2 = 400, z2_t3 = 650, z2_t4 = 1000, z2_t5 = 1500, z2_t6 = 2250,
		z3_t1 = 2500, z3_t2 = 4000, z3_t3 = 6500, z3_t4 = 10000, z3_t5 = 15000, z3_t6 = 22500, z4_t1 = 25000, z4_t2 = 40000, z4_t3 = 65000, z4_t4 = 100000,
		z4_t5 = 150000, z4_t6 = 225000, z5_t1 = 250000, z5_t2 = 400000, z5_t3 = 650000, z5_t4 = 1000000, z5_t5 = 1500000, z5_t6 = 2250000,
		z6_t1 = 2500000, z6_t2 = 4000000, z6_t3 = 6500000, z6_t4 = 10000000, z6_t5 = 15000000, z6_t6 = 22500000, z1_t0 = 10, sp_champ = 100, sp_giant = 40,
	}
	local INC6 = {
		z1_t1 = 1, z1_t2 = 2, z1_t3 = 4, z1_t4 = 8, z1_t5 = 20, z1_t6 = 60, z2_t1 = 9, z2_t2 = 18, z2_t3 = 36, z2_t4 = 72, z2_t5 = 180, z2_t6 = 540,
		z3_t1 = 68, z3_t2 = 140, z3_t3 = 270, z3_t4 = 540, z3_t5 = 1400, z3_t6 = 4000, z4_t1 = 540, z4_t2 = 1100, z4_t3 = 2200, z4_t4 = 4400, z4_t5 = 11000,
		z4_t6 = 32000, z5_t1 = 4400, z5_t2 = 8800, z5_t3 = 18000, z5_t4 = 35000, z5_t5 = 88000, z5_t6 = 260000, z6_t1 = 30000, z6_t2 = 60000, z6_t3 = 120000,
		z6_t4 = 240000, z6_t5 = 600000, z6_t6 = 1800000, z1_t0 = 0.5, sp_champ = 8, sp_giant = 8,
	}
	C("C1 ROLL_ODDS: the six shipped rows, byte for byte (and no seventh row)", same(Z.ROLL_ODDS, ODDS6) and #Z.ROLL_ODDS == 6)
	C("C2 ZONE_MIX: the six shipped six-column rows, byte for byte (76.38, 69.4, 67, 66.5, 69 as shipped)", same(Z.ZONE_MIX, MIX6) and #Z.ZONE_MIX == 6)
	local function splitCheck(live, want, z7)
		local okOld, z7keys, z7ok, other = true, 0, true, {}
		for k, v in pairs(want) do
			if live[k] ~= v then okOld = false; table.insert(other, k) end
		end
		for k, v in pairs(live) do
			if want[k] == nil then
				if z7[k] ~= nil then
					z7keys += 1
					if v ~= z7[k] then z7ok = false end
				else
					table.insert(other, k)
				end
			end
		end
		return okOld, z7keys, z7ok, other
	end
	for _, row in ipairs({ { "POWER", POW6, Z.Z7.POWER }, { "INCOME", INC6, Z.Z7.INCOME } }) do
		local okOld, n7, ok7, other = splitCheck(Z[row[1]], row[2], row[3])
		C(("C3 %s: the 36, z1_t0, sp_champ and sp_giant rows unchanged; no key but those and zone 7's"):format(row[1]), okOld and #other == 0, table.concat(other, ","))
		if n7 == 0 then
			P(("S1 %s holds no z7 row yet: the merge lands with the Income / Base home-zone gate and Accept7 D1 / D3 (contract 2.2)"):format(row[1]), "M75-ZONES, W1")
		else
			C(("S1 %s holds the ten z7 rows, each equal to Z7.%s (the merge, contract 2.2)"):format(row[1], row[1]), n7 == 10 and ok7, n7)
		end
	end
	C("C4 Ids live lists unchanged: ZONES 1..6, ROLLABLE 36, rollable(6) IS ROLLABLE, rollable(7) = 36 + the ten, ZONE_MAX 7",
		same(Ids.ZONES, { 1, 2, 3, 4, 5, 6 }) and #Ids.ROLLABLE == 36 and Ids.rollable(6) == Ids.ROLLABLE and #Ids.rollable(7) == 46 and Ids.ZONE_MAX == 7)
end)

-- ---------------------------------------------------------------- D. the Lucky Spin
try("D", function()
	local ST = require(RS.Shared.SpinTable) :: any
	local odds = {}
	for _, o in ipairs(ST.ODDS) do table.insert(odds, { o.tier, o.percent }) end
	local picks = {}
	for _, r in ipairs({ 0, 0.2, 0.5, 0.6, 0.75, 0.8, 0.9, 0.93, 0.97, 0.98, 0.995, 0.999999 }) do table.insert(picks, ST.pick(r)) end
	C("D1 SpinTable.ODDS 40 / 28 / 17 / 10 / 4 / 1 by tier and pick() at fixed points unchanged", same(odds, { { 1, 40 }, { 2, 28 }, { 3, 17 }, { 4, 10 }, { 5, 4 }, { 6, 1 } })
		and same(picks, { 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6 }), j(picks))
	local src = SSS:FindFirstChild("Systems") and SSS.Systems:FindFirstChild("Spin")
	local okSrc = src ~= nil and string.find((src :: any).Source, "Net.isInt(zone, 1, 6)", 1, true) ~= nil
	C("D2 Systems/Spin still validates the picked zone 1..6 (the spin never names zone 7; m7.5-plan 'Out')", okSrc)
end)

-- ---------------------------------------------------------------- E. flags
try("E", function()
	local okF = true
	for _, n in ipairs({ "ZONE7", "RED_PANDA", "BAG7" }) do
		local f = F.FLAGS[n]
		if not f or f.Studio ~= true or f.Live ~= true or F.GATES[n] ~= "team/verification/m75-gate.md" then okF = false end
	end
	C("E1 ZONE7, RED_PANDA, BAG7: Studio on, Live ON (REL75), GATES -> team/verification/m75-gate.md", okF)
	local probs = F.audit(F.FLAGS, F.GATES)
	C("E2 Features.audit: 0 problems", #probs == 0, table.concat(probs, "; "))
end)

-- ---------------------------------------------------------------- F. FlagWorld's directive kinds (edit mode, a probe on SEASON)
try("F", function()
	local FW = require(SSS.Systems.FlagWorld) :: any
	local FLAG = "SEASON" -- an M8+ flag with no world (Studio on, Live off): the probe never touches a real piece
	local root = SS:FindFirstChild(FW.STORE)
	local madeRoot = root == nil
	if not root then root = Instance.new("Folder"); root.Name = FW.STORE; root.Parent = SS end
	assert(root:FindFirstChild(FLAG) == nil, "ServerStorage.FlagWorld.SEASON already exists; the probe will not touch it")
	local box = Instance.new("Folder"); box.Name = FLAG; box.Parent = root
	local pm = Instance.new("Model"); pm.Name = "_CT75ShiftProbe"; pm.Parent = workspace
	local a = Instance.new("Part"); a.Name = "A"; a.Anchored = true; a.CanCollide = false; a.Transparency = 1; a.CFrame = CFrame.new(-4000, 900, -4000) * CFrame.Angles(0, 0.3, 0); a.Parent = pm
	local inner = Instance.new("Folder"); inner.Name = "Inner"; inner.Parent = pm
	local b = Instance.new("Part"); b.Name = "B"; b.Anchored = true; b.CanCollide = false; b.Transparency = 1; b.CFrame = CFrame.new(-3996, 900, -4000); b.Parent = inner
	local hm = Instance.new("Model"); hm.Name = "_CT75HideProbe"; hm.Parent = workspace
	local h = Instance.new("Part"); h.Name = "H"; h.Anchored = true; h.CanCollide = false; h.Transparency = 1; h.CFrame = CFrame.new(-4000, 900, -4010); h.Parent = hm
	local cfA, cfB = a.CFrame, b.CFrame
	local sh = Instance.new("Configuration"); sh.Name = "ShiftProbe"
	sh:SetAttribute("Root", "_CT75ShiftProbe"); sh:SetAttribute("Parts", "*"); sh:SetAttribute("Shift", Vector3.new(0, 0, 200)); sh.Parent = box
	local hd = Instance.new("Configuration"); hd.Name = "HideProbe"
	hd:SetAttribute("Root", "_CT75HideProbe"); hd:SetAttribute("Parts", "*"); hd:SetAttribute("Hide", true); hd.Parent = box
	local moved, held, back = false, false, false
	local ok, err = pcall(function()
		withHook("Flag_" .. FLAG, "off", function() FW.apply(FLAG) end) -- known start: not shown
		withHook("Flag_" .. FLAG, "on", function()
			FW.apply(FLAG)
			moved = a.CFrame == cfA + Vector3.new(0, 0, 200) and b.CFrame == cfB + Vector3.new(0, 0, 200)
			held = not h:IsDescendantOf(workspace)
		end)
		withHook("Flag_" .. FLAG, "off", function()
			FW.apply(FLAG)
			back = a.CFrame == cfA and b.CFrame == cfB and h.Parent == hm
		end)
	end)
	pm:Destroy(); hm:Destroy(); box:Destroy()
	local held2 = root:FindFirstChild(FW.HELD)
	if held2 and held2:FindFirstChild(FLAG) then held2[FLAG]:Destroy() end
	if held2 and #held2:GetChildren() == 0 then held2:Destroy() end
	if madeRoot and #root:GetChildren() == 0 then root:Destroy() end
	if not ok then error(err, 0) end
	C("F1 Shift with Parts '*': both probe parts (one nested in a Folder) move by Shift while shown", moved)
	C("F2 Hide with Parts '*': the probe part leaves Workspace while shown", held)
	C("F3 not shown: the exact built CFrames and the old parent are back; probe removed", back and workspace:FindFirstChild("_CT75ShiftProbe") == nil)
end)

-- ---------------------------------------------------------------- G. Big Stomp's row
try("G", function()
	local S = Config.Hazards.STOMP
	if S == nil then
		C("G1 Config.Hazards.STOMP exists (contract 3)", false)
		return
	end
	local SH = require(RS.Shared.Hazards) :: any
	local W, L = SH.LANE_WIDTH, SH.THROAT_LEN
	C("G1 STOMP = prints 3, across 12, along 8, warn 0.9, down 0.5, step 1.2, foot_h 6; ACROSS { 12, 0, -12 }, ALONG { 10, 0, -10 }",
		S.prints == 3 and S.print_across == 12 and S.print_along == 8 and S.warn_s == 0.9 and S.down_s == 0.5 and S.step_s == 1.2 and S.foot_h == 6
			and same(S.ACROSS, { 12, 0, -12 }) and same(S.ALONG, { 10, 0, -10 }))
	local inThroat, apart = true, true
	for k = 1, S.prints do
		if math.abs(S.ACROSS[k]) + S.print_across / 2 > W / 2 or math.abs(S.ALONG[k]) + S.print_along / 2 > L / 2 then inThroat = false end
		for m = k + 1, S.prints do
			if math.abs(S.ALONG[k] - S.ALONG[m]) < S.print_along then apart = false end
		end
	end
	C("G2 every print lies inside the 36 x 30 throat", inThroat)
	C("G3 no two prints share an along slice, so at any slice at most one 12-stud print: 24 of 36 clear, a way at least MIN_WAY wide", apart and W - S.print_across >= 24 and (W - S.print_across) / 2 >= Config.Hazards.MIN_WAY)
	C("G4 the cycle is prints x step_s = 3.6 s and warn + down fits in one step x prints (no print overlaps itself)", math.abs(S.prints * S.step_s - 3.6) < 1e-9 and S.warn_s + S.down_s < S.prints * S.step_s)
	C("G5 Hazards.toleranceFor caps at 80 studs/s (the Stampede's clamp): toleranceFor(94) = toleranceFor(80)", Config.Hazards.toleranceFor(94) == Config.Hazards.toleranceFor(80) and Config.Boosts.KEYS.walk.max == 80)
end)

-- ---------------------------------------------------------------- H. hooks
try("H", function()
	local H = (require(RS.Shared.TestHooks) :: any).HOOKS
	if H and H.StompForce then
		C("H1 StompForce is listed, kind config, type string", H.StompForce.kind == "config" and H.StompForce.type == "string")
	else
		P("H1 StompForce not listed yet", "M75-HZ sends the line; scripter A (M75-ZONES) lands it, W1")
	end
	if H and H.PandaEvery then
		C("H2 PandaEvery is listed, kind config, type number", H.PandaEvery.kind == "config" and H.PandaEvery.type == "number")
	else
		P("H2 PandaEvery not listed yet", "M75-PANDA, W2")
	end
end)

print(("ContractM75 summary: %d PASS, %d FAIL, %d PENDING"):format(passed, failed, pending))
