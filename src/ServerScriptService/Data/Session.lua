--!strict
-- Data/Session: the facade every system uses for the player's profile (m2-contract.md section D), plus the M1
-- plot and spawn duties (TEAM CALL M1-06a). Built by M2-09 (data-engineer) to the `roblox-data` skill and TEAM
-- CALL B3: one record per player, the session lock inside the record, one UpdateAsync per write.
--
-- Pieces: Data/Schema (record v2, validation), Data/Migrations (steps n -> n+1), Data/Store (DataStore or the
-- stand-in memory store, retries), Data/Purchases (the receipt record).
--
-- API (M1 names keep working: get, set, onChanged, onJoin, plot, wipe):
--   get(player) -> Profile?               never yields; nil while loading and after leaving. Read-only by convention.
--   mutate(player, fn, token?) -> bool    sync; fn changes a copy; the copy is validated (finite, ints in range, the
--                                         schema) and the protected fields checked; then applied, Profile.Changed
--                                         sent for public keys that changed. False and nothing applied if fn
--                                         errors, a check fails or there is no profile. After every change
--                                         boughtCash = min(boughtCash, cash).
--   set(player, key, value)               M1: one key. Refuses protected keys. "cash" goes through addCash/spendCash.
--   addCash(player, n, bought?) -> bool   spendCash(player, n) -> bool (the bought-cash rule)
--   addZoneBeaten(player, zone) -> bool   newUid(player) -> string?  ("<userId>-<n>", unique for ever)
--   save(player, reason) -> (bool, string?)  yields: one UpdateAsync that checks and renews the lock
--   recordPurchase(player, purchaseId, grant(profile)) -> "granted" | "already" | "retry"   (Data/Purchases)
--   isSaving(player) -> bool              onLeaving(fn(player))  runs before the final write
--   claim(name) -> token                  for the owners of protected fields: "BoughtMark", "StarterPack",
--                                         "Training" (upgrades), "Pets" (petsShown), and Schema.CLAIMS (v6: "Events",
--                                         "Offers", "History"; Rewards gains specials)
-- v6 (M7-R0): every mutate also runs Schema.track (powerBest up with power; a held special gets its specials entry; a boss
-- newly placed on a spot counts in book.captured).
--   ops                                   pure helpers for grants and claimed mutates: ops.addCash(p, n, bought),
--                                         ops.spendCash(p, n), ops.newUid(p, userId)
-- Lifecycle: join loads (lock taken in the load's write; a foreign live lock or an error: retried LOAD_TRIES over
-- 15 s, then a temp profile with Profile.Notice notSaving, still retried in the background until the lease ends;
-- a record newer than this code: temp profile, never written). Autosave every AUTOSAVE_S. Leave: onLeaving, leftAt,
-- the plot freed (M6 A1), final write releasing the lock. BindToClose: every leave in parallel within 25 s.
-- Join (M6 A1): a plot first (waits up to Config.Data.PLOT_WAIT_S while every plot is owned, else a kick), then the load.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local TestHooks = require(Shared.TestHooks)
local Schema = require(script.Parent.Schema)
local Migrations = require(script.Parent.Migrations)
local Store = require(script.Parent.Store)
local Purchases = require(script.Parent.Purchases)
local Skin = require(Shared.Skin) -- the kick line for a full server (A1)

export type Spot = { uid: string, creatureId: string, level: number, stamp: number }
export type Boss = { uid: string, creatureId: string, level: number, spot: number, padCash: number, padStamp: number, bought: { source: string, buyer: number }? }
export type CrateBoss = { uid: string, creatureId: string, level: number, bought: { source: string, buyer: number }? }
export type Profile = {
	version: number,
	power: number,
	cash: number,
	boughtCash: number,
	strengthLevel: number,
	speedLevel: number,
	rebirths: number,
	bosses: { Boss },
	crate: { CrateBoss },
	zonesBeaten: { number },
	spinTickets: number,
	starterPackGiven: boolean,
	purchases: { string },
	nextUid: number,
	leftAt: number,
	flags: { [string]: boolean },
	settings: { music: number, effects: number, shake: boolean, reducedMotion: boolean },
	-- runtime only (never saved): M1's carry and the M1 spots view of `bosses` (kept in step both ways)
	carry: { uid: string, creatureId: string }?,
	spots: { [number]: Spot },
}

type Sess = {
	player: any,
	userId: number,
	key: string,
	store: any,
	state: "loading" | "live" | "temp" | "lost",
	saving: boolean,
	leaving: boolean,
	standIn: boolean,
	profile: any,
	lastSave: number,
	busy: boolean,
	waiters: { thread },
	pendingHooks: { (any) -> () },
	why: string?,
	finalStatus: string?,
}

local Session = {}

-- One id per server for the lock (M2-02 S1: game.JobId is "" in Studio, so two Studio sessions would share it).
local SERVER_ID = HttpService:GenerateGUID(false) -- replaced only by the Studio crash simulation
Session.SERVER_ID = SERVER_ID

local sessions: { [any]: Sess } = {}
local profiles: { [any]: any } = {}
local plots: { [Player]: Model } = {}
local listeners: { (Player, string, any) -> () } = {}
local charConns: { [Player]: RBXScriptConnection } = {}
local leavingFns: { (Player) -> () } = {}
local joinFns: { (Player) -> () } = {}
local inflight = 0

-- Allow sets for the protected fields (M2-02 M1). ALL is the store's own and the owning APIs' (internal).
local ALL = setmetatable({}, { __index = function()
	return true
end })
local CLAIMS: { [string]: { [string]: boolean } } = {
	BoughtMark = { bought = true, boughtCash = true },
	StarterPack = { bought = true, boughtCash = true, starterPackGiven = true },
}
-- v3 owners (M3-FC-2): "Training" (upgrades), "Pets" (petsShown), from Schema.CLAIMS (one source with PROTECTED).
for name, set in pairs(Schema.CLAIMS) do
	CLAIMS[name] = CLAIMS[name] or set
end
local tokens: { [any]: { [string]: boolean } } = {}
local tokenByName: { [string]: any } = {}

local function isReal(player: any): boolean
	return typeof(player) == "Instance" and player.Parent == Players
end

