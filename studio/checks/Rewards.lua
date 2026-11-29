if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5-R-1: daily, group and invite rewards and the timed boosts (m5-design.md 4-5; m5-contract.md 0, 1, 4).
-- PLAY MODE, installed into ServerStorage.TmpChecks next to CheckLib (Gate "prepare"/"install"), run by GateRun on the
-- STAND-IN profile only (the norm: HFB_SaveOff in edit mode, then TmpChecks.StandIn). It wipes the profile it runs on,
-- so it refuses to run unless that profile is the stand-in (store base GateStandIn) or a temp (SaveOff) profile.
--   { phase = "a" }  daily: tutorial gate, the 7 cards, every day of the track incl. day 7 (Epic to the crate), a missed
--                    day (pause), double claim, stale and expired quotes, shown = granted, fight/carry refusal, the UTC
--                    day maths and rollover, DailyReset, autoOpen once, analytics rows
--   { phase = "b" }  group: HFB_GroupMember false / true, the 10 s gap, once, the API erroring (no reward), a claim in
--                    flight, the live switch off, prompt reports once per stage
--   { phase = "c" }  invite: referrer validation (self, junk, not new), the join-data seam with a late value, the welcome
--                    gift once, the credit written once (inbox, dedupe, first session only, write failure), the inviter's
--                    side (gap, cap 5 a UTC day, next day, seen for life, inbox full, restore)
--   { phase = "d" }  boosts: stack, cap, bad args, x pet, settle at the grant and at the end (SF2), offline ignores
--                    income2x across a real Leave + Rejoin, saves and reloads (daily, flags, invites, boosts)
--   { phase = "e" }  fuzz on every Rewards c2s handler, the report budget, the remotes' rates
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Session, Income, Carry, Ids, Net = L.Config, L.Session, L.Income, L.Carry, L.Ids, L.Net
local SSS = game:GetService("ServerScriptService")
local Rewards = require(SSS.Systems.Rewards)
local Boosts = require(SSS.Systems.Boosts)
local Analytics = require(SSS.Systems.Analytics)
local Funnel = require(SSS.Systems.Funnel)
local Offline = require(SSS.Systems.Offline)
local Referrals = require(SSS.Data.Referrals)
local TestHooks = L.TestHooks
local s = L.s
local T = Rewards._test

local ctx = L.begin("Rewards", ARGS)
local p = ctx.p
local phase = ctx.phase

local function prof() return Session.get(p) end
local function near(a, b, tol) return typeof(a) == "number" and typeof(b) == "number" and math.abs(a - b) <= (tol or 0) end
local function analyticsHas(kind, name, i0)
	for i = (i0 or 0) + 1, #Analytics.log do
		local e = Analytics.log[i]
		if e.kind == kind and e.name == name and e.userId == p.UserId then return true end
	end
	return false
end
local function logIndex() return #Analytics.log end

local onStandIn = Config.Data.STORE_BASE == "GateStandIn" or Session.state(p) == "temp"
if not L.check(ctx, "runs on the stand-in (or temp) profile, never the manager's", onStandIn, "store=" .. tostring(Config.Data.STORE_BASE) .. " state=" .. tostring(Session.state(p))) then
	phase = "refused" -- nothing below runs (studio scripts never return)
end

local tutClaim = Session.claim("Tutorial")
local rwClaim = Session.claim("Rewards")
local function setTut(v) Session.mutate(p, function(q) q.tutorialDone = v; q.tutorialStep = if v then 14 else 0 end, tutClaim); task.wait(0.05) end
local function setRw(fn) return Session.mutate(p, fn, rwClaim) end
local function clearCarry() if Carry.get(p) then Carry.lose(p, "check") end; task.wait(0.05) end
local function wipe()
	clearCarry()
	L.hook(ctx, "Wipe", true)
	task.wait(0.5)
	L.passesOff(ctx)
	Offline.cancel(p)
end
local function grant(v) L.hook(ctx, "GrantBoss", v); task.wait(0.3) end
local function day(n) L.hook(ctx, "DailyDay", n); task.wait(0.05) end
local function ratio(key) return Boosts.get(p, key) / Boosts.get(p, key, { without = "timed" }) end
local function claimNow()
	local q = Rewards.quote(p)
	return T.claimDaily(p, { quoteKey = q and q.quoteKey or "x" }), q
end

