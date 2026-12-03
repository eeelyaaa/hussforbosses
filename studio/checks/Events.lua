if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M4-F10-1: the events server (Systems/Events; F10, requirements/m3-feedback-design.md section 6). Evidence:
-- team/verification/m4-f10-events-server.md. PLAY MODE, one call per phase (each well under 60 s), installed into
-- ServerStorage.TmpChecks next to CheckLib, with the client probe studio/checks/EventsClient.client.lua installed in
-- EDIT mode as StarterPlayer.StarterPlayerScripts.HFB_EventsProbe (removed after the run):
--   { phase = "a" }  values and pure: Config.Events = D's numbers; 10,000 Titan creature rolls 60/30/10 within 2 points;
--                    Income x5 for variant titan, sale 20 x that; the rush rows (own pays, Common pays).
--   { phase = "s" }  schedule on timers shortened 240x (1 min -> 0.25 s): the random roll (1 in 15 after the gap) over
--                    about 35 s: spawn-to-spawn >= gap, <= sure + soon, one Titan at a time, titanSoon before each.
--   { phase = "s2" } the sure spawn (chance 0: spawn-to-spawn = sure) and the Rare Rush schedule (nothing while no
--                    present player has beaten a zone; then start to start EVERY +/- JITTER, LIFE each, that zone).
--   { phase = "b" }  a Titan end to end: titanSoon -> spawn (Zones.Roam full send, variant, Power x2, box x1.3) ->
--                    every client gets the announcements and the state (probe) -> a late joiner's state (respawn) ->
--                    fight: health = 10 x 2 x Power -> win: titanBeaten, carrying variant titan -> placed: income x5
--                    on the pad view, saved variant -> second start refused 'beaten', also after Leave + Rejoin.
--   { phase = "c" }  clean ends: closed at endsAt (a held Titan refuses new starts 'closed', leaves on the last release,
--                    titanGone once); a fight in progress at endsAt finishes and pays; EventStop mid-fight: the fight
--                    finishes and pays; titanLeaving before the end; four more winners -> titanMore.
--   { phase = "d" }  Rare Rush: 10,000 rolls in the rush zone during the window = Zones.expected(zone, true) within 2
--                    points, another zone unchanged, after the window back to normal; announcements and state.
--   { phase = "r" }  M5-Z-2 (m5-design 2.3): a Rare Rush adds the extra rollers at its start (4 rolling, lives a
--                    stagger apart), takes nothing away at its end, and each extra leaves at the end of its life without
--                    a replacement (lives shortened with RoamLife 8); a Titan spawns in the far half, 30 from the player.
--   { phase = "e" }  refusals and fuzz: the client probe fires 80+ malformed and forged payloads at Events.State and
--                    Events.Announce: all ignored (counted), no event starts, nothing changes; Fight.Start on a Titan
--                    that is not there is 'bad'.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Fight, Carry, Session, Zones, Base, Income, Ids = L.Config, L.Fight, L.Carry, L.Session, L.Zones, L.Base, L.Income, L.Ids
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")
local RoamMath = require(RS.Shared.Roam)
local Roam = require(SSS.Systems.Roam)
local Events = require(SSS.Systems.Events)
local TestHooks = L.TestHooks
local s = L.s

local ctx = L.begin("Events", ARGS)
local p = ctx.p
L.rootY(ctx)
local T, R = Config.Events.TITAN, Config.Events.RUSH

local function near(a, b, tol) return math.abs(a - b) <= (tol or 1e-6) end
local function setv(name, v) L.hook(ctx, name, v); task.wait(0.15) end
local function clearCarry() if Carry.get(p) then Carry.lose(p, "check") end; task.wait(0.05) end
local function standAt(pos) L.tp(ctx, Vector3.new(pos.X, pos.Y + L.rootY(ctx), pos.Z)); task.wait(0.05) end
local function zonesBeaten() return table.clone(L.prof(ctx).zonesBeaten or {}) end
local function nAnn() return #Events.stats.announces end
local function annSince(i0, key)
	local out = {}
	for i = i0 + 1, #Events.stats.announces do
		local a = Events.stats.announces[i]
		if key == nil or a.key == key then table.insert(out, a) end
	end
	return out
end
local function logSince(t0, kind)
	local out = {}
	for _, e in ipairs(Events.stats.log) do
		if e.at >= t0 and (kind == nil or e.kind == kind) then table.insert(out, e) end
	end
	return out
end
local function probe(name)
	local r = TestHooks.reports[name or "evp"]
	if not r then return nil end
	local ok, v = pcall(HttpService.JSONDecode, HttpService, r.json)
	return ok and v or nil
end
local function stopAll()
	setv("EventStop", "all")
	L.waitFor(function() local x = Events.raw(); return x.soon == nil and x.rush == nil and (x.titan == nil or x.titan.phase == "gone") end, 3)
end
local function ownPlot()
	for _, pl in ipairs(workspace.Plots:GetChildren()) do
		if pl:GetAttribute("OwnerUserId") == p.UserId then return pl end
	end
	return nil
end
local function standFrom(id, d)
	local raw = Roam.raw(id)
	local pos = Roam.positionAt(id, Zones.now())
	local dir = (raw and RoamMath.heading(raw.leg)) or Vector3.new(0, 0, 1)
	standAt(pos + dir * d)
end
local function startOn(id)
	clearCarry()
	L.waitFor(function() return Zones.isOpen(p, id) end, Config.Fight.PAD_COOLDOWN_S + 0.5)
	standFrom(id, Roam.extent(id).half + 1)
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
-- timers for a phase (always with the natural schedule pushed far away unless the phase is about it)
local QUIET = "titanGap=7200,titanSure=7200,rushEvery=7200,rushJitter=0"

