if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M4-05 sound wiring check (scripter-sound). Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/AudioM4.lua")
-- Nothing is ever played: Controllers/Audio runs in its dry mode (Audio._setup{ dry = true }), where every request goes through the real
-- voice, group-cap, variation and ducking logic and is COUNTED. Nobody can hear the game, so what is proven here is counts:
--   1. both skins carry the same 83 keys, each key has its Config.Audio row, groups, 3D rolloff, tier A and the file count
--   2. id 0 (today's state): every key resolves to silence, no Sound or Part is made, no warning, every hooked event still asks once
--   3. fake-wired (a real uploaded id in every slot, never played): every key plays; every hooked event plays exactly the keys it should,
--      once; each Feel row has a decision; fall-backs; distance cull; ducking; settings volumes; zone beds
--   4. a burst of 200 events of one key and of many keys: voice limits hold, a higher priority takes over a voice, no Instance growth
-- Removes every Instance it made (the SoundGroups, workspace.HFB_Audio, a fake boss).
local RS = game:GetService("ReplicatedStorage")
local LogService = game:GetService("LogService")
local SoundService = game:GetService("SoundService")
local SP = game:GetService("StarterPlayer").StarterPlayerScripts
local Config = require(RS.Shared.Config)
local Skin = require(RS.Shared.Skin)
local TestHooks = require(RS.Shared.TestHooks)
local Audio = require(SP.Controllers.Audio)
local Kit = require(SP.Ui.Kit)
local CFG = Config.Audio

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then passed += 1 else failed += 1 end
	print(("AudioM4: %s %s%s"):format(ok and "PASS" or "FAIL", what, detail and (" [" .. tostring(detail) .. "]") or ""))
end
local function sum(t) local n = 0 for _, v in pairs(t) do n += v end return n end
local function delta(before, after)
	local d = {}
	for k, v in pairs(after) do
		local x = v - (before[k] or 0)
		if x ~= 0 then d[k] = x end
	end
	return d
end
local function same(a, b)
	for k, v in pairs(a) do if b[k] ~= v then return false end end
	for k, v in pairs(b) do if a[k] ~= v then return false end end
	return true
end
local function show(t)
	local keys = {}
	for k in pairs(t) do table.insert(keys, k) end
	table.sort(keys)
	local out = {}
	for _, k in ipairs(keys) do table.insert(out, k .. "=" .. t[k]) end
	return "{" .. table.concat(out, ",") .. "}"
end

local warnings, errors = {}, {}
local conn = LogService.MessageOut:Connect(function(m, t)
	if m:find("AudioM4:", 1, true) then return end
	if t == Enum.MessageType.MessageWarning then table.insert(warnings, m) elseif t == Enum.MessageType.MessageError then table.insert(errors, m) end
end)

-- 1. the skins and the config -------------------------------------------------------------------------------------------------
local a, b = Skin.load("brickbrawl"), Skin.load("stub")
local diff = Skin.shapeDiff(a.Sounds, b.Sounds, "brickbrawl.Sounds", "stub.Sounds")
check(#diff == 0, "both skins carry the same Sounds keys (M4 table included)", #diff > 0 and table.concat(diff, "; ") or nil)
check(#Skin.check(a) == 0 and #Skin.check(b) == 0, "Skin.check passes on both skins", table.concat(Skin.check(b), "; "))
local keys, nKeys, files = {}, 0, 0
for k, row in pairs(a.Sounds.m4) do
	nKeys += 1
	table.insert(keys, k)
	files += #row.ids
end
table.sort(keys)
check(nKeys == 83, "83 keys in Skins/brickbrawl Sounds.m4", nKeys)
check(files == 167, "167 take files (the upload list: 166 takes + music B)", files)
local rowsOk, problems = true, {}
for _, k in ipairs(keys) do
	local row, cfg = a.Sounds.m4[k], CFG.KEYS[k]
	local ok = cfg ~= nil and table.find(CFG.GROUPS, row.group) ~= nil and (row.space == "2D" or row.space == "3D") and #row.ids >= 1
	if ok and row.space == "3D" and not cfg.rolloff then ok = false end
	if ok and (cfg.max < 1 or cfg.len <= 0 or not CFG.VARY[cfg.vary]) then ok = false end
	for _, id in ipairs(row.ids) do if type(id) ~= "number" or id < 0 then ok = false end end
	if b.Sounds.m4[k] == nil then ok = false end
	if not ok then rowsOk = false table.insert(problems, k) end
end
check(rowsOk, "every key has its Config.Audio row, a group, ids, 3D rolloff, and exists in the stub", table.concat(problems, ","))
local extra = {}
for k in pairs(CFG.KEYS) do if a.Sounds.m4[k] == nil then table.insert(extra, k) end end
check(#extra == 0, "Config.Audio.KEYS has no key the skin lacks", table.concat(extra, ","))
local TIER_A = { "perfect_sting", "hit_small", "hit_medium", "hit_large", "heart_lost", "fight_start", "fight_lost", "boss_defeat", "pop_lift", "hazard_hit", "upgrade_buy", "cash_collect", "cash_tick", "cash_big", "ui_press", "ui_open", "ui_close", "ui_refuse", "pet_equip", "brick_thump", "carry_step", "titan_arrive", "rush_start", "announce", "voice_z1", "windup_b1", "impact_b1", "bed_hub", "music" } -- REL-AUDIO-1: step_b1 left tier A (no boss walk sound)
check(#CFG.TIER_A == 29 and same((function() local t = {} for _, k in ipairs(CFG.TIER_A) do t[k] = 1 end return t end)(), (function() local t = {} for _, k in ipairs(TIER_A) do t[k] = 1 end return t end)()), "Config.Audio.TIER_A is the upload list's tier A (29 keys: step_b1 retired, REL-AUDIO-1)")
local groupsOk = true
for _, g in ipairs(CFG.GROUPS) do if not (g == "UI" or g == "Gameplay" or g == "Pets" or g == "Events" or g == "Ambience" or g == "Music") then groupsOk = false end end
check(groupsOk and #CFG.GROUPS == 6, "six mix groups: UI, Gameplay, Pets, Events, Ambience, Music")
check(TestHooks.HOOKS.AudioDry ~= nil and TestHooks.HOOKS.AudioShow ~= nil, "test hooks AudioDry and AudioShow are listed")
local feelNames = {}
for name in pairs(Config.Feel.EVENTS) do table.insert(feelNames, name) end
table.sort(feelNames)

-- the expected sounds of every hooked event ---------------------------------------------------------------------------------------
-- fixture: a fake boss near the camera; the camera is where the listener is.
local cam = workspace.CurrentCamera
local camPos = cam and cam.CFrame.Position or Vector3.zero
local root = Instance.new("Folder")
root.Name = "AudioM4Check"
root.Parent = workspace
local function fakeBoss(cid, where, variant)
	local m = Instance.new("Model")
	m.Name = "FakeBoss_" .. cid
	local p = Instance.new("Part")
	p.Name = "Body"
	p.Anchored = true
	p.Size = Vector3.new(2, 2, 2)
	p.Position = where
	p.Parent = m
	m.PrimaryPart = p
	m:SetAttribute("CreatureId", cid)
	if variant then m:SetAttribute("Variant", variant) end
	m.Parent = root
	return m
end
local near = fakeBoss("z1_t1", camPos + Vector3.new(6, 0, 0))
local nearBig = fakeBoss("z1_t4", camPos + Vector3.new(0, 0, 8))
local titan = fakeBoss("z2_t5", camPos + Vector3.new(90, 0, 0), "titan")
local far = fakeBoss("z1_t1", camPos + Vector3.new(500, 0, 0))
local bodyType1 = Skin.creature("z1_t1").bodyType
local bt4 = Skin.creature("z1_t4").bodyType
local MovesM = require(RS.Shared.Moves)
local sigAttack = MovesM.sig("z1_t1") ~= nil and MovesM.sig("z1_t1").attack ~= nil

local T = 1000
local function clock() return T end
local function tick(s) T += (s or 2) end

-- each entry: { label, function() drives the event, expected = { key = n }, wait = real seconds? }
local H = Audio.handlers
local events = {}
-- extra: { skipId0 = true } (the event only asks for a key when it is wired: the M1 stand-in sounds cover it today) or { id0 = {...} } (what is
-- ASKED FOR at id 0, where a fall-back request follows an unwired first request)
local function ev(label, fn, expected, wait, extra) table.insert(events, { label = label, fn = fn, expected = expected, wait = wait, extra = extra or {} }) end
local feelInfo = { boss = near, creatureId = "z3_t2", at = camPos + Vector3.new(0, 0, 5), n = 1 }
local feelExpect = {
	hussThree = {}, hussNear = {}, hussTap = {}, hussOver = {}, bagHit = {}, bagHitBig = {}, bossWindup = {}, zoneEntered = {}, eventAnnounce = {}, titanArrive = {}, lastHeart = {}, -- titanArrive: silent here, titan_arrive plays from Events.Announce (M4 integration)
	bossHit = { voice_z1 = 1 }, bossHitPerfect = { voice_z1 = 1 }, playerHit = { heart_lost = 1 }, hazardHit = { hazard_hit = 1 },
	bossDefeated = { voice_z3 = 1, hit_large = 1, boss_defeat = 1, pop_lift = 1 }, carryPickup = { pop_lift = 1 }, bossPlaced = { brick_thump = 1, cash_tick = 1 },
	incomeCollect = { cash_collect = 1 }, upgradeBought = { upgrade_buy = 1 }, petEquipped = { pet_equip = 1 }, refusal = { ui_refuse = 1 },
	-- M5 G1 (M5-F-4 rows, M5-S-2 decision): silent in Audio.onFeel by design. hit / windupStart are heard as their alias (playerHit,
	-- bossWindup); counter's sound is FightEvents countered (counter_sting); the three screen moments sound through Kit kinds / Rewards.Result
	counter = {}, hit = {}, windupStart = {}, rewardClaimed = {}, rebirthDone = {}, rarityReveal = {},
	-- M6-G1 (FE-1 rows): bossImpact (another boss's blow near you) is silent in onFeel, its sound is the boss's own impact (BossMoves /
	-- BossFx); bossSold plays cash_collect (AU-1, audit A6)
	bossImpact = {}, bossSold = { cash_collect = 1 },
	-- M7 (W2 merge): silent in Audio.onFeel by decision. The meter, UNDERDOG! and ZONE READY are heard through Events.Announce / the Kit kinds
	-- (AudioM7); the carry-stack hop and topple (animator W2 rows) have no sound of their own in M7 (TEAM CALL M7-W2M-6)
	meterBoost = {}, meterFull = {}, meterFullQuiet = {}, meterNear = {}, underdog = {}, zoneReady = {}, stackHop = {}, stackHopTall = {}, stackTopple = {},
}
-- M7: the giant's Feel rows have their own handlers, flag-gated (GIANT) and proven by checks/AudioM7.lua; not driven here
local COVERED_M7 = { giantArrive = true, giantDown = true, giantKeep = true, giantLeave = true, giantRumble = true, giantSlam = true, giantStep = true }
-- M7.5 (M75-MERGE): the Big Stomp's sound is Audio.stompTick (polled from Hazards.stompSnapshot, flag ZONE7) and Rumble Rex's collapse is
-- rex_collapse in bossDefeated, both proven by checks/AudioM75.lua; the animator's Feel rows stompSlam / stompNear / rexCollapse are shake and
-- dust only, silent in onFeel (no double sound)
local COVERED_M75 = { stompSlam = true, stompNear = true, rexCollapse = true }
local missing = {}
for _, name in ipairs(feelNames) do if feelExpect[name] == nil and not COVERED_M7[name] and not COVERED_M75[name] then table.insert(missing, name) end end
check(#missing == 0, "every Config.Feel.EVENTS row has a sound decision in Audio (a name here means a new row nobody wired)", table.concat(missing, ","))
for _, name in ipairs(feelNames) do
	if feelExpect[name] then
		ev("Feel " .. name, function() Audio.onFeel(name, feelInfo) end, feelExpect[name], name == "bossDefeated" and 1.0 or nil)
	end
end
ev("Feel bossHit punch 2 (no grunt)", function() Audio.onFeel("bossHit", { boss = near, n = 2 }) end, {})
ev("Feel hazardHit while carrying z2_t1 (grunt too)", function()
	H.net["Carry.State"]({ state = "carrying", creatureId = "z2_t1" })
	Audio.onFeel("hazardHit", {})
	H.net["Carry.State"]({ state = "none" })
end, { hazard_hit = 1, voice_z2 = 1 })
for key, want in pairs({ titanSoon = "titan_soon", titanHere = "titan_arrive", titanBeaten = "announce", titanMore = "announce", titanLeaving = "titan_leaving", rushStart = "rush_start", rushEnd = "rush_end", titanBeatenGlobal = "announce" }) do
	ev("Events.Announce " .. key, function() H.net["Events.Announce"]({ key = key }) end, { [want] = 1 })
end
ev("Events.Announce titanGone (silent)", function() H.net["Events.Announce"]({ key = "titanGone" }) end, {})
ev("Events.Announce garbage", function() H.net["Events.Announce"]("x") H.net["Events.Announce"]({ key = 5 }) end, {})
ev("Offline.Result ok", function() H.net["Offline.Result"]({ ok = true, amount = 5 }) end, { cash_big = 1, coin_run = 1 })
ev("Offline.Result not ok", function() H.net["Offline.Result"]({ ok = false }) end, {})
ev("Shop.Grant pass", function() H.net["Shop.Grant"]({ key = "pass_2x_cash", ok = true }) end, { cash_big = 1 })
ev("Shop.Grant cash pack", function() H.net["Shop.Grant"]({ key = "product_cash_small", ok = true, amount = 100 }) end, { cash_big = 1, coin_run = 1 })
-- M4-GATE-2: the spin's slowing ticks (ui_press; with the key silent the reveal plays at once) then the reveal after SPIN_REVEAL_DELAY_S;
-- the fake clock does not move inside the call, so the UI voices (2 for ui_press) hold and only two ticks are accepted
ev("Shop.SpinResult ok (ticks, then the reveal)", function() H.net["Shop.SpinResult"]({ ok = true, zone = 1, tier = 4 }) end, { upgrade_buy = 1, ui_press = 2 }, CFG.SPIN_REVEAL_DELAY_S + 0.2, { id0 = { upgrade_buy = 1, ui_press = 1 } })
ev("Carry.State dropped, then it ran out (pop_deflate)", function() H.net["Carry.State"]({ state = "carrying", creatureId = "z1_t1" }) H.net["Carry.State"]({ state = "dropped" }) H.net["Carry.State"]({ state = "none" }) end, { pop_deflate = 1 })
ev("Carry.State dropped, then picked up again (no deflate)", function() H.net["Carry.State"]({ state = "carrying", creatureId = "z1_t1" }) H.net["Carry.State"]({ state = "dropped" }) H.net["Carry.State"]({ state = "carrying", creatureId = "z1_t1" }) H.net["Carry.State"]({ state = "placed" }) end, {})
ev("a carry step and the landing step", function() H.carryStep(false) tick(1) H.carryStep(true) end, { carry_step = 2 })
ev("Base.Crate: the join's state is not an arrival, a new boss knocks, the same count does not", function()
	H.net["Base.Crate"]({ items = {} }) H.net["Base.Crate"]({ items = { { uid = "a" } } }) H.net["Base.Crate"]({ items = { { uid = "a" } } })
end, { crate_knock = 1 })
local PetsCtl = require(SP.Controllers.Pets)
local petPart = Instance.new("Part")
petPart.Name = "AudioM4Pet"
petPart.Anchored = true
petPart.Position = camPos + Vector3.new(3, 0, 0)
petPart.Parent = workspace
Audio._userId = 424242
PetsCtl.seam.records()["audiom4pet"] = { kind = "follow", owner = 424242, body = petPart }
ev("pet idle chirp: one per CHIRP_GAP_S (own pet), the second try is inside the gap", function() H.petChirp() tick(1) H.petChirp() end, { pet_chirp = 1 }, nil, { id0 = { pet_chirp = 2 } })
ev("Shop.SpinResult refused", function() H.net["Shop.SpinResult"]({ ok = false, reason = "tickets" }) end, {})
ev("Fight.State started", function() H.net["Fight.State"]({ state = "started", creatureId = "z2_t3", hearts = 3 }) end, { fight_start = 1, voice_z2 = 1 })
ev("Fight.State loss", function() H.net["Fight.State"]({ state = "loss" }) end, { fight_lost = 1 })
ev("Fight.State run", function() H.net["Fight.State"]({ state = "started", creatureId = "z1_t1", hearts = 3 }) H.net["Fight.State"]({ state = "run" }) end, { fight_start = 1, voice_z1 = 1, fight_lost = 1 })
ev("Fight.State win (the win's sounds come from Feel)", function() H.net["Fight.State"]({ state = "started", creatureId = "z1_t1", hearts = 3 }) H.net["Fight.State"]({ state = "win" }) end, { fight_start = 1, voice_z1 = 1 })
ev("Fight.State refused", function() H.net["Fight.State"]({ state = "refused" }) end, {})
ev("Upgrades.State affordable appears (dot), twice within 10 s (one tick)", function() H.net["Upgrades.State"]({ affordable = true }) H.net["Upgrades.State"]({ affordable = false }) H.net["Upgrades.State"]({ affordable = true }) end, { cash_tick = 1 })
ev("Upgrades.State still affordable", function() H.net["Upgrades.State"]({ affordable = true }) end, {})
ev("Bag.State first (no snap)", function() H.net["Bag.State"]({ tier = 1, strengthLevel = 3 }) end, {})
ev("Bag.State next bag (brick snap)", function() H.net["Bag.State"]({ tier = 2, strengthLevel = 6 }) end, { brick_snap = 1 })
ev("Bag.State same tier", function() H.net["Bag.State"]({ tier = 2, strengthLevel = 7 }) end, {})
ev("Kit press (one frame later)", function() H.kit("press") task.wait() end, { ui_press = 1 })
ev("Kit refuse twice (one per 0.5 s)", function() H.kit("refuse") H.kit("refuse") end, { ui_refuse = 1 })
ev("Kit toggle", function() H.kit("toggle") end, { ui_toggle = 1 })
ev("Kit open", function() H.kit("open") end, { ui_open = 1 })
ev("Kit close", function() H.kit("close") end, { ui_close = 1 })
ev("Kit hover twice (one per 0.06 s)", function() H.kit("hover") H.kit("hover") end, { ui_hover = 1 })
-- REL-AUDIO-1 (the manager, 2026-11-30: "i don't like the walking sound of the bosses. let's just remove it."): a walking boss is silent
ev("BossMoves walk step (z1_t1): no sound (REL-AUDIO-1)", function() Audio.onMove(near, "walk", "step") Audio.onMove(near, "walk", "step") end, {})
ev("BossMoves walk step of a Titan 90 studs away: no sound (REL-AUDIO-1)", function() Audio.onMove(titan, "walk", "step") end, {})
ev("BossMoves walk step 500 studs away (culled)", function() Audio.onMove(far, "walk", "step") end, {})
ev("BossMoves attack windup", function() Audio.onMove(near, "attack", "windup") Audio.onMove(near, "attack", "start") end, { ["windup_b" .. bodyType1] = 1 })
local impactExpect = { ["impact_b" .. bodyType1] = 1 }
if sigAttack then impactExpect.element_z1 = 1 end
ev("BossMoves attack impact (signature layer when it has one)", function() Audio.onMove(near, "attack", "impact") end, impactExpect)
ev("BossMoves attack impact2 (no element layer)", function() Audio.onMove(near, "attack", "impact2") end, { ["impact_b" .. bodyType1] = 1 })
ev("BossMoves lastHeart windup + impact", function() Audio.onMove(near, "lastHeart", "windup") Audio.onMove(near, "lastHeart", "impact") end, (function()
	local t = { ["windup_b" .. bodyType1] = 1, ["impact_b" .. bodyType1] = 1 }
	if MovesM.sig("z1_t1") and MovesM.sig("z1_t1").lastHeart then t.element_z1 = 1 end
	return t
end)())
ev("BossMoves enrageRoar tier 4", function() Audio.onMove(nearBig, "enrageRoar", "start") end, { enrage_roar = 1 })
ev("BossMoves enrageRoar tier 1 (none)", function() Audio.onMove(near, "enrageRoar", "start") end, {})
ev("BossMoves cheer / defeat / beat (silent)", function() Audio.onMove(near, "cheer", "start") Audio.onMove(near, "defeat", "start") Audio.onMove(near, "attack", "beat") end, {})
-- M4-INT-5: the tier is set through Profile.Changed (silent); Bag.State with a higher tier IS the next-bag brick snap
local beatBag = function(tier, level, n, grade) H.net["Profile.Changed"]({ strengthLevel = level }) Audio.onBeat({ burstId = 1, n = n, grade = grade, context = "bag", noContact = false }) end
local W = { skipId0 = true }
ev("Beat on the bag, tier 3, a Good beat", function() beatBag(3, 12, 1, "one") end, { thud_bag3 = 1 }, nil, W)
ev("Beat on the bag, tier 5, big third beat (thump too)", function() beatBag(5, 22, 3, "three") end, { thud_bag5 = 1, brick_thump = 1 }, nil, W)
ev("Beat on the bag, tier 1 (the M1 stand-in thud, no key)", function() beatBag(1, 2, 1, "one") end, {}, nil, W)
ev("Beat that does not touch", function() Audio.onBeat({ burstId = 1, n = 2, grade = "three", context = "bag", noContact = true }) end, {})
ev("Fight beat Good (hit_small)", function() Audio.onBeat({ burstId = 2, n = 1, grade = "one", context = "fight", noContact = false }) end, { hit_small = 1 }, nil, W)
ev("Fight beat of a three (hit_medium)", function() Audio.onBeat({ burstId = 2, n = 1, grade = "three", context = "fight", noContact = false }) end, { hit_medium = 1 }, nil, W)
ev("Fight beat 3 of a three (hit_large + thump)", function() Audio.onBeat({ burstId = 2, n = 3, grade = "three", context = "fight", noContact = false }) end, { hit_large = 1, brick_thump = 1 }, nil, W)

local function runEvents(label, countsOf, id0)
	local bad, ran = {}, 0
	for _, e in ipairs(events) do
		if not (id0 and e.extra.skipId0) then
		ran += 1
		local want = if id0 and e.extra.id0 then e.extra.id0 else e.expected
		local before = table.clone(countsOf())
		local ok, err = pcall(e.fn)
		if e.wait then task.wait(e.wait) end
		local d = delta(before, countsOf())
		if not ok then table.insert(bad, e.label .. " ERROR " .. tostring(err))
		elseif not same(d, want) then table.insert(bad, e.label .. " got " .. show(d) .. " want " .. show(want)) end
		end
		-- let every window pass: real time for the real-clock gaps (none here: the module reads the fake clock)
		Audio.release("fight")
		tick(30)
	end
	check(#bad == 0, label .. ": " .. ran .. " hooked events each ask for / play exactly their keys", #bad > 0 and table.concat(bad, " | ") or nil)
end

-- 2. id 0 -------------------------------------------------------------------------------------------------------------------------
local w0 = #warnings
-- M5 G0 (scripter-g0, 2026-11-28): tier A ids are wired in the skin now (M5-ICW), so the "id 0" case runs on the skin's
-- table with every id set to 0 (what an unwired key does), not on the live skin. The wired ids' loading is checks/Assets.
local function zeroM4()
	local t = {}
	for k, row in pairs(a.Sounds.m4) do
		local ids = {}
		for i = 1, #row.ids do ids[i] = 0 end
		t[k] = { ids = ids, volume = row.volume, group = row.group, space = row.space }
	end
	return t
end
Audio._setup({ dry = true, sounds = zeroM4(), clock = clock })
local allNil = true
for _, k in ipairs(keys) do
	if Audio.play(k, { own = true }) ~= nil then allNil = false end
end
local snap = Audio.snapshot()
check(allNil and snap.sounds == 0 and snap.parts == 0 and sum(Audio.counts) == 0, "id 0: all 83 keys play nothing and make no Sound and no Part", ("sounds %d parts %d"):format(snap.sounds, snap.parts))
check(sum(Audio.silent) == 83 and workspace:FindFirstChild("HFB_Audio") == nil, "id 0: 83 silent requests, no emitter folder", sum(Audio.silent))
check(Audio.preload() == 0, "id 0: the tier A preload has nothing to load")
Audio.setZone(3)
check(Audio.bed == nil and Audio.snapshot().sounds == 0, "id 0: a zone change makes no bed")
tick(30)
runEvents("id 0", function() return Audio.requested end, true)
check(#warnings == w0 and #errors == 0, "id 0: no warning and no error across 83 keys and every event", #warnings - w0 .. " warnings, " .. #errors .. " errors")
check(Audio.snapshot().sounds == 0, "id 0: still no Sound anywhere after every event", Audio.snapshot().sounds)

-- 3. fake wiring (a real uploaded id in every slot; nothing plays) ---------------------------------------------------------------
local fakeId = a.Sounds.thud.bag1[1]
local function fakeM4(only)
	local t = {}
	for k, row in pairs(a.Sounds.m4) do
		if not only or only[k] then
			local ids = {}
			for i = 1, #row.ids do ids[i] = fakeId end
			t[k] = { ids = ids, volume = row.volume, group = row.group, space = row.space }
		else
			local ids = {}
			for i = 1, #row.ids do ids[i] = 0 end
			t[k] = { ids = ids, volume = row.volume, group = row.group, space = row.space }
		end
	end
	return t
end
Audio._setup({ dry = true, sounds = fakeM4(), clock = clock })
tick(30)
local allPlay, failedKeys = true, {}
for _, k in ipairs(keys) do
	tick(30)
	if k ~= "music" then
		if Audio.play(k, { own = true }) == nil then allPlay = false table.insert(failedKeys, k) end
	end
end
check(allPlay, "wired: all 82 playable keys play (music is Music.client's)", table.concat(failedKeys, ","))
local sn = Audio.snapshot()
local voicesExpected = 0
for _, k in ipairs(keys) do
	if k ~= "music" and not k:find("^bed_") then voicesExpected += math.max(CFG.KEYS[k].max, #a.Sounds.m4[k].ids) end
end
check(sn.sounds <= voicesExpected + 7 and sn.sounds >= 70, "wired: one pool per key, voices = max(max, takes)", ("%d sounds, expected %d"):format(sn.sounds, voicesExpected))
Audio._setup({ dry = true, sounds = fakeM4(), clock = clock })
tick(30)
runEvents("wired", function() return Audio.counts end)
local snapW = Audio.snapshot()
-- the spin's ticks come 0.1 s apart in REAL time while this check's clock stands still, so exactly the ticks beyond the 2 voices drop here
local tickDrops = Audio.dropped.ui_press or 0
check(sum(Audio.dropped) == tickDrops and tickDrops == #CFG.SPIN_TICKS - 2, "wired: nothing dropped while events come one at a time (but the spin's last ticks on a frozen clock)", show(Audio.dropped))

-- the log: variation and levels
Audio._setup({ dry = true, sounds = fakeM4(), clock = clock })
local speeds, lastSp, repeats = {}, nil, 0
for i = 1, 60 do
	tick(5)
	local s = Audio.play("hit_small", { own = true })
	local e = Audio.log[#Audio.log]
	speeds[e.speed] = true
	if lastSp and math.abs(e.speed - lastSp) < 1e-9 then repeats += 1 end
	lastSp = e.speed
end
local nsp = 0
for _ in pairs(speeds) do nsp += 1 end
check(nsp == 3 and repeats == 0, "variation: hit_small uses PlaybackSpeed 0.96 / 1.00 / 1.04 and never the same step twice running", ("%d distinct, %d repeats"):format(nsp, repeats))
local wideMin, wideMax = 9, 0
for i = 1, 60 do tick(5) Audio.play("step_b1", { own = true }) local e = Audio.log[#Audio.log] wideMin = math.min(wideMin, e.speed) wideMax = math.max(wideMax, e.speed) end
check(wideMin >= 0.949 and wideMax <= 1.051 and wideMax - wideMin > 0.04, "variation: steps spread +-5 % (wide)", ("%.3f .. %.3f"):format(wideMin, wideMax))
local noneSp = {}
for i = 1, 10 do tick(5) Audio.play("upgrade_buy", { own = true }) noneSp[Audio.log[#Audio.log].speed] = true end
check(sum({ [1] = 1 }) == 1 and (function() local n = 0 for _ in pairs(noneSp) do n += 1 end return n end)() == 1, "variation: a single-event key (upgrade_buy) plays unvaried")
tick(5)
Audio.play("voice_z1", { own = true, speed = CFG.TIER_VOICE[6] })
check(math.abs(Audio.log[#Audio.log].speed - CFG.TIER_VOICE[6]) <= 0.05 * CFG.TIER_VOICE[6] + 1e-6, "tier pitch: a tier 6 voice plays near x0.80", Audio.log[#Audio.log].speed)

-- fall-backs ----------------------------------------------------------------------------------------------------------------------
Audio._setup({ dry = true, sounds = fakeM4({ voice_z1 = true, step_b1 = true, windup_b1 = true, impact_b1 = true, bed_hub = true }), clock = clock })
tick(30)
Audio.play("voice_z4", { own = true })
local e1 = Audio.log[#Audio.log]
check(e1 and e1.key == "voice_z1", "fall-back: voice_z4 plays voice_z1", e1 and e1.key)
tick(5)
Audio.play("step_b3", { own = true, speed = 1 })
local e2 = Audio.log[#Audio.log]
check(e2 and e2.key == "step_b1" and e2.speed < 1.06 and e2.speed > 0.89, "fall-back: step_b3 plays step_b1 pitched x0.98 (type 3)", e2 and (e2.key .. " " .. e2.speed))
tick(5)
Audio.play("impact_b7", { own = true })
check(Audio.log[#Audio.log].key == "impact_b1", "fall-back: impact_b7 plays impact_b1")
local nb = #Audio.log
Audio.play("element_z2", { own = true })
Audio.play("perfect_sting", { own = true })
Audio.play("hit_large", { own = true })
Audio.play("music", { own = true })
check(#Audio.log == nb, "fall-back: element_z*, perfect_sting (the M1 sting covers it), hit_*, music play nothing here (never across families)")
Audio.setZone(4)
check(Audio.bed == "bed_hub", "fall-back: zone 4 with no bed_z4 keeps the hub bed", Audio.bed)
local bedCount = Audio.counts.bed_hub
Audio.setZone(0)
check(Audio.counts.bed_hub == bedCount, "fall-back: the hub and a zone sharing the hub bed do not restart it")

-- beds ----------------------------------------------------------------------------------------------------------------------------
Audio._setup({ dry = true, sounds = fakeM4(), clock = clock })
Audio.setZone(0)
-- M6-G1 (changed row, K9 / Config.Audio.AREA.HUB_BED = false): the hub has no bed any more; bed_z1 is the lane wind's fall-back
check(Audio.bed == nil, "bed: the hub plays no bed (M6 AREA.HUB_BED false)", Audio.bed)
Audio.setZone(3)
check(Audio.bed == "bed_z3", "bed: zone 3 crossfades in", Audio.bed)
Audio.setZone(3)
check(Audio.counts.bed_z3 == 1, "bed: the same zone again does not restart it")
local bedSounds = 0
for _, d in ipairs(SoundService:GetDescendants()) do if d:IsA("Sound") and d.Name:find("^bed_") then bedSounds += 1 end end
check(bedSounds == 1, "bed: one Sound per bed used (z3 only since M6: no hub bed), looped", bedSounds)

-- ducking and settings volumes --------------------------------------------------------------------------------------------------
Audio._setup({ dry = true, sounds = fakeM4(), clock = clock })
Audio.setVolumes(0.6, 0.8)
local tg = Audio.targets
check(math.abs(tg.Music - 0.6) < 1e-9 and math.abs(tg.Ambience - 0.6) < 1e-9 and tg.UI == 0.8 and tg.Gameplay == 0.8 and tg.Pets == 0.8 and tg.Events == 0.8, "volumes: the Music slider drives Music and Ambience, the Effects slider the other four", show(tg))
check(math.abs(SoundService["HFB_Music"].Volume - 0.6) < 1e-6 and math.abs(SoundService["HFB_Gameplay"].Volume - 0.8) < 1e-6, "volumes: written to the SoundGroups")
Audio.duck("fight", 0.5)
check(math.abs(Audio.targets.Music - 0.3) < 1e-9 and math.abs(Audio.targets.Ambience - 0.6) < 1e-9, "duck: a fight halves Music (0.6 -> 0.3), Ambience is never ducked", show(Audio.targets))
Audio.duck("spin", 0.25, 60)
check(math.abs(Audio.targets.Music - 0.15) < 1e-9, "duck: the lowest multiplier wins (spin 0.25 under fight 0.5)", Audio.targets.Music)
Audio.release("spin")
check(math.abs(Audio.targets.Music - 0.3) < 1e-9, "duck: releasing spin returns to the fight's 0.5")
Audio.release("fight")
check(math.abs(Audio.targets.Music - 0.6) < 1e-9, "duck: released, back to the setting")
tick(5)
Audio.play("perfect_sting", { own = true })
check(math.abs(Audio.targets.Music - 0.3) < 1e-9, "duck: perfect_sting ducks the music x0.5 (for 0.8 s)")
task.wait(1.1)
check(math.abs(Audio.targets.Music - 0.6) < 1e-9, "duck: and lets it back after the hold", Audio.targets.Music)
Audio.setVolumes(0, 0)
check(Audio.targets.Music == 0 and Audio.targets.UI == 0, "volumes: both sliders at 0 silence every group")
Audio.setVolumes(1, 1)

-- 4. bursts -----------------------------------------------------------------------------------------------------------------------
Audio._setup({ dry = true, sounds = fakeM4(), clock = clock })
tick(30)
local f0 = table.clone(Audio.counts)
for i = 1, 200 do Audio.play("hit_small", { own = true }) end
check(Audio.counts.hit_small == 2 and Audio.dropped.hit_small == 198, "burst: 200 hit_small at one instant -> 2 voices play, 198 dropped", ("%d played, %d dropped"):format(Audio.counts.hit_small or 0, Audio.dropped.hit_small or 0))
tick(30)
Audio._setup({ dry = true, sounds = fakeM4(), clock = clock })
tick(30)
for i = 1, 200 do Audio.play(({ "ui_press", "ui_open", "ui_close", "ui_refuse", "ui_toggle", "ui_hover" })[i % 6 + 1], { own = true }) end
local uiTotal = (Audio.counts.ui_press or 0) + (Audio.counts.ui_open or 0) + (Audio.counts.ui_close or 0) + (Audio.counts.ui_refuse or 0) + (Audio.counts.ui_toggle or 0) + (Audio.counts.ui_hover or 0)
check(uiTotal == 3, "burst: 200 UI requests at one instant -> never more than 3 UI voices", uiTotal)
tick(30)
Audio._setup({ dry = true, sounds = fakeM4(), clock = clock })
tick(30)
local gKeys = { "step_b1", "step_b2", "step_b3", "step_b4", "carry_step", "windup_b1", "impact_b1", "hit_small", "hit_medium", "hazard_hit", "pop_lift", "enrage_roar", "cash_collect" }
local bump0 = Audio.snapshot().bumped
for i = 1, 200 do Audio.play(gKeys[i % #gKeys + 1], { own = true }) end
local gTotal = 0
for _, k in ipairs(gKeys) do gTotal += Audio.counts[k] or 0 end
-- M4-INT-5: a higher-priority key takes over (stops) the lowest running voice, so the voices running = plays - takeovers
local gBumped = Audio.snapshot().bumped - bump0
check(gTotal - gBumped == 8, "burst: 200 mixed Gameplay requests at one instant -> never more than 8 Gameplay voices", ("%d plays - %d takeovers"):format(gTotal, gBumped))
local lowDropped = Audio.play("carry_step", { own = true })
check(lowDropped == nil, "burst: a low-priority key is dropped while the group is full")
local sting = Audio.play("perfect_sting", { own = true })
check(sting ~= nil and Audio.snapshot().bumped >= 1, "burst: perfect_sting (priority 100) takes over a voice of a lower-priority sound", Audio.snapshot().bumped)
local before = Audio.snapshot()
tick(30)
for round = 1, 5 do
	tick(30)
	for i = 1, 200 do
		local k = gKeys[i % #gKeys + 1]
		Audio.play(k, { pos = near:GetPivot().Position, own = i % 3 == 0 })
	end
end
local after = Audio.snapshot()
check(after.sounds == before.sounds and after.made.sounds == before.made.sounds, "burst: 1,000 more requests make no Sound beyond the first-use pools", ("sounds %d -> %d, made %d -> %d, parts %d"):format(before.sounds, after.sounds, before.made.sounds, after.made.sounds, after.parts))
local mid = Audio.snapshot()
for round = 1, 5 do
	tick(30)
	for i = 1, 200 do Audio.play(gKeys[i % #gKeys + 1], { pos = near:GetPivot().Position, own = i % 3 == 0 }) end
end
local final = Audio.snapshot()
check(final.sounds == mid.sounds and final.parts == mid.parts and final.made.sounds == mid.made.sounds, "burst: a second 1,000 at steady state grow nothing (Sounds and Parts equal)", ("sounds %d -> %d, parts %d -> %d"):format(mid.sounds, final.sounds, mid.parts, final.parts))
-- a 200-event burst through the real event handlers
Audio._setup({ dry = true, sounds = fakeM4(), clock = clock })
tick(30)
for i = 1, 200 do
	Audio.onFeel("bossHit", { boss = near, n = 1 })
	Audio.onFeel("playerHit", {})
	H.kit("press")
	Audio.onMove(near, "walk", "step")
	Audio.onMove(near, "attack", "impact")
	Audio.onBeat({ burstId = i, n = 1, grade = "one", context = "fight", noContact = false })
end
task.wait()
local handlerSnap = Audio.snapshot()
local gk = 0
for _, k in ipairs({ "voice_z1", "heart_lost", "step_b1", "impact_b1", "hit_small" }) do gk += Audio.counts[k] or 0 end
check(gk <= 8 and (Audio.counts.ui_press or 0) <= 2, "burst: 1,200 events through the real handlers at one instant stay inside the voice limits", ("gameplay %d, ui_press %d"):format(gk, Audio.counts.ui_press or 0))

-- the heartbeat: one heart left, lub then dub every 0.85 s until the fight ends (real clock)
Audio._setup({ dry = true, sounds = fakeM4() })
H.net["Fight.State"]({ state = "started", creatureId = "z1_t1", hearts = 3 })
H.net["Fight.Heart"]({ hearts = 1, last = false })
Audio.onFeel("playerHit", {})
task.wait(0.4)
local hb1 = Audio.counts.heartbeat or 0
check(hb1 == 2 and Audio.counts.heart_lost == 1, "heartbeat: heart lost to one left plays heart_lost, then lub and dub (take 1, take 2)", ("heartbeat %d"):format(hb1))
task.wait(1.0)
local hb2 = Audio.counts.heartbeat or 0
check(hb2 >= 4, "heartbeat: repeats every 0.85 s while one heart is left", hb2)
H.net["Fight.State"]({ state = "loss" })
task.wait(0.2)
local hb3 = Audio.counts.heartbeat or 0
task.wait(1.0)
check((Audio.counts.heartbeat or 0) == hb3 and Audio.counts.fight_lost == 1, "heartbeat: stops when the fight ends (loss) and fight_lost plays", ("%d then %d"):format(hb3, Audio.counts.heartbeat or 0))
local hbLast = Audio.counts.heartbeat
Audio._setup({ dry = true, sounds = fakeM4() })
H.net["Fight.State"]({ state = "started", creatureId = "z1_t1", hearts = 3 })
H.net["Fight.Heart"]({ hearts = 1, last = false })
Audio.onFeel("playerHit", {})
task.wait(0.1)
Audio.onFeel("lastHeart", {})
local hbA = Audio.counts.heartbeat
task.wait(1.0)
check((Audio.counts.heartbeat or 0) == hbA, "heartbeat: the last heart's strike stops it (no further beats)", ("%d then %d"):format(hbA or 0, Audio.counts.heartbeat or 0))
Audio._setup({ dry = true, sounds = fakeM4(), clock = clock })

-- Kit and Hud plumbing, the Settings hook ------------------------------------------------------------------------------------------
local got = {}
local off = Kit.onSound(function(kind, obj) table.insert(got, kind) end)
Kit.emitSound("press", nil)
Kit.emitSound("open", nil)
off()
Kit.emitSound("close", nil)
check(#got == 2 and got[1] == "press" and got[2] == "open", "Kit.onSound delivers kinds to a subscriber and stops after the disconnect")
local Settings = require(SP.Ui.Settings)
local gotS = {}
local offS = Settings.onChange(function(m, e) table.insert(gotS, { m, e }) end)
task.wait()
offS()
check(#gotS == 1 and type(gotS[1][1]) == "number" and type(gotS[1][2]) == "number", "Settings.onChange runs at once with the current music and effects values")
local ZL = require(SP.Controllers.ZoneLighting)
local zs = {}
local offZ = ZL.onZone(function(z) table.insert(zs, z) end)
offZ()
check(type(ZL.onZone) == "function", "ZoneLighting.onZone exists (the one zone detection feeds Audio)")

-- the M4-F10 banner needs ---------------------------------------------------------------------------------------------------------
local Hud = require(SP.Ui.Hud)
local ok1 = pcall(Hud.setPadExtra, function() return nil end)
local ok2 = pcall(Hud.setPadExtra, nil)
check(ok1 and ok2 and type(Hud.linkPad) == "function", "Hud.setPadExtra accepts the banner's getter and clears (Hud.linkPad includes the banner button while it shows)")
local Clock = require(SP.Controllers.Clock)
check(math.abs(Clock.now() - workspace:GetServerTimeNow()) < 0.3, "Events.endsAt: the client clock the banner reads (Controllers/Clock.now) is the server clock (GetServerTimeNow + the ClockOffset hook, as Systems/Zones.now)", Clock.now() - workspace:GetServerTimeNow())

-- clean up --------------------------------------------------------------------------------------------------------------------------
Audio._setup({})
Audio.destroy()
root:Destroy()
PetsCtl.seam.records()["audiom4pet"] = nil
petPart:Destroy()
Audio._userId = nil
for _, g in ipairs(SoundService:GetChildren()) do
	if g:IsA("SoundGroup") and g.Name:find("^HFB_") then g:Destroy() end
end
local f = workspace:FindFirstChild("HFB_Audio")
if f then f:Destroy() end
conn:Disconnect()
check(#errors == 0, "no error was logged during the whole check", #errors > 0 and errors[1] or nil)
print(("AudioM4: %d passed, %d failed"):format(passed, failed))