-- Listeners ----------------------------------------------------------------------------------------------------------

function Session.onChanged(fn: (Player, string, any) -> ()): () -> ()
	table.insert(listeners, fn)
	return function()
		local i = table.find(listeners, fn)
		if i then
			table.remove(listeners, i)
		end
	end
end

local function fire(player: any, key: string, value: any)
	for _, fn in ipairs(table.clone(listeners)) do
		local ok, err = pcall(fn, player, key, value)
		if not ok then
			warn("[HFB] Session listener error: " .. tostring(err))
		end
	end
end

-- REL-HUD-2 (the manager, 2026-12-01: "sometimes the power shows zero until you hit the bag"): a remote fired before the client has connected
-- its listener is dropped, and the join snapshot is fired once, so a slow client kept the Power counter at 0 until the next punch. The HUD numbers are also
-- mirrored to Player attributes "Stat_<key>" (set before the event; attributes replicate their current value to a late client, like Boost_<key>).
-- Display only: the client reads them to seed the HUD, the server never reads them.
local MIRRORED = { power = true, cash = true, rebirths = true, strengthLevel = true }
local function sendChanged(player: any, payload: { [string]: any })
	if next(payload) and isReal(player) then
		for k, v in pairs(payload) do
			if MIRRORED[k] and typeof(v) == "number" then
				player:SetAttribute("Stat_" .. k, v)
			end
		end
		Net.get("Profile", "Changed"):FireClient(player, payload)
	end
end

local function notice(player: any, kind: string)
	if isReal(player) then
		Net.get("Profile", "Notice"):FireClient(player, { kind = kind })
	end
end

local function sendAll(player: any)
	local p = profiles[player]
	local S = sessions[player]
	if not p or not S then
		return
	end
	local payload: { [string]: any } = {}
	for k in pairs(Schema.PUBLIC) do
		payload[k] = Schema.copy(p[k])
	end
	payload.saving = S.saving
	sendChanged(player, payload)
end
-- REL-UPG-3: the whole public profile again (Systems/ClientReady's resend; the same payload as the join's). Never yields.
Session.resendProfile = sendAll

-- The mutate engine ---------------------------------------------------------------------------------------------------

-- Replaces the live profile's contents with `new` in place (callers may hold the table), then tells everyone.
local function commit(player: any, new: any, force: { string }?)
	local p = profiles[player]
	local changed = {}
	for k, v in pairs(new) do
		if not Schema.equal(p[k], v) then
			table.insert(changed, k)
		end
	end
	for k in pairs(p) do
		if new[k] == nil then
			table.insert(changed, k)
		end
	end
	for k in pairs(p) do
		p[k] = nil
	end
	for k, v in pairs(new) do
		p[k] = v
	end
	local payload = {}
	for _, k in ipairs(changed) do
		if Schema.PUBLIC[k] then
			payload[k] = Schema.copy(p[k])
		end
	end
	sendChanged(player, payload)
	local fired = {}
	for _, k in ipairs(changed) do
		fired[k] = true
		fire(player, k, p[k])
	end
	for _, k in ipairs(force or {}) do
		if not fired[k] then
			fire(player, k, p[k])
		end
	end
end

