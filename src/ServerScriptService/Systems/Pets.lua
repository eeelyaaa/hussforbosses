--!strict
-- Systems/Pets: owned pets and which of them follow the player (F9; requirements/m3-feedback-design.md section 5,
-- TEAM CALL M3-FB-4). Filled by M3-F9-4 (scripter) on M3-FC-1's stub. Contract: m3-feedback-contract.md sections 1, 4, 6.
--
-- Every pet is a game pass (Config.Pets.PASS). Ownership is the pass, read through Systems/Passes (the join's
-- UserOwnsGamePassAsync answers, its retry rule for a failed check, PromptGamePassPurchaseFinished re-verified, the
-- PassOwned hook in Studio). No saved "owned" list. Benefits are NOT applied here: Systems/Boosts' built-in "pets"
-- provider applies Config.Pets.BENEFITS for every owned pet pass, always on, shown or not (one count per benefit; Bag,
-- Income and Carry no longer read the three M2 passes).
--
-- Shown pets (the followers, up to Config.Pets.FOLLOW_MAX): profile.petsShown, written only here with
-- Session.claim("Pets"); kept through rebirth (Config.Rebirth.KEPT). Rules (TEAM CALL M3-F9-4-1):
--   * shown(player) = Pets.resolve(owned, profile.petsShown, profile.petsChosen):
--     - the player has CHOSEN (petsChosen true, or an older record whose list is not empty): the saved list minus pets not
--       owned right now (a pet whose pass check failed is left in the save, never removed: it comes back when Passes'
--       retry answers). That can be EMPTY: zero pets follow, and it stays so through rejoin and rebirth.
--     - never chose (petsChosen false and nothing saved): the default, the first FOLLOW_MAX owned pets in Config.Pets.ORDER.
--     P1 (the manager's playtest 2026-11-28, "why does removing all pets equip all three"): an empty list used to mean
--     "the default" whatever the player did, so turning the last pet off brought all three back. Every Show and every
--     purchase now writes petsChosen = true with the list (verification/m5-playtest-bugs.md).
--   * A pet bought in this session (Passes.onPurchased: a confirmed purchase hint) goes to the front of the saved list,
--     the oldest drops off past FOLLOW_MAX ("default the three most recently bought", D 5.3). Once per pet per session:
--     a repeated PromptGamePassPurchaseFinished or hint writes nothing.
--
-- Net: Pets.Show (c2s, Config.Pets.SHOW_RATE/s through Net.onServerEvent) -> Pets.Result; Pets.State (owner: owned,
-- shown) on join and on every change; Pets.Followers (everyone): full list to a joining player, one row per change, and
-- a row with empty lists when a player leaves (draw nothing for that userId).
--
-- API for others: Pets.owned(player) -> { petId } (ORDER), Pets.shown(player) -> { petId }, Pets.show(player, payload)
-- -> reason? (the Show handler; checks call it), Pets.stats.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Ids = require(Shared.Ids)
local Net = require(Shared.Net)
local Session = require(script.Parent.Parent.Data.Session)
local Passes = require(script.Parent.Passes)

local Pets = {}

Pets.stats = {
	refused = {} :: { [string]: number },
	shows = 0,
	bought = {} :: { any }, -- { userId, petId, at } per first confirmed purchase this session
	gifted = {} :: { any }, -- ADMIN-GIFT: { userId, petId, at } per first gift this session (Pets.gifted)
	sent = { state = 0, followers = 0 },
}

local boughtThisSession: { [Player]: { [string]: boolean } } = {}
local dirty: { [Player]: boolean } = {}

local function isReal(player: any): boolean
	return typeof(player) == "Instance" and player:IsA("Player") and player.Parent == Players
end

local function petForPass(passKey: string): string?
	for _, petId in ipairs(Config.Pets.ORDER) do
		if Config.Pets.PASS[petId] == passKey then
			return petId
		end
	end
	return nil
end

local function ownsPet(player: Player, petId: string): boolean
	local pass = Config.Pets.PASS[petId]
	return pass ~= nil and Passes.owns(player, pass) == true
end

function Pets.owned(player: Player): { string }
	local out = {}
	for _, petId in ipairs(Config.Pets.ORDER) do
		if ownsPet(player, petId) then
			table.insert(out, petId)
		end
	end
	return out
end

-- The default choice: the first FOLLOW_MAX owned pets in ORDER.
local function defaultShown(owned: { string }): { string }
	local out = {}
	for i = 1, math.min(#owned, Config.Pets.FOLLOW_MAX) do
		out[i] = owned[i]
	end
	return out
end

-- The rule, pure (checks call it): owned (ORDER), the saved list, the chosen flag (nil on a record from before the flag).
function Pets.resolve(owned: { string }, saved: { string }, chosen: boolean?): { string }
	if chosen ~= true and #saved == 0 then
		return defaultShown(owned) -- never chose
	end
	local out = {}
	for _, petId in ipairs(saved) do
		if #out < Config.Pets.FOLLOW_MAX and table.find(owned, petId) and not table.find(out, petId) then
			table.insert(out, petId)
		end
	end
	return out -- chose: may be empty (zero pets follow)
end

function Pets.shown(player: Player): { string }
	local p = Session.get(player)
	local saved = if p and type(p.petsShown) == "table" then p.petsShown else {}
	return Pets.resolve(Pets.owned(player), saved, p and p.petsChosen == true)
end

-- ------------------------------------------------------------------------------------------------ sending
local function followerRow(player: Player): any
	return { userId = player.UserId, shown = Pets.shown(player), owned = Pets.owned(player) }
end

local function sendNow(player: Player)
	if not isReal(player) or not Session.get(player) then
		return
	end
	Pets.stats.sent.state += 1
	Pets.stats.sent.followers += 1
	Net.fire("Pets", "State", player, { owned = Pets.owned(player), shown = Pets.shown(player) })
	Net.fireAll("Pets", "Followers", { players = { followerRow(player) } })
end

-- Several changes in one frame (seven pass answers on a join) send once.
local function markDirty(player: Player)
	if dirty[player] then
		return
	end
	dirty[player] = true
	task.defer(function()
		dirty[player] = nil
		sendNow(player)
	end)
end
Pets.send = sendNow

local function sendFull(to: Player)
	if not isReal(to) then
		return
	end
	local rows = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		if Session.get(pl) then
			table.insert(rows, followerRow(pl))
		end
	end
	Net.fire("Pets", "Followers", to, { full = true, players = rows })
end

-- ------------------------------------------------------------------------------------------------ writing
local function write(player: Player, list: { string }): boolean
	local copy = table.clone(list)
	return Session.mutate(player, function(q: any)
		q.petsShown = copy
		q.petsChosen = true -- P1: an empty list written here means "none", never "the default"
	end, Session.claim("Pets"))
end

local function same(a: { string }, b: { string }): boolean
	if #a ~= #b then
		return false
	end
	for i = 1, #a do
		if a[i] ~= b[i] then
			return false
		end
	end
	return true
end

-- A confirmed purchase of a pet pass: the pet goes to the front of the saved list (once per pet per session).
-- ADMIN-GIFT: a pet the creator gave takes the same path (Pets.gifted, why = "gift"), counted in Pets.stats.gifted, never in bought.
local function onBought(player: Player, passKey: string, why: string?)
	local petId = petForPass(passKey)
	if not petId or not isReal(player) or not Session.get(player) or not ownsPet(player, petId) then
		return
	end
	local seen = boughtThisSession[player]
	if not seen then
		seen = {}
		boughtThisSession[player] = seen
	end
	if seen[petId] then
		return
	end
	seen[petId] = true
	local log = if why == "gift" then Pets.stats.gifted else Pets.stats.bought
	table.insert(log, { userId = player.UserId, petId = petId, at = os.clock() })
	if #log > 50 then
		table.remove(log, 1)
	end
	-- M5 design section 11: once the player has chosen, a bought pet joins only when fewer than FOLLOW_MAX follow (also
	-- after "none": buying is a wish to see it) and never pushes a chosen one out.
	local cur = Pets.shown(player)
	local pp = Session.get(player) :: any
	if pp.petsChosen == true and #cur >= Config.Pets.FOLLOW_MAX and not table.find(cur, petId) then
		markDirty(player)
		return
	end
	local list = { petId }
	for _, id in ipairs(cur) do
		if #list < Config.Pets.FOLLOW_MAX and id ~= petId then
			table.insert(list, id)
		end
	end
	local p = Session.get(player) :: any
	if (not same(list, p.petsShown or {}) or p.petsChosen ~= true) and not write(player, list) then
		warn(("[HFB] Pets: could not show bought pet %s for %d"):format(petId, player.UserId))
	end
	markDirty(player)
end

-- ADMIN-GIFT (Systems/AdminGift, after its write): a gifted pet joins the followers by the purchase rule (front of the list, or not
-- at all once the player chose and three follow). Not a purchase: nothing in Pets.stats.bought, no analytics.
function Pets.gifted(player: Player, petId: string)
	local pass = Config.Pets.PASS[petId]
	if pass then
		onBought(player, pass, "gift")
	end
end

-- ------------------------------------------------------------------------------------------------ Pets.Show
local function refuse(player: Player, reason: string): string
	Pets.stats.refused[reason] = (Pets.stats.refused[reason] or 0) + 1
	if isReal(player) then
		Net.fire("Pets", "Result", player, { ok = false, reason = reason })
	end
	return reason
end

-- The Show handler (rate-limited by Net.onServerEvent before this). Returns nil when applied, else the reason.
-- Order: malformed -> 'bad'; more than FOLLOW_MAX -> 'tooMany'; a pet not owned -> 'notOwned'; the write -> 'save'.
function Pets.show(player: Player, payload: any): string?
	if type(payload) ~= "table" or type(payload.shown) ~= "table" then
		return refuse(player, "bad")
	end
	local list = payload.shown
	-- a plain array of short strings only: count every key, no holes, no other keys, no huge tables
	local n = 0
	for k, v in pairs(list) do
		n += 1
		if n > #Ids.PETS or typeof(k) ~= "number" or typeof(v) ~= "string" then
			return refuse(player, "bad")
		end
	end
	if n ~= #list then
		return refuse(player, "bad")
	end
	local seen = {}
	for i = 1, n do
		local id = list[i]
		if not Ids.isPet(id) or seen[id] then
			return refuse(player, "bad")
		end
		seen[id] = true
	end
	if n > Config.Pets.FOLLOW_MAX then
		return refuse(player, "tooMany")
	end
	local p = Session.get(player)
	if not p then
		return refuse(player, "save")
	end
	for i = 1, n do
		if not ownsPet(player, list[i]) then
			return refuse(player, "notOwned")
		end
	end
	local clean = table.clone(list) :: { string }
	if (not same(clean, (p :: any).petsShown or {}) or (p :: any).petsChosen ~= true) and not write(player, clean) then
		return refuse(player, "save")
	end
	Pets.stats.shows += 1
	markDirty(player) -- State + Followers once, after this frame (Session.onChanged marks the same flag)
	Net.fire("Pets", "Result", player, { ok = true, shown = Pets.shown(player) })
	return nil
end

-- ------------------------------------------------------------------------------------------------ start
local started = false
function Pets.start()
	if started then
		return
	end
	started = true
	Net.onServerEvent("Pets", "Show", function(player, payload)
		Pets.show(player, payload)
	end)
	Session.onJoin(function(player)
		sendFull(player)
		markDirty(player)
		-- M4-GATE-1: a RemoteEvent fired before the client has connected its handler is lost (the client's controllers
		-- start one after another, and the pass answers can land first), and nothing else sends the state again until
		-- a change. So the join's State + Followers go out again a few seconds later (idempotent on the client).
		for _, after in ipairs(Config.Pets.RESEND_S) do
			task.delay(after, function()
				if isReal(player) and Session.get(player) then
					markDirty(player)
				end
			end)
		end
	end)
	Session.onChanged(function(player, key, _v)
		if key == "petsShown" and isReal(player) then
			markDirty(player)
		end
	end)
	-- any pet pass's answer changing (join answers, a retry after a failed check, a purchase, the hook)
	Passes.onChanged(function(player, key, _owned)
		if petForPass(key) and isReal(player) then
			markDirty(player)
		end
	end)
	Passes.onPurchased(function(player, key)
		onBought(player, key)
	end)
	Players.PlayerRemoving:Connect(function(player)
		boughtThisSession[player] = nil
		dirty[player] = nil
		Net.fireAll("Pets", "Followers", { players = { { userId = player.UserId, shown = {}, owned = {} } } })
	end)
end

return Pets
