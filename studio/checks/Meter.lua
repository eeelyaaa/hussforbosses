if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Meter (M7 W1, scripter B, 2026-12-02; m7-spec 5, m7-numbers 1.4, contract section 4; plan gate part one item 9). EDIT MODE, after a
-- sync, holding the studio lock:   require(game.ServerStorage.DevSync:Clone()).run("checks/Meter.lua")
-- Drives Systems/Meter through its seam (Meter._test: fake clock, who is present, a throwaway board, no loop) with STAND-INS
-- (user ids -9741..-9744, store "MeterCheck"); the manager's profile is never touched. The rewards are REAL Boosts.addTimed writes
-- on the stand-ins (Session memory; HFB_SaveOff keeps the DataStore out). Sets HFB_Flag_HUSS_METER and clears it.
--   A config: the target row (METER-10X: 3000 .. 17000), REWARD power2x 180 s, REST 600, COUNT, AUTO; no meter remote; the Punch seam fires only in the
--     bag branch, once per release
--   B flag off: nothing counts, no board; on: a fill starts with the target for the players present
--   C counts: PERFECT 3, two 2, one 1 (M7R2-A), Auto 1 (any grade), fight context and junk 0
--   D target: set at the fill's start; a join never raises it; a leave lowers it (and can fill it at once)
--   E full: everyone present gets +180 s of power2x (added to a running one, under the 2-hour cap), meterFills +1 (History), MeterSeen;
--     the announce (once Ids has meterFull)
--   F rest: 600 s, releases ignored; then empty, a new target; a player present only during the rest gets nothing
--   G publish: at most once per PUBLISH_S while moving, at once on a fill / rest start / rest end; the real board under
--     ReplicatedStorage while on, gone when off
--   H hooks: MeterSet count / full / rest / reset (through the seam), MeterTarget (only once scripter A lists them)
-- Summary line: "Meter summary: <n> PASS, <m> FAIL".
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")
local pass, fail = 0, 0
local function check(label, ok, detail)
	if ok then pass += 1 else fail += 1 end
	print(("%s Meter %s%s"):format(ok and "PASS" or "FAIL", label, (detail ~= nil and not ok) and (" | " .. tostring(detail)) or ""))
end
local function note(s) print("NOTE Meter " .. s) end
local function j(v)
	local ok, s = pcall(HttpService.JSONEncode, HttpService, v)
	return ok and s or tostring(v)
end
local function try(label, fn)
	local ok, err = pcall(fn)
	if not ok then check(label .. " (errored)", false, err) end
end

local Config = require(RS.Shared.Config) :: any
local Net = require(RS.Shared.Net) :: any
local Ids = require(RS.Shared.Ids) :: any
local TestHooks = require(RS.Shared.TestHooks) :: any
local Session = require(SSS.Data.Session) :: any
local Meter = require(SSS.Systems.Meter) :: any
local Punch = require(SSS.Systems.Punch) :: any
local History = require(SSS.Systems.History) :: any
local ST = Session._test
local T = Meter._test
local M = Config.Meter
local K3 = M.COUNT.three -- M7R2-A (the manager, 2026-12-02): a PERFECT counts 3; the rows below read it, not a literal
local TG = M.TARGET -- METER-10X (the manager, 2026-12-02): the rows below read the live target row, not literals

local guard = workspace:GetAttribute("HFB_AgentGuard")
check("0a the AgentGuard is armed (the manager's profile cannot load)", type(guard) == "number" and guard > os.time(), guard)
check("0b Studio env and the seams exist", Config.Env == "Studio" and ST ~= nil and T ~= nil and type(T.reset) == "function" and type(Punch._firePaidForTest) == "function")
if fail > 0 then
	print(("Meter summary: %d PASS, %d FAIL (stopped: preconditions)"):format(pass, fail))
	error("Meter: preconditions failed", 0)
end

local saved = { base = Config.Data.STORE_BASE }
Config.Data.STORE_BASE = "MeterCheck"
local ids = { -9741, -9742, -9743, -9744 }
local P = {}
local clk = 50000
local presentList = {}
local boardObj = Instance.new("Configuration")
boardObj.Name = "HussMeterCheckBoard"

