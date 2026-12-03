if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M2-26 (game-designer): the curves against the brief's tables and requirements/m2-punch-numbers.md (sections 4 to 6).
-- Gate row S26. PLAY MODE, installed into ServerStorage.TmpChecks next to CheckLib (CheckAll "install", then this file
-- added from the sync). Every pass forced off (L.begin) and the Shop prompt stubbed (L.begin). Measures; it never tunes.
--   (each play call must stay under about 90 s: pass one or two modes per call)
--   { phase = "a", speed = 1|10, secs = 30, modes = "good,perfect" }  Power a second on the bag at Strength 1: the REAL client taps (AutoTap)
--        good, perfect, mix (45/45/10, the client's mix misses instead of clicking), untimed (one click per ring),
--        mash (a click every 0.1 s). Warm-up 4 s per player; Punch refusals counted per player.
--   { phase = "b", modes = "good,perfect,untimed", rs = "0.5,1,1.5,2,3,5", runs = 1 }  fights against Chomp Frog
--        (Power 25) with Power set for each r: the real client taps; seconds started -> end, bursts, singles, hearts.
--        mode "mix" uses AutoMix 45,45,10 (win rates per band).
--   { phase = "c", seed = 0, policy = "half"|"greedy", mix = 5.5 }  the 30-minute economy run with Power gating, on
--        ClockOffset time: bag Power at `mix` per ring x Strength value / cycle (the measured rate from phase a),
--        fights only at r <= 1 (green), trip times from the base layout (walk 16, carry 12; 200 studs to zone 1's
--        fixed pad, +120 a zone, +20 a pad), fight seconds from section 5; real server calls for place, swap,
--        collect, upgrade, Strength and Speed. NOTE lines at minutes 3, 10, 30 and at each milestone.
--        (M2-era policy: 3 rollers on 45 s; M5-Z-2 made its zone step read Config. The M5 targets are phase m5.)
--   { phase = "m5", seeds = 30, hub = 160, minutes = 120 }  M5-Z-2: the M5-D-1 economy (requirements/m5-economy.md
--        sections 2 and 11) on the LIVE Config: first the config read-back (a stale sync fails here), then a Luau port of
--        tools/m5_design_numbers.py section 7 (the 2-hour greedy non-payer: anchors incl. the bag boss, 2 rollers with
--        capture and RESPAWN_S, life / stagger, roam along ROAM_ALONG_MIN..MAX past each gate, hub `hub` studs to gate 1,
--        walk 24 / carry 18 plus the tracks, early cash) over `seeds` seeds, medians against the paper bands
--        [p10 x 0.8, p90 x 1.25], and the floor rule against the same port run with M4 as built. Pure (no server calls,
--        no yields beyond one per seed); not modelled, as on paper: fight-back length (under 0.5 s a trip), Rare Rush,
--        Titan, offline, rebirth, pets, passes. Z-1's measured walk times go in as `hub` (and `walk`, `carry` scale).
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local SSS = game:GetService("ServerScriptService")
local Config, Session, Carry, Base, Income, Bag, Fight, Punch = L.Config, L.Session, L.Carry, L.Base, L.Income, L.Bag, L.Fight, L.Punch
local Upgrades = require(SSS.Systems.Upgrades)
local s = L.s

local ctx = L.begin("Curves", ARGS)
local p = ctx.p
L.rootY(ctx)
local function prof() return Session.get(p) end
local function C(label, ok, detail) return L.check(ctx, label, ok, detail) end
local function N(str) L.note(ctx, str) end
local plot = Session.plot(p)
local function clearCarry() if Carry.get(p) then Carry.lose(p, "check") end; task.wait(0.05) end
local function refusedCopy() return table.clone(Punch.stats.refused) end
local function refusedSince(r0)
	local out, n = {}, 0
	for k, v in pairs(Punch.stats.refused) do
		local d = v - (r0[k] or 0)
		if d > 0 then table.insert(out, k .. "=" .. d); n += d end
	end
	return n, table.concat(out, ",")
end

L.waitFor(function() return Session.get(p) ~= nil and Session.state(p) == "live" end, 20)
task.wait(1)
L.hook(ctx, "Wipe", true)
L.waitFor(function() return prof() and prof().power == 0 and workspace:GetAttribute("HFB_Wipe") == nil end, 3)
task.wait(0.5)
L.passesOff(ctx)

-- ================================================================ phase m5 (M5-Z-2): the M5-D-1 targets
-- M5-D-1 targets (requirements/m5-economy.md section 11). Paper: `python tools/m5_design_numbers.py 30 --econ`,
-- "M5 TUNED", 30 seeds: { p10, p50, p90 }. PASS when inside [p10 x 0.8, p90 x 1.25]; NOTE the ratio to p50.
-- m4 = the same model with M4 as built (the floor: M5 must not be slower than the build the manager played).
local M5_ECON = {
	config = { -- read back from Config before the run; a stale sync fails here
		-- PACE-3 (decisions.md PACE-3, pace-3-slower-economy.md 3.1): zones 2-6 x0.9 / 0.8 / 0.75 / 0.7 / 0.6
		["Zones.INCOME.z1_t1"] = 1, ["Zones.INCOME.z2_t1"] = 9, ["Zones.INCOME.z3_t1"] = 68,
		["Zones.INCOME.z4_t1"] = 540, ["Zones.INCOME.z5_t1"] = 4400, ["Zones.INCOME.z6_t1"] = 30000,
		["Zones.INCOME.z6_t6"] = 1800000, ["Zones.INCOME.z1_t0"] = 0.5, ["Zones.POWER.z1_t0"] = 10,
		["Income.EARN_SCALE"] = 1 / 1.5, -- REL75-CASH (requirements/rel75-cash.md): the rows above stay; earning x this
		["Zones.ROAM.ROLLING"] = 2, ["Zones.ROAM.LIFE_S"] = 60, ["Zones.ROAM.STAGGER_S"] = 30,
		["Zones.M5.RESPAWN_S"] = 3, -- REL-BOSS-3 (was 6; m5-economy: no income difference between 3, 6 and 12 s) ["Events.RUSH.ROLLING"] = 4, ["Events.RUSH.STAGGER_S"] = 15,
	},
	-- M7 re-baseline 2026-12-02 (m7-numbers.md section 5): the bands from the port's own PACE-3 run (income at 120 min 11.41M / 16.675M / 27.19M)
	-- REL75-CASH re-baseline 2026-12-03 (scripter-cash; team/verification/rel75-cash.md): the port earns x EARN_SCALE (1 / 1.5). Each
	-- row's median is this port's own 30-seed run at the new scale; p10 and p90 are the M7 bands scaled by the same ratio (spread kept).
	milestones = { -- seconds from join
		FirstBossPlaced = { 25, 29, 34 },
		Zone2BossPlaced = { 117, 135, 223 },
		Zone3BossPlaced = { 420, 464, 587 },
		Zone4BossPlaced = { 1238, 1356, 1487 },
		Zone5BossPlaced = { 2495, 2580, 2724 },
		Zone6BossPlaced = { 3864, 4137, 4363 },
	},
	income = { -- $/s of placed bosses at the mark (seconds)
		[300] = { 36, 49, 91 },
		[900] = { 700, 1046, 1497 },
		[1800] = { 6721, 10362, 14764 },
		[3600] = { 176411, 249375, 396286 },
		[7200] = { 5345422, 7812000, 12736957 }, -- band [4,276,338, 15,921,196] (was [9,128,000, 33,984,375] at scale 1)
	},
	power = { -- Power at the mark
		[300] = { 1307, 1545, 1789 },
		[900] = { 9539, 10515, 13933 },
		[1800] = { 48958, 59429, 72663 },
		[3600] = { 805056, 977072, 1177520 },
		[7200] = { 24146038, 28011481, 35340711 },
	},
	powerToZone = { Power2 = { 74, 81, 99 }, Power3 = { 363, 393, 422 }, Power4 = { 1242, 1338, 1416 },
		Power5 = { 2506, 2612, 2760 }, Power6 = { 4200, 4386, 4602 } },
	m4 = { -- the same port with M4 as built (it shares the PACE-3 cost lists), medians
		milestones = { FirstBossPlaced = 31, Zone2BossPlaced = 178, Zone3BossPlaced = 612, Zone4BossPlaced = 1300,
			Zone5BossPlaced = 2249, Zone6BossPlaced = 3532 },
		income = { [300] = 80, [900] = 1960, [1800] = 27082, [3600] = 1046500, [7200] = 24766000 },
	},
	-- the floor rule, checked on the run's own numbers: each milestone reached by 30 min <= m4 x 1.10, and income at 15
	-- and 30 min >= m4 x 0.85 (minute 5 is NOTE only: paper 0.88)
	M4_SLOWER_MAX = 1.10,
	M4_INCOME_MIN = 0.85,
}

-- The tool's own tables (tools/m5_design_numbers.py section 7; the costs as built, copied there from Config.Bag /
-- Config.Training). Kept here verbatim so this port and the paper run the same player; Config is read for everything
-- M5-Z-2 owns (income, Power, odds, mix, roam numbers, bounds).
local E = {
	HOLD_T = { 1.05, .98, .91, .84, .77, .70, .63, .56, .48, .41 },
	BURST = 0.61,
	SCOST = { 0, 150, 400, 900, 1800, 4900, 8700, 16000, 28000, 51000, 92000, 170000, 300000, 540000, 960000, 1.7e6, -- PACE-3
		3.1e6, 5.6e6, 10e6, 18e6, 33e6, 59e6, 110e6, 190e6, 340e6, 620e6, 1.1e9, 2.0e9, 3.6e9, 6.5e9 },
	VCOST = { 0, 100, 400, 1600, 6500, 26000, 100000, 400000, 1.6e6, 6.5e6 },
	UP = { -- in the tool's (Python dict) order
		{ "walk", { 300, 900, 2700, 8100, 24000, 73000, 220000, 660000 } },
		{ "carry", { 500, 2000, 8000, 32000, 130000 } },
		{ "focus", { 2000, 5600, 16000, 44000, 120000, 340000, 960000, 2.7e6, 7.6e6, 21e6 } },
		{ "hearts", { 50000, 4e6, 400e6 } },
		{ "mult", { 6000, 15000, 40000, 100000, 270000, 720000, 1.8e6, 4.8e6, 13e6, 33e6, 84e6, 220e6, 570e6, 1.5e9, 3.9e9, 10e9, 26e9, 68e9, 180e9, 460e9 } }, -- PACE-3 x1.5
		{ "cash", { 15000, 75000, 380000, 1.8e6, 9.3e6, 46e6, 240e6, 1.2e9, 5.8e9, 30e9 } }, -- PACE-3 x1.5
	},
	-- M4 as built: the brief's income table (before M5-D-1's x1.25 .. x1.79)
	INC_M4 = { { 1, 2, 4, 8, 20, 60 }, { 8, 16, 32, 64, 160, 480 }, { 60, 120, 240, 480, 1200, 3600 },
		{ 450, 900, 1800, 3600, 9000, 27000 }, { 3500, 7000, 14000, 28000, 70000, 210000 },
		{ 28000, 56000, 112000, 224000, 560000, 1680000 } },
}
local MARKS = { 300, 900, 1800, 3600, 7200 }

