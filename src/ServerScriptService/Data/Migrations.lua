--!strict
-- Data/Migrations: one step per version, Migrations.steps[n] turns a version n record into version n + 1
-- (m2-contract.md section D). Pure: no services, no yields. Steps run in order on load, inside the load's
-- UpdateAsync, so a migrated record is written back with the lock in the same call.
--
-- Rules for a new step (the data-engineer's, for every later schema change):
--   1. Never delete player data in a step: rename by copying the value to the new key, then clearing the old one.
--   2. Bump Schema.VERSION and add the new key to Schema.DEFAULTS in the same change.
--   3. Test it on a Studio check-store record first (studio/checks/Saving.lua phase "c" stands in a v4); never on
--      live data. Before publishing a version bump: the manager shuts down old servers after publishing (a newer
--      record is never written by older code, M2-02 M10, but a player on an old server keeps a temp profile).
--   4. Rollback: DataStore keeps a version per UTC hour for 30 days (ListVersionsAsync / GetVersionAsync); the
--      rollback steps go to manager-todo before the release that carries the bump.
--
-- Version 1 is the first saved version: nothing was saved before M2 (M1 kept profiles in memory). A record without
-- `version` is treated as version 1.
local Migrations = {}

Migrations.steps = {} :: { [number]: (rec: { [string]: any }) -> { [string]: any } }

local function entryOk(e: any, uid: any): boolean
	return type(e) == "table" and type(uid) == "string" and e.uid == uid and type(e.creatureId) == "string" and type(e.level) == "number"
end

-- v1 -> v2 (M3-F8, the manager's "NO STEALING allowed", 2026-11-27; TEAM CALL M3-F8-2). Stealing and the lock shield
-- are gone, so the three keys that only existed for them are dropped: `transferNote` (steal bookkeeping),
-- `shieldReadyAt` (the shield cooldown) and `breakerCharges` (stored Shield Breaker charges; the product is retired and
-- the game was never published, so no player paid for one). The exception to rule 1 above: these keys mean nothing
-- any more. What a player owns is kept:
--   * a "left" note that still carries its boss ({ uid, to, entry }: the thief's write was never confirmed) gives the
--     boss back to this record's crate when the record does not already hold that uid (a possible duplicate in the
--     thief's record is accepted over a possible loss);
--   * a resolved "left" note ({ uid, to }, no entry) means the boss lives in the thief's record now: the uid is taken
--     out of this record's bosses and crate if a stale copy is still there (the v1 load did the same, Schema.dropNoted);
--   * arrival notes ({ uid, from }) only recorded evidence: the boss itself is already in bosses or crate and stays.
Migrations.steps[1] = function(rec: { [string]: any }): { [string]: any }
	local bosses = if type(rec.bosses) == "table" then rec.bosses else nil
	local crate = if type(rec.crate) == "table" then rec.crate else nil
	local function has(uid: string): boolean
		for _, list in ipairs({ bosses or {}, crate or {} }) do
			for _, b in ipairs(list) do
				if type(b) == "table" and b.uid == uid then
					return true
				end
			end
		end
		return false
	end
	local notes = rec.transferNote
	if type(notes) == "table" then
		local gone: { [string]: boolean } = {}
		for _, n in ipairs(notes) do
			if type(n) == "table" and n.to ~= nil and type(n.uid) == "string" then
				if n.entry ~= nil then
					if entryOk(n.entry, n.uid) and not has(n.uid) then
						crate = crate or {}
						rec.crate = crate
						table.insert(crate :: any, { uid = n.entry.uid, creatureId = n.entry.creatureId, level = n.entry.level, bought = n.entry.bought })
					end
				else
					gone[n.uid] = true
				end
			end
		end
		for _, n in ipairs(notes) do
			-- a boss that came back after leaving has a newer unresolved note or no note; never drop a restored one
			if type(n) == "table" and n.to ~= nil and n.entry ~= nil then
				gone[n.uid] = nil
			end
		end
		for _, list in ipairs({ bosses or {}, crate or {} }) do
			for i = #list, 1, -1 do
				local b = list[i]
				if type(b) == "table" and gone[b.uid] then
					table.remove(list, i)
				end
			end
		end
	end
	rec.transferNote = nil
	rec.shieldReadyAt = nil
	rec.breakerCharges = nil
	return rec
end

-- v2 -> v3 (M3-FC-2, m3-feedback-contract.md section 0; design m3-feedback-design.md 3.3 and 5.3). Adds the new keys
-- at their defaults; nothing a player owns changes. The track list is frozen here as it was at v3 (a step is history:
-- a later track is a later step, or the load's reconcile fills it at level 1). Boss entries need nothing: `variant` is
-- optional and no v2 boss has one. The retired steal keys are cleared again in case a v2 record still carries one
-- (a v2 written by code between the bump and the cleanup; none is known, clearing is harmless).
local V3_TRACKS = { "walk", "carry", "focus", "hearts", "mult", "cash", "vault" }
Migrations.steps[2] = function(rec: { [string]: any }): { [string]: any }
	if type(rec.upgrades) ~= "table" then
		local u = {}
		for _, k in ipairs(V3_TRACKS) do
			u[k] = 1
		end
		rec.upgrades = u
	end
	if type(rec.petsShown) ~= "table" then
		rec.petsShown = {}
	end
	rec.transferNote = nil
	rec.shieldReadyAt = nil
	rec.breakerCharges = nil
	return rec
end

-- v3 -> v4 (M5-C-1, m5-contract.md section 0; D 4 to 8). Adds the M5 keys at their defaults (frozen here as they
-- were at v4: a step is history), then three seeds (TEAM CALL M5-C1-4): a player who already placed a boss
-- (flags.FirstBossPlaced, everyone from before M5) never sees the tutorial and gets no first-pad welcome cash; every
-- zone they have beaten a boss from counts as seen (no "NEW ZONE!" card for a zone they walked).
Migrations.steps[3] = function(rec: { [string]: any }): { [string]: any }
	local function default(k: string, v: any)
		if rec[k] == nil then
			rec[k] = v
		end
	end
	default("daily", { lastDay = 0, nextIndex = 1, weeks = 0 })
	default("boosts", {})
	default("groupRewarded", false)
	default("referredBy", 0)
	default("referralWelcomed", false)
	default("referralDone", false)
	default("invites", { total = 0, day = 0, today = 0, lastAt = 0 })
	default("tutorialStep", 0)
	default("tutorialDone", false)
	default("welcomePadCash", false)
	if type(rec.zonesSeen) ~= "table" then
		local seen = {}
		if type(rec.zonesBeaten) == "table" then
			for _, z in ipairs(rec.zonesBeaten) do
				if type(z) == "number" and not table.find(seen, z) then
					table.insert(seen, z)
				end
			end
		end
		rec.zonesSeen = seen
	end
	if type(rec.flags) == "table" and rec.flags.FirstBossPlaced == true then
		rec.tutorialDone = true
		rec.tutorialStep = 14
		rec.welcomePadCash = true
	end
	return rec
end

-- v4 -> v5 (M6-CT-1, m6-contract.md section 0; audit A4). A NO-OP: no key is added, renamed or dropped, and no value changes.
-- The bump exists so that a record which may hold the day-7 special (creatureId Ids.SPECIAL, in bosses or crate) is written as
-- v5, and an older (v4) server reading it answers 'newer' (temp profile, never written: the documented path, Session) instead of
-- 'invalid' because its Ids.parseCreature does not know the id. Rollback note for manager-todo: a place rolled back to v4 code
-- after M6 ships puts every v5 player on a temp profile until the v5 code is back (nothing is lost or overwritten).
Migrations.steps[4] = function(rec: { [string]: any }): { [string]: any }
	return rec
end

-- v5 -> v6 (M7-R0, team/verification/m7-r0-save-v6.md; roadmap section 4). Adds the six v6 keys at their defaults (frozen here
-- as they were at v6: a step is history) and seeds two from what the record already shows. Nothing owned moves or changes:
--   * specials: v5 records a day-7 special ONLY as a boss entry (creatureId "sp_champ", on a spot or in the crate; a carried one
--     is still in the record where it came from, since the carry is never saved). Each special id found there gets ONE entry
--     { got = true, stars = 0 } (got = true: the claim time is not in a v5 record), however many copies the record holds;
--     the boss entries themselves stay exactly where they are (no copy, no removal). A Roo sold before v6 left no trace and
--     gets no entry (no live v5 record exists: the game is unreleased).
--   * powerBest = max(power, Config.Rebirth.REQUIRED[rebirths]) (the Power the last rebirth needed is a Power once held; the
--     table is frozen below as it was at v6).
--   * book.captured is seeded from the bosses ON SPOTS (the manager's rule, 2026-11-30: a creature is in the Book once placed in
--     the base): one entry per creature id, n = how many of it are placed now, first = 0 (before v6: time unknown). The crate
--     is not placed and is not counted. book.beaten is NOT seeded (a bought or a starter boss was never beaten); stats start at 0.
-- Idempotent: every key is set only when missing, a special only when it has no entry, so running the step on its own output
-- (or on a record that already has v6 keys) changes nothing. Rollback note for manager-todo: a place rolled back to v5 code
-- after this ships answers 'newer' for every v6 record (temp profile, nothing written, nothing lost) until v6 code is back.
local V6_SPECIALS = { "sp_champ", "sp_giant", "sp_scrap" }
local V6_STATS = { "wins", "perfects", "counters", "carries", "titans", "underdogs", "meterFills", "giantWins" }
local V6_REBIRTH_REQUIRED = { 10e6, 16e6, 25e6, 40e6, 65e6, 100e6, 160e6, 250e6, 400e6, 650e6 }
Migrations.steps[5] = function(rec: { [string]: any }): { [string]: any }
	if rec.specials == nil then
		rec.specials = {}
	end
	if rec.events == nil then
		rec.events = {}
	end
	if rec.offers == nil then
		rec.offers = {}
	end
	if rec.book == nil then
		local captured = {}
		if type(rec.bosses) == "table" then
			for _, b in ipairs(rec.bosses) do
				if type(b) == "table" and type(b.creatureId) == "string" then
					local e = captured[b.creatureId]
					if e then
						e.n += 1
					else
						captured[b.creatureId] = { first = 0, n = 1 }
					end
				end
			end
		end
		rec.book = { captured = captured, beaten = {} }
	end
	if rec.stats == nil then
		local s = {}
		for _, k in ipairs(V6_STATS) do
			s[k] = 0
		end
		rec.stats = s
	end
	if rec.powerBest == nil then
		local best = if type(rec.power) == "number" and rec.power == rec.power and rec.power >= 0 then rec.power else 0
		local n = rec.rebirths
		if type(n) == "number" and n >= 1 and n % 1 == 0 then
			local need = V6_REBIRTH_REQUIRED[math.min(n, #V6_REBIRTH_REQUIRED)]
			if need and need > best then
				best = need
			end
		end
		rec.powerBest = best
	end
	if type(rec.specials) == "table" then
		for _, list in ipairs({ rec.bosses, rec.crate }) do
			if type(list) == "table" then
				for _, b in ipairs(list) do
					if type(b) == "table" and table.find(V6_SPECIALS, b.creatureId) and rec.specials[b.creatureId] == nil then
						rec.specials[b.creatureId] = { got = true, stars = 0 }
					end
				end
			end
		end
	end
	return rec
end

-- v6 -> v7 (PTR-1, requirements/playtime-rewards.md 4.3; scripter-playtime 2026-12-01). Adds `playtime` at its default (frozen
-- here as it was at v7: a step is history). Nothing deleted, nothing renamed, no other value touched. day = 0 means "no day yet":
-- the first tick of Systems/PlaytimeRewards moves it to today with nothing to carry over. Idempotent (a record that already has
-- `playtime` keeps it). Why a bump and not reconcile: Schema.reconcile drops unknown keys, so a v6 server would delete `playtime`;
-- with v7 a v6 server answers 'newer' for the record (temp profile, never written). Rollback note for manager-todo: a place rolled
-- back to v6 code after this ships puts every v7 player on a temp profile until v7 code is back (nothing lost or overwritten).
Migrations.steps[6] = function(rec: { [string]: any }): { [string]: any }
	if rec.playtime == nil then
		rec.playtime = { day = 0, seconds = 0, claimed = 0 }
	end
	return rec
end

-- Runs every step from the record's version up to `target`. Errors (the load then keeps a temp profile and writes
-- nothing) when a step is missing or the record is newer than `target`.
function Migrations.run(rec: { [string]: any }, target: number): { [string]: any }
	local v = rec.version
	if v == nil then
		v = 1
	end
	assert(type(v) == "number" and v % 1 == 0 and v >= 1, "Migrations: bad version " .. tostring(v))
	assert(v <= target, ("Migrations: record version %d is newer than this code (%d)"):format(v, target))
	while v < target do
		local step = Migrations.steps[v]
		assert(step, ("Migrations: no step from version %d"):format(v))
		rec = step(rec)
		v += 1
		rec.version = v
	end
	rec.version = v
	return rec
end

return Migrations
