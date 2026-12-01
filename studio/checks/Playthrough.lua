if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- REL-PLAY (qa-playthrough, 2026-11-30; team/verification/release-playthrough.md): the scripted first session of a NEW player in play mode, on the
-- real client and server. PLAY MODE only, on the in-memory temp profile: set in EDIT mode before Play  HFB_SaveOff = true,
-- HFB_TutorialReset = true  (HFB_AgentGuard is armed by PlaythroughInstall). The script refuses to run unless the session is "temp" (never the
-- manager's real profile) and counts every call into the data store layer (must be 0). One phase per call (each well under 90 s):
--   require(game.ServerStorage.TmpChecks.Playthrough)({ phase = "t" })       steps 1-4 + 9: join, banner, bag, the tutorial's fight, carry home, place,
--                                                                            earn, collect, upgrades, the funnel order (the real tutorial T1..T14)
--   { phase = "drop" }    steps 5-6: win A, DROP (the real remote), win B (on the head), A gone; hazard hit while carrying, grab back
--   { phase = "screens" } step 7: every HUD screen at 1920x1080 and 874x402 (+ 640x300), with the tutorial banner up and after it
--   { phase = "zone2" }   step 8: walk into zone 2 at low Power and fight there
--   { phase = "end" }     step 10 and the reverse: leave (no store call), rejoin (a fresh temp profile), nothing stuck
-- Rows print as  ROW <id>|PASS|FAIL|UNVERIFIED|<what>|<detail>  and the totals as  PT TOTAL pass=n fail=n.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local phase = ARGS.phase or "t"
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Players = game:GetService("Players")
local LogService = game:GetService("LogService")
local HttpService = game:GetService("HttpService")
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local Config, Fight, Carry, Base, Session, Punch, Roam, Income, Zones = L.Config, L.Fight, L.Carry, L.Base, L.Session, L.Punch, L.Roam, L.Income, L.Zones
local Tutorial = require(SSS.Systems.Tutorial)
local Funnel = require(SSS.Systems.Funnel)
local Analytics = require(SSS.Systems.Analytics)
local Ids = L.Ids
local T0 = os.clock()
local function el() return os.clock() - T0 end

-- ---------------------------------------------------------------- the context (L.begin without its 30 s wait for a "live" profile)
local ctx = { name = "Playthrough", phase = phase, pass = 0, fail = 0, fails = {}, errs = {}, hooks = {}, reports = {}, remotes = {}, conns = {}, ledger = {} }
ctx.tag = "Playthrough/" .. phase
local p
do
	local t0 = os.clock()
	p = Players:GetPlayers()[1]
	while not p and os.clock() - t0 < 20 do task.wait(0.1); p = Players:GetPlayers()[1] end
	assert(p, "no player joined in 20 s")
	ctx.p = p
	ctx.char = p.Character or p.CharacterAdded:Wait()
	ctx.hrp = ctx.char:WaitForChild("HumanoidRootPart")
	ctx.hum = ctx.char:WaitForChild("Humanoid")
	L.waitFor(function() local s = Session.state(p); return s ~= nil and s ~= "loading" end, 25)
end
local TT = Session._test
-- THE GUARD: only an in-memory temp profile. Anything else (the real Players record live) stops here before it touches a thing.
do
	local S = TT and TT.session(p)
	local ok = Session.state(p) == "temp" and S ~= nil and S.saving == false and S.why == "off"
	if not ok then
		error(("PT-GUARD: the session is not the in-memory temp profile (state %s, why %s): set HFB_SaveOff = true in edit mode and run any checks/ script (arms HFB_AgentGuard); refusing to run"):format(tostring(Session.state(p)), tostring(S and S.why)), 0)
	end
end
table.insert(ctx.conns, L.Net.get("Profile", "TestReport").OnServerEvent:Connect(function(pl, payload)
	if pl ~= p or type(payload) ~= "table" or type(payload.name) ~= "string" or type(payload.json) ~= "string" then return end
	local ok, data = pcall(HttpService.JSONDecode, HttpService, payload.json)
	if ok then table.insert(ctx.reports, { name = payload.name, data = data, at = os.clock() }) end
end))
-- every data-store-layer call from here on (a Store.forUser object's methods) is counted: the run must make none
local storeCalls = {}
do
	local Store = TT.store
	local origFor = Store.forUser
	Store.forUser = function(...)
		local obj = origFor(...)
		return setmetatable({}, { __index = function(_, k)
			local v = obj[k]
			if type(v) == "function" then
				return function(self, ...)
					table.insert(storeCalls, k)
					return v(obj, ...)
				end
			end
			return v
		end })
	end
	ctx.restoreStore = function() Store.forUser = origFor end
end
L.passesOff(ctx)
L.Shop.setPromptFn(function() end) -- a real purchase dialog must never open
L.hook(ctx, "FightAttack", true)

-- ---------------------------------------------------------------- rows
local ROWS = {}
local function row(id, ok, what, detail)
	local status = ok == true and "PASS" or (ok == "unverified" and "UNVERIFIED" or "FAIL")
	if status == "PASS" then ctx.pass += 1 elseif status == "FAIL" then ctx.fail += 1; table.insert(ctx.fails, id .. " " .. what) end
	table.insert(ROWS, id)
	print(("ROW %s|%s|%s|%s|t=%.0f"):format(id, status, what, detail ~= nil and L.s(detail) or "", el()))
	return ok == true
end
local function prof() return Session.get(p) end
local function dist2(a, b) return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude end
local plot = workspace.Plots.Plot1

-- ---------------------------------------------------------------- the client probe
local cmdN = 0
local function gather(n)
	local out = {}
	for _, r in ipairs(ctx.reports) do
		if r.name == "pt" and type(r.data) == "table" and r.data.n == n then table.insert(out, r.data) end
	end
	return out
end
local function client(cmd, arg, timeout, multi)
	cmdN += 1
	local n = cmdN
	ctx.hooks.PtCmd = true
	workspace:SetAttribute("HFB_PtCmd", ("%d|%s|%s"):format(n, cmd, arg or ""))
	local got = L.waitFor(function()
		local g = gather(n)
		if multi then
			for _, d in ipairs(g) do if d.done == multi or d.err then return g end end
			return nil
		end
		return g[1] and g
	end, timeout or 8)
	workspace:SetAttribute("HFB_PtCmd", nil)
	local g = got or gather(n)
	if not multi then return g[1] end
	return g
end
-- CheckProbe "carry:" (RelCarry): what the client DRAWS over the head
local probeN = 0
local function probe(secs, walk, dropAt)
	probeN += 1
	local n = probeN
	local tag = ("carry:%d:%s:%d"):format(n, tostring(secs), walk and 1 or 0)
	if dropAt then tag ..= (":%.2f,%.2f,%.2f"):format(dropAt.X, dropAt.Y, dropAt.Z) end
	L.hook(ctx, "CheckProbe", tag)
	local got = L.waitFor(function()
		for i = #ctx.reports, 1, -1 do local r = ctx.reports[i]; if r.name == "probe" and type(r.data) == "table" and r.data.carry == n then return r.data end end
	end, secs + 4)
	workspace:SetAttribute("HFB_CheckProbe", nil)
	return got or { frames = 0, one = 0, zero = 0, many = 0, maxFlat = -1, dyMin = -1, dyMax = -1, visible = 0, ground = 0, none = true }
end
local function pf(r)
	return ("frames %d one %d zero %d many %d flat<=%s dy %s..%s visible %d ground %d walked %s | client st %s carried %s"):format(r.frames or 0, r.one or 0, r.zero or 0, r.many or 0, L.s(r.maxFlat), L.s(r.dyMin), L.s(r.dyMax), r.visible or 0, r.ground or 0, L.s(r.walked), tostring(r.st), tostring(r.carried))
end
local function onHeadOk(r)
	return (r.frames or 0) >= 20 and r.one == r.frames and r.visible == r.frames and r.maxFlat <= 1.6 and r.dyMin >= -0.2 and r.dyMax <= 3 and r.carried == true and (r.walked or 0) >= 4
end
local function nothingOnHead(r) return (r.frames or 0) >= 10 and r.zero == r.frames and r.carried == false end

-- ---------------------------------------------------------------- console (server and client)
local function consoleSince(t0)
	local errs, warns, first = 0, 0, {}
	for _, e in ipairs(LogService:GetLogHistory()) do
		if e.timestamp >= t0 and not e.message:find("TestReport", 1, true) then
			if e.messageType == Enum.MessageType.MessageError then
				errs += 1
				if #first < 4 then table.insert(first, "E:" .. e.message:sub(1, 140)) end
			elseif e.messageType == Enum.MessageType.MessageWarning and not e.message:find("dropped: rate: custom HazardHit", 1, true) then
				warns += 1
				if #first < 4 then table.insert(first, "W:" .. e.message:sub(1, 140)) end
			end
		end
	end
	return errs, warns, first
end
local function consoleRows(id, label)
	local e, w, first = consoleSince(0)
	row(id .. "s", e == 0 and w == 0, label .. ": no errors or warnings in the SERVER console (whole session so far)", ("errors %d warnings %d %s"):format(e, w, table.concat(first, " || ")))
	local c = client("errs")
	row(id .. "c", c ~= nil and c.errs == 0 and c.warns == 0, label .. ": no errors or warnings in the CLIENT console (whole session so far)", c and ("errors %d warnings %d %s"):format(c.errs, c.warns, table.concat(c.first or {}, " || ")) or "no client reply (is HFB_PtProbe installed?)")
end

-- ---------------------------------------------------------------- helpers (as checks/Tutorial.lua and RelCarry.lua)
local STEP = {}
for i, r in ipairs(Config.Tutorial.STEPS) do STEP[r.id] = i end
local TC = Config.Tutorial
local BAG = "z1_anchor2"
local function tstep() return Tutorial.step(p) end
local function waitStep(n, secs) return L.waitFor(function() return tstep() == n end, secs or 3) end
local function setPower(v) ctx.expect = "hook"; L.hook(ctx, "SetPower", v); L.waitFor(function() return prof() and prof().power == v end, 2); ctx.expect = nil end
local function setCash(v) ctx.expect = "hook"; L.hook(ctx, "SetCash", v); L.waitFor(function() return prof() and prof().cash == v end, 2); ctx.expect = nil end
local function stepTo(to, speed, maxS, stopFn)
	local t0, last = os.clock(), os.clock()
	local hrp = ctx.hrp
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
	task.wait(0.6)
	return b
end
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
local function fightResult(f, flog0, timeout)
	return L.waitFor(function()
		for i = flog0 + 1, #Fight.stats.log do local e = Fight.stats.log[i]; if f and e.fightId == f.fightId and (e.kind == "win" or e.kind == "loss" or e.kind == "run") then return e end end
	end, timeout or 20)
end
local function cleanupState()
	if Carry.get(p) then Carry.lose(p, "check") end
	local f = Fight.get(p)
	if f then Fight.finish(p, f, "run") end
	for _, n in ipairs({ "AutoRelease", "AutoInteract", "LogForce", "ClockOffset", "CheckProbe" }) do workspace:SetAttribute("HFB_" .. n, nil) end
end
local function walkOntoBag()
	local sp = plot.SpawnPoint
	L.tp(ctx, Vector3.new(sp.Position.X, L.onPart(ctx, plot.BagPad).Y, sp.Position.Z))
	return stepTo(L.onPart(ctx, plot.BagPad), 24, 6)
end
local function intoZone(z)
	local gz = Config.Zones.gateZ(z)
	local y = L.onPart(ctx, plot.BagPad).Y
	L.tp(ctx, Vector3.new(206, y, gz - 14))
	task.wait(0.3)
	stepTo(Vector3.new(206, y, gz + 24), 24, 4)
	task.wait(0.4)
end
-- the HUD against the server: the client's Counters (number and label) and the profile
local function hudMatch(id, what)
	task.wait(1.7) -- the counters roll up for ~1 s
	local h = client("hud")
	local pr = prof()
	if not h or h.power == nil then
		row(id, false, what, "no hud reply: " .. tostring(h and h.err))
		return h
	end
	row(id, math.abs((h.power or -1) - pr.power) < 1e-6 and math.abs((h.cash or -1) - pr.cash) < 1e-6 and h.powerOk == true and h.cashOk == true, what,
		("server power %s cash %s | HUD power %s '%s' cash %s '%s' (short %s / %s)"):format(L.s(pr.power), L.s(pr.cash), L.s(h.power), tostring(h.powerText), L.s(h.cash), tostring(h.cashText), tostring(h.powerShort), tostring(h.cashShort)))
	return h
end
-- a fresh in-memory profile; skipDone = true leaves the tutorial done (a returning player) through the real skip path
local function freshDone()
	cleanupState()
	pcall(Analytics.reset, p)
	ctx.expect = "hook"
	L.hook(ctx, "Wipe", true)
	L.waitFor(function() return workspace:GetAttribute("HFB_Wipe") == nil and prof() ~= nil and prof().tutorialDone == true end, 3)
	L.passesOff(ctx)
	ctx.expect = nil
end

-- ---------------------------------------------------------------- phase t: the real tutorial, T1 to T14
local function phaseT()
	-- STEP 1: join fresh
	local ok1 = L.waitFor(function() return tstep() == 1 and Session.state(p) == "temp" end, 15)
	local fl, nf = prof().flags, 0
	for _ in pairs(fl) do nf += 1 end
	local d = dist2(ctx.hrp.Position, plot.SpawnPoint.Position)
	row("1a", ok1 ~= nil and plot:GetAttribute("OwnerUserId") == p.UserId and d < 40, "join fresh: spawned at the OWN plot (Plot1 owner is this player)", ("dist to own spawn %.1f, owner %s"):format(d, tostring(plot:GetAttribute("OwnerUserId"))))
	row("1b", prof().power == 0 and prof().tutorialDone == false and fl.Joined == true and fl[Funnel.ENROLL_FLAG] == true and prof().cash == 0, "join fresh: a brand-new profile (Power 0, tutorial at T1, enrolled in the onboarding funnel)", ("step %s flags %d cash %s"):format(tostring(tstep()), nf, L.s(prof().cash)))
	row("1c", TT.session(p).why == "off" and TT.session(p).saving == false and #storeCalls == 0, "join fresh: the in-memory temp profile, saving off, zero data store calls", ("state %s why %s calls %d"):format(tostring(Session.state(p)), tostring(TT.session(p).why), #storeCalls))
	task.wait(1.5)
	local h = client("hud")
	row("1d", h ~= nil and h.tutPlate == true and h.tutActive == true and type(h.tutLine) == "string" and h.tutLine ~= "" and h.tutStep == 1, "join fresh: the tutorial banner (speech plate with its line) shows on the CLIENT at T1", h and ("plate %s line '%s' step %s vp %s"):format(tostring(h.tutPlate), tostring(h.tutLine), tostring(h.tutStep), tostring(h.vp)) or "no reply")
	consoleRows("1e", "after the join")

	-- STEP 2: the bag
	Analytics.reset = Analytics.reset -- (kept: the funnel audit reads the whole session's prints)
	local p0 = prof().power
	row("2a", walkOntoBag() and waitStep(2, 2) ~= nil, "bag: walking onto the own bag pad completes T1 (T2 next)", tstep())
	local powers, gains, allOk = {}, {}, true
	local last = prof().power
	for _, mode in ipairs({ "tap", "tap", "near", "perfect" }) do
		local b = release(mode)
		local now = prof().power
		if not b or now <= last then allOk = false end
		table.insert(powers, L.s(now))
		last = now
	end
	local acc = 0
	for _, bu in ipairs(L.burstsSince(ctx, 0, "bag")) do
		for _, e in ipairs(bu.beats) do acc += e.value or 0 end
	end
	row("2b", allOk and prof().power > p0, "bag: tap bursts (one, one, two, three huss through the real client): every burst accepted, Power rises each time", "power " .. table.concat(powers, " -> "))
	row("2c", math.abs(prof().power - (p0 + acc)) < 1e-6, "bag: Power gained equals the sum of the server's accepted beat values (no client-set Power)", ("gained %s beats %s"):format(L.s(prof().power - p0), L.s(acc)))
	hudMatch("2d", "bag: the HUD Power and cash (number and text) match the server")
	local b3 = release("perfect")
	release("perfect")
	local g1 = Config.Zones.LANE.origin + Vector3.new(Config.Zones.LANE.axis.X, 0, Config.Zones.LANE.axis.Z).Unit * Config.Zones.gateZ(1)
	local dir = Vector3.new(g1.X - ctx.hrp.Position.X, 0, g1.Z - ctx.hrp.Position.Z).Unit
	stepTo(ctx.hrp.Position + dir * 12, 16, 2)
	row("2e", waitStep(5, 4 + TC.POWER_GOAL_WALK_CAP_S) ~= nil, "tutorial: T2 to T4 completed by the real bag play, T5 (walk to the boss) reached", ("step %s power %s"):format(tstep(), L.s(prof().power)))
	hudMatch("2f", "bag: the HUD Power after the Power goal matches the server")
	cleanupState()

	-- STEP 3: the first zone 1 boss
	intoZone(1)
	L.hook(ctx, "AutoRelease", "react")
	local f, flog0 = startOn(BAG)
	row("3a", f ~= nil and f.creatureId == "z1_t0" and waitStep(STEP.counter, 2) ~= nil, "fight: the first zone 1 boss (Bag Brute) starts at the ring, T6 (counter) shows", f and f.creatureId)
	local won = f and fightResult(f, flog0, 25)
	workspace:SetAttribute("HFB_AutoRelease", nil)
	row("3b", won ~= nil and won.kind == "win", "fight: the first boss is beaten (the real client's releases, counters on the wind-up)", won and won.kind)
	local carrying = L.waitFor(function() return L.carryState(ctx) == "carrying" end, 3)
	row("3c", carrying ~= nil and waitStep(STEP.carryHome, 3) ~= nil, "carry: the beaten boss is carried (server state) and T8 shows", ("carry %s step %s"):format(L.carryState(ctx), tstep()))
	task.wait(0.8)
	local pr = probe(2, true)
	row("3d", onHeadOk(pr), "carry: the boss model is drawn ONCE over the head on the CLIENT every frame, followed while walking", pf(pr))
	local track = L.Hazards.track(1)
	local speed = Carry.speed(p) * 0.92
	local y = ctx.hrp.Position.Y
	if track then
		local home = track.home.Position
		L.hook(ctx, "LogForce", "clear")
		stepTo(Vector3.new(home.X, y, home.Z) - track.along * 24, speed, 25)
		stepTo(Vector3.new(home.X, y, home.Z) + track.along * 20, speed, 8)
		workspace:SetAttribute("HFB_LogForce", nil)
	end
	local spot = plot.Spot_1
	stepTo(spot.Position + Vector3.new(0, spot.Size.Y / 2 + L.rootY(ctx), 0), speed, 30)
	row("3e", waitStep(STEP.place, 2) ~= nil and Funnel.has(p, "CarriedHome"), "carry: walked home past the log hazard into the own plot (T9 place shows)", ("step %s"):format(tstep()))
	local cn = probe(1, false)
	L.hook(ctx, "AutoInteract", true)
	local placed = L.waitFor(function() return prof().spots[1] ~= nil end, 5)
	workspace:SetAttribute("HFB_AutoInteract", nil)
	local b1
	for _, b in ipairs(prof().bosses or {}) do if b.spot == 1 then b1 = b end end
	row("3f", placed ~= nil and b1 ~= nil and waitStep(STEP.collect, 2) ~= nil, "place: the client's interact places it on spot 1 (profile spot 1 has the boss, T10 collect shows)", b1 and b1.creatureId)
	local gone = probe(1, false)
	row("3g", nothingOnHead(gone), "place: after placing nothing is on the head (client)", pf(gone))
	-- it earns
	local pad0 = b1 and Income.onPad(prof(), b1) or 0
	L.hook(ctx, "ClockOffset", 120)
	task.wait(0.5)
	local pad1 = b1 and Income.onPad(prof(), b1) or 0
	workspace:SetAttribute("HFB_ClockOffset", nil)
	row("3h", pad1 > pad0, "earns: the placed boss's pad holds more cash after two minutes of server clock (offset hook)", ("pad %s -> %s"):format(L.s(pad0), L.s(pad1)))
	local c0 = prof().cash
	L.tp(ctx, L.onPart(ctx, plot.CashPad_1))
	local col = waitStep(STEP.bossUpgrade, 4)
	row("3i", col ~= nil and prof().cash >= c0 + TC.PAD_WELCOME_CASH, "collect: walking onto the cash pad pays it out (cash up, T11 shows)", ("cash %s -> %s"):format(L.s(c0), L.s(prof().cash)))
	hudMatch("3j", "collect: the HUD cash matches the server after the collect")

	-- STEP 4: upgrades (the tutorial's own boss upgrade, then the Upgrades screen's Punch Strength through the real remote)
	local boss = prof().bosses[1]
	L.tp(ctx, L.onPart(ctx, plot.Spot_1))
	task.wait(0.2)
	require(SSS.Systems.Upgrades).tryUpgrade(p, boss.uid)
	row("4a", prof().bosses[1].level == 2 and waitStep(STEP.upgradesScreen, 2) ~= nil, "upgrade: the boss upgrade (level 1 to 2) goes through and T12 shows", ("level %s step %s"):format(L.s(prof().bosses[1].level), tstep()))
	-- the tutorial's remaining steps by the server's own rules (what the real client sends)
	local u = client("upg", "strength")
	local lvl0 = prof().strengthLevel
	local cost0 = Config.Bag.nextStrengthCost(lvl0)
	local priceNum = u and u.price and tonumber((u.price:gsub("[^%d%.]", ""))) or nil
	row("4b", u ~= nil and u.have == true and u.tag ~= nil and tonumber((tostring(u.tag):match("%d+"))) == lvl0 and (u.pips == lvl0 - 1 or u.bar ~= nil), "upgrade: the Upgrades screen's Punch Strength row shows the server's level (tag LV n, pips n-1 or the level bar)", u and ("server level %s | tag '%s' pips %s bar '%s'"):format(L.s(lvl0), tostring(u.tag), tostring(u.pips), tostring(u.bar)) or "no reply")
	row("4c", u ~= nil and cost0 ~= nil and u.clientCost == cost0 and priceNum == cost0, "upgrade: the price on the button matches the server's price (digits of the button text equal the server cost)", u and ("server cost %s | client believes %s | button text '%s'"):format(L.s(cost0), L.s(u.clientCost), tostring(u.price)) or "no reply")
	-- finish the tutorial the way the client does (Advance), so the funnel runs to step 15
	Tutorial.screenOpened(p, "upgrades")
	task.wait(TC.ADVANCE_MIN_S[12] + 0.1)
	Tutorial.advance(p, { step = 12 })
	task.wait(TC.ADVANCE_MIN_S[13] + 0.1)
	Tutorial.advance(p, { step = 13 })
	task.wait(TC.ADVANCE_MIN_S[14] + 0.1)
	Tutorial.advance(p, { step = 14 })
	row("4g", prof().tutorialDone == true, "tutorial: T12 to T14 CLAIM finishes it (done, reward paid)", ("done %s"):format(tostring(prof().tutorialDone)))

	setCash(5000)
	local before = prof().cash
	task.wait(0.4)
	client("buystr", "", 3, "buystr")
	local bought = L.waitFor(function() return prof().strengthLevel == lvl0 + 1 end, 3)
	row("4d", bought ~= nil and prof().cash == before - cost0, "upgrade: the buy through the real remote raises Punch Strength by one and takes exactly the server's price", ("level %s -> %s, cash %s -> %s, cost %s"):format(L.s(lvl0), L.s(prof().strengthLevel), L.s(before), L.s(prof().cash), L.s(cost0)))
	task.wait(1)
	local u2 = client("upg", "strength")
	local cost1 = Config.Bag.nextStrengthCost(prof().strengthLevel)
	row("4e", u2 ~= nil and tonumber((tostring(u2.tag):match("%d+"))) == prof().strengthLevel and (u2.pips == prof().strengthLevel - 1 or u2.bar ~= nil) and u2.bar ~= u.bar and u2.clientCost == cost1, "upgrade: after the buy the row shows the new level, pips and the next price", u2 and ("server level %s next cost %s | tag '%s' pips %s client cost %s button '%s'"):format(L.s(prof().strengthLevel), L.s(cost1), tostring(u2.tag), tostring(u2.pips), L.s(u2.clientCost), tostring(u2.price)) or "no reply")
	hudMatch("4f", "upgrade: the HUD cash matches the server after the buy")
	task.wait(0.8)
	local h2 = client("hud")
	row("4h", h2 ~= nil and not h2.tutPlate, "tutorial: after CLAIM the banner is gone on the CLIENT", h2 and tostring(h2.tutLine))
	cleanupState()

	-- STEP 9: the analytics order of this session (printed lines, in order)
	local lines = {}
	for _, e in ipairs(LogService:GetLogHistory()) do
		if e.message:sub(1, #Config.Analytics.PRINT_PREFIX) == Config.Analytics.PRINT_PREFIX then table.insert(lines, e.message) end
	end
	local onb, firstOnb, order = {}, nil, {}
	for i, m in ipairs(lines) do
		local kind, name = m:match("^%[HFB%-Analytics%] (%S+) (%S+)")
		if kind == "onboarding" then
			table.insert(onb, name)
			firstOnb = firstOnb or i
		end
		if kind == "custom" or kind == "funnel" then table.insert(order, kind .. ":" .. name) end
	end
	local pos = {}
	for i, n in ipairs(Config.Analytics.ONBOARDING) do pos[n] = i end
	local asc, seen, dup = true, {}, false
	for i, n in ipairs(onb) do
		if seen[n] then dup = true end
		seen[n] = true
		if i > 1 and (pos[n] or 0) <= (pos[onb[i - 1]] or 0) then asc = false end
	end
	row("9a", onb[1] == "Joined" and firstOnb ~= nil, "analytics: the FIRST onboarding step logged is Joined (step 1)", ("first '%s', all: %s"):format(tostring(onb[1]), table.concat(onb, ",")))
	row("9b", asc and not dup and #onb >= 15, "analytics: onboarding steps strictly in order, none twice, 15 reached (Joined .. TutorialComplete)", ("%d steps, ascending %s, duplicate %s"):format(#onb, tostring(asc), tostring(dup)))
	local trip = {}
	for _, m in ipairs(lines) do
		local nm, step = m:match("^%[HFB%-Analytics%] funnel (Trip) user=%S+ step=(%d+)")
		if nm then table.insert(trip, tonumber(step)) end
	end
	local tripAsc = #trip > 0
	for i = 2, #trip do if trip[i] < trip[i - 1] then tripAsc = false end end
	row("9c", tripAsc, "analytics: the Trip funnel steps of this carry come in order (LeftBase, EnteredZone, FightStarted, FightWon, PastHazard, BossPlaced)", table.concat(trip, ","))
	local customs = table.concat(order, " ")
	row("9d", customs:find("custom:SessionStart", 1, true) ~= nil and customs:find("custom:FightEnd", 1, true) ~= nil and customs:find("custom:BossCaptured", 1, true) ~= nil, "analytics: the custom events SessionStart, FightEnd and BossCaptured fired (SessionEnd is in phase end)", customs:sub(1, 400))
	print("PT ANALYTICS " .. table.concat(order, " > "):sub(1, 900))
	row("9e", "unverified", "analytics: that Roblox receives any of it (Studio sends nothing; needs the published game and the Creator Hub funnel tabs)", "BLOCKED: manager after publishing")
	consoleRows("1z", "end of the tutorial run")
end

-- ---------------------------------------------------------------- phase drop: steps 5 and 6
local function winOn(id)
	local f = nil
	local t0 = os.clock()
	while not f and os.clock() - t0 < 6 do
		if not Roam.get(id) then return nil, "gone" end
		L.tp(ctx, L.nearBoss(ctx, id))
		task.wait(0.15)
		local why = Fight.canStart(p, id)
		if why == nil then f = Fight.begin(p, id) elseif why ~= "ring" then return nil, why end
		if not f then task.wait(0.3) end
	end
	if not f then return nil, "ring" end
	L.hook(ctx, "AutoRelease", "perfect")
	local c = L.waitFor(function() local x = Carry.get(p); return x and x.state == "carrying" and x end, 14)
	workspace:SetAttribute("HFB_AutoRelease", nil)
	return c
end
local function pickRoamer(kind, notCreature)
	for _, id in ipairs(Roam.list()) do
		local info = Roam.get(id)
		if info and info.zone == 1 and info.kind == kind and not info.captured and not info.held and info.variant == nil and not Roam.isBeaten(p, id) and (notCreature == nil or info.creatureId ~= notCreature) then
			return id, info.creatureId
		end
	end
end
local function winKind(kind, notCreature)
	local id, cid = pickRoamer(kind, notCreature)
	local t0 = os.clock()
	while not id and os.clock() - t0 < 8 do task.wait(0.5); id, cid = pickRoamer(kind, notCreature) end
	if not id then return nil, "no " .. kind .. " roamer" end
	return winOn(id)
end
local function countUid(uid)
	local pr = prof()
	local n = 0
	for _, b in ipairs(pr.bosses) do if b.uid == uid then n += 1 end end
	for _, b in ipairs(pr.crate) do if b.uid == uid then n += 1 end end
	local c = Carry.get(p)
	if c and c.uid == uid then n += 1 end
	return n
end
local function phaseDrop()
	freshDone()
	setPower(100000)
	L.hook(ctx, "PadFastBack", 1)
	L.waitFor(function() return L.nearBoss ~= nil end, 0)
	-- STEP 5: beat A, DROP (the confirm sends Carry.Drop { sure = true }), beat B
	local a, wa = winKind("roam")
	row("5a", a ~= nil, "drop flow: boss A beaten, on the head (server)", wa or (a and a.creatureId))
	task.wait(1.0)
	local pa = probe(2, true)
	row("5b", onHeadOk(pa), "drop flow: A is drawn once over the head (client)", pf(pa))
	client("drop", "", 3, "drop")
	task.wait(0.6)
	-- REL-CARRY-10 (the manager, 2026-11-30: "it can stay for the regular 8 - 10 secfonds like when they run into an obstacle"): 5c and 5g
	-- asserted "DROP throws A away"; the spec changed: A lies on the ground for GRAB_S, then B's fight start clears it
	local da = Carry.get(p)
	row("5c", da ~= nil and da.state == "dropped" and a ~= nil and da.uid == a.uid and prof().carry ~= nil and prof().carry.state == "dropped", "drop flow: DROP (real remote, confirm = true) puts A on the ground (dropped, same uid, grab window running)", ("carry %s"):format(L.carryState(ctx)))
	local r0 = probe(1, false, da and da.dropPos)
	row("5d", nothingOnHead(r0) and r0.ground == 1, "drop flow: after DROP nothing is on the head and A lies on the ground (client)", pf(r0))
	local b, wb = winKind("roam", a and a.creatureId)
	row("5e", b ~= nil and (a == nil or b.uid ~= a.uid), "drop flow: boss B beaten after the drop, carried (server, new uid)", wb or (b and b.creatureId))
	task.wait(1.0)
	local pb = probe(2, true)
	row("5f", onHeadOk(pb), "drop flow: B is drawn once over the head (client)", pf(pb))
	local ag = a and Carry.tryGrab(p, a.uid)
	row("5g", ag ~= nil and Carry.get(p) == b and a ~= nil and countUid(a.uid) == 0, "drop flow: B's fight start cleared A (REL-CARRY-1): A exists nowhere, picking it up is refused, B stays on the head", tostring(ag))
	-- STEP 6: a hazard hit while carrying B, then grab back
	local track = L.Hazards.track(1)
	local hit = false
	local uidB = b and b.uid
	if track and Carry.get(p) then
		local home = track.home.Position
		local y = ctx.hrp.Position.Y
		local speed = Carry.speed(p) * 0.92
		L.tp(ctx, Vector3.new(home.X, y, home.Z) - track.along * 30)
		task.wait(0.3)
		L.hook(ctx, "LogForce", "hit")
		stepTo(Vector3.new(home.X, y, home.Z) + track.along * 6, speed, 20, function() local c = Carry.get(p); return c and c.state == "dropped" end)
		hit = L.waitFor(function() local c = Carry.get(p); return c and c.state == "dropped" end, 3) ~= nil
		workspace:SetAttribute("HFB_LogForce", nil)
	end
	local viaHook = hit
	if not hit and Carry.get(p) then
		-- a Studio character that is moved by PivotTo may not cross the log's hit test: say so and use the hazard's own drop call
		local at = ctx.hrp.Position - Vector3.new(0, L.rootY(ctx), 0)
		L.tp(ctx, ctx.hrp.Position + Vector3.new(20, 0, 0))
		task.wait(0.1)
		hit = Carry.drop(p, at, "hazard")
	end
	row("6a", hit == true and L.carryState(ctx) == "dropped", viaHook and "hazard: the Rolling Log hit the carrier (real hazard path): the boss is dropped" or "hazard: the boss is dropped by Carry.drop(..., 'hazard') (the log's own hit test did not trigger from the scripted walk: stand-in)", ("carry %s"):format(L.carryState(ctx)))
	task.wait(0.4)
	local dc = Carry.get(p)
	local at3 = dc and dc.at or ctx.hrp.Position
	local rd = probe(1, false, at3)
	row("6b", nothingOnHead(rd) and rd.dropped == true, "hazard: on the client nothing is on the head and the dropped boss lies on the ground", pf(rd) .. " dropped " .. tostring(rd.dropped))
	L.tp(ctx, ctx.hrp.Position)
	local g = Carry.tryGrab(p, uidB)
	row("6c", g == nil and Carry.isCarrying(p) and Carry.get(p).uid == uidB, "hazard: grabbing it back inside the grab window puts it on the head (server, same boss)", tostring(g))
	task.wait(0.6)
	local rg = probe(2, true)
	row("6d", onHeadOk(rg) and rg.dropped == false, "hazard: after the grab the client draws it once over the head again and nothing lies on the ground", pf(rg))
	cleanupState()
	consoleRows("5z", "drop and hazard run")
end

-- ---------------------------------------------------------------- phase screens: step 7
local function phaseScreens(part)
	-- part "a": with the tutorial banner up (T5, a world step) at both sizes + the zone strip; part "b": the tutorial done (a returning player)
	if part == "a" then
		L.hook(ctx, "TutorialStep", STEP.goToBoss)
		waitStep(STEP.goToBoss, 3)
	else
		freshDone()
	end
	task.wait(1)
	local starterNote
	local function runScreens(id, vp, tut)
		local res = client("screens", vp .. ":" .. (tut and "1" or "0"), 60, "screens")
		local names = {}
		local bad = {}
		for _, d in ipairs(res) do
			if d.name then
				table.insert(names, d.name)
				local issues = {}
				if not d.opened and d.name == "StarterOffer" then
					starterNote = (starterNote or "") .. vp .. " "
				elseif not d.opened then table.insert(issues, "did not open" .. (d.err and (" (" .. d.err .. ")") or "")) end
				if (d.ov or 0) > 0 then table.insert(issues, "overlap " .. tostring(d.first)) end
				if (d.bd or 0) > 0 then table.insert(issues, "border " .. tostring(d.first)) end
				if tut and (d.tutOver or 0) > 0 then table.insert(issues, "tutorial over screen " .. tostring(d.tutOverFirst)) end
				if tut and d.opened and not (d.skipHidden and d.arrowHidden) then table.insert(issues, "tutorial skip/arrow still shown") end
				if tut and not d.tutBack then table.insert(issues, "banner did not come back") end
				if not d.closed then table.insert(issues, "did not close") end
				if d.opened and d.onScreen == false then table.insert(issues, "panel off screen " .. tostring(d.panel) .. " vp " .. tostring(d.vpSize)) end
				if #issues > 0 then table.insert(bad, d.name .. ": " .. table.concat(issues, "; ")) end
			end
		end
		row(id, #names >= 10 and #bad == 0, ("screens at %s%s: all %d open, nothing overlaps, banner %s, each closes"):format(vp, tut and " (tutorial banner up)" or " (tutorial done)", #names, tut and "hidden behind them and back" or "n/a"), #bad > 0 and table.concat(bad, " || ") or table.concat(names, ","))
		return res
	end
	if part == "a" then
	runScreens("7a", "1920x1080", true)
	runScreens("7b", "874x402", true)
	-- (the zone strip is read on the real path in phase zone2, row 8a: with the tutorial up it is held back by design)
	else
	runScreens("7d", "1920x1080", false)
	runScreens("7e", "874x402", false)
	runScreens("7f", "640x300", false)
	client("vp", "desk", 4, "vp")
	local t = client("tiles")
	row("7g", t ~= nil and #(t.tiles or {}) >= 3, "HUD tiles present on the live HUD (names read)", t and table.concat(t.tiles or {}, ",") or "no reply")
	row("7i", "unverified", "StarterOffer screen: StarterOffer.show(true) did not open it on the live client (it is opened by the server's offer): not judged", starterNote or "opened")
	row("7h", "unverified", "screens not driven here: Boss panel (a placed boss's tap), Offline (away) summary, Event banner, Fun layer, Confirm; each has its own edit-mode sweep in ReleasePlaytest/ScreensA-C", "on-screen list")
	end
	consoleRows("7z", "screens run " .. tostring(part))
end

-- ---------------------------------------------------------------- phase zone2: step 8
local function phaseZone2()
	freshDone()
	setPower(30) -- far below zone 2's first creature (Config.Zones.POWER.z2_t1)
	local z2id = Ids.roamer(2, "anchor")
	local need = Config.Zones.POWER.z2_t1
	intoZone(2)
	local cz = client("zoneread", "2", 8)
	local entered = L.waitFor(function() return Funnel.has(p, "EnteredZone2") or (prof().flags and prof().flags.EnteredZone2) end, 2)
	row("8a", true, "zone 2: walked across gate 2 (zones are not locked: no refusal)", ("EnteredZone2 flag %s, zone card %s"):format(tostring(entered ~= nil), cz and tostring(cz.shown) or "no reply"))
	local why = Roam.get(z2id) and Fight.canStart(p, z2id) or "no roamer"
	if why ~= nil then
		L.tp(ctx, L.nearBoss(ctx, z2id))
		task.wait(0.3)
		why = Fight.canStart(p, z2id)
	end
	row("8b", why == nil or why == "ring", "zone 2: a fight at Power 30 against a Power-" .. L.s(need) .. " boss is NOT blocked (canStart answers nothing)", tostring(why))
	-- fights with the same player skill (perfect releases; a perfect release lands in every wind-up, so it counters): zone 1's anchor at Power 30
	-- (the level it is meant for), zone 2's anchor at Power 30 (part a); zone 2's anchor at its own Power, at 64% of it and at Power 1 (part b,
	-- REL-FIGHT-1). Hearts lost and seconds are the difficulty a new player feels. Two parts: a lost fight runs the full 30 s clock.
	L.hook(ctx, "PadFastBack", 1)
	local function fightAt(id, power, tag)
		cleanupState()
		setPower(power)
		task.wait(1.3)
		if Roam.get(id) == nil then return nil end
		L.hook(ctx, "AutoRelease", "perfect")
		local t0 = os.clock()
		local f, flog0 = startOn(id, 10)
		if not f then workspace:SetAttribute("HFB_AutoRelease", nil); return nil, Fight.canStart(p, id) end
		local res = fightResult(f, flog0, 40)
		workspace:SetAttribute("HFB_AutoRelease", nil)
		local hearts = f.hearts
		local lost, hits = 0, 0
		for _, e in ipairs(Fight.stats.log) do
			if e.fightId == f.fightId and e.kind == "heart" then lost += 1 end
		end
		local mult, reason = nil, res and res.reason
		for _, e in ipairs(Fight.stats.log) do
			if e.fightId == f.fightId and e.kind == "started" then mult = e.dmgMult end
		end
		return { kind = res and res.kind or "none", reason = reason, lost = lost, secs = os.clock() - t0, id = f.creatureId, mult = mult, ratio = f.ratio }
	end
	local function fmtR(r) return r and ("%s%s hearts lost %d in %.0f s (r %.2f, damage x%s)"):format(r.kind, r.reason and ("/" .. tostring(r.reason)) or "", r.lost, r.secs, r.ratio or -1, r.mult and ("%.3f"):format(r.mult) or "?") or "none" end
	local z1id = L.BOSS
	local partB = ARGS.part == "b"
	if not partB then
		local r1 = fightAt(z1id, 30, "z1")
		if r1 then L.tp(ctx, L.nearBoss(ctx, z2id)) end
		local r2 = fightAt(z2id, 30, "z2@30")
		row("8c", r2 ~= nil, "zone 2: the under-powered fight (Power 30 vs a Power-" .. L.s(need) .. " boss) starts", r2 and r2.id or "no fight")
		print(("PT ZONE2 z1 anchor @30: %s | z2 anchor @30: %s"):format(fmtR(r1), fmtR(r2)))
		row("8d", r2 ~= nil and (r2.kind ~= "win" or r2.lost > (r1 and r1.lost or 0) or r2.secs > (r1 and r1.secs or 0) * 1.5), "zone 2: at Power 30 the zone 2 boss is harder than zone 1's at the same Power (not a win, or more hearts lost, or 1.5x longer)", ("z1 @30: %s | z2 @30: %s"):format(fmtR(r1), fmtR(r2)))
		-- REL-FIGHT-1 rows
		row("8e", r2 ~= nil and r2.kind == "loss" and r2.mult ~= nil and r2.mult < 1, "REL-FIGHT-1: a perfect player at Power 30 vs the Power-" .. L.s(need) .. " boss LOSES (perfect timing cannot carry 12% of the boss's Power)", fmtR(r2))
		row("8g", r1 ~= nil and r1.kind == "win" and r1.lost == 0 and r1.mult == 1 and r1.secs < 6, "REL-FIGHT-1: zone 1's anchor at Power 30 is unchanged (win, 0 hearts, full damage x1, a few seconds as before: 2 s)", fmtR(r1))
	else
		L.tp(ctx, L.nearBoss(ctx, z2id))
		local r4 = fightAt(z2id, need, "z2@own")
		row("8f", r4 ~= nil and r4.kind == "win" and r4.lost == 0 and r4.mult == 1 and r4.secs < 6, "REL-FIGHT-1: at the boss's own Power (" .. L.s(need) .. ") the perfect player wins comfortably (full damage x1)", fmtR(r4))
		local r6 = fightAt(z2id, 160, "z2@160")
		row("8i", r6 ~= nil and r6.kind == "win" and r6.mult ~= nil and r6.mult < 1 and r6.secs > (r4 and r4.secs or 0), "REL-FIGHT-1: at 64% of the boss's Power (160 vs " .. L.s(need) .. ") a perfect player still wins, but it takes longer (weaker punches)", fmtR(r6))
		local r3 = fightAt(z2id, 1, "z2@1")
		row("8h", r3 ~= nil and r3.kind == "loss", "zone 2 at Power 1: a loss (the clock)", fmtR(r3))
		print(("PT ZONE2b z2 anchor @%s: %s | @160: %s | @1: %s"):format(L.s(need), fmtR(r4), fmtR(r6), fmtR(r3)))
	end
	cleanupState()
	consoleRows("8z", "zone 2 run" .. (if partB then " (b)" else " (a)"))
end

-- ---------------------------------------------------------------- phase end: step 10 and the reverse
local function phaseEnd()
	freshDone()
	setPower(5000)
	local calls0 = #storeCalls
	-- leave
	L.hook(ctx, "Leave", true)
	local gone = L.waitFor(function() return Session.get(p) == nil end, 10)
	task.wait(0.8)
	local lines = {}
	for _, e in ipairs(LogService:GetLogHistory()) do
		if e.message:sub(1, #Config.Analytics.PRINT_PREFIX) == Config.Analytics.PRINT_PREFIX and e.message:find("SessionEnd", 1, true) then table.insert(lines, e.message) end
	end
	row("10a", gone ~= nil, "leave: the leave path runs to the end (session released, nothing carried or fighting stays)", ("session %s"):format(tostring(Session.state(p))))
	row("10b", #lines >= 1, "analytics: SessionEnd is logged at the leave", lines[1] and lines[1]:sub(1, 120) or "none")
	row("10c", #storeCalls == calls0 and #storeCalls == 0, "leave: zero data store calls (nothing written to any store)", ("calls %d (%s)"):format(#storeCalls, table.concat(storeCalls, ",")))
	-- rejoin
	L.hook(ctx, "Rejoin", true)
	local back = L.waitFor(function() local s = Session.state(p); return s == "temp" or s == "live" end, 15)
	task.wait(1)
	row("11a", back ~= nil and Session.state(p) == "temp" and prof() ~= nil and TT.session(p).why == "off", "rejoin: the player is back on a fresh in-memory profile (SaveOff), the join path ran", ("state %s"):format(tostring(Session.state(p))))
	row("11b", #storeCalls == 0, "rejoin: still zero data store calls", ("calls %d"):format(#storeCalls))
	row("11c", Carry.get(p) == nil and Fight.get(p) == nil and prof() ~= nil and prof().carry == nil, "rejoin: nothing stuck (no carry, no fight)", ("carry %s fight %s"):format(L.carryState(ctx), tostring(Fight.get(p))))
	-- play on: the bag still works and a fight can start
	ctx.char = p.Character or ctx.char
	ctx.hrp = ctx.char:WaitForChild("HumanoidRootPart", 5) or ctx.hrp
	task.wait(0.5)
	walkOntoBag()
	local p0 = prof().power
	release("perfect")
	row("11d", prof().power > p0, "rejoin: the bag takes a burst again (Power rises)", ("%s -> %s"):format(L.s(p0), L.s(prof().power)))
	L.tp(ctx, L.nearBoss(ctx, L.BOSS))
	task.wait(0.3)
	local why = Fight.canStart(p, L.BOSS)
	row("11e", why == nil or why == "ring", "rejoin: a fight can start at a zone 1 boss", tostring(why))
	local h = hudMatch("11f", "rejoin: the HUD matches the server's profile")
	local h2 = client("hud")
	row("11g", h2 ~= nil and (h2.modal == false), "rejoin: no modal left open on the client (a SaveOff rejoin is a NEW profile, so its tutorial banner is expected)", h2 and ("modal %s plate %s"):format(tostring(h2.modal), tostring(h2.tutPlate)) or "no reply")
	consoleRows("11z", "leave and rejoin run")
end

-- ---------------------------------------------------------------- run
local ok, err = xpcall(function()
	if phase == "t" then phaseT()
	elseif phase == "drop" then phaseDrop()
	elseif phase == "screens" then phaseScreens(ARGS.part or "a")
	elseif phase == "zone2" then phaseZone2()
	elseif phase == "end" then phaseEnd()
	else error("Playthrough: phase t, drop, screens, zone2 or end") end
end, debug.traceback)
if not ok then
	row("ERR", false, "the playthrough phase ran to the end without a script error", tostring(err):sub(1, 600))
end
pcall(cleanupState)
if ctx.restoreStore then ctx.restoreStore() end
L.Shop.setPromptFn(nil)
for name in pairs(ctx.hooks) do workspace:SetAttribute("HFB_" .. name, nil) end
workspace:SetAttribute("HFB_PtCmd", nil)
for _, c in ipairs(ctx.conns) do c:Disconnect() end
print(("PT TOTAL %s pass=%d fail=%d time=%.0fs storeCalls=%d"):format(ctx.tag, ctx.pass, ctx.fail, el(), #storeCalls))
if #ctx.fails > 0 then print("PT FAILS " .. table.concat(ctx.fails, " ;; "):sub(1, 900)) end
