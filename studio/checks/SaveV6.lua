if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- SaveV6 (M7-R0, data-engineer, 2026-11-30; team/verification/m7-r0-save-v6.md): save version 6. EDIT MODE, headless, holding the
-- studio lock:   require(game.ServerStorage.DevSync:Clone()).run("checks/SaveV6.lua")
-- STAND-IN STORE ONLY: every profile here is a stand-in (user ids -9601..-9609: the in-memory store, never a DataStore), and
-- Config.Data.STORE_BASE points at "SaveV6Check" for the run. The manager's profile and the Players store are never loaded, read or
-- written. Config overrides (LIMITS.zones, LOAD_TRIES, LOCK_LEASE_S) are runtime only and restored; the stand-in keys are removed.
--   V  the schema: version 6, the six keys (defaults, protected, owners, kept through rebirth), a fresh profile
--   M  the v5 -> v6 step on fixtures: a typical v5, a Champ Roo owner (two Roos), a mid-carry record, powerBest from rebirths,
--      idempotent, v1 / v2 / v4 fixtures through every real step, a v6 record is 'newer' to v5 code (Session answers 'newer')
--   Z  ids: unknown ids refused; z7_* accepted at the shipped 7 (ACCEPT-7) and refused when LIMITS.zones is set to 6 here; the declared specials
--   S  stand-in sessions: specials / events / offers round trip (save, leave, rejoin), owners only; a server hop keeps the Boss Hour
--      win (clean release, then a crash with the lock left); powerBest never decreases and survives rebirth; book.captured (the
--      Book's found, the manager's "captured": placed in the base) counts a boss placed on a spot, not a move, the crate, a sale or
--      the rebirth's re-placing; book.beaten one entry on a first win, n counts; both survive rebirth; History batches; one UpdateAsync per save, none per mutate; the session lock
--   R  record size before and after (bytes), worst case with a full book, against RECORD_WARN_BYTES and the 4 MB limit
-- Before the v6 sync most rows FAIL (v5 code); after it: 0 FAIL. Summary line: "SaveV6 summary: <n> PASS, <m> FAIL".
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")
local pass, fail = 0, 0
local function check(label, ok, detail)
	if ok then pass += 1 else fail += 1 end
	print(("%s SaveV6 %s%s"):format(ok and "PASS" or "FAIL", label, (detail ~= nil and not ok) and (" | " .. tostring(detail)) or ""))
end
local function j(v)
	local ok, s = pcall(HttpService.JSONEncode, HttpService, v)
	return ok and s or tostring(v)
end
local function try(label, fn)
	local ok, err = pcall(fn)
	if not ok then check(label .. " (errored)", false, err) end
end

local Config = require(RS.Shared.Config)
local Ids = require(RS.Shared.Ids) :: any
local Session = require(SSS.Data.Session)
local Schema = require(SSS.Data.Schema) :: any
local Migrations = require(SSS.Data.Migrations)
local T = Session._test

local guard = workspace:GetAttribute("HFB_AgentGuard")
check("0a the AgentGuard is armed (the manager's profile cannot load)", type(guard) == "number" and guard > os.time(), guard)
check("0b Studio env and the Studio seams exist", Config.Env == "Studio" and T ~= nil and type(T.rawWrite) == "function")
if fail > 0 then
	print(("SaveV6 summary: %d PASS, %d FAIL (stopped before any profile: preconditions)"):format(pass, fail))
	error("SaveV6: preconditions failed", 0)
end

local saved = {
	base = Config.Data.STORE_BASE, zones = Config.Data.LIMITS.zones, tries = Config.Data.LOAD_TRIES, gap = Config.Data.LOAD_GAP_S,
	lease = Config.Data.LOCK_LEASE_S, version = Schema.VERSION,
}
Config.Data.STORE_BASE = "SaveV6Check"
local V6KEYS = { "specials", "events", "offers", "powerBest", "book", "stats" }
local ids = {} -- every stand-in id used (their keys are removed at the end)
local function stand(id)
	table.insert(ids, id)
	return Session.standIn(id)
end
local function strip(p)
	local c = Schema.copy(p)
	c.spots, c.carry, c.lock, c.leftAt = nil, nil, nil, nil
	return c
end
local function v5of(r)
	local c = Schema.copy(r)
	for _, k in ipairs(V6KEYS) do c[k] = nil end
	c.playtime = nil -- PTR-1: the v7 key is not in a v5 record either
	c.version = 5
	return c
end
local function countId(r, id)
	local n = 0
	for _, list in ipairs({ r.bosses or {}, r.crate or {} }) do
		for _, b in ipairs(list) do if b.creatureId == id then n += 1 end end
	end
	return n
end