-- ------------------------------------------------------------------------------------------------ a: daily
if phase == "a" then
	wipe()
	local cashStart = prof().cash
	local D0 = 20000
	day(D0)
	L.check(ctx, "today() honours HFB_DailyDay", Rewards.today() == D0, Rewards.today())
	setTut(false)
	local r = claimNow()
	L.check(ctx, "before the tutorial is done: not claimable, claim 'state'", r.ok == false and r.reason == "state" and Rewards.claimable(prof(), D0) == false, r.reason)
	setTut(true)
	local q = Rewards.quote(p)
	L.check(ctx, "quote: day 1 claimable, 7 cards, key, expiry 300 s", q.index == 1 and q.claimable == true and #q.cards == 7 and #q.quoteKey > 0 and near(q.expiresAt - os.time(), Config.Rewards.QUOTE_S, 2), ("index=%s claimable=%s n=%d"):format(s(q.index), tostring(q.claimable), #q.cards))
	L.check(ctx, "cards at no income: mins 100/250/-/750/-/2000/5000", q.cards[1].cash == 100 and q.cards[2].cash == 250 and q.cards[4].cash == 750 and q.cards[6].cash == 2000 and q.cards[7].cash == 5000)
	L.check(ctx, "card 3 = power2x 15 min, card 5 = income2x 15 min", q.cards[3].boost == "power2x" and q.cards[3].seconds == 900 and q.cards[5].boost == "income2x" and q.cards[5].seconds == 900)
	L.check(ctx, "card 7 = Epic of zone 1 when nothing is beaten", q.cards[7].creatureId == "z1_t4" and q.cards[7].kind == "boss")
	local pc = Rewards.cards(nil, 10, 3)
	L.check(ctx, "pure cards at $10/s, zone 3: 3000 / 6000 / 12000 / 18000 / 18000 + z3_t4", pc[1].cash == 3000 and pc[2].cash == 6000 and pc[4].cash == 12000 and pc[6].cash == 18000 and pc[7].cash == 18000 and pc[7].creatureId == "z3_t4")
	-- stale and expired
	local old = q.quoteKey
	r = T.claimDaily(p, { quoteKey = "not-the-key" })
	L.check(ctx, "wrong key: 'stale' and a new quote", r.reason == "stale" and T.quotes[p] ~= nil and T.quotes[p].quoteKey ~= old)
	T.quotes[p].expiresAt = os.time() - 1
	r = T.claimDaily(p, { quoteKey = T.quotes[p].quoteKey })
	L.check(ctx, "expired quote: 'stale'", r.reason == "stale", r.reason)
	L.check(ctx, "nothing granted by the refusals", prof().daily.lastDay == 0 and prof().cash == cashStart, prof().cash)
	-- the whole track
	local i0 = logIndex()
	local cash0 = prof().cash
	r = claimNow()
	L.check(ctx, "day 1: ok, +100", r.ok and r.index == 1 and r.cash == 100 and prof().cash - cash0 == 100, r.cash)
	L.check(ctx, "day 1 saved: lastDay D0, next 2", prof().daily.lastDay == D0 and prof().daily.nextIndex == 2)
	r = claimNow()
	L.check(ctx, "same UTC day again: 'claimed', nothing paid", r.ok == false and r.reason == "claimed" and prof().cash - cash0 == 100, r.reason)
	day(D0 + 1)
	r = claimNow()
	L.check(ctx, "day 2: +250", r.ok and r.index == 2 and r.cash == 250, r.cash)
	day(D0 + 2)
	r = claimNow()
	local exp = Boosts.timedLive(prof()).power2x
	L.check(ctx, "day 3: power2x for 15 min, power x2", r.ok and r.index == 3 and r.boost == "power2x" and near(exp, os.time() + 900, 2) and near(ratio("power"), 2, 1e-6), s(ratio("power")))
	day(D0 + 5) -- missed D0+3 and D0+4
	q = Rewards.quote(p)
	L.check(ctx, "missed days pause the track: next is day 4", q.index == 4 and q.claimable, q.index)
	r = claimNow()
	L.check(ctx, "day 4 after the gap: +750", r.ok and r.index == 4 and r.cash == 750, r.cash)
	day(D0 + 6)
	r = claimNow()
	L.check(ctx, "day 5: income2x, income x2", r.ok and r.index == 5 and r.boost == "income2x" and near(ratio("income"), 2, 1e-6), s(ratio("income")))
	day(D0 + 7)
	r = claimNow()
	L.check(ctx, "day 6: +2000", r.ok and r.index == 6 and r.cash == 2000, r.cash)
	day(D0 + 8)
	local crate0 = #prof().crate
	r = claimNow()
	local e = prof().crate[#prof().crate]
	L.check(ctx, "day 7: ok, +5000 and an Epic to the crate", r.ok and r.index == 7 and r.cash == 5000 and #prof().crate == crate0 + 1, r.cash)
	L.check(ctx, "day 7 boss: z1_t4, level 1, the result's uid, no BOUGHT mark", e and e.creatureId == "z1_t4" and e.level == 1 and e.uid == r.uid and e.bought == nil)
	L.check(ctx, "after day 7: next is day 1, weeks 1", prof().daily.nextIndex == 1 and prof().daily.weeks == 1 and prof().daily.lastDay == D0 + 8)
	L.check(ctx, "analytics: daily_d1 .. daily_d7 cash rows, DailyClaimed, FirstDailyClaimed, Rewards funnel", analyticsHas("economy", "daily_d1", i0) and analyticsHas("economy", "daily_d7", i0) and analyticsHas("custom", "DailyClaimed", i0) and analyticsHas("onboarding", "FirstDailyClaimed", i0) and analyticsHas("funnel", "Rewards", i0))
	day(D0 + 9)
	r = claimNow()
	L.check(ctx, "week 2 starts at day 1", r.ok and r.index == 1, r.index)
	-- highest zone for day 7
	Session.addZoneBeaten(p, 3)
	q = Rewards.quote(p)
	L.check(ctx, "day 7 card follows the highest zone beaten (3 -> z3_t4)", q.cards[7].creatureId == "z3_t4", q.cards[7].creatureId)
	-- shown = granted
	L.hook(ctx, "DailyReset", true)
	task.wait(0.2)
	L.check(ctx, "DailyReset: daily back to defaults", prof().daily.lastDay == 0 and prof().daily.nextIndex == 1 and prof().daily.weeks == 0)
	grant("z6_t6,to=1")
	day(D0 + 20)
	q = Rewards.quote(p)
	local quoted = q.cards[1].cash
	grant("z6_t5,to=2")
	local nowCard = Rewards.cards(prof(), Rewards.incomePerSecond(p), 1)[1].cash
	r = T.claimDaily(p, { quoteKey = q.quoteKey })
	L.check(ctx, "shown = granted: the claim pays the quoted card, not today's new income", r.ok and r.cash == quoted and nowCard > quoted, ("quoted=%s now=%s paid=%s"):format(s(quoted), s(nowCard), s(r.cash)))
	-- carrying
	day(D0 + 21)
	grant("z1_t1")
	r = claimNow()
	L.check(ctx, "carrying a boss: 'state'", Carry.get(p) ~= nil and r.reason == "state", r.reason)
	clearCarry()
	-- UTC maths
	L.check(ctx, "dayOf: 86399 -> 0, 86400 -> 1; nextDayAt(86399) = 86400", Rewards.dayOf(86399) == 0 and Rewards.dayOf(86400) == 1 and Rewards.nextDayAt(86399) == 86400 and Rewards.nextDayAt(86400) == 172800)
	workspace:SetAttribute("HFB_DailyDay", nil)
	task.wait(0.05)
	local now = os.time()
	L.check(ctx, "without the hook: today = floor(os.time() / 86400), next midnight within 24 h", Rewards.today() == math.floor(now / 86400) and Rewards.nextDayAt(now) > now and Rewards.nextDayAt(now) - now <= 86400)
	-- rollover: a claim on the real day N, then the hook moves to N + 1 and the State says claimable without a rejoin
	setRw(function(x) x.daily = { lastDay = Rewards.today(), nextIndex = 3, weeks = 0 } end)
	Rewards.sendState(p)
	local st1 = T.lastState[p]
	day(Rewards.dayOf(os.time()) + 1)
	task.wait(0.1)
	local st2 = T.lastState[p]
	L.check(ctx, "UTC rollover: not claimable, then claimable on the next day (State re-sent)", st1.daily.claimable == false and st2 ~= st1 and st2.daily.claimable == true and st2.daily.index == 3)
	-- autoOpen once a day
	T.autoOpened[p] = nil
	Rewards.sendState(p)
	local a1 = T.lastState[p].autoOpen
	Rewards.sendState(p)
	local a2 = T.lastState[p].autoOpen
	L.check(ctx, "autoOpen: true on the first State of a claimable day, then not again", a1 == true and a2 == nil)
	local st = T.lastState[p]
	L.check(ctx, "State payload: daily / group / invite fields", type(st.daily.nextDayAt) == "number" and type(st.group.cash) == "number" and st.group.seconds == 1800 and st.invite.cap == 5 and type(st.invite.cash) == "number" and st.invite.welcome == false)
	wipe()
end

-- ------------------------------------------------------------------------------------------------ b: group
if phase == "b" then
	wipe()
	local cashStart = prof().cash
	local i0 = logIndex()
	L.hook(ctx, "GroupMember", false)
	local r = T.claimGroup(p, {})
	L.check(ctx, "not a member: 'notMember', no flag, no cash", r.reason == "notMember" and prof().groupRewarded == false and prof().cash == cashStart, r.reason)
	r = T.claimGroup(p, {})
	L.check(ctx, "again inside 10 s: 'wait' with seconds", r.reason == "wait" and typeof(r.seconds) == "number" and r.seconds >= 1, r.reason)
	T.groupLast[p] = nil
	L.hook(ctx, "GroupMember", true)
	local cash0 = prof().cash
	local want = Rewards.cashFor(Rewards.incomePerSecond(p), 15, 1000)
	r = T.claimGroup(p, {})
	local exp = Boosts.timedLive(prof()).power2x
	L.check(ctx, "member: granted 15 min of income (at least 1000)", r.ok and r.cash == want and prof().cash - cash0 == want, r.cash)
	L.check(ctx, "member: groupRewarded set, power2x 30 min", prof().groupRewarded == true and near(exp, os.time() + 1800, 2) and r.seconds == 1800)
	T.groupLast[p] = nil
	r = T.claimGroup(p, {})
	L.check(ctx, "second claim: 'once'", r.reason == "once" and prof().cash - cash0 == want, r.reason)
	L.check(ctx, "analytics: group_reward + Group funnel", analyticsHas("economy", "group_reward", i0) and analyticsHas("funnel", "Group", i0))
	-- income at the claim
	wipe()
	grant("z6_t6,to=1")
	T.groupLast[p] = nil
	local inc = Rewards.incomePerSecond(p)
	r = T.claimGroup(p, {})
	L.check(ctx, "with income: cash = income x 900 s (server-side income at the claim)", r.ok and r.cash == Rewards.cashFor(inc, 15, 1000) and inc > 0, ("inc=%s cash=%s"):format(s(inc), s(r.cash)))
	-- API error
	wipe()
	workspace:SetAttribute("HFB_GroupMember", nil)
	local seam = Rewards._isInGroup
	Rewards._isInGroup = function() return false, false end
	T.groupLast[p] = nil
	local cashE = prof().cash
	r = T.claimGroup(p, {})
	L.check(ctx, "IsInGroupAsync errors: 'error', no reward, no flag", r.reason == "error" and prof().groupRewarded == false and prof().cash == cashE, r.reason)
	-- a claim in flight
	Rewards._isInGroup = function() task.wait(0.4); return true, true end
	T.groupLast[p] = nil
	local first
	task.spawn(function() first = T.claimGroup(p, {}) end)
	task.wait(0.05)
	r = T.claimGroup(p, {})
	L.waitFor(function() return first ~= nil end, 3, 0.05)
	L.check(ctx, "a second claim while one is in flight: 'wait'; the first grants once", r.reason == "wait" and first and first.ok == true and prof().groupRewarded == true)
	Rewards._isInGroup = seam
	-- the live switch
	wipe()
	local en = Config.Rewards.GROUP.ENABLED[Config.Env]
	Config.Rewards.GROUP.ENABLED[Config.Env] = false
	T.groupLast[p] = nil
	L.hook(ctx, "GroupMember", true)
	r = T.claimGroup(p, {})
	local st = Rewards.state(p)
	L.check(ctx, "switch off: 'state', no reward, State group.enabled false", r.reason == "state" and prof().groupRewarded == false and st.group.enabled == false, r.reason)
	Config.Rewards.GROUP.ENABLED[Config.Env] = en
	L.check(ctx, "defaults: on in Studio, OFF live until the manager answers", Config.Rewards.GROUP.ENABLED.Studio == true and Config.Rewards.GROUP.ENABLED.Live == false)
	-- reports
	T.reportCount[p] = 0
	if T.reportsSeen then T.reportsSeen[p] = nil end -- M5 G2: the real client already reported cardShown when its screen opened
	local j0 = logIndex()
	local okA = T.groupReport(p, { stage = "cardShown" })
	T.groupReport(p, { stage = "cardShown" })
	local n = 0
	for i = j0 + 1, #Analytics.log do local e = Analytics.log[i]; if e.kind == "funnel" and e.name == "Group" and (e.extra or ""):find("CardShown", 1, true) then n += 1 end end
	L.check(ctx, "GroupPromptReport: accepted, CardShown logged once per session", okA == true and n <= 1)
	L.check(ctx, "GroupPromptReport: result needs a status; status only on result", T.groupReport(p, { stage = "result" }) == false and T.groupReport(p, { stage = "cardShown", status = "Joined" }) == false and T.groupReport(p, { stage = "result", status = "Joined" }) == true)
	wipe()
end

-- ------------------------------------------------------------------------------------------------ c: invite
if phase == "c" then
	local I = Config.Rewards.INVITE
	local saved = { tries = I.JOINDATA_TRIES, gap = I.JOINDATA_GAP_S, retry = I.PUSH_RETRY_S }
	I.JOINDATA_TRIES, I.JOINDATA_GAP_S, I.PUSH_RETRY_S = 3, 0.2, 600
	Referrals.forceMemory = true
	local seamJD = Rewards._joinData
	local INV, INV2 = 9000000001, 9000000002
	Referrals.clear(INV); Referrals.clear(INV2); Referrals.clear(p.UserId)
	-- validation (pure)
	L.check(ctx, "validReferrer: self, 0, -5, 1.5, '123', NaN, 1e16 refused; a positive int kept", Rewards.validReferrer(p.UserId, p.UserId) == nil and Rewards.validReferrer(0, p.UserId) == nil and Rewards.validReferrer(-5, p.UserId) == nil and Rewards.validReferrer(1.5, p.UserId) == nil and Rewards.validReferrer("123", p.UserId) == nil and Rewards.validReferrer(0 / 0, p.UserId) == nil and Rewards.validReferrer(1e16, p.UserId) == nil and Rewards.validReferrer(INV, p.UserId) == INV)
	-- self-invite through the hook
	wipe()
	L.hook(ctx, "ReferredBy", p.UserId)
	Rewards._firstJoin(p)
	task.wait(0.9)
	L.check(ctx, "self-referral: referredBy stays 0", prof().referredBy == 0, prof().referredBy)
	-- not brand new
	Session.mutate(p, function(q) q.leftAt = 100 end)
	T.firstSession[p] = nil
	L.hook(ctx, "ReferredBy", INV)
	Rewards._firstJoin(p)
	task.wait(0.5)
	L.check(ctx, "not a first ever join (left before): ignored", prof().referredBy == 0 and T.firstSession[p] ~= true)
	-- valid
	wipe()
	L.hook(ctx, "ReferredBy", INV)
	Rewards._firstJoin(p)
	L.waitFor(function() return prof().referredBy ~= 0 end, 2, 0.05)
	L.check(ctx, "first ever join with HFB_ReferredBy: referredBy = the inviter, first session", prof().referredBy == INV and T.firstSession[p] == true)
	L.hook(ctx, "ReferredBy", INV2)
	Rewards._firstJoin(p)
	task.wait(0.5)
	L.check(ctx, "already referred: never overwritten", prof().referredBy == INV)
	workspace:SetAttribute("HFB_ReferredBy", nil)
	-- the join-data seam, value late (try 2)
	wipe()
	local calls = 0
	Rewards._joinData = function() calls += 1; if calls < 2 then return {} end; return { ReferredByPlayerId = INV2 } end
	Rewards._firstJoin(p)
	L.waitFor(function() return prof().referredBy ~= 0 end, 2, 0.05)
	L.check(ctx, "join data: retried until ReferredByPlayerId appears (2nd read)", prof().referredBy == INV2 and calls == 2, calls)
	Rewards._joinData = function() return { ReferredByPlayerId = "9000000003" } end
	wipe()
	Rewards._firstJoin(p)
	task.wait(0.8)
	L.check(ctx, "join data with a string id (tampered): refused", prof().referredBy == 0)
	Rewards._joinData = seamJD
	-- welcome
	wipe()
	setTut(false)
	L.hook(ctx, "ReferredBy", INV)
	Rewards._firstJoin(p)
	L.waitFor(function() return prof().referredBy ~= 0 end, 2, 0.05)
	workspace:SetAttribute("HFB_ReferredBy", nil)
	local cashW = prof().cash
	L.check(ctx, "no welcome before the tutorial is done", prof().referralWelcomed == false)
	local i0 = logIndex()
	setTut(true)
	L.waitFor(function() return prof().referralWelcomed == true end, 2, 0.05)
	local exp = Boosts.timedLive(prof()).power2x
	L.check(ctx, "welcome at tutorialDone: +500 and power2x 15 min, once", prof().referralWelcomed == true and prof().cash - cashW == 500 and near(exp, os.time() + 900, 2) and T.last[p] and T.last[p].action == "inviteWelcome")
	T.welcome(p)
	L.check(ctx, "welcome again: nothing", prof().cash - cashW == 500)
	-- credit
	Funnel.mark(p, "FirstBossPlaced")
	L.waitFor(function() return prof().referralDone == true end, 3, 0.05)
	local _, rec = Referrals.read(INV)
	L.check(ctx, "FirstBossPlaced: credit written to the inviter's inbox, referralDone", prof().referralDone == true and #rec.pending == 1 and rec.pending[1].invitee == p.UserId)
	T.creditCheck(p)
	task.wait(0.2)
	_, rec = Referrals.read(INV)
	L.check(ctx, "credit check again: no second write", #rec.pending == 1)
	L.check(ctx, "inbox dedupes the same invitee", Referrals.push(INV, p.UserId, os.time()) == "dup")
	L.check(ctx, "analytics: invite_welcome", analyticsHas("economy", "invite_welcome", i0))
	-- first session only
	wipe()
	Referrals.clear(INV)
	L.hook(ctx, "ReferredBy", INV)
	Rewards._firstJoin(p)
	L.waitFor(function() return prof().referredBy ~= 0 end, 2, 0.05)
	workspace:SetAttribute("HFB_ReferredBy", nil)
	T.firstSession[p] = nil
	Funnel.mark(p, "FirstBossPlaced")
	task.wait(0.3)
	_, rec = Referrals.read(INV)
	L.check(ctx, "first boss placed in a LATER session: no credit", prof().referralDone == false and #rec.pending == 0)
	-- write failure
	T.firstSession[p] = true
	T.pushTries[p] = nil
	Referrals.failNext(Config.Data.WRITE_TRIES)
	T.creditCheck(p)
	_, rec = Referrals.read(INV)
	L.check(ctx, "inbox write fails: no referralDone, retry counted, nothing written", prof().referralDone == false and T.pushTries[p] == 1 and #rec.pending == 0)
	T.creditCheck(p)
	_, rec = Referrals.read(INV)
	L.check(ctx, "the retry writes it", prof().referralDone == true and #rec.pending == 1)
	-- the inviter's side: this player is the inviter
	wipe()
	Referrals.clear(p.UserId)
	for k = 1, 7 do Referrals.push(p.UserId, 8000000000 + k, os.time()) end
	local D = Rewards.dayOf(os.time())
	day(D)
	local j0 = logIndex()
	local cash0 = prof().cash
	local n = Rewards.pollInbox(p, "inbox")
	local inv = prof().invites
	L.check(ctx, "inviter credit: 10 min of income (at least 1000) + income2x 15 min", n == 1 and prof().cash - cash0 == 1000 and inv.total == 1 and inv.today == 1 and inv.day == D and near(Boosts.timedLive(prof()).income2x, os.time() + 900, 2))
	L.check(ctx, "Result inviteCredit names the friend by user id", T.last[p] and T.last[p].action == "inviteCredit" and T.last[p].friendUserId == 8000000001)
	L.check(ctx, "inside 60 s: no second credit", Rewards.pollInbox(p, "inbox") == 0 and prof().invites.total == 1)
	local function gapPast() setRw(function(x) x.invites.lastAt = os.time() - 61 end) end
	for _ = 2, 5 do gapPast(); Rewards.pollInbox(p, "inbox") end
	gapPast()
	local capN = Rewards.pollInbox(p, "inbox")
	local ok, cnt = Referrals.peek(p.UserId)
	L.check(ctx, "cap: 5 a UTC day, the 6th waits in the inbox", prof().invites.today == 5 and capN == 0 and ok and cnt == 2, ("today=%s pending=%s"):format(s(prof().invites.today), s(cnt)))
	day(D + 1)
	gapPast()
	n = Rewards.pollInbox(p, "inbox")
	L.check(ctx, "next UTC day: credited again, today = 1, total 6", n == 1 and prof().invites.today == 1 and prof().invites.total == 6 and prof().invites.day == D + 1)
	L.check(ctx, "a credited invitee never counts again (seen)", Referrals.push(p.UserId, 8000000001, os.time()) == "dup")
	L.check(ctx, "analytics: invite_inviter + ReferralCredited", analyticsHas("economy", "invite_inviter", j0) and analyticsHas("custom", "ReferralCredited", j0))
	-- restore and full
	Referrals.clear(p.UserId)
	Referrals.push(p.UserId, 8100000001, 1)
	local _, taken = Referrals.take(p.UserId, 1)
	Referrals.restore(p.UserId, taken[1])
	local _, rr = Referrals.read(p.UserId)
	L.check(ctx, "restore: a taken credit goes back (pending, not seen)", #rr.pending == 1 and table.find(rr.seen, 8100000001) == nil)
	Referrals.clear(p.UserId)
	local last
	for k = 1, I.INBOX_MAX + 1 do last = Referrals.push(p.UserId, 8200000000 + k, 1) end
	L.check(ctx, "inbox holds at most 50 pending: the 51st is 'full'", last == "full")
	L.check(ctx, "push refuses inviter == invitee", Referrals.push(p.UserId, p.UserId, 1) == "error")
	Referrals.clear(INV); Referrals.clear(INV2); Referrals.clear(p.UserId)
	Referrals.forceMemory = false
	I.JOINDATA_TRIES, I.JOINDATA_GAP_S, I.PUSH_RETRY_S = saved.tries, saved.gap, saved.retry
	wipe()
end

-- ------------------------------------------------------------------------------------------------ d: boosts
if phase == "d" then
	wipe()
	local now = os.time()
	L.check(ctx, "addTimed refuses a bad key, <= 0, NaN, > 1 day", Boosts.addTimed(p, "nope", 60) == false and Boosts.addTimed(p, "power2x", -5) == false and Boosts.addTimed(p, "power2x", 0 / 0) == false and Boosts.addTimed(p, "power2x", 1e6) == false)
	Boosts.addTimed(p, "power2x", 60)
	L.check(ctx, "power2x: power x2", near(ratio("power"), 2, 1e-6), s(ratio("power")))
	Boosts.addTimed(p, "power2x", 60)
	L.check(ctx, "the same boost twice adds its time", near(Boosts.timedLive(prof()).power2x, now + 120, 2))
	Boosts.addTimed(p, "power2x", 7200)
	L.check(ctx, "cap: at most 2 h from now", near(Boosts.timedLive(prof()).power2x, os.time() + 7200, 1))
	local noPet = Boosts.get(p, "power", { without = "timed" })
	L.passesOff(ctx, { pass_2x_power = "on" })
	task.wait(0.2)
	L.check(ctx, "2x Power boost x 2x Power pet = 4x", near(Boosts.get(p, "power"), noPet * 4, 1e-6), ("%s vs %s"):format(s(Boosts.get(p, "power")), s(noPet)))
	L.passesOff(ctx)
	-- settle at the grant and at the end
	grant("z3_t3,to=1")
	task.wait(1.1)
	local s0 = #Income.stats.settles
	Boosts.addTimed(p, "income2x", 2)
	local sG = Income.stats.settles[#Income.stats.settles]
	local baseMult = Income.rebirthMult(prof().rebirths) * Boosts.get(p, "income", { without = "timed" })
	L.check(ctx, "grant: pads settled first at the old (1x) income", #Income.stats.settles == s0 + 1 and sG and near(sG.mult, baseMult, 1e-6), sG and sG.mult)
	L.check(ctx, "income2x: income x2", near(ratio("income"), 2, 1e-6))
	task.wait(2.6)
	local sE = Income.stats.settles[#Income.stats.settles]
	L.check(ctx, "end: noticed at once and settled at the old (2x) income", #Income.stats.settles >= s0 + 2 and sE and near(sE.mult, baseMult * 2, 1e-6) and near(ratio("income"), 1, 1e-6), sE and sE.mult)
	L.check(ctx, "Boosts.State re-sent without income2x", Boosts.timedLive(prof()).income2x == nil)
	-- offline ignores income2x (a real Leave + Rejoin) and the save round trip
	if Session.state(p) == "live" then
		Boosts.addTimed(p, "income2x", 1200)
		setRw(function(x)
			x.daily = { lastDay = 123, nextIndex = 4, weeks = 2 }
			x.groupRewarded = true
			x.invites = { total = 3, day = 7, today = 2, lastAt = 99 }
			x.referredBy = 9000000009
			x.referralWelcomed = true
			x.referralDone = true
		end)
		local expI = prof().boosts.income2x
		task.wait(1.1)
		local sL = #Income.stats.settles
		TestHooks.reports.leave = nil
		L.hook(ctx, "Leave", true)
		L.waitFor(function() return TestHooks.reports.leave ~= nil end, 15, 0.1)
		L.check(ctx, "leave: saved, pads settled at the boosted values first", TestHooks.reports.leave and TestHooks.reports.leave.status == "saved" and #Income.stats.settles > sL and near(Income.stats.settles[#Income.stats.settles].mult, baseMult * 2, 1e-6), TestHooks.reports.leave and TestHooks.reports.leave.status)
		L.hook(ctx, "ClockOffset", 600)
		L.hook(ctx, "Rejoin", true)
		L.waitFor(function() return Session.get(p) ~= nil and Offline.pending(p) ~= nil end, 15, 0.1)
		task.wait(0.3)
		local rate = Income.perSecond("z3_t3", 1) * Income.rebirthMult(prof().rebirths)
		local sum = Offline.pending(p)
		local total = sum and sum.total or 0
		L.check(ctx, "offline summary at 1x: about 600 s x rate, not 2x", sum ~= nil and total >= rate * 590 and total <= rate * 610, ("total=%s rate=%s"):format(s(total), s(rate)))
		L.check(ctx, "after the join: the gate is open, income2x pays x2 again (still running)", Boosts.incomeGateOpen(p) and near(ratio("income"), 2, 1e-6))
		local b = L.Base.bossAt(prof(), 1)
		L.check(ctx, "join settle: the pad holds the 1x away stretch (walk-over cannot pay it at 2x)", b and b.padCash <= rate * 610 + 1 and near(b.padStamp, L.Zones.now(), 2), b and b.padCash)
		local q = prof()
		L.check(ctx, "reload: daily, groupRewarded, invites, referral flags kept", q.daily.lastDay == 123 and q.daily.nextIndex == 4 and q.daily.weeks == 2 and q.groupRewarded == true and q.invites.total == 3 and q.invites.lastAt == 99 and q.referredBy == 9000000009 and q.referralWelcomed == true and q.referralDone == true)
		L.check(ctx, "reload: the boost expiry kept (real time)", q.boosts.income2x == expI)
		workspace:SetAttribute("HFB_ClockOffset", nil)
		Offline.cancel(p)
	else
		L.note(ctx, "temp profile: Leave/Rejoin rows skipped (run on the stand-in store)")
	end
	wipe()
end

-- ------------------------------------------------------------------------------------------------ e: fuzz
if phase == "e" then
	wipe()
	setTut(true)
	day(30000)
	local before = { cash = prof().cash, last = prof().daily.lastDay, g = prof().groupRewarded }
	local junk = { {}, { quoteKey = 1 }, { quoteKey = "" }, { quoteKey = string.rep("a", 65) }, { quoteKey = "\255\254" }, { quoteKey = {} }, { quoteKey = 0 / 0 }, { quoteKey = true }, { quoteKey = math.huge } }
	local bad = 0
	for _, pl in ipairs(junk) do
		local r = T.claimDaily(p, pl)
		if r.ok == false and r.reason == "bad" then bad += 1 end
	end
	L.check(ctx, "Claim: every malformed payload 'bad'", bad == #junk, ("%d/%d"):format(bad, #junk))
	local r = T.claimDaily(p, { quoteKey = "00000000-0000-0000-0000-000000000000" })
	L.check(ctx, "Claim: a well-formed guessed key 'stale'", r.reason == "stale")
	L.hook(ctx, "GroupMember", false)
	local gOk = true
	for _, pl in ipairs({ { x = 1 }, { cash = 1e9 }, { groupId = 1 } }) do
		T.groupLast[p] = nil
		local g = T.claimGroup(p, pl)
		if g.ok then gOk = false end
	end
	L.check(ctx, "GroupClaim: extra keys ignored, never trusted (no grant while not a member)", gOk and prof().groupRewarded == false)
	T.reportCount[p] = 0
	local rep = { { stage = 5 }, { stage = "result" }, { stage = "result", status = "hack" }, { stage = "cardShown", status = "Joined" }, { stage = string.rep("x", 1000) }, { stage = {} } }
	local refused = 0
	for _, pl in ipairs(rep) do if T.groupReport(p, pl) == false then refused += 1 end end
	L.check(ctx, "GroupPromptReport: every malformed payload refused", refused == #rep, ("%d/%d"):format(refused, #rep))
	refused = 0
	for _, pl in ipairs({ {}, { stage = "sent" }, { stage = 1 }, { stage = "pressed\0" } }) do if T.inviteReport(p, pl) == false then refused += 1 end end
	L.check(ctx, "InviteReport: every malformed payload refused", refused == 4)
	T.reportCount[p] = 0
	local acc = 0
	for _ = 1, Config.Rewards.INVITE.REPORTS_PER_SESSION + 5 do if T.inviteReport(p, { stage = "pressed" }) then acc += 1 end end
	L.check(ctx, "reports: at most 40 a session", acc == Config.Rewards.INVITE.REPORTS_PER_SESSION, acc)
	L.check(ctx, "nothing changed by the fuzz", prof().cash == before.cash and prof().daily.lastDay == before.last and prof().groupRewarded == before.g)
	L.check(ctx, "Net rates: Quote 2, Claim 2, GroupClaim 1, reports 2", Net.rateFor("Rewards", "Quote") == 2 and Net.rateFor("Rewards", "Claim") == 2 and Net.rateFor("Rewards", "GroupClaim") == 1 and Net.rateFor("Rewards", "GroupPromptReport") == 2 and Net.rateFor("Rewards", "InviteReport") == 2)
	local k = "Rewards.Claim.R1check"
	local a, b2, c = Net.rateOk(p, k, 2), Net.rateOk(p, k, 2), Net.rateOk(p, k, 2)
	L.check(ctx, "rate limiter: the 3rd call in a second dropped", a and b2 and not c)
	wipe()
end

workspace:SetAttribute("HFB_DailyDay", nil)
L.finish(ctx)
