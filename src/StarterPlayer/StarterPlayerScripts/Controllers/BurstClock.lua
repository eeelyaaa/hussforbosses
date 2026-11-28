--!strict
-- Controllers/BurstClock: one clock per burst (m1-contract.md section D; sound-direction.md, "Keeping sound and
-- the three hit frames together"). On a release, in this order, in the same frame:
--   1. t0 = os.clock()   2. the voice (three hussies: audio.playBurst; one or two: audio.singleHuss, and for two a second
--   singleHuss at beat 2)   3. avatar.startJab(grade, t0), cut after the last beat of a one or two   4. beat 1 at once
--   5. a Heartbeat loop fires beat n when os.clock() - t0 >= BEAT[n], every missed beat in
--   order on a late frame, never dropping one, never moving a later one back. Beats never wait on the server.
-- M3-04 (m3-contract.md B, I): a burst is 1, 2 or 3 hussies by the RELEASE grade ('one' | 'two' | 'three'); the send of the
-- punch moved to Controllers/Hold (Punch.Huss), so BurstClock sends nothing. The server's Punch.Result can change the
-- count while the burst runs: BurstClock.adjust.
--
-- API (contract D):
--   BurstClock.start(grade, context, report?, hussies?) -> burstId, t0 (Hold calls it; report = { seq } only maps the
--                                                          server's Result to the burst; hussies defaults by grade)
--   BurstClock.adjust(burstId, hussies)                    the server's grade differs: fewer = beats not yet fired are
--                                                          cancelled (F fades 60 ms); more = beats not yet due are added,
--                                                          never a fired one replayed
--   BurstClock.onBeat(fn) -> disconnect                      fn(event), event as in the contract plus `frame`
--   BurstClock.onDone(fn) -> disconnect                      fn(burstId, entries) after the last beat or a cancel
--   BurstClock.cancel(burstId, reason)                       "refused" fades F 30 ms; "run" / "knockdown" 40 ms
--   BurstClock.cutContact(burstId, fromBeat)                 B22: noContact on beats >= fromBeat not yet fired
--   BurstClock.log, BurstClock.starts                        every fired beat; F starts per burst (sync test)
--   BurstClock.running() -> burstId?                         the burst whose beats are still due
-- Seams (the M1-13 Audio controller and the M1-10 Avatar plug in here; Main.client wires them):
--   BurstClock.setAudio({ playBurst = fn(grade) -> handle, fadeBurst = fn(handle, ms) })
--   BurstClock.setAvatar({ startJab = fn(grade, t0), cancel = fn() })
--   BurstClock.setSender(fn(report))   kept as a no-op: the punch is sent by Controllers/Hold (M3)
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))

local BEAT: { number } = Config.Punch.BEAT
local HUSSIES: { [string]: number } = Config.Punch.HUSSIES
local NOMINAL_FRAME = 1 / 60
local LOG_MAX = 300

export type BeatEvent = {
	burstId: number,
	n: number,
	big: boolean,
	grade: string,
	context: string,
	t0: number,
	scheduled: number,
	firedAt: number,
	lateFrames: number,
	noContact: boolean,
	frame: number,
}

type Burst = {
	id: number,
	grade: string,
	context: string,
	t0: number,
	seq: number?,
	hussies: number,
	maxBeat: number,
	nextBeat: number,
	noContactFrom: number,
	cancelled: boolean?,
	audio: any,
	entries: { BeatEvent },
	done: boolean,
}

local BurstClock = {}
BurstClock.log = {} :: { BeatEvent }
BurstClock.starts = {} :: { [number]: number }

local beatFns: { (BeatEvent) -> () } = {}
local doneFns: { (number, { BeatEvent }) -> () } = {}
local bursts: { [number]: Burst } = {}
local recent: { [number]: Burst } = {} -- finished bursts, kept until the last beat time has passed (the server may add a beat)
local nextId = 0
local frame = 0

local function add(list: { any }, fn: any): () -> ()
	table.insert(list, fn)
	return function()
		local i = table.find(list, fn)
		if i then
			table.remove(list, i)
		end
	end
end

function BurstClock.onBeat(fn: (BeatEvent) -> ()): () -> ()
	return add(beatFns, fn)
end
function BurstClock.onDone(fn: (number, { BeatEvent }) -> ()): () -> ()
	return add(doneFns, fn)
