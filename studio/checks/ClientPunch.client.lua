if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-04: client probe for the release huss (Controllers/Hold, BurstClock 1/2/3, Input edges, AutoHold, the fight hold).
-- (Replaces the M2-07 ring probe, renamed in place; the M2-07 camera and defeat rows are FightCameraProbe's and M3-07's.)
-- Installed as StarterPlayerScripts.HFB_ClientPunchProbe for the check only, removed after. The server side (stand the
-- player on the bag pad or in Chomp Frog's ring, set Power, the PassOwned hook) is in the check's play-mode calls.
-- Workspace.HFB_M304Phase (check-only switch): "bag" (A-E grades, beats, lag correction) and "bag2" (F-G stand-in server answers, touch path), "hooks1".."hooks3" (AutoRelease modes), "fight" (the fight hold and
-- the slot Miss), "auto" (AutoHold and the takeover). Results go out as Profile.TestReport m304_<n> and print() "M304|".
-- LIMIT: real key / mouse / touch events can not be injected (VirtualInputManager needs RobloxScript capability): edges go
-- through Input.fire / Input.release (what the handlers and the button call), and the edge TRACKING (rawId claims, TouchEnded,
-- InputEnded) through Input._began / Input._ended with stand-in InputObject tables. A real finger is on the manager's list.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local C = script.Parent:WaitForChild("Controllers")
local Hold = require(C:WaitForChild("Hold"))
local Fight = require(C:WaitForChild("Fight"))
local Input = require(C:WaitForChild("Input"))
local BurstClock = require(C:WaitForChild("BurstClock"))
local Audio = require(C:WaitForChild("Audio"))
local AutoHold = require(C:WaitForChild("AutoHold"))
local Config = require(RS.Shared:WaitForChild("Config"))
local Net = require(RS.Shared:WaitForChild("Net"))
local P = Config.Punch
local lp = Players.LocalPlayer
local n = 0
local passN, failN = 0, 0
local function report(line)
	n += 1
	print("M304|" .. line)
	Net.get("Profile", "TestReport"):FireServer({ name = "m304_" .. n, json = HttpService:JSONEncode({ line = line:sub(1, 900) }) })
	task.wait(0.25)
end
local function check(name, cond, detail)
	if cond then passN += 1 else failN += 1 end
	report(("%s %s%s"):format(cond and "PASS" or "FAIL", name, detail and (" | " .. detail) or ""))
end
local function waitUntil(t) while os.clock() < t do RunService.Heartbeat:Wait() end end
local function kv(t) local o = {} for k, v in pairs(t) do if v ~= 0 then table.insert(o, k .. "=" .. tostring(v)) end end table.sort(o) return table.concat(o, " ") end
local function fmt(x) return x and string.format("%.3f", x) or "nil" end

-- a spy on the bar view: forwards every call to the real view and records it
local realView = Hold.getView()
local calls = {}
local spy = setmetatable({}, { __index = function(_, k)
	return function(...)
		table.insert(calls, { k, ... })
		local f = realView and realView[k]
		if type(f) == "function" then return f(...) end
	end
end })
Hold.setView(spy)
local function countCalls(name, arg1)
	local c = 0
	for _, e in ipairs(calls) do if e[1] == name and (arg1 == nil or e[2] == arg1) then c += 1 end end
	return c
end

-- M4-Q1 fix 7: a spy on the bag's Power pop (Main calls views.Counters.popPower with the amount it shows)
local Counters = require(script.Parent:WaitForChild("Ui"):WaitForChild("Counters"))
local popLog = {}
local popOrig = Counters.popPower
Counters.popPower = function(amount, ...)
	table.insert(popLog, amount)
	return popOrig(amount, ...)
end
local BoostRead = require(RS.Shared:WaitForChild("BoostRead"))

-- beats per burst
local beats = {}
BurstClock.onBeat(function(ev) beats[ev.burstId] = beats[ev.burstId] or {}; table.insert(beats[ev.burstId], { ev.n, ev.firedAt, ev.noContact }) end)
local function beatsOf(id) return beats[id] or {} end

local seqN = 0
local function waitIdle() while Hold.current().phase ~= "idle" or os.clock() < Hold.busyEnd() do RunService.Heartbeat:Wait() end end
local function serverResult(seq, timeout)
	local t0 = os.clock()
	while os.clock() - t0 < (timeout or 2.5) do
		for _, r in ipairs(Hold.results) do if r.kind == "result" and r.seq == seq then return r end end
		task.wait(0.05)
	end
end
local function logOf(seq) for i = #Hold.log, 1, -1 do if Hold.log[i].seq == seq then return Hold.log[i] end end end
local function sentOf(seq, phase) local c = 0 for _, s in ipairs(Hold.sentLog) do if s.seq == seq and s.phase == phase then c += 1 end end return c end

-- one hold through the real edges: press now (or when the bar can start), let go at start + h (nil = never)
local function holdFor(h, opts)
	opts = opts or {}
	if not opts.noWait then waitIdle() end
	seqN += 1
	local rawId = "probe" .. seqN
	Input.fire("punch", opts.source or "keyboard", os.clock(), rawId)
	local cur = Hold.current()
	if h then
		waitUntil(cur.startLocal + h)
		Input.release(opts.source or "keyboard", os.clock(), rawId)
	end
	return cur.seq, cur, rawId
end

local function settle(sec) task.wait(sec or 0.75) end

repeat task.wait(0.5) until lp.Character and Net.get("Punch", "Huss")
-- M3 gate fix (2026-11-28): the server side is studio/checks/ClientPunchSetup.lua; it sets HFB_M304Phase once the player
-- stands where the phase needs. Until then (any other check's play session) this probe does nothing. One phase per session.
repeat task.wait(0.25) until workspace:GetAttribute("HFB_M304Phase") ~= nil
task.wait(0.5)
local phase = tostring(workspace:GetAttribute("HFB_M304Phase"))

local part = tonumber(phase:match("^bag(%d)$")) or 1
if phase:match("^bag") then
	local z = P.zone(Hold.current().power, Hold.current().rebirths, Hold.current().speed)
	report(("config power %s rebirths %s speed %s zone T %s w3 %s w2 %s barEnd %s centre %s"):format(tostring(Hold.current().power), tostring(Hold.current().rebirths), tostring(Hold.current().speed), fmt(z.T), fmt(z.w3), fmt(z.w2), fmt(z.barEnd), fmt(z.centre)))
	repeat task.wait(0.2) until Hold.onBagPad()
	check("on the bag pad (client test)", Hold.current().context == "bag")
	local singles0 = Audio.stats.singles

	local seq, e, bl, r, f0, s0
	local cur
	if part == 1 then
	-- A: tap = one huss
	f0, s0 = Audio.stats.fPlays, Audio.stats.singles
	seq, cur = holdFor(0.05)
	task.wait(0.05)
	e = logOf(seq)
	check("A tap: grade one how tap", e and e.grade == "one" and e.how == "tap", e and (e.grade .. "/" .. e.how .. " h " .. fmt(e.h)))
	check("A tap: one beat, one single huss, no F", #beatsOf(BurstClock.running() or 0) <= 1 and Audio.stats.singles == s0 + 1 and Audio.stats.fPlays == f0)
	check("A tap: sent one down and one up (no double send)", sentOf(seq, "down") == 1 and sentOf(seq, "up") == 1)
	check("A tap: view got landed('one') and setSpent(true)", countCalls("landed", "one") >= 1 and countCalls("setSpent", true) >= 1)
	r = serverResult(seq)
	check("A tap: server result one", r and r.grade == "one" and r.accepted ~= false, r and (tostring(r.grade) .. "/" .. tostring(r.how) .. " off " .. tostring(r.offMs)) or "no result")
	settle(0.4)
	check("A tap: spent look off after the busy time", (function() waitIdle(); task.wait(0.1); return Hold.current().phase == "idle" end)())

	-- M4-Q1 fix 4: a tap pressed and released inside the dim of the one before is swallowed and the button answers with a shake
	do
		local ref0, busy0 = countCalls("refused"), Hold.counts.busy
		holdFor(0.05)
		seqN += 1
		local rawB = "probe" .. seqN
		Input.fire("punch", "keyboard", os.clock(), rawB)
		task.wait(0.05)
		Input.release("keyboard", os.clock(), rawB)
		task.wait(0.15)
		check("A2 a swallowed tap in the dim calls view.refused once (counts.busy +1)", countCalls("refused") == ref0 + 1 and Hold.counts.busy == busy0 + 1, ("refused +%d busy +%d"):format(countCalls("refused") - ref0, Hold.counts.busy - busy0))
		settle(0.4)
	end

	-- M4-Q1 fix 7: the pop of a one-huss tap counts the Power boost and the rebirth multiplier (a local 2x on the boost attribute for one tap)
	do
		local old = lp:GetAttribute(Config.Boosts.ATTR_PREFIX .. "power")
		local mult = Config.Rebirth.POWER_MULT(Hold.current().rebirths or 0)
		local function popOfTap()
			local n0 = #popLog
			holdFor(0.05)
			task.wait(0.2)
			return popLog[n0 + 1]
		end
		lp:SetAttribute(Config.Boosts.ATTR_PREFIX .. "power", 1)
		local p1 = popOfTap()
		settle(0.4)
		lp:SetAttribute(Config.Boosts.ATTR_PREFIX .. "power", 2)
		local p2 = popOfTap()
		lp:SetAttribute(Config.Boosts.ATTR_PREFIX .. "power", old)
		check("A3 the bag pop counts the 2x Power boost and the rebirth multiplier", p1 ~= nil and p2 ~= nil and math.abs(p2 - 2 * p1) < 1e-6 and math.abs(p1 - Config.Bag.STRENGTH_VALUE(Config.Bag.DEFAULT_STRENGTH) * P.HUSS_VALUE.one * mult) < 1e-6, ("pop %s then %s, rebirth x%s, BoostRead %s"):format(tostring(p1), tostring(p2), tostring(mult), tostring(BoostRead.get("power"))))
		settle(0.4)
	end

	-- B: perfect = three
	z = Hold.current().zone or P.zone(Hold.current().power, Hold.current().rebirths, Hold.current().speed)
	f0, s0 = Audio.stats.fPlays, Audio.stats.singles
	local calls0 = countCalls("landed", "three")
	seq, cur = holdFor(P.zone(Hold.current().power, Hold.current().rebirths, Hold.current().speed).centre)
	local id = logOf(seq) and logOf(seq).t0
	task.wait(0.55)
	e = logOf(seq)
	check("B perfect: grade three", e and e.grade == "three", e and (e.grade .. "/" .. e.how .. " h " .. fmt(e.h) .. " off " .. string.format("%.1f", e.offMs) .. "ms"))
	check("B perfect: F plays once, no single huss", Audio.stats.fPlays == f0 + 1 and Audio.stats.singles == s0)
	check("B perfect: view landed('three') (the PERFECT float)", countCalls("landed", "three") == calls0 + 1)
	local bl = {}
	for _, ev in ipairs(BurstClock.log) do if ev.t0 == (e and e.t0) then table.insert(bl, ev) end end
	local ok3 = #bl == 3 and bl[1].n == 1 and bl[2].n == 2 and bl[3].n == 3
	check("B perfect: three beats 1,2,3 at 0 / 0.213 / 0.401", ok3 and math.abs(bl[2].firedAt - 0.213) < 0.05 and math.abs(bl[3].firedAt - 0.401) < 0.05, ok3 and string.format("%.3f %.3f %.3f", bl[1].firedAt, bl[2].firedAt, bl[3].firedAt) or ("n=" .. #bl))
	r = serverResult(seq)
	check("B perfect: server result three", r and r.grade == "three", r and (tostring(r.grade) .. " off " .. tostring(r.offMs)) or "no result")

	end
	if part == 2 then
	-- C: near miss = two (the middle of one near band), then far / late = one
	local zc = P.zone(Hold.current().power, Hold.current().rebirths, Hold.current().speed)
	f0, s0 = Audio.stats.fPlays, Audio.stats.singles
	seq = holdFor(zc.centre - (zc.w3 + zc.w2) / 2)
	task.wait(0.4)
	e = logOf(seq)
	bl = {}
	for _, ev in ipairs(BurstClock.log) do if ev.t0 == (e and e.t0) then table.insert(bl, ev) end end
	check("C near: grade two, two beats, two single hussies, no F", e and e.grade == "two" and #bl == 2 and Audio.stats.singles == s0 + 2 and Audio.stats.fPlays == f0, e and (e.grade .. " beats " .. #bl .. " singles +" .. (Audio.stats.singles - s0)))
	r = serverResult(seq)
	check("C near: server result two", r and r.grade == "two", r and tostring(r.grade) or "no result")
	seq = holdFor(zc.centre - zc.w2 - 0.05)
	e = logOf(seq); r = serverResult(seq)
	check("C far (early): one, how early", e and e.grade == "one" and e.how == "early" and r and r.grade == "one", e and (e.grade .. "/" .. e.how))
	seq = holdFor(zc.centre + zc.w2 + 0.05)
	e = logOf(seq); r = serverResult(seq)
	check("C far (late): one, how late", e and e.grade == "one" and e.how == "late" and r and r.grade == "one", e and (e.grade .. "/" .. e.how))

	-- D: held past the bar: lets go at barEnd as one huss (over); one up only
	seq, cur = holdFor(nil)
	waitUntil(cur.startLocal + cur.zone.barEnd + 0.15)
	e = logOf(seq)
	check("D over: client lets go at barEnd, one huss how over", e and e.grade == "one" and e.how == "over" and math.abs(e.h - cur.zone.barEnd) < 0.02, e and (e.grade .. "/" .. e.how .. " h " .. fmt(e.h) .. " barEnd " .. fmt(cur.zone.barEnd)))
	check("D over: sent one down and one up", sentOf(seq, "down") == 1 and sentOf(seq, "up") == 1)
	r = serverResult(seq)
	check("D over: server result one", r and r.grade == "one", r and (tostring(r.grade) .. "/" .. tostring(r.how)) or "no result")

	end
	if part == 3 then
	local zc = P.zone(Hold.current().power, Hold.current().rebirths, Hold.current().speed)
	-- E: prediction then correction: the server sees the release 300 ms late (SendLag): mismatch -> its own receipt hold
	workspace:SetAttribute("HFB_SendLag", "0,300")
	local down0, dng0, pd0 = Hold.counts.downgraded, Hold.counts.downgraded, Hold.counts.perfectDowngraded
	seq = holdFor(zc.centre)
	e = logOf(seq)
	task.wait(1)
	workspace:SetAttribute("HFB_SendLag", nil)
	e = logOf(seq)
	bl = {}
	for _, ev in ipairs(BurstClock.log) do if ev.t0 == (e and e.t0) then table.insert(bl, ev) end end
	check("E lag: client predicted three at once", e and e.grade == "three")
	check("E lag: server answered lower, client corrected (beat 3 cut)", e and e.serverGrade ~= nil and e.serverGrade ~= "three" and Hold.counts.downgraded == dng0 + 1 and #bl == 2, e and ("server " .. tostring(e.serverGrade) .. " beats " .. #bl .. " change " .. tostring(e.change)))
	check("E lag: the PERFECT float was not retracted, counted", Hold.counts.perfectDowngraded == pd0 + 1)

	-- F: stand-in server answers (no real server): downgrade, upgrade, refusal
	local realSender = nil
	Hold.setSender(function() end)
	settle(0.9)
	waitIdle()
	local zz = P.zone(Hold.current().power, Hold.current().rebirths, Hold.current().speed)
	local fades0 = Audio.stats.fades
	seq = holdFor(zz.centre)
	task.wait(0.05)
	Hold.applyResult({ seq = seq, accepted = true, context = "bag", grade = "one", how = "late", hussies = 1, heldS = 1, offMs = 200, gains = { 1 }, t0 = 0, busyUntil = workspace:GetServerTimeNow() + 0.8 })
	task.wait(0.5)
	e = logOf(seq)
	bl = {}
	for _, ev in ipairs(BurstClock.log) do if ev.t0 == (e and e.t0) then table.insert(bl, ev) end end
	check("F downgrade three->one: beats fired = 1, F faded", #bl == 1 and Audio.stats.fades >= fades0 + 1, "beats " .. #bl .. " fades +" .. (Audio.stats.fades - fades0))
	settle(1)
	waitIdle()
	seq = holdFor(0.05)
	task.wait(0.05)
	Hold.applyResult({ seq = seq, accepted = true, context = "bag", grade = "two", how = "zone", hussies = 2, heldS = 1, offMs = 90, gains = { 2, 2 }, t0 = 0, busyUntil = workspace:GetServerTimeNow() + 0.55 })
	task.wait(0.5)
	e = logOf(seq)
	bl = {}
	for _, ev in ipairs(BurstClock.log) do if ev.t0 == (e and e.t0) then table.insert(bl, ev) end end
	check("F upgrade one->two: beat 2 added, never a replay", #bl == 2 and bl[1].n == 1 and bl[2].n == 2, "beats " .. #bl)
	settle(1)
	waitIdle()
	fades0 = Audio.stats.fades
	seq = holdFor(zz.centre)
	task.wait(0.05)
	Hold.applyResult({ seq = seq, accepted = false, reason = "rate", context = "bag" })
	task.wait(0.5)
	e = logOf(seq)
	bl = {}
	for _, ev in ipairs(BurstClock.log) do if ev.t0 == (e and e.t0) then table.insert(bl, ev) end end
	check("F refusal: burst cancelled (1 beat fired, F faded 30 ms), busy cleared", #bl == 1 and Audio.stats.fades == fades0 + 1 and Hold.current().phase == "idle", "beats " .. #bl)
	Hold.setSender(nil)
	settle(1)

	end
	if part == 4 then
	-- G: the touch path with stand-in InputObjects (processed GUI touch, TouchEnded of that touch, other fingers, order)
	local function io(typeName, key) return { UserInputType = Enum.UserInputType[typeName], KeyCode = key or Enum.KeyCode.Unknown, UserInputState = Enum.UserInputState.Begin } end
	waitIdle()
	local ioA = io("Touch")
	local down0s = Hold.counts.downs
	Input._began(ioA, true) -- UserInputService.InputBegan first (processed: it began on the button)
	Input.buttonDown(nil) -- then the button's down callback
	check("G touch (began first): hold open on the button's rawId", Hold.current().phase == "holding" and tostring(Hold.current().rawId):sub(1, 3) == "btn", tostring(Hold.current().rawId))
	local ioB = io("Touch")
	Input._began(ioB, false); Input._ended(ioB) -- another finger taps elsewhere
	check("G touch: another finger's end does not end the hold", Hold.current().phase == "holding")
	task.wait(0.06)
	Input._ended(ioA)
	check("G touch: that touch's TouchEnded ends it (tap, one)", Hold.current().phase ~= "holding" and Hold.counts.downs == down0s + 1, Hold.current().phase)
	settle(1); waitIdle()
	local ioC = io("Touch")
	Input.buttonDown(nil) -- the button first, then UserInputService.InputBegan within 0.1 s
	Input._began(ioC, true)
	task.wait(0.06)
	Input._ended(ioC)
	check("G touch (button first): claimed and released by its touch", Hold.current().phase ~= "holding" and Input.held and next(Input.held) == nil)
	settle(1); waitIdle()
	local ioM = io("MouseButton1")
	Input._began(ioM, true); Input.buttonDown(nil)
	local open = Hold.current().phase == "holding"
	task.wait(0.06)
	Input._ended(io("MouseButton1"))
	check("G mouse on the button: click opens, the mouse release ends", open and Hold.current().phase ~= "holding")
	settle(1); waitIdle()
	local ioF = io("Keyboard", Enum.KeyCode.F)
	Input._began(ioF, false)
	check("G key F: press opens a hold (source keyboard)", Hold.current().phase == "holding")
	local d1, u1 = Hold.counts.sentDown, Hold.counts.sentUp
	Input._began(io("MouseButton1"), false) -- a second press while holding: ignored, no second down
	Input._ended(io("MouseButton1")) -- ...and its release does not end the F hold
	Input._ended(io("Keyboard", Enum.KeyCode.E))
	check("G a second input while holding: ignored (no second down), wrong release ignored", Hold.current().phase == "holding" and Hold.counts.sentDown == d1 and Hold.counts.sentUp == u1, ("sentDown +%d sentUp +%d holdingIgnored %d wrongRaw %d"):format(Hold.counts.sentDown - d1, Hold.counts.sentUp - u1, Hold.counts.holdingIgnored, Hold.counts.wrongRaw))
	task.wait(0.06)
	Input._ended(io("Keyboard", Enum.KeyCode.F))
	check("G key F: its release ends the hold", Hold.current().phase ~= "holding")
	settle(1); waitIdle()
	Input._began(io("Gamepad1", Enum.KeyCode.ButtonR2), false)
	local pad = Hold.current().phase == "holding"
	task.wait(0.06)
	Input._ended(io("Gamepad1", Enum.KeyCode.ButtonR2))
	check("G gamepad R2: opens and the release ends it (source gamepad)", pad and Hold.current().phase ~= "holding")
	settle(1)

	end -- part 4
	report(("DONE %s: %d PASS %d FAIL"):format(phase, passN, failN))

elseif phase:match("^hooks") then
	local HOOK_SETS = { hooks1 = { "perfect", "mix" }, hooks2 = { "tap", "double" }, hooks3 = { "early", "mash" } }
	repeat task.wait(0.2) until Hold.onBagPad()
	-- H: the AutoRelease hook through the real path
	for _, mode in ipairs(HOOK_SETS[phase] or { "perfect" }) do
		waitIdle()
		local g0 = { one = Hold.counts.one, two = Hold.counts.two, three = Hold.counts.three, taps = Hold.counts.taps, forged = Hold.counts.forged, hi = Hold.counts.holdingIgnored }
		workspace:SetAttribute("HFB_AutoRelease", mode)
		if mode == "mix" then workspace:SetAttribute("HFB_AutoMix", "25,25,25,25") end
		task.wait(if mode == "mash" then 2.5 elseif mode == "tap" or mode == "double" then 4 else 7)
		workspace:SetAttribute("HFB_AutoRelease", nil)
		workspace:SetAttribute("HFB_AutoMix", nil)
		if Hold.current().phase == "holding" then
			task.wait(1.4)
		end
		local d = { one = Hold.counts.one - g0.one, two = Hold.counts.two - g0.two, three = Hold.counts.three - g0.three, taps = Hold.counts.taps - g0.taps, forged = Hold.counts.forged - g0.forged }
		local ok
		if mode == "perfect" then ok = d.three >= 2 and d.two == 0 and d.one <= 1 -- one: the hold the hook left open when it was cleared
		elseif mode == "tap" then ok = d.taps >= 2 and d.three == 0 and d.two == 0
		elseif mode == "mix" then ok = d.three + d.two + d.one >= 3
		elseif mode == "double" then ok = d.three >= 1 and d.forged >= 1
		elseif mode == "early" then ok = d.three >= 2
		else ok = d.taps >= 5 end
		check("H AutoRelease=" .. mode, ok, kv(d))
		settle(1)
	end
	report("counts " .. kv(Hold.counts) .. " | input " .. kv(Input.counts))
	-- every hold got one down and at most one up
	local dup = 0
	local seen = {}
	for _, s in ipairs(Hold.sentLog) do
		local k = s.seq .. s.phase
		if seen[k] then dup += 1 end
		seen[k] = true
	end
	check("H no duplicate sends in the last " .. #Hold.sentLog .. " edges", dup == 0, "dups " .. dup)
	report(("DONE %s: %d PASS %d FAIL"):format(phase, passN, failN))

elseif phase == "fight" then
	repeat task.wait(0.2) until Fight.inStartRing()
	Input.fire("punch", "keyboard", os.clock(), "startpress")
	Input.release("keyboard", os.clock() + 0.05, "startpress")
	local t0 = os.clock()
	repeat task.wait(0.1) until Fight.active() or os.clock() - t0 > 5
	check("F fight started; the hold's context is fight", Fight.active() ~= nil and Hold.current().context == "fight")
	local cur = Hold.current()
	local zf = P.zone(cur.power, cur.rebirths, cur.speed, cur.fight and cur.fight.zoneMult or 1, Config.Fight.W3_FLOOR_MS)
	report(("fight zone power %s zoneMult %s band %s: w3 %s w2 %s centre %s"):format(tostring(cur.power), tostring(cur.fight and cur.fight.zoneMult), tostring(cur.fight and cur.fight.band), fmt(zf.w3), fmt(zf.w2), fmt(zf.centre)))
	waitIdle()
	local seq = holdFor(zf.centre)
	task.wait(0.8)
	local e = logOf(seq)
	local r = serverResult(seq)
	check("F fight: perfect release = three, server three", e and e.grade == "three" and e.ctx == "fight" and r and r.grade == "three", e and (e.grade .. " server " .. tostring(r and r.grade)))
	local beatsSeen = 0
	for _, ev in ipairs(Fight.log) do if ev.kind == "beat" then beatsSeen += 1 end end
	check("F fight: three Fight.Beat events from the server", beatsSeen >= 3, "beats seen " .. beatsSeen)
	settle(0.3); waitIdle()
	seq = holdFor(0.05)
	task.wait(0.3)
	e = logOf(seq); r = serverResult(seq)
	check("F fight: a tap = one, server one", e and e.grade == "one" and r and r.grade == "one")
	-- the slot Miss: no press for the bar's length
	settle(0.3); waitIdle()
	local miss0, missCalls0 = Hold.counts.misses, countCalls("missed")
	local hearts0 = 0
	for _, ev in ipairs(Fight.log) do if ev.kind == "heart" then hearts0 += 1 end end
	task.wait(zf.barEnd + 0.6)
	local hearts = 0
	for _, ev in ipairs(Fight.log) do if ev.kind == "heart" then hearts += 1 end end
	check("F fight: a slot with no press draws a Miss (client)", Hold.counts.misses == miss0 + 1 and countCalls("missed") == missCalls0 + 1, "misses +" .. (Hold.counts.misses - miss0))
	task.wait(1)
	hearts = 0
	for _, ev in ipairs(Fight.log) do if ev.kind == "heart" then hearts += 1 end end
	check("F fight: the server took the heart (Fight.Heart seen)", hearts > hearts0, "hearts events " .. hearts0 .. " -> " .. hearts)
	-- a hold open when the fight ends is cancelled with no punch
	settle(0.3); waitIdle()
	local canc0 = Hold.counts.cancelled
	local s2, c2 = holdFor(nil)
	task.wait(0.15)
	Input.fire("run", "keyboard")
	task.wait(1)
	check("F fight end cancels the open hold (no punch)", Hold.counts.cancelled == canc0 + 1 and Hold.current().fight == nil and Hold.current().phase ~= "holding", "cancelled +" .. (Hold.counts.cancelled - canc0))
	report(("DONE fight: %d PASS %d FAIL"):format(passN, failN))

elseif phase == "auto" then
	repeat task.wait(0.2) until Hold.onBagPad()
	Net.get("Bag", "AutoToggle"):FireServer({ on = true })
	task.wait(1)
	local h0 = Hold.counts.two
	local log0 = #Hold.log
	task.wait(6)
	local autos, twos, odd = 0, 0, 0
	for i = log0 + 1, #Hold.log do
		local e = Hold.log[i]
		if e.auto then autos += 1; if e.grade == "two" and not e.takeover then twos += 1 else odd += 1 end end
	end
	check("A Auto Punch: auto holds release as two (the server decides)", autos >= 3 and odd == 0, ("auto holds %d (two %d odd %d) refusals %d"):format(autos, twos, odd, AutoHold.stats.refusals))
	local srvTwo = 0
	for _, r in ipairs(Hold.results) do if r.kind == "result" and r.grade == "two" then srvTwo += 1 end end
	check("A server results two for them", srvTwo >= autos - 1, "server two " .. srvTwo)
	-- takeover: press during an auto hold, let go early: the better of hand and auto (two)
	repeat RunService.Heartbeat:Wait() until Hold.current().phase == "holding" and Hold.current().auto
	local cur = Hold.current()
	local d0 = Hold.counts.sentDown
	Input.fire("punch", "keyboard", os.clock(), "hand1")
	local taken = Hold.current().handTaken == true and Hold.counts.sentDown == d0
	waitUntil(cur.startLocal + 0.4 * cur.zone.centre) -- early: a hand release alone would be one huss
	Input.release("keyboard", os.clock(), "hand1")
	task.wait(0.3)
	check("A takeover: a hand press takes the auto hold, no new down", taken)
	local e = logOf(cur.seq)
	check("A takeover: an early hand release still gives the auto two, sent takeover", e and e.grade == "two" and e.takeover == true, e and (e.grade .. " how " .. e.how .. " h " .. fmt(e.h) .. " takeover " .. tostring(e.takeover)))
	task.wait(0.7)
	local r = serverResult(cur.seq)
	check("A takeover: server result two", r and r.grade == "two", r and tostring(r.grade) or "no result")
	Net.get("Bag", "AutoToggle"):FireServer({ on = false })
	task.wait(1.5)
	local g0 = #Hold.log
	task.wait(2.5)
	check("A toggled off: no more auto holds", #Hold.log == g0, "new log " .. (#Hold.log - g0))
	-- Perfect Auto Punch
	Net.get("Bag", "PerfectToggle"):FireServer({ on = true })
	task.wait(1)
	local p0 = #Hold.log
	task.wait(6)
	local threes = 0
	for i = p0 + 1, #Hold.log do if Hold.log[i].auto and Hold.log[i].grade == "three" then threes += 1 end end
	check("P Perfect Auto Punch: auto holds release as three", threes >= 3, "threes " .. threes .. " refusals " .. AutoHold.stats.refusals)
	Net.get("Bag", "PerfectToggle"):FireServer({ on = false })
	task.wait(1.5)
	report(("DONE auto: %d PASS %d FAIL"):format(passN, failN))
end
