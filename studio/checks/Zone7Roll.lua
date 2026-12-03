if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Zone7Roll (M75-ZONES, scripter A, 2026-12-02; requirements/m7.5-contract.md 1.1 and 2; m7.5-economy.md section 8 E3, E4; evidence
-- team/verification/m75-zones.md). EDIT MODE, headless, holding the studio lock:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/Zone7Roll.lua")
-- THE roll (Systems/Zones.rollCreature, through Systems/Roam.rollWith: the server's own path with a seeded Random) in both worlds, forced
-- with the Studio hook HFB_Flag_ZONE7 and put back as found:
--   R  ZONE7 on, 100,000 rolls per zone 1..7: each zone's home shares = its Z7.ZONE_MIX row and tier shares = its ROLL_ODDS row; every id
--      within 0.5 points of Zones.expected; in zone 7: tiers 26 / 24 / 22 / 17 / 8.5 / 2.5 of the home-7 rolls, home share 68.8 (E3), each
--      two-creature tier split 50 / 50, the EV at level 1 within 2% of $889,437/s (E3); zone 6 shows 3.0% zone 7 visitors, zone 1 none (E4);
--      every rolled id is in Ids.rollable(7); a Rare Rush row in zone 7 still totals 100
--   O  ZONE7 off: 100,000 rolls per zone 1..6 never give a zone 7 id, and the stream is UNCHANGED: the first 20,000 rolls of a seed equal a
--      re-implementation of the shipped roll (two draws a roll, the shipped six-column rows), id for id
-- Summary line: "Zone7Roll summary: <n> PASS, <m> FAIL".
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")

local pass, fail = 0, 0
local function check(label, ok, detail)
	if ok then pass += 1 else fail += 1 end
	print(("%s Zone7Roll %s%s"):format(ok and "PASS" or "FAIL", label, (detail ~= nil and not ok) and (" | " .. tostring(detail)) or ""))
end
local function try(label, fn)
	local ok, err = pcall(fn)
	if not ok then check(label .. " (errored)", false, err) end
end

local Config = require(RS.Shared.Config) :: any
local Ids = require(RS.Shared.Ids) :: any
local Z = Config.Zones
local ZonesSys = require(SSS.Systems.Zones) :: any
local okRoam, Roam = pcall(require, SSS.Systems.Roam)

local HOOK = "HFB_Flag_ZONE7"
local hookBefore = workspace:GetAttribute(HOOK)
local function withFlag(v: string, fn)
	local old = workspace:GetAttribute(HOOK)
	workspace:SetAttribute(HOOK, v)
	local ok, err = pcall(fn)
	workspace:SetAttribute(HOOK, old)
	if not ok then error(err, 0) end
end

local N = 100000
-- the server's roll with a seeded stream (Roam.rollWith when Roam loads in edit mode, else the same call it makes)
local function roller(seed: number)
	local rng = Random.new(seed)
	if okRoam and type(Roam.rollWith) == "function" then
		return function(zone: number, rush: boolean?): string
			return Roam.rollWith(rng, zone, rush)
		end, "Roam.rollWith"
	end
	return function(zone: number, rush: boolean?): string
		return ZonesSys.rollCreature(zone, rng:NextNumber(), rng:NextNumber(), rush, function() return rng:NextNumber() end)
	end, "Zones.rollCreature"
end

-- ---------------------------------------------------------------- R. ZONE7 on
try("R", function()
	withFlag("on", function()
		check("R0 on: count() 7", Z.count() == 7)
		local roll, via = roller(7501)
		print("Zone7Roll INFO rolls via " .. via)
		local allowed = {}
		for _, id in ipairs(Ids.rollable(Z.count())) do allowed[id] = true end
		local worstMix, worstTier, worstId, outside = 0, 0, 0, {}
		local z7 = {} :: any
		for zone = 1, 7 do
			local byId, byHome, byTier = {}, {}, {}
			for _ = 1, N do
				local id = roll(zone)
				byId[id] = (byId[id] or 0) + 1
				local h, t = Ids.parseCreature(id)
				byHome[h] = (byHome[h] or 0) + 1
				byTier[t] = (byTier[t] or 0) + 1
				if not allowed[id] then outside[id] = true end
			end
			local mix, odds = Z.mixRow(zone), Z.oddsRow(zone)
			for h = 1, 7 do
				worstMix = math.max(worstMix, math.abs(100 * (byHome[h] or 0) / N - mix[h]))
			end
			for t = 1, 6 do
				worstTier = math.max(worstTier, math.abs(100 * (byTier[t] or 0) / N - odds[t]))
			end
			for id, pct in pairs(ZonesSys.expected(zone)) do
				worstId = math.max(worstId, math.abs(100 * (byId[id] or 0) / N - pct))
			end
			if zone == 1 then z7.zone1 = (byHome[7] or 0) end
			if zone == 6 then z7.zone6 = 100 * (byHome[7] or 0) / N end
			if zone == 7 then z7.byId, z7.byHome = byId, byHome end
		end
		local out = {}
		for id in pairs(outside) do table.insert(out, id) end
		check("R1 on: 700,000 rolls (100,000 per zone 1..7): home shares within 0.5 of each zone's Z7.ZONE_MIX row, tiers within 0.5 of its ROLL_ODDS, every id within 0.5 of Zones.expected",
			worstMix <= 0.5 and worstTier <= 0.5 and worstId <= 0.5, ("mix %.3f tier %.3f id %.3f"):format(worstMix, worstTier, worstId))
		check("R2 on: every rolled id is in Ids.rollable(count()) (46); no z7_t5b / z7_t6b, no z1_t0, no special", #out == 0, table.concat(out, ","))
		-- zone 7: E3
		local home7 = z7.byHome[7] or 0
		local shares, worst = {}, 0
		local want = { 26, 24, 22, 17, 8.5, 2.5 }
		for t = 1, 6 do
			local n = 0
			for _, id in ipairs(Ids.tierCreatures(7, t)) do n += z7.byId[id] or 0 end
			shares[t] = 100 * n / home7
			worst = math.max(worst, math.abs(shares[t] - want[t]))
		end
		check("R3 (E3) zone 7: home share 68.8% (within 0.5) and the home-7 rolls split 26 / 24 / 22 / 17 / 8.5 / 2.5 by tier (within 0.6)",
			math.abs(100 * home7 / N - 68.8) <= 0.5 and worst <= 0.6, ("home %.2f%% tiers %.2f %.2f %.2f %.2f %.2f %.2f"):format(100 * home7 / N, shares[1], shares[2], shares[3], shares[4], shares[5], shares[6]))
		local worstSplit = 0
		for _, t in ipairs(Z.Z7.SECOND_TIERS) do
			local a, b = z7.byId[Ids.creature(7, t)] or 0, z7.byId[Ids.creature(7, t, 2)] or 0
			worstSplit = math.max(worstSplit, math.abs(100 * b / math.max(1, a + b) - 100 * Z.Z7.SECOND_SHARE))
		end
		check("R4 zone 7: each two-creature tier (1..4) splits z7_t<t> / z7_t<t>b at SECOND_SHARE 50 / 50 (within 2 points); tiers 5 and 6 one creature",
			worstSplit <= 2 and (z7.byId.z7_t5 or 0) > 0 and z7.byId.z7_t5b == nil and z7.byId.z7_t6b == nil, ("%.2f"):format(worstSplit))
		local inc, cnt = 0, 0
		for id, n in pairs(z7.byId) do
			inc += (Z.INCOME[id] or 0) * Config.Income.LEVEL_MULT(1) * n
			cnt += n
		end
		local ev = inc / cnt
		local evExp = 0
		for id, pct in pairs(ZonesSys.expected(7)) do evExp += pct / 100 * Z.INCOME[id] end
		check("R5 (E3) zone 7 EV at level 1 within 2% of $889,437/s (rolled); the exact EV from Zones.expected = 889,437.01",
			math.abs(ev / 889437 - 1) <= 0.02 and math.abs(evExp - 889437.01026) < 0.01, ("rolled %.0f exact %.4f"):format(ev, evExp))
		check("R6 (E4) zone 6 with ZONE7 on: 3.0% zone 7 visitors (within 0.3); zone 1: 0 of 100,000", math.abs(z7.zone6 - 3) <= 0.3 and z7.zone1 == 0,
			("zone 6 %.3f%%, zone 1 %d"):format(z7.zone6, z7.zone1))
		local rushMix, rushOdds = ZonesSys.mixRow(7, true), ZonesSys.oddsRow(7, true)
		local sm, so = 0, 0
		for _, v in ipairs(rushMix) do sm += v end
		for _, v in ipairs(rushOdds) do so += v end
		local ex, ns = 0, 0
		for _, pct in pairs(ZonesSys.expected(6, true)) do ex += pct; ns += 1 end
		check("R7 a Rare Rush in zone 7: mix and odds rows still total 100 (no higher zone to boost); zone 6's rush expected() 46 ids, total 100",
			math.abs(sm - 100) < 1e-9 and math.abs(so - 100) < 1e-9 and math.abs(ex - 100) < 1e-9 and ns == 46, ("%s %s %s %d"):format(sm, so, ex, ns))
	end)
end)

-- ---------------------------------------------------------------- O. ZONE7 forced off: the six-zone game (REL75: Live is on)
-- The shipped roll (before M7.5), re-implemented from the shipped tables: home by ZONE_MIX[zone] (r1), tier by ROLL_ODDS[zone] (r2).
local function pickIndex(w: { number }, r: number): number
	local total = 0
	for _, x in ipairs(w) do total += x end
	local x, acc = r * total, 0
	for i, v in ipairs(w) do
		acc += v
		if x < acc then return i end
	end
	return #w
end
local function shippedRoll(zone: number, r1: number, r2: number): string
	return ("z%d_t%d"):format(pickIndex(Z.ZONE_MIX[zone], r1), pickIndex(Z.ROLL_ODDS[zone], r2))
end
try("O", function()
	withFlag("off", function()
		check("O0 off: count() 6", Z.count() == 6)
		local roll = roller(7502)
		local z7n, worst = 0, 0
		for zone = 1, 6 do
			local byId = {}
			for _ = 1, N do
				local id = roll(zone)
				byId[id] = (byId[id] or 0) + 1
				if Ids.homeZone(id) == 7 then z7n += 1 end
			end
			for id, pct in pairs(ZonesSys.expected(zone)) do
				worst = math.max(worst, math.abs(100 * (byId[id] or 0) / N - pct))
			end
		end
		check("O1 off: 600,000 rolls (100,000 per zone 1..6): no zone 7 id ever; every id within 0.5 of the shipped ZONE_MIX x ROLL_ODDS", z7n == 0 and worst <= 0.5, ("z7 %d worst %.3f"):format(z7n, worst))
		-- the stream: the server's roll vs the shipped roll on the same seed, two draws a roll
		local diff, M = 0, 20000
		local roll2 = roller(7503)
		local ref = Random.new(7503)
		for i = 1, M do
			local zone = (i % 6) + 1
			local a = roll2(zone)
			local b = shippedRoll(zone, ref:NextNumber(), ref:NextNumber())
			if a ~= b then diff += 1 end
		end
		check("O2 off: the random stream is unchanged: 20,000 rolls of one seed equal the shipped roll (two draws a roll) id for id", diff == 0, diff .. " differ")
		local same = true
		for _, r in ipairs({ { 0, 0 }, { 0.5, 0.5 }, { 0.99, 0.01 }, { 0.999999, 0.999999 }, { 0.2, 0.97 } }) do
			for zone = 1, 6 do
				if ZonesSys.rollCreature(zone, r[1], r[2]) ~= shippedRoll(zone, r[1], r[2]) then same = false end
			end
		end
		check("O3 off: rollCreature(zone, r1, r2) at fixed points = the shipped roll (edges included)", same)
	end)
end)

workspace:SetAttribute(HOOK, hookBefore)
check("Z the hook HFB_Flag_ZONE7 is back as found (" .. tostring(hookBefore) .. ")", workspace:GetAttribute(HOOK) == hookBefore)
print(("Zone7Roll summary: %d PASS, %d FAIL"):format(pass, fail))