end

-- Until M1-13's Controllers/Audio plugs in (setAudio), the burst voice is a no-op that counts its calls and says
-- so once (TEAM CALL M1-07a). The pooled F Sound, its preload and the fades are the Audio controller's (contract D
-- step 2); asset ids reach Sounds only there, through Shared/Skin.
local defaultAudio = { calls = 0, fades = 0 }
do
	local said = false
	function defaultAudio.playBurst(_grade: string): any
		defaultAudio.calls += 1
		if not said then
			said = true
			print("[HFB] BurstClock: no Audio controller plugged in yet; F not played (M1-13)")
		end
		return nil
	end
	function defaultAudio.fadeBurst(_handle: any, _ms: number)
		defaultAudio.fades += 1
	end
	function defaultAudio.singleHuss(): any
		defaultAudio.singles = (defaultAudio.singles or 0) + 1
		return nil
	end
end
BurstClock.defaultAudio = defaultAudio

local audio: any = defaultAudio
local avatar: any = { startJab = function(_g: string, _t0: number) end, cancel = function() end }
local sender: ((any) -> ())? = nil

function BurstClock.setAudio(impl: any)
	audio = impl or defaultAudio
end
function BurstClock.setAvatar(impl: any)
	avatar = impl
end
function BurstClock.setSender(fn: (any) -> ())
	sender = fn -- unused since M3: Controllers/Hold sends Punch.Huss
end

-- The jab clip plays three punches; a one or a two is cut just before the next punch's wind-up. cuts = { {at, id} }.
local cuts: { { at: number, id: number } } = {}
local function cutTime(b: Burst): number?
	if b.maxBeat >= #BEAT then
		return nil
	end
	local nextContact = BEAT[b.maxBeat + 1]
	local lead = if b.maxBeat + 1 == #BEAT then Config.Avatar.BIG_LEAD + 0.02 else 0.015
	return b.t0 + nextContact - lead
end
local function scheduleCut(b: Burst)
	for i = #cuts, 1, -1 do
		if cuts[i].id == b.id then
			table.remove(cuts, i)
		end
	end
	local at = cutTime(b)
	if at then
		table.insert(cuts, { at = at, id = b.id })
	end
end

local function finish(b: Burst)
	if b.done then
		return
	end
	b.done = true
	bursts[b.id] = nil
	recent[b.id] = b
	for _, fn in ipairs(table.clone(doneFns)) do
		task.spawn(fn, b.id, b.entries)
	end
end

local function fireBeat(b: Burst, n: number, now: number)
	local firedAt = now - b.t0
	local ev: BeatEvent = {
		burstId = b.id,
		n = n,
		big = n == 3,
		grade = b.grade,
		context = b.context,
		t0 = b.t0,
		scheduled = BEAT[n],
		firedAt = firedAt,
		lateFrames = math.max(0, math.floor((firedAt - BEAT[n]) / NOMINAL_FRAME)),
		noContact = n >= b.noContactFrom,
		frame = frame,
	}
	table.insert(b.entries, ev)
	if n == 2 and b.grade == "two" then
		pcall(audio.singleHuss) -- the second of two hussies (the voices alternate 02 A / 01 A)
	end
	table.insert(BurstClock.log, ev)
	if #BurstClock.log > LOG_MAX then
		table.remove(BurstClock.log, 1)
	end
	for _, fn in ipairs(table.clone(beatFns)) do
		local ok, err = pcall(fn, ev)
		if not ok then
			warn("[HFB] BurstClock beat subscriber failed: " .. tostring(err))
		end
	end
end