local ok, err = pcall(function()
	-- ------------------------------------------------------------------------------------------------ V: the schema
	try("V", function()
		local stepsOk = true
		for v = 1, Schema.VERSION - 1 do if type(Migrations.steps[v]) ~= "function" then stepsOk = false end end
		-- PTR-1 (2026-12-01): version-relative; v7 (playtime) is checked by checks/SaveV7.lua
		check("V1 Schema.VERSION 6 or later, DEFAULTS.version = VERSION, a step from every older version (steps[5] = v5 -> v6)", Schema.VERSION >= 6 and Schema.DEFAULTS.version == Schema.VERSION and stepsOk and type(Migrations.steps[5]) == "function", Schema.VERSION)
		local bad = {}
		local owners = {}
		for name, set in pairs(Schema.CLAIMS) do for k in pairs(set) do owners[k] = (owners[k] and (owners[k] .. "+") or "") .. name end end
		for _, k in ipairs(V6KEYS) do
			if Schema.DEFAULTS[k] == nil then table.insert(bad, k .. " no default") end
			if not Schema.PROTECTED[k] then table.insert(bad, k .. " not protected") end
			if Schema.PUBLIC[k] then table.insert(bad, k .. " public") end
			if not table.find(Config.Rebirth.KEPT, k) or table.find(Config.Rebirth.RESET, k) then table.insert(bad, k .. " not KEPT") end
		end
		check("V2 the six v6 keys: a default, protected, not public (nothing sent), KEPT through rebirth", #bad == 0, table.concat(bad, ", "))
		check("V3 owners: specials Rewards+Events, events Events, offers Offers, book and stats History, powerBest none (Schema.track only)",
			owners.specials ~= nil and owners.specials:find("Rewards") ~= nil and owners.specials:find("Events") ~= nil and owners.events == "Events" and owners.offers == "Offers"
			and owners.book == "History" and owners.stats == "History" and owners.powerBest == nil, j(owners))
		local seen, dup, miss = {}, {}, {}
		for _, list in ipairs({ Config.Rebirth.RESET, Config.Rebirth.KEPT }) do
			for _, k in ipairs(list) do if seen[k] then table.insert(dup, k) end seen[k] = true end
		end
		for k in pairs(Schema.DEFAULTS) do if not seen[k] then table.insert(miss, k) end end
		check("V4 Rebirth RESET + KEPT name every v6 key exactly once", #dup == 0 and #miss == 0, "dup " .. table.concat(dup, ",") .. " miss " .. table.concat(miss, ","))
		local f = Schema.fresh()
		local okF, whyF = Schema.validate(f)
		local zero = true
		for _, k in ipairs(Schema.STATS) do if f.stats[k] ~= 0 then zero = false end end
		check("V5 a fresh profile is v6: specials/events/offers/book.captured/book.beaten empty, the 8 stats 0, powerBest = start Power, valid",
			okF and f.version == Schema.VERSION and next(f.specials) == nil and next(f.events) == nil and next(f.offers) == nil and type(f.book.captured) == "table" and next(f.book.captured) == nil
			and type(f.book.beaten) == "table" and next(f.book.beaten) == nil
			and #Schema.STATS == 8 and zero and f.powerBest == f.power, whyF)
		local f2 = Schema.fresh()
		f2.book.captured.z1_t1 = { first = 1, n = 1 }
		f2.book.beaten.z1_t1 = { first = 1, n = 1 }
		f2.stats.wins = 3
		check("V6 fresh profiles never share a nested default (book.captured, book.beaten, stats)", next(Schema.fresh().book.captured) == nil and next(Schema.fresh().book.beaten) == nil
			and Schema.fresh().stats.wins == 0 and next(Schema.DEFAULTS.book.captured) == nil and next(Schema.DEFAULTS.book.beaten) == nil)
	end)

	-- ------------------------------------------------------------------------------------------------ M: the v5 -> v6 step
	try("M", function()
		local now = os.time()
		-- M1: a typical v5 record (the shapes Saving/a and ContractM6/E use: bosses on spots, a crate with a bought mark, zones,
		-- flags, settings, upgrades, daily, boosts, purchases)
		local typ = Schema.fresh()
		typ.power, typ.cash, typ.boughtCash, typ.strengthLevel, typ.speedLevel, typ.rebirths = 1234.5, 800, 300, 5, 3, 0
		typ.bosses = { { uid = "m1-1", creatureId = "z2_t3", level = 4, spot = 2, padCash = 12.5, padStamp = now } }
		typ.crate = { { uid = "m1-2", creatureId = "z1_t1", level = 1, bought = { source = "spin", buyer = -9601 } } }
		typ.zonesBeaten, typ.zonesSeen, typ.flags, typ.spinTickets = { 1, 2 }, { 1, 2 }, { Joined = true, FirstBossPlaced = true }, 3
		typ.daily = { lastDay = 20420, nextIndex = 4, weeks = 1 }
		typ.boosts = { power2x = now + 600 }
		typ.purchases = { "r-1", "r-2" }
		typ.settings.music = 0.5
		local v5 = v5of(typ)
		local m = Migrations.run(Schema.copy(v5), Schema.VERSION)
		local okM, whyM = Schema.validate(m)
		local lost = {}
		for k, v in pairs(v5) do
			if k ~= "version" and not Schema.equal(m[k], v) then table.insert(lost, k) end
		end
		check("M1 a typical v5 record -> v6: valid, every v5 value unchanged, the v6 keys at their defaults (powerBest = power 1234.5), book.captured seeded from the placed boss only (z2_t3 { first 0, n 1 }; the crate's z1_t1 not), book.beaten empty",
			okM and m.version == Schema.VERSION and #lost == 0 and next(m.specials) == nil and next(m.events) == nil and next(m.offers) == nil and next(m.book.beaten) == nil
			and Schema.equal(m.book.captured, { z2_t3 = { first = 0, n = 1 } })
			and m.stats.wins == 0 and m.powerBest == 1234.5, whyM or table.concat(lost, ","))
		-- M2: a Champ Roo owner (one on spot 2, a second in the crate: two day-7 claims before v6)
		local roo = Schema.copy(v5)
		table.insert(roo.bosses, { uid = "m2-1", creatureId = "sp_champ", level = 3, spot = 3, padCash = 7, padStamp = now })
		table.insert(roo.crate, { uid = "m2-2", creatureId = "sp_champ", level = 1 })
		local mr = Migrations.run(Schema.copy(roo), Schema.VERSION)
		local okR, whyR = Schema.validate(mr)
		local nSp = 0
		for _ in pairs(mr.specials) do nSp += 1 end
		check("M2 a v5 Champ Roo owner (2 Roos): ONE specials entry sp_champ { got = true, stars = 0 }, valid",
			okR and nSp == 1 and Schema.equal(mr.specials.sp_champ, { got = true, stars = 0 }), whyR or j(mr.specials))
		check("M3 ... both Roos stay exactly where they were (bosses and crate unchanged: nothing copied, nothing removed); captured: the placed Roo and z2_t3 (n 1 each), not the crated Roo",
			Schema.equal(mr.bosses, roo.bosses) and Schema.equal(mr.crate, roo.crate) and countId(mr, "sp_champ") == 2
			and Schema.equal(mr.book.captured, { z2_t3 = { first = 0, n = 1 }, sp_champ = { first = 0, n = 1 } }), j(mr.book.captured))
		-- M4: mid-carry. The carry is runtime-only and never saved: a Roo carried out of the crate is still in the crate; a spot boss
		-- carried off its spot is still in bosses; a fight boss being carried home is in neither. A stray `carry` key (never written by
		-- toRecord, but planted here) must not count as a second Roo.
		local mid = Schema.copy(v5)
		table.insert(mid.crate, { uid = "m4-1", creatureId = "sp_champ", level = 2 })
		mid.carry = { uid = "m4-1", creatureId = "sp_champ", origin = "crate" }
		local mm = Migrations.run(Schema.copy(mid), Schema.VERSION)
		local rec = Schema.reconcile(Schema.copy(mm))
		local okMid, whyMid = Schema.validate(rec)
		check("M4 a mid-carry v5 record (Roo carried out of the crate): one specials entry, the crate unchanged, the record valid; the stray carry key is not saved (toRecord)",
			okMid and Schema.equal(mm.specials, { sp_champ = { got = true, stars = 0 } }) and Schema.equal(mm.crate, mid.crate) and Schema.toRecord(rec).carry == nil, whyMid or j(mm.specials))
		-- M5: powerBest from the rebirths (the Power the last rebirth needed), and never below power
		local rb = Schema.copy(v5)
		rb.power, rb.rebirths = 5, 3
		local mb = Migrations.run(rb, Schema.VERSION)
		local rb2 = Schema.copy(v5)
		rb2.power, rb2.rebirths = 9e9, 3
		local mb2 = Migrations.run(rb2, Schema.VERSION)
		check("M5 powerBest = max(power, Rebirth.REQUIRED[rebirths]): rebirths 3, Power 5 -> 25,000,000; Power 9e9 -> 9e9", mb.powerBest == 25e6 and mb2.powerBest == 9e9, tostring(mb.powerBest) .. " " .. tostring(mb2.powerBest))
		-- M6: idempotent
		local again = Migrations.steps[5](Schema.copy(mr))
		local rt = Migrations.run(Schema.copy(mr), Schema.VERSION)
		local withKeys = Schema.copy(mr)
		withKeys.version = 5
		withKeys.specials.sp_champ.stars = 3
		withKeys.stats.wins = 9
		local kept = Migrations.steps[5](withKeys)
		check("M6 idempotent: the step on its own output changes nothing; the steps on a v6 record are the identity; a v5-stamped record that already has v6 values keeps them",
			Schema.equal(again, mr) and Schema.equal(rt, mr) and kept.specials.sp_champ.stars == 3 and kept.stats.wins == 9)
		-- M7: the older fixtures through every real step (Saving/c's v1 with the three keys v2 retired, its v2, ContractM6's v4 with the special)
		local v1 = {
			version = 1, power = 77, cash = 900, boughtCash = 100, strengthLevel = 3, speedLevel = 2, rebirths = 1,
			bosses = { { uid = "k-1", creatureId = "z1_t2", level = 2, spot = 1, padCash = 5, padStamp = 1 } },
			crate = { { uid = "k-2", creatureId = "z1_t1", level = 1, bought = { source = "spin", buyer = -9601 } } },
			zonesBeaten = { 1 }, spinTickets = 2, breakerCharges = 3, starterPackGiven = false, purchases = { "old-receipt-1" }, nextUid = 9,
			leftAt = 0, shieldReadyAt = now + 50, transferNote = { { uid = "k-gone", to = 555 } }, flags = { Joined = true }, settings = { music = 0.4, effects = 1 },
		}
		local m1 = Schema.reconcile(Migrations.run(Schema.copy(v1), Schema.VERSION))
		local ok1, why1 = Schema.validate(m1)
		check("M7 a v1 record (Saving/c's) through v1 -> ... -> v6: valid, powerBest = REQUIRED[1] 10,000,000, kept values", ok1 and m1.version == Schema.VERSION and m1.powerBest == 10e6 and m1.power == 77 and m1.cash == 900 and #m1.bosses == 1 and m1.breakerCharges == nil, why1)
		local v2 = v5of(Schema.fresh())
		v2.version, v2.upgrades, v2.petsShown = 2, nil, nil
		for _, k in ipairs({ "daily", "boosts", "groupRewarded", "referredBy", "referralWelcomed", "referralDone", "invites", "tutorialStep", "tutorialDone", "welcomePadCash", "zonesSeen" }) do v2[k] = nil end
		v2.power, v2.bosses = 4321, { { uid = "v2-1", creatureId = "z4_t5", level = 9, spot = 4, padCash = 33, padStamp = 77 } }
		local m2 = Schema.reconcile(Migrations.run(Schema.copy(v2), Schema.VERSION))
		local ok2, why2 = Schema.validate(m2)
		check("M8 a v2 record through v2 -> ... -> v6: valid, the boss kept, powerBest 4321", ok2 and m2.version == Schema.VERSION and m2.bosses[1].level == 9 and m2.powerBest == 4321, why2)
		local v4 = v5of(Schema.fresh())
		v4.version, v4.cash = 4, 1234
		v4.bosses = { { uid = "t-1", creatureId = "z2_t3", level = 3, spot = 1, padCash = 5, padStamp = 10 }, { uid = "t-2", creatureId = "sp_champ", level = 2, spot = 2, padCash = 7, padStamp = 11 } }
		v4.crate = { { uid = "t-3", creatureId = "sp_champ", level = 1 } }
		local m4 = Migrations.run(Schema.copy(v4), Schema.VERSION)
		local ok4, why4 = Schema.validate(m4)
		check("M9 ContractM6's v4 record (the special on a spot and in the crate) through v4 -> v5 -> v6: valid, one sp_champ entry, both Roos kept",
			ok4 and m4.version == Schema.VERSION and Schema.equal(m4.specials, { sp_champ = { got = true, stars = 0 } }) and countId(m4, "sp_champ") == 2 and m4.cash == 1234, why4)
		local okNewer = pcall(Migrations.run, Schema.copy(m4), 5)
		check("M10 v5 code given a v6 record: Migrations.run refuses it as newer (errors)", not okNewer)
	end)

	-- ------------------------------------------------------------------------------------------------ Z: ids
	try("Z", function()
		local function rec(fn)
			local r = Schema.fresh()
			fn(r)
			return (Schema.validate(r))
		end
		check("Z1 unknown ids refused: crate 'sp_fake', a name 'Chomp Frog', 'z01_t1', 'z1_t7'; book.captured and book.beaten 'sp_fake'; specials 'sp_fake'",
			not rec(function(r) r.crate = { { uid = "a", creatureId = "sp_fake", level = 1 } } end)
			and not rec(function(r) r.crate = { { uid = "a", creatureId = "Chomp Frog", level = 1 } } end)
			and not rec(function(r) r.crate = { { uid = "a", creatureId = "z01_t1", level = 1 } } end)
			and not rec(function(r) r.crate = { { uid = "a", creatureId = "z1_t7", level = 1 } } end)
			and not rec(function(r) r.book.captured.sp_fake = { first = 1, n = 1 } end)
			and not rec(function(r) r.book.beaten.sp_fake = { first = 1, n = 1 } end)
			and not rec(function(r) r.specials.sp_fake = { got = true, stars = 0 } end))
		check("Z2 today's ids still accepted: z1_t1 .. z6_t6, the starter z1_t0, sp_champ (crate and the book)",
			rec(function(r) r.crate = { { uid = "a", creatureId = "z6_t6", level = 1 }, { uid = "b", creatureId = "z1_t0", level = 1 }, { uid = "c", creatureId = "sp_champ", level = 1 } } end)
			and rec(function(r) r.book.captured.z6_t6 = { first = 1, n = 1 }; r.book.captured.sp_champ = { first = 0, n = 1 }; r.book.beaten.z1_t0 = { first = 1, n = 2, r = 0.5 } end))
		check("Z3 the declared specials: sp_giant and sp_scrap accepted in the crate and in specials (Ids.SAVE_SPECIALS)",
			type(Ids.SAVE_SPECIALS) == "table" and rec(function(r) r.crate = { { uid = "a", creatureId = "sp_giant", level = 1 }, { uid = "b", creatureId = "sp_scrap", level = 1 } }; r.specials = { sp_giant = { got = 1796479300, stars = 4 }, sp_scrap = { got = true, stars = 0 } } end))
		local function z7()
			return {
				crate = rec(function(r) r.crate = { { uid = "a", creatureId = "z7_t1", level = 1 } } end),
				boss = rec(function(r) r.bosses = { { uid = "a", creatureId = "z7_t6", level = 1, spot = 1, padCash = 0, padStamp = 0 } } end),
				book = rec(function(r) r.book.captured.z7_t3 = { first = 1, n = 1 }; r.book.beaten.z7_t3 = { first = 1, n = 1 } end),
				beaten = rec(function(r) r.zonesBeaten = { 1, 7 } end),
				seen = rec(function(r) r.zonesSeen = { 7 } end),
				z8 = rec(function(r) r.crate = { { uid = "a", creatureId = "z8_t1", level = 1 } } end),
			}
		end
		-- M7 ACCEPT-7 (scripter D, W2): the shipped limit is 7 now ("accept before you emit"); the rows read it instead of asserting 6
		Config.Data.LIMITS.zones = saved.zones
		local a = z7()
		check("Z4 at the shipped LIMITS.zones (7 since ACCEPT-7): z7_t1 / z7_t6 / z7_t3 and zone 7 accepted in crate, bosses, the book, zonesBeaten and zonesSeen; z8_t1 refused",
			saved.zones == 7 and a.crate and a.boss and a.book and a.beaten and a.seen and not a.z8, j(a))
		Config.Data.LIMITS.zones = 6
		local b = z7()
		check("Z5 LIMITS.zones overridden to 6 at runtime: every zone 7 id and zone 7 refused (the validators read Config at call time)",
			not b.crate and not b.boss and not b.book and not b.beaten and not b.seen and not b.z8, j(b))
		Config.Data.LIMITS.zones = saved.zones
		local c = z7()
		check("Z6 back to the shipped 7: accepted again", c.crate and c.book and c.beaten, j(c))
		check("Z7 bounds: stars 5, a 17th event, an offer day -1, an unknown stats key, a book field other than captured/beaten, an extra field on an entry, r on a captured entry: each refused",
			not rec(function(r) r.specials.sp_champ = { got = true, stars = 5 } end)
			and not rec(function(r) for i = 1, 17 do r.events["e" .. i] = { window = 1, wins = 1 } end end)
			and rec(function(r) for i = 1, 16 do r.events["e" .. i] = { window = 1, wins = 1 } end end)
			and not rec(function(r) r.offers.fightLost = -1 end)
			and not rec(function(r) r.stats.luck = 1 end)
			and not rec(function(r) r.book.star = {} end)
			and not rec(function(r) r.book.beaten.z1_t1 = { first = 1, n = 1, skin = "x" } end)
			and not rec(function(r) r.book.captured.z1_t1 = { first = 1, n = 1, r = 2 } end)
			and not rec(function(r) r.book.captured.z1_t1 = { first = 1, n = 0 } end)
			and not rec(function(r) r.powerBest = 0 / 0 end))
	end)

	-- ------------------------------------------------------------------------------------------------ S: stand-in sessions
	local allSpots = function() local t = {} for i = 1, 17 do t[i] = true end return t end
	try("S", function()
		local History = require(SSS.Systems.History) :: any
		local Rebirth = require(SSS.Systems.Rebirth) :: any
		local A = stand(-9601)
		local okR0, r0 = T.rawRead(A.UserId)
		check("S1 a stand-in's fresh profile is v6 and the load wrote it as v6 with the lock", Session.state(A) == "live" and Session.get(A).version == Schema.VERSION and okR0 and r0 and r0.version == Schema.VERSION and r0.lock ~= nil, r0 and r0.version)
		-- owners only
		local evTok, offTok, rwTok, hiTok = Session.claim("Events"), Session.claim("Offers"), Session.claim("Rewards"), Session.claim("History")
		local p = Session.get(A)
		local refusedAll = Session.mutate(A, function(q) q.specials.sp_giant = { got = 1, stars = 0 } end) == false
			and Session.mutate(A, function(q) q.events.giant = { window = 1, wins = 1 } end) == false
			and Session.mutate(A, function(q) q.offers.fightLost = 1 end) == false
			and Session.mutate(A, function(q) q.book.beaten.z1_t1 = { first = 1, n = 1 } end) == false
			and Session.mutate(A, function(q) q.book.captured.z1_t1 = { first = 1, n = 1 } end) == false
			and Session.mutate(A, function(q) q.stats.wins = 5 end) == false
			and Session.mutate(A, function(q) q.powerBest = 1e9 end) == false
			and Session.mutate(A, function(q) q.events.giant = { window = 1, wins = 1 } end, offTok) == false
			and Session.mutate(A, function(q) q.offers.x = 1 end, evTok) == false
		Session.set(A, "powerBest", 5)
		Session.set(A, "specials", {})
		check("S2 a plain mutate, Session.set and a wrong owner cannot write specials, events, offers, book, stats or powerBest", refusedAll and next(p.specials) == nil and next(p.events) == nil and p.powerBest == p.power)
		local hour = 37
		check("S3 the owners write: Events (specials.sp_giant 2 stars, events.giant window 37 wins 3), Offers (fightLost day 20422), Rewards (specials)",
			Session.mutate(A, function(q) q.specials.sp_giant = { got = 1796479300, stars = 2 }; q.events.giant = { window = hour, wins = 3 } end, evTok)
			and Session.mutate(A, function(q) q.offers.fightLost = 20422 end, offTok)
			and Session.mutate(A, function(q) q.specials.sp_scrap = { got = true, stars = 0 } end, rwTok))
		local before = strip(Session.get(A))
		local st = T.leave(A, "check")
		local _, rL = T.rawRead(A.UserId)
		check("S4 leave saved; the record holds specials, events and offers as set, lock released",
			st == "saved" and rL and rL.lock == nil and Schema.equal(rL.specials, before.specials) and Schema.equal(rL.events, before.events) and Schema.equal(rL.offers, before.offers), j(rL and { s = rL.specials, e = rL.events, o = rL.offers }))
		A = Session.standIn(-9601)
		check("S5 rejoin gives the same profile (specials, events, offers and every other key)", Session.state(A) == "live" and Schema.equal(strip(Session.get(A)), before), j(strip(Session.get(A) or {})))
		-- server hop, clean: leave on this server, load as a NEW server
		local sid0 = T.serverId
		T.leave(A, "check")
		T.crash({})
		A = Session.standIn(-9601)
		local _, rH = T.rawRead(A.UserId)
		check("S6 server hop (clean leave, a new server id): events.giant.window 37 read back, so a second win in hour 37 can be refused; the new server holds the lock",
			Session.state(A) == "live" and T.serverId ~= sid0 and Session.get(A).events.giant.window == hour and rH.lock and rH.lock.server == T.serverId, j(Session.get(A) and Session.get(A).events))
		-- server hop, crash: the old server never released; the lock refuses until the lease, then the win is still there
		Session.mutate(A, function(q) q.events.giant = { window = hour + 1, wins = 4 } end, evTok)
		Session.save(A, "check")
		T.crash({ A })
		Config.Data.LOAD_TRIES, Config.Data.LOAD_GAP_S, Config.Data.LOCK_LEASE_S = 1, 0.1, 2
		local B = Session.standIn(-9601)
		local stB = Session.state(B)
		T.leave(B, "check")
		task.wait(2.2)
		B = Session.standIn(-9601)
		check("S7 server hop after a crash: refused while the old lock is fresh (temp, nothing written), then loads with events.giant window 38 wins 4",
			stB == "temp" and Session.state(B) == "live" and Session.get(B).events.giant.window == hour + 1 and Session.get(B).events.giant.wins == 4, tostring(stB) .. " " .. tostring(Session.state(B)))
		Config.Data.LOAD_TRIES, Config.Data.LOAD_GAP_S, Config.Data.LOCK_LEASE_S = saved.tries, saved.gap, saved.lease
		A = B
		-- the session lock is unchanged
		local _, rA = T.rawRead(A.UserId)
		local stOther = T.tryLoad(A.UserId, "second-server-guid")
		local _, rA2 = T.rawRead(A.UserId)
		check("S8 the session lock: a second server is refused ('locked') and writes nothing", stOther == "locked" and Schema.equal(rA, rA2), stOther)
		T.leave(A, "check")

		-- powerBest
		local C = stand(-9602)
		Session.set(C, "power", 500)
		local b1 = Session.get(C).powerBest
		Session.set(C, "power", 100)
		local b2 = Session.get(C).powerBest
		Session.set(C, "power", 900.5)
		local b3 = Session.get(C).powerBest
		check("S9 powerBest follows Power up (500), stays when Power falls (100 -> still 500), rises again (900.5)", b1 == 500 and b2 == 500 and b3 == 900.5, ("%s %s %s"):format(tostring(b1), tostring(b2), tostring(b3)))
		-- History: book.beaten and stats
		local now0 = os.time()
		local fw = { creatureId = "z2_t3", ratio = 2.456, endsAt = 1, counters = 2 }
		local w1 = History.onFightEnd(C, fw, "win")
		local e1 = Schema.copy(Session.get(C).book.beaten.z2_t3)
		local w2 = History.onFightEnd(C, { creatureId = "z2_t3", ratio = 1.2, endsAt = 1, counters = 0 }, "win")
		local e2 = Session.get(C).book.beaten.z2_t3
		local nEntries = 0
		for _ in pairs(Session.get(C).book.beaten) do nEntries += 1 end
		check("S10 a first win adds ONE book.beaten entry (book.captured untouched: a win is not a capture) { first = now, n = 1, r = 2.46 }; a second win of the same creature: still one entry, n 2, first unchanged, r stays the best",
			w1 and w2 and e1 and e1.n == 1 and e1.r == 2.46 and math.abs(e1.first - now0) <= 2 and e2.n == 2 and e2.first == e1.first and e2.r == 2.46 and nEntries == 1 and next(Session.get(C).book.captured) == nil, j({ e1, e2 }))
		History.onFightEnd(C, { creatureId = "z1_t1", ratio = 0.5, endsAt = 1, counters = 1 }, "loss")
		History.onFightEnd(C, { creatureId = "z1_t1", ratio = 3, counters = 0 }, "win") -- the tutorial fight: no clock
		History.onFightEnd(C, { creatureId = "z3_t2", ratio = 0.8, endsAt = 1, counters = 0, variant = "titan" }, "win")
		local s = Session.get(C).stats
		check("S11 stats: wins 4, counters 3 (a loss counts its counters), underdogs 1 (2.46 counts; the tutorial win at 3x does not), titans 1; a loss adds no book entry",
			s.wins == 4 and s.counters == 3 and s.underdogs == 1 and s.titans == 1 and Session.get(C).book.beaten.z1_t1 ~= nil and Session.get(C).book.beaten.z1_t1.n == 1, j(s))
		History.perfect(C); History.perfect(C); History.perfect(C)
		History.add(C, "carries", 2)
		local beforeFlush = Session.get(C).stats.perfects
		local fl = History.flush(C)
		check("S12 the batch: 3 perfects and 2 carries wait in memory (profile 0), one flush folds them in (3, 2) and empties the batch",
			beforeFlush == 0 and fl and Session.get(C).stats.perfects == 3 and Session.get(C).stats.carries == 2 and History.pending(C) == nil)
		check("S13 an unknown creature id in a fight end adds no book entry (the stats still count)", (function()
			local n0 = Session.get(C).stats.wins
			History.onFightEnd(C, { creatureId = "z9_t9", ratio = 1, endsAt = 1, counters = 0 }, "win")
			return Session.get(C).book.beaten.z9_t9 == nil and Session.get(C).stats.wins == n0 + 1
		end)())
		-- book.captured: the place path (a uid newly on a spot), the manager's "captured" (2026-11-30)
		local cap = function() return Session.get(C).book.captured end
		local uP1, uP2, uB = Session.newUid(C), Session.newUid(C), Session.newUid(C)
		Session.mutate(C, function(qq) table.insert(qq.crate, { uid = uP1, creatureId = "z3_t4", level = 1 }) end)
		local afterCrate = cap().z3_t4
		Session.mutate(C, function(qq) -- the crate take-out placed on spot 5 (Base's placeOp, origin crate)
			for i, b in ipairs(qq.crate) do if b.uid == uP1 then table.remove(qq.crate, i) break end end
			table.insert(qq.bosses, { uid = uP1, creatureId = "z3_t4", level = 1, spot = 5, padCash = 0, padStamp = 0 })
		end)
		local c1 = Schema.copy(cap().z3_t4)
		Session.mutate(C, function(qq) for _, b in ipairs(qq.bosses) do if b.uid == uP1 then b.spot = 6 end end end) -- moved spot to spot
		local c2 = Schema.copy(cap().z3_t4)
		Session.mutate(C, function(qq) for i, b in ipairs(qq.bosses) do if b.uid == uP1 then table.remove(qq.bosses, i) break end end end) -- sold
		Session.mutate(C, function(qq) table.insert(qq.bosses, { uid = uP2, creatureId = "z3_t4", level = 1, spot = 6, padCash = 0, padStamp = 0 }) end) -- a fight carry placed
		local c3 = Schema.copy(cap().z3_t4)
		local markTok = Session.claim("BoughtMark")
		Session.mutate(C, function(qq) table.insert(qq.crate, { uid = uB, creatureId = "z5_t5", level = 1, bought = { source = "spin", buyer = C.UserId } }) end, markTok)
		local cB0 = cap().z5_t5
		Session.mutate(C, function(qq) -- the bought boss taken out of the crate and placed (its mark moves with it)
			for i, b in ipairs(qq.crate) do if b.uid == uB then table.remove(qq.crate, i) break end end
			table.insert(qq.bosses, { uid = uB, creatureId = "z5_t5", level = 1, spot = 7, padCash = 0, padStamp = 0, bought = { source = "spin", buyer = C.UserId } })
		end)
		local cB1 = cap().z5_t5
		check("S13a captured: into the crate = nothing; placed on a spot = { first = now, n = 1 }; moved spot to spot = unchanged; sold = unchanged; another one placed = n 2, first kept",
			afterCrate == nil and c1 and c1.n == 1 and math.abs(c1.first - os.time()) <= 2 and Schema.equal(c2, c1) and c3 and c3.n == 2 and c3.first == c1.first, j({ c1, c2, c3 }))
		check("S13b a bought (spin) boss: in the crate not captured, placed from the crate = captured (the rule is 'placed inside the base')", cB0 == nil and cB1 and cB1.n == 1, j(cB1))
		-- rebirth: power resets, powerBest / book / stats / specials stay
		Session.set(C, "power", 20e6)
		Session.mutate(C, function(q) table.insert(q.bosses, { uid = "c-roo", creatureId = "sp_champ", level = 2, spot = 1, padCash = 0, padStamp = 0 }) end)
		local spAuto = Session.get(C).specials.sp_champ
		local pre = Schema.copy(Session.get(C))
		local okRb = Session.mutate(C, function(q) Rebirth.op(q, C.UserId, os.time(), function() return allSpots() end) end)
		local q = Session.get(C)
		check("S14 a special that appears in bosses gets its specials entry in the same mutate { got = unix, stars = 0 }", type(spAuto) == "table" and type(spAuto.got) == "number" and spAuto.stars == 0, j(spAuto))
		check("S15 rebirth (Rebirth.op in one mutate): Power back to the start, powerBest stays 20,000,000, book, stats and specials unchanged, rebirths +1",
			okRb and q.power == Config.Bag.START_POWER and q.powerBest == 20e6 and Schema.equal(q.book, pre.book) and Schema.equal(q.stats, pre.stats) and Schema.equal(q.specials, pre.specials) and q.rebirths == pre.rebirths + 1,
			j({ pw = q.power, pb = q.powerBest }))
		local beforeC = strip(q)
		T.leave(C, "check")
		C = Session.standIn(-9602)
		check("S16 after rebirth, leave and rejoin: powerBest 20,000,000, book.captured and book.beaten survive", Session.get(C).powerBest == 20e6 and Schema.equal(strip(Session.get(C)), beforeC), j({ pb = Session.get(C).powerBest }))

		-- one UpdateAsync per save, none per mutate
		local S = T.session(C)
		local calls = 0
		local orig = S.store.update
		S.store.update = function(self, key, fn) calls += 1; return orig(self, key, fn) end
		for i = 1, 5 do Session.set(C, "power", 100 + i) end
		History.onFightEnd(C, fw, "win")
		History.perfect(C)
		History.flush(C)
		Session.mutate(C, function(qq) qq.offers.offlineCapped = 20423 end, offTok)
		local nMut = calls
		local okS = Session.save(C, "check")
		local nSave = calls - nMut
		local c0 = calls
		local stL = T.leave(C, "check")
		check("S17 mutates, a win, a History flush and an offer: 0 writes; Session.save: exactly 1 UpdateAsync; the leave: exactly 1",
			nMut == 0 and okS and nSave == 1 and stL == "saved" and calls - c0 == 1, ("mutates %d save %d leave %d"):format(nMut, nSave, calls - c0))
		-- a v6 record is 'newer' to v5 code: the load refuses and writes nothing
		local D = stand(-9603)
		T.leave(D, "check")
		local _, r6 = T.rawRead(D.UserId)
		Schema.VERSION = 5
		local stOld = T.tryLoad(D.UserId, "v5-server")
		Schema.VERSION = saved.version
		local _, r6b = T.rawRead(D.UserId)
		check("S18 a v6 record read by v5 code: the load answers 'newer' and never writes (temp profile; the documented path)", stOld == "newer" and Schema.equal(r6, r6b), stOld)
		-- a v5 record in the store migrates in the load's one write
		local roo = v5of(Schema.fresh())
		roo.crate = { { uid = "s-roo", creatureId = "sp_champ", level = 1 } }
		T.rawWrite(D.UserId, roo)
		D = Session.standIn(-9603)
		local _, r5 = T.rawRead(D.UserId)
		check("S19 a stored v5 Roo owner loads live as v6, written back in the load (version 6, lock, one sp_champ entry)",
			Session.state(D) == "live" and r5.version == Schema.VERSION and r5.lock ~= nil and Schema.equal(r5.specials, { sp_champ = { got = true, stars = 0 } }) and countId(r5, "sp_champ") == 1, j(r5 and r5.specials))
		T.leave(D, "check")
	end)

	-- ------------------------------------------------------------------------------------------------ R: record size
	try("R", function()
		local function big(v6)
			local r = Schema.fresh()
			local uid = 123456789012
			for i = 1, Config.Data.LIMITS.spots do
				table.insert(r.bosses, { uid = uid .. "-" .. (100000 + i), creatureId = "z6_t6", level = Config.Data.LIMITS.bossLevelMax, spot = i, padCash = 1.2345678901234e15, padStamp = 1.7e9 + 0.123456, bought = { source = "spin", buyer = uid }, variant = "titan" })
			end
			for i = 1, 500 do
				table.insert(r.crate, { uid = uid .. "-" .. (200000 + i), creatureId = "z6_t6", level = Config.Data.LIMITS.bossLevelMax, bought = { source = "pack", buyer = uid }, variant = "titan" })
			end
			for _ = 1, Config.Data.PURCHASES_KEPT do table.insert(r.purchases, HttpService:GenerateGUID(false)) end
			for i = 1, 40 do r.flags["Flag" .. i .. "_long_name_x"] = true end
			r.power, r.cash, r.boughtCash = 1.2345678901234e30, 9.87654321e25, 1.234e20
			r.lock = { server = HttpService:GenerateGUID(false), stamp = os.time() }
			if not v6 then
				for _, k in ipairs(V6KEYS) do r[k] = nil end
				r.version = 5
				return r
			end
			-- a full book: every creature id the save accepts at 7 zones (42 + the starter) and every declared special
			Config.Data.LIMITS.zones = 7
			local function full(id)
				r.book.captured[id] = { first = 1796479200, n = 999999999 }
				r.book.beaten[id] = { first = 1796479200, n = 999999999, r = 999999.99 }
			end
			for z = 1, 7 do for t = 1, 6 do full(("z%d_t%d"):format(z, t)) end end
			for t = 1, 4 do full(("z7_t%db"):format(t)) end -- M7 ACCEPT-7: the four second creatures
			full("z1_t0")
			for _, id in ipairs(Ids.SAVE_SPECIALS) do
				full(id)
				r.specials[id] = { got = 1796479200, stars = Config.Data.LIMITS.specialStars }
			end
			for i = 1, Config.Data.LIMITS.eventKeys do r.events[("event_%02d_long_name_x"):format(i)] = { window = 99999999999, wins = 999999999 } end
			for i = 1, Config.Data.LIMITS.offerKeys do r.offers[("offer_%02d_long_name_x"):format(i)] = 9999999 end
			for _, k in ipairs(Schema.STATS) do r.stats[k] = 999999999999 end
			r.powerBest = 1.2345678901234e30
			return r
		end
		local b5, b6 = big(false), big(true)
		local ok6, why6 = Schema.validate(b6)
		Config.Data.LIMITS.zones = saved.zones
		local n5, n6 = #HttpService:JSONEncode(b5), #HttpService:JSONEncode(b6)
		local f6 = Schema.fresh()
		local f5 = v5of(f6)
		local t5, t6 = #HttpService:JSONEncode(f5), #HttpService:JSONEncode(f6)
		local nBook = 0
		for _ in pairs(b6.book.captured) do nBook += 1 end
		print(("SaveV6 SIZE worst case v5 %d bytes, v6 %d bytes (+%d; book.captured and book.beaten %d entries each); fresh v5 %d, fresh v6 %d (+%d); limits %d warn, 4194304 DataStore")
			:format(n5, n6, n6 - n5, nBook, t5, t6, t6 - t5, Config.Data.RECORD_WARN_BYTES))
		check(("R1 worst case with a full book (%d captured + as many beaten: 7 zones x 6, zone 7's four second creatures, the starter, 3 specials; the book grows with Config, never a fixed 36), 3 specials, 16 events, 16 offers: valid, %d bytes (v5 worst %d), under RECORD_WARN_BYTES and 4 MB"):format(nBook, n6, n5),
			ok6 and n6 < Config.Data.RECORD_WARN_BYTES and n6 < 4194304 and nBook == 50, why6)
		check(("R2 a fresh record: v5 %d bytes -> v6 %d bytes"):format(t5, t6), t6 > t5 and t6 - t5 < 400, t6 - t5)
	end)
end)
if not ok then check("the check ran to the end", false, tostring(err)) end

-- ---------------------------------------------------------------- cleanup (always): the stand-in keys this run made, Config back
-- (the keys live in the in-memory store under "HFB_Studio_SaveV6Check": removed and read back while STORE_BASE still names it)
Schema.VERSION = saved.version
Config.Data.LIMITS.zones = saved.zones
Config.Data.LOAD_TRIES, Config.Data.LOAD_GAP_S, Config.Data.LOCK_LEASE_S = saved.tries, saved.gap, saved.lease
local okClean = Config.Data.STORE_BASE == "SaveV6Check"
for _, id in ipairs(ids) do
	pcall(T.rawRemove, id)
	local okR, okRead, r = pcall(T.rawRead, id) -- rawRead itself returns (ok, record)
	if not okR or not okRead or r ~= nil then okClean = false end
end
Config.Data.STORE_BASE = saved.base
check("C1 cleanup: every stand-in key removed, STORE_BASE, LIMITS.zones, the load timers and Schema.VERSION back",
	okClean and Config.Data.STORE_BASE == saved.base and Config.Data.LIMITS.zones == saved.zones and Config.Data.LOCK_LEASE_S == saved.lease and Schema.VERSION == saved.version)
print(("SaveV6 summary: %d PASS, %d FAIL"):format(pass, fail))