local function setup()
	T.reset()
	T.noLoop = true
	T.clockFn = function() return clk end
	T.presentFn = function() return presentList end
	T.boardFn = function() return boardObj end
end
local function paid(grade, auto, context) Meter.onPaid(P[1], { context = context or "bag", grade = grade, auto = auto == true }) end
local function st() return Meter.state() end
local function prof(p) return Session.get(p) end
local function power2x(p) local b = prof(p).boosts; return type(b) == "table" and b.power2x or nil end
local function waitGrants(n, from)
	local t0 = os.clock()
	while #Meter.stats.granted - from < n and os.clock() - t0 < 5 do task.wait(0.05) end
	return #Meter.stats.granted - from
end
local bTok = Session.claim("Boosts")
local function clearBoost(p) Session.mutate(p, function(q) q.boosts = {} end, bTok) end

local ok, err = pcall(function()
	for i, id in ipairs(ids) do
		P[i] = Session.standIn(id)
		Session.mutate(P[i], function(q) q.flags.MeterSeen = nil end)
		clearBoost(P[i])
	end

	try("A", function()
		check("A1 Config.Meter: TARGET = METER-10X (the manager 2026-12-02, 10x the doubled row: 3000 .. 17000), REWARD power2x 180 s, REST_S 600, COUNT three 3 / two 2 / one 1 (M7R2-A, the manager 2026-12-02), AUTO 1, PUBLISH_S 1, NEAR_FRAC 0.9",
			table.concat(M.TARGET, ",") == "3000,5600,8000,10200,12200,14000,15600,17000" and M.REWARD.key == "power2x" and M.REWARD.seconds == 180 and M.REST_S == 600
				and M.COUNT.three == 3 and M.COUNT.two == 2 and M.COUNT.one == 1 and M.AUTO == 1 and M.PUBLISH_S == 1 and M.NEAR_FRAC == 0.9 and Config.Boosts.TIMED.power2x ~= nil,
			j({ M.TARGET, M.REWARD }))
		local remote = {}
		for fam, specs in pairs(Net.FAMILIES) do
			for name in pairs(specs) do
				if string.find(string.lower(fam .. name), "meter", 1, true) then table.insert(remote, fam .. "." .. name) end
			end
		end
		check("A2 no remote for the meter (the client sends nothing: no family or remote named *meter*)", #remote == 0, table.concat(remote, ","))
		local src = SSS.Systems.Punch.Source
		local _, calls = string.gsub(src, "firePaid%(player,", "")
		local bagBranch = string.find(src, 'gains = Bag.gains%(player, grade%)%s*\n%s*firePaid%(player, { context = "bag"') ~= nil
		check("A3 Systems/Punch fires Punch.onPaid in ONE place, right where the bag release is paid (the bag branch of land; the fight branch never)", calls == 1 and bagBranch, ("calls=%d bag=%s"):format(calls, tostring(bagBranch)))
		local got = nil
		Punch.onPaid(function(_, info) got = info end)
		Punch._firePaidForTest(P[1], { context = "bag", grade = "three", auto = false })
		check("A4 a listener gets { context, grade, auto } (a copy) in its own thread", got and got.context == "bag" and got.grade == "three" and got.auto == false, j(got))
	end)

	try("B", function()
		setup()
		presentList = { P[1] }
		workspace:SetAttribute("HFB_Flag_HUSS_METER", "off")
		local off0 = Meter.stats.ignored.off
		paid("three")
		check("B1 flag off (and not enabled): a paid release is ignored, no fill state", Meter.stats.ignored.off == off0 + 1 and st().enabled == false and st().count == 0)
		workspace:SetAttribute("HFB_Flag_HUSS_METER", nil)
		Meter.enable()
		check("B2 on with 1 player present: a fill starts, target TARGET[1] (" .. TG[1] .. "), count 0, published (Count 0, Target, RestUntil 0)",
			st().enabled and st().target == TG[1] and st().count == 0 and boardObj:GetAttribute("Target") == TG[1] and boardObj:GetAttribute("Count") == 0 and boardObj:GetAttribute("RestUntil") == 0, j(st()))
		workspace:SetAttribute("HFB_Flag_HUSS_METER", "off")
		local c0 = st().count
		paid("three")
		workspace:SetAttribute("HFB_Flag_HUSS_METER", nil)
		check("B3 the server's flag read at each release: forced off mid-fill, the release is not counted", st().count == c0)
	end)

	try("C", function()
		local c0 = st().count
		paid("three"); local a = st().count - c0
		paid("two"); local b = st().count - c0 - a
		paid("one"); local c = st().count - c0 - a - b
		paid("three", true); local d = st().count - c0 - a - b - c
		paid("two", true); local e = st().count - c0 - a - b - c - d
		local c1 = st().count
		paid("three", false, "fight")
		Meter.onPaid(P[1], { context = "bag", grade = "perfect" })
		Meter.onPaid(P[1], nil)
		Meter.onPaid(P[1], "bag")
		check("C1 PERFECT 3, two 2, one 1, Auto PERFECT 1, Auto two 1; a fight release, an unknown grade and junk count 0",
			a == 3 and b == 2 and c == 1 and d == 1 and e == 1 and st().count == c1, j({ a, b, c, d, e, st().count - c1 }))
	end)

	try("D", function()
		setup()
		presentList = { P[1], P[2], P[3], P[4] }
		Meter.enable()
		check("D1 4 present at the fill's start: target " .. TG[4], st().target == TG[4], st().target)
		presentList = { P[1], P[2], P[3], P[4], { UserId = -9749 } }
		Meter.step()
		check("D2 a fifth joins mid-fill: the target does not go up (" .. TG[4] .. ")", st().target == TG[4], st().target)
		local nD = math.floor((TG[2] + TG[3]) / (2 * K3)) -- K3 x nD lies between TARGET[2] and TARGET[3]
		for _ = 1, nD do paid("three") end
		check("D3 " .. K3 * nD .. " counted of " .. TG[4], st().count == K3 * nD and st().restUntil == 0, j(st()))
		presentList = { P[1], P[2], P[3] }
		Meter.step()
		check("D4 down to 3 present: the target drops to " .. TG[3] .. " (still " .. K3 * nD .. " < " .. TG[3] .. ", filling)", st().target == TG[3] and st().restUntil == 0, j(st()))
		presentList = { P[1], P[2] }
		local g0 = #Meter.stats.granted
		local f0 = Meter.stats.fills
		Meter.step()
		check("D5 down to 2 (target " .. TG[2] .. " < " .. K3 * nD .. " counted): it fills at once", st().target == TG[2] and st().restUntil > 0 and Meter.stats.fills == f0 + 1, j(st()))
		waitGrants(2, g0)
	end)

	try("E", function()
		setup()
		presentList = { P[1], P[2] }
		for i = 1, 4 do clearBoost(P[i]); Session.mutate(P[i], function(q) q.flags.MeterSeen = nil end) end
		-- P[2] already has 100 s of 2x Power; P[3] is near the 2-hour cap
		Session.mutate(P[2], function(q) q.boosts = { power2x = os.time() + 100 } end, bTok)
		Meter.enable()
		check("E0 2 present: target " .. TG[2], st().target == TG[2], st().target)
		local fills0, ann0, g0 = Meter.stats.fills, Meter.stats.announces, #Meter.stats.granted
		local mf0 = (History.pending(P[1]) or {}).meterFills or 0
		for _ = 1, math.floor((TG[2] - 2) / K3) do paid("three") end
		while st().count < TG[2] - 1 do paid("one") end
		check("E1 not full at " .. TG[2] - 1, st().restUntil == 0 and st().count == TG[2] - 1, st().count)
		presentList = { P[1], P[2], P[3] } -- P[3] joins just before it fills: present at the fill
		local tFill = os.time()
		paid("one")
		local n = waitGrants(3, g0)
		local a1, a2, a3, a4 = power2x(P[1]), power2x(P[2]), power2x(P[3]), power2x(P[4])
		check("E2 full at " .. TG[2] .. ": one fill, everyone present at that moment rewarded (3 grants; P4 not present: nothing)",
			Meter.stats.fills == fills0 + 1 and n == 3 and a4 == nil, j({ n = n, a4 = a4 }))
		check("E3 power2x +180 s from now for a player with none; +180 s ADDED to a running one (100 s left -> 280 s)",
			a1 and math.abs(a1 - (tFill + 180)) <= 2 and a2 and math.abs(a2 - (tFill + 280)) <= 2, j({ a1 and a1 - tFill, a2 and a2 - tFill }))
		check("E4 MeterSeen set (true-only) and meterFills +1 in History's batch for each rewarded player",
			prof(P[1]).flags.MeterSeen == true and prof(P[3]).flags.MeterSeen == true and prof(P[4]).flags.MeterSeen == nil and ((History.pending(P[1]) or {}).meterFills or 0) == mf0 + 1,
			j(History.pending(P[1])))
		if table.find(Ids.EVENT_ANNOUNCES, "meterFull") then
			check("E5 Events.Announce meterFull once for the fill", Meter.stats.announces == ann0 + 1 and T.announced[#T.announced].key == "meterFull")
		else
			note("E5 PENDING: 'meterFull' is not in Ids.EVENT_ANNOUNCES yet (scripter A's Ids line); the meter announces nothing until it is")
			check("E5 no announce while Ids lacks meterFull (never an unknown key on the wire)", Meter.stats.announces == ann0)
		end
		check("E6 the board at once: Count = Target = " .. TG[2] .. ", RestUntil = fill + 600, FilledAt = the fill time",
			boardObj:GetAttribute("Count") == TG[2] and boardObj:GetAttribute("Target") == TG[2] and boardObj:GetAttribute("RestUntil") == clk + 600 and boardObj:GetAttribute("FilledAt") == clk, j(boardObj:GetAttributes()))
		-- the 2-hour cap: P[3] had ~180 s now; push it to 7150 s left, fill again later -> never past now + TIMED_CAP_S
		Session.mutate(P[3], function(q) q.boosts = { power2x = os.time() + 7150 } end, bTok)
		clk += 600
		Meter.step()
		presentList = { P[3] }
		Meter.step() -- the present count can only lower a fill's target (2 -> 1 present: 300)
		local g1 = #Meter.stats.granted
		T.meterSet("full")
		waitGrants(1, g1)
		local cap = power2x(P[3]) - os.time()
		check("E7 the reward stays under the 2-hour cap (7150 s left + 180 -> at most TIMED_CAP_S 7200)", cap <= Config.Boosts.TIMED_CAP_S + 1 and cap >= Config.Boosts.TIMED_CAP_S - 3, cap)
	end)

	try("F", function()
		setup()
		presentList = { P[1] }
		Meter.enable()
		for _ = 1, math.ceil(TG[1] / K3) do paid("three") end
		local g0 = #Meter.stats.granted
		check("F1 1 present, " .. math.ceil(TG[1] / K3) .. " PERFECTs = " .. TG[1] .. ": full, resting", st().restUntil == clk + 600, j(st()))
		waitGrants(1, g0)
		local r0 = Meter.stats.ignored.rest
		paid("three")
		check("F2 releases during the rest are not counted", st().count == TG[1] and Meter.stats.ignored.rest == r0 + 1)
		presentList = { P[1], P[4] } -- P4 arrives during the rest
		clk += 599
		Meter.step()
		check("F3 599 s later still resting", st().restUntil > 0)
		local g1 = #Meter.stats.granted
		clk += 1
		Meter.step()
		check("F4 at 600 s: empty, a new fill with the target for 2 present (" .. TG[2] .. "), RestUntil 0 at once",
			st().restUntil == 0 and st().count == 0 and st().target == TG[2] and boardObj:GetAttribute("RestUntil") == 0 and boardObj:GetAttribute("Count") == 0, j(st()))
		task.wait(0.3)
		check("F5 the player who came during the rest got nothing at the rest's end", #Meter.stats.granted == g1)
	end)

	try("G", function()
		setup()
		presentList = { P[1] }
		Meter.enable()
		local p0 = Meter.stats.publishes
		paid("two") -- the enable published at clk: this one waits
		paid("two")
		paid("two")
		check("G1 three releases inside one PUBLISH_S: no publish yet (the board still says 0)", Meter.stats.publishes == p0 and boardObj:GetAttribute("Count") == 0)
		clk += 1
		Meter.step()
		check("G2 a second later the loop publishes once (Count = 3 x COUNT.two, M7R2-A)", Meter.stats.publishes == p0 + 1 and boardObj:GetAttribute("Count") == 3 * M.COUNT.two, boardObj:GetAttribute("Count"))
		-- the real board
		T.reset()
		T.noLoop = true
		T.presentFn = function() return presentList end
		Meter.enable()
		local real = RS:FindFirstChild(Meter.FOLDER)
		local okOn = real ~= nil and real:IsA("Configuration") and real:GetAttribute("Target") == TG[1] and real:GetAttribute("RestUntil") == 0 and real:GetAttribute("FilledAt") == 0
		Meter.disable()
		check("G3 on: ReplicatedStorage.HussMeter (Configuration) with Count / Target / RestUntil / FilledAt; off: it is gone",
			okOn and RS:FindFirstChild(Meter.FOLDER) == nil, j(real and real:GetAttributes()))
	end)

	try("H", function()
		setup()
		presentList = { P[1] }
		Meter.enable()
		T.meterSet("count=120")
		local a = st().count
		local g0 = #Meter.stats.granted
		T.meterSet("rest")
		local resting = st().restUntil > 0 and #Meter.stats.granted == g0
		T.meterSet("reset")
		local reset = st().restUntil == 0 and st().count == 0
		T.meterSet("count=99999")
		task.wait(0.2)
		local over = st().restUntil > 0 and Meter.stats.fills > 0
		check("H1 MeterSet (seam): count=120 sets it; rest rests with no reward; reset empties; count over the target fills", a == 120 and resting and reset and over, j({ a, resting, reset, over }))
		local listed = TestHooks.HOOKS.MeterSet ~= nil and TestHooks.HOOKS.MeterTarget ~= nil
		if listed then
			workspace:SetAttribute("HFB_MeterTarget", 12)
			T.meterSet("reset")
			local t12 = st().target
			presentList = { P[1], P[2], P[3] }
			Meter.step()
			workspace:SetAttribute("HFB_MeterTarget", nil)
			check("H2 HFB_MeterTarget 12: the next fill's target is 12 and the present count does not change it", t12 == 12 and st().target == 12, j({ t12, st().target }))
		else
			note("H2 PENDING: HFB_MeterSet / HFB_MeterTarget are not in TestHooks.HOOKS yet (scripter A's lines); the meter does not read them until then")
		end
	end)
end)
if not ok then check("the check ran to the end", false, tostring(err)) end

-- cleanup (always)
pcall(function() T.reset() end)
pcall(function() boardObj:Destroy() end)
local stray = RS:FindFirstChild(Meter.FOLDER)
if stray then stray:Destroy() end
workspace:SetAttribute("HFB_Flag_HUSS_METER", nil)
workspace:SetAttribute("HFB_MeterTarget", nil)
workspace:SetAttribute("HFB_MeterSet", nil)
for _, p in ipairs(P) do if ST.session and ST.session(p) then pcall(ST.leave, p, "check") end end
local okClean = Config.Data.STORE_BASE == "MeterCheck"
for _, id in ipairs(ids) do pcall(ST.rawRemove, id) end
Config.Data.STORE_BASE = saved.base
check("Z cleanup: meter disabled with the real seams, no board left, stand-ins removed, STORE_BASE back, hooks cleared",
	okClean and Meter.state().enabled == false and RS:FindFirstChild(Meter.FOLDER) == nil and Config.Data.STORE_BASE == saved.base
		and workspace:GetAttribute("HFB_Flag_HUSS_METER") == nil and workspace:GetAttribute("HFB_MeterTarget") == nil)
print(("Meter summary: %d PASS, %d FAIL"):format(pass, fail))
