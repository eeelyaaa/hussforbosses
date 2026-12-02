--!strict
-- Systems/Offers: the two point-of-need pet tiles, M7 (scripter C, W2, 2026-12-02). Spec requirements/roadmap/m7-spec.md 7.2; numbers
-- requirements/m7-numbers.md 1.6 (all OK); contract requirements/m7-contract.md sections 0, 1, 4, 8. Evidence
-- team/verification/m7-goals-underdog-prompts.md.
--
-- Runs only while the flag PET_PROMPTS is on (Config.Features; off on Live until its release). Off: no tile, nothing written to
-- profile.offers, no `offer` field anywhere, Shop.OfferSeen's and Shop.Buy's `offer` ignored.
-- Nothing new is sold. The server decides whether a tile may show and records it; the client only draws it. A tile never opens Roblox's
-- prompt: it opens the pet's card, and only BUY there prompts (the existing Shop.Buy path, checked as before).
--
-- THE TWO TILES (Config.PetPrompts.KEYS; the pet of each key is Config.Pets.OFFER, its pass Config.Pets.PASS):
--   fightLost      Fight.decorate on a LOSS with no reason (out of hearts: not the clock, a run, a death or a leave), the boss under
--                  BOSS_HEALTH_UNDER of its health, the band in BANDS: one such loss counted; at the MIN_LOSSES-th of this session (and
--                  later ones) the loss's Fight.State gains offer = 'fightLost' when every cap below allows.
--   offlineCapped  Systems/Offline calls Offers.offlineCapped(player, cappedS) once it has worked out the away summary: with the pads
--                  full for at least OVER_CAP_S, Offline.Summary gains offer = 'offlineCapped'.
-- CAPS (Offers.canShow, in this order; the first that fails is the reason, nothing is shown): flag off ('off'), unknown key ('bad'), no
-- live profile ('profile'), a first session ('firstSession': the profile had never left, leftAt 0), the tutorial not done ('tutorial'),
-- the pass id a stand-in ('standIn'), its price not loaded ('price'), the pass answers not in ('passes'), the pet owned ('owned'), a
-- fight / a carry / an open Robux prompt / another tile still open ('busy'), then the TIME caps: a tile already this session
-- ('session', PER_SESSION), the first MIN_SESSION_S of the session ('early'; not for an ATJOIN key, TEAM CALL M7-W2C-1), a tile already
-- this UTC day ('day', PER_UTC_DAY), this key within SAME_TILE_DAYS ('sameTile'). The Studio hook OfferForce = '<key>' lifts only the
-- time caps for that key (never owned, price, stand-in, first session, tutorial or busy).
-- SHOWN: ONE Session.mutate under claim Offers writes offers[key] = today (UTC day, Config.Rewards.DAY_S; the DailyDay hook moves it as
-- it moves the daily rewards). A failed write shows nothing. Then the tile is PENDING for OPEN_WINDOW_S.
-- REPORTS from the client (validated against the pending tile; never change a price or an eligibility):
--   Shop.OfferSeen { key = <the pet's pass key>, offer = <tile key> }: "the tile was opened", once per tile. Listened to on the remote
--     itself (Systems/StarterPack owns the Net handler of Shop.OfferSeen; its own rate key), own rate 2 / s.
--   Shop.Buy { key, offer }: Systems/Shop hands the offer here (Shop.onOfferBuy) when the prompt opened; a confirmed purchase of that pass
--     (Passes.onPurchased) is then "bought".
-- Analytics: OfferShown (value 1; offer, result = shown | opened | bought), once each per tile.
-- THIRD KIND, "YOU COULD HAVE HAD" (the manager, 2026-12-02): Offers.askCouldHave / canShowCouldHave, answered on Shop.CouldHave; its own caps
-- (Config.PetPrompts.COULD_HAVE), session memory only, see the section above Offers.decorateForTest. Analytics OfferShown offer 'couldHave'.
-- Test hooks (Studio; read only when listed in TestHooks.HOOKS, scripter D adds them in W2): OfferForce (config, string: fightLost |
-- offlineCapped | none), OfferReset (state, boolean: clears profile.offers and this session's counters). Checks may call
-- Offers.forceForTest / Offers.resetForTest / Offers.setJoinAtForTest instead.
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
local Passes = require(script.Parent.Passes)
local Analytics = require(script.Parent.Analytics)

local Offers = {}

local PP = Config.PetPrompts

type Pending = { key: string, pass: string, day: number, at: number, opened: boolean, buyKey: string?, bought: boolean, window: number? }
type CH = { n: number, lastAt: number, byPet: { [string]: number } }
type S = { joinAt: number, shown: number, losses: number, pending: Pending?, ch: CH, lastTileAt: number }

local CHP = PP.COULD_HAVE
local function newState(joinAt: number): S
	return { joinAt = joinAt, shown = 0, losses = 0, pending = nil, ch = { n = 0, lastAt = -1e9, byPet = {} }, lastTileAt = -1e9 }
end

local states: { [Player]: S } = {}
local forceOverride: string? = nil

Offers.stats = {
	shown = { fightLost = 0, offlineCapped = 0, couldHave = 0 } :: { [string]: number },
	refused = {} :: { [string]: number }, -- by reason (canShow), plus 'report:<why>' for client reports
	losses = 0,
	opened = 0,
	bought = 0,
	log = {} :: { any },
}
local function logEvent(e: any)
	e.at = os.clock()
	table.insert(Offers.stats.log, e)
	if #Offers.stats.log > 100 then
		table.remove(Offers.stats.log, 1)
	end
end
local function count(why: string)
	Offers.stats.refused[why] = (Offers.stats.refused[why] or 0) + 1
end

function Offers.enabled(): boolean
	return Config.Features.on("PET_PROMPTS")
end

local function stateOf(player: Player): S
	local s = states[player]
	if not s then
		s = newState(os.clock())
		states[player] = s
	end
	return s
end

-- The UTC day the caps count in: Config.Rewards.DAY_S days, moved by the DailyDay hook in Studio (as the daily rewards are).
function Offers.today(): number
	local hook = TestHooks.get("DailyDay")
	if typeof(hook) == "number" and hook == hook and hook >= 0 and hook < 1e9 then
		return math.floor(hook)
	end
	return math.floor(os.time() / Config.Rewards.DAY_S)
end

-- The pass key a tile's pet is sold as ('pass_pet_guard' for fightLost), or nil for an unknown key.
function Offers.passKey(key: string): string?
	local K = PP.KEYS[key]
	if not K then
		return nil
	end
	return Config.Pets.PASS[K.pet]
end

local function forced(): string?
	if forceOverride ~= nil then
		return forceOverride
	end
	if TestHooks.HOOKS.OfferForce ~= nil then
		local v = TestHooks.get("OfferForce")
		if typeof(v) == "string" then
			return v
		end
	end
	return nil
end

-- The open tile, or nil once its window has passed.
local function pendingOf(player: Player): Pending?
	local s = states[player]
	local pd = s and s.pending
	if pd and os.clock() - pd.at > (pd.window or PP.OPEN_WINDOW_S) then
		return nil
	end
	return pd
end
Offers.pending = function(player: Player): any
	local pd = pendingOf(player)
	return pd and table.clone(pd)
end

-- nil = the tile may show now; else the reason (see the header for the order). Never yields, writes nothing.
function Offers.canShow(player: Player, key: string): string?
	if not Offers.enabled() then
		return "off"
	end
	local K = PP.KEYS[key]
	if not K or not table.find(PP.ORDER, key) then
		return "bad"
	end
	local p = Session.get(player) :: any
	if not p then
		return "profile"
	end
	if PP.NOT_FIRST_SESSION and not (typeof(p.leftAt) == "number" and p.leftAt > 0) then
		return "firstSession"
	end
	if PP.NEEDS_TUTORIAL_DONE and p.tutorialDone ~= true then
		return "tutorial"
	end
	local pass = Offers.passKey(key)
	if pass == nil or not Ids.isPass(pass) or Shop.id(pass) <= 0 then
		return "standIn"
	end
	if Shop.cachedPrice(pass) == nil then
		return "price"
	end
	if not Passes.answered(player) then
		return "passes"
	end
	if Passes.owns(player, pass) then
		return "owned"
	end
	if Fight.get(player) ~= nil or Carry.get(player) ~= nil or Shop.promptOpen(player) ~= nil or pendingOf(player) ~= nil then
		return "busy"
	end
	if forced() == key then
		return nil -- OfferForce: the time caps are lifted for this key only
	end
	local s = stateOf(player)
	if s.shown >= PP.PER_SESSION then
		return "session"
	end
	if K.ATJOIN ~= true and os.clock() - s.joinAt < PP.MIN_SESSION_S then
		return "early"
	end
	local today = Offers.today()
	local offers = if type(p.offers) == "table" then p.offers else {}
	local todayN = 0
	for _, day in pairs(offers) do
		if day == today then
			todayN += 1
		end
	end
	if todayN >= PP.PER_UTC_DAY then
		return "day"
	end
	local last = offers[key]
	if typeof(last) == "number" and today - last < PP.SAME_TILE_DAYS then
		return "sameTile"
	end
	return nil
end

local function report(player: Player, key: string, result: string, day: number)
	Analytics.custom(player, "OfferShown", 1, { offer = key, result = result }, ("%s:%d:%s"):format(key, day, result))
end

-- Shows the tile if every cap allows: the write, the pending tile, analytics. Returns true when shown. Never yields.
function Offers.try(player: Player, key: string): boolean
	local why = Offers.canShow(player, key)
	if why then
		count(why)
		logEvent({ userId = player.UserId, key = key, refused = why })
		return false
	end
	local today = Offers.today()
	local ok = Session.mutate(player, function(q: any)
		q.offers = q.offers or {}
		q.offers[key] = today
	end, Session.claim("Offers"))
	if not ok then
		count("write")
		logEvent({ userId = player.UserId, key = key, refused = "write" })
		return false
	end
	local s = stateOf(player)
	s.shown += 1
	s.lastTileAt = os.clock()
	s.pending = { key = key, pass = Offers.passKey(key) :: string, day = today, at = os.clock(), opened = false, buyKey = nil, bought = false }
	Offers.stats.shown[key] = (Offers.stats.shown[key] or 0) + 1
	logEvent({ userId = player.UserId, key = key, shown = true })
	report(player, key, "shown", today)
	return true
end

-- Systems/Offline: the away summary is worked out; cappedS = seconds every pad was full. Returns 'offlineCapped' when the tile shows.
function Offers.offlineCapped(player: Player, cappedS: number?): string?
	if not Offers.enabled() or typeof(cappedS) ~= "number" then
		return nil
	end
	if cappedS < PP.KEYS.offlineCapped.OVER_CAP_S then
		return nil
	end
	return if Offers.try(player, "offlineCapped") then "offlineCapped" else nil
end

-- Does this loss count toward fightLost (pure on the fight table)? Out of hearts, under BOSS_HEALTH_UNDER, band in BANDS.
function Offers.qualifyingLoss(f: any, state: string): boolean
	local K = PP.KEYS.fightLost
	if state ~= "loss" or type(f) ~= "table" or f.endReason ~= nil then
		return false
	end
	if typeof(f.hearts) ~= "number" or f.hearts > 0 then
		return false
	end
	if typeof(f.maxHealth) ~= "number" or f.maxHealth <= 0 or typeof(f.health) ~= "number" then
		return false
	end
	if f.health / f.maxHealth >= K.BOSS_HEALTH_UNDER then
		return false
	end
	return table.find(K.BANDS, f.band) ~= nil
end

-- Fight.decorate listener (before every Fight.State send; no yield).
local function onDecorate(player: Player, f: any, state: string, payload: any)
	if f == nil or state ~= "loss" or not Offers.enabled() then
		return
	end
	if not Offers.qualifyingLoss(f, state) then
		return
	end
	local s = stateOf(player)
	s.losses += 1
	Offers.stats.losses += 1
	if s.losses < PP.KEYS.fightLost.MIN_LOSSES then
		return
	end
	if Offers.try(player, "fightLost") then
		payload.offer = "fightLost"
	end
end

-- A client report about the open tile: offer must be a known key, the server must have offered THAT key to this player within
-- OPEN_WINDOW_S, and passKey must be its pet's pass. Returns the pending tile or nil (and counts why).
local function validReport(player: Player, offer: any, passKey: any, what: string): Pending?
	if not Offers.enabled() then
		count("report:off")
		return nil
	end
	if not (Net.isOneOf(offer, PP.ORDER) or offer == CHP.KEY) or not Net.isShortString(passKey, 40) then
		count("report:bad")
		return nil
	end
	local pd = pendingOf(player)
	if not pd or pd.key ~= offer or pd.pass ~= passKey then
		count("report:" .. what .. ":notOffered")
		return nil
	end
	return pd
end

-- Shop.OfferSeen { key, offer }: the tile was opened (once per tile).
function Offers.opened(player: Player, payload: any): boolean
	if typeof(payload) ~= "table" or payload.offer == nil then
		return false -- the Starter Pack's own report (no offer): not ours
	end
	local pd = validReport(player, payload.offer, payload.key, "opened")
	if not pd or pd.opened then
		return false
	end
	pd.opened = true
	if pd.key == CHP.KEY then
		pd.at, pd.window = os.clock(), CHP.OPEN_WINDOW_S -- the card is open: a BUY on it counts for the whole window
	end
	Offers.stats.opened += 1
	report(player, pd.key, "opened", pd.day)
	return true
end

-- Shop.Buy carried offer and the prompt opened (Systems/Shop calls this through Shop.onOfferBuy).
function Offers.buyAttributed(player: Player, key: string, offer: string): boolean
	local pd = validReport(player, offer, key, "buy")
	if not pd then
		return false
	end
	pd.buyKey = key
	return true
end

-- A pass purchase was confirmed: "bought" when it is the attributed tile's pass.
local function onPurchased(player: Player, key: string)
	local s = states[player]
	local pd = s and s.pending
	if not pd or pd.bought or pd.buyKey ~= key then
		return
	end
	pd.bought = true
	Offers.stats.bought += 1
	report(player, pd.key, "bought", pd.day)
end

-- Clears profile.offers and this session's counters (checks; the OfferReset hook).
function Offers.resetForTest(player: Player): boolean
	states[player] = newState((states[player] and states[player].joinAt) or os.clock())
	return Session.mutate(player, function(q: any)
		q.offers = {}
	end, Session.claim("Offers"))
end
-- Checks: the OfferForce value without the hook (nil = the hook / none).
function Offers.forceForTest(key: string?)
	forceOverride = key
end
-- Checks: the session's start (os.clock seconds); e.g. os.clock() - 400 = "6 minutes in".
function Offers.setJoinAtForTest(player: Player, at: number)
	stateOf(player).joinAt = at
end
-- Checks: the open tile closes (as if its window had passed).
function Offers.closePendingForTest(player: Player)
	local s = states[player]
	if s then
		s.pending = nil
	end
end
function Offers.session(player: Player): any
	local s = states[player]
	return s and { joinAt = s.joinAt, shown = s.shown, losses = s.losses, pending = s.pending and table.clone(s.pending), couldHave = s.ch and { n = s.ch.n, lastAt = s.ch.lastAt, byPet = table.clone(s.ch.byPet) } }
end

-- ================= "You could have had" (the manager, 2026-12-02; Config.PetPrompts.COULD_HAVE; requirements/m7-could-have.md) =================
-- The client asks (Shop.CouldHave { pet }) right after a collect / burst the pet would have doubled; this decides every cap and answers
-- { pet, ok, reason? }. Session memory only (nothing in the save). ok = the client draws the line; the open "tile" is pending as key 'couldHave'
-- (so no pet tile and no second line can show over it, and the tap's Shop.OfferSeen / the card's BUY are validated like a tile's).
-- Order of reasons: off, bad (not a listed pet), profile, tutorial, standIn, price, passes, owned, busy (a fight, an open Robux prompt, a pending
-- tile or line), tile (a pet tile in the last AFTER_TILE_S), then the time caps session / early / gap / pet. OfferForce = 'couldHave' lifts only
-- the time caps (as it does for the tiles). Never prompts; opens nothing.
function Offers.canShowCouldHave(player: Player, petId: string): string?
	if not Offers.enabled() then
		return "off"
	end
	local spec = CHP.PETS[petId]
	local passKey = Config.Pets.PASS[petId]
	local benefit = Config.Pets.BENEFITS[petId]
	local b = spec and benefit and benefit[spec.field]
	if not spec or not passKey or not b or typeof(b.mult) ~= "number" or b.mult <= 1 or b.add ~= nil then
		return "bad"
	end
	local p = Session.get(player) :: any
	if not p then
		return "profile"
	end
	if PP.NEEDS_TUTORIAL_DONE and p.tutorialDone ~= true then
		return "tutorial"
	end
	if not Ids.isPass(passKey) or Shop.id(passKey) <= 0 then
		return "standIn"
	end
	if Shop.cachedPrice(passKey) == nil then
		return "price"
	end
	if not Passes.answered(player) then
		return "passes"
	end
	if Passes.owns(player, passKey) then
		return "owned"
	end
	if Fight.get(player) ~= nil or Shop.promptOpen(player) ~= nil or pendingOf(player) ~= nil then
		return "busy"
	end
	local s = stateOf(player)
	local now = os.clock()
	if now - s.lastTileAt < CHP.AFTER_TILE_S then
		return "tile"
	end
	if forced() == CHP.KEY then
		return nil
	end
	if s.ch.n >= CHP.PER_SESSION then
		return "session"
	end
	if now - s.joinAt < CHP.MIN_SESSION_S then
		return "early"
	end
	if now - s.ch.lastAt < CHP.GAP_S then
		return "gap"
	end
	local last = s.ch.byPet[petId]
	if last ~= nil and now - last < CHP.PER_PET_S then
		return "pet"
	end
	return nil
end

-- The ask: true = the line shows (counted, pending, analytics 'shown'); false + the reason otherwise. Never yields.
function Offers.askCouldHave(player: Player, petId: any): (boolean, string?)
	if typeof(petId) ~= "string" or CHP.PETS[petId] == nil then
		count("couldHave:bad")
		return false, "bad"
	end
	local why = Offers.canShowCouldHave(player, petId)
	if why then
		count("couldHave:" .. why)
		logEvent({ userId = player.UserId, key = CHP.KEY, pet = petId, refused = why })
		return false, why
	end
	local s = stateOf(player)
	local now = os.clock()
	s.ch.n += 1
	s.ch.lastAt = now
	s.ch.byPet[petId] = now
	local today = Offers.today()
	s.pending = { key = CHP.KEY, pass = Config.Pets.PASS[petId], day = today, at = now, opened = false, buyKey = nil, bought = false, window = CHP.LIFE_S + 6 }
	Offers.stats.shown[CHP.KEY] = (Offers.stats.shown[CHP.KEY] or 0) + 1
	logEvent({ userId = player.UserId, key = CHP.KEY, pet = petId, shown = true })
	report(player, CHP.KEY, "shown", today)
	return true, nil
end

-- Checks: the decorate listener itself, called with a fight table of their own
Offers.decorateForTest = onDecorate

function Offers.start()
	Fight.decorate(onDecorate)
	Shop.onOfferBuy(function(player, key, offer)
		Offers.buyAttributed(player, key, offer)
	end)
	Passes.onPurchased(onPurchased)
	-- Shop.OfferSeen's Net handler is Systems/StarterPack's (rate key 'Shop.OfferSeen'); the tile's report has its own limit here
	Net.get("Shop", "OfferSeen").OnServerEvent:Connect(function(player: Player, payload: any)
		if typeof(payload) ~= "table" or payload.offer == nil then
			return
		end
		if not Net.rateOk(player, "Shop.OfferSeen.offer", 2) then
			count("report:rate")
			return
		end
		Offers.opened(player, payload)
	end)
	Net.onServerEvent("Shop", "CouldHave", function(player: Player, payload: any)
		local pet = payload.pet
		local ok, why = Offers.askCouldHave(player, pet)
		Net.fire("Shop", "CouldHave", player, { pet = if typeof(pet) == "string" then string.sub(pet, 1, 40) else "", ok = ok, reason = why })
	end)
	Session.onJoin(function(player)
		states[player] = newState(os.clock())
	end)
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)
	if TestHooks.HOOKS.OfferReset ~= nil then
		TestHooks.onSet("OfferReset", function(v)
			if v ~= true then
				return
			end
			for _, player in ipairs(Players:GetPlayers()) do
				if Session.get(player) then
					Offers.resetForTest(player)
				end
			end
		end)
	end
end

return Offers
