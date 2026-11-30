--!strict
-- Funnel: the first-session marks (brief "The first session"; m2-contract.md section F) and, from M5-T-1, the 19-step
-- onboarding funnel of m5-design.md 9.1 (names: Config.Analytics.ONBOARDING, frozen).
--
-- Funnel.mark(player, name): name from Ids.FUNNEL (the brief's 12, unchanged: the older systems call them) OR from
-- Config.Analytics.ONBOARDING. Once per player, ever: the once-guard is the SAVED flag profile.flags[name] (Data/Session:
-- one mutate, sent in Profile.Changed, kept through rebirth by Config.Rebirth.KEPT, reset by the Wipe hook). A player
-- with no live profile (loading, a stand-in) falls back to this server's memory. Logs
--   [HFB][funnel] <name> <userId> t=<seconds since this join>
-- and in Studio appends { name, userId, t } to TestHooks.reports.funnel. Never yields, never errors on a bad name (warns
-- once), so a caller can mark from any handler.
--
-- M5-T-1 (G14, m5-design.md 9.1; analytics-funnels-and-events.md):
--   * ALIAS: an older name that IS an onboarding step under another name marks both (FirstBagPunch -> FirstHuss). The
--     names the older systems already use and the design kept (Joined, ReachedFirstBossPower, FirstFightStarted,
--     FirstBossBeaten, FirstBossPlaced, FirstCashCollected, FirstBossUpgraded, Zone2BossPlaced) are one name in both lists.
--   * Every onboarding name marked for the first time goes to Systems/Analytics.onboarding(player, step) ONCE (the one
--     place in code that logs a step: here). Only for an ENROLLED player: flags[ENROLL_FLAG], set when the funnel's step 1
--     is logged (a fresh first join, the Wipe hook's fresh profile, the TutorialReset fresh profile). A player from before
--     M5 is never enrolled, so a later step never starts a funnel without its step 1 (the playbook's rule: a later step
--     marks the earlier ones complete). Roblox logs from published servers only; the stub prints in Studio.
--   * Funnel.onJoined(fn(player, fresh)): after the join path marked (or found) Joined; fresh = the profile had no Joined
--     flag at load (a brand-new player). Systems/Tutorial decides start / resume / done from it.
-- REL-AN-2 (2026-11-30): names in Config.Analytics.FIRST_TIME are marks too (same saved once-flag); for an enrolled player the
-- first one sends the custom event FirstTime { what = name } (StarterPackShown, FirstPerfectLanded, FirstStrengthBought, which
-- before only printed, and the new first fight lost, zones 2..6 entered, first rebirth, spin and purchase).
-- Joined: Funnel marks it itself on Session.onJoin (the first load of a profile without the flag), and in Studio after the
-- Wipe hook (a wiped profile is a fresh one: the flags table comes back empty).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Ids = require(Shared.Ids)
local Config = require(Shared.Config)
local TestHooks = require(Shared.TestHooks)
local Session = require(script.Parent.Parent.Data.Session)
local Analytics = require(script.Parent.Analytics)

local Funnel = {}

Funnel.ENROLL_FLAG = "OnboardingM5" -- flags key (<= 40 chars): this player's onboarding funnel started with step 1
Funnel.ALIAS = { FirstBagPunch = "FirstHuss" } :: { [string]: string }

local joinedAt: { [Player]: number } = {}
local marked: { [Player]: { [string]: boolean } } = {} -- only for a player with no live profile
local warned: { [string]: boolean } = {}
local joinedFns: { (Player, boolean) -> () } = {}

local function onboardingStep(name: string): number?
	return table.find(Config.Analytics.ONBOARDING, name)
end

local function known(name: string): boolean
	return table.find(Ids.FUNNEL, name) ~= nil or onboardingStep(name) ~= nil or table.find(Config.Analytics.FIRST_TIME, name) ~= nil
end

local function setFlag(player: Player, names: { string })
	local saved = false
	if Session.get(player) then
		saved = Session.mutate(player, function(q)
			for _, n in ipairs(names) do
				q.flags[n] = true
			end
		end)
	end
	if not saved then
		local set = marked[player]
		if not set then
			set = {}
			marked[player] = set
		end
		for _, n in ipairs(names) do
			set[n] = true
		end
	end
end

-- True once the player has the mark (the saved flag; memory for a player with no live profile).
function Funnel.has(player: Player, name: string): boolean
	local prof = Session.get(player)
	if prof and prof.flags ~= nil and prof.flags[name] == true then
		return true
	end
	local set = marked[player]
	return set ~= nil and set[name] == true
end

function Funnel.enrolled(player: Player): boolean
	return Funnel.has(player, Funnel.ENROLL_FLAG)
end

-- After a name's flag is set: the log line, the Studio report, the onboarding step (enrolled players only).
local function announce(player: Player, name: string)
	local t = os.clock() - (joinedAt[player] or os.clock())
	print(("[HFB][funnel] %s %d t=%.1f"):format(name, player.UserId, t))
	if RunService:IsStudio() then
		local list = TestHooks.reports.funnel
		if type(list) ~= "table" then
			list = {}
			TestHooks.reports.funnel = list
		end
		table.insert(list, { name = name, userId = player.UserId, t = t })
	end
	local n = onboardingStep(name)
	if n and Funnel.enrolled(player) then
		Analytics.onboarding(player, n)
	elseif table.find(Config.Analytics.FIRST_TIME, name) and Funnel.enrolled(player) then
		-- REL-AN-2: a first-ever action outside the straight-line funnel (Config.Analytics.FIRST_TIME); value = minutes into this visit
		Analytics.custom(player, "FirstTime", math.floor(t / 60), { what = name })
	end
end

function Funnel.mark(player: Player, name: string)
	if not known(name) then
		if not warned[name] then
			warned[name] = true
			warn("[HFB][funnel] unknown event " .. tostring(name))
		end
		return
	end
	if not Funnel.has(player, name) then
		setFlag(player, { name })
		announce(player, name)
	end
	local alias = Funnel.ALIAS[name]
	if alias then
		Funnel.mark(player, alias) -- (a save from before M5 had the old name only: the alias still fires once)
	end
end

-- Step 1 of the onboarding funnel for a fresh profile: the enrol flag and Joined in ONE write (a flags listener never
-- sees one without the other), then Joined logged once. Returns true when Joined was not marked before.
local function joinFresh(player: Player): boolean
	if Funnel.has(player, "Joined") then
		return false
	end
	setFlag(player, { Funnel.ENROLL_FLAG, "Joined" })
	announce(player, "Joined")
	return true
end

function Funnel.onJoined(fn: (Player, boolean) -> ())
	table.insert(joinedFns, fn)
end

function Funnel.start()
	local function added(p: Player)
		joinedAt[p] = os.clock()
	end
	Players.PlayerAdded:Connect(added)
	for _, p in ipairs(Players:GetPlayers()) do
		added(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		joinedAt[p] = nil
		marked[p] = nil
	end)
	Session.onJoin(function(p)
		joinedAt[p] = os.clock() -- a join path run again on the same Player (TutorialReset, the Rejoin hook) starts the clock again
		local fresh = joinFresh(p)
		for _, fn in ipairs(joinedFns) do
			task.spawn(fn, p, fresh)
		end
	end)
	if RunService:IsStudio() then
		Session.onChanged(function(p, key, value)
			-- the Wipe hook: a fresh profile, so a fresh first session (not a join: onJoined does not fire)
			if key == "flags" and type(value) == "table" and value.Joined == nil and Session.state(p) == "live" then
				joinedAt[p] = os.clock()
				joinFresh(p)
			end
		end)
	end
end

return Funnel