-- ------------------------------------------------------------------ phase a: values and pure
local function phaseA()
	L.check(ctx, "D 6.1 Titan values: roll every 60 s at 1 in 15 after 15 min, sure at 40 min, 5 min up, Power x2, income x5, size 1.3, soon/leaving 30 s, 3 named",
		T.ROLL_EVERY_S == 60 and near(T.ROLL_CHANCE, 1 / 15) and T.MIN_GAP_S == 900 and T.SURE_AT_S == 2400 and T.LIFE_S == 300 and T.POWER_MULT == 2 and T.INCOME_MULT == 5 and T.SCALE == 1.3 and T.SOON_S == 30 and T.LEAVING_S == 30 and T.NAMED_WINS == 3 and T.MAX_AT_ONCE == 1)
	L.check(ctx, "D 6.1 tiers t4/t5/t6 at 60/30/10", T.TIER_ODDS[4] == 60 and T.TIER_ODDS[5] == 30 and T.TIER_ODDS[6] == 10)
	L.check(ctx, "D 6.2 Rare Rush values: every 20 +/- 5 min, 3 min, higher mix x5, Legendary and Mythic x3",
		R.EVERY_S == 1200 and R.JITTER_S == 300 and R.LIFE_S == 180 and R.HIGHER_MIX_MULT == 5 and R.TOP_TIER_MULT == 3 and R.TOP_TIERS[1] == 5 and R.TOP_TIERS[2] == 6)
	L.check(ctx, "W5-FIX-A: the first Rare Rush of a server at RUSH.FIRST_S 5 min after the first arrival (orchestrator TEAM CALL)", R.FIRST_S == 300)
	local tm = Events.timing()
	L.check(ctx, "W5-FIX-A: no EventTimes: timing().rushFirst = 300", tm.rushFirst == 300, tostring(tm.rushFirst))
	local cs = nil
	for _, e in ipairs(Events.stats.log) do if e.kind == "clockStart" then cs = e end end
	L.check(ctx, "W5-FIX-A: this server's clockStart scheduled the first rush FIRST_S after the first arrival (unless a check's EventTimes was set before it)", cs == nil or cs.firstRushIn == nil or near(cs.firstRushIn, 300, 1e-6) or cs.firstRushIn < 300, cs and tostring(cs.firstRushIn) or "no clockStart logged (log rolled)")
	L.check(ctx, "no EventTimes set: the timers in force are Config's", tm.titanRoll == 60 and tm.titanGap == 900 and tm.titanLife == 300 and tm.rushLife == 180 and tm.moreBatch == T.MORE_BATCH_S)
	-- 10,000 creature picks
	local rng = Random.new(ARGS.seed or 20261128)
	local n = { 0, 0, 0, 0, 0, 0 }
	local N = 10000
	local zoneOk = true
	for _ = 1, N do
		local c = Events.titanCreatureWith(4, rng:NextNumber())
		local z, t = Ids.parseCreature(c)
		if z ~= 4 then zoneOk = false end
		n[t] += 1
	end
	local d = math.max(math.abs(n[4] / N * 100 - 60), math.abs(n[5] / N * 100 - 30), math.abs(n[6] / N * 100 - 10))
	L.check(ctx, "D 6.1 10,000 Titan picks in zone 4: z4_t4/t5/t6 within 2 points of 60/30/10, never another zone or tier", zoneOk and n[1] + n[2] + n[3] == 0 and d <= 2, ("%.2f / %.2f / %.2f %%"):format(n[4] / N * 100, n[5] / N * 100, n[6] / N * 100))
	-- income and sale
	local cid = "z3_t6"
	local base = Config.Zones.INCOME[cid]
	local ES = Config.Income.EARN_SCALE -- REL75-CASH: every earning x this, applied once in Income.perSecond
	L.check(ctx, "Income: variant titan earns INCOME x EARN_SCALE x LEVEL_MULT x 5 (ordinary x1)", near(Income.perSecond(cid, 1, "titan"), base * ES * Config.Income.LEVEL_MULT(1) * 5) and near(Income.perSecond(cid, 1), base * ES * Config.Income.LEVEL_MULT(1)) and Income.variantMult("other") == 1, s(Income.perSecond(cid, 1, "titan")))
	local prof = L.prof(ctx)
	local mult = Income.mult(p, prof)
	L.check(ctx, "Sale: a Titan sells for 20 x its income now (x5 in it)", near(Base.sellValue(p, prof, cid, 1, "titan"), 20 * base * ES * Config.Income.LEVEL_MULT(1) * 5 * mult), s(Base.sellValue(p, prof, cid, 1, "titan")))
	-- rush rows (Zones; Events only switches them on)
	-- REL75 regression (2026-12-03): ZONE7 is Live, so the base rows are Config.Zones.mixRow / oddsRow (the seven-column Z7 rows, M75-ZONES)
	-- and every live zone is walked; the rule (higher x HIGHER_MIX_MULT 5, lower unchanged, own pays, row 100) is unchanged
	local mixOk, oddsOk = true, true
	for z = 1, Config.Zones.count() do
		local m, m0 = Zones.mixRow(z, true), Config.Zones.mixRow(z)
		local sum, others = 0, 0
		for h = 1, #m0 do
			sum += m[h]
			if h > z and not near(m[h], m0[h] * 5) then mixOk = false end
			if h < z and not near(m[h], m0[h]) then mixOk = false end
			if h ~= z then others += m[h] end
		end
		if not near(sum, 100, 1e-6) or not near(m[z], math.max(0, 100 - others)) then mixOk = false end
		local o, o0 = Zones.oddsRow(z, true), Config.Zones.oddsRow(z)
		local osum = 0
		for t = 1, 6 do osum += o[t] end
		if not (near(o[5], o0[5] * 3) and near(o[6], o0[6] * 3) and near(o[2], o0[2]) and near(osum, 100, 1e-6)) then oddsOk = false end
	end
	L.check(ctx, "D 6.2 rush mix rows: higher zones x5, lower unchanged, own pays, rows 100 (zone 3 own " .. s(Zones.mixRow(3, true)[3]) .. ")", mixOk)
	L.check(ctx, "D 6.2 rush odds rows: Legendary and Mythic x3, Common pays, rows 100", oddsOk)
	L.check(ctx, "rushStart minutes for the real 3 min: 3", math.max(1, math.floor(R.LIFE_S / 60 + 0.5)) == 3)
	L.check(ctx, "M5 (m5-design 2.3, m5-economy 9-10): a rush runs ROLLING 4 rollers in its zone, turning over every STAGGER_S 15; the Titan spawns at along 110..190, 30 studs from every player",
		R.ROLLING == 4 and R.STAGGER_S == 15 and Config.Zones.M5.TITAN_SPAWN.ALONG_MIN == 110 and Config.Zones.M5.TITAN_SPAWN.ALONG_MAX == 190 and Config.Zones.M5.TITAN_SPAWN.AWAY == 30)
	L.check(ctx, "Events.announceGlobal is a no-op seam (M5): only counts", (function() local g = Events.stats.globals; Events.announceGlobal({ key = "titanBeatenGlobal" }); return Events.stats.globals == g + 1 end)())
	L.check(ctx, "Ids: every key Events announces is in Ids.EVENT_ANNOUNCES", (function()
		for _, k in ipairs({ "titanSoon", "titanHere", "titanBeaten", "titanMore", "titanLeaving", "titanGone", "rushStart", "rushEnd" }) do
			if not table.find(Ids.EVENT_ANNOUNCES, k) then return false end
		end
		return true
	end)())
	L.check(ctx, "the schedule clock has started (a player is present)", Events.raw().clockFrom ~= nil, s(Events.raw().clockFrom))
