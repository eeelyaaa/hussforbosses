if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5 G1 (scripter-g1, 2026-11-28): the end-to-end player on the M5 world WITH the fight-back on, by the REAL client
-- (TestClient AutoRelease 'react' = an honest player who lets go 0.3 s after seeing the wind-up; 'over' = holds through).
-- PLAY MODE on the gate's stand-in profile (GateRun / GateAuto; it wipes the STAND-IN record, never the manager's), one call:
--   require(game.ServerStorage.TmpChecks.E2EM5)({ fightAttack = true })
-- M1 join wiped -> M2 bag huss -> M3 upgrade (Upgrades.Buy) -> M4 walk over gate 1 into zone 1 (Zones.Entered, first card) ->
-- M5 the Bag Brute (z1_anchor2, z1_t0): wind-up -> counter -> win -> M6 carried home past the log -> M7 placed -> M8 income ->
-- M9 the Chomp Frog: held through a strike (a heart lost, why 'hit'), then won -> M10 a rolling roamer won = captured, leaves,
-- a new roll 6 s later at least 20 studs from the player; the Bag Brute is gone for this player and back after 10 s ->
-- M11 a pet (pet_power) -> M12 a Titan forced in zone 1 (far half) -> M13 Leave + Rejoin: everything saved.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
ARGS.fightAttack = true
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Punch, Fight, Carry, Session, Zones, Base, Income, Net, Roam = L.Config, L.Punch, L.Fight, L.Carry, L.Session, L.Zones, L.Base, L.Income, L.Net, L.Roam
local SSS = game:GetService("ServerScriptService")
local Boosts = require(SSS.Systems.Boosts)
local Events = require(SSS.Systems.Events)
local s = L.s
local ctx = L.begin("E2EM5", ARGS)
local p = ctx.p
local hrp = ctx.hrp
L.rootY(ctx)
L.hook(ctx, "FightAttack", true)
local plot = workspace.Plots.Plot1
local function prof() return Session.get(p) end
local function hum() return p.Character and p.Character:FindFirstChildOfClass("Humanoid") end
local function near(a, b, tol) return typeof(a) == "number" and typeof(b) == "number" and math.abs(a - b) <= (tol or 1e-6) end
local F = Config.Fight
local BAG, FROG = "z1_anchor2", "z1_anchor"

local function stepTo(to, speed, maxS, stopFn)
	local t0, last = os.clock(), os.clock()
	while os.clock() - t0 < maxS do
		if stopFn and stopFn() then return true end
		local dt = os.clock() - last
		last = os.clock()
		local go = Vector3.new(to.X - hrp.Position.X, 0, to.Z - hrp.Position.Z)
		if go.Magnitude < 0.5 then return true end
		local len = math.min(go.Magnitude, speed * dt)
		ctx.char:PivotTo(CFrame.new(Vector3.new(hrp.Position.X, to.Y, hrp.Position.Z) + go.Unit * len))
		task.wait()
	end
	return false
end
local function release(mode)
	local log0 = #Punch.stats.log
	L.hook(ctx, "AutoRelease", mode)
	local b = L.waitFor(function() for _, x in ipairs(L.burstsSince(ctx, log0, "bag")) do return x end end, 6)
	workspace:SetAttribute("HFB_AutoRelease", nil)
	task.wait(1.2)
	return b
end
local function setPower(v) ctx.expect = "hook"; L.hook(ctx, "SetPower", v); L.waitFor(function() return L.power(ctx) == v end, 2); ctx.expect = nil end
local function fightLog(fid, kind, state)
	local out = {}
	for _, e in ipairs(Fight.stats.log) do
		if e.fightId == fid and e.kind == kind and (state == nil or e.state == state or e.why == state) then table.insert(out, e) end
	end
	return out
end
local function startOn(id, timeout)
	local flog0 = #Fight.stats.log
	local started
	local t = os.clock()
	while not started and os.clock() - t < (timeout or 8) do
		if Roam.get(id) then L.tp(ctx, L.nearBoss(ctx, id)) end
		started = L.waitFor(function()
			for i = flog0 + 1, #Fight.stats.log do local e = Fight.stats.log[i]; if e.kind == "started" then return e end end
		end, 0.7)
	end
	return Fight.get(p), flog0
