if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- ZoneGoals (scripter C, M7 W2, 2026-12-02): zone goals on the server (Systems/ZoneGoals, Config.ZoneGoals). Spec m7-spec 6.1-6.3, numbers
-- m7-numbers 1.5 (TOO STRONG above 2.5x), contract m7-contract.md; evidence team/verification/m7-goals-underdog-prompts.md. Plan gate item 7.
-- PLAY MODE, installed by studio/checks/GoalsInstall.lua into ServerStorage.TmpChecks (after Gate "install"):
--   require(game.ServerStorage.TmpChecks.StandIn)(); require(game.ServerStorage.TmpChecks.ZoneGoals)({ phase = "a" })
--   a  the pure helpers (thresholds from Zones.POWER, zone 7 only at 7 zones, the chip's next goal and the rebirth target past the last
--      zone, TOO STRONG strictly above 2.5x); READY once per zone with one notice and the flag; two zones at once flash the higher only;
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
	L.check(ctx, "a3 next goal: 100 -> zone 2 at 250; 3,000 -> zone 4 at 25,000; past zone 6 -> rebirth 1 at REQUIRED[1] (1M); with 7 zones and 1 rebirth -> zone 7 at 25M",
		g1 and g1.kind == "zone" and g1.zone == 2 and g1.target == 250 and g2 and g2.zone == 4 and g2.target == 25000
			and g3 and g3.kind == "rebirth" and g3.rebirth == 1 and g3.target == Config.Rebirth.REQUIRED[1]
			and g4 and g4.kind == "zone" and g4.zone == 7 and g4.target == 25e6,
		g3 and (g3.kind .. " " .. s(g3.target)))
	local gEnd = C.nextGoal(1e12, #Config.Rebirth.REQUIRED, 6)
	L.check(ctx, "a4 past the last rebirth row: no goal (nil)", gEnd == nil)
	L.check(ctx, "a5 TOO STRONG strictly above 2.5x (TOO_STRONG_RATIO, m7-numbers 1.5): 251 vs 100 yes, 250 vs 100 no, any boss vs 0 Power yes",
		C.TOO_STRONG_RATIO == 2.5 and C.tooStrong(251, 100) == true and C.tooStrong(250, 100) == false and C.tooStrong(25, 0) == true and C.TOO_STRONG_BAND == nil)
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
	setPower(8) -- z1 anchor Power 25: ratio 3.1, above TOO STRONG
	L.tp(ctx, L.nearBoss(ctx, L.BOSS)); task.wait(0.1)
	local f = Fight.begin(p, L.BOSS)
	L.check(ctx, "a16 no zone is locked: a fight at 3x the player's Power (TOO STRONG) starts", f ~= nil and f.ratio > C.TOO_STRONG_RATIO and C.tooStrong(f.bossPower, f.playerPower), f and s(f.ratio) or Fight.canStart(p, L.BOSS))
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
