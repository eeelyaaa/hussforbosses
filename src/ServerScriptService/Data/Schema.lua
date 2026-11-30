--!strict
-- Data/Schema: the saved record, version 5 (m2-contract.md section D; v1 -> v2 in Data/Migrations, M3-F8; v2 -> v3,
-- M3-FC-2: `upgrades`, `petsShown`, the boss entry's optional `variant`, m3-feedback-contract.md section 0; v3 -> v4,
-- M5-C-1: daily, boosts, group, referral, invites, tutorial, zonesSeen, m5-contract.md section 0; v4 -> v5, M6-CT-1: no new key,
-- the bump marks records that may hold the day-7 special Ids.SPECIAL, m6-contract.md section 0). Pure: no services, no yields.
-- v3 ids and caps are read at call time from Ids.UPGRADE_TRACKS_NEW, Config.Training.TRACKS[k].max, Ids.PETS,
-- Config.Pets.FOLLOW_MAX and Ids.VARIANTS (M3-FC-1); no number is copied here.
-- The runtime profile is the record minus `lock`, plus two runtime-only keys the M1 systems use (`carry`, `spots`),
-- which are never saved. Content is saved by id only (creature ids `z<zone>_t<tier>`, uids, purchase ids).
--
-- Schema.VERSION / Schema.DEFAULTS are read at call time, so the migration check can stand in a v2 at runtime.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Ids = require(Shared.Ids)

local Schema = {}

Schema.VERSION = 5 -- M6-CT-1 (audit A4): v5 records may hold Ids.SPECIAL; a v4 server answers 'newer' for them, never 'invalid'

-- Every saved key and its default (deep-copied per profile; never share a nested default).
Schema.DEFAULTS = {
	version = 5,
	power = 0,
	cash = 0,
	boughtCash = 0,
	strengthLevel = 1,
	speedLevel = 1,
	rebirths = 0,
	bosses = {}, -- { uid, creatureId, level, spot, padCash, padStamp, bought?, variant? }
	crate = {}, -- { uid, creatureId, level, bought?, variant? }
	zonesBeaten = {},
	spinTickets = 0,
	starterPackGiven = false,
	purchases = {},
	nextUid = 1,
	leftAt = 0,
	flags = {},
	settings = { music = 1, effects = 1, shake = true, reducedMotion = false }, -- shake / reducedMotion: M3 Feel options (booleans)
	-- v3 (M3-FC-2). Every track of Ids.UPGRADE_TRACKS_NEW at level 1 (filled by Schema.defaultUpgrades; the table
	-- here stays empty so the track list has one source). Written only by Systems/Training (claim "Training").
	upgrades = {},
	-- v3: 0 .. Config.Pets.FOLLOW_MAX distinct pet ids that follow the player (ownership is the pass, never saved).
	-- Empty = the Pets system's default choice. Written only by Systems/Pets (claim "Pets"). Kept through rebirth.
	petsShown = {},
	-- P1 (M5, 2026-11-28): true once the player has picked (a Show or a purchase). With it, an empty petsShown means "none
	-- follow"; without it (a new player, or a record from before this key: the load's reconcile fills false) an empty list
	-- means the default. Written only by Systems/Pets (claim "Pets"). Kept through rebirth. No version bump: reconcile fills it.
	petsChosen = false,
	-- v4 (M5-C-1, m5-contract.md section 0; D 4 to 8). Every key protected, kept through rebirth, sent by its own
	-- family's State remote (not PUBLIC).
	daily = { lastDay = 0, nextIndex = 1, weeks = 0 }, -- D 4.2: UTC day of the last claim, next card 1..7, weeks done (Rewards)
	boosts = {}, -- D 4.1: { [Config.Boosts.TIMED key] = unix expiry } (Boosts)
	groupRewarded = false, -- D 5.2: the once-flag, set in the grant's write (Rewards)
	referredBy = 0, -- D 5.3: the inviter's user id, set once on the first ever join; 0 = none (Rewards)
	referralWelcomed = false, -- D 5.3: the invitee's welcome gift given (Rewards)
	referralDone = false, -- D 5.3: this invitee's credit written for the inviter (Rewards)
	invites = { total = 0, day = 0, today = 0, lastAt = 0 }, -- D 5.3: the inviter's credits; today = on UTC day `day` (Rewards)
	tutorialStep = 0, -- D 8: 0 = not started, 1..14 (Tutorial)
	tutorialDone = false, -- D 8: finished or skipped; the T14 reward is granted in the write that sets it (Tutorial)
	welcomePadCash = false, -- D 8 T9: the first pad's $25 given (Base, with the Tutorial claim)
	zonesSeen = {}, -- D 7: zones whose first-time card was shown (Zones)
} :: { [string]: any }

