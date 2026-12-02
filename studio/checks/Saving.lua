if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M2-09: the saving checks (gate rows S14, S15; team/requirements/m2-gate.md). Data/Session, Store, Schema,
-- Migrations, Purchases against the Studio DataStore and the stand-in memory store. (M3-F8: phase d, the transfer by
-- uid, went with Data/Transfer; phase c now also loads a pre-removal v1 record through the real v1 -> v2 step.)
-- (M3-FC-2: schema v3. Phase c runs v1 and v2 records through the real steps to v3 and stands in a v4; phase d checks
-- the v3 keys: fresh record, round trip, protection and claims, the rebirth reset data, load clamps, the lock, size.)
--
-- Two ways to run it, holding the studio lock:
--   EDIT MODE (installs): require(game.ServerStorage.DevSync:Clone()).run("checks/Saving.lua")
--     syncs nothing; fetches this file and checks/SkinCheck3.lua from the sync server and installs them as
--     ServerStorage.TmpChecksData.{Saving, SkinCheck3} (each wrapped as `return function(...) <file> end`).
--   PLAY MODE (one run_script_in_play_mode / start_play call per phase, each well under 90 s):
--     require(game.ServerStorage.TmpChecksData.Saving)("a")   -- save/leave/rejoin, second session, protected
--                                                              -- fields, content by id, autosave, shutdown
--     require(game.ServerStorage.TmpChecksData.Saving)("b")   -- foreign lock -> temp -> background swap, load
--                                                              -- error, failed save, receipts
--     require(game.ServerStorage.TmpChecksData.Saving)("c")   -- real v1 -> v3 and v2 -> v3 steps; a stand-in v4;
--                                                              -- newer record never written
--     require(game.ServerStorage.TmpChecksData.Saving)("d")   -- v3 keys: fresh, round trip (M6-D7-1: + the special on a
--                                                              -- spot and in the crate, 5 rows), claims, rebirth reset,
--                                                              -- load clamps, lock unchanged, record size
--     require(game.ServerStorage.TmpChecksData.Saving)("e")   -- M7-R0 save v6 on the DataStore: fresh v6, specials/events/
--                                                              -- offers/powerBest/book/stats round trip, the History batch
--                                                              -- lands in the leave's one write, a server hop keeps the
--                                                              -- Boss Hour win, a v5 Champ Roo owner migrates in the load,
--                                                              -- one UpdateAsync per save (the pure and stand-in rows:
--                                                              -- checks/SaveV6.lua, edit mode)
--   Clean up in edit mode: game.ServerStorage.TmpChecksData:Destroy()
--
-- Every phase moves the test player to the CHECK store (Config.Data.STORE_BASE = "PlayersCheck", so the record
-- is HFB_Studio_PlayersCheck/player_<id>) and back at the end; the player's normal Studio record is only left and
-- re-joined. Stand-ins (user id <= 0) live in the memory store. Hooks set here are cleared. Lines:
-- "Saving: PASS|FAIL ..." and one "CHECK Saving/<phase> pass=<n> fail=<m>" summary.
local phase = ...
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

if not RunService:IsRunning() then
	-- Edit mode: install.
	local HttpService = game:GetService("HttpService")
	local BASE = "http://127.0.0.1:34874"
	local old = ServerStorage:FindFirstChild("TmpChecksData")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "TmpChecksData"
	for _, name in ipairs({ "Saving", "SkinCheck3" }) do
		local src = HttpService:GetAsync(BASE .. "/studio/checks/" .. name .. ".lua", true)
		local m = Instance.new("ModuleScript")
		m.Name = name
		m.Source = "return function(...)\n" .. src .. "\nend\n"
		m.Parent = folder
	end
	folder.Parent = ServerStorage
	print("Saving: installed ServerStorage.TmpChecksData (Saving, SkinCheck3); play calls: Saving a, b, c, d")
