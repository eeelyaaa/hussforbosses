if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- SaveV7 (PTR-1, scripter-playtime, 2026-12-01; requirements/playtime-rewards.md 4.3, team/verification/playtime-rewards.md): save
-- version 7 = the `playtime` key. EDIT MODE, headless, holding the studio lock:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/SaveV7.lua")
-- STAND-IN STORE ONLY: every profile here is a stand-in (user ids -9701..-9709: the in-memory store, never a DataStore) and
-- Config.Data.STORE_BASE points at "SaveV7Check" for the run. The manager's profile and the Players store are never loaded, read or
-- written. Runtime overrides (Schema.VERSION for the v6-code row) are restored; the stand-in keys are removed.
--   V  the schema: version 7, playtime's default / protected / owner / not public / kept through rebirth / reconcile / validator
--   M  the v6 -> v7 step: an empty v6, a v6 holding a Champ Roo and M7's v6 keys, idempotent, a v1 through every step, newer refused
--   S  stand-in sessions: a fresh profile is v7 in the store; owners only; save, leave, rejoin keep playtime; a stored v6 record
--      loads as v7 in the load's one write; a v7 record read by v6 code answers 'newer' and is never written; rebirth keeps playtime
-- Summary line: "SaveV7 summary: <n> PASS, <m> FAIL".
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")
local pass, fail = 0, 0
local function check(label, ok, detail)
	if ok then pass += 1 else fail += 1 end
	print(("%s SaveV7 %s%s"):format(ok and "PASS" or "FAIL", label, (detail ~= nil and not ok) and (" | " .. tostring(detail)) or ""))
end
local function j(v)
	local ok, s = pcall(HttpService.JSONEncode, HttpService, v)
	return ok and s or tostring(v)
end
local function try(label, fn)
	local ok, err = pcall(fn)
	if not ok then check(label .. " (errored)", false, err) end
end

local Config = require(RS.Shared.Config) :: any
local Session = require(SSS.Data.Session)
local Schema = require(SSS.Data.Schema) :: any
local Migrations = require(SSS.Data.Migrations)
local T = Session._test

local guard = workspace:GetAttribute("HFB_AgentGuard")
check("0a the AgentGuard is armed (the manager's profile cannot load)", type(guard) == "number" and guard > os.time(), guard)
check("0b Studio env and the Studio seams exist", Config.Env == "Studio" and T ~= nil and type(T.rawWrite) == "function")
if fail > 0 then
	print(("SaveV7 summary: %d PASS, %d FAIL (stopped before any profile: preconditions)"):format(pass, fail))
	error("SaveV7: preconditions failed", 0)
end

local saved = { base = Config.Data.STORE_BASE, version = Schema.VERSION }
Config.Data.STORE_BASE = "SaveV7Check"
local ids = {}
local function stand(id)
	table.insert(ids, id)
	return Session.standIn(id)
end
local function strip(p)
	local c = Schema.copy(p)
	c.spots, c.carry, c.lock, c.leftAt = nil, nil, nil, nil
	return c
end
local function v6of(r)
	local c = Schema.copy(r)
	c.playtime = nil
	c.version = 6
	return c
end
local DEF = { day = 0, seconds = 0, claimed = 0 }

