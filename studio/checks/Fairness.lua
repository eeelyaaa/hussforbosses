if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5 G1 (scripter-g1, 2026-11-28): the fight-back's fairness, the M5 plan's top risk. The REAL client (Controllers/TestClient
-- AutoRelease 'redline' or 'react', the honest players) fights the zone 1 anchor (Chomp Frog) with attacks ON, in every
-- difficulty band, under a frame cap and Hold's SendLag; the server's own judging (Systems/Fight log: attack windup ->
-- countered / hit / moved) is counted. PLAY MODE, installed into ServerStorage.TmpChecks next to CheckLib (Gate "install"):
--   require(game.ServerStorage.TmpChecks.Fairness)({ fightAttack = true, conds = "redline:0:60:0,redline:0:15:250", attacks = 8 })
-- conds: comma-separated "<mode>:<ms>:<fps>:<lagMs>" (mode redline = let go at strikeAt - ms; react = ms after the wind-up
-- frame). lagMs is SendLag "<lag - 50>,<lag + 50>" (asymmetric: the release edge later than the press, as on a jittery phone).
-- Prints one FAIR line per condition and band: "FAIR <cond> <band> counters c/n (hit h, moved m) share%". It never fails a
-- design call by itself: rows PASS when the attacks resolved (the fights ran); the shares are the data (m5-g1-gate.md).
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Fight, Session, Carry = L.Config, L.Fight, L.Session, L.Carry
local ctx = L.begin("Fairness", ARGS)
local p = ctx.p
L.rootY(ctx)
local F = Config.Fight
local restore = {}
local function override(tbl, key, v)
	table.insert(restore, { tbl, key, tbl[key] })
	tbl[key] = v
end
override(F, "PAD_COOLDOWN_S", 0)
override(F, "KNOCKDOWN_S", 0.1)
L.passesOff(ctx)
L.hook(ctx, "PadFastBack", 0)
L.hook(ctx, "FightAttack", true)
L.hook(ctx, "NewcomerFights", 3) -- W5-FIX-A: the band wind-ups, no newcomer ramp
L.hook(ctx, "FightTimeS", 120) -- W5-FIX-A: a long clock (the rows count counters, not wins)

local BP = (L.Roam.get(L.BOSS) and L.Roam.get(L.BOSS).power) or 25
local RATIO = { easy = 0.4, fair = 0.9, hard = 1.25, veryHard = 1.8, brutal = 2.5, impossible = 4 } -- boss / player
local N = tonumber(ARGS.attacks) or 8
local power0 = Session.get(p).power
local function setPower(v) ctx.expect = "check"; Session.set(p, "power", v); ctx.expect = nil end
local function clearCarry() if Carry.get(p) then Carry.lose(p, "check") end; task.wait(0.05) end

local seen = {} -- "<fightId>:<seq>:<state>" -> true (the log keeps 300 entries, so outcomes are gathered while the band runs)
local function outcomes(fids)
	for _, e in ipairs(Fight.stats.log) do
		if e.kind == "attack" and fids[e.fightId] then seen[("%d:%d:%s"):format(e.fightId, e.seq or 0, tostring(e.state))] = e.fightId end
	end
	local c, h, m, w = 0, 0, 0, 0
	for k, fid in pairs(seen) do
		if fids[fid] then
			local st = k:match(":([%a]+)$")
			if st == "countered" then c += 1 elseif st == "hit" then h += 1 elseif st == "moved" then m += 1 elseif st == "windup" then w += 1 end
		end
	end
	return c, h, m, w
end

local results = {}
local function runBand(cond, band)
	-- M5 G1: the real client starts each fight (TestClient presses Huss in the ring once a second, as E2EM5); a server
	-- Fight.begin raced that press ('running')
	local fids, whys = {}, {}
	local t0 = os.clock()
	local started = 0
	while os.clock() - t0 < 30 do
		local cur = Fight.get(p)
		if cur and not fids[cur.fightId] then fids[cur.fightId] = true; started += 1 end
		local c, h = outcomes(fids)
		if c + h >= N then break end
		if not Fight.get(p) then
			clearCarry()
			setPower(BP / RATIO[band])
			if L.Roam.get(L.BOSS) then L.tp(ctx, L.nearBoss(ctx, L.BOSS)) end
			task.wait(0.6)
		else
			task.wait(0.1)
		end
	end
	local f = Fight.get(p)
	if f then Fight.finish(p, f, "run") end
	clearCarry()
	task.wait(0.6)
	local c, h, m = outcomes(fids)
	local n = c + h
	local share = n > 0 and math.floor(100 * c / n + 0.5) or -1
	print(("FAIR %s %s counters %d/%d (hit %d, moved %d; %d fights; wind-up %.2f s) %d%%"):format(cond, band, c, n, h, m, started, F.windupS(band, 0), share))
	table.insert(results, ("%s|%s|%d|%d|%d"):format(cond, band, c, n, m))
	return n
end

local conds = tostring(ARGS.conds or "redline:0:60:0")
for cond in conds:gmatch("[^,]+") do
	local mode, ms, fps, lag = cond:match("^(%a+):(%-?%d+):(%d+):(%d+)$")
	if mode then
		L.hook(ctx, "AutoRelease", mode)
		L.hook(ctx, "AutoMix", ms)
		L.hook(ctx, "FrameCap", tonumber(fps) < 60 and tonumber(fps) or nil)
		local lg = tonumber(lag)
		L.hook(ctx, "SendLag", lg > 0 and ("%d,%d"):format(math.max(0, lg - 50), lg + 50) or nil)
		-- W5-FIX-A (SF1): Studio's SendLag is invisible to GetNetworkPing; an honest phone is measured near its release-edge lag
		L.hook(ctx, "PingOverride", lg > 0 and (lg + 50) / 1000 or nil)
		task.wait(0.5)
		local total = 0
		for _, b in ipairs(F.BANDS) do total += runBand(cond, b.id) end
		L.check(ctx, ("%s: the attacks in all six bands resolved (%d)"):format(cond, total), total >= 6 * math.min(N, 3))
	else
		L.check(ctx, "condition parses: " .. cond, false)
	end
end
for _, k in ipairs({ "AutoRelease", "AutoMix", "FrameCap", "SendLag", "PingOverride", "NewcomerFights", "FightTimeS" }) do workspace:SetAttribute("HFB_" .. k, nil) end
task.wait(0.3)
setPower(power0)
for i = #restore, 1, -1 do local r = restore[i]; r[1][r[2]] = r[3] end
print("FAIRDATA " .. table.concat(results, ";"))
L.finish(ctx)
