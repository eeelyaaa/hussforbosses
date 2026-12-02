if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- ContractM5 (M5-C-1, requirements/m5-contract.md): the M5 contract is in the code. EDIT MODE, after a sync (a synced
-- module is a fresh instance, so a plain require is fresh), holding the studio lock:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ContractM5.lua")
-- Prints "ContractM5: PASS|FAIL <row>" and a summary line. Pure reads: nothing in the place or any save is changed,
-- no system is started (the stubs' start() is called only on modules that hook nothing: Analytics, Rewards, Tutorial).
--   A. Net: every M5 remote exists in Net.FAMILIES with a payload comment; c2s ones have a rate; FAMILY_COUNT
--   B. validators: every M5 c2s remote has Rewards.VALIDATE / Tutorial.VALIDATE, good and bad payloads
--   C. Ids: z1_t0, ROLLABLE, rarity, roamer ids, tutorial steps, attack states, timed boosts, alert slots
--   D. Config: Fight.ATTACK, Zones.M5 (and the M4 bounds still live), Rewards, Tutorial, Analytics, Boosts.TIMED
--   E. Save v4: defaults, validation, claims, rebirth lists; v3 and v2 records migrate to a valid v4
--   F. stubs: the server and client stub modules require and carry their API; Main.* start them
--   G. skin: every M5 key in both skins (Names, Tokens, Models)
--   H. test hooks: the nine M5 hooks are listed
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local SP = game:GetService("StarterPlayer")

local passed, failed = 0, 0
local function C(label, ok, detail)
	if ok then passed += 1 else failed += 1 end
	print(("ContractM5: %s %s%s"):format(ok and "PASS" or "FAIL", label, (not ok and detail) and (" (" .. tostring(detail) .. ")") or ""))
end
local function try(label, fn)
	local ok, err = pcall(fn)
	if not ok then C(label .. " (errored)", false, err) end
end
local function near(a, b, e) return typeof(a) == "number" and math.abs(a - b) <= (e or 1e-9) end

local Config = require(RS.Shared.Config)
local Ids = require(RS.Shared.Ids)
local Net = require(RS.Shared.Net)
local TestHooks = require(RS.Shared.TestHooks)

-- A. Net
try("A", function()
	local want = {
		Fight = { "Attack" }, Zones = { "Entered" },
		Rewards = { "Quote", "Claim", "GroupClaim", "GroupPromptReport", "InviteReport", "State", "Result" },
		Tutorial = { "State", "Advance", "Skip", "Result" }, Boosts = { "State" },
	}
	local bad = {}
	for fam, names in pairs(want) do
		for _, n in ipairs(names) do
			local s = Net.FAMILIES[fam] and Net.FAMILIES[fam][n]
			if not s then table.insert(bad, fam .. "." .. n .. " missing")
			elseif typeof(s.payload) ~= "string" or #s.payload < 2 then table.insert(bad, fam .. "." .. n .. " no payload")
			elseif s.dir ~= "s2c" and typeof(Net.rateFor(fam, n)) ~= "number" then table.insert(bad, fam .. "." .. n .. " no rate") end
		end
	end
	C("A1 every M5 remote is in Net.FAMILIES with a payload, every c2s one with a rate", #bad == 0, table.concat(bad, "; "))
	local n = 0
	for _ in pairs(Net.FAMILIES) do n += 1 end
	-- PTR-2 (2026-12-01): + PlaytimeRewards = 18; the M5 17 are all still there (version-relative: >= 17, equal to the count)
	C("A2 Net.FAMILY_COUNT = the families listed (17 at M5, 18 with PTR-2's PlaytimeRewards)", Net.FAMILY_COUNT == n and n >= 17, n)
	C("A3 Rewards.Quote is 'both' (c2s ask, s2c quote); Fight.Attack and Zones.Entered are s2c only (nothing c2s for them)",
		Net.FAMILIES.Rewards.Quote.dir == "both" and Net.FAMILIES.Fight.Attack.dir == "s2c" and Net.FAMILIES.Zones.Entered.dir == "s2c")
	C("A4 no Analytics family (server only)", Net.FAMILIES.Analytics == nil)
end)

-- B. validators
local Rewards, Tutorial
try("B", function()
	Rewards = require(SSS.Systems.Rewards)
	Tutorial = require(SSS.Systems.Tutorial)
	local V, T = Rewards.VALIDATE, Tutorial.VALIDATE
	local missing = {}
	for name, s in pairs(Net.FAMILIES.Rewards) do
		if s.dir ~= "s2c" and type(V[name]) ~= "function" then table.insert(missing, "Rewards." .. name) end
	end
	for name, s in pairs(Net.FAMILIES.Tutorial) do
		if s.dir ~= "s2c" and type(T[name]) ~= "function" then table.insert(missing, "Tutorial." .. name) end
	end
	C("B1 every Rewards / Tutorial c2s remote has a validator", #missing == 0, table.concat(missing, ", "))
	C("B2 Claim: a quoteKey string passes; none, a number or 65 chars fail", V.Claim({ quoteKey = "q1" }) and not V.Claim({}) and not V.Claim({ quoteKey = 5 }) and not V.Claim({ quoteKey = string.rep("x", 65) }))
	C("B3 GroupPromptReport: stages and statuses from Ids only", V.GroupPromptReport({ stage = "cardShown" }) and V.GroupPromptReport({ stage = "result", status = "Joined" })
		and not V.GroupPromptReport({ stage = "result" }) and not V.GroupPromptReport({ stage = "result", status = "Granted" }) and not V.GroupPromptReport({ stage = "cardShown", status = "Joined" }))
	C("B4 InviteReport: stages from Ids only", V.InviteReport({ stage = "pressed" }) and not V.InviteReport({ stage = "sent" }) and not V.InviteReport({}))
	C("B5 Tutorial.Advance: an int step 0..14 (0 = state request); Skip: confirmed exactly true", T.Advance({ step = 12 }) and T.Advance({ step = 0 }) and not T.Advance({ step = -1 }) and not T.Advance({ step = 15 })
		and not T.Advance({ step = 1.5 }) and not T.Advance({ step = 0 / 0 }) and T.Skip({ confirmed = true }) and not T.Skip({ confirmed = 1 }) and not T.Skip({}))
end)

-- C. Ids
try("C", function()
	local z, t = Ids.parseCreature("z1_t0")
	C("C1 parseCreature('z1_t0') = 1, 0; 'z2_t0' and 'z1_t7' stay nil", z == 1 and t == 0 and Ids.parseCreature("z2_t0") == nil and Ids.parseCreature("z1_t7") == nil)
	C("C2 CREATURES 37 with z1_t0 last; ROLLABLE the 36 without it", #Ids.CREATURES == 37 and Ids.CREATURES[37] == "z1_t0" and #Ids.ROLLABLE == 36
		and not Ids.isRollable("z1_t0") and Ids.isRollable("z6_t6") and Ids.CREATURES[1] == "z1_t1" and Ids.CREATURES[36] == "z6_t6")
	C("C3 rarity: starter for z1_t0, common for z1_t1, mythic for z6_t6; homeZone(z1_t0) = 1", Ids.rarityOf("z1_t0") == "starter" and Ids.rarityOf("z1_t1") == "common"
		and Ids.rarityOf("z6_t6") == "mythic" and Ids.homeZone("z1_t0") == 1 and Ids.isStarter("z1_t0"))
	local rz, rk, rn = Ids.parseRoamer("z1_anchor2")
	C("C4 second anchor id z1_anchor2 (roamer(1,'anchor',2)); z1_anchor unchanged", Ids.roamer(1, "anchor", 2) == "z1_anchor2" and rz == 1 and rk == "anchor" and rn == 2
		and Ids.roamer(1, "anchor") == "z1_anchor" and select(3, Ids.parseRoamer("z1_anchor")) == nil)
	C("C5 HEART_WHY has 'hit' (stall/one kept until M5-F-1)", table.find(Ids.HEART_WHY, "hit") ~= nil and table.find(Ids.HEART_WHY, "stall") ~= nil)
	C("C6 ATTACK_STATES windup/countered/hit/moved; ATTACK_MODES counter/dodge", table.concat(Ids.ATTACK_STATES, ",") == "windup,countered,hit,moved" and table.concat(Ids.ATTACK_MODES, ",") == "counter,dodge")
	C("C7 TUTORIAL_STEPS 14, the same ids as Config.Tutorial.STEPS in order", (function()
		if #Ids.TUTORIAL_STEPS ~= 14 or #Config.Tutorial.STEPS ~= 14 then return false end
		for i, id in ipairs(Ids.TUTORIAL_STEPS) do if Config.Tutorial.STEPS[i].id ~= id then return false end end
		return true
	end)())
	C("C8 TIMED_BOOSTS = Config.Boosts.TIMED keys; ALERT_SLOTS 6 with reasons", (function()
		for _, k in ipairs(Ids.TIMED_BOOSTS) do if not Config.Boosts.TIMED[k] then return false end end
		local n = 0
		for _ in pairs(Config.Boosts.TIMED) do n += 1 end
		for _, s in ipairs(Ids.ALERT_SLOTS) do if type(Ids.ALERT_REASONS[s]) ~= "table" then return false end end
		return n == #Ids.TIMED_BOOSTS and #Ids.ALERT_SLOTS == 6
	end)())
end)

-- D. Config
try("D", function()
	local A = Config.Fight.ATTACK
	C("D1 Fight.ATTACK = D 1.3 (wind-ups 1.40/1.20/1.00/0.85/0.70/0.60, gaps 2/1/1/1/1/1, mode counter)", A.MODE == "counter"
		and near(A.WINDUP_S.easy, 1.4) and near(A.WINDUP_S.fair, 1.2) and near(A.WINDUP_S.hard, 1.0) and near(A.WINDUP_S.veryHard, 0.85) and near(A.WINDUP_S.brutal, 0.7) and near(A.WINDUP_S.impossible, 0.6)
		and A.GAP.easy == 2 and A.GAP.fair == 1 and A.GAP.impossible == 1)
	C("D2 Fight.ATTACK other keys (lead 0.35, open 1.0, grace 0.05/0.10, resolve 0.45 (W1-FIX: was 0.30), x1.5, busy 0.45, +2%/rebirth cap 10, tutorial 2.0)",
		near(A.LEAD_S, 0.35) and near(A.OPEN_LEAD_S, 1.0) and near(A.EARLY_GRACE_S, 0.05) and near(A.LATE_GRACE_S, 0.10) and near(A.RESOLVE_S, 0.45)
		and near(A.COUNTER_MULT, 1.5) and near(A.HIT_BUSY_S, 0.45) and near(A.WINDUP_REBIRTH, 0.02) and A.WINDUP_REBIRTH_CAP == 10 and near(A.TUTORIAL_WINDUP_S, 2.0))
	C("D3 Fight.windupS: easy 1.40, easy at 10 rebirths 1.68, at 15 still 1.68", near(Config.Fight.windupS("easy", 0), 1.4) and near(Config.Fight.windupS("easy", 10), 1.68) and near(Config.Fight.windupS("easy", 15), 1.68))
	local Z = Config.Zones
	local M = Z.M5
	C("D4 Zones.M5 bounds = D 2.1 (room 30..200, width 92, roam 34..196 x +/-42, gates 236 + 200(n-1), end wall 1436)",
		M.REGION.ROOM_START == 30 and M.REGION.ROOM_END == 200 and M.REGION.ROOM_WIDTH == 92 and M.REGION.ROAM_ALONG_MIN == 34 and M.REGION.ROAM_ALONG_MAX == 196
		and M.REGION.ROAM_HALF_WIDTH == 42 and M.FALLBACK_AREA.GATE_FIRST == 236 and M.FALLBACK_AREA.GATE_STEP == 200 and M.LANE_END_Z == 1436)
	C("D5 Zones.M5 roam = D 2.3 (rolling 2, life 60, stagger 30, respawn 6, anchor back 10, spawn away 20, live 3 / zone 1 4, spacing 20, rush 4)",
		M.ROAM.ROLLING == 2 and M.ROAM.LIFE_S == 60 and M.ROAM.STAGGER_S == 30 and M.RESPAWN_S == 3 --[[ REL-BOSS-3: was 6 ]] and M.ROAM.ANCHOR_BACK_S == 10 and M.ROAM.SPAWN_AWAY == 20
		and M.ROAM.MIN_LIVE == 3 and M.ROAM.MIN_LIVE_BY_ZONE[1] == 4 and M.ROAM.TARGET_SPACING == 20 and M.RUSH_ROLLING == 4 and M.TITAN_SPAWN.ALONG_MIN == 110)
	C("D6 zone 1 anchors: z1_t1 and the bag boss z1_t0 at along 50, across -14, leash 30, speed 3",
		M.ANCHORS[1][1].creatureId == "z1_t1" and M.ANCHORS[1][2].creatureId == "z1_t0" and M.ANCHORS[1][2].ALONG == 50 and M.ANCHORS[1][2].ACROSS == -14 and M.ANCHORS[1][2].LEASH == 30 and M.ANCHORS[1][2].SPEED == 3)
	C("D7 LIVE since M5-Z-2: M5_LAYOUT true, REGION / ROAM / FALLBACK_AREA = Zones.M5 (room end 200, width 92, gate step 200, rolling 2); gateZ(2) = 436",
		Z.M5_LAYOUT == true and Z.m5Live() and Z.REGION.ROOM_END == 200 and Z.REGION.ROOM_WIDTH == 92 and Z.ROAM.FALLBACK_AREA.GATE_STEP == 200 and Z.ROAM.ROLLING == 2 and Z.gateZ(2) == 436,
		("M5_LAYOUT=%s end=%s step=%s"):format(tostring(Z.M5_LAYOUT), tostring(Z.REGION.ROOM_END), tostring(Z.ROAM.FALLBACK_AREA.GATE_STEP)))
	C("D8 z1_t0 Power 10, income 0.5, first upgrade $15", Z.POWER.z1_t0 == 10 and Z.INCOME.z1_t0 == 0.5 and Config.Upgrades.COST(Z.INCOME.z1_t0, 1) == 15)
	local R = Config.Rewards
	local d = R.DAILY
	-- M6-D7-1: day 7 is the special now (Config.Rewards.DAY7.ROW, DAY7.LIVE): kind 'special', 30 min / $5,000, no tier
	C("D9 Rewards.DAILY = D 4.1 (5/100, 10/250, 2x Power 15 min, 20/750, 2x Cash 15 min, 30/2000) + M6 day 7: the special + 30/5000", #d == 7
		and d[1].minutes == 5 and d[1].min == 100 and d[2].min == 250 and d[3].boost == "power2x" and d[3].seconds == 900 and d[4].min == 750
		and d[5].boost == "income2x" and d[6].minutes == 30 and d[6].min == 2000 and d[7].kind == "special" and d[7].tier == nil and d[7].minutes == 30 and d[7].min == 5000
		and R.DAY7.LIVE == true and d[7] == R.DAY7.ROW)
	C("D10 Rewards group (15 min / 1000 + 2x Power 30 min, 10 s) and invite (500 + 2x Power 15; 10 min / 1000 + 2x Cash 15; cap 5, 60 s, inbox 50 / 120 s, 10 x 1 s)",
		R.GROUP.minutes == 15 and R.GROUP.min == 1000 and R.GROUP.seconds == 1800 and R.GROUP.CLAIM_GAP_S == 10 and R.INVITE.INVITEE_CASH == 500 and R.INVITE.INVITEE_SECONDS == 900
		and R.INVITE.INVITER_MINUTES == 10 and R.INVITE.INVITER_MIN == 1000 and R.INVITE.INVITER_BOOST == "income2x" and R.INVITE.DAILY_CAP == 5 and R.INVITE.GAP_S == 60
		and R.INVITE.INBOX_MAX == 50 and R.INVITE.INBOX_POLL_S == 120 and R.INVITE.JOINDATA_TRIES == 10 and R.QUOTE_S == 300 and R.DAY_S == 86400)
	local T = Config.Tutorial
	C("D11 Tutorial: 60% / 40% (T6) / 25%, skip from 5, 45 s pulse, reward $100 + 2x Power 10 min, pad $200 (PACE-3), resume 6,7->5 9->8",
		near(T.DIM, 0.6) and near(T.STEPS[6].dim, 0.4) and near(T.VIGNETTE, 0.25) and T.SKIP_FROM == 5 and T.IDLE_PULSE_S == 45 and T.REWARD.cash == 100
		and T.REWARD.boost == "power2x" and T.REWARD.seconds == 600 and T.PAD_WELCOME_CASH == 200 and T.RESUME[6] == 5 and T.RESUME[7] == 5 and T.RESUME[9] == 8)
	local An = Config.Analytics
	local nF, nC = 0, 0
	for _ in pairs(An.FUNNELS) do nF += 1 end
	for _ in pairs(An.CUSTOM) do nC += 1 end
	-- PTR-2 (2026-12-01): + the Playtime funnel (8) and PlaytimeClaimed (16)
	C("D12 Analytics: onboarding 19 (Joined .. Zone3BossPlaced), 8 recurring funnels (7 + PTR-2's Playtime), 22 custom events (REL-CARRY-2: BossDropped; REL-AN-2: FirstTime, ShopPrompt, ShopPurchase, SessionStart, ServerIssue; PTR-2: PlaytimeClaimed; M7: GiantWin, MeterFilled; M7 W2: Underdog, ZoneReady, OfferShown, CarryStack), 2 currencies", #An.ONBOARDING == 19 and An.ONBOARDING[1] == "Joined"
		and An.ONBOARDING[15] == "TutorialComplete" and An.ONBOARDING[19] == "Zone3BossPlaced" and nF == 8 and An.FUNNELS.Playtime ~= nil and nC == 22 and An.CUSTOM.PlaytimeClaimed ~= nil and #An.CURRENCIES == 2)
	local badSku = {}
	for sku, e in pairs(An.ECONOMY) do
		if (e.flow ~= "Source" and e.flow ~= "Sink") or not table.find({ "IAP", "Shop", "Gameplay", "TimedReward", "Onboarding" }, e.type) or not table.find(An.CURRENCIES, e.currency) then table.insert(badSku, sku) end
	end
	C("D13 every economy SKU has a flow, one of the 5 transaction types and a listed currency", #badSku == 0, table.concat(badSku, ","))
	C("D14 Boosts.TIMED power2x -> power x2, income2x -> income x2, cap 2 h, offline ignores", Config.Boosts.TIMED.power2x.key == "power" and Config.Boosts.TIMED.power2x.mult == 2
		and Config.Boosts.TIMED.income2x.key == "income" and Config.Boosts.TIMED_CAP_S == 7200 and Config.Boosts.TIMED_OFFLINE == false)
end)

-- E. save v4
try("E", function()
	local Schema = require(SSS.Data.Schema)
	local Migrations = require(SSS.Data.Migrations)
	local NEW = { "daily", "boosts", "groupRewarded", "referredBy", "referralWelcomed", "referralDone", "invites", "tutorialStep", "tutorialDone", "welcomePadCash", "zonesSeen" }
	local okD, okP = true, true
	for _, k in ipairs(NEW) do
		if Schema.DEFAULTS[k] == nil then okD = false end
		if not Schema.PROTECTED[k] or Schema.PUBLIC[k] then okP = false end
	end
	C("E1 Schema v4: the 11 keys have defaults, are protected and not public", Schema.VERSION >= 4 and Schema.DEFAULTS.version == Schema.VERSION and okD and okP) -- M6-CT-1: version-relative (v5 since M6)
	local fresh = Schema.fresh()
	local okF, whyF = Schema.validate(fresh)
	C("E2 a fresh v4 record is valid (tutorial step 0 not done, daily day 1, no boosts)", okF and fresh.tutorialStep == 0 and fresh.tutorialDone == false and fresh.daily.nextIndex == 1 and next(fresh.boosts) == nil, whyF)
	local owners = {}
	for name, set in pairs(Schema.CLAIMS) do for k in pairs(set) do owners[k] = name end end
	C("E3 claims: Rewards (6 keys), Boosts (boosts), Tutorial (3), Zones (zonesSeen)", owners.daily == "Rewards" and owners.invites == "Rewards" and owners.referredBy == "Rewards"
		and owners.boosts == "Boosts" and owners.tutorialStep == "Tutorial" and owners.welcomePadCash == "Tutorial" and owners.zonesSeen == "Zones")
	local seen, dup = {}, {}
	for _, list in ipairs({ Config.Rebirth.RESET, Config.Rebirth.KEPT }) do
		for _, k in ipairs(list) do if seen[k] then table.insert(dup, k) end seen[k] = true end
	end
	local miss = {}
	for k in pairs(Schema.DEFAULTS) do if not seen[k] then table.insert(miss, k) end end
	C("E4 Rebirth RESET + KEPT name every v4 key once (all M5 keys kept)", #dup == 0 and #miss == 0, "dup " .. table.concat(dup, ",") .. " missing " .. table.concat(miss, ","))
	-- a v3 record (an old player): strip the v4 keys
	local function v3(flagsPlaced)
		local r = Schema.fresh()
		for _, k in ipairs(NEW) do r[k] = nil end
		r.version = 3
		r.zonesBeaten = { 1, 2 }
		if flagsPlaced then r.flags = { Joined = true, FirstBossPlaced = true } end
		return r
	end
	local m1 = Migrations.run(v3(true), Schema.VERSION)
	local ok1, why1 = Schema.validate(m1)
	C("E5 v3 -> v4 (an old player with FirstBossPlaced): valid, tutorial done at 14, pad cash given, zonesSeen = zonesBeaten", ok1 and m1.version == Schema.VERSION and m1.tutorialDone == true
		and m1.tutorialStep == 14 and m1.welcomePadCash == true and table.concat(m1.zonesSeen, ",") == "1,2" and m1.daily.nextIndex == 1 and m1.groupRewarded == false, why1)
	local m2 = Migrations.run(v3(false), Schema.VERSION)
	C("E6 v3 -> v4 without FirstBossPlaced: the tutorial is still to come (step 0, not done)", Schema.validate(m2) and m2.tutorialDone == false and m2.tutorialStep == 0 and m2.welcomePadCash == false)
	local r2 = v3(true)
	r2.upgrades, r2.petsShown, r2.version = nil, nil, 2
	local m3 = Migrations.run(r2, Schema.VERSION)
	C("E7 v2 -> v3 -> v4 through the real steps: valid", Schema.validate(m3) and m3.version == Schema.VERSION and type(m3.upgrades) == "table" and m3.tutorialDone == true)
	local function badWith(k, v)
		local r = Schema.fresh(); r[k] = v
		return not Schema.validate(r)
	end
	C("E8 validation refuses a bad v4 value (day 8, a boost key not in TIMED, step 15, a repeated zone, a negative referrer)",
		badWith("daily", { lastDay = 0, nextIndex = 8, weeks = 0 }) and badWith("boosts", { triple = 99 }) and badWith("tutorialStep", 15)
		and badWith("zonesSeen", { 1, 1 }) and badWith("referredBy", -5) and badWith("tutorialDone", "yes") and badWith("invites", { total = 0 }))
	C("E9 a z1_t0 boss entry validates in bosses and crate", (function()
		local r = Schema.fresh()
		r.crate = { { uid = "c1", creatureId = "z1_t0", level = 1 } }
		r.bosses = { { uid = "b1", creatureId = "z1_t0", level = 2, spot = 1, padCash = 0, padStamp = 0 } }
		return Schema.validate(r)
	end)())
	-- reconcile fills a missing field of a v4 table
	local r = Schema.fresh(); r.invites = { total = 2 }
	Schema.reconcile(r)
	C("E10 reconcile fills missing daily / invites fields", r.invites.total == 2 and r.invites.today == 0 and r.invites.lastAt == 0 and Schema.validate(r))
end)

-- F. stubs
try("F", function()
	local An = require(SSS.Systems.Analytics)
	C("F1 Systems/Analytics stub: onboarding, funnel, economy, custom, start", type(An.onboarding) == "function" and type(An.funnel) == "function"
		and type(An.economy) == "function" and type(An.custom) == "function" and type(An.start) == "function" and An.STUB == false) -- M5 G3: AN-1 filled it (was STUB == true)
	C("F2 Systems/Rewards stub: today, cards, claimable, state, onGranted, start", type(Rewards.today) == "function" and type(Rewards.cards) == "function"
		and type(Rewards.claimable) == "function" and type(Rewards.state) == "function" and type(Rewards.onGranted) == "function" and type(Rewards.start) == "function")
	local cards = Rewards.cards({}, 0, nil)
	C("F3 Rewards.cards for a new player: $100, $250, 2x Power 15 min, $750, 2x Cash, $2,000, the special (M6-D7-1) + $5,000", cards[1].cash == 100 and cards[2].cash == 250 and cards[3].boost == "power2x"
		and cards[4].cash == 750 and cards[5].boost == "income2x" and cards[6].cash == 2000 and cards[7].kind == "special" and cards[7].creatureId == Ids.SPECIAL and cards[7].cash == 5000)
	local hi = Rewards.cards({}, 1000, 3)
	C("F4 Rewards.cards at $1,000/s, zone 3: day 1 = 5 min = $300,000; day 7 = the special (any zone, M6-D7-1) + $1.8M", hi[1].cash == 300000 and hi[7].creatureId == Ids.SPECIAL and hi[7].cash == 1800000)
	C("F5 Rewards.claimable: never before the tutorial is done; then once a UTC day", not Rewards.claimable({ daily = { lastDay = 0 }, tutorialDone = false }, 100)
		and Rewards.claimable({ daily = { lastDay = 99 }, tutorialDone = true }, 100) and not Rewards.claimable({ daily = { lastDay = 100 }, tutorialDone = true }, 100))
	C("F6 Systems/Tutorial stub: isActive, step, stepId, windupOverride, holdsBack, onStep, start", type(Tutorial.isActive) == "function" and type(Tutorial.step) == "function"
		and type(Tutorial.stepId) == "function" and type(Tutorial.windupOverride) == "function" and type(Tutorial.holdsBack) == "function" and type(Tutorial.onStep) == "function" and type(Tutorial.start) == "function")
	local Boosts = SSS.Systems.Boosts
	C("F7 Systems/Boosts carries the timed provider, addTimed and Boosts.State", Boosts.Source:find('register("timed"', 1, true) ~= nil and Boosts.Source:find("function Boosts.addTimed", 1, true) ~= nil
		and Boosts.Source:find('"Boosts", "State"', 1, true) ~= nil)
	local PS = SP.StarterPlayerScripts
	local FE = require(PS.Controllers.FightEvents)
	local got = {}
	local off = FE.on("windup", function(i) table.insert(got, i.seq) end)
	FE.emit("windup", { seq = 7, windupAt = 0, strikeAt = 1 })
	task.wait()
	local cur = FE.current()
	FE.emit("ended", {})
	off()
	C("F8 Controllers/FightEvents: on / emit / current / clear on 'ended' (8 names: W5-FIX-A added timeWarn, timeUrgent, timeUp)", #FE.NAMES == 8 and got[1] == 7 and cur and cur.seq == 7 and FE.current() == nil
		and type(FE.progress) == "function" and type(FE.untilStrike) == "function")
	local okC = true
	local function api(mod, names)
		for _, n in ipairs(names) do if type(mod[n]) ~= "function" then okC = false; warn("ContractM5: missing " .. n) end end
	end
	local UT = require(PS.Ui.Tutorial)
	api(UT, { "setTarget", "target", "show", "hide", "pulse", "onSkip", "onClaim", "start" })
	-- M5 G3: a throwaway name (registering over 'hussButton' left the real target answering 42 for the rest of the sync: ScreensTutorial)
	UT.setTarget("contractProbe", function() return 42 end)
	api(require(PS.Controllers.Tutorial), { "state", "active", "onState", "advance", "skip", "start" })
	api(require(PS.Ui.Rewards), { "open", "close", "isOpen", "start" })
	api(require(PS.Ui.ZoneCard), { "show", "busy", "start" })
	C("F9 client stubs: Ui/Tutorial (spotlight API), Controllers/Tutorial, Ui/Rewards, Ui/ZoneCard; a registered target resolves", okC and UT.target("contractProbe") == 42 and UT.target("nope") == nil)
	local ms = SSS:FindFirstChild("Main") and SSS.Main.Source or ""
	local mc = PS:FindFirstChild("Main") and PS.Main.Source or ""
	C("F10 Main.server starts Analytics, Rewards, Tutorial; Main.client starts Ui/Rewards, Ui/ZoneCard, Ui/Tutorial, Controllers/Tutorial",
		ms:find('"Analytics"', 1, true) and ms:find('"Rewards", "Tutorial"', 1, true) and mc:find('{ UiFolder, "Rewards" }', 1, true) and mc:find('{ UiFolder, "ZoneCard" }', 1, true)
		and mc:find('{ Controllers, "Tutorial" }', 1, true) and mc:find('ctx.FightEvents', 1, true) and true or false)
end)

-- G. skin
try("G", function()
	local M5KEYS = { "fightBack", "boosts", "rewards", "tutorial", "zoneCard" }
	local bad = {}
	for _, skinId in ipairs({ "brickbrawl", "stub" }) do
		local S = RS.Skins[skinId]
		local N, Tk, Mo = require(S.Names), require(S.Tokens), require(S.Models)
		for _, k in ipairs(M5KEYS) do if type(N.ui[k]) ~= "table" then table.insert(bad, skinId .. " Names.ui." .. k) end end
		if type(N.creatures.z1_t0) ~= "string" then table.insert(bad, skinId .. " creatures.z1_t0") end
		if type(N.rarity) ~= "table" or type(N.rarity.starter) ~= "string" then table.insert(bad, skinId .. " rarity.starter") end
		if type(N.ui.tiles.rewards) ~= "string" then table.insert(bad, skinId .. " tiles.rewards") end
		if typeof(Tk.colors.rarity and Tk.colors.rarity.starter) ~= "Color3" then table.insert(bad, skinId .. " Tokens.colors.rarity.starter") end
		local row = Mo.creatures.z1_t0
		if type(row) ~= "table" or row.standIn ~= false or row.bodyType ~= 5 or type(row.groups) ~= "table" or row.groups.Sig == nil or row.groups.Upper == nil then table.insert(bad, skinId .. " Models.z1_t0") end
		for _, step in ipairs(Config.Tutorial.STEPS) do
			if step.line and type(N.ui.tutorial[step.line]) ~= "string" then table.insert(bad, skinId .. " tutorial." .. step.line) end
		end
		for _, sub in ipairs({ "counterRetry", "carryHazard", "carryDropped", "winLost", "upgradesStrength", "rebirthTile", "holdNice", "skip", "skipConfirm", "claim" }) do
			if type(N.ui.tutorial[sub]) ~= "string" then table.insert(bad, skinId .. " tutorial." .. sub) end
		end
	end
	C("G1 both skins: Names.ui.{fightBack,boosts,rewards,tutorial,zoneCard}, creatures.z1_t0, rarity.starter, tiles.rewards, Tokens rarity.starter, Models z1_t0 real row (M5-B-2), every tutorial line", #bad == 0, table.concat(bad, "; "))
	local diff = {}
	local B, St = require(RS.Skins.brickbrawl.Names), require(RS.Skins.stub.Names)
	for _, k in ipairs(M5KEYS) do
		for key in pairs(B.ui[k]) do if St.ui[k][key] == nil then table.insert(diff, k .. "." .. key .. " not in stub") end end
		for key in pairs(St.ui[k]) do if B.ui[k][key] == nil then table.insert(diff, k .. "." .. key .. " not in brickbrawl") end end
	end
	C("G2 the M5 Names keys are the same set in brickbrawl and stub", #diff == 0, table.concat(diff, "; "))
	C("G3 brickbrawl: the bag boss is 'Bag Brute' (Q-M5-7 default)", B.creatures.z1_t0 == "Bag Brute")
end)

-- H. test hooks
try("H", function()
	local miss = {}
	for _, h in ipairs({ "FightAttack", "FightWindup", "DailyDay", "DailyReset", "GroupMember", "ReferredBy", "TutorialStep", "TutorialReset", "ZoneCardShow" }) do
		if not TestHooks.HOOKS[h] then table.insert(miss, h) end
	end
	C("H1 the nine M5 hooks are listed in TestHooks.HOOKS", #miss == 0, table.concat(miss, ","))
	C("H2 state hooks: DailyReset, TutorialStep, TutorialReset; ZoneCardShow is client", TestHooks.HOOKS.DailyReset.kind == "state" and TestHooks.HOOKS.TutorialStep.kind == "state"
		and TestHooks.HOOKS.TutorialReset.kind == "state" and TestHooks.HOOKS.ZoneCardShow.kind == "client" and TestHooks.HOOKS.FightAttack.kind == "config")
end)

print(("ContractM5: SUMMARY %d PASS, %d FAIL"):format(passed, failed))