end
local function result(f, flog0, timeout)
	return L.waitFor(function()
		for i = flog0 + 1, #Fight.stats.log do local e = Fight.stats.log[i]; if f and e.fightId == f.fightId and (e.kind == "win" or e.kind == "loss" or e.kind == "run") then return e end end
	end, timeout or 20)
end
local function carryHome(label)
	local c = Carry.get(p)
	if not c then L.check(ctx, label .. ": carrying", false, "not carrying") return false end
	local track = L.Hazards.track(1)
	local hits0, pb0 = #L.Hazards.stats.hits, Carry.stats.pulledBack
	L.hook(ctx, "LogForce", "clear")
	local speed = Carry.speed(p) * 0.92
	local y = hrp.Position.Y
	local crossed = false
	if track then
		local home = track.home.Position
		local along = track.along
		stepTo(Vector3.new(home.X, y, home.Z) - along * 20, speed, 25)
		crossed = stepTo(Vector3.new(home.X, y, home.Z) + along * 20, speed, 8)
	end
	local spot = plot.Spot_1
	local arrived = stepTo(spot.Position + Vector3.new(0, spot.Size.Y / 2 + L.rootY(ctx), 0), speed, 30)
	workspace:SetAttribute("HFB_LogForce", nil)
	return L.check(ctx, label .. ": carried home past the zone 1 log at carry speed (crossed its band, never hit, never pulled back)", crossed and arrived and #L.Hazards.stats.hits == hits0 and Carry.stats.pulledBack == pb0 and L.carryState(ctx) == "carrying",
		("crossed %s arrived %s hits %d pulled %d"):format(tostring(crossed), tostring(arrived), #L.Hazards.stats.hits - hits0, Carry.stats.pulledBack - pb0))
end

-- M1 join, a fresh stand-in profile
ctx.expect = "hook"
L.hook(ctx, "Wipe", true)
L.waitFor(function() return L.power(ctx) == 0 and workspace:GetAttribute("HFB_Wipe") == nil end, 3)
L.passesOff(ctx)
Boosts.refresh(p)
ctx.expect = nil
L.hook(ctx, "PadFastBack", nil)
L.check(ctx, "M1 join: a fresh stand-in profile, live, Plot1, Power 0, zonesSeen empty", Session.state(p) == "live" and plot:GetAttribute("OwnerUserId") == p.UserId and L.power(ctx) == 0 and #(prof().zonesSeen or {}) == 0,
	("%s seen %d store %s"):format(tostring(Session.state(p)), #(prof().zonesSeen or {}), tostring(Config.Data.STORE_BASE)))

-- M2 bag huss
L.tp(ctx, L.onPart(ctx, plot.BagPad))
task.wait(0.6)
local bt, bn, bp = release("tap"), release("near"), release("perfect")
local g = function(b) return b and b.beats[1].grade or "-" end
L.check(ctx, "M2 bag huss by the real client: one / two / three; Power 13", g(bt) == "one" and g(bn) == "two" and g(bp) == "three" and L.power(ctx) == 13, ("%s/%s/%s power %s"):format(g(bt), g(bn), g(bp), s(L.power(ctx))))

-- M3 an upgrade through Upgrades.Buy (the client probe sends what the screen's button sends)
ctx.expect = "hook"
L.hook(ctx, "SetCash", 1000)
task.wait(0.3)
ctx.expect = nil
local c0 = prof().cash
workspace:SetAttribute("HFB_CheckProbe", nil)
task.wait(0.05)
L.hook(ctx, "CheckProbe", "buy:walk:1")
local okBuy = L.waitFor(function() return prof().upgrades.walk == 2 end, 4)
workspace:SetAttribute("HFB_CheckProbe", nil)
L.check(ctx, "M3 Run Speed bought from the client: level 2, $300, WalkSpeed WALK + ADD[2] (38.25 since LVL-1)", okBuy and prof().cash == c0 - 300 and L.waitFor(function() return hum() and near(hum().WalkSpeed, Config.Carry.WALK + Config.Training.TRACKS.walk.ADD[2]) end, 2) == true, ("cash %s"):format(s(prof().cash)))

-- M4 walk over gate 1 into zone 1 (the M5 gate line: Config.Zones.gateZ(1)); the first-time card is sent once
local gz = Config.Zones.gateZ(1)
local y = L.onPart(ctx, plot.BagPad).Y
local e0 = #Zones.stats.entered
L.tp(ctx, Vector3.new(206, y, gz - 14))
task.wait(0.3)
stepTo(Vector3.new(206, y, gz + 24), 25.5, 4)
local ent = L.waitFor(function()
	for i = e0 + 1, #Zones.stats.entered do local e = Zones.stats.entered[i]; if e.userId == p.UserId and e.zone == 1 then return e end end
end, 2)
L.check(ctx, ("M4 walked over gate 1 (Z %s) into zone 1: Zones.Entered zone 1, first = true, odds in the payload; zonesSeen has 1"):format(s(gz)),
	ent ~= nil and ent.first == true and type(ent.payload) == "table" and ent.payload.odds ~= nil and table.find(prof().zonesSeen or {}, 1) ~= nil, ent and ("first %s"):format(tostring(ent.first)) or "no Entered")
local live = 0
for _, id in ipairs({ "z1_anchor", "z1_anchor2", "z1_roam1", "z1_roam2" }) do if Roam.get(id) then live += 1 end end
L.check(ctx, "M4 zone 1 has 4 bosses live (Chomp Frog, the Bag Brute, 2 rolling)", live == 4 and Roam.get(BAG) and Roam.get(BAG).creatureId == "z1_t0", live)

-- M5 the Bag Brute: wind-up -> counter -> win (the honest 'react' player: lets go 0.3 s after the wind-up shows)
setPower(30)
L.hook(ctx, "AutoRelease", "react")
local f, flog0 = startOn(BAG)
L.check(ctx, "M5 a fight on the Bag Brute (z1_anchor2, z1_t0, Power 10) started by the client's press; attack state on", f ~= nil and f.creatureId == "z1_t0" and f.attack ~= nil, f and (f.creatureId .. " " .. tostring(f.band)) or "no fight")
local won = f and result(f, flog0, 25)
workspace:SetAttribute("HFB_AutoRelease", nil)
local wu = f and #fightLog(f.fightId, "attack", "windup") or 0
local co = f and #fightLog(f.fightId, "attack", "countered") or 0
local hi = f and #fightLog(f.fightId, "attack", "hit") or 0
L.check(ctx, "M5 the Bag Brute winds up, the client's release counters it (Fight.Attack countered), and the fight is won", won ~= nil and won.kind == "win" and wu >= 1 and co >= 1,
	("result %s, windups %d, countered %d, hit %d"):format(won and won.kind or "-", wu, co, hi))
local cb = L.waitFor(function() local x = Carry.get(p); return x and x.state == "carrying" and x end, 3)
L.check(ctx, "M5 carrying z1_t0 after the win", cb ~= nil and cb.creatureId == "z1_t0", cb and cb.creatureId)
L.check(ctx, "M10a the Bag Brute is gone for this player (captured, it leaves; back RESPAWN_S later, REL-BOSS-3)", Roam.isBeaten(p, BAG) == true)
local bagBeatenAt = os.clock()
-- GATE-REBASE (2026-12-02): REL-BOSS-1/-3 made an anchor follow the roll rule: a captured Bag Brute leaves for everyone and is back
-- Config.Zones.M5.RESPAWN_S (3 s) later, not 10 s (ANCHOR_BACK_S no longer applies). M6 to M8 take about 8 s, so the row used to read the
-- elapsed time of the steps in between; a watcher now records when it first stands there again (present, not beaten for this player).
local bagBackAt
task.spawn(function()
	while bagBackAt == nil and os.clock() - bagBeatenAt < 30 do
		if Roam.get(BAG) ~= nil and not Roam.isBeaten(p, BAG) then bagBackAt = os.clock() - bagBeatenAt end
		game:GetService("RunService").Heartbeat:Wait()
	end
end)

-- M6 carried home past the log; M7 placed; M8 income
local placed
if cb and carryHome("M6") then
	L.tp(ctx, L.onPart(ctx, plot.Spot_1))
	task.wait(0.3)
	L.hook(ctx, "AutoInteract", true)
	placed = L.waitFor(function() return prof().spots[1] ~= nil end, 4)
	workspace:SetAttribute("HFB_AutoInteract", nil)
end
L.check(ctx, "M7 placed on spot 1 by the client: z1_t0", placed ~= nil and prof().spots[1] and prof().spots[1].creatureId == "z1_t0")
if placed then
	L.tp(ctx, plot.Spot_1.Position + Vector3.new(0, 3, 12))
	L.hook(ctx, "ClockOffset", 40)
	local ES = Config.Income.EARN_SCALE -- REL75-CASH: z1_t0 earns $0.50 x ES a second
	local onPad = L.waitFor(function() local v = Income.onPad(prof().spots[1]); return v >= 19 * ES and v end, 2)
	workspace:SetAttribute("HFB_ClockOffset", nil)
	L.check(ctx, "M8 income: 40 s later the pad holds about $20 x EARN_SCALE (z1_t0 $0.50/s x ES)", onPad ~= nil and onPad <= 21 * ES, onPad)
end
local backT = L.waitFor(function() return bagBackAt ~= nil end, 3)
L.check(ctx, ("M10a the Bag Brute is back for this player %.1f s after the win (RESPAWN_S %s after it leaves, REL-BOSS-3; was 10 s)"):format(bagBackAt or -1, tostring(Config.Zones.M5.RESPAWN_S)),
	backT == true and bagBackAt >= Config.Zones.M5.RESPAWN_S - 0.4 and bagBackAt <= Config.Zones.M5.RESPAWN_S + 3, bagBackAt)

-- M9 the Chomp Frog: hold through a strike (heart lost, why 'hit'), then the honest player wins
setPower(30)
L.hook(ctx, "AutoRelease", "over")
local ff, fl0 = startOn(FROG)
local hitE = ff and L.waitFor(function() return fightLog(ff.fightId, "heart", "hit")[1] end, 8)
local hearts0 = ff and ff.hearts
L.check(ctx, "M9 the Chomp Frog: holding through its strike costs a heart (why 'hit'), the open hold cancelled", ff ~= nil and ff.creatureId == "z1_t1" and hitE ~= nil and #fightLog(ff.fightId, "attack", "hit") >= 1,
	ff and ("hearts %s, log %d"):format(s(ff.hearts), #fightLog(ff.fightId, "heart")) or "no fight")
L.hook(ctx, "AutoRelease", "react")
local wf = ff and result(ff, fl0, 30)
workspace:SetAttribute("HFB_AutoRelease", nil)
L.check(ctx, "M9 then the honest player wins (a Fair fight can end before the next wind-up)", wf ~= nil and wf.kind == "win", wf and ("%s, countered %d, hit %d"):format(wf.kind, #fightLog(ff.fightId, "attack", "countered"), #fightLog(ff.fightId, "attack", "hit")))
if Carry.get(p) then Carry.lose(p, "check") end
task.wait(0.3)

-- M10 a rolling roamer: captured by the win, leaves, a new roll 6 s later at least 20 studs from the player
setPower(1e6)
local rid
for _, id in ipairs({ "z1_roam1", "z1_roam2" }) do if Roam.get(id) and not Roam.get(id).captured then rid = id break end end
local roll0 = rid and Roam.get(rid).rollId
L.hook(ctx, "AutoRelease", "react")
local fr, fr0 = nil, nil
if rid then fr, fr0 = startOn(rid) end
local wr = fr and result(fr, fr0, 20)
workspace:SetAttribute("HFB_AutoRelease", nil)
L.check(ctx, "M10 a rolling roamer won", wr ~= nil and wr.kind == "win", rid)
if Carry.get(p) then Carry.lose(p, "check") end
local leftAt = rid and L.waitFor(function() return Roam.get(rid) == nil and os.clock() end, 6)
local backR = leftAt and L.waitFor(function() local r = Roam.get(rid); return r and r.rollId ~= roll0 and os.clock() end, 10)
local gap = (leftAt and backR) and (backR - leftAt) or -1
local pos = backR and Roam.positionAt(rid, Zones.now())
local away = pos and Vector3.new(pos.X - hrp.Position.X, 0, pos.Z - hrp.Position.Z).Magnitude or -1
L.check(ctx, ("M10 captured: it left after the fight, a new roll came %.1f s later (RESPAWN_S, REL-BOSS-3: 3), %.0f studs from the player (>= 20)"):format(gap, away),
	leftAt ~= nil and backR ~= nil and gap >= Config.Zones.M5.RESPAWN_S - 0.4 and gap <= Config.Zones.M5.RESPAWN_S + 1 and away >= 20)

-- M11 a pet
L.passesOff(ctx, { pass_2x_power = "on" })
Boosts.refresh(p)
task.wait(0.2)
L.check(ctx, "M11 pet_power forced owned: Boosts power 2", near(Boosts.get(p, "power"), 2), s(Boosts.get(p, "power")))

-- M12 a Titan forced in zone 1: in the room's far half
ctx.expect = "hook"
L.hook(ctx, "EventTimes", "titanSoon=1,titanLife=120,titanLeaving=5")
L.hook(ctx, "EventStart", "titan,zone=1,now=1")
local t = L.waitFor(function() return Events.titan() end, 5)
ctx.expect = nil
local tp = t and Roam.positionAt(t.roamerId, Zones.now())
local along = tp and (tp.Z - Config.Zones.gateZ(1)) or -1
L.check(ctx, ("M12 a Titan up in zone 1, spawned in the far half (along %.0f; 110..190)"):format(along), t ~= nil and t.zone == 1 and along >= 105 and along <= 200, t and t.creatureId)
workspace:SetAttribute("HFB_EventTimes", nil)

-- M13 Leave + Rejoin: everything saved
local want = { power = L.power(ctx), cash = prof().cash, walk = prof().upgrades.walk, spot1 = prof().spots[1] and prof().spots[1].uid, seen = table.concat(prof().zonesSeen or {}, ",") }
L.TestHooks.reports.leave = nil
L.hook(ctx, "Leave", true)
local lv = L.waitFor(function() local x = L.TestHooks.reports.leave; return x and x.userId == p.UserId and x end, 15)
L.check(ctx, "M13 Leave: the final save is written", lv ~= nil and lv.status == "saved", lv and lv.status)
L.hook(ctx, "Rejoin", true)
L.waitFor(function() return Session.state(p) == "live" and Session.get(p) ~= nil end, 20)
task.wait(0.6)
local q = prof()
local got = q and { power = q.power, cash = q.cash, walk = q.upgrades.walk, spot1 = q.spots[1] and q.spots[1].uid, seen = table.concat(q.zonesSeen or {}, ",") }
L.check(ctx, "M13 Rejoin: power, cash, Run Speed, the Bag Brute on spot 1 and zonesSeen came back", got ~= nil and got.power == want.power and got.cash == want.cash and got.walk == want.walk and got.spot1 == want.spot1 and got.seen == want.seen,
	got and ("power %s/%s cash %s/%s walk %s/%s spot1 %s/%s seen %s/%s"):format(s(got.power), s(want.power), s(got.cash), s(want.cash), s(got.walk), s(want.walk), tostring(got.spot1), tostring(want.spot1), got.seen, want.seen) or "no profile")
L.check(ctx, "M13 after the rejoin: the store is still the gate's stand-in (the manager's record untouched)", tostring(Config.Data.STORE_BASE) == "GateStandIn", tostring(Config.Data.STORE_BASE))
pcall(function() Events.stopAll() end)
for _, k in ipairs({ "EventStart", "AutoRelease", "PassOwned", "PadFastBack" }) do workspace:SetAttribute("HFB_" .. k, nil) end
L.finish(ctx)
