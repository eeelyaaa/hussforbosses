if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- ZoneGoals (scripter C, M7 W2, 2026-12-02): zone goals on the server (Systems/ZoneGoals, Config.ZoneGoals). Spec m7-spec 6.1-6.2, numbers
-- contract m7-contract.md; evidence team/verification/m7-goals-underdog-prompts.md. Plan gate item 7.
-- PLAY MODE, installed by studio/checks/GoalsInstall.lua into ServerStorage.TmpChecks (after Gate "install"):
--   require(game.ServerStorage.TmpChecks.StandIn)(); require(game.ServerStorage.TmpChecks.ZoneGoals)({ phase = "a" })
--   a  the pure helpers (thresholds from Zones.POWER, zone 7 only at 7 zones, the chip's next goal and the rebirth target past the last
--      zone); READY once per zone with one notice and the flag; two zones at once flash the higher only;
--      a zone already entered is marked silently; waits for the tutorial, an open prompt and a fight, then shows; zone 7 never with
--      ZONE7 off; the flag off writes and sends nothing; no zone is locked (a fight at 3x starts)
-- The stand-in's power, flags, zonesSeen, zonesBeaten and tutorial state are put back at the end.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Fight, Carry, Session, Ids, Net, Shop = L.Config, L.Fight, L.Carry, L.Session, L.Ids, L.Net, L.Shop
local SSS = game:GetService("ServerScriptService")
local ZG = require(SSS.Systems.ZoneGoals)
local Analytics = require(SSS.Systems.Analytics)
local C = Config.ZoneGoals
local s = L.s

local ctx = L.begin("ZoneGoals", ARGS)
local p = ctx.p
local function prof() return Session.get(p) :: any end

