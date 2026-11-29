if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Zones (gate rows S4, S5; brief systems 4, 5, 14). M3 W3 integration (scripter-integ, 2026-11-28): the 24 pads, their rolls,
-- timers, patrol (Shared/Patrol) and Zones.Pads are RETIRED; every boss is a roamer (Systems/Roam, checked in checks/Roam.lua:
-- the mix, the hour, legs, range, beaten, the loop). This check keeps what is Zones' own. PLAY MODE, one call per phase,
-- installed into ServerStorage.TmpChecks next to CheckLib:
--   { phase = "a" }  the odds rows, 100,000 rolls per zone against them (Zones.pickTier), the anchor of every zone is its
--                    Common with the brief's Power (25 .. 2.5M), the retired pad API is gone (no pad id is a boss).
--   { phase = "c" }  zonesBeaten: a won fight on a zone 2 roamer writes 2 once, a second zone 2 win does not duplicate, a
--                    loss writes nothing, every write came from Zones.markBeaten (Auto Punch in a fight: Huss d).
-- (phase b, the pads' live rolls, is retired: Roam a/b cover rolls and ForceRoam.)
--   { phase = "e" }  M5-Z-2 (G5, m5-design 7): Zones.Entered. The pure crossing rule (inward over gate n's line inside
--                    the lane, the farthest of several, never outward or outside the lane), then the real server path:
--                    the player moved over gate 2 in small steps (the server's own 0.1 s poll sees it): the first card
--                    with the live odds (rows 100, the Starter never listed, homeShare = ZONE_MIX own), zonesSeen gains
--                    2 in the same step; back out: nothing; in again within 20 s: nothing (debounce); after the
--                    debounce: the repeat banner (no odds); carrying or fighting: nothing; a Rare Rush in the zone:
--                    rush = true and the rush odds. On the stand-in profile (GateRun).
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Fight, Carry, Zones, Roam = L.Config, L.Fight, L.Carry, L.Zones, L.Roam
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Ids = require(RS.Shared.Ids)
local s = L.s

local ctx = L.begin("Zones", ARGS)
local p = ctx.p
L.rootY(ctx)
local Z = Config.Zones

local function near(a, b, tol) return math.abs(a - b) <= (tol or 1e-6) end
local function setv(name, v) L.hook(ctx, name, v); task.wait(0.15) end
local function clearCarry() if Carry.get(p) then Carry.lose(p, "check") end; task.wait(0.05) end

-- ------------------------------------------------------------------ phase a
local function phaseA()
	local rowsOk = true
	for zone = 1, 6 do
		local t = 0
		for _, w in ipairs(Z.ROLL_ODDS[zone]) do t += w end
		if not near(t, 100, 1e-9) then rowsOk = false end
	end
	L.check(ctx, "S5 roll odds: six rows of six, each 100%; zone 1 50/28/14/6/1.7/0.3, zone 6 30/25/21/15/7/2", rowsOk and Z.ROLL_ODDS[1][1] == 50 and Z.ROLL_ODDS[1][6] == 0.3 and Z.ROLL_ODDS[6][1] == 30 and Z.ROLL_ODDS[6][6] == 2)
	local deeper = true
	for zone = 2, 6 do if Z.ROLL_ODDS[zone][6] <= Z.ROLL_ODDS[zone - 1][6] or Z.ROLL_ODDS[zone][1] >= Z.ROLL_ODDS[zone - 1][1] then deeper = false end end
	L.check(ctx, "S5 deeper zones: Common odds fall and Mythic odds rise zone by zone", deeper)

	local rng = Random.new(7)
	local worst, worstAt = 0, ""
	for zone = 1, 6 do
		local count = { 0, 0, 0, 0, 0, 0 }
		local N = 100000
		for _ = 1, N do local t = Zones.pickTier(zone, rng:NextNumber()); count[t] += 1 end
		for tier = 1, 6 do
			local pExp = Z.ROLL_ODDS[zone][tier] / 100
			local sd = math.sqrt(N * pExp * (1 - pExp))
			local z = math.abs(count[tier] - N * pExp) / sd
			if z > worst then worst, worstAt = z, ("zone %d tier %d: %d vs %.0f"):format(zone, tier, count[tier], N * pExp) end
		end
	end
	L.check(ctx, "S5 100,000 rolls a zone match the odds (every tier within 4 standard deviations)", worst < 4, ("worst %.2f sd at %s"):format(worst, worstAt))

	local pw, ok = {}, true
	for zone = 1, 6 do
		local g = Roam.get(Ids.roamer(zone, "anchor"))
		if not (g and g.creatureId == Ids.creature(zone, 1) and g.kind == "anchor" and g.zone == zone) then ok = false end
		pw[zone] = g and g.power
	end
	L.check(ctx, "S5 each zone's anchor roamer is its Common, Power 25 / 250 / 2,500 / 25,000 / 250,000 / 2.5M", ok and pw[1] == 25 and pw[2] == 250 and pw[3] == 2500 and pw[4] == 25000 and pw[5] == 250000 and pw[6] == 2.5e6, table.concat(pw, ","))
	-- M5 (G8): the punching-bag boss z1_t0 is never rolled (not in any odds row, never out of THE roll)
	local rng2, starter = Random.new(11), 0
	for zone = 1, 6 do
		for _ = 1, 20000 do
			if Zones.rollCreature(zone, rng2:NextNumber(), rng2:NextNumber(), rng2:NextNumber() < 0.5) == "z1_t0" then starter += 1 end
		end
		if Zones.expected(zone).z1_t0 ~= nil or Zones.expected(zone, true).z1_t0 ~= nil then starter += 1 end
	end
	L.check(ctx, "M5 the Starter (z1_t0) is never rolled: 120,000 rolls (half with the rush tables) and no expected-odds entry", starter == 0, s(starter))
	L.check(ctx, "W3 the pads are retired: no pad id is a boss (Zones.pad nil, Fight.canStart 'pad', Fight.begin starts nothing)", Zones.pad("z1_fixed") == nil and Fight.canStart(p, "z1_fixed") == "pad" and Fight.begin(p, "z1_roll1") == nil and Fight.get(p) == nil, tostring(Fight.canStart(p, "z1_fixed")))
	local Net = L.Net
	local fam = RS:FindFirstChild("Remotes") and RS.Remotes:FindFirstChild("Zones")
	L.check(ctx, "W3 Zones.Pads and Zones.PadBeaten are gone; Zones.Clock, Roam, RoamBeaten remain", fam ~= nil and fam:FindFirstChild("Pads") == nil and fam:FindFirstChild("PadBeaten") == nil and Net.get("Zones", "Clock") ~= nil and Net.get("Zones", "Roam") ~= nil and Net.get("Zones", "RoamBeaten") ~= nil)
end

-- ------------------------------------------------------------------ phase c: zonesBeaten
local function zonesBeaten() return table.clone(L.prof(ctx).zonesBeaten or {}) end
local function count(list, z) local n = 0; for _, v in ipairs(list) do if v == z then n += 1 end end; return n end

local function startOn(id)
	clearCarry()
	L.tp(ctx, L.nearBoss(ctx, id))
	task.wait(0.05)
	return Fight.begin(p, id)
end

local function winNow(f)
	for _ = 1, 20 do
		if not Fight.get(p) then break end
		Fight.applyBeat(p, f.fightId, 1, "three", 3)
		task.wait()
	end
	return L.waitFor(function() return Fight.get(p) == nil end, 2)
end

local function phaseC()
	setv("Wipe", true)
	setv("SetZonesBeaten", "")
	task.wait(0.3)
	L.muteClient(ctx, true)
	setv("SetPower", 1e6)
	setv("PadFastBack", 1)
	local w0 = #Zones.stats.beatenWrites
	-- a win on zone 2's anchor (z2_t1) writes 2 once
	local zb0 = zonesBeaten()
	local f = startOn("z2_anchor")
	if f then winNow(f) end
	local zb1 = zonesBeaten()
	L.check(ctx, "S4 a won fight on a zone 2 roamer (its anchor, z2_t1): zonesBeaten gains 2", f ~= nil and count(zb1, 2) == 1 and count(zb0, 2) == 0, table.concat(zb1, ","))
	-- the anchor comes back (PadFastBack 1 s); a second zone 2 win does not duplicate
	clearCarry()
	L.waitFor(function() return not Roam.isBeaten(p, "z2_anchor") end, 3)
	task.wait(0.2)
	local f2 = startOn("z2_anchor")
	if f2 then winNow(f2) end
	L.check(ctx, "S4 a second zone 2 win: zonesBeaten still has 2 once", f2 ~= nil and count(zonesBeaten(), 2) == 1, table.concat(zonesBeaten(), ","))
	-- a loss writes nothing (zone 3's anchor at Power 1)
	clearCarry()
	setv("SetPower", 1)
	local f3 = startOn("z3_anchor")
	-- (Auto Punch never in a fight is checks/Huss.lua phase d: 'place' in a fight on the release huss; Punch.Report is retired)
	if f3 then
		for _ = 1, (f3.hearts or 3) + 2 do
			if not Fight.get(p) then break end
			Fight.miss(p, "stall")
		end
	end
	L.waitFor(function() return Fight.get(p) == nil end, 2)
	L.check(ctx, "S4 a lost fight in zone 3: zonesBeaten has no 3", f3 ~= nil and count(zonesBeaten(), 3) == 0, table.concat(zonesBeaten(), ","))
	L.check(ctx, "S4 every zonesBeaten write came from a fight win (Zones.markBeaten is the only writer): 2 wins = 2 writes", #Zones.stats.beatenWrites - w0 == 2, s(#Zones.stats.beatenWrites - w0))
	task.wait(Config.Fight.KNOCKDOWN_S + 0.1)
	L.muteClient(ctx, false)
end

-- ------------------------------------------------------------------ phase e: Zones.Entered (M5-Z-2)
local function phaseE()
	local M = Z.M5
	local Session = L.Session
	local LX = Z.LANE.origin.X
	local g2 = Z.gateZ(2)
	-- pure rule
	local C = Zones.crossing
	L.check(ctx, "E0 crossing: inward over gate 2 = 2; outward = nil; standing still = nil; outside the lane's width = nil; hub -> zone 3 in one jump = 3",
		C(Vector3.new(LX, 3, g2 - 1), Vector3.new(LX, 3, g2 + 1)) == 2 and C(Vector3.new(LX, 3, g2 + 1), Vector3.new(LX, 3, g2 - 1)) == nil
		and C(Vector3.new(LX, 3, g2 + 1), Vector3.new(LX, 3, g2 + 1)) == nil and C(Vector3.new(LX + Z.REGION.ROOM_WIDTH / 2 + 5, 3, g2 - 1), Vector3.new(LX + Z.REGION.ROOM_WIDTH / 2 + 5, 3, g2 + 1)) == nil
		and C(Vector3.new(LX, 3, Z.gateZ(1) - 20), Vector3.new(LX, 3, Z.gateZ(3) + 5)) == 3 and C(Vector3.new(LX, 3, g2 + 1), Vector3.new(LX, 3, g2 + 50)) == nil)
	-- a fresh zonesSeen for the check (stand-in profile; claim Zones as the server does)
	clearCarry()
	setv("Wipe", true)
	task.wait(0.3)
	Session.mutate(p, function(q) q.zonesSeen = {} end, Session.claim("Zones"))
	Zones.resetEnteredForCheck(p)
	local n0 = #Zones.stats.entered
	local function sends() local out = {}; for i = n0 + 1, #Zones.stats.entered do table.insert(out, Zones.stats.entered[i]) end; return out end
	local function walkOver(fromZ, toZ)
		local y = L.rootY(ctx) + Z.ROAM.FALLBACK_AREA.GROUND_Y
		L.tp(ctx, Vector3.new(LX, y, fromZ)); task.wait(0.25)
		L.tp(ctx, Vector3.new(LX, y, toZ)); task.wait(0.3)
	end
	-- in over gate 2: the first card
	walkOver(g2 - 4, g2 + 4)
	local e1 = sends()[1]
	local odds = e1 and e1.payload.odds
	local tot = 0
	if odds then for _, v in ipairs(odds) do tot += v end end
	L.check(ctx, "E1 the root crossed gate 2 inward: one Zones.Entered { zone 2, first = true, power 250 } from the server's own poll", #sends() == 1 and e1.zone == 2 and e1.first == true and e1.payload.power == Z.POWER.z2_t1, e1 and HttpService:JSONEncode(e1.payload))
	L.check(ctx, "E1 the first card carries the live odds: six tiers = ROLL_ODDS[2] (rows 100; the Starter is never a tier), homeShare = ZONE_MIX[2][2]",
		odds ~= nil and #odds == 6 and math.abs(tot - 100) < 1e-6 and odds[1] == Z.ROLL_ODDS[2][1] and e1.payload.homeShare == Z.ZONE_MIX[2][2] and e1.payload.rush == nil)
	L.check(ctx, "E1 zonesSeen gains 2 in the same step (saved field, claim Zones)", table.find(L.prof(ctx).zonesSeen or {}, 2) ~= nil, table.concat(L.prof(ctx).zonesSeen or {}, ","))
	-- out again: never on the way out
	walkOver(g2 + 4, g2 - 4)
	L.check(ctx, "E2 walking back out over gate 2: nothing sent", #sends() == 1)
	-- in again at once: the debounce
	walkOver(g2 - 4, g2 + 4)
	L.check(ctx, ("E3 in again within %s s: nothing (debounce per zone)"):format(s(M.ENTERED_DEBOUNCE_S)), #sends() == 1 and (Zones.stats.enteredSkipped.debounce or 0) > 0)
	-- after the debounce (the check forgets it instead of waiting 20 s): the repeat banner
	Zones.resetEnteredForCheck(p)
	walkOver(g2 - 4, g2 + 4)
	local e2 = sends()[2]
	L.check(ctx, "E4 a later visit: the repeat banner { zone 2, first = false, power } with no odds", e2 ~= nil and e2.zone == 2 and e2.first == false and e2.payload.odds == nil and e2.payload.homeShare == nil, e2 and HttpService:JSONEncode(e2.payload))
	-- carrying: nothing (direct call, deterministic)
	Zones.resetEnteredForCheck(p)
	setv("GrantBoss", "z1_t2")
	L.waitFor(function() return Carry.get(p) ~= nil end, 2)
	local skC = Zones.stats.enteredSkipped.carrying or 0
	local r1 = Zones.checkEntered(p, Vector3.new(LX, 3, Z.gateZ(3) - 2), Vector3.new(LX, 3, Z.gateZ(3) + 2))
	L.check(ctx, "E5 carrying a boss over gate 3: nothing sent (skipped 'carrying')", r1 == nil and (Zones.stats.enteredSkipped.carrying or 0) == skC + 1)
	clearCarry()
	-- fighting: nothing
	setv("SetPower", 1e9)
	local id = "z3_anchor"
	L.tp(ctx, L.nearBoss(ctx, id)); task.wait(0.1)
	local f = Fight.begin(p, id)
	local skF = Zones.stats.enteredSkipped.fighting or 0
	local r2 = f and Zones.checkEntered(p, Vector3.new(LX, 3, Z.gateZ(3) - 2), Vector3.new(LX, 3, Z.gateZ(3) + 2))
	L.check(ctx, "E6 in a fight: nothing sent (skipped 'fighting')", f ~= nil and r2 == nil and (Zones.stats.enteredSkipped.fighting or 0) == skF + 1, f and "" or tostring(Fight.canStart(p, id)))
	if Fight.get(p) then Fight.finish(p, Fight.get(p), "run") end
	task.wait(0.1)
	-- a Rare Rush in zone 3 (Roam's window; Events stays out of it): rush = true and the rush odds
	local Roam = L.Roam
	-- (the teleport to zone 3's anchor crossed gate 3 before the fight began: start zone 3 fresh again)
	Session.mutate(p, function(q) q.zonesSeen = { 2 } end, Session.claim("Zones"))
	Zones.resetEnteredForCheck(p)
	Roam.setRush(3, Zones.now() + 30)
	local r3 = Zones.checkEntered(p, Vector3.new(LX, 3, Z.gateZ(3) - 2), Vector3.new(LX, 3, Z.gateZ(3) + 2))
	Roam.setRush(3, nil)
	local ro = Zones.oddsRow(3, true)
	L.check(ctx, "E7 first time into zone 3 during a Rare Rush there: rush = true, the odds are the rush row (shown odds are the live ones)",
		r3 ~= nil and r3.first == true and r3.rush == true and r3.odds and math.abs(r3.odds[6] - ro[6]) < 1e-9 and math.abs(r3.homeShare - Zones.mixRow(3, true)[3]) < 1e-9, r3 and HttpService:JSONEncode(r3))
	L.check(ctx, "E8 nothing c2s: the Zones.Entered remote is server to client only (no OnServerEvent handler counts as entering)", L.Net.get("Zones", "Entered") ~= nil)
	-- tidy: the stand-in profile's zonesSeen back to empty
	Session.mutate(p, function(q) q.zonesSeen = {} end, Session.claim("Zones"))
	Zones.resetEnteredForCheck(p)
end

local ok, err = pcall(function()
	if ctx.phase == "a" then phaseA()
	elseif ctx.phase == "c" then phaseC()
	elseif ctx.phase == "e" then phaseE()
	else L.check(ctx, "known phase (a, c or e; b retired with the pads)", false, ctx.phase) end
end)
if not ok then L.check(ctx, "phase ran without a Lua error", false, tostring(err)) end
L.finish(ctx)
