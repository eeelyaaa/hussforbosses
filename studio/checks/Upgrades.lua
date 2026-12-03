if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M2-11: gate row S9 (brief system 9): boss upgrades to level 20. PLAY MODE, installed into ServerStorage.TmpChecks:
--   { phase = "a" }  the curve against the brief's table (income multiplier and the cost of the next level at levels 1, 2,
--                    3, 5, 10, 15, 19, 20; the sum 1..20 = 20,411 x base at PACE-3 1.33, was 14,519); the Chomp Frog example $30, $40, $53; upgrades
--                    in play from level 1 to 20 (cash spent exactly, the pad settled at the old level first, Boss.Result
--                    level and nextCost, Base.State level); refusals (cash, cap, range, notYours, malformed, carried) with
--                    nothing changed; the bought-cash rule holds after spending; the level travels with a pick up and a
--                    move; funnel FirstBossUpgraded.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Carry, Base, Income, Session, Zones = L.Config, L.Carry, L.Base, L.Income, L.Session, L.Zones
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local Upgrades = require(SSS.Systems.Upgrades)
local Ids = require(RS.Shared.Ids)
local s = L.s

local ctx = L.begin("Upgrades", ARGS)
local p = ctx.p
L.rootY(ctx)
local function near(a, b, tol) return math.abs(a - b) <= (tol or 1e-6) end
local function prof() return Session.get(p) end
local plot = Session.plot(p)
local function spot(i) return Base.spotPart(plot, i) end
local function standAt(part) L.tp(ctx, L.onPart(ctx, part)); task.wait(0.05) end
local function at(i) return (Base.bossAt(prof(), i)) end
local function clearCarry() if Carry.get(p) then Carry.lose(p, "check") end; task.wait(0.05) end
local function setCash(n) L.hook(ctx, "SetCash", n); task.wait(0.2) end
local offset = 0
local function addTime(sec) offset += sec; L.hook(ctx, "ClockOffset", offset); task.wait(0.05) end

local parts = {}
for _, k in ipairs(Ids.SHOP_KEYS) do if Ids.isPass(k) then table.insert(parts, k .. "=off") end end
L.hook(ctx, "PassOwned", table.concat(parts, ","))
L.hook(ctx, "Wipe", true)
task.wait(0.5)

-- the curve on paper
-- PACE-3 (decisions.md PACE-3): COST_GROWTH 1.3 -> 1.33, costs exact 30 x 1.33^(L-1)
local rows = { { 1, 1.00, 30 }, { 2, 1.25, 39.9 }, { 3, 1.50, 53.067 }, { 5, 2.00, 93.870 }, { 10, 3.25, 390.648 }, { 15, 4.50, 1625.714 }, { 19, 5.50, 5086.872 } }
local bad = {}
for _, r in ipairs(rows) do
	local m = Config.Income.LEVEL_MULT(r[1])
	local c = Config.Upgrades.COST(1, r[1])
	if not near(m, r[2], 1e-9) or math.abs(c - r[3]) > 0.5 + 1e-9 then table.insert(bad, ("L%d x%s cost %s"):format(r[1], s(m), s(c))) end
