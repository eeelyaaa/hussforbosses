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
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Fight, Carry, Zones, Roam = L.Config, L.Fight, L.Carry, L.Zones, L.Roam
local RS = game:GetService("ReplicatedStorage")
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

local ok, err = pcall(function()
	if ctx.phase == "a" then phaseA()
	elseif ctx.phase == "c" then phaseC()
	else L.check(ctx, "known phase (a or c; b retired with the pads)", false, ctx.phase) end
end)
if not ok then L.check(ctx, "phase ran without a Lua error", false, tostring(err)) end
L.finish(ctx)
