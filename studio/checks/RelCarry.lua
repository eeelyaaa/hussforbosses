if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- RelCarry (release fixes, scripter-relfix, 2026-11-30; team/verification/release-carry-fixes.md). PLAY MODE, on the stand-in profile
-- (HFB_SaveOff = true + HFB_AgentGuard armed in edit mode first; CheckLib.begin refuses the REAL profile). Installed by Gate.lua as
-- ServerStorage.TmpChecks.RelCarry; one call per phase (each well under 50 s):
--   require(game.ServerStorage.TmpChecks.RelCarry)({ phase = "a" })  R1 drop, then beat a different boss in the grab window; R4 two drops;
--                                                                    R5 grab the first after winning the second; R6 no duplicate (placed)
--   require(game.ServerStorage.TmpChecks.RelCarry)({ phase = "b" })  R2 drop, the timer runs out, win again; R3 drop then leave + rejoin;
--                                                                    R7 drop, fight, lose on the clock: nothing granted
--   require(game.ServerStorage.TmpChecks.RelCarry)({ phase = "c" })  D1-D9 the DROP button's server rules (Base.tryDrop, Carry.Drop)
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
	local r4 = Base.tryDrop(p, true)
	L.check(ctx, "D4 outside the base a fight boss drops: ok, no carry, session carry nil", r4 == nil and Carry.get(p) == nil and prof().carry == nil, tostring(r4))
	L.check(ctx, "D4 nothing paid and nothing placed (cash, bosses unchanged); the uid exists nowhere", prof().cash == cash0 and #prof().bosses == n0 and countUid(c and c.uid or "-") == 0)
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
		local r7 = Base.tryDrop(p, true)
		L.check(ctx, "D7 a crate boss drops: gone from the crate, no carry, cash unchanged", r7 == nil and countUid(item.uid) == 0 and Carry.get(p) == nil and prof().cash == cash0, tostring(r7))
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
		L.check(ctx, "D8 a spot boss drops: bosses -1, its uid nowhere, no carry", r8 == nil and #prof().bosses == n0 - 1 and countUid(placed.uid) == 0 and Carry.get(p) == nil, tostring(r8))
		L.check(ctx, "D8 cash rises by its pad cash only, never the sale value", gain >= 0 and (sale <= 0 or gain < sale), ("gain %s sale %s"):format(L.s(gain), L.s(sale)))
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
	L.check(ctx, "Va-1 DROP: refused nothing, the server carry ends", d == nil and Carry.get(p) == nil, tostring(d))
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

local ok, err = pcall(function()
	if ARGS.phase == "a" then phaseA() elseif ARGS.phase == "b" then phaseB() elseif ARGS.phase == "c" then phaseC()
	elseif ARGS.phase == "v1" then phaseV1() elseif ARGS.phase == "v2" then phaseV2() elseif ARGS.phase == "v3" then phaseV3() elseif ARGS.phase == "v4" then phaseV4()
	else error("RelCarry: phase a, b, c, v1, v2, v3 or v4") end
end)
if not ok then
	L.check(ctx, "the check ran without a script error", false, tostring(err))
	L.finish(ctx)
end
