if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-03: the release huss on the server (team/requirements/m3-contract.md B, C, E, F, G, H; numbers
-- m3-release-huss-numbers.md). PLAY MODE, one call per phase (each under the MCP's ~90 s play-call limit):
--   { phase = "a" }  pure: Config.Punch.zone against the numbers' tables (bag 7 Powers x 5 rebirth columns, fight 6
--                    bands x 4 Powers, barEnd, the Speed 10 fit), judge at every zone edge, busyAfter. Live bag
--                    (forged edges): tap / perfect / near / far / late / over (expiry), values 1 / 8 / 4 / 1, beats
--                    at BEAT, grades at the live zone edges, funnel marks (hand), Speed 10 T, Power and rebirths in
--                    the zone the server sends.
--   { phase = "b" }  rules: holding, seq, place, malformed shapes, noHold, a press during the busy time (kept, starts
--                    at the busy end), both edges inside it ('busy'), a forged early release past HOLD_SLACK_S (the
--                    receipt hold, holdMismatch) and one inside it (the cheat ceiling), at out of bounds, the gap rule
--                    ('rate', with RATE_TOLERANCE raised for one up), Net's 8 a second, mashing for 6 s.
--   { phase = "c" }  fights: zoneMult in Fight.State and the hold zone, a slot with no press = Miss ('stall') at
--                    barEnd + 0.5 s, a held press is never a Miss (expiry instead), damage x1 / x4 / x8, win on the
--                    emptying beat, a one-huss heart from Hard up ('one') but not at Fair or Easy, a bag down in a
--                    fight 'place', fight start cancels a bag hold, fight end cancels a fight hold.
--   { phase = "d" }  auto: 'pass' without the pass, 'place' in a fight, an auto hold is exactly two (Auto) / three
--                    (Perfect Auto) at any h past its minimum hold (an earlier up is graded by the receipt hold, SF3), the auto rate, takeover = better of hand and auto, auto marks no funnel,
--                    Power a second at Speed 1 (two 2.41, three 4.82, within 1%), death cancels a hold.
--   { phase = "d2" } SF3 (M3-06): forged Perfect Auto ups 0.05 s after the down are graded by the receipt hold (one),
--                    their Power a second stays at or under the honest 4.82, an early takeover tap is one too.
--   { phase = "e" }  the real client (M3-04): AutoRelease perfect / near / far / tap / over / double and SendLag, read
--                    from the server's results. If the client sends no Punch.Huss in 6 s the phase reports UNVERIFIED
--                    (M3-04 not landed in this place) instead of FAIL. Split in two for the MCP's ~60 s limit:
--   { phase = "e" }  perfect (first release is three), near, far.   { phase = "e2" }  tap, over, double, SendLag.
-- Forged edges go through Punch.huss (the handler after Net's limiter, contract H) while the real client's Punch.Huss
-- is held off at the limiter (phases a to d). Every phase forces every pass off first (PassOwned; lesson M2-10), and
-- clears hooks and Config overrides at the end. Installed into ServerStorage.TmpChecks next to CheckLib.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Punch, Fight, Carry, Session, Net, Bag = L.Config, L.Punch, L.Fight, L.Carry, L.Session, L.Net, L.Bag
local RunService = game:GetService("RunService")
local SSS = game:GetService("ServerScriptService")
local Funnel = require(SSS.Systems.Funnel)
local AutoPunch = require(SSS.Systems.AutoPunch)
local s = L.s

local ctx = L.begin("Huss", ARGS)
local p = ctx.p
local plot = workspace.Plots.Plot1
local ringPart = workspace.Zones.Z1.Pads.Fixed.Ring
L.rootY(ctx)
local P, F = Config.Punch, Config.Fight
local SV = Config.Bag.STRENGTH_VALUE

local restore = {} -- Config overrides, put back at the end
local function override(tbl, key, v)
	table.insert(restore, { tbl, key, tbl[key] })
	tbl[key] = v
end

local function now() return workspace:GetServerTimeNow() end
local function waitUntil(t)
	while now() < t do RunService.Heartbeat:Wait() end
end
local function near(a, b, tol) return typeof(a) == "number" and typeof(b) == "number" and math.abs(a - b) <= (tol or 1e-6) end
local function ms(x) return math.floor(x * 1000 + 0.5) end
local function setPower(v) ctx.expect = "check"; Session.set(p, "power", v); ctx.expect = nil end
local function clearCarry() if Carry.get(p) then Carry.lose(p, "check") end; task.wait(0.05) end

-- the real client's Punch.Huss held off at Net's limiter (refilled every Heartbeat, as L.muteClient does for Report)
local hussMute
local function mute(on)
	if on and not hussMute then
		local lim = P.RATE["Punch.Huss"]
		hussMute = RunService.Heartbeat:Connect(function()
			for _ = 1, lim + 1 do Net.limitOk(p, "Punch.Huss", lim) end
		end)
		table.insert(ctx.conns, hussMute)
		task.wait(0.1)
	elseif not on and hussMute then
		hussMute:Disconnect()
		hussMute = nil
		task.wait(1.1)
	end
end

local seqN = 700000
local uid = p.UserId
local function down(context, extra)
	seqN += 1
	local pl = { seq = seqN, phase = "down", at = now(), context = context }
	for k, v in pairs(extra or {}) do pl[k] = v end
	Punch.stats.lastHold[uid] = nil
	Punch.huss(p, pl)
	return Punch.stats.lastHold[uid], seqN
end
local function up(sq, at, extra)
	local pl = { seq = sq, phase = "up", at = at or now() }
	for k, v in pairs(extra or {}) do pl[k] = v end
	Punch.stats.lastResult[uid] = nil
	Punch.huss(p, pl)
	return Punch.stats.lastResult[uid]
end
-- a hold of h seconds (claimed exact: the up is stamped hold start + h, sent when the server clock reaches it)
local function hold(context, h, extra)
	local hd, sq = down(context, extra)
	if not (hd and hd.accepted) then return nil, hd, sq end
	local target = hd.startAt + h
	waitUntil(target)
	return up(sq, target, extra), hd, sq
end
-- waits for the busy time to end and every beat to land
local function idle(extra)
	local st = Punch.state(p)
	if st then waitUntil(math.max(st.busyEndRx, st.busyEndAt) + (extra or 0.03)) end
	L.waitFor(function() local t = Punch.state(p); return t == nil or #t.bursts == 0 end, 2)
end
local function logFor(sq)
	local out = {}
	for _, e in ipairs(Punch.stats.log) do if e.userId == uid and e.seq == sq then table.insert(out, e) end end
	table.sort(out, function(a, b) return a.n < b.n end)
	return out
end
local function setup(power)
	L.hook(ctx, "Wipe", true)
	task.wait(0.3)
	L.passesOff(ctx)
	clearCarry()
	if power then setPower(power) end
	L.tp(ctx, L.onPart(ctx, plot.BagPad))
	task.wait(0.4)
	mute(true)
	task.wait(0.5)
end
local function powerDelta(fn)
	local p0 = L.power(ctx)
	local r, hd, sq = fn()
	L.waitFor(function() local t = Punch.state(p); return t and #t.bursts == 0 end, 1)
	return L.power(ctx) - p0, r, hd, sq
end

-- ------------------------------------------------------------------ phase a: numbers and the bag
local BAG_TABLE = { -- Power, then { w3, w2 } at 0, 1, 3, 5, 10 rebirths (numbers section 3)
	{ 25, { { 80, 200 }, { 84, 210 }, { 92, 230 }, { 100, 250 }, { 120, 300 } } },
	{ 250, { { 68, 170 }, { 71, 179 }, { 78, 196 }, { 85, 213 }, { 102, 255 } } },
	{ 2500, { { 58, 145 }, { 61, 152 }, { 67, 166 }, { 72, 181 }, { 87, 217 } } },
	{ 25000, { { 49, 123 }, { 52, 129 }, { 57, 141 }, { 61, 154 }, { 74, 184 } } },
	{ 250000, { { 42, 104 }, { 44, 110 }, { 48, 120 }, { 52, 131 }, { 63, 157 } } },
	{ 2500000, { { 36, 89 }, { 37, 93 }, { 41, 102 }, { 44, 111 }, { 53, 133 } } },
	{ 10000000, { { 35, 88 }, { 37, 92 }, { 40, 101 }, { 44, 109 }, { 53, 131 } } },
}
local REBIRTHS = { 0, 1, 3, 5, 10 }
local FIGHT_TABLE = { -- band, then { w3, w2 } at Power 25, 2,500, 25,000, 2.5M (numbers section 5)
	{ "easy", { { 92, 230 }, { 66, 166 }, { 56, 141 }, { 41, 102 } } },
	{ "fair", { { 80, 200 }, { 58, 145 }, { 49, 123 }, { 36, 89 } } },
	{ "hard", { { 60, 150 }, { 43, 108 }, { 37, 92 }, { 27, 77 } } },
	{ "veryHard", { { 48, 120 }, { 35, 87 }, { 30, 80 }, { 25, 75 } } },
	{ "brutal", { { 38, 96 }, { 28, 78 }, { 25, 75 }, { 25, 75 } } },
	{ "impossible", { { 32, 82 }, { 25, 75 }, { 25, 75 }, { 25, 75 } } },
}

local function numbers()
	-- the bag table: within 1 ms of the paper (the paper rounds each step)
	local bad, n = {}, 0
	for _, row in ipairs(BAG_TABLE) do
		for i, want in ipairs(row[2]) do
			local z = P.zone(row[1], REBIRTHS[i], 1)
			n += 1
			if math.abs(z.w3 * 1000 - want[1]) > 1 or math.abs(z.w2 * 1000 - want[2]) > 1 then
				table.insert(bad, ("P%s r%d %.1f/%.1f want %d/%d"):format(s(row[1]), REBIRTHS[i], z.w3 * 1000, z.w2 * 1000, want[1], want[2]))
			end
		end
	end
	L.check(ctx, ("zone sizes, bag: %d cells (7 Powers x 0/1/3/5/10 rebirths) match the numbers' table within 1 ms"):format(n), #bad == 0, table.concat(bad, "; "))
	-- Power narrows, rebirths widen (monotone), floors hold
	local z0, zHi, zR = P.zone(0, 0, 1), P.zone(1e12, 0, 1), P.zone(1e12, 50, 1)
	L.check(ctx, "Power 0 = Power 25 (80/200); Power 1e12 sits on the 35 ms floor; rebirths cap at 10 (+50%)",
		ms(z0.w3) == 80 and ms(z0.w2) == 200 and near(zHi.w3, 0.035) and near(zR.w3, 0.0525), ("%d/%d, %s, %s"):format(ms(z0.w3), ms(z0.w2), s(zHi.w3), s(zR.w3)))
	bad, n = {}, 0
	local powers = { 25, 2500, 25000, 2500000 }
	for _, row in ipairs(FIGHT_TABLE) do
		for i, want in ipairs(row[2]) do
			local z = P.zone(powers[i], 0, 1, F.ZONE_MULT[row[1]], F.W3_FLOOR_MS)
			n += 1
			if math.abs(z.w3 * 1000 - want[1]) > 1 or math.abs(z.w2 * 1000 - want[2]) > 1 then
				table.insert(bad, ("%s P%s %.1f/%.1f want %d/%d"):format(row[1], s(powers[i]), z.w3 * 1000, z.w2 * 1000, want[1], want[2]))
			end
		end
	end
	L.check(ctx, ("zone sizes, fights: %d cells (6 bands x 4 Powers) match the numbers' table within 1 ms, floor 25 ms"):format(n), #bad == 0, table.concat(bad, "; "))
	local zb1, zb10, zf10 = P.zone(1e9, 0, 1), P.zone(1e9, 0, 10), P.zone(25, 0, 10)
	L.check(ctx, "barEnd at the floor: 1.365 s at Speed 1, 0.557 s at Speed 10 (paper 1.37 / 0.56)", near(zb1.barEnd, 1.365, 0.001) and near(zb10.barEnd, 0.5575, 0.001), s(zb1.barEnd) .. " / " .. s(zb10.barEnd))
	L.check(ctx, "Speed 10 fit: w2 <= T - TAP_MAX - 50 ms (180 ms), w3 80 ms kept", ms(zf10.w2) == 180 and ms(zf10.w3) == 80 and near(zf10.T, 0.41), ("%d/%d T %s"):format(ms(zf10.w3), ms(zf10.w2), s(zf10.T)))
	L.check(ctx, "Speed changes T (1.05 .. 0.41) and never the zone widths in ms", near(P.zone(25, 0, 1).w3, P.zone(25, 0, 5).w3) and near(P.T(1), 1.05) and near(P.T(10), 0.41) and near(P.CYCLE(1), 1.66))

	-- judge at the zone edges (bag, Power 25, Speed 1: centre 1.05, w3 0.080, w2 0.200, barEnd 1.365)
	local z = P.zone(25, 0, 1)
	local c, e = z.centre, 0.0005
	local cases = {
		{ 0, "one", "tap" }, { P.TAP_MAX_S - e, "one", "tap" }, { P.TAP_MAX_S + e, "one", "early" },
		{ c - z.w2 - e, "one", "early" }, { c - z.w2 + e, "two", "zone" }, { c - z.w3 - e, "two", "zone" }, { c - z.w3 + e, "three", "zone" },
		{ c, "three", "zone" }, { c + z.w3 - e, "three", "zone" }, { c + z.w3 + e, "two", "zone" }, { c + z.w2 - e, "two", "zone" },
		{ c + z.w2 + e, "one", "late" }, { z.barEnd - e, "one", "late" }, { z.barEnd, "one", "over" }, { 9, "one", "over" },
	}
	bad = {}
	for _, cs in ipairs(cases) do
		local g, how = P.judge(cs[1], z)
		if g ~= cs[2] or how ~= cs[3] then table.insert(bad, ("h=%.4f %s/%s want %s/%s"):format(cs[1], g, how, cs[2], cs[3])) end
	end
	L.check(ctx, ("judge at every edge (%d cases: tap, early, the near and perfect edges both sides, late, over)"):format(#cases), #bad == 0, table.concat(bad, "; "))
	L.check(ctx, "busy: one = 0.5 x CYCLE (0.83 s Speed 1, 0.51 s Speed 10), two/three = 0.61; values 1 / 2+2 / 2+2+4",
		near(P.busyAfter("one", 1), 0.83) and near(P.busyAfter("one", 10), 0.51) and P.busyAfter("two", 1) == 0.61 and P.busyAfter("three", 10) == 0.61
			and P.HUSS_VALUE.one == 1 and P.HUSS_VALUE.two == 2 and P.HUSS_VALUE.three == 2 and P.BIG_MULT == 2)
	L.check(ctx, "Punch.Huss rate 20 a second (Net and Config agree; NET-RATE-1)", Net.rateFor("Punch", "Huss") == 20 and P.RATE["Punch.Huss"] == 20)
end

local function phaseA()
	numbers()
	setup(0)
	local sv = SV(1)
	L.check(ctx, "setup: a wiped profile (FirstBagPunch and FirstPerfectLanded not yet marked)", not Funnel.has(p, "FirstBagPunch") and not Funnel.has(p, "FirstPerfectLanded"))

	-- tap
	local d, r, hd, sq = powerDelta(function() return hold("bag", 0.08) end)
	L.check(ctx, "Punch.Hold answers the down: accepted, startAt = the press (idle), zone 80/200 ms, barEnd 1.365",
		hd and hd.accepted and hd.zone and ms(hd.zone.w3) == 80 and ms(hd.zone.w2) == 200 and near(hd.zone.barEnd, 1.365, 0.001), hd and hd.zone and ("%d/%d"):format(ms(hd.zone.w3), ms(hd.zone.w2)))
	L.check(ctx, "tap (0.08 s): grade one, how tap, 1 huss, gains {1}, +1 Power", r and r.accepted and r.grade == "one" and r.how == "tap" and r.hussies == 1 and #r.gains == 1 and r.gains[1] == sv and near(d, sv), r and ("%s/%s +%s"):format(tostring(r.grade), tostring(r.how), s(d)))
	L.check(ctx, "funnel: FirstBagPunch on the first accepted hand bag release (a tap)", Funnel.has(p, "FirstBagPunch") and not Funnel.has(p, "FirstPerfectLanded"))
	L.check(ctx, "Result.busyUntil = release + one-huss busy (0.83 s)", r and near(r.busyUntil - (hd.startAt + 0.08), 0.83, 0.002), r and s(r.busyUntil - (hd.startAt + 0.08)))
	idle()

	-- perfect
	d, r, hd, sq = powerDelta(function() return hold("bag", 1.05) end)
	local beats = logFor(sq)
	local beatOk = #beats == 3
	for i, b in ipairs(beats) do
		if math.abs((b.appliedAt - b.t0) - P.BEAT[i]) > 0.04 or b.grade ~= "three" then beatOk = false end
	end
	L.check(ctx, "perfect (h = T): grade three, PERFECT zone, 3 hussies, gains 2/2/4, +8 Power, offMs 0", r and r.grade == "three" and r.how == "zone" and r.hussies == 3 and table.concat(r.gains, ",") == "2,2,4" and near(d, 8 * sv) and near(r.offMs, 0, 1), r and ("%s +%s off %s"):format(tostring(r.grade), s(d), s(r.offMs)))
	L.check(ctx, "the three beats apply on the Heartbeat queue at t0 + 0 / 0.213 / 0.401 (within 40 ms), logged with grade and offMs", beatOk and beats[1].offMs ~= nil, #beats)
	L.check(ctx, "funnel: FirstPerfectLanded on the first hand three", Funnel.has(p, "FirstPerfectLanded"))
	L.check(ctx, "busy after a three = 0.61 s", r and near(r.busyUntil - (hd.startAt + 1.05), 0.61, 0.002))
	idle()

	-- near (centre - (w3 + w2) / 2), far (centre - w2 - 0.05), late (centre + w2 + 0.05)
	d, r = powerDelta(function() return hold("bag", 1.05 - 0.14) end)
	L.check(ctx, "near (h = centre - (w3+w2)/2 = 0.91): two hussies, gains 2/2, +4", r and r.grade == "two" and r.hussies == 2 and table.concat(r.gains, ",") == "2,2" and near(d, 4 * sv), r and ("%s +%s"):format(tostring(r.grade), s(d)))
	idle()
	d, r = powerDelta(function() return hold("bag", 1.05 - 0.2 - 0.05) end)
	L.check(ctx, "far (h = centre - w2 - 0.05 = 0.80): one huss, how early, +1", r and r.grade == "one" and r.how == "early" and near(d, sv), r and ("%s/%s +%s"):format(tostring(r.grade), tostring(r.how), s(d)))
	idle()
	d, r = powerDelta(function() return hold("bag", 1.05 + 0.2 + 0.05) end)
	L.check(ctx, "late (h = centre + w2 + 0.05 = 1.30 < barEnd): one huss, how late", r and r.grade == "one" and r.how == "late" and near(d, sv), r and ("%s/%s"):format(tostring(r.grade), tostring(r.how)))
	idle()

	-- live edges: 5 ms inside and outside the perfect zone, late side
	_, r = powerDelta(function() return hold("bag", 1.05 + 0.080 - 0.005) end)
	local inside = r and r.grade
	idle()
	_, r = powerDelta(function() return hold("bag", 1.05 + 0.080 + 0.005) end)
	L.check(ctx, "live zone edge: centre + w3 - 5 ms = three, centre + w3 + 5 ms = two", inside == "three" and r and r.grade == "two", tostring(inside) .. " / " .. tostring(r and r.grade))
	idle()

	-- over: no up; the server resolves at startAt + barEnd + 0.25
	local e0, p0 = Punch.stats.expired, L.power(ctx)
	hd = down("bag")
	local t0 = now()
	local res = L.waitFor(function() local x = Punch.stats.lastResult[uid]; return x and x.seq == hd.seq and x end, 3)
	local dt = now() - t0
	L.check(ctx, ("over (no release): the server's expiry at barEnd + 0.25 = %.3f s: accepted, one, how over, +1"):format(1.365 + 0.25),
		res and res.accepted and res.grade == "one" and res.how == "over" and Punch.stats.expired == e0 + 1 and near(dt, 1.615, 0.05) and near(L.power(ctx) - p0, sv), res and ("%.3f s %s/%s"):format(dt, tostring(res.grade), tostring(res.how)))
	idle()

	-- Speed 10: T 0.41, zone widths in ms unchanged
	L.hook(ctx, "SetSpeed", 10)
	task.wait(0.3)
	local sch = Punch.stats.lastSchedule[uid]
	L.check(ctx, "Speed 10: Punch.Schedule re-sent with T 0.41, oneBusy 0.51, context bag", sch and near(sch.T, 0.41) and near(sch.oneBusy, 0.51) and sch.context == "bag", sch and s(sch.T))
	setPower(0)
	d, r, hd = powerDelta(function() return hold("bag", 0.41) end)
	L.check(ctx, "Speed 10 perfect at h = 0.41 (Power 0): three; the zone is 80/180 ms (the fit) and barEnd T + w2 + 60 ms = 0.65", r and r.grade == "three" and hd and ms(hd.zone.w3) == 80 and ms(hd.zone.w2) == 180 and near(hd.zone.barEnd, 0.65, 0.001), hd and ("%d/%d %s %s"):format(ms(hd.zone.w3), ms(hd.zone.w2), s(hd.zone.barEnd), tostring(r and r.grade)))
	idle()
	L.hook(ctx, "SetSpeed", 1)
	task.wait(0.2)

	-- Power and rebirths in the zone the server sends at the press
	setPower(2500)
	_, r, hd = powerDelta(function() return hold("bag", 1.05 + 0.070) end)
	L.check(ctx, "Power 2,500: Punch.Hold zone 58/145 ms; h = centre + 70 ms is two (it would be three at Power 0)", hd and ms(hd.zone.w3) == 58 and ms(hd.zone.w2) == 145 and r and r.grade == "two", hd and ("%d/%d %s"):format(ms(hd.zone.w3), ms(hd.zone.w2), tostring(r and r.grade)))
	idle()
	L.hook(ctx, "SetRebirths", 5)
	task.wait(0.3)
	sch = Punch.stats.lastSchedule[uid]
	_, r, hd = powerDelta(function() return hold("bag", 1.05 + 0.070) end)
	L.check(ctx, "5 rebirths at Power 2,500: zone 72/181 ms (+25%), Schedule re-sent on the rebirth change, the same h is three", hd and ms(hd.zone.w3) == 72 and ms(hd.zone.w2) == 181 and r and r.grade == "three" and sch and ms(sch.w3) == 72,
		hd and ("%d/%d %s"):format(ms(hd.zone.w3), ms(hd.zone.w2), tostring(r and r.grade)))
	idle()
	L.hook(ctx, "SetRebirths", 0)
	task.wait(0.2)
	L.authority(ctx, 0, "phase a")
end

-- ------------------------------------------------------------------ phase b: the rules
local function phaseB()
	setup(0)
	local d0 = Punch.stats.dropped
	-- malformed shapes: each dropped, none answered
	local bads = {
		{ seq = 1, phase = "sideways", at = now(), context = "bag" },
		{ seq = 2, phase = "down", at = 0 / 0, context = "bag" },
		{ seq = -1, phase = "down", at = now(), context = "bag" },
		{ seq = 3, phase = "down", at = now(), context = "bag", auto = "yes" },
		{ seq = 4, phase = "down", at = now() },
		{ seq = 5, phase = "up", at = now(), takeover = 1 },
		{ seq = 2.5, phase = "down", at = now(), context = "bag" },
		{ seq = 6, phase = "down", at = now(), context = "ring" },
	}
	Punch.stats.lastHold[uid] = nil
	for _, b in ipairs(bads) do Punch.huss(p, b) end
	L.check(ctx, ("malformed payloads (%d: phase, NaN at, negative / float seq, auto not boolean, no context, bad takeover, unknown context) dropped unanswered"):format(#bads),
		Punch.stats.dropped == d0 + #bads and Punch.stats.lastHold[uid] == nil, Punch.stats.dropped - d0)

	-- up with no hold: dropped, counted noHold, unanswered
	local nh = Punch.stats.noHold
	local rr = up(123)
	L.check(ctx, "an up with no open hold: dropped (noHold), unanswered", rr == nil and Punch.stats.noHold == nh + 1)

	-- double down: the second refused 'holding'; an up for the wrong seq is noHold; the right one closes it
	local h1, s1 = down("bag")
	local h2 = down("bag")
	L.check(ctx, "double (two downs, no up): the second refused 'holding'", h1 and h1.accepted and h2 and not h2.accepted and h2.reason == "holding", h2 and h2.reason)
	nh = Punch.stats.noHold
	rr = up(s1 + 1)
	L.check(ctx, "an up for another seq while a hold is open: noHold, the hold stays", rr == nil and Punch.stats.noHold == nh + 1 and Punch.state(p).hold ~= nil)
	task.wait(0.05)
	rr = up(s1)
	L.check(ctx, "the right seq closes it (a tap)", rr and rr.accepted and rr.grade == "one")
	idle()
	-- seq not greater than the last accepted down's
	seqN = s1 - 1
	local hs = down("bag")
	seqN = s1 + 10
	L.check(ctx, "a down whose seq is not greater than the last accepted down's: refused 'seq'", hs and not hs.accepted and hs.reason == "seq", hs and hs.reason)

	-- place: a fight down with no fight; a bag down off the pad
	local hp = down("fight")
	L.check(ctx, "a 'fight' down with no fight running: refused 'place'", hp and not hp.accepted and hp.reason == "place", hp and hp.reason)
	L.tp(ctx, L.onPart(ctx, plot.BagPad, 25, 0))
	task.wait(0.15)
	hp = down("bag")
	L.check(ctx, "a 'bag' down off the own bag pad: refused 'place'", hp and not hp.accepted and hp.reason == "place", hp and hp.reason)
	-- leaving the pad mid-hold: the up is 'cancelled'
	L.tp(ctx, L.onPart(ctx, plot.BagPad))
	task.wait(0.15)
	local hc, sc = down("bag")
	L.tp(ctx, L.onPart(ctx, plot.BagPad, 25, 0))
	task.wait(0.15)
	local p0 = L.power(ctx)
	rr = up(sc)
	L.check(ctx, "off the pad between down and up: the up is 'cancelled', no punch", hc and hc.accepted and rr and not rr.accepted and rr.reason == "cancelled" and L.power(ctx) == p0, rr and rr.reason)
	L.tp(ctx, L.onPart(ctx, plot.BagPad))
	task.wait(0.2)
	idle()

	-- a press during the busy time is kept: its hold starts at the busy end
	local rt, ht = hold("bag", 0.05)
	task.wait(0.1)
	local he, se = down("bag")
	local busyEnd = rt and rt.busyUntil
	L.check(ctx, "early (a down 0.1 s into the one-huss busy): accepted, startAt = busy end (0.83 s after the release)", he and he.accepted and busyEnd and near(he.startAt, busyEnd, 0.002) and near(he.startAt - (ht.startAt + 0.05), 0.83, 0.003), he and busyEnd and s(he.startAt - busyEnd))
	waitUntil(he.startAt + 1.05)
	p0 = L.power(ctx)
	rr = up(se, he.startAt + 1.05)
	task.wait(0.45)
	L.check(ctx, "the queued hold judged from the busy end: h = 1.05 = three, +8 (heldS 1.050)", rr and rr.grade == "three" and near(rr.heldS, 1.05, 0.001) and near(L.power(ctx) - p0, 8), rr and s(rr.heldS))
	idle()

	-- both edges inside the busy time: 'busy', no punch
	hold("bag", 0.05)
	task.wait(0.1)
	local hb, sb = down("bag")
	task.wait(0.2)
	p0 = L.power(ctx)
	rr = up(sb)
	L.check(ctx, "down and up both inside the busy time: Result 'busy', no punch, the hold closed", hb and hb.accepted and rr and not rr.accepted and rr.reason == "busy" and L.power(ctx) == p0 and Punch.state(p).hold == nil, rr and rr.reason)
	idle()

	-- a forged early release: really held 1.30 s, claims 1.05 (0.25 s off, past HOLD_SLACK_S): judged on receipt
	local mm = Punch.stats.holdMismatch
	local hf, sf = down("bag")
	waitUntil(hf.startAt + 1.30)
	rr = up(sf, hf.startAt + 1.05)
	L.check(ctx, "forged early release (held 1.30 s, claims 1.05 s): the server judges its receipt hold (one, late), holdMismatch +1, not refused",
		rr and rr.accepted and rr.grade == "one" and rr.how == "late" and Punch.stats.holdMismatch == mm + 1 and near(rr.heldS, 1.30, 0.04), rr and ("%s/%s %s"):format(tostring(rr.grade), tostring(rr.how), s(rr.heldS)))
	idle()
	-- inside the slack (held 1.15, claims 1.05): the claim stands (the cheat ceiling M3-06 confirms)
	mm = Punch.stats.holdMismatch
	hf, sf = down("bag")
	waitUntil(hf.startAt + 1.15)
	rr = up(sf, hf.startAt + 1.05)
	L.check(ctx, "a claim 0.10 s off the receipt hold (inside HOLD_SLACK_S 0.15) stands: three, no mismatch (the bounded cheat, contract F7)", rr and rr.grade == "three" and Punch.stats.holdMismatch == mm, rr and rr.grade)
	idle()
	-- at out of the sanity window: the receipt time is used
	hf, sf = down("bag", { at = now() + 5 })
	L.check(ctx, "a down stamped 5 s in the future: the receipt time is used (startAt = now)", hf and hf.accepted and near(hf.startAt, now(), 0.05), hf and s(hf.startAt - now()))
	waitUntil(hf.startAt + 1.05)
	rr = up(sf, now() - 3)
	L.check(ctx, "an up stamped 3 s in the past: the receipt time is used (h about 1.05 = three)", rr and rr.grade == "three" and near(rr.heldS, 1.05, 0.04), rr and s(rr.heldS))
	idle()

	-- the gap rule: RATE_TOLERANCE raised to 3 for one up ( 3 x (0.61 + 0.97) = 4.7 s needed) -> 'rate'
	override(P, "RATE_TOLERANCE", 3)
	p0 = L.power(ctx)
	rr = hold("bag", 1.05)
	P.RATE_TOLERANCE = 0.75
	L.check(ctx, "gap rule: an up sooner than RATE_TOLERANCE x (busy + minHold) after the last release: 'rate', no punch, hold closed", rr and not rr.accepted and rr.reason == "rate" and L.power(ctx) == p0 and Punch.state(p).hold == nil, rr and rr.reason)
	idle()
	rr = hold("bag", 1.05)
	L.check(ctx, "with RATE_TOLERANCE back at 0.75 the same hold lands (three)", rr and rr.accepted and rr.grade == "three")
	idle()

	-- Net's limiter: P.RATE["Punch.Huss"] a second (20 since NET-RATE-1)
	local HL = P.RATE["Punch.Huss"]
	mute(false)
	-- NET-RATE-2: the front door is a token bucket (Net.limitOk), burst 2 x rate: refill it fully (mute(false) waited 1.1 s), then one frame
	task.wait(1.0)
	local okN = 0
	for _ = 1, 2 * HL + 4 do if Net.limitOk(p, "Punch.Huss", HL) then okN += 1 end end
	L.check(ctx, ("Net's limiter for Punch.Huss: %d in one frame -> %d pass (burst 2 x rate), 4 dropped"):format(2 * HL + 4, 2 * HL), okN == 2 * HL, okN)
	task.wait(1.1)
	mute(true)

	-- mashing: a down and an up every 0.1 s for 6 s through the limiter (8 a second) and the handler
	local m0, a0, t1 = L.power(ctx), Punch.stats.accepted, os.clock()
	local passed = 0
	mute(false) -- the forged edges take the limiter's slots themselves (the real client is idle: no hook set)
	while os.clock() - t1 < 6 do
		local okD = Net.limitOk(p, "Punch.Huss", HL)
		local hm, sm
		if okD then hm, sm = down("bag") end
		task.wait(0.05)
		if okD and Net.limitOk(p, "Punch.Huss", HL) and hm and hm.accepted then up(sm); passed += 1 end
		task.wait(0.05)
	end
	mute(true)
	idle(0.1)
	local mashed = L.power(ctx) - m0
	local acc = Punch.stats.accepted - a0
	L.note(ctx, ("mash 6 s: %d pairs reached the handler, %d punches accepted, +%s Power"):format(passed, acc, s(mashed)))
	L.check(ctx, "mashing 6 s gives taps at the one-huss pace only (<= 8 punches, <= +8 Power; all-near would be +14)", acc <= 8 and mashed <= 8 and acc >= 4, ("%d punches +%s"):format(acc, s(mashed)))
	L.authority(ctx, 0, "phase b")
end

-- ------------------------------------------------------------------ phase c: fights
local function nearBoss() return L.nearBoss(ctx, L.BOSS) end -- W3 integration: the zone 1 anchor roamer (the pads are retired)
local function startFight(power)
	clearCarry()
	setPower(power)
	L.tp(ctx, nearBoss())
	task.wait(0.1)
	local f = Fight.begin(p, "z1_anchor")
	task.wait(0.05)
	return f, (not f) and Fight.canStart(p, "z1_anchor") or nil
end
local function endFight(f)
	if f and Fight.get(p) == f then Fight.finish(p, f, "run") end
	clearCarry()
	task.wait(0.3)
end
local function fightLog(fid)
	local out = {}
	for _, e in ipairs(Fight.stats.log) do if e.fightId == fid and (e.kind == "beat" or e.kind == "heart" or e.kind == "win" or e.kind == "loss") then table.insert(out, e) end end
	return out
end
local function order(fid)
	local o = {}
	for _, e in ipairs(fightLog(fid)) do table.insert(o, e.kind .. (e.why and ("/" .. e.why) or "") .. (e.damage and (":" .. s(e.damage)) or "")) end
	return table.concat(o, " ")
end
local function heartsWhy(fid, why)
	local n = 0
	for _, e in ipairs(fightLog(fid)) do if e.kind == "heart" and (not why or e.why == why) then n += 1 end end
	return n
end

local function phaseC()
	override(F, "PAD_COOLDOWN_S", 0)
	override(F, "KNOCKDOWN_S", 0.1)
	setup(0)
	L.hook(ctx, "PadFastBack", 0)

	-- Fair (r = 1): Miss timing first (no press), then a perfect and the win
	local f, why = startFight(25)
	if L.check(ctx, "setup: a Fair fight (Power 25 vs 25), zoneMult 1.00 on the fight", f ~= nil and f.band == "fair" and f.zoneMult == 1, why or (f and f.band)) then
		local t0 = f.startedAt
		local st0 = Punch.stats.stalls
		local got = L.waitFor(function() return f.hearts < 3 end, 3)
		local dt = now() - t0
		local zf = P.zone(25, 0, 1, 1, F.W3_FLOOR_MS)
		L.check(ctx, ("a slot with no press: a Miss at slot open + barEnd + 0.5 = %.3f s (+/- 0.08), heart why 'stall'"):format(zf.barEnd + 0.5),
			got and f.hearts == 2 and Punch.stats.stalls == st0 + 1 and near(dt, zf.barEnd + 0.5, 0.08) and heartsWhy(f.fightId, "stall") == 1, ("%.3f s %s"):format(dt, order(f.fightId)))
		-- after the Miss: busy BURST_LEN, a down then is queued to the busy end
		local hd, sq = down("fight")
		L.check(ctx, "the Miss is followed by busy BURST_LEN: a down right after it starts at the Miss + 0.61", hd and hd.accepted and hd.startAt ~= nil and hd.startAt > now() + 0.4, hd and (if hd.startAt then s(hd.startAt - now()) else ("refused " .. tostring(hd.reason))))
		if not (hd and hd.accepted and hd.startAt) then return end -- W3 integration: a refused down has no startAt (was a script error)
		L.check(ctx, "the fight hold's zone: 80/200 ms at Power 25 Fair", hd and ms(hd.zone.w3) == 80 and ms(hd.zone.w2) == 200)
		waitUntil(hd.startAt + 1.05)
		local r = up(sq, hd.startAt + 1.05)
		task.wait(0.5)
		L.check(ctx, "a three in the fight: damage Power x 8 (gains 50/50/100), health 250 -> 50", r and r.grade == "three" and table.concat(r.gains, ",") == "50,50,100" and near(f.health, 50), ("%s health %s"):format(r and tostring(r.grade) or "-", s(f.health)))
		idle()
		r = hold("fight", 1.05 - 0.14)
		task.wait(0.1)
		local fl = fightLog(f.fightId)
		local last = fl[#fl]
		L.check(ctx, "a two empties the bar on its first beat: the win lands on that beat, beat 2 does nothing (B22)", r and r.grade == "two" and f.over and f.health == 0 and last.kind == "win", order(f.fightId))
	end
	endFight(f)

	-- Fair: a held press is never a Miss (expiry instead, no heart at Fair)
	f, why = startFight(25)
	if L.check(ctx, "setup: a Fair fight for the held press", f ~= nil, why) then
		local hd = down("fight")
		local res = L.waitFor(function() local x = Punch.stats.lastResult[uid]; return x and x.seq == hd.seq and x end, 3)
		task.wait(0.1)
		L.check(ctx, "a press held to the end in a fight: no Miss while held; expiry = one/over, Power x 1 (25), Fair: no heart",
			res and res.grade == "one" and res.how == "over" and near(f.health, 225) and f.hearts == 3, ("%s %s"):format(res and tostring(res.how) or "-", order(f.fightId)))
		-- tap at Fair: no heart
		idle()
		local r = hold("fight", 0.05)
		task.wait(0.1)
		L.check(ctx, "a tap at Fair: Power x 1, no heart", r and r.grade == "one" and near(f.health, 200) and f.hearts == 3, order(f.fightId))
		-- a bag down in a fight: 'place'
		idle()
		local hb = down("bag")
		L.check(ctx, "a 'bag' down while a fight runs: refused 'place'", hb and not hb.accepted and hb.reason == "place", hb and hb.reason)
		-- fight end cancels an open fight hold
		local hc = down("fight")
		Punch.stats.lastResult[uid] = nil
		Fight.finish(p, f, "run")
		local rc = L.waitFor(function() local x = Punch.stats.lastResult[uid]; return x and x.seq == hc.seq and x end, 1)
		L.check(ctx, "the fight ends with a hold open: Result 'cancelled', no punch", hc and hc.accepted and rc and not rc.accepted and rc.reason == "cancelled", rc and rc.reason)
	end
	endFight(f)

	-- Easy (r = 0.5): tap, no heart; zoneMult 1.15
	f, why = startFight(50)
	if L.check(ctx, "setup: an Easy fight (Power 50), zoneMult 1.15", f ~= nil and f.band == "easy" and f.zoneMult == 1.15, why or (f and f.band)) then
		local r, hd = hold("fight", 0.05)
		task.wait(0.1)
		L.check(ctx, "Easy: the zone widens (w3 = 80 x 0.85^0.30 x 1.15 = 88 ms); a tap deals 50 and costs no heart", hd and ms(hd.zone.w3) == ms(P.zone(50, 0, 1, 1.15, 25).w3) and r and near(f.health, 200) and f.hearts == 3, hd and ms(hd.zone.w3))
	end
	endFight(f)

	-- Hard (r about 1.25): a one-huss costs a heart after it lands; a two does not; zoneMult 0.75
	-- GATE-REBASE (2026-12-02): REL-FIGHT-1 cuts every punch of a fight above the boss's Power by (1/r)^2.5, here r 1.25: x0.5724
	-- (health 250 = 10 x 25; the numbers below were 20 and 20 x 4 before 11-30). M = f.dmgMult, checked against the config.
	f, why = startFight(20)
	if L.check(ctx, "setup: a Hard fight (Power 20 vs 25), zoneMult 0.75", f ~= nil and f.band == "hard" and f.zoneMult == 0.75, why or (f and f.band)) then
		local M = f.dmgMult
		L.check(ctx, "Hard: REL-FIGHT-1 cuts the damage x(1/1.25)^2.5 = 0.5724", math.abs(M - Config.Fight.overPowerMult(f.ratio)) < 1e-9 and math.abs(M - 0.5724) < 0.0001, tostring(M))
		local r, hd = hold("fight", 0.05)
		task.wait(0.1)
		local fl = fightLog(f.fightId)
		L.check(ctx, "Hard: zone 60/150 ms (80 x 0.75); a tap deals 20 x 0.5724 = 11.45, THEN one heart why 'one' (beat before heart)",
			hd and ms(hd.zone.w3) == 60 and ms(hd.zone.w2) == 150 and r and near(f.health, 250 - 20 * M) and f.hearts == 2 and #fl == 2 and fl[1].kind == "beat" and fl[2].kind == "heart" and fl[2].why == "one", order(f.fightId))
		idle()
		r = hold("fight", 1.05 - 0.10)
		task.wait(0.3)
		L.check(ctx, "Hard: a two (h = centre - 100 ms) deals 20 x 4 x 0.5724 = 45.79 and costs no heart", r and r.grade == "two" and near(f.health, 250 - 20 * M - 80 * M) and f.hearts == 2, order(f.fightId))
		idle()
		r = hold("fight", 0.4) -- early: a one-huss of another kind
		task.wait(0.1)
		L.check(ctx, "Hard: an early one-huss (any how) also costs a heart", r and r.grade == "one" and r.how == "early" and f.hearts == 1 and heartsWhy(f.fightId, "one") == 2, order(f.fightId))
	end
	endFight(f)

	-- fight start cancels an open bag hold
	clearCarry()
	setPower(25)
	L.tp(ctx, L.onPart(ctx, plot.BagPad))
	task.wait(0.3)
	idle()
	local hb = down("bag")
	Punch.stats.lastResult[uid] = nil
	L.tp(ctx, nearBoss())
	task.wait(0.1)
	f = Fight.begin(p, "z1_anchor")
	local rc = L.waitFor(function() local x = Punch.stats.lastResult[uid]; return x and x.seq == hb.seq and x end, 1)
	local sch = Punch.stats.lastSchedule[uid]
	L.check(ctx, "a fight starts with a bag hold open: Result 'cancelled'; Punch.Schedule re-sent with context fight", hb and hb.accepted and rc and rc.reason == "cancelled" and sch and sch.context == "fight", rc and rc.reason)
	L.check(ctx, "Fight.State's fight carries zoneMult (Fair 1.00); every heart in the fight log carries why", f ~= nil and f.zoneMult == 1)
	endFight(f)
	L.authority(ctx, 0, "phase c")
end

-- ------------------------------------------------------------------ phase d: auto, takeover, Power a second, death
local function autoOn(which)
	if which == "perfect" then
		L.passesOff(ctx, { pass_perfect_auto_punch = "on" })
		AutoPunch.perfectToggle(p, { on = true })
	else
		L.passesOff(ctx, { pass_auto_punch = "on" })
		AutoPunch.autoToggle(p, { on = true })
	end
	task.wait(0.1)
end
local function autoOff()
	AutoPunch.autoToggle(p, { on = false })
	AutoPunch.perfectToggle(p, { on = false })
	L.passesOff(ctx)
end
-- an auto hold released late: halfway between the centre + w2 edge and barEnd (judged 'one' by hand, past every minimum hold)
local function holdLate(context, extra)
	local hd, sq = down(context, extra)
	if not (hd and hd.accepted) then return nil, hd, sq end
	local z = hd.zone
	local target = hd.startAt + (z.centre + z.w2 + z.barEnd) / 2
	waitUntil(target)
	return up(sq, target, extra), hd, sq
end
-- the client's AutoHold cadence: the down just before each busy end (queued to it), the up at the centre
-- (earlyH: a forged client's release that many seconds after the hold start instead, SF3)
local function autoRate(cycles, earlyH)
	idle()
	local p0, tFirst, tLast, lastAuto = L.power(ctx), nil, nil, nil
	for _ = 1, cycles do
		local st = Punch.state(p)
		-- never sooner than the auto rate allows (CYCLE_TOLERANCE x CYCLE after the last auto down; binds only for SF3's early ups)
		local gate = lastAuto and lastAuto + Config.AutoPunch.CYCLE_TOLERANCE * Config.Punch.CYCLE(1) + 0.02 or 0
		waitUntil(math.max(math.max(st.busyEndRx, st.busyEndAt) - 0.05, gate))
		local hd, sq = down("bag", { auto = true })
		lastAuto = now()
		if not (hd and hd.accepted) then return nil, hd and hd.reason end
		tFirst = tFirst or hd.startAt
		local relH = earlyH or hd.zone.centre
		waitUntil(hd.startAt + relH)
		local r = up(sq, hd.startAt + relH)
		if not (r and r.accepted) then return nil, r and r.reason end
		tLast = r.busyUntil
	end
	idle()
	return (L.power(ctx) - p0) / (tLast - tFirst)
end

local function phaseD()
	setup(0)
	-- no pass: 'pass'
	local ha = down("bag", { auto = true })
	L.check(ctx, "an auto down without Auto Punch owned and on: refused 'pass'", ha and not ha.accepted and ha.reason == "pass", ha and ha.reason)
	autoOn("auto")
	-- an auto hold is exactly two at any h past its minimum hold (SF3); marks no funnel
	local d, r = powerDelta(function() return holdLate("bag", { auto = true }) end)
	L.check(ctx, "Auto Punch: an auto hold released late (judged one by hand) is exactly two (+4), auto = true in the Result", r and r.grade == "two" and r.auto == true and near(d, 4), r and ("%s +%s"):format(tostring(r.grade), s(d)))
	L.check(ctx, "auto releases mark no funnel event (FirstBagPunch not marked after a wipe)", not Funnel.has(p, "FirstBagPunch"))
	-- the auto rate: an auto down sooner than 0.75 x CYCLE (1.245 s) after the last accepted auto down: 'rate'
	-- (a short auto hold first, so the next down comes 0.66 s after it; since SF3 it is graded by its elapsed time)
	idle()
	task.wait(1.3)
	hold("bag", 0.05, { auto = true })
	idle()
	local ra = down("bag", { auto = true })
	L.check(ctx, "an auto down 0.66 s after the last accepted one (< 0.75 x 1.66): refused 'rate'", ra and not ra.accepted and ra.reason == "rate", ra and ra.reason)
	task.wait(0.7)
	-- takeover: the hand's three beats the auto's two
	d, r = powerDelta(function()
		local hd, sq = down("bag", { auto = true })
		if not (hd and hd.accepted) then return nil end
		waitUntil(hd.startAt + 1.05)
		return up(sq, hd.startAt + 1.05, { takeover = true })
	end)
	L.check(ctx, "takeover: a hand release at the perfect of an auto hold gives three (+8)", r and r.grade == "three" and near(d, 8), r and ("%s +%s"):format(tostring(r.grade), s(d)))
	L.check(ctx, "a takeover's hand three marks FirstPerfectLanded (a hand release)", Funnel.has(p, "FirstPerfectLanded"))
	idle()
	task.wait(0.7)
	d, r = powerDelta(function() return holdLate("bag", { auto = true, takeover = true }) end)
	L.check(ctx, "takeover with a worse hand (a late release) keeps the auto's two (+4): a hand never makes it worse", r and r.grade == "two" and near(d, 4), r and r.grade)
	-- 'place': an auto down in a fight context
	local hf = down("fight", { auto = true })
	L.check(ctx, "an auto down with context fight: refused 'place' (never in fights)", hf and not hf.accepted and hf.reason == "place", hf and hf.reason)
	-- a hand tap marks FirstBagPunch
	idle()
	task.wait(0.7)
	hold("bag", 0.05)
	L.check(ctx, "a hand tap marks FirstBagPunch", Funnel.has(p, "FirstBagPunch"))
	idle()
	-- Power a second, Auto Punch at Speed 1, Strength 1
	task.wait(0.7)
	local rate2, why2 = autoRate(6)
	local want2 = Config.AutoPunch.TARGET_POWER_PER_S.two
	L.check(ctx, ("Auto Punch at its own cadence: %s Power a second (target %.2f, within 1%%)"):format(rate2 and ("%.3f"):format(rate2) or "-", want2), rate2 and math.abs(rate2 - want2) / want2 <= 0.01, why2)
	-- Perfect Auto Punch: exactly three, takeover cannot better it
	autoOff()
	autoOn("perfect")
	idle()
	task.wait(1.3)
	d, r = powerDelta(function() return holdLate("bag", { auto = true, takeover = true }) end)
	L.check(ctx, "Perfect Auto Punch: an auto hold is exactly three (+8) even with a far (late) hand takeover", r and r.grade == "three" and near(d, 8), r and r.grade)
	task.wait(0.7)
	local rate3, why3 = autoRate(6)
	local want3 = Config.AutoPunch.TARGET_POWER_PER_S.three
	L.check(ctx, ("Perfect Auto Punch at its own cadence: %s Power a second (target %.2f, within 1%%)"):format(rate3 and ("%.3f"):format(rate3) or "-", want3), rate3 and math.abs(rate3 - want3) / want3 <= 0.01, why3)
	autoOff()
	-- an auto hold expires as its auto grade (TEAM CALL M3-03-3)
	-- death cancels a hold
	idle()
	local hd = down("bag")
	Punch.stats.lastResult[uid] = nil
	ctx.hum.Health = 0
	local rc = L.waitFor(function() local x = Punch.stats.lastResult[uid]; return x and x.seq == hd.seq and x end, 2)
	L.check(ctx, "death with a hold open: Result 'cancelled', no punch", hd and hd.accepted and rc and rc.reason == "cancelled", rc and rc.reason)
	local newChar = L.waitFor(function() return p.Character ~= ctx.char and p.Character and p.Character:FindFirstChild("HumanoidRootPart") end, 12)
	if newChar then ctx.char = p.Character; ctx.hrp = newChar; ctx.hum = p.Character:WaitForChild("Humanoid") end
	L.check(ctx, "the character respawned after the death", newChar ~= nil)
	L.authority(ctx, 0, "phase d")
end

-- ------------------------------------------------------------------ phase d2: SF3 (M3-06), its own play call (d is near 60 s)
local function phaseD2()
	setup(0)
	autoOn("perfect")
	local want3 = Config.AutoPunch.TARGET_POWER_PER_S.three
	local d, r
	-- a modified client releases each auto hold 0.05 s after the down. Graded by the server's elapsed time:
	-- never three, and its Power a second stays at or under the honest Perfect Auto rate.
	idle()
	task.wait(1.3)
	local early0 = Punch.stats.autoEarly
	d, r = powerDelta(function() return hold("bag", 0.05, { auto = true }) end)
	L.check(ctx, "SF3: a forged Perfect Auto up 0.05 s after the down is graded by the receipt hold (a tap's one, +1), not three", r and r.grade == "one" and near(d, 1) and Punch.stats.autoEarly == early0 + 1, r and ("%s +%s"):format(tostring(r.grade), s(d)))
	task.wait(1.3)
	local rateF, whyF = autoRate(6, 0.05)
	L.check(ctx, ("SF3: forged early auto releases at the fastest accepted cadence: %s Power a second, at or under the honest %.2f"):format(rateF and ("%.3f"):format(rateF) or "-", want3), rateF ~= nil and rateF <= want3 * 1.01, whyF)
	idle()
	task.wait(1.3)
	d, r = powerDelta(function() return hold("bag", 0.05, { auto = true, takeover = true }) end)
	L.check(ctx, "SF3: an early takeover tap is graded by the elapsed time too (one, +1): takeover is no way round the minimum hold", r and r.grade == "one" and near(d, 1), r and r.grade)
	autoOff()
	L.authority(ctx, 0, "phase d2")
end

-- ------------------------------------------------------------------ phase e / e2: the real client (M3-04)
-- Split at the W3 gate (2026-11-28): one phase ran past the MCP's ~60 s play limit. e = perfect, near, far; e2 = tap, over,
-- double and the SendLag row. Every row kept; each phase is a separate play call.
local function realClientMode()
	setup(0)
	mute(false)
	local seen = 0
	table.insert(ctx.conns, Net.get("Punch", "Huss").OnServerEvent:Connect(function(pl) if pl == p then seen += 1 end end))
	local function mode(m, sec)
		local i0 = #Punch.stats.log
		local before = table.clone(Punch.stats.byGrade)
		local a0 = Punch.stats.accepted
		L.hook(ctx, "AutoRelease", m)
		task.wait(sec)
		workspace:SetAttribute("HFB_AutoRelease", nil)
		task.wait(1.6)
		local by = {}
		for g, n in pairs(Punch.stats.byGrade) do by[g] = n - (before[g] or 0) end
		local order = {}
		for i = i0 + 1, #Punch.stats.log do
			local e = Punch.stats.log[i]
			if e.userId == uid and e.n == 1 then table.insert(order, ("%s/%s/%d"):format(e.grade, e.how, math.floor((e.offMs or 0) + 0.5))) end
		end
		L.note(ctx, ("%s %s s: releases in order %s; mismatch total %d"):format(m, s(sec), table.concat(order, ", "), Punch.stats.holdMismatch))
		return by, Punch.stats.accepted - a0, i0
	end
	return mode, function() return seen end
end

local function phaseE()
	local mode, seenN = realClientMode()
	local by, _, i0 = mode("perfect", 4)
	if seenN() == 0 then
		L.note(ctx, "UNVERIFIED: the client sent no Punch.Huss in 4 s with AutoRelease = perfect: M3-04's client is not in this place yet; rerun phase e after M3-04")
		return
	end
	-- the releases in the order the server landed them (beat 1 of each burst): grade/how/offMs
	local seqOrder = {}
	for i = i0 + 1, #Punch.stats.log do
		local e = Punch.stats.log[i]
		if e.userId == uid and e.n == 1 then table.insert(seqOrder, ("%s/%s/%d"):format(e.grade, e.how, math.floor((e.offMs or 0) + 0.5))) end
	end
	L.note(ctx, "perfect releases in order: " .. table.concat(seqOrder, ", "))
	L.check(ctx, "AutoRelease perfect: the FIRST release of the phase is three (no cold-start one)", seqOrder[1] ~= nil and seqOrder[1]:sub(1, 5) == "three", seqOrder[1])
	L.check(ctx, "AutoRelease perfect (real client): every accepted release three", by.three >= 2 and by.two == 0 and by.one == 0, ("three %d two %d one %d"):format(by.three, by.two, by.one))
	by = mode("near", 4)
	L.check(ctx, "AutoRelease near: every accepted release two", by.two >= 2 and by.three == 0 and by.one == 0, ("three %d two %d one %d"):format(by.three, by.two, by.one))
	by = mode("far", 4)
	L.check(ctx, "AutoRelease far: every accepted release one", by.one >= 2 and by.three == 0 and by.two == 0, ("three %d two %d one %d"):format(by.three, by.two, by.one))
end

local function phaseE2()
	local mode, seenN = realClientMode()
	local by = mode("tap", 3)
	if seenN() == 0 then
		L.note(ctx, "UNVERIFIED: the client sent no Punch.Huss in 3 s with AutoRelease = tap: M3-04's client is not in this place")
		return
	end
	L.check(ctx, "AutoRelease tap: one hussies", by.one >= 2 and by.three == 0 and by.two == 0, ("one %d"):format(by.one))
	local e0 = Punch.stats.expired
	by = mode("over", 3)
	L.check(ctx, "AutoRelease over: the client never releases; the client's own barEnd auto-release or the server's expiry lands one/over", by.one >= 1 and by.three == 0, ("one %d expired %d"):format(by.one, Punch.stats.expired - e0))
	local h0 = Punch.stats.refused.holding or 0
	mode("double", 3)
	L.check(ctx, "AutoRelease double: the second down refused 'holding'", (Punch.stats.refused.holding or 0) > h0)
	L.hook(ctx, "SendLag", "120,40")
	local mm0 = Punch.stats.holdMismatch
	by = mode("perfect", 5)
	L.check(ctx, "SendLag 120,40 (80 ms jitter between edges): perfect still three (the client's stamps judge, no mismatch)", by.three >= 2 and by.one == 0 and Punch.stats.holdMismatch == mm0, ("three %d two %d one %d mismatch %d"):format(by.three, by.two, by.one, Punch.stats.holdMismatch - mm0))
	workspace:SetAttribute("HFB_SendLag", nil)
end

local ok, err = xpcall(function()
	if ARGS.phase == "b" then phaseB()
	elseif ARGS.phase == "c" then phaseC()
	elseif ARGS.phase == "d" then phaseD()
	elseif ARGS.phase == "d2" then phaseD2()
	elseif ARGS.phase == "e" then phaseE()
	elseif ARGS.phase == "e2" then phaseE2()
	else phaseA() end
end, debug.traceback)
if not ok then L.check(ctx, "the check ran without a script error", false, tostring(err):sub(1, 500)) end
for i = #restore, 1, -1 do local r = restore[i]; r[1][r[2]] = r[3] end
pcall(function() AutoPunch.autoToggle(p, { on = false }); AutoPunch.perfectToggle(p, { on = false }) end)
if hussMute then hussMute:Disconnect(); hussMute = nil end
for _, n in ipairs({ "AutoRelease", "SendLag", "SetSpeed", "SetPower", "SetRebirths", "Wipe", "PadFastBack" }) do workspace:SetAttribute("HFB_" .. n, nil) end
L.finish(ctx)