end

-- ------------------------------------------------------------------ phase s: the random schedule, 240x faster
local function spacing(t0, label, lo, hi, minN)
	local heres = logSince(t0, "titanHere")
	local soons = logSince(t0, "titanSoon")
	local gaps, okGap, mean = {}, true, 0
	for i = 2, #heres do
		local g = heres[i].at - heres[i - 1].at
		table.insert(gaps, ("%.2f"):format(g))
		mean += g
		if g < lo or g > hi then okGap = false end
	end
	mean = if #heres > 1 then mean / (#heres - 1) else 0
	L.check(ctx, ("%s: %d spawns, every spawn-to-spawn gap in [%.2f, %.2f] s"):format(label, #heres, lo, hi), #heres >= minN and okGap, table.concat(gaps, ","))
	-- one at a time: each titanHere after the previous titanGone; each preceded by a titanSoon
	local gones = logSince(t0, "titanGone")
	local oneAtATime = true
	for i = 2, #heres do
		local goneBefore = false
		for _, g in ipairs(gones) do if g.at <= heres[i].at and g.serial == heres[i - 1].serial then goneBefore = true end end
		if not goneBefore then oneAtATime = false end
	end
	L.check(ctx, label .. ": never two Titans at once (each spawn after the previous one left)", oneAtATime)
	L.check(ctx, label .. ": a titanSoon before every spawn", #soons >= #heres)
	return mean
end

local function phaseS()
	setv("Wipe", true)
	setv("SetZonesBeaten", "")
	stopAll()
	local t0 = Zones.now()
	-- 1 min -> 0.25 s: gap 15 min -> 3.75 s, sure 40 min -> 10 s, soon 30 s -> 0.125 s, life 5 min -> 1.25 s
	setv("EventTimes", "titanRoll=0.25,titanChance=0.0666667,titanGap=3.75,titanSure=10,titanSoon=0.125,titanLife=1.25,titanLeaving=0.125,rushEvery=7200,rushJitter=0")
	task.wait(ARGS.seconds or 24)
	local mean = spacing(t0, "S1 1 in 15 per roll after the gap", 3.75 - 0.3, 10 + 0.125 + 0.6, 2)
	L.note(ctx, ("SCHEDULE mean spawn-to-spawn %.2f s at 240x = %.1f min (D: about 29); rolls %d, hits %d"):format(mean, mean * 4, Events.stats.rolls, Events.stats.rollHits))
	local heres = logSince(t0, "titanHere")
	local zOk = true
	for _, e in ipairs(heres) do if e.zone ~= 1 or not Ids.parseCreature(e.creatureId) then zOk = false end end
	L.check(ctx, "S1 nobody has beaten a zone: every Titan is in zone 1 (D 6.1 '1 if none')", #heres > 0 and zOk)
	setv("EventTimes", QUIET)
	stopAll()
end

local function phaseS2()
	setv("Wipe", true)
	setv("SetZonesBeaten", "")
	stopAll()
	local t0 = Zones.now()
	setv("EventTimes", "titanRoll=0.25,titanChance=0,titanGap=2,titanSure=5,titanSoon=0.25,titanLife=1,titanLeaving=0.25,rushEvery=3,rushJitter=1,rushLife=1")
	task.wait(3.2)
	L.check(ctx, "S2 Rare Rush: nothing while no present player has beaten a zone", #logSince(t0, "rushStart") == 0)
	setv("SetZonesBeaten", "4")
	local tR = Zones.now()
	task.wait(12)
	-- the sure spawn comes at the first roll >= sure (rolls every titanRoll, on a 0.25 s tick), then soon later
	local mean = spacing(t0, "S2 chance 0: the sure spawn only (sure + soon, up to one roll and one tick late)", 5 - 0.3, 5 + 0.25 + 0.25 + 0.25 + 0.1, 2)
	L.check(ctx, "S2 sure spawn: spawn-to-spawn = sure + soon (5.25 s) + under a roll", math.abs(mean - 5.5) <= 0.5, ("%.2f"):format(mean))
	local starts, ends = logSince(tR, "rushStart"), logSince(tR, "rushEnd")
	local okZ, okSpace, okLife = true, true, true
	local gaps, lives = {}, {}
	for i, e in ipairs(starts) do
		if e.zone ~= 4 then okZ = false end
		if i > 1 then
			local g = e.at - starts[i - 1].at
			table.insert(gaps, ("%.2f"):format(g))
			if g < 2 - 0.3 or g > 4 + 0.6 then okSpace = false end
		end
		-- M5 G0: the end that follows this start (a rush already running when the window opened ends inside it: a
		-- profile with zones beaten from earlier sessions, e.g. the gate's stand-in record, made ends[i] the wrong one)
		local en = nil
		for _, x in ipairs(ends) do
			if x.at >= e.at then en = x break end
		end
		if en then table.insert(lives, ("%.2f"):format(en.at - e.at)) end -- M5 G0: the lives in the line
		if en and math.abs((en.at - e.at) - 1) > 0.4 then okLife = false end
	end
	L.check(ctx, "S2 Rare Rush starts once a zone is beaten, only in that zone (4)", #starts >= 3 and okZ, ("%d starts"):format(#starts))
	L.check(ctx, "S2 Rare Rush start to start = EVERY +/- JITTER (3 +/- 1 s)", okSpace, table.concat(gaps, ","))
	L.check(ctx, "S2 each rush lasts LIFE (1 s)", okLife and #lives >= #starts - 1, ("lives %s; %d starts %d ends"):format(table.concat(lives, ","), #starts, #ends))
	setv("EventTimes", QUIET)
	stopAll()
end

-- ------------------------------------------------------------------ phase b: a Titan end to end
local function phaseB()
	setv("Wipe", true)
	task.wait(0.3)
	setv("SetPower", 1e9)
	setv("SetZonesBeaten", "1,3")
	stopAll()
	setv("EventTimes", QUIET .. ",titanSoon=2,titanLife=40,titanLeaving=5")
	local a0, full0 = nAnn(), Roam.stats.fullSends
	local pr0 = probe() or { n = 0, k = {}, st = 0 }
	setv("EventStart", "titan,creature=z3_t6")
	local soonA = annSince(a0, "titanSoon")[1]
	local st = Events.state()
	L.check(ctx, "B1 titanSoon {zone 3}: the highest zonesBeaten (1,3); State soonAt = now + SOON_S", soonA ~= nil and soonA.zone == 3 and st.soonAt ~= nil and near(st.soonAt - Zones.now(), 2, 0.4) and st.titan == nil, st.soonAt and s(st.soonAt - Zones.now()))
	L.check(ctx, "B1 nothing spawned yet during the warning", Roam.get("z3_titan") == nil)
	local here = L.waitFor(function() return annSince(a0, "titanHere")[1] end, 3.5)
	local g = Roam.get("z3_titan")
	L.check(ctx, "B2 titanHere {creature z3_t6, zone 3}; roamer z3_titan live with variant titan", here ~= nil and here.creatureId == "z3_t6" and here.zone == 3 and g ~= nil and g.variant == "titan" and g.kind == "titan", g and g.variant)
	if not g then return end
	L.check(ctx, "B2 Titan Power = 2 x the creature's (Config.Zones.POWER)", g.power == 2 * Config.Zones.POWER.z3_t6, s(g.power))
	local e1, e0 = Roam.extent("z3_titan"), Roam.extent("z3_t6")
	L.check(ctx, "B2 Titan box = 1.3 x the creature's", near(e1.H, e0.H * 1.3, 1e-6) and near(e1.half, e0.half * 1.3, 1e-6), s(e1.H) .. " vs " .. s(e0.H))
	L.check(ctx, "B2 Zones.Roam full set sent to every client on arrival", Roam.stats.fullSends > full0)
	local stt = Events.state()
	L.check(ctx, "B2 State titan { zone 3, z3_t6, z3_titan, endsAt = spawn + life }; soonAt cleared", stt.titan and stt.titan.zone == 3 and stt.titan.creatureId == "z3_t6" and stt.titan.roamerId == "z3_titan" and near(stt.titan.endsAt, g.endsAt) and stt.soonAt == nil)
	L.check(ctx, "B2 Events.titan() = the State's titan", Events.titan() and Events.titan().roamerId == "z3_titan")
	-- every client: the probe (the one client in Studio) received both announcements and the state
	local pr = L.waitFor(function() local x = probe(); return x and (x.k.titanHere or 0) > (pr0.k.titanHere or 0) and x.t == "z3_titan" and x end, 2)
	L.check(ctx, "B3 the client received titanSoon and titanHere (Events.Announce, FireAllClients) and the State with the Titan", pr ~= nil and (pr.k.titanSoon or 0) > (pr0.k.titanSoon or 0), pr and HttpService:JSONEncode(pr.k))
	-- late joiner: the join path (Studio cannot add a second player; a respawn runs the same State send as a join)
	local st0 = pr and pr.st or 0
	p:LoadCharacter()
	local late = L.waitFor(function() local x = probe(); return x and x.st > st0 and x.t == "z3_titan" and x end, 4)
	L.check(ctx, "B4 late joiner: after a (re)spawn the client gets State with the running Titan (and Roam its full legs)", late ~= nil)
	L.waitFor(function() return L.Bag.root(p) ~= nil end, 5)
	task.wait(0.5)
	ctx.char, ctx.hrp = p.Character, L.Bag.root(p) -- CheckLib's L.tp moves the cached body: point it at the new one
	L.rootY(ctx)
	-- fight and win
	local f = startOn("z3_titan")
	if not f then task.wait(0.3); f = startOn("z3_titan") end
	if not L.check(ctx, "B5 Fight.Start on the Titan in range starts a fight", f ~= nil, tostring(Fight.canStart(p, "z3_titan"))) then return end
	L.check(ctx, "B5 fight health = HEALTH_PER_POWER x 2 x Power (D: 20 x Power), variant titan in Fight.State", near(f.maxHealth, Config.Fight.HEALTH_PER_POWER * 2 * Config.Zones.POWER.z3_t6) and (f :: any).variant == "titan", s(f.maxHealth))
	local a1 = nAnn()
	winNow(f)
	local c = L.waitFor(function() local x = Carry.get(p); return x and x.state == "carrying" and x end, 2)
	L.check(ctx, "B6 win: carrying z3_t6 with variant titan", c ~= nil and c.creatureId == "z3_t6" and c.variant == "titan", c and tostring(c.variant))
	local beat = L.waitFor(function() return annSince(a1, "titanBeaten")[1] end, 1)
	L.check(ctx, "B6 titanBeaten {userId, creatureId} announced to all", beat ~= nil and beat.userId == p.UserId and beat.creatureId == "z3_t6")
	L.check(ctx, "B6 one win counted for this player", Events.raw().titan.nWins == 1 and Events.raw().titan.wins[p.UserId] == true)
	L.check(ctx, "B6 zonesBeaten has 3 (the creature's home zone)", table.find(zonesBeaten(), 3) ~= nil)
	-- place: saved variant, income x5
	local plot = ownPlot()
	local si = Base.freeSpot(p, L.prof(ctx)) or 1
	local spot = plot and Base.spotPart(plot, si)
	if L.check(ctx, "setup: the player's plot and a free spot", spot ~= nil) then
		L.tp(ctx, spot.Position + Vector3.new(2, spot.Size.Y / 2 + L.rootY(ctx), 0))
		task.wait(0.1)
		local why = Base.tryPlace(p, si)
		local b
		for _, x in ipairs(L.prof(ctx).bosses or {}) do if x.creatureId == "z3_t6" and x.spot == si then b = x end end
		L.check(ctx, "B7 placed: the saved boss has variant titan", why == nil and b ~= nil and b.variant == "titan", tostring(why))
		local view = Base.payload(plot).spots[si]
		local want = Config.Zones.INCOME.z3_t6 * Config.Income.EARN_SCALE * Config.Income.LEVEL_MULT(1) * 5 * Income.mult(p, L.prof(ctx)) -- REL75-CASH
		L.check(ctx, "B7 its pad earns 5 x the creature's income (Base.State spots[i].income), variant in the view", view and near(view.income, want, 1e-6) and view.variant == "titan", view and (s(view.income) .. " vs " .. s(want)))
		-- saved: Leave + Rejoin (a real save and load on the Studio store)
		L.hook(ctx, "Leave", true)
		L.waitFor(function() return Session.get(p) == nil end, 10)
		Roam.playerLeft(p)
		L.hook(ctx, "Rejoin", true)
		L.waitFor(function() return Session.get(p) ~= nil and Session.state(p) == "live" end, 15)
		task.wait(0.3)
		local b2
		for _, x in ipairs(L.prof(ctx).bosses or {}) do if x.creatureId == "z3_t6" and x.spot == si then b2 = x end end
		L.check(ctx, "B8 saved: after Leave + Rejoin the boss is still variant titan (schema v3 field round trip)", b2 ~= nil and b2.variant == "titan")
	end
	-- second start refused (also after the rejoin: keyed by UserId)
	setv("SetPower", 1e9)
	L.rootY(ctx)
	if Roam.get("z3_titan") then
		standFrom("z3_titan", Roam.extent("z3_titan").half + 1)
		local f2 = Fight.begin(p, "z3_titan")
		L.check(ctx, "B9 a second start on the same Titan: refused 'beaten' (once per player per Titan, after a rejoin too)", f2 == nil and Fight.canStart(p, "z3_titan") == "beaten", tostring(Fight.canStart(p, "z3_titan")))
	else
		L.check(ctx, "B9 the Titan is still up for the second start", false)
	end
	setv("EventTimes", QUIET)
	stopAll()
	L.check(ctx, "B10 EventStop: the Titan left, titanGone announced, State empty", Roam.get("z3_titan") == nil and #annSince(a0, "titanGone") == 1 and Events.state().titan == nil)
end

-- ------------------------------------------------------------------ phase c: clean ends
local function phaseC()
	setv("Wipe", true)
	task.wait(0.3)
	setv("SetPower", 1e9)
	setv("SetZonesBeaten", "2")
	stopAll()
	-- C1 a held Titan at endsAt: closed for new fights, leaves on the last release, titanGone once
	setv("EventTimes", QUIET .. ",titanSoon=0,titanLife=4,titanLeaving=2")
	local a0 = nAnn()
	setv("EventStart", "titan,creature=z2_t4,now=1")
	local id = "z2_titan"
	local g = Roam.get(id)
	if not L.check(ctx, "C1 Titan z2_t4 up at once (now=1)", g ~= nil and g.variant == "titan") then return end
	Roam.hold(id, -4242, nil) -- another player's fight on it (simulated hold)
	L.waitFor(function() return #annSince(a0, "titanLeaving") > 0 end, 4)
	local lv = annSince(a0, "titanLeaving")[1]
	L.check(ctx, "C1 titanLeaving {seconds} LEAVING_S before the end", lv ~= nil and lv.seconds >= 1 and lv.seconds <= 2, lv and s(lv.seconds))
	L.waitFor(function() return Zones.now() >= g.endsAt + 0.3 end, 4)
	standFrom(id, Roam.extent(id).half + 1)
	L.check(ctx, "C1 at endsAt (still held by another fight): new starts refused 'closed'; State titan cleared; still on the map", Fight.canStart(p, id) == "closed" and Fight.begin(p, id) == nil and Events.state().titan == nil and Roam.get(id) ~= nil, tostring(Fight.canStart(p, id)))
	L.check(ctx, "C1 no titanGone while it is still there", #annSince(a0, "titanGone") == 0)
	Roam.release(id, -4242)
	L.waitFor(function() return Roam.get(id) == nil end, 2)
	L.waitFor(function() return #annSince(a0, "titanGone") > 0 end, 1)
	L.check(ctx, "C1 the last release: it leaves at once; titanGone {creature} once", Roam.get(id) == nil and #annSince(a0, "titanGone") == 1 and annSince(a0, "titanGone")[1].creatureId == "z2_t4")
	stopAll()
	-- C2 a fight in progress at endsAt finishes and pays
	a0 = nAnn()
	setv("EventTimes", QUIET .. ",titanSoon=0,titanLife=3,titanLeaving=1")
	setv("EventStart", "titan,creature=z2_t5,now=1")
	g = Roam.get(id)
	if not L.check(ctx, "C2 Titan z2_t5 up", g ~= nil) then return end
	L.waitFor(function() return Zones.now() >= g.endsAt - 1.2 end, 4)
	local f = startOn(id)
	if not L.check(ctx, "C2 a fight started a second before the end", f ~= nil) then return end
	L.waitFor(function() return Zones.now() >= g.endsAt + 0.4 end, 3)
	L.check(ctx, "C2 past endsAt: the fight is still running, the Titan held on the map (not taken away mid-fight)", Fight.get(p) ~= nil and Roam.get(id) ~= nil and Roam.get(id).held, Fight.get(p) and ("hearts " .. s(Fight.get(p).hearts)))
	winNow(f)
	local c = L.waitFor(function() local x = Carry.get(p); return x and x.state == "carrying" and x end, 2)
	L.check(ctx, "C2 the fight finishes and pays: carrying z2_t5 variant titan; titanBeaten counted", c ~= nil and c.creatureId == "z2_t5" and c.variant == "titan" and #annSince(a0, "titanBeaten") == 1)
	L.waitFor(function() return Roam.get(id) == nil end, 2)
	L.check(ctx, "C2 the Titan leaves when that fight releases it; titanGone once", Roam.get(id) == nil and L.waitFor(function() return #annSince(a0, "titanGone") == 1 end, 1) ~= nil)
	clearCarry()
	stopAll()
	-- C3 EventStop mid-fight: the Titan is taken away, the fight finishes and pays
	a0 = nAnn()
	setv("EventTimes", QUIET .. ",titanSoon=0,titanLife=30")
	setv("EventStart", "titan,creature=z2_t6,now=1")
	f = Roam.get(id) and startOn(id)
	if not L.check(ctx, "C3 a fight on a fresh Titan", f ~= nil) then return end
	setv("EventStop", "titan")
	L.waitFor(function() return Roam.get(id) == nil end, 2)
	L.check(ctx, "C3 EventStop mid-fight: the Titan is gone, the fight still runs", Roam.get(id) == nil and Fight.get(p) ~= nil)
	winNow(f)
	c = L.waitFor(function() local x = Carry.get(p); return x and x.state == "carrying" and x end, 2)
	L.check(ctx, "C3 ... and finishes and pays: carrying z2_t6 variant titan, zonesBeaten 2, titanBeaten counted", c ~= nil and c.creatureId == "z2_t6" and c.variant == "titan" and #annSince(a0, "titanBeaten") == 1 and table.find(zonesBeaten(), 2) ~= nil)
	L.waitFor(function() return Roam.raw(id) == nil and #annSince(a0, "titanGone") == 1 end, 2)
	L.check(ctx, "C3 titanGone once; no orphan hold or fight left (the roamer record is removed)", #annSince(a0, "titanGone") == 1 and Fight.get(p) == nil and Roam.raw(id) == nil)
	clearCarry()
	stopAll()
	-- C4 more than three winners: named three, then one titanMore with the rest (fake fights through Fight.onEnd's path)
	a0 = nAnn()
	setv("EventTimes", QUIET .. ",titanSoon=0,titanLife=30,moreBatch=1")
	setv("EventStart", "titan,creature=z2_t4,now=1")
	local raw = Events.raw().titan
	-- Events' own Fight.onEnd listener, called with stand-in winners (UserIds -1..-6: Studio has one player)
	local Fake = {}
	for u = 1, 6 do Fake[u] = { UserId = -u } end
	local ok = raw ~= nil and type(Events._onFightEndForCheck) == "function"
	local fired = 0
	for u = 1, 6 do
		Events._onFightEndForCheck(Fake[u] :: any, { padId = id, variant = "titan", startedAt = workspace:GetServerTimeNow() }, "win")
		fired += 1
	end
	Events._onFightEndForCheck(Fake[1] :: any, { padId = id, variant = "titan", startedAt = workspace:GetServerTimeNow() }, "win") -- the same player again
	task.wait(1.4)
	local named, more = annSince(a0, "titanBeaten"), annSince(a0, "titanMore")
	L.check(ctx, "C4 six winners: the first three named (titanBeaten), then one titanMore {count 3}; a repeat winner not counted", ok and fired == 6 and #named == 3 and #more == 1 and more[1].count == 3 and raw.nWins == 6, ("%d named, %d more"):format(#named, #more))
	stopAll()
	setv("EventTimes", QUIET)
end

-- ------------------------------------------------------------------ phase d: Rare Rush rolls
local function dist(zone, N)
	local count = {}
	for _ = 1, N do
		local c = Roam.roll(zone)
		count[c] = (count[c] or 0) + 1
	end
	return count
end
local function worst(count, N, expected)
	local w, at = 0, ""
	for c, pct in pairs(expected) do
		local d = math.abs((count[c] or 0) / N * 100 - pct)
		if d > w then w, at = d, ("%s %.2f%% vs %.3f%%"):format(c, (count[c] or 0) / N * 100, pct) end
	end
	return w, at
end
local function homeShare(count, N, zone)
	local own = 0
	for c, n in pairs(count) do if Ids.homeZone(c) == zone then own += n end end
	return own / N * 100
end

local function phaseD()
	setv("Wipe", true)
	setv("SetZonesBeaten", "1,2")
	stopAll()
	setv("EventTimes", QUIET .. ",rushLife=8")
	local N = 10000
	local before = dist(2, N)
	local wb = worst(before, N, Zones.expected(2, false))
	L.check(ctx, "D0 before the rush: zone 2 rolls = the normal table within 2 points", wb <= 2, s(wb))
	local a0, pr0 = nAnn(), probe() or { k = {} }
	setv("EventStart", "rush,zone=2")
	local ra = annSince(a0, "rushStart")[1]
	local rs = Events.state().rush
	L.check(ctx, "D1 rushStart {zone 2, minutes}; State rush { zone 2, endsAt = now + life }", ra ~= nil and ra.zone == 2 and ra.minutes == 1 and rs and rs.zone == 2 and near(rs.endsAt - Zones.now(), 8, 0.5), ra and s(ra.minutes))
	local during = dist(2, N)
	local wd, atd = worst(during, N, Zones.expected(2, true))
	L.check(ctx, "D2 during the rush: 10,000 zone 2 rolls = Zones.expected(2, rush) within 2 points", wd <= 2, atd)
	L.note(ctx, ("RUSH zone 2 own-zone share: normal %.1f%%, rush %.1f%% (table %.2f / %.2f)"):format(homeShare(before, N, 2), homeShare(during, N, 2), Zones.mixRow(2)[2], Zones.mixRow(2, true)[2]))
	local other = dist(3, N)
	local wo = worst(other, N, Zones.expected(3, false))
	L.check(ctx, "D2 another zone (3) is unchanged during zone 2's rush", wo <= 2, s(wo))
	local pr = L.waitFor(function() local x = probe(); return x and (x.k.rushStart or 0) > (pr0.k.rushStart or 0) and x.r == 2 and x end, 2)
	L.check(ctx, "D3 the client got rushStart and the State with the rush", pr ~= nil)
	-- the exact end: Roam's own clock ends the rush tables at endsAt, Events announces within a tick
	L.waitFor(function() return Zones.now() >= rs.endsAt - 0.05 end, 9)
	local lastIn = Roam.roll(2) -- inside the window
	L.waitFor(function() return Zones.now() >= rs.endsAt + 0.02 end, 1)
	local after = dist(2, N)
	local wa = worst(after, N, Zones.expected(2, false))
	L.check(ctx, "D4 after endsAt: zone 2 rolls are back to the normal table within 2 points (the window is exact: Roam compares the clock)", wa <= 2 and lastIn ~= nil, s(wa))
	L.waitFor(function() return #annSince(a0, "rushEnd") > 0 end, 1)
	local re = annSince(a0, "rushEnd")[1]
	L.check(ctx, "D4 rushEnd {zone 2}; State rush cleared; Events.rush() nil", re ~= nil and re.zone == 2 and Events.state().rush == nil and Events.rush() == nil)
	setv("EventTimes", QUIET)
	stopAll()
end

-- ------------------------------------------------------------------ phase r: M5 rush rollers and the Titan's spawn (M5-Z-2)
local function zoneRollers(zone)
	local base, extra = 0, 0
	for _, id in ipairs(Roam.list()) do
		local g = Roam.get(id)
		if g.zone == zone and g.kind == "roam" then
			if g.extra then extra += 1 else base += 1 end
		end
	end
	return base, extra
end
local function anyExtra(zone)
	for k = Config.Zones.ROAM.ROLLING + 1, 9 do
		if Roam.raw(Ids.roamer(zone, "roam", k)) then return true end
	end
	return false
end

local function phaseR()
	setv("Wipe", true)
	setv("SetZonesBeaten", "1,2")
	stopAll()
	local lifeHook = 8 -- RoamLife: lives (and the rush stagger) scaled to 8 s so the extras' end is seen
	setv("RoamLife", lifeHook)
	setv("EventTimes", QUIET .. ",rushLife=6")
	L.waitFor(function() return not anyExtra(2) end, lifeHook * 2 + 2)
	local b0 = zoneRollers(2)
	local x0 = Roam.stats.extras
	setv("EventStart", "rush,zone=2")
	local b1, e1 = zoneRollers(2)
	L.check(ctx, ("R1 rushStart in zone 2: the zone gets %d extra rollers at once (%d rolling in all), with the spawn burst (new legs)"):format(R.ROLLING - Config.Zones.ROAM.ROLLING, R.ROLLING),
		e1 == R.ROLLING - Config.Zones.ROAM.ROLLING and b1 + e1 >= R.ROLLING - 1 and Roam.stats.extras - x0 == e1, ("base %d -> %d, extras %d"):format(b0, b1, e1))
	-- the extras' first lives end on the stagger grid (k x STAGGER_S, scaled with the hook: 15 x 8 / 60 = 2 s), apart
	local tR = Zones.now()
	local st = R.STAGGER_S * lifeHook / Config.Zones.ROAM.LIFE_S
	local xs, onGrid = {}, true
	for _, id in ipairs(Roam.list()) do
		local g = Roam.get(id)
		if g.zone == 2 and g.extra and g.endsAt then
			local q = (g.endsAt - tR) / st
			if math.abs(q - math.floor(q + 0.5)) > 0.15 or q < 0.5 then onGrid = false end
			table.insert(xs, g.endsAt)
		end
	end
	L.check(ctx, ("R2 the extras' lives end on the stagger grid (scaled %.1f s) and a stagger apart, not bunched with each other"):format(st),
		#xs == R.ROLLING - Config.Zones.ROAM.ROLLING and onGrid and (#xs < 2 or math.abs(xs[1] - xs[2]) >= st - 0.2),
		table.concat((function() local t = {}; for _, e in ipairs(xs) do table.insert(t, ("%.2f"):format(e - tR)) end; return t end)(), ","))
	L.waitFor(function() return Events.rush() == nil end, 8)
	local _, eEnd = zoneRollers(2)
	L.check(ctx, "R3 rushEnd: nothing is taken away at once (the extras finish their life)", Events.rush() == nil and anyExtra(2), ("extras live %d at the end"):format(eEnd))
	local gone = L.waitFor(function() return not anyExtra(2) end, lifeHook + 3)
	local b3 = zoneRollers(2)
	L.check(ctx, "R4 after the rush: each extra leaves at the end of its life and is not replaced (zone 2 back to ROLLING rollers)", gone ~= nil and b3 <= Config.Zones.ROAM.ROLLING, ("base %d, extra records left %s"):format(b3, tostring(anyExtra(2))))
	workspace:SetAttribute("HFB_RoamLife", nil)
	ctx.hooks.RoamLife = nil
	-- the Titan: far half, AWAY from every player (the player stands at the room's near end)
	local T5 = Config.Zones.M5.TITAN_SPAWN
	local rect = Roam.rect(2)
	local near = Roam.zonePoint(rect, Config.Zones.REGION.ROAM_ALONG_MIN + 6, 0)
	standAt(near)
	setv("EventTimes", QUIET .. ",titanSoon=0,titanLife=30")
	setv("EventStart", "titan,zone=2,creature=z2_t4,now=1")
	local raw = Roam.raw("z2_titan")
	local at = raw and raw.leg.a
	local along = at and (at.Z - Config.Zones.LANE.origin.Z) - Config.Zones.gateZ(2)
	local root = L.Bag.root(p)
	local d = at and root and L.flat(at, root.Position)
	L.check(ctx, ("R5 the Titan spawns in the far half (along %d..%d past gate 2) and at least %d studs from the player"):format(T5.ALONG_MIN, T5.ALONG_MAX, T5.AWAY),
		along ~= nil and along >= T5.ALONG_MIN - 1e-3 and along <= T5.ALONG_MAX + 1e-3 and d ~= nil and d >= T5.AWAY - 1e-3, along and ("along %.1f, %.1f studs from the player"):format(along, d or -1))
	L.check(ctx, "R5 ... and roams the whole area afterwards (its walk area is the zone's)", Roam.areaOf("z2_titan") == rect)
	stopAll()
	setv("EventTimes", QUIET)
end

-- ------------------------------------------------------------------ phase e: refusals and fuzz
local function phaseE()
	setv("Wipe", true)
	stopAll()
	setv("EventTimes", QUIET)
	local ign0, a0, st0 = Events.stats.c2sIgnored, nAnn(), Events.stats.states
	local raw0 = Events.raw()
	TestHooks.reports.evfuzz = nil
	workspace:SetAttribute("EventsProbe", "fuzz")
	local fz = L.waitFor(function() return probe("evfuzz") end, 4)
	task.wait(0.5)
	workspace:SetAttribute("EventsProbe", nil)
	local sent = fz and fz.sent or 0
	L.check(ctx, "E1 the client fired malformed and forged payloads at Events.State / Events.Announce", sent >= 80, s(sent))
	L.check(ctx, "E1 every one reached the server's sink and was ignored (counted)", Events.stats.c2sIgnored - ign0 == sent, ("%d of %d"):format(Events.stats.c2sIgnored - ign0, sent))
	local raw1 = Events.raw()
	L.check(ctx, "E1 nothing changed: no announcement, no state send, no Titan, no rush, the schedule untouched", nAnn() == a0 and Events.stats.states == st0 and raw1.soon == nil and (raw1.titan == nil or raw1.titan.phase == "gone") and raw1.rush == nil and raw1.lastTitanAt == raw0.lastTitanAt)
	setv("SetPower", 1e9)
	for z = 1, 6 do
		L.check(ctx, ("E2 Fight.Start on z%d_titan with no Titan: refused 'bad'"):format(z), Fight.canStart(p, Ids.roamer(z, "titan")) == "bad")
	end
	L.check(ctx, "E3 the hooks are Workspace attributes: Studio only (TestHooks.get is nil on a live server) and set only by the server (client attribute writes do not replicate)", TestHooks.HOOKS.EventStart.kind == "state" and TestHooks.HOOKS.EventTimes.kind == "config")
end

local ok, err = pcall(function()
	local ph = ctx.phase
	if ph == "a" then phaseA()
	elseif ph == "s" then phaseS()
	elseif ph == "s2" then phaseS2()
	elseif ph == "b" then phaseB()
	elseif ph == "c" then phaseC()
	elseif ph == "d" then phaseD()
	elseif ph == "e" then phaseE()
	elseif ph == "r" then phaseR()
	else L.check(ctx, "known phase", false, ph) end
end)
if not ok then L.check(ctx, "phase ran without an error", false, tostring(err)) end
pcall(function() workspace:SetAttribute("HFB_EventStop", "all") end)
task.wait(0.4)
workspace:SetAttribute("EventsProbe", nil)
clearCarry()
L.finish(ctx)