else
	local Players = game:GetService("Players")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local SSS = game:GetService("ServerScriptService")
	local HttpService = game:GetService("HttpService")
	local Config = require(ReplicatedStorage.Shared.Config)
	local TestHooks = require(ReplicatedStorage.Shared.TestHooks)
	local Session = require(SSS.Data.Session)
	-- If Main.server failed before starting the data layer (a broken file elsewhere in a sync), start it here so
	-- the data checks still run; the failure is printed as a FAIL line so it is not hidden.
	if not ReplicatedStorage:WaitForChild("Remotes", 15) then
		print("Saving: FAIL " .. tostring(phase) .. "/Main.server did not start (Remotes missing): starting Net + Session here")
		require(ReplicatedStorage.Shared.Net).serverInit()
		Session.start()
	end
	local T = Session._test
	local Schema = T.schema
	local Store = T.store

	local pass, fail = 0, 0
	local function check(ok: any, what: string, detail: any?)
		if ok then
			pass += 1
		else
			fail += 1
		end
		print(("Saving: %s %s/%s%s"):format(ok and "PASS" or "FAIL", tostring(phase), what, detail ~= nil and (" (" .. tostring(detail) .. ")") or ""))
	end
	local function j(v: any): string
		local ok, s = pcall(HttpService.JSONEncode, HttpService, v)
		return ok and s or tostring(v)
	end
	local function waitFor(fn: () -> boolean, secs: number): boolean
		local t0 = os.clock()
		while os.clock() - t0 < secs do
			if fn() then
				return true
			end
			task.wait(0.1)
		end
		return fn()
	end
	local function strip(p: any): any
		local c = Schema.copy(p)
		c.spots, c.carry, c.lock, c.leftAt = nil, nil, nil, nil
		-- PTR-2 (2026-12-01): playtime is a live clock (Systems/PlaytimeRewards, on in Studio): the join moves a day-0 record to today
		-- and the leave writes the seconds played, so it legitimately differs between these snapshots. Its own round trip (save,
		-- leave, rejoin, v6 -> v7, newer refused) is checks/SaveV7.lua S4-S7 and checks/PlaytimeRewards.lua G1.
		c.playtime = nil
		return c
	end
	local function hasUid(r: any, uid: string): number
		local n = 0
		if type(r) ~= "table" then
			return 0
		end
		for _, list in ipairs({ r.bosses or {}, r.crate or {} }) do
			for _, b in ipairs(list) do
				if b.uid == uid then
					n += 1
				end
			end
		end
		return n
	end

	-- Saved defaults, restored at the end whatever happens.
	local SAVED = Schema.copy(Config.Data)
	local function restoreConfig()
		for k, v in pairs(SAVED) do
			(Config.Data :: any)[k] = Schema.copy(v)
		end
	end

	local P = Players:GetPlayers()[1]
	local t0 = os.clock()
	while not P and os.clock() - t0 < 20 do
		task.wait(0.1)
		P = Players:GetPlayers()[1]
	end
	assert(P, "no player")
	waitFor(function()
		local st = Session.state(P)
		return st ~= nil and st ~= "loading"
	end, 30)
	local uid0 = P.UserId

	-- To the check store (taking a stale check-store lock left by an aborted run), then real locks from here on.
	local function toCheckStore()
		T.leave(P, "check")
		Config.Data.STORE_BASE = "PlayersCheck"
		Config.Data.STUDIO_TAKE_LOCK_ON_JOIN = true
		T.join(P)
		Config.Data.STUDIO_TAKE_LOCK_ON_JOIN = false
		check(Session.state(P) == "live" and Store.storeName() == "HFB_Studio_PlayersCheck", "on the check store", Store.storeName() .. " " .. tostring(Session.state(P)))
	end
	local function back()
		T.leave(P, "check")
		restoreConfig()
		T.join(P)
		TestHooks.clearAll()
	end

	local function run()
		toCheckStore()
		local key = Store.key(uid0)

		if phase == "a" then
			-- a1: the load took the lock, as this server.
			local ok, r = T.rawRead(uid0)
			check(ok and type(r) == "table" and type(r.lock) == "table" and r.lock.server == T.serverId, "load took the lock", ok and j(r and r.lock))
			check(Config.Env == "Studio" and Store.storeName():find("Studio", 1, true) ~= nil, "store name carries Config.Env", Store.storeName())

			-- a2: save, leave, rejoin gives the same profile.
			Session.wipe(P)
			Session.set(P, "power", 1234.5)
			Session.addCash(P, 500)
			Session.addCash(P, 300, true)
			Session.set(P, "strengthLevel", 5)
			Session.set(P, "speedLevel", 3)
			Session.addZoneBeaten(P, 2)
			Session.addZoneBeaten(P, 1)
			local u1, u2 = Session.newUid(P), Session.newUid(P)
			local okM = Session.mutate(P, function(p)
				table.insert(p.bosses, { uid = u1, creatureId = "z2_t3", level = 4, spot = 2, padCash = 12.5, padStamp = workspace:GetServerTimeNow() })
				table.insert(p.crate, { uid = u2, creatureId = "z1_t1", level = 1 })
				p.flags.Joined = true
				p.settings.music = 0.5
				p.settings.shake = false
				p.settings.reducedMotion = true
				p.spinTickets = 3
			end)
			-- M5 G2: a tutorial-done profile (as every M2-M4 save is), so the rejoin's tutorial join decision has nothing to write
			Session.mutate(P, function(p)
				p.tutorialDone = true
				p.welcomePadCash = true
			end, Session.claim("Tutorial"))
			check(okM and u1 ~= nil and u2 ~= nil and u1 ~= u2 and u1:find(tostring(uid0) .. "-", 1, true) == 1, "mutate + newUid", tostring(u1) .. " " .. tostring(u2))
			local before = strip(Session.get(P))
			local st = T.leave(P, "check")
			check(st == "saved", "leave saved", st)
			local okR, rec = T.rawRead(uid0)
			check(okR and rec ~= nil and rec.lock == nil, "leave released the lock", okR and j(rec and rec.lock))
			check(okR and Schema.equal(strip(rec), before), "record = profile at leave", okR and j(strip(rec)) or "read failed")
			check(type(rec) == "table" and type(rec.leftAt) == "number" and rec.leftAt > 0, "leftAt saved", rec and rec.leftAt)
			T.join(P)
			check(Session.state(P) == "live" and Schema.equal(strip(Session.get(P)), before), "rejoin gives the same profile", j(strip(Session.get(P) or {})))
			do
				-- M3 Feel options: settings.shake / settings.reducedMotion (booleans) survive the save and the rejoin
				local st = (Session.get(P) :: any).settings
				check(st.shake == false and st.reducedMotion == true and st.music == 0.5, "settings.shake = false and settings.reducedMotion = true survive leave and rejoin", j(st))
				local _, rs = T.rawRead(uid0)
				check(type(rs) == "table" and rs.settings.shake == false and rs.settings.reducedMotion == true, "the stored record carries both booleans", rs and j(rs.settings))
				-- the settings handler (Session.applySettings): partial, typed, rounded, refusing bad input
				local function cur() return (Session.get(P) :: any).settings end
				check(Session.applySettings(P, { shake = true }) and cur().shake == true and cur().reducedMotion == true and cur().music == 0.5, "applySettings { shake = true }: only shake changes", j(cur()))
				check(Session.applySettings(P, { reducedMotion = false, music = 0.33, effects = 0.8 }) and cur().reducedMotion == false and cur().shake == true and math.abs(cur().music - 0.35) < 1e-9 and cur().effects == 0.8, "applySettings mixed: booleans set, music rounded to 0.05 (0.33 -> 0.35)", j(cur()))
				local snap = j(cur())
				local bad = { { shake = 1 }, { reducedMotion = "yes" }, { shake = true, music = "loud" }, { music = 2 }, { effects = -0.1 }, {}, { other = true }, "x", 5 }
				local refusedAll = true
				for _, b in ipairs(bad) do
					if Session.applySettings(P, b :: any) then refusedAll = false end
				end
				check(refusedAll and j(cur()) == snap, "applySettings refuses wrong types, out-of-range, empty and unknown-only messages and changes nothing", j(cur()))
				local okV, whyV = Schema.validate(strip(Session.get(P)))
				local rec2 = Schema.fresh()
				rec2.settings.shake = "no"
				local okBad = Schema.validate(rec2)
				local rec3 = Schema.fresh()
				rec3.settings.reducedMotion = nil
				local okNil = Schema.validate(rec3)
				check(okV and not okBad and not okNil and Schema.fresh().settings.shake == true and Schema.fresh().settings.reducedMotion == false, "validate: booleans required; fresh record defaults shake = true, reducedMotion = false", tostring(whyV))
				local old = Schema.fresh()
				old.settings = { music = 0.4, effects = 1 }
				local rec4 = Schema.reconcile(old)
				check(rec4.settings.shake == true and rec4.settings.reducedMotion == false and rec4.settings.music == 0.4 and Schema.validate(rec4), "a record saved before the keys loads with the defaults (reconcile)")
			end
			local sp = (Session.get(P) :: any).spots
			check(sp and sp[2] and sp[2].uid == u1, "M1 spots view rebuilt from bosses", j(sp))

			-- a3: a second session cannot take the locked profile; the record is not written.
			local _, recA = T.rawRead(uid0)
			local stB = T.tryLoad(uid0, "second-server-guid")
			local _, recB = T.rawRead(uid0)
			check(stB == "locked", "second session refused", stB)
			check(recB and recB.lock and recB.lock.server == T.serverId and Schema.equal(recA, recB), "locked record untouched by the refused load")
			check(T.serverId ~= game.JobId and #T.serverId >= 32, "lock id is a per-server GUID, not JobId", T.serverId)

			-- a4: protected fields (M2-02 M1) and validation.
			local p = Session.get(P) :: any
			local bc = p.boughtCash
			check(Session.mutate(P, function(q)
				q.boughtCash += 100
			end) == false and p.boughtCash == bc, "mutate cannot write boughtCash")
			Session.set(P, "boughtCash", 9999)
			check(p.boughtCash == bc, "set refuses boughtCash")
			for _, k in ipairs({ "zonesBeaten", "purchases", "nextUid", "starterPackGiven", "version", "upgrades", "petsShown", "petsChosen" }) do
				local was = Schema.copy(p[k])
				local okX = Session.mutate(P, function(q)
					if type(q[k]) == "table" then
						table.insert(q[k], if k == "zonesBeaten" then 6 else "x")
					elseif type(q[k]) == "boolean" then
						q[k] = not q[k]
					else
						q[k] += 1
					end
				end)
				check(okX == false and Schema.equal(p[k], was), "mutate cannot write " .. k)
			end
			check(Session.mutate(P, function(q)
				q.crate[1].bought = { source = "spin", buyer = uid0 }
			end) == false and p.crate[1].bought == nil, "mutate cannot set a bought mark")
			check(Session.mutate(P, function(q)
				table.insert(q.crate, { uid = "f-1", creatureId = "z1_t2", level = 1, bought = { source = "pack", buyer = uid0 } })
			end) == false, "mutate cannot add a bought boss")
			local tok = Session.claim("BoughtMark")
			check(Session.mutate(P, function(q)
				q.crate[1].bought = { source = "spin", buyer = uid0 }
			end, tok) == true and p.crate[1].bought ~= nil, "the BoughtMark token can set a mark")
			check(Session.mutate(P, function(q)
				q.crate[1].bought = nil
			end) == false and p.crate[1].bought ~= nil, "mutate cannot clear a bought mark")
			local pw = p.power
			check(Session.mutate(P, function(q)
				q.power = 1
				error("boom")
			end) == false and p.power == pw, "fn error: nothing applied")
			check(Session.mutate(P, function(q)
				q.power = 0 / 0
			end) == false and p.power == pw, "NaN refused")
			check(Session.mutate(P, function(q)
				q.cash = math.huge
			end) == false, "infinity refused")
			check(Session.mutate(P, function(q)
				q.strengthLevel = Config.Bag.STRENGTH_MAX + 1 -- LVL-1: 36 (was the literal 31)
			end) == false, "level out of range refused (Strength max + 1)")
			check(Session.mutate(P, function(q)
				q.crate[1].creatureId = "Chomp Frog"
			end) == false, "a name instead of an id refused")
			check(Session.setZonesBeatenForTest ~= nil and Session.setZonesBeatenForTest(P, { 3, 1 }) and Schema.equal(p.zonesBeaten, { 1, 3 }), "setZonesBeatenForTest (Studio) replaces the list", j(p.zonesBeaten))
			-- M7 ACCEPT-7 (scripter D): the save accepts zones 1..LIMITS.zones (7), so the bad zone is the one past it
			check(Session.setZonesBeatenForTest(P, { Config.Data.LIMITS.zones + 1 }) == false and Schema.equal(p.zonesBeaten, { 1, 3 }), "setZonesBeatenForTest refuses a bad zone (LIMITS.zones + 1)")
			Session.setZonesBeatenForTest(P, { 1, 2 })
			check(Session.addCash(P, -5) == false and Session.spendCash(P, p.cash + 1) == false, "negative add / overspend refused")
			-- boughtCash = min(boughtCash, cash): cash 800, bought 300; set cash 100 -> bought 100; spend 40 -> 60/60.
			check(p.cash == 800 and p.boughtCash == 300, "cash 800, bought 300", p.cash .. "/" .. p.boughtCash)
			Session.set(P, "cash", 100)
			check(p.cash == 100 and p.boughtCash == 100, "set(cash) lowers boughtCash", p.cash .. "/" .. p.boughtCash)
			Session.spendCash(P, 40)
			check(p.cash == 60 and p.boughtCash == 60, "spendCash keeps boughtCash <= cash", p.cash .. "/" .. p.boughtCash)
			Session.mutate(P, function(q)
				q.cash = 10
			end)
			check(p.boughtCash == 10, "mutate lowering cash lowers boughtCash", p.boughtCash)
			Session.addCash(P, 50, true)
			check(p.cash == 60 and p.boughtCash == 60, "addCash(bought) raises both", p.cash .. "/" .. p.boughtCash)

			-- a5: content saved by id only (scan of the saved record).
			Session.save(P, "check")
			local _, recC = T.rawRead(uid0)
			local names = {}
			local function collect(t: any)
				for _, v in pairs(t) do
					if type(v) == "table" then
						collect(v)
					elseif type(v) == "string" and #v >= 3 and not string.match(v, "^%l[%w_]*$") then
						-- M7 W1 merge: an identifier-shaped word ("today", "tomorrow": the calendar's lowercase UI words) is skipped. It
						-- cannot be told from a save key or id (invites.today), and a content name (creature, zone, product) is never
						-- shaped so (capitalised or spaced), which is what this scan is for
						names[v] = true
					end
				end
			end
			local okN, namesMod = pcall(require, ReplicatedStorage.Skins.brickbrawl.Names)
			check(okN, "brickbrawl Names loads (for the scan)", not okN and tostring(namesMod) or nil)
			if okN then
				collect(namesMod)
			end
			local bad = {}
			local function scan(t: any, path: string)
				for k, v in pairs(t) do
					local here = path .. "." .. tostring(k)
					if type(k) == "string" and names[k] and path ~= ".flags" then
						table.insert(bad, here .. " key")
					end
					if type(v) == "table" then
						scan(v, here)
					elseif type(v) == "string" and names[v] then
						table.insert(bad, here .. "=" .. v)
					elseif typeof(v) ~= "string" and typeof(v) ~= "number" and typeof(v) ~= "boolean" then
						table.insert(bad, here .. " " .. typeof(v))
					end
				end
			end
			scan(recC, "")
			local ids = true
			for _, list in ipairs({ recC.bosses, recC.crate }) do
				for _, b in ipairs(list) do
					ids = ids and require(ReplicatedStorage.Shared.Ids).parseCreature(b.creatureId) ~= nil
				end
			end
			check(#bad == 0 and ids, "saved record holds ids only (no skin name, no Instance)", #bad > 0 and table.concat(bad, ", ") or nil)

			-- a6: autosave writes and renews the lock.
			local _, r0 = T.rawRead(uid0)
			Config.Data.AUTOSAVE_S = 2
			Session.set(P, "power", 777)
			local seen = waitFor(function()
				local _, r = T.rawRead(uid0)
				return r and r.power == 777
			end, 8)
			local _, r1 = T.rawRead(uid0)
			check(seen, "autosave wrote within AUTOSAVE_S", r1 and r1.power)
			check(r1 and r0 and r1.lock and r0.lock and r1.lock.stamp >= r0.lock.stamp and r1.lock.server == T.serverId, "autosave renewed the lock")
			Config.Data.AUTOSAVE_S = SAVED.AUTOSAVE_S

			-- a7: a simulated shutdown saves (the BindToClose path, called directly) and releases.
			Session.set(P, "power", 888)
			local rep = T.shutdown()
			local _, r2 = T.rawRead(uid0)
			check(rep.players >= 1 and rep.saved == rep.players and rep.failed == 0 and rep.seconds < 25, "shutdown saved every session within 25 s", j(rep))
			check(r2 and r2.power == 888 and r2.lock == nil, "shutdown: record has the last change, lock released", r2 and (tostring(r2.power) .. " " .. j(r2.lock)))
			check(Session.get(P) == nil and T.inflight() == 0, "shutdown: no session left, nothing in flight")
			-- a8: the Shutdown hook takes the same path.
			T.join(P)
			workspace:SetAttribute("HFB_Shutdown", true)
			local okH = waitFor(function()
				return TestHooks.reports.shutdown ~= nil
			end, 20)
			check(okH and TestHooks.reports.shutdown.saved >= 1, "Shutdown hook saved", j(TestHooks.reports.shutdown))
			T.join(P)
			-- a9: Leave / Rejoin / ForceSave hooks.
			Session.set(P, "power", 999)
			workspace:SetAttribute("HFB_ForceSave", true)
			waitFor(function()
				return TestHooks.reports.save ~= nil
			end, 10)
			local _, r3 = T.rawRead(uid0)
			check(TestHooks.reports.save and TestHooks.reports.save.ok and r3.power == 999, "ForceSave hook", j(TestHooks.reports.save) .. " power=" .. tostring(r3 and r3.power) .. " live=" .. tostring((Session.get(P) or {}).power))
			workspace:SetAttribute("HFB_Leave", true)
			waitFor(function()
				return TestHooks.reports.leave ~= nil and Session.state(P) == nil
			end, 10)
			check(Session.get(P) == nil and TestHooks.reports.leave and TestHooks.reports.leave.status == "saved", "Leave hook", j(TestHooks.reports.leave))
			workspace:SetAttribute("HFB_Rejoin", true)
			waitFor(function()
				return Session.state(P) == "live"
			end, 10)
			check(Session.state(P) == "live" and (Session.get(P) :: any).power == 999, "Rejoin hook")
			-- a10: a Studio stop runs PlayerRemoving's leave and BindToClose's at once: the shutdown counts it saved.
			task.spawn(T.leave, P, "leave")
			local rep2 = T.shutdown()
			check(rep2.players == 1 and rep2.saved == 1 and rep2.failed == 0, "leave + shutdown at once: counted saved", j(rep2.results))
			T.join(P)
		elseif phase == "b" then
			Config.Data.WRITE_TRIES = 1
			Config.Data.LOAD_TRIES = 2
			Config.Data.LOAD_GAP_S = 1
			Config.Data.BG_RETRY_S = 2
			Config.Data.BG_RETRY_FOR_S = 30
			Config.Data.LOCK_LEASE_S = 8
			Session.set(P, "power", 4242)
			T.leave(P, "check")
			-- b1: a foreign live lock refuses the load: temp profile, record untouched; background swap later.
			local _, rec = T.rawRead(uid0)
			rec.lock = { server = "foreign-server", stamp = os.time() }
			T.rawWrite(uid0, rec)
			T.join(P)
			local _, recL = T.rawRead(uid0)
			check(Session.state(P) == "temp" and not Session.isSaving(P), "foreign lock: temp profile, not saving", Session.state(P))
			check(recL.lock and recL.lock.server == "foreign-server" and recL.power == 4242, "foreign lock: record untouched")
			check((Session.get(P) :: any).power == 0, "temp profile starts fresh")
			-- receipts into a temp profile: retry, nothing granted (M2-02 M3)
			local cashT = (Session.get(P) :: any).cash
			local rT = Session.recordPurchase(P, "chk-temp", function(q)
				Session.ops.addCash(q, 100, true)
			end)
			check(rT == "retry" and (Session.get(P) :: any).cash == cashT, "receipt into a temp profile: retry, nothing granted", rT)
			check(Session.save(P, "check") == false, "a temp profile is never written")
			local swapped = waitFor(function()
				return Session.state(P) == "live"
			end, 20)
			local _, recS = T.rawRead(uid0)
			check(swapped and (Session.get(P) :: any).power == 4242 and recS.lock.server == T.serverId, "lease ended: real profile swapped in (S2)", Session.state(P))
			-- b2: a load error never writes over the record; temp, then the background retry loads it.
			T.leave(P, "check")
			Store.failNext(key, 2) -- the two load attempts (the raw read below must not take one)
			T.join(P)
			local _, recE = T.rawRead(uid0)
			check(Session.state(P) == "temp" and recE.power == 4242 and recE.lock == nil, "load error: temp profile, record untouched", Session.state(P))
			local back2 = waitFor(function()
				return Session.state(P) == "live"
			end, 12)
			check(back2 and (Session.get(P) :: any).power == 4242, "load error: background retry loaded the record")
			-- b3: a failed save keeps the session; the next save writes.
			Session.set(P, "power", 5151)
			Store.failNext(key, 1)
			local okF, stF = Session.save(P, "check")
			local _, recF = T.rawRead(uid0)
			check(okF == false and stF == "error" and Session.isSaving(P) and recF.power == 4242, "failed save: false, still saving, record unchanged", tostring(stF))
			local okG = Session.save(P, "check")
			local _, recG = T.rawRead(uid0)
			check(okG and recG.power == 5151, "the next save writes")
			-- b4: receipts (M2-02 M3). Ids unique per run: the check store keeps the last run's.
			local RID = "chk" .. HttpService:GenerateGUID(false):sub(1, 8)
			local p = Session.get(P) :: any
			local c0, b0 = p.cash, p.boughtCash
			local grant = function(q)
				Session.ops.addCash(q, 100, true)
			end
			local r1 = Session.recordPurchase(P, RID .. "-1", grant)
			local _, recP = T.rawRead(uid0)
			check(r1 == "granted" and p.cash == c0 + 100 and p.boughtCash == b0 + 100, "receipt granted once into the live profile", r1)
			check(table.find(recP.purchases, RID .. "-1") ~= nil and recP.cash == c0 + 100, "grant and purchase id in one write")
			local r2 = Session.recordPurchase(P, RID .. "-1", grant)
			check(r2 == "already" and p.cash == c0 + 100, "same id again: already, not granted", r2)
			Store.failNext(key, 1)
			local r3 = Session.recordPurchase(P, RID .. "-2", grant)
			check(r3 == "retry" and p.cash == c0 + 100 and table.find(p.purchases, RID .. "-2") == nil, "write failed: retry, live profile unchanged", r3)
			local r4 = Session.recordPurchase(P, RID .. "-2", grant)
			check(r4 == "granted" and p.cash == c0 + 200, "redelivered: granted once", r4)
			local rErr = Session.recordPurchase(P, RID .. "-3", function()
				error("grant bug")
			end)
			check(rErr == "retry" and p.cash == c0 + 200, "a grant that errors: retry, nothing granted", rErr)
			-- receipts while leaving: retry
			local leaving = task.spawn(T.leave, P, "check")
			local rL = Session.recordPurchase(P, RID .. "-4", grant)
			check(rL == "retry", "receipt while leaving: retry", rL)
			waitFor(function()
				return Session.state(P) == nil
			end, 10)
			local _ = leaving
			T.join(P)
			check(table.find((Session.get(P) :: any).purchases, RID .. "-2") ~= nil and (Session.get(P) :: any).cash == c0 + 200, "purchases kept after rejoin")
		elseif phase == "c" then
			-- M5-C-1: version-relative (the code is v4 since M5: v3 -> v4 is Migrations.steps[3]); V0 = the code's version,
			-- the stand-in newer version is V0 + 1 and its step is steps[V0], restored afterwards (never deleted).
			local V0 = Schema.VERSION
			-- c0 (M3-F8, now to v3): a record saved before M3-F8 (v1, with transferNote, shieldReadyAt and
			-- breakerCharges) loads through the real v1 -> v2 -> v3 steps: the three keys are gone, nothing owned is lost.
			T.leave(P, "check")
			check(Schema.VERSION >= 4 and (function() for v = 1, Schema.VERSION - 1 do if T.migrations.steps[v] == nil then return false end end return true end)(), "the code is v" .. Schema.VERSION .. " with a step from every older version (M6-CT-1: v4 -> v5 is steps[4], a no-op)", Schema.VERSION)
			local now = os.time()
			local old = {
				version = 1, power = 77, cash = 900, boughtCash = 100, strengthLevel = 3, speedLevel = 2, rebirths = 1,
				bosses = {
					{ uid = "k-1", creatureId = "z1_t2", level = 2, spot = 1, padCash = 5, padStamp = 1 },
					{ uid = "k-gone", creatureId = "z1_t3", level = 1, spot = 2, padCash = 0, padStamp = 1 }, -- a stale copy of a boss that left
					{ uid = "k-in", creatureId = "z2_t1", level = 4, spot = 3, padCash = 0, padStamp = 1 }, -- arrived from another player
				},
				crate = { { uid = "k-2", creatureId = "z1_t1", level = 1, bought = { source = "spin", buyer = uid0 } } },
				zonesBeaten = { 1 }, spinTickets = 2, breakerCharges = 3, starterPackGiven = false,
				purchases = { "old-receipt-1" }, nextUid = 9, leftAt = 0, shieldReadyAt = now + 50,
				transferNote = {
					{ uid = "k-gone", to = 555 }, -- resolved: lives with player 555 now
					{ uid = "k-back", to = 556, server = "s", at = now, entry = { uid = "k-back", creatureId = "z3_t2", level = 6, bought = { source = "pack", buyer = uid0 } } }, -- never confirmed
					{ uid = "k-in", from = 557, at = now }, -- arrival evidence
				},
				flags = { Joined = true }, settings = { music = 0.4, effects = 1 },
			}
			T.rawWrite(uid0, old)
			T.join(P)
			local p0 = Session.get(P) :: any
			local function inList(list, uid)
				for _, b in ipairs(list or {}) do
					if b.uid == uid then
						return b
					end
				end
				return nil
			end
			check(Session.state(P) == "live" and p0.version == V0, "a pre-removal v1 record loads live as the current version", Session.state(P) .. " v" .. tostring(p0 and p0.version))
			check(p0.transferNote == nil and p0.shieldReadyAt == nil and p0.breakerCharges == nil, "transferNote, shieldReadyAt and breakerCharges are gone from the profile")
			local back = inList(p0.crate, "k-back")
			check(back ~= nil and back.level == 6 and back.bought and back.bought.source == "pack" and back.bought.buyer == uid0, "an unconfirmed move: the boss is back in the crate with its level and mark", j(back))
			check(inList(p0.bosses, "k-gone") == nil and inList(p0.crate, "k-gone") == nil, "a resolved move: the stale copy is dropped (it lives in the other record)")
			check(inList(p0.bosses, "k-in") ~= nil and inList(p0.bosses, "k-1") ~= nil and inList(p0.crate, "k-2") ~= nil, "every other boss kept where it was (spots and crate, marks)")
			check(p0.power == 77 and p0.cash == 900 and p0.boughtCash == 100 and p0.spinTickets == 2 and p0.rebirths == 1 and p0.nextUid == 9
				and table.find(p0.purchases, "old-receipt-1") ~= nil and p0.settings.music == 0.4 and p0.flags.Joined == true, "numbers, tickets, purchases, uids, flags and settings kept")
			check(p0.settings.shake == true and p0.settings.reducedMotion == false, "v1 record: settings.shake = true and settings.reducedMotion = false filled", j(p0.settings))
			check(Schema.equal(p0.upgrades, Schema.defaultUpgrades()) and type(p0.petsShown) == "table" and #p0.petsShown == 0, "v1 record: upgrades all at level 1, petsShown empty", j({ u = p0.upgrades, ps = p0.petsShown }))
			local _, w0 = T.rawRead(uid0)
			check(type(w0) == "table" and w0.version == V0 and w0.transferNote == nil and w0.breakerCharges == nil and w0.shieldReadyAt == nil and inList(w0.crate, "k-back") ~= nil and type(w0.upgrades) == "table", "the migrated record is written back at the current version in the load", w0 and w0.version)
			local recOk, recWhy = Schema.validate(w0)
			check(recOk, "the written record passes the current schema", recWhy)
			T.leave(P, "check")
			-- c1: the real v2 -> v3 step on an M2/M3-F8 shaped record (no upgrades, no petsShown).
			local v2 = Schema.fresh()
			v2.version, v2.upgrades, v2.petsShown = 2, nil, nil
			v2.power, v2.cash, v2.boughtCash, v2.strengthLevel, v2.speedLevel, v2.rebirths, v2.leftAt = 4321, 650, 50, 7, 4, 2, 12345
			v2.bosses = { { uid = "v2-1", creatureId = "z4_t5", level = 9, spot = 4, padCash = 33, padStamp = 77, bought = { source = "spin", buyer = uid0 } } }
			v2.crate = { { uid = "v2-2", creatureId = "z2_t6", level = 3 } }
			v2.zonesBeaten, v2.purchases, v2.nextUid = { 1, 2, 3, 4 }, { "v2-receipt" }, 3
			T.rawWrite(uid0, v2)
			T.join(P)
			local p1 = Session.get(P) :: any
			check(Session.state(P) == "live" and p1.version == V0, "a v2 record loads live as the current version", Session.state(P) .. " v" .. tostring(p1 and p1.version))
			check(Schema.equal(p1.upgrades, Schema.defaultUpgrades()) and #p1.petsShown == 0, "v2 -> v3: upgrades all at level 1, petsShown empty", j({ u = p1.upgrades, ps = p1.petsShown }))
			local b1 = inList(p1.bosses, "v2-1")
			check(p1.power == 4321 and p1.cash == 650 and p1.boughtCash == 50 and p1.strengthLevel == 7 and p1.speedLevel == 4 and p1.rebirths == 2
				and b1 and b1.level == 9 and b1.spot == 4 and b1.padCash == 33 and b1.bought and b1.bought.source == "spin" and b1.variant == nil
				and inList(p1.crate, "v2-2") ~= nil and #p1.zonesBeaten == 4 and table.find(p1.purchases, "v2-receipt") ~= nil and p1.nextUid == 3,
				"v2 -> v3: every v2 value kept (levels, bosses, marks, zones, purchases, uids)", j(strip(p1)))
			local _, w1 = T.rawRead(uid0)
			local okW1, whyW1 = Schema.validate(w1)
			check(w1 and w1.version == V0 and okW1 and w1.lock and w1.lock.server == T.serverId, "v2 -> v3 written back in the load's one write, with the lock, valid", whyW1)
			T.leave(P, "check")
			-- c2: a v3 record migrates to a stand-in v4 (one new field, one renamed key).
			local v3 = Schema.fresh()
			v3.power, v3.leftAt, v3.cash = 42, 12345, 7
			T.rawWrite(uid0, v3)
			local savedDefaults = Schema.copy(Schema.DEFAULTS)
			local savedStep = T.migrations.steps[V0]
			Schema.VERSION = V0 + 1
			Schema.DEFAULTS.testField = 0
			Schema.DEFAULTS.leftAtV2 = 0
			Schema.DEFAULTS.leftAt = nil
			T.migrations.steps[V0] = function(r)
				r.testField = 7
				r.leftAtV2 = r.leftAt
				r.leftAt = nil
				return r
			end
			local okRun = pcall(function()
				T.join(P)
				local p = Session.get(P) :: any
				check(Session.state(P) == "live" and p.version == V0 + 1 and p.testField == 7 and p.leftAtV2 == 12345 and p.leftAt == nil and p.power == 42, "v3 -> v4 on load: new field, renamed key, data kept", j({ v = p.version, t = p.testField, l2 = p.leftAtV2, l = p.leftAt, pw = p.power }))
				local _, r = T.rawRead(uid0)
				check(r.version == V0 + 1 and r.testField == 7 and r.leftAtV2 == 12345 and r.leftAt == nil, "migrated record written back in the load", j({ v = r.version, t = r.testField }))
				T.leave(P, "check")
			end)
			-- c3: back to v3 code: the newer record is never loaded and never written (M2-02 M10).
			Schema.VERSION = V0
			for k in pairs(Schema.DEFAULTS) do
				Schema.DEFAULTS[k] = nil
			end
			for k, v in pairs(savedDefaults) do
				Schema.DEFAULTS[k] = v
			end
			T.migrations.steps[V0] = savedStep -- the real step back (M5-C-1)
			check(okRun, "v4 run without error")
			local _, rv4 = T.rawRead(uid0)
			T.join(P)
			check(Session.state(P) == "temp" and not Session.isSaving(P), "older code: newer record gives a temp profile", Session.state(P))
			Session.set(P, "power", 1)
			Session.save(P, "check")
			T.leave(P, "check")
			local _, rv4b = T.rawRead(uid0)
			check(Schema.equal(rv4, rv4b) and rv4b.version == V0 + 1, "newer record never written by older code")
			-- c4: a missing step fails the load safely (temp, record untouched).
			T.rawWrite(uid0, (function()
				local r = Schema.fresh()
				r.version = 0
				return r
			end)())
			T.join(P)
			check(Session.state(P) == "temp", "bad version: temp profile, nothing written", Session.state(P))
			T.leave(P, "check")
			T.rawRemove(uid0)
			T.join(P)
			check(Session.state(P) == "live" and (Session.get(P) :: any).version == Schema.VERSION, "fresh current-version record after the test")
		elseif phase == "d" then
			-- M3-FC-2: the v3 keys (m3-feedback-contract.md section 0).
			local Ids = require(ReplicatedStorage.Shared.Ids) :: any
			local function idList(t: any): { string }
				local out = {}
				if type(t) ~= "table" then
					return out
				end
				for k, v in pairs(t) do
					table.insert(out, if type(k) == "string" then k else v) -- a map keyed by id, or an array of ids
				end
				table.sort(out)
				return out
			end
			local pets, variants, tracks = idList(Ids.PETS), idList(Ids.VARIANTS), Schema.tracks()
			local fmax = Schema.followMax()
			check(#tracks == 7 and #pets >= 4 and #variants >= 1 and fmax == 3, "contract ids present: 7 tracks, pets, variants, FOLLOW_MAX 3", j({ t = tracks, p = pets, v = variants, f = fmax }))
			-- d1: a fresh record.
			T.leave(P, "check")
			T.rawRemove(uid0)
			T.join(P)
			local p = Session.get(P) :: any
			local allOne = true
			for _, k in ipairs(tracks) do
				allOne = allOne and p.upgrades[k] == 1
			end
			check(Session.state(P) == "live" and p.version == Schema.VERSION and allOne and #p.petsShown == 0, "fresh record: v3, every track at 1, petsShown empty", j({ v = p.version, u = p.upgrades, ps = p.petsShown }))
			local _, rF = T.rawRead(uid0)
			check(rF and rF.version == Schema.VERSION and Schema.equal(rF.upgrades, p.upgrades) and type(rF.petsShown) == "table" and Schema.validate(rF), "fresh record written as v3 and valid")
			-- d2: round trip of every new field through leave and rejoin.
			local trainTok, petTok = Session.claim("Training"), Session.claim("Pets")
			local want = {}
			for i, k in ipairs(tracks) do
				want[k] = math.min(1 + i, Schema.trackMax(k))
			end
			want[tracks[1]] = Schema.trackMax(tracks[1]) -- one track at its max
			local shown = { pets[2], pets[1], pets[3] }
			local uA, uB = Session.newUid(P), Session.newUid(P)
			check(Session.mutate(P, function(q)
				q.upgrades = Schema.copy(want)
			end, trainTok), "Training claim writes upgrades")
			check(Session.mutate(P, function(q)
				q.petsShown = Schema.copy(shown)
			end, petTok), "Pets claim writes petsShown (order kept)")
			check(Session.mutate(P, function(q)
				table.insert(q.bosses, { uid = uA, creatureId = "z3_t5", level = 2, spot = 1, padCash = 0, padStamp = 1, variant = variants[1] })
				table.insert(q.crate, { uid = uB, creatureId = "z2_t4", level = 1, variant = variants[1] })
			end), "a boss and a crate entry with a variant (plain mutate)")
			local before = strip(Session.get(P))
			check(T.leave(P, "check") == "saved", "leave saved")
			local _, rR = T.rawRead(uid0)
			check(rR and Schema.equal(rR.upgrades, want) and Schema.equal(rR.petsShown, shown), "record holds upgrades and petsShown as set", j({ u = rR and rR.upgrades, ps = rR and rR.petsShown }))
			check(rR and rR.bosses[1] and rR.bosses[1].variant == variants[1] and rR.crate[1] and rR.crate[1].variant == variants[1], "record holds the variant on the boss and the crate entry")
			T.join(P)
			check(Session.state(P) == "live" and Schema.equal(strip(Session.get(P)), before), "rejoin gives the same v3 profile", j(strip(Session.get(P) or {})))
			check((Session.get(P) :: any).spots[1] and (Session.get(P) :: any).spots[1].variant == variants[1], "the M1 spots view carries the variant")
			-- M6-D7-1: the day-7 special (Ids.SPECIAL) on a spot and in the crate survives a save and a rejoin (a v5 record), then is
			-- taken out again so every row below sees the profile it always did.
			do
				local SP = Ids.SPECIAL
				local uS1, uS2 = Session.newUid(P), Session.newUid(P)
				check(Session.mutate(P, function(q)
					table.insert(q.bosses, { uid = uS1, creatureId = SP, level = 3, spot = 2, padCash = 12, padStamp = 5 })
					table.insert(q.crate, { uid = uS2, creatureId = SP, level = 1 })
				end), "D7 the special on spot 2 and in the crate (plain mutate, no bought mark)")
				local beforeS = strip(Session.get(P))
				check(T.leave(P, "check") == "saved", "D7 leave saved with the special")
				local _, rS = T.rawRead(uid0)
				local onSpot, inCrate = nil, nil
				for _, b in ipairs(rS and rS.bosses or {}) do if b.uid == uS1 then onSpot = b end end
				for _, b in ipairs(rS and rS.crate or {}) do if b.uid == uS2 then inCrate = b end end
				-- M7-R0: version-relative (v6 since M7-R0; the special still round-trips exactly as at v5)
				check(rS and rS.version == Schema.VERSION and Schema.VERSION >= 5 and onSpot and onSpot.creatureId == SP and onSpot.level == 3 and onSpot.spot == 2 and onSpot.padCash == 12
					and onSpot.bought == nil and inCrate and inCrate.creatureId == SP and inCrate.level == 1 and inCrate.bought == nil,
					"D7 the v5 record holds the special on spot 2 (level 3, pad 12) and in the crate (level 1), no bought marks", j({ v = rS and rS.version, s = onSpot, c = inCrate }))
				T.join(P)
				check(Session.state(P) == "live" and Schema.equal(strip(Session.get(P)), beforeS), "D7 rejoin gives the same profile, the special in both places", j(strip(Session.get(P) or {})))
				check(Session.mutate(P, function(q)
					for i = #q.bosses, 1, -1 do if q.bosses[i].uid == uS1 then table.remove(q.bosses, i) end end
					for i = #q.crate, 1, -1 do if q.crate[i].uid == uS2 then table.remove(q.crate, i) end end
				end) and hasUid(Session.get(P), uS1) == 0 and hasUid(Session.get(P), uS2) == 0, "D7 the special taken out again (the rows below unchanged)")
			end
			-- d3: protection and validation of the v3 keys.
			p = Session.get(P) :: any
			local u0, ps0 = Schema.copy(p.upgrades), Schema.copy(p.petsShown)
			local function refused(fn, tok, what)
				local ok = Session.mutate(P, fn, tok)
				check(ok == false and Schema.equal(p.upgrades, u0) and Schema.equal(p.petsShown, ps0), what)
			end
			refused(function(q) q.upgrades[tracks[2]] = 1 end, nil, "plain mutate cannot write upgrades")
			refused(function(q) q.petsShown = {} end, nil, "plain mutate cannot write petsShown")
			refused(function(q) q.upgrades[tracks[2]] = 1 end, petTok, "the Pets claim cannot write upgrades")
			refused(function(q) q.petsShown = {} end, trainTok, "the Training claim cannot write petsShown")
			Session.set(P, "upgrades", Schema.defaultUpgrades())
			check(Schema.equal(p.upgrades, u0), "set refuses upgrades")
			refused(function(q) q.upgrades[tracks[2]] = Schema.trackMax(tracks[2]) + 1 end, trainTok, "a level above the track's max refused")
			refused(function(q) q.upgrades[tracks[2]] = 0 end, trainTok, "level 0 refused")
			refused(function(q) q.upgrades[tracks[2]] = 1.5 end, trainTok, "a fractional level refused")
			refused(function(q) q.upgrades[tracks[2]] = 0 / 0 end, trainTok, "a NaN level refused")
			refused(function(q) q.upgrades.luck = 1 end, trainTok, "a key that is not a track refused")
			refused(function(q) q.upgrades[tracks[2]] = nil end, trainTok, "a missing track refused")
			refused(function(q) q.petsShown = { pets[1], pets[2], pets[3], pets[4] } end, petTok, "more than FOLLOW_MAX pets shown refused")
			refused(function(q) q.petsShown = { pets[1], pets[1] } end, petTok, "a repeated pet refused")
			refused(function(q) q.petsShown = { "pet_unicorn" } end, petTok, "an unknown pet id refused")
			check(Session.mutate(P, function(q) q.bosses[1].variant = "golden" end) == false and p.bosses[1].variant == variants[1], "an unknown variant refused")
			-- d4: the rebirth reset as data.
			local c = Schema.copy(p)
			Schema.rebirthReset(c)
			check(Schema.equal(c.upgrades, Schema.defaultUpgrades()) and Schema.equal(c.petsShown, p.petsShown) and c.power == p.power, "Schema.rebirthReset: upgrades back to 1, petsShown and the rest untouched")
			check(table.find(Config.Rebirth.RESET, "upgrades") ~= nil and table.find(Config.Rebirth.KEPT, "petsShown") ~= nil and table.find(Schema.REBIRTH_RESET, "upgrades") ~= nil, "Config.Rebirth: RESET has upgrades, KEPT has petsShown")
			check(Session.mutate(P, Schema.rebirthReset, trainTok) and Schema.equal(p.upgrades, Schema.defaultUpgrades()) and Schema.equal(p.petsShown, ps0), "Training applies the reset with its claim in one mutate")
			-- d5: clamps on corrupted v3 values at load (the record is repaired, nothing else lost).
			T.leave(P, "check")
			local bad = Schema.fresh()
			bad.power, bad.cash = 555, 66
			bad.upgrades = {}
			bad.upgrades[tracks[1]] = 999
			bad.upgrades[tracks[2]] = -3
			bad.upgrades[tracks[3]] = 2.7
			bad.upgrades[tracks[4]] = "x"
			bad.upgrades[tracks[6]] = 2
			bad.upgrades.luck = 5 -- tracks[5] and tracks[7] missing
			bad.petsShown = { pets[1], pets[1], "pet_unicorn", 42, pets[2], pets[3], pets[4] }
			bad.bosses = { { uid = "cl-1", creatureId = "z1_t3", level = 2, spot = 1, padCash = 4, padStamp = 1, variant = "golden" } }
			bad.crate = { { uid = "cl-2", creatureId = "z1_t2", level = 1, variant = variants[1] } }
			T.rawWrite(uid0, bad)
			T.join(P)
			p = Session.get(P) :: any
			local u = p and p.upgrades or {}
			local m3 = math.min(2, Schema.trackMax(tracks[3]))
			check(Session.state(P) == "live" and u[tracks[1]] == Schema.trackMax(tracks[1]) and u[tracks[2]] == 1 and u[tracks[3]] == m3 and u[tracks[4]] == 1
				and u[tracks[5]] == 1 and u[tracks[6]] == math.min(2, Schema.trackMax(tracks[6])) and u[tracks[7]] == 1 and u.luck == nil,
				"clamped: above max -> max, below 1 -> 1, fraction floored, non-number and missing -> 1, unknown key dropped", j(u))
			check(Schema.equal(p.petsShown, { pets[1], pets[2], pets[3] }), "petsShown: repeat, unknown, non-string dropped; first 3 kept", j(p.petsShown))
			check(#p.bosses == 1 and p.bosses[1].uid == "cl-1" and p.bosses[1].variant == nil and p.crate[1].variant == variants[1], "an unknown variant dropped, the boss kept; a valid one kept")
			check(p.power == 555 and p.cash == 66, "the rest of the record unchanged")
			local _, rC = T.rawRead(uid0)
			local okC, whyC = Schema.validate(rC)
			check(okC and rC.lock and rC.lock.server == T.serverId and Schema.equal(rC.upgrades, p.upgrades), "the repaired record is written back in the load, valid, locked", whyC)
			T.leave(P, "check")
			local notT = Schema.fresh()
			notT.upgrades, notT.petsShown = "broken", 7
			T.rawWrite(uid0, notT)
			T.join(P)
			p = Session.get(P) :: any
			check(Session.state(P) == "live" and Schema.equal(p.upgrades, Schema.defaultUpgrades()) and #p.petsShown == 0, "non-table upgrades and petsShown -> defaults", j({ u = p and p.upgrades, ps = p and p.petsShown }))
			T.leave(P, "check")
			-- d6: a bad v2 key still refuses the load (clamps are for v3 keys only): temp, record untouched.
			local badOld = Schema.fresh()
			badOld.strengthLevel = 99
			T.rawWrite(uid0, badOld)
			T.join(P)
			local _, rO = T.rawRead(uid0)
			check(Session.state(P) == "temp" and rO.strengthLevel == 99 and rO.lock == nil, "an invalid v2 key: temp profile, record untouched", Session.state(P))
			T.leave(P, "check")
			-- d7: the session lock is unchanged on a v3 record.
			T.rawRemove(uid0)
			T.join(P)
			local _, rL = T.rawRead(uid0)
			check(rL and rL.lock and rL.lock.server == T.serverId and rL.version == Schema.VERSION, "v3-keys load took the lock as this server")
			local stB = T.tryLoad(uid0, "second-server-guid")
			local _, rL2 = T.rawRead(uid0)
			check(stB == "locked" and Schema.equal(rL, rL2), "a second session is refused and writes nothing", stB)
			-- d8: record size, worst case against Config.Data.RECORD_WARN_BYTES (DataStore limit 4 MB).
			local big = Schema.fresh()
			for i = 1, Config.Data.LIMITS.spots do
				table.insert(big.bosses, { uid = uid0 .. "-" .. (100000 + i), creatureId = "z6_t6", level = Config.Data.LIMITS.bossLevelMax, spot = i, padCash = 1.2345678901234e15, padStamp = 1.7e9 + 0.123456, bought = { source = "spin", buyer = uid0 }, variant = variants[1] })
			end
			for i = 1, 500 do
				table.insert(big.crate, { uid = uid0 .. "-" .. (200000 + i), creatureId = "z6_t6", level = Config.Data.LIMITS.bossLevelMax, bought = { source = "pack", buyer = uid0 }, variant = variants[1] })
			end
			for i = 1, Config.Data.PURCHASES_KEPT do
				table.insert(big.purchases, HttpService:GenerateGUID(false))
			end
			for i = 1, 40 do
				big.flags["Flag" .. i .. "_long_name_x"] = true
			end
			for _, k in ipairs(tracks) do
				big.upgrades[k] = Schema.trackMax(k)
			end
			big.petsShown = { pets[1], pets[2], pets[3] }
			big.power, big.cash, big.boughtCash = 1.2345678901234e30, 9.87654321e25, 1.234e20
			big.lock = { server = HttpService:GenerateGUID(false), stamp = os.time() }
			local okBig = Schema.validate(big)
			local bytes = #HttpService:JSONEncode(big)
			local typical = #HttpService:JSONEncode(rL)
			check(okBig and bytes < Config.Data.RECORD_WARN_BYTES and bytes < 4194304, ("worst case (17 bosses, 500 crate, 200 receipts, 40 flags): %d bytes; typical fresh: %d bytes"):format(bytes, typical), bytes)
			T.leave(P, "check")
			T.rawRemove(uid0)
			T.join(P)
			check(Session.state(P) == "live" and (Session.get(P) :: any).version == Schema.VERSION, "fresh current-version record after the test")
		elseif phase == "e" then
			-- M7-R0 (save v6, team/verification/m7-r0-save-v6.md): the v6 keys through the real DataStore (the CHECK store).
			local History = require(SSS.Systems.History) :: any
			local evTok, offTok, rwTok = Session.claim("Events"), Session.claim("Offers"), Session.claim("Rewards")
			-- e1: a fresh profile is v6, with every v6 key at its default
			T.leave(P, "check")
			T.rawRemove(uid0)
			T.join(P)
			local p = Session.get(P) :: any
			local _, rF = T.rawRead(uid0)
			local okF, whyF = Schema.validate(rF)
			-- PTR-1 (2026-12-01): version-relative (v7 adds playtime; the v6 keys are what e1 is about)
			check(Session.state(P) == "live" and Schema.VERSION >= 6 and p.version == Schema.VERSION and rF and rF.version == Schema.VERSION and okF
				and next(rF.specials) == nil and next(rF.events) == nil and next(rF.offers) == nil and next(rF.book.captured) == nil and next(rF.book.beaten) == nil
				and rF.stats.wins == 0 and rF.stats.giantWins == 0 and rF.powerBest == rF.power,
				"e1 fresh profile: v6 in the store, specials/events/offers/book.captured/book.beaten empty, stats 0, powerBest = power", whyF or j({ v = rF and rF.version, pb = rF and rF.powerBest }))
			-- e2: every v6 key set through its owner, then save, leave, rejoin
			local fr = { creatureId = "z2_t3", ratio = 2.5, endsAt = 1, counters = 2 }
			Session.set(P, "power", 4321)
			Session.set(P, "power", 100)
			local okW = Session.mutate(P, function(q)
				q.specials.sp_giant = { got = os.time(), stars = 2 }
				q.events.giant = { window = 37, wins = 3 }
			end, evTok)
			local okO = Session.mutate(P, function(q) q.offers.fightLost = 20422 end, offTok)
			local okH = History.onFightEnd(P, fr, "win")
			local uCap = Session.newUid(P)
			Session.mutate(P, function(q) table.insert(q.bosses, { uid = uCap, creatureId = "z4_t2", level = 1, spot = 1, padCash = 0, padStamp = 0 }) end) -- placed
			History.perfect(P)
			History.perfect(P)
			History.add(P, "carries", 1)
			local inMem = (Session.get(P) :: any).stats.perfects
			check(okW and okO and okH and inMem == 0, "e2 Events / Offers claims write, a win is recorded, the two perfects wait in memory (profile 0)", tostring(inMem))
			local before = strip(Session.get(P))
			local stL = T.leave(P, "check")
			local _, rL = T.rawRead(uid0)
			check(stL == "saved" and rL and rL.specials.sp_giant and rL.specials.sp_giant.stars == 2 and rL.events.giant.window == 37 and rL.events.giant.wins == 3
				and rL.offers.fightLost == 20422 and rL.powerBest == 4321 and rL.power == 100,
				"e2 the record holds specials, events, offers; powerBest 4321 after Power fell to 100", j({ s = rL and rL.specials, e = rL and rL.events, o = rL and rL.offers, pb = rL and rL.powerBest }))
			local bt = rL and rL.book.beaten.z2_t3
			local cp = rL and rL.book.captured.z4_t2
			check(bt and bt.n == 1 and bt.r == 2.5 and bt.first > 0 and rL.stats.wins == 1 and rL.stats.underdogs == 1 and rL.stats.counters == 2 and rL.book.captured.z2_t3 == nil,
				"e2 the record holds book.beaten.z2_t3 { first, n 1, r 2.5 } (not captured: a win is not a capture) and stats wins 1, underdogs 1, counters 2", j({ b = rL and rL.book, s = rL and rL.stats }))
			check(cp and cp.n == 1 and cp.first > 0, "e2 a boss placed on a spot is in the record's book.captured (z4_t2 { first, n 1 })", j(rL and rL.book.captured))
			check(rL and rL.stats.perfects == 2 and rL.stats.carries == 1 and History.pending(P) == nil,
				"e2 the batched perfects (2) and carries (1) landed in the leave's own write (History's onLeaving flush runs before it)", rL and j(rL.stats))
			T.join(P)
			local after = strip(Session.get(P))
			before.stats.perfects, before.stats.carries = 2, 1 -- the flush moved them from memory into the profile at the leave
			check(Session.state(P) == "live" and Schema.equal(after, before), "e2 rejoin gives the same profile (the v6 keys included)", j({ s = after.specials, e = after.events, b = after.book }))
			-- e3: one win per Boss Hour survives a server hop: leave on this server, load as a NEW server (a fresh lock id)
			local oldSid = T.serverId
			T.leave(P, "check")
			T.crash({})
			T.join(P)
			local _, rH = T.rawRead(uid0)
			check(Session.state(P) == "live" and T.serverId ~= oldSid and (Session.get(P) :: any).events.giant.window == 37 and rH.lock and rH.lock.server == T.serverId,
				"e3 server hop: the new server reads events.giant.window 37 (the hour already won) and holds the lock", j({ w = (Session.get(P) or {} :: any).events, lk = rH and rH.lock }))
			-- e4: one UpdateAsync per save, none for a mutate or a History write
			local S = T.session(P)
			local calls = 0
			local orig = S.store.update
			S.store.update = function(self, key, fn)
				calls += 1
				return orig(self, key, fn)
			end
			for i = 1, 5 do Session.set(P, "power", 200 + i) end
			History.onFightEnd(P, fr, "win")
			History.perfect(P)
			History.flush(P)
			local nMut = calls
			Session.save(P, "check")
			local nSave = calls - nMut
			check(nMut == 0 and nSave == 1, "e4 five Power changes, a win and a History flush: 0 writes; one save: exactly 1 UpdateAsync", ("mutates %d, save %d"):format(nMut, nSave))
			local c0 = calls
			local stE = T.leave(P, "check")
			check(stE == "saved" and calls - c0 == 1, "e4 the leave (with its History flush): exactly 1 UpdateAsync", tostring(calls - c0))
			S.store.update = orig
			-- e5: a v5 record that owns Champ Roo (spot and crate) loads through the real v5 -> v6 step in the load's one write
			local v5 = Schema.fresh()
			v5.version = 5
			for _, k in ipairs({ "specials", "events", "offers", "powerBest", "book", "stats", "playtime" }) do v5[k] = nil end -- PTR-1: + playtime (v7)
			v5.power, v5.rebirths = 50, 2
			v5.bosses = { { uid = "e5-1", creatureId = "sp_champ", level = 3, spot = 2, padCash = 12, padStamp = 5 }, { uid = "e5-2", creatureId = "z2_t3", level = 4, spot = 1, padCash = 0, padStamp = 5 } }
			v5.crate = { { uid = "e5-3", creatureId = "sp_champ", level = 1 } }
			T.rawWrite(uid0, v5)
			T.join(P)
			p = Session.get(P) :: any
			local _, r5 = T.rawRead(uid0)
			local okV5, whyV5 = Schema.validate(r5)
			local nRoo = 0
			for _, list in ipairs({ r5.bosses, r5.crate }) do for _, b in ipairs(list) do if b.creatureId == "sp_champ" then nRoo += 1 end end end
			check(Session.state(P) == "live" and r5.version == Schema.VERSION and okV5 and r5.lock and r5.lock.server == T.serverId and nRoo == 2
				and Schema.equal(r5.specials, { sp_champ = { got = true, stars = 0 } }) and r5.powerBest == 16e6,
				"e5 a v5 Roo owner: written back as v6 in the load, ONE specials.sp_champ { got = true, stars = 0 }, both Roos where they were, powerBest = REQUIRED[2]", whyV5 or j({ s = r5.specials, pb = r5.powerBest, n = nRoo }))
			T.leave(P, "check")
			T.rawRemove(uid0)
			T.join(P)
			check(Session.state(P) == "live" and (Session.get(P) :: any).version == Schema.VERSION, "fresh current-version record after the test")
		elseif phase ~= nil then
			check(false, "unknown phase " .. tostring(phase))
		end
	end

	local okRun, err = pcall(run)
	if not okRun then
		check(false, "the check errored", err)
	end
	local okBack, errBack = pcall(back)
	if not okBack then
		check(false, "restore errored", errBack)
	end
	restoreConfig()
	TestHooks.clearAll()
	-- M5 G0: back on the store the phase started on (HFB_Studio_Players, or the gate's stand-in store, checks/StandIn.lua)
	check(Store.storeName() == ("HFB_%s_%s"):format(Config.Env, SAVED.STORE_BASE) and Store.storeName() ~= "HFB_Studio_PlayersCheck" and Session.state(P) ~= nil, "restored: the store it started on, player has a session", Store.storeName() .. " " .. tostring(Session.state(P)))
	print(("CHECK Saving/%s pass=%d fail=%d"):format(tostring(phase), pass, fail))
end