-- One run of the greedy player (a line-by-line port of e_run). p: { step, alongLo, alongHi, nroll, life, stagger,
-- capture, respawn, bagboss, firstGoal, early, inc (6 x 6 or nil = Config), hub }. Returns marks, events, captures.
local function econRun(seed: number, p: any, T: number)
	local Zc = Config.Zones
	-- REL75-CASH (requirements/rel75-cash.md 6): the bot's EARNING x p.es (Config.Income.EARN_SCALE); its prices read INC unscaled
	local ES = p.es or 1
	local rnd = Random.new(seed)
	local POW, INC = {}, {}
	for z = 1, 6 do
		for t = 1, 6 do
			local cid = ("z%d_t%d"):format(z, t)
			POW[cid] = Zc.POWER[cid]
			INC[cid] = if p.inc then p.inc[z][t] else Zc.INCOME[cid]
		end
	end
	POW.z1_t0, INC.z1_t0 = Zc.POWER.z1_t0, Zc.INCOME.z1_t0
	-- the composite roll per zone (ZONE_MIX x ROLL_ODDS), in the tool's order (home zone, then tier)
	local COMP = {}
	for z = 1, 6 do
		local list = {}
		for h = 1, 6 do
			for t = 1, 6 do
				table.insert(list, { ("z%d_t%d"):format(h, t), Zc.ZONE_MIX[z][h] * Zc.ROLL_ODDS[z][t] / 100 })
			end
		end
		COMP[z] = list
	end
	local t, P, cash, earned, bonus = 0, 0, 0, 0, 0
	local lv = { S = 1, V = 1, walk = 1, carry = 1, focus = 1, hearts = 1, mult = 1, cash = 1 }
	local spent = 0
	local bosses, beaten, marks, events = {}, {}, {}, {}
	local boostUntil = 0
	local life = p.life
	local stagger = p.stagger or life / p.nroll
	local slots, serial = {}, 0
	local function draw(z)
		local r, acc = rnd:NextNumber() * 100, 0
		for _, e in ipairs(COMP[z]) do
			acc += e[2]
			if r < acc then return e[1] end
		end
		return COMP[z][#COMP[z]][1]
	end
	local function slot(z, k, now)
		slots[z] = slots[z] or {}
		local sl = slots[z][k]
		if sl == nil then
			local dies = life - (k - 1) * stagger
			serial += 1
			sl = { c = draw(z), id = serial, born = dies - life, dies = dies, gap = 0 }
			slots[z][k] = sl
		end
		while now >= sl.dies do
			local born = sl.dies + sl.gap
			serial += 1
			sl = { c = draw(z), id = serial, born = born, dies = born + life, gap = 0 }
			slots[z][k] = sl
		end
		return if now >= sl.born then sl else nil
	end
	local function inc(b) return INC[b.c] * ES * (1 + 0.25 * (b.L - 1)) * (1 + 0.05 * (lv.cash - 1)) end
	local function rate() local x = 0; for _, b in ipairs(bosses) do x += inc(b) end; return x end
	local function mix() return 6.7 + 0.04 * (lv.focus - 1) end
	local function gainPerS()
		local g = mix() / (E.HOLD_T[lv.V] + E.BURST) * 1.35 ^ (lv.S - 1) * (1 + 0.05 * (lv.mult - 1))
		return g * (if t < boostUntil then 2 else 1)
	end
	local function advance(dt, bag)
		while dt > 0 do
			local stp = math.min(1, dt)
			for _, m in ipairs(MARKS) do
				if not marks[m] and t >= m then marks[m] = { rate = rate(), P = P, n = #bosses } end
			end
			t += stp
			dt -= stp
			earned += rate() * stp
			for _, b in ipairs(bosses) do b.pad += inc(b) * stp end
			if bag then P += gainPerS() * stp end
			for z = 1, 6 do
				if P >= POW[("z%d_t1"):format(z)] and not events["Power" .. z] then events["Power" .. z] = t end
			end
		end
	end
	local function grant(x) cash += x; bonus += x end
	local function atBase()
		for _, b in ipairs(bosses) do cash += b.pad; b.pad = 0 end
		while true do
			local best, bestScore, bestCost
			local function opt(score, key, cost)
				if cost <= cash and (best == nil or score < bestScore) then best, bestScore, bestCost = key, score, cost end
			end
			if lv.S < 30 then opt(E.SCOST[lv.S + 1] * 0.5, "S", E.SCOST[lv.S + 1]) end
			if lv.V < 10 then opt(E.VCOST[lv.V + 1], "V", E.VCOST[lv.V + 1]) end
			for _, u in ipairs(E.UP) do
				local costs = u[2]
				if lv[u[1]] <= #costs then opt(costs[lv[u[1]]], u[1], costs[lv[u[1]]]) end
			end
			for _, b in ipairs(bosses) do
				if b.L < 20 then
					local c = math.floor(30 * INC[b.c] * Config.Upgrades.COST_GROWTH ^ (b.L - 1) + 0.5) -- PACE-3: 1.33 (was the literal 1.3)
					if c / (INC[b.c] * ES * 0.25) <= 600 then opt(c, b, c) end
				end
			end
			if best == nil then return end
			cash -= bestCost
			spent += bestCost
			if type(best) == "table" then
				best.L += 1
				if not events.FirstBossUpgraded then events.FirstBossUpgraded = t end
			else
				lv[best] += 1
			end
		end
	end
	local function fightS(r)
		local taps = math.ceil(10 * r / mix())
		return E.HOLD_T[lv.V] + (taps - 1) * (E.HOLD_T[lv.V] + E.BURST) + 0.4
	end
	local function rmax() return 1.0 + 0.2 * (lv.hearts - 1) end
	local function walk() return (p.walk or Config.Carry.WALK) + Config.Training.boostAdd("walk", lv.walk) end -- LVL-1: Config (36 + ADD), was 24 + 1.5 x (L-1)
	local function carry() return walk() * (0.75 + 0.05 * (lv.carry - 1)) end
	local first, bagT, tripT, captures = true, 0, 0, 0
	while t < T do
		if P >= p.firstGoal and bagT < tripT then
			advance(5, true); bagT += 5; atBase()
			continue
		end
		local low = nil
		if #bosses >= 10 then
			for _, b in ipairs(bosses) do if low == nil or inc(b) < inc(low) then low = b end end
		end
		local best = nil
		for z = 1, 6 do
			local cands = {}
			table.insert(cands, { ("z%d_t1"):format(z), "anchor:" .. z .. ":1:" .. (t // 10), nil })
			if p.bagboss and z == 1 then table.insert(cands, { "z1_t0", "anchor:1:0:" .. (t // 10), nil }) end
			for k = 1, p.nroll do
				local sl = slot(z, k, t)
				if sl ~= nil then table.insert(cands, { sl.c, "roll:" .. z .. ":" .. k .. ":" .. sl.id, { z, k, sl.id } }) end
			end
			for _, cd in ipairs(cands) do
				local c, key, sref = cd[1], cd[2], cd[3]
				if not (beaten[key] or P <= 0 or POW[c] / P > rmax()) then
					local d = (p.hub or 160) + p.step * (z - 1) + p.alongLo + (p.alongHi - p.alongLo) * rnd:NextNumber()
					local fs = fightS(POW[c] / P)
					local trip = d / walk() + fs + d / carry() + 4
					local gain = INC[c] - (if low then INC[low.c] else 0)
					if gain > 0 then
						local score = gain / trip
						if best == nil or score > best.score then best = { score = score, c = c, key = key, trip = trip, sref = sref, toWin = d / walk() + fs } end
					end
				end
			end
		end
		if best == nil then
			advance(5, true); bagT += 5; atBase()
			continue
		end
		if best.sref and p.capture then
			local z, k, sid = best.sref[1], best.sref[2], best.sref[3]
			local sl = slot(z, k, t + best.toWin)
			if sl ~= nil and sl.id == sid then
				sl.dies = t + best.toWin; sl.gap = p.respawn; captures += 1
			end
		else
			beaten[best.key] = true
		end
		advance(best.trip, false); tripT += best.trip
		if low then
			cash += 20 * inc(low)
			table.remove(bosses, table.find(bosses, low) :: number)
		end
		table.insert(bosses, { c = best.c, L = 1, pad = 0 })
		if first then
			events.FirstBossPlaced = t; first = false
			if p.early then
				grant(25) -- the first pad's welcome cash (T9)
				grant(100); boostUntil = math.max(boostUntil, t) + 600 + 35 -- tutorial T14 (about 35 s later)
				grant(math.max(rate() * 300, 100)) -- daily day 1
			end
		end
		local home = tonumber(string.match(best.c, "^z(%d)")) :: number
		for zz = 2, 6 do
			if home >= zz and not events[("Zone%dBossPlaced"):format(zz)] then events[("Zone%dBossPlaced"):format(zz)] = t end
		end
		atBase()
	end
	for _, m in ipairs(MARKS) do
		if not marks[m] then marks[m] = { rate = rate(), P = P, n = #bosses } end
	end
	return marks, events, captures
end

local function median(xs: { number }): number
	table.sort(xs)
	return xs[#xs // 2 + 1]
end

local function m5Economy()
	-- 1. the config read-back
	local stale = {}
	for path, want in pairs(M5_ECON.config) do
		local v: any = Config
		for part in string.gmatch(path, "[^%.]+") do v = if type(v) == "table" then v[part] else nil end
		if v ~= want then table.insert(stale, ("%s = %s (want %s)"):format(path, tostring(v), tostring(want))) end
	end
	table.sort(stale)
	C("M5 config read-back: the income table, the bag boss, the roam and rush numbers are m5-economy.md section 10's (a stale sync fails here)", #stale == 0, table.concat(stale, "; "))
	local Zc = Config.Zones
	C("M5 layout live for the run (Zones.M5_LAYOUT on: 200-stud zones, roam along 34..196)", Zc.m5Live() and Zc.ROAM.FALLBACK_AREA.GATE_STEP == 200 and Zc.REGION.ROAM_ALONG_MIN == 34 and Zc.REGION.ROAM_ALONG_MAX == 196)
	-- 2. the runs
	local seeds = tonumber(ARGS.seeds) or 30
	local T = (tonumber(ARGS.minutes) or 120) * 60
	local hub = tonumber(ARGS.hub) or 160
	local M5P = { step = Zc.ROAM.FALLBACK_AREA.GATE_STEP, alongLo = Zc.REGION.ROAM_ALONG_MIN, alongHi = Zc.REGION.ROAM_ALONG_MAX,
		nroll = Zc.ROAM.ROLLING, life = Zc.ROAM.LIFE_S, stagger = Zc.ROAM.STAGGER_S, capture = true, respawn = Zc.M5.RESPAWN_S,
		bagboss = true, firstGoal = Zc.POWER.z1_t0, early = true, hub = hub, walk = tonumber(ARGS.walk), es = Config.Income.EARN_SCALE }
	local M4P = { step = 120, alongLo = 30, alongHi = 120, nroll = 4, life = 60, stagger = nil, capture = false, respawn = 0,
		bagboss = false, firstGoal = 25, early = false, inc = E.INC_M4, hub = hub, walk = tonumber(ARGS.walk), es = Config.Income.EARN_SCALE } -- REL75-CASH: the floor rule compares the two tables at the same dial
	local function summary(p)
		local ms, ev, cap = {}, {}, {}
		for sd = 0, seeds - 1 do
			local marks, events, captures = econRun(sd, p, T)
			for _, m in ipairs(MARKS) do
				ms[m] = ms[m] or { rate = {}, P = {} }
				table.insert(ms[m].rate, marks[m].rate)
				table.insert(ms[m].P, marks[m].P)
			end
			for _, k in ipairs({ "FirstBossPlaced", "Zone2BossPlaced", "Zone3BossPlaced", "Zone4BossPlaced", "Zone5BossPlaced", "Zone6BossPlaced", "Power2", "Power3", "Power4", "Power5", "Power6" }) do
				ev[k] = ev[k] or {}
				table.insert(ev[k], events[k] or 9e9)
			end
			table.insert(cap, captures)
			task.wait() -- one yield a seed (the run itself never yields)
		end
		local out = { rate = {}, P = {}, ev = {}, captures = median(cap) }
		for m, x in pairs(ms) do out.rate[m] = median(x.rate); out.P[m] = median(x.P) end
		for k, x in pairs(ev) do out.ev[k] = median(x) end
		return out
	end
	local c0 = os.clock()
	local m5 = summary(M5P)
	local m4 = summary(M4P)
	N(("ECON %d seeds x %d min, hub %d studs, walk %s: %.1f s of Luau; M5 captures (median) %d"):format(seeds, T // 60, hub, tostring(ARGS.walk or Config.Carry.WALK), os.clock() - c0, m5.captures))
	local function band(label, got, b)
		local lo, hi = b[1] * 0.8, b[3] * 1.25
		C(("M5 %s: %s inside the paper band [%s, %s]"):format(label, s(math.floor(got + 0.5)), s(math.floor(lo + 0.5)), s(math.floor(hi + 0.5))), got >= lo and got <= hi, ("x%.2f of the paper median %s"):format(got / b[2], s(b[2])))
	end
	for _, k in ipairs({ "FirstBossPlaced", "Zone2BossPlaced", "Zone3BossPlaced", "Zone4BossPlaced", "Zone5BossPlaced", "Zone6BossPlaced" }) do
		if M5_ECON.milestones[k][1] <= T then band(k .. " (s)", m5.ev[k], M5_ECON.milestones[k]) end
	end
	for _, m in ipairs(MARKS) do
		if m <= T then
			band(("income at %d min ($/s)"):format(m // 60), m5.rate[m], M5_ECON.income[m])
			band(("Power at %d min"):format(m // 60), m5.P[m], M5_ECON.power[m])
		end
	end
	for _, k in ipairs({ "Power2", "Power3", "Power4", "Power5", "Power6" }) do
		if M5_ECON.powerToZone[k][1] <= T then band(k .. " reached (s)", m5.ev[k], M5_ECON.powerToZone[k]) end
	end
	-- the floor rule: M5 no slower than M4 as built (same port, same seeds)
	local slow = {}
	for k, paper in pairs(M5_ECON.m4.milestones) do
		if paper <= 1800 and m5.ev[k] > m4.ev[k] * M5_ECON.M4_SLOWER_MAX then table.insert(slow, ("%s %d vs M4 %d"):format(k, m5.ev[k], m4.ev[k])) end
	end
	C("M5 floor: every milestone the M4 build reached by minute 30 comes no later than M4 x 1.10 (this run's M4)", #slow == 0, table.concat(slow, "; "))
	local low = {}
	for _, m in ipairs({ 900, 1800 }) do
		if m5.rate[m] < m4.rate[m] * M5_ECON.M4_INCOME_MIN then table.insert(low, ("min %d $%s vs M4 $%s"):format(m // 60, s(math.floor(m5.rate[m])), s(math.floor(m4.rate[m])))) end
	end
	C("M5 floor: income at minutes 15 and 30 >= M4 x 0.85 (this run's M4)", #low == 0, table.concat(low, "; "))
	N(("ECON M4 port vs paper: FirstBossPlaced %d / %d s, Zone3 %d / %d s, income min 30 $%s / $%s (minute 5 NOTE: M5 $%s vs M4 $%s, paper ratio 0.88)"):format(
		m4.ev.FirstBossPlaced, M5_ECON.m4.milestones.FirstBossPlaced, m4.ev.Zone3BossPlaced, M5_ECON.m4.milestones.Zone3BossPlaced,
		s(math.floor(m4.rate[1800])), s(M5_ECON.m4.income[1800]), s(math.floor(m5.rate[300])), s(math.floor(m4.rate[300]))))
end

local ok, err = xpcall(function()
	if ctx.phase == "m5" then
		m5Economy()
	elseif ctx.phase == "a" then
		local speed = tonumber(ARGS.speed) or 1
		local secs = tonumber(ARGS.secs) or 30
		L.hook(ctx, "SetSpeed", speed)
		task.wait(0.5)
		C("setup: Speed level " .. speed .. ", Strength 1", prof().speedLevel == speed and prof().strengthLevel == 1, prof().speedLevel)
		L.tp(ctx, L.onPart(ctx, plot.BagPad))
		task.wait(3.5) -- the client's clock offset settles (M1)
		local paper = { -- m2-punch-numbers.md section 4
			[1] = { untimed = 0.60, good = 2.41, mix = 3.25, perfect = 4.82, mash = 0.60 },
			[10] = { untimed = 0.98, good = 3.92, mix = 5.31, perfect = 7.84, mash = 0.98 },
		}
		for _, mode in ipairs(string.split(ARGS.modes or "good,perfect,mix,untimed,mash", ",")) do
			if mode == "mix" then L.hook(ctx, "AutoMix", "45,45,10") end
			L.hook(ctx, "AutoTap", mode)
			task.wait(4)
			local p0, r0, a0, t0 = prof().power, refusedCopy(), Punch.stats.accepted, os.clock()
			task.wait(secs)
			local p1, t1 = prof().power, os.clock()
			local nRef, refs = refusedSince(r0)
			local rate = (p1 - p0) / (t1 - t0)
			local want = (paper[speed] or {})[mode]
			-- M2-28 (TEAM CALL): the paper figure assumes the tap at the landing (the Perfect cadence). AutoTap "good" taps GOOD_TAP_OFFSET
			-- (0.070 s, Controllers/TestClient OFFSET.good) after it, so each cycle is that much longer: expect paper x CYCLE / (CYCLE + offset),
			-- computed, not a constant (Speed 10: 3.92 -> about 3.67, measured 3.665 by M2-07).
			-- M4 integration (TEAM CALL M4-INT-1): the ring is gone. AutoTap good/perfect are AutoRelease near/perfect (TestClient):
			-- near lets go at the middle of the EARLY near band, perfect at the zone centre, and the next press waits the busy time.
			-- So the release huss's figure is value / (release h + busyAfter), from Config.Punch at the run's starting Power
			-- (m3-release-huss-numbers.md section 4: all near 3.92 at the band's inner edge, the best early near 4.29, at Speed 10).
			if mode == "good" or mode == "perfect" then
				local P = Config.Punch
				local z = P.zone(p0, prof().rebirths or 0, speed)
				local grade = mode == "good" and "two" or "three"
				local h = mode == "good" and (z.centre - (z.w3 + z.w2) / 2) or z.centre
				local value = mode == "good" and 4 or 8
				want = value / (h + P.busyAfter(grade, speed))
			end
			N(("POWERS speed=%d mode=%s rate=%.3f/s paper=%s accepted=%d refused=%d %s over %.1f s"):format(speed, mode, rate, tostring(want), Punch.stats.accepted - a0, nRef, refs, t1 - t0))
			if want and mode ~= "mash" and mode ~= "mix" then
				C(("Power a second, Speed %d, %s within 5%% of paper %.2f"):format(speed, mode, want), math.abs(rate - want) / want <= 0.05, ("%.3f"):format(rate))
			end
			if mode ~= "mash" then
				C(("no refusal for the legit %s player at Speed %d"):format(mode, speed), nRef == 0, refs)
			end
			L.hook(ctx, "AutoTap", nil)
			task.wait(1.5)
		end
		workspace:SetAttribute("HFB_AutoMix", nil)

	elseif ctx.phase == "b" then
		local keep = { pad = Config.Fight.PAD_COOLDOWN_S, knock = Config.Fight.KNOCKDOWN_S }
		Config.Fight.PAD_COOLDOWN_S = 0
		Config.Fight.KNOCKDOWN_S = 0.1
		L.hook(ctx, "PadFastBack", 0)
		L.hook(ctx, "AutoMix", "45,45,10")
		local modes = string.split(ARGS.modes or "good,perfect,untimed", ",")
		local rs = string.split(ARGS.rs or "0.5,1,1.5,2,3,5", ",")
		local runs = tonumber(ARGS.runs) or 1
		local ends = {}
		local conn = Fight.onEnd(function(pl, f, state) if pl == p then ends[f.fightId] = { state = state, hearts = f.hearts, at = workspace:GetServerTimeNow() } end end)
		local function fightOnce(mode, r)
			clearCarry()
			L.hook(ctx, "AutoTap", nil)
			task.wait(0.8)
			Session.set(p, "power", 25 / r)
			L.tp(ctx, L.nearBoss(ctx, "z1_anchor"))
			task.wait(0.2)
			local f = Fight.begin(p, "z1_anchor")
			if not f then return nil, Fight.canStart(p, "z1_anchor") end
			L.hook(ctx, "AutoTap", mode)
			local r0 = refusedCopy()
			L.waitFor(function() return ends[f.fightId] end, 40)
			L.hook(ctx, "AutoTap", nil)
			local e = ends[f.fightId]
			local bursts, singles = {}, 0
			for _, ev in ipairs(Fight.stats.log) do
				if ev.fightId == f.fightId and ev.kind == "beat" then
					if ev.burstSeq then bursts[ev.burstSeq] = true end
				end
			end
			local nb = 0
			for _ in pairs(bursts) do nb += 1 end
			local nRef, refs = refusedSince(r0)
			return { band = f.band, state = e and e.state or "timeout", secs = e and (e.at - f.startedAt) or -1, hearts = e and e.hearts or -1, bursts = nb, refused = nRef, refs = refs }
		end
		for _, mode in ipairs(modes) do
			for _, rr in ipairs(rs) do
				local r = tonumber(rr)
				local wins, n, tot = 0, 0, 0
				for i = 1, runs do
					local res, why = fightOnce(mode, r)
					if res then
						n += 1
						if res.state == "win" then wins += 1; tot += res.secs end
						N(("FIGHT mode=%s r=%s band=%s run=%d state=%s secs=%.2f bursts=%d heartsLeft=%d refused=%d %s"):format(mode, rr, res.band, i, res.state, res.secs, res.bursts, res.hearts, res.refused, res.refs))
					else
						N(("FIGHT mode=%s r=%s run=%d did not start: %s"):format(mode, rr, i, tostring(why)))
					end
				end
				N(("FIGHTSUM mode=%s r=%s wins=%d/%d meanWinSecs=%.2f"):format(mode, rr, wins, n, wins > 0 and tot / wins or -1))
			end
		end
		conn = nil
		clearCarry()
		Config.Fight.PAD_COOLDOWN_S = keep.pad
		Config.Fight.KNOCKDOWN_S = keep.knock

	elseif ctx.phase == "c" then
		local Z = Config.Zones
		local RING, BURST = Config.Punch.RING, Config.Punch.BURST_LEN
		local mix = tonumber(ARGS.mix) or 5.5
		local policy = ARGS.policy or "half"
		local rng = Random.new(tonumber(ARGS.seed) or 0)
		local T = tonumber(ARGS.minutes or 30) * 60
		local simT, P = 0, 0
		local serverStart = workspace:GetServerTimeNow()
		local offset = 0
		local function goTo(t)
			offset = t - (workspace:GetServerTimeNow() - serverStart)
			workspace:SetAttribute("HFB_ClockOffset", offset)
			ctx.hooks.ClockOffset = true
		end
		local function S() return prof().strengthLevel end
		local function V() return prof().speedLevel end
		local function cycle() return RING[V()] + BURST end
		local function incomeNow()
			local sum, m = 0, Income.mult(p)
			for _, b in ipairs(prof().bosses) do sum += Income.rate(prof(), b, m) end
			return sum
		end
		local events, marks = {}, {}
		local function ev(name) if not events[name] then events[name] = simT; N(("MILESTONE %s at %d s (%d:%02d)"):format(name, simT, simT // 60, simT % 60)) end end
		local function mark()
			for _, m in ipairs({ 180, 600, 1800 }) do
				if not marks[m] and simT >= m then
					marks[m] = true
					local lv = {}
					for _, b in ipairs(prof().bosses) do table.insert(lv, b.creatureId .. "@" .. b.level) end
					N(("RUN minute %d (at %d s): income $%s/s, Power %d, Strength %d, Speed %d, %d bosses, cash $%s | %s"):format(m / 60, simT, s(incomeNow()), P, S(), V(), #prof().bosses, s(prof().cash), table.concat(lv, " ")))
				end
			end
		end
		local function setPower() Session.set(p, "power", math.floor(P)) end
		local function bag(dt)
			local whole = math.floor(dt)
			for _ = 1, whole do
				simT += 1
				P += mix / cycle() * Config.Bag.STRENGTH_VALUE(S())
				mark()
			end
			goTo(simT)
			setPower()
		end
		local function away(dt)
			local whole = math.floor(dt + 0.5)
			for _ = 1, whole do simT += 1; mark() end
			goTo(simT)
		end
		local function standAt(part) L.tp(ctx, L.onPart(ctx, part)); task.wait() end
		local function atBase()
			local got = 0
			for _, b in ipairs(table.clone(prof().bosses)) do got += Income.collect(p, b.spot) end
			if got > 0 then ev("FirstCashCollected") end
			local bought = true
			while bought do
				bought = false
				local best, bestPay
				for _, b in ipairs(prof().bosses) do
					local cost = Upgrades.cost(b.creatureId, b.level)
					local gain = (Z.INCOME[b.creatureId] or 0) * Config.Income.EARN_SCALE * 0.25 -- REL75-CASH: earning scaled, price not
					if b.level < 20 and cost and cost / gain <= 600 and cost <= prof().cash and (not bestPay or cost / gain < bestPay) then best, bestPay = b, cost / gain end
				end
				local sc = Config.Bag.nextStrengthCost(S())
				local vc = Config.Bag.nextSpeedCost(V())
				local cash = prof().cash
				if sc and cash >= sc and (not best or sc <= Upgrades.cost(best.creatureId, best.level) * 4) then
					standAt(plot.BagPad); local l0 = S(); Bag.buyStrength(p, {}); bought = S() > l0
					if bought then ev("FirstStrengthBought") end
				elseif vc and cash >= vc and (not sc or vc <= sc) then
					standAt(plot.BagPad); local l0 = V(); Bag.buySpeed(p, {}); bought = V() > l0
				elseif best then
					standAt(Base.spotPart(plot, best.spot))
					local l0 = best.level
					bought = Upgrades.tryUpgrade(p, best.uid) == nil
					if bought then ev("FirstBossUpgraded") end
					if not bought then N("upgrade refused at " .. simT .. " lvl " .. l0) end
				end
			end
		end
		local rolls = {}
		local function rollTier(z, k, t)
			local idx = (t + k * 15) // 45
			local key = z .. ":" .. k .. ":" .. idx
			if not rolls[key] then
				local r, acc, tier = rng:NextNumber() * 100, 0, 6
				for ti, o in ipairs(Z.ROLL_ODDS[z]) do acc += o; if r < acc then tier = ti; break end end
				rolls[key] = tier
			end
			return key, rolls[key]
		end
		local beaten = {}
		local function fightSecs(r)
			local taps = math.ceil(10 * r / mix)
			return RING[V()] + (taps - 1) * cycle() + 0.4
		end
		local bagT, tripT, first, trips = 0, 0, true, 0
		local refused0 = { b = table.clone(Base.stats.refused), u = table.clone(Upgrades.stats.refused) }
		while simT < T do
			if policy == "half" and P >= 25 and bagT < tripT then
				standAt(plot.BagPad); bag(5); bagT += 5; atBase()
				continue
			end
			local bosses = prof().bosses
			local low, lowR
			if Base.freeSpot(p, prof()) == nil then
				for _, b in ipairs(bosses) do local r = Income.perSecond(b.creatureId, b.level); if not lowR or r < lowR then low, lowR = b, r end end
			end
			local best
			for z = 1, 6 do
				for k = 0, 3 do
					local key, tier
					if k == 0 then key, tier = "fixed" .. z, 1 else key, tier = rollTier(z, k, simT) end
					local cid = ("z%d_t%d"):format(z, tier)
					local r = P > 0 and Z.POWER[cid] / P or math.huge
					if not beaten[key] and r <= 1 then
						-- M5-Z-2 (G0 coordinate list, Curves.lua:277): the zone step from Config (200 in M5, 120 in M4), never a literal
					local d = 200 + Z.ROAM.FALLBACK_AREA.GATE_STEP * (z - 1) + 20 * k
						local trip = d / 16 + fightSecs(r) + d / 12 + 4
						local gain = Z.INCOME[cid] * Config.Income.EARN_SCALE - (lowR or 0) -- REL75-CASH: lowR is Income.perSecond (scaled)
						if gain > 0 and (not best or gain / trip > best.score) then best = { score = gain / trip, cid = cid, key = key, k = k, d = d, trip = trip, r = r, z = z } end
					end
				end
			end
			if not best then
				standAt(plot.BagPad); bag(5); bagT += 5; atBase()
				continue
			end
			if first then events.FirstFightStarted = simT + best.d / 16; N(("MILESTONE FirstFightStarted at %d s"):format(events.FirstFightStarted)) end
			away(best.trip); tripT += best.trip; trips += 1
			if best.k ~= 0 then beaten[best.key] = true end
			clearCarry()
			Carry.begin(p, best.cid, { level = 1 })
			if low then
				standAt(Base.spotPart(plot, low.spot))
				if Base.trySwap(p, low.spot) ~= nil then N("swap refused at " .. simT) end
			else
				local free = Base.freeSpot(p, prof())
				standAt(Base.spotPart(plot, free))
				if Base.tryPlace(p, free) ~= nil then N("place refused at " .. simT) end
			end
			clearCarry()
			if first then ev("FirstBossPlaced"); first = false end
			ev(("Zone%dBossPlaced"):format(best.z))
			atBase()
		end
		mark()
		N(("RUN end: %d trips, bag %d s, trips %d s, policy %s, mix %.2f, seed %s"):format(trips, bagT, tripT, policy, mix, tostring(ARGS.seed or 0)))
		C("the run reached minute " .. T / 60 .. " with income at 3, 10, 30", marks[180] and marks[600] and (T < 1800 or marks[1800]))
		local bad = {}
		for k, v in pairs(Base.stats.refused) do if v > (refused0.b[k] or 0) then table.insert(bad, "Base." .. k) end end
		for k, v in pairs(Upgrades.stats.refused) do if v > (refused0.u[k] or 0) then table.insert(bad, "Upgrades." .. k) end end
		C("no place, swap or upgrade refused during the run", #bad == 0, table.concat(bad, ","))
	end
end, debug.traceback)
if not ok then C("the check ran to the end", false, tostring(err):sub(1, 500)) end
pcall(function()
	if Carry.get(p) then Carry.lose(p, "check") end
	workspace:SetAttribute("HFB_AutoTap", nil)
	workspace:SetAttribute("HFB_ClockOffset", nil)
	workspace:SetAttribute("HFB_Wipe", true)
	task.wait(0.4)
end)
L.finish(ctx)
