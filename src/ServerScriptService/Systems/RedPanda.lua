--!strict
-- Systems/RedPanda: the red panda (sp_scrap; its name is in Skins/*/Names), the weekly special that runs to its owner's fullest cash pad and collects it
-- (requirements/m7.5-contract.md section 5, m7.5-plan.md M75-PANDA; spec roadmap/m7-spec.md 2.3; m7-numbers.md 2.2, Q-M7-GD-4's
-- default "the runner"). Behind the feature flag RED_PANDA (Config.Features): while it is off on this server nothing runs (no loop
-- thread, no PandaRun attribute); Features.onChanged (a Studio hook) starts or stops the loop.
--
-- The rule, per player, all on the server (the client only watches the Player attribute PandaRun; no remote, nothing saved):
--   * Runs only while the flag is on, the player is in this server with a LIVE profile (Session.isSaving: state "live", not leaving;
--     a temp, loading or lost profile never runs), owns the plot it stands on, and a boss with creatureId "sp_scrap" is PLACED on a
--     spot (in p.bosses with a spot, and not the boss the owner carries off its spot). Nothing while offline: the pads cap and the
--     offline summary mean what they meant before.
--   * The timer is in memory, per player: it starts when those conditions first hold (the join, the panda placed, the flag turned on)
--     and is dropped the moment one stops holding (leave, sell, pick up, to the crate, rebirth, flag off), so a rejoin, a server hop
--     or a re-placing starts it fresh. One run per interval (Config.Specials.ROWS.sp_scrap.collectEveryS, 45 s; hook PandaEvery,
--     read at each tick). A second panda held by mistake changes nothing: one runner per PLAYER, never per panda.
--   * A run: the placed boss whose pad holds the most cash now (Income.onPad at Income.mult: its own pad included; ties -> the lowest
--     spot; the boss carried off its spot skipped); all pads empty -> nothing this interval. Then PandaRun = "<spot>:<server time>",
--     wait ROWS.sp_scrap.dashS (0.6 s), check every condition again (and that the same boss is still on that spot, not carried), and
--     collect through Income.collect(player, spot): the walk-over path, so the caps, multipliers (timed boosts count, as on a walk-over),
--     Base.Collected, pad_collect analytics and the funnel are the walk-over's. A pad emptied meanwhile (by a walk-over or the Auto
--     Collect pass, whose mutate sets padCash 0 first) pays only what filled since: one pad is never paid twice.
--   * An offline summary still pending (Offline.pendingAge) or not worked out yet (Offline.ready): the run waits (TEAM CALL M75-P-2),
--     so the panel's "While you were away" amount is what the player collects; the timer keeps running and the run goes on once the
--     summary is gone.
-- Checks: studio/checks/RedPanda.lua (evidence team/verification/m75-red-panda.md).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local TestHooks = require(Shared.TestHooks)
local Session = require(script.Parent.Parent.Data.Session)
local Zones = require(script.Parent.Zones)
local Income = require(script.Parent.Income)
local Offline = require(script.Parent.Offline)

local RedPanda = {}

local FLAG = "RED_PANDA"
RedPanda.ID = "sp_scrap"
RedPanda.ATTR = "PandaRun" -- Player attribute "<spotIndex>:<server time>" (contract 5); nil while this player has no runner
local POLL_S = 0.25 -- the loop wakes this often; a player's run happens once its interval has passed

-- Checks read these. runs: the last 100 { userId, spot, amount, at (os.clock), aborted? }; skips[reason] counts; starts: timers started
-- (the last 50 { userId, at }); ticks: loop ticks.
RedPanda.stats = {
	ticks = 0,
	runs = {} :: { any },
	starts = {} :: { any },
	skips = {} :: { [string]: number },
}

local timers: { [Player]: number } = {} -- os.clock() the interval counts from (the timer's start, then each run's start)
local busy: { [Player]: boolean } = {} -- a run (the dash) in flight
local running = false
local loopGen = 0

local function push(list: { any }, e: any, max: number)
	table.insert(list, e)
	if #list > max then
		table.remove(list, 1)
	end
end

local function skip(reason: string): string
	RedPanda.stats.skips[reason] = (RedPanda.stats.skips[reason] or 0) + 1
	return reason
end

local function row(): any
	return (Config :: any).Specials.ROWS[RedPanda.ID]
end

function RedPanda.enabled(): boolean
	return (Config :: any).Features.on(FLAG) == true
end

-- Seconds between runs: the PandaEvery hook (1..3600, Studio only) or the row's collectEveryS (45).
function RedPanda.every(): number
	local h = TestHooks.get("PandaEvery")
	if typeof(h) == "number" and h == h and h >= 1 and h <= 3600 then
		return h
	end
	return row().collectEveryS
end

function RedPanda.dash(): number
	return row().dashS or 0.6
end

-- The uid of the boss the owner carries off its spot (p.carry names the spot boss when a stack holds one), or nil.
local function carriedUid(p: any): string?
	local c = p.carry
	return if type(c) == "table" and c.origin == "spot" then c.uid else nil
end

-- Is a panda placed on a spot (not carried)? Pure.
function RedPanda.placed(p: any): boolean
	if type(p) ~= "table" or type(p.bosses) ~= "table" then
		return false
	end
	local cu = carriedUid(p)
	for _, b in ipairs(p.bosses) do
		if type(b) == "table" and b.creatureId == RedPanda.ID and typeof(b.spot) == "number" and (cu == nil or b.uid ~= cu) then
			return true
		end
	end
	return false
end

-- The pad the panda runs to: (spot, uid, cash on it) of the placed boss with the most cash now (ties -> lowest spot; the carried boss
-- skipped), or nil when every pad is empty. Pure (Income.onPad reads a copy).
function RedPanda.pick(p: any, now: number, mult: number): (number?, string?, number)
	local bestSpot: number?, bestUid: string?, bestCash = nil, nil, 0
	if type(p) ~= "table" or type(p.bosses) ~= "table" then
		return nil, nil, 0
	end
	local cu = carriedUid(p)
	for _, b in ipairs(p.bosses) do
		if type(b) == "table" and typeof(b.spot) == "number" and (cu == nil or b.uid ~= cu) then
			local cash = Income.onPad(p, b, now, mult)
			if cash > bestCash or (cash == bestCash and cash > 0 and bestSpot ~= nil and b.spot < bestSpot) then
				bestSpot, bestUid, bestCash = b.spot, b.uid, cash
			end
		end
	end
	if bestCash <= 0 then
		return nil, nil, 0
	end
	return bestSpot, bestUid, bestCash
end

-- Every condition for this player now. Returns the live profile, or (nil, reason). Never yields.
function RedPanda.eligible(player: any): (any, string?)
	if not RedPanda.enabled() then
		return nil, "off"
	end
	if typeof(player) ~= "Instance" or not player:IsA("Player") or player.Parent ~= Players then
		return nil, "gone"
	end
	local p = Session.get(player)
	if not p then
		return nil, "noProfile"
	end
	if not Session.isSaving(player) then
		return nil, "notLive" -- loading, temp, lost or leaving
	end
	local plot = Session.plot(player)
	if not plot or plot:GetAttribute("OwnerUserId") ~= player.UserId then
		return nil, "noPlot"
	end
	if not RedPanda.placed(p) then
		return nil, "notPlaced"
	end
	return p, nil
end

-- Waiting on the offline summary (the timer keeps running): "offlineNotReady" | "offlinePending" | nil.
local function offlineWait(player: Player): string?
	if not Offline.ready(player) then
		return "offlineNotReady"
	end
	if Offline.pendingAge(player) ~= nil then
		return "offlinePending"
	end
	return nil
end

local function stop(player: any)
	timers[player] = nil
	if typeof(player) == "Instance" and player:IsA("Player") and player:GetAttribute(RedPanda.ATTR) ~= nil then
		player:SetAttribute(RedPanda.ATTR, nil)
	end
end

-- One run (in its own thread): signal, dash, check again, collect. Returns the amount collected.
local function run(player: Player, spot: number, uid: string): number
	busy[player] = true
	local amount = 0
	local aborted: string? = nil
	local ok, err = pcall(function()
		player:SetAttribute(RedPanda.ATTR, ("%d:%.3f"):format(spot, workspace:GetServerTimeNow()))
		task.wait(RedPanda.dash())
		local p, why = RedPanda.eligible(player)
		if not p then
			aborted = why
			return
		end
		local target = nil
		for _, b in ipairs(p.bosses) do
			if b.spot == spot then
				target = b
			end
		end
		if target == nil or target.uid ~= uid or carriedUid(p) == uid then
			aborted = "moved" -- the boss left that spot (sold, picked up, swapped) during the dash
			return
		end
		amount = Income.collect(player, spot)
	end)
	busy[player] = nil
	if not ok then
		warn(("[HFB] RedPanda: run for %d failed: %s"):format(player.UserId, tostring(err)))
		aborted = "error"
	end
	if aborted then
		skip(aborted)
		if aborted ~= "moved" and aborted ~= "error" then
			stop(player) -- the conditions ended during the dash: the timer starts fresh when they hold again
		end
	end
	push(RedPanda.stats.runs, { userId = player.UserId, spot = spot, amount = amount, at = os.clock(), aborted = aborted }, 100)
	return amount
end

-- One look at one player (the loop calls it every POLL_S). Returns what happened: "started" | "wait" | "run" | a skip reason.
function RedPanda.step(player: any): string
	local p, why = RedPanda.eligible(player)
	if not p then
		stop(player)
		return skip(why :: string)
	end
	if busy[player] then
		return "wait"
	end
	local t0 = timers[player]
	if t0 == nil then
		timers[player] = os.clock()
		push(RedPanda.stats.starts, { userId = player.UserId, at = os.clock() }, 50)
		return "started"
	end
	if os.clock() - t0 < RedPanda.every() then
		return "wait"
	end
	local ow = offlineWait(player)
	if ow then
		return skip(ow)
	end
	local now = Zones.now()
	local spot, uid = RedPanda.pick(p, now, Income.mult(player, p))
	timers[player] = os.clock() -- the interval is used whether or not a pad had cash
	if spot == nil or uid == nil then
		return skip("empty")
	end
	task.spawn(run, player, spot, uid)
	return "run"
end

function RedPanda.tick()
	if not RedPanda.enabled() then
		return
	end
	RedPanda.stats.ticks += 1
	for _, player in ipairs(Players:GetPlayers()) do
		local ok, err = pcall(RedPanda.step, player)
		if not ok then
			warn(("[HFB] RedPanda: step for %d failed: %s"):format(player.UserId, tostring(err)))
		end
	end
end

local function turnOn()
	if running then
		return
	end
	running = true
	loopGen += 1
	local gen = loopGen
	task.spawn(function()
		while running and loopGen == gen do
			task.wait(POLL_S)
			if not running or loopGen ~= gen then
				break
			end
			local ok, err = pcall(RedPanda.tick)
			if not ok then
				warn("[HFB] RedPanda tick failed: " .. tostring(err))
			end
		end
	end)
end

local function turnOff()
	running = false
	loopGen += 1
	for _, player in ipairs(Players:GetPlayers()) do
		stop(player)
	end
	table.clear(timers)
end

function RedPanda.running(): boolean
	return running
end

-- Checks: when this player's interval counts from (os.clock()), or nil (no runner now).
function RedPanda.timerOf(player: Player): number?
	return timers[player]
end

function RedPanda.start()
	Players.PlayerRemoving:Connect(function(player)
		timers[player] = nil
		task.delay(3, function()
			if player.Parent ~= Players then
				busy[player] = nil
			end
		end)
	end)
	;(Config :: any).Features.onChanged(function(name: string, on: boolean)
		if name ~= FLAG then
			return
		end
		if on then
			turnOn()
		else
			turnOff()
		end
	end)
	if RedPanda.enabled() then
		turnOn()
	end
end

-- Checks only: forget a player's timer (a check's fresh start).
function RedPanda._reset(player: Player)
	stop(player)
	busy[player] = nil
end

return RedPanda