-- Written only by the API that owns them (M2-02 M1). `bought` (on a boss) is checked separately.
Schema.PROTECTED = {
	version = true,
	boughtCash = true,
	zonesBeaten = true,
	purchases = true,
	nextUid = true,
	starterPackGiven = true,
	lock = true,
	upgrades = true,
	petsShown = true,
	petsChosen = true,
	-- v4 (M5-C-1)
	daily = true,
	boosts = true,
	groupRewarded = true,
	referredBy = true,
	referralWelcomed = true,
	referralDone = true,
	invites = true,
	tutorialStep = true,
	tutorialDone = true,
	welcomePadCash = true,
	zonesSeen = true,
}

-- The owners of the v3 protected keys: Session merges these into its claim table (Session.claim(name) -> token).
Schema.CLAIMS = {
	Training = { upgrades = true },
	Pets = { petsShown = true, petsChosen = true },
	-- v4 (M5-C-1, m5-contract.md section 0)
	Rewards = { daily = true, groupRewarded = true, referredBy = true, referralWelcomed = true, referralDone = true, invites = true },
	Boosts = { boosts = true },
	Tutorial = { tutorialStep = true, tutorialDone = true, welcomePadCash = true },
	Zones = { zonesSeen = true },
}

-- v3 keys a rebirth resets (D 3.3, Q16), as data. Systems/Training applies them with its claim from
-- Rebirth.onRebirth: Session.mutate(player, Schema.rebirthReset, Session.claim("Training")). Config.Rebirth.RESET
-- names them too (the Rebirth check asserts RESET + KEPT cover every key once).
Schema.REBIRTH_RESET = { "upgrades" }

