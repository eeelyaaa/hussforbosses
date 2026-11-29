if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5-F-2: client probe for the fight-back (m5-design.md section 1; Controllers/Fight + Hold + FightEvents). Installed as
-- StarterPlayerScripts.HFB_FightBackProbe for the check only, removed after (Gate.lua's probe list). It needs NO server fight: it feeds
-- Fight._onState / _onAttack / _onHeart the messages Systems/Fight (F-1) sends, with Hold's sender replaced by a recorder, and reads what the
-- FightEvents hub raises. Workspace.HFB_FightBackRun (check-only switch, read here only) = "a" starts a run; it prints "FB|" lines and sends them
-- as Profile.TestReport (fb_<n>, then fb_done). Clears every hook it sets. Needs a character (a play session), not a boss.
--   a: windup raised within one frame of windupAt (never before it); a release in the window counters ONCE (predicted), the server's
--      countered / Result.counter / Heart add no second event; one down and one up sent
--   b: no release = hit once at strikeAt + LATE_GRACE_S, the open hold cancelled (no up sent), hearts 3 -> 2, the server's hit and Heart add no second
--   c: a release before the window = no counter, no predicted hit; the server's 'moved' clears it
--   d: SendLag 300,300: the counter shows at the release, not 300 ms later; still one down and one up
--   e: 15 fps step: windup within one tick, the hit within one tick of strikeAt + LATE_GRACE_S, a release in the window at 15 fps counters
--   f: the fight ends: 'ended' raised, the camera and Hold restored; ultrawide: Fight.frameBoss at 2208 x 487 keeps a 10-stud box inside
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lp = Players.LocalPlayer
local Controllers = script.Parent:WaitForChild("Controllers")
local Fight = require(Controllers:WaitForChild("Fight"))
local Hold = require(Controllers:WaitForChild("Hold"))
local FightEvents = require(Controllers:WaitForChild("FightEvents"))
local Config = require(ReplicatedStorage.Shared:WaitForChild("Config"))
local Net = require(ReplicatedStorage.Shared:WaitForChild("Net"))

local A = Config.Fight.ATTACK
local n, passed, total = 0, 0, 0
-- M5 G1: lines are queued and sent by one sender task (0.3 s apart, as before), so a check line never pauses the run: the
-- old blocking 0.3 s wait per line let phase a's hold run out between its checks (no up sent, no counter)
local queue: { string } = {}
task.spawn(function()
	while true do
		local l = table.remove(queue, 1)
		if l then
			n += 1
			Net.get("Profile", "TestReport"):FireServer({ name = "fb_" .. n, json = HttpService:JSONEncode({ line = l:sub(1, 900) }) })
			task.wait(0.3)
		else
			task.wait(0.05)
		end
	end
end)
local function report(line: string)
	print(line)
	table.insert(queue, line)
end
local function drain()
	while #queue > 0 do task.wait(0.05) end
	task.wait(0.35)
end
local function check(name: string, ok: boolean, detail: string)
	total += 1
	if ok then passed += 1 end
	report(("FB|%s|%s %s"):format(name, ok and "PASS" or "FAIL", detail))
end

local events: { any } = {}
local function mark(kind: string)
	return function(info)
		table.insert(events, { kind = kind, at = workspace:GetServerTimeNow(), clock = os.clock(), info = info })
	end
end
local function count(kind: string, seq: number?): number
	local c = 0
	for _, e in events do
		if e.kind == kind and (seq == nil or e.info.seq == seq) then c += 1 end
	end
	return c
end
local function first(kind: string, seq: number)
	for _, e in events do
		if e.kind == kind and e.info.seq == seq then return e end
	end
	return nil
end

local sent = {}
local function now() return workspace:GetServerTimeNow() end
local function waitUntilServer(t: number, step: (() -> ())?)
	while now() < t do
		if step then step() end
		task.wait(0.005)
	end
end
local function waitIdle()
	while os.clock() < Hold.busyEnd() + 0.05 do task.wait(0.05) end
end

local FID = 9001
local seqN = 0
local function newFight(mode: string?)
	FID += 1
	Fight._onState({ state = "started", fightId = FID, padId = "fbtest", creatureId = "z1_t1", health = 100, maxHealth = 100, hearts = 3, band = "easy", zoneMult = 1.15, attackMode = mode or "counter", windupS = 1.2 })
end
local function attack(lead: number, w: number, state: string?)
	seqN += 1
	local t = now() + lead
	Fight._onAttack({ fightId = FID, seq = seqN, state = state or "windup", windupAt = t, strikeAt = t + w, mode = "counter" })
	return seqN, t, t + w
end
local function press(raw: string) Hold.press("fbcheck", os.clock(), raw) end
local function release(raw: string) Hold.release("fbcheck", os.clock(), raw) end

local function run()
	local off = {}
	for _, name in FightEvents.NAMES do table.insert(off, FightEvents.on(name, mark(name))) end
	Hold.setSender(function(p) table.insert(sent, p) end)
	local d0, u0 = Hold.counts.sentDown, Hold.counts.sentUp
	local frame = 1 / 30

	-- a
	newFight()
	local seq, wAt, sAt = attack(0.4, 1.2)
	waitUntilServer(wAt + 0.15)
	local w = first("windup", seq)
	check("a/windup-on-time", w ~= nil and w.at >= wAt - 0.001 and w.at - wAt <= frame + 0.004, ("raised %s ms after windupAt"):format(w and ("%.1f"):format((w.at - wAt) * 1000) or "never"))
	check("a/current", FightEvents.current() ~= nil and FightEvents.current().seq == seq, "FightEvents.current() is the attack in play")
	press("a1")
	task.wait(0.15)
	local held = Hold.heldAt(now())
	check("a/heldAt", held ~= nil and held > 0.05 and held < 0.4, ("Hold.heldAt %.3f s"):format(held or -1))
	check("a/fillAt-future", (Hold.fillAt(sAt) or -1) > (Hold.fillAt(now()) or 2) - 1e-9, "Hold.fillAt(strikeAt) is ahead of the fill now")
	local relAt = now()
	release("a1")
	task.wait(0.05)
	check("a/counter-once", count("countered", seq) == 1 and first("countered", seq).info.predicted == true, ("countered x%d (predicted)"):format(count("countered", seq)))
	check("a/counter-at-release", first("countered", seq) ~= nil and first("countered", seq).at - relAt <= frame + 0.004, "raised in the release's frame")
	check("a/window", relAt >= wAt - A.EARLY_GRACE_S and relAt <= sAt + A.LATE_GRACE_S, "the release lies in the counter window")
	local rseq = Hold.sentLog[#Hold.sentLog] and Hold.sentLog[#Hold.sentLog].seq or 0
	Fight._onAttack({ fightId = FID, seq = seq, state = "countered", windupAt = wAt, strikeAt = sAt, mode = "counter" })
	Hold.applyResult({ seq = rseq, accepted = true, grade = "one", how = "tap", counter = true })
	task.wait(0.05)
	check("a/server-adds-nothing", count("countered", seq) == 1 and count("hit", seq) == 0, ("countered x%d, hit x%d after the server's word"):format(count("countered", seq), count("hit", seq)))
	check("a/one-down-one-up", Hold.counts.sentDown - d0 == 1 and Hold.counts.sentUp - u0 == 1, ("sent %d down, %d up"):format(Hold.counts.sentDown - d0, Hold.counts.sentUp - u0))
	waitIdle()
	waitUntilServer(sAt + 0.5)

	-- b
	d0, u0 = Hold.counts.sentDown, Hold.counts.sentUp
	local seq2, wAt2, sAt2 = attack(0.3, 0.7)
	waitUntilServer(wAt2 + 0.1)
	press("b1")
	check("b/hold-open", Hold.holding(), "a hold is open at the strike")
	waitUntilServer(sAt2 + A.LATE_GRACE_S + 0.12)
	local h = first("hit", seq2)
	local busyNow = Hold.busyEnd() > os.clock() -- M5 G1: read here; each report() waits 0.3 s, so by the b/busy line HIT_BUSY_S (0.45) had passed
	check("b/hit-once", count("hit", seq2) == 1 and h ~= nil, ("hit x%d"):format(count("hit", seq2)))
	check("b/hit-on-time", h ~= nil and h.at >= sAt2 + A.LATE_GRACE_S - 0.001 and h.at - (sAt2 + A.LATE_GRACE_S) <= frame + 0.004, ("raised %s ms after strikeAt + LATE_GRACE_S"):format(h and ("%.1f"):format((h.at - sAt2 - A.LATE_GRACE_S) * 1000) or "never"))
	check("b/hold-cancelled", h ~= nil and h.info.holdCancelled == true and not Hold.holding() and Hold.counts.sentUp - u0 == 0, "the open hold is cancelled and no up is sent")
	check("b/hearts", h ~= nil and h.info.hearts == 2 and h.info.last == false and h.info.predicted == true, ("hearts %s, last %s"):format(tostring(h and h.info.hearts), tostring(h and h.info.last)))
	check("b/busy", busyNow, "the next hold waits out the strike's busy time")
	Fight._onAttack({ fightId = FID, seq = seq2, state = "hit", windupAt = wAt2, strikeAt = sAt2, mode = "counter" })
	Fight._onHeart({ fightId = FID, hearts = 2, last = false, why = "hit" })
	task.wait(0.05)
	check("b/server-adds-nothing", count("hit", seq2) == 1 and Hold.counts.sentDown - d0 == 1, ("hit x%d, %d down sent"):format(count("hit", seq2), Hold.counts.sentDown - d0))
	waitIdle()

	-- c
	local seq3, wAt3, sAt3 = attack(0.9, 0.7)
	task.wait(0.1)
	press("c1")
	task.wait(0.1)
	release("c1")
	task.wait(0.05)
	check("c/early-release-no-counter", count("countered", seq3) == 0, "a release before the window raises no counter")
	waitUntilServer(sAt3 + A.LATE_GRACE_S + 0.2)
	check("c/no-hit-prediction", count("hit", seq3) == 0, "no hit is predicted once this player released (the server decides)")
	Fight._onAttack({ fightId = FID, seq = seq3, state = "moved", windupAt = wAt3, strikeAt = sAt3, mode = "counter" })
	task.wait(0.05)
	check("c/moved", count("moved", seq3) == 1, ("moved x%d"):format(count("moved", seq3)))
	waitIdle()

	-- d
	workspace:SetAttribute("HFB_SendLag", "300,300")
	d0, u0 = Hold.counts.sentDown, Hold.counts.sentUp
	local seq4, wAt4 = attack(0.3, 1.2)
	waitUntilServer(wAt4 + 0.1)
	press("d1")
	task.wait(0.15)
	local c0 = os.clock()
	release("d1")
	task.wait(0.05)
	local cd = first("countered", seq4)
	check("d/counter-not-lagged", cd ~= nil and cd.clock - c0 <= 0.1, ("counter %s ms after the release with SendLag 300"):format(cd and ("%.0f"):format((cd.clock - c0) * 1000) or "never"))
	check("d/one-down-one-up", Hold.counts.sentDown - d0 == 1 and Hold.counts.sentUp - u0 == 1, ("sent %d down, %d up"):format(Hold.counts.sentDown - d0, Hold.counts.sentUp - u0))
	workspace:SetAttribute("HFB_SendLag", nil)
	waitIdle()
	task.wait(0.5)

	-- e (15 fps)
	Fight.manualStep = true
	local tick = 1 / 15
	local function step15() Fight._step() end
	local seq5, wAt5, sAt5 = attack(0.5, 0.8)
	while now() < wAt5 + 0.2 do step15(); task.wait(tick) end
	local w5 = first("windup", seq5)
	check("e/windup-15fps", w5 ~= nil and w5.at - wAt5 <= tick + 0.02 and w5.at >= wAt5 - 0.001, ("raised %s ms after windupAt at 15 fps"):format(w5 and ("%.1f"):format((w5.at - wAt5) * 1000) or "never"))
	press("e1")
	while now() < sAt5 + A.LATE_GRACE_S + 0.3 do step15(); task.wait(tick) end
	local h5 = first("hit", seq5)
	check("e/hit-15fps", h5 ~= nil and h5.at - (sAt5 + A.LATE_GRACE_S) <= tick + 0.02 and not Hold.holding(), ("raised %s ms after strikeAt + LATE_GRACE_S, hold cancelled"):format(h5 and ("%.1f"):format((h5.at - sAt5 - A.LATE_GRACE_S) * 1000) or "never"))
	Fight._onAttack({ fightId = FID, seq = seq5, state = "hit", windupAt = wAt5, strikeAt = sAt5, mode = "counter" })
	waitIdle()
	local seq6, wAt6, sAt6 = attack(0.5, 0.9)
	press("e2")
	local released = false
	local stamp = 0
	while now() < sAt6 + 0.4 do
		step15()
		if not released and now() >= wAt6 + 0.2 then
			released = true
			stamp = now()
			release("e2")
		end
		task.wait(tick)
	end
	check("e/counter-15fps", released and count("countered", seq6) == 1 and count("hit", seq6) == 0 and stamp <= sAt6 + A.LATE_GRACE_S, ("release at %.2f s into the wind-up counters at 15 fps"):format(stamp - wAt6))
	Fight.manualStep = false

	-- f
	Fight._onState({ state = "run", fightId = FID })
	task.wait(0.1)
	check("f/ended", count("ended") >= 1 and not Fight.active() and not Hold.holding(), "the fight ends: 'ended' raised, no active fight, no open hold")
	check("f/current-cleared", FightEvents.current() == nil, "FightEvents.current() is nil after the end")
	-- ultrawide framing of a stand-in 10 x 10 x 6 box (no boss needed): corners inside by the same projection the camera uses
	local part = Instance.new("Part")
	part.Size = Vector3.new(6, 10, 6)
	part.Anchored = true
	part.CanCollide = false
	part.Transparency = 1
	part.Position = Vector3.new(0, 505, 0)
	part.Parent = workspace
	local model = Instance.new("Model")
	part.Parent = model
	model.Parent = workspace
	model:SetAttribute("H", 10)
	for _, sz in { Vector2.new(2208, 487), Vector2.new(874, 402), Vector2.new(1280, 720), Vector2.new(1367, 478) } do
		local cf = Fight.frameBoss(model, Vector3.new(0, 505, 30), { ViewportSize = sz, FieldOfView = workspace.CurrentCamera.FieldOfView } :: any)
		local tanV = math.tan(math.rad(workspace.CurrentCamera.FieldOfView) / 2)
		local tanH = tanV * sz.X / sz.Y
		local outside = 0
		local bb, bs = model:GetBoundingBox()
		for _, sx in { -0.5, 0.5 } do for _, sy in { -0.5, 0.5 } do for _, sz2 in { -0.5, 0.5 } do
			local l = cf:PointToObjectSpace((bb * CFrame.new(bs.X * sx, bs.Y * sy, bs.Z * sz2)).Position)
			local u, v = 0.5 + l.X / (-l.Z * tanH) / 2, 0.5 - l.Y / (-l.Z * tanV) / 2
			if l.Z >= 0 or u < 0 or u > 1 or v < 0 or v > 1 then outside += 1 end
		end end end
		check(("f/frame-%dx%d"):format(sz.X, sz.Y), outside == 0, ("stand-in box corners outside the viewport: %d"):format(outside))
	end
	model:Destroy()

	for _, f in off do f() end
	Hold.setSender(nil)
	report(("FB|summary|%d pass, %d fail"):format(passed, total - passed))
	drain()
	Net.get("Profile", "TestReport"):FireServer({ name = "fb_done", json = "{}" })
end

task.spawn(function()
	local last = nil
	while true do
		local k = workspace:GetAttribute("HFB_FightBackRun")
		if k == nil then
			last = nil
		elseif k ~= last then
			last = k
			n, passed, total = 0, 0, 0
			events = {}
			local ok, err = pcall(run)
			if not ok then
				Fight.manualStep = false
				Hold.setSender(nil)
				workspace:SetAttribute("HFB_SendLag", nil)
				report("FB|error|FAIL " .. tostring(err))
				drain()
				Net.get("Profile", "TestReport"):FireServer({ name = "fb_done", json = "{}" })
			end
		end
		task.wait(0.25)
	end
end)
