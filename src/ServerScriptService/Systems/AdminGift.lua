--!strict
-- Systems/AdminGift: the creator gives pets for free (ADMIN-GIFT; the manager, 2026-12-02: "can you make a way for me the creator of the
-- game, eeelya ... to give people pets? maybe a small simple UI or something. give it to them for free basically"). team/decisions.md,
-- "Creator pet gifts". Not behind a feature flag: only Config.Admin.CREATORS can use it.
--
-- Who is the creator: AdminGift.isCreator(player), on the SERVER, on EVERY Profile.Gift call: a Player in this server whose UserId is in
-- Config.Admin.CREATORS. Nothing the client sends is read for it. In Studio only, the AdminAs hook ('creator' | 'other') replaces the
-- answer (two gates: AdminGift.seam.isStudio() and TestHooks.get, which is nil outside Studio).
-- Anyone else: refused SILENTLY (no answer, nothing written), counted in AdminGift.stats.refused, one ServerIssue row
-- (kind 'adminRefused', where 'Profile.Gift'; once per player per server visit, Analytics.issue's own rule).
--
-- A gift: profile.flags[Config.Admin.GIFT_FLAG .. petId] = true, one Session.mutate (TEAM CALL ADMIN-GIFT-1: `flags` is kept by every save
-- version as it is and through rebirth). Systems/Passes.owns reads it, so the pet is owned everywhere ownership is read (Pets, Boosts'
-- benefits, the shop's owned list, Offers) with nothing else knowing. Not a purchase: Passes.onPurchased never fires (no analytics, no
-- revenue, no "GOT IT" card). Remove clears the key; a pet bought through Roblox stays owned (Passes.ownsBought), and 'remove' with no
-- gift answers 'notGifted'. The receiver gets Profile.Gifted (the toast, with the giver's display name) and Pets.State / Shop.State through Passes' listeners.
--
-- Net: Profile.Gift c2s (Net.onServerEvent: GIFT_RATE token bucket, table payload) -> AdminGift.handle; Profile.GiftAccess and
-- Profile.GiftState s2c to creators only; Profile.Gifted s2c to the receiver.
-- Checks: studio/checks/AdminGift.lua (edit mode, stand-ins) and the play smoke in team/verification/admin-gift.md.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local TestHooks = require(Shared.TestHooks)
local Session = require(script.Parent.Parent.Data.Session)
local Passes = require(script.Parent.Passes)

local AdminGift = {}

local function A(): any
	return (Config :: any).Admin
end

AdminGift.stats = {
	refused = {} :: { [string]: number }, -- non-creator calls by action ('?' when the action itself was junk)
	refusedBy = {} :: { [number]: number }, -- non-creator calls by UserId
	reasons = {} :: { [string]: number }, -- creator refusals by reason
	gives = 0,
	removes = 0,
	lists = 0,
	sent = { access = 0, state = 0, gifted = 0 },
	sentTo = {} :: { [number]: { access: number, state: number } }, -- per UserId: GiftAccess / GiftState sends
	log = {} :: { any }, -- { action, by, to, petId, at } per applied give / remove (last 50)
}

-- Seams for the checks (Studio). Production never replaces them.
--   isStudio()            the second Studio gate on the AdminAs hook
--   inServer(x)           x is a Player in this server (the creator and every target must be)
--   findPlayer(userId)    the target by UserId, or nil
--   players()             the players listed in the panel
AdminGift.seam = {
	isStudio = function(): boolean
		return RunService:IsStudio()
	end,
	inServer = function(x: any): boolean
		return typeof(x) == "Instance" and x:IsA("Player") and x.Parent == Players
	end,
	findPlayer = function(userId: number): any
		return Players:GetPlayerByUserId(userId)
	end,
	players = function(): { any }
		return Players:GetPlayers()
	end,
}
local defaultSeam = table.clone(AdminGift.seam)
function AdminGift.resetSeams()
	for k, v in pairs(defaultSeam) do
		(AdminGift.seam :: any)[k] = v
	end
end

-- The AdminAs hook's answer, or nil: only in Studio (both gates), and only 'creator' or 'other'.
local function hookAs(): string?
	-- presave3: a third gate, Config.Env: with Live semantics (Env forced to "Live" by a check, and always on a live server) the hook is ignored
	if not AdminGift.seam.isStudio() or Config.Env ~= "Studio" then
		return nil
	end
	local v = TestHooks.get("AdminAs")
	if v == "creator" or v == "other" then
		return v
	end
	return nil
end
AdminGift.hookAs = hookAs

function AdminGift.isCreator(player: any): boolean
	if not AdminGift.seam.inServer(player) then
		return false
	end
	local h = hookAs()
	if h ~= nil then
		return h == "creator"
	end
	local uid = player.UserId
	return typeof(uid) == "number" and table.find(A().CREATORS, uid) ~= nil
end

-- The name the receiver's toast shows: the giver's display name (the creator's account shows as "eeelya"; its user name differs),
-- else the user name.
function AdminGift.giverName(player: any): string
	local dn = player.DisplayName
	if typeof(dn) == "string" and dn ~= "" then
		return string.sub(dn, 1, 40)
	end
	return string.sub(tostring(player.Name), 1, 40)
end

local function isReal(player: any): boolean
	return typeof(player) == "Instance" and player:IsA("Player") and player.Parent == Players
end

local function countSend(player: any, kind: string)
	local uid = if type(player) == "table" or typeof(player) == "Instance" then player.UserId else nil
	if typeof(uid) == "number" then
		local t = AdminGift.stats.sentTo[uid] or { access = 0, state = 0 }
		AdminGift.stats.sentTo[uid] = t
		t[kind] = (t[kind] or 0) + 1
	end
end

-- Every send to a creator goes through here, so a non-creator is never sent panel data (asserted again at the send).
local function sendToCreator(player: any, name: string, payload: any): boolean
	if not AdminGift.isCreator(player) then
		return false
	end
	if name == "GiftAccess" then
		AdminGift.stats.sent.access += 1
		countSend(player, "access")
	else
		AdminGift.stats.sent.state += 1
		countSend(player, "state")
	end
	if isReal(player) then
		Net.fire("Profile", name, player, payload)
	end
	return true
end

-- ------------------------------------------------------------------------------------------------ ownership
local function passOf(petId: string): string?
	return Config.Pets.PASS[petId]
end

-- 'bought' | 'gift' | 'both' | nil for one player and pet.
function AdminGift.ownership(player: any, petId: string): string?
	local pass = passOf(petId)
	if not pass then
		return nil
	end
	local g = Passes.gifted(player, pass)
	local b = Passes.ownsBought(player, pass)
	if g and b then
		return "both"
	elseif g then
		return "gift"
	elseif b then
		return "bought"
	end
	return nil
end

local function rows(): { any }
	local out = {}
	for _, pl in ipairs(AdminGift.seam.players()) do
		if #out >= A().MAX_ROWS then
			break
		end
		if Session.get(pl) then
			local pets = {}
			for _, petId in ipairs(Config.Pets.ORDER) do
				pets[petId] = AdminGift.ownership(pl, petId)
			end
			local dn = (pl :: any).DisplayName
			table.insert(out, {
				userId = pl.UserId,
				name = if typeof(dn) == "string" and dn ~= "" then dn else tostring(pl.Name),
				user = tostring(pl.Name),
				pets = pets,
			})
		end
	end
	return out
end
AdminGift.rows = rows

local function state(player: any, extra: { [string]: any }?)
	local payload: { [string]: any } = { ok = true, players = rows() }
	for k, v in pairs(extra or {}) do
		payload[k] = v
	end
	sendToCreator(player, "GiftState", payload)
end

-- The list to every creator in the server, once per PUSH_DEBOUNCE_S (a join, a leave, a pet change).
local pushQueued = false
function AdminGift.pushAll()
	if pushQueued then
		return
	end
	pushQueued = true
	task.delay(A().PUSH_DEBOUNCE_S, function()
		pushQueued = false
		for _, pl in ipairs(AdminGift.seam.players()) do
			if AdminGift.isCreator(pl) then
				state(pl, nil)
			end
		end
	end)
end

-- ------------------------------------------------------------------------------------------------ refusals
local function refuseSilently(player: any, action: any)
	local key = if typeof(action) == "string" and #action <= 12 then action else "?"
	AdminGift.stats.refused[key] = (AdminGift.stats.refused[key] or 0) + 1
	local uid = if typeof(player) == "Instance" or type(player) == "table" then player.UserId else nil
	if typeof(uid) == "number" then
		AdminGift.stats.refusedBy[uid] = (AdminGift.stats.refusedBy[uid] or 0) + 1
	end
	print(("[HFB] AdminGift: refused a Gift call from %s (not the creator)"):format(tostring(uid)))
	if isReal(player) then
		local m = script.Parent:FindFirstChild("Analytics")
		if m then
			local ok, Analytics = pcall(require, m)
			if ok and type(Analytics) == "table" and type((Analytics :: any).issue) == "function" then
				pcall((Analytics :: any).issue, player, "adminRefused", "Profile.Gift")
			end
		end
	end
end

local function refuse(player: any, reason: string, payload: any?): string
	AdminGift.stats.reasons[reason] = (AdminGift.stats.reasons[reason] or 0) + 1
	local extra: { [string]: any } = { ok = false, reason = reason }
	if type(payload) == "table" then
		extra.action = if typeof(payload.action) == "string" and #payload.action <= 12 then payload.action else nil
	end
	local p = { ok = false, reason = reason, action = extra.action, players = rows() }
	sendToCreator(player, "GiftState", p)
	return reason
end

-- ------------------------------------------------------------------------------------------------ give / remove
local ACTIONS = { "list", "give", "remove", "peek", "pend", "unpend" }
local giveOrRemove: (any, any, string, boolean, string) -> string?
local offlineAction: (any, string, any) -> string?
local function logApplied(action: string, by: any, to: any, petId: string)
	table.insert(AdminGift.stats.log, { action = action, by = by, to = to.UserId, petId = petId, at = os.clock() })
	if #AdminGift.stats.log > 50 then
		table.remove(AdminGift.stats.log, 1)
	end
end

local function lazy(name: string): any
	local m = script.Parent:FindFirstChild(name)
	if not m then
		return nil
	end
	local ok, mod = pcall(require, m)
	return if ok and type(mod) == "table" then mod else nil
end

-- The write, then everything that reads ownership is told (only when owns() changed). Returns nil when applied, else the reason.
-- by = the giver's UserId (0 for a pending gift), from = the giver's user name for the toast. save = false: the caller saves.
local function apply(by: number, from: string, target: any, petId: string, give: boolean, save: boolean?): string?
	local pass = passOf(petId) :: string
	local flag = A().GIFT_FLAG .. petId
	local before = Passes.owns(target, pass)
	local ok = Session.mutate(target, function(q: any)
		if type(q.flags) ~= "table" then
			q.flags = {}
		end
		q.flags[flag] = if give then true else nil
	end)
	if not ok then
		return "save"
	end
	local after = Passes.owns(target, pass)
	logApplied(if give then "give" else "remove", by, target, petId)
	if before ~= after then
		Passes.notifyGift(target, pass, after)
	end
	if give then
		local Pets = lazy("Pets")
		if Pets and type(Pets.gifted) == "function" then
			pcall(Pets.gifted, target, petId)
		end
		if isReal(target) then
			AdminGift.stats.sent.gifted += 1
			Net.fire("Profile", "Gifted", target, { petId = petId, from = from })
		end
	end
	-- written at once (not left to the autosave): a gift is worth a save of its own; never blocks the answer
	if save ~= false and isReal(target) then
		task.spawn(function()
			pcall(Session.save, target, "adminGift")
		end)
	end
	return nil
end

-- A give or remove for a player in this server, after the creator, shape and rate checks. Answers the creator.
giveOrRemove = function(player: any, target: any, petId: string, give: boolean, action: string): string?
	local pass = passOf(petId) :: string
	if give then
		if Passes.owns(target, pass) then
			return refuse(player, "owned", { action = action })
		end
	else
		if not Passes.gifted(target, pass) then
			return refuse(player, "notGifted", { action = action })
		end
	end
	local why = apply(player.UserId, AdminGift.giverName(player), target, petId, give)
	if why then
		return refuse(player, why, { action = action })
	end
	if give then
		AdminGift.stats.gives += 1
	else
		AdminGift.stats.removes += 1
	end
	print(("[HFB] AdminGift: %d %s %s %s %d"):format(player.UserId, if give then "give" else "remove", petId, if give then "to" else "from", target.UserId))
	state(player, { action = action, userId = target.UserId, petId = petId })
	AdminGift.pushAll() -- any other creator in the server sees it too
	return nil
end

-- ------------------------------------------------------------------------------------------------ pending gifts (offline)
-- TEAM CALL ADMIN-GIFT-2 (the manager, 2026-12-02: "give this guy Shnec1der the rocket duck and zen panda pets 3201111213"): a gift for
-- a UserId who is NOT in this server never touches that player's save (no session-lock fight). It goes to its own DataStore
-- "HFB_<Env>_<Config.Admin.PENDING_STORE>", key "gift_<UserId>", value { v = 1, pets = { [petId] = { from = string, at = unix } } }
-- (only ids of Config.Pets.ORDER: at most 7 entries). When that player's profile is live AND saving, the server reads the entry
-- (Config.Admin.PENDING_DELAY_S after the join, so the toast is not under the loading screen), gives every valid pet not yet owned
-- through the same apply() (flag, Passes listeners, Pets, the toast), saves the profile, and ONLY after a successful save removes the
-- entries it read with UpdateAsync (an entry added meanwhile stays). A failed read, a temp profile or a failed save leaves the entry for
-- the next join; a pet already owned (bought, or applied by an earlier join whose clear failed) is skipped and cleared: idempotent.
-- An unknown pet id in the entry is dropped (never applied). Ways in: the creator panel's "by user id" field (Profile.Gift 'pend' /
-- 'unpend' / 'peek') and studio/GiftPending.lua (the only Studio path to the Live store).

-- Keeps only valid pets; always returns a fresh { v = 1, pets = {...} }. dropped = how many keys were not valid.
function AdminGift.cleanEntry(e: any): ({ v: number, pets: { [string]: any } }, number)
	local out = { v = 1, pets = {} :: { [string]: any } }
	local dropped = 0
	if type(e) == "table" and type(e.pets) == "table" then
		for k, info in pairs(e.pets) do
			if Net.isOneOf(k, Config.Pets.ORDER) and passOf(k) ~= nil then
				local from = if type(info) == "table" and typeof(info.from) == "string" and #info.from <= 40 then info.from else ""
				local at = if type(info) == "table" and Net.isInt(info.at, 0, 1e12) then info.at else 0
				out.pets[k] = { from = from, at = at }
			else
				dropped += 1
			end
		end
	end
	return out, dropped
end

function AdminGift.pendingKey(userId: number): string
	return ("gift_%d"):format(userId)
end

function AdminGift.pendingStoreName(env: string?): string
	return ("HFB_%s_%s"):format(env or Config.Env, A().PENDING_STORE)
end

-- A store: { get(userId) -> (ok, value), update(userId, fn(old) -> new?) -> (ok, value) }. pendingStore(env) is the DataStore one
-- (studio/GiftPending.lua passes "Live" explicitly; the game uses its own Config.Env). Checks replace AdminGift.store with a memory one.
function AdminGift.pendingStore(env: string?): any
	local DataStoreService = game:GetService("DataStoreService")
	local name = AdminGift.pendingStoreName(env)
	local dsObj: any = nil
	local function ds(): any -- fetched inside each pcall: a DataStore error (no API access) is a failed call, never a thrown error
		if dsObj == nil then
			dsObj = DataStoreService:GetDataStore(name)
		end
		return dsObj
	end
	return {
		name = name,
		get = function(userId: number)
			return pcall(function()
				local opts = Instance.new("DataStoreGetOptions")
				opts.UseCache = false
				return ds():GetAsync(AdminGift.pendingKey(userId), opts)
			end)
		end,
		update = function(userId: number, fn: (any) -> any)
			return pcall(function()
				return ds():UpdateAsync(AdminGift.pendingKey(userId), function(old)
					return fn(old)
				end)
			end)
		end,
	}
end
local storeObj: any = nil
function AdminGift.store(): any
	if storeObj == nil then
		storeObj = AdminGift.pendingStore(nil)
	end
	return storeObj
end
function AdminGift.setStore(s: any?)
	storeObj = s
end

-- Adds (or with remove = true takes out) pets in the entry for userId. Returns (ok, cleaned entry or nil).
function AdminGift.writePending(store: any, userId: number, petIds: { string }, from: string, remove: boolean?): (boolean, any)
	for _, petId in ipairs(petIds) do
		assert(Net.isOneOf(petId, Config.Pets.ORDER), "AdminGift.writePending: not a pet id: " .. tostring(petId))
	end
	assert(Net.isInt(userId, 1, 1e15) or (userId < 0 and AdminGift.seam.isStudio()), "AdminGift.writePending: bad user id")
	return store.update(userId, function(old)
		local e = AdminGift.cleanEntry(old)
		for _, petId in ipairs(petIds) do
			if remove then
				e.pets[petId] = nil
			else
				e.pets[petId] = { from = string.sub(from, 1, 40), at = os.time() }
			end
		end
		return e
	end)
end

local applying: { [any]: boolean } = {}
AdminGift.pendingStats = { reads = 0, readFails = 0, applied = 0, skipped = 0, dropped = 0, saveFails = 0, cleared = 0, clearFails = 0, notSaving = 0 }

-- Applies the pending gifts of a live, saving profile. Yields. Returns the pet ids applied (checks read it).
function AdminGift.applyPending(player: any): { string }
	local PS = AdminGift.pendingStats
	local applied: { string } = {}
	if applying[player] or not Session.get(player) then
		return applied
	end
	if not Session.isSaving(player) then
		PS.notSaving += 1 -- a temp profile (or SaveOff): the entry waits for a join that can save
		return applied
	end
	applying[player] = true
	local userId = player.UserId
	PS.reads += 1
	-- presave3: a store that throws (not only one that answers false) is a failed read too, so `applying` is never left set
	local okCall, ok, raw = pcall(function()
		return AdminGift.store().get(userId)
	end)
	if not okCall then
		ok, raw = false, ok
	end
	if not ok then
		PS.readFails += 1
		warn(("[HFB] AdminGift: pending gifts read failed for %d (retried next join): %s"):format(userId, tostring(raw)))
		applying[player] = nil
		return applied
	end
	if raw == nil then
		applying[player] = nil
		return applied
	end
	local e, dropped = AdminGift.cleanEntry(raw)
	PS.dropped += dropped
	local readKeys = {}
	if type(raw) == "table" and type(raw.pets) == "table" then
		for k in pairs(raw.pets) do
			readKeys[k] = true
		end
	end
	for _, petId in ipairs(Config.Pets.ORDER) do
		local info = e.pets[petId]
		if info and Session.get(player) then
			if Passes.owns(player, passOf(petId) :: string) then
				PS.skipped += 1
			elseif apply(0, if info.from ~= "" then info.from else "?", player, petId, true, false) == nil then
				table.insert(applied, petId)
				PS.applied += 1
			end
		end
	end
	if #applied > 0 then
		local okS = Session.save(player, "pendingGift")
		if not okS then
			PS.saveFails += 1
			warn(("[HFB] AdminGift: save after pending gifts failed for %d; the entry stays"):format(userId))
			applying[player] = nil
			return applied
		end
		print(("[HFB] AdminGift: pending gifts applied to %d: %s"):format(userId, table.concat(applied, ",")))
	end
	-- clear what was read (applied, already owned, or not valid); anything written since stays
	local okCC, okC = pcall(AdminGift.store().update, userId, function(old)
		if type(old) ~= "table" or type(old.pets) ~= "table" then
			return nil -- nothing there (cancel the write)
		end
		local keep = AdminGift.cleanEntry(old)
		for k in pairs(readKeys) do
			keep.pets[k] = nil
		end
		return keep
	end)
	if okCC and okC then
		PS.cleared += 1
	else
		PS.clearFails += 1
	end
	applying[player] = nil
	return applied
end

-- 'peek' / 'pend' / 'unpend' for a UserId (creator only, checked by the caller). A UserId in this server takes the normal give path.
local function userName(userId: number): string
	local ok, n = pcall(function()
		return game:GetService("Players"):GetNameFromUserIdAsync(userId)
	end)
	return if ok and typeof(n) == "string" then n else ""
end
AdminGift.seam.userName = userName
defaultSeam.userName = userName

offlineAction = function(player: any, action: string, payload: any): string?
	local userId, petId = payload.userId, payload.petId
	if not Net.isInt(userId, 1, 1e15) or (action ~= "peek" and not Net.isOneOf(petId, Config.Pets.ORDER)) then
		return refuse(player, "bad", payload)
	end
	if not Net.rateOk(player, "AdminGift.act", A().ACTION_RATE) then
		return refuse(player, "rate", payload)
	end
	local inServer = AdminGift.seam.findPlayer(userId)
	if action == "pend" and inServer ~= nil and AdminGift.seam.inServer(inServer) and Session.get(inServer) then
		return giveOrRemove(player, inServer, petId, true, "give")
	end
	local store = AdminGift.store()
	local ok, value
	if action == "peek" then
		ok, value = store.get(userId)
	else
		ok, value = AdminGift.writePending(store, userId, { petId }, AdminGift.giverName(player), action == "unpend")
	end
	if not ok then
		return refuse(player, "save", payload)
	end
	local e = AdminGift.cleanEntry(value)
	local pend = {}
	for _, id in ipairs(Config.Pets.ORDER) do
		if e.pets[id] then
			table.insert(pend, id)
		end
	end
	if action ~= "peek" then
		print(("[HFB] AdminGift: %d %s %s for offline user %d"):format(player.UserId, action, petId, userId))
	end
	state(player, { action = action, userId = userId, petId = if action ~= "peek" then petId else nil,
		pending = { userId = userId, name = AdminGift.seam.userName(userId), pets = pend } })
	return nil
end

-- The Profile.Gift handler (Net.onServerEvent has rate-limited it and checked it is a table). Returns:
--   "denied" for a non-creator (silent), nil when applied or listed, else the creator-facing reason.
-- Order: creator -> shape -> action rate -> target -> ownership -> the write.
function AdminGift.handle(player: any, payload: any): string?
	if not AdminGift.isCreator(player) then
		refuseSilently(player, if type(payload) == "table" then payload.action else nil)
		return "denied"
	end
	if type(payload) ~= "table" then
		return refuse(player, "bad", nil)
	end
	local action = payload.action
	if not Net.isOneOf(action, ACTIONS) then
		return refuse(player, "bad", payload)
	end
	if action == "list" then
		AdminGift.stats.lists += 1
		state(player, { action = "list" })
		return nil
	end
	local userId, petId = payload.userId, payload.petId
	if action == "peek" or action == "pend" or action == "unpend" then
		return offlineAction(player, action, payload)
	end
	if not Net.isInt(userId, -1e9, 1e15) or not Net.isOneOf(petId, Config.Pets.ORDER) or passOf(petId) == nil then
		return refuse(player, "bad", payload)
	end
	if not Net.rateOk(player, "AdminGift.act", A().ACTION_RATE) then
		return refuse(player, "rate", payload)
	end
	local target = AdminGift.seam.findPlayer(userId)
	if target == nil or not AdminGift.seam.inServer(target) or target.UserId ~= userId or not Session.get(target) then
		return refuse(player, "target", payload)
	end
	return giveOrRemove(player, target, petId, action == "give", action)
end

-- ------------------------------------------------------------------------------------------------ access
local told: { [any]: boolean } = {} -- players sent GiftAccess on = true this session

function AdminGift.sendAccess(player: any)
	if AdminGift.isCreator(player) then
		told[player] = true
		sendToCreator(player, "GiftAccess", { on = true })
	elseif told[player] then
		-- only someone who was told on = true (the AdminAs hook in Studio) is ever told off
		told[player] = nil
		if isReal(player) then
			Net.fire("Profile", "GiftAccess", player, { on = false })
		end
	end
end

local started = false
function AdminGift.start()
	if started then
		return
	end
	started = true
	Net.onServerEvent("Profile", "Gift", function(player, payload)
		AdminGift.handle(player, payload)
	end)
	local function joined(player: Player)
		AdminGift.sendAccess(player)
		for _, after in ipairs(A().RESEND_S) do
			task.delay(after, function()
				if player.Parent == Players and AdminGift.isCreator(player) then
					AdminGift.sendAccess(player)
				end
			end)
		end
	end
	Players.PlayerAdded:Connect(joined)
	for _, pl in ipairs(Players:GetPlayers()) do
		task.spawn(joined, pl)
	end
	-- the list follows the server: a profile going live, a leave, any pet pass answer or gift
	Session.onJoin(function(player)
		AdminGift.pushAll()
		-- pending gifts for this UserId (given while they were away): applied once the client has had time to connect
		task.delay(A().PENDING_DELAY_S, function()
			if isReal(player) and Session.get(player) then
				AdminGift.applyPending(player)
			end
		end)
	end)
	Players.PlayerRemoving:Connect(function(player)
		told[player] = nil
		AdminGift.pushAll()
	end)
	Passes.onChanged(function(_player, key, _owned)
		if Passes.petOfPass(key) then
			AdminGift.pushAll()
		end
	end)
	-- Studio: the AdminAs hook changing re-sends access to everyone (on to new creators, off to those who stopped being one)
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal(TestHooks.PREFIX .. "AdminAs"):Connect(function()
			for _, pl in ipairs(Players:GetPlayers()) do
				AdminGift.sendAccess(pl)
			end
		end)
	end
end

return AdminGift