-- Sent to the owner in Profile.Changed (the keys named in Net's Profile.Changed payload).
Schema.PUBLIC = {
	power = true,
	cash = true,
	boughtCash = true,
	strengthLevel = true,
	speedLevel = true,
	rebirths = true,
	spinTickets = true,
	zonesBeaten = true,
	flags = true,
	settings = true,
	upgrades = true,
	petsShown = true,
}

-- Runtime-only keys (never saved, never validated as schema).
Schema.RUNTIME = { carry = true, spots = true }

function Schema.copy(v: any): any
	if type(v) ~= "table" then
		return v
	end
	local t = {}
	for k, x in pairs(v) do
		t[k] = Schema.copy(x)
	end
	return t
end

function Schema.equal(a: any, b: any): boolean
	if a == b then
		return true
	end
	if type(a) ~= "table" or type(b) ~= "table" then
		return false
	end
	for k, x in pairs(a) do
		if not Schema.equal(x, b[k]) then
			return false
		end
	end
	for k in pairs(b) do
		if a[k] == nil then
			return false
		end
	end
	return true
end

-- v3 lookups (call time; an error here means M3-FC-1's Ids/Config did not land, and the load fails safe: temp
-- profile, nothing written).
function Schema.tracks(): { string }
	local t = (Ids :: any).UPGRADE_TRACKS_NEW
	assert(type(t) == "table" and #t > 0, "Schema: Ids.UPGRADE_TRACKS_NEW missing (M3-FC-1)")
	return t
end
function Schema.trackMax(k: string): number
	local T = (Config :: any).Training
	local row = T and T.TRACKS and T.TRACKS[k]
	assert(type(row) == "table" and type(row.max) == "number" and row.max >= 1, "Schema: Config.Training.TRACKS." .. tostring(k) .. ".max missing")
	return row.max
end
function Schema.followMax(): number
	local P = (Config :: any).Pets
	assert(P and type(P.FOLLOW_MAX) == "number", "Schema: Config.Pets.FOLLOW_MAX missing (M3-FC-1)")
	return P.FOLLOW_MAX
end
-- `x` is one of an id list (an array of ids, or a map keyed by id).
local function member(list: any, x: any): boolean
	if type(list) ~= "table" or type(x) ~= "string" then
		return false
	end
	if #list > 0 then
		return table.find(list, x) ~= nil
	end
	return list[x] ~= nil and list[x] ~= false
end
function Schema.isPet(x: any): boolean
	return member((Ids :: any).PETS, x)
end
function Schema.isVariant(x: any): boolean
	return member((Ids :: any).VARIANTS, x)
end

function Schema.defaultUpgrades(): { [string]: number }
	local u = {}
	for _, k in ipairs(Schema.tracks()) do
		u[k] = 1
	end
	return u
end

-- Rebirth's v3 part (pure, on a profile-shaped table): every Schema.REBIRTH_RESET key back to its default.
function Schema.rebirthReset(q: { [string]: any })
	for _, k in ipairs(Schema.REBIRTH_RESET) do
		if k == "upgrades" then
			q.upgrades = Schema.defaultUpgrades()
		else
			q[k] = Schema.copy(Schema.DEFAULTS[k])
		end
	end
end

function Schema.fresh(): { [string]: any }
	local r = Schema.copy(Schema.DEFAULTS)
	r.upgrades = Schema.defaultUpgrades()
	r.power = Config.Bag.START_POWER
	r.strengthLevel = Config.Bag.DEFAULT_STRENGTH
	r.speedLevel = Config.Bag.DEFAULT_SPEED
	r.version = Schema.VERSION
	return r
end

-- Fills missing keys from DEFAULTS and drops keys the schema does not have (runtime keys and lock excepted).
function Schema.reconcile(r: { [string]: any }): { [string]: any }
	for k, d in pairs(Schema.DEFAULTS) do
		if r[k] == nil then
			r[k] = Schema.copy(d)
		end
	end
	if type(r.settings) == "table" then
		for k, d in pairs(Schema.DEFAULTS.settings) do
			if r.settings[k] == nil then
				r.settings[k] = d
			end
		end
	end
	-- v4 tables with fixed fields: a missing field gets its default (a record written before a field existed)
	for _, name in ipairs({ "daily", "invites" }) do
		if type(r[name]) == "table" then
			for k, d in pairs(Schema.DEFAULTS[name]) do
				if r[name][k] == nil then
					r[name][k] = d
				end
			end
		end
	end
	for k in pairs(r) do
		if Schema.DEFAULTS[k] == nil and k ~= "lock" and not Schema.RUNTIME[k] then
			r[k] = nil
		end
	end
	local fixes = Schema.clamp(r)
	if #fixes > 0 then
		warn("[HFB] Schema.reconcile clamped: " .. table.concat(fixes, ", "))
	end
	return r
end

-- Load-time repair of the v3 keys only (the v1/v2 keys keep their rule: an invalid one refuses the load, temp
-- profile, nothing written). A v3 value that cannot be right is brought to the nearest valid one instead, because
-- refusing would cost the player the whole record over one level: a non-table `upgrades` -> all 1; a missing,
-- non-number or NaN level -> 1; a fraction -> floor; below 1 -> 1; above the track's max -> max (a lowered cap);
-- unknown track keys dropped. `petsShown`: non-table -> {}; non-pet ids and repeats dropped, first FOLLOW_MAX kept.
-- A boss or crate `variant` that is not in Ids.VARIANTS is dropped (the boss stays). Returns what it changed.
function Schema.clamp(r: { [string]: any }): { string }
	local fixes = {}
	local u = r.upgrades
	if type(u) ~= "table" then
		table.insert(fixes, "upgrades not a table")
		u = {}
	end
	local out = {}
	for _, k in ipairs(Schema.tracks()) do
		local v, max = u[k], Schema.trackMax(k)
		local n = if type(v) == "number" and v == v and math.abs(v) ~= math.huge then math.clamp(math.floor(v), 1, max) else 1
		if v ~= nil and n ~= v then
			table.insert(fixes, "upgrades." .. k .. " " .. tostring(v) .. "->" .. n)
		end
		out[k] = n
	end
	for k in pairs(u) do
		if out[k] == nil then
			table.insert(fixes, "upgrades." .. tostring(k) .. " dropped")
		end
	end
	r.upgrades = out
	local ps = r.petsShown
	local list, seen = {}, {}
	if type(ps) == "table" then
		for _, id in ipairs(ps) do
			if Schema.isPet(id) and not seen[id] and #list < Schema.followMax() then
				seen[id] = true
				table.insert(list, id)
			end
		end
		local n = 0
		for _ in pairs(ps) do
			n += 1
		end
		if n ~= #list then
			table.insert(fixes, "petsShown " .. n .. "->" .. #list)
		end
	elseif ps ~= nil then
		table.insert(fixes, "petsShown not a table")
	end
	r.petsShown = list
	for _, name in ipairs({ "bosses", "crate" }) do
		if type(r[name]) == "table" then
			for i, b in ipairs(r[name]) do
				if type(b) == "table" and b.variant ~= nil and not Schema.isVariant(b.variant) then
					table.insert(fixes, name .. "[" .. i .. "].variant " .. tostring(b.variant) .. " dropped")
					b.variant = nil
				end
			end
		end
	end
	return fixes
end

local function finite(x: any): boolean
	return type(x) == "number" and x == x and math.abs(x) ~= math.huge
end
local function num(x: any, lo: number, hi: number?): boolean
	return finite(x) and x >= lo and (hi == nil or x <= hi)
end
local function int(x: any, lo: number, hi: number?): boolean
	return num(x, lo, hi) and x % 1 == 0
end
local function str(x: any, max: number): boolean
	return type(x) == "string" and #x > 0 and #x <= max and utf8.len(x) ~= nil
end

local function boughtOk(b: any): boolean
	if b == nil then
		return true
	end
	return type(b) == "table" and table.find(Ids.BOUGHT_SOURCES, b.source) ~= nil and int(b.buyer, -1e12, 1e15)
end

-- Validates a profile or record against the schema. Returns (true) or (false, reason). Only DEFAULTS keys are checked
-- by rule; the migration check's stand-in v2 keys pass if they are plain finite values.
function Schema.validate(r: any): (boolean, string?)
	if type(r) ~= "table" then
		return false, "not a table"
	end
	local L = Config.Data.LIMITS
	if not int(r.version, 1) then
		return false, "version"
	end
	for _, k in ipairs({ "power", "cash", "boughtCash" }) do
		if not num(r[k], 0) then
			return false, k
		end
	end
	if not int(r.strengthLevel, 1, Config.Bag.STRENGTH_MAX) then
		return false, "strengthLevel"
	end
	if not int(r.speedLevel, 1, Config.Bag.SPEED_MAX) then
		return false, "speedLevel"
	end
	if not int(r.rebirths, 0, L.rebirthsMax) then
		return false, "rebirths"
	end
	if type(r.bosses) ~= "table" or type(r.crate) ~= "table" then
		return false, "bosses/crate"
	end
	local uids, spots = {}, {}
	for i, b in ipairs(r.bosses) do
		if type(b) ~= "table" or not str(b.uid, 40) or Ids.parseCreature(b.creatureId) == nil then
			return false, "bosses[" .. i .. "]"
		end
		if not int(b.level, 1, L.bossLevelMax) or not int(b.spot, 1, L.spots) then
			return false, "bosses[" .. i .. "].level/spot"
		end
		if not num(b.padCash, 0) or not num(b.padStamp, 0) or not boughtOk(b.bought) then
			return false, "bosses[" .. i .. "].pad/bought"
		end
		if b.variant ~= nil and not Schema.isVariant(b.variant) then
			return false, "bosses[" .. i .. "].variant"
		end
		if uids[b.uid] or spots[b.spot] then
			return false, "bosses[" .. i .. "] duplicate uid or spot"
		end
		uids[b.uid] = true
		spots[b.spot] = true
	end
	for _, list in ipairs({ r.bosses, r.crate, r.zonesBeaten }) do
		local n = 0
		for _ in pairs(list) do
			n += 1
		end
		if n ~= #list then
			return false, "a list is not an array"
		end
	end
	for i, b in ipairs(r.crate) do
		if type(b) ~= "table" or not str(b.uid, 40) or Ids.parseCreature(b.creatureId) == nil then
			return false, "crate[" .. i .. "]"
		end
		if not int(b.level, 1, L.bossLevelMax) or not boughtOk(b.bought) then
			return false, "crate[" .. i .. "].level/bought"
		end
		if b.variant ~= nil and not Schema.isVariant(b.variant) then
			return false, "crate[" .. i .. "].variant"
		end
		if uids[b.uid] then
			return false, "crate[" .. i .. "] duplicate uid"
		end
		uids[b.uid] = true
	end
	if type(r.zonesBeaten) ~= "table" then
		return false, "zonesBeaten"
	end
	local seenZ = {}
	for _, z in ipairs(r.zonesBeaten) do
		if not int(z, 1, L.zones) or seenZ[z] then
			return false, "zonesBeaten"
		end
		seenZ[z] = true
	end
	if not int(r.spinTickets, 0) then
		return false, "spinTickets"
	end
	if type(r.starterPackGiven) ~= "boolean" then
		return false, "starterPackGiven"
	end
	if type(r.purchases) ~= "table" then
		return false, "purchases"
	end
	for _, id in ipairs(r.purchases) do
		if not str(id, 100) then
			return false, "purchases"
		end
	end
	if not int(r.nextUid, 1) then
		return false, "nextUid"
	end
	if r.leftAt ~= nil and not num(r.leftAt, 0) then
		return false, "leftAt"
	end
	if type(r.flags) ~= "table" then
		return false, "flags"
	end
	for k, v in pairs(r.flags) do
		if not str(k, 40) or v ~= true then
			return false, "flags"
		end
	end
	local s = r.settings
	if type(s) ~= "table" or not num(s.music, 0, 1) or not num(s.effects, 0, 1) or type(s.shake) ~= "boolean" or type(s.reducedMotion) ~= "boolean" then
		return false, "settings"
	end
	-- v3: upgrades has exactly the tracks of Ids.UPGRADE_TRACKS_NEW, each an int in [1, max].
	local u = r.upgrades
	if type(u) ~= "table" then
		return false, "upgrades"
	end
	local nT = 0
	for _, k in ipairs(Schema.tracks()) do
		if not int(u[k], 1, Schema.trackMax(k)) then
			return false, "upgrades." .. k
		end
		nT += 1
	end
	local nU = 0
	for _ in pairs(u) do
		nU += 1
	end
	if nU ~= nT then
		return false, "upgrades has a key that is not a track"
	end
	-- v3: petsShown an array of <= FOLLOW_MAX distinct pet ids.
	local ps = r.petsShown
	if type(ps) ~= "table" or #ps > Schema.followMax() then
		return false, "petsShown"
	end
	local nP, seenP = 0, {}
	for _, id in pairs(ps) do
		if not Schema.isPet(id) or seenP[id] then
			return false, "petsShown"
		end
		seenP[id] = true
		nP += 1
	end
	if nP ~= #ps then
		return false, "petsShown is not an array"
	end
	-- P1: petsChosen a boolean (nil only on a record from before the key, which the load's reconcile fills)
	if r.petsChosen ~= nil and type(r.petsChosen) ~= "boolean" then
		return false, "petsChosen"
	end
	-- v4 (M5-C-1, m5-contract.md section 0)
	local ok4, why4 = Schema.validateV4(r)
	if not ok4 then
		return false, why4
	end
	-- Keys outside the v3 rules (a stand-in newer version in the migration check): plain finite values only.
	for k, v in pairs(r) do
		if type(v) == "number" and not finite(v) then
			return false, tostring(k)
		end
	end
	return true
end

-- v4 keys (m5-contract.md section 0). A key that is nil passes (a record from before v4 is reconciled on load).
-- Bounds come from Config at call time: #Config.Rewards.DAILY, #Config.Tutorial.STEPS, Config.Boosts.TIMED.
function Schema.validateV4(r: { [string]: any }): (boolean, string?)
	local C = Config :: any
	local d = r.daily
	if d ~= nil then
		local nDays = if C.Rewards and type(C.Rewards.DAILY) == "table" then #C.Rewards.DAILY else 7
		if type(d) ~= "table" or not int(d.lastDay, 0) or not int(d.nextIndex, 1, nDays) or not int(d.weeks, 0) then
			return false, "daily"
		end
	end
	local b = r.boosts
	if b ~= nil then
		if type(b) ~= "table" then
			return false, "boosts"
		end
		local timed = C.Boosts and C.Boosts.TIMED or {}
		for k, v in pairs(b) do
			if type(k) ~= "string" or timed[k] == nil or not num(v, 0) then
				return false, "boosts." .. tostring(k)
			end
		end
	end
	for _, k in ipairs({ "groupRewarded", "referralWelcomed", "referralDone", "tutorialDone", "welcomePadCash" }) do
		if r[k] ~= nil and type(r[k]) ~= "boolean" then
			return false, k
		end
	end
	if r.referredBy ~= nil and not int(r.referredBy, 0, 1e15) then
		return false, "referredBy"
	end
	local inv = r.invites
	if inv ~= nil then
		if type(inv) ~= "table" or not int(inv.total, 0) or not int(inv.today, 0) or not int(inv.day, 0) or not num(inv.lastAt, 0) then
			return false, "invites"
		end
	end
	if r.tutorialStep ~= nil then
		local nSteps = if C.Tutorial and type(C.Tutorial.STEPS) == "table" then #C.Tutorial.STEPS else 14
		if not int(r.tutorialStep, 0, nSteps) then
			return false, "tutorialStep"
		end
	end
	local zs = r.zonesSeen
	if zs ~= nil then
		if type(zs) ~= "table" then
			return false, "zonesSeen"
		end
		local n, seen = 0, {}
		for _, z in pairs(zs) do
			if not int(z, 1, Config.Data.LIMITS.zones) or seen[z] then
				return false, "zonesSeen"
			end
			seen[z] = true
			n += 1
		end
		if n ~= #zs then
			return false, "zonesSeen is not an array"
		end
	end
	return true
end

-- The record to write: a deep copy of the profile's saved keys, the purchase list trimmed.
function Schema.toRecord(p: { [string]: any }): { [string]: any }
	local r = {}
	for k in pairs(Schema.DEFAULTS) do
		r[k] = Schema.copy(p[k])
	end
	while #r.purchases > Config.Data.PURCHASES_KEPT do
		table.remove(r.purchases, 1)
	end
	r.version = Schema.VERSION
	return r
end

-- M1 compat: the `spots` map the M1 systems read ({ [spot] = { uid, creatureId, level, stamp } }), from bosses.
function Schema.spotsFrom(bosses: { any }): { [number]: any }
	local m = {}
	for _, b in ipairs(bosses) do
		m[b.spot] = { uid = b.uid, creatureId = b.creatureId, level = b.level, stamp = b.padStamp, variant = b.variant }
	end
	return m
end

-- M1 compat: bosses from an M1 `spots` map, keeping padCash and the bought mark of uids already owned.
function Schema.bossesFromSpots(spots: { [number]: any }, old: { any }): { any }
	local byUid = {}
	for _, b in ipairs(old) do
		byUid[b.uid] = b
	end
	local out = {}
	for spot, s in pairs(spots) do
		local prev = byUid[s.uid]
		table.insert(out, {
			uid = s.uid,
			creatureId = s.creatureId,
			level = s.level,
			spot = spot,
			padCash = prev and prev.padCash or 0,
			padStamp = s.stamp or (prev and prev.padStamp) or 0,
			bought = prev and Schema.copy(prev.bought) or nil,
			variant = s.variant or (prev and prev.variant) or nil,
		})
	end
	table.sort(out, function(a, b)
		return a.spot < b.spot
	end)
	return out
end

-- Every boss entry by uid (bosses and crate) -> its bought mark (or false), for the protected-field check.
function Schema.marks(p: { [string]: any }): { [string]: any }
	local m = {}
	for _, list in ipairs({ p.bosses or {}, p.crate or {} }) do
		for _, b in ipairs(list) do
			m[b.uid] = b.bought or false
		end
	end
	return m
end

return Schema