-- Fire every beat that is due, in order. Exposed for the edit-mode test (pass a fake now).
function BurstClock.step(now: number?)
	local t = now or os.clock()
	for _, b in pairs(bursts) do
		while not b.done and b.nextBeat <= b.maxBeat and t - b.t0 >= BEAT[b.nextBeat] do
			local n = b.nextBeat
			b.nextBeat += 1
			fireBeat(b, n, t)
		end
		if b.nextBeat > b.maxBeat then
			finish(b)
		end
	end
	for id, b in pairs(recent) do
		if t - b.t0 > BEAT[#BEAT] + 0.1 then
			recent[id] = nil
		end
	end
	-- jab cuts: only when no newer burst has started since (its own jab would be cut)
	for i = #cuts, 1, -1 do
		local c = cuts[i]
		if t >= c.at then
			table.remove(cuts, i)
			if c.id == nextId then
				pcall(avatar.cancel)
			end
		end
	end
end

function BurstClock.start(grade: string, context: string, report: any?, hussies: number?): (number, number)
	local t0 = os.clock() -- 1
	nextId += 1
	local id = nextId
	local count = math.clamp(math.floor(hussies or HUSSIES[grade] or #BEAT), 1, #BEAT)
	local b: Burst = {
		id = id,
		grade = grade,
		context = context,
		t0 = t0,
		seq = report and report.seq,
		hussies = count,
		maxBeat = count,
		nextBeat = 1,
		noContactFrom = math.huge,
		audio = nil,
		entries = {},
		done = false,
	}
	bursts[id] = b
	BurstClock.starts[id] = (BurstClock.starts[id] or 0) + 1
	local ok, handle
	if count >= #BEAT then
		ok, handle = pcall(audio.playBurst, grade) -- 2: the three-huss voice
	else
		ok, handle = pcall(audio.singleHuss) -- 2: one huss (a two's second is played at beat 2)
		handle = nil
	end
	if ok then
		b.audio = handle
	else
		warn("[HFB] BurstClock audio failed: " .. tostring(handle))
	end
	local okA, errA = pcall(avatar.startJab, grade, t0) -- 3
	if not okA then
		warn("[HFB] BurstClock avatar.startJab failed: " .. tostring(errA))
	end
	scheduleCut(b)
	BurstClock.step(t0) -- 4: beat 1 (BEAT[1] = 0) fires now
	return id, t0
end

function BurstClock.running(): number?
	for id in pairs(bursts) do
		return id
	end
	return nil
end

function BurstClock.seqOf(burstId: number): number?
	local b = bursts[burstId]
	return b and b.seq
end

function BurstClock.findBySeq(seq: number): number?
	for id, b in pairs(bursts) do
		if b.seq == seq then
			return id
		end
	end
	return nil
end

-- Server refusal: fade F 30 ms; Run or knockdown: 40 ms. Later beats do not fire.
function BurstClock.cancel(burstId: number, reason: string?)
	local b = bursts[burstId]
	if not b then
		return
	end
	local ms = if reason == "refused" then 30 else 40
	pcall(audio.fadeBurst, b.audio, ms)
	pcall(avatar.cancel)
	b.cancelled = true
	b.nextBeat = b.maxBeat + 1
	finish(b)
end

-- The server's Punch.Result says a different number of hussies (m3-contract.md I). Fewer: beats not yet fired are
-- cancelled. More: beats not yet due are added. A fired beat is never replayed or taken back.
function BurstClock.adjust(burstId: number, hussies: number): string?
	local b = bursts[burstId] or recent[burstId]
	if not b or b.cancelled then
		return nil
	end
	local want = math.clamp(math.floor(hussies), 1, #BEAT)
	if want == b.maxBeat then
		return "same"
	end
	if want < b.maxBeat then
		b.maxBeat = math.max(want, b.nextBeat - 1)
		if b.hussies >= #BEAT and b.audio then
			pcall(audio.fadeBurst, b.audio, 60)
		end
		scheduleCut(b)
		if b.nextBeat > b.maxBeat then
			finish(b)
		end
		return "fewer"
	end
	-- more: only beats whose time has not come
	local t = os.clock() - b.t0
	local top = b.maxBeat
	for n = b.maxBeat + 1, want do
		if BEAT[n] > t then
			top = n
		else
			break
		end
	end
	b.maxBeat = top
	if b.done and b.nextBeat <= b.maxBeat then
		b.done = false -- a beat is due after all: the burst runs again until it
		recent[b.id] = nil
		bursts[b.id] = b
	end
	scheduleCut(b)
	return "more"
end

function BurstClock.cutContact(burstId: number, fromBeat: number)
	local b = bursts[burstId]
	if b then
		b.noContactFrom = math.min(b.noContactFrom, math.max(fromBeat, b.nextBeat))
	end
end

local started = false
function BurstClock.init()
	if started then
		return
	end
	started = true
	RunService.Heartbeat:Connect(function()
		frame += 1
		if next(bursts) ~= nil or #cuts > 0 then
			BurstClock.step()
		end
	end)
end

return BurstClock
