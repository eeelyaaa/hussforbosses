--!strict
-- Systems/ZoneGoals: "ZONE n READY", M7 part one (scripter C, W2, 2026-12-02). Spec requirements/roadmap/m7-spec.md 6.1-6.3; numbers
-- requirements/m7-numbers.md 1.5 (they win); contract requirements/m7-contract.md sections 1, 4, 8. Evidence
-- team/verification/m7-goals-underdog-prompts.md.
--
-- Runs only while the flag ZONE_GOALS is on (Config.Features; off on Live until its release). Off: nothing written, nothing sent.
-- No zone is locked anywhere (the manager: "don't block, keep going"); TOO STRONG is words on the ring and the fight button only
-- (Config.ZoneGoals.tooStrong, drawn by the client), and the fight still starts if pressed: nothing here or in Fight refuses it.
--
-- READY (spec 6.2): the first time the player's Power reaches zone n's threshold (Config.ZoneGoals.threshold: zone n's Common Power;
-- zones FIRST_GOAL_ZONE .. the live zone count, zone 7 only while ZONE7 is on):
--   * ONE Session.mutate sets flags["ZoneReady" .. n] = true (true-only; flags are not protected, so no claim) for every zone crossed;
--   * Profile.Notice { kind = 'zoneReady', n } to the owner for the HIGHEST zone crossed (a Power jump over two thresholds flashes one
--     READY, the gate the arrow can point at: TEAM CALL M7-W2C-2);
--   * analytics ZoneReady (value = zone, minutesBucket) for each zone crossed with a notice.
-- A zone the player has already entered (zonesSeen) or beaten (zonesBeaten) is marked silently: no flash for a gate they know (a player
-- already past thresholds when the flag goes on, TEAM CALL M7-W2C-2).
-- It WAITS (nothing written yet) while the tutorial is not done, during a fight, a carry, an open Robux prompt, or the join's away panel
-- (its first AWAY_PANEL_S); the server looks again every POLL_S and on every Power change. Once per zone per player, ever.
--
-- Test hook ZoneReadyReset (state, boolean, Studio): clears the ZoneReady<n> flags of every player in the server. Read only when it is
-- listed in TestHooks.HOOKS (scripter D adds it in W2); checks may call ZoneGoals.resetFlags instead.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Ids = require(Shared.Ids)
local TestHooks = require(Shared.TestHooks)
local Session = require(script.Parent.Parent.Data.Session)
local Fight = require(script.Parent.Fight)
local Carry = require(script.Parent.Carry)
local Shop = require(script.Parent.Shop)
local Offline = require(script.Parent.Offline)
local Zones = require(script.Parent.Zones)
local Analytics = require(script.Parent.Analytics)

local ZoneGoals = {}

local ZG = Config.ZoneGoals

ZoneGoals.stats = { notices = 0, silent = 0, waits = {} :: { [string]: number }, refused = 0, log = {} :: { any } }
local function logEvent(e: any)
	e.at = os.clock()
	table.insert(ZoneGoals.stats.log, e)
	if #ZoneGoals.stats.log > 100 then
		table.remove(ZoneGoals.stats.log, 1)
	end
end

local joinAt: { [Player]: number } = {}

function ZoneGoals.enabled(): boolean
	return Config.Features.on("ZONE_GOALS")
end

-- The live zone count: Zones.count() once P2-W1 adds it; until then the six zones, plus zone 7 only while ZONE7 is on.
function ZoneGoals.zoneCount(): number
	local z = Zones :: any
	if type(z.count) == "function" then
		local ok, n = pcall(z.count)
		if ok and typeof(n) == "number" then
			return n
		end
	end
	local all = (Ids :: any).ZONES_ALL
	if Config.Features.on("ZONE7") and type(all) == "table" then
		return #all
	end
	return #Ids.ZONES
end

local function flagName(n: number): string
	return ZG.READY_FLAG .. tostring(n)
end

-- Why READY must wait now (nil = it may show). Order: tutorial, fight, carry, prompt.
function ZoneGoals.waitReason(player: Player, p: any?): string?
	p = p or Session.get(player)
	if not p then
		return "profile"
	end
	if (p :: any).tutorialDone ~= true then
		return "tutorial"
	end
	if Fight.get(player) ~= nil or Fight.knockedDown(player) then
		return "fight"
	end
	if Carry.get(player) ~= nil then
		return "carry"
	end
	if Shop.promptOpen(player) ~= nil then
		return "prompt"
	end
	local age = Offline.pendingAge(player)
	if age ~= nil and age < ZG.AWAY_PANEL_S then
		return "prompt"
	end
	return nil