local ok, err = pcall(function()
	try("V", function()
		check("V1 Schema.VERSION 7, DEFAULTS.version 7, steps[6] (v6 -> v7) and a step from every older version",
			Schema.VERSION == 7 and Schema.DEFAULTS.version == 7 and type(Migrations.steps[6]) == "function"
			and (function() for v = 1, Schema.VERSION - 1 do if type(Migrations.steps[v]) ~= "function" then return false end end return true end)(), Schema.VERSION)
		local owners = {}
		for name, set in pairs(Schema.CLAIMS) do if set.playtime then table.insert(owners, name) end end
		check("V2 playtime: default { day 0, seconds 0, claimed 0 }, protected, not public, owner PlaytimeRewards only, KEPT through rebirth (not RESET)",
			Schema.equal(Schema.DEFAULTS.playtime, DEF) and Schema.PROTECTED.playtime == true and not Schema.PUBLIC.playtime
			and #owners == 1 and owners[1] == "PlaytimeRewards" and table.find(Config.Rebirth.KEPT, "playtime") ~= nil and table.find(Config.Rebirth.RESET, "playtime") == nil, j(owners))
		local f = Schema.fresh()
		local okF, whyF = Schema.validate(f)
		f.playtime.seconds = 99
		check("V3 a fresh profile is v7 with playtime at its default, valid; fresh profiles never share the nested default",
			okF and Schema.fresh().version == 7 and Schema.equal(Schema.fresh().playtime, DEF) and Schema.equal(Schema.DEFAULTS.playtime, DEF), whyF)
		local function v(fn)
			local r = Schema.fresh()
			fn(r)
			return (Schema.validate(r))
		end
		check("V4 the validator: accepts { 20423, 3600, 255 } and nil (a v6 record before its step); refuses day -1, day 1.5, seconds 86401, seconds 2.5, seconds NaN, claimed 65536 (SF-1: the fixed limit 0xFFFF), claimed 1.5, claimed -1, an extra field, a missing field, a string",
			v(function(r) r.playtime = { day = 20423, seconds = 3600, claimed = 255 } end) and v(function(r) r.playtime = nil end)
			and not v(function(r) r.playtime = { day = -1, seconds = 0, claimed = 0 } end)
			and not v(function(r) r.playtime = { day = 1.5, seconds = 0, claimed = 0 } end)
			and not v(function(r) r.playtime = { day = 1, seconds = 86401, claimed = 0 } end)
			and not v(function(r) r.playtime = { day = 1, seconds = 2.5, claimed = 0 } end)
			and not v(function(r) r.playtime = { day = 1, seconds = 0 / 0, claimed = 0 } end)
			and not v(function(r) r.playtime = { day = 1, seconds = 0, claimed = 65536 } end)
			and not v(function(r) r.playtime = { day = 1, seconds = 0, claimed = 1.5 } end)
			and not v(function(r) r.playtime = { day = 1, seconds = 0, claimed = -1 } end)
			and not v(function(r) r.playtime = { day = 1, seconds = 0, claimed = 0, bonus = 1 } end)
			and not v(function(r) r.playtime = { day = 1, seconds = 0 } end)
			and not v(function(r) r.playtime = "x" end))
		local part = Schema.fresh()
		part.playtime = { day = 20423 }
		local rec = Schema.reconcile(part)
		local kept = Schema.fresh()
		kept.playtime = { day = 20423, seconds = 1234, claimed = 5 }
		local rk = Schema.reconcile(kept)
		check("V5 reconcile: a playtime missing fields gets them at their defaults ({ day 20423, seconds 0, claimed 0 }); a whole playtime is kept as it is",
			Schema.equal(rec.playtime, { day = 20423, seconds = 0, claimed = 0 }) and Schema.equal(rk.playtime, { day = 20423, seconds = 1234, claimed = 5 }), j(rec.playtime))
		local seen, dup, miss = {}, {}, {}
		for _, list in ipairs({ Config.Rebirth.RESET, Config.Rebirth.KEPT }) do
			for _, k in ipairs(list) do if seen[k] then table.insert(dup, k) end seen[k] = true end
		end
		for k in pairs(Schema.DEFAULTS) do if not seen[k] then table.insert(miss, k) end end
		check("V6 Rebirth RESET + KEPT name every v7 key exactly once", #dup == 0 and #miss == 0, "dup " .. table.concat(dup, ",") .. " miss " .. table.concat(miss, ","))
	end)

	try("M", function()
		local now = os.time()
		local empty = v6of(Schema.fresh())
		local m = Migrations.run(Schema.copy(empty), Schema.VERSION)
		local okM, whyM = Schema.validate(m)
		local lost = {}
		for k, val in pairs(empty) do if k ~= "version" and not Schema.equal(m[k], val) then table.insert(lost, k) end end
		check("M1 an empty v6 record -> v7: valid, version 7, playtime { 0, 0, 0 }, every v6 value unchanged", okM and m.version == 7 and Schema.equal(m.playtime, DEF) and #lost == 0, whyM or table.concat(lost, ","))
		-- a v6 that holds a Champ Roo (spot and crate) and M7's v6 keys with values
		local full = Schema.fresh()
		full.power, full.cash, full.rebirths = 5e6, 123456, 2
		full.bosses = { { uid = "m2-1", creatureId = "sp_champ", level = 3, spot = 3, padCash = 7, padStamp = now }, { uid = "m2-2", creatureId = "z2_t3", level = 4, spot = 1, padCash = 1, padStamp = now } }
		full.crate = { { uid = "m2-3", creatureId = "sp_champ", level = 1 } }
		full.specials = { sp_champ = { got = 1796479300, stars = 2 } }
		full.events = { giant = { window = 37, wins = 3 } }
		full.offers = { fightLost = 20422 }
		full.powerBest = 16e6
		full.book = { captured = { sp_champ = { first = 0, n = 1 }, z2_t3 = { first = 5, n = 2 } }, beaten = { z2_t3 = { first = 5, n = 4, r = 1.5 } } }
		full.stats.wins, full.stats.titans = 9, 1
		full.daily = { lastDay = 20420, nextIndex = 4, weeks = 1 }
		local v6 = v6of(full)
		local okV6 = Schema.validate(v6)
		local m2 = Migrations.run(Schema.copy(v6), Schema.VERSION)
		local ok2, why2 = Schema.validate(m2)
		local lost2 = {}
		for k, val in pairs(v6) do if k ~= "version" and not Schema.equal(m2[k], val) then table.insert(lost2, k) end end
		check("M2 a v6 Champ Roo owner with M7's v6 keys (specials, events, offers, powerBest, book, stats) -> v7: valid, every v6 value unchanged (both Roos, the book, the stats), playtime default",
			okV6 and ok2 and m2.version == 7 and #lost2 == 0 and Schema.equal(m2.playtime, DEF) and #m2.crate == 1 and m2.specials.sp_champ.stars == 2, why2 or table.concat(lost2, ","))
		local withPt = Schema.copy(v6)
		withPt.playtime = { day = 20423, seconds = 777, claimed = 3 }
		local kept = Migrations.steps[6](withPt)
		local rt = Migrations.run(Schema.copy(m2), Schema.VERSION)
		check("M3 idempotent: a v6-stamped record that already holds playtime keeps it; the steps on a v7 record are the identity",
			Schema.equal(kept.playtime, { day = 20423, seconds = 777, claimed = 3 }) and Schema.equal(rt, m2))
		local v1 = {
			version = 1, power = 77, cash = 900, boughtCash = 100, strengthLevel = 3, speedLevel = 2, rebirths = 1,
			bosses = { { uid = "k-1", creatureId = "z1_t2", level = 2, spot = 1, padCash = 5, padStamp = 1 } },
			crate = { { uid = "k-2", creatureId = "z1_t1", level = 1, bought = { source = "spin", buyer = -9701 } } },
			zonesBeaten = { 1 }, spinTickets = 2, breakerCharges = 3, starterPackGiven = false, purchases = { "old-receipt-1" }, nextUid = 9,
			leftAt = 0, shieldReadyAt = now + 50, transferNote = { { uid = "k-gone", to = 555 } }, flags = { Joined = true }, settings = { music = 0.4, effects = 1 },
		}
		local m1 = Schema.reconcile(Migrations.run(Schema.copy(v1), Schema.VERSION))
		local ok1, why1 = Schema.validate(m1)
		check("M4 a v1 record (Saving/c's) through v1 -> ... -> v7: valid, version 7, playtime default, kept values", ok1 and m1.version == 7 and Schema.equal(m1.playtime, DEF) and m1.cash == 900, why1)
		local okNewer = pcall(Migrations.run, Schema.copy(m2), 6)
		check("M5 v6 code given a v7 record: Migrations.run refuses it as newer (errors)", not okNewer)
	end)

	try("S", function()
		local Rebirth = require(SSS.Systems.Rebirth) :: any
		local A = stand(-9701)
		local okR0, r0 = T.rawRead(A.UserId)
		check("S1 a stand-in's fresh profile is v7 with playtime, and the load wrote it as v7 with the lock",
			Session.state(A) == "live" and Session.get(A).version == 7 and Schema.equal(Session.get(A).playtime, DEF) and okR0 and r0 and r0.version == 7 and Schema.equal(r0.playtime, DEF) and r0.lock ~= nil, r0 and r0.version)
		local tok = Session.claim("PlaytimeRewards")
		local refused = Session.mutate(A, function(q) q.playtime.seconds = 60 end) == false
			and Session.mutate(A, function(q) q.playtime.claimed = 1 end, Session.claim("Rewards")) == false
		Session.set(A, "playtime", { day = 1, seconds = 1, claimed = 1 })
		check("S2 a plain mutate, Session.set and another owner (Rewards) cannot write playtime", refused and Schema.equal(Session.get(A).playtime, DEF))
		local okW = Session.mutate(A, function(q) q.playtime = { day = 20423, seconds = 1234, claimed = 5 } end, tok)
		local badW = Session.mutate(A, function(q) q.playtime.seconds = 90000 end, tok)
		check("S3 the PlaytimeRewards owner writes { 20423, 1234, 5 }; a value out of range (90000 s) is refused even for the owner", okW and not badW and Session.get(A).playtime.seconds == 1234)
		local before = strip(Session.get(A))
		local st = T.leave(A, "check")
		local _, rL = T.rawRead(A.UserId)
		A = Session.standIn(-9701)
		check("S4 leave saved playtime in the record (lock released); rejoin gives the same profile",
			st == "saved" and rL and rL.lock == nil and Schema.equal(rL.playtime, before.playtime) and Session.state(A) == "live" and Schema.equal(strip(Session.get(A)), before), j(rL and rL.playtime))
		-- rebirth keeps playtime
		Session.set(A, "power", 20e6)
		local okRb = Session.mutate(A, function(q) Rebirth.op(q, A.UserId, os.time(), function() local t = {} for i = 1, 17 do t[i] = true end return t end) end)
		check("S5 rebirth (Rebirth.op in one mutate): playtime unchanged { 20423, 1234, 5 }", okRb and Schema.equal(Session.get(A).playtime, { day = 20423, seconds = 1234, claimed = 5 }), j(Session.get(A).playtime))
		T.leave(A, "check")
		-- a stored v6 record loads as v7 in the load's one write
		local B = stand(-9702)
		T.leave(B, "check")
		local v6 = v6of(Schema.fresh())
		v6.cash = 4321
		v6.crate = { { uid = "s-roo", creatureId = "sp_champ", level = 1 } }
		v6.specials = { sp_champ = { got = true, stars = 0 } }
		T.rawWrite(B.UserId, v6)
		local _, r6 = T.rawRead(B.UserId)
		B = Session.standIn(-9702)
		local _, r7 = T.rawRead(B.UserId)
		check("S6 a stored v6 record (Roo in the crate) loads live as v7, written back in the load: version 7, playtime default, lock, cash and the Roo kept",
			r6 and r6.version == 6 and r6.playtime == nil and Session.state(B) == "live" and r7.version == 7 and Schema.equal(r7.playtime, DEF) and r7.lock ~= nil
			and r7.cash == 4321 and #r7.crate == 1 and r7.crate[1].creatureId == "sp_champ", j(r7 and { v = r7.version, pt = r7.playtime }))
		-- a v7 record read by v6 code: 'newer', nothing written
		Session.mutate(B, function(q) q.playtime = { day = 20424, seconds = 300, claimed = 1 } end, tok)
		T.leave(B, "check")
		local _, rv7 = T.rawRead(B.UserId)
		Schema.VERSION = 6
		local stOld = T.tryLoad(B.UserId, "v6-server")
		Schema.VERSION = saved.version
		local _, rv7b = T.rawRead(B.UserId)
		check("S7 a v7 record read by v6 code: the load answers 'newer' and never writes (temp profile; playtime { 20424, 300, 1 } still in the store)",
			stOld == "newer" and Schema.equal(rv7, rv7b) and rv7b.version == 7 and rv7b.playtime.seconds == 300, stOld)
		-- the reason for the bump: v6 code's reconcile would drop playtime
		local d0 = Schema.DEFAULTS.playtime
		Schema.DEFAULTS.playtime = nil
		local dropped = Schema.reconcile(Schema.copy(rv7b)).playtime == nil
		Schema.DEFAULTS.playtime = d0
		-- SF-1: a record with bits above #GIFTS (a longer ladder that was later shortened) validates and loads live
		local C9 = stand(-9703)
		T.leave(C9, "check")
		local hi = Schema.fresh()
		hi.playtime = { day = 20425, seconds = 3600, claimed = bit32.bor(0x00FF, 0x0100, 0x8000) }
		local okHi = Schema.validate(hi)
		T.rawWrite(C9.UserId, hi)
		C9 = Session.standIn(-9703)
		local nG = #Config.PlaytimeRewards.GIFTS
		check(("S9 SF-1: claimed with bits above #GIFTS (%d) set (0x81FF) validates, loads live and keeps the bits; 0xFFFF is the limit"):format(nG),
			okHi and Session.state(C9) == "live" and Session.get(C9).playtime.claimed == 0x81FF and Schema.validate((function() local r = Schema.fresh(); r.playtime = { day = 1, seconds = 0, claimed = 0xFFFF }; return r end)()),
			tostring(Session.state(C9)))
		T.leave(C9, "check")
		check("S8 why the bump (not 'reconcile fills it'): a reconcile without the v7 key drops playtime, so v6 code must never write a v7 record", dropped and Schema.DEFAULTS.playtime ~= nil)
	end)
end)
if not ok then check("the check ran to the end", false, tostring(err)) end

Schema.VERSION = saved.version
local okClean = Config.Data.STORE_BASE == "SaveV7Check"
for _, id in ipairs(ids) do
	pcall(T.rawRemove, id)
	local okR, okRead, r = pcall(T.rawRead, id)
	if not okR or not okRead or r ~= nil then okClean = false end
end
Config.Data.STORE_BASE = saved.base
check("C1 cleanup: every stand-in key removed, STORE_BASE and Schema.VERSION back", okClean and Config.Data.STORE_BASE == saved.base and Schema.VERSION == saved.version)
print(("SaveV7 summary: %d PASS, %d FAIL"):format(pass, fail))
