if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Zone7Tables (M75-ZONES, scripter A, 2026-12-02; requirements/m7.5-contract.md sections 1, 2, 7; numbers m7-numbers.md 2.1; economy rows
-- m7.5-economy.md section 8 E1, E2, E5, E7, E8, E9; evidence team/verification/m75-zones.md). EDIT MODE, headless, holding the studio lock:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/Zone7Tables.lua")
-- Every zone-7 table in Config and every reader M75-ZONES moved onto the switch, read in BOTH worlds by forcing the flag with the Studio
-- hook HFB_Flag_ZONE7 ("off" / "on", put back exactly as found):
--   A  the tables: Z7 POWER / INCOME (E1), ROLL_ODDS[7] and the 7 x 7 ZONE_MIX (each row 100), the merge into POWER / INCOME (2.2), the
--      gate's end (gateZ(7), laneEndZ), Ids' second-creature parser, the upgrade costs of zone 7 (E2)
--   B  the readers, flag forced OFF (the six-zone game; REL75: ZONE7 is Live, off only by hook): count 6, Systems/Zones rows are the shipped six-column rows, the 36-id expected table, the gate
--      crossings stop at 6, Income gates a zone 7 creature to 0 (no error), bestZone / highestZone / specialPriceZone / specialLevelCap /
--      ZoneGoals stay within the six, SetZonesBeaten's parse refuses 7
--   C  the readers, flag ON: count 7, the seven-column rows, expected() splits a two-creature tier, crossing gate 7, Income 200K for z7_t1,
--      the special at B = 7, highestZone 7, day 7 / boss card of zone 7 = the FIRST creature, E7, E8, E9, the Titan pick (E5)
--   D  the skin rows: Names (zone 7 "Dino Studs", hazard 7 "Big Stomp", the ten from the approved sheets) and the Models stand-ins (both
--      skins, same shape, each draws a modelled boss of the body type in assets-src/models/m7/<id>.groups.json at its tier's height)
--   E  the Lucky Spin is untouched (SpinTable odds and picks; Systems/Spin validates 1..6)
-- Summary line: "Zone7Tables summary: <n> PASS, <m> FAIL".
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")

local pass, fail = 0, 0
local function check(label, ok, detail)
	if ok then pass += 1 else fail += 1 end
	print(("%s Zone7Tables %s%s"):format(ok and "PASS" or "FAIL", label, (detail ~= nil and not ok) and (" | " .. tostring(detail)) or ""))
end
local function try(label, fn)
	local ok, err = pcall(fn)
	if not ok then check(label .. " (errored)", false, err) end
end
local function j(v)
	local ok, s = pcall(HttpService.JSONEncode, HttpService, v)
	return ok and s or tostring(v)
end
local function sum(row) local s = 0; for _, v in ipairs(row) do s += v end; return s end
local function near(a, b, eps) return typeof(a) == "number" and typeof(b) == "number" and math.abs(a - b) <= (eps or 1e-9) end

local Config = require(RS.Shared.Config) :: any
local Ids = require(RS.Shared.Ids) :: any
local Z = Config.Zones

local HOOK = "HFB_Flag_ZONE7"
local hookBefore = workspace:GetAttribute(HOOK)
local function withFlag(v: string, fn)
	local old = workspace:GetAttribute(HOOK)
	workspace:SetAttribute(HOOK, v)
	local ok, err = pcall(fn)
	workspace:SetAttribute(HOOK, old)
	if not ok then error(err, 0) end
end

local ZonesSys = require(SSS.Systems.Zones) :: any
local Income = require(SSS.Systems.Income) :: any
local Rewards = require(SSS.Systems.Rewards) :: any
local okEv, Events = pcall(require, SSS.Systems.Events)
local okZG, ZoneGoals = pcall(require, SSS.Systems.ZoneGoals)

local P7 = { 25e6, 40e6, 65e6, 100e6, 150e6, 225e6 }
local I7 = { 200000, 400000, 800000, 1600000, 4000000, 12000000 } -- m7-numbers 2.1 (E1)

-- ---------------------------------------------------------------- A. the tables
try("A", function()
	local Z7 = Z.Z7
	local okP, okI, okM = true, true, true
	for t = 1, 6 do
		for _, id in ipairs(Ids.tierCreatures(7, t)) do
			if Z7.POWER[id] ~= P7[t] then okP = false end
			if Z7.INCOME[id] ~= I7[t] then okI = false end
			if Z.POWER[id] ~= Z7.POWER[id] or Z.INCOME[id] ~= Z7.INCOME[id] then okM = false end
		end
	end
	check("A1 (E1) Z7.INCOME = 200,000 / 400,000 / 800,000 / 1,600,000 / 4,000,000 / 12,000,000; each b row = its tier", okI, j(Z7.INCOME))
	check("A2 Z7.POWER = 25M / 40M / 65M / 100M / 150M / 225M; each b row = its tier", okP, j(Z7.POWER))
	check("A3 (2.2) the ten z7 rows are merged into Config.Zones.POWER and INCOME, each equal to Z7's", okM)
	check("A4 ROLL_ODDS[7] = 26, 24, 22, 17, 8.5, 2.5 (total 100); the shipped ROLL_ODDS still has six rows", j(Z7.ROLL_ODDS) == j({ 26, 24, 22, 17, 8.5, 2.5 }) and near(sum(Z7.ROLL_ODDS), 100) and #Z.ROLL_ODDS == 6)
	local okRows, bad = #Z7.ZONE_MIX == 7, {}
	for z, row in ipairs(Z7.ZONE_MIX) do
		if #row ~= 7 or not near(sum(row), 100, 1e-9) then okRows = false; table.insert(bad, z .. ":" .. sum(row)) end
	end
	for z, row in ipairs(Z.ZONE_MIX) do
		if #row ~= 6 or not near(sum(row), 100, 1e-9) then okRows = false; table.insert(bad, "shipped " .. z .. ":" .. sum(row)) end
	end
	check("A5 Z7.ZONE_MIX is 7 x 7, every row 100; the shipped ZONE_MIX stays 6 x 6, every row 100", okRows, table.concat(bad, ","))
	check("A6 zone 1 never shows a zone 7 visitor (ZONE_MIX[1][7] = 0); zone 6 shows one 3%; zone 7 keeps 68.8", Z7.ZONE_MIX[1][7] == 0 and Z7.ZONE_MIX[6][7] == 3 and Z7.ZONE_MIX[7][7] == 68.8)
	check("A7 the gate's end: gateZ(7) = 1436 (one formula), room to 1636 = Z7.LANE_END_Z = laneEndZ(on); laneEndZ(off) 1436; bigBagShift 200 / 0",
		Z.gateZ(7) == 1436 and Z7.LANE_END_Z == Z.gateZ(7) + Z.REGION.ROOM_END and Z.laneEndZ(true) == 1636 and Z.laneEndZ(false) == 1436
			and Z.bigBagShift(true) == 200 and Z.bigBagShift(false) == 0)
	local bad2 = {}
	for t = 1, 4 do
		local a, b, k = Ids.parseCreature(("z7_t%db"):format(t))
		if a ~= 7 or b ~= t or k ~= 2 then table.insert(bad2, t) end
	end
	check("A8 the id parser's second creature: z7_t1b..z7_t4b -> 7, t, 2; z7_t5b / z6_t1b nil; Ids.SECOND_TIERS[7] = Z7.SECOND_TIERS; SECOND_SHARE 0.5",
		#bad2 == 0 and Ids.parseCreature("z7_t5b") == nil and Ids.parseCreature("z6_t1b") == nil and j(Ids.SECOND_TIERS[7]) == j(Z7.SECOND_TIERS) and Z7.SECOND_SHARE == 0.5)
	local U = Config.Upgrades
	local total = 0
	for l = 1, 19 do total += U.COST(12e6, l) end
	check("A9 (E2) COST(200000, 1) = 6,000,000; COST(12e6, 1) = 360,000,000; COST(12e6, 19) = 61,042,461,530; 1 -> 20 for 12M = 244,928,708,591",
		U.COST(200000, 1) == 6000000 and U.COST(12e6, 1) == 360000000 and U.COST(12e6, 19) == 61042461530 and total == 244928708591,
		("%s %s %s %s"):format(tostring(U.COST(200000, 1)), tostring(U.COST(12e6, 1)), tostring(U.COST(12e6, 19)), tostring(total)))
	check("A10 READY_POWER = POWER.z7_t1 = 25M (ZoneGoals reads POWER)", Z7.READY_POWER == 25e6 and Z.POWER.z7_t1 == 25e6)
end)

-- ---------------------------------------------------------------- B. flag forced OFF: the six-zone game
local z7rec = { zonesBeaten = { 1, 7 }, bosses = { { uid = "x1", creatureId = "z7_t6", level = 3, spot = 1 }, { uid = "x2", creatureId = "z6_t2", level = 1, spot = 2 } } }
try("B", function()
	withFlag("off", function()
		check("B1 off: Config.Zones.count() 6 and Systems/Zones.count is the switch (6)", Z.count() == 6 and ZonesSys.count == Z.count and ZonesSys.count() == 6)
		local okRows = true
		for z = 1, 6 do
			if j(ZonesSys.mixRow(z)) ~= j(Z.ZONE_MIX[z]) or j(ZonesSys.oddsRow(z)) ~= j(Z.ROLL_ODDS[z]) then okRows = false end
			if ZonesSys.mixRow(z) == Z.ZONE_MIX[z] then okRows = false end -- a clone, never the shipped table itself
		end
		check("B2 off: Systems/Zones mixRow / oddsRow = the shipped six-column rows (cloned) for 1..6", okRows)
		local okExp, n, tot = true, 0, 0
		for z = 1, 6 do
			local e = ZonesSys.expected(z)
			local cnt, s = 0, 0
			for id, pct in pairs(e) do
				cnt += 1; s += pct
				local h, t = Ids.parseCreature(id)
				if not h or h > 6 or not near(pct, Z.ZONE_MIX[z][h] * Z.ROLL_ODDS[z][t] / 100, 1e-12) then okExp = false end
			end
			if cnt ~= 36 or not near(s, 100, 1e-9) then okExp = false end
			n += cnt; tot += s
		end
		check("B3 off: expected(z) = ZONE_MIX x ROLL_ODDS over the 36 (no zone 7 id), each zone 100", okExp, n .. " " .. tot)
		local g7 = Z.gateZ(7)
		local pre, post = Vector3.new(206, 3, g7 - 1), Vector3.new(206, 3, g7 + 1)
		check("B4 off: crossing gate 7's line is nothing (in or out); gate 6 still 6", ZonesSys.crossing(pre, post) == nil and ZonesSys.crossingHome(post, pre) == nil
			and ZonesSys.crossing(Vector3.new(206, 3, Z.gateZ(6) - 1), Vector3.new(206, 3, Z.gateZ(6) + 1)) == 6)
		local ok1, ps = pcall(Income.perSecond, "z7_t6", 5)
		local ok2, pb = pcall(Income.perSecond, "z7_t2b", 1)
		check("B5 off (contract 2.2 gate; Accept7 D1): Income for a zone 7 id is 0, baseOf nil, nothing errors (the rows ARE merged)",
			ok1 and ok2 and ps == 0 and pb == 0 and Income.baseOf("z7_t1") == nil and Z.INCOME.z7_t1 == 200000, tostring(ps) .. " " .. tostring(pb))
		check("B6 off: bestZone / highestZone / upgradeZone of a record holding a zone 7 boss and zone 7 beaten clamp to 6",
			Income.bestZone(z7rec) == 6 and Rewards.highestZone(z7rec) == 6 and Income.upgradeZone(z7rec) == 6, Income.bestZone(z7rec))
		local cap, capZone = Config.Upgrades.specialLevelCap({ 6 })
		check("B7 off: specialPriceZone(7, {7}) = 6; specialLevelCap({6}) = 18, nil (never points at zone 7); ({7}) = 20 (a beaten zone stays beaten)",
			Config.Upgrades.specialPriceZone(7, { 7 }) == 6 and cap == 18 and capZone == nil and select(1, Config.Upgrades.specialLevelCap({ 7 })) == 20)
		check("B8 off: ZoneGoals.zoneCount() 6; Config.ZoneGoals.threshold(7) nil; nextGoal(20e6, 1) = rebirth 2 at 20M",
			okZG and ZoneGoals.zoneCount() == 6 and Config.ZoneGoals.threshold(7) == nil and Config.ZoneGoals.nextGoal(20e6, 1).kind == "rebirth")
		check("B9 off: Config.Zones.isLive(7) false: SetZonesBeaten, Titan / Rush picks, Roam's world boxes and spawnTitan all refuse zone 7", Z.isLive(7) == false and Z.isLive(6) == true)
		local cards = Rewards.cards({}, 1000, 7)
		local bossCard
		for _, c in ipairs(cards) do if c.kind == "boss" then bossCard = c end end
		check("B10 off: the daily boss card asked for zone 7 gives zone 6's", bossCard == nil or Ids.homeZone(bossCard.creatureId) == 6, bossCard and bossCard.creatureId)
		if okEv and type(Events.titanCreatureWith) == "function" then
			local seen = {}
			for i = 0, 99 do seen[Events.titanCreatureWith(6, (i + 0.5) / 100)] = true end
			local n6 = 0
			for _ in pairs(seen) do n6 += 1 end
			check("B11 off: the Titan pick of zone 6 is z6_t4 / t5 / t6 as before (no second creature)", n6 == 3 and seen.z6_t4 and seen.z6_t5 and seen.z6_t6)
		else
			check("B11 Systems/Events loads in edit mode", false, Events)
		end
	end)
end)

-- ---------------------------------------------------------------- C. flag ON
try("C", function()
	withFlag("on", function()
		check("C1 on: count() 7, liveZones 1..7, Systems/Zones.count() 7", Z.count() == 7 and #Z.liveZones() == 7 and ZonesSys.count() == 7)
		local okRows = true
		for z = 1, 7 do
			if j(ZonesSys.mixRow(z)) ~= j(Z.Z7.ZONE_MIX[z]) or #ZonesSys.mixRow(z) ~= 7 then okRows = false end
		end
		check("C2 on: Systems/Zones mixRow(1..7) = the seven-column Z7 rows; oddsRow(7) = Z7.ROLL_ODDS; oddsRow(1..6) the shipped rows",
			okRows and j(ZonesSys.oddsRow(7)) == j(Z.Z7.ROLL_ODDS) and j(ZonesSys.oddsRow(3)) == j(Z.ROLL_ODDS[3]))
		local e7 = ZonesSys.expected(7)
		local cnt, s = 0, 0
		for _, pct in pairs(e7) do cnt += 1; s += pct end
		local p4 = Z.Z7.ZONE_MIX[7][7] * Z.Z7.ROLL_ODDS[4] / 100
		check("C3 on: expected(7) has 46 ids totalling 100; z7_t4 and z7_t4b each half of tier 4's 68.8 x 17 / 100; z7_t5 whole",
			cnt == 46 and near(s, 100, 1e-9) and near(e7.z7_t4, p4 / 2, 1e-12) and near(e7.z7_t4b, p4 / 2, 1e-12) and near(e7.z7_t5, Z.Z7.ZONE_MIX[7][7] * 8.5 / 100, 1e-12) and e7.z7_t5b == nil,
			cnt .. " " .. s)
		local e1 = ZonesSys.expected(1)
		check("C4 on: zone 1 never rolls zone 7 (expected(1) z7 shares 0)", (e1.z7_t1 or 0) == 0 and (e1.z7_t6 or 0) == 0)
		local g7 = Z.gateZ(7)
		check("C5 on: crossing gate 7's line inward = 7, homeward = 7", ZonesSys.crossing(Vector3.new(206, 3, g7 - 1), Vector3.new(206, 3, g7 + 1)) == 7
			and ZonesSys.crossingHome(Vector3.new(206, 3, g7 + 1), Vector3.new(206, 3, g7 - 1)) == 7)
		check("C6 on: Income.baseOf z7_t1 200,000, z7_t2b 400,000 (b earns as its tier), z7_t6 12M (unscaled); perSecond(z7_t6, 1) 12M x EARN_SCALE = 8M (REL75-CASH)",
			Income.baseOf("z7_t1") == 200000 and Income.baseOf("z7_t2b") == 400000 and Income.baseOf("z7_t6") == 12e6 and near(Income.perSecond("z7_t6", 1), 12e6 * Config.Income.EARN_SCALE, 1e-6))
		local D = Config.Rewards.DAY7
		check("C7 on: bestZone 7; the special at B = 7 earns INCOME[z7_t4] (1.6M) x its mult; highestZone 7",
			Income.bestZone(z7rec) == 7 and Rewards.highestZone(z7rec) == 7 and near(Income.baseOf(Ids.SPECIAL, 7), 1.6e6 * D.INCOME_MULT, 1e-6), Income.baseOf(Ids.SPECIAL, 7))
		local cards = Rewards.cards({}, 1000, 7)
		local bossCard
		for _, c in ipairs(cards) do if c.kind == "boss" then bossCard = c end end
		check("C8 on: the daily boss card of zone 7 is the FIRST creature of its tier (z7_t<tier>, never a b)", bossCard == nil or (Ids.homeZone(bossCard.creatureId) == 7 and select(3, Ids.parseCreature(bossCard.creatureId)) == nil), bossCard and bossCard.creatureId)
		local a1, b1 = Config.Upgrades.specialLevelCap({ 7 }, 7)
		local a2, b2 = Config.Upgrades.specialLevelCap({ 6 }, 7)
		local a3, b3 = Config.Upgrades.specialLevelCap({ 6 }, 6)
		local a4, b4 = Config.Upgrades.specialLevelCap({ 6 })
		check("C9 (E7) specialLevelCap({7}, 7) = 20, nil; ({6}, 7) = 18, 7; ({6}, 6) = 18, nil; the default zoneCount is count() (= 7 here: 18, 7)",
			a1 == 20 and b1 == nil and a2 == 18 and b2 == 7 and a3 == 18 and b3 == nil and a4 == 18 and b4 == 7)
		check("C10 (E8) specialPriceZone(7, {7}) = 7 (the clamp is 1..count()); (7, {7}, 6) = 6; (2, {3, 7}) = 7",
			Config.Upgrades.specialPriceZone(7, { 7 }) == 7 and Config.Upgrades.specialPriceZone(7, { 7 }, 6) == 6 and Config.Upgrades.specialPriceZone(2, { 3, 7 }) == 7)
		local g1 = Config.ZoneGoals.nextGoal(20e6, 1, 7)
		local g2 = Config.ZoneGoals.nextGoal(20e6, 1, 6)
		local g3 = Config.ZoneGoals.nextGoal(25e6, 1, 7)
		local g4 = Config.ZoneGoals.nextGoal(20e6, 1)
		check("C11 (E9) nextGoal(20e6, 1, 7) = zone 7 at 25M; (20e6, 1, 6) = rebirth 2 at 20M; (25e6, 1, 7) = rebirth 2 at 20M; default zoneCount = count() (zone 7)",
			g1 and g1.kind == "zone" and g1.zone == 7 and g1.target == 25e6 and g2 and g2.kind == "rebirth" and g2.rebirth == 2 and g2.target == 20e6
				and g3 and g3.kind == "rebirth" and g3.target == 20e6 and g4 and g4.zone == 7, j({ g1, g2, g3, g4 }))
		check("C12 on: ZoneGoals.zoneCount() 7; threshold(7) = 25M (READY_POWER)", okZG and ZoneGoals.zoneCount() == 7 and Config.ZoneGoals.threshold(7) == Z.Z7.READY_POWER)
		-- E5: the Titan of a zone 7 server
		if okEv and type(Events.titanCreatureWith) == "function" then
			local T = Config.Events.TITAN
			local tot = (T.TIER_ODDS[4] or 0) + (T.TIER_ODDS[5] or 0) + (T.TIER_ODDS[6] or 0)
			local count, N = {}, 2000
			for i = 0, N - 1 do
				local id = Events.titanCreatureWith(7, (i + 0.5) / N)
				count[id] = (count[id] or 0) + 1
			end
			local w4 = T.TIER_ODDS[4] / tot
			local ev = 0
			for t = 4, 6 do
				ev += (T.TIER_ODDS[t] / tot) * Z.INCOME[Ids.creature(7, t)] * T.INCOME_MULT
			end
			check("C13 (E5) the Titan of zone 7: tier 4 picks z7_t4 / z7_t4b 50 / 50 (2,000 even points), tiers 5 / 6 the one creature; nothing else",
				math.abs((count.z7_t4 or 0) - N * w4 / 2) <= 2 and math.abs((count.z7_t4b or 0) - N * w4 / 2) <= 2 and (count.z7_t5 or 0) > 0 and (count.z7_t6 or 0) > 0
					and (count.z7_t4 or 0) + (count.z7_t4b or 0) + (count.z7_t5 or 0) + (count.z7_t6 or 0) == N, j(count))
			check("C14 (E5) the zone 7 Titan: r2 picks the second below SECOND_SHARE (z7_t4b at r2 0.25, z7_t4 at 0.75); Power x POWER_MULT 200M / 300M / 450M; EV x INCOME_MULT = 16.8M/s",
				Events.titanCreatureWith(7, 0.01, 0.25) == "z7_t4b" and Events.titanCreatureWith(7, 0.01, 0.75) == "z7_t4"
					and Z.POWER.z7_t4 * T.POWER_MULT == 200e6 and Z.POWER.z7_t5 * T.POWER_MULT == 300e6 and Z.POWER.z7_t6 * T.POWER_MULT == 450e6 and near(ev, 16.8e6, 1e-3), ev)
		end
		check("C15 on: isLive(7) true, isLive(8) false; Ids.rollable(count()) = 46", Z.isLive(7) and not Z.isLive(8) and #Ids.rollable(Z.count()) == 46)
	end)
end)

-- ---------------------------------------------------------------- D. the skin rows
local BODY = { z7_t1 = 1, z7_t1b = 2, z7_t2 = 4, z7_t2b = 6, z7_t3 = 3, z7_t3b = 1, z7_t4 = 4, z7_t4b = 3, z7_t5 = 5, z7_t6 = 1 } -- assets-src/models/m7/<id>.groups.json body_type
local NAMES = { z7_t1 = "Nip Raptor", z7_t1b = "Munch Fern", z7_t2 = "Bonk Dome", z7_t2b = "Swoop Ptero", z7_t3 = "Club Tail", z7_t3b = "Sail Back",
	z7_t4 = "Triple Horn", z7_t4b = "Spike Stego", z7_t5 = "Tower Neck", z7_t6 = "Rumble Rex" } -- requirements/m7-zone7-creatures.md (M7-Z7-OK)
try("D", function()
	local Skins = RS:FindFirstChild("Skins")
	local tmp = Instance.new("Folder")
	tmp.Name = "_Z7TablesSkins"
	local bb = Skins.brickbrawl:Clone()
	local st = Skins.stub:Clone()
	bb.Parent, st.Parent = tmp, tmp
	tmp.Parent = RS -- the clones sit where the real skins do relative to Shared (stub Names finds Shared three parents up)
	local ok, err = pcall(function()
		local NB, MB = require(bb.Names) :: any, require(bb.Models) :: any
		local NS, MS = require(st.Names) :: any, require(st.Models) :: any
		local badN = {}
		for id, nm in pairs(NAMES) do
			if NB.creatures[id] ~= nm then table.insert(badN, id) end
			if NS.creatures[id] ~= id then table.insert(badN, "stub " .. id) end
		end
		-- M75-MERGE rebase: sp_scrap landed in W2 (M75-UI Names, M75-SETUP Models)
		check("D1 Names: the ten zone 7 creatures as the approved sheets (brickbrawl), each its own id (stub); sp_scrap named (W2)", #badN == 0 and NB.creatures.sp_scrap ~= nil and NS.creatures.sp_scrap ~= nil, table.concat(badN, ","))
		check("D2 Names: zones[7] = Dino Studs, hazards[7] = Big Stomp (stub zone7 / hazard7); the six names unchanged",
			NB.zones[7] == "Dino Studs" and NB.hazards[7] == "Big Stomp" and NS.zones[7] == "zone7" and NS.hazards[7] == "hazard7" and #NB.zones == 7
				and NB.zones[6] == "Space Baseplate" and NB.hazards[6] == "Orbit Meteor" and NB.creatures.z6_t6 == "Star Golem")
		local badM = {}
		for _, pair in ipairs({ { "brickbrawl", MB }, { "stub", MS } }) do
			local C = pair[2].creatures
			for id, body in pairs(BODY) do
				local r = C[id]
				local _, tier = Ids.parseCreature(id)
				-- M75-MERGE rebase: M75-SETUP replaced the W1 stand-in rows with REAL rows (own model Boss_<id>, the groups.json body type)
				local _ = tier
				if not r or r.standIn ~= false or r.bodyType ~= body or (r.model ~= "Boss_" .. id and r.model ~= "Boss_" .. id .. "_stub") or type(r.groups) ~= "table" or typeof(r.heightStuds) ~= "number" then
					table.insert(badM, pair[1] .. ":" .. id)
				end
			end
		end
		check("D3 Models: the ten are REAL rows (standIn = false, model Boss_<id>, the groups.json body type), both skins (M75-SETUP)", #badM == 0, table.concat(badM, ","))
		local SkinMod = require(RS.Shared.Skin) :: any
		local diff = SkinMod.shapeDiff and SkinMod.shapeDiff({ creatures = MB.creatures, zones = NB.zones, hazards = NB.hazards, names = NB.creatures },
			{ creatures = MS.creatures, zones = NS.zones, hazards = NS.hazards, names = NS.creatures }, "brickbrawl", "stub") or {}
		check("D4 the two skins keep one shape (creature rows, zone / hazard / creature name keys)", #diff == 0, table.concat(diff, "; "))
	end)
	tmp:Destroy()
	if not ok then error(err, 0) end
end)

-- ---------------------------------------------------------------- E. the Lucky Spin
try("E", function()
	local ST = require(RS.Shared.SpinTable) :: any
	local odds = {}
	for _, o in ipairs(ST.ODDS) do table.insert(odds, { o.tier, o.percent }) end
	local picks = {}
	for _, r in ipairs({ 0, 0.2, 0.5, 0.6, 0.75, 0.8, 0.9, 0.93, 0.97, 0.98, 0.995, 0.999999 }) do table.insert(picks, ST.pick(r)) end
	local src = SSS.Systems:FindFirstChild("Spin")
	check("E1 the Lucky Spin is untouched: SpinTable odds 40 / 28 / 17 / 10 / 4 / 1, pick() at fixed points, Systems/Spin validates zone 1..6",
		j(odds) == j({ { 1, 40 }, { 2, 28 }, { 3, 17 }, { 4, 10 }, { 5, 4 }, { 6, 1 } }) and j(picks) == j({ 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6 })
			and src ~= nil and string.find((src :: any).Source, "Net.isInt(zone, 1, 6)", 1, true) ~= nil, j(picks))
end)

workspace:SetAttribute(HOOK, hookBefore)
check("Z the hook HFB_Flag_ZONE7 is back as found (" .. tostring(hookBefore) .. ")", workspace:GetAttribute(HOOK) == hookBefore)
print(("Zone7Tables summary: %d PASS, %d FAIL"):format(pass, fail))
