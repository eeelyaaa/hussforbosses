if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- ContractM7 (scripter A, M7 W1, 2026-12-02; requirements/m7-contract.md): scripter A's part of the M7 contract is in the code. EDIT MODE,
-- after a sync (a synced module is a fresh instance, so a plain require is fresh), holding the studio lock:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ContractM7.lua")
-- Prints "ContractM7: PASS|FAIL <row>" and a summary line. Pure reads: no system is started, no profile, nothing in the place changes
-- (it sets no hook). Evidence: team/verification/m7-giant.md.
--   A. Ids (contract 2): parseRoamer z1_giant only; SPECIAL_TIERS and parseCreature / rarityOf / isSpecial for every SAVE_SPECIALS id;
--      Ids.SPECIALS { sp_champ, sp_giant } and ALL_CREATURES 39 (sp_giant joined with its skin rows, W1 merge); EVENTS / EVENT_ANNOUNCES; portrait key
--   B. Config (contract 3, m7-numbers 1.1-1.3): Giant, Events.BOSS_HOURS (M7R2-C: every 4 h from 3 Dec 04:00 UTC, no end), TITAN_HOUR, RUSH_WEEKEND, Specials,
--      the Zones rows of sp_giant, the flags GIANT / BOSS_HOURS / CALENDAR exist and are off on Live
--   C. the Boss Hour clock (gate item 2, the server-side computation): hour index, live 600 s of each 3,600, the first and last hour,
--      every 4 h, nothing before START, no end (M7R2-C); Shared/Calendar.bossHour (scripter B) agrees with Systems/Giant's copy at 3,000 sample times;
--      two clients joining at different times get the same seconds left (the State's endsAt is one number on the real clock)
--   D. the reward rule (gate item 4, pure): first / star x4 / boost / back with stars / boost at 4 stars; Income stars x(1 + 0.25 n),
--      x2 at four; Champ Roo's M6 income unchanged (stars 0); Rebirth keeps the giant and the specials / events keys
--   E. Net (contract 1): Profile.Seen c2s rate 1; Events.State / Announce / Fight.Start / Fight.State / Base.State payload growth;
--      FAMILY_COUNT 19. Fight.decorate exists; Roam.spawnGiant / removeGiant / giantLoop exist
--   F. Test hooks (contract 8): CalendarOffset, GiantForce, SetGiant, SetSpecial, MeterSet, MeterTarget listed with their kinds
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")

local passed, failed = 0, 0
local function C(label, ok, detail)
	if ok then passed += 1 else failed += 1 end
	print(("ContractM7: %s %s%s"):format(ok and "PASS" or "FAIL", label, (not ok and detail ~= nil) and (" (" .. tostring(detail) .. ")") or ""))
end
local function try(label, fn)
	local ok, err = pcall(fn)
	if not ok then C(label .. " (errored)", false, err) end
end
local function near(a, b, e) return typeof(a) == "number" and typeof(b) == "number" and math.abs(a - b) <= (e or 1e-9) end

local Config = require(RS.Shared.Config) :: any
local Ids = require(RS.Shared.Ids) :: any
local TestHooks = require(RS.Shared.TestHooks) :: any
local Net = require(RS.Shared.Net) :: any

-- A. Ids
try("A", function()
	local z, k, n = Ids.parseRoamer("z1_giant")
	C("A1 parseRoamer('z1_giant') = 1, 'giant', nil; z2_giant / z1_giant2 / z7_giant are nil; roamer(1, 'giant') = 'z1_giant'",
		z == 1 and k == "giant" and n == nil and Ids.parseRoamer("z2_giant") == nil and Ids.parseRoamer("z1_giant2") == nil and Ids.parseRoamer("z7_giant") == nil
			and Ids.roamer(1, "giant") == "z1_giant" and Ids.GIANT_ROAMER == "z1_giant" and Ids.GIANT == "sp_giant",
		tostring(z) .. "," .. tostring(k))
	local okAll, bad = true, {}
	for id, tier in pairs({ sp_champ = 4, sp_giant = 4, sp_scrap = 3 }) do
		local zz, tt = Ids.parseCreature(id)
		if Ids.SPECIAL_TIERS[id] ~= tier or zz ~= 1 or tt ~= tier or Ids.rarityOf(id) ~= "special" or not Ids.isSpecial(id) or Ids.homeZone(id) ~= 1 then
			okAll = false
			table.insert(bad, id)
		end
	end
	C("A2 SPECIAL_TIERS { sp_champ 4, sp_giant 4, sp_scrap 3 }: parseCreature -> 1, tier; rarityOf 'special'; isSpecial; homeZone 1", okAll, table.concat(bad, ","))
	-- REL75 regression (2026-12-03): M75-PANDA-JOIN (m7.5-contract.md section 5) appended the red panda sp_scrap to Ids.SPECIALS
	C("A3 the 37 unchanged, not rollable; Ids.SPECIALS { sp_champ, sp_giant, sp_scrap } (sp_giant W1 merge; sp_scrap M75-PANDA-JOIN); ALL_CREATURES = 37 + SPECIALS (40)",
		#Ids.CREATURES == 37 and not Ids.isRollable("sp_giant") and not Ids.isRollable("sp_scrap") and #Ids.SPECIALS == 3 and Ids.SPECIALS[1] == "sp_champ" and Ids.SPECIALS[2] == "sp_giant" and Ids.SPECIALS[3] == "sp_scrap" and #Ids.ALL_CREATURES == 40 and Ids.ALL_CREATURES[39] == "sp_giant" and Ids.ALL_CREATURES[40] == "sp_scrap"
			and Ids.parseCreature("sp_fake") == nil and Ids.parseCreature("sp_giant2") == nil and Ids.rarityOf("z1_t4") == "epic" and not Ids.isSpecial("z1_t4"),
		#Ids.SPECIALS)
	C("A4 portraitKey('sp_giant') = 'portraitSpGiant' (never z1_t4's)", Ids.portraitKey("sp_giant") == "portraitSpGiant" and Ids.portraitKey("sp_champ") == "portraitSpChamp")
	local ev = table.concat(Ids.EVENTS, ",")
	local wantAnn = { "giantSoon", "giantHere", "giantLeaving", "giantGone", "titanHourStart", "rushWeekendStart", "meterFull" }
	local missing = {}
	for _, a in ipairs(wantAnn) do
		if not table.find(Ids.EVENT_ANNOUNCES, a) then table.insert(missing, a) end
	end
	C("A5 EVENTS = titan, rush, giant, titanHour, rushWeekend; EVENT_ANNOUNCES has the M7 part-one keys (and keeps the M4 ones)",
		ev == "titan,rush,giant,titanHour,rushWeekend" and #missing == 0 and table.find(Ids.EVENT_ANNOUNCES, "titanSoon") ~= nil, ev .. " missing " .. table.concat(missing, ","))
	C("A6 GIANT_REFUSALS = tutorial, closed, wonThisHour (the order); GIANT_REWARDS first, star, back, boost",
		table.concat(Ids.GIANT_REFUSALS, ",") == "tutorial,closed,wonThisHour" and table.concat(Ids.GIANT_REWARDS, ",") == "first,star,back,boost")
end)

-- B. Config
try("B", function()
	local G, E, S = Config.Giant, Config.Events, Config.Specials
	C("B1 Config.Giant: sp_giant / z1_giant / zone 1, spawn 110..190, x2 (M7R2-H, the manager 2026-12-02: 2x) floor 40 band hard, tutorial first, stars on wins 2..5, later power2x 600 s, sold returns",
		G.CREATURE == "sp_giant" and G.ROAMER == "z1_giant" and G.ZONE == 1 and G.SPAWN.ALONG_MIN == 110 and G.SPAWN.ALONG_MAX == 190 and G.POWER_MULT == 2
			and G.POWER_FLOOR == 40 and G.BAND == "hard" and G.NEEDS_TUTORIAL_DONE == true and G.STAR_WINS[1] == 2 and G.STAR_WINS[2] == 5
			and G.LATER_BOOST.key == "power2x" and G.LATER_BOOST.seconds == 600 and G.SOLD_RETURNS == true)
	C("B2 m7-numbers 1.1: LOOP_POINTS 6, WALK_SPEED 3, ROOM_HEIGHT 28 (>= 21), SPOT_HEIGHT 9, ARRIVE_S = LEAVE_S = 2.5; LEVELS (Q-M7-GD-1 default a) true",
		G.LOOP_POINTS == 6 and G.WALK_SPEED == 3 and G.ROOM_HEIGHT == 28 and G.SPOT_HEIGHT == 9 and G.ARRIVE_S == 2.5 and G.LEAVE_S == 2.5 and G.LEVELS == true)
	local B = E.BOSS_HOURS
	local d1 = os.date("!*t", B.START_UNIX)
	C("B3 BOSS_HOURS (M7R2-C, the manager 2026-12-02): start Thu 2026-12-03 04:00 UTC (20:00 Pacific on 2 Dec), every 14,400 (4 h), NO end (math.huge), live 600, late 30, soon 60, leaving 60",
		d1.year == 2026 and d1.month == 12 and d1.day == 3 and d1.hour == 4 and d1.min == 0 and d1.wday == 5 and B.END_UNIX == math.huge
			and B.EVERY_S == 4 * 3600 and B.LIVE_S == 600 and B.LATE_START_MIN_S == 30 and B.SOON_S == 60 and B.LEAVING_S == 60)
	local TH = E.GLOBAL.TITAN_HOUR
	C("B4 TITAN_HOUR windows 01:00, 11:00, 19:00 UTC, 3,600 s, chance 1/5, gap 300 s; RUSH_WEEKEND Sat 00:00 + 54 h, every 600 +/- 120",
		table.concat(TH.WINDOWS_UTC, ",") == "3600,39600,68400" and TH.LEN_S == 3600 and near(TH.ROLL_CHANCE, 0.2) and TH.MIN_GAP_S == 300
			and E.RUSH_WEEKEND.START_WDAY == 7 and E.RUSH_WEEKEND.START_S == 0 and E.RUSH_WEEKEND.LEN_S == 54 * 3600 and E.RUSH_WEEKEND.EVERY_S == 600 and E.RUSH_WEEKEND.JITTER_S == 120)
	C("B5 Specials: STAR_STEP 0.25, STARS_MAX 4 = Data.LIMITS.specialStars; sp_giant row incomeMult 1, flag GIANT; Champ Roo's DAY7 tier 4 x1",
		S.STAR_STEP == 0.25 and S.STARS_MAX == 4 and Config.Data.LIMITS.specialStars == 4 and S.ROWS.sp_giant.incomeMult == 1 and S.ROWS.sp_giant.flag == "GIANT"
			and Config.Rewards.DAY7.INCOME_TIER == 4 and Config.Rewards.DAY7.INCOME_MULT == 1)
	C("B6 Zones rows for sp_giant (display / creature-keyed readers): POWER 40 (the floor), INCOME 8 (the zone-1 Epic floor)",
		Config.Zones.POWER.sp_giant == 40 and Config.Zones.INCOME.sp_giant == 8 and Config.Zones.INCOME.sp_champ == 8)
	local F = Config.Features
	C("B7 flags GIANT, BOSS_HOURS, CALENDAR exist: Studio on, Live ON since M7R2-G (the manager 2026-12-02: \"just enalbe all the flags\"), each with a GATES entry",
		F.configured("GIANT", "Studio") and F.configured("BOSS_HOURS", "Studio") and F.configured("CALENDAR", "Studio")
			and F.configured("GIANT", "Live") and F.configured("BOSS_HOURS", "Live") and F.configured("CALENDAR", "Live")
			and F.GATES.GIANT ~= nil and F.GATES.BOSS_HOURS ~= nil and F.GATES.CALENDAR ~= nil)
end)

-- C. the clock
local Giant = require(SSS.Systems.Giant) :: any
try("C", function()
	local B = Config.Events.BOSS_HOURS
	local S0 = B.START_UNIX
	local function bh(t) return Giant.bossHourLocal(t) end
	local l1, h1, e1, n1 = bh(S0)
	local l2, h2, e2, n2 = bh(S0 + 599)
	local l3, h3, _, n3 = bh(S0 + 600)
	local EV = B.EVERY_S -- M7R2-C: 4 h, no end
	local l4, h4, e4, n4 = bh(S0 + 213 * EV + 10)
	local l5, h5, _, n5 = bh(S0 + 5000 * EV + 10)
	local l6, _, _, n6 = bh(S0 - 1)
	C("C1 hour 0 live at the start (ends +600, next +4 h); live at +599; closed at +600 (next +4 h); hour 213 live WITH a next; hour 5000 (about 2.3 years on) live with a next (no end); before START: next = START",
		l1 and h1 == 0 and e1 == S0 + 600 and n1 == S0 + EV and l2 and h2 == 0 and e2 == S0 + 600 and not l3 and h3 == nil and n3 == S0 + EV
			and l4 and h4 == 213 and e4 == S0 + 213 * EV + 600 and n4 == S0 + 214 * EV and l5 and h5 == 5000 and n5 == S0 + 5001 * EV and not l6 and n6 == S0,
		("%s %s %s %s"):format(tostring(h1), tostring(h2), tostring(h4), tostring(n4)))
	local count = 0
	for h = 0, 300 do
		local live = bh(S0 + h * EV + 1)
		if live then count += 1 end
	end
	C("C2 every one of hours 0..300 is live at its start (no end; M7R2-C)", count == 301, count)
	local cal = Giant.calendar()
	if cal then
		local rng = Random.new(7)
		local diff = 0
		for _ = 1, 3000 do
			local t = math.floor(rng:NextNumber(S0 - 7200, S0 + 400 * EV))
			local a = { Giant.bossHourLocal(t) }
			local b = { cal.bossHour(t) }
			if a[1] ~= b[1] or a[2] ~= b[2] or a[3] ~= b[3] or a[4] ~= b[4] then diff += 1 end
		end
		C("C3 Shared/Calendar.bossHour (scripter B) = Systems/Giant's copy at 3,000 times from before START to hour 400", diff == 0, diff)
	else
		C("C3 Shared/Calendar exists (scripter B, W1): Systems/Giant falls back to its own copy until it does", false, "Shared/Calendar missing")
	end
	-- two clients: the State's endsAt is ONE server-time number; a client counts seconds left = endsAt - its synced GetServerTimeNow.
	-- Two joins at different moments of the same hour read the same endsAt (the hour's end), so they agree to the clock sync.
	local _, _, ea = bh(S0 + 100)
	local _, _, eb = bh(S0 + 350)
	C("C4 two clients joining at +100 s and +350 s of an hour are sent the same endsAt (server-side computation; gate item 2)", ea == eb and ea == S0 + 600)
	-- the late start rule: a server that starts with 20 s left does not show it; 300 s left: shown with 300 s left
	local _, _, eLate = bh(S0 + 580)
	local _, _, eMid = bh(S0 + 300)
	C("C5 server start mid-hour: 20 s left <= LATE_START_MIN_S 30 (not shown); 300 s left > 30 (shown, 300 s left)", eLate - (S0 + 580) <= B.LATE_START_MIN_S and eMid - (S0 + 300) == 300)
end)

-- D. rewards and income (pure)
try("D", function()
	local G = Config.Giant
	local function prof(spec, onPlot, wins) return { specials = spec, bosses = onPlot and { { uid = "1-1", creatureId = "sp_giant", level = 1, spot = 1, padCash = 0, padStamp = 0 } } or {}, crate = {}, events = { giant = wins and { window = 0, wins = wins } or nil } } end
	local r1 = Giant.rewardFor(prof({}, false), 1)
	local r2 = Giant.rewardFor(prof({ sp_giant = { got = true, stars = 0 } }, true), 2)
	local r5 = Giant.rewardFor(prof({ sp_giant = { got = true, stars = 3 } }, true), 5)
	local r6 = Giant.rewardFor(prof({ sp_giant = { got = true, stars = 4 } }, true), 6)
	local rb = Giant.rewardFor(prof({ sp_giant = { got = true, stars = 2 } }, false), 4)
	local r4full = Giant.rewardFor(prof({ sp_giant = { got = true, stars = 4 } }, true), 4)
	C("D1 the rule on top of the crate giant every win gets (M7R2-I): win 1 first; win 2 star; win 5 star (3 -> 4); win 6 boost; owned but sold: star (no 'back' kind); four stars already: boost",
		r1 == "first" and r2 == "star" and r5 == "star" and r6 == "boost" and rb == "star" and r4full == "boost", ("%s %s %s %s %s %s"):format(r1, r2, r5, r6, rb, r4full))
	local Income = require(SSS.Systems.Income) :: any
	local b0 = Income.baseOf("sp_giant", 3, 0)
	local ok = true
	local got = {}
	for n = 1, 4 do
		local b = Income.baseOf("sp_giant", 3, n)
		table.insert(got, tostring(b))
		if not near(b, b0 * (1 + 0.25 * n), 1e-6) then ok = false end
	end
	C("D2 Income: the giant earns like the Epic of B (zone 3: z3_t4) x1; each star +25% of its own income; x2 at four stars",
		near(b0, Config.Zones.INCOME.z3_t4) and ok and near(Income.baseOf("sp_giant", 3, 4), 2 * b0), table.concat(got, ","))
	C("D3 Champ Roo unchanged at stars 0 (M6: the Epic of B x DAY7.INCOME_MULT); a plain creature ignores stars",
		near(Income.baseOf("sp_champ", 5, 0), Config.Zones.INCOME.z5_t4) and near(Income.baseOf("sp_champ", 5), Config.Zones.INCOME.z5_t4) and near(Income.baseOf("z2_t3", 5, 4), Config.Zones.INCOME.z2_t3))
	local p = { specials = { sp_giant = { got = true, stars = 3 } }, bosses = { { uid = "1-1", creatureId = "sp_giant", level = 2, spot = 1, padCash = 0, padStamp = 0 }, { uid = "1-2", creatureId = "z4_t2", level = 1, spot = 2, padCash = 0, padStamp = 0 } } }
	local rate = Income.rate(p, p.bosses[1], 1)
	C("D4 Income.rate reads the owner's stars (3 stars, B = zone 4, level 2; x EARN_SCALE, REL75-CASH)", near(rate, Config.Zones.INCOME.z4_t4 * 1.75 * Config.Income.EARN_SCALE * Config.Income.LEVEL_MULT(2), 1e-6), rate)
	local Rebirth = require(SSS.Systems.Rebirth) :: any
	local keeps = Rebirth.keeps({ uid = "1-1", creatureId = "sp_giant", level = 3 }, 1)
	local K = Config.Rebirth.KEPT or Rebirth.KEPT
	local keptKeys = type(K) == "table" and (table.find(K, "specials") ~= nil or K.specials ~= nil) and (table.find(K, "events") ~= nil or K.events ~= nil)
	C("D5 rebirth keeps the giant like Champ Roo (Ids.isSpecial) and keeps specials / events", keeps == true and keptKeys == true, tostring(keeps) .. "," .. tostring(keptKeys))
end)

-- E. Net, seams
try("E", function()
	local Fm = Net.FAMILIES
	local seen = Fm.Profile.Seen
	C("E1 Profile.Seen: c2s, rate 1 (Systems/Calendar handles it)", seen ~= nil and seen.dir == "c2s" and seen.rate == 1)
	C("E2 payload growth: Events.State giant / giantNext / titanHour / rushWeekend; Announce M7 keys; Fight.Start z1_giant; Fight.State giant + reasons; Base.State stars",
		Fm.Events.State.payload:find("giantNext", 1, true) ~= nil and Fm.Events.State.payload:find("rushWeekendNext", 1, true) ~= nil
			and Fm.Events.Announce.payload:find("giantLeaving", 1, true) ~= nil and Fm.Fight.Start.payload:find("z1_giant", 1, true) ~= nil
			and Fm.Fight.State.payload:find("wonThisHour", 1, true) ~= nil and Fm.Fight.State.payload:find("first: boolean", 1, true) ~= nil
			and Fm.Base.State.payload:find("stars", 1, true) ~= nil)
	C("E3 Net.FAMILY_COUNT stays 19 (no new family)", Net.FAMILY_COUNT == 19, Net.FAMILY_COUNT)
	local Fight = require(SSS.Systems.Fight) :: any
	local Roam = require(SSS.Systems.Roam) :: any
	local Events = require(SSS.Systems.Events) :: any
	C("E4 seams: Fight.decorate; Roam.spawnGiant / removeGiant / giantLoop; Giant.canFight / powerFor / state / resolveWin; Events.announceKey / sendStateAll / titanRule",
		type(Fight.decorate) == "function" and type(Roam.spawnGiant) == "function" and type(Roam.removeGiant) == "function" and type(Roam.giantLoop) == "function"
			and type(Giant.canFight) == "function" and type(Giant.powerFor) == "function" and type(Giant.state) == "function" and type(Giant.resolveWin) == "function"
			and type(Events.announceKey) == "function" and type(Events.sendStateAll) == "function" and type(Events.titanRule) == "function")
end)

-- F. hooks
try("F", function()
	local H = TestHooks.HOOKS
	local want = { CalendarOffset = "config", GiantForce = "state", SetGiant = "state", SetSpecial = "state", MeterSet = "state", MeterTarget = "config" }
	local bad = {}
	for name, kind in pairs(want) do
		if not H[name] or H[name].kind ~= kind then table.insert(bad, name) end
	end
	C("F1 the six M7 W1 hooks are listed with their kinds (contract 8)", #bad == 0, table.concat(bad, ","))
end)

print(("ContractM7 summary: %d PASS, %d FAIL"):format(passed, failed))
