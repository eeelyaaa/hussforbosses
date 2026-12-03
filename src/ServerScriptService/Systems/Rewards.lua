--!strict
-- Systems/Rewards: daily rewards (G10), the group join reward (G11), the invite-a-friend reward (G12).
-- Stub by M5-C-1; built by M5-R-1 (W2) to m5-design.md sections 4-5, m5-contract.md sections 0-1 and
-- vault/roblox-docs/social-rewards-policy.md (2026-11-28). Remotes: Net family Rewards. Saves (claim "Rewards"): daily,
-- groupRewarded, referredBy, referralWelcomed, referralDone, invites. Boosts only through Systems/Boosts.addTimed. The
-- invite inbox: Data/Referrals. Analytics: one Systems/Analytics call per step (D 9).
--
-- Server authority: every amount is the server's (income measured here, never sent by the client); the client sends
-- only "quote me", "claim this quote", "claim the group reward" and analytics-only prompt reports. Attribution of an
-- invite is GetJoinData().ReferredByPlayerId read on the server (the client can tamper with join data, so it is a
-- claim: an int, not the player's own id, only on a brand-new player's first join; never a client remote).
--
-- Daily (D 4): the track Config.Rewards.DAILY, one claim per UTC day (Rewards.today(): floor(os.time() / DAY_S), the
--   server clock; HFB_DailyDay in Studio). A missed day pauses the track (MISSED_DAY "pause"): the next claim is the
--   next card. Shown = granted: Rewards.Quote stores the 7 cards computed from the income NOW; a Claim with that
--   quoteKey within QUOTE_S grants the quoted card, else 'stale' and a new quote. The daily update, the cash and the day
--   7 boss (M6-D7-1: the special Ids.SPECIAL, Champ Roo; to the crate, level 1, no BOUGHT mark) are ONE mutate; a boost day's Boosts.addTimed follows with no yield
--   in between, so no save can land between the two (both reach the store in the same record write).
-- Group (D 5.2): once per account; IsInGroupAsync only at a claim (pcall; HFB_GroupMember in Studio); false =
--   'notMember' (try again), an error = 'error' (never a grant); grant + groupRewarded in one mutate, then the
--   power2x boost. 1 claim per CLAIM_GAP_S. Off on live servers until the manager answers (Config GROUP.ENABLED).
-- Invite (D 5.3): the invitee's first ever join reads the referrer (10 tries, 1 s apart) into referredBy; the welcome
--   gift ($500 + power2x 15 min) at tutorialDone (the end or a skip); at FirstBossPlaced in that first session, ONE
--   UpdateAsync writes { invitee, at } into the inviter's inbox and referralDone is set. The inviter's server takes
--   credits from the inbox at join, every INBOX_POLL_S, and at once when the invitee is in the same server: one per
--   GAP_S, at most DAILY_CAP a UTC day (extra credits wait), each = INVITER_MINUTES of income + income2x 15 min.
--
-- What it does NOT stop (stated honestly, D 5.3): a person with alternate accounts can invite themselves; each alt
-- must be brand new to this game and place a boss in its first session, and an inviter earns at most 5 credits a UTC
-- day. A new account also claims the group reward once (starter-sized). Join data could be forged to name any user
-- id as the inviter: that user gets a credit they did not earn (capped the same way); nobody can credit themselves.
--
-- M7 day-7 rotation (scripter D, W2; m7-spec 2.1, m7-contract sections 3-4; flag DAY7_ROTATION): this week's special is the ACTIVE
--   list's [(daily.weeks mod #active) + 1] (Rewards.day7Active: Config.Rewards.DAY7.ROTATION minus every id whose ROTATION_FLAG is off
--   or that is not in Ids.SPECIALS yet, i.e. has no skin rows / model in the build). The claim (Rewards.day7Of, pure, run on the view
--   for the quote and again on the copy inside the claim's ONE mutate) gives: not owned = the special to the crate ('new'); owned and
--   on the plot or in the crate = one more star ('star', specials[id].stars + 1, its pads settled at the old rate first); owned but
--   sold = back to the crate with its stars ('back'); four stars = an Epic of the best zone to the crate (Config DAY7.FULL_STARS_ROW,
--   card kind 'boss', give 'full'). Each with the day's cash. A second Champ Roo is never granted (gap G5 closed). Rewards.State adds
--   nextSpecial (the next week's id; nil = COMING SOON while the rotation has one entry) and nextOwned. Off = the M6 day 7 exactly.
-- API: VALIDATE, today(), dayOf(unix), nextDayAt(unix), cashFor, cards, claimable, incomePerSecond(player),
--   highestZone(profile), enabled(kind), state(player), quote(player), onGranted(fn), pollInbox(player, where?),
--   validReferrer(raw, selfId), start(). Test seams (Studio checks replace them): Rewards._isInGroup(player, groupId)
--   -> (ok, member), Rewards._joinData(player) -> table?, Rewards._test (handlers and per-player state).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Ids = require(Shared.Ids)
local Net = require(Shared.Net)
local TestHooks = require(Shared.TestHooks)
local Session = require(script.Parent.Parent.Data.Session)
local Referrals = require(script.Parent.Parent.Data.Referrals)
local Boosts = require(script.Parent.Boosts)
local Income = require(script.Parent.Income)
local Analytics = require(script.Parent.Analytics)

local Rewards = {}
Rewards.STUB = false

-- Systems that might require Rewards later (Tutorial) or are heavy (Fight, Carry) are required lazily.
local lazy: { [string]: any } = {}
local function sys(name: string): any
	local m = lazy[name]
	if m == nil then
		m = false
		local inst = script.Parent:FindFirstChild(name)
		if inst and inst:IsA("ModuleScript") then
			local ok, M = pcall(require, inst)
			if ok and type(M) == "table" then
				m = M
			end
		end
		lazy[name] = m
	end
	return if m then m else nil
end

local isStudio = RunService:IsStudio()

-- ---------------------------------------------------------------- validators (pure)
Rewards.VALIDATE = {
	Quote = function(_p: any): (boolean, string?)
		return true -- {} (any extra keys ignored)
	end,
	Claim = function(p: any): (boolean, string?)
		if not Net.isShortString(p.quoteKey, 64) or #p.quoteKey == 0 then
			return false, "bad"
		end
		return true
	end,
	GroupClaim = function(_p: any): (boolean, string?)
		return true
	end,
	GroupPromptReport = function(p: any): (boolean, string?)
		if not Net.isOneOf(p.stage, Ids.GROUP_PROMPT_STAGES) then
			return false, "bad"
		end
		if p.stage == "result" and not Net.isOneOf(p.status, Ids.GROUP_PROMPT_STATUS) then
			return false, "bad"
		end
		if p.stage ~= "result" and p.status ~= nil then
			return false, "bad"
		end
		return true
	end,
	InviteReport = function(p: any): (boolean, string?)
		if not Net.isOneOf(p.stage, Ids.INVITE_STAGES) then
			return false, "bad"
		end
		return true
	end,
}

-- ---------------------------------------------------------------- pure helpers
function Rewards.dayOf(unix: number): number
	return math.floor(unix / Config.Rewards.DAY_S)
end

function Rewards.today(): number
	local hook = TestHooks.get("DailyDay")
	if typeof(hook) == "number" and hook == hook and hook >= 0 and hook < 1e9 then
		return math.floor(hook)
	end
	return Rewards.dayOf(os.time())
end

-- Unix time of the next UTC midnight after `unix` (the real clock: the screen's countdown).
function Rewards.nextDayAt(unix: number): number
	return (Rewards.dayOf(unix) + 1) * Config.Rewards.DAY_S
end

-- Cash for `minutes` of income, at least `min` (D 4.1 / 5.2 / 5.3).
function Rewards.cashFor(incomePerS: number, minutes: number, min: number): number
	local v = (if typeof(incomePerS) == "number" and incomePerS == incomePerS and incomePerS > 0 and incomePerS < math.huge then incomePerS else 0) * minutes * 60
	return math.floor(math.max(v, min) + 0.5)
end

-- The highest home zone beaten (1 if none): day 7's Epic is of this zone.
function Rewards.highestZone(profile: any): number
	local z = 1
	if type(profile) == "table" and type(profile.zonesBeaten) == "table" then
		for _, n in ipairs(profile.zonesBeaten) do
			if typeof(n) == "number" and n > z then
				z = n
			end
		end
	end
	return math.clamp(math.floor(z), 1, Config.Zones.count()) -- M7.5 (M75-ZONES): the live zones (6; 7 while ZONE7 is on)
end

-- ---------------------------------------------------------------- M7: the day-7 rotation (flag DAY7_ROTATION; pure but for the flags)
function Rewards.rotationOn(): boolean
	return (Config :: any).Features.on("DAY7_ROTATION") == true
end

-- The specials the rotation may give now, in ROTATION's order. An id is active when its ROTATION_FLAG (if any) is on AND it is in
-- Ids.SPECIALS (it joins that list only with its skin rows: m7-spec 2.1 "if the red panda's model is not in the build, the list holds
-- Champ Roo alone"). Never empty: Champ Roo (Ids.SPECIAL) when nothing else qualifies.
function Rewards.day7Active(): { string }
	local D = (Config.Rewards :: any).DAY7
	local F = (Config :: any).Features
	local out = {}
	for _, id in ipairs(D.ROTATION or {}) do
		local flag = D.ROTATION_FLAG and D.ROTATION_FLAG[id]
		if (flag == nil or F.on(flag)) and table.find(Ids.SPECIALS, id) ~= nil and not table.find(out, id) then
			table.insert(out, id)
		end
	end
	if #out == 0 then
		table.insert(out, Ids.SPECIAL)
	end
	return out
end

-- The finished weeks the rotation reads: HFB_Day7Week (Studio) or daily.weeks.
function Rewards.day7Weeks(profile: any): number
	local hook = TestHooks.get("Day7Week")
	if typeof(hook) == "number" and hook == hook and hook >= 0 and hook < 1e6 then
		return math.floor(hook)
	end
	local d = type(profile) == "table" and profile.daily or nil
	local w = if type(d) == "table" then d.weeks else nil
	return if typeof(w) == "number" and w == w and w >= 0 then math.floor(w) else 0
end

-- How many of creatureId the profile holds on its plot or in its crate (a boss carried off a spot is still in bosses).
function Rewards.holds(profile: any, creatureId: string): number
	local n = 0
	for _, list in ipairs({ type(profile) == "table" and profile.bosses or nil, type(profile) == "table" and profile.crate or nil }) do
		if type(list) == "table" then
			for _, b in ipairs(list) do
				if type(b) == "table" and b.creatureId == creatureId then
					n += 1
				end
			end
		end
	end
	return n
end

-- Is a special owned (specials[id].got, or one held)? Schema.track adds the entry for a held one at the next mutate anyway.
function Rewards.ownsSpecial(profile: any, id: string): boolean
	local sp = type(profile) == "table" and type(profile.specials) == "table" and profile.specials[id] or nil
	return (type(sp) == "table" and sp.got ~= nil and sp.got ~= false) or Rewards.holds(profile, id) > 0
end

export type Day7 = {
	special: string, -- this week's special
	give: string, -- Ids.DAY7_GIVES: 'new' | 'star' | 'back' | 'full'
	creatureId: string, -- what goes to the crate ('new' / 'back': the special; 'full': the Epic) or gets the star ('star': the special)
	level: number,
	stars: number, -- the special's stars after the claim
	nextSpecial: string?, -- next week's special; nil while the active list has one entry (the card says COMING SOON)
	nextOwned: boolean,
}
-- The day-7 outcome for a profile (pure but for the flags and HFB_Day7Week). highestZone: the Epic's zone for 'full' (1..6).
function Rewards.day7Of(profile: any, highestZone: number?): Day7
	local D = (Config.Rewards :: any).DAY7
	local active = Rewards.day7Active()
	local weeks = Rewards.day7Weeks(profile)
	local id = active[(weeks % #active) + 1]
	local starsMax = (Config :: any).Specials.STARS_MAX
	local sp = type(profile) == "table" and type(profile.specials) == "table" and profile.specials[id] or nil
	local stars = if type(sp) == "table" and typeof(sp.stars) == "number" then math.clamp(math.floor(sp.stars), 0, starsMax) else 0
	local out: Day7 = { special = id, give = "new", creatureId = id, level = 1, stars = 0, nextSpecial = nil, nextOwned = false }
	if not Rewards.ownsSpecial(profile, id) then
		out.give, out.stars = "new", 0
	elseif Rewards.holds(profile, id) == 0 then
		out.give, out.stars = "back", stars
	elseif stars < starsMax then
		out.give, out.stars = "star", stars + 1
	else
		local row = D.FULL_STARS_ROW
		local zone = math.clamp(math.floor(tonumber(highestZone) or 1), 1, Config.Zones.count()) -- M7.5: zone 7's Epic is the FIRST, z7_t4
		out.give, out.stars, out.creatureId, out.level = "full", starsMax, Ids.creature(zone, row.tier), row.level or 1
	end
	if #active > 1 then
		out.nextSpecial = active[((weeks + 1) % #active) + 1]
		out.nextOwned = Rewards.ownsSpecial(profile, out.nextSpecial :: string)
	end
	return out
end

-- Card 7 with the rotation on (replaces the M6 special card): kind 'special' (or 'boss' for 'full', the pre-M6 row), the special,
-- what the claim gives, the stars after it.
local function day7Card(c: any, d: Day7)
	c.kind = if d.give == "full" then "boss" else "special"
	c.creatureId = d.creatureId
	c.special = d.special
	c.give = d.give
	c.stars = d.stars
	if d.give == "full" then
		c.tier = (Config.Rewards :: any).DAY7.FULL_STARS_ROW.tier
	end
end

-- The 7 daily cards at today's values: { kind, index, cash?, boost?, seconds?, creatureId? }. M6-D7-1: kind 'special' =
-- { kind = 'special', index, creatureId = Ids.SPECIAL, cash } (Config.Rewards.DAY7.ROW once DAY7.LIVE).
function Rewards.cards(_profile: any, incomePerS: number, highestZone: number?): { any }
	local out = {}
	local zone = math.clamp(math.floor(tonumber(highestZone) or 1), 1, Config.Zones.count()) -- M7.5: Ids.creature(7, t) = the FIRST creature
	for i, row in ipairs(Config.Rewards.DAILY) do
		local c: any = { kind = row.kind, index = i }
		if row.kind == "boost" then
			c.boost, c.seconds = row.boost, row.seconds
		else
			c.cash = Rewards.cashFor(incomePerS, row.minutes, row.min)
		end
		if row.kind == "boss" then
			c.creatureId = Ids.creature(zone, row.tier)
		elseif row.kind == "special" then
			-- M6-D7-1 (m6-contract.md s1, s6): the day-7 special, never rolled, never fought; no tier on the card
			c.creatureId = Ids.SPECIAL
			-- M7 (DAY7_ROTATION): this week's special and what the claim gives for THIS profile (shown = granted)
			if Rewards.rotationOn() and type(_profile) == "table" then
				day7Card(c, Rewards.day7Of(_profile, zone))
			end
		end
		out[i] = c
	end
	return out
end

function Rewards.claimable(profile: any, today: number?): boolean
	if type(profile) ~= "table" or type(profile.daily) ~= "table" then
		return false
	end
	if profile.tutorialDone ~= true then
		return false -- D 4.2: never before the tutorial ends (its last step opens the screen with day 1 ready)
	end
	return (today or Rewards.today()) > (tonumber(profile.daily.lastDay) or 0)
end

-- "daily" | "group" | "invite": on for this environment (Config.Env)?
function Rewards.enabled(kind: string): boolean
	local R = Config.Rewards
	if kind == "daily" then
		return R.DAILY_ENABLED == true
	elseif kind == "group" then
		return type(R.GROUP.ENABLED) == "table" and R.GROUP.ENABLED[Config.Env] == true
	elseif kind == "invite" then
		return type(R.INVITE.ENABLED) == "table" and R.INVITE.ENABLED[Config.Env] == true
	end
	return false
end

-- The referrer a join data value names, or nil: an int 1..1e15 that is not the player's own id.
function Rewards.validReferrer(raw: any, selfId: number): number?
	if not Net.isInt(raw, 1, 1e15) then
		return nil
	end
	if raw == selfId then
		return nil
	end
	return raw
end

-- The cash packs' measure (D 4.1 "Income"): the player's placed bosses' income a second now, with levels, rebirth,
-- the Cash Boost track and the 2x Cash pet, WITHOUT the timed boosts (a 2x Cash reward never doubles the next reward).
function Rewards.incomePerSecond(player: Player): number
	local p = Session.get(player)
	if not p then
		return 0
	end
	local mult = Income.rebirthMult(if typeof(p.rebirths) == "number" then p.rebirths else 0)
		* Boosts.get(player, "income", { without = "timed" })
	local total = 0
	for _, b in ipairs(p.bosses) do
		total += Income.rate(p, b, mult)
	end
	return total
end

local function weeksBucket(w: number): string
	if w <= 0 then
		return "0"
	elseif w == 1 then
		return "1"
	elseif w <= 4 then
		return "2-4"
	end
	return "5+"
end

-- ---------------------------------------------------------------- runtime state (strong keys, swept on leave)
local granted: { (Player, string, any) -> () } = {}
function Rewards.onGranted(fn: (Player, string, any) -> ())
	table.insert(granted, fn)
end
Rewards._granted = granted

type Quote = { quoteKey: string, expiresAt: number, day: number, index: number, claimable: boolean, cards: { any }, nextDayAt: number, nowUnix: number }
local quotes: { [Player]: Quote } = {}
local claimBusy: { [Player]: boolean } = {}
local groupLast: { [Player]: number } = {}
local groupBusy: { [Player]: boolean } = {}
local reportsSeen: { [Player]: { [string]: boolean } } = {}
local reportCount: { [Player]: number } = {}
local inviteSession: { [Player]: { id: string, shown: boolean } } = {}
local openedToday: { [Player]: number } = {}
local autoOpened: { [Player]: number } = {}
local firstSession: { [Player]: boolean } = {}
local creditBusy: { [Player]: boolean } = {}
local pushTries: { [Player]: number } = {}
local pollBusy: { [Player]: boolean } = {}
local pollScheduled: { [Player]: boolean } = {}
-- M6 N6: the inviter's credits waiting in their inbox, as last read (peek / take); nil = not read yet this session. The Invite card shows it.
local inboxPending: { [Player]: number } = {}
local stateQueued: { [Player]: boolean } = {}
local stateDay: { [Player]: number } = {}

local rewardsClaim: any = nil
local function claimToken(): any
	rewardsClaim = rewardsClaim or Session.claim("Rewards")
	return rewardsClaim
end

local function isReal(player: any): boolean
	return typeof(player) == "Instance" and player:IsA("Player") and player.Parent == Players
end

local function fire(name: string, player: Player, payload: any)
	if isReal(player) then
		Net.fire("Rewards", name, player, payload)
	end
end

local function result(player: Player, action: string, ok: boolean, extra: { [string]: any }?)
	local r: { [string]: any } = { action = action, ok = ok }
	if extra then
		for k, v in pairs(extra) do
			r[k] = v
		end
	end
	Rewards._test.last[player] = r
	fire("Result", player, r)
	return r
end

local function notifyGranted(player: Player, action: string, info: any)
	for _, fn in ipairs(granted) do
		task.spawn(fn, player, action, info)
	end
end

-- A profile whose writes reach the store (or any profile in Studio, where checks run on temp/stand-in profiles).
local function savingOk(player: Player): boolean
	local st = Session.state(player)
	return st == "live" or (isStudio and st == "temp")
end

-- ---------------------------------------------------------------- state and quote
function Rewards.state(player: Player): any?
	local p = Session.get(player)
	if not p then
		return nil
	end
	local R = Config.Rewards
	local day = Rewards.today()
	local now = os.time()
	local inc = Rewards.incomePerSecond(player)
	local d = p.daily
	local inv = p.invites
	local rot = if Rewards.rotationOn() then Rewards.day7Of(p, Rewards.highestZone(p)) else nil
	return {
		daily = {
			index = d.nextIndex,
			claimable = Rewards.enabled("daily") and Rewards.claimable(p, day),
			lastDay = d.lastDay,
			weeks = d.weeks,
			nextDayAt = Rewards.nextDayAt(now),
			enabled = Rewards.enabled("daily"),
		},
		group = {
			rewarded = p.groupRewarded == true,
			cash = Rewards.cashFor(inc, R.GROUP.minutes, R.GROUP.min),
			boost = R.GROUP.boost,
			seconds = R.GROUP.seconds,
			enabled = Rewards.enabled("group"),
			-- REL-RWD-2: what the "!" badge reads: the card is on, not yet taken, and the tutorial is over (display only; claimGroup decides)
			claimable = Rewards.enabled("group") and p.groupRewarded ~= true and p.tutorialDone == true,
		},
		invite = {
			total = inv.total,
			today = if inv.day == day then inv.today else 0,
			cap = R.INVITE.DAILY_CAP,
			cash = Rewards.cashFor(inc, R.INVITE.INVITER_MINUTES, R.INVITE.INVITER_MIN),
			boost = R.INVITE.INVITER_BOOST,
			seconds = R.INVITE.INVITER_SECONDS,
			welcome = p.referredBy ~= 0 and p.referralWelcomed ~= true,
			enabled = Rewards.enabled("invite"),
			-- REL-RWD-2: a gift waiting, only once the tutorial is over and the card is on (the badge reads this)
			claimable = Rewards.enabled("invite") and p.referredBy ~= 0 and p.referralWelcomed ~= true and p.tutorialDone == true,
			-- M6 N6 (the manager: "verify it actually gives cash"): the card says what each side gets and what is on the way
			friendCash = R.INVITE.INVITEE_CASH, -- the invited friend's gift (at the end of their tutorial)
			friendBoost = R.INVITE.INVITEE_BOOST,
			friendSeconds = R.INVITE.INVITEE_SECONDS,
			pending = inboxPending[player] or 0, -- this player's credits waiting in the inbox (last read)
			welcomed = p.referredBy ~= 0 and p.referralWelcomed == true, -- this player was invited and got the gift
		},
		nowUnix = now,
		-- M7 (DAY7_ROTATION only; absent while off): next week's special (nil = COMING SOON) and whether the player owns it (else "???")
		nextSpecial = if rot then rot.nextSpecial else nil,
		-- W2 merge: false (not nil) with no next special, so Ui/Rewards (which draws the card only while nextOwned ~= nil) says COMING SOON
		nextOwned = if rot then (rot.nextSpecial ~= nil and rot.nextOwned == true) else nil,
	}
end

function Rewards.sendState(player: Player)
	local s = Rewards.state(player)
	if not s then
		return
	end
	local day = Rewards.today()
	stateDay[player] = day
	-- D 4.2: opens by itself once a UTC day (the client waits 5 s on the plot with the prompt guard clear); never while
	-- the tutorial runs (claimable is false until tutorialDone; holdsBack covers a tutorial that is replayed)
	local T = sys("Tutorial")
	local held = T ~= nil and type(T.holdsBack) == "function" and T.holdsBack(player, "dailyPopup") == true
	if s.daily.claimable and not held and autoOpened[player] ~= day then
		autoOpened[player] = day
		s.autoOpen = true
	end
	Rewards._test.lastState[player] = s
	fire("State", player, s)
end

-- Re-sends State at most once per STATE_DEBOUNCE_S (income moves with every placed boss).
local function queueState(player: Player)
	if stateQueued[player] then
		return
	end
	stateQueued[player] = true
	task.delay(Config.Rewards.STATE_DEBOUNCE_S, function()
		stateQueued[player] = nil
		if isReal(player) then
			Rewards.sendState(player)
		end
	end)
end

function Rewards.quote(player: Player): Quote?
	local p = Session.get(player)
	if not p then
		return nil
	end
	local now = os.time()
	local day = Rewards.today()
	local q: Quote = {
		quoteKey = HttpService:GenerateGUID(false),
		expiresAt = now + Config.Rewards.QUOTE_S,
		day = day,
		index = p.daily.nextIndex,
		claimable = Rewards.enabled("daily") and Rewards.claimable(p, day),
		cards = Rewards.cards(p, Rewards.incomePerSecond(player), Rewards.highestZone(p)),
		nextDayAt = Rewards.nextDayAt(now),
		nowUnix = now,
	}
	quotes[player] = q
	fire("Quote", player, q)
	return q
end

-- ---------------------------------------------------------------- daily claim
-- Fight, carry or the tutorial: no claim now ('state').
local function busyState(player: Player): boolean
	local F, C, T = sys("Fight"), sys("Carry"), sys("Tutorial")
	if F and type(F.get) == "function" and F.get(player) ~= nil then
		return true
	end
	if C and type(C.get) == "function" and C.get(player) ~= nil then
		return true
	end
	if T and type(T.isActive) == "function" and T.isActive(player) == true then
		return true
	end
	return false
end

local function claimDaily(player: Player, payload: any): any
	local okShape = Rewards.VALIDATE.Claim(payload)
	if not okShape then
		return result(player, "daily", false, { reason = "bad" })
	end
	local p = Session.get(player)
	if not p or not Rewards.enabled("daily") or claimBusy[player] then
		return result(player, "daily", false, { reason = "state" })
	end
	local day = Rewards.today()
	local q = quotes[player]
	if not q or q.quoteKey ~= payload.quoteKey or os.time() > q.expiresAt or q.day ~= day or q.index ~= p.daily.nextIndex then
		local r = result(player, "daily", false, { reason = "stale" })
		Rewards.quote(player)
		return r
	end
	if p.tutorialDone ~= true then
		return result(player, "daily", false, { reason = "state" })
	end
	if not Rewards.claimable(p, day) then
		return result(player, "daily", false, { reason = "claimed" })
	end
	if busyState(player) then
		return result(player, "daily", false, { reason = "state" })
	end
	local index = q.index
	local card = q.cards[index]
	local row = Config.Rewards.DAILY[index]
	if type(card) ~= "table" or type(row) ~= "table" then
		return result(player, "daily", false, { reason = "stale" })
	end
	-- M7 (DAY7_ROTATION): the day-7 card must still be what the profile earns NOW (a sale, a star elsewhere or a week change since the
	-- quote): else 'stale' and a new quote, nothing granted. The same rule runs again on the copy inside the write below.
	local rotation = row.kind == "special" and Rewards.rotationOn()
	local d7: Day7? = nil
	if rotation then
		d7 = Rewards.day7Of(p, Rewards.highestZone(p))
		local want = d7 :: Day7
		if card.give ~= want.give or card.creatureId ~= want.creatureId or card.special ~= want.special or card.stars ~= want.stars then
			local r = result(player, "daily", false, { reason = "stale" })
			Rewards.quote(player)
			return r
		end
	-- M6-D7-1: a special card grants exactly Ids.SPECIAL (the server's own quote; refused if it ever says anything else)
	elseif card.kind == "special" and (row.kind ~= "special" or card.creatureId ~= Ids.SPECIAL) then
		return result(player, "daily", false, { reason = "stale" })
	end
	claimBusy[player] = true
	local uid: string? = nil
	if rotation then
		if (d7 :: Day7).give ~= "star" then
			uid = Session.newUid(player)
			if not uid then
				claimBusy[player] = nil
				return result(player, "daily", false, { reason = "save" })
			end
		end
	elseif card.kind == "boss" or card.kind == "special" then
		uid = Session.newUid(player)
		if not uid then
			claimBusy[player] = nil
			return result(player, "daily", false, { reason = "save" })
		end
	end
	local firstEver = p.daily.lastDay == 0 and p.daily.weeks == 0
	local weeksBefore = p.daily.weeks
	local raced = false
	local moved = false -- M7: the day-7 outcome on the copy differs from the quote ('stale', nothing written)
	local hz = Rewards.highestZone(p)
	local mult, capS = 1, nil
	if rotation and (d7 :: Day7).give == "star" then
		mult, capS = Income.mult(player, p), Income.capSeconds(player)
	end
	local ok = Session.mutate(player, function(x: any)
		local d = x.daily
		-- the once-rules again on the copy being written (the stored view has the last word)
		if d.nextIndex ~= index or day <= d.lastDay then
			raced = true
			return
		end
		local cd: Day7? = nil
		if rotation then
			cd = Rewards.day7Of(x, hz)
			local c = cd :: Day7
			local q7 = d7 :: Day7
			if c.give ~= q7.give or c.creatureId ~= q7.creatureId or c.special ~= q7.special or c.stars ~= q7.stars then
				moved = true
				return
			end
		end
		d.lastDay = day
		if index >= #Config.Rewards.DAILY then
			d.nextIndex = 1
			d.weeks += 1
		else
			d.nextIndex = index + 1
		end
		if typeof(card.cash) == "number" and card.cash > 0 then
			Session.ops.addCash(x, card.cash, false)
		end
		if cd then
			local c = cd :: Day7
			x.specials = if type(x.specials) == "table" then x.specials else {}
			if c.give == "star" then
				-- settle the special's pads at the OLD rate first: the star raises its income from now on, never for time already past
				local Z = sys("Zones")
				local now = if Z then Z.now() else os.time()
				for _, b in ipairs(x.bosses) do
					if b.creatureId == c.special then
						Income.settleOp(x, b, now, mult, capS)
					end
				end
				local sp = x.specials[c.special]
				if type(sp) ~= "table" then
					sp = { got = os.time(), stars = 0 }
					x.specials[c.special] = sp
				end
				sp.stars = c.stars
			else
				if c.give == "new" and x.specials[c.special] == nil then
					x.specials[c.special] = { got = os.time(), stars = 0 }
				end
				table.insert(x.crate, { uid = uid, creatureId = c.creatureId, level = c.level })
			end
		elseif uid then
			table.insert(x.crate, { uid = uid, creatureId = card.creatureId, level = row.level or 1 })
		end
	end, claimToken())
	if raced then
		claimBusy[player] = nil
		return result(player, "daily", false, { reason = "claimed" })
	end
	if moved then
		claimBusy[player] = nil
		local r = result(player, "daily", false, { reason = "stale" })
		Rewards.quote(player)
		return r
	end
	if not ok then
		claimBusy[player] = nil
		return result(player, "daily", false, { reason = "save" })
	end
	quotes[player] = nil
	if card.kind == "boost" then
		if not Boosts.addTimed(player, card.boost, card.seconds) then
			warn(("[HFB] Rewards: daily day %d boost %s not added for %d"):format(index, tostring(card.boost), player.UserId))
		end
	end
	claimBusy[player] = nil
	local r = result(player, "daily", true, {
		index = index,
		cash = card.cash,
		boost = card.boost,
		seconds = card.seconds,
		uid = uid,
		creatureId = card.creatureId,
		-- M7 (DAY7_ROTATION, day 7 only): this week's special, what it gave, its stars now
		special = if rotation then card.special else nil,
		give = if rotation then card.give else nil,
		stars = if rotation then card.stars else nil,
	})
	if uid and isReal(player) then
		Net.fire("Profile", "Notice", player, { kind = "crateDelivered" })
	end
	local after = Session.get(player)
	if typeof(card.cash) == "number" and card.cash > 0 and after then
		Analytics.economy(player, "daily_d" .. index, card.cash, after.cash)
	end
	Analytics.funnel(player, "Rewards", ("%d-%d"):format(player.UserId, day), "DailyClaimed")
	Analytics.custom(player, "DailyClaimed", index, { weeksBucket = weeksBucket(weeksBefore), give = if rotation then card.give else nil }) -- W2 merge: give on the rotation's day 7
	if firstEver then
		-- M5 G2 (M5-T-1 P2): through Funnel (once flag, enrolled players only), not straight to Analytics
		local F = sys("Funnel")
		if F then
			F.mark(player, "FirstDailyClaimed")
		end
	end
	notifyGranted(player, "daily", r)
	Rewards.sendState(player)
	Rewards.quote(player)
	return r
end

-- ---------------------------------------------------------------- group claim
Rewards._isInGroup = function(player: Player, groupId: number): (boolean, boolean)
	local hook = TestHooks.get("GroupMember")
	if typeof(hook) == "boolean" then
		return true, hook
	end
	local ok, res = pcall(function()
		return (player :: any):IsInGroupAsync(groupId)
	end)
	if not ok then
		print(("[HFB][rewards] IsInGroupAsync failed for %d: %s"):format(player.UserId, tostring(res)))
		return false, false
	end
	if res == true then
		return true, true
	end
	-- REL-RWD-5 (the manager's live test, 2026-12-01: joined through the prompt, then CLAIM said "still updating"): the server's
	-- IsInGroupAsync answer is cached per player for the session (vault/roblox-docs/social-rewards-policy.md: a "no" may stick), so a
	-- player who joins in this session could never claim without rejoining. On a "no", ask the group list once: a web call that is not
	-- cached. Only here, at the player's own claim (CLAIM_GAP_S apart), so it cannot be spammed. A failure of it stays a "no" (TRY AGAIN).
	local ok2, groups = pcall(function()
		return game:GetService("GroupService"):GetGroupsAsync(player.UserId)
	end)
	if ok2 and type(groups) == "table" then
		for _, g in ipairs(groups) do
			if type(g) == "table" and g.Id == groupId then
				return true, true
			end
		end
	elseif not ok2 then
		print(("[HFB][rewards] GetGroupsAsync failed for %d: %s"):format(player.UserId, tostring(groups)))
	end
	return true, false
end

local function claimGroup(player: Player, payload: any): any
	if not Rewards.VALIDATE.GroupClaim(payload) then
		return result(player, "group", false, { reason = "bad" })
	end
	local p = Session.get(player)
	if not p or not Rewards.enabled("group") then
		return result(player, "group", false, { reason = "state" })
	end
	if p.groupRewarded == true then
		return result(player, "group", false, { reason = "once" })
	end
	local now = os.clock()
	local last = groupLast[player]
	local gap = Config.Rewards.GROUP.CLAIM_GAP_S
	if groupBusy[player] or (last ~= nil and now - last < gap) then
		return result(player, "group", false, { reason = "wait", seconds = if last then math.max(1, math.ceil(gap - (now - last))) else gap })
	end
	groupLast[player] = now
	groupBusy[player] = true
	local okCall, member = Rewards._isInGroup(player, Config.GroupId) -- yields (a web call)
	groupBusy[player] = nil
	if not isReal(player) then
		return nil
	end
	p = Session.get(player)
	if not p then
		return result(player, "group", false, { reason = "state" })
	end
	if not okCall then
		return result(player, "group", false, { reason = "error" })
	end
	if member ~= true then
		return result(player, "group", false, { reason = "notMember" })
	end
	local G = Config.Rewards.GROUP
	local cash = Rewards.cashFor(Rewards.incomePerSecond(player), G.minutes, G.min) -- the income at the claim
	local already = false
	local ok = Session.mutate(player, function(x: any)
		if x.groupRewarded == true then
			already = true
			return
		end
		x.groupRewarded = true
		Session.ops.addCash(x, cash, false)
	end, claimToken())
	if already then
		return result(player, "group", false, { reason = "once" })
	end
	if not ok then
		return result(player, "group", false, { reason = "save" })
	end
	if not Boosts.addTimed(player, G.boost, G.seconds) then
		warn(("[HFB] Rewards: group boost not added for %d"):format(player.UserId))
	end
	local r = result(player, "group", true, { cash = cash, boost = G.boost, seconds = G.seconds })
	local after = Session.get(player)
	if after then
		Analytics.economy(player, "group_reward", cash, after.cash)
	end
	Analytics.funnel(player, "Group", ("%d-group"):format(player.UserId), "Rewarded")
	notifyGranted(player, "group", r)
	Rewards.sendState(player)
	return r
end

-- ---------------------------------------------------------------- prompt reports (analytics only, never grants)
local function reportBudget(player: Player): boolean
	local n = (reportCount[player] or 0) + 1
	reportCount[player] = n
	return n <= Config.Rewards.INVITE.REPORTS_PER_SESSION
end

local function groupReport(player: Player, payload: any): boolean
	if not Rewards.VALIDATE.GroupPromptReport(payload) or not reportBudget(player) then
		return false
	end
	local seen = reportsSeen[player] or {}
	reportsSeen[player] = seen
	local stageKey = "group:" .. payload.stage
	if seen[stageKey] then
		return false
	end
	local session = ("%d-group"):format(player.UserId)
	if payload.stage == "cardShown" then
		seen[stageKey] = true
		Analytics.funnel(player, "Group", session, "CardShown")
	elseif payload.stage == "promptShown" then
		seen[stageKey] = true
		Analytics.funnel(player, "Group", session, "PromptShown")
	elseif payload.status == "Joined" or payload.status == "AlreadyMember" then
		seen[stageKey] = true
		Analytics.funnel(player, "Group", session, "Joined")
	end
	return true
end

local function inviteReport(player: Player, payload: any): boolean
	if not Rewards.VALIDATE.InviteReport(payload) or not reportBudget(player) then
		return false
	end
	if payload.stage == "pressed" then
		local s = { id = HttpService:GenerateGUID(false), shown = false }
		inviteSession[player] = s
		Analytics.funnel(player, "Invite", s.id, "Pressed")
	elseif payload.stage == "promptShown" then
		local s = inviteSession[player]
		if s and not s.shown then
			s.shown = true
			Analytics.funnel(player, "Invite", s.id, "PromptShown")
		end
	end
	return true
end

-- ---------------------------------------------------------------- invite: the invitee's side
-- A brand-new player: never left this game before (leftAt is written at every leave) and never referred.
local function brandNew(p: any): boolean
	return type(p) == "table" and (tonumber(p.leftAt) or 0) <= 0 and (tonumber(p.referredBy) or 0) == 0
end

Rewards._joinData = function(player: Player): any?
	local ok, jd = pcall(function()
		return (player :: any):GetJoinData()
	end)
	return if ok and type(jd) == "table" then jd else nil
end

local function readReferrer(player: Player): number?
	local raw: any = nil
	local hook = TestHooks.get("ReferredBy")
	if hook ~= nil then
		raw = hook
	else
		local jd = Rewards._joinData(player)
		raw = jd and jd.ReferredByPlayerId
	end
	return Rewards.validReferrer(raw, (player :: any).UserId)
end

local creditCheck: (Player) -> () -- forward

-- The welcome gift: $500 + power2x 15 min, once, when the tutorial is done (finished or skipped).
local function welcome(player: Player)
	local p = Session.get(player)
	if not p or p.referredBy == 0 or p.referralWelcomed == true or p.tutorialDone ~= true or not Rewards.enabled("invite") then
		return
	end
	local I = Config.Rewards.INVITE
	local done = false
	local ok = Session.mutate(player, function(x: any)
		if x.referralWelcomed == true or x.referredBy == 0 then
			done = true
			return
		end
		x.referralWelcomed = true
		Session.ops.addCash(x, I.INVITEE_CASH, false)
	end, claimToken())
	if done or not ok then
		return
	end
	if not Boosts.addTimed(player, I.INVITEE_BOOST, I.INVITEE_SECONDS) then
		warn(("[HFB] Rewards: welcome boost not added for %d"):format(player.UserId))
	end
	local after = Session.get(player)
	local r = result(player, "inviteWelcome", true, { cash = I.INVITEE_CASH, boost = I.INVITEE_BOOST, seconds = I.INVITEE_SECONDS, friendUserId = after and after.referredBy or nil })
	if after then
		Analytics.economy(player, "invite_welcome", I.INVITEE_CASH, after.cash)
	end
	notifyGranted(player, "inviteWelcome", r)
	queueState(player)
end

-- First ever join: read the referrer (retries) into referredBy. Never yields the caller (spawns).
function Rewards._firstJoin(player: Player)
	local p = Session.get(player)
	if not p or not Rewards.enabled("invite") or not brandNew(p) then
		return
	end
	firstSession[player] = true
	if not savingOk(player) then
		return
	end
	task.spawn(function()
		local I = Config.Rewards.INVITE
		for i = 1, I.JOINDATA_TRIES do
			if not isReal(player) or Session.get(player) ~= p then
				return
			end
			local id = readReferrer(player)
			if id then
				local ok = Session.mutate(player, function(x: any)
					if x.referredBy == 0 and (tonumber(x.leftAt) or 0) <= 0 then
						x.referredBy = id
					end
				end, claimToken())
				if ok then
					print(("[HFB][rewards] %d was invited by %d"):format(player.UserId, id))
					welcome(player)
					creditCheck(player)
					queueState(player)
				end
				return
			end
			if i < I.JOINDATA_TRIES then
				task.wait(I.JOINDATA_GAP_S)
			end
		end
	end)
end

-- FirstBossPlaced reached (in the first session): write the credit to the inviter's inbox, then referralDone.
creditCheck = function(player: Player)
	local p = Session.get(player)
	if not p or p.referredBy == 0 or p.referralDone == true or creditBusy[player] or not Rewards.enabled("invite") then
		return
	end
	if type(p.flags) ~= "table" or p.flags.FirstBossPlaced ~= true then
		return
	end
	if Config.Rewards.INVITE.FIRST_SESSION_ONLY and firstSession[player] ~= true then
		return
	end
	if not savingOk(player) then
		return
	end
	creditBusy[player] = true
	local inviterId = p.referredBy
	local status = Referrals.push(inviterId, (player :: any).UserId, os.time()) -- yields
	creditBusy[player] = nil
	if status == "added" or status == "dup" or status == "full" then
		-- dup: an earlier write landed (this save rolled back); full: 50 credits wait already, this one is dropped
		Session.mutate(player, function(x: any)
			x.referralDone = true
		end, claimToken())
		print(("[HFB][rewards] referral credit for inviter %d from %d: %s"):format(inviterId, player.UserId, status))
		if isReal(player) then
			task.spawn(Session.save, player, "referral")
		end
		local inviter = Players:GetPlayerByUserId(inviterId)
		if status == "added" and inviter and Session.get(inviter) then
			task.spawn(Rewards.pollInbox, inviter, "sameServer")
		end
	else
		local n = (pushTries[player] or 0) + 1
		pushTries[player] = n
		if n < Config.Rewards.INVITE.PUSH_TRIES then
			task.delay(Config.Rewards.INVITE.PUSH_RETRY_S, function()
				if isReal(player) then
					creditCheck(player)
				end
			end)
		else
			print(("[HFB][rewards] referral credit for %d not written after %d tries"):format(inviterId, n))
		end
	end
end

-- ---------------------------------------------------------------- invite: the inviter's side
local function schedulePoll(player: Player, after: number)
	if pollScheduled[player] then
		return
	end
	pollScheduled[player] = true
	task.delay(after, function()
		pollScheduled[player] = nil
		if isReal(player) then
			Rewards.pollInbox(player, "inbox")
		end
	end)
end

-- M6-SEC L2 (TEAM CALL M6-SEC-4): after each yield of a poll, a player who left meanwhile (their PlayerRemoving cleanup has run)
-- gets no entry written back: the poll drops what it holds (inboxPending, pollBusy are strong keys) and grants nothing. The leave
-- test is Rewards._test.gone (player.Parent ~= Players; checks/Rewards c swaps it to simulate a leave mid-yield).
local function pollGone(player: Player): boolean
	if Rewards._test.gone(player) then
		inboxPending[player] = nil
		pollBusy[player] = nil
		return true
	end
	return false
end

-- Takes at most one credit from the player's inbox and grants it (cap and gap applied). Returns credits granted (0/1).
function Rewards.pollInbox(player: Player, where: string?): number
	local p = Session.get(player)
	if not p or pollBusy[player] or not Rewards.enabled("invite") or not savingOk(player) then
		return 0
	end
	local I = Config.Rewards.INVITE
	local day = Rewards.today()
	local inv = p.invites
	local todayN = if inv.day == day then inv.today else 0
	if todayN >= I.DAILY_CAP then
		return 0 -- they wait in the inbox for the next UTC day
	end
	local now = os.time()
	local waitS = (tonumber(inv.lastAt) or 0) + I.GAP_S - now
	if waitS > 0 then
		schedulePoll(player, waitS + 0.5)
		return 0
	end
	local uid = (player :: any).UserId
	pollBusy[player] = true
	local okPeek, count = Referrals.peek(uid) -- yields
	if pollGone(player) then
		return 0 -- M6-SEC L2: left during the peek; nothing was taken
	end
	if okPeek and inboxPending[player] ~= count then
		inboxPending[player] = count -- M6 N6: shown on the Invite card
		queueState(player)
	end
	if not okPeek or count <= 0 then
		pollBusy[player] = nil
		return 0
	end
	local okTake, taken, remaining = Referrals.take(uid, 1) -- yields
	if not okTake or #taken == 0 then
		pollBusy[player] = nil
		pollGone(player) -- M6-SEC L2: drops inboxPending too if they left
		return 0
	end
	local e = taken[1]
	if pollGone(player) then
		Referrals.restore(uid, e) -- M6-SEC L2: left during the take: the credit goes back for their next join (yields)
		return 0
	end
	inboxPending[player] = remaining
	local cash = Rewards.cashFor(Rewards.incomePerSecond(player), I.INVITER_MINUTES, I.INVITER_MIN)
	local refused = false
	local ok = Session.get(player) ~= nil and Session.mutate(player, function(x: any)
		local iv = x.invites
		if iv.day ~= day then
			iv.day = day
			iv.today = 0
		end
		if iv.today >= I.DAILY_CAP or now - iv.lastAt < I.GAP_S then
			refused = true
			return
		end
		iv.today += 1
		iv.total += 1
		iv.lastAt = now
		Session.ops.addCash(x, cash, false)
	end, claimToken())
	if refused or not ok then
		Referrals.restore(uid, e) -- not granted: the credit goes back (yields)
		if pollGone(player) then
			return 0 -- M6-SEC L2
		end
		inboxPending[player] = (inboxPending[player] or 0) + 1
		pollBusy[player] = nil
		return 0
	end
	if not Boosts.addTimed(player, I.INVITER_BOOST, I.INVITER_SECONDS) then
		warn(("[HFB] Rewards: inviter boost not added for %d"):format(uid))
	end
	pollBusy[player] = nil
	local r = result(player, "inviteCredit", true, { cash = cash, boost = I.INVITER_BOOST, seconds = I.INVITER_SECONDS, friendUserId = e.invitee })
	local after = Session.get(player)
	if after then
		Analytics.economy(player, "invite_inviter", cash, after.cash)
	end
	Analytics.custom(player, "ReferralCredited", 1, { where = if where == "sameServer" then "sameServer" else "inbox" })
	print(("[HFB][rewards] inviter %d credited for %d (+%d)"):format(uid, e.invitee, cash))
	notifyGranted(player, "inviteCredit", r)
	queueState(player)
	if remaining > 0 and todayN + 1 < I.DAILY_CAP then
		schedulePoll(player, I.GAP_S + 0.5)
	end
	return 1
end

-- ---------------------------------------------------------------- the daily reset hook (Studio)
local function dailyReset(player: Player): boolean
	local ok = Session.mutate(player, function(x: any)
		x.daily = { lastDay = 0, nextIndex = 1, weeks = 0 }
	end, claimToken())
	quotes[player] = nil
	autoOpened[player] = nil
	if ok then
		Rewards.sendState(player)
		Rewards.quote(player)
	end
	return ok
end

-- ---------------------------------------------------------------- test seam (checks call the handlers directly)
Rewards._test = {
	last = {} :: { [Player]: any },
	lastState = {} :: { [Player]: any },
	claimDaily = claimDaily,
	claimGroup = claimGroup,
	groupReport = groupReport,
	inviteReport = inviteReport,
	creditCheck = function(player: Player)
		creditCheck(player)
	end,
	welcome = welcome,
	dailyReset = dailyReset,
	quotes = quotes,
	groupLast = groupLast,
	firstSession = firstSession,
	pushTries = pushTries,
	autoOpened = autoOpened,
	reportsSeen = reportsSeen, -- M5 G2: the check clears the real client's own cardShown first
	reportCount = reportCount,
	inviteSession = inviteSession,
	-- M6-SEC L2: the poll's per-player state, and its leave test (a check swaps it; restored by the check)
	inboxPending = inboxPending,
	pollBusy = pollBusy,
	gone = function(player: Player): boolean
		return player.Parent ~= Players
	end,
}

-- ---------------------------------------------------------------- start
local started = false
function Rewards.start()
	if started then
		return
	end
	started = true
	Net.onServerEvent("Rewards", "Quote", function(player, payload)
		if not Rewards.VALIDATE.Quote(payload) then
			return
		end
		local q = Rewards.quote(player)
		if q and openedToday[player] ~= q.day then
			openedToday[player] = q.day
			Analytics.funnel(player, "Rewards", ("%d-%d"):format(player.UserId, q.day), "Opened")
		end
	end)
	Net.onServerEvent("Rewards", "Claim", function(player, payload)
		claimDaily(player, payload)
	end)
	Net.onServerEvent("Rewards", "GroupClaim", function(player, payload)
		claimGroup(player, payload)
	end)
	Net.onServerEvent("Rewards", "GroupPromptReport", function(player, payload)
		groupReport(player, payload)
	end)
	Net.onServerEvent("Rewards", "InviteReport", function(player, payload)
		inviteReport(player, payload)
	end)

	Session.onJoin(function(player: Player)
		if typeof(player) ~= "Instance" then
			return
		end
		firstSession[player] = nil
		pushTries[player] = nil
		Rewards._firstJoin(player)
		Rewards.sendState(player)
		Rewards.quote(player)
		task.delay(Config.Rewards.INVITE.JOIN_POLL_DELAY_S, function()
			if isReal(player) then
				Rewards.pollInbox(player, "inbox")
			end
		end)
	end)

	local WATCH = { daily = true, groupRewarded = true, invites = true, referredBy = true, referralWelcomed = true, bosses = true, rebirths = true, upgrades = true, zonesBeaten = true }
	Session.onChanged(function(player: Player, key: string, value: any)
		if typeof(player) ~= "Instance" or player.Parent ~= Players then
			return
		end
		if key == "tutorialDone" then
			if value == true then
				task.spawn(welcome, player)
			end
			queueState(player)
		elseif key == "flags" then
			if type(value) == "table" and value.FirstBossPlaced == true then
				local p = Session.get(player)
				if p and p.referredBy ~= 0 and p.referralDone ~= true then
					task.spawn(creditCheck, player)
				end
			end
		elseif WATCH[key] then
			queueState(player)
		elseif (key == "crate" or key == "specials") and Rewards.rotationOn() then
			queueState(player) -- M7: next week's special owned or not (the NEXT WEEK card)
		end
	end)
	Boosts.onChanged(function(player: Player)
		if isReal(player) then
			queueState(player)
		end
	end)

	-- the inbox poll and the UTC day watch
	task.spawn(function()
		local lastPoll = os.clock()
		while true do
			task.wait(Config.Rewards.STATE_TICK_S)
			local day = Rewards.today()
			local poll = os.clock() - lastPoll >= Config.Rewards.INVITE.INBOX_POLL_S
			if poll then
				lastPoll = os.clock()
			end
			for _, player in ipairs(Players:GetPlayers()) do
				if Session.get(player) then
					if stateDay[player] ~= nil and stateDay[player] ~= day then
						Rewards.sendState(player)
					end
					if poll then
						task.spawn(Rewards.pollInbox, player, "inbox")
					end
				end
			end
		end
	end)

	if isStudio then
		TestHooks.onSet("DailyReset", function(v)
			if v ~= true then
				return
			end
			for _, player in ipairs(Players:GetPlayers()) do
				if Session.get(player) then
					dailyReset(player)
				end
			end
		end)
		-- HFB_DailyDay moves "today": the screen and the "!" follow at once (M7: HFB_Day7Week moves the rotation's week the same way)
		local function refresh()
			for _, player in ipairs(Players:GetPlayers()) do
				if Session.get(player) then
					quotes[player] = nil
					Rewards.sendState(player)
				end
			end
		end
		workspace:GetAttributeChangedSignal("HFB_Day7Week"):Connect(refresh)
		workspace:GetAttributeChangedSignal("HFB_DailyDay"):Connect(function()
			for _, player in ipairs(Players:GetPlayers()) do
				if Session.get(player) then
					quotes[player] = nil
					Rewards.sendState(player)
				end
			end
		end)
	end

	Players.PlayerRemoving:Connect(function(player)
		quotes[player] = nil
		claimBusy[player] = nil
		groupLast[player] = nil
		groupBusy[player] = nil
		reportsSeen[player] = nil
		reportCount[player] = nil
		inviteSession[player] = nil
		openedToday[player] = nil
		autoOpened[player] = nil
		firstSession[player] = nil
		creditBusy[player] = nil
		pushTries[player] = nil
		pollBusy[player] = nil
		pollScheduled[player] = nil
		inboxPending[player] = nil
		stateQueued[player] = nil
		stateDay[player] = nil
		Rewards._test.last[player] = nil
		Rewards._test.lastState[player] = nil
	end)
end

return Rewards