-- Checks a candidate profile against the old one: protected fields (unless allowed), the bought marks, the
-- invariant, the spots view, the schema. Returns (true) or (false, why). Changes `new` (invariant, spots).
local function prepare(old: any, new: any, allow: any): (boolean, string?)
	-- The bought-cash rule may lower boughtCash to cash without a claim (spendCash and ops.spendCash do exactly that);
	-- any other change to it needs one.
	if not allow.boughtCash and type(old.boughtCash) == "number" and type(new.cash) == "number" then
		if new.boughtCash == math.min(old.boughtCash, new.cash) then
			new.boughtCash = old.boughtCash
		end
	end
	for k in pairs(Schema.PROTECTED) do
		if not allow[k] and not Schema.equal(old[k], new[k]) then
			return false, "protected field " .. k
		end
	end
	if not allow.bought then
		local before, after = Schema.marks(old), Schema.marks(new)
		for uid, m in pairs(after) do
			if m ~= false and (before[uid] == nil or not Schema.equal(before[uid], m)) then
				return false, "protected field bought (" .. uid .. ")"
			end
		end
		for uid, m in pairs(before) do
			if m ~= false and after[uid] == false then
				return false, "protected field bought cleared (" .. uid .. ")"
			end
		end
	end
	if type(new.boughtCash) == "number" and type(new.cash) == "number" and new.boughtCash > new.cash then
		new.boughtCash = new.cash
	end
	-- v6 (M7-R0): after the protected-field check, the store's own rules (Schema.track): powerBest follows power up (never
	-- down), a special that appears in bosses or crate gets its specials entry with the time, and a boss newly PLACED on a spot
	-- counts in book.captured (the manager's "captured", 2026-11-30) in this same mutate. In memory only: the next
	-- save writes it in its one UpdateAsync, like every other change.
	Schema.track(new, os.time(), old)
	if not Schema.equal(old.bosses, new.bosses) or new.spots == nil then
		new.spots = Schema.spotsFrom(new.bosses or {})
	end
	return Schema.validate(new)
end

-- Leaderboards (scripter-leaderboards, 2026-12-01): Session.onEarned(fn(player, n)) after every applied mutate whose cash rose by more
-- than its boughtCash rose, n = (cash rise) - (boughtCash rise). Robux cash (ops.addCash bought = true) raises both alike, so it is
-- never "earned"; a spend gives n <= 0 (the bought-cash rule only lowers boughtCash by at most the spend). A profile swapped in whole
-- (the real record over a temp one) is a commit without a mutate and fires nothing. Listener errors never reach the mutate.
local earnedFns: { (Player, number) -> () } = {}
function Session.onEarned(fn: (Player, number) -> ())
	table.insert(earnedFns, fn)
end
local function earnedBy(old: any, new: any): number
	if typeof(old.cash) ~= "number" or typeof(new.cash) ~= "number" then
		return 0
	end
	local dBought = (if typeof(new.boughtCash) == "number" then new.boughtCash else 0) - (if typeof(old.boughtCash) == "number" then old.boughtCash else 0)
	local n = (new.cash - old.cash) - dBought
	return if n == n and n > 0 and n < math.huge then n else 0
end
local function fireEarned(player: any, n: number)
	for _, fn in ipairs(earnedFns) do
		local ok, err = pcall(fn, player, n)
		if not ok then
			warn("[HFB] Session.onEarned listener error: " .. tostring(err))
		end
	end
end

local function apply(player: any, fn: (any) -> (), allow: any, force: { string }?): boolean
	local p = profiles[player]
	if not p then
		return false
	end
	local new = Schema.copy(p)
	local ok, err = pcall(fn, new)
	if not ok then
		warn("[HFB] Session.mutate: fn errored, nothing applied: " .. tostring(err))
		return false
	end
	local valid, why = prepare(p, new, allow)
	if not valid then
		warn("[HFB] Session.mutate refused, nothing applied: " .. tostring(why))
		return false
	end
	local earned = earnedBy(p, new)
	commit(player, new, force)
	if earned > 0 then
		fireEarned(player, earned)
	end
	return true
end

function Session.mutate(player: Player, fn: (Profile) -> (), token: any?): boolean
	local allow = (token ~= nil and tokens[token]) or {}
	return apply(player, fn :: any, allow)
end

function Session.claim(name: string): any
	assert(CLAIMS[name], "Session.claim: no protected-field owner named " .. tostring(name))
	local t = tokenByName[name]
	if not t then
		t = newproxy(false)
		tokens[t] = CLAIMS[name]
		tokenByName[name] = t
	end
	return t
end

-- Pure ops (for grants inside recordPurchase and for claimed mutates).
Session.ops = {}
function Session.ops.addCash(p: any, n: number, bought: boolean?)
	assert(Net.isNumber(n, 0), "ops.addCash: bad amount")
	p.cash += n
	if bought then
		p.boughtCash += n
	end
end
function Session.ops.spendCash(p: any, n: number): boolean
	if not Net.isNumber(n, 0) or p.cash < n then
		return false
	end
	p.cash -= n
	if p.boughtCash > p.cash then
		p.boughtCash = p.cash
	end
	return true
end
function Session.ops.newUid(p: any, userId: number): string
	local id = ("%d-%d"):format(userId, p.nextUid)
	p.nextUid += 1
	return id
end

-- M1 API --------------------------------------------------------------------------------------------------------------

function Session.get(player: Player): Profile?
	return profiles[player]
end

function Session.set(player: Player, key: string, value: any)
	local p = profiles[player]
	if not p then
		return
	end
	if Schema.PROTECTED[key] then
		warn("[HFB] Session.set refused: " .. key .. " is protected (use its own API)")
		return
	end
	if key == "cash" then
		if not Net.isNumber(value, 0) then
			warn("[HFB] Session.set cash refused: " .. tostring(value))
			return
		end
		local diff = value - p.cash
		if diff > 0 then
			apply(player, function(q)
				Session.ops.addCash(q, diff, false)
			end, {}, { "cash" })
		elseif diff < 0 then
			apply(player, function(q)
				Session.ops.spendCash(q, -diff)
			end, {}, { "cash" })
		else
			fire(player, "cash", p.cash)
		end
		return
	end
	if key == "carry" then
		p.carry = value
		fire(player, key, value)
		return
	end
	if key == "spots" then
		apply(player, function(q)
			q.bosses = Schema.bossesFromSpots(value, q.bosses)
		end, {}, { "spots" })
		return
	end
	apply(player, function(q)
		q[key] = value
	end, {}, { key })
end

function Session.addCash(player: Player, n: number, bought: boolean?): boolean
	if not Net.isNumber(n, 0) then
		return false
	end
	return apply(player, function(q)
		Session.ops.addCash(q, n, bought)
	end, if bought then { boughtCash = true } else {})
end

function Session.spendCash(player: Player, n: number): boolean
	local p = profiles[player]
	if not p or not Net.isNumber(n, 0) or p.cash < n then
		return false
	end
	return apply(player, function(q)
		assert(Session.ops.spendCash(q, n))
	end, {})
end

function Session.addZoneBeaten(player: Player, zone: number): boolean
	if not Net.isInt(zone, 1, Config.Data.LIMITS.zones) then
		return false
	end
	return apply(player, function(q)
		if not table.find(q.zonesBeaten, zone) then
			table.insert(q.zonesBeaten, zone)
			table.sort(q.zonesBeaten)
		end
	end, { zonesBeaten = true })
end

function Session.newUid(player: Player): string?
	local id: string? = nil
	local userId = (player :: any).UserId
	local ok = apply(player, function(q)
		id = Session.ops.newUid(q, userId)
	end, { nextUid = true })
	return if ok then id else nil
end

-- Fresh profile for this player (the Wipe hook). Keeps the keys that must never go back (uids, handled purchases,
-- version); every key is re-sent.
function Session.wipe(player: Player)
	local p = profiles[player]
	if not p then
		return
	end
	local f = Schema.fresh()
	f.nextUid, f.purchases = p.nextUid, Schema.copy(p.purchases)
	f.carry = nil
	local force = {}
	for k in pairs(f) do
		table.insert(force, k)
	end
	table.insert(force, "carry")
	apply(player, function(q)
		for k in pairs(q) do
			q[k] = nil
		end
		for k, v in pairs(f) do
			q[k] = v
		end
	end, ALL, force)
	sendAll(player)
end

function Session.plot(player: Player): Model?
	return plots[player]
end

function Session.isSaving(player: Player): boolean
	local S = sessions[player]
	return S ~= nil and S.state == "live" and S.saving and not S.leaving
end

-- "loading" | "live" | "temp" | "lost" | nil (for checks and the HUD's saving state).
function Session.state(player: Player): string?
	local S = sessions[player]
	return S and S.state
end

function Session.onLeaving(fn: (Player) -> ())
	table.insert(leavingFns, fn)
end

function Session.onJoin(fn: (Player) -> ())
	table.insert(joinFns, fn)
	for pl, S in pairs(sessions) do
		if profiles[pl] and not S.standIn then
			task.spawn(fn, pl)
		end
	end
end

-- Saving --------------------------------------------------------------------------------------------------------------

local function acquire(S: Sess)
	while S.busy do
		table.insert(S.waiters, coroutine.running())
		coroutine.yield()
	end
	S.busy = true
end

local function release(S: Sess)
	S.busy = false
	local nxt = table.remove(S.waiters, 1)
	if nxt then
		task.defer(nxt)
	end
end

-- REL-AN-2: a save problem to Systems/Analytics (ServerIssue, once per player per visit per kind). Fetched when used (Analytics reads
-- this module); never errors, never yields.
local function issue(player: any, kind: string, where: string?)
	pcall(function()
		local m = script.Parent.Parent:FindFirstChild("Systems")
		local a = m and m:FindFirstChild("Analytics")
		if a then
			(require(a) :: any).issue(player, kind, where)
		end
	end)
end

local function lostLock(S: Sess, why: string)
	if S.saving then
		S.saving = false
		S.state = "lost"
		S.why = why
		warn(("[HFB] Session: %d stops saving (%s)"):format(S.userId, why))
		issue(S.player, "stopsSaving", why)
		notice(S.player, "notSaving")
		sendChanged(S.player, { saving = false })
	end
end

-- opts: { reason, release?, purchase? = { id, grant } }. Returns (ok, status).
local function save(player: any, opts: { [string]: any }): (boolean, string)
	local S = sessions[player]
	if not S or not profiles[player] then
		return false, "noProfile"
	end
	if not S.saving then
		return false, "notSaving"
	end
	acquire(S)
	local result: { any } = {}
	local okBody, errBody = pcall(function()
		if not S.saving or sessions[player] ~= S then
			result = { false, "notSaving" }
			return
		end
		local p = profiles[player]
		local rec = Schema.toRecord(p)
		local valid, why = Schema.validate(rec)
		if not valid then
			warn("[HFB] Session.save: record invalid, not written: " .. tostring(why))
			result = { false, "invalid" }
			return
		end
		local purchase = opts.purchase
		if purchase and table.find(p.purchases, purchase.id) then
			result = { true, "liveAlready" }
			return
		end
		local status = "error"
		local userId = S.userId
		local function transform(old: any): (any, any)
			status = "error"
			if old ~= nil then
				if type(old) ~= "table" then
					status = "corrupt"
					return nil
				end
				if (tonumber(old.version) or 1) > Schema.VERSION then
					status = "newer"
					return nil
				end
				local lk = old.lock
				if type(lk) ~= "table" or lk.server ~= SERVER_ID then
					status = "lockLost"
					return nil
				end
			end
			local out = Schema.copy(rec)
			if purchase then
				if old ~= nil and type(old.purchases) == "table" and table.find(old.purchases, purchase.id) then
					status = "alreadyInRecord" -- a retried call had committed it
					return nil
				end
				local okG, errG = pcall(purchase.grant, out)
				if not okG then
					warn("[HFB] Session.recordPurchase: grant errored: " .. tostring(errG))
					status = "grantError"
					return nil
				end
				if out.boughtCash > out.cash then
					out.boughtCash = out.cash
				end
				table.insert(out.purchases, purchase.id)
				while #out.purchases > Config.Data.PURCHASES_KEPT do
					table.remove(out.purchases, 1)
				end
				local okV, whyV = Schema.validate(out)
				if not okV then
					warn("[HFB] Session.recordPurchase: granted record invalid: " .. tostring(whyV))
					status = "invalid"
					return nil
				end
			end
			if not opts.release then
				out.lock = { server = SERVER_ID, stamp = os.time() }
			end
			status = "ok"
			if userId > 0 then
				return out, { userId }
			end
			return out
		end
		local okW, errW = S.store:update(S.key, transform)
		if not okW then
			warn(("[HFB] Session.save %d (%s) failed: %s"):format(userId, tostring(opts.reason), tostring(errW)))
			issue(S.player, "saveFailed", tostring(opts.reason))
			result = { false, "error" }
			return
		end
		if status == "ok" or status == "alreadyInRecord" then
			S.lastSave = os.clock()
			if purchase then
				-- The record holds the grant: the live profile gets it now, before the next write builds its record.
				local applied = apply(player, function(q)
					purchase.grant(q)
					table.insert(q.purchases, purchase.id)
					while #q.purchases > Config.Data.PURCHASES_KEPT do
						table.remove(q.purchases, 1)
					end
				end, ALL)
				if not applied then
					warn(("[HFB] Session.recordPurchase: %s saved but not applied live; keeping the id"):format(purchase.id))
					apply(player, function(q)
						table.insert(q.purchases, purchase.id)
					end, ALL)
				end
			end
			result = { true, status }
			return
		end
		if status == "lockLost" or status == "newer" or status == "corrupt" then
			lostLock(S, status)
		end
		result = { false, status }
	end)
	release(S)
	if not okBody then
		warn("[HFB] Session.save errored: " .. tostring(errBody))
		return false, "error"
	end
	return result[1] :: boolean, result[2] :: string
end

function Session.save(player: Player, reason: string?): (boolean, string?)
	return save(player, { reason = reason or "manual" })
end

-- Loading -------------------------------------------------------------------------------------------------------------

-- One load attempt on (store, key) as server `sid`. Returns (status, record-without-lock?). Writes only on "ok"
-- (taking the lock); a locked, newer, corrupt, invalid or unmigratable record is never written over.
local function loadOnce(store: any, key: string, userId: number, sid: string, lease: number?): (string, any)
	local status, loaded = "error", nil
	local leaseS = lease or Config.Data.LOCK_LEASE_S
	local function transform(old: any): (any, any)
		status, loaded = "error", nil
		local rec
		if old == nil then
			rec = Schema.fresh()
		else
			if type(old) ~= "table" then
				status = "corrupt"
				return nil
			end
			if (tonumber(old.version) or 1) > Schema.VERSION then
				status = "newer"
				return nil
			end
			local lk = old.lock
			if type(lk) == "table" and lk.server ~= sid and os.time() - (tonumber(lk.stamp) or 0) < leaseS then
				status = "locked"
				return nil
			end
			local okM, r = pcall(Migrations.run, Schema.copy(old), Schema.VERSION)
			if not okM then
				warn("[HFB] Session.load: migration failed: " .. tostring(r))
				status = "migrate"
				return nil
			end
			rec = Schema.reconcile(r)
		end
		rec.lock = nil
		local okV, why = Schema.validate(rec)
		if not okV then
			warn("[HFB] Session.load: stored record invalid, kept as is: " .. tostring(why))
			status = "invalid"
			return nil
		end
		loaded = Schema.copy(rec)
		rec.lock = { server = sid, stamp = os.time() }
		status = "ok"
		if userId > 0 then
			return rec, { userId }
		end
		return rec
	end
	local okW, err = store:update(key, transform)
	if not okW then
		warn(("[HFB] Session.load %d failed: %s"):format(userId, tostring(err)))
		return "error", nil
	end
	return status, loaded
end

local NO_RETRY = { newer = true, corrupt = true, invalid = true, migrate = true }

local function runJoinFns(player: any)
	for _, fn in ipairs(joinFns) do
		task.spawn(fn, player)
	end
end

local function install(S: Sess, prof: any)
	prof.spots = Schema.spotsFrom(prof.bosses)
	prof.carry = nil
	profiles[S.player] = prof
	S.profile = prof
end

-- Background retry for a temp profile (M2-02 S2): swaps the real profile in when the lock frees.
local function retryInBackground(S: Sess)
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < Config.Data.BG_RETRY_FOR_S do
			task.wait(Config.Data.BG_RETRY_S)
			if sessions[S.player] ~= S or S.leaving or S.state ~= "temp" then
				return
			end
			local status, rec = loadOnce(S.store, S.key, S.userId, SERVER_ID)
			if status == "ok" and sessions[S.player] == S and not S.leaving and S.state == "temp" then
				rec.spots = Schema.spotsFrom(rec.bosses)
				rec.carry = nil
				S.state, S.saving, S.lastSave = "live", true, os.clock()
				local force = {}
				for k in pairs(rec) do
					table.insert(force, k)
				end
				commit(S.player, rec, force)
				sendAll(S.player)
				print(("[HFB] Session: %d real profile loaded after a temp profile"):format(S.userId))
				return
			elseif status == "ok" then
				-- took the lock but the session moved on: let it go again
				S.store:update(S.key, function(old)
					if type(old) == "table" and type(old.lock) == "table" and old.lock.server == SERVER_ID then
						old.lock = nil
						return old
					end
					return nil
				end)
				return
			elseif NO_RETRY[status] then
				return
			end
		end
	end)
end

-- M5 G2: Studio only. Workspace.HFB_AgentGuard = unix expiry, armed by the DevSync loader on every studio/checks/ run
-- and by GateRun (cleared at the end of an agent's run with the other HFB_ attributes). While it is armed a join never
-- loads the REAL store (STORE_BASE "Players"); a check store (GateStandIn, PlayersCheck) is unaffected.
function Session.agentGuarded(): boolean
	if not RunService:IsStudio() or Config.Data.STORE_BASE ~= "Players" then
		return false
	end
	local g = TestHooks.get("AgentGuard")
	return type(g) == "number" and g > os.time()
end

-- Loads (or makes) the session for a player or stand-in. Yields.
local function join(player: any, standIn: boolean)
	if sessions[player] then
		return
	end
	local userId = player.UserId
	local S: Sess = {
		player = player,
		userId = userId,
		key = Store.key(userId),
		store = Store.forUser(userId),
		state = "loading",
		saving = false,
		leaving = false,
		standIn = standIn,
		profile = nil,
		lastSave = os.clock(),
		busy = false,
		waiters = {},
		pendingHooks = {},
		why = nil,
	}
	sessions[player] = S
	local status, rec = "off", nil
	if TestHooks.get("SaveOff") == true then
		status = "off"
	elseif Session.agentGuarded() then
		-- M5 G2 (the manager's profile guard): an agent's check ran in the last 30 min, so this play session is an
		-- agent's: the real Players store is never read or written (temp profile). The manager's own play has no guard.
		status = "off"
		print(("[HFB] Session: %d agent guard on: temp profile, the %s store is not read or written"):format(userId, Store.storeName()))
	else
		-- Studio only: a play session's first load takes a lock left by an earlier play session on this machine
		-- (a stopped test that never released it); checks set STUDIO_TAKE_LOCK_ON_JOIN = false to test real locks.
		local lease = nil
		if RunService:IsStudio() and Config.Data.STUDIO_TAKE_LOCK_ON_JOIN and not standIn then
			lease = 0
		end
		for i = 1, Config.Data.LOAD_TRIES do
			status, rec = loadOnce(S.store, S.key, userId, SERVER_ID, lease)
			if status == "ok" or NO_RETRY[status] or sessions[player] ~= S or S.leaving then
				break
			end
			if i < Config.Data.LOAD_TRIES then
				task.wait(Config.Data.LOAD_GAP_S)
			end
		end
	end
	if status == "ok" then
		install(S, rec)
		S.state, S.saving = "live", true
	else
		install(S, Schema.fresh())
		S.state, S.saving, S.why = "temp", false, status
		if status ~= "off" then
			warn(("[HFB] Session: %d gets a temp profile (%s); nothing is saved"):format(userId, status))
			issue(player, "tempProfile", status)
			notice(player, "notSaving")
			if status == "locked" or status == "error" then
				retryInBackground(S)
			end
		end
	end
	S.lastSave = os.clock()
	sendAll(player)
	for _, fn in ipairs(S.pendingHooks) do
		task.spawn(fn, player)
	end
	S.pendingHooks = {}
	if not standIn and S.leaving == false then
		runJoinFns(player)
	end
end

-- Leaving -------------------------------------------------------------------------------------------------------------

-- The leave path: counted in flight from its first line (the shutdown wait sees it even while it waits behind a
-- running save), decremented on every return. Returns the final write's status.
-- M6-SAVE-FIX (audit A1): `onRelease` (the player is really going: PlayerRemoving, a stand-in's removal) frees the
-- plot. It runs ONCE, after the onLeaving hooks and BEFORE the final write, so a joiner never waits on a DataStore
-- write for a plot. No onLeaving hook reads the plot (Analytics sessionEnd, Boosts.leaveSettle -> Income.settleAt,
-- Carry.lose: profile only; checked 2026-11-29), and the plot is not part of the saved record. A leaver still loading
-- has no profile, so no system has acted on its plot (join fns never run once leaving): it frees the plot at once.
-- The Leave test hook passes no onRelease (its Rejoin keeps the plot).
local function leave(player: any, reason: string, onRelease: (() -> ())?): string
	inflight += 1
	local status = "none"
	local released = false
	local function releaseNow()
		if released or not onRelease then
			return
		end
		released = true
		local okR, errR = pcall(onRelease)
		if not okR then
			warn("[HFB] Session leave: plot release errored: " .. tostring(errR))
		end
	end
	local ok, err = pcall(function()
		local S = sessions[player]
		if not S then
			releaseNow()
			return
		end
		if S.leaving then
			releaseNow() -- the other leave (shutdown) may be inside its write: the plot is not part of it
			local t0 = os.clock()
			while sessions[player] == S and os.clock() - t0 < Config.Data.SHUTDOWN_BUDGET_S do
				task.wait(0.1)
			end
			-- PlayerRemoving's leave and BindToClose's both reach here on a Studio stop (no order is documented):
			-- report the leave that ran, not "already" (which the shutdown count read as a failure).
			status = S.finalStatus or "already"
			return
		end
		S.leaving = true
		if S.state == "loading" then
			releaseNow()
		end
		local t0 = os.clock()
		while S.state == "loading" and os.clock() - t0 < 30 do
			task.wait(0.1)
		end
		for _, fn in ipairs(leavingFns) do
			local okF, errF = pcall(fn, player)
			if not okF then
				warn("[HFB] Session.onLeaving fn errored: " .. tostring(errF))
			end
		end
		if profiles[player] then
			apply(player, function(q)
				q.leftAt = math.max(0, workspace:GetServerTimeNow())
			end, ALL)
		end
		releaseNow() -- before the yielding write (A1)
		if S.saving then
			local okS, st = save(player, { reason = reason, release = true })
			status = if okS then "saved" else ("failed:" .. tostring(st))
		else
			status = "notSaving:" .. tostring(S.state)
		end
		S.finalStatus = status
		sessions[player] = nil
		profiles[player] = nil
	end)
	releaseNow() -- an errored leave still frees the plot
	inflight -= 1
	if not ok then
		warn("[HFB] Session leave errored: " .. tostring(err))
		status = "error"
	end
	return status
end

-- Every session's leave in parallel; waits for every leave in flight (also ones PlayerRemoving started) up to the
-- budget. Returns { players, saved, failed, seconds, left }.
local function shutdownAll(): { [string]: any }
	local t0 = os.clock()
	local results: { [string]: string } = {}
	local n = 0
	for pl, S in pairs(sessions) do
		n += 1
		task.spawn(function()
			results[tostring(S.userId)] = leave(pl, "shutdown")
		end)
	end
	task.wait()
	while inflight > 0 and os.clock() - t0 < Config.Data.SHUTDOWN_BUDGET_S do
		task.wait(0.1)
	end
	local saved, failed = 0, 0
	for _, st in pairs(results) do
		if st == "saved" then
			saved += 1
		else
			failed += 1
		end
	end
	return { players = n, saved = saved, failed = failed, seconds = os.clock() - t0, left = inflight, results = results }
end

-- Purchases ----------------------------------------------------------------------------------------------------------

local core = {}
function core.isLive(player: any): boolean
	local S = sessions[player]
	return S ~= nil and S.state == "live" and S.saving and not S.leaving and profiles[player] ~= nil
end
function core.isPresent(player: any): boolean
	return profiles[player] ~= nil
end
function core.profile(player: any): any
	return profiles[player]
end
core.save = save
Purchases.init(core)

function Session.recordPurchase(player: Player, purchaseId: string, grant: (Profile) -> ()): string
	return Purchases.record(player, purchaseId, grant :: any)
end

-- Stand-in second player (Studio only; M2-02 S9): user id <= 0, memory store only, never a DataStore.
function Session.standIn(userId: number): any
	assert(RunService:IsStudio(), "Session.standIn is Studio only")
	assert(Net.isInt(userId) and userId <= 0, "Session.standIn: user id must be <= 0")
	local fake = { UserId = userId, Name = "StandIn" .. tostring(-userId), Parent = nil }
	join(fake, true)
	return fake
end
-- onRelease (Plots.seam.removePlayer's plot release) runs before the final write, as for a real player (A1).
function Session.removeStandIn(fake: any, onRelease: (() -> ())?): string
	assert(RunService:IsStudio(), "Session.removeStandIn is Studio only")
	return leave(fake, "standInLeave", onRelease)
end

-- Plot and spawn (M1; M6-SAVE-FIX A1: release before the final write, a joiner waits for a plot or is kicked) --------

-- One claim attempt. Never yields (find and set in one step, so two joiners cannot take the same plot).
-- Returns "ok" | "none" (every plot owned) | "noPlots" (Workspace.Plots missing).
local function claimPlot(player: any): string
	local root = workspace:FindFirstChild("Plots")
	if not root then
		return "noPlots"
	end
	local list = {}
	for _, m in ipairs(root:GetChildren()) do
		if m:IsA("Model") and typeof(m:GetAttribute("PlotId")) == "number" then
			table.insert(list, m)
		end
	end
	table.sort(list, function(a, b)
		return (a:GetAttribute("PlotId") :: number) < (b:GetAttribute("PlotId") :: number)
	end)
	-- Fill order 1, 8, 4, 5, 2, 7, 3, 6 (Systems/Plots.pick, M2-15); lowest free id if Plots is not there.
	local okP, PlotsMod = pcall(require, game:GetService("ServerScriptService").Systems.Plots)
	local pick = okP and type(PlotsMod) == "table" and PlotsMod.pick and PlotsMod.pick(list) or nil
	for _, m in ipairs(if pick then { pick } else list) do
		if (m:GetAttribute("OwnerUserId") or 0) == 0 then
			m:SetAttribute("OwnerUserId", player.UserId)
			plots[player] = m :: Model
			return "ok"
		end
	end
	return "none"
end

-- Players whose PlayerRemoving ran (weak keys): a joiner still waiting for a plot sees it even before Parent is nil.
local removed: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- A real player who left (a check's fake joiner sets .gone = true).
local function isGone(player: any): boolean
	if removed[player] then
		return true
	end
	if typeof(player) == "Instance" then
		return player.Parent ~= Players
	end
	return type(player) == "table" and player.gone == true
end

-- Claims a plot, waiting for one to free (a leaver frees its plot before its final write) up to PLOT_WAIT_S.
-- Yields. Returns "ok" | "full" (none freed in time) | "gone" (the joiner left while waiting) | "noPlots".
local function assignPlot(player: any): string
	local t0 = os.clock()
	local waited = false
	while true do
		if isGone(player) then
			return "gone"
		end
		local st = claimPlot(player)
		if st == "ok" then
			if waited then
				print(("[HFB] Session: %s got a plot after waiting %.1f s"):format(tostring(player.Name), os.clock() - t0))
			end
			return "ok"
		elseif st == "noPlots" then
			warn("[HFB] Session: Workspace.Plots missing; no plot for " .. tostring(player.Name))
			return "noPlots"
		end
		if os.clock() - t0 >= Config.Data.PLOT_WAIT_S then
			warn(("[HFB] Session: no free plot for %s after %.0f s"):format(tostring(player.Name), Config.Data.PLOT_WAIT_S))
			return "full"
		end
		waited = true
		task.wait(Config.Data.PLOT_POLL_S)
	end
end

-- Frees the player's plot (idempotent): OwnerUserId back to 0 if it is still theirs.
local function releasePlot(player: any)
	local plot = plots[player]
	if plot and plot:GetAttribute("OwnerUserId") == player.UserId then
		plot:SetAttribute("OwnerUserId", 0)
	end
	plots[player] = nil
end

local function toSpawn(player: Player, character: Model)
	local plot = plots[player]
	local sp = plot and plot:FindFirstChild("SpawnPoint")
	if not (sp and sp:IsA("BasePart")) then
		return
	end
	local hrp = character:WaitForChild("HumanoidRootPart", 5)
	local hum = character:WaitForChild("Humanoid", 5) :: Humanoid?
	if not hrp or not hum or character.Parent == nil then
		return
	end
	local lift = sp.Size.Y / 2 + hum.HipHeight + (hrp :: BasePart).Size.Y / 2
	if hum.RigType == Enum.HumanoidRigType.R6 then
		lift = sp.Size.Y / 2 + 3
	end
	task.defer(function()
		if character.Parent then
			character:PivotTo(sp.CFrame + Vector3.new(0, lift, 0))
		end
	end)
end

local joining: { [any]: boolean } = {}

local function onPlayerAdded(player: Player)
	if sessions[player] or plots[player] or joining[player] then
		return
	end
	joining[player] = true
	charConns[player] = player.CharacterAdded:Connect(function(c)
		toSpawn(player, c)
	end)
	local st = assignPlot(player) -- yields only while every plot is owned
	joining[player] = nil
	if st == "gone" or removed[player] then
		releasePlot(player) -- (a no-op unless the claim and the leave crossed)
		return -- PlayerRemoving already ran (nothing loaded, nothing to save)
	end
	if st == "full" then
		-- No plot within PLOT_WAIT_S: a clear line and a rejoin beat a session where every action is refused.
		local line = Skin.get("Names.ui.reasons.serverFull")
		player:Kick(if type(line) == "string" then line else nil)
		return
	end
	if player.Character then
		toSpawn(player, player.Character)
	end
	join(player, false)
end

local function onPlayerRemoving(player: Player)
	removed[player] = true
	joining[player] = nil
	leave(player, "leave", function()
		releasePlot(player)
	end)
	releasePlot(player) -- idempotent (a leave that had no session)
	local c = charConns[player]
	if c then
		c:Disconnect()
	end
	charConns[player] = nil
end

-- Test hooks (Studio only) --------------------------------------------------------------------------------------------

-- Applies fn to every real player with a profile now, and to each still loading as soon as it loads.
local function forPlayers(fn: (any) -> ())
	for pl, S in pairs(sessions) do
		if not S.standIn then
			if profiles[pl] then
				task.spawn(fn, pl)
			elseif S.state == "loading" then
				table.insert(S.pendingHooks, fn)
			end
		end
	end
end

local function hookNumber(name: string, key: string, lo: number, hi: number, int: boolean)
	TestHooks.onSet(name, function(v)
		if not Net.isNumber(v, lo, hi) then
			warn(("[HFB] hook %s ignored: %s"):format(name, tostring(v)))
			return
		end
		local value = if int then math.floor(v) else v
		local S = Session :: any
		S._lastStateHook = S._lastStateHook or {}
		S._lastStateHook[key] = value -- Tutorial's TutorialReset applies these again to its fresh profile (Studio only)
		forPlayers(function(p)
			Session.set(p, key, value)
		end)
	end)
end

local function startHooks()
	hookNumber("SetPower", "power", 0, 1e15, false)
	hookNumber("SetCash", "cash", 0, 1e15, false)
	hookNumber("SetStrength", "strengthLevel", 1, Config.Bag.STRENGTH_MAX, true)
	hookNumber("SetSpeed", "speedLevel", 1, Config.Bag.SPEED_MAX, true)
	TestHooks.onSet("SetBoughtCash", function(v)
		if not Net.isNumber(v, 0, 1e15) then
			return
		end
		forPlayers(function(p)
			apply(p, function(q)
				q.boughtCash = v
				q.cash = math.max(q.cash, v)
			end, ALL)
		end)
	end)
	TestHooks.onSet("Wipe", function(v)
		if v == true then
			forPlayers(function(p)
				Session.wipe(p)
			end)
		end
	end)
	TestHooks.onSet("ForceSave", function(v)
		if v ~= true then
			return
		end
		forPlayers(function(p)
			local ok, st = Session.save(p, "hook")
			TestHooks.reports.save = { userId = p.UserId, ok = ok, status = st, at = os.clock() }
		end)
	end)
	TestHooks.onSet("Leave", function(v)
		if v ~= true then
			return
		end
		for _, p in ipairs(Players:GetPlayers()) do
			task.spawn(function()
				TestHooks.reports.leave = { userId = p.UserId, status = leave(p, "hook"), at = os.clock() }
			end)
		end
	end)
	TestHooks.onSet("Rejoin", function(v)
		if v ~= true then
			return
		end
		for _, p in ipairs(Players:GetPlayers()) do
			if not sessions[p] then
				task.spawn(function()
					join(p, false)
					TestHooks.reports.rejoin = { userId = p.UserId, state = Session.state(p), at = os.clock() }
				end)
			end
		end
	end)
	TestHooks.onSet("Shutdown", function(v)
		if v == true then
			task.spawn(function()
				TestHooks.reports.shutdown = shutdownAll()
			end)
		end
	end)
end

-- Studio only (nil on a live server): replaces zonesBeaten with `list` (ints 1..6) for the SetZonesBeaten hook
-- (M2-10), which otherwise could only add zones through addZoneBeaten. Returns false if the list is invalid.
Session.setZonesBeatenForTest = nil :: any
if RunService:IsStudio() then
	Session.setZonesBeatenForTest = function(player: Player, list: { number }): boolean
		if type(list) ~= "table" then
			return false
		end
		local zs = {}
		for _, z in ipairs(list) do
			if not Net.isInt(z, 1, Config.Data.LIMITS.zones) then
				return false
			end
			if not table.find(zs, z) then
				table.insert(zs, z)
			end
		end
		table.sort(zs)
		return apply(player, function(q)
			q.zonesBeaten = zs
		end, { zonesBeaten = true })
	end
end

-- Studio-only helpers for studio/checks/Saving.lua (raw records in the CURRENT store, a second server's load).
Session._test = nil :: any
if RunService:IsStudio() then
	local T = {}
	T.leave = leave
	T.join = function(p)
		join(p, false)
	end
	T.shutdown = shutdownAll
	T.inflight = function()
		return inflight
	end
	T.serverId = SERVER_ID
	T.store = Store
	T.schema = Schema
	T.migrations = Migrations
	-- A load as another server (a second session): status, and the record only if it took the lock.
	T.tryLoad = function(userId: number, sid: string)
		return loadOnce(Store.forUser(userId), Store.key(userId), userId, sid)
	end
	T.rawRead = function(userId: number)
		assert(Config.Env == "Studio")
		return Store.forUser(userId):read(Store.key(userId))
	end
	T.rawWrite = function(userId: number, rec: any)
		assert(Config.Env == "Studio" and Config.Data.STORE_BASE ~= "Players", "rawWrite only into a check store")
		return Store.forUser(userId):update(Store.key(userId), function()
			return rec
		end)
	end
	T.rawRemove = function(userId: number)
		assert(Config.Env == "Studio" and Config.Data.STORE_BASE ~= "Players", "rawRemove only in a check store")
		return Store.forUser(userId):remove(Store.key(userId))
	end
	-- A crash: the sessions vanish with no write and no release (locks stay as last written).
	-- The check then goes on as a NEW server (a fresh lock id), as a restarted game would.
	T.crash = function(list: { any })
		for _, p in ipairs(list) do
			sessions[p] = nil
			profiles[p] = nil
		end
		SERVER_ID = HttpService:GenerateGUID(false)
		Session.SERVER_ID = SERVER_ID
		T.serverId = SERVER_ID
	end
	T.session = function(p)
		return sessions[p]
	end
	-- M6-SAVE-FIX (A1): the plot seam for checks/SaveFix.lua (fake joiners are tables { UserId, Name, gone? }).
	T.assignPlot = assignPlot
	T.releasePlot = releasePlot
	T.plotOf = function(p)
		return plots[p]
	end
	Session._test = T
end

-- Start ---------------------------------------------------------------------------------------------------------------

local started = false
-- Profile.Settings: music / effects each 0..1 rounded to 0.05; shake / reducedMotion booleans (M3 Feel options). Each
-- field is optional, at least one must be present, a wrong type refuses the whole message (false); the fields not sent
-- keep their saved value. One mutate. Returns whether it was applied.
function Session.applySettings(player: Player, p: any): boolean
	if type(p) ~= "table" then
		return false
	end
	local m, e = p.music, p.effects
	if (m ~= nil and not Net.isNumber(m, 0, 1)) or (e ~= nil and not Net.isNumber(e, 0, 1)) then
		return false
	end
	if (p.shake ~= nil and type(p.shake) ~= "boolean") or (p.reducedMotion ~= nil and type(p.reducedMotion) ~= "boolean") then
		return false
	end
	if m == nil and e == nil and p.shake == nil and p.reducedMotion == nil then
		return false
	end
	return apply(player, function(q)
		local s = q.settings
		q.settings = {
			music = if m ~= nil then math.clamp(math.floor(m / 0.05 + 0.5) * 0.05, 0, 1) else s.music,
			effects = if e ~= nil then math.clamp(math.floor(e / 0.05 + 0.5) * 0.05, 0, 1) else s.effects,
			shake = if p.shake ~= nil then p.shake else s.shake,
			reducedMotion = if p.reducedMotion ~= nil then p.reducedMotion else s.reducedMotion,
		}
	end, {}) ~= false
end

function Session.start()
	if started then
		return
	end
	started = true
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(onPlayerAdded, p)
	end
	game:BindToClose(function()
		local r = shutdownAll()
		local parts = {}
		for id, st in pairs(r.results) do
			table.insert(parts, id .. "=" .. st)
		end
		print(("[HFB] Session shutdown: %d players, %d saved, %d failed, %.1f s (%s)"):format(r.players, r.saved, r.failed, r.seconds, table.concat(parts, " ")))
	end)
	-- Autosave (B9): each live profile every AUTOSAVE_S, which also renews the lock.
	task.spawn(function()
		while true do
			task.wait(1)
			local now = os.clock()
			for pl, S in pairs(sessions) do
				if S.state == "live" and S.saving and not S.leaving and not S.busy and now - S.lastSave >= Config.Data.AUTOSAVE_S then
					S.lastSave = now
					task.spawn(save, pl, { reason = "auto" })
				end
			end
		end
	end)
	-- Profile.Settings (contract C): see Session.applySettings.
	Net.onServerEvent("Profile", "Settings", function(player: Player, p: any)
		Session.applySettings(player, p)
	end)
	startHooks()
end

return Session
