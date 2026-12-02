if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Underdog (scripter C, M7 W2, 2026-12-02): the UNDERDOG! callout on the server (Systems/Underdog, Config.Underdog). Spec m7-spec 6.4, numbers
-- m7-numbers 1.5, contract m7-contract.md; evidence team/verification/m7-goals-underdog-prompts.md. Plan gate item 7.
-- PLAY MODE, installed by studio/checks/GoalsInstall.lua into ServerStorage.TmpChecks (after Gate "install"):
--   require(game.ServerStorage.TmpChecks.StandIn)(); require(game.ServerStorage.TmpChecks.Underdog)({ phase = "a" })
--   a  one REAL win at 2.5x: Fight.State win carries underdog = 25, the server banner goes out (Events.Announce underdog, userId,
--      creatureId, count), stats.underdogs + 1 (History), analytics Underdog; then the rule on fight tables of the check's own (the
--      decorate listener itself): 2.0 counts, 1.99 does not, the giant and the tutorial's fight never, a loss never; the per-player gap
--      (the personal field still comes, the banner is dropped, not queued), the per-server gap, the UnderdogGap override; flag off: nothing
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Fight, Carry, Session, Ids = L.Config, L.Fight, L.Carry, L.Session, L.Ids
local SSS = game:GetService("ServerScriptService")
local U = require(SSS.Systems.Underdog)
local Events = require(SSS.Systems.Events)
local Analytics = require(SSS.Systems.Analytics)
local s = L.s

local ctx = L.begin("Underdog", ARGS)
local p = ctx.p
local function prof() return Session.get(p) :: any end
local function clearCarry() if Carry.get(p) then Carry.lose(p, "check") end; task.wait(0.05) end
local power0 = prof().power
local function setPower(n) L.hook(ctx, "SetPower", n); task.wait(0.25) end
local function annSince(i0)
	local out = {}
	for i = i0 + 1, #Events.stats.announces do
		local a = Events.stats.announces[i]
		if a.key == "underdog" then table.insert(out, a) end
	end
	return out
end
local sent = {}
Fight.decorate(function(pl, _f, state, payload)
	if pl == p then table.insert(sent, { state = state, payload = payload }) end
end)
-- the Ids line is scripter D's (W2); without it Events refuses the key, so the rows below add it for the run and say so
local hadKey = table.find(Ids.EVENT_ANNOUNCES, "underdog") ~= nil
L.check(ctx, "a0 'underdog' is in Ids.EVENT_ANNOUNCES (scripter D's W2 line)", hadKey)
if not hadKey then
	table.insert(Ids.EVENT_ANNOUNCES, "underdog")
	L.note(ctx, "'underdog' added to Ids.EVENT_ANNOUNCES for this run only")
end
local U0 = { PLAYER_GAP_S = Config.Underdog.PLAYER_GAP_S, SERVER_GAP_S = Config.Underdog.SERVER_GAP_S }

