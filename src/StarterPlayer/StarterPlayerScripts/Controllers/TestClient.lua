--!strict
-- Controllers/TestClient: the client test hooks (m1-contract.md section L; team/test-hooks.md). Studio only:
-- every hook is read through Shared/TestHooks, which returns nil outside Studio, so nothing here runs live.
--   AutoRelease (M3, replaces AutoTap) "perfect" | "near" | "far" | "tap" | "over" | "mash" | "mix" | "early" | "double":
--             presses through the real path (Input.fire "punch" with a rawId, then Input.release on that rawId) the moment
--             the bar can start, and lets go at: the centre of the client's perfect zone (perfect), the middle of the near
--             band (near), 0.05 s past the near band (far), 0.05 s (tap), never (over: the client's bar-end release is
--             suppressed so the server's expiry resolves it), press+release every 0.1 s (mash), by AutoMix
--             "perfect,near,far,tap" (mix), a press 0.1 s into its own burst (early: kept, the bar starts at the busy end),
--             a second down with no release (double: the server refuses it 'holding'). The release goes out on the frame
--             nearest the target time (now + half a frame >= target).
--   AutoTap   RETIRING (M3-07 removes it): mapped onto AutoRelease: perfect -> perfect, good -> near, untimed -> tap,
--             miss -> no press, mash -> mash, busy and early -> early, lag -> near then one frame held 0.45 s.
--   SendLag   (read by Controllers/Hold) "pressMs,releaseMs": each edge is sent that much later (order kept).
--   With either hook set, standing in a boss ring with no fight presses Huss once a second (starts the fight).
--   ForceInput read by Input.kind(); on every change (with ReportBeats on) the "input" report is sent.
--   FrameCap  60, 30 or 15: a busy-wait in Heartbeat holds each frame to at least 1/cap s (see init: RenderStepped
--             runs too rarely in a Studio play client to hold anything).
--   ReportBeats true: Profile.TestReport "beats" after each burst (BurstClock entries), "hold" after each release
--             (seq, context, grade, how, h, offMs, zone, the server's grade when it answered), "ignored" on an ignored
--             press, "refused" on a server refusal, "input" on a ForceInput change. Payloads stay under 1 KB.
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TestHooks = require(Shared:WaitForChild("TestHooks"))
local Net = require(Shared:WaitForChild("Net"))
local BurstClock = require(script.Parent:WaitForChild("BurstClock"))
local Hold = require(script.Parent:WaitForChild("Hold"))
local Input = require(script.Parent:WaitForChild("Input"))

local TestClient = {}
TestClient.sent = 0
TestClient.renderFrames = 0
TestClient.heartbeats = 0
local startedAt = os.clock()

local function r3(x: number?): number?
	return x and math.floor(x * 1000 + 0.5) / 1000
end

local function report(name: string, data: any)
	if TestHooks.get("ReportBeats") ~= true then
		return
	end
	local ok, json = pcall(HttpService.JSONEncode, HttpService, data)
	if not ok then
		return
	end
	if #json > 1000 then
		json = string.sub(json, 1, 1000)
	end
	TestClient.sent += 1
	Net.get("Profile", "TestReport"):FireServer({ name = name, json = json })
end
TestClient.report = report

local function pickMix(): string
	local mix = TestHooks.get("AutoMix")
	local p, n, f, t = 30, 40, 20, 10
	if typeof(mix) == "string" then
		local a, b, c, d = string.match(mix, "^%s*(%d+)%s*,%s*(%d+)%s*,%s*(%d+)%s*,%s*(%d+)%s*$")
		if a then
			p, n, f, t = tonumber(a) :: number, tonumber(b) :: number, tonumber(c) :: number, tonumber(d) :: number
		end
	end
	local roll = math.random() * math.max(p + n + f + t, 1)
	if roll < p then
		return "perfect"
	elseif roll < p + n then
		return "near"
	elseif roll < p + n + f then
		return "far"
	end
	return "tap"
end

local AUTOTAP_MAP = { perfect = "perfect", good = "near", untimed = "tap", mash = "mash", busy = "early", early = "early", lag = "near", mix = "mix" }

local plan: any = nil -- { seq, rawId, releaseAt, lag, done }
local lagPending = false
local lastStartPress = -math.huge
local lastMash = -math.huge
local lastRelease = -math.huge
local lastDt = 1 / 60
local pressN = 0

-- the h (s) a mode lets go at, for the zone of the open hold; nil = never
local function targetFor(mode: string, z: any): number?
	if mode == "perfect" or mode == "early" or mode == "double" then
		return z.centre
	elseif mode == "near" then
		return z.centre - (z.w3 + z.w2) / 2
	elseif mode == "far" then
		return z.centre - z.w2 - 0.05
	elseif mode == "tap" then
		return 0.05
	end
	return nil
end

-- Lets go of a hold the hook opened at its planned time, after the hook was cleared (M3 gate fix 2026-11-28: clearing
-- the hook mid-hold used to drop the plan, so the hold ran to the bar's end and landed one/over, which the server's
-- byGrade counted as a stray 'one' in Huss e "AutoRelease perfect").
local function finishPlan(now: number)
	local cur = Hold.current()
	if not (plan and not plan.done and plan.releaseAt and cur.phase == "holding" and cur.seq == plan.seq) then
		plan = nil
		return
	end
	local h = targetFor(plan.m, cur.zone)
	plan.releaseAt = if h then cur.startLocal + h else plan.releaseAt
	if now + lastDt / 2 >= plan.releaseAt then
		plan.done = true
		lastRelease = now
		Input.release("auto", now, plan.rawId)
	end
end

local function makePlan(cur: any, mode: string, legacy: boolean)
	plan = { seq = cur.seq, rawId = cur.rawId, done = false }
	plan.m = if mode == "mix" then pickMix() else mode
	plan.lag = legacy and TestHooks.get("AutoTap") == "lag"
	local h = targetFor(plan.m, cur.zone)
	plan.releaseAt = if h then cur.startLocal + h else nil
	if mode == "double" then
		Hold.forgeDown({ context = cur.context })
	end
end

-- M5 G1 (fairness, the plan's top risk): two honest fight-back players. During a wind-up (FightEvents.current(), raised by
-- Controllers/Fight on the frame of windupAt), outside one they play as "perfect".
--   redline  let go on the first frame at or after strikeAt - AutoMix ms (default 0: when the falling fill meets the red strike line);
--            not holding when the wind-up shows: press on that frame first
--   react    a reaction: AutoMix ms (default 300) after the wind-up frame, let go (or tap, when not holding)
local counterSeq: any = nil
local function autoCounter(now: number, mode: string): boolean
	local FightEvents = require(script.Parent:WaitForChild("FightEvents")) :: any
	local info = FightEvents.current()
	if not info then
		return false
	end
	local key = tostring(info.fightId) .. ":" .. tostring(info.seq)
	plan = nil
	if counterSeq == key then
		return true -- this attack is answered: wait for the next
	end
	local ms = tonumber(TestHooks.get("AutoMix"))
	local st = workspace:GetServerTimeNow()
	local cur = Hold.current()
	if mode == "redline" then
		local at = (tonumber(info.strikeAt) or 0) - (ms or 0) / 1000
		if cur.phase == "holding" and not cur.auto then
			if st + lastDt / 2 >= at then
				counterSeq = key
				lastRelease = now
				Input.release("auto", now, cur.rawId)
			end
		elseif cur.context ~= nil and now >= cur.busyUntil then
			pressN += 1
			Input.fire("punch", "auto", now, "test" .. pressN)
		end
	else
		local at = (tonumber(info.windupAt) or 0) + (ms or 300) / 1000
		if st + lastDt / 2 >= at then
			counterSeq = key
			lastRelease = now
			if cur.phase == "holding" and not cur.auto then
				Input.release("auto", now, cur.rawId)
			elseif cur.context ~= nil then
				pressN += 1
				local rawId = "test" .. pressN
				Input.fire("punch", "auto", now, rawId)
				Input.release("auto", now, rawId)
			end
		end
	end
	return true
end

local function autoRelease(now: number)
	local mode = TestHooks.get("AutoRelease")
	if mode == "redline" or mode == "react" then
		if autoCounter(now, mode) then
			return
		end
		mode = "perfect"
	end
	local legacy = false
	if typeof(mode) ~= "string" then
		local old = TestHooks.get("AutoTap")
		if typeof(old) ~= "string" then
			Hold.testNoBarUp = false
			finishPlan(now)
			return
		end
		legacy = true
		if old == "miss" then
			return
		end
		mode = AUTOTAP_MAP[old] or "perfect"
	end
	Hold.testNoBarUp = mode == "over"
	-- Standing in a boss ring with no fight: the Huss press that starts it, once a second at most.
	local Fight = require(script.Parent:WaitForChild("Fight")) :: any
	if not Fight.active() and Fight.inStartRing() and now - lastStartPress > 1 then
		lastStartPress = now
		pressN += 1
		local rawId = "test" .. pressN
		Input.fire("punch", "auto", now, rawId)
		task.delay(0.05, function()
			Input.release("auto", os.clock(), rawId)
		end)
		return
	end
	local cur = Hold.current()
	if mode == "mash" then
		-- a press and a release every 0.1 s through the real path, whatever the bar is doing
		if now - lastMash >= 0.1 and cur.context ~= nil then
			lastMash = now
			pressN += 1
			local rawId = "test" .. pressN
			Input.fire("punch", "auto", now, rawId)
			Input.release("auto", now, rawId)
		end
		return
	end
	if cur.phase == "holding" then
		if cur.auto then
			return
		end
		if not plan or plan.seq ~= cur.seq then
			makePlan(cur, mode, legacy)
		end
		-- follow the hold as it is now: Punch.Hold may snap the zone, a busy end may move the start (as the drawn bar does)
		local h = targetFor(plan.m, cur.zone)
		plan.releaseAt = if h then cur.startLocal + h else nil
		if plan.releaseAt and not plan.done and now + lastDt / 2 >= plan.releaseAt then
			plan.done = true
			lastRelease = now
			Input.release("auto", now, plan.rawId)
			if plan.lag then
				lagPending = true
			end
		end
		return
	end
	plan = nil
	if cur.context == nil then
		return
	end
	local canPress = now >= cur.busyUntil
	if mode == "early" and cur.phase == "busy" and now - lastRelease >= 0.1 then
		canPress = true -- 0.1 s into its own burst: kept, the bar starts when the busy time ends
	end
	if canPress and (mode ~= "early" or now - lastRelease >= 0.1) then
		pressN += 1
		Input.fire("punch", "auto", now, "test" .. pressN)
		-- plan the release in the press's own frame: a hook cleared before the next frame still lets go on time
		local after = Hold.current()
		if after.phase == "holding" and not after.auto then
			makePlan(after, mode, legacy)
		end
	end
end

local function inputReport()
	local routes = {}
	for _, name in ipairs({ "F", "E", "Backspace", "ButtonR2", "ButtonX", "ButtonB" }) do
		routes[name] = Input.route((Enum.KeyCode :: any)[name], Enum.UserInputType.None) or "none"
	end
	routes.MouseButton1 = Input.route(Enum.KeyCode.Unknown, Enum.UserInputType.MouseButton1) or "none"
	local Fight = require(script.Parent:WaitForChild("Fight")) :: any
	report("input", {
		kind = Input.kind(),
		forced = TestHooks.get("ForceInput"),
		glyph = Fight.lastGlyph,
		routes = routes,
		touch = { punch = Input.BINDINGS.punch.touch[1], interact = Input.BINDINGS.interact.touch[1], run = Input.BINDINGS.run.touch[1] },
		counts = Input.counts,
		rsPerS = math.floor(TestClient.renderFrames / math.max(os.clock() - startedAt, 0.001) + 0.5),
		hbPerS = math.floor(TestClient.heartbeats / math.max(os.clock() - startedAt, 0.001) + 0.5),
	})
end
TestClient.inputReport = inputReport

local started = false
function TestClient.init()
	if started or not RunService:IsStudio() then
		return
	end
	started = true
	startedAt = os.clock()

	-- FrameCap and the lag frame hold the Heartbeat step, not RenderStepped: in a Studio play client RenderStepped
	-- ran at about 12 a second against Heartbeat's 50 to 60 (measured, M1-07), so a RenderStepped wait held nothing.
	local lastFrame = os.clock()
	RunService.RenderStepped:Connect(function()
		TestClient.renderFrames += 1
	end)
	RunService.Heartbeat:Connect(function(dt: number)
		if lagPending then
			lagPending = false
			local until_ = os.clock() + 0.45
			while os.clock() < until_ do
				-- busy-wait: one long frame inside a burst (the late-frame check)
			end
		end
		local cap = TestHooks.get("FrameCap")
		if typeof(cap) == "number" and cap >= 5 and cap < 240 then
			local target = 1 / cap
			while os.clock() - lastFrame < target do
				-- busy-wait: holds this frame so the next one is at least 1/cap after the last
			end
		end
		local now = os.clock()
		lastDt = math.max(dt, now - lastFrame)
		lastFrame = now
		TestClient.heartbeats += 1
		autoRelease(now)
	end)

	BurstClock.onDone(function(burstId: number, entries: { any })
		local beats = {}
		for _, e in ipairs(entries) do
			table.insert(beats, { e.n, r3(e.scheduled), r3(e.firedAt), e.lateFrames, e.frame, e.noContact })
		end
		local first = entries[1]
		report("beats", {
			id = burstId,
			g = first and first.grade,
			c = first and first.context,
			starts = BurstClock.starts[burstId],
			cap = TestHooks.get("FrameCap"),
			b = beats, -- { n, scheduled, firedAt, lateFrames, frame, noContact }
		})
	end)

	Hold.onEvent(function(kind: string, data: any)
		if kind == "released" then
			local e = Hold.log[#Hold.log] or {}
			report("hold", {
				seq = e.seq,
				ctx = e.ctx,
				grade = e.grade,
				how = e.how,
				auto = e.auto,
				hMs = e.h and math.floor(e.h * 1000 + 0.5),
				off = e.offMs and math.floor(e.offMs + 0.5),
				win = { e.w3 and math.floor(e.w3 * 1000 + 0.5), e.w2 and math.floor(e.w2 * 1000 + 0.5) },
				dt = math.floor(lastDt * 1000 + 0.5),
				kind = Input.kind(),
				counts = Hold.counts,
			})
		elseif kind == "ignored" then
			report("ignored", { why = data.why, src = data.source, counts = Hold.counts })
		elseif kind == "refused" then
			report("refused", { seq = data.seq, reason = data.reason, phase = data.phase, burst = data.burstId })
		end
	end)

	local prefix = TestHooks.PREFIX
	workspace:GetAttributeChangedSignal(prefix .. "ForceInput"):Connect(function()
		task.defer(inputReport)
	end)
	workspace:GetAttributeChangedSignal(prefix .. "ReportBeats"):Connect(function()
		task.defer(inputReport)
	end)
end

-- M1-14: with ReportBeats on, every 0.4 s: "carry" (Carry.snapshot), "base" (Base.snapshot), "pads" (Pads.snapshot: text, colour hex, band, shown, boss and own Power) when they changed, and "log"
-- (the drawn log's measured offset across the lane, the clock time it was drawn at, the clock offset in use).
function TestClient.setProbes(carry: any, base: any, hazards: any, pads: any?)
	local lastJson: { [string]: string } = {}
	local acc = 0
	local lastInteract = 0
	RunService.Heartbeat:Connect(function(dt: number)
		if RunService:IsStudio() and TestHooks.get("AutoInteract") == true and os.clock() - lastInteract > 0.6 then
			lastInteract = os.clock()
			Input.fire("interact", "auto")
		end
		if not RunService:IsStudio() or TestHooks.get("ReportBeats") ~= true then
			return
		end
		acc += dt
		if acc < 0.4 then
			return
		end
		acc = 0
		local function emit(name: string, data: any)
			local ok, j = pcall(HttpService.JSONEncode, HttpService, data)
			if ok and lastJson[name] ~= j then
				lastJson[name] = j
				report(name, data)
			end
		end
		emit("carry", carry.snapshot())
		emit("base", base.snapshot())
		if pads then
			emit("pads", pads.snapshot())
		end
		local arrowMod = script.Parent:FindFirstChild("Arrow")
		if arrowMod then
			local okA, arrow = pcall(require, arrowMod)
			if okA and type(arrow.snapshot) == "function" then
				emit("arrow", arrow.snapshot()) -- M2-21: the first-session arrow (step, shown, done, position)
			end
		end
		local s = hazards.state()
		if s.meas then
			report("log", { t = s.t, off = r3(s.off), meas = r3(s.meas), co = r3(require(script.Parent:WaitForChild("Clock")).offset()) })
		end
	end)
end

return TestClient
