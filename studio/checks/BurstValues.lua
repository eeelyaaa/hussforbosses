if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M1-16: burst values and fight tap counts (team/requirements/m1-core-loop-gate.md; build plan M1 exit check 3).
-- M3-03: moved from the ring to the release huss (m3-contract.md B, E; numbers sections 4 and 5). PLAY MODE, one call
-- per phase:
--   { phase = "a" }  the bag: one = 1, two = 4 (2/2), three = 8 (2/2/4) at 0 / 0.213 / 0.401 s; chained holds (each
--                    press queued in the busy time, released at the centre) one cycle apart: 1.66 s (Speed 1) and
--                    1.02 s (Speed 10), burst to burst on the server; then the all-three fight release counts at
--                    r = 0.5, 1, 1.5, 2, 3, 5 (ceil(1.25 r)) and each band's zoneMult.
--   { phase = "b" }  the all-two fight release counts at the same r (ceil(2.5 r)), and B22 on beats 1 and 2.
-- Every release is forged through Punch.huss (the Punch.Huss handler after Net's limiter) with the real client held
-- off at the limiter: the count is the server's damage rule; the client's bar is M3-04 / M3-07's.
-- Power is set on the session so r takes each value (Chomp Frog is 25): 50, 25, 16.67, 12.5, 8.34, 5.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Punch, Fight, Zones, Carry, Session, Net = L.Config, L.Punch, L.Fight, L.Zones, L.Carry, L.Session, L.Net
local s = L.s
local RunService = game:GetService("RunService")

local ctx = L.begin("BurstValues", ARGS)
local p = ctx.p
local plot = workspace.Plots.Plot1
local ringPart = workspace.Zones.Z1.Pads.Fixed.Ring
L.rootY(ctx)

local function now() return workspace:GetServerTimeNow() end
local function waitUntil(t) while now() < t do RunService.Heartbeat:Wait() end end
local function muteHuss()
	local lim = Config.Punch.RATE["Punch.Huss"]
	table.insert(ctx.conns, RunService.Heartbeat:Connect(function() for _ = 1, lim + 1 do Net.limitOk(p, "Punch.Huss", lim) end end))
end
local hseq = 810000
-- one release of this grade: the down (queued behind the busy time if one runs), the up at the grade's h
local function release(context, grade)
	hseq += 1
	local sq = hseq
	Punch.stats.lastHold[p.UserId] = nil
	Punch.huss(p, { seq = sq, phase = "down", at = now(), context = context })
	local hd = Punch.stats.lastHold[p.UserId]
	if not (hd and hd.accepted) then return nil, sq, hd end
	local z = hd.zone
	local h = if grade == "three" then z.centre elseif grade == "two" then z.centre - (z.w3 + z.w2) / 2 else 0.05
	waitUntil(hd.startAt + h)
	Punch.stats.lastResult[p.UserId] = nil
	Punch.huss(p, { seq = sq, phase = "up", at = hd.startAt + h })
	return Punch.stats.lastResult[p.UserId], sq, hd
end
local function setPower(v) ctx.expect = "check"; Session.set(p, "power", v); ctx.expect = nil end

local CASES = { -- r, Power, all-Good count ceil(2.5 r), all-Perfect count ceil(1.25 r), band
	{ 0.5, 50, 2, 1, "easy" }, -- r, Power, all-two count ceil(2.5 r), all-three count ceil(1.25 r), band
	{ 1, 25, 3, 2, "fair" },
	{ 1.5, 16.67, 4, 2, "hard" },
	{ 2, 12.5, 5, 3, "veryHard" },
	{ 3, 8.34, 8, 4, "brutal" },
	{ 5, 5, 13, 7, "impossible" },
}

local function bag()
	L.hook(ctx, "Wipe", true)
	task.wait(0.3)
	L.passesOff(ctx)
	L.tp(ctx, L.onPart(ctx, plot.BagPad))
	task.wait(0.6)
	muteHuss()
	task.wait(0.2)
	for _, g in ipairs({ { "one", { 1 }, 1 }, { "two", { 2, 2 }, 4 }, { "three", { 2, 2, 4 }, 8 } }) do
		local p0 = L.power(ctx)
		local r, sq = release("bag", g[1])
		task.wait(0.5)
		local beats = L.beatsOf(ctx, sq)
		if L.check(ctx, g[1] .. ": the release was accepted", r and r.accepted and r.grade == g[1], r and (tostring(r.grade) .. " " .. tostring(r.reason))) then
			local vals, times, ok = {}, {}, #beats == #g[2]
			for k, e in ipairs(beats) do
				table.insert(vals, s(e.value))
				table.insert(times, ("%.3f(+%.1f)"):format(e.due - e.t0, e.late * 1000))
				if e.value ~= g[2][k] or math.abs((e.due - e.t0) - Config.Punch.BEAT[k]) > 1e-6 or e.late < 0 or e.late > 0.020 then ok = false end
			end
			L.check(ctx, ("%s = %d: values %s at 0 / 0.213 / 0.401 s, each applied within 20 ms, +%d Power"):format(g[1], g[3], table.concat(g[2], "/"), g[3]), ok and L.power(ctx) - p0 == g[3], table.concat(vals, "/") .. " " .. table.concat(times, " "))
		end
		task.wait(0.9)
	end
	-- cycles: chained holds (each down sent during the busy time, released at the centre), burst t0 to t0
	for _, sp in ipairs({ { 1, 1.66 }, { 10, 1.02 } }) do
		ctx.expect = "hook"
		L.hook(ctx, "SetSpeed", sp[1])
		task.wait(0.4)
		ctx.expect = nil
		local sch = Punch.stats.lastSchedule[p.UserId]
		L.check(ctx, ("Speed %d: Punch.Schedule T %.2f, cycle %.2f"):format(sp[1], Config.Punch.T(sp[1]), sp[2]), sch and sch.speedLevel == sp[1] and math.abs(sch.T + sch.burstLen - sp[2]) < 1e-9, sch and s(sch.T))
		local t0s = {}
		for _ = 1, 4 do
			local r = release("bag", "three")
			if r and r.accepted then table.insert(t0s, r.t0) end
		end
		task.wait(0.5)
		if L.check(ctx, ("Speed %d: four threes in a row"):format(sp[1]), #t0s == 4, #t0s) then
			local gaps, ok = {}, true
			for k = 2, 4 do
				local g = t0s[k] - t0s[k - 1]
				table.insert(gaps, ("%.3f"):format(g))
				if math.abs(g - sp[2]) > 0.035 then ok = false end
			end
			L.check(ctx, ("Speed %d: one cycle = %.2f s burst to burst (+/- 35 ms)"):format(sp[1], sp[2]), ok, table.concat(gaps, ","))
		end
		task.wait(0.8)
	end
end

-- GATE-REBASE (2026-12-02): REL-FIGHT-1 (11-30) multiplies every punch's damage by Config.Fight.overPowerMult(r) = (1/r)^2.5 above
-- r 1, so a fight's burst count is ceil(maxHealth / (Power x units x dmgMult)) (units = what one burst is worth: HUSS_VALUE x
-- the hussies, the third counted BIG_MULT times: 8 for "three", 4 for "two"). At r <= 1 that is the old ceil(2.5 r) / ceil(1.25 r)
-- table (checked below); above r 1 it is computed from the config. A fight that would need more than the 24 s the loop allows
-- (the clock is 30 s; a perfect player cannot win from about r 2.5) plays CAP bursts, is checked against the formula, then ends.
local CAP = 3
local function unitsOf(grade)
	local nh = Config.Punch.HUSSIES[grade]
	return Config.Punch.HUSS_VALUE[grade] * (nh + (if nh >= 3 then Config.Punch.BIG_MULT - 1 else 0))
end
local function cycle10() return Config.Punch.T(10) + Config.Punch.BURST_LEN end

-- a fight with every release of one grade; returns accepted releases until the win, the fight's values, beats
local function fight(power, grade)
	setPower(power)
	if Carry.get(p) then Carry.lose(p, "check") end
	L.tp(ctx, L.nearBoss(ctx, "z1_anchor", ringPart)) -- the boss patrols: stand next to where it is now, every fight (M2-28)
	task.wait(0.05)
	local f = Fight.begin(p, "z1_anchor")
	if not f then return nil, Fight.canStart(p, "z1_anchor") end
	local fid = f.fightId
	local info = { ratio = f.ratio, band = f.band, zoneMult = f.zoneMult, health = f.health, bursts = 0, refused = 0, seqs = {} }
	info.dmgMult, info.power, info.maxHealth = f.dmgMult, f.playerPower, f.maxHealth
	info.N = math.ceil(f.maxHealth / (f.playerPower * unitsOf(grade) * f.dmgMult) - 1e-9)
	info.partial = info.N * cycle10() + 2 > 24
	local t0 = os.clock()
	while Fight.get(p) == f and os.clock() - t0 < 25 and not (info.partial and info.bursts >= CAP) do
		local r, sq = release("fight", grade)
		if r and r.accepted then info.bursts += 1; table.insert(info.seqs, sq) else info.refused += 1; task.wait(0.2) end
	end
	task.wait(0.45) -- beats 1..3 land within 0.401 s
	info.won = false
	for _, e in ipairs(Fight.stats.log) do if e.fightId == fid and e.kind == "win" then info.won = true end end
	info.beats = {}
	for _, e in ipairs(Fight.stats.log) do if e.fightId == fid and e.kind == "beat" then table.insert(info.beats, e) end end
	info.hearts = f.hearts
	info.healthLeft = f.health
	if Fight.get(p) == f then Fight.finish(p, f, "run"); task.wait(0.05) end -- a partial fight ends here (a "run": that pad is closed 5 s)
	if Carry.get(p) then Carry.lose(p, "check") end
	return info
end

local function fights(grade, idx)
	L.hook(ctx, "Wipe", true)
	task.wait(0.3)
	L.hook(ctx, "PadFastBack", 0)
	L.passesOff(ctx)
	Session.set(p, "speedLevel", 10)
	L.tp(ctx, L.nearBoss(ctx, "z1_anchor", ringPart)) -- next to where the boss patrols now (M2-28)
	muteHuss()
	task.wait(0.5)
	for _, c in ipairs(CASES) do
		local info, why = fight(c[2], grade)
		if L.check(ctx, ("r=%s (Power %s): the fight starts"):format(s(c[1]), s(c[2])), info ~= nil, why) then
			local band = Config.Fight.band(info.ratio)
			L.check(ctx, ("r=%s: band %s, zoneMult %s"):format(s(c[1]), c[5], s(Config.Fight.ZONE_MULT[c[5]])),
				info.band == c[5] and band.id == c[5] and info.zoneMult == Config.Fight.ZONE_MULT[c[5]], ("r=%.4f %s %s"):format(info.ratio, info.band, s(info.zoneMult)))
			-- the old table is the REL-FIGHT-1 formula at r <= 1 (mult 1 exactly)
			if c[1] <= 1 then
				L.check(ctx, ("r=%s: at or under the boss's Power the damage is not cut (x%s) and the old count %d holds"):format(s(c[1]), s(info.dmgMult), c[idx]), info.dmgMult == 1 and info.N == c[idx], ("N %d mult %s"):format(info.N, s(info.dmgMult)))
			else
				local want = Config.Fight.overPowerMult(info.ratio)
				L.check(ctx, ("r=%s: REL-FIGHT-1 cut x(1/r)^%s = %.4f"):format(s(c[1]), s(Config.Fight.OVERPOWER.EXP), want), math.abs(info.dmgMult - want) < 1e-9, s(info.dmgMult))
			end
			if not info.partial then
				L.check(ctx, ("r=%s: all-%s wins in %d bursts (ceil(health / Power / %d / x%.4f))"):format(s(c[1]), grade, info.N, unitsOf(grade), info.dmgMult), info.won and info.bursts == info.N and info.hearts == 3,
					("won %s, bursts %d (want %d), refused %d, hearts %s"):format(tostring(info.won), info.bursts, info.N, info.refused, s(info.hearts)))
			else
				local d = info.power * unitsOf(grade) * info.dmgMult
				local drop = info.maxHealth - info.healthLeft
				L.check(ctx, ("r=%s: needs %d bursts = %.0f s at Speed 10 (clock %d s; r 2 with two-grade is 29.6 s, a win with no refused burst and no margin; r 3 and up are far past it): not played out, 3 bursts checked"):format(s(c[1]), info.N, info.N * cycle10(), Config.Fight.TIME.LIMIT_S), info.N * cycle10() > 22, ("N %d x %.2f"):format(info.N, cycle10()))
				L.check(ctx, ("r=%s: %d bursts took %.2f of the bar (each x%.4f), not the old %d-burst win"):format(s(c[1]), info.bursts, info.bursts * d, info.dmgMult, c[idx]),
					info.bursts == CAP and not info.won and math.abs(drop - info.bursts * d) < 0.01 * info.bursts * d, ("drop %.2f want %.2f, won %s"):format(drop, info.bursts * d, tostring(info.won)))
				task.wait(Config.Fight.PAD_COOLDOWN_S + 0.2) -- the ended fight closed that pad
			end
		end
		task.wait(0.1)
	end
	return true
end

-- the fights' setup on its own (phase b2 runs B22 without the tap counts first)
local function fights2setup()
	L.hook(ctx, "Wipe", true)
	task.wait(0.3)
	L.hook(ctx, "PadFastBack", 0)
	L.passesOff(ctx)
	Session.set(p, "speedLevel", 10)
	muteHuss()
	task.wait(0.5)
end

local function b22()
	-- boss health 250: a two at Power 125 (250 on beat 1), a two at 62.5 (125 + 125), a three at 62.5 (empties on beat 2)
	for _, case in ipairs({ { 125, 1, "two" }, { 62.5, 2, "two" }, { 62.5, 2, "three" } }) do
		local info = fight(case[1], case[3])
		local nh = Config.Punch.HUSSIES[case[3]]
		if L.check(ctx, ("B22 %s, beat %d (Power %s): the fight starts"):format(case[3], case[2], s(case[1])), info ~= nil) then
			local list = {}
			for _, e in ipairs(info.beats) do table.insert(list, ("%d:%s%s"):format(e.n, s(e.health), e.won and "W" or "")) end
			local lastBeat = info.beats[#info.beats]
			local sq = info.seqs[#info.seqs]
			local after = {}
			for _, e in ipairs(L.beatsOf(ctx, sq)) do if e.n > case[2] then table.insert(after, tostring(e.contact) .. "/" .. s(e.value)) end end
			L.check(ctx, ("B22: one burst, the bar empties on punch %d, %d Fight.Beat sent"):format(case[2], case[2]), info.won and info.bursts == 1 and #info.beats == case[2] and lastBeat.won and lastBeat.n == case[2], table.concat(list, " "))
			L.check(ctx, ("B22: hussies after %d made no contact and dealt nothing"):format(case[2]), #after == nh - case[2] and not table.concat(after, ","):find("true"), table.concat(after, ","))
		end
	end
end

local ok, err = xpcall(function()
	-- M3-03: each half also runs on its own (a1, a2, b1, b2), as the MCP play call times out near 60 s
	local ph = ARGS.phase
	if ph == "b" or ph == "b1" then fights("two", 3) end
	if ph == "b" or ph == "b2" then if ph == "b2" then fights2setup() end; b22() end
	if ph == "a" or ph == "a1" or ph == nil then bag() end
	if ph == "a" or ph == "a2" or ph == nil then fights("three", 4) end
end, debug.traceback)
if not ok then L.check(ctx, "the check ran without a script error", false, tostring(err):sub(1, 500)) end
L.finish(ctx)