end

local function listHas(list: any, n: number): boolean
	if type(list) ~= "table" then
		return false
	end
	for _, v in ipairs(list) do
		if v == n then
			return true
		end
	end
	return false
end

-- The zones whose threshold Power has reached and whose flag is not set: { { n, silent } }, lowest first. Pure on the profile.
function ZoneGoals.crossed(p: any, zoneCount: number): { { n: number, silent: boolean } }
	local out = {}
	local power = if typeof(p.power) == "number" then p.power else 0
	local flags = if type(p.flags) == "table" then p.flags else {}
	for n = ZG.FIRST_GOAL_ZONE, zoneCount do
		local t = ZG.threshold(n, zoneCount)
		if t ~= nil and power >= t and flags[flagName(n)] ~= true then
			local silent = listHas(p.zonesSeen, n) or listHas(p.zonesBeaten, n)
			table.insert(out, { n = n, silent = silent })
		end
	end
	return out
end

local function minutesBucket(player: Player): string
	local m = math.floor((os.clock() - (joinAt[player] or os.clock())) / 60)
	local word = ZG.MINUTES_BUCKETS[1][2]
	for _, row in ipairs(ZG.MINUTES_BUCKETS) do
		if m >= row[1] then
			word = row[2]
		end
	end
	return word
end

-- Looks at one player now: writes and sends what is due. Returns the zone flashed (or nil). Never yields.
function ZoneGoals.evaluate(player: Player): number?
	if not ZoneGoals.enabled() then
		return nil
	end
	local p = Session.get(player) :: any
	if not p then
		return nil
	end
	local count = ZoneGoals.zoneCount()
	local list = ZoneGoals.crossed(p, count)
	if #list == 0 then
		return nil
	end
	local why = ZoneGoals.waitReason(player, p)
	if why then
		ZoneGoals.stats.waits[why] = (ZoneGoals.stats.waits[why] or 0) + 1
		return nil
	end
	local ok = Session.mutate(player, function(q: any)
		q.flags = q.flags or {}
		for _, e in ipairs(list) do
			q.flags[flagName(e.n)] = true
		end
	end)
	if not ok then
		ZoneGoals.stats.refused += 1
		return nil
	end
	local top: number? = nil
	for _, e in ipairs(list) do
		if e.silent then
			ZoneGoals.stats.silent += 1
		else
			top = e.n
			Analytics.custom(player, "ZoneReady", e.n, { minutesBucket = minutesBucket(player) }, tostring(e.n))
		end
	end
	if top ~= nil and player.Parent == Players then
		Net.fire("Profile", "Notice", player, { kind = "zoneReady", n = top })
		ZoneGoals.stats.notices += 1
	end
	logEvent({ userId = player.UserId, zones = #list, notice = top })
	return top
end

-- Clears every ZoneReady<n> flag of the player (checks; the ZoneReadyReset hook). Returns whether the write went through.
function ZoneGoals.resetFlags(player: Player): boolean
	return Session.mutate(player, function(q: any)
		if type(q.flags) ~= "table" then
			return
		end
		for k in pairs(q.flags) do
			if typeof(k) == "string" and string.sub(k, 1, #ZG.READY_FLAG) == ZG.READY_FLAG then
				q.flags[k] = nil
			end
		end
	end)
end

function ZoneGoals.start()
	Session.onJoin(function(player)
		joinAt[player] = os.clock()
		task.defer(ZoneGoals.evaluate, player)
	end)
	Session.onChanged(function(player, key, _v)
		if key == "power" or key == "tutorialDone" then
			ZoneGoals.evaluate(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		joinAt[player] = nil
	end)
	-- the waits end on their own (a fight, a carry, a prompt): one cheap look per player every POLL_S while the flag is on
	task.spawn(function()
		while true do
			task.wait(ZG.POLL_S)
			if ZoneGoals.enabled() then
				for _, player in ipairs(Players:GetPlayers()) do
					local ok, err = pcall(ZoneGoals.evaluate, player)
					if not ok then
						warn("[HFB] ZoneGoals: evaluate failed: " .. tostring(err))
					end
				end
			end
		end
	end)
	if TestHooks.HOOKS.ZoneReadyReset ~= nil then
		TestHooks.onSet("ZoneReadyReset", function(v)
			if v ~= true then
				return
			end
			for _, player in ipairs(Players:GetPlayers()) do
				if Session.get(player) then
					ZoneGoals.resetFlags(player)
				end
			end
		end)
	end
end

return ZoneGoals
