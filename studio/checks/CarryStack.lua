if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- CarryStack (scripter E, M7 W2, 2026-12-02; requirements/m7-carry-stack.md section 8; evidence team/verification/m7-carry-stack.md).
-- PLAY MODE, on the stand-in profile (HFB_SaveOff + HFB_AgentGuard set as the last edit step; CheckLib.begin refuses the real profile).
-- Installed by checks/CarryStackInstall.lua (edit mode, after Gate "install") as ServerStorage.TmpChecks.CarryStack; one call per phase,
-- each in its own play session, after the stand-in:
--   require(game.ServerStorage.TmpChecks.StandIn)(); require(game.ServerStorage.TmpChecks.CarryStack)({ phase = "a" })
--   a  limits by rebirth (0 / 1 / 2 / 5), the testLimit seam and the CarryLimit hook, flag off = 1; a fight while carrying under the limit
--      (held at 0 speed by the fight), the win on TOP, the refusal at the limit ('carrying'), Fight.begin spam at the limit, a RUN and a
--      loss keep the stack, a Titan on top; rebirth 0 refused with one (today)
--   b  a hazard hit on a carrier of 3 (LogForce hit in a band): one HazardHit, one push, all three on the ground with their uids, one
--      timer; GRAB with the middle uid takes all three back in order; the walk-in takes the pile back; after GRAB_S all lost
--      (CarryStack end = lost); foreign / placed uids refused
--   c  DROP with 2 (BossDropped x2) and with a crate boss in the stack (back to the crate); a mixed stack is held inside the plot;
--      place one by one (Trip ends at the third place only; CarryStack end = home); Swap sells the spot's boss (today) and places the
--      top; SELL sells the top only; one spot boss per stack; a placed uid cannot be grabbed; a crate uid cannot be taken twice
--   d  leave with 2 fight + 1 crate boss (fight bosses gone, crate boss in the crate, nothing else in the save changed; end = left);
--      speed equal with 1 / 2 / 3 (and with Fast Carry); Rebirth refused 'state' while carrying 2; flag off = today's single carry;
--      the giant's win while carrying 1 adds nothing; death drops the whole stack (last: the character changes)
-- Wins are made with Fight.finish(p, f, "win") after a real Fight.begin (the Fight.Start handler's body): Systems/Punch refuses a
-- punch while p.carry ~= nil (see the evidence: the line for Punch's owner), so a real burst cannot win a fight while carrying yet.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Fight, Carry, Base, Session, Zones, Hazards = L.Config, L.Fight, L.Carry, L.Base, L.Session, L.Zones, L.Hazards
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local Analytics = require(SSS.Systems.Analytics)
local Roam = L.Roam

local ctx = L.begin("CarryStack", ARGS)
local p, hrp = ctx.p, ctx.hrp
L.rootY(ctx)
local s = L.s
local YARD = Vector3.new(206, 0.2 + L.rootY(ctx), 180)

local function prof() return Session.get(p) end
local function countUid(uid)
	local pr = prof()
	local n = 0
	for _, b in ipairs(pr.bosses) do if b.uid == uid then n += 1 end end
	for _, b in ipairs(pr.crate) do if b.uid == uid then n += 1 end end
	for _, c in ipairs(Carry.stack(p)) do if c.uid == uid then n += 1 end end
	return n
end
local function uids()
	local t = {}
	for _, c in ipairs(Carry.stack(p)) do table.insert(t, c.uid) end
	return t
end
local function same(a, b)
	if #a ~= #b then return false end
	for i = 1, #a do if a[i] ~= b[i] then return false end end
	return true
end
local function clearCarry()
	if Carry.get(p) then Carry.lose(p, "check") end
	Carry.testLimit = nil
end
local function fresh()
	clearCarry()
	ctx.expect = "hook"
	L.hook(ctx, "Wipe", true)
	L.waitFor(function() return workspace:GetAttribute("HFB_Wipe") == nil and prof() ~= nil end, 3)
	L.hook(ctx, "SetPower", 100000)
	L.waitFor(function() return prof() and prof().power == 100000 end, 2)
	L.hook(ctx, "PadFastBack", 1)
	ctx.expect = nil
end
local function setReb(n)
	ctx.expect = "hook"
	L.hook(ctx, "SetRebirths", n)
	local ok = L.waitFor(function() return prof() and prof().rebirths == n end, 3)
	ctx.expect = nil
	return ok
end
local function grantHead(cid)
	ctx.expect = "hook"
	L.hook(ctx, "GrantBoss", cid)
	local c = L.waitFor(function() local x = Carry.get(p); return x and x.state == "carrying" and x.creatureId == cid and x end, 3)
	ctx.expect = nil
	return c
end
local function push(cid, opts) return Carry.begin(p, cid, opts) end
local function standAtBoss()
	-- the anchor is away for PadFastBack after a win: wait until it is live again
	L.waitFor(function() return Roam.positionAt(L.roamerOf(L.BOSS), Zones.now()) ~= nil end, 4, 0.1)
	local ok, pos = pcall(L.nearBoss, ctx, L.BOSS)
	if ok then L.tp(ctx, pos) end
	task.wait(0.15)
end
-- start a fight at the zone 1 anchor through the handler's body; waits out 'ring' / 'beaten' / 'closed' / 'knocked'
local function startFight(timeout)
	local why, f = nil, nil
	local t0 = os.clock()
	while not f and os.clock() - t0 < (timeout or 9) do
		standAtBoss()
		why = Fight.canStart(p, L.BOSS)
		if why == nil then
			f = Fight.begin(p, L.BOSS)
		elseif why ~= "ring" and why ~= "beaten" and why ~= "closed" and why ~= "knocked" then
			break
		end
		if not f then task.wait(0.3) end
	end
	return f, why
end
local function analyticsCount(name)
	local n = 0
	for _, e in ipairs(Analytics.log) do if e.kind == "custom" and e.name == name then n += 1 end end
	return n
end
local function lastStackEnd() return Carry.stats.stackEnds[#Carry.stats.stackEnds] end
-- the CarryStack event row is scripter C's (Config/Analytics, this wave); until it lands the event is dropped by Analytics.custom: the
-- check puts the row in at runtime (tests override config at runtime) and takes it out again at the end
local A = Config.Analytics
local addedRow = false
if A.CUSTOM.CarryStack == nil then
	A.CUSTOM.CarryStack = { value = "placed", fields = { "limit", "held", "end" } }
	addedRow = true
	L.note(ctx, "Config.Analytics.CUSTOM.CarryStack missing (scripter C's row); added for this run only")
end
local function plotSpot(i) local plot = Session.plot(p); return plot and plot:FindFirstChild("Spot_" .. i) end
local function goSpot(i) L.tp(ctx, L.onPart(ctx, plotSpot(i))); task.wait(0.25) end
local function goPlot() goSpot(1) end
local function freeSpot() return Base.freeSpot(p, prof()) end
local function grantCrate(cid)
	ctx.expect = "hook"
	local n0 = #prof().crate
	L.hook(ctx, "GrantBoss", cid .. ",to=crate")
	L.waitFor(function() return #prof().crate > n0 end, 3)
	ctx.expect = nil
	local e = prof().crate[#prof().crate]
	return e and e.uid
end
-- the hazard drop at the feet with the player 20 studs away (as RelCarry), so the walk-in does not take it back at once
local function dropHere()
	local at = hrp.Position - Vector3.new(0, L.rootY(ctx), 0)
	L.tp(ctx, hrp.Position + Vector3.new(20, 0, 0))
	task.wait(0.1)
	return Carry.drop(p, at, "hazard"), at
end

local phase = ctx.phase

if phase == "a" then
	fresh()
	-- 1. limits
	local want = { [0] = 1, [1] = 2, [2] = 3, [5] = 3 }
	local got = {}
	local okAll = true
	for _, n in ipairs({ 0, 1, 2, 5 }) do
		setReb(n)
		got[n] = Carry.limit(p)
		okAll = okAll and got[n] == want[n]
	end
	L.check(ctx, "a1 limit by rebirths 0 / 1 / 2 / 5 = 1 / 2 / 3 / 3 (Config.CarryStack.LIMIT_FROM, flag on in Studio)", okAll, ("%s/%s/%s/%s"):format(s(got[0]), s(got[1]), s(got[2]), s(got[5])))
	setReb(0)
	Carry.testLimit = 3
	L.check(ctx, "a1 the testLimit seam replaces the limit (3 at rebirth 0)", Carry.limit(p) == 3, Carry.limit(p))
	Carry.testLimit = nil
	local hookKnown = pcall(L.TestHooks.get, "CarryLimit")
	if hookKnown then
		L.hook(ctx, "CarryLimit", 2)
		L.check(ctx, "a1 hook HFB_CarryLimit 2 replaces the limit at rebirth 0", Carry.limit(p) == 2, Carry.limit(p))
		workspace:SetAttribute("HFB_CarryLimit", nil)
	else
		L.note(ctx, "a1 hook CarryLimit not in TestHooks.HOOKS yet (scripter D's line): Carry.limit reads it under pcall, unset = rebirth limit")
		L.check(ctx, "a1 an unknown CarryLimit hook does not break the limit (pcall): 1 at rebirth 0", Carry.limit(p) == 1, Carry.limit(p))
	end
	setReb(5)
	L.hook(ctx, "Flag_CARRY_STACK", "off")
	L.check(ctx, "a1 flag CARRY_STACK off: the limit is 1 at rebirth 5", Carry.limit(p) == 1, Carry.limit(p))
	workspace:SetAttribute("HFB_Flag_CARRY_STACK", nil)
	-- 2. rebirth 1: carrying one, a fight starts; the win goes on top; a third start is refused 'carrying'
	setReb(1)
	local first = grantHead("z1_t2")
	L.check(ctx, "a2 setup: z1_t2 on the head (fight origin), count 1, CarryCount 1, no CarryStack attribute", first ~= nil and Carry.count(p) == 1 and p:GetAttribute("CarryCount") == 1 and p:GetAttribute("CarryStack") == nil, p:GetAttribute("CarryCount"))
	local f, why = startFight()
	L.check(ctx, "a2 rebirth 1, carrying 1: Fight.Start starts (canStart nil)", f ~= nil, tostring(why))
	if f then
		task.wait(0.4)
		L.check(ctx, "a2 the fight holds the carrier still: WalkSpeed 0 for the fight (Carry leaves it alone)", ctx.hum.WalkSpeed == 0, ctx.hum.WalkSpeed)
		L.check(ctx, "a2 the stack is still 1 during the fight", Carry.count(p) == 1 and Carry.isCarrying(p))
		local creature = f.creatureId
		Fight.finish(p, f, "win")
		local two = L.waitFor(function() return Carry.count(p) == 2 end, 2)
		local st = Carry.stack(p)
		L.check(ctx, "a2 the win goes on TOP: count 2, bottom z1_t2 (old uid), top the beaten boss (new uid)", two and st[1].uid == first.uid and st[2].creatureId == creature and st[2].uid ~= first.uid and Carry.get(p) == st[2], ("%s %s"):format(st[1] and st[1].creatureId or "-", st[2] and st[2].creatureId or "-"))
		local wantStr = ("z1_t2:%d:;%s:%d:"):format(st[1] and st[1].level or 0, creature, st[2] and st[2].level or 0)
		L.check(ctx, "a2 Player attributes: CarryCount 2, CarryStack bottom to top, CarryUid = the top, CarryLimit 2", p:GetAttribute("CarryCount") == 2 and p:GetAttribute("CarryStack") == wantStr and p:GetAttribute("CarryUid") == (st[2] and st[2].uid) and p:GetAttribute("CarryLimit") == 2, tostring(p:GetAttribute("CarryStack")))
		L.check(ctx, "a2 the first stacked win writes flags.StackSeen (true-only, Config.CarryStack.FIRST_FLAG)", prof().flags and prof().flags[Config.CarryStack.FIRST_FLAG] == true)
		L.check(ctx, "a2 the session carry: count 2, both uids, state carrying", prof().carry and prof().carry.count == 2 and #prof().carry.uids == 2 and prof().carry.state == "carrying")
		task.wait(0.3)
		L.check(ctx, "a2 after the win the carry speed is back (WalkSpeed = Carry.speed)", ctx.hum.WalkSpeed == Carry.speed(p), ("%s vs %s"):format(s(ctx.hum.WalkSpeed), s(Carry.speed(p))))
		standAtBoss()
		local why3 = Fight.canStart(p, L.BOSS)
		L.check(ctx, "a2 at the limit (2 of 2) a third Fight.Start is refused 'carrying'", why3 == "carrying", tostring(why3))
		local started = 0
		for _ = 1, 10 do if Fight.begin(p, L.BOSS) then started += 1 end end
		L.check(ctx, "a2 Fight.begin spammed 10 times at the limit: no fight, the stack unchanged (Net's rate drops the rest earlier)", started == 0 and Fight.get(p) == nil and Carry.count(p) == 2, started)
	end
	-- 3. rebirth 0: one on the head refuses a fight (today)
	clearCarry()
	setReb(0)
	grantHead("z1_t1")
	standAtBoss()
	local why0 = Fight.canStart(p, L.BOSS)
	L.check(ctx, "a3 rebirth 0, carrying 1: Fight.Start refused 'carrying' (today's rule)", why0 == "carrying", tostring(why0))
	-- 4. a RUN and a loss while carrying 2 keep the stack
	clearCarry()
	setReb(2)
	grantHead("z1_t2")
	push("z1_t3")
	local before = uids()
	local f2, w2 = startFight()
	if f2 then
		Fight.finish(p, f2, "run")
		task.wait(0.2)
		L.check(ctx, "a4 a RUN while carrying 2: still 2 on the head, same order", Carry.isCarrying(p) and same(uids(), before), table.concat(uids(), ","))
	else
		L.check(ctx, "a4 a RUN while carrying 2: the fight did not start", false, tostring(w2))
	end
	local f3, w3 = startFight(9)
	if f3 then
		Fight.finish(p, f3, "loss")
		task.wait(0.2)
		L.check(ctx, "a4 a loss while carrying 2: still 2 on the head, same order (TEAM CALL M7-GD-5)", Carry.isCarrying(p) and same(uids(), before), table.concat(uids(), ","))
		L.check(ctx, "a4 knocked down after the loss: the carry does not set a speed (WalkSpeed 0 during the knockdown)", ctx.hum.WalkSpeed == 0, ctx.hum.WalkSpeed)
		task.wait(Config.Fight.KNOCKDOWN_S + 0.4)
		L.check(ctx, "a4 after the knockdown the carry speed is back", ctx.hum.WalkSpeed == Carry.speed(p), ctx.hum.WalkSpeed)
	else
		L.check(ctx, "a4 a loss while carrying 2: the fight did not start", false, tostring(w3))
	end
	-- 13. a Titan on top
	local t = push("z1_t1", { variant = "titan" })
	L.check(ctx, "a5 a Titan won while carrying 2 goes on top with its variant (CarryStack ends ':titan', CarryVariant titan)", t ~= nil and Carry.count(p) == 3 and Carry.get(p).variant == "titan" and tostring(p:GetAttribute("CarryStack")):sub(-6) == ":titan" and p:GetAttribute("CarryVariant") == "titan", tostring(p:GetAttribute("CarryStack")))
	L.check(ctx, "a5 a fourth boss over the limit 3 is refused 'busy'", push("z1_t1") == nil and Carry.count(p) == 3)
	clearCarry()
	setReb(0)

elseif phase == "b" then
	fresh()
	setReb(2)
	L.tp(ctx, YARD)
	task.wait(0.2)
	grantHead("z1_t1")
	push("z1_t2")
	push("z1_t3")
	local order = uids()
	L.check(ctx, "b setup: 3 on the head (rebirth 2)", #order == 3, #order)
	-- 4. a hazard hit while carrying 3 (meteor band, LogForce hit)
	local hits0 = #Hazards.stats.hits
	local hh0 = analyticsCount("HazardHit")
	L.hook(ctx, "LogForce", "hit")
	local track6 = Hazards.track(6)
	local at0 = track6.home.Position + track6.across * 15 + Vector3.yAxis * L.rootY(ctx)
	L.tp(ctx, at0)
	local dropped = L.waitFor(function() local x = Carry.get(p); return x and x.state == "dropped" end, 1.5)
	workspace:SetAttribute("HFB_LogForce", nil)
	local pileNow = Carry.stack(p)
	local hit = Hazards.stats.hits[#Hazards.stats.hits]
	L.check(ctx, "b1 one hazard hit drops all three: state dropped, the pile = the same 3 uids in the same order", dropped ~= nil and same(uids(), order), table.concat(uids(), ","))
	local oneTimer = #pileNow == 3 and pileNow[1].graceEnds == pileNow[3].graceEnds and pileNow[2].graceEnds == pileNow[3].graceEnds and pileNow[1].dropPos == pileNow[3].dropPos
	L.check(ctx, "b1 one pile at the feet, one shared timer of GRAB_S (8 s)", oneTimer and pileNow[3] and math.abs(pileNow[3].graceEnds - Zones.now() - Config.Carry.GRAB_S) < 1, pileNow[3] and s(pileNow[3].graceEnds - Zones.now()))
	L.check(ctx, "b1 HazardHit logged once; one hit record with count 3", analyticsCount("HazardHit") == hh0 + 1 and #Hazards.stats.hits == hits0 + 1 and hit and hit.count == 3, ("%d hits, count %s"):format(#Hazards.stats.hits - hits0, tostring(hit and hit.count)))
	local moved = hit and math.abs((hrp.Position - hit.pos):Dot(track6.along)) or -1
	L.check(ctx, "b1 the carrier pushed about DROP_PUSH (6) studs along the lane, once", math.abs(moved - Config.Carry.DROP_PUSH) < 0.8, s(moved))
	L.check(ctx, "b1 attributes: CarryState dropped, CarryCount 3, CarryStack the pile", p:GetAttribute("CarryState") == "dropped" and p:GetAttribute("CarryCount") == 3 and p:GetAttribute("CarryStack") ~= nil)
	-- 5. grab the MIDDLE uid: all three back, same order
	local dpos = pileNow[3] and pileNow[3].dropPos
	if dpos then
		L.tp(ctx, dpos + track6.along * 7 + Vector3.yAxis * L.rootY(ctx))
		task.wait(0.05)
		local wf = Carry.tryGrab(p, "not-mine-1")
		local wg = Carry.tryGrab(p, order[2])
		L.check(ctx, "b2 a uid that is not in the pile is refused 'uid'; GRAB naming the middle boss takes the whole pile back, same order", wf == "uid" and wg == nil and Carry.isCarrying(p) and same(uids(), order), ("%s / %s"):format(tostring(wf), tostring(wg)))
	end
	L.tp(ctx, YARD)
	task.wait(0.2)
	-- walk-in grab of the pile
	local ok2, at2 = dropHere()
	task.wait(0.2) -- armed: the dropper is 20 studs away
	L.tp(ctx, at2 + Vector3.new(0, L.rootY(ctx), 0))
	local back = L.waitFor(function() return Carry.isCarrying(p) end, 1.5)
	L.check(ctx, "b3 the walk-in takes the whole pile back, same order", ok2 and back ~= nil and same(uids(), order), table.concat(uids(), ","))
	-- after the timer: all lost
	L.tp(ctx, YARD)
	local ends0 = #Carry.stats.stackEnds
	local cs0 = analyticsCount("CarryStack")
	dropHere()
	local gone = L.waitFor(function() return Carry.get(p) == nil end, Config.Carry.GRAB_S + 2)
	local n = 0
	for _, u in ipairs(order) do n += countUid(u) end
	L.check(ctx, "b4 not grabbed in GRAB_S: all three lost (no carry, none in bosses or crate)", gone ~= nil and n == 0 and prof().carry == nil, n)
	local e = lastStackEnd()
	L.check(ctx, "b4 CarryStack logged once: placed 0, limit 3, held 3, end lost", #Carry.stats.stackEnds == ends0 + 1 and e.placed == 0 and e.limit == 3 and e.held == 3 and e.ending == "lost" and analyticsCount("CarryStack") == cs0 + 1, e and (e.ending .. " " .. e.held))
	L.check(ctx, "b4 a grab after the timer: refused 'state' (nothing on the ground)", Carry.tryGrab(p, order[1]) == "state")
	clearCarry()
	setReb(0)

elseif phase == "c" then
	fresh()
	setReb(2)
	-- 6. DROP with 2 fight bosses
	L.tp(ctx, YARD)
	task.wait(0.2)
	grantHead("z1_t1")
	push("z1_t2")
	local order = uids()
	local bd0 = analyticsCount("BossDropped")
	local r = Base.tryDrop(p, true)
	L.check(ctx, "c1 DROP with 2 (fight): both on the ground in one pile; BossDropped twice", r == nil and L.carryState(ctx) == "dropped" and same(uids(), order) and analyticsCount("BossDropped") == bd0 + 2, ("%s, +%d"):format(tostring(r), analyticsCount("BossDropped") - bd0))
	local g = Carry.tryGrab(p, order[1])
	L.check(ctx, "c1 GRAB with the bottom uid at the feet: both back", g == nil and Carry.isCarrying(p) and same(uids(), order), tostring(g))
	clearCarry()
	-- DROP with a crate boss in the stack
	local crateUid = grantCrate("z1_t3")
	goPlot()
	grantHead("z1_t1")
	local tc = Base.tryTakeCrate(p, crateUid)
	L.check(ctx, "c2 TakeCrate while carrying 1 under the limit: the crate boss goes on top (count 2)", tc == nil and Carry.count(p) == 2 and Carry.get(p).uid == crateUid and Carry.get(p).origin == "crate", tostring(tc))
	-- 12. the mixed stack stays inside the plot
	local plot = Session.plot(p)
	local kept0 = Carry.stats.keptInBase + Carry.stats.pulledBack
	for i = 1, 30 do -- walk out of the plot in small steps (a real walk speed), past the front edge
		local x, y = Carry.plotLocal(plot, hrp.Position)
		if not x or not y then break end
		L.tp(ctx, hrp.Position + (Carry.plotFrame(plot) :: any).ey * -1.0)
		Carry.resetAnchor(p)
		RunService.Heartbeat:Wait()
		RunService.Heartbeat:Wait()
	end
	task.wait(0.2)
	L.check(ctx, "c3 a mixed stack (crate on a fight boss) is held inside the own plot", Carry.insideOwnPlot(p, Config.Carry.BASE_MARGIN + 0.5) and Carry.stats.keptInBase + Carry.stats.pulledBack > kept0, ("kept +%d"):format(Carry.stats.keptInBase + Carry.stats.pulledBack - kept0))
	goPlot()
	local r2 = Base.tryDrop(p, true)
	local inCrate = false
	for _, e in ipairs(prof().crate) do if e.uid == crateUid then inCrate = true end end
	L.check(ctx, "c2 DROP with a crate boss on top: the crate boss is back in the crate, the fight boss on the ground (pile of 1)", r2 == nil and inCrate and L.carryState(ctx) == "dropped" and Carry.count(p) == 1 and Carry.get(p).origin == "fight", tostring(r2))
	clearCarry()
	L.check(ctx, "c2 a crate uid cannot be taken twice: take it, then take it again", Base.tryTakeCrate(p, crateUid) == nil and Base.tryTakeCrate(p, crateUid) ~= nil and Carry.count(p) == 1)
	clearCarry()
	-- 7. place with 3, one by one; the Trip ends at the third place only
	local trips = {}
	local origTrip = Analytics.trip
	Analytics.trip = function(pl, step) if pl == p then table.insert(trips, step) end return origTrip(pl, step) end
	grantHead("z1_t1")
	push("z1_t2")
	push("z1_t3")
	local stack3 = uids()
	local ends0 = #Carry.stats.stackEnds
	local placedOk = true
	local counts = {}
	for k = 3, 1, -1 do
		local i = freeSpot()
		goSpot(i)
		local top = Carry.get(p)
		local rp = Base.tryPlace(p, i)
		placedOk = placedOk and rp == nil and top.uid == stack3[k] and countUid(stack3[k]) == 1
		table.insert(counts, Carry.count(p))
	end
	local placedTrips = 0
	for _, st in ipairs(trips) do if st == "BossPlaced" then placedTrips += 1 end end
	Analytics.trip = origTrip
	L.check(ctx, "c4 Place with 3: the top goes to the spot each time, counts 2 / 1 / 0", placedOk and counts[1] == 2 and counts[2] == 1 and counts[3] == 0, table.concat(counts, "/"))
	L.check(ctx, "c4 the Trip's BossPlaced is called once, at the third place (the stack empty)", placedTrips == 1, placedTrips)
	local e = lastStackEnd()
	L.check(ctx, "c4 CarryStack: placed 3, held 3, end home", #Carry.stats.stackEnds == ends0 + 1 and e.placed == 3 and e.held == 3 and e.ending == "home", e and e.ending)
	-- 14. a placed uid cannot come back by a grab
	L.check(ctx, "c4 a placed uid cannot be grabbed (refused, nothing carried)", Carry.tryGrab(p, stack3[3]) ~= nil and Carry.get(p) == nil)
	-- 8. Swap with 2 on an occupied spot (TEAM CALL M7-CS-2: the spot's boss is sold, the top placed there)
	grantHead("z1_t4")
	push("z1_t5")
	local two = uids()
	local occ = Base.bossAt(prof(), 1)
	goSpot(1)
	local cash0 = prof().cash
	local rs = Base.trySwap(p, 1)
	local now1 = Base.bossAt(prof(), 1)
	L.check(ctx, "c5 Swap with 2: the top goes to the spot, the spot's boss is sold (cash up), the count 1, the other still on the head", rs == nil and now1 and now1.uid == two[2] and occ and countUid(occ.uid) == 0 and prof().cash > cash0 and Carry.count(p) == 1 and Carry.get(p).uid == two[1], tostring(rs))
	-- SELL with 2: only the top
	push("z1_t6")
	local two2 = uids()
	goPlot()
	local cash1 = prof().cash
	local rsell = Base.trySell(p)
	L.check(ctx, "c6 SELL with 2: only the top sold (cash up), the bottom stays on the head", rsell == nil and prof().cash > cash1 and Carry.count(p) == 1 and Carry.get(p).uid == two2[1] and countUid(two2[2]) == 0, tostring(rsell))
	-- one spot boss per stack; a pick-up under the limit
	local spotI = 1
	local spotBoss = Base.bossAt(prof(), spotI)
	goSpot(spotI)
	local pu = Base.tryPickUp(p, spotI)
	L.check(ctx, "c7 PickUp while carrying 1 under the limit: the spot boss goes on top (origin spot, count 2)", pu == nil and Carry.count(p) == 2 and Carry.get(p).origin == "spot" and Carry.get(p).uid == spotBoss.uid, tostring(pu))
	L.check(ctx, "c7 the session carry names the spot boss (Income / Base read it)", prof().carry and prof().carry.origin == "spot" and prof().carry.uid == spotBoss.uid)
	local other = nil
	for _, b in ipairs(prof().bosses) do if b.spot ~= spotI then other = b end end
	if other then
		goSpot(other.spot)
		local pu2 = Base.tryPickUp(p, other.spot)
		L.check(ctx, "c7 a second spot boss in the same stack is refused, though there is room (TEAM CALL M7-CS-1)", pu2 ~= nil and Carry.count(p) == 2, tostring(pu2))
	end
	push("z1_t1") -- a fight boss on top of the picked-up one (count 3)
	goSpot(spotI)
	local sw = Base.trySwap(p, spotI)
	L.check(ctx, "c7 Swap onto the spot whose boss is in the stack (under the top) is refused: it is not sold", sw ~= nil and countUid(spotBoss.uid) == 2 and Carry.count(p) == 3, tostring(sw)) -- in bosses AND on the head
	goPlot()
	Base.tryDrop(p, true)
	local back = Base.bossAt(prof(), spotI)
	L.check(ctx, "c7 DROP: the spot boss is back on its spot (not carried), the two fight bosses on the ground", back and back.uid == spotBoss.uid and L.carryState(ctx) == "dropped" and Carry.count(p) == 2 and not Carry.holds(p, "spot") and prof().carry and prof().carry.origin == "fight")
	clearCarry()
	setReb(0)

elseif phase == "d" then
	fresh()
	setReb(2)
	-- 9. leave with 2 fight + 1 crate boss
	local crateUid = grantCrate("z1_t3")
	goPlot()
	grantHead("z1_t1")
	push("z1_t2")
	local tc = Base.tryTakeCrate(p, crateUid)
	local fightUids = { uids()[1], uids()[2] }
	local nB, nC, cash = #prof().bosses, #prof().crate, prof().cash
	L.check(ctx, "d1 setup: 2 fight + the crate boss on top (count 3)", tc == nil and Carry.count(p) == 3, tostring(tc))
	local ends0 = #Carry.stats.stackEnds
	L.hook(ctx, "Leave", true)
	L.waitFor(function() return Session.get(p) == nil end, 6)
	local e = lastStackEnd()
	L.check(ctx, "d1 leaving with the stack: CarryStack end left, held 3", #Carry.stats.stackEnds == ends0 + 1 and e.ending == "left" and e.held == 3, e and e.ending)
	L.hook(ctx, "Rejoin", true)
	L.waitFor(function() return Session.state(p) == "live" end, 8)
	task.wait(0.5)
	local inCrate = 0
	for _, x in ipairs(prof().crate) do if x.uid == crateUid then inCrate += 1 end end
	L.check(ctx, "d1 after the rejoin: no carry; the crate boss in the crate once; both fight bosses nowhere", Carry.get(p) == nil and prof().carry == nil and inCrate == 1 and countUid(fightUids[1]) == 0 and countUid(fightUids[2]) == 0)
	L.check(ctx, "d1 nothing else in the save changed (bosses, crate count, cash)", #prof().bosses == nB and #prof().crate == nC and prof().cash == cash, ("bosses %d/%d crate %d/%d cash %s/%s"):format(#prof().bosses, nB, #prof().crate, nC, s(prof().cash), s(cash)))
	-- 10. speed equal with 1, 2, 3 (and with Fast Carry)
	setReb(2)
	L.tp(ctx, YARD)
	local function speeds()
		clearCarry()
		local out = {}
		grantHead("z1_t1"); RunService.Heartbeat:Wait(); RunService.Heartbeat:Wait(); table.insert(out, ctx.hum.WalkSpeed)
		push("z1_t2"); RunService.Heartbeat:Wait(); RunService.Heartbeat:Wait(); table.insert(out, ctx.hum.WalkSpeed)
		push("z1_t3"); RunService.Heartbeat:Wait(); RunService.Heartbeat:Wait(); table.insert(out, ctx.hum.WalkSpeed)
		return out
	end
	local sp = speeds()
	L.check(ctx, "d2 WalkSpeed with 1, 2, 3 on the head is the same (SPEED_PER_BOSS 1)", sp[1] == sp[2] and sp[2] == sp[3] and sp[1] == Carry.speed(p), ("%s/%s/%s"):format(s(sp[1]), s(sp[2]), s(sp[3])))
	L.passesOff(ctx, { pet_zoom = "on" })
	task.wait(0.4)
	local sp2 = speeds()
	L.check(ctx, "d2 with Fast Carry owned: 1, 2, 3 still the same", sp2[1] == sp2[2] and sp2[2] == sp2[3], ("%s/%s/%s"):format(s(sp2[1]), s(sp2[2]), s(sp2[3])))
	L.passesOff(ctx)
	-- 11. rebirth refused while carrying 2
	clearCarry()
	grantHead("z1_t1")
	push("z1_t2")
	local Rebirth = require(SSS.Systems.Rebirth)
	ctx.expect = "hook"
	L.hook(ctx, "SetPower", 1e15)
	task.wait(0.3)
	ctx.expect = nil
	local rr = Rebirth.refusal(p)
	L.check(ctx, "d3 Rebirth refused while carrying 2 ('state')", rr == "state", tostring(rr))
	-- flag off: exactly the single carry
	clearCarry()
	setReb(5)
	L.hook(ctx, "Flag_CARRY_STACK", "off")
	task.wait(0.1)
	grantHead("z1_t1")
	standAtBoss()
	local wOff = Fight.canStart(p, L.BOSS)
	L.check(ctx, "d4 flag off at rebirth 5: Fight.Start refused 'carrying' with one; a second Carry.begin refused", wOff == "carrying" and push("z1_t2") == nil and Carry.count(p) == 1, tostring(wOff))
	L.check(ctx, "d4 flag off: no CarryCount / CarryStack / CarryLimit attributes", p:GetAttribute("CarryCount") == nil and p:GetAttribute("CarryStack") == nil and p:GetAttribute("CarryLimit") == nil)
	goPlot()
	local tcOff = Base.tryTakeCrate(p, grantCrate("z1_t2"))
	L.check(ctx, "d4 flag off: TakeCrate while carrying refused (today)", tcOff ~= nil and Carry.count(p) == 1, tostring(tcOff))
	workspace:SetAttribute("HFB_Flag_CARRY_STACK", nil)
	-- 13. the giant's win while carrying 1 goes to the crate, the count stays 1
	clearCarry()
	setReb(2)
	local G = SSS.Systems:FindFirstChild("Giant") and require(SSS.Systems.Giant)
	if G and G.enabled and G.enabled() then
		grantHead("z1_t1")
		L.hook(ctx, "GiantForce", "start,s=45")
		task.wait(0.5)
		local gpos = Roam.positionAt("z1_giant", Zones.now())
		local gf, gwhy = nil, nil
		if gpos then
			L.tp(ctx, gpos + Vector3.new(0, L.rootY(ctx), Roam.extent("z1_giant").half + 1.5))
			task.wait(0.15)
			gwhy = Fight.canStart(p, "z1_giant")
			gf = gwhy == nil and Fight.begin(p, "z1_giant") or nil
		end
		if gf then
			local crate0 = #prof().crate
			gf.health = 0.5
			Fight.applyBeat(p, gf.fightId, 1, "three", 3)
			task.wait(0.4)
			if Fight.get(p) then Fight.finish(p, gf, "win"); task.wait(0.4) end
			L.check(ctx, "d5 the giant won while carrying 1: the count stays 1 (it goes to the crate)", Carry.count(p) == 1 and #prof().crate >= crate0, ("count %d crate %d->%d"):format(Carry.count(p), crate0, #prof().crate))
		else
			L.check(ctx, "d5 the giant fight while carrying 1 under the limit starts", false, tostring(gwhy))
		end
		L.hook(ctx, "GiantForce", "stop")
		task.wait(0.4)
		workspace:SetAttribute("HFB_GiantForce", nil)
	else
		L.note(ctx, "d5 the giant is off (GIANT / BOSS_HOURS): not checked here")
	end
	-- 9b. death drops the whole stack (last: the character changes)
	clearCarry()
	L.tp(ctx, YARD)
	grantHead("z1_t1")
	push("z1_t2")
	local du = uids()
	ctx.hum.Health = 0
	local dead = L.waitFor(function() return Carry.get(p) == nil end, 2)
	L.check(ctx, "d6 death while carrying 2: both gone (no carry, nowhere in the save)", dead ~= nil and countUid(du[1]) == 0 and countUid(du[2]) == 0)
	setReb(0)
elseif phase == "e" then
	-- W2 merge (security review m7-security.md H1 and M2; evidence m7-w2-merge.md):
	--   e1-e2 a carrier held by a fight is pulled back to the fight spot when moved 200 studs; e3-e7 Place / Sell / Swap / PickUp /
	--   TakeCrate answer 'fight' while held; e8 the knockdown after a loss holds too; e9 after the hold a teleport is caught (samples
	--   seeded from the held spot); e10 M2: every spot full but the held spot boss's own: a crate take is refused 'full'
	local HR = Config.CarryStack.HOLD_RADIUS or 6
	local function flat(a, b) return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude end
	fresh()
	setReb(1)
	local crateUid = grantCrate("z1_t2")
	L.tp(ctx, YARD)
	grantHead("z1_t1")
	local f, why = startFight()
	if not f then
		L.check(ctx, "e0 a fight while carrying 1 at rebirth 1 starts", false, tostring(why))
	else
		task.wait(0.3)
		local spot0 = hrp.Position
		local pulled0 = Carry.stats.pulledBack
		goPlot() -- 200+ studs: the exploit move
		task.wait(0.5)
		L.check(ctx, ("e1 a carrier in a fight moved to the plot is pulled back within %d studs of the fight spot"):format(HR), flat(hrp.Position, spot0) <= HR + 1 and Carry.stats.pulledBack > pulled0, ("%.1f studs, pulled %d"):format(flat(hrp.Position, spot0), Carry.stats.pulledBack - pulled0))
		L.check(ctx, "e2 still carrying 1 and in the fight", Carry.count(p) == 1 and Fight.get(p) ~= nil)
		-- the server-side refusals do not depend on where the root is: ask with the root on the plot each time
		local function onPlot(fn) goPlot(); local r = fn(); return r end
		local fs = freeSpot()
		L.check(ctx, "e3 Base.Place while held answers 'fight'", onPlot(function() return Base.tryPlace(p, fs or 1) end) == "fight")
		L.check(ctx, "e4 Base.Sell while held answers 'fight'", onPlot(function() return Base.trySell(p) end) == "fight")
		L.check(ctx, "e5 Base.Swap while held answers 'fight'", onPlot(function() return Base.trySwap(p, 1) end) == "fight")
		L.check(ctx, "e6 Base.PickUp while held answers 'fight'", onPlot(function() return Base.tryPickUp(p, 1) end) == "fight")
		L.check(ctx, "e7 Base.TakeCrate while held answers 'fight'", onPlot(function() return Base.tryTakeCrate(p, crateUid or "x") end) == "fight")
		task.wait(0.3)
		-- a loss: the knockdown holds the carrier at the knock spot
		if Fight.get(p) then Fight.finish(p, f, "loss") end
		task.wait(0.3)
		local frozen = Fight.isFrozen(p)
		local knock = hrp.Position
		local pulled1 = Carry.stats.pulledBack
		goPlot()
		task.wait(0.4)
		L.check(ctx, "e8 in the knockdown after a loss: Place answers 'fight' and the carrier is pulled back to the knock spot", frozen and Base.tryPlace(p, fs or 1) == "fight" and flat(hrp.Position, knock) <= HR + 1 and Carry.stats.pulledBack > pulled1, ("frozen %s %.1f studs"):format(tostring(frozen), flat(hrp.Position, knock)))
		L.waitFor(function() return not Fight.isFrozen(p) end, Config.Fight.KNOCKDOWN_S + 2)
		task.wait(0.3)
		local here = hrp.Position
		local tp0 = Carry.stats.teleports
		ctx.char:PivotTo(CFrame.new(L.onPart(ctx, plotSpot(1)))) -- a raw move (L.tp would reset the movement check: that is the server's own move)
		task.wait(0.4)
		L.check(ctx, "e9 after the hold a 200-stud jump is a teleport and is pulled back (count still 1)", Carry.stats.teleports > tp0 and flat(hrp.Position, here) < 40 and Carry.count(p) == 1, ("tp +%d, %.1f studs"):format(Carry.stats.teleports - tp0, flat(hrp.Position, here)))
	end
	-- e10 (M2): fill every unlocked spot, pick one up, take a crate boss: refused 'full' (its only spot is the held boss's)
	clearCarry()
	fresh()
	setReb(1)
	local cu = grantCrate("z1_t2")
	ctx.expect = "hook"
	local unlocked = Base.unlocked(p, prof())
	for i = 1, Config.Base.MAX_SPOTS do
		if unlocked[i] and not Base.bossAt(prof(), i) then
			L.hook(ctx, "GrantBoss", "z1_t1,to=" .. i)
			L.waitFor(function() return Base.bossAt(prof(), i) ~= nil end, 2)
		end
	end
	ctx.expect = nil
	goSpot(1)
	local pu = Base.tryPickUp(p, 1)
	local nFree = Base.freeSpotCount(p, prof())
	local tc = Base.tryTakeCrate(p, cu or "x")
	L.check(ctx, "e10 M2: all spots full, the spot 1 boss on the head, a crate take answers 'full' (no stuck top)", pu == nil and tc == "full" and Carry.count(p) == 1, ("pickUp %s free %d take %s count %d"):format(tostring(pu), nFree, tostring(tc), Carry.count(p)))
	clearCarry()
	setReb(0)
else
	L.check(ctx, "known phase (a, b, c, d, e)", false, phase)
end

if addedRow then A.CUSTOM.CarryStack = nil end
clearCarry()
L.finish(ctx)
