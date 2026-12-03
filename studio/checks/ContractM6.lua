if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- ContractM6 (M6-CT-1, requirements/m6-contract.md): the M6 contract is in the code. EDIT MODE, after a sync (a synced module is a
-- fresh instance, so a plain require is fresh), holding the studio lock:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ContractM6.lua")
-- Prints "ContractM6: PASS|FAIL <row>" and a summary line. Pure reads, except rows D6/D7, which set the client hooks HFB_HitWeight /
-- HFB_BagChain for one call each and clear them at once. Nothing in the place or any save is changed; no system is started.
--   A. Ids: the special resolves everywhere a creature id is taken (parse, rarity, home zone, portrait key, ownable), is not one of
--      the 37 and not rollable
--   B. never rolled: every roll outcome of every zone (with and without a Rare Rush) is a rollable id, and a 20,000-roll sample too;
--      the spin and the Titan pick zone creatures only; the day-7 card is the special only once Config.Rewards.DAY7.LIVE
--   C. Config: Rewards.DAY7, Feel.HIT_WEIGHT / BAG_HIT / BAG_CHAIN (GD-1's numbers), Feel.INFO_M6, Audio.AREA / KEYS_M6,
--      UiScreens.HUD_COLUMNS = what Ui/Hud uses today, Zones rows for the special
--   D. Shared/Weights: GD-1's weight table (s2.1), the chain amp / layers / pitch (s3.2), one capped beat, and the two hooks
--   E. save v5: the no-op v4 -> v5 step round-trips a stand-in record holding the special (spot and crate), a v5 record is 'newer'
--      to v4 code, a bad id is still refused; the special's upgrade cost and floor income
--   F. skin: every M6 key in both skins (Names, Tokens, Models, Icons, Sounds m6) with the same shape; the special's stand-in row
--   G. test hooks: the four M6 hooks are listed (the team/test-hooks.md half is the repo scan in verification/m6-ct1-contract.md)
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local SP = game:GetService("StarterPlayer")

local passed, failed = 0, 0
local function C(label, ok, detail)
	if ok then passed += 1 else failed += 1 end
	print(("ContractM6: %s %s%s"):format(ok and "PASS" or "FAIL", label, (not ok and detail ~= nil) and (" (" .. tostring(detail) .. ")") or ""))
end
local function try(label, fn)
	local ok, err = pcall(fn)
	if not ok then C(label .. " (errored)", false, err) end
end
local function near(a, b, e) return typeof(a) == "number" and math.abs(a - b) <= (e or 1e-9) end
local function keysOf(t)
	local o = {}
	for k in pairs(t) do table.insert(o, tostring(k)) end
	table.sort(o)
	return table.concat(o, ",")
end

local Config = require(RS.Shared.Config)
local Ids = require(RS.Shared.Ids)
local TestHooks = require(RS.Shared.TestHooks)
local SPECIAL = Ids.SPECIAL

-- A. Ids
try("A", function()
	local z, t = Ids.parseCreature(SPECIAL)
	C("A1 Ids.SPECIAL = 'sp_champ'; parseCreature -> zone 1, tier SPECIAL_TIER 4 (every zone/tier table has a row)", SPECIAL == "sp_champ" and z == 1 and t == 4 and Ids.SPECIAL_TIER == 4, tostring(z) .. "," .. tostring(t))
	C("A2 rarityOf = 'special' (Ids.RARITY_SPECIAL), never 'epic'; homeZone 1; isSpecial; z1_t4 is still epic", Ids.rarityOf(SPECIAL) == "special" and Ids.RARITY_SPECIAL == "special"
		and Ids.homeZone(SPECIAL) == 1 and Ids.isSpecial(SPECIAL) and not Ids.isSpecial("z1_t4") and Ids.rarityOf("z1_t4") == "epic" and Ids.rarityOf("z1_t0") == "starter")
	C("A3 not one of the 37 (CREATURES unchanged, z1_t0 last) and not ROLLABLE; ALL_CREATURES = the 37 + SPECIALS; isOwnable", #Ids.CREATURES == 37 and Ids.CREATURES[37] == "z1_t0"
		and table.find(Ids.CREATURES, SPECIAL) == nil and not Ids.isRollable(SPECIAL) and #Ids.ALL_CREATURES == 37 + #Ids.SPECIALS and Ids.ALL_CREATURES[38] == SPECIAL
		and Ids.isOwnable(SPECIAL) and Ids.isOwnable("z1_t0") and not Ids.isOwnable("sp_fake"))
	C("A4 portraitKey: z1_t1 -> portraitZ1T1, z1_t0 -> portraitZ1T0, special -> portraitSpChamp (not z1_t4's), bad -> nil", Ids.portraitKey("z1_t1") == "portraitZ1T1"
		and Ids.portraitKey("z1_t0") == "portraitZ1T0" and Ids.portraitKey(SPECIAL) == "portraitSpChamp" and Ids.portraitKey("z9_t9") == nil and Ids.portraitKey(5) == nil)
	C("A5 DAILY_KINDS has 'special'; HIT_WEIGHTS 1..4; MUSIC_AREAS hub, lane; 'sp_fake' and 'sp_champ2' do not parse", table.find(Ids.DAILY_KINDS, "special") ~= nil
		and table.concat(Ids.HIT_WEIGHTS, ",") == "1,2,3,4" and table.concat(Ids.MUSIC_AREAS, ",") == "hub,lane" and Ids.parseCreature("sp_fake") == nil and Ids.parseCreature("sp_champ2") == nil)
	local seen, okA = {}, #Ids.BATCH_A == 10
	for _, id in ipairs(Ids.BATCH_A) do
		local z, t = Ids.parseCreature(id)
		if seen[id] or not Ids.isRollable(id) or (z ~= 1 and z ~= 2) or z == t then okA = false end
		seen[id] = true
	end
	-- M6-G2: batch B's spec (m6-creatures-b.md s0.9, s12) adds Legs, FistL2, FistR2; every GROUPS_M6 name is also in Moves.GROUPS
	local Moves = require(game:GetService("ReplicatedStorage").Shared.Moves)
	local inMoves = {}
	for _, g in ipairs(Moves.GROUPS) do inMoves[g] = true end
	local allIn = true
	for _, g in ipairs(Ids.GROUPS_M6) do if not inMoves[g] then allIn = false end end
	C("A6 Ids.BATCH_A: 10 distinct rollable ids of zones 1 and 2, none of the built six (z1_t1, z2_t2); GROUPS_M6 LegL, LegR, WingL, WingR, Legs, FistL2, FistR2 (all in Moves.GROUPS); Ids.GROUPS still the five",
		okA and allIn and table.concat(Ids.GROUPS_M6, ",") == "LegL,LegR,WingL,WingR,Legs,FistL2,FistR2" and table.concat(Ids.GROUPS, ",") == "Body,Head,FistL,FistR,Sig")
end)

-- B. never rolled
local Rewards
try("B", function()
	local Zones = require(SSS.Systems.Zones)
	-- REL75 regression (2026-12-03): ZONE7 is Live, so a roll may give zone 7's ten (Z7.ZONE_MIX visitors, M75-ZONES); the rollable set is
	-- Ids.rollable(Config.Zones.count()) (the 36, + zone 7's ten with ZONE7 on), every live zone is walked, never the special
	local ROLL = Ids.rollable(Config.Zones.count())
	local function rollableNow(id) return table.find(ROLL, id) ~= nil end
	local NZ = Config.Zones.count()
	local bad = {}
	for zone = 1, NZ do
		for _, rush in ipairs({ false, true }) do
			for id, pct in pairs(Zones.expected(zone, rush)) do
				if pct > 0 and (id == SPECIAL or not rollableNow(id)) then table.insert(bad, ("z%d %s %s"):format(zone, tostring(rush), id)) end
			end
		end
	end
	C(("B1 every roll outcome of zones 1..%d (rush and not) is in Ids.rollable(count) (%d ids: the 36%s), never the special"):format(NZ, #ROLL, NZ >= 7 and " + zone 7's ten" or ""), #bad == 0, table.concat(bad, "; "))
	local rng = Random.new(6061)
	local hits, n = 0, 0
	for zone = 1, 6 do
		for _ = 1, 1667 do
			local id = Zones.rollCreature(zone, rng:NextNumber(), rng:NextNumber(), rng:NextNumber() < 0.5)
			n += 1
			if id == SPECIAL or not rollableNow(id) then hits += 1 end
		end
	end
	C("B2 a 10,002-roll sample (seed 6061, zones 1..6, half in a rush): no special, nothing outside Ids.rollable(count)", hits == 0, hits .. " of " .. n)
	local titanOk = true
	for tier in pairs(Config.Events.TITAN.TIER_ODDS) do
		if Ids.creature(1, tier) == SPECIAL then titanOk = false end
	end
	C("B3 the spin and the Titan pick a zone creature by Ids.creature(zone, tier): never 'sp_*' (spin tiers 1..6, Titan TIER_ODDS tiers)", titanOk and Ids.creature(1, 4) == "z1_t4")
	Rewards = require(SSS.Systems.Rewards)
	local cards = Rewards.cards({}, 0, 3)
	local d7 = Config.Rewards.DAY7
	local live = d7.LIVE == true
	C("B4 day-7 card: the M5 Epic of the best zone while DAY7.LIVE is false; the special (kind 'special') once D7-1 sets it",
		(not live and cards[7].kind == "boss" and cards[7].creatureId == "z3_t4") or (live and cards[7].kind == "special" and cards[7].creatureId == SPECIAL),
		("LIVE=%s kind=%s id=%s"):format(tostring(live), tostring(cards[7].kind), tostring(cards[7].creatureId)))
	for i = 1, 6 do
		if cards[i].creatureId == SPECIAL then C("B5 days 1..6 never give the special", false, i) return end
	end
	C("B5 days 1..6 never give the special", true)
end)

-- C. Config
try("C", function()
	local D = Config.Rewards.DAY7
	C("C1 Rewards.DAY7 = GD-1 s5 (income tier 4 x 1.0 of B, kept on rebirth, 9 studs, jab 12 s / 0.12 s x3 / -14 dB / 40 studs, cheer 10 s / 1.5 / 0.35 / 24, aura 8 / 45 / 0.25)",
		D.INCOME_TIER == 4 and D.INCOME_MULT == 1 and D.KEEP_ON_REBIRTH == true and D.HEIGHT == 9 and D.JAB_EVERY_S == 12 and near(D.JAB_S, 0.12) and D.JAB_COUNT == 3
		and D.JAB_SOUND_DB == -14 and D.JAB_HEAR_STUDS == 40 and D.CHEER_GAP_S == 10 and near(D.CHEER_JUMP, 1.5) and near(D.CHEER_S, 0.35) and D.CHEER_CONFETTI == 24
		and D.AURA_CUBES == 8 and D.AURA_STEP_DEG == 45 and near(D.AURA_STEP_S, 0.25))
	C("C2 DAY7.CREATURE = Ids.SPECIAL; DAY7.ROW = { special, 30 min, $5,000 }; LIVE a boolean", D.CREATURE == SPECIAL and D.ROW.kind == "special" and D.ROW.minutes == 30 and D.ROW.min == 5000 and type(D.LIVE) == "boolean")
	local HW = Config.Feel.HIT_WEIGHT
	local rowsOk = true
	local want = { trauma = { 0.55, 0.68, 0.82, 0.95 }, hitStop = { 0, 0.04, 0.07, 0.10 }, dir = { 0.35, 0.42, 0.50, 0.58 }, slide = { 0, 0.5, 1.0, 1.5 }, dip = { 0, 0, 0.3, 0.5 },
		dust = { 0, 4, 8, 12 }, cubes = { 0, 0, 4, 10 }, layers = { 1, 2, 3, 4 }, db = { -6, -4, -2, 0 } }
	for k, vals in pairs(want) do
		for w = 1, 4 do if not near(HW.ROWS[w][k], vals[w]) then rowsOk = false; warn(("ContractM6: HIT_WEIGHT.ROWS[%d].%s = %s"):format(w, k, tostring(HW.ROWS[w][k]))) end end
	end
	C("C3 Feel.HIT_WEIGHT rows 1..4 = GD-1 s2.2 (trauma, hit stop, dir, slide, dip, dust, cubes, layers, dB); edge alpha 0.50..0.68; ducks on 3 and 4 only",
		rowsOk and near(HW.ROWS[1].edge.alpha, 0.5) and near(HW.ROWS[4].edge.alpha, 0.68) and HW.ROWS[1].duck == nil and HW.ROWS[2].duck == nil and HW.ROWS[3].duck.db == -3 and HW.ROWS[4].duck.db == -5
		and near(HW.ROWS[4].punch.pitch, 2.2) and near(HW.ROWS[4].desat, -0.7))
	C("C4 HIT_WEIGHT rule: avatar 5, size steps 1.2 / 2.0, mythic +1, Titan +1, H 4/5/6.5/8/11/14, starter 4, special 9 = DAY7.HEIGHT; watch 40 / x0.25; heart -12 dB",
		HW.AVATAR_H == 5 and HW.SIZE_STEPS[1] == 1.2 and HW.SIZE_STEPS[2] == 2.0 and HW.RARE_STEP.mythic == 1 and HW.TITAN_STEP == 1 and table.concat(HW.TIER_H, ",") == "4,5,6.5,8,11,14"
		and HW.STARTER_H == 4 and HW.SPECIAL_H == D.HEIGHT and HW.WATCH_STUDS == 40 and near(HW.WATCH_TRAUMA_MULT, 0.25) and HW.HEART_SOUND_DB == -12)
	-- the phone-safe caps the table must stay under (GD-1 s2.2 last column)
	local S = Config.Feel.SHAKE
	local capOk = true
	for w = 1, 4 do
		local r = HW.ROWS[w]
		if r.trauma > S.MAX_TRAUMA or r.dir > S.MAX_DIR or r.dust + r.cubes > 24 then capOk = false end
	end
	C("C5 every weight row stays under the existing caps (trauma <= MAX_TRAUMA, dir <= MAX_DIR, dust + cubes <= 24)", capOk)
	local BH, BC = Config.Feel.BAG_HIT, Config.Feel.BAG_CHAIN
	C("C6 Feel.BAG_HIT / BAG_CHAIN = GD-1 s3 (beats 0.5/0.75/1; perfect 0.70/0.16/11; caps 0.85/0.28/8/0.20; swing 1.1 s / 0.6 s / 18; window 2.0, decay 0.5, step 0.15 cap 6, auto 1.30, pitch 2% to 10%)",
		table.concat(BH.BEAT_MULT, ",") == "0.5,0.75,1" and near(BH.GRADE.perfect.flash, 0.7) and near(BH.GRADE.perfect.shake, 0.16) and BH.GRADE.perfect.swing == 11 and BH.GRADE.tap.swing == 4
		and near(BH.CAPS.flash, 0.85) and near(BH.CAPS.shake, 0.28) and BH.CAPS.dustPerBeat == 8 and near(BH.CAPS.trauma, 0.2) and near(BH.SWING.PERIOD_S, 1.1) and near(BH.SWING.HALF_S, 0.6)
		and BH.SWING.MAX_DEG == 18 and near(BC.WINDOW_S, 2) and near(BC.DECAY_STEP_S, 0.5) and near(BC.STEP, 0.15) and BC.CAP == 6 and near(BC.AUTO_CAP_AMP, 1.3)
		and near(BC.SOUND_PITCH_STEP, 0.02) and near(BC.SOUND_PITCH_MAX, 0.1) and BH.OTHERS_STUDS == 60 and BH.OTHERS_SOUND_STUDS == 40)
	local I = Config.Feel.INFO_M6
	C("C7 Feel.INFO_M6: playerHit and bossImpact carry weight, tier, rarity, sizeRatio, titan; bagHit carries chain, amp, grade, beat, auto, own",
		table.concat(I.playerHit, ",") == "weight,tier,rarity,sizeRatio,titan" and table.concat(I.bossImpact, ",") == "weight,tier,rarity,sizeRatio,titan" and table.concat(I.bagHit, ",") == "chain,amp,grade,beat,auto,own")
	local A = Config.Audio.AREA
	C("C8 Audio.AREA: hub zone 0 = music_lobby, lane = music_lane, crossfade 2 = MUSIC_CROSSFADE_S, no hub bed, wind lane_wind replaces bed_z1/z2/z4, run 6 studs/s, fade 0.6 in / 1.0 out, decided each 0.25 s",
		A.HUB_ZONE == 0 and A.MUSIC.hub == "music_lobby" and A.MUSIC.lane == "music_lane" and A.CROSSFADE_S == Config.Audio.MUSIC_CROSSFADE_S and A.HUB_BED == false and A.WIND.key == "lane_wind"
		and table.concat(A.WIND.REPLACES, ",") == "bed_z1,bed_z2,bed_z4" and A.WIND.RUN_SPEED == 6 and near(A.WIND.FADE_IN_S, 0.6) and near(A.WIND.FADE_OUT_S, 1.0) and near(A.WIND.DECIDE_S, 0.25)
		and A.FALLBACK.music_lobby == "music" and A.FALLBACK.lane_wind.key == "bed_z1")
	local K6, K4, K5 = Config.Audio.KEYS_M6, Config.Audio.KEYS, Config.Audio.KEYS_M5
	local clash, rowBad = {}, {}
	for k, r in pairs(K6) do
		if K4[k] or K5[k] then table.insert(clash, k) end
		if type(r.len) ~= "number" or type(r.max) ~= "number" or not Config.Audio.VARY[r.vary] or type(r.prio) ~= "number" then table.insert(rowBad, k) end
	end
	C("C9 Audio.KEYS_M6: music_lobby, music_lane, lane_wind, hit_weight1..4, bag_hit_chain, special_reveal; full rows; no name shared with KEYS / KEYS_M5; TIER_A_M6 keys exist",
		keysOf(K6) == "bag_hit_chain,hit_weight1,hit_weight2,hit_weight3,hit_weight4,lane_wind,music_lane,music_lobby,special_reveal" and #clash == 0 and #rowBad == 0
		and (function() for _, k in ipairs(Config.Audio.TIER_A_M6) do if not K6[k] then return false end end return true end)(), "clash " .. table.concat(clash, ",") .. " bad " .. table.concat(rowBad, ","))
	-- HUD_COLUMNS = Ui/Hud's file locals today (UI-0 built them; UI-1 points Hud at the Config table)
	local H = Config.UiScreens.HUD_COLUMNS
	local src = SP.StarterPlayerScripts.Ui.Hud.Source
	local sideSrc = src:match("local SIDE = (%b{})") or ""
	local orderSrc = src:match("local RIGHT_ORDER = (%b{})") or ""
	local readsConfig = src:find("HUD_COLUMNS", 1, true) ~= nil
	local sideOk, n = true, 0
	if readsConfig then
		sideOk = true -- UI-1 moved Hud onto the table: nothing left to compare
	else
		for k, v in sideSrc:gmatch('(%w+) = "(%u)"') do n += 1; if H.SIDE[k] ~= v then sideOk = false end end
		local nH = 0
		for _ in pairs(H.SIDE) do nH += 1 end
		sideOk = sideOk and n == nH and n > 0
		local nO = 0
		for k, v in orderSrc:gmatch("(%w+) = (%d+)") do nO += 1; if H.RIGHT_ORDER[k] ~= tonumber(v) then sideOk = false end end
		sideOk = sideOk and nO == 3
		for key, cfg in pairs({ COL_PAD = H.COL_PAD, RIGHT_PAD = H.RIGHT_PAD, LEFT_THUMB_KEEP = H.LEFT_THUMB_KEEP }) do
			if tonumber(src:match("local " .. key .. " = ([%d%.]+)")) ~= cfg then sideOk = false end
		end
	end
	C("C10 UiScreens.HUD_COLUMNS = what Ui/Hud uses (SIDE, RIGHT_ORDER, COL_PAD 2, RIGHT_PAD 16, LEFT_THUMB_KEEP 0.5), or Hud reads the table itself", sideOk,
		("readsConfig=%s side=%s order=%s"):format(tostring(readsConfig), sideSrc:sub(1, 80), orderSrc))
	C("C11 Zones: the special's POWER and INCOME rows = the zone-1 Epic's (100, $8/s: the B = 1 floor)", Config.Zones.POWER[SPECIAL] == Config.Zones.POWER.z1_t4 and Config.Zones.INCOME[SPECIAL] == Config.Zones.INCOME.z1_t4 and Config.Zones.INCOME[SPECIAL] == 8)
end)

-- D. Shared/Weights
try("D", function()
	local W = require(RS.Shared.Weights)
	workspace:SetAttribute("HFB_HitWeight", nil)
	workspace:SetAttribute("HFB_BagChain", nil)
	local cases = { { "z1_t0", nil, 1, 0.8 }, { "z1_t1", nil, 1, 0.8 }, { "z1_t2", nil, 1, 1.0 }, { "z1_t3", nil, 2, 1.3 }, { "z1_t4", nil, 2, 1.6 }, { "z1_t5", nil, 3, 2.2 },
		{ "z1_t6", nil, 4, 2.8 }, { "z6_t5", nil, 3, 2.2 }, { "z4_t4", "titan", 4, 2.08 }, { "z5_t5", "titan", 4, 2.86 }, { "z6_t6", "titan", 4, 3.64 }, { SPECIAL, nil, 2, 1.8 } }
	local bad = {}
	for _, c in ipairs(cases) do
		local h = W.hit(c[1], c[2])
		if not h or h.weight ~= c[3] or not near(h.sizeRatio, c[4], 1e-6) or h.titan ~= (c[2] == "titan") then
			table.insert(bad, ("%s %s -> %s / %s"):format(c[1], tostring(c[2]), h and tostring(h.weight) or "nil", h and ("%.2f"):format(h.sizeRatio) or "-"))
		end
	end
	C("D1 Weights.hit = GD-1 s2.1 table (Starter/Common/Uncommon 1, Rare/Epic 2, Legendary 3, Mythic 4, every Titan 4, the special 2), sizeRatio = H / 5", #bad == 0, table.concat(bad, "; "))
	local hs = W.hit(SPECIAL)
	C("D2 Weights.hit info fields: tier, rarity ('special' for the special, 'mythic' for z1_t6), titan; nil for a bad id", hs and hs.tier == 4 and hs.rarity == "special" and W.hit("z1_t6").rarity == "mythic"
		and W.hit("nope") == nil and W.hit(nil) == nil and W.row(9) == Config.Feel.HIT_WEIGHT.ROWS[4] and W.row(0) == Config.Feel.HIT_WEIGHT.ROWS[1])
	local amps = {}
	for chain = 0, 8 do table.insert(amps, ("%.2f"):format(W.bagAmp(chain))) end
	C("D3 Weights.bagAmp chains 0..8 = 1, 1, 1.15, 1.30, 1.45, 1.60, 1.75, 1.75, 1.75; Auto Punch capped at 1.30", table.concat(amps, ",") == "1.00,1.00,1.15,1.30,1.45,1.60,1.75,1.75,1.75"
		and near(W.bagAmp(6, true), 1.3) and near(W.bagAmp(2, true), 1.15), table.concat(amps, ","))
	C("D4 bag_hit_chain layers: chain 0 -> 0, 1-2 -> 1, 3-4 -> 2, 5+ -> 3; pitch 1, +2% a step, at most +10%", W.bagLayers(0) == 0 and W.bagLayers(1) == 1 and W.bagLayers(2) == 1 and W.bagLayers(3) == 2
		and W.bagLayers(4) == 2 and W.bagLayers(5) == 3 and W.bagLayers(40) == 3 and near(W.bagPitch(1), 1) and near(W.bagPitch(3), 1.04) and near(W.bagPitch(6), 1.10) and near(W.bagPitch(20), 1.10))
	local p6, t6, p1 = W.bagBeat("perfect", 3, 6), W.bagBeat("tap", 3, 6), W.bagBeat("perfect", 1, 1)
	C("D5 Weights.bagBeat = GD-1 s3.2 arithmetic (perfect chain 6: flash 0.85 cap, shake 0.28 cap, swing 19.25, trauma 0.20 cap; tap chain 6: flash 0.6125, swing 7; perfect beat 1: x0.5, no cubes)",
		p6 and near(p6.flash, 0.85) and near(p6.shake, 0.28) and near(p6.swing, 19.25, 1e-6) and near(p6.trauma, 0.2) and p6.cubes == 4 and t6 and near(t6.flash, 0.6125, 1e-6) and near(t6.swing, 7, 1e-6)
		and p1 and near(p1.flash, 0.35) and p1.cubes == 0 and p1.trauma == 0 and W.bagBeat("huge", 3, 1) == nil)
	workspace:SetAttribute("HFB_HitWeight", 4)
	local forced = W.hit("z1_t1")
	workspace:SetAttribute("HFB_HitWeight", nil)
	C("D6 HFB_HitWeight 4 forces weight 4 on a Common (cleared after)", forced and forced.weight == 4 and W.hit("z1_t1").weight == 1 and workspace:GetAttribute("HFB_HitWeight") == nil)
	workspace:SetAttribute("HFB_BagChain", 6)
	local fc = W.forcedChain()
	workspace:SetAttribute("HFB_BagChain", nil)
	C("D7 HFB_BagChain 6 -> Weights.forcedChain() 6; unset -> nil (cleared after)", fc == 6 and W.forcedChain() == nil)
end)

-- E. save v5
try("E", function()
	local Schema = require(SSS.Data.Schema)
	local Migrations = require(SSS.Data.Migrations)
	-- M7-R0 (save v6): E1, E2, E3 and E6 are version-relative now (they pinned 5 for M6); E2 runs the steps to 5 only, so it
	-- still proves the v4 -> v5 step is a no-op. The v5 -> v6 rows are checks/SaveV6.lua.
	C("E1 Schema v5 or later (DEFAULTS.version = VERSION) with a step from every older version; steps[4] exists", Schema.VERSION >= 5 and Schema.DEFAULTS.version == Schema.VERSION and type(Migrations.steps[4]) == "function"
		and (function() for v = 1, Schema.VERSION - 1 do if type(Migrations.steps[v]) ~= "function" then return false end end return true end)())
	-- a stand-in v4 record (never a real save): the special on spot 2 and in the crate, an ordinary boss beside it
	local v4 = Schema.fresh()
	v4.version = 4
	v4.cash = 1234
	v4.bosses = {
		{ uid = "t-1", creatureId = "z2_t3", level = 3, spot = 1, padCash = 5, padStamp = 10 },
		{ uid = "t-2", creatureId = SPECIAL, level = 2, spot = 2, padCash = 7, padStamp = 11 },
	}
	v4.crate = { { uid = "t-3", creatureId = SPECIAL, level = 1 } }
	local before = Schema.copy(v4)
	local okRun, m = pcall(Migrations.run, Schema.copy(v4), 5)
	local okV, why = false, "migration errored"
	if okRun then okV, why = Schema.validate(m) end -- (a v5-shaped record: the v6 keys are nil, which validate allows)
	local same = okRun and (function()
		local a, b = Schema.copy(m), Schema.copy(before)
		a.version, b.version = nil, nil
		return Schema.equal(a, b)
	end)()
	C("E2 v4 -> v5 on a stand-in record holding the special (spot and crate): valid, version 5, every other value unchanged (the no-op step)", okRun and okV and m.version == 5 and same, why)
	local fresh = Schema.fresh()
	fresh.crate = { { uid = "f-1", creatureId = SPECIAL, level = 1 } }
	fresh.bosses = { { uid = "f-2", creatureId = SPECIAL, level = 5, spot = 1, padCash = 0, padStamp = 0 } }
	local okF = Schema.validate(fresh)
	local rt = Migrations.run(Schema.copy(fresh), Schema.VERSION)
	C("E3 a fresh current-version record with the special validates, and running the steps on it is the identity", okF and fresh.version == Schema.VERSION and Schema.equal(rt, fresh))
	local okNewer = pcall(Migrations.run, Schema.copy(fresh), 4)
	C("E4 v4 code given a v5 record refuses it as newer (Migrations.run errors; Session answers 'newer', never writes)", not okNewer)
	local badRec = Schema.fresh()
	badRec.crate = { { uid = "b-1", creatureId = "sp_fake", level = 1 } }
	C("E5 an unknown id is still refused (crate 'sp_fake' -> invalid)", not Schema.validate(badRec))
	local v3 = Schema.fresh()
	for _, k in ipairs({ "daily", "boosts", "groupRewarded", "referredBy", "referralWelcomed", "referralDone", "invites", "tutorialStep", "tutorialDone", "welcomePadCash", "zonesSeen" }) do v3[k] = nil end
	v3.version, v3.zonesBeaten = 3, { 1 }
	local m3 = Migrations.run(v3, Schema.VERSION)
	C("E6 v3 -> v4 -> v5 (-> v6) through the real steps: valid at the current version", Schema.validate(m3) and m3.version == Schema.VERSION)
	local Up = require(SSS.Systems.Upgrades)
	local Income = require(SSS.Systems.Income)
	C("E7 the special upgrades and earns from its rows: level-1 upgrade $240 (30 x $8, GD-1 s1.2 at B = 1, unscaled), perSecond $8 x EARN_SCALE at level 1 (REL75-CASH)", Up.cost(SPECIAL, 1) == 240 and near(Income.perSecond(SPECIAL, 1), 8 * Config.Income.EARN_SCALE, 1e-9),
		tostring(Up.cost(SPECIAL, 1)) .. " / " .. tostring(Income.perSecond(SPECIAL, 1)))
end)

-- F. skin
try("F", function()
	local bad = {}
	local shapes = {}
	for _, skinId in ipairs({ "brickbrawl", "stub" }) do
		local S = RS.Skins[skinId]
		local N, Tk, Mo, Ic, So = require(S.Names), require(S.Tokens), require(S.Models), require(S.Icons), require(S.Sounds)
		if type(N.creatures[SPECIAL]) ~= "string" then table.insert(bad, skinId .. " Names.creatures.sp_champ") end
		if type(N.rarity.special) ~= "string" then table.insert(bad, skinId .. " Names.rarity.special") end
		local m6 = N.m6
		if type(m6) ~= "table" or type(m6.special) ~= "table" or type(m6.special[SPECIAL]) ~= "table" or type(m6.special[SPECIAL].joey) ~= "string" then table.insert(bad, skinId .. " Names.m6.special") end
		for _, k in ipairs({ "daysLeft", "tomorrow", "crate", "grows" }) do
			if type(m6) ~= "table" or type(m6.day7) ~= "table" or type(m6.day7[k]) ~= "string" then table.insert(bad, skinId .. " Names.m6.day7." .. k) end
		end
		if typeof(Tk.colors.rarity.special) ~= "Color3" then table.insert(bad, skinId .. " Tokens.colors.rarity.special") end
		local row = Mo.creatures[SPECIAL]
		if type(row) ~= "table" or row.heightStuds ~= 9 or type(row.groups) ~= "table" or type(row.bodyType) ~= "number" or type(row.standIn) ~= "boolean"
			or (row.standIn and (type(row.baseId) ~= "string" or type(Mo.creatures[row.baseId]) ~= "table" or Mo.creatures[row.baseId].standIn == true or not near(row.scale, 9 / Mo.creatures[row.baseId].heightStuds, 1e-9))) then
			table.insert(bad, skinId .. " Models.creatures.sp_champ")
		end
		if typeof(Ic[Ids.portraitKey(SPECIAL)]) ~= "number" then table.insert(bad, skinId .. " Icons." .. tostring(Ids.portraitKey(SPECIAL))) end
		local s6 = So.m6
		if type(s6) ~= "table" then
			table.insert(bad, skinId .. " Sounds.m6")
		else
			if keysOf(s6) ~= keysOf(Config.Audio.KEYS_M6) then table.insert(bad, skinId .. " Sounds.m6 keys " .. keysOf(s6)) end
			local sh = {}
			for k, r in pairs(s6) do
				if type(r.ids) ~= "table" or #r.ids < 1 or type(r.volume) ~= "number" or not table.find(Config.Audio.GROUPS, r.group) or (r.space ~= "2D" and r.space ~= "3D") then table.insert(bad, skinId .. " Sounds.m6." .. k) end
				sh[k] = #r.ids .. (r.layerVolumes and ("/" .. #r.layerVolumes) or "") .. (r.store and "s" or "")
			end
			shapes[skinId] = sh
		end
	end
	C("F1 both skins: creatures.sp_champ, rarity.special, Names.m6 (joey, day7 x4), Tokens rarity.special, Models sp_champ (9 studs, a stand-in of a modelled boss or its own), Icons portraitSpChamp, Sounds.m6 = KEYS_M6",
		#bad == 0, table.concat(bad, "; "))
	local diff = {}
	if shapes.brickbrawl and shapes.stub then
		for k, v in pairs(shapes.brickbrawl) do if shapes.stub[k] ~= v then table.insert(diff, k .. " " .. v .. " vs " .. tostring(shapes.stub[k])) end end
	end
	C("F2 Sounds.m6 rows have the same take counts, layer volumes and store flags in brickbrawl and stub", shapes.brickbrawl ~= nil and #diff == 0, table.concat(diff, "; "))
	local B = require(RS.Skins.brickbrawl.Sounds).m6
	local zeroIds = {}
	for k, r in pairs(B) do
		for _, id in ipairs(r.ids) do if id == 0 and k ~= "special_reveal" then table.insert(zeroIds, k) end end
	end
	C("F3 brickbrawl m6: every key but special_reveal is wired (16 uploads + 2 store tracks); hit_weight x3 takes, bag_hit_chain 3 layers; the two music rows are store = true",
		#zeroIds == 0 and #B.hit_weight1.ids == 3 and #B.hit_weight4.ids == 3 and #B.bag_hit_chain.ids == 3 and #B.bag_hit_chain.layerVolumes == 3 and B.music_lobby.store == true and B.music_lane.store == true
		and B.music_lobby.ids[1] == 9046515443 and B.music_lane.ids[1] == 9046513297, table.concat(zeroIds, ","))
	local BN = require(RS.Skins.brickbrawl.Names)
	C("F4 brickbrawl: the special is 'Champ Roo' (TEAM CALL M6-GD1-1), chip word 'Special'", BN.creatures[SPECIAL] == "Champ Roo" and BN.rarity.special == "Special")
end)

-- G. test hooks
try("G", function()
	local miss = {}
	for _, h in ipairs({ "MusicArea", "HitWeight", "BagChain", "Day7Show" }) do
		local d = TestHooks.HOOKS[h]
		if not d or d.kind ~= "client" then table.insert(miss, h) end
	end
	C("G1 the four M6 hooks are in TestHooks.HOOKS, all client hooks", #miss == 0, table.concat(miss, ","))
	C("G2 types: MusicArea string, HitWeight number, BagChain number, Day7Show string", TestHooks.HOOKS.MusicArea.type == "string" and TestHooks.HOOKS.HitWeight.type == "number"
		and TestHooks.HOOKS.BagChain.type == "number" and TestHooks.HOOKS.Day7Show.type == "string")
end)

print(("ContractM6: SUMMARY %d PASS, %d FAIL"):format(passed, failed))
