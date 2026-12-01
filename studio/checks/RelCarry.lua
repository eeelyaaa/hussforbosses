if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- RelCarry (release fixes, scripter-relfix, 2026-11-30; team/verification/release-carry-fixes.md). PLAY MODE, on the stand-in profile
-- (HFB_SaveOff = true + HFB_AgentGuard armed in edit mode first; CheckLib.begin refuses the REAL profile). Installed by Gate.lua as
-- ServerStorage.TmpChecks.RelCarry; one call per phase (each well under 50 s):
--   require(game.ServerStorage.TmpChecks.RelCarry)({ phase = "a" })  R1 drop, then beat a different boss in the grab window; R4 two drops;
--                                                                    R5 grab the first after winning the second; R6 no duplicate (placed)
--   require(game.ServerStorage.TmpChecks.RelCarry)({ phase = "b" })  R2 drop, the timer runs out, win again; R3 drop then leave + rejoin;
--                                                                    R7 drop, fight, lose on the clock: nothing granted
--   require(game.ServerStorage.TmpChecks.RelCarry)({ phase = "c" })  D1-D9 the DROP button's server rules (Base.tryDrop, Carry.Drop)
--     REL-CARRY-10 (the manager, 2026-11-30: "it can stay for the regular 8 - 10 secfonds like when they run into an obstacle"): D4, D7 and
--     D8 asserted "DROP throws the boss away" (gone, out of the crate, out of bosses); the SPEC changed, so they now assert the hazard drop
--     (a fight boss on the ground at the feet, a crate boss back in the crate, a spot boss back on its spot). Not loosened: each still
--     checks cash, bosses, crate and where the uid is.
--   phases "d1", "d2" (REL-CARRY-10 / 11, new): DROP = the hazard drop, server and client: on the ground N s, grab back (GRAB and a real
--     walk-in), the timer ends, DROP A + beat B, a crate / spot carry after a DROP, the analytics event
--   phases "s1".."s6" (REL-HAZ-1, new): a player STANDING STILL in each hazard's path (one teleport in, then no PivotTo), with and without a
--     boss, and walking back into the dropped boss (a real walk): hits, passes, gaps, pushes, drops, HazardHit events, the grab timer
-- The drops are made with Carry.drop (the one function Systems/Hazards calls on a hit; the hazard's own hit test is Hazards/HazardWay's),
-- with the player moved away first so the walk-in grab does not take the boss back at once. Wins come from the real client
-- (AutoRelease perfect at SetPower 100000); the fight is started through Fight.begin (the Fight.Start handler's body).
-- BEFORE the fix (code as of 9f3dc93) rows R1a, R1b, R1c, R2 (inside the window), R4b fail: Fight.canStart answered 'carrying' while a boss
-- lay dropped (Systems/Fight canStartRoamer: p.carry ~= nil) and a win could not reach the head (Carry.begin 'busy').
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Fight, Carry, Base, Session = L.Config, L.Fight, L.Carry, L.Base, L.Session

local ctx = L.begin("RelCarry", ARGS)
local p, hrp = ctx.p, ctx.hrp
L.rootY(ctx)

local function prof() return Session.get(p) end
local function countUid(uid)
	local pr = prof()
	local n = 0
	for _, b in ipairs(pr.bosses) do if b.uid == uid then n += 1 end end
	for _, b in ipairs(pr.crate) do if b.uid == uid then n += 1 end end
	local c = Carry.get(p)
	if c and c.uid == uid then n += 1 end
	return n
end

local function fresh()
	ctx.expect = "hook"
	L.hook(ctx, "Wipe", true)
	L.waitFor(function() return workspace:GetAttribute("HFB_Wipe") == nil and prof() ~= nil end, 3)
	L.hook(ctx, "SetPower", 100000)
	L.waitFor(function() return prof() and prof().power == 100000 end, 2)
	L.hook(ctx, "PadFastBack", 1)
	ctx.expect = nil
end

local function grantHead(cid)
	ctx.expect = "hook"
	L.hook(ctx, "GrantBoss", cid)
	local c = L.waitFor(function() local x = Carry.get(p); return x and x.state == "carrying" and x.creatureId == cid and x end, 3)
	ctx.expect = nil
	return c
end

-- the hazard's drop at the player's feet, the player already 20 studs away (a hazard pushes the carrier 6 back)
local function dropHere()
	local at = hrp.Position - Vector3.new(0, L.rootY(ctx), 0)
	L.tp(ctx, hrp.Position + Vector3.new(20, 0, 0))
	task.wait(0.1)
	local ok = Carry.drop(p, at, "hazard")
	return ok, at
end

-- stand at the zone 1 anchor and start the fight through the handler's body; returns the fight and the refusal before it
local function startFight()
	local why, f = nil, nil
	local t0 = os.clock()
	while not f and os.clock() - t0 < 6 do
		L.tp(ctx, L.nearBoss(ctx, L.BOSS))
		task.wait(0.15)
		why = Fight.canStart(p, L.BOSS)
		if why == nil then
			f = Fight.begin(p, L.BOSS)
		elseif why ~= "ring" and why ~= "beaten" then
			break -- a real refusal (carrying, closed, running): report it
		end
		if not f then task.wait(0.4) end
	end
	return f, why
end

local function winFight()
	local f, why = startFight()
	if not f then return nil, why end
	L.hook(ctx, "AutoRelease", "perfect")
	local fid = f.fightId
	local e = L.waitFor(function()
		for i = #Fight.stats.log, 1, -1 do local x = Fight.stats.log[i]; if x.fightId == fid and (x.kind == "win" or x.kind == "loss" or x.kind == "run") then return x end end
	end, 12)
	workspace:SetAttribute("HFB_AutoRelease", nil)
	task.wait(0.3)
	return e and e.kind, why
end

local function placeCarried()
	local pr = prof()
	local plot = Session.plot(p)
	local i = Base.freeSpot(p, pr)
	if not (plot and i) then return "noSpot" end
	L.tp(ctx, L.onPart(ctx, plot:FindFirstChild("Spot_" .. i)))
	task.wait(0.3)
	return Base.tryPlace(p, i), i
end

local function phaseA()
	fresh()
	-- R1: win (carrying), dropped by a hazard, then beat a DIFFERENT boss inside the grab window
	local first = grantHead("z2_t3")
	L.check(ctx, "R1 setup: a beaten z2_t3 on the head (GrantBoss, origin fight)", first ~= nil and first.origin == "fight", first and first.origin)
	local oldUid = first and first.uid
	local dropped = dropHere()
	L.check(ctx, "R1 setup: the hazard drop leaves it on the ground (state dropped, grab window running)", dropped and L.carryState(ctx) == "dropped")
	L.check(ctx, "R1 (new contract) the session carry key says dropped (Session carry.state)", prof().carry ~= nil and prof().carry.state == "dropped", prof().carry and prof().carry.state)
	local why0 = (function() L.tp(ctx, L.nearBoss(ctx, L.BOSS)); task.wait(0.15); return Fight.canStart(p, L.BOSS) end)()
	L.check(ctx, "R1a a dropped boss does not block a fight at a different boss (canStart nil; before the fix: 'carrying')", why0 == nil, tostring(why0))
	local f = startFight()
	L.check(ctx, "R1b the fight starts inside the grab window", f ~= nil)
	L.check(ctx, "R1b the dropped boss is cleared at the fight start (no carry, why 'fight')", Carry.get(p) == nil and prof().carry == nil)
	if f then
		L.hook(ctx, "AutoRelease", "perfect")
		local won = L.waitFor(function() local x = Carry.get(p); return x and x.state == "carrying" and x end, 12)
		workspace:SetAttribute("HFB_AutoRelease", nil)
		L.check(ctx, "R1c the win puts the NEW boss on the head (z1_t1, a new uid)", won ~= nil and won.creatureId == "z1_t1" and won.uid ~= oldUid, won and (won.creatureId .. " " .. won.uid))
		-- R5: the first boss cannot be grabbed now
		local r5 = Carry.tryGrab(p, oldUid)
		L.check(ctx, "R5 grabbing the first (dropped) boss after winning the second is refused, the carry unchanged", r5 ~= nil and Carry.get(p) == won, tostring(r5))
		L.check(ctx, "R6 the first boss exists nowhere (bosses, crate, carry)", countUid(oldUid) == 0, countUid(oldUid))
		local n0 = #prof().bosses
		local res = placeCarried()
		L.check(ctx, "R6 the new boss places once: bosses +1, its uid once, the old uid never", res == nil and #prof().bosses == n0 + 1 and countUid(won and won.uid or "-") == 1 and countUid(oldUid) == 0, tostring(res))
	end
	-- R4: two drops of the same boss (drop, grab, drop again), then a win
	task.wait(1.2) -- PadFastBack: the anchor is back for this player
	local b = grantHead("z1_t2")
	local u = b and b.uid
	local _, at1 = dropHere()
	L.tp(ctx, at1 + Vector3.new(0, L.rootY(ctx), 0) + Vector3.new(5, 0, 0))
	task.wait(0.1)
	local g = Carry.tryGrab(p, u)
	L.check(ctx, "R4 setup: dropped, grabbed back (within GRAB_RANGE)", g == nil and L.carryState(ctx) == "carrying", tostring(g))
	local ok2 = dropHere()
	local c2 = Carry.get(p)
	L.check(ctx, "R4a the second drop: one dropped record, same uid, a fresh grab window", ok2 and c2 ~= nil and c2.state == "dropped" and c2.uid == u and c2.graceEnds > L.Zones.now() + Config.Carry.GRAB_S - 1)
	local how = winFight()
	local w = Carry.get(p)
	L.check(ctx, "R4b after two drops a different boss's win still reaches the head", how == "win" and w ~= nil and w.state == "carrying" and w.uid ~= u, tostring(how))
	L.check(ctx, "R4c the twice-dropped boss exists nowhere", countUid(u) == 0, countUid(u))
	if Carry.get(p) then Carry.lose(p, "check") end
	L.finish(ctx)
end

local function phaseB()
	fresh()
	-- R2: drop, the timer runs out, win again
	local a = grantHead("z2_t1")
	local ua = a and a.uid
	dropHere()
	local gone = L.waitFor(function() return Carry.get(p) == nil end, Config.Carry.GRAB_S + 2)
	L.check(ctx, "R2a the grab window runs out: the dropped boss is gone (carry none, session carry nil)", gone ~= nil and prof().carry == nil)
	local how = winFight()
	local w = Carry.get(p)
	L.check(ctx, "R2b after the timer a win puts the new boss on the head", how == "win" and w ~= nil and w.state == "carrying" and w.uid ~= ua, tostring(how))
	L.check(ctx, "R2c the expired boss exists nowhere", countUid(ua) == 0)
	if Carry.get(p) then Carry.lose(p, "check") end
	-- R3: drop, then leave and rejoin (the Leave / Rejoin hooks, stand-in store)
	task.wait(1.2)
	local r = grantHead("z1_t2")
	local ur = r and r.uid
	dropHere()
	L.hook(ctx, "Leave", true)
	L.waitFor(function() return Session.get(p) == nil end, 6)
	L.hook(ctx, "Rejoin", true)
	L.waitFor(function() return Session.state(p) == "live" end, 8)
	task.wait(0.5)
	L.check(ctx, "R3a after leave + rejoin there is no carry and no dropped boss", Carry.get(p) == nil and prof() ~= nil and prof().carry == nil)
	L.check(ctx, "R3b the dropped boss was not saved anywhere", prof() ~= nil and countUid(ur) == 0)
	L.tp(ctx, L.nearBoss(ctx, L.BOSS))
	task.wait(0.2)
	local why = Fight.canStart(p, L.BOSS)
	L.check(ctx, "R3c a fight may start after the rejoin", why == nil or why == "beaten" or why == "ring", tostring(why))
	-- R7: nothing is granted without a win: drop, start a fight, lose on the clock
	task.wait(1.2)
	local n0, c0 = #prof().bosses, #prof().crate
	local d = grantHead("z1_t3")
	local ud = d and d.uid
	dropHere()
	L.hook(ctx, "FightTimeS", 3)
	-- a wiped profile is in the tutorial, whose fight has no clock: this fight counts as a normal one (restored below)
	local Tutorial = require(game:GetService("ServerScriptService").Systems.Tutorial)
	local origClock = Tutorial.fightClockOff
	Tutorial.fightClockOff = function() return false end
	local f, why7 = startFight()
	L.check(ctx, "R7 setup: the fight started over the dropped boss", f ~= nil, tostring(why7) .. " carry " .. L.carryState(ctx) .. " power " .. tostring(prof() and prof().power) .. " log " .. (function()
		local t = {}
		for i = math.max(1, #Carry.stats.log - 5), #Carry.stats.log do local e = Carry.stats.log[i]; table.insert(t, tostring(e.kind) .. "/" .. tostring(e.why)) end
		return table.concat(t, ",") .. " charOk " .. tostring(p.Character == ctx.char)
	end)())
	local e = f and L.waitFor(function()
		for i = #Fight.stats.log, 1, -1 do local x = Fight.stats.log[i]; if x.fightId == f.fightId and (x.kind == "loss" or x.kind == "win" or x.kind == "run") then return x end end
	end, 8)
	workspace:SetAttribute("HFB_FightTimeS", 120)
	Tutorial.fightClockOff = origClock
	task.wait(0.3)
	L.check(ctx, "R7 lost on the clock: no carry, bosses and crate unchanged, the dropped boss gone", e ~= nil and e.kind == "loss" and Carry.get(p) == nil and #prof().bosses == n0 and #prof().crate == c0 and countUid(ud) == 0, e and e.kind)
	L.finish(ctx)
end

local function phaseC()
	fresh()
	local Analytics = require(game:GetService("ServerScriptService").Systems.Analytics)
	local before = L.snap(ctx)
	L.check(ctx, "D1 not carrying: Base.tryDrop refused 'notCarrying', nothing changed", Base.tryDrop(p, true) == "notCarrying" and L.snap(ctx) == before)
	local c = grantHead("z2_t2")
	before = L.snap(ctx)
	L.check(ctx, "D2 no confirm (sure ~= true): refused 'confirm', still carrying", Base.tryDrop(p, nil) == "confirm" and Base.tryDrop(p, "true") == "confirm" and L.snap(ctx) == before)
	dropHere()
	before = L.snap(ctx)
	L.check(ctx, "D3 a dropped boss is not carried: refused 'notCarrying', the drop unchanged", Base.tryDrop(p, true) == "notCarrying" and L.snap(ctx) == before)
	if Carry.get(p) then Carry.lose(p, "check") end
	-- D4 a fight carry outside the base: gone, nothing paid
	c = grantHead("z2_t2")
	L.tp(ctx, L.nearBoss(ctx, L.BOSS) + Vector3.new(0, 0, 30))
	task.wait(0.2)
	local cash0, n0, drops0, log0 = prof().cash, #prof().bosses, Base.drops, Analytics.clock()
	local feet = hrp.Position - Vector3.new(0, 3, 0)
	local r4 = Base.tryDrop(p, true)
	local d4 = Carry.get(p)
	-- REL-CARRY-10: was "gone, no carry, session carry nil" (DROP threw it away); the spec changed to the hazard drop
	L.check(ctx, "D4 outside the base a fight boss drops: ok, ON THE GROUND at the feet (state dropped, same uid, session carry.state dropped, grab window GRAB_S)", r4 == nil and d4 ~= nil and d4.state == "dropped" and d4.uid == (c and c.uid) and prof().carry ~= nil and prof().carry.state == "dropped"
		and L.flat(d4.dropPos, feet) < 0.5 and math.abs(d4.dropPos.Y - feet.Y) < 0.6 and math.abs(d4.graceEnds - L.Zones.now() - Config.Carry.GRAB_S) < 0.3, tostring(r4) .. " " .. (d4 and (d4.state .. " flat " .. L.s(L.flat(d4.dropPos, feet))) or "none"))
	L.check(ctx, "D4 nothing paid and nothing placed (cash, bosses unchanged); the uid only in the dropped carry", prof().cash == cash0 and #prof().bosses == n0 and countUid(c and c.uid or "-") == 1)
	local ev = nil
	for i = #Analytics.log, math.max(1, #Analytics.log - 30), -1 do local e = Analytics.log[i]; if e and e.name == "BossDropped" and e.t >= log0 then ev = e break end end
	L.check(ctx, "D4 one BossDropped analytics event (value tier 2, origin fight)", Base.drops == drops0 + 1 and ev ~= nil, ev and tostring(ev.extra))
	L.check(ctx, "D5 a fight may start right after a drop (canStart at the anchor)", (function() L.tp(ctx, L.nearBoss(ctx, L.BOSS)); task.wait(0.15); return Fight.canStart(p, L.BOSS) end)() == nil)
	-- D6 mid-fight: no carry exists, the drop is refused
	local f = startFight()
	if f then
		L.check(ctx, "D6 in a fight (nothing carried): refused, the fight runs on", Base.tryDrop(p, true) ~= nil and Fight.get(p) == f)
		L.hook(ctx, "AutoRelease", "perfect")
		L.waitFor(function() return Carry.isCarrying(p) end, 12)
		workspace:SetAttribute("HFB_AutoRelease", nil)
		if Carry.get(p) then Carry.lose(p, "check") end
	else
		L.check(ctx, "D6 setup: a fight started", false)
	end
	-- D7 a crate boss (inside the own plot): leaves the crate, nothing paid
	local plot = Session.plot(p)
	L.tp(ctx, L.onPart(ctx, plot:FindFirstChild("Spot_1")))
	task.wait(0.2)
	ctx.expect = "hook"
	L.hook(ctx, "GrantBoss", "z1_t2,to=crate")
	local item = L.waitFor(function() local cr = prof().crate; return cr[#cr] end, 3)
	ctx.expect = nil
	local tr = item and Base.tryTakeCrate(p, item.uid)
	local cc = Carry.get(p)
	if L.check(ctx, "D7 setup: a crate boss on the head (origin crate)", tr == nil and cc ~= nil and cc.origin == "crate", tostring(tr)) then
		cash0 = prof().cash
		local cr0 = #prof().crate
		local r7 = Base.tryDrop(p, true)
		-- REL-CARRY-10: was "gone from the crate"; a hazard drop of a crate carry puts it back in the crate ([M2-02 M8])
		L.check(ctx, "D7 a crate boss drops: BACK IN THE CRATE (crate count unchanged, its uid there once), no carry, cash unchanged", r7 == nil and countUid(item.uid) == 1 and #prof().crate == cr0 and Carry.get(p) == nil and prof().cash == cash0, tostring(r7))
	end
	-- D8 a picked-up spot boss: leaves bosses, only its pad cash is paid (no sale value)
	ctx.expect = "hook"
	L.hook(ctx, "GrantBoss", "z1_t2,to=1")
	local placed = L.waitFor(function() for _, b in ipairs(prof().bosses) do if b.spot == 1 then return b end end end, 3)
	ctx.expect = nil
	L.tp(ctx, L.onPart(ctx, plot:FindFirstChild("Spot_1")))
	task.wait(0.2)
	local pu = placed and Base.tryPickUp(p, 1)
	local sc = Carry.get(p)
	if L.check(ctx, "D8 setup: a spot boss picked up (origin spot)", pu == nil and sc ~= nil and sc.origin == "spot", tostring(pu)) then
		cash0, n0 = prof().cash, #prof().bosses
		local sale = Base.sellValue(p, prof(), sc.creatureId, sc.level, sc.variant)
		local r8 = Base.tryDrop(p, true)
		local gain = prof().cash - cash0
		local back = nil
		for _, b in ipairs(prof().bosses) do if b.uid == placed.uid then back = b end end
		-- REL-CARRY-10: was "bosses -1, pad cash paid"; a hazard drop of a spot carry puts it back on its spot ([M2-02 M8])
		L.check(ctx, "D8 a spot boss drops: BACK ON ITS SPOT (bosses unchanged, its uid on spot 1 once), no carry", r8 == nil and #prof().bosses == n0 and back ~= nil and back.spot == 1 and countUid(placed.uid) == 1 and Carry.get(p) == nil, tostring(r8))
		L.check(ctx, "D8 nothing sold: cash unchanged (no sale value, no pad payout)", gain == 0, ("gain %s sale %s"):format(L.s(gain), L.s(sale)))
	end
	-- D9 the remote: rate 1 a second, payload { sure } (Refusals/b fuzzes and bursts it from the real client)
	L.check(ctx, "D9 Carry.Drop is a c2s remote with rate 1 (Shared/Net)", L.Net.rateFor("Carry", "Drop") == 1)
	L.finish(ctx)
end

-- ---------------------------------------------------------------------------------------------------------------------- the CLIENT side
-- REL-CARRY-7 (the manager's playtest, 2026-11-30: "if you drop something, then fight another one and pick it up, it doesn't go on top of
-- your character"). Rows R1-R7 / D1-D9 above read the SERVER's carry; these read what the real client DRAWS (CheckProbe "carry:" mode,
-- StarterPlayerScripts.HFB_CheckProbe): after each win the boss model exists ONCE over the head, within tolerance, every frame of 2 s while
-- walking; after a drop, a place, a sell nothing is on the head. Wins are on ROLLING roamers (captured: they leave for everyone at the win)
-- and on the zone 1 anchor (not captured), as in play.
--   phase "v1": cases a (win, DROP, win) and e (win, DROP, win, DROP, win)
--   phase "v2": cases b (hazard drop, win inside the grab window), c (after the window), d (hazard drop, GRAB it back)
--   phase "v3": cases f (the same creature id twice: the anchor), g (drop, leave + rejoin, win)
--   phase "v4": cases h (a crate boss after a drop), i (a placed boss picked up after a drop; then place and sell: gone from the head)
local probeN = 0
local function probe(secs, walk, dropAt)
	probeN += 1
	local n = probeN
	local tag = ("carry:%d:%s:%d"):format(n, tostring(secs), walk and 1 or 0)
	if dropAt then tag ..= (":%.2f,%.2f,%.2f"):format(dropAt.X, dropAt.Y, dropAt.Z) end
	L.hook(ctx, "CheckProbe", tag)
	local got = L.waitFor(function()
		for i = #ctx.reports, 1, -1 do local r = ctx.reports[i]; if r.name == "probe" and type(r.data) == "table" and r.data.carry == n then return r.data end end
	end, secs + 4)
	workspace:SetAttribute("HFB_CheckProbe", nil)
	return got or { frames = 0, one = 0, zero = 0, many = 0, maxFlat = -1, dyMin = -1, dyMax = -1, visible = 0, ground = 0, none = true }
end
local function pf(r)
	return ("frames %d one %d (first %s) zero %d many %d flat<=%s dy %s..%s visible %d ground %d walked %s near %s | client st %s carried %s hop %s"):format(
		r.frames or 0, r.one or 0, L.s(r.first), r.zero or 0, r.many or 0, L.s(r.maxFlat), L.s(r.dyMin), L.s(r.dyMax), r.visible or 0, r.ground or 0, L.s(r.walked), L.s(r.near), tostring(r.st), tostring(r.carried), tostring(r.hop))
end
-- exactly one boss over the head on every frame, drawn, followed while walking (flat <= 1.6, pivot 0..3 above the head's top)
local function onHeadOk(r)
	return (r.frames or 0) >= 20 and r.one == r.frames and r.visible == r.frames and r.maxFlat <= 1.6 and r.dyMin >= -0.2 and r.dyMax <= 3 and r.carried == true and (r.walked or 0) >= 4
end
local function nothingOnHead(r)
	return (r.frames or 0) >= 10 and r.zero == r.frames and r.carried == false
end
local function headRow(label, r)
	L.check(ctx, label .. ": the boss model is drawn ONCE over the head every frame for 2 s while walking (client)", onHeadOk(r), pf(r))
end

-- a live zone 1 roamer that takes a fight now: kind "roam" (a rolling one) or "anchor"
local function pickRoamer(kind, notCreature)
	for _, id in ipairs(L.Roam.list()) do
		local info = L.Roam.get(id)
		if info and info.zone == 1 and info.kind == kind and not info.captured and not info.held and info.variant == nil
			and not L.Roam.isBeaten(p, id) and (notCreature == nil or info.creatureId ~= notCreature) then
			return id, info.creatureId
		end
	end
	return nil
end
-- start and win a fight on a roamer through the Fight.Start handler's body; the real client releases (AutoRelease perfect)
local function winOn(id)
	local f, why = nil, nil
	local t0 = os.clock()
	while not f and os.clock() - t0 < 6 do
		if not L.Roam.get(id) then return nil, "gone" end
		L.tp(ctx, L.nearBoss(ctx, id))
		task.wait(0.15)
		why = Fight.canStart(p, id)
		if why == nil then
			f = Fight.begin(p, id)
		elseif why ~= "ring" then
			break
		end
		if not f then task.wait(0.3) end
	end
	if not f then return nil, why end
	L.hook(ctx, "AutoRelease", "perfect")
	local c = L.waitFor(function() local x = Carry.get(p); return x and x.state == "carrying" and x end, 12)
	workspace:SetAttribute("HFB_AutoRelease", nil)
	return c, why
end
local function winKind(kind, notCreature)
	local id, cid = pickRoamer(kind, notCreature)
	local t0 = os.clock()
	while not id and os.clock() - t0 < 8 do -- PadFastBack / the next roll (a captured roll respawns RESPAWN_S later)
		task.wait(0.5)
		id, cid = pickRoamer(kind, notCreature)
	end
	if not id and notCreature then id, cid = pickRoamer(kind) end
	if not id then return nil, "no " .. kind .. " roamer" end
	local c, why = winOn(id)
	return c, (why or "") .. " " .. id .. " " .. tostring(cid)
end
-- the DROP button's server body (Base.tryDrop with sure = true), the player first sent away from any roamer
local function dropButton()
	return Base.tryDrop(p, true)
end
local function hazardDrop()
	local ok, at = dropHere()
	return ok, at
end

local function phaseV1()
	fresh()
	-- case a: win, DROP (confirm), win another
	local c1, w1 = winKind("roam")
	L.check(ctx, "Va setup: a rolling roamer beaten, its boss on the head (server)", c1 ~= nil, w1)
	task.wait(1.0)
	headRow("Va-0 the FIRST win", probe(2, true))
	local d = dropButton()
	task.wait(0.3)
	-- REL-CARRY-10: was "the server carry ends" (DROP threw it away); the spec changed: the boss leaves the head and lies on the ground
	L.check(ctx, "Va-1 DROP: refused nothing, the boss leaves the head (server: dropped)", d == nil and L.carryState(ctx) == "dropped", tostring(d))
	local r0 = probe(1, false)
	L.check(ctx, "Va-1 after DROP nothing is on the head (client)", nothingOnHead(r0), pf(r0))
	local c2, w2 = winKind("roam", c1 and c1.creatureId)
	L.check(ctx, "Va-2 setup: a second rolling roamer beaten after the drop (server carrying, a new uid)", c2 ~= nil and (c1 == nil or c2.uid ~= c1.uid), w2)
	task.wait(1.0)
	headRow("Va-2 the win AFTER a DROP", probe(2, true))
	-- case e: DROP, win, DROP, win
	dropButton()
	task.wait(0.3)
	local c3, w3 = winKind("anchor")
	L.check(ctx, "Ve setup: the zone 1 anchor beaten after the second drop", c3 ~= nil, w3)
	task.wait(1.0)
	headRow("Ve-1 the win after DROP x2", probe(2, true))
	dropButton()
	task.wait(0.3)
	local c4, w4 = winKind("roam")
	L.check(ctx, "Ve setup: a rolling roamer beaten after the third drop", c4 ~= nil, w4)
	task.wait(1.0)
	headRow("Ve-2 the win after DROP x3", probe(2, true))
	if Carry.get(p) then Carry.lose(p, "check") end
	L.finish(ctx)
end

local function phaseV2()
	fresh()
	-- case b: win, hazard drop, win another INSIDE the grab window
	local c1, w1 = winKind("roam")
	L.check(ctx, "Vb setup: a rolling roamer beaten (server carrying)", c1 ~= nil, w1)
	task.wait(1.0)
	local ok, at = hazardDrop()
	task.wait(0.4)
	local rd = probe(1, false, at)
	L.check(ctx, "Vb-1 hazard drop: nothing on the head, the boss lies at the drop point (client)", ok and nothingOnHead(rd) and rd.ground == 1 and rd.dropped == true, pf(rd))
	local c2, w2 = winKind("anchor")
	L.check(ctx, "Vb-2 setup: the anchor beaten inside the grab window (server carrying, new uid)", c2 ~= nil and c2.uid ~= (c1 and c1.uid), w2)
	task.wait(1.0)
	local rb = probe(2, true, at)
	headRow("Vb-2 the win inside the grab window", rb)
	L.check(ctx, "Vb-2 the dropped boss is gone from the ground (client)", rb.ground == 0 and rb.dropped == false, pf(rb))
	-- case c: the same after the grab window ends
	local ok2, at2 = hazardDrop()
	L.check(ctx, "Vc setup: dropped by a hazard", ok2 == true)
	L.waitFor(function() return Carry.get(p) == nil end, Config.Carry.GRAB_S + 2)
	task.wait(0.3)
	local rc0 = probe(1, false, at2)
	L.check(ctx, "Vc-1 the grab window ran out: nothing on the head or the ground (client)", nothingOnHead(rc0) and rc0.ground == 0 and rc0.dropped == false, pf(rc0))
	local c3, w3 = winKind("roam")
	L.check(ctx, "Vc-2 setup: a rolling roamer beaten after the window", c3 ~= nil, w3)
	task.wait(1.0)
	headRow("Vc-2 the win after the grab window", probe(2, true))
	-- case d: hazard drop, GRAB it back (the prompt's Carry.Grab handler body)
	local cd = Carry.get(p)
	local ok3, at3 = hazardDrop()
	L.tp(ctx, at3 + Vector3.new(0, L.rootY(ctx), 0) + Vector3.new(5, 0, 0))
	task.wait(0.3)
	local g = Carry.tryGrab(p, cd and cd.uid)
	L.check(ctx, "Vd setup: dropped, then grabbed back (server carrying the same uid)", ok3 and g == nil and Carry.isCarrying(p) and Carry.get(p).uid == (cd and cd.uid), tostring(g))
	task.wait(0.5)
	local rg = probe(2, true, at3)
	headRow("Vd the grabbed boss", rg)
	L.check(ctx, "Vd the boss is no longer on the ground (client)", rg.ground == 0 and rg.dropped == false, pf(rg))
	if Carry.get(p) then Carry.lose(p, "check") end
	L.finish(ctx)
end

local function phaseV3()
	fresh()
	-- case f: the same creature id twice (the zone 1 anchor is always z1_t1; its model is the pooled one the first hop hid)
	local c1, w1 = winKind("anchor")
	L.check(ctx, "Vf setup: the anchor (z1_t1) beaten", c1 ~= nil, w1)
	task.wait(1.0)
	headRow("Vf-1 the first z1_t1", probe(2, true))
	dropButton()
	task.wait(1.3) -- PadFastBack 1: the anchor is back for this player
	local c2, w2 = winKind("anchor")
	L.check(ctx, "Vf-2 setup: the anchor beaten again after the drop (same creature id, a new uid)", c2 ~= nil and c2.creatureId == (c1 and c1.creatureId) and c2.uid ~= (c1 and c1.uid), w2)
	task.wait(1.0)
	headRow("Vf-2 the same creature after a drop", probe(2, true))
	-- case g: drop, leave + rejoin, win
	dropButton()
	L.hook(ctx, "Leave", true)
	L.waitFor(function() return Session.get(p) == nil end, 6)
	L.hook(ctx, "Rejoin", true)
	L.waitFor(function() return Session.state(p) == "live" end, 8)
	task.wait(0.5)
	L.hook(ctx, "SetPower", 100000)
	L.waitFor(function() return prof() and prof().power == 100000 end, 2)
	local rr = probe(1, false)
	L.check(ctx, "Vg-1 after the rejoin nothing is on the head (client)", nothingOnHead(rr), pf(rr))
	local c3, w3 = winKind("roam")
	L.check(ctx, "Vg-2 setup: a rolling roamer beaten after drop + rejoin", c3 ~= nil, w3)
	task.wait(1.0)
	headRow("Vg-2 the win after a drop and a rejoin", probe(2, true))
	if Carry.get(p) then Carry.lose(p, "check") end
	L.finish(ctx)
end

local function phaseV4()
	fresh()
	local plot = Session.plot(p)
	-- case h: win, DROP, then take a boss from the crate
	local c1, w1 = winKind("roam")
	L.check(ctx, "Vh setup: a rolling roamer beaten", c1 ~= nil, w1)
	task.wait(1.0)
	dropButton()
	L.tp(ctx, L.onPart(ctx, plot:FindFirstChild("Spot_1")))
	task.wait(0.2)
	ctx.expect = "hook"
	L.hook(ctx, "GrantBoss", "z1_t2,to=crate")
	local item = L.waitFor(function() local cr = prof().crate; return cr[#cr] end, 3)
	ctx.expect = nil
	local tr = item and Base.tryTakeCrate(p, item.uid)
	L.check(ctx, "Vh setup: a crate boss on the head after the drop (server, origin crate)", tr == nil and Carry.isCarrying(p) and Carry.get(p).origin == "crate", tostring(tr))
	task.wait(0.5)
	headRow("Vh the crate boss after a drop", probe(2, true))
	-- place it: gone from the head
	local i = Base.freeSpot(p, prof())
	L.tp(ctx, L.onPart(ctx, plot:FindFirstChild("Spot_" .. i)))
	task.wait(0.3)
	local pr = Base.tryPlace(p, i)
	task.wait(0.3)
	local rp = probe(1, false)
	L.check(ctx, "Vh placed: nothing on the head (client)", pr == nil and nothingOnHead(rp), tostring(pr) .. " " .. pf(rp))
	-- case i: win, DROP, pick up the placed boss
	task.wait(0.5)
	local c2, w2 = winKind("anchor")
	L.check(ctx, "Vi setup: the anchor beaten", c2 ~= nil, w2)
	task.wait(1.0)
	dropButton()
	L.tp(ctx, L.onPart(ctx, plot:FindFirstChild("Spot_" .. i)))
	task.wait(0.3)
	local pu = Base.tryPickUp(p, i)
	L.check(ctx, "Vi setup: the placed boss picked up after the drop (server, origin spot)", pu == nil and Carry.isCarrying(p) and Carry.get(p).origin == "spot", tostring(pu))
	task.wait(0.5)
	headRow("Vi the picked-up boss after a drop", probe(2, true))
	-- sell it: gone from the head
	L.tp(ctx, L.onPart(ctx, plot:FindFirstChild("Spot_" .. i)))
	task.wait(0.3)
	local sr = Base.trySell(p)
	task.wait(0.3)
	local rs = probe(1, false)
	L.check(ctx, "Vi sold: nothing on the head (client)", sr == nil and nothingOnHead(rs), tostring(sr) .. " " .. pf(rs))
	if Carry.get(p) then Carry.lose(p, "check") end
	L.finish(ctx)
end

-- ---------------------------------------------------------------------------------------------------------------------- REL-CARRY-10
-- DROP = the hazard drop (the manager, 2026-11-30: "it can stay for the regular 8 - 10 secfonds like when they run into an obstacle").
-- A real walk on the client (CheckProbe "walkto:"), no PivotTo, where a walk is the point of the row.
local function walkTo(pos, secs)
	probeN += 1
	local n = probeN
	L.hook(ctx, "CheckProbe", ("walkto:%d:%.2f,%.2f:%s"):format(n, pos.X, pos.Z, tostring(secs or 3)))
	local got = L.waitFor(function()
		for i = #ctx.reports, 1, -1 do local r = ctx.reports[i]; if r.name == "probe" and type(r.data) == "table" and r.data.walkto == n then return r.data end end
	end, (secs or 3) + 3)
	workspace:SetAttribute("HFB_CheckProbe", nil)
	return got or { reached = false, dist = -1 }
end
local function analyticsCount(name, since)
	local Analytics = require(game:GetService("ServerScriptService").Systems.Analytics)
	local n = 0
	for _, e in ipairs(Analytics.log) do if e.name == name and e.t >= since then n += 1 end end
	return n
end
local function openGround()
	-- clear ground outside the base: 30 studs past the zone 1 anchor's fight spot (D4's place)
	L.tp(ctx, L.nearBoss(ctx, L.BOSS) + Vector3.new(0, 0, 30))
	task.wait(0.3)
end

local function phaseD1()
	fresh()
	local Analytics = require(game:GetService("ServerScriptService").Systems.Analytics)
	local log0 = Analytics.clock()
	local drops = 0
	-- N1: DROP puts the boss at the feet, no push, the walk-in waits for a step away
	local a = grantHead("z1_t2")
	openGround()
	local pos0 = hrp.Position
	local r1 = Base.tryDrop(p, true)
	if r1 == nil then drops += 1 end
	local d = Carry.get(p)
	L.check(ctx, "N1 DROP (Base.tryDrop sure): the boss is ON THE GROUND at the feet (dropped, same uid, dropPos = root - 3, grab window GRAB_S)", r1 == nil and d ~= nil and d.state == "dropped" and d.uid == (a and a.uid)
		and L.flat(d.dropPos, pos0) < 0.5 and math.abs(d.dropPos.Y - (pos0.Y - 3)) < 0.6 and math.abs(d.graceEnds - L.Zones.now() - Config.Carry.GRAB_S) < 0.3, tostring(r1) .. " " .. (d and d.state or "none"))
	L.check(ctx, "N1 no push: the player stays where they stood (< 0.5 studs)", L.flat(hrp.Position, pos0) < 0.5, L.s(L.flat(hrp.Position, pos0)))
	task.wait(1.0)
	L.check(ctx, "N1 standing on it for 1 s does not take it straight back (the walk-in waits for a step away)", L.carryState(ctx) == "dropped")
	local rd = probe(1, false, d and d.dropPos)
	L.check(ctx, "N1 client: nothing on the head, ONE boss lies at the drop point", nothingOnHead(rd) and rd.ground == 1 and rd.dropped == true, pf(rd) .. " dropped " .. tostring(rd.dropped))
	-- N2: GRAB (the Carry.Grab handler body) inside the window puts it back on the head
	local g = Carry.tryGrab(p, a and a.uid)
	L.check(ctx, "N2 GRAB inside the window: carrying the same uid again", g == nil and Carry.isCarrying(p) and Carry.get(p).uid == (a and a.uid), tostring(g))
	task.wait(0.5)
	local rg = probe(2, true, d and d.dropPos)
	headRow("N2 the boss grabbed back after a DROP", rg)
	L.check(ctx, "N2 client: nothing left on the ground after the grab", rg.ground == 0 and rg.dropped == false, pf(rg))
	-- N3: DROP, walk away, walk back in (a REAL walk on the client): the walk-in grab takes it back
	openGround()
	local r3 = Base.tryDrop(p, true)
	if r3 == nil then drops += 1 end
	local d3 = Carry.get(p)
	local away = walkTo(hrp.Position + Vector3.new(7, 0, 0), 2)
	task.wait(0.2)
	L.check(ctx, "N3 DROP, then a real walk 7 studs away: still on the ground", r3 == nil and away.reached == true and L.carryState(ctx) == "dropped", tostring(r3) .. " walk " .. tostring(away.reached) .. " " .. L.s(away.dist))
	local back = walkTo(d3 and d3.dropPos or hrp.Position, 2.5)
	local got = L.waitFor(function() return Carry.isCarrying(p) end, 1.5)
	L.check(ctx, "N3 walking back into it (real walk, no GRAB press) puts the same boss back on the head", got ~= nil and Carry.get(p).uid == (a and a.uid), "walk " .. tostring(back.reached) .. " " .. L.s(back.dist) .. " carry " .. L.carryState(ctx))
	task.wait(0.4)
	headRow("N3 the boss walked back into", probe(2, true))
	-- N4: DROP, step away, the timer runs out: gone everywhere
	openGround()
	local t4 = L.Zones.now()
	local r4 = Base.tryDrop(p, true)
	if r4 == nil then drops += 1 end
	local d4 = Carry.get(p)
	L.tp(ctx, hrp.Position + Vector3.new(9, 0, 0))
	local gone = L.waitFor(function() return Carry.get(p) == nil end, Config.Carry.GRAB_S + 2)
	L.check(ctx, "N4 DROP and leave it: after GRAB_S the boss is gone (no carry, session carry nil, the uid nowhere)", r4 == nil and gone ~= nil and prof().carry == nil and countUid(a and a.uid or "-") == 0, tostring(r4))
	L.check(ctx, "N4 the timer was GRAB_S from the drop (" .. tostring(Config.Carry.GRAB_S) .. " s)", d4 ~= nil and math.abs((d4.graceEnds or 0) - t4 - Config.Carry.GRAB_S) < 0.3, d4 and L.s(d4.graceEnds - t4))
	task.wait(0.3)
	local r0 = probe(1, false, d4 and d4.dropPos)
	L.check(ctx, "N4 client: nothing on the head or the ground after the timer", nothingOnHead(r0) and r0.ground == 0 and r0.dropped == false, pf(r0))
	-- N7: the analytics: one BossDropped per DROP, no HazardHit
	L.check(ctx, "N7 analytics: each DROP logs one BossDropped (custom, value tier, origin, zone) and no HazardHit", analyticsCount("BossDropped", log0) == drops and analyticsCount("HazardHit", log0) == 0, ("BossDropped %d of %d drops, HazardHit %d"):format(analyticsCount("BossDropped", log0), drops, analyticsCount("HazardHit", log0)))
	if Carry.get(p) then Carry.lose(p, "check") end
	L.finish(ctx)
end

local function phaseD2()
	fresh()
	local plot = Session.plot(p)
	-- N5: DROP A, beat B: B on the head, A gone and not grabbable
	local a = grantHead("z1_t3")
	openGround()
	local ra = Base.tryDrop(p, true)
	local da = Carry.get(p)
	L.check(ctx, "N5 setup: A dropped by DROP", ra == nil and da ~= nil and da.state == "dropped", tostring(ra))
	local b, wb = winKind("anchor")
	L.check(ctx, "N5 DROP A, beat B: B is carried (server, a new uid); the fight start cleared A", b ~= nil and b.uid ~= (a and a.uid) and countUid(a and a.uid or "-") == 0, wb)
	local ga = Carry.tryGrab(p, a and a.uid)
	L.check(ctx, "N5 grabbing A after B's win is refused, B stays on the head", ga ~= nil and Carry.get(p) == b, tostring(ga))
	task.wait(1.0)
	local rb = probe(2, true, da and da.dropPos)
	headRow("N5 B after DROP A", rb)
	L.check(ctx, "N5 client: A no longer lies on the ground", rb.ground == 0 and rb.dropped == false, pf(rb))
	if Carry.get(p) then Carry.lose(p, "check") end
	-- N6 (REL-CARRY-11): a DROP in the base does not block taking a crate boss or picking up a spot boss
	L.tp(ctx, L.onPart(ctx, plot:FindFirstChild("Spot_1")))
	task.wait(0.2)
	ctx.expect = "hook"
	L.hook(ctx, "GrantBoss", "z1_t2,to=crate")
	local item = L.waitFor(function() local cr = prof().crate; return cr[#cr] end, 3)
	ctx.expect = nil
	local f1 = grantHead("z1_t4")
	L.tp(ctx, L.onPart(ctx, plot:FindFirstChild("Spot_1")))
	task.wait(0.2)
	local rf = Base.tryDrop(p, true)
	local tr = item and Base.tryTakeCrate(p, item.uid)
	local cc = Carry.get(p)
	L.check(ctx, "N6 DROP a fight boss in the base, then TAKE from the crate: allowed, the crate boss on the head, the dropped one gone", rf == nil and tr == nil and cc ~= nil and cc.state == "carrying" and cc.origin == "crate" and countUid(f1 and f1.uid or "-") == 0, tostring(rf) .. " / " .. tostring(tr))
	local rc = Base.tryDrop(p, true)
	L.check(ctx, "N6 DROP the crate boss: back in the crate (its uid there once), no carry", rc == nil and Carry.get(p) == nil and item ~= nil and countUid(item.uid) == 1, tostring(rc))
	ctx.expect = "hook"
	L.hook(ctx, "GrantBoss", "z1_t1,to=1")
	local placed = L.waitFor(function() for _, x in ipairs(prof().bosses) do if x.spot == 1 then return x end end end, 3)
	ctx.expect = nil
	local f2 = grantHead("z1_t4")
	L.tp(ctx, L.onPart(ctx, plot:FindFirstChild("Spot_1")))
	task.wait(0.2)
	local rf2 = Base.tryDrop(p, true)
	local pu = placed and Base.tryPickUp(p, 1)
	local sc = Carry.get(p)
	L.check(ctx, "N6 DROP a fight boss, then PICK UP the spot 1 boss: allowed, it is on the head, the dropped one gone", rf2 == nil and pu == nil and sc ~= nil and sc.origin == "spot" and countUid(f2 and f2.uid or "-") == 0, tostring(rf2) .. " / " .. tostring(pu))
	local cash0 = prof().cash
	local rs = Base.tryDrop(p, true)
	local onSpot = false
	for _, x in ipairs(prof().bosses) do if placed and x.uid == placed.uid and x.spot == 1 then onSpot = true end end
	L.check(ctx, "N6 DROP the spot boss: back on spot 1, cash unchanged, no carry", rs == nil and onSpot and prof().cash == cash0 and Carry.get(p) == nil, tostring(rs))
	task.wait(0.3)
	local rn = probe(1, false)
	L.check(ctx, "N6 client: nothing on the head after the spot boss went back", nothingOnHead(rn), pf(rn))
	if Carry.get(p) then Carry.lose(p, "check") end
	L.finish(ctx)
end

-- ---------------------------------------------------------------------------------------------------------------------- REL-HAZ-1
-- "test out the standing" (the manager, 2026-11-30): a real player stands still in a hazard's path. One teleport into the path while the
-- hazard is away, then nothing moves the character but the server's own pushes. Every Heartbeat it records the player's place in the lane and
-- whether the hazard overlaps it (a would-hit, with the player's tolerance); a PASS is a run of would-hit frames. It counts the server's hits
-- (Hazards.stats.hits, this player), the small pushes, the drops, HazardHit events, the grab timer of a dropped boss.
local SH = require(game:GetService("ReplicatedStorage").Shared.Hazards)
local HazardsSys = require(game:GetService("ServerScriptService").Systems.Hazards)
local RunService = game:GetService("RunService")
local SPOTS = { [1] = { 0, 0 }, [2] = { 0, -7.5 }, [3] = { 0, 0 }, [4] = { 0, 0 }, [5] = { -3, 0 }, [6] = { 14, 0 } }
local NAMES = { "Rolling Log", "Tumble Cactus", "Swinging Anchor", "Ice Block", "Lava Row", "Orbit Meteor" }

-- opts: { id, at = {pa, pl}, secs, carry = bool, before = bool (HIT_COOLDOWN_S 0 at runtime: the code as it was), walkBack = bool (after the
-- drop, walk back into the boss: a real walk), force = "hit" (the LogForce hook) }
local function stand(o)
	local id = o.id
	local track = HazardsSys.track(id)
	if not track then return nil, "no track " .. id end
	if Carry.get(p) then Carry.lose(p, "check") end
	local H = Config.Hazards
	local cd0 = H.HIT_COOLDOWN_S
	if o.before then H.HIT_COOLDOWN_S = 0 end
	local at = o.at or SPOTS[id]
	local footY = if id == 1 then -H.LOG.thickness / 2 else 0
	local pos = track.home.Position + track.across * at[1] + track.along * at[2] + Vector3.yAxis * (footY + L.rootY(ctx))
	local tol = H.toleranceFor(Carry.speed(p))
	-- wait until the hazard is clear of the spot, then one teleport in
	local tw = os.clock()
	while os.clock() - tw < 6 do
		local _, gap = SH.nearest(id, track, pos, L.Zones.now())
		if gap > 1.5 then break end
		RunService.Heartbeat:Wait()
	end
	task.wait(2.1) -- any earlier hit's cooldown is over
	tw = os.clock()
	while os.clock() - tw < 6 do
		local _, gap = SH.nearest(id, track, pos, L.Zones.now())
		if gap > 1.5 then break end
		RunService.Heartbeat:Wait()
	end
	local c = if o.carry then Carry.begin(p, "z1_t1") else nil
	L.tp(ctx, pos)
	if o.force then L.hook(ctx, "LogForce", o.force) end
	local Analytics = require(game:GetService("ServerScriptService").Systems.Analytics)
	local log0 = Analytics.clock()
	local hits0 = #HazardsSys.stats.hits
	local pushes0 = HazardsSys.stats.pushes
	local clock0 = os.clock()
	local r = { hits = {}, passes = 0, maxPerPass = 0, minGap = math.huge, drops = 0, graces = {}, walked = 0, inPathEnd = false }
	local perPass = {}
	local prevWould, cur = false, 0
	local lastGrace = nil
	local walking = false
	while os.clock() - clock0 < o.secs do
		RunService.Heartbeat:Wait()
		local now = L.Zones.now()
		local rp = hrp.Position
		local _, gap = SH.nearest(id, track, rp, now)
		local would = gap < -tol
		if would and not prevWould then r.passes += 1; cur = r.passes end
		prevWould = would
		local list = HazardsSys.stats.hits
		while hits0 < #list do
			hits0 += 1
			local e = list[hits0]
			if e and e.userId == p.UserId then
				table.insert(r.hits, math.floor((os.clock() - clock0) * 100 + 0.5) / 100)
				local k = math.max(cur, 1)
				perPass[k] = (perPass[k] or 0) + 1
				if e.carrying then r.drops += 1 end
			end
		end
		local cc = Carry.get(p)
		if cc and cc.state == "dropped" and cc.graceEnds ~= lastGrace then
			lastGrace = cc.graceEnds
			table.insert(r.graces, cc.graceEnds)
			if o.walkBack and not walking then
				walking = true
				task.spawn(function() walkTo(cc.dropPos, 1.5); walking = false end)
			end
		end
	end
	if o.force then workspace:SetAttribute("HFB_LogForce", nil) end
	H.HIT_COOLDOWN_S = cd0
	for _, n in pairs(perPass) do r.maxPerPass = math.max(r.maxPerPass, n) end
	for i = 2, #r.hits do r.minGap = math.min(r.minGap, r.hits[i] - r.hits[i - 1]) end
	r.pushes = HazardsSys.stats.pushes - pushes0
	r.hazardHit = analyticsCount("HazardHit", log0)
	local d = hrp.Position - track.home.Position
	r.pa, r.pl = d:Dot(track.across), d:Dot(track.along)
	r.inPathEnd = SH.inStripId(id, track, hrp.Position)
	r.state = L.carryState(ctx)
	r.uidKept = c ~= nil and Carry.get(p) ~= nil and Carry.get(p).uid == c.uid
	if Carry.get(p) then Carry.lose(p, "check") end
	return r
end
local function sf(r)
	if type(r) ~= "table" then return tostring(r) end
	local hs = {}
	for _, t in ipairs(r.hits) do table.insert(hs, L.s(t)) end
	return ("hits %d at [%s] passes %d max/pass %d minGap %s drops %d pushes %d HazardHit %d graces %d end pa %s pl %s inBand %s state %s"):format(
		#r.hits, table.concat(hs, ","), r.passes, r.maxPerPass, r.minGap == math.huge and "-" or L.s(r.minGap), r.drops, r.pushes, r.hazardHit, #r.graces, L.s(r.pa), L.s(r.pl), tostring(r.inPathEnd), tostring(r.state))
end
local function standRows(id, secs, label)
	local nm = ("%d %s"):format(id, NAMES[id])
	local free = stand({ id = id, secs = secs })
	print(("RelCarry stand %s free: %s"):format(nm, sf(free)))
	L.check(ctx, ("S%d %s standing still, no boss: at most one hit per pass, never two within HIT_COOLDOWN_S"):format(id, nm), type(free) == "table" and #free.hits >= 1 and free.maxPerPass <= 1 and free.minGap >= Config.Hazards.HIT_COOLDOWN_S - 0.1, sf(free))
	local car = stand({ id = id, secs = secs, carry = true })
	print(("RelCarry stand %s carrying: %s"):format(nm, sf(car)))
	L.check(ctx, ("S%d %s standing still with a boss: ONE drop, one HazardHit, the grab timer set once (not reset by later passes)"):format(id, nm), type(car) == "table" and car.drops == 1 and car.hazardHit == 1 and #car.graces == 1 and car.maxPerPass <= 1, sf(car))
	return free, car
end

local function phaseS(which)
	fresh()
	if which == "s1" then
		standRows(1, 9)
	elseif which == "s2" then
		standRows(2, 7)
		standRows(3, 7)
	elseif which == "s3" then
		standRows(4, 6)
		standRows(5, 8)
	elseif which == "s4" then
		standRows(6, 9)
	elseif which == "s5" then
		-- before / after on the spots the passes linger: the ice block's wait at a side, a carrier walking back into the boss in the pass
		local bf = stand({ id = 4, at = { 13, 0 }, secs = 5, before = true })
		print("RelCarry stand ice side, no boss, BEFORE (cooldown 0): " .. sf(bf))
		L.check(ctx, "S5 (before, the old code: HIT_COOLDOWN_S 0) ice block, standing at its side, no boss: recorded (detail)", type(bf) == "table", sf(bf))
		local af = stand({ id = 4, at = { 13, 0 }, secs = 5 })
		print("RelCarry stand ice side, no boss, AFTER: " .. sf(af))
		L.check(ctx, "S5 ice block at its side, no boss: one push per visit (min gap >= HIT_COOLDOWN_S)", type(af) == "table" and #af.hits >= 1 and af.minGap >= Config.Hazards.HIT_COOLDOWN_S - 0.1, sf(af))
		local bw = stand({ id = 4, at = { 13, 0 }, secs = 4, carry = true, walkBack = true, before = true })
		print("RelCarry stand ice side, carrier walks back in, BEFORE: " .. sf(bw))
		L.check(ctx, "S5 (before) ice block, a carrier walks straight back into the dropped boss: recorded (detail)", type(bw) == "table", sf(bw))
		local aw = stand({ id = 4, at = { 13, 0 }, secs = 4, carry = true, walkBack = true })
		print("RelCarry stand ice side, carrier walks back in, AFTER: " .. sf(aw))
		L.check(ctx, "S5 ice block, a carrier walks straight back into the dropped boss: not dropped again inside HIT_COOLDOWN_S (min gap)", type(aw) == "table" and aw.drops >= 1 and aw.minGap >= Config.Hazards.HIT_COOLDOWN_S - 0.1, sf(aw))
	elseif which == "s6" then
		-- the playthrough's finding 4: the LogForce hook (every step a hit) and a carrier walking back into the boss
		local bf = stand({ id = 1, at = { 0, 0 }, secs = 5, carry = true, walkBack = true, force = "hit", before = true })
		print("RelCarry stand log FORCED, walk back in, BEFORE: " .. sf(bf))
		L.check(ctx, "S6 (before) LogForce hit + walking back into the boss: recorded (detail)", type(bf) == "table", sf(bf))
		local af = stand({ id = 1, at = { 0, 0 }, secs = 5, carry = true, walkBack = true, force = "hit" })
		print("RelCarry stand log FORCED, walk back in, AFTER: " .. sf(af))
		L.check(ctx, "S6 LogForce hit + walking back in: hits and HazardHit events at most one per HIT_COOLDOWN_S", type(af) == "table" and af.minGap >= Config.Hazards.HIT_COOLDOWN_S - 0.1 and af.hazardHit <= math.ceil(5 / Config.Hazards.HIT_COOLDOWN_S), sf(af))
		local lw = stand({ id = 1, at = { 13, 0 }, secs = 5, carry = true, walkBack = true })
		print("RelCarry stand log side, carrier walks back in (real hazard): " .. sf(lw))
		L.check(ctx, "S6 the real log at its side, a carrier walks back in: never two drops within HIT_COOLDOWN_S", type(lw) == "table" and lw.drops >= 1 and lw.minGap >= Config.Hazards.HIT_COOLDOWN_S - 0.1, sf(lw))
	end
	if Carry.get(p) then Carry.lose(p, "check") end
	L.finish(ctx)
end

local ok, err = pcall(function()
	if ARGS.phase == "a" then phaseA() elseif ARGS.phase == "b" then phaseB() elseif ARGS.phase == "c" then phaseC()
	elseif ARGS.phase == "v1" then phaseV1() elseif ARGS.phase == "v2" then phaseV2() elseif ARGS.phase == "v3" then phaseV3() elseif ARGS.phase == "v4" then phaseV4()
	elseif ARGS.phase == "d1" then phaseD1() elseif ARGS.phase == "d2" then phaseD2()
	elseif type(ARGS.phase) == "string" and ARGS.phase:match("^s[1-6]$") then phaseS(ARGS.phase)
	else error("RelCarry: phase a, b, c, v1, v2, v3, v4, d1, d2 or s1..s6") end
end)
if not ok then
	L.check(ctx, "the check ran without a script error", false, tostring(err))
	L.finish(ctx)
end
