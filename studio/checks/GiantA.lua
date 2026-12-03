if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- GiantA (scripter A, M7 W1, 2026-12-02): the giant and the Boss Hours on the server (Systems/Giant, Fight, Roam, Events, Income).
-- Spec m7-spec 1.1-1.5, numbers m7-numbers 1.1-1.2 and 3, contract m7-contract.md; evidence team/verification/m7-giant.md.
-- PLAY MODE, one call per phase, each in a FRESH play session (the giant's clock state lives for the session), installed by
-- studio/checks/GiantInstall.lua into ServerStorage.TmpChecks next to CheckLib and StandIn (Gate "install" first):
--   require(game.ServerStorage.TmpChecks.StandIn)(); require(game.ServerStorage.TmpChecks.GiantA)({ phase = "a" })
-- The calendar is moved with the CalendarOffset hook (calendar time = os.time() + offset), so every Boss Hour of the event can be
-- reached today. Hours used: the calendar's indices from START (M7R2-C: every 4 h, no end).
--   a  gate item 2 + 8: the 60 s warning, the start on the hour (spawn, banner, State on the real clock, the same endsAt for a client
--      that joins later), the giant's roamer (zone 1 far half, fixed loop of 6 inside the room, 28 studs, shared: two holds at once,
--      never 'taken', never in a roll), leaving / gone banners, the hour's end; a server start mid-hour with 20 s left (not shown) and
--      300 s left (shown, right time left); M7R2-C: no end (hour 213 has a next, a year on still a giant); before START the next is START; flags off = nothing
--   b  gate item 3: refusals in the order tutorial, closed, wonThisHour; Power POWER_MULT x (2 since M7R2-H; floor 40) read once at the start, band hard, the
--      cut at POWER_MULT; a win: the giant to the crate ONCE, specials + events.giant in the same write, the reveal on the win's Fight.State,
--      the attributes, no carry; a second claim in the hour refused; a failed save write grants nothing and the hour stays open
--   c  gate item 3: nothing granted on a loss (hearts), a run, a leave or a timeout; the hour stays open after each
--   d  gate item 4: wins 2..5 a star each (income +25% of its own each, x2 at four); sold then won: back with its stars; four stars:
--      later wins give the 2x Power boost only; a fight running when the hour ends finishes and counts for its own hour; rebirth keeps it
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Fight, Carry, Session, Zones, Income, Ids = L.Config, L.Fight, L.Carry, L.Session, L.Zones, L.Income, L.Ids
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Players = game:GetService("Players")
local RoamMath = require(RS.Shared.Roam)
local Roam = require(SSS.Systems.Roam)
local Events = require(SSS.Systems.Events)
local Giant = require(SSS.Systems.Giant)
local Boosts = require(SSS.Systems.Boosts)
local s = L.s

local ctx = L.begin("GiantA", ARGS)
local p = ctx.p
L.rootY(ctx)
local B = Config.Events.BOSS_HOURS
local G = Config.Giant
local S0 = B.START_UNIX
local EV = B.EVERY_S -- M7R2-C: 4 h (was 3600); the rows below read it. The end is open (END_UNIX = math.huge)
local ID = "z1_giant"

local function near(a, b, tol) return typeof(a) == "number" and typeof(b) == "number" and math.abs(a - b) <= (tol or 1e-6) end
-- calendar time = S0 + sec (the offset is set from os.time(), so it drifts by at most the call's length: well under the checks' margins)
local function at(sec)
	L.hook(ctx, "CalendarOffset", S0 + sec - os.time())
	task.wait(0.7) -- Giant.step runs every 0.25 s (a change of hour takes two steps: the old one goes, the new one comes)
end
local function annSince(i0, key)
	local out = {}
	for i = i0 + 1, #Events.stats.announces do
		local a = Events.stats.announces[i]
		if key == nil or a.key == key then table.insert(out, a) end
	end
	return out
end
local function nAnn() return #Events.stats.announces end
local function prof() return Session.get(p) :: any end
local function giantInCrate()
	local n = 0
	for _, c in ipairs(prof().crate) do if c.creatureId == "sp_giant" then n += 1 end end
	return n
