if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Stampede (M75-HZ, scripter B, 2026-12-02; m7.5-contract.md 3.2; m7-numbers 2.2; evidence team/verification/m75-hazard-stampede.md).
-- PLAY MODE on the stand-in profile, installed by checks/StompInstall.lua as ServerStorage.TmpChecks.Stampede; one fresh session per phase:
--   require(game.ServerStorage.TmpChecks.StandIn)(); require(game.ServerStorage.TmpChecks.Stampede)({ phase = "a" })
--   a  SPEEDS, measured from real positions over a Humanoid:MoveTo walk (studs per second, not a config read): a fight carry started
--      in the throat (outside the room) 27 and no pack; a new fight carry inside zone 7's room 45 with the pack; + Rocket Duck (Fast
--      Carry) 56.25; + the highest run speed (walk 60, a check provider) 93.75 clamped to 80; never pulled back by the movement check;
--      toleranceFor at 80; forged Player attributes (Stampede, Boost_walk) change nothing on the server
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
local function measure(from)
	L.tp(ctx, from)
	task.wait(0.4)
	local pb0 = Carry.stats.pulledBack
	local start = ctx.hrp.Position
	local goal = start + Vector3.new(0, 0, 150)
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
	-- 2 a new fight carry inside the room: the pack, 45
	L.tp(ctx, ROOM)
	task.wait(0.2)
	Carry.begin(p, "z1_t1", { fightZone = 7 })
	task.wait(0.1)
	local bw, bc = Boosts.breakdown(p, "walk").stampede, Boosts.breakdown(p, "carryShare").stampede
	-- M75-SEC L1: a win in ANOTHER zone carried while standing in the room never starts the pack (the server's fight zone, not the position)
	clearCarry()
	Carry.begin(p, "z1_t1", { fightZone = 6 })
	task.wait(0.1)
	L.check(ctx, "a2b M75-SEC L1: a zone 6 win carried inside zone 7's room: no pack (fightZone 6), and none with no fight zone at all",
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
	L.check(ctx, "a4 provider 'stampede' = walk x1.25, carryShare +0.25 (Config.Boosts.STAMPEDE); Carry.speed 45, Humanoid.WalkSpeed 45, CarrySpeed attribute 45",
		bw and bw.mult == 1.25 and bc and bc.add == 0.25 and Carry.speed(p) == 45 and ctx.hum.WalkSpeed == 45 and p:GetAttribute("CarrySpeed") == 45,
		("speed %s hum %s attr %s"):format(s(Carry.speed(p)), s(ctx.hum.WalkSpeed), tostring(p:GetAttribute("CarrySpeed"))))
	local v2, pb2 = measure(ROOM)
	L.check(ctx, ("a5 measured Stampede carry: %s studs/s (45 +-2), not pulled back"):format(s(v2)), near(v2, 45, 2) and pb2 == 0, ("pulled back %d"):format(pb2))
	-- 2b the upgraded player without the duck (Run Speed 13 = walk 60, Carry Speed 6 = share 1.0): 60 -> 75 (economy E6)
	Boosts.register("_check_up", function(pl) if pl == p then return { walk = { add = 60 - Config.Carry.WALK }, carryShare = { add = 0.25 } } end return nil end)
	Boosts.refresh(p)
	Carry.refreshSpeed(p)
	local wo = Boosts.valuesWithout(p, "stampede")
	L.check(ctx, "a5b upgraded (walk 60, share 1.0), no duck: 60 without the pack, 75 with it (m7.5-economy E6)", near(wo.walk * wo.carryShare, 60, 1e-6) and near(Carry.speed(p), 75, 1e-6), ("%s -> %s"):format(s(wo.walk * wo.carryShare), s(Carry.speed(p))))
	Boosts.unregister("_check_up")
	Boosts.refresh(p)
	Carry.refreshSpeed(p)
	-- 3 with Rocket Duck (pet_zoom = the Fast Carry pass)
	L.passesOff(ctx, { pass_fast_carry = "on" })
	task.wait(0.3)
	L.check(ctx, "a6 + Rocket Duck: Carry.speed 56.25 (walk 45 x 1.25, carryShare clamped 1)", near(Carry.speed(p), 56.25, 1e-6) and near(ctx.hum.WalkSpeed, 56.25, 1e-6), s(Carry.speed(p)))
	local v3, pb3 = measure(ROOM)
	L.check(ctx, ("a7 measured Stampede + Rocket Duck: %s studs/s (56.25 +-2.5), not pulled back"):format(s(v3)), near(v3, 56.25, 2.5) and pb3 == 0, ("pulled back %d"):format(pb3))
	-- 4 the highest run speed (walk 60: Run Speed level 13) + duck + pack = 93.75 -> 80
	Boosts.register("_check_run60", function(pl) if pl == p then return { walk = { add = 60 - Config.Carry.WALK } } end return nil end)
	Boosts.refresh(p)
	Carry.refreshSpeed(p)
	task.wait(0.3)
	local without = Boosts.valuesWithout(p, "stampede")
	L.check(ctx, "a8 highest case: without the pack 75 (walk 60 x duck 1.25, share 1); with it 93.75 cut to walk.max 80; Carry.speed 80, WalkSpeed 80",
		near(without.walk * without.carryShare, 75, 1e-6) and Carry.speed(p) == 80 and ctx.hum.WalkSpeed == 80, ("without %s, with %s"):format(s(without.walk * without.carryShare), s(Carry.speed(p))))
	local v4, pb4 = measure(ROOM)
	L.check(ctx, ("a9 measured at the clamp: %s studs/s (80 +-3), the movement check (step / window at 80) never pulls back"):format(s(v4)), near(v4, 80, 3) and pb4 == 0, ("pulled back %d"):format(pb4))
	L.check(ctx, "a10 Hazards.toleranceFor(Carry.speed) at 80 = 1.5 x 80 / 18 (the cap; 93.75 would read the same)", near(Config.Hazards.toleranceFor(Carry.speed(p)), 1.5 * 80 / 18, 1e-9))
	Boosts.unregister("_check_run60")
	L.passesOff(ctx)
	Boosts.refresh(p)
	clearCarry()
	offClean("a11 carry ended (lose)")
	-- 5 forged attributes change nothing (the server never reads them)
	p:SetAttribute("Stampede", true)
	p:SetAttribute("Boost_walk", 80)
	L.tp(ctx, THROAT)
	task.wait(0.1)
	Carry.begin(p, "z1_t1", { fightZone = 7 })
	L.check(ctx, "a12 forged Player attributes (Stampede true, Boost_walk 80) outside the room: Carry.stampede false, Carry.speed 27",
		Carry.stampede(p) == false and Carry.speed(p) == Config.Carry.CARRY, s(Carry.speed(p)))
	clearCarry()
	p:SetAttribute("Stampede", nil)
	Boosts.refresh(p)

elseif ctx.phase == "b" then
	clearCarry()
	-- 1 ZONE7 off: never, and nothing written
	L.hook(ctx, "Flag_ZONE7", "off")
	task.wait(0.3)
	L.tp(ctx, ROOM)
	task.wait(0.1)
	Carry.begin(p, "z1_t1", { fightZone = 7 })
	task.wait(0.1)
	L.check(ctx, "b1 ZONE7 off: a new fight carry in zone 7's room has no pack, speed 27, no Stampede / StampedeLostAt attribute, no 'stampede' part",
		not Carry.stampede(p) and p:GetAttribute("Stampede") == nil and p:GetAttribute("StampedeLostAt") == nil and noPart() and Carry.speed(p) == Config.Carry.CARRY, s(Carry.speed(p)))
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
	L.check(ctx, "b4 placing the top of 2: one still on the head, the pack stays (it ends at the stack's last take)", packOn() and Carry.count(p) == 1 and Carry.speed(p) == 45)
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