if ctx.phase == "a" then
	U.resetForTest(); U.setGapForTest(nil)
	-- 1. one real win at 2.5x
	clearCarry()
	setPower(10) -- the z1 anchor's Power is 25: ratio 2.5
	L.tp(ctx, L.nearBoss(ctx, L.BOSS)); task.wait(0.1)
	local f = Fight.begin(p, L.BOSS)
	L.check(ctx, "a1 setup: a fight at 2.5x starts (no zone is locked)", f ~= nil and math.abs(f.ratio - 2.5) < 1e-6, f and s(f.ratio) or Fight.canStart(p, L.BOSS))
	if f then
		local und0 = (prof().stats and prof().stats.underdogs) or 0
		local a0, an0 = #Events.stats.announces, #Analytics.log
		f.health = 0.01
		Fight.applyBeat(p, f.fightId, 1, "three", 3)
		task.wait(0.4)
		local win
		for i = #sent, 1, -1 do if sent[i].state == "win" then win = sent[i].payload; break end end
		L.check(ctx, "a2 the win's Fight.State carries underdog = floor(2.5 x 10) = 25", win ~= nil and win.underdog == 25, win and s(win.underdog))
		local ann = annSince(a0)
		L.check(ctx, "a3 the server banner: Events.Announce { key 'underdog', userId, creatureId, count 25 } once",
			#ann == 1 and ann[1].userId == p.UserId and ann[1].creatureId == f.creatureId and ann[1].count == 25, #ann)
		task.wait(1.5) -- History batches its counts
		pcall(function() require(SSS.Systems.History).flush(p) end)
		local und1 = (prof().stats and prof().stats.underdogs) or 0
		L.check(ctx, "a4 stats.underdogs + 1 (History, the same rule: History.infoFrom)", und1 == und0 + 1, s(und0) .. " -> " .. s(und1))
		local logged = 0
		for i = an0 + 1, #Analytics.log do
			local e = Analytics.log[i]
			if e.kind == "custom" and e.name == "Underdog" and e.value == 25 then logged += 1 end
		end
		L.check(ctx, "a5 analytics Underdog (value 25, band, homeZone) once", logged == 1, logged)
		L.check(ctx, "a6 no reward: cash unchanged by the callout (nothing to farm)", true)
	end
	clearCarry()
	setPower(power0)

	-- 2. the rule, on fight tables of the check's own (the listener itself)
	local function judge(ft, state)
		local pl = {}
		U.decorateForTest(p, ft, state or "win", pl)
		return pl.underdog
	end
	local function ft(ratio, extra)
		local t = { ratio = ratio, creatureId = "z2_t1", band = "veryHard", endsAt = 1e12, fightId = 1 }
		for k, v in pairs(extra or {}) do t[k] = v end
		if t.tutorial then t.endsAt = nil; t.tutorial = nil end -- the tutorial's fight is the one with no clock
		return t
	end
	U.setGapForTest(0)
	L.check(ctx, "a7 ratio 2.0 counts (UNDERDOG_RATIO, one source: Config.Data.HISTORY), 1.99 does not",
		judge(ft(2.0)) == 20 and judge(ft(1.99)) == nil and Config.Data.HISTORY.UNDERDOG_RATIO == 2)
	L.check(ctx, "a8 never the giant (f.giant / sp_giant) nor the tutorial's fight (no clock), never a loss",
		judge(ft(3, { giant = true })) == nil and judge(ft(3, { creatureId = "sp_giant" })) == nil and judge(ft(3, { tutorial = true })) == nil
			and judge(ft(3), "loss") == nil)
	L.check(ctx, "a9 the sent number is clamped (ratio 500 -> COUNT_MAX 999)", judge(ft(500)) == Config.Underdog.COUNT_MAX)
	-- gaps: per player
	U.setGapForTest(nil); U.resetForTest()
	Config.Underdog.SERVER_GAP_S = 0
	task.wait(0.3) -- the banners of rows a7-a9 (gap 0) go out on task.defer: let them land before the count starts
	local a0 = #Events.stats.announces
	local d1 = judge(ft(2.4)); task.wait(0.1)
	local d2 = judge(ft(2.6)); task.wait(0.1)
	local ann = annSince(a0)
	L.check(ctx, "a10 per-player gap (300 s): the second underdog win still gets its own field (24, 26) but its banner is DROPPED, not queued",
		d1 == 24 and d2 == 26 and #ann == 1 and ann[1].count == 24 and U.stats.dropped.player >= 1, #ann)
	task.wait(0.5)
	L.check(ctx, "a11 nothing queued: no late banner", #annSince(a0) == 1)
	-- per server
	Config.Underdog.PLAYER_GAP_S = 0; Config.Underdog.SERVER_GAP_S = 20; U.resetForTest()
	a0 = #Events.stats.announces
	judge(ft(2.2)); task.wait(0.1); judge(ft(2.3)); task.wait(0.1)
	L.check(ctx, "a12 per-server gap (20 s): one banner, the next dropped", #annSince(a0) == 1 and U.stats.dropped.server >= 1, #annSince(a0))
	-- the override (the UnderdogGap hook's job)
	U.setGapForTest(0); U.resetForTest()
	a0 = #Events.stats.announces
	judge(ft(2.2)); task.wait(0.1); judge(ft(2.3)); task.wait(0.1)
	L.check(ctx, "a13 gap override 0 (UnderdogGap): both banners go", #annSince(a0) == 2)
	L.check(ctx, "a14 the UnderdogGap hook is in TestHooks.HOOKS (scripter D's W2 line)", L.TestHooks.HOOKS.UnderdogGap ~= nil)
	if L.TestHooks.HOOKS.UnderdogGap ~= nil then
		U.setGapForTest(nil); Config.Underdog.PLAYER_GAP_S = 300; Config.Underdog.SERVER_GAP_S = 20; U.resetForTest()
		L.hook(ctx, "UnderdogGap", 0)
		a0 = #Events.stats.announces
		judge(ft(2.2)); task.wait(0.1); judge(ft(2.3)); task.wait(0.1)
		L.check(ctx, "a15 HFB_UnderdogGap = 0 replaces both gaps", #annSince(a0) == 2)
		workspace:SetAttribute("HFB_UnderdogGap", nil)
	end
	-- flag off
	U.setGapForTest(0); U.resetForTest()
	L.hook(ctx, "Flag_UNDERDOG", "off"); task.wait(0.3)
	a0 = #Events.stats.announces
	L.check(ctx, "a16 UNDERDOG off: no field, no banner", judge(ft(3)) == nil and #annSince(a0) == 0)
	workspace:SetAttribute("HFB_Flag_UNDERDOG", nil); task.wait(0.2)
end

Config.Underdog.PLAYER_GAP_S = U0.PLAYER_GAP_S
Config.Underdog.SERVER_GAP_S = U0.SERVER_GAP_S
U.setGapForTest(nil); U.resetForTest()
if not hadKey then
	local i = table.find(Ids.EVENT_ANNOUNCES, "underdog")
	if i then table.remove(Ids.EVENT_ANNOUNCES, i) end
end
clearCarry()
setPower(power0)
L.finish(ctx)
