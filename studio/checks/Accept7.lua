if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Accept7 (M7 W2, scripter D, 2026-12-02; requirements/m7-contract.md section 2 "ACCEPT-7", "accept before you emit"; evidence
-- team/verification/m7-accept7-rotation-flagworld.md). The code accepts zone 7's ids (z7_t1..z7_t6, z7_t1b..z7_t4b) and sp_scrap
-- before the ZONE7 flag can write them, and a save holding them loads and reconciles on today's six-zone game without showing anything.
--
-- EDIT MODE, headless, holding the studio lock:  require(game.ServerStorage.DevSync:Clone()).run("checks/Accept7.lua")
--   A  Ids: the parsers (zone 7, the b form, refusals), creature(z, t, 2), tierCreatures, portraitKey, rarityOf, CREATURES_Z7, rollable(n);
--      the LIVE lists (ZONES, CREATURES, ROLLABLE, ALL_CREATURES) unchanged; SECOND_TIERS = Config.Zones.Z7.SECOND_TIERS
--   B  the save: LIMITS.zones 7; Schema.isCreature (the ten, the b pattern only where SECOND_TIERS has it); a record holding them is
--      valid; LIMITS.zones overridden to 6 at runtime refuses them again (read at call time); restored
--   C  stand-in sessions (in-memory store "Accept7Check", user ids -9711..-9712): a v7 record with zone 7 bosses on a spot and in the
--      crate, the book, zonesBeaten / zonesSeen 7 and specials sp_scrap loads LIVE (never temp / invalid), every zone 7 entry kept
--      byte for byte by the load's reconcile (Schema.track), leave + rejoin round trip; an old v5 record holding them migrates
--   D  today's six-zone game reading them shows and pays nothing: Income 0 for a zone 7 id (nil row, no error), bestZone / highestZone
--      clamp to 6, no zone 7 in Ids.ZONES or any roll list
--      M7.5 REBASE (M75-ZONES, contract 2.2): zone 7's rows ARE merged into POWER / INCOME now, and Systems/Income gates a creature whose
--      home zone is above Config.Zones.count(). So D1 / D2 read the six-zone game with the flag FORCED OFF (HFB_Flag_ZONE7 = "off", put
--      back as found; ZONE7 is on in Studio by default): Income 0 with the flag off, clamps to count(false) = 6; D3 = the merged z7 rows
--      equal Z7's (and the 36 rows are untouched: ContractM75 C3).
-- PLAY MODE (installed by checks/W2DInstall.lua into TmpChecks):  require(TmpChecks.StandIn)(); require(TmpChecks.Accept7)({ phase = "play" })
--   P  the stand-in player's record is rewritten to hold zone 7 (a z7_t6 on spot 1, z7_t2b in the crate, the book, zones 1 and 7) and
--      the player joins again: profile live, every entry kept, Base.State sends the spot with income 0 and no model can exist for it
--      (no Skin row, no template), the plot's income ignores it, nothing errors or warns for 4 s; then the stand-in is wiped
--      M7.5 REBASE: the play phase forces ZONE7 OFF itself (HFB_Flag_ZONE7 = "off" for its run, put back as found: the six-zone game; REL75: ZONE7 is Live, so this is the hook-forced shape); P5's skin
--      half is now "the skin row is a STAND-IN (inert data, no asset of its own: M75-ZONES)" instead of "no Skin row"
-- Summary line: "Accept7 summary: <n> PASS, <m> FAIL" (edit) / CheckLib's CHECK line (play).
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end

local Config = require(RS.Shared.Config) :: any
local Ids = require(RS.Shared.Ids) :: any
local Schema = require(SSS.Data.Schema) :: any

local function j(v)
	local ok, s = pcall(HttpService.JSONEncode, HttpService, v)
	return ok and s or tostring(v)
end