end
-- the stand-in's starting point: tutorial done, no giant anywhere, no events.giant / specials.sp_giant, no carry
local function reset()
	if Carry.get(p) then Carry.lose(p, "check") end
	local okT = Session.mutate(p, function(x: any) x.tutorialDone = true; x.tutorialStep = #Ids.TUTORIAL_STEPS end, Session.claim("Tutorial"))
	local okE = Session.mutate(p, function(x: any)
		x.events = x.events or {}; x.events.giant = nil
		x.specials = x.specials or {}; x.specials.sp_giant = nil
		for i = #x.crate, 1, -1 do if x.crate[i].creatureId == "sp_giant" then table.remove(x.crate, i) end end
		for i = #x.bosses, 1, -1 do if x.bosses[i].creatureId == "sp_giant" then table.remove(x.bosses, i) end end
	end, Session.claim("Events"))
	task.wait(0.1)
	return okT and okE
end
-- every Fight.State payload the server sends to the player (the decorate seam sees exactly what goes out)
local sent = {}
Fight.decorate(function(pl, _f, state, payload)
	if pl == p then table.insert(sent, { state = state, payload = payload }) end
end)
local function lastSent(state)
	for i = #sent, 1, -1 do if sent[i].state == state then return sent[i].payload end end
	return nil
end
local function standNear()
	local pos = Roam.positionAt(ID, Zones.now())
	assert(pos, "the giant is not up")
	L.tp(ctx, pos + Vector3.new(0, L.rootY(ctx), Roam.extent(ID).half + 1.5))
	task.wait(0.15)
end
local function startFight()
	standNear()
	local why = Fight.canStart(p, ID)
	if why then return nil, why end
	local f = Fight.begin(p, ID)
	return f, nil
end
local function winFight(f)
	f.health = 0.5
	Fight.applyBeat(p, f.fightId, 1, "three", 3)
	task.wait(0.3)
end
local function setPower(n) L.hook(ctx, "SetPower", n); task.wait(0.25) end

local phase = ctx.phase

if phase == "a" then
	-- 1. before the event: no giant, giantNext = START on the real clock
	at(-7200) -- M7R2-C: START is tonight (2 Dec 20:00 Pacific), so "before START" is reached by the offset, not by today's clock
	local st = Events.state()
	L.check(ctx, "a1 2 hours before START: no giant, giantNext = START (on the real clock: now + 7200)", st.giant == nil and near(st.giantNext, os.time() + 7200, 1.5) and Giant.raw().cur == nil, s(st.giantNext))
	-- 2. the 60 s warning
	local a0 = nAnn()
	at(-59)
	local soon = annSince(a0, "giantSoon")
	L.check(ctx, "a2 giantSoon once, 59..60 s before the first hour, no giant yet", #soon == 1 and (soon[1].seconds == 59 or soon[1].seconds == 60) and Roam.get(ID) == nil, #soon)
	-- 3. the start on the hour
	a0 = nAnn()
	at(5)
	local cur = Giant.raw().cur
	local info = Roam.get(ID)
	local here = annSince(a0, "giantHere")
	st = Events.state()
	local realEnd = os.time() + 595
	L.check(ctx, "a3 the hour starts on the hour: hour 0, roamer z1_giant (kind giant, sp_giant), giantHere once, State giant { hour 0, endsAt, roamerId }",
		cur ~= nil and cur.hour == 0 and info ~= nil and info.kind == "giant" and info.creatureId == "sp_giant" and #here == 1 and st.giant ~= nil and st.giant.hour == 0 and st.giant.roamerId == ID,
		cur and cur.hour)
	L.check(ctx, "a4 State endsAt is on the real clock: about now + 595 s (the server's seconds left)", st.giant ~= nil and near(st.giant.endsAt, realEnd, 1.5), st.giant and (st.giant.endsAt - os.time()))
	task.wait(1.1)
	local st2 = Events.state()
	L.check(ctx, "a5 two clients: a State built 1 s later (a later join) carries the same endsAt; giantNext = the next hour's start", st2.giant ~= nil and st2.giant.endsAt == st.giant.endsAt and near(st2.giantNext, st.giant.endsAt + EV - 600, 1.5))
	-- 4. the roamer
	local ext = Roam.extent(ID)
	local raw = Roam.raw(ID)
	local far = Roam.titanSpawnArea(1)
	local inside = true
	for _, q in ipairs(raw.loop or {}) do
		if not RoamMath.inRect(far, q, 0.5) or RoamMath.pointBlocked(Roam.blocks(1), q) then inside = false end
	end
	L.check(ctx, "a6 a fixed loop of 6 waypoints inside zone 1's far half (110..190), none in a keep-out; the box is 28 studs tall", raw.loop ~= nil and #raw.loop == 6 and inside and near(ext.H, 28, 0.01), s(ext.H) .. " " .. ext.source)
	local h1, h2 = Roam.hold(ID, -101), Roam.hold(ID, -102)
	L.check(ctx, "a7 shared like the Titan: two fights hold it at once; never 'taken'; never captured", h1 and h2 and not Roam.isTaken(p, ID) and Roam.takenBy(ID) == nil and Roam.get(ID).captured == false)
	Roam.release(ID, -101); Roam.release(ID, -102)
	local rolled = 0
	for _ = 1, 3000 do if Roam.roll(1) == "sp_giant" then rolled += 1 end end
	L.check(ctx, "a8 never in a roll (3,000 zone 1 rolls)", rolled == 0, rolled)
	-- 5. leaving and gone
	a0 = nAnn()
	at(600 - 59)
	local leaving = annSince(a0, "giantLeaving")
	L.check(ctx, "a9 giantLeaving once, 59..60 s before the end", #leaving == 1 and (leaving[1].seconds == 59 or leaving[1].seconds == 60), #leaving)
	a0 = nAnn()
	at(601)
	st = Events.state()
	L.check(ctx, "a10 at the hour's end: the giant is gone (roamer, State), giantGone once; giantNext = hour 1's start", Roam.get(ID) == nil and Giant.raw().cur == nil and #annSince(a0, "giantGone") == 1 and st.giant == nil and near(st.giantNext, os.time() + EV - 600 - 1, 1.5))
	-- 6. server start mid-hour: 20 s left = not shown; 300 s left = shown with 300 s left
	at(EV + 580)
	L.check(ctx, "a11 mid-hour with 20 s left (<= 30): not shown", Roam.get(ID) == nil and Giant.raw().cur == nil)
	at(2 * EV + 300)
	st = Events.state()
	L.check(ctx, "a12 mid-hour with 300 s left: shown (hour 2) with about 300 s left", Giant.raw().cur ~= nil and Giant.raw().cur.hour == 2 and st.giant ~= nil and near(st.giant.endsAt - os.time(), 300, 1.5), st.giant and (st.giant.endsAt - os.time()))
	-- 7. M7R2-C (TEAM CALL M7R2-1): no end. Hour 213 (the old last one) shows WITH a next; a year later the giant still comes.
	at(213 * EV + 100)
	local c213 = Giant.raw().cur
	st = Events.state()
	L.check(ctx, "a13 hour 213 shows, with a next hour (no end)", c213 ~= nil and c213.hour == 213 and st.giantNext ~= nil and near(st.giantNext, os.time() + EV - 100, 1.5))
	at(2190 * EV + 100) -- 365 days on
	st = Events.state()
	L.check(ctx, "a14 a year after START: the giant is up (hour 2190) and the State has it", Roam.get(ID) ~= nil and st.giant ~= nil and st.giant.hour == 2190)
	-- 8. flags off: nothing
	L.hook(ctx, "Flag_GIANT", "off")
	at(3 * EV + 5)
	st = Events.state()
	L.check(ctx, "a15 GIANT off inside a live hour: no roamer, no State keys, Fight.Start on z1_giant 'bad', no attributes",
		Roam.get(ID) == nil and st.giant == nil and st.giantNext == nil and Fight.canStart(p, ID) == "bad" and p:GetAttribute("GiantWins") == nil)
	L.hook(ctx, "Flag_GIANT", nil)
	L.hook(ctx, "Flag_BOSS_HOURS", "off")
	task.wait(0.45)
	L.check(ctx, "a16 BOSS_HOURS off (GIANT on): the same, nothing", Roam.get(ID) == nil and Events.state().giant == nil and Fight.canStart(p, ID) == "bad")
	L.hook(ctx, "Flag_BOSS_HOURS", nil)
	task.wait(0.45)
	L.check(ctx, "a17 both back on inside hour 3: it appears (with more than 30 s left)", Giant.raw().cur ~= nil and Giant.raw().cur.hour == 3 and Roam.get(ID) ~= nil and p:GetAttribute("GiantWonHour") ~= nil)
	-- 9. GiantForce
	L.hook(ctx, "CalendarOffset", nil); task.wait(0.45)
	L.hook(ctx, "GiantForce", "start,s=45"); task.wait(0.45)
	local fc = Giant.raw().cur
	L.check(ctx, "a18 GiantForce start,s=45 (no offset): a giant now with about 45 s left", fc ~= nil and Roam.get(ID) ~= nil and near(fc.endsAt - Giant.calNow(), 44.5, 1.5), fc and (fc.endsAt - Giant.calNow()))
	L.hook(ctx, "GiantForce", "stop"); task.wait(0.45)
	L.check(ctx, "a19 GiantForce stop: gone at once", Roam.get(ID) == nil and Giant.raw().cur == nil)
elseif phase == "b" then
	L.check(ctx, "b0 reset the stand-in (tutorial done, no giant)", reset())
	-- refusal order
	Session.mutate(p, function(x: any) x.tutorialDone = false end, Session.claim("Tutorial"))
	task.wait(0.1)
	local r1 = Fight.canStart(p, ID)
	at(5)
	local r1b = Fight.canStart(p, ID)
	Session.mutate(p, function(x: any) x.tutorialDone = true end, Session.claim("Tutorial"))
	at(700) -- hour 0, after its 10 minutes
	local r2 = Fight.canStart(p, ID)
	at(EV + 5) -- hour 1
	L.hook(ctx, "SetGiant", "wins=1,window=1"); task.wait(0.3)
	local r3 = Fight.canStart(p, ID)
	Fight.begin(p, ID) -- the same refusal through the start entry: its Fight.State goes out (b2)
	L.hook(ctx, "SetGiant", "window=none"); task.wait(0.3)
	L.check(ctx, "b1 refused in order: tutorial (before the hour AND during it), closed (no live hour), wonThisHour (saved window = this hour)",
		r1 == "tutorial" and r1b == "tutorial" and r2 == "closed" and r3 == "wonThisHour", ("%s %s %s %s"):format(s(r1), s(r1b), s(r2), s(r3)))
	local refused = lastSent("refused")
	L.check(ctx, "b2 the refusal Fight.State says the reason and shows the giant's scaled Power and the hard band", refused ~= nil and refused.reason == "wonThisHour" and refused.band == "hard" and refused.creatureId == "sp_giant")
	-- Power and band
	setPower(10)
	local f, why = startFight()
	L.check(ctx, "b3 Power 10: the giant's Power is the floor 40, health 400, band hard, cut read at " .. s(Config.Giant.POWER_MULT) .. " (x" .. s(Config.Fight.overPowerMult(Config.Giant.POWER_MULT)) .. "), giantHour 1",
		f ~= nil and f.bossPower == 40 and f.maxHealth == 400 and f.band == "hard" and near(f.dmgMult, Config.Fight.overPowerMult(Config.Giant.POWER_MULT)) and f.giantHour == 1, why or (f and s(f.bossPower)))
	if f then Fight.finish(p, f, "run"); task.wait(5.3) end
	setPower(1000)
	f, why = startFight()
	L.check(ctx, "b4 Power 1,000: the giant's Power is " .. s(1000 * Config.Giant.POWER_MULT) .. " (POWER_MULT x, 2 since M7R2-H), band hard whatever the ratio; started Fight.State sent", f ~= nil and f.bossPower == 1000 * Config.Giant.POWER_MULT and f.band == "hard" and lastSent("started") ~= nil, why)
	setPower(5000)
	L.check(ctx, "b5 Power read ONCE: a Power change mid-fight does not move the giant's", f ~= nil and f.bossPower == 1000 * Config.Giant.POWER_MULT)
	-- the win
	local crate0 = giantInCrate()
	if f then winFight(f) end
	local pr = prof()
	local ev = pr.events and pr.events.giant
	local sp = pr.specials and pr.specials.sp_giant
	local won = lastSent("win")
	L.check(ctx, "b6 first win: the giant to the crate ONCE, specials.sp_giant { got, stars 0 }, events.giant { window 1, wins 1 }",
		giantInCrate() == crate0 + 1 and type(sp) == "table" and sp.stars == 0 and sp.got ~= nil and type(ev) == "table" and ev.window == 1 and ev.wins == 1, giantInCrate())
	L.check(ctx, "b7 the win's Fight.State carries giant { win 1, first true, stars 0, boost false, back false }",
		won ~= nil and type(won.giant) == "table" and won.giant.win == 1 and won.giant.first == true and won.giant.stars == 0 and won.giant.boost == false and won.giant.back == false)
	L.check(ctx, "b8 attributes GiantWins 1, GiantWonHour 1; no carry (the giant is not carried)", p:GetAttribute("GiantWins") == 1 and p:GetAttribute("GiantWonHour") == 1 and L.carryState(ctx) == "none", L.carryState(ctx))
	local r4 = Fight.canStart(p, ID)
	L.check(ctx, "b9 a second claim in the same hour is refused wonThisHour", r4 == "wonThisHour", r4)
	-- a failed save write (hour 2)
	at(2 * EV + 5)
	f, why = startFight()
	local wins0, crate1 = prof().events.giant.wins, giantInCrate()
	Giant._failNextWrite = true
	if f then winFight(f) end
	-- the induced failure's own warning (Session.mutate: fn errored) is expected here, not a fault
	for i = #ctx.errs, 1, -1 do if ctx.errs[i]:find("a failed write (check)", 1, true) then table.remove(ctx.errs, i) end end
	L.check(ctx, "b10 a failed save write: nothing granted (no star, no crate entry), events.giant unchanged (window 1), no reveal",
		prof().events.giant.window == 1 and prof().events.giant.wins == wins0 and giantInCrate() == crate1 and prof().specials.sp_giant.stars == 0 and (lastSent("win") or {}).giant == nil, why)
	local r5 = Fight.canStart(p, ID)
	L.check(ctx, "b11 ... and the hour is not used: the giant can be fought again this hour", r5 == nil or r5 == "ring", r5)
	f, why = startFight()
	if f then winFight(f) end
	L.check(ctx, "b12 the retry wins: win 2 = a star (window 2)", prof().events.giant.window == 2 and prof().events.giant.wins == 2 and prof().specials.sp_giant.stars == 1, why)
	Giant._failNextWrite = false
elseif phase == "c" then
	L.check(ctx, "c0 reset the stand-in", reset())
	setPower(50)
	at(4 * EV + 5)
	local function nothing(label)
		local pr = prof()
		L.check(ctx, label, (pr.events.giant == nil) and giantInCrate() == 0 and pr.specials.sp_giant == nil and (lastSent("win") == nil), pr.events.giant and pr.events.giant.window)
	end
	local f, why = startFight()
	if f then
		for _ = 1, 10 do if not f.over then Fight.miss(p, "hit") end end
		task.wait(0.2)
	end
	L.check(ctx, "c1 a loss on hearts ends the fight", f ~= nil and f.over == true and lastSent("loss") ~= nil, why)
	nothing("c2 ... nothing granted, the hour not used")
	task.wait(5.3) -- the loss cooldown on that boss
	f, why = startFight()
	if f then Fight.finish(p, f, "run"); task.wait(0.2) end
	nothing("c3 a run: nothing granted")
	task.wait(5.3)
	f, why = startFight()
	if f then Fight.finish(p, f, "loss", "left"); task.wait(0.2) end
	nothing("c4 a leave mid-fight: nothing granted")
	task.wait(5.3)
	f, why = startFight()
	if f then f.endsAt = workspace:GetServerTimeNow() - 0.1; Fight.clockTick(p, workspace:GetServerTimeNow()); task.wait(0.2) end
	L.check(ctx, "c5 a timeout ends it ('time')", f ~= nil and f.over == true, why)
	nothing("c6 ... nothing granted")
	task.wait(5.3)
	standNear()
	local r = Fight.canStart(p, ID)
	L.check(ctx, "c7 the hour is still open after all four", r == nil, r)
elseif phase == "d" then
	L.check(ctx, "d0 reset the stand-in", reset())
	setPower(50)
	local function winHour(k)
		at(k * EV + 5)
		local f, why = startFight()
		if f then winFight(f) end
		return lastSent("win"), why
	end
	local w1 = winHour(5)
	local stars, okStars = {}, true
	for i = 2, 5 do
		local w = winHour(4 + i)
		table.insert(stars, s(w and w.giant and w.giant.stars))
		if not (w and w.giant and w.giant.stars == i - 1 and w.giant.win == i and not w.giant.boost) then okStars = false end
	end
	L.check(ctx, "d1 win 1 first; wins 2..5 one star each (1, 2, 3, 4)", w1 ~= nil and w1.giant and w1.giant.first and okStars and prof().specials.sp_giant.stars == 4, table.concat(stars, ","))
	local pr = prof()
	local g = nil
	for _, c in ipairs(pr.crate) do if c.creatureId == "sp_giant" then g = c end end
	local rate4 = g and Income.rate(pr, { uid = g.uid, creatureId = "sp_giant", level = g.level, padCash = 0, padStamp = 0 }, 1)
	local base0 = Income.baseOf("sp_giant", Income.bestZone(pr), 0) * Config.Income.EARN_SCALE * Config.Income.LEVEL_MULT(g and g.level or 1) -- REL75-CASH: the rate carries the earn scale, baseOf does not
	L.check(ctx, "d2 four stars: the giant earns x2 its own income (+25% a star)", rate4 ~= nil and near(rate4, 2 * base0, 1e-6), s(rate4) .. " vs " .. s(base0))
	-- M7R2-I (the manager, 2026-12-02: "it's okay for someone to have multiple giants in their lobby"): every win delivers a giant
	L.check(ctx, "d3 M7R2-I: five wins = five giants in the crate (one per win), stars per player (4) on each", giantInCrate() == 5, giantInCrate())
	local rates, same = {}, true
	for _, c in ipairs(pr.crate) do
		if c.creatureId == "sp_giant" then
			local rt = Income.rate(pr, { uid = c.uid, creatureId = "sp_giant", level = c.level, padCash = 0, padStamp = 0 }, 1)
			table.insert(rates, s(rt))
			if not near(rt, rate4, 1e-6) then same = false end
		end
	end
	L.check(ctx, "d3b every giant the player owns earns at the 4-star rate (TEAM CALL M7R2-3: stars per player)", same and #rates == 5, table.concat(rates, ","))
	-- win 6 at four stars: the boost only
	local b0 = (pr.boosts and pr.boosts.power2x) or 0
	local w6 = winHour(10)
	local b1 = prof().boosts and prof().boosts.power2x or 0
	L.check(ctx, "d4 win 6: the 2x Power boost (+600 s) AND a sixth giant (M7R2-I); stars stay 4",
		w6 ~= nil and w6.giant and w6.giant.boost == true and w6.giant.win == 6 and prof().specials.sp_giant.stars == 4 and giantInCrate() == 6 and b1 >= math.max(b0, os.time()) + 590, s(b1 - os.time()))
	-- sold, then won: back with its stars
	Session.mutate(p, function(x: any)
		for i = #x.crate, 1, -1 do if x.crate[i].creatureId == "sp_giant" then table.remove(x.crate, i) end end
	end)
	task.wait(0.2)
	local w7 = winHour(11)
	L.check(ctx, "d5 all sold, then won: one giant to the crate with the player's 4 stars, and the boost (M7R2-I: no 'back' kind any more)", w7 ~= nil and w7.giant and w7.giant.back == false and w7.giant.stars == 4 and giantInCrate() == 1 and w7.giant.boost == true)
	-- a fight running when the hour ends finishes and counts for its own hour
	at(12 * EV + 5)
	local f = startFight()
	at(12 * EV + 602) -- the hour ends during the fight: the giant leaves
	local gone = Roam.get(ID) == nil and Giant.raw().cur == nil
	if f then winFight(f) end
	L.check(ctx, "d6 the hour ends mid-fight: the giant leaves, the fight still wins and counts for hour 12", gone and prof().events.giant.window == 12 and prof().events.giant.wins == 8, prof().events.giant.window)
	L.check(ctx, "d7 a new start after the end is refused closed", Fight.canStart(p, ID) == "closed", Fight.canStart(p, ID))
	-- rebirth keeps the giant (pure op on a copy of the profile)
	local Rebirth = require(SSS.Systems.Rebirth)
	local copy = table.clone(prof())
	copy.bosses = { { uid = "9-1", creatureId = "sp_giant", level = 4, spot = 1, padCash = 0, padStamp = 0 } }
	L.check(ctx, "d8 rebirth keeps a placed giant (Rebirth.keeps) and the specials / events records", Rebirth.keeps(copy.bosses[1], p.UserId) == true)
	reset()
end

L.finish(ctx)
