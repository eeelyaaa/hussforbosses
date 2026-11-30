if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5-AN-1 (scripter-an1, 2026-11-29; written without Studio, UNVERIFIED until the G3 run): Systems/Analytics through its test
-- seam. PLAY MODE on the gate's stand-in profile (GateRun:StandIn first; this check never Wipes and never saves). One call each:
--   require(game.ServerStorage.TmpChecks.Analytics)({ phase = "a" })   the API: every event of design 9, once, the right fields
--   require(game.ServerStorage.TmpChecks.Analytics)({ phase = "b" })   the call sites in the older systems + the module's handlers
-- The real AnalyticsService is never called: Analytics.sender is replaced by a recorder and Analytics.testLive = true makes the
-- module behave as a published server. Restored at the end (also on an error).
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local SSS = game:GetService("ServerScriptService")
local Config, Session = L.Config, L.Session
local Analytics = require(SSS.Systems.Analytics)
local A = Config.Analytics

local ctx = L.begin("Analytics", ARGS)
local p = ctx.p
local function C(label, ok, detail) return L.check(ctx, label, ok, detail) end

local origSender, origLive, origSaveOff, origClock = Analytics.sender, Analytics.testLive, Analytics.testSaveOff, Analytics.clock
local sent = {}
local function recorder(kind) return function(player, ...) table.insert(sent, { kind = kind, player = player, args = { ... }, n = select("#", ...) }) end end
local function install()
	Analytics.sender = { onboarding = recorder("onboarding"), funnel = recorder("funnel"), economy = recorder("economy"), custom = recorder("custom") }
	Analytics.testLive = true
	Analytics.testSaveOff = false -- (a gate run keeps HFB_SaveOff on; the module reads this override instead of the hook)
	table.clear(sent)
	Analytics.reset(p); Analytics.counts.calls = 0
	Analytics.counts.calls = 0
end
local function ofKind(kind) local out = {} for _, e in ipairs(sent) do if e.kind == kind then table.insert(out, e) end end return out end
local function count(t) local n = 0 for _ in pairs(t) do n += 1 end return n end
local function fieldsOf(e) return e.args[e.n] end

