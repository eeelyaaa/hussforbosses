--!strict
-- Data/Referrals: the invite inbox (M5-R-1; m5-design.md 5.3; vault/roblox-docs/social-rewards-policy.md 2026-11-28).
-- One small record per INVITER in the DataStore "HFB_<Env>_Referrals" (Config.Rewards.INVITE.STORE_BASE), key
-- "inviter_<userId>" (the user id stays a plain substring of the key, so a right-to-erasure request for the inviter
-- matches it). The invitee's server writes a credit here; the inviter's server (same server, another one, or later)
-- takes it and grants. Every write is one UpdateAsync with retries (Config.Data.WRITE_TRIES / WRITE_BACKOFF_S); the
-- transforms are pure (UpdateAsync may call them more than once).
--
-- Record: { v = 1, pending = { { invitee: number, at: number } }, seen = { number } }
--   pending  credits not yet granted, oldest first, at most INVITE.INBOX_MAX (deduped by invitee)
--   seen     the last INVITE.SEEN_MAX invitee ids ever taken: an invitee credits an inviter once for life even if the
--            invitee's own save rolls back after the write (their referralDone flag is the first guard)
-- Note for erasure: a record also holds invitee user ids; a request for an INVITEE does not match this key (manual).
--
-- API (server only; every call yields):
--   Referrals.push(inviterId, inviteeId, at) -> "added" | "dup" | "full" | "error"
--   Referrals.peek(inviterId) -> (ok, pendingCount)          GetAsync (the 4 s cache is fine for a 120 s poll)
--   Referrals.take(inviterId, n) -> (ok, { entry }, remaining)  moves up to n oldest entries to `seen`
--   Referrals.restore(inviterId, entry) -> boolean           puts a taken entry back (its grant failed)
-- Studio only: Referrals.forceMemory (checks: an in-memory table, no DataStore), Referrals.failNext(n),
--   Referrals.clear(inviterId), Referrals.read(inviterId). Memory is also used for inviter ids <= 0 and while
--   HFB_SaveOff is set (no DataStore traffic when saving is off).
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local TestHooks = require(Shared.TestHooks)

local Referrals = {}
Referrals.forceMemory = false
Referrals.stats = { pushes = 0, takes = 0, peeks = 0, restores = 0, errors = 0 }

local memory: { [string]: any } = {}
local failures = 0

function Referrals.storeName(): string
	return ("HFB_%s_%s"):format(Config.Env, Config.Rewards.INVITE.STORE_BASE)
end

function Referrals.key(inviterId: number): string
	return Config.Rewards.INVITE.KEY_PREFIX .. tostring(inviterId)
end

function Referrals.failNext(n: number)
	assert(RunService:IsStudio(), "Referrals.failNext is Studio only")
	failures = n
end

local function useMemory(inviterId: number): boolean
	if not RunService:IsStudio() then
		return false
	end
	return Referrals.forceMemory == true or inviterId <= 0 or TestHooks.get("SaveOff") == true
end

local function copy(v: any): any
	if type(v) ~= "table" then
		return v
	end
	local t = {}
	for k, x in pairs(v) do
		t[k] = copy(x)
	end
	return t
end

local function isId(x: any): boolean
	return typeof(x) == "number" and x == x and x % 1 == 0 and x ~= 0 and math.abs(x) <= 1e15
end

-- Any stored value -> a clean record (bad entries dropped). Pure.
local function norm(old: any): any
	local out = { v = 1, pending = {}, seen = {} }
	if type(old) ~= "table" then
		return out
	end
	local have: { [number]: boolean } = {}
	if type(old.seen) == "table" then
		for _, id in ipairs(old.seen) do
			if isId(id) and not have[id] then
				have[id] = true
				table.insert(out.seen, id)
			end
		end
	end
	local inPending: { [number]: boolean } = {}
	if type(old.pending) == "table" then
		for _, e in ipairs(old.pending) do
			if type(e) == "table" and isId(e.invitee) and not have[e.invitee] and not inPending[e.invitee] then
				inPending[e.invitee] = true
				local at = if typeof(e.at) == "number" and e.at == e.at and e.at >= 0 then e.at else 0
				table.insert(out.pending, { invitee = e.invitee, at = at })
			end
		end
	end
	return out
end
Referrals._norm = norm

local function remember(rec: any, id: number)
	table.insert(rec.seen, id)
	while #rec.seen > Config.Rewards.INVITE.SEEN_MAX do
		table.remove(rec.seen, 1)
	end
end

