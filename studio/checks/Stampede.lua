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
--   e  REL75-STAMP-2: the zone phase now lasts to gate 1, so the carrier passes hazards 7..1 at 80. (1) The server's own hit rule swept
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
	-- 2 a new fight carry inside the room: the pack, in its ZONE phase (REL75: walk.max 80)
	local MAX = Config.Boosts.KEYS.walk.max
	local SB = Config.Boosts.STAMPEDE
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
	L.check(ctx, ("a4 REL75 zone phase: Config.Boosts.STAMPEDE.zoneWalkMax true, Carry.stampedeZone true; provider walk x1.25 + %s, carryShare +0.25; Carry.speed = walk.max %s, Humanoid.WalkSpeed %s, CarrySpeed attribute %s"):format(s(MAX), s(MAX), s(MAX), s(MAX)),
		SB.zoneWalkMax == true and Carry.stampedeZone(p) and bw and bw.mult == 1.25 and bw.add == MAX and bc and bc.add == 0.25 and Carry.speed(p) == MAX and ctx.hum.WalkSpeed == MAX and p:GetAttribute("CarrySpeed") == MAX,
		("speed %s hum %s attr %s"):format(s(Carry.speed(p)), s(ctx.hum.WalkSpeed), tostring(p:GetAttribute("CarrySpeed"))))
	local v2, pb2 = measure(ROOM)
	L.check(ctx, ("a5 measured zone-phase carry in the room: %s studs/s (80 +-3), not pulled back"):format(s(v2)), near(v2, MAX, 3) and pb2 == 0 and Carry.stampedeZone(p), ("pulled back %d"):format(pb2))
	-- the duck changes nothing in the zone phase (already at the cap)
	L.passesOff(ctx, { pass_fast_carry = "on" })
	task.wait(0.3)
	L.check(ctx, "a5b + Rocket Duck in the zone phase: still walk.max 80", Carry.speed(p) == MAX and ctx.hum.WalkSpeed == MAX, s(Carry.speed(p)))
	L.passesOff(ctx)
	task.wait(0.3)
	-- 3 REL75-STAMP-2: a real walk out through gate 7 keeps the zone phase (80); the phase ends only behind gate 1, in the hub
	local G1 = CZ.gateZ(1)
	local function zoneEnds()
		local k, last = 0, nil
		for _, e in ipairs(Carry.stats.log) do if e.kind == "stampedeZoneEnd" and e.userId == p.UserId then k += 1; last = e end end
		return k, last
	end
	local flips0 = zoneEnds()
	L.tp(ctx, at(LX, GATE + R.ROOM_START + 4))
	task.wait(0.4)
	local pb0 = Carry.stats.pulledBack
	workspace:SetAttribute("HFB_LogForce", "clear") -- no hazard on these walks (phase e walks the real hazards at 80)
	ctx.hum:MoveTo(at(LX, GATE - 60))
	local t0 = os.clock()
	local crossed7 = false
	while os.clock() - t0 < 4 do
		RunService.Heartbeat:Wait()
		if ctx.hrp.Position.Z < GATE - 20 then crossed7 = true break end
	end
	task.wait(0.3)
	ctx.hum:MoveTo(ctx.hrp.Position)
	L.check(ctx, "a6 STAMP-2: the walk out through gate 7 into zone 6 keeps the zone phase: still 80, no flip, never pulled back",
		crossed7 and Carry.stampedeZone(p) and Carry.speed(p) == MAX and ctx.hum.WalkSpeed == MAX and zoneEnds() == flips0 and Carry.stats.pulledBack == pb0,
		("crossed %s speed %s flips %d pulled %d"):format(tostring(crossed7), s(Carry.speed(p)), zoneEnds() - flips0, Carry.stats.pulledBack - pb0))
	-- the walk into the hub through gate 1 (zone 1's room -> the hub): the phase ends ONCE there, to 45
	L.tp(ctx, at(LX, G1 + 40))
	task.wait(0.4)
	pb0 = Carry.stats.pulledBack
	ctx.hum:MoveTo(at(LX, G1 - 45))
	local crossedAt, flipAt = nil, nil
	t0 = os.clock()
	while os.clock() - t0 < 4 do
		RunService.Heartbeat:Wait()
		if not crossedAt and ctx.hrp.Position.Z < G1 then crossedAt = os.clock() end
		if not flipAt and not Carry.stampedeZone(p) then flipAt = os.clock() end
		if crossedAt and flipAt and os.clock() - crossedAt > 1.6 then break end
	end
	ctx.hum:MoveTo(ctx.hrp.Position)
	local flips, zEnd = zoneEnds()
	L.note(ctx, ("gate 1 walk: flip %s s after the root crossed (server), flip log %s"):format(tostring(crossedAt and flipAt and (flipAt - crossedAt)), zEnd and ("from %s to %s at Z %s"):format(s(zEnd.from), s(zEnd.to), s(zEnd.z)) or "none"))
	L.check(ctx, "a7 the walk into the hub through gate 1: the zone phase ended once, at a server Z below gateZ(1), from 80 to 45; the pack stays on; Carry.speed / WalkSpeed / CarrySpeed 45; never pulled back (movement check grace)",
		crossedAt ~= nil and flipAt ~= nil and flips - flips0 == 1 and zEnd and zEnd.z < G1 and zEnd.from == MAX and zEnd.to == 45 and packOn() and not Carry.stampedeZone(p)
			and Carry.speed(p) == 45 and ctx.hum.WalkSpeed == 45 and p:GetAttribute("CarrySpeed") == 45 and Carry.stats.pulledBack == pb0,
		("flips %d speed %s hum %s attr %s pulled %d"):format(flips - flips0, s(Carry.speed(p)), s(ctx.hum.WalkSpeed), tostring(p:GetAttribute("CarrySpeed")), Carry.stats.pulledBack - pb0))
	-- 4 measured after the drop, walking back out of the hub into zone 1 (+Z): still 45, the max does not come back
	local v3, pb3 = measure(at(LX, G1 - 40), 1)
	L.check(ctx, ("a8 measured after gate 1 (the walk crosses back into zone 1): %s studs/s (45 +-2), not pulled back; still no zone phase"):format(s(v3)),
		near(v3, 45, 2) and pb3 == 0 and not Carry.stampedeZone(p) and Carry.speed(p) == 45 and ctx.hrp.Position.Z > G1, ("pulled back %d, Z %s"):format(pb3, s(ctx.hrp.Position.Z)))
	local flips2 = zoneEnds()
	L.check(ctx, "a9 the phase flipped exactly once in this carry (no second flip, no return of the max)", flips2 - flips0 == 1, flips2 - flips0)
	-- 5 the upgraded player without the duck (Run Speed 13 = walk 60, Carry Speed 6 = share 1.0): 60 -> 75 after gate 1 (economy E6)
	Boosts.register("_check_up", function(pl) if pl == p then return { walk = { add = 60 - Config.Carry.WALK }, carryShare = { add = 0.25 } } end return nil end)
	Boosts.refresh(p)
	Carry.refreshSpeed(p)
	local wo = Boosts.valuesWithout(p, "stampede")
	L.check(ctx, "a10 upgraded (walk 60, share 1.0), no duck, after gate 1: 60 without the pack, 75 with it (m7.5-economy E6)", near(wo.walk * wo.carryShare, 60, 1e-6) and near(Carry.speed(p), 75, 1e-6), ("%s -> %s"):format(s(wo.walk * wo.carryShare), s(Carry.speed(p))))
	Boosts.unregister("_check_up")
	Boosts.refresh(p)
	Carry.refreshSpeed(p)
	-- 6 with Rocket Duck (pet_zoom = the Fast Carry pass), after gate 1 (measured in zone 6: the phase is spent)
	L.passesOff(ctx, { pass_fast_carry = "on" })
	task.wait(0.3)
	L.check(ctx, "a11 + Rocket Duck after gate 1: Carry.speed 56.25 (walk 45 x 1.25, carryShare clamped 1)", near(Carry.speed(p), 56.25, 1e-6) and near(ctx.hum.WalkSpeed, 56.25, 1e-6), s(Carry.speed(p)))
	local v4, pb4 = measure(at(LX, GATE - 60), 1)
	L.check(ctx, ("a12 measured Stampede + Rocket Duck after gate 1: %s studs/s (56.25 +-2.5), not pulled back"):format(s(v4)), near(v4, 56.25, 2.5) and pb4 == 0, ("pulled back %d"):format(pb4))
	-- 7 the highest run speed (walk 60: Run Speed level 13) + duck + pack = 93.75 -> 80
	Boosts.register("_check_run60", function(pl) if pl == p then return { walk = { add = 60 - Config.Carry.WALK } } end return nil end)
	Boosts.refresh(p)
	Carry.refreshSpeed(p)
	task.wait(0.3)
	local without = Boosts.valuesWithout(p, "stampede")
	L.check(ctx, "a13 highest case after gate 1: without the pack 75 (walk 60 x duck 1.25, share 1); with it 93.75 cut to walk.max 80; Carry.speed 80, WalkSpeed 80",
		near(without.walk * without.carryShare, 75, 1e-6) and Carry.speed(p) == 80 and ctx.hum.WalkSpeed == 80, ("without %s, with %s"):format(s(without.walk * without.carryShare), s(Carry.speed(p))))
	local v5, pb5 = measure(at(LX, GATE - 80), 1)
	L.check(ctx, ("a14 measured at the clamp: %s studs/s (80 +-3), the movement check (step / window at 80) never pulls back"):format(s(v5)), near(v5, 80, 3) and pb5 == 0, ("pulled back %d"):format(pb5))
	L.check(ctx, "a15 Hazards.toleranceFor(Carry.speed) at 80 = 1.5 x 80 / 18 (the cap); hazard 7 still caps it at STOMP.tol_max 3", near(Config.Hazards.toleranceFor(Carry.speed(p)), 1.5 * 80 / 18, 1e-9) and Config.Hazards.STOMP.tol_max == 3)
	Boosts.unregister("_check_run60")
	L.passesOff(ctx)
	Boosts.refresh(p)
	clearCarry()
	offClean("a16 carry ended (lose)")
	-- 8 zoneWalkMax = false: the old Stampede (45 in the room), one value
	SB.zoneWalkMax = false
	L.tp(ctx, ROOM)
	task.wait(0.1)
	Carry.begin(p, "z1_t1", { fightZone = 7 })
	task.wait(0.1)
	L.check(ctx, "a17 Config.Boosts.STAMPEDE.zoneWalkMax = false (runtime override): a pack in the room is 45 at once, no zone phase (the M7.5 Stampede)", packOn() and not Carry.stampedeZone(p) and Carry.speed(p) == 45, s(Carry.speed(p)))
	clearCarry()
	SB.zoneWalkMax = true
	-- 9 forged attributes change nothing (the server never reads them)
	p:SetAttribute("Stampede", true)
	p:SetAttribute("Boost_walk", 80)
	L.tp(ctx, THROAT)
	task.wait(0.1)
	Carry.begin(p, "z1_t1", { fightZone = 7 })
	L.check(ctx, "a18 forged Player attributes (Stampede true, Boost_walk 80) outside the room: Carry.stampede false, Carry.speed 27",
		Carry.stampede(p) == false and Carry.speed(p) == Config.Carry.CARRY, s(Carry.speed(p)))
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
	local tol = math.min(Config.Hazards.toleranceFor(80), S.tol_max)
	local bandAcross = S.print_across - 2 * math.max(0, tol - HR)
	local bandAlong = S.print_along - 2 * math.max(0, tol - HR)
	L.note(ctx, ("hit area of a down print at 80: tol %s, body radius %s -> %s across x %s along = %s sq studs; dwell at 80 along the lane %s s"):format(s(tol), s(HR), s(bandAcross), s(bandAlong), s(bandAcross * bandAlong), s(bandAlong / 80)))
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
		if not (Carry.stampedeZone(p) and Carry.speed(p) == 80) then return { ok = false, why = "no zone phase" } end
		-- start so that the arrival at print 2's centre falls on targetPhase (start-up about 0.1 s, travel at 80)
		local dist = startPos.Z - P2Z
		local travel = dist / 80 + 0.12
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
	L.check(ctx, ("d1 at 80 (zone phase) Big Stomp still hits: %d of %d passes timed into print 2's down window were stomped (pack lost)"):format(downHits, downTries), downTries == 3 and downHits >= 1, table.concat(rows, " || "))
	L.check(ctx, ("d2 a pass timed for the lifted foot is never hit (%d hits of 2): the stomp is avoidable at 80"):format(liftedHits), liftedHits == 0)
	L.check(ctx, ("d3 the hit area at 80 is not empty: %s x %s studs (tol %s); min server samples inside it on a stomped pass %s"):format(s(bandAcross), s(bandAlong), s(tol), tostring(minBand)), bandAcross > 0 and bandAlong > 0)
	clearCarry()
elseif ctx.phase == "e" then
	local MAX = Config.Boosts.KEYS.walk.max
	local G1 = CZ.gateZ(1)
	local SHz = L.SH
	local H = Config.Hazards
	-- (1) the sweep
	local rows = {}
	for id = 1, Z7 do
		local tr = Hazards.track(id)
		if not tr then
			table.insert(rows, ("hazard %d: no track (not registered)"):format(id))
		else
			local reach = SHz.reach(id)
			local y = tr.home.Position.Y + L.rootY(ctx)
			local half = (tr.laneWidth or 36) / 2
			local res = {}
			for _, sp in ipairs({ 27, 45, 80 }) do
				local tol = H.toleranceFor(sp)
				if id == 7 then tol = math.min(tol, H.STOMP.tol_max) end
				local cells, worst, n = 0, 0, 0
				for ti = 0, 119 do
					local t = ti * 0.1
					for l = -reach, reach, 1 do
						local blocked, tot = 0, 0
						for a = -half + 1.25, half - 1.25, 1.5 do
							local pos = tr.home.Position + tr.across * a + tr.along * l
							pos = Vector3.new(pos.X, y, pos.Z)
							tot += 1
							if SHz.hitsId(id, tr, pos, t, tol) then blocked += 1; cells += 1 end
						end
						if tot > 0 then worst = math.max(worst, blocked / tot) end
					end
					n += 1
					if n % 20 == 0 then RunService.Heartbeat:Wait() end
				end
				res[sp] = { cells = cells, worst = worst, tol = tol }
			end
			table.insert(rows, ("hazard %d: hit cells at 27 / 45 / 80 = %d / %d / %d (tol %s / %s / %s); most of the width blocked at one instant at 80: %d%%"):format(
				id, res[27].cells, res[45].cells, res[80].cells, s(res[27].tol), s(res[45].tol), s(res[80].tol), math.floor(res[80].worst * 100 + 0.5)))
			L.note(ctx, rows[#rows])
		end
	end
	-- (2) the speed walk, hazards off
	local function bigWalk(label)
		clearCarry()
		task.wait(H.HIT_COOLDOWN_S + 0.1)
		L.tp(ctx, at(LX, GATE + R.ROOM_START + 10))
		task.wait(0.3)
		Carry.begin(p, "z1_t1", { fightZone = 7 })
		task.wait(0.1)
		local ok0 = Carry.stampedeZone(p) and Carry.speed(p) == MAX
		local h0 = #Hazards.stats.hits
		local pb0 = Carry.stats.pulledBack
		local goal = at(LX, G1 - 50)
		local samples = {}
		local t0 = os.clock()
		local lastIssue = -10
		while os.clock() - t0 < 30 do
			if os.clock() - lastIssue > 2 then ctx.hum:MoveTo(goal); lastIssue = os.clock() end
			RunService.Heartbeat:Wait()
			local lv = ctx.hrp.AssemblyLinearVelocity
			table.insert(samples, { z = ctx.hrp.Position.Z, v = Vector3.new(lv.X, 0, lv.Z).Magnitude, zone = Carry.stampedeZone(p), sp = Carry.speed(p) })
			if not Carry.stampede(p) or ctx.hrp.Position.Z < G1 - 45 then break end
		end
		ctx.hum:MoveTo(ctx.hrp.Position)
		local function med(z0, z1)
			local vs = {}
			for _, e in ipairs(samples) do if e.z >= z0 and e.z <= z1 then table.insert(vs, e.v) end end
			table.sort(vs)
			return vs[math.max(1, math.ceil(#vs / 2))] or -1, #vs
		end
		local hits = {}
		for i = h0 + 1, #Hazards.stats.hits do local h = Hazards.stats.hits[i]; hits[h.hazardId] = (hits[h.hazardId] or 0) + 1 end
		return { ok0 = ok0, med = med, hits = hits, pulled = Carry.stats.pulledBack - pb0, endZ = ctx.hrp.Position.Z, took = os.clock() - t0, pack = Carry.stampede(p) }
	end
	workspace:SetAttribute("HFB_LogForce", "clear")
	local w = bigWalk("clear")
	local vRoom, nRoom = w.med(GATE + R.ROOM_START - 5, GATE + R.ROOM_START + 8)
	local vMid, nMid = w.med(CZ.gateZ(3) + 60, CZ.gateZ(3) + 140)
	local vPre, nPre = w.med(G1 + 3, G1 + 40)
	local vPost, nPost = w.med(G1 - 45, G1 - 12)
	L.note(ctx, ("speed walk zone 7 room -> hub (%.1f s, end Z %s, pulled back %d): room %s (%d samples), mid zone 3 %s (%d), just before gate 1 %s (%d), after gate 1 %s (%d)"):format(
		w.took, s(w.endZ), w.pulled, s(vRoom), nRoom, s(vMid), nMid, s(vPre), nPre, s(vPost), nPost))
	L.check(ctx, ("e1 one real walk from zone 7's room to the hub: 80 in the room (%s), 80 mid zone 3 (%s), 80 just before gate 1 (%s), 45 after it (%s); never pulled back"):format(s(vRoom), s(vMid), s(vPre), s(vPost)),
		w.ok0 and w.endZ < G1 and near(vRoom, MAX, 3) and near(vMid, MAX, 3) and near(vPre, MAX, 3) and near(vPost, 45, 2) and w.pulled == 0)
	-- (3) the same walk with the real hazards on
	workspace:SetAttribute("HFB_LogForce", nil)
	local runs = {}
	for k = 1, 2 do
		local wr = bigWalk("real")
		local parts = {}
		for id = 1, Z7 do if wr.hits[id] then table.insert(parts, ("h%d x%d"):format(id, wr.hits[id])) end end
		table.insert(runs, ("run %d: %s, end Z %s, pack %s"):format(k, #parts > 0 and table.concat(parts, " ") or "no hit", s(wr.endZ), tostring(wr.pack)))
	end
	workspace:SetAttribute("HFB_LogForce", "clear")
	L.note(ctx, "blind walks down the lane centre at 80 with the real hazards: " .. table.concat(runs, " | "))
	L.check(ctx, "e2 the sweep and the blind walks ran (INFO above; a hazard that cannot hit at 80 is REPORTED, not fixed)", #rows == Z7 and #runs == 2)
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
	L.check(ctx, "b4 placing the top of 2: one still on the head, the pack stays (it ends at the stack's last take), still in its zone phase (REL75: 80 in the room)", packOn() and Carry.count(p) == 1 and Carry.stampedeZone(p) and Carry.speed(p) == Config.Boosts.KEYS.walk.max)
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