-- every Profile.Notice the server sends to the player (Net.fire wrapped for the check's life)
local notices = {}
local origFire = Net.fire
Net.fire = function(family, name, pl, payload)
	if family == "Profile" and name == "Notice" and pl == p and type(payload) == "table" and payload.kind == "zoneReady" then
		table.insert(notices, payload.n)
	end
	return origFire(family, name, pl, payload)
end

-- what to put back
local p0 = prof()
local saved = {
	power = p0.power,
	flags = table.clone(p0.flags or {}),
	zonesSeen = table.clone(p0.zonesSeen or {}),
	zonesBeaten = table.clone(p0.zonesBeaten or {}),
	tutorialDone = p0.tutorialDone,
	tutorialStep = p0.tutorialStep,
}
local function setPower(n) L.hook(ctx, "SetPower", n); task.wait(0.25) end
local function setTutorial(done)
	Session.mutate(p, function(x: any)
		x.tutorialDone = done
		x.tutorialStep = if done then #Ids.TUTORIAL_STEPS else math.max(1, saved.tutorialStep or 1)
	end, Session.claim("Tutorial"))
end
local function setSeen(list)
	Session.mutate(p, function(x: any) x.zonesSeen = list end, Session.claim("Zones"))
	if Session.setZonesBeatenForTest then Session.setZonesBeatenForTest(p, {}) end
end
local function flag(n) return prof().flags["ZoneReady" .. n] == true end
local function clearCarry() if Carry.get(p) then Carry.lose(p, "check") end; task.wait(0.05) end
local function fresh()
	clearCarry()
	setPower(0)
	ZG.resetFlags(p)
	setSeen({})
	setTutorial(true)
	table.clear(notices)
	task.wait(0.1)
end
local function zoneReadyLogged(n0)
	local out = {}
	for i = n0 + 1, #Analytics.log do
		local e = Analytics.log[i]
		if e.kind == "custom" and e.name == "ZoneReady" then table.insert(out, e) end
	end
	return out
end

if ctx.phase == "a" then
	-- 1. pure helpers
	L.check(ctx, "a1 thresholds = each zone's Common Power from Zones.POWER: 250, 2,500, 25,000, 250,000, 2,500,000; zone 1 none",
		C.threshold(2) == 250 and C.threshold(3) == 2500 and C.threshold(4) == 25000 and C.threshold(5) == 250000 and C.threshold(6) == 2.5e6 and C.threshold(1) == nil,
		s(C.threshold(6)))
	L.check(ctx, "a2 zone 7's threshold only at 7 zones (25,000,000, Zones.Z7.POWER.z7_t1); at 6 zones none",
		C.threshold(7, 6) == nil and C.threshold(7, 7) == 25e6 and Config.Zones.Z7.READY_POWER == C.threshold(7, 7), s(C.threshold(7, 7)))
	local g1, g2, g3, g4 = C.nextGoal(100, 0, 6), C.nextGoal(3000, 0, 6), C.nextGoal(3e6, 0, 6), C.nextGoal(3e6, 1, 7)
	L.check(ctx, "a3 next goal: 100 -> zone 2 at 250; 3,000 -> zone 4 at 25,000; past zone 6 -> rebirth 1 at REQUIRED[1] (2M); with 7 zones and 1 rebirth -> zone 7 at 25M",
		g1 and g1.kind == "zone" and g1.zone == 2 and g1.target == 250 and g2 and g2.zone == 4 and g2.target == 25000
			and g3 and g3.kind == "rebirth" and g3.rebirth == 1 and g3.target == Config.Rebirth.REQUIRED[1]
			and g4 and g4.kind == "zone" and g4.zone == 7 and g4.target == 25e6,
		g3 and (g3.kind .. " " .. s(g3.target)))
	local gEnd = C.nextGoal(1e12, #Config.Rebirth.REQUIRED, 6)
	L.check(ctx, "a4 past the last rebirth row: no goal (nil)", gEnd == nil)

	-- M7.5 friction F1 (TEAM CALL M75-FR-1, requirements/m75-friction-pass.md): a ready rebirth outranks a zone more than
	-- ZONE_PAST_REBIRTH x its requirement away. The rows the friction file names, then six zones read EXACTLY as the spec 6.1 rule.
	local function gs(g) return g and (g.kind .. " " .. s(g.zone or g.rebirth) .. " " .. s(g.target)) or "nil" end
	L.check(ctx, "fr0 Config.ZoneGoals.ZONE_PAST_REBIRTH = 1.5", C.ZONE_PAST_REBIRTH == 1.5, s(C.ZONE_PAST_REBIRTH))
	local f1, f2, f3, f4 = C.nextGoal(3e6, 0, 7), C.nextGoal(2.2e6, 0, 7), C.nextGoal(22e6, 1, 7), C.nextGoal(26e6, 1, 7)
	L.check(ctx, "fr1 seven zones, run 1, 3M: REBIRTH 1 at 2M (zone 7's 25M > 1.5 x 2M)", f1 and f1.kind == "rebirth" and f1.rebirth == 1 and f1.target == 2e6, gs(f1))
	L.check(ctx, "fr2 seven zones, run 1, 2.2M: zone 6 at 2.5M (2.5M <= 3M)", f2 and f2.kind == "zone" and f2.zone == 6 and f2.target == 2.5e6, gs(f2))
	L.check(ctx, "fr3 seven zones, run 2, 22M: zone 7 at 25M (25M <= 30M)", f3 and f3.kind == "zone" and f3.zone == 7 and f3.target == 25e6, gs(f3))
	L.check(ctx, "fr4 seven zones, run 2, 26M: REBIRTH 2 at 20M", f4 and f4.kind == "rebirth" and f4.rebirth == 2 and f4.target == 20e6, gs(f4))
	local f5, f6, f7 = C.nextGoal(2.5e6, 0, 7), C.nextGoal(19.99e6, 1, 7), C.nextGoal(2e6 - 1, 0, 7)
	L.check(ctx, "fr5 seven zones, run 1, exactly 2.5M: REBIRTH 1; run 2 at 19.99M (not ready): zone 7; run 1 at 2M - 1 (not ready): zone 6",
		f5 and f5.kind == "rebirth" and f6 and f6.kind == "zone" and f6.zone == 7 and f7 and f7.kind == "zone" and f7.zone == 6, gs(f5) .. " | " .. gs(f6) .. " | " .. gs(f7))
	-- the spec 6.1 rule as it was (the reference): the next zone not reached, else the next rebirth
	local function oldRule(power, rebirths, count)
		for n = C.FIRST_GOAL_ZONE, count do
			local t = C.threshold(n, count)
			if t and power < t then return { kind = "zone", zone = n, target = t } end
		end
		local req = Config.Rebirth.REQUIRED[rebirths + 1]
		return if typeof(req) == "number" then { kind = "rebirth", rebirth = rebirths + 1, target = req } else nil
	end
	local function same(a, b)
		if a == nil or b == nil then return a == b end
		return a.kind == b.kind and a.zone == b.zone and a.rebirth == b.rebirth and a.target == b.target
	end
	-- boundary Powers: every zone threshold and every rebirth requirement of runs 1..3, each -1 / exact / +1, 1.5x and 1.25x of each
	-- requirement, plus 0 and a huge Power
	local powers = { 0, 1, 1e15 }
	local marks = {}
	for n = C.FIRST_GOAL_ZONE, 6 do table.insert(marks, C.threshold(n, 6)) end
	for r = 1, 3 do
		local q = Config.Rebirth.REQUIRED[r]
		table.insert(marks, q); table.insert(marks, q * 1.25); table.insert(marks, q * 1.5)
	end
	table.insert(marks, 25e6)
	for _, m in ipairs(marks) do
		table.insert(powers, m - 1); table.insert(powers, m); table.insert(powers, m + 1)
	end
	local rows, diffs = 0, {}
	for r = 0, 2 do -- runs 1 to 3
		for _, pw in ipairs(powers) do
			rows += 1
			if not same(C.nextGoal(pw, r, 6), oldRule(pw, r, 6)) then
				table.insert(diffs, ("run %d @ %s: %s vs %s"):format(r + 1, s(pw), gs(C.nextGoal(pw, r, 6)), gs(oldRule(pw, r, 6))))
			end
		end
	end
	L.check(ctx, ("fr6 six zones (zoneCount 6), runs 1 to 3 at %d boundary Powers each (%d rows): every goal EXACTLY the spec 6.1 rule"):format(#powers, rows),
		#diffs == 0, #diffs .. " diffs " .. table.concat(diffs, "; ", 1, math.min(#diffs, 4)))
	-- the same through the default count (the Studio switch): flag forced off, then on
	L.hook(ctx, "Flag_ZONE7", "off"); task.wait(0.3)
	local offDiffs, offCount = 0, Config.Zones.count()
	for r = 0, 2 do
		for _, pw in ipairs(powers) do
			if not same(C.nextGoal(pw, r), oldRule(pw, r, 6)) then offDiffs += 1 end
		end
	end
	L.check(ctx, "fr7 ZONE7 forced OFF (the six-zone shape): count() 6 and nextGoal(power, rebirths) with the default count is the spec 6.1 rule on every row",
		offCount == 6 and offDiffs == 0, "count " .. s(offCount) .. " diffs " .. offDiffs)
	L.hook(ctx, "Flag_ZONE7", "on"); task.wait(0.3)
	local onCount = Config.Zones.count()
	local o1, o2, o3, o4 = C.nextGoal(3e6, 0), C.nextGoal(2.2e6, 0), C.nextGoal(22e6, 1), C.nextGoal(26e6, 1)
	L.check(ctx, "fr8 ZONE7 forced ON: count() 7 and the default count gives fr1..fr4 (REBIRTH 1, zone 6, zone 7, REBIRTH 2)",
		onCount == 7 and o1 and o1.kind == "rebirth" and o2 and o2.zone == 6 and o3 and o3.zone == 7 and o4 and o4.kind == "rebirth" and o4.rebirth == 2,
		"count " .. s(onCount) .. " " .. gs(o1) .. " | " .. gs(o2) .. " | " .. gs(o3) .. " | " .. gs(o4))
	workspace:SetAttribute("HFB_Flag_ZONE7", nil); task.wait(0.3)
	L.check(ctx, "a6 ZoneGoals.zoneCount() is 6 with ZONE7 off (Studio default for ZONE7 is read from Features)", ZG.zoneCount() == (if Config.Features.on("ZONE7") then 7 else 6), ZG.zoneCount())

	-- 2. READY once per zone
	fresh()
	local an0 = #Analytics.log
	setPower(300)
	local got = L.waitFor(function() return #notices >= 1 end, 3)
	L.check(ctx, "a7 Power 300 (over 250): flags.ZoneReady2 set and ONE Profile.Notice { kind 'zoneReady', n 2 }", got ~= nil and flag(2) and #notices == 1 and notices[1] == 2, table.concat(notices, ","))
	local zr = zoneReadyLogged(an0)
	L.check(ctx, "a8 analytics ZoneReady value 2 with a minutesBucket", #zr == 1 and zr[1].value == 2 and zr[1].fields ~= nil and zr[1].fields.CustomField01 ~= nil, #zr)
	setPower(400); task.wait(1.3)
	L.check(ctx, "a9 more Power in the same zone band: no second notice (once per zone)", #notices == 1)
	-- 3. two thresholds at once: the higher flashes, both flags set
	setPower(30000)
	L.waitFor(function() return #notices >= 2 end, 3)
	L.check(ctx, "a10 a jump over zones 3 and 4: both flags set, ONE notice for zone 4", flag(3) and flag(4) and #notices == 2 and notices[2] == 4, table.concat(notices, ","))
	-- 4. a zone already entered: silent
	fresh()
	setSeen({ 1, 2, 3 })
	local sil0 = ZG.stats.silent
	setPower(3000); task.wait(1.4)
	L.check(ctx, "a11 zones 2 and 3 already entered (zonesSeen): flags set silently, no notice", flag(2) and flag(3) and #notices == 0 and ZG.stats.silent - sil0 == 2, #notices)

	-- 5. waits: the tutorial
	fresh()
	setTutorial(false)
	setPower(300); task.wait(1.4)
	L.check(ctx, "a12 tutorial not done: no flag, no notice (waits)", not flag(2) and #notices == 0 and ZG.waitReason(p) == "tutorial", ZG.waitReason(p))
	setTutorial(true)
	L.waitFor(function() return #notices >= 1 end, 3)
	L.check(ctx, "a13 the tutorial done: the READY shows (zone 2)", flag(2) and notices[1] == 2, table.concat(notices, ","))
	-- 6. waits: an open Robux prompt
	fresh()
	local okP = Shop.prompt(p, "pass_pet_guard")
	setPower(300); task.wait(1.4)
	L.check(ctx, "a14 an open Robux prompt: waits (reason 'prompt'), nothing written", okP and not flag(2) and #notices == 0 and ZG.waitReason(p) == "prompt", s(okP) .. " " .. s(ZG.waitReason(p)))
	local pr = Shop.promptOpen(p)
	if pr then Shop.promptClosed(p, pr.id, false) end
	L.waitFor(function() return #notices >= 1 end, 3)
	L.check(ctx, "a15 the prompt closed: the READY shows", flag(2) and notices[1] == 2)
	-- 7. waits: a fight (and no zone is locked: a fight at 3x starts)
	fresh()
	setPower(8) -- z1 anchor Power 25: ratio 3.1
	L.tp(ctx, L.nearBoss(ctx, L.BOSS)); task.wait(0.1)
	local f = Fight.begin(p, L.BOSS)
	L.check(ctx, "a16 no zone is locked: a fight at 3x the player's Power starts", f ~= nil and f.ratio > 3, f and s(f.ratio) or Fight.canStart(p, L.BOSS))
	if f then
		setPower(300); task.wait(1.4)
		L.check(ctx, "a17 during a fight: waits (reason 'fight'), nothing written", not flag(2) and #notices == 0 and ZG.waitReason(p) == "fight", ZG.waitReason(p))
		Fight.finish(p, f, "run")
		clearCarry()
		L.waitFor(function() return #notices >= 1 end, 3)
		L.check(ctx, "a18 the fight over: the READY shows", flag(2) and notices[1] == 2, table.concat(notices, ","))
	end
	-- 8. zone 7 never with ZONE7 off
	fresh()
	L.hook(ctx, "Flag_ZONE7", "off"); task.wait(0.3)
	setPower(30e6); task.wait(1.4)
	L.check(ctx, "a19 ZONE7 off: Power 30M flags zones 2..6 and never ZoneReady7; one notice (zone 6)", flag(6) and not flag(7) and #notices == 1 and notices[1] == 6, table.concat(notices, ","))
	workspace:SetAttribute("HFB_Flag_ZONE7", nil)
	-- 9. the flag off: nothing
	fresh()
	L.hook(ctx, "Flag_ZONE_GOALS", "off"); task.wait(0.3)
	setPower(300); task.wait(1.4)
	L.check(ctx, "a20 ZONE_GOALS off: no flag written, no notice, evaluate answers nil", not Config.Features.on("ZONE_GOALS") and not flag(2) and #notices == 0 and ZG.evaluate(p) == nil)
	workspace:SetAttribute("HFB_Flag_ZONE_GOALS", nil); task.wait(0.3)
	-- 10. the hook is listed (scripter D's TestHooks line)
	L.check(ctx, "a21 the ZoneReadyReset hook is in TestHooks.HOOKS (scripter D's W2 line)", L.TestHooks.HOOKS.ZoneReadyReset ~= nil)
	if L.TestHooks.HOOKS.ZoneReadyReset ~= nil then
		L.hook(ctx, "ZoneReadyReset", true); task.wait(0.3)
		L.check(ctx, "a22 ZoneReadyReset clears every ZoneReady<n> flag", not flag(2))
	end
	L.check(ctx, "a23 'zoneReady' is in Ids.NOTICES (scripter D's W2 line)", table.find(Ids.NOTICES, "zoneReady") ~= nil)
end

-- put the stand-in back
Net.fire = origFire
clearCarry()
L.hook(ctx, "Flag_ZONE_GOALS", "off"); task.wait(0.2) -- nothing new is written while the record is restored
Session.mutate(p, function(x: any) x.flags = saved.flags end)
setSeen(saved.zonesSeen)
if Session.setZonesBeatenForTest then Session.setZonesBeatenForTest(p, saved.zonesBeaten) end
Session.mutate(p, function(x: any) x.tutorialDone = saved.tutorialDone; x.tutorialStep = saved.tutorialStep end, Session.claim("Tutorial"))
setPower(saved.power)
workspace:SetAttribute("HFB_Flag_ZONE_GOALS", nil)
L.finish(ctx)
