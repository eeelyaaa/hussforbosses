if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5 G5 (scripter-g5, 2026-11-29): the M5 gate's end-to-end items that E2EM5 / E2EG3 / TutorialLive do not cover, on the gate's
-- stand-in profile (it wipes the STAND-IN record, never the manager's), one call in a fresh session (GateRun / GateAuto):
--   require(game.ServerStorage.TmpChecks.E2EG5)({})
-- The fights are driven by the REAL client (AutoRelease, Input press/release through Punch.Huss), judged by the real Fight/Punch:
-- X1 a heart lost to a strike (the client holds through the first wind-up, AutoRelease 'over') -> X2 the first real Chomp Frog fight
-- at Power 25 with the newcomer ramp (fight 1 of 3: band wind-up + 0.40) and the 30 s clock, won inside the clock by hold-and-release
-- (AutoRelease 'react': perfect holds, a counter on each wind-up) -> X3 a tap-only client (AutoRelease 'tap') on the frog at 4x its
-- Power: no win, loss reason 'time' at 30 s -> X4 a boss carried from zone 3 home through hazards 3, 2 and 1 (re-grabbed inside
-- GRAB_S after a hit, as a player does) and placed -> X5 the first Rare Rush after the first arrival (EventTimes rushFirst shortened)
-- -> X6 analytics through the seam: FightEnd results win / loss / time each logged once per fight, no onboarding step twice.
-- A wiped profile is tutorial-done and not enrolled in the M5 onboarding, so the ramp is driven by HFB_NewcomerFights 0 (the hook
-- the ramp reads: "fights done", writes nothing); the enrolled path is FightClock/n.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
ARGS.fightAttack, ARGS.fightClock, ARGS.newcomer = true, true, true
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Fight, Carry, Session, Roam = L.Config, L.Fight, L.Carry, L.Session, L.Roam
local SSS = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")
local Boosts = require(SSS.Systems.Boosts)
local Events = require(SSS.Systems.Events)
local Analytics = require(SSS.Systems.Analytics)
local Hazards = L.Hazards
local s = L.s
local ctx = L.begin("E2EG5", ARGS)
local p, hrp = ctx.p, ctx.hrp
L.rootY(ctx)
local plot = workspace.Plots.Plot1
local FROG = "z1_anchor"
local function prof() return Session.get(p) end
local function C(label, ok, detail) return L.check(ctx, label, ok, detail) end
local function now() return workspace:GetServerTimeNow() end
local function setPower(v) ctx.expect = "hook"; L.hook(ctx, "SetPower", v); L.waitFor(function() return L.power(ctx) == v end, 2); ctx.expect = nil end
local function ended(fid) for _, e in ipairs(Fight.stats.log) do if e.fightId == fid and (e.kind == "win" or e.kind == "loss" or e.kind == "run") then return e end end end
local function logOf(fid, kind) local out = {} for _, e in ipairs(Fight.stats.log) do if e.fightId == fid and e.kind == kind then table.insert(out, e) end end return out end
local function stepTo(to, speed, maxS)
	local t0, last = os.clock(), os.clock()
	while os.clock() - t0 < maxS do
		local dt = os.clock() - last
		last = os.clock()
		local go = Vector3.new(to.X - hrp.Position.X, 0, to.Z - hrp.Position.Z)
		if go.Magnitude < 0.5 then return true end
		ctx.char:PivotTo(CFrame.new(Vector3.new(hrp.Position.X, to.Y, hrp.Position.Z) + go.Unit * math.min(go.Magnitude, speed * dt)))
		task.wait()
	end
	return false
end
-- start a fight on a live roamer from the server (the client's AutoRelease drives the punches); waits out the boss's cooldown
-- (the client's AutoRelease is set only after the server started the fight: with AutoRelease set, a client standing in a ring presses
-- Huss once a second and would start the fight itself first)
local function start(id, power, mode)
	if Carry.get(p) then Carry.lose(p, "check") end
	workspace:SetAttribute("HFB_AutoRelease", nil)
	L.waitFor(function() local r = Roam.get(id); return r ~= nil and not r.captured end, 14)
	setPower(power)
	L.tp(ctx, L.nearBoss(ctx, id))
	task.wait(0.15)
	L.waitFor(function() return Fight.canStart(p, id) == nil end, 12)
	local f = Fight.begin(p, id)
	if f and mode then L.hook(ctx, "AutoRelease", mode) end
	return f, (not f) and tostring(Fight.canStart(p, id)) or nil
end
local function waitEnd(f, timeout) return L.waitFor(function() return ended(f.fightId) end, timeout or 35) end

local ok, err = xpcall(function()
	-- X0 a fresh stand-in, the clock and the ramp on
	ctx.expect = "hook"
	L.hook(ctx, "Wipe", true)
	L.waitFor(function() return L.power(ctx) == 0 and workspace:GetAttribute("HFB_Wipe") == nil end, 3)
	L.waitFor(function() return prof().tutorialDone == true end, 2)
	L.passesOff(ctx)
	Boosts.refresh(p)
	ctx.expect = nil
	pcall(Analytics.reset, p)
	local log0 = #Analytics.log
	L.hook(ctx, "FightAttack", true)
	C("X0 a fresh stand-in profile (Speed 1, Strength 1), the gate's store, no clock override", Session.state(p) == "live" and (prof().speedLevel or 1) == 1 and workspace:GetAttribute("HFB_FightTimeS") == nil and tostring(Config.Data.STORE_BASE) == "GateStandIn",
		("speed %s strength %s"):format(s(prof().speedLevel), s(prof().strengthLevel)))
	local frogPower = Roam.get(FROG) and Roam.get(FROG).power or Config.Zones.POWER.z1_t1

	-- X1 a heart lost to a strike: the client holds through the first slot (always an attack)
	L.hook(ctx, "NewcomerFights", 3)
	local f1, why1 = start(FROG, frogPower, "over")
	local h0 = f1 and f1.hearts
	local hit = f1 and L.waitFor(function() for _, e in ipairs(logOf(f1.fightId, "heart")) do if e.why == "hit" then return e end end end, 8)
	workspace:SetAttribute("HFB_AutoRelease", nil)
	C("X1 holding through a strike costs a heart (why 'hit')", hit ~= nil and f1.hearts == h0 - 1, f1 and ("hearts %s -> %s"):format(s(h0), s(f1.hearts)) or why1)
	if f1 and Fight.get(p) == f1 then Fight.finish(p, f1, "run") end
	task.wait(0.5)

	-- X2 the first real frog fight: Power 25, newcomer fight 1 (+0.40), the 30 s clock, won by hold-and-release
	L.hook(ctx, "NewcomerFights", 0)
	local f2, why2 = start(FROG, frogPower, "react")
	local band = f2 and f2.band
	local W = band and Config.Fight.windupS(band, 0)
	local e2 = f2 and waitEnd(f2, 32)
	workspace:SetAttribute("HFB_AutoRelease", nil)
	C(("X2 the first frog fight: r %.2f band %s, newcomer 1 -> wind-up %.2f (band %.2f + 0.40), clock 30 s"):format(f2 and f2.ratio or -1, tostring(band), f2 and f2.attack and f2.attack.windupS or -1, W or -1),
		f2 ~= nil and f2.newcomer == 1 and f2.attack ~= nil and math.abs(f2.attack.windupS - (W + Config.Fight.newcomerExtra(1))) < 1e-6 and f2.endsAt ~= nil and math.abs(f2.endsAt - f2.startedAt - 30) < 1e-6, why2)
	C(("X2 ... won inside the clock by hold-and-release (%s at %.1f s, %d counters, %d hearts lost)"):format(e2 and e2.kind or "-", e2 and f2 and (e2.at - f2.startedAt) or -1, f2 and #(function() local o = {} for _, e in ipairs(logOf(f2.fightId, "attack")) do if e.state == "countered" then table.insert(o, e) end end return o end)() or 0, f2 and #logOf(f2.fightId, "heart") or 0),
		e2 ~= nil and e2.kind == "win" and e2.at < f2.endsAt)
	if Carry.get(p) then Carry.lose(p, "check") end
	workspace:SetAttribute("HFB_NewcomerFights", 3)

	-- X3 a tap-only client against the frog at 4x the player's Power: the clock ends it
	local f3, why3 = start(FROG, frogPower / 4, "tap")
	local e3 = f3 and waitEnd(f3, 34)
	workspace:SetAttribute("HFB_AutoRelease", nil)
	C(("X3 tap-only at r %.1f (band %s): loss reason 'time' at %.2f s, %d hearts, health left %.0f%%"):format(f3 and f3.ratio or -1, f3 and tostring(f3.band) or "-", e3 and f3 and (e3.at - f3.startedAt) or -1, f3 and #logOf(f3.fightId, "heart") or -1, f3 and 100 * f3.health / math.max(f3.maxHealth, 1) or -1),
		e3 ~= nil and e3.kind == "loss" and e3.reason == "time" and math.abs(e3.at - f3.startedAt - 30) < 0.2, why3)
	task.wait(0.5)

	-- X4 carried from zone 3 home through hazards 3, 2, 1 and placed
	if Carry.get(p) then Carry.lose(p, "check") end
	local y = L.onPart(ctx, plot.BagPad).Y
	L.tp(ctx, Vector3.new(206, y, Config.Zones.gateZ(3) + 60))
	task.wait(0.3)
	local c = Carry.begin(p, "z3_t3", { origin = "fight" })
	local hits0, grabs, passed = #Hazards.stats.hits, 0, {}
	local speed = c and Carry.speed(p) * 0.92 or 18
	local legs = {}
	for z = 3, 1, -1 do table.insert(legs, { z = z, to = Config.Zones.gateZ(z) - 16 }) end
	table.insert(legs, { z = 0, to = plot.Spot_1.Position.Z })
	for _, leg in ipairs(legs) do
		local target = if leg.z == 0 then plot.Spot_1.Position + Vector3.new(0, plot.Spot_1.Size.Y / 2 + L.rootY(ctx), 0) else Vector3.new(206, y, leg.to)
		local t0 = os.clock()
		while os.clock() - t0 < 40 do
			local cc = Carry.get(p)
			if cc and cc.state == "dropped" then
				-- a hit: walk back to it and grab it inside the grace (the player's move)
				L.tp(ctx, cc.dropPos + Vector3.new(0, L.rootY(ctx), 0))
				task.wait(0.2)
				if Carry.tryGrab(p, cc.uid) == nil then grabs += 1 end
				task.wait(0.2)
			elseif not cc then
				break
			end
			if stepTo(target, speed, 0.5) then break end
		end
		if leg.z > 0 then passed[leg.z] = Carry.get(p) ~= nil end
	end
	L.tp(ctx, L.onPart(ctx, plot.Spot_1))
	task.wait(0.3)
	L.hook(ctx, "AutoInteract", true)
	local placed = L.waitFor(function() for _, b in ipairs(prof().bosses or {}) do if b.creatureId == "z3_t3" then return true end end end, 5)
	workspace:SetAttribute("HFB_AutoInteract", nil)
	C(("X4 a zone 3 boss carried home through hazards 3, 2, 1 (%d hits, %d re-grabs) and placed"):format(#Hazards.stats.hits - hits0, grabs), c ~= nil and passed[3] and passed[2] and passed[1] and placed == true,
		("passed 3 %s 2 %s 1 %s placed %s"):format(tostring(passed[3]), tostring(passed[2]), tostring(passed[1]), tostring(placed)))
	if Carry.get(p) then Carry.lose(p, "check") end
	L.tp(ctx, L.onPart(ctx, plot.BagPad))

	-- X5 the first Rare Rush after the first arrival (FIRST_S 300 in Config; shortened here)
	C("X5 Config.Events.RUSH.FIRST_S is 300 (the first rush 5 min after the first arrival)", Config.Events.RUSH.FIRST_S == 300, s(Config.Events.RUSH.FIRST_S))
	-- this server's clock started at the first arrival (the session's join): its first rush was scheduled FIRST_S later
	local cs
	for _, e in ipairs(Events.stats.log) do if e.kind == "clockStart" then cs = e end end
	C("X5 this server scheduled its first rush FIRST_S (300 s) after the first arrival", cs ~= nil and cs.firstRushIn ~= nil and math.abs(cs.firstRushIn - 300) < 1e-6, cs and s(cs.firstRushIn) or "no clockStart in the log")
	-- shortened: a shorter interval in force applies from now (Events.step), so rushEvery 2 brings the scheduled rush forward (no EventStart)
	ctx.expect = "hook"
	L.hook(ctx, "EventTimes", "rushEvery=2,rushJitter=0,rushLife=20")
	local rush = L.waitFor(function() return Events.rush() end, 8)
	ctx.expect = nil
	C("X5 with the interval shortened the Rare Rush starts on its own (the schedule, no EventStart)", rush ~= nil, rush and ("zone %s"):format(s(rush.zone)) or "none")
	L.hook(ctx, "EventStop", "all")
	task.wait(0.5)
	workspace:SetAttribute("HFB_EventTimes", nil)
	workspace:SetAttribute("HFB_EventStop", nil)

	-- X6 analytics through the seam (Studio: logged, printed, not sent)
	task.wait(0.5)
	local res = {}
	local onb, dup = {}, 0
	for i = log0 + 1, #Analytics.log do
		local e = Analytics.log[i]
		if e.userId == p.UserId and e.kind == "custom" and e.name == "FightEnd" then
			local okJ, js = pcall(HttpService.JSONEncode, HttpService, e.fields or {})
			local r = okJ and (js:match("time") and "time" or js:match("win") and "win" or js:match("loss") and "loss" or js:match("run") and "run") or "?"
			res[r] = (res[r] or 0) + 1
		elseif e.userId == p.UserId and e.kind == "onboarding" then
			if onb[e.name] then dup += 1 end
			onb[e.name] = true
		end
	end
	C(("X6 analytics FightEnd per fight: run %d (X1), win %d (X2), time %d (X3)"):format(res.run or 0, res.win or 0, res.time or 0), (res.time or 0) == 1 and (res.win or 0) == 1 and (res.run or 0) >= 1, HttpService:JSONEncode(res))
	C("X6 analytics: no onboarding step twice, no module errors", dup == 0 and Analytics.counts.errors == 0, ("dup %d errors %s"):format(dup, s(Analytics.counts.errors)))
end, debug.traceback)
if not ok then C("the check ran to the end", false, tostring(err):sub(1, 400)) end
pcall(function() local fx = Fight.get(p); if fx then Fight.finish(p, fx, "run") end end)
if Carry.get(p) then Carry.lose(p, "check") end
-- leave the stand-in as fresh as it came (a placed boss accrues pad cash under a later check's ClockOffset: CoreLoop/a's authority row)
pcall(function()
	ctx.expect = "hook"
	L.hook(ctx, "Wipe", true)
	L.waitFor(function() return workspace:GetAttribute("HFB_Wipe") == nil end, 3)
	ctx.expect = nil
end)
for _, k in ipairs({ "EventStart", "EventStop", "EventTimes", "AutoRelease", "AutoInteract", "PassOwned", "NewcomerFights", "FightAttack" }) do workspace:SetAttribute("HFB_" .. k, nil) end
L.finish(ctx)