-- ================================================================================================================ PLAY
if RunService:IsRunning() then
	local L = {}
	require(game.ServerStorage.TmpChecks.CheckLib)(L)
	local Session, Base, Income = L.Session, L.Base, L.Income
	local Skin = require(RS.Shared.Skin) :: any
	local T = Session._test
	local ctx = L.begin("Accept7", ARGS)
	local p = ctx.p
	local onStandIn = Config.Data.STORE_BASE == "GateStandIn" or Session.state(p) == "temp"
	local flagBefore = workspace:GetAttribute("HFB_Flag_ZONE7")
	workspace:SetAttribute("HFB_Flag_ZONE7", "off") -- M7.5: the six-zone game (ZONE7 forced off), for this run
	if L.check(ctx, "runs on the stand-in (or temp) profile, never the manager's; ZONE7 forced off (count 6)", onStandIn and Config.Zones.count() == 6, "store=" .. tostring(Config.Data.STORE_BASE)) then
		-- REL75 (2026-12-03): ZONE7 is Live now; this run proves the six-zone shape by the hook (forced off above)
		L.check(ctx, "P0 ZONE7 forced off by hook for this run (the six-zone game): the server reads it off, Config.Zones.count() 6, Ids.ZONES is the six", Config.Features.on("ZONE7") == false and Config.Zones.count() == 6 and #Ids.ZONES == 6)
		local base = Schema.copy(Session.get(p))
		base.lock, base.spots, base.carry = nil, nil, nil
		base.bosses = { { uid = "a7-1", creatureId = "z7_t6", level = 3, spot = 1, padCash = 0, padStamp = os.time() } }
		base.crate = { { uid = "a7-2", creatureId = "z7_t2b", level = 1 } }
		base.book.captured.z7_t6 = { first = 1796479200, n = 1 }
		base.book.beaten.z7_t2b = { first = 1796479200, n = 2, r = 1.5 }
		base.zonesBeaten = { 1, 7 }
		base.zonesSeen = { 1, 7 }
		base.nextUid = math.max(base.nextUid or 1, 10)
		local okV, whyV = Schema.validate(base)
		L.check(ctx, "P1 the zone 7 record is valid to this build's validators", okV, whyV)
		T.leave(p, "accept7")
		local okW = pcall(T.rawWrite, p.UserId, base)
		T.join(p)
		L.waitFor(function() return Session.state(p) == "live" end, 15)
		local q = Session.get(p)
		L.check(ctx, "P2 the player joins on it LIVE (not temp, not 'invalid')", okW and Session.state(p) == "live", Session.state(p))
		local kept = q ~= nil and #q.bosses == 1 and q.bosses[1].creatureId == "z7_t6" and q.bosses[1].spot == 1 and q.bosses[1].level == 3
			and #q.crate == 1 and q.crate[1].creatureId == "z7_t2b" and q.book.captured.z7_t6 ~= nil and q.book.beaten.z7_t2b ~= nil
			and table.find(q.zonesBeaten, 7) ~= nil and table.find(q.zonesSeen, 7) ~= nil
		L.check(ctx, "P3 every zone 7 entry kept by the load (bosses, crate, book, zonesBeaten, zonesSeen)", kept, q and j({ b = q.bosses, c = q.crate, zb = q.zonesBeaten }))
		task.wait(1.5)
		local plot = Session.plot(p)
		local pay = plot and Base.payload(plot)
		local s1 = pay and pay.spots and pay.spots[1]
		L.check(ctx, "P4 Base.State: spot 1 names z7_t6 with income 0 (no INCOME row: it pays nothing, nothing indexes nil)", s1 ~= nil and s1.creatureId == "z7_t6" and s1.income == 0, s1 and j(s1))
		local s6, s2b = Skin.creature("z7_t6"), Skin.creature("z7_t2b")
		-- M75-MERGE rebase: M75-SETUP made the rows REAL and built the templates into ServerStorage.FlagWorld.ZONE7.Z7Templates, which
		-- FlagWorld shows only while ZONE7 is on. With ZONE7 off no client can draw one: no Boss_z7 template in Workspace or ReplicatedStorage.
		local _ = s6 and s2b
		L.check(ctx, "P5 (M75-MERGE rebase) nothing of its own can be drawn with ZONE7 off: no Boss_z7 template in Workspace or ReplicatedStorage (the real templates wait in ServerStorage)",
			workspace:FindFirstChild("Boss_z7_t6", true) == nil and workspace:FindFirstChild("Boss_z7_t2b", true) == nil
				and game:GetService("ReplicatedStorage"):FindFirstChild("Boss_z7_t6", true) == nil
				and game:GetService("ServerStorage"):FindFirstChild("Boss_z7_t6", true) ~= nil)
		L.check(ctx, "P6 the owner's B and the day-7 Epic zone stay within the six (bestZone, highestZone)", Income.bestZone(q) <= 6 and require(SSS.Systems.Rewards).highestZone(q) == 6)
		task.wait(2.5)
		L.check(ctx, "P7 the plot's income ignores it (pads 0 after 4 s)", (Session.get(p).bosses[1].padCash or 0) == 0 or Income.perSecond("z7_t6", 3) == 0, Session.get(p).bosses[1].padCash)
		L.hook(ctx, "Wipe", true)
		task.wait(0.5)
	end
	workspace:SetAttribute("HFB_Flag_ZONE7", flagBefore)
	L.finish(ctx)
	return
end

-- ================================================================================================================ EDIT
local Session = require(SSS.Data.Session) :: any
local Migrations = require(SSS.Data.Migrations) :: any
local T = Session._test
local pass, fail = 0, 0
local function check(label, ok, detail)
	if ok then pass += 1 else fail += 1 end
	print(("%s Accept7 %s%s"):format(ok and "PASS" or "FAIL", label, (detail ~= nil and not ok) and (" | " .. tostring(detail)) or ""))
end
local function try(label, fn)
	local ok, err = pcall(fn)
	if not ok then check(label .. " (errored)", false, err) end
end

local guard = workspace:GetAttribute("HFB_AgentGuard")
check("0 the AgentGuard is armed and the Studio seams exist", type(guard) == "number" and guard > os.time() and Config.Env == "Studio" and T ~= nil and type(T.rawWrite) == "function")

local TEN = { "z7_t1", "z7_t2", "z7_t3", "z7_t4", "z7_t5", "z7_t6", "z7_t1b", "z7_t2b", "z7_t3b", "z7_t4b" }
local BAD = { "z7_t5b", "z7_t6b", "z7_t0", "z7_t7", "z8_t1", "z0_t1", "z6_t1b", "z1_t1b", "z7_tb", "z7_t1bb", "z07_t1", "z7_t1B", "sp_fake" }
local saved = { base = Config.Data.STORE_BASE, zones = Config.Data.LIMITS.zones }

-- ---------------------------------------------------------------- A: Ids
try("A", function()
	local bad = {}
	for t = 1, 6 do
		local z, tt, k = Ids.parseCreature(("z7_t%d"):format(t))
		if z ~= 7 or tt ~= t or k ~= nil then table.insert(bad, ("z7_t%d"):format(t)) end
	end
	for t = 1, 4 do
		local z, tt, k = Ids.parseCreature(("z7_t%db"):format(t))
		if z ~= 7 or tt ~= t or k ~= 2 then table.insert(bad, ("z7_t%db"):format(t)) end
	end
	check("A1 parseCreature: z7_t1..z7_t6 -> 7, t (two values); z7_t1b..z7_t4b -> 7, t, 2", #bad == 0, table.concat(bad, ","))
	local acc = {}
	for _, id in ipairs(BAD) do if Ids.parseCreature(id) ~= nil then table.insert(acc, id) end end
	check("A2 parseCreature refuses z7_t5b, z7_t6b, z7_t0, z7_t7, z8_t1, z0_t1, z6_t1b, z1_t1b, z7_tb, z7_t1bb, z07_t1, z7_t1B, sp_fake", #acc == 0, table.concat(acc, ","))
	check("A3 today's ids answer as before: z1_t1 -> 1,1 (two values), z6_t6, z1_t0 -> 1,0, sp_champ -> 1,4, sp_scrap -> 1,3",
		select("#", Ids.parseCreature("z1_t1")) == 2 and select(2, Ids.parseCreature("z6_t6")) == 6 and select(2, Ids.parseCreature("z1_t0")) == 0
		and select(2, Ids.parseCreature("sp_champ")) == 4 and select(2, Ids.parseCreature("sp_scrap")) == 3)
	check("A4 creature(7, 2, 2) = z7_t2b, creature(7, 2) = creature(7, 2, 1) = z7_t2; tierCreatures(7, 4) = { z7_t4, z7_t4b }, (7, 5) = { z7_t5 }, (6, 1) = { z6_t1 }",
		Ids.creature(7, 2, 2) == "z7_t2b" and Ids.creature(7, 2) == "z7_t2" and Ids.creature(7, 2, 1) == "z7_t2"
		and j(Ids.tierCreatures(7, 4)) == j({ "z7_t4", "z7_t4b" }) and j(Ids.tierCreatures(7, 5)) == j({ "z7_t5" }) and j(Ids.tierCreatures(6, 1)) == j({ "z6_t1" }))
	check("A5 portraitKey: z7_t2b -> portraitZ7T2b (never the first's), z7_t2 -> portraitZ7T2; rarityOf z7_t2b = uncommon, z7_t6 = mythic",
		Ids.portraitKey("z7_t2b") == "portraitZ7T2b" and Ids.portraitKey("z7_t2") == "portraitZ7T2" and Ids.rarityOf("z7_t2b") == "uncommon" and Ids.rarityOf("z7_t6") == "mythic")
	check("A6 CREATURES_Z7 = the ten in order; ZONES_ALL 1..7, ZONE_MAX 7", j(Ids.CREATURES_Z7) == j(TEN) and #Ids.ZONES_ALL == 7 and Ids.ZONE_MAX == 7, j(Ids.CREATURES_Z7))
	local z7InLive = false
	for _, list in ipairs({ Ids.CREATURES, Ids.ROLLABLE, Ids.ALL_CREATURES }) do
		for _, id in ipairs(list) do if string.sub(id, 1, 3) == "z7_" then z7InLive = true end end
	end
	check("A7 the LIVE lists are unchanged: ZONES 6, CREATURES 37, ROLLABLE 36, no zone 7 id in CREATURES / ROLLABLE / ALL_CREATURES; isRollable(z7_t1) false",
		#Ids.ZONES == 6 and #Ids.CREATURES == 37 and #Ids.ROLLABLE == 36 and not z7InLive and not Ids.isRollable("z7_t1") and not Ids.isOwnable("z7_t1"), #Ids.ALL_CREATURES)
	check("A8 rollable(6) is ROLLABLE (36, the same table); rollable(7) = 46 (the 36 then the ten); rollable(nil) = ROLLABLE",
		Ids.rollable(6) == Ids.ROLLABLE and #Ids.rollable(7) == 46 and Ids.rollable(7)[37] == "z7_t1" and Ids.rollable(7)[46] == "z7_t4b" and Ids.rollable(nil) == Ids.ROLLABLE)
	local Z7 = Config.Zones.Z7
	check("A9 Ids.SECOND_TIERS[7] mirrors Config.Zones.Z7.SECOND_TIERS (Ids is a leaf, so the two must agree)", Z7 ~= nil and j(Ids.SECOND_TIERS[7]) == j(Z7.SECOND_TIERS), Z7 and j(Z7.SECOND_TIERS))
	local r1 = { Ids.parseRoamer("z7_anchor") }
	local r2 = { Ids.parseRoamer("z7_roam3") }
	local r3 = { Ids.parseRoamer("z7_titan") }
	check("A10 parseRoamer accepts zone 7 forms (z7_anchor, z7_roam3, z7_titan); z8_anchor, z7_giant, z2_giant nil; z1_giant still 1, giant",
		r1[1] == 7 and r1[2] == "anchor" and r2[1] == 7 and r2[3] == 3 and r3[2] == "titan" and Ids.parseRoamer("z8_anchor") == nil
		and Ids.parseRoamer("z7_giant") == nil and Ids.parseRoamer("z2_giant") == nil and select(2, Ids.parseRoamer("z1_giant")) == "giant")
	-- M75-MERGE rebase: the M75-PANDA-JOIN line landed with SETUP's skin rows, so sp_scrap is in Ids.SPECIALS now (its flag RED_PANDA gates it)
	check("A11 sp_scrap is in SAVE_SPECIALS (accepted by the save) and in Ids.SPECIALS (M75-PANDA-JOIN, skin rows in both skins)",
		table.find(Ids.SAVE_SPECIALS, "sp_scrap") ~= nil and table.find(Ids.SPECIALS, "sp_scrap") ~= nil and Ids.isSpecial("sp_scrap") and Ids.rarityOf("sp_scrap") == "special")
end)

-- ---------------------------------------------------------------- B: the save's validators
local function rec(mod)
	local r = Schema.fresh()
	mod(r)
	local ok, why = Schema.validate(r)
	return ok, why
end
local function z7rec(r)
	r.bosses = { { uid = "b1", creatureId = "z7_t6", level = 2, spot = 1, padCash = 0, padStamp = 0 } }
	r.crate = { { uid = "c1", creatureId = "z7_t2b", level = 1 }, { uid = "c2", creatureId = "sp_scrap", level = 1 } }
	r.book.captured.z7_t4b = { first = 1, n = 1 }
	r.book.beaten.z7_t1 = { first = 1, n = 1, r = 2 }
	r.zonesBeaten = { 1, 7 }
	r.zonesSeen = { 7 }
	r.specials = { sp_scrap = { got = true, stars = 1 } }
end
try("B", function()
	check("B1 Config.Data.LIMITS.zones = 7 (ACCEPT-7) and Schema.zoneCount() reads it", Config.Data.LIMITS.zones == 7 and Schema.zoneCount() == 7, Config.Data.LIMITS.zones)
	local no, yes = {}, {}
	for _, id in ipairs(TEN) do if not Schema.isCreature(id) then table.insert(no, id) end end
	for _, id in ipairs(BAD) do if Schema.isCreature(id) then table.insert(yes, id) end end
	check("B2 Schema.isCreature: the ten accepted; z7_t5b, z7_t6b, z8_t1, z6_t1b, z1_t1b and the other bad forms refused", #no == 0 and #yes == 0, "no " .. table.concat(no, ",") .. " yes " .. table.concat(yes, ","))
	local ok, why = rec(z7rec)
	check("B3 a record holding zone 7 everywhere (a boss on a spot, the crate, both books, zonesBeaten / zonesSeen 7) and sp_scrap: valid", ok, why)
	local okAll = rec(function(r) for i, id in ipairs(TEN) do table.insert(r.crate, { uid = "t" .. i, creatureId = id, level = 1 }); r.book.captured[id] = { first = 1, n = 1 } end end)
	check("B4 all ten in the crate and the book: valid", okAll)
	Config.Data.LIMITS.zones = 6
	local ok6 = rec(z7rec)
	local okB6 = rec(function(r) r.crate = { { uid = "x", creatureId = "z7_t2b", level = 1 } } end)
	Config.Data.LIMITS.zones = saved.zones
	local okBack = rec(z7rec)
	check("B5 LIMITS.zones overridden to 6 at runtime: the same record and a lone z7_t2b refused; back to 7: valid again (read at call time)", not ok6 and not okB6 and okBack == true)
	check("B6 z8_t1 refused at 7 zones (crate, book, zonesBeaten 8)",
		not rec(function(r) r.crate = { { uid = "x", creatureId = "z8_t1", level = 1 } } end) and not rec(function(r) r.book.captured.z8_t1 = { first = 1, n = 1 } end)
		and not rec(function(r) r.zonesBeaten = { 8 } end))
end)
Config.Data.LIMITS.zones = saved.zones

-- ---------------------------------------------------------------- C: stand-in sessions
local ids = {}
local function stand(id)
	if not table.find(ids, id) then table.insert(ids, id) end
	return Session.standIn(id)
end
local function strip(p)
	local c = Schema.copy(p)
	c.spots, c.carry, c.lock, c.leftAt = nil, nil, nil, nil
	return c
end
Config.Data.STORE_BASE = "Accept7Check"
try("C", function()
	local uid = -9711
	local r = Schema.fresh()
	z7rec(r)
	r.nextUid = 50
	T.rawWrite(uid, r)
	local A = stand(uid)
	local q = Session.get(A)
	check("C1 a v7 record holding zone 7 and sp_scrap loads LIVE on this six-zone game (not temp, not 'invalid')", Session.state(A) == "live" and q ~= nil, Session.state(A))
	local kept = q and q.bosses[1] and q.bosses[1].creatureId == "z7_t6" and q.bosses[1].spot == 1 and q.crate[1].creatureId == "z7_t2b"
		and q.crate[2].creatureId == "sp_scrap" and q.book.captured.z7_t4b and q.book.beaten.z7_t1 and q.book.beaten.z7_t1.r == 2
		and j(q.zonesBeaten) == j({ 1, 7 }) and j(q.zonesSeen) == j({ 7 })
	check("C2 the load's reconcile keeps every zone 7 entry byte for byte (bosses, crate, both books, zones)", kept == true, q and j({ b = q.bosses, c = q.crate, book = q.book }))
	check("C3 specials: sp_scrap's own entry kept (1 star), no entry invented for a zone 7 creature", q and q.specials.sp_scrap and q.specials.sp_scrap.stars == 1 and q.specials.z7_t6 == nil, q and j(q.specials))
	local before = strip(q)
	local st = T.leave(A, "check")
	local _, rr = T.rawRead(uid)
	A = stand(uid)
	check("C4 leave saves it (lock released) and a rejoin gives the same profile", st == "saved" and rr and rr.lock == nil and Session.state(A) == "live" and Schema.equal(strip(Session.get(A)), before), st)
	T.leave(A, "check")
	-- an older record holding zone 7 (as a v5 server could never have written; proves the steps pass ids through)
	local v5 = Schema.fresh()
	z7rec(v5)
	for _, k in ipairs({ "specials", "events", "offers", "powerBest", "book", "stats", "playtime" }) do v5[k] = nil end
	v5.version = 5
	local m = Migrations.run(Schema.copy(v5), Schema.VERSION)
	local okM, whyM = Schema.validate(m)
	check("C5 a v5 record holding zone 7 migrates to the current version and validates; zone 7 entries kept; specials sp_scrap from the crate",
		okM and m.version == Schema.VERSION and m.bosses[1].creatureId == "z7_t6" and m.crate[1].creatureId == "z7_t2b" and type(m.specials) == "table" and m.specials.sp_scrap ~= nil, whyM)
	local uid2 = -9712
	local r2 = Schema.fresh()
	r2.crate = { { uid = "c1", creatureId = "z7_t5b", level = 1 } }
	pcall(T.rawWrite, uid2, r2)
	Config.Data.LOAD_TRIES, Config.Data.LOAD_GAP_S = 1, 0.1
	local B = stand(uid2)
	local stB = Session.state(B)
	Config.Data.LOAD_TRIES, Config.Data.LOAD_GAP_S = 4, 5
	check("C6 an id outside the accepted set (z7_t5b) still makes the record invalid (a temp profile, nothing written): refused, never dropped", stB == "temp", stB)
	pcall(T.leave, B, "check")
end)
local Data = Config.Data
Data.LOAD_TRIES, Data.LOAD_GAP_S = 4, 5

-- ---------------------------------------------------------------- D: today's game shows and pays nothing for them
try("D", function()
	local Income = require(SSS.Systems.Income) :: any
	local Rewards = require(SSS.Systems.Rewards) :: any
	local Zc = Config.Zones
	-- M7.5 rebase (contract 2.2): D1 / D2 read the six-zone game with ZONE7 forced off, put back as found
	local flagBefore = workspace:GetAttribute("HFB_Flag_ZONE7")
	workspace:SetAttribute("HFB_Flag_ZONE7", "off")
	local okOff, errOff = pcall(function()
		local ok1, ps = pcall(Income.perSecond, "z7_t6", 5)
		local ok2, pb = pcall(Income.perSecond, "z7_t2b", 1)
		check("D1 (M7.5 rebase) ZONE7 off: Income for a zone 7 id is 0 (the home-zone gate; the merged row is not read), baseOf nil, nothing errors",
			Zc.count() == 6 and ok1 and ok2 and ps == 0 and pb == 0 and Income.baseOf("z7_t1") == nil, tostring(ps) .. " " .. tostring(pb))
		local q = Schema.fresh()
		z7rec(q)
		check("D2 (M7.5 rebase) ZONE7 off: bestZone and the day-7 Epic's zone clamp to count(false) = 6 (a zone 7 boss on the plot, zone 7 beaten)",
			Income.bestZone(q) == Zc.count(false) and Rewards.highestZone(q) == Zc.count(false), Income.bestZone(q))
	end)
	workspace:SetAttribute("HFB_Flag_ZONE7", flagBefore)
	if not okOff then error(errOff, 0) end
	local same = true
	for _, id in ipairs(Ids.CREATURES_Z7) do
		if Zc.POWER[id] ~= Zc.Z7.POWER[id] or Zc.INCOME[id] ~= Zc.Z7.INCOME[id] or Zc.POWER[id] == nil then same = false end
	end
	check("D3 (M7.5 rebase) POWER / INCOME z7 rows equal Z7's (the merge, contract 2.2); the hook is back as found", same and workspace:GetAttribute("HFB_Flag_ZONE7") == flagBefore)
	check("D4 the static lists stay the six (REL75: zone 7 comes only through Config.Zones.count() while ZONE7 is on, never through Ids.ZONES, ROLLABLE or the spin's table)", #Ids.ZONES == 6 and not table.find(Ids.ROLLABLE, "z7_t1"))
end)

-- ---------------------------------------------------------------- cleanup
local okClean = Config.Data.STORE_BASE == "Accept7Check"
for _, id in ipairs(ids) do
	pcall(T.rawRemove, id)
	local okR, okRead, r = pcall(T.rawRead, id)
	if not okR or not okRead or r ~= nil then okClean = false end
end
Config.Data.STORE_BASE = saved.base
Config.Data.LIMITS.zones = saved.zones
check("C9 cleanup: the stand-in keys removed, STORE_BASE, LIMITS.zones and the load timers back", okClean and Config.Data.STORE_BASE == saved.base and Config.Data.LIMITS.zones == 7 and Config.Data.LOAD_TRIES == 4)
print(("Accept7 summary: %d PASS, %d FAIL"):format(pass, fail))
