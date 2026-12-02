--!strict
-- Systems/Meter (M7 W1, scripter B, 2026-12-02): the Server Huss Meter (m7-spec 5; contract requirements/m7-contract.md section 4;
-- numbers requirements/m7-numbers.md 1.4, TEAM CALL M7-GD-2). Runs only while the flag HUSS_METER is on (Studio hook
-- HFB_Flag_HUSS_METER switches it live; off = no ReplicatedStorage.HussMeter, nothing counted, nothing granted).
--   Counts: ONLY the server's own paid bag releases, through Punch.onPaid (context 'bag'): PERFECT ('three') counts COUNT.three (2),
--     'two' and 'one' 1, an Auto Punch release AUTO (1) whatever its grade. Fight punches never fire onPaid. The client sends
--     nothing for the meter (no remote, no client count).
--   Target: set when a fill starts from the players present (Config.Meter.TARGET[n], n clamped to 1..#TARGET). While it fills, a
--     player leaving can LOWER it to the smaller count's target (never below what is already counted: that fills it); a join never
--     raises it. The Studio hook HFB_MeterTarget replaces the target of fills that start while it is set (and is then not lowered).
--   Full: every player present at that moment gets Boosts.addTimed(REWARD.key, REWARD.seconds) (adds time to a running 2x Power,
--     under Config.Boosts.TIMED_CAP_S), stats.meterFills +1 through Systems/History (batched), the saved true-only flag MeterSeen
--     on the first one; Events.Announce { key = 'meterFull' } to everyone (once Ids.EVENT_ANNOUNCES has the key: scripter A's Ids
--     line). Analytics MeterFilled (seconds the fill took, players present) is sent once per fill (W1 merge). A present player
--     whose profile is still loading gets the reward when it goes live (up to GRANT_WAIT_S).
--   Rest: REST_S; releases do not count while resting. Then the bar empties and a new fill starts (new target).
--   State to clients: attributes on ReplicatedStorage.HussMeter (a Configuration): Count, Target, RestUntil (server time,
--     workspace:GetServerTimeNow(); 0 = filling), FilledAt (server time of the last fill; 0 = none yet). While the bar moves at most
--     once per PUBLISH_S; a fill, a rest start and a rest end at once. During the rest Count stays at Target (the client greys it).
--   Reset: with the server (nothing saved but the rewards, MeterSeen and meterFills).
-- Studio hooks (TestHooks.HOOKS lines are scripter A's, contract section 8; until they exist the hooks are simply not read):
--   HFB_MeterSet (state) 'count=<n>' | 'full' | 'rest' | 'reset';  HFB_MeterTarget (config, number).
-- Checks: Meter._test (clock, who is present, step, state) for studio/checks/Meter*.lua.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config) :: any
local Ids = require(Shared.Ids) :: any
local Net = require(Shared.Net) :: any
local TestHooks = require(Shared.TestHooks) :: any
local Session = require(script.Parent.Parent.Data.Session) :: any
local Punch = require(script.Parent.Punch) :: any
local Boosts = require(script.Parent.Boosts) :: any
local History = require(script.Parent.History) :: any
local Analytics = require(script.Parent.Analytics) :: any

local Meter = {}

Meter.FLAG = "HUSS_METER"
Meter.FOLDER = "HussMeter"
Meter.SEEN_FLAG = "MeterSeen"
Meter.STEP_S = 0.25 -- the loop: rest end, target lowering, throttled publish
Meter.GRANT_WAIT_S = 20 -- a present player whose profile is still loading: wait this long for it

type St = {
	enabled: boolean,
	count: number,
	target: number,
	hooked: boolean, -- the target came from HFB_MeterTarget (not lowered by leaves)
	restUntil: number, -- 0 = filling
	filledAt: number,
	fillStart: number,
	dirty: boolean,
	lastPublish: number,
	gen: number, -- bumps on every enable / disable (stops an old loop)
}

local st: St = {
	enabled = false,
	count = 0,
	target = 0,
	hooked = false,
	restUntil = 0,
	filledAt = 0,
	fillStart = 0,
	dirty = false,
	lastPublish = -math.huge,
	gen = 0,
}

Meter.stats = {
	counted = 0, -- releases counted
	ignored = { off = 0, rest = 0, shape = 0 } :: { [string]: number },
	fills = 0,
	granted = {} :: { any }, -- { userId, ok, at } per reward, last 100
	announces = 0,
	publishes = 0,
	lowered = 0,
	lastFill = nil :: any, -- { seconds, players } of the last fill (for MeterFilled once it has its analytics row)
}

-- ------------------------------------------------------------------------------------------------ seams (overridden by checks)
local T: any = {}
T.clockFn = function(): number
	return workspace:GetServerTimeNow()
end
T.presentFn = function(): { any }
	return Players:GetPlayers()
end
T.boardFn = nil :: any -- checks: replaces the attributes target (default: the ReplicatedStorage folder)
T.announced = {} :: { any }
T.lastPublished = nil :: any

local function now(): number
	return T.clockFn()
end

local function present(): { any }
	return T.presentFn()
end

local function hookListed(name: string): boolean
	return TestHooks.HOOKS ~= nil and TestHooks.HOOKS[name] ~= nil
end

local function hook(name: string): any
	if not hookListed(name) then
		return nil
	end
	return TestHooks.get(name)
end

local function cfg(): any
	return Config.Meter
end

-- The target for n players present (n clamped to 1..#TARGET).
function Meter.targetFor(n: number): number
	local t = cfg().TARGET
	local i = math.clamp(math.floor(tonumber(n) or 1), 1, #t)
	return t[i]
end

-- What one paid release adds (nil = not counted).
function Meter.valueOf(info: any): number?
	if type(info) ~= "table" or info.context ~= "bag" then
		return nil
	end
	if info.auto == true then
		return cfg().AUTO
	end
	local v = cfg().COUNT[info.grade]
	if typeof(v) ~= "number" then
		return nil
	end
	return v
end

-- ------------------------------------------------------------------------------------------------ the board (attributes)
local function board(): Instance?
	if T.boardFn then
		return T.boardFn()
	end
	return ReplicatedStorage:FindFirstChild(Meter.FOLDER)
end

local function publish(force: boolean?)
	local t = now()
	if not force and t - st.lastPublish < cfg().PUBLISH_S then
		st.dirty = true
		return
	end
	st.dirty = false
	st.lastPublish = t
	Meter.stats.publishes += 1
	local snap = { Count = st.count, Target = st.target, RestUntil = st.restUntil, FilledAt = st.filledAt }
	T.lastPublished = snap
	local b = board()
	if b then
		for k, v in pairs(snap) do
			b:SetAttribute(k, v)
		end
	end
end

local function makeBoard()
	if T.boardFn then
		return
	end
	local f = ReplicatedStorage:FindFirstChild(Meter.FOLDER)
	if not f then
		f = Instance.new("Configuration")
		f.Name = Meter.FOLDER
		f.Parent = ReplicatedStorage
	end
end

local function dropBoard()
	if T.boardFn then
		return
	end
	local f = ReplicatedStorage:FindFirstChild(Meter.FOLDER)
	if f then
		f:Destroy()
	end
end

-- ------------------------------------------------------------------------------------------------ fill, reward, rest
local function newFill()
	local t = now()
	local forced = hook("MeterTarget")
	if typeof(forced) == "number" and forced == forced and forced >= 1 and forced < 1e7 then
		st.target = math.floor(forced)
		st.hooked = true
	else
		st.target = Meter.targetFor(math.max(1, #present()))
		st.hooked = false
	end
	st.count = 0
	st.restUntil = 0
	st.fillStart = t
	publish(true)
end

local function grantOne(player: any, seconds: number)
	local t0 = os.clock()
	while Session.get(player) == nil and os.clock() - t0 < Meter.GRANT_WAIT_S do
		if typeof(player) == "Instance" and player.Parent ~= Players then
			break
		end
		task.wait(0.5)
	end
	local ok = false
	if Session.get(player) ~= nil then
		ok = Boosts.addTimed(player, cfg().REWARD.key, seconds) == true
		if ok then
			History.add(player, "meterFills", 1)
			local p = Session.get(player)
			if p and type(p.flags) == "table" and p.flags[Meter.SEEN_FLAG] ~= true then
				Session.mutate(player, function(q: any)
					q.flags[Meter.SEEN_FLAG] = true
				end)
			end
		end
	end
	table.insert(Meter.stats.granted, { userId = player.UserId, ok = ok, at = now() })
	if #Meter.stats.granted > 100 then
		table.remove(Meter.stats.granted, 1)
	end
end

local function announceFull()
	local list = Ids.EVENT_ANNOUNCES
	if type(list) ~= "table" or not table.find(list, "meterFull") then
		return -- scripter A's Ids line (meterFull) not merged yet
	end
	Meter.stats.announces += 1
	table.insert(T.announced, { key = "meterFull", at = now() })
	if RunService:IsRunning() then
		pcall(Net.fireAll, "Events", "Announce", { key = "meterFull" })
	end
end

-- The bar is full: reward everyone present now, then rest. `reward = false` (the MeterSet 'rest' hook) rests without a reward.
local function fill(reward: boolean)
	local t = now()
	local who = present()
	local took = t - st.fillStart
	st.count = st.target
	st.restUntil = t + cfg().REST_S
	st.filledAt = t
	publish(true)
	if not reward then
		return
	end
	Meter.stats.fills += 1
	announceFull()
	local seconds = cfg().REWARD.seconds
	for _, p in ipairs(who) do
		task.spawn(grantOne, p, seconds)
	end
	-- m7-spec 8: MeterFilled, value = seconds the fill took, field players (present at the fill); one event per fill, sent once (on the
	-- first present player: a custom event needs a player)
	Meter.stats.lastFill = { seconds = took, players = #who }
	if who[1] then
		Analytics.custom(who[1], "MeterFilled", math.floor(took + 0.5), { players = tostring(#who) })
	end
end

local function resting(): boolean
	return st.restUntil > 0
end

-- The present count can only lower the target of a fill in progress (never raise it).
local function lowerTarget()
	if st.hooked or resting() then
		return
	end
	local t = Meter.targetFor(math.max(1, #present()))
	if t < st.target then
		st.target = t
		Meter.stats.lowered += 1
		st.dirty = true
	end
end

local function checkFull()
	if not resting() and st.count >= st.target then
		fill(true)
	end
end

-- One step of the loop (also the checks' clock step).
function Meter.step()
	if not st.enabled then
		return
	end
	if resting() and now() >= st.restUntil then
		newFill()
	end
	lowerTarget()
	checkFull()
	if st.dirty then
		publish(false)
	end
end

-- Punch.onPaid listener.
function Meter.onPaid(_player: any, info: any)
	if not st.enabled or not Config.Features.on(Meter.FLAG) then
		Meter.stats.ignored.off += 1
		return
	end
	local v = Meter.valueOf(info)
	if not v then
		Meter.stats.ignored.shape += 1
		return
	end
	if resting() then
		Meter.stats.ignored.rest += 1
		return
	end
	st.count += v
	Meter.stats.counted += 1
	lowerTarget()
	if st.count >= st.target then
		fill(true)
	else
		publish(false)
	end
end

-- ------------------------------------------------------------------------------------------------ hooks
local function onMeterSet(v: any)
	if not st.enabled or type(v) ~= "string" then
		return
	end
	local n = string.match(v, "^count=(%d+)$")
	if n then
		if resting() then
			newFill()
		end
		st.count = math.min(tonumber(n) :: number, st.target)
		publish(true)
		checkFull()
	elseif v == "full" then
		if resting() then
			newFill()
		end
		fill(true)
	elseif v == "rest" then
		if not resting() then
			fill(false)
		end
	elseif v == "reset" then
		newFill()
	end
end

-- ------------------------------------------------------------------------------------------------ on / off
local function loop(gen: number)
	while st.gen == gen and st.enabled do
		task.wait(Meter.STEP_S)
		if st.gen ~= gen then
			break
		end
		Meter.step()
	end
end

function Meter.enable()
	if st.enabled then
		return
	end
	st.enabled = true
	st.gen += 1
	st.filledAt = 0
	st.lastPublish = -math.huge
	makeBoard()
	newFill()
	if not T.noLoop then
		task.spawn(loop, st.gen)
	end
end

function Meter.disable()
	if not st.enabled then
		return
	end
	st.enabled = false
	st.gen += 1
	st.count, st.target, st.restUntil, st.dirty = 0, 0, 0, false
	dropBoard()
end

-- The live state (checks; also what a joiner sees on the board).
function Meter.state(): { [string]: any }
	return {
		enabled = st.enabled,
		count = st.count,
		target = st.target,
		restUntil = st.restUntil,
		filledAt = st.filledAt,
		fillStart = st.fillStart,
		hooked = st.hooked,
	}
end

local started = false
function Meter.start()
	if started then
		return
	end
	started = true
	Punch.onPaid(Meter.onPaid)
	Players.PlayerRemoving:Connect(function()
		-- the player is still in GetPlayers() during PlayerRemoving: step after it is gone
		task.defer(Meter.step)
	end)
	if hookListed("MeterSet") then
		TestHooks.onSet("MeterSet", onMeterSet)
	end
	Config.Features.onChanged(function(name: string, on: boolean)
		if name ~= Meter.FLAG then
			return
		end
		if on then
			Meter.enable()
		else
			Meter.disable()
		end
	end)
	if Config.Features.on(Meter.FLAG) then
		Meter.enable()
	end
end

-- Studio checks only.
if RunService:IsStudio() then
	T.meterSet = onMeterSet
	T.st = st
	-- put the meter back to a clean, disabled state with the real seams (the checks call it first and last)
	T.reset = function()
		st.enabled = false
		st.gen += 1
		st.count, st.target, st.hooked, st.restUntil, st.filledAt, st.fillStart, st.dirty, st.lastPublish = 0, 0, false, 0, 0, 0, false, -math.huge
		T.clockFn = function(): number
			return workspace:GetServerTimeNow()
		end
		T.presentFn = function(): { any }
			return Players:GetPlayers()
		end
		T.boardFn = nil
		T.noLoop = nil
		T.announced = {}
		T.lastPublished = nil
	end
	Meter._test = T
end

return Meter