end
L.check(ctx, "the brief's table: income x1.00 .. x5.50 and the next-level cost 30 .. 5,087 (x base, rounded to whole cash; PACE-3 1.33)", #bad == 0, table.concat(bad, "; "))
L.check(ctx, "level 20: x5.75 and no next cost (cap)", near(Config.Income.LEVEL_MULT(20), 5.75) and Config.Upgrades.COST(1, 20) == nil)
local exact = 0
for lv = 1, 19 do exact += 30 * Config.Upgrades.COST_GROWTH ^ (lv - 1) end
local rounded = 0
for lv = 1, 19 do rounded += Config.Upgrades.COST(1, lv) end
L.check(ctx, "PACE-3: growth 1.33; total 1 -> 20 = 20,411 x base (exact sum; whole-cash costs add to within $10)", Config.Upgrades.COST_GROWTH == 1.33 and math.floor(exact + 0.5) == 20411 and math.abs(rounded - 20411) <= 10, ("exact %s, rounded %s"):format(s(exact), s(rounded)))
L.check(ctx, "Chomp Frog (base $1): $30, then $40, then $53 (PACE-3)", Upgrades.cost("z1_t1", 1) == 30 and Upgrades.cost("z1_t1", 2) == 40 and Upgrades.cost("z1_t1", 3) == 53)
-- M5 G1: zone 3's incomes moved with the M5-D-1 tune (m5-economy s10: z3_t1 $60 -> $85), so the base is read from Config
do
	local inc = Config.Zones.INCOME.z3_t1
	L.check(ctx, ("a $%s base boss (z3_t1, Config.Zones.INCOME): $%s for level 2 (30 x base)"):format(s(inc), s(Config.Upgrades.COST(inc, 1))), Upgrades.cost("z3_t1", 1) == Config.Upgrades.COST(inc, 1) and Config.Upgrades.COST(inc, 1) == math.floor(30 * inc + 0.5))
end

-- in play
clearCarry()
Carry.begin(p, "z1_t1")
standAt(spot(1))
Base.tryPlace(p, 1)
local uid = at(1).uid
local before = s(prof().cash) .. "/" .. at(1).level
L.check(ctx, "no cash: refused 'cash', nothing changed", Upgrades.tryUpgrade(p, uid) == "cash" and s(prof().cash) .. "/" .. at(1).level == before)
addTime(100)
setCash(30)
local r1 = Upgrades.tryUpgrade(p, uid)
local b1 = at(1)
L.check(ctx, "with $30: level 2, cash 0, the pad settled at level 1 first ($100 x EARN_SCALE for 100 s, REL75-CASH)", r1 == nil and b1.level == 2 and near(prof().cash, 0) and near(b1.padCash, 100 * Config.Income.EARN_SCALE, 1), ("%s pad %s"):format(tostring(r1), s(b1.padCash)))
L.check(ctx, "funnel FirstBossUpgraded marked", (function() for _, e in ipairs(L.TestHooks.reports.funnel or {}) do if e.name == "FirstBossUpgraded" and e.userId == p.UserId then return true end end return false end)())
local pay = Base.payload(plot).spots[1]
L.check(ctx, "Base.State: level 2, income 1.25 x EARN_SCALE /s, nextCost 40 (PACE-3; price unscaled, REL75-CASH)", pay.level == 2 and near(pay.income, 1.25 * Config.Income.EARN_SCALE) and pay.nextCost == 40)
-- the bought-cash rule: spending earned cash first, boughtCash never above cash
L.hook(ctx, "SetBoughtCash", 39)
task.wait(0.2)
setCash(60)
local bc0 = prof().boughtCash
Upgrades.tryUpgrade(p, uid)
L.check(ctx, "spend $40 of $60 with $39 bought: earned spent first, boughtCash drops to cash ($20) (PACE-3 cost 40)", at(1).level == 3 and near(prof().cash, 20) and near(prof().boughtCash, math.min(bc0, 20)), ("cash %s bought %s"):format(s(prof().cash), s(prof().boughtCash)))
-- to level 20, each step costs exactly the curve
setCash(30000)
local spentOk = true
for lv = 3, 19 do
	local c0, cost = prof().cash, Upgrades.cost("z1_t1", lv)
	local w = Upgrades.tryUpgrade(p, uid)
	if w ~= nil or at(1).level ~= lv + 1 or not near(c0 - prof().cash, cost) then spentOk = false end
end
L.check(ctx, "levels 3 -> 20: each upgrade spends exactly the server's cost", spentOk and at(1).level == 20, at(1).level)
before = s(prof().cash) .. "/" .. at(1).level
L.check(ctx, "at level 20: refused 'cap', nothing changed", Upgrades.tryUpgrade(p, uid) == "cap" and s(prof().cash) .. "/" .. at(1).level == before)
-- refusals
Carry.begin(p, "z1_t2")
standAt(spot(2))
Base.tryPlace(p, 2)
local uid2 = at(2).uid
standAt(spot(9))
before = s(prof().cash) .. "/" .. at(2).level
L.check(ctx, "40 studs from the spot: refused 'range'", Upgrades.tryUpgrade(p, uid2) == "range" and s(prof().cash) .. "/" .. at(2).level == before)
standAt(spot(2))
L.check(ctx, "a uid that is not on the caller's spots: 'notYours'; malformed: 'bad'", Upgrades.tryUpgrade(p, "1-999999") == "notYours" and Upgrades.tryUpgrade(p, 42) == "bad" and Upgrades.tryUpgrade(p, ("x"):rep(80)) == "bad")
Base.tryPickUp(p, 2)
L.check(ctx, "a boss on the owner's head (picked up): refused 'state'", Upgrades.tryUpgrade(p, uid2) == "state")
standAt(spot(3))
Base.tryPlace(p, 3)
L.check(ctx, "the level travels with the boss: picked up from 2, placed on 3, still level 1 with the same uid; upgradable there", at(3) and at(3).uid == uid2 and at(3).level == 1 and Upgrades.tryUpgrade(p, uid2) == nil and at(3).level == 2)

-- TEAM CALL M6-ORC-ROO (Q-M6-SEC1 answered (c)): the day-7 special's level is capped by the highest zone EVER beaten (saved
-- zonesBeaten): 3 / 6 / 9 / 12 / 15 / 18 / 20 for zones 1..7 (M7 W1, TEAM CALL M7-CT-3; was 3 / 6 / 10 / 13 / 16 / 20), none beaten = 3.
-- With ZONE7 off (zone count 6) zone 6 gives 18 and capZone is nil: nobody is pointed at zone 7. The check keeps its own copy of the table, so it
-- fails (not errors) on code without the cap. At the cap: refused 'specialCap', nothing changed; Base.State carries levelCap,
-- capped, capZone. Over the cap: the level and income are kept, no upgrade until the cap passes it. Rebirth keeps zonesBeaten.
do
	local CAPS, NONE = { 3, 6, 9, 12, 15, 18, 20 }, 3
	local SP = Ids.SPECIAL
	local Rebirth = require(SSS.Systems.Rebirth)
	local UP = Config.Upgrades
	local hasFn = type(UP.specialLevelCap) == "function"
	local function lc(list, zc) if not hasFn then return nil, nil end return UP.specialLevelCap(list, zc) end
	local pure = {}
	for _, c in ipairs({ { nil, 3, 2 }, { {}, 3, 2 }, { { 1 }, 3, 2 }, { { 1, 2 }, 6, 3 }, { { 3 }, 9, 4 }, { { 1, 2, 3, 4 }, 12, 5 }, { { 5 }, 15, 6 }, { { 2, 6 }, 18, (if Config.Zones.count() >= Ids.ZONE_MAX then Ids.ZONE_MAX else nil) }, { { 9, "x", 0 }, 3, 2 },
		{ { 1, 2, 3, 4, 5, 6 }, 18, 7, 7 }, { { 6, 7 }, 20, nil, 7 }, { { 7 }, 20, nil }, { { 5 }, 15, 6, 99 } }) do
		local a, z = lc(c[1], c[4])
		if a ~= c[2] or z ~= c[3] then table.insert(pure, ("%s -> %s,%s want %s,%s"):format(L.s(c[1]), s(a), s(z), s(c[2]), s(c[3]))) end
	end
	L.check(ctx, "roo1 Config.Upgrades.specialLevelCap(zonesBeaten, zoneCount?): 3/6/9/12/15/18/20 by the highest zone beaten, none = 3; the zone that opens more is never above zoneCount (default Config.Zones.count(), M7.5: zone 6 -> 18, nil with ZONE7 off, 18, 7 on); zoneCount 7 -> 7; specialCapShown never below the level",
		hasFn and #pure == 0 and type(UP.specialCapShown) == "function" and select(1, UP.specialCapShown({ 1, 2 }, 15)) == 15 and select(2, UP.specialCapShown({ 1, 2 }, 15)) == 3
			and select(3, UP.specialCapShown({ 1, 2 }, 15)) == 6 and select(1, UP.specialCapShown({ 1, 2 }, 2)) == 6 and select(1, UP.specialCapShown({ 6 }, 20)) == 20, hasFn and table.concat(pure, "; ") or "no Config.Upgrades.specialLevelCap")
	clearCarry()
	L.hook(ctx, "GrantBoss", SP .. ",to=4")
	task.wait(0.3)
	local spb = at(4)
	standAt(spot(4))
	local function setLevel(n) Session.mutate(p, function(q) for _, b in ipairs(q.bosses) do if b.uid == spb.uid then b.level = n end end end); task.wait(0.05) end
	local function setBeaten(list) Session.setZonesBeatenForTest(p, list); task.wait(0.15) end
	local edges = {}
	for h = 0, 6 do
		local list = {}
		for z = 1, h do table.insert(list, z) end
		local cap = if h == 0 then NONE else CAPS[h]
		-- REL75 regression (2026-12-03): with ZONE7 Live, zone 6 beaten shows zone 7 as the zone that opens more (roo1's own rule)
		local nextZ = if h <= 1 then 2 elseif h < 6 then h + 1 elseif Config.Zones.count() >= Ids.ZONE_MAX then Ids.ZONE_MAX else nil
		setBeaten(list)
		setLevel(cap - 1)
		setCash(1e13)
		local below = Upgrades.tryUpgrade(p, spb.uid)
		local lvB = at(4) and at(4).level
		local c0 = prof().cash
		local atCap = Upgrades.tryUpgrade(p, spb.uid)
		local pay = Base.payload(plot).spots[4]
		local wantR = if cap >= 20 then "cap" else "specialCap"
		local ok = below == nil and lvB == cap and atCap == wantR and at(4).level == cap and prof().cash == c0
			and pay and pay.levelCap == cap and pay.capped == (cap < 20) and pay.capZone == nextZ
		if not ok then
			table.insert(edges, ("h%d: L%d->%s(%s) then %s; cash d%s; state cap=%s capped=%s zone=%s"):format(h, cap - 1, s(lvB), tostring(below), tostring(atCap), s(c0 - prof().cash), s(pay and pay.levelCap), tostring(pay and pay.capped), s(pay and pay.capZone)))
		end
	end
	L.check(ctx, "roo2 each cap edge (no zone, zones 1..6): cap-1 -> cap accepted; at the cap refused 'specialCap' (20: 'cap'), level and cash unchanged; Base.State levelCap / capped / capZone",
		#edges == 0, table.concat(edges, " | "))
	-- over the cap: level 15 with zones 1..2 beaten (cap 6) keeps its level and income, can't upgrade; zone 6 beaten (cap 18) opens L17 -> 18
	setBeaten({ 1, 2 })
	setLevel(15)
	local m = Income.mult(p, prof())
	local rate15 = Income.rate(prof(), at(4), m)
	local want15 = Income.perSecond(SP, 15, nil, Income.bestZone(prof())) * m
	setCash(1e13)
	local c1 = prof().cash
	local rOver = Upgrades.tryUpgrade(p, spb.uid)
	local payO = Base.payload(plot).spots[4]
	L.check(ctx, "roo3 a special over its cap (L15, zones 1..2 = cap 6): keeps L15 and its L15 income; refused 'specialCap', nothing spent; State capped, capZone 3",
		rOver == "specialCap" and at(4).level == 15 and prof().cash == c1 and near(rate15, want15, 1e-6) and payO and payO.level == 15 and payO.capped == true and payO.capZone == 3 and near(payO.income, rate15, 1e-6),
		("r=%s L=%s rate=%s want=%s capped=%s zone=%s"):format(tostring(rOver), s(at(4).level), s(rate15), s(want15), tostring(payO and payO.capped), s(payO and payO.capZone)))
	setBeaten({ 1, 2, 5 })
	local rFive = Upgrades.tryUpgrade(p, spb.uid)
	setBeaten({ 1, 2, 6 })
	setLevel(17)
	local rPass = Upgrades.tryUpgrade(p, spb.uid)
	local rStop = Upgrades.tryUpgrade(p, spb.uid)
	local payS = Base.payload(plot).spots[4]
	local wantZ7 = if Config.Zones.count() >= Ids.ZONE_MAX then Ids.ZONE_MAX else nil -- REL75 regression: ZONE7 Live -> 7, off -> nil
	L.check(ctx, "roo4 zone 5 beaten (cap 15): the L15 special stays 'specialCap'; zone 6 beaten (cap 18): L17 upgrades once to 18, then 'specialCap', State capZone 7 with ZONE7 Live (nil with it off)",
		rFive == "specialCap" and rPass == nil and rStop == "specialCap" and at(4).level == 18 and payS and payS.capped == true and payS.capZone == wantZ7,
		("%s %s %s L%s zone=%s"):format(tostring(rFive), tostring(rPass), tostring(rStop), s(at(4).level), s(payS and payS.capZone)))
	-- a plain boss carries no cap fields and is never refused 'specialCap'
	local payP = Base.payload(plot).spots[3]
	L.check(ctx, "roo5 a plain boss: no levelCap / capped / capZone in Base.State", payP and payP.levelCap == nil and payP.capped == nil and payP.capZone == nil)
	-- rebirth keeps zonesBeaten, so the cap: Rebirth.op on a stand-in table (never the live profile)
	local uidN = p.UserId
	local function unl() local t = table.create(Config.Base.MAX_SPOTS, false); for i = 1, Config.Base.SPOTS_AT_START do t[i] = true end; return t end
	local t = { power = 1e6, cash = 50, boughtCash = 0, strengthLevel = 5, speedLevel = 5, rebirths = 0, zonesBeaten = { 1, 2, 3 },
		bosses = { { uid = "r-1", creatureId = "z3_t2", level = 4, spot = 1, padCash = 0, padStamp = 1 }, { uid = "r-2", creatureId = SP, level = 12, spot = 2, padCash = 0, padStamp = 1 } }, crate = {} }
	local okR = pcall(Rebirth.op, t, uidN, 500, unl)
	local kept = nil
	for _, b in ipairs(t.bosses) do if b.creatureId == SP then kept = b end end
	local capAfter = lc(t.zonesBeaten)
	L.check(ctx, "roo6 rebirth: zonesBeaten is KEPT (not RESET), the op leaves it {1,2,3}; the special keeps L12 over its cap 9",
		okR and table.find(Config.Rebirth.KEPT, "zonesBeaten") ~= nil and table.find(Config.Rebirth.RESET, "zonesBeaten") == nil and table.concat(t.zonesBeaten, ",") == "1,2,3"
			and kept ~= nil and kept.level == 12 and capAfter == 9, ("ok=%s zb=%s kept=%s cap=%s"):format(tostring(okR), table.concat(t.zonesBeaten, ","), s(kept and kept.level), s(capAfter)))
	setBeaten({})
end

clearCarry()
L.hook(ctx, "Wipe", true)
task.wait(0.3)
workspace:SetAttribute("HFB_ClockOffset", nil)
L.finish(ctx)