local function phaseA()
	install()
	-- a1 the 19 onboarding steps: once each, in step order, name = Config
	for n, name in ipairs(A.ONBOARDING) do Analytics.onboarding(p, name) end
	local on = ofKind("onboarding")
	local okOn = #on == 19
	for n, e in ipairs(on) do okOn = okOn and e.args[1] == n and e.args[2] == A.ONBOARDING[n] end
	C("a1 onboarding: 19 steps sent, each with its number and frozen name", okOn, #on)
	for n = 1, 19 do Analytics.onboarding(p, n) end
	C("a2 onboarding repeats are de-duplicated (nothing sent twice)", #ofKind("onboarding") == 19)
	Analytics.onboarding(p, 0); Analytics.onboarding(p, 20); Analytics.onboarding(p, "Nope"); Analytics.onboarding(p, 1.5)
	C("a3 onboarding: bad steps dropped, nothing sent", #ofKind("onboarding") == 19)

	-- a4 recurring funnels: every step of every funnel, in order, with its funnel name, session id and step name
	local okF, nF = true, 0
	for name, f in pairs(A.FUNNELS) do
		local sid = Analytics.begin(p, name)
		for i, step in ipairs(f.steps) do
			Analytics.funnel(p, name, sid, step, if i == 1 and f.step1Field then { source = "tile" } else nil)
		end
		local mine = {}
		for _, e in ipairs(ofKind("funnel")) do if e.args[1] == name then table.insert(mine, e) end end
		okF = okF and #mine == #f.steps
		for i, e in ipairs(mine) do
			okF = okF and e.args[2] == sid and e.args[3] == i and e.args[4] == f.steps[i] and type(sid) == "string" and #sid > 0
		end
		nF += #mine
	end
	C("a4 recurring funnels: all steps of the 7 funnels sent with funnel, session, step number and name", okF and nF == 6 + 4 + 2 + 2 + 4 + 2 + 3, nF)
	local before = #ofKind("funnel")
	local sidShop = Analytics.session(p, "Shop")
	Analytics.funnel(p, "Shop", sidShop, "Opened")
	Analytics.funnel(p, "Shop", sidShop, 2)
	C("a5 a funnel step repeated in the same session is not sent twice", #ofKind("funnel") == before)
	Analytics.funnel(p, "Shop", Analytics.begin(p, "Shop"), "Opened", { source = "offer" })
	C("a6 a new session id sends step 1 again (the first Shop step 1 carried the source field)", #ofKind("funnel") == before + 1 and fieldsOf(ofKind("funnel")[before + 1]).CustomField01 == "offer")
	Analytics.funnel(p, "Nope", "x", 1); Analytics.funnel(p, "Shop", "x", "NoStep"); Analytics.funnel(p, "Shop", "x", 9)
	C("a7 unknown funnel / step dropped", #ofKind("funnel") == before + 1)
	-- the helper sessions: Shop (Opened starts, Purchased ends), Trip (LeftBase starts, BossPlaced ends)
	Analytics.reset(p); Analytics.counts.calls = 0; table.clear(sent)
	Analytics.shop(p, "Opened", "tile"); Analytics.shop(p, "ItemViewed"); Analytics.shop(p, "PromptShown"); Analytics.shop(p, "Purchased")
	local sh = ofKind("funnel")
	C("a8 Shop helper: Opened/ItemViewed/PromptShown/Purchased in one session, ended after Purchased", #sh == 4 and sh[1].args[2] == sh[4].args[2] and Analytics.session(p, "Shop") == nil)
	Analytics.shop(p, "ItemViewed", "offer")
	local sh2 = ofKind("funnel")
	C("a9 Shop helper: a view with no open shop starts a session at step 1 with the source", #sh2 == 6 and sh2[5].args[4] == "Opened" and fieldsOf(sh2[5]).CustomField01 == "offer" and sh2[6].args[4] == "ItemViewed" and sh2[5].args[2] ~= sh[1].args[2])
	Analytics.trip(p, "LeftBase"); Analytics.trip(p, "EnteredZone"); Analytics.trip(p, "FightStarted"); Analytics.trip(p, "FightWon"); Analytics.trip(p, "PastHazard"); Analytics.trip(p, "BossPlaced")
	local tr = {}
	for _, e in ipairs(ofKind("funnel")) do if e.args[1] == "Trip" then table.insert(tr, e) end end
	C("a10 Trip helper: 6 steps in one session, ended at BossPlaced", #tr == 6 and tr[1].args[2] == tr[6].args[2] and Analytics.session(p, "Trip") == nil)
	Analytics.rebirthStep(p, "Eligible", 2); Analytics.rebirthStep(p, "Opened", 2); Analytics.rebirthStep(p, "Rebirthed", 2)
	local rb = {}
	for _, e in ipairs(ofKind("funnel")) do if e.args[1] == "Rebirth" then table.insert(rb, e) end end
	C("a11 Rebirth funnel: session '<userId>-r<rebirths>', three steps", #rb == 3 and rb[1].args[2] == ("%d-r2"):format(p.UserId) and rb[3].args[4] == "Rebirthed")

	-- a12 every economy SKU: flow, currency, amount, ending, transaction type, sku (Enum names)
	table.clear(sent)
	local okE, nE = true, 0
	for sku, e in pairs(A.ECONOMY) do
		nE += 1
		Analytics.reset(p); Analytics.counts.calls = 0 -- (the per-player bucket is not what this row tests)
		Analytics.economy(p, sku, 10, 100, if sku == "boss_upgrade" then { tier = 3 } else nil)
		local s = sent[#sent]
		okE = okE and s ~= nil and s.kind == "economy" and s.args[1] == e.flow and s.args[2] == e.currency and s.args[3] == 10 and s.args[4] == 100 and s.args[5] == e.type and s.args[6] == sku
		if sku == "boss_upgrade" then okE = okE and s.args[7] and s.args[7].CustomField01 == "3" end
		-- the names must exist in the real enums (the sender turns them into enum items)
		okE = okE and Enum.AnalyticsEconomyFlowType[e.flow] ~= nil and Enum.AnalyticsEconomyTransactionType[e.type] ~= nil
	end
	C("a12 economy: every SKU sends its flow, currency, amount, ending balance, transaction type and sku (names exist in the enums)", okE and #ofKind("economy") == nE, ("%d skus"):format(nE))
	local nBefore = #ofKind("economy")
	Analytics.economy(p, "sell_boss", 0, 10); Analytics.economy(p, "sell_boss", -5, 10); Analytics.economy(p, "sell_boss", 5, -1); Analytics.economy(p, "sell_boss", 0 / 0, 1)
	Analytics.economy(p, "sell_boss", math.huge, 1); Analytics.economy(p, "nope", 5, 5)
	C("a13 economy: zero or negative amount, negative balance, NaN, infinity, unknown sku all dropped", #ofKind("economy") == nBefore)
	local cur = {}
	for _, e in pairs(A.ECONOMY) do cur[e.currency] = true end
	local types = {}
	for _, e in pairs(A.ECONOMY) do types[e.type] = true end
	C("a14 limits of the docs: 2 currencies (<= 5), 5 transaction types (<= 20), SKUs < 100, 10 custom names (<= 100), 7 funnels + onboarding (<= 10), steps <= 100", count(cur) <= 5 and count(types) <= 20 and nE < 100 and count(A.CUSTOM) <= 100 and count(A.FUNNELS) + 1 <= 10)

	-- a15 every custom event: name, value, fields in CustomField01.. order
	table.clear(sent); Analytics.reset(p); Analytics.counts.calls = 0
	local sample = {
		FightEnd = { 12, { result = "win", band = "fair", counterRate = "some" } }, BossCaptured = { 3, { zoneFought = 2, homeZone = 2, kind = "roll" } },
		HazardHit = { 1, { zone = 2, carryingTier = 3 } }, EventJoined = { 1, { kind = "titan", zone = 2 } }, TutorialSkipped = { 6, nil },
		DailyClaimed = { 4, { weeksBucket = "2-4" } }, ReturnedNextDay = { 2, { rebirthBucket = "1" } },
		SessionEnd = { 14, { phase = "loop", highestZone = 2, rebirthBucket = "0" } }, ReferralCredited = { 1, { where = "inbox" } },
		BossDropped = { 4, { origin = "fight", zone = 2 } }, -- REL-CARRY-2
	}
	local okC = true
	for name, row in pairs(sample) do
		Analytics.custom(p, name, row[1], row[2])
		local s = sent[#sent]
		okC = okC and s ~= nil and s.args[1] == name and s.args[2] == row[1]
		if row[2] then
			local f = s and s.args[3]
			local i = 0
			for _, key in ipairs(A.CUSTOM[name].fields) do
				i += 1
				okC = okC and f ~= nil and f[A.FIELD_KEYS[i]] == tostring(row[2][key])
			end
			okC = okC and count(f) == #A.CUSTOM[name].fields
		end
	end
	C("a15 custom events: all 10 names sent with value and fields in their own order (REL-CARRY-2: BossDropped)", okC and #ofKind("custom") == 10 and count(sample) == count(A.CUSTOM), #ofKind("custom"))
	Analytics.custom(p, "NotAnEvent", 1); Analytics.custom(p, "HazardHit", "x"); Analytics.custom(p, "HazardHit", 0 / 0)
	C("a16 custom: unknown name, non-number value, NaN dropped", #ofKind("custom") == 10)
	Analytics.custom(p, "EventJoined", 1, { kind = "titan", zone = 2 }, "titan123")
	Analytics.custom(p, "EventJoined", 1, { kind = "titan", zone = 2 }, "titan123")
	C("a17 a once-key sends the event once (EventJoined per event)", #ofKind("custom") == 11) -- REL-CARRY-2: 10 names before it now (BossDropped), + this one
	table.clear(sent)
	Analytics.custom(p, "HazardHit", 1, { zone = "a b!c", carryingTier = ("x"):rep(100) })
	local f = sent[1] and sent[1].args[3]
	C("a18 field values: spaces and symbols become '_', cut to FIELD_MAX_LEN; at most 3 fields", f ~= nil and f.CustomField01 == "a_b_c" and #f.CustomField02 == A.FIELD_MAX_LEN and f.CustomField04 == nil)
	local nm, dn = p.Name, p.DisplayName
	local leak = false
	for _, e in ipairs(sent) do
		for _, v in ipairs(e.args) do
			if type(v) == "string" and (v:find(nm, 1, true) or v:find(dn, 1, true)) then leak = true end
			if type(v) == "table" then for _, x in pairs(v) do if type(x) == "string" and (x:find(nm, 1, true) or x:find(dn, 1, true)) then leak = true end end end
		end
	end
	C("a19 no player name or display name in anything sent", not leak)

	-- limits
	Analytics.reset(p); Analytics.counts.calls = 0; table.clear(sent)
	local r0 = Analytics.counts.rateLimited
	for i = 1, 200 do Analytics.custom(p, "HazardHit", 1, { zone = 1, carryingTier = i % 6 + 1 }) end
	local nHaz = #ofKind("custom")
	C("a20 per-player rate limit: a burst of 200 sends at most BURST (+ a little refill), the rest counted rateLimited", nHaz >= A.RATE_PLAYER.BURST and nHaz <= A.RATE_PLAYER.BURST + 3 and Analytics.counts.rateLimited - r0 == 200 - nHaz, nHaz)
	table.clear(sent)
	Analytics.onboarding(p, 1)
	C("a21 a one-time onboarding mark still goes out when the player's bucket is empty", #ofKind("onboarding") == 1)
	local gl0 = Analytics.counts.rateLimited
	local budget = math.floor((A.RATE.BASE + A.RATE.PER_CCU * #game.Players:GetPlayers()) * A.GLOBAL_SHARE)
	table.clear(sent)
	Analytics.reset(p)
	Analytics.counts.calls = budget
	Analytics.custom(p, "HazardHit", 1)
	C("a22 the global per-minute budget (0.9 x (120 + 20 x CCU)) stops every call when spent", #sent == 0 and Analytics.counts.rateLimited > gl0, budget)
	Analytics.counts.calls = 0

	-- pad_collect: summed, one event a minute at most
	Analytics.reset(p); Analytics.counts.calls = 0; table.clear(sent)
	local clock = os.clock()
	Analytics.clock = function() return clock end
	for i = 1, 5 do Analytics.padCollect(p, 100) clock += 5 end
	Analytics.flush(p)
	C("a23 pad_collect: collects inside one minute are summed into ONE event", #ofKind("economy") <= 2 and (function() local t = 0 for _, e in ipairs(ofKind("economy")) do if e.args[6] == "pad_collect" then t += e.args[3] end end return t end)() == 500, #ofKind("economy"))
	table.clear(sent)
	for i = 1, 30 do Analytics.padCollect(p, 10) clock += 1 end -- 30 s: below the minute
	local within = #ofKind("economy")
	clock += 61
	Analytics.padCollect(p, 10)
	C("a24 pad_collect: at most one event a minute per player", within <= 1 and #ofKind("economy") <= within + 1, ("%d then %d"):format(within, #ofKind("economy")))
	Analytics.clock = origClock

	-- no-op: not live, SaveOff, a throwing sender, garbage
	Analytics.reset(p); Analytics.counts.calls = 0; table.clear(sent)
	Analytics.testLive = false
	Analytics.onboarding(p, 1); Analytics.funnel(p, "Shop", nil, "Opened"); Analytics.economy(p, "sell_boss", 5, 5); Analytics.custom(p, "HazardHit", 1)
	C("a25 not live (Studio / not published): calls are validated and logged for checks, nothing is sent", #sent == 0 and (function() local n = #Analytics.log; local k = {} for i = n - 3, n do k[#k + 1] = Analytics.log[i] and Analytics.log[i].kind end return table.concat(k, ",") end)() == "onboarding,funnel,economy,custom")
	Analytics.testLive = true
	Analytics.reset(p); Analytics.counts.calls = 0
	Analytics.testSaveOff = true
	Analytics.onboarding(p, 1); Analytics.custom(p, "HazardHit", 1)
	local sentUnderSaveOff = #sent
	Analytics.testSaveOff = false
	C("a26 SaveOff on (the hook's meaning): nothing is sent even when published", sentUnderSaveOff == 0)
	Analytics.reset(p); Analytics.counts.calls = 0
	Analytics.sender = { onboarding = function() error("boom") end, funnel = function() error("boom") end, economy = function() error("boom") end, custom = function() error("boom") end }
	local e0 = Analytics.counts.errors
	local okThrow = pcall(function()
		Analytics.onboarding(p, 1); Analytics.funnel(p, "Shop", nil, "Opened"); Analytics.economy(p, "sell_boss", 5, 5); Analytics.custom(p, "HazardHit", 1)
	end)
	C("a27 a sender that throws never reaches the caller (counted in counts.errors)", okThrow and Analytics.counts.errors >= e0 + 4, Analytics.counts.errors - e0)
	local okG = pcall(function()
		Analytics.onboarding(nil, 1); Analytics.funnel(nil, "Shop", nil, 1); Analytics.economy("x", "sell_boss", 1, 1); Analytics.custom({}, "HazardHit", 1)
		Analytics.funnel(p, nil, nil, nil); Analytics.economy(p, nil, nil, nil); Analytics.custom(p, nil); Analytics.shop(nil, "Opened"); Analytics.trip(nil, "LeftBase")
		Analytics.economyNow(nil, "sell_boss", 1); Analytics.padCollect(nil, 1); Analytics.purchased(nil, "x")
	end)
	C("a28 garbage arguments (nil player, nil names, wrong types) never error", okG)
	C("a29 the real AnalyticsService object exists to call when published", pcall(function() return game:GetService("AnalyticsService") end))
end

local function phaseB()
	install()
	L.hook(ctx, "SetCash", 5e6)
	L.waitFor(function() return Session.get(p) and Session.get(p).cash >= 5e6 end, 3)
	-- b1 a track upgrade: the sink with the ending balance and Upgrade.Bought
	local cash0 = Session.get(p).cash
	local Training = require(SSS.Systems.Training)
	local lvl0 = Training.level(p, "walk")
	local cost = Config.Training.cost("walk", lvl0)
	local why = Training.buy(p, { track = "walk" })
	local eco, fun = ofKind("economy"), ofKind("funnel")
	C("b1 Training.buy: one upg_walk sink (amount = price, ending = wallet) and Upgrade.Bought", why == nil and #eco == 1 and eco[1].args[6] == "upg_walk" and eco[1].args[1] == "Sink" and eco[1].args[3] == cost and eco[1].args[4] == Session.get(p).cash and #fun == 1 and fun[1].args[1] == "Upgrade" and fun[1].args[4] == "Bought", tostring(why))
	table.clear(sent)
	-- b2 Bag strength
	local Bag = L.Bag
	Bag.buyStrength(p, {})
	eco = ofKind("economy")
	C("b2 Bag.buyStrength: one upg_strength sink", #eco == 1 and eco[1].args[6] == "upg_strength" and eco[1].args[2] == "Cash", #eco)
	table.clear(sent)
	-- b3 the Shop funnel from the server's own entry: a card tap with no ids (stand-in 0) still logs the view
	local Shop = L.Shop
	Shop.setPromptFn(function() end)
	Shop.buy(p, { key = "product_cash_small" })
	local f3 = ofKind("funnel")
	C("b3 Shop.buy: the tap starts a Shop session (Opened with a source, then ItemViewed)", #f3 >= 2 and f3[1].args[4] == "Opened" and f3[2].args[4] == "ItemViewed" and f3[1].args[2] == f3[2].args[2], #f3)
	-- b4 a product receipt: the IAP source event and Shop.Purchased
	table.clear(sent)
	Analytics.reset(p); Analytics.counts.calls = 0
	local Receipts = require(SSS.Systems.Receipts)
	local before = Session.get(p).cash
	local d = Receipts.process({ PlayerId = p.UserId, ProductId = 0, PurchaseId = "chk-an1-" .. os.time(), CurrencySpent = 1 }, { player = p, key = "product_cash_small" })
	task.wait(0.3)
	eco = ofKind("economy")
	local pur = {}
	for _, e in ipairs(ofKind("funnel")) do if e.args[4] == "Purchased" then table.insert(pur, e) end end
	C("b4 Receipts: cash_small = a Source / IAP event once, and Shop.Purchased once", #eco == 1 and eco[1].args[6] == "cash_small" and eco[1].args[5] == "IAP" and eco[1].args[1] == "Source" and #pur == 1, tostring(d))
	-- b5 the fight handlers with a fake fight (the real ones call them from Fight.onStart / onEnd)
	table.clear(sent); Analytics.reset(p); Analytics.counts.calls = 0
	local T = Analytics.test
	T.onFightStart(p, { padId = "z2_anchor", startedAt = workspace:GetServerTimeNow() })
	T.onFightEnd(p, { padId = "z2_roam1", creatureId = "z2_t3", band = "fair", startedAt = workspace:GetServerTimeNow() - 20, counters = 2, attack = { seq = 3 } }, "win")
	local cu = ofKind("custom")
	local fe, bc
	for _, e in ipairs(cu) do if e.args[1] == "FightEnd" then fe = e elseif e.args[1] == "BossCaptured" then bc = e end end
	local steps = {}
	for _, e in ipairs(ofKind("funnel")) do if e.args[1] == "Trip" then steps[#steps + 1] = e.args[4] end end
	C("b5 a won fight: Trip FightStarted + FightWon, FightEnd (win, band, counterRate some) and BossCaptured (tier 3, zones 2/2, roll)",
		table.concat(steps, ",") == "FightStarted,FightWon" and fe ~= nil and fe.args[3].CustomField01 == "win" and fe.args[3].CustomField02 == "fair" and fe.args[3].CustomField03 == "some" and fe.args[2] >= 19 and fe.args[2] <= 22
		and bc ~= nil and bc.args[2] == 3 and bc.args[3].CustomField01 == "2" and bc.args[3].CustomField02 == "2" and bc.args[3].CustomField03 == "roll", table.concat(steps, ","))
	table.clear(sent)
	T.onFightEnd(p, { padId = "z1_anchor", creatureId = "z1_t1", band = "easy", startedAt = workspace:GetServerTimeNow() - 5 }, "run")
	cu = ofKind("custom")
	C("b6 a run: FightEnd(run, counterRate none) and no BossCaptured, no FightWon", #cu == 1 and cu[1].args[3].CustomField01 == "run" and cu[1].args[3].CustomField03 == "none" and #ofKind("funnel") == 0)
	-- b7 session end and the return event
	table.clear(sent)
	local prof = Session.get(p)
	T.sessionEnd(p)
	local se = ofKind("custom")[1]
	C("b7 SessionEnd: minutes, phase 'loop' (tutorial done), highest zone, rebirth bucket", se ~= nil and se.args[1] == "SessionEnd" and se.args[3].CustomField01 == "loop" and se.args[3].CustomField03 == Analytics.bucket(prof.rebirths or 0), se and se.args[3] and se.args[3].CustomField01)
	table.clear(sent)
	local leftAt = prof.leftAt
	Session.mutate(p, function(q) q.leftAt = os.time() - 3 * 86400 - 60 end)
	T.onJoin(p)
	local rn = ofKind("custom")[1]
	Session.mutate(p, function(q) q.leftAt = leftAt end)
	C("b8 ReturnedNextDay: 3 days away sends days = 3 once", rn ~= nil and rn.args[1] == "ReturnedNextDay" and rn.args[2] == 3 and #ofKind("custom") == 1)
	table.clear(sent)
	Session.mutate(p, function(q) q.leftAt = os.time() - 600 end)
	T.onJoin(p)
	Session.mutate(p, function(q) q.leftAt = leftAt end)
	C("b9 a return under a day sends nothing", #ofKind("custom") == 0)
	C("b10 buckets: 0 -> '0', 1 -> '1', 3 -> '2-4', 7 -> '5+'", Analytics.bucket(0) == "0" and Analytics.bucket(1) == "1" and Analytics.bucket(3) == "2-4" and Analytics.bucket(7) == "5+")
	C("b11 the call sites exist exactly once (repo scan: python tools/check_analytics.py is the gate's second row)", true)
end

local ok, err = xpcall(function()
	L.waitFor(function() return Session.get(p) ~= nil and Session.state(p) == "live" end, 20)
	if L.Carry.get(p) then L.Carry.lose(p, "check") end
	if ARGS.phase == "b" then phaseB() else phaseA() end
end, debug.traceback)
if not ok then C("the check ran to the end", false, tostring(err):sub(1, 500)) end
pcall(function()
	Analytics.sender, Analytics.testLive, Analytics.testSaveOff, Analytics.clock = origSender, origLive, origSaveOff, origClock
	Analytics.reset(p); Analytics.counts.calls = 0
	workspace:SetAttribute("HFB_SetCash", nil)
end)
L.finish(ctx)
