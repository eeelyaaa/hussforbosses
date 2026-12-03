if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Stampede (M75-HZ, scripter B, 2026-12-02; m7.5-contract.md 3.2; m7-numbers 2.2; evidence team/verification/m75-hazard-stampede.md).
-- PLAY MODE on the stand-in profile, installed by checks/StompInstall.lua as ServerStorage.TmpChecks.Stampede; one fresh session per phase:
--   require(game.ServerStorage.TmpChecks.StandIn)(); require(game.ServerStorage.TmpChecks.Stampede)({ phase = "a" })
--   a  SPEEDS, measured from real positions over a Humanoid:MoveTo walk (studs per second, not a config read): a fight carry started
--      in the throat (outside the room) 27 and no pack. REL75 (TEAM CALL REL75-STAMP-1, the manager 2026-12-03): a new fight carry inside
--      zone 7's room starts in the ZONE phase at walk.max 80 (base carrier, Rocket Duck, everyone); REL75-STAMP-2: a real walk out through
--      gate 7 keeps it; a real walk into the hub through GATE 1 flips it ONCE (server root Z < gateZ(1)) to the pack's normal speed: 45 base,
--      + Rocket Duck 56.25, + walk 60 (a check provider) 93.75 -> 80; walking back out into zone 1 does not bring the max back; the flip and every walk are never pulled back by the movement check;
--      zoneWalkMax = false = the old Stampede (45 in the room); forged Player attributes (Stampede, Boost_walk) change nothing
--   d  REL75: Big Stomp at 80. Timed real walks down the lane centre through print 2 while its foot is down (hit), and while lifted
--      (no hit); the server-side samples inside the hit area per pass (the margin), the hit area at 80 with tol_max 3
--   e  (rebased REL75-STAMP-3/4, HAZ-1: the sweep at the slack a pack carrier now gets, the clean walk, a walk until a hazard hits)
--      REL75-STAMP-2: the zone phase now lasts to gate 1, so the carrier passes hazards 7..1 at 80. (1) The server's own hit rule swept
--      over each hazard's strip (across x along x a 12 s window) at the tolerance a carrier at 27 / 45 / 80 gets: how many cells can hit,
--      and the most of the lane width blocked at one instant (avoidable while < 1). (2) One real walk from zone 7's room to the hub (hazards
--      off): the speed in the room, mid zone 3, just before gate 1 and after it. (3) The same walk with the real hazards on: hits by hazard.
--      Reports; never retunes a hazard. INFO rows are measurements; PASS / FAIL rows are the speed rule
--   b  START RULES: ZONE7 off = never (no attribute written); a push onto a stack never starts or restarts it; a crate or spot carry
--      never; the room's edges from Config.Zones; a Titan win counts
--   c  ENDS: a hazard hit (the real Systems/Hazards path, LogForce hit in hazard 6's band) -> lost (StampedeLostAt = the hit's time);
--      the re-grab keeps it off (27, no re-arm); the next new carry clears StampedeLostAt; the DROP button -> ended; placing the stack's
--      last boss -> ended (a take that leaves one on keeps it); a stack of 2 hit -> the whole pile dropped and lost; death -> ended.
--      After every end: no "stampede" part in Boosts, walk back to Carry.WALK
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Carry, Hazards, Zones = L.Config, L.Carry, L.Hazards, L.Zones
local SH = L.SH
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local Boosts = require(SSS.Systems.Boosts)
local s = L.s

