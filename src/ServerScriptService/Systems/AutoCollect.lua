--!strict
-- Systems/AutoCollect: the Auto Collect pass (R$ 99; requirements/auto-collect-pass.md, 2026-12-01; decisions ACP-PLAN-1, ACP-S-*).
-- Behind the feature flag Config.Features AUTO_COLLECT: while it is off on this server nothing runs (no loop thread, nothing
-- sent); Features.onChanged (a Studio hook) starts or stops the loop.
--
-- The rule: while the owner of the pass is in the server, every Config.AutoCollect.EVERY_S the server collects the cash on every
-- pad of the owner's own placed bosses (Income.collectAll: one mutate, the same settle and multipliers as a walk-over collect),
-- wherever the owner is. It does not raise income and never runs offline.
--   * ONE loop for the whole server (not a thread per player). Per owner at most one collect per MIN_GAP_FRACTION x EVERY_S.
--   * Ownership: Passes.owns(player, Config.AutoCollect.PASS) only (Roblox's answer each session; the PassOwned hook in Studio).
--     No saved field: the save schema is unchanged (v7).
--   * Waits: the profile is live and the player's plot is theirs; the funnel flag FirstCashCollected is set (the tutorial's pad
--     step still teaches walking over a pad); this join's offline summary has been worked out (Offline.ready); and no offline
--     summary is pending, or it is OFFLINE_WAIT_S old, in which case it is paid through Offline.collect (the one offline path,
--     cannot pay twice; the client's panel closes on its Offline.Result) and the pads are collected after it.
--   * A purchase in the game (Passes.onChanged owned, not a join's first answer) runs one collect at once (the same waits).
--   * Sends Base.AutoCollected { amount, spots } to the owner once per collect that took cash. No c2s remote at all.
--   * Analytics: economy source auto_collect, summed per player, at most one event per ANALYTICS_EVERY_S, and the rest on leave.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Session = require(script.Parent.Parent.Data.Session)
local Analytics = require(script.Parent.Analytics)
local Funnel = require(script.Parent.Funnel)
local Income = require(script.Parent.Income)
local Offline = require(script.Parent.Offline)
local Passes = require(script.Parent.Passes)

local AutoCollect = {}

local FLAG = "AUTO_COLLECT"
local POLL_S = 0.25 -- the loop wakes this often and runs a tick once EVERY_S has passed (a runtime override applies at once)

-- Checks read these. collects: the last 200 { userId, amount, spots, at, why }; skips[reason] counts; ticks = loop ticks run;
-- offlinePaid: the last 50 { userId, paid, at }; flushes: the last 50 { userId, amount, at } analytics events.
AutoCollect.stats = {
	ticks = 0,
	collects = {} :: { any },
	skips = {} :: { [string]: number },
	offlinePaid = {} :: { any },
	flushes = {} :: { any },
	sent = 0,
}

local lastAt: { [Player]: number } = {}
local busy: { [Player]: boolean } = {}
local sums: { [Player]: number } = {}
local flushAt: { [Player]: number } = {}
local running = false
local loopGen = 0

local function C(): any
	return (Config :: any).AutoCollect
end

local function push(list: { any }, e: any, max: number)
	table.insert(list, e)
	if #list > max then
		table.remove(list, 1)
	end
end

local function skip(reason: string): string
	AutoCollect.stats.skips[reason] = (AutoCollect.stats.skips[reason] or 0) + 1
	return reason
end

function AutoCollect.enabled(): boolean
	return (Config :: any).Features.on(FLAG)
end

function AutoCollect.owns(player: Player): boolean
	return Passes.owns(player, C().PASS)
end

-- Sends what has been summed for the player as one auto_collect economy event (needs the live profile for the balance).
function AutoCollect.flush(player: Player)
	local sum = sums[player]
	if sum == nil or sum <= 0 then
		return
	end
	local n = math.floor(sum)
	sums[player] = 0
	flushAt[player] = os.clock()
	if n > 0 then
		Analytics.economyNow(player, "auto_collect", n)
		push(AutoCollect.stats.flushes, { userId = player.UserId, amount = n, at = os.clock() }, 50)
	end
end

local function addAnalytics(player: Player, amount: number)
	if flushAt[player] == nil then
		flushAt[player] = os.clock() -- the first event a full interval after the first collect: at most one a minute
	end
	sums[player] = (sums[player] or 0) + amount
	if os.clock() - flushAt[player] >= C().ANALYTICS_EVERY_S then
		AutoCollect.flush(player)
	end
end

-- One collect for one player if every condition holds. why: "tick" | "purchase" | "check". Returns the amount collected (0 when
-- nothing) and, when nothing was collected, the reason (a skip reason, or "empty"). Never errors; may yield (the mutate).
function AutoCollect.tryCollect(player: Player, why: string?): (number, string?)
	if not AutoCollect.enabled() then
		return 0, skip("off")
	end
	if typeof(player) ~= "Instance" or not player:IsA("Player") or player.Parent ~= Players then
		return 0, skip("gone")
	end
	if busy[player] then
		return 0, skip("busy")
	end
	if not AutoCollect.owns(player) then
		return 0, skip("notOwned")
	end
	local p = Session.get(player)
	if not p or Session.state(player) ~= "live" then
		return 0, skip("noProfile")
	end
	local plot = Session.plot(player)
	if not plot or plot:GetAttribute("OwnerUserId") ~= player.UserId then
		return 0, skip("noPlot")
	end
	if C().NEEDS_FIRST_COLLECT and not Funnel.has(player, "FirstCashCollected") then
		return 0, skip("firstCollect")
	end
	if not Offline.ready(player) then
		return 0, skip("offlineNotReady")
	end
	if why ~= "purchase" and lastAt[player] ~= nil and os.clock() - lastAt[player] < C().EVERY_S * C().MIN_GAP_FRACTION then
		return 0, skip("gap")
	end
	busy[player] = true
	local ok, amount, spots = pcall(function(): (number, { number })
		local age = Offline.pendingAge(player)
		if age ~= nil then
			if age < C().OFFLINE_WAIT_S then
				return -1, {}
			end
			-- the pending summary is old enough: pay it through the one offline path (the panel closes on its Result)
			local paid = Offline.collect(player)
			push(AutoCollect.stats.offlinePaid, { userId = player.UserId, paid = paid, at = os.clock() }, 50)
			if Offline.pendingAge(player) ~= nil then
				return -1, {} -- its mutate was refused: still pending, try again next tick
			end
		end
		lastAt[player] = os.clock()
		return Income.collectAll(player)
	end)
	busy[player] = nil
	if not ok then
		warn(("[HFB] AutoCollect: collect for %d failed: %s"):format(player.UserId, tostring(amount)))
		return 0, skip("error")
	end
	if amount < 0 then
		return 0, skip("offlinePending")
	end
	if amount <= 0 then
		return 0, skip("empty")
	end
	push(AutoCollect.stats.collects, { userId = player.UserId, amount = amount, spots = spots, at = os.clock(), why = why or "tick" }, 200)
	if player.Parent == Players then
		Net.get("Base", "AutoCollected"):FireClient(player, { amount = amount, spots = spots })
		AutoCollect.stats.sent += 1
	end
	addAnalytics(player, amount)
	return amount, nil
end

-- One tick of the loop: every player in the server (each in its own thread; a player whose collect is still running is skipped).
function AutoCollect.tick()
	if not AutoCollect.enabled() then
		return
	end
	AutoCollect.stats.ticks += 1
	for _, player in ipairs(Players:GetPlayers()) do
		if not busy[player] then
			task.spawn(AutoCollect.tryCollect, player, "tick")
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
		local last = os.clock()
		while running and loopGen == gen do
			task.wait(POLL_S)
			if not running or loopGen ~= gen then
				break
			end
			-- security read SF-2 (2026-12-01): an error in one tick must not stop the loop for every owner on the server
			local okTick, errTick = pcall(function()
				if os.clock() - last >= C().EVERY_S then
					last = os.clock()
					AutoCollect.tick()
				end
			end)
			if not okTick then
				last = os.clock()
				warn("[HFB] AutoCollect tick failed: " .. tostring(errTick))
			end
		end
	end)
end

local function turnOff()
	running = false
	loopGen += 1
end

function AutoCollect.running(): boolean
	return running
end

function AutoCollect.start()
	Passes.onChanged(function(player: any, key: string, owned: boolean, fresh: boolean)
		-- a purchase in the game (or the PassOwned hook flipping it on): one collect at once, the same waits apply
		if key == C().PASS and owned and not fresh and AutoCollect.enabled() then
			AutoCollect.tryCollect(player, "purchase")
		end
	end)
	Session.onLeaving(function(player: Player)
		pcall(AutoCollect.flush, player) -- the profile is still there: the rest of the sum goes out as one event
		sums[player] = nil
		flushAt[player] = nil
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastAt[player] = nil
		task.delay(3, function()
			if player.Parent ~= Players then
				busy[player] = nil
				sums[player] = nil -- (after Session's leave hooks read it)
				flushAt[player] = nil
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
	if AutoCollect.enabled() then
		turnOn()
	end
end

-- Checks only: forget a player's gap and analytics state (a check's fresh start).
function AutoCollect._reset(player: Player)
	lastAt[player] = nil
	busy[player] = nil
	sums[player] = nil
	flushAt[player] = nil
end

return AutoCollect