-- One UpdateAsync (or the memory table) with retries. transform(record) -> record to write, or nil to write nothing.
local function update(inviterId: number, transform: (any) -> any): boolean
	local key = Referrals.key(inviterId)
	local tries = Config.Data.WRITE_TRIES
	for i = 1, tries do
		local failed = false
		if failures > 0 then
			failures -= 1
			failed = true
		elseif useMemory(inviterId) then
			local new = transform(norm(copy(memory[key])))
			if new ~= nil then
				memory[key] = copy(new)
			end
			return true
		else
			local ok = pcall(function()
				local ds = DataStoreService:GetDataStore(Referrals.storeName())
				ds:UpdateAsync(key, function(old: any)
					return transform(norm(old))
				end)
			end)
			if ok then
				return true
			end
			failed = true
		end
		if failed and i < tries then
			task.wait(Config.Data.WRITE_BACKOFF_S[i] or 2)
		end
	end
	Referrals.stats.errors += 1
	return false
end

local function read(inviterId: number): (boolean, any)
	local key = Referrals.key(inviterId)
	if failures > 0 then
		failures -= 1
		Referrals.stats.errors += 1
		return false, nil
	end
	if useMemory(inviterId) then
		return true, norm(copy(memory[key]))
	end
	local ok, v = pcall(function()
		return DataStoreService:GetDataStore(Referrals.storeName()):GetAsync(key)
	end)
	if not ok then
		Referrals.stats.errors += 1
		return false, nil
	end
	return true, norm(v)
end

function Referrals.push(inviterId: number, inviteeId: number, at: number): string
	if not isId(inviterId) or not isId(inviteeId) or inviterId == inviteeId then
		return "error"
	end
	Referrals.stats.pushes += 1
	local status = "error"
	local ok = update(inviterId, function(rec: any): any
		status = "error"
		if table.find(rec.seen, inviteeId) then
			status = "dup"
			return nil
		end
		for _, e in ipairs(rec.pending) do
			if e.invitee == inviteeId then
				status = "dup"
				return nil
			end
		end
		if #rec.pending >= Config.Rewards.INVITE.INBOX_MAX then
			status = "full"
			return nil
		end
		table.insert(rec.pending, { invitee = inviteeId, at = at })
		status = "added"
		return rec
	end)
	return if ok then status else "error"
end

function Referrals.peek(inviterId: number): (boolean, number)
	if not isId(inviterId) then
		return false, 0
	end
	Referrals.stats.peeks += 1
	local ok, rec = read(inviterId)
	if not ok then
		return false, 0
	end
	return true, #rec.pending
end

function Referrals.take(inviterId: number, n: number): (boolean, { any }, number)
	if not isId(inviterId) or typeof(n) ~= "number" or n < 1 then
		return false, {}, 0
	end
	Referrals.stats.takes += 1
	local taken: { any } = {}
	local remaining = 0
	local ok = update(inviterId, function(rec: any): any
		taken = {}
		remaining = #rec.pending
		if #rec.pending == 0 then
			return nil
		end
		while #taken < n and #rec.pending > 0 do
			local e = table.remove(rec.pending, 1)
			table.insert(taken, e)
			remember(rec, e.invitee)
		end
		remaining = #rec.pending
		return rec
	end)
	if not ok then
		return false, {}, 0
	end
	return true, taken, remaining
end

function Referrals.restore(inviterId: number, entry: any): boolean
	if not isId(inviterId) or type(entry) ~= "table" or not isId(entry.invitee) then
		return false
	end
	Referrals.stats.restores += 1
	return update(inviterId, function(rec: any): any
		local i = table.find(rec.seen, entry.invitee)
		if i then
			table.remove(rec.seen, i)
		end
		for _, e in ipairs(rec.pending) do
			if e.invitee == entry.invitee then
				return rec
			end
		end
		table.insert(rec.pending, 1, { invitee = entry.invitee, at = entry.at or 0 })
		return rec
	end)
end

-- Studio only (checks): the record as stored, and removing it.
function Referrals.read(inviterId: number): (boolean, any)
	assert(RunService:IsStudio(), "Referrals.read is Studio only")
	return read(inviterId)
end

function Referrals.clear(inviterId: number): boolean
	assert(RunService:IsStudio(), "Referrals.clear is Studio only")
	local key = Referrals.key(inviterId)
	if useMemory(inviterId) then
		memory[key] = nil
		return true
	end
	return (pcall(function()
		DataStoreService:GetDataStore(Referrals.storeName()):RemoveAsync(key)
	end))
end

return Referrals