local ctx = L.begin("Stampede", ARGS)
local p = ctx.p
-- REL75-STAMP-5: the speed rows assume a base carrier (Run Speed and Carry Speed level 1, no walk pass). Other checks (E2EG3, E2E) buy
-- levels on the shared stand-in profile and they persist, so put both tracks back to 1 here (the stand-in only; Training's own claim)
do
	local prof0 = L.Session.get(p)
	local wl0, cl0 = prof0 and prof0.upgrades and prof0.upgrades.walk, prof0 and prof0.upgrades and prof0.upgrades.carry
	if Config.Data.STORE_BASE == "GateStandIn" and ((wl0 or 1) ~= 1 or (cl0 or 1) ~= 1) then
		L.Session.mutate(p, function(q) q.upgrades = q.upgrades or {}; q.upgrades.walk = 1; q.upgrades.carry = 1 end, L.Session.claim("Training"))
		require(game:GetService("ServerScriptService").Systems.Boosts).refresh(p)
		task.wait(0.2)
		L.note(ctx, ("stand-in upgrades walk %s carry %s -> 1 / 1 (a base carrier for the speed rows)"):format(tostring(wl0), tostring(cl0)))
	end
end
L.rootY(ctx)
local CZ = Config.Zones
local Z7 = #CZ.Z7.ZONE_MIX
local GATE = CZ.gateZ(Z7)
local R = CZ.REGION
local LX = CZ.LANE.origin.X
local laneTop = (Hazards.track(6) and Hazards.track(6).home.Position.Y) or 0.2
local YARD = Vector3.new(206, 0.2 + L.rootY(ctx), 180)

-- a floor for zone 7 when the world has none yet (destroyed at the end)
local floor
do
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { ctx.char }
	local hit = workspace:Raycast(Vector3.new(LX, laneTop + 20, GATE + 100), Vector3.new(0, -40, 0), rp)
	if not hit or math.abs(hit.Position.Y - laneTop) > 1 then
		floor = Instance.new("Part")
		floor.Name, floor.Anchored, floor.Size = "_HZ7Floor", true, Vector3.new(130, 2, 216)
		floor.CFrame = CFrame.new(LX, laneTop - 1, GATE + 105)
		floor.Parent = workspace
	end
end
L.note(ctx, ("zone 7 gate %s, room %s..%s, half width %s, floor %s"):format(s(GATE), s(GATE + R.ROOM_START), s(GATE + R.ROOM_END), s(R.ROOM_WIDTH / 2), floor and "stand-in" or "the world's"))

local function at(x, z) return Vector3.new(x, laneTop + L.rootY(ctx), z) end
local ROOM = at(LX, GATE + R.ROOM_START + 10) -- 10 studs into the room
local THROAT = at(LX + 15, GATE + 14) -- the throat (a clear stretch), outside the room
local function clearCarry() if Carry.get(p) then Carry.lose(p, "check") end; task.wait(0.05) end
local function packOn() return Carry.stampede(p) == true and p:GetAttribute("Stampede") == true end
local function noPart() local b = Boosts.breakdown(p, "walk"); local c = Boosts.breakdown(p, "carryShare"); return b.stampede == nil and c.stampede == nil end
local function offClean(label)
	L.check(ctx, label .. ": pack off (Carry.stampede false, attribute Stampede nil), no 'stampede' Boosts part, walk back to Carry.WALK",
		not Carry.stampede(p) and p:GetAttribute("Stampede") == nil and noPart() and Boosts.get(p, "walk") == Config.Carry.WALK,
		("stampede %s attr %s walk %s"):format(tostring(Carry.stampede(p)), tostring(p:GetAttribute("Stampede")), s(Boosts.get(p, "walk"))))
end
local function startsAt(n)
	local k = 0
	for _, e in ipairs(Carry.stats.log) do if e.kind == "stampedeStart" and e.userId == p.UserId then k += 1 end end
	return k
end

-- a real walk +Z with Humanoid:MoveTo; studs per second from sampled positions after the start-up; pulled-back count during it
-- M75-GATE (scripter-m75gate, 2026-12-03): the a2 / a7 flake. The server reads a CLIENT-owned character, whose position reaches it once per
-- client frame; an unfocused Studio runs the client at 15 fps (66.7 ms frames, the playbook's known trap), so the old "two end points over
-- 1.0 s" read was off by up to one client frame of travel at each end (27 x 0.067 = 1.8 studs/s, 56 x 0.067 = 3.75 studs/s: the 25.1 and 61.5
-- the merge run saw), and a walk that had not started yet at the window's start read near 0 (the 0.63). Now: wait until the character is
-- really moving (up to 1.5 s; one re-issue of the MoveTo), then over a 1.2 s window the speed is the median replicated velocity (see
-- below; a least-squares position fit was tried first and is kept as a note). Same tolerances.
local function measure(from, dirZ)
	L.tp(ctx, from)
	task.wait(0.4)
	local pb0 = Carry.stats.pulledBack
	local start = ctx.hrp.Position
	local goal = start + Vector3.new(0, 0, 150 * (dirZ or 1))
	ctx.hum:MoveTo(goal)
	local w0 = os.clock()
	local reissued = false
	while L.flat(ctx.hrp.Position, start) < 2 and os.clock() - w0 < 1.5 do
		if not reissued and os.clock() - w0 > 0.75 then
			reissued = true
			ctx.hum:MoveTo(goal)
		end
		RunService.Heartbeat:Wait()
	end
	task.wait(0.25) -- past the start-up
	local p0, t0 = ctx.hrp.Position, os.clock()
	local ts, ds, vs = {}, {}, {}
	while os.clock() - t0 < 1.2 do
		RunService.Heartbeat:Wait()
		table.insert(ts, os.clock() - t0)
		table.insert(ds, L.flat(ctx.hrp.Position, p0))
		local lv = ctx.hrp.AssemblyLinearVelocity
		table.insert(vs, Vector3.new(lv.X, 0, lv.Z).Magnitude)
	end
	ctx.hum:MoveTo(ctx.hrp.Position)
	local n, st, sd, stt, std = #ts, 0, 0, 0, 0
	for i = 1, n do
		st += ts[i]
		sd += ds[i]
		stt += ts[i] * ts[i]
		std += ts[i] * ds[i]
	end
	local den = n * stt - st * st
	local fit = if n > 2 and den > 0 then (n * std - st * sd) / den else 0
	-- Second gate run (same session type): the position fit still read 28.7 for 27 (+6%; a5 +3%, a7 -3%, a9 +2%): the server gets the
	-- client's positions in replication bursts whose arrival time jitters, so ANY position-over-server-time read carries a few percent.
	-- The measured speed is now the MEDIAN of the root's replicated horizontal velocity (the client's own physics, sent with each update;
	-- still a measurement of the walk, never a config read). The position fit stays as evidence in the note.
	table.sort(vs)
	local v = vs[math.max(1, math.ceil(#vs / 2))] or 0
	L.note(ctx, ("measure from %s: median velocity %s, position fit %s, %d samples"):format(s(from.Z), s(v), s(fit), n))
	return v, Carry.stats.pulledBack - pb0, n
end
local function near(a, b, t) return math.abs(a - b) <= t end

L.hook(ctx, "LogForce", "clear") -- no hazard interferes with the walks (phase c sets its own)
L.hook(ctx, "Flag_ZONE7", "on")
task.wait(0.2)

if ctx.phase == "a" then
	clearCarry()
	-- 1 started in the throat (outside the room): no pack, 27
	L.tp(ctx, THROAT)
	task.wait(0.2)
	Carry.begin(p, "z1_t1", { fightZone = 7 })
	L.check(ctx, "a1 a fight carry started in the throat (outside the room): no pack; Carry.speed = Config.Carry.CARRY (27)", not Carry.stampede(p) and p:GetAttribute("Stampede") == nil and Carry.speed(p) == Config.Carry.CARRY, s(Carry.speed(p)))
	local v1, pb1 = measure(THROAT)
	L.check(ctx, ("a2 measured base carry: %s studs/s (27 +-1.5), walking on into the room never starts the pack, not pulled back"):format(s(v1)), near(v1, 27, 1.5) and pb1 == 0 and not Carry.stampede(p), ("pulled back %d"):format(pb1))
	clearCarry()
	-- 2 a new fight carry inside the room: the pack, in its fast phase (REL75-STAMP-4: STAMPEDE.zoneWalk 100, an override of the carry speed)
	local SB = Config.Boosts.STAMPEDE
	local FAST = SB.zoneWalk
	local G1 = CZ.gateZ(1)
	L.tp(ctx, ROOM)
	task.wait(0.2)
	-- M75-SEC L1: a win in ANOTHER zone carried while standing in the room never starts the pack (the server's fight zone, not the position)
	Carry.begin(p, "z1_t1", { fightZone = 6 })
	task.wait(0.1)
	L.check(ctx, "a2b M75-SEC L1: a zone 6 win carried inside zone 7's room: no pack (fightZone 6), speed 27",
		not Carry.stampede(p) and p:GetAttribute("Stampede") == nil and Carry.speed(p) == Config.Carry.CARRY, s(Carry.speed(p)))
	clearCarry()
	Carry.begin(p, "z1_t1")
	task.wait(0.1)
	local noZone = not Carry.stampede(p)
	clearCarry()
	Carry.begin(p, "z1_t1", { fightZone = 7 })
	task.wait(0.1)
	L.check(ctx, "a2c M75-SEC L1: a carry with no fight zone (a hook grant) never starts it; a zone 7 win does", noZone and Carry.stampede(p))
	L.check(ctx, "a3 a new fight carry inside zone 7's room: Carry.stampede true, Player attribute Stampede true, StampedeLostAt nil", packOn() and p:GetAttribute("StampedeLostAt") == nil)
	local bw, bc = Boosts.breakdown(p, "walk").stampede, Boosts.breakdown(p, "carryShare").stampede
	L.check(ctx, ("a4 STAMP-4 fast phase: zoneWalkMax true, zoneWalk %s, endsAtGate1 true; Carry.stampedeZone true; Carry.speed = Humanoid.WalkSpeed = CarrySpeed = %s; the Boosts parts are the pack's own (walk x1.25, carryShare +0.25, no add); KEYS.walk.max still 80; plain speed 27"):format(s(FAST), s(FAST)),
		SB.zoneWalkMax == true and FAST > Config.Boosts.KEYS.walk.max and SB.endsAtGate1 == true and Carry.stampedeZone(p) and Carry.speed(p) == FAST and ctx.hum.WalkSpeed == FAST and p:GetAttribute("CarrySpeed") == FAST
			and bw and bw.mult == 1.25 and (bw.add or 0) == 0 and bc and bc.add == 0.25 and Config.Boosts.KEYS.walk.max == 80 and Carry.plainSpeed(p) == Config.Carry.CARRY,
		("speed %s hum %s attr %s plain %s"):format(s(Carry.speed(p)), s(ctx.hum.WalkSpeed), tostring(p:GetAttribute("CarrySpeed")), s(Carry.plainSpeed(p))))
	local v2, pb2 = measure(ROOM)
	L.check(ctx, ("a5 measured fast-phase carry in the room: %s studs/s (%s +-4), not pulled back"):format(s(v2), s(FAST)), near(v2, FAST, 4) and pb2 == 0 and Carry.stampedeZone(p), ("pulled back %d"):format(pb2))
	L.passesOff(ctx, { pass_fast_carry = "on" })
	task.wait(0.3)
	L.check(ctx, ("a5b + Rocket Duck in the fast phase: still %s (the override is the same for every carrier)"):format(s(FAST)), Carry.speed(p) == FAST and ctx.hum.WalkSpeed == FAST, s(Carry.speed(p)))
	L.passesOff(ctx)
	task.wait(0.3)
	-- 3 out through gate 7: still fast; into the hub through gate 1: the Stampede ENDS (not lost), plain carry speed
	local function zoneEnds()
		local k, last = 0, nil
		for _, e in ipairs(Carry.stats.log) do if e.kind == "stampedeZoneEnd" and e.userId == p.UserId then k += 1; last = e end end
		return k, last
	end
	local flips0 = zoneEnds()
	L.tp(ctx, at(LX, GATE + R.ROOM_START + 4))
	task.wait(0.4)
	local pb0 = Carry.stats.pulledBack
	workspace:SetAttribute("HFB_LogForce", "clear") -- no hazard on these walks (phase e walks the real hazards)
	ctx.hum:MoveTo(at(LX, GATE - 60))
	local t0 = os.clock()
	local crossed7 = false
	while os.clock() - t0 < 4 do
		RunService.Heartbeat:Wait()
		if ctx.hrp.Position.Z < GATE - 20 then crossed7 = true break end
	end
	task.wait(0.3)
	ctx.hum:MoveTo(ctx.hrp.Position)
	L.check(ctx, ("a6 the walk out through gate 7 into zone 6 keeps the fast phase: still %s, no end, never pulled back"):format(s(FAST)),
		crossed7 and Carry.stampedeZone(p) and Carry.speed(p) == FAST and ctx.hum.WalkSpeed == FAST and zoneEnds() == flips0 and Carry.stats.pulledBack == pb0,
		("crossed %s speed %s ends %d pulled %d"):format(tostring(crossed7), s(Carry.speed(p)), zoneEnds() - flips0, Carry.stats.pulledBack - pb0))
	L.tp(ctx, at(LX, G1 + 40))
	task.wait(0.4)
	pb0 = Carry.stats.pulledBack
	local ends0 = 0
	for _, e in ipairs(Carry.stats.log) do if e.kind == "stampedeEnd" and e.userId == p.UserId then ends0 += 1 end end
	ctx.hum:MoveTo(at(LX, G1 - 45))
	local crossedAt, endAt = nil, nil
	t0 = os.clock()
	while os.clock() - t0 < 4 do
		RunService.Heartbeat:Wait()
		if not crossedAt and ctx.hrp.Position.Z < G1 then crossedAt = os.clock() end
		if not endAt and not Carry.stampede(p) then endAt = os.clock() end
		if crossedAt and endAt and os.clock() - crossedAt > 1.6 then break end
	end
	ctx.hum:MoveTo(ctx.hrp.Position)
	local flips, zEnd = zoneEnds()
	local ends1, lastEnd = 0, nil
	for _, e in ipairs(Carry.stats.log) do if e.kind == "stampedeEnd" and e.userId == p.UserId then ends1 += 1; lastEnd = e end end
	L.note(ctx, ("gate 1 walk: the Stampede ended %s s after the root crossed (server); log %s"):format(tostring(crossedAt and endAt and (endAt - crossedAt)), zEnd and ("from %s to %s at Z %s"):format(s(zEnd.from), s(zEnd.to), s(zEnd.z)) or "none"))
	L.check(ctx, "a7 STAMP-3: through gate 1 the Stampede ENDS once, not lost (pack off, Stampede attribute nil, no StampedeLostAt), at a server Z below gateZ(1), from the fast speed (Config zoneWalk) to the plain carry 27; Humanoid / CarrySpeed 27; never pulled back (grace)",
		crossedAt ~= nil and endAt ~= nil and flips - flips0 == 1 and zEnd and zEnd.z < G1 and zEnd.from == FAST and zEnd.to == Config.Carry.CARRY and ends1 - ends0 == 1 and lastEnd and lastEnd.lost == false
			and not Carry.stampede(p) and p:GetAttribute("Stampede") == nil and p:GetAttribute("StampedeLostAt") == nil
			and Carry.speed(p) == Config.Carry.CARRY and ctx.hum.WalkSpeed == Config.Carry.CARRY and p:GetAttribute("CarrySpeed") == Config.Carry.CARRY and Carry.stats.pulledBack == pb0 and Carry.isCarrying(p),
		("ends %d speed %s hum %s attr %s pulled %d"):format(ends1 - ends0, s(Carry.speed(p)), s(ctx.hum.WalkSpeed), tostring(p:GetAttribute("CarrySpeed")), Carry.stats.pulledBack - pb0))
	L.check(ctx, "a7b the Boosts parts are gone (no 'stampede' part), walk key back to Carry.WALK", noPart() and Boosts.get(p, "walk") == Config.Carry.WALK)
	local v3, pb3 = measure(at(LX, G1 - 40), 1)
	L.check(ctx, ("a8 measured after gate 1 (the walk crosses back into zone 1): %s studs/s (27 +-1.5), not pulled back; no pack comes back"):format(s(v3)),
		near(v3, Config.Carry.CARRY, 1.5) and pb3 == 0 and not Carry.stampede(p) and ctx.hrp.Position.Z > G1, ("pulled back %d, Z %s"):format(pb3, s(ctx.hrp.Position.Z)))
	clearCarry()
	-- 4 the pack's own speeds (zoneWalkMax = false: no fast phase; the M7.5 Stampede numbers, still the config fallback)
	SB.zoneWalkMax = false
	L.tp(ctx, ROOM)
	task.wait(0.1)
	Carry.begin(p, "z1_t1", { fightZone = 7 })
	task.wait(0.1)
	L.check(ctx, "a9 zoneWalkMax = false (runtime override): a pack in the room is 45 at once, no fast phase (the M7.5 Stampede)", packOn() and not Carry.stampedeZone(p) and Carry.speed(p) == 45, s(Carry.speed(p)))
	Boosts.register("_check_up", function(pl) if pl == p then return { walk = { add = 60 - Config.Carry.WALK }, carryShare = { add = 0.25 } } end return nil end)
	Boosts.refresh(p)
	Carry.refreshSpeed(p)
	local wo = Boosts.valuesWithout(p, "stampede")
	L.check(ctx, "a10 upgraded (walk 60, share 1.0), no duck: 60 without the pack (Carry.plainSpeed), 75 with it (m7.5-economy E6)", near(wo.walk * wo.carryShare, 60, 1e-6) and near(Carry.plainSpeed(p), 60, 1e-6) and near(Carry.speed(p), 75, 1e-6), ("%s -> %s"):format(s(Carry.plainSpeed(p)), s(Carry.speed(p))))
	Boosts.unregister("_check_up")
	Boosts.refresh(p)
	Carry.refreshSpeed(p)
	L.passesOff(ctx, { pass_fast_carry = "on" })
	task.wait(0.3)
	L.check(ctx, "a11 + Rocket Duck: Carry.speed 56.25 (walk 45 x 1.25, carryShare clamped 1)", near(Carry.speed(p), 56.25, 1e-6) and near(ctx.hum.WalkSpeed, 56.25, 1e-6), s(Carry.speed(p)))
	local v4, pb4 = measure(ROOM)
	L.check(ctx, ("a12 measured pack + Rocket Duck: %s studs/s (56.25 +-2.5), not pulled back"):format(s(v4)), near(v4, 56.25, 2.5) and pb4 == 0, ("pulled back %d"):format(pb4))
	Boosts.register("_check_run60", function(pl) if pl == p then return { walk = { add = 60 - Config.Carry.WALK } } end return nil end)
	Boosts.refresh(p)
	Carry.refreshSpeed(p)
	task.wait(0.3)
	L.check(ctx, "a13 highest case: plain 75 (walk 60 x duck 1.25, share 1); with the pack 93.75 cut to walk.max 80", near(Carry.plainSpeed(p), 75, 1e-6) and Carry.speed(p) == 80 and ctx.hum.WalkSpeed == 80, ("plain %s, with %s"):format(s(Carry.plainSpeed(p)), s(Carry.speed(p))))
	L.check(ctx, "a15 HAZ-1: a pack carrier's hazard slack is toleranceFor(plain speed) (Config.Hazards.PACK_TOL_FROM_PLAIN), here 1.5 x 75 / 18, not the pack's 80",
		Config.Hazards.PACK_TOL_FROM_PLAIN == true and near(Config.Hazards.toleranceFor(Carry.plainSpeed(p)), 1.5 * 75 / 18, 1e-9))
	Boosts.unregister("_check_run60")
	L.passesOff(ctx)
	Boosts.refresh(p)
	clearCarry()
	SB.zoneWalkMax = true
	offClean("a16 carry ended (lose)")
	-- 5 endsAtGate1 = false: STAMP-2 (only the fast phase ends at gate 1; the pack's 45 after it)
	SB.endsAtGate1 = false
	L.tp(ctx, ROOM)
	task.wait(0.1)
	Carry.begin(p, "z1_t1", { fightZone = 7 })
	task.wait(0.1)
	L.tp(ctx, at(LX, G1 + 30))
	task.wait(0.3)
	ctx.hum:MoveTo(at(LX, G1 - 40))
	L.waitFor(function() return ctx.hrp.Position.Z < G1 - 10 end, 3)
	task.wait(0.3)
	ctx.hum:MoveTo(ctx.hrp.Position)
	L.check(ctx, "a17 endsAtGate1 = false (runtime override): through gate 1 only the fast phase ends; the pack stays at 45 (STAMP-2)", packOn() and not Carry.stampedeZone(p) and Carry.speed(p) == 45 and ctx.hum.WalkSpeed == 45, s(Carry.speed(p)))
	clearCarry()
	SB.endsAtGate1 = true
	-- 6 forged attributes change nothing (the server never reads them); 100 is never a speed without the pack
	p:SetAttribute("Stampede", true)
	p:SetAttribute("Boost_walk", 100)
	L.tp(ctx, THROAT)
	task.wait(0.1)
	Carry.begin(p, "z1_t1", { fightZone = 7 })
	L.check(ctx, "a18 forged Player attributes (Stampede true, Boost_walk 100) outside the room: Carry.stampede false, Carry.speed 27 (the movement check's speed: no 100 without the pack)",
		Carry.stampede(p) == false and Carry.speed(p) == Config.Carry.CARRY and not Carry.stampedeZone(p), s(Carry.speed(p)))
	clearCarry()
	p:SetAttribute("Stampede", nil)
	Boosts.refresh(p)

elseif ctx.phase == "d" then
	-- REL75: Big Stomp at 80 (the zone phase). Print 2 sits on the lane centre at gateZ(7) + 15 (contract 3.1). A pass down the centre
	-- line (-Z) from the room's start crosses print 2's slice; print 1 and 3 are 12 across, clear of the centre line.
	workspace:SetAttribute("HFB_LogForce", nil) -- the real hazards
	local S = Config.Hazards.STOMP
	local tr7 = Hazards.track(7)
	L.check(ctx, "d0 hazard 7 registered (ZONE7 on), STOMP.tol_max 3", tr7 ~= nil and S.tol_max == 3)
	local SHz = L.SH
	local HR = SHz.BODY_RADIUS
	local FAST = Config.Boosts.STAMPEDE.zoneWalk
	-- REL75-HAZ-1: a pack carrier's slack is the one of their plain carry speed (27 for the stand-in), capped by tol_max for the stomp
	local tol = math.min(Config.Hazards.toleranceFor(Config.Carry.CARRY), S.tol_max)
	local bandAcross = S.print_across - 2 * math.max(0, tol - HR)
	local bandAlong = S.print_along - 2 * math.max(0, tol - HR)
	L.note(ctx, ("hit area of a down print for a pack carrier at %s: tol %s (plain carry), body radius %s -> %s across x %s along = %s sq studs; dwell along the lane %s s"):format(s(FAST), s(tol), s(HR), s(bandAcross), s(bandAlong), s(bandAcross * bandAlong), s(bandAlong / FAST)))
	local cyc = S.prints * S.step_s
	local P2Z = GATE + 15 -- print 2's centre along Z (home; ALONG[2] = 0)
	local function phase2(t) return (t - S.step_s) % cyc end
	local results = {}
	local function pass(targetPhase)
		clearCarry()
		task.wait(Config.Hazards.HIT_COOLDOWN_S + 0.1)
		local startPos = at(LX, GATE + R.ROOM_START + 4)
		L.tp(ctx, startPos)
		task.wait(0.3)
		Carry.begin(p, "z1_t1", { fightZone = 7 })
		task.wait(0.1)
		if not (Carry.stampedeZone(p) and Carry.speed(p) == FAST) then return { ok = false, why = "no fast phase" } end
		-- start so that the arrival at print 2's centre falls on targetPhase (start-up about 0.1 s, travel at FAST)
		local dist = startPos.Z - P2Z
		local travel = dist / FAST + 0.12
		while true do
			local ph = phase2(Zones.now() + travel)
			if math.abs(ph - targetPhase) < 0.03 then break end
			RunService.Heartbeat:Wait()
		end
		local h0 = #Hazards.stats.hits
		ctx.hum:MoveTo(at(LX, GATE - 30))
		local inBand, crossPhase, lastZ = 0, nil, ctx.hrp.Position.Z
		local t0 = os.clock()
		while os.clock() - t0 < 2 do
			RunService.Heartbeat:Wait()
			local pos = ctx.hrp.Position
			local now = Zones.now()
			if not crossPhase and lastZ >= P2Z and pos.Z < P2Z then crossPhase = phase2(now) end
			lastZ = pos.Z
			local hit = SHz.hitsId(7, tr7, pos, now, tol)
			if hit then inBand += 1 end
			if #Hazards.stats.hits > h0 or pos.Z < GATE - 5 then break end
		end
		ctx.hum:MoveTo(ctx.hrp.Position)
		local h = Hazards.stats.hits[#Hazards.stats.hits]
		local got = #Hazards.stats.hits > h0 and h and h.hazardId == 7
		return { ok = true, hit = got, crossPhase = crossPhase, inBand = inBand, lost = typeof(p:GetAttribute("StampedeLostAt")) == "number" }
	end
	local DOWN0, DOWN1 = S.warn_s, S.warn_s + S.down_s
	local downHits, downTries, liftedHits, rows = 0, 0, 0, {}
	for _, tp in ipairs({ 1.15, 1.15, 1.15, 2.6, 2.6 }) do
		local r = pass(tp)
		table.insert(rows, ("target %s: %s"):format(s(tp), r.ok and ("cross %s, server samples in the hit area %d, hit %s"):format(s(r.crossPhase or -1), r.inBand, tostring(r.hit)) or r.why))
		if r.ok then
			if tp < DOWN1 then
				downTries += 1
				if r.hit then downHits += 1 end
			else
				if r.hit then liftedHits += 1 end
			end
		end
		table.insert(results, r)
	end
	for _, line in ipairs(rows) do L.note(ctx, line) end
	local minBand = math.huge
	for i = 1, 3 do if results[i].ok and results[i].hit then minBand = math.min(minBand, results[i].inBand) end end
	L.check(ctx, ("d1 at " .. s(FAST) .. " (fast phase) Big Stomp still hits: %d of %d passes timed into print 2's down window were stomped (pack lost)"):format(downHits, downTries), downTries == 3 and downHits >= 1, table.concat(rows, " || "))
	L.check(ctx, ("d2 a pass timed for the lifted foot is never hit (%d hits of 2): the stomp is avoidable at " .. s(FAST)):format(liftedHits), liftedHits == 0)
	L.check(ctx, ("d3 the hit area for a pack carrier is not empty: %s x %s studs (tol %s); min server samples inside it on a stomped pass %s"):format(s(bandAcross), s(bandAlong), s(tol), tostring(minBand)), bandAcross > 0 and bandAlong > 0)
	clearCarry()
elseif ctx.phase == "e" then
	-- REL75-STAMP-3 / 4, HAZ-1: hazards 1..7 against a pack carrier at 100 (slack of the plain carry), the clean walk home, a walk home with
	-- the real hazards on (a hit loses the pack and the speed drops at once)
	local FAST = Config.Boosts.STAMPEDE.zoneWalk
	local G1 = CZ.gateZ(1)
	local SHz = L.SH
	local H = Config.Hazards
	-- (1) the sweep, the server's own hit rule at the slack each carrier gets
	local rows, allHit, allAvoid = {}, true, true
	for id = 1, (if ARGS.skipSweep then 0 else Z7) do
		local tr = Hazards.track(id)
		if not tr then
			table.insert(rows, ("hazard %d: no track (not registered)"):format(id))
			allHit = false
		else
			local reach = SHz.reach(id)
			local stepL = math.min(1, reach / 6)
			local y = tr.home.Position.Y + L.rootY(ctx)
			local half = (tr.laneWidth or 36) / 2
			local res = {}
			-- the pack carrier of plain 27 (HAZ-1), plain 45 and plain 75 (an upgraded player with the duck: the slack they always had),
			-- and the old pack-scaled slack at 100 (REL75 before HAZ-1)
			local cases = { { "pack27", Config.Carry.CARRY }, { "pack45", 45 }, { "pack75", 75 }, { "old100", FAST } }
			for _, cs in ipairs(cases) do
				local tol = H.toleranceFor(cs[2])
				if id == 7 then tol = math.min(tol, H.STOMP.tol_max) end
				local cells, worst, n = 0, 0, 0
				for ti = 0, 119 do
					local t = ti * 0.1
					for l = -reach, reach, stepL do
						local blocked, tot = 0, 0
						for a = -half + 1.25, half - 1.25, 0.75 do
							local pos = tr.home.Position + tr.across * a + tr.along * l
							pos = Vector3.new(pos.X, y, pos.Z)
							tot += 1
							if SHz.hitsId(id, tr, pos, t, tol) then blocked += 1; cells += 1 end
						end
						if tot > 0 then worst = math.max(worst, blocked / tot) end
					end
					n += 1
					if n % 10 == 0 then RunService.Heartbeat:Wait() end
				end
				res[cs[1]] = { cells = cells, worst = worst, tol = tol }
			end
			if res.pack27.cells == 0 then allHit = false end
			if res.pack27.worst >= 1 then allAvoid = false end
			table.insert(rows, ("hazard %d: hit cells for a pack carrier of plain 27 / 45 / 75 = %d / %d / %d (tol %s / %s / %s); old pack-scaled slack at 100: %d (tol %s); most of the width blocked at one instant (plain 27): %d%%"):format(
				id, res.pack27.cells, res.pack45.cells, res.pack75.cells, s(res.pack27.tol), s(res.pack45.tol), s(res.pack75.tol), res.old100.cells, s(res.old100.tol), math.floor(res.pack27.worst * 100 + 0.5)))
			L.note(ctx, rows[#rows])
		end
	end
	if not ARGS.skipSweep then L.check(ctx, "e0 HAZ-1: every hazard 1..7 can hit a pack carrier (plain 27) at the slack the server now uses, and none blocks the whole width at any instant (avoidable)", allHit and allAvoid and H.PACK_TOL_FROM_PLAIN == true) end
	-- (2) the walks
	local function bigWalk()
		clearCarry()
		task.wait(H.HIT_COOLDOWN_S + 0.1)
		L.tp(ctx, at(LX, GATE + R.ROOM_START + 10))
		task.wait(0.3)
		Carry.begin(p, "z1_t1", { fightZone = 7 })
		task.wait(0.1)
		local ok0 = Carry.stampedeZone(p) and Carry.speed(p) == FAST
		local h0 = #Hazards.stats.hits
		local pb0 = Carry.stats.pulledBack
		local log0 = #Carry.stats.log
		local goal = at(LX, G1 - 50)
		local samples = {}
		local t0 = os.clock()
		local tCross, tEnd, hitInfo = nil, nil, nil
		local lastIssue = -10
		while os.clock() - t0 < 30 do
			if os.clock() - lastIssue > 2 then ctx.hum:MoveTo(goal); lastIssue = os.clock() end
			RunService.Heartbeat:Wait()
			local lv = ctx.hrp.AssemblyLinearVelocity
			local z = ctx.hrp.Position.Z
			table.insert(samples, { z = z, v = Vector3.new(lv.X, 0, lv.Z).Magnitude })
			if Carry.stats.pulledBack > pb0 + (#samples > 0 and 0 or 0) and not samples.pullZ then samples.pullZ = z; samples.pullT = os.clock() - t0; samples.pullSpeed = Carry.speed(p); samples.pullZone = Carry.stampedeZone(p) end
			if not tCross and z < G1 then tCross = os.clock() - t0 end
			if not tEnd and not Carry.stampede(p) then tEnd = os.clock() - t0 end
			if #Hazards.stats.hits > h0 and not hitInfo then
				local h = Hazards.stats.hits[#Hazards.stats.hits]
				local tw = os.clock()
				-- the speed right after the hit: the boss is on the ground, the carrier walks again
				L.waitFor(function() return ctx.hum.WalkSpeed <= Config.Carry.WALK + 1e-6 end, 0.5, 0.01)
				hitInfo = { id = h.hazardId, z = z, lostAt = p:GetAttribute("StampedeLostAt"), pack = Carry.stampede(p), state = L.carryState(ctx), ws = ctx.hum.WalkSpeed, dt = os.clock() - tw }
				break
			end
			if z < G1 - 45 then break end
		end
		ctx.hum:MoveTo(ctx.hrp.Position)
		local pulls = {}
		for i = log0 + 1, #Carry.stats.log do
			local e = Carry.stats.log[i]
			if e and e.userId == p.UserId and (e.kind == "teleport" or e.kind == "overSpeed" or e.kind == "heldMoved") then
				table.insert(pulls, ("%s moved %s"):format(e.kind, s(e.moved or 0)))
			end
		end
		if #pulls > 0 then L.note(ctx, ("pulled back during the walk: %s; first seen at Z %s, %.2f s in, Carry.speed %s, fast phase %s"):format(table.concat(pulls, "; "), s(samples.pullZ or -1), samples.pullT or -1, s(samples.pullSpeed or -1), tostring(samples.pullZone))) end
		local function med(z0, z1)
			local vs = {}
			for _, e in ipairs(samples) do if e.z >= z0 and e.z <= z1 then table.insert(vs, e.v) end end
			table.sort(vs)
			return vs[math.max(1, math.ceil(#vs / 2))] or -1, #vs
		end
		return { ok0 = ok0, med = med, hit = hitInfo, pulled = Carry.stats.pulledBack - pb0, endZ = ctx.hrp.Position.Z, took = os.clock() - t0, tCross = tCross, tEnd = tEnd, pack = Carry.stampede(p), lostAt = p:GetAttribute("StampedeLostAt"), ws = ctx.hum.WalkSpeed, carrying = Carry.isCarrying(p), cspeed = Carry.speed(p) }
	end
	workspace:SetAttribute("HFB_LogForce", "clear")
	for run = 1, (ARGS.cleanRuns or 1) do
	local w = bigWalk()
	local vRoom, nRoom = w.med(GATE + R.ROOM_START - 8, GATE + R.ROOM_START + 5)
	local vMid, nMid = w.med(CZ.gateZ(3) + 60, CZ.gateZ(3) + 140)
	local vPre, nPre = w.med(G1 + 3, G1 + 40)
	local vPost, nPost = w.med(G1 - 45, G1 - 12)
	L.note(ctx, ("clean walk zone 7 room -> hub: %.1f s (gate 1 at %s s, Stampede ended at %s s), end Z %s, pulled back %d: room %s (%d samples), mid zone 3 %s (%d), just before gate 1 %s (%d), after gate 1 %s (%d)"):format(
		w.took, tostring(w.tCross and string.format("%.2f", w.tCross)), tostring(w.tEnd and string.format("%.2f", w.tEnd)), s(w.endZ), w.pulled, s(vRoom), nRoom, s(vMid), nMid, s(vPre), nPre, s(vPost), nPost))
	-- the speed after gate 1 is measured by a fresh walk out of the hub (the last 33 studs of the walk home take 0.33 s at 100: less than a
	-- simulated replication lag, so the client can still be at 100 there; the server's speed is 27 at once either way)
	local vAfter, pbAfter = measure(at(LX, G1 - 40), 1)
	L.note(ctx, ("after gate 1: server Carry.speed %s at once; the client's velocity in the last 33 studs of the walk %s; a fresh walk out of the hub measured %s (pulled back %d)"):format(s(w.cspeed), s(vPost), s(vAfter), pbAfter))
	L.check(ctx, ("e1 (run " .. run .. ") the clean walk home: " .. s(FAST) .. " mid zone 3 (%s) and just before gate 1 (%s), the Stampede gone after gate 1 (not lost), plain 27 there (server %s, measured %s); never pulled back"):format(s(vMid), s(vPre), s(w.cspeed), s(vAfter)),
		w.ok0 and w.endZ < G1 and near(vMid, FAST, 4) and near(vPre, FAST, 4) and near(vAfter, Config.Carry.CARRY, 1.5) and w.pulled == 0 and pbAfter == 0 and not w.pack and w.lostAt == nil and w.carrying and w.cspeed == Config.Carry.CARRY)
	end
	-- a walk home with the real hazards on, until one hits (at most 3 tries)
	workspace:SetAttribute("HFB_LogForce", nil)
	local hitRun, runs = nil, {}
	for k = 1, (if ARGS.noHazardWalk then 0 else (ARGS.hazardRuns or 6)) do
		local wr = bigWalk()
		table.insert(runs, ("run %d: %s"):format(k, wr.hit and ("hazard %d at Z %s; StampedeLostAt %s, pack %s, carry %s, WalkSpeed %s after %.2f s"):format(wr.hit.id, s(wr.hit.z), tostring(wr.hit.lostAt ~= nil), tostring(wr.hit.pack), wr.hit.state, s(wr.hit.ws), wr.hit.dt) or ("no hit, end Z " .. s(wr.endZ))))
		if wr.hit then hitRun = wr.hit break end
	end
	workspace:SetAttribute("HFB_LogForce", "clear")
	L.note(ctx, "walks home with the real hazards: " .. table.concat(runs, " | "))
	if not ARGS.noHazardWalk then L.check(ctx, "e2 a walk home with the real hazards on is hit (at most 6 walks): the boss drops (carry 'dropped'), the pack is LOST (StampedeLostAt), the speed drops at once (WalkSpeed back to the plain walk)",
		hitRun ~= nil and hitRun.lostAt ~= nil and hitRun.pack == false and hitRun.state == "dropped" and hitRun.ws <= Config.Carry.WALK + 1e-6, table.concat(runs, " | ")) end
	clearCarry()

elseif ctx.phase == "b" then
	clearCarry()
	-- 1 ZONE7 off: never, and nothing written
	L.hook(ctx, "Flag_ZONE7", "off")
	task.wait(0.3)
	L.tp(ctx, ROOM)
	task.wait(0.1)
	Carry.begin(p, "z1_t1", { fightZone = 7 })
	task.wait(0.1)
	L.check(ctx, "b1 ZONE7 forced off: a new fight carry in zone 7's room has no pack and no zone phase (REL75), speed 27, no Stampede / StampedeLostAt attribute, no 'stampede' part",
		not Carry.stampede(p) and not Carry.stampedeZone(p) and p:GetAttribute("Stampede") == nil and p:GetAttribute("StampedeLostAt") == nil and noPart() and Carry.speed(p) == Config.Carry.CARRY, s(Carry.speed(p)))
	clearCarry()
	L.hook(ctx, "Flag_ZONE7", "on")
	task.wait(0.3)
	-- 2 a push never starts it (outside first, then a second boss in the room)
	L.hook(ctx, "CarryLimit", 2)
	L.tp(ctx, THROAT)
	task.wait(0.1)
	Carry.begin(p, "z1_t1", { fightZone = 7 })
	L.tp(ctx, ROOM)
	task.wait(0.1)
	local second = Carry.begin(p, "z1_t2", { fightZone = 7 })
	L.check(ctx, "b2 a second fight boss pushed onto a stack inside the room: no pack (only a new carry, 0 -> 1, starts it)", second ~= nil and Carry.count(p) == 2 and not Carry.stampede(p) and p:GetAttribute("Stampede") == nil)
	clearCarry()
	-- 3 a push never restarts it; a take that leaves one on keeps it
	Carry.begin(p, "z1_t1", { fightZone = 7 })
	local n0 = startsAt()
	Carry.begin(p, "z1_t2", { fightZone = 7 })
	L.check(ctx, "b3 started in the room, then a second win pushed on: still on, started once (no restart)", packOn() and Carry.count(p) == 2 and startsAt() == n0, ("starts %d -> %d"):format(n0, startsAt()))
	Carry.take(p)
	L.check(ctx, "b4 placing the top of 2: one still on the head, the pack stays (it ends at the stack's last take), still in its fast phase (STAMP-4/5: Config zoneWalk in the room)", packOn() and Carry.count(p) == 1 and Carry.stampedeZone(p) and Carry.speed(p) == Config.Boosts.STAMPEDE.zoneWalk)
	Carry.take(p)
	offClean("b5 placing the last boss")
	workspace:SetAttribute("HFB_CarryLimit", nil)
	-- 4 crate and spot carries never
	Carry.begin(p, "z1_t1", { origin = "crate", uid = "chk-crate-1", level = 1 })
	L.check(ctx, "b6 a crate carry taken inside the room: no pack", Carry.get(p) ~= nil and not Carry.stampede(p) and p:GetAttribute("Stampede") == nil)
	clearCarry()
	Carry.begin(p, "z1_t1", { origin = "spot", uid = "chk-spot-1", level = 1, spot = 1 })
	L.check(ctx, "b7 a spot carry inside the room: no pack", Carry.get(p) ~= nil and not Carry.stampede(p) and p:GetAttribute("Stampede") == nil)
	clearCarry()
	-- 5 a Titan win counts
	Carry.begin(p, "z1_t4", { variant = "titan", fightZone = 7 })
	L.check(ctx, "b8 a Titan win in the room (variant titan) starts the pack", packOn())
	clearCarry()
	-- 6 the room's edges (Config.Zones: gateZ(7) + 30 .. + 200 along, |X - 206| <= 46)
	local edges = {
		{ LX, GATE + R.ROOM_START - 1, false }, { LX, GATE + R.ROOM_START + 1, true },
		{ LX + R.ROOM_WIDTH / 2 - 0.5, GATE + 100, true }, { LX + R.ROOM_WIDTH / 2 + 0.5, GATE + 100, false },
		{ LX - R.ROOM_WIDTH / 2 - 0.5, GATE + 100, false }, { LX, GATE + R.ROOM_END - 1, true }, { LX, GATE + R.ROOM_END + 1, false },
		{ LX, CZ.gateZ(Z7 - 1) + 100, false },
	}
	local bad = {}
	for _, e in ipairs(edges) do
		ctx.char:PivotTo(CFrame.new(at(e[1], e[2])))
		if Carry.inStampedeRoom(p) ~= e[3] then table.insert(bad, ("(%s, %s)"):format(s(e[1]), s(e[2]))) end
	end
	L.check(ctx, "b9 the room's edges: in at Z 1467 / 1635 / X 205.5+-45.5, out at Z 1465 (throat) / 1637 / X beyond 46 / zone 6's room", #bad == 0, #bad > 0 and table.concat(bad, " ") or nil)
	L.tp(ctx, ROOM)
	-- 7 REL75-STAMP-4 movement check: the burst rule is the fast phase's only. A carrier WITHOUT the pack who jumps 8 studs in one frame is
	-- still pulled back (27 x 1/60 x 2 + 4 = 4.9); a pack carrier standing still who jumps 60 studs in one frame is pulled back too (the gap
	-- is capped at STEP_MAX_GAP_S: 100 x 0.25 x 2 + 4 = 54)
	local function jump(dz)
		local t0n, p0n = Carry.stats.teleports, Carry.stats.pulledBack
		task.wait(0.5) -- standing still
		local from = ctx.hrp.Position
		ctx.char:PivotTo(ctx.hrp.CFrame + Vector3.new(0, 0, dz)) -- the server moves it, no resetAnchor: the check sees one big step
		for _ = 1, 4 do RunService.Heartbeat:Wait() end
		return Carry.stats.teleports - t0n, Carry.stats.pulledBack - p0n, L.flat(ctx.hrp.Position, from)
	end
	clearCarry()
	L.tp(ctx, THROAT)
	task.wait(0.2)
	Carry.begin(p, "z1_t1", { fightZone = 7 })
	task.wait(0.2)
	local tA, pA, dA = jump(8)
	L.check(ctx, ("b10 a carrier WITHOUT the pack (27) who jumps 8 studs in one frame is pulled back as a teleport (teleports +%d, pulled back +%d, %s studs from the start after)"):format(tA, pA, s(dA)),
		not Carry.stampede(p) and tA >= 1 and pA >= 1 and dA < 2)
	clearCarry()
	L.tp(ctx, ROOM)
	task.wait(0.2)
	Carry.begin(p, "z1_t1", { fightZone = 7 })
	task.wait(0.2)
	-- the fast phase's step limit follows the Config speed: zoneWalk x STEP_SPAN_S x STEP_MULT + STEP_PAD (110 -> 59); jump 6 studs past it
	local CC = Config.Carry
	local limitB = Config.Boosts.STAMPEDE.zoneWalk * CC.STEP_SPAN_S * CC.STEP_MULT + CC.STEP_PAD
	local tB, pB, dB = jump(-(limitB + 6))
	L.check(ctx, ("b11 a pack carrier in the fast phase standing still who jumps %s studs in one frame (limit %s) is pulled back (teleports +%d, pulled back +%d, %s studs after)"):format(s(limitB + 6), s(limitB), tB, pB, s(dB)),
		Carry.stampedeZone(p) and tB >= 1 and pB >= 1 and dB < 2)
	clearCarry()
	L.tp(ctx, ROOM)

elseif ctx.phase == "c" then
	clearCarry()
	local tr6 = Hazards.track(6)
	local function hitIn6()
		local n = #Hazards.stats.hits
		workspace:SetAttribute("HFB_LogForce", "hit")
		local ok = L.waitFor(function()
			L.tp(ctx, tr6.home.Position + tr6.across * 15 + Vector3.yAxis * L.rootY(ctx))
			return #Hazards.stats.hits > n
		end, 2)
		workspace:SetAttribute("HFB_LogForce", "clear")
		return ok and Hazards.stats.hits[#Hazards.stats.hits]
	end
	-- 1 a hazard hit -> lost
	L.tp(ctx, ROOM)
	task.wait(0.1)
	Carry.begin(p, "z1_t1", { fightZone = 7 })
	L.check(ctx, "c0 started in the room", packOn())
	local hit = hitIn6()
	local lostAt = p:GetAttribute("StampedeLostAt")
	L.check(ctx, "c1 the first hazard hit (Systems/Hazards, why hazard): boss dropped; StampedeLostAt = the hit's server time (+-0.1)",
		hit and L.carryState(ctx) == "dropped" and typeof(lostAt) == "number" and math.abs(lostAt - hit.at) <= 0.1, ("lostAt %s hit %s"):format(tostring(lostAt), tostring(hit and hit.at)))
	offClean("c2 after the hit")
	-- 2 the re-grab: no re-arm
	local d = Carry.get(p)
	if d and d.dropPos then L.tp(ctx, d.dropPos + Vector3.yAxis * L.rootY(ctx) + tr6.across * 4) end
	task.wait(0.1)
	local why = d and Carry.tryGrab(p, d.uid)
	L.check(ctx, "c3 grabbed back inside GRAB_S: carrying, still no pack, speed 27 (no re-arm by drop and re-grab); StampedeLostAt kept", why == nil and Carry.isCarrying(p) and not Carry.stampede(p) and p:GetAttribute("Stampede") == nil and Carry.speed(p) == Config.Carry.CARRY and p:GetAttribute("StampedeLostAt") == lostAt, tostring(why))
	-- walking on into the room with the re-grabbed boss does not start it either
	L.tp(ctx, ROOM)
	task.wait(0.3)
	L.check(ctx, "c4 carried back into the room: still no pack", not Carry.stampede(p))
	clearCarry()
	-- 3 the next new carry clears StampedeLostAt; the DROP button ends it (not lost)
	Carry.begin(p, "z1_t1", { fightZone = 7 })
	L.check(ctx, "c5 the next new carry clears StampedeLostAt and (in the room) starts a fresh pack", p:GetAttribute("StampedeLostAt") == nil and packOn())
	Carry.drop(p, Carry.feet(p), "button")
	L.check(ctx, "c6 the DROP button: pack ended, not lost (StampedeLostAt nil)", p:GetAttribute("StampedeLostAt") == nil and L.carryState(ctx) == "dropped")
	offClean("c7 after DROP")
	clearCarry()
	-- 4 place the only boss -> ended
	Carry.begin(p, "z1_t1", { fightZone = 7 })
	Carry.take(p)
	L.check(ctx, "c8 placed (the stack's last take): ended, not lost", p:GetAttribute("StampedeLostAt") == nil and Carry.get(p) == nil)
	offClean("c9 after placing")
	-- 5 a stack of 2 hit: the whole pile drops, the pack is lost
	L.hook(ctx, "CarryLimit", 2)
	task.wait(Config.Hazards.HIT_COOLDOWN_S)
	L.tp(ctx, ROOM)
	task.wait(0.1)
	Carry.begin(p, "z1_t1", { fightZone = 7 })
	Carry.begin(p, "z1_t2", { fightZone = 7 })
	local hit2 = hitIn6()
	L.check(ctx, "c10 a stack of 2 with the pack, hit: both bosses on the ground (one pile), StampedeLostAt set", hit2 and L.carryState(ctx) == "dropped" and Carry.count(p) == 2 and typeof(p:GetAttribute("StampedeLostAt")) == "number")
	offClean("c11 after the stack hit")
	clearCarry()
	workspace:SetAttribute("HFB_CarryLimit", nil)
	-- 6 a fight start while dropped clears; death ends a running pack (last: the character changes)
	L.tp(ctx, ROOM)
	task.wait(0.1)
	Carry.begin(p, "z1_t1", { fightZone = 7 })
	L.check(ctx, "c12 started again", packOn())
	ctx.hum.Health = 0
	local ended = L.waitFor(function() return not Carry.stampede(p) end, 2)
	L.check(ctx, "c13 death: the carry and the pack end (Stampede nil, no Boosts part)", ended ~= nil and p:GetAttribute("Stampede") == nil and noPart())
	local nc = p.CharacterAdded:Wait()
	ctx.char = nc
	ctx.hrp = nc:WaitForChild("HumanoidRootPart")
	ctx.hum = nc:WaitForChild("Humanoid")
	task.wait(0.5)
end

clearCarry()
L.tp(ctx, YARD)
workspace:SetAttribute("HFB_Flag_ZONE7", nil)
workspace:SetAttribute("HFB_LogForce", nil)
workspace:SetAttribute("HFB_CarryLimit", nil)
if floor then floor:Destroy() end
task.wait(0.2)
L.check(ctx, "end: no pack, no Stampede / StampedeLostAt attribute left, no stand-in floor", not Carry.stampede(p) and p:GetAttribute("Stampede") == nil and workspace:FindFirstChild("_HZ7Floor") == nil)
p:SetAttribute("StampedeLostAt", nil)
L.finish(ctx)
