if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5-S-2 sound wiring check (scripter/audio-specialist). Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/AudioM5.lua")
-- Nothing is ever played: Controllers/Audio runs in dry mode (Audio._setup{ dry = true, sounds = {}, sounds5 = ... }), so every request goes through the
-- real voice, group-cap, variation and ducking logic and is COUNTED. Nobody can hear the game; what is proven here is counts, timing arithmetic and shape:
--   1. both skins carry the same 32 M5 keys (39 take files); each key has its Config.Audio.KEYS_M5 row, a mix group, a 3D rolloff where it is 3D
--   2. id 0 (the state before the upload): every key plays nothing, makes no Sound, no warning; every hooked event still runs clean
--   3. fake-wired: every key plays; each hooked event (FightEvents, BossMoves, Kit kinds, Zones.Entered, Rewards.Result, Boosts.State) plays exactly
--      the keys it should, once; the wind-up riser's end meets strikeAt (the plan arithmetic); the strike gate, the stack rule, the tick roll
--   4. voice limits: a burst of 200 requests of one key stays inside its max; a higher priority takes a voice from the lowest; no Instance growth
-- Companion of checks/AudioM4.lua (which must stay 62 / 0: it never sees an M5 key). Removes everything it made.
local RS = game:GetService("ReplicatedStorage")
local LogService = game:GetService("LogService")
local SoundService = game:GetService("SoundService")
local SP = game:GetService("StarterPlayer").StarterPlayerScripts
local Config = require(RS.Shared.Config)
local Skin = require(RS.Shared.Skin)
local Audio = require(SP.Controllers.Audio)
local CFG = Config.Audio

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then passed += 1 else failed += 1 end
	print(("AudioM5: %s %s%s"):format(ok and "PASS" or "FAIL", what, detail and (" [" .. tostring(detail) .. "]") or ""))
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
	if m:find("AudioM5:", 1, true) then return end
	if t == Enum.MessageType.MessageWarning then table.insert(warnings, m) elseif t == Enum.MessageType.MessageError then table.insert(errors, m) end
end)

-- 1. skins and config ---------------------------------------------------------------------------------------------------------
local a, b = Skin.load("brickbrawl"), Skin.load("stub")
local diff = Skin.shapeDiff(a.Sounds, b.Sounds, "brickbrawl.Sounds", "stub.Sounds")
check(#diff == 0, "both skins carry the same Sounds keys (m5 included)", #diff > 0 and table.concat(diff, "; ") or nil)
local MAP = { "windup_swing", "windup_pull", "windup_heavy", "windup_flap", "chain_rattle", "counter_sting", "strike_hit", "heart_break", "heart_last", "stagger", "dodge",
	"chest_shake", "streak_day7", "chest_open", "group_claim", "invite_reward", "boost_start", "boost_end", "ui_stamp", "reward_card", "reveal_sting", "rebirth_sting",
	"tut_step", "tut_done", "zone_first", "zone_repeat", "bagboss_thud", "bagboss_defeat", "ui_pop", "ui_tab", "ui_count", "ui_badge" }
local keys, files, n4 = {}, 0, 0
for k, row in pairs(a.Sounds.m5) do table.insert(keys, k) files += #row.ids end
table.sort(keys)
for _ in pairs(a.Sounds.m4) do n4 += 1 end
local wantSet = {}
for _, k in ipairs(MAP) do wantSet[k] = true end
local extraKey = {}
for _, k in ipairs(keys) do if not wantSet[k] then table.insert(extraKey, k) end end
check(#keys == 32 and #extraKey == 0 and #MAP == 32, "32 keys in Skins/brickbrawl Sounds.m5, exactly the sound map's", #keys .. " " .. table.concat(extraKey, ","))
check(files == 39, "39 take files (the upload set: assets-src/audio/m5/final)", files)
check(n4 == 83, "Sounds.m4 is still the 83 keys of AudioM4", n4)
local rowsOk, problems = true, {}
for _, k in ipairs(keys) do
	local row, cfg = a.Sounds.m5[k], CFG.KEYS_M5[k]
	local ok = cfg ~= nil and table.find(CFG.GROUPS, row.group) ~= nil and (row.space == "2D" or row.space == "3D") and #row.ids >= 1
	if ok and row.space == "3D" and not cfg.rolloff then ok = false end
	if ok and (cfg.max < 1 or cfg.len <= 0 or not CFG.VARY[cfg.vary] or type(cfg.prio) ~= "number") then ok = false end
	for _, id in ipairs(row.ids) do if type(id) ~= "number" or id < 0 then ok = false end end
	if b.Sounds.m5[k] == nil or #b.Sounds.m5[k].ids ~= #row.ids or b.Sounds.m5[k].volume ~= 0 then ok = false end
	if CFG.KEYS[k] ~= nil then ok = false end -- never in the M4 table
	if not ok then rowsOk = false table.insert(problems, k) end
end
check(rowsOk, "every key: a Config.Audio.KEYS_M5 row, group, ids, 3D rolloff, stub row (ids 0, volume 0), not in KEYS", table.concat(problems, ","))
local extra = {}
for k in pairs(CFG.KEYS_M5) do if a.Sounds.m5[k] == nil then table.insert(extra, k) end end
check(#extra == 0, "Config.Audio.KEYS_M5 has no key the skin lacks", table.concat(extra, ","))
local tierOk = true
for _, k in ipairs(CFG.TIER_A_M5) do if a.Sounds.m5[k] == nil then tierOk = false end end
check(tierOk and #CFG.TIER_A_M5 == 11, "TIER_A_M5 (the fight keys) names only M5 keys, 11 of them")
local gOk = true
for k, row in pairs(a.Sounds.m5) do if row.group ~= "Gameplay" and row.group ~= "UI" and row.group ~= "Events" then gOk = false end end
check(gOk, "M5 keys use the existing groups Gameplay, UI and Events only (no new SoundGroup)")
local pOk = CFG.KEYS_M5.counter_sting.prio > CFG.KEYS_M5.strike_hit.prio and CFG.KEYS_M5.strike_hit.prio > CFG.KEYS_M5.heart_break.prio
	and CFG.KEYS_M5.heart_break.prio > CFG.KEYS_M5.windup_swing.prio and CFG.KEYS_M5.heart_last.prio > CFG.KEYS_M5.heart_break.prio
check(pOk, "priority: counter > strike > last heart > heart > wind-up (the map's TEAM CALL 4)")
local dOk = true
for _, k in ipairs({ "streak_day7", "chest_open", "reward_card", "tut_done", "bagboss_defeat" }) do if not (CFG.DUCK[k] and CFG.DUCK[k][1] == 0.5) then dOk = false end end
check(dOk, "ducking rows for the five M5 keys that duck the music (x0.5)")

-- the wind-up plan (pure arithmetic): the riser's end meets strikeAt --------------------------------------------------------------------
local planOk, planBad = true, {}
for _, c in ipairs({ { 1.4, 1 }, { 1.2, 2 }, { 1.0, 3 }, { 0.85, 4 }, { 0.7, 5 }, { 0.6, 6 }, { 2.0, 1 } }) do
	for _, key in ipairs({ "windup_swing", "windup_heavy", "windup_flap" }) do
		local speed, from, delay = Audio.windupPlan(key, c[1], c[1], c[2])
		local len = CFG.KEYS_M5[key].len
		local endsAt = delay + (len - from) / speed -- seconds after windupAt
		if math.abs(endsAt - c[1]) > 0.03 or speed < 0.8 * 0.92 - 1e-6 or speed > 1.5 + 1e-6 or from < 0 or delay < 0 then
			planOk = false table.insert(planBad, ("%s windup %.2f tier %d: ends %.3f"):format(key, c[1], c[2], endsAt))
		end
	end
end
check(planOk, "the riser's end meets strikeAt within 30 ms for wind-ups 0.6 to 2.0 s, every tier; speed stays in 0.8..1.5 (x0.92 from tier 4)", table.concat(planBad, " | "))
local s1, f1, d1 = Audio.windupPlan("windup_swing", 1.0, 1.0, 1)
local s2, f2, d2 = Audio.windupPlan("windup_swing", 1.4, 1.4, 1)
local s3, f3, d3 = Audio.windupPlan("windup_flap", 0.6, 0.6, 1)
check(s1 == 1 and f1 == 0 and d1 == 0 and s2 == 0.8 and f2 == 0 and math.abs(d2 - 0.15) < 1e-6 and s3 == 1.5 and math.abs(f3 - 0.1) < 1e-6 and d3 == 0,
	"plan values: 1.0 s = x1 from 0; 1.4 s = x0.8 start 0.15 s late; 0.6 s = x1.5 from 0.1 s", ("%s %s %s | %s %s %s | %s %s %s"):format(s1, f1, d1, s2, f2, d2, s3, f3, d3))
local sp, fp, dp = Audio.windupPlan("windup_pull", 1.4, 1.4, 5)
local sc, fc, dc = Audio.windupPlan("chain_rattle", 1.0, 1.0, 1)
check(math.abs(sp - 0.92) < 1e-6 and fp == 0 and dp == 0 and sc == 1 and fc == 0 and dc == 0, "start-aligned cues (pull, chain) play at windupAt at x1 (x0.92 from tier 4)")
local mapOk = true
for bt, key in pairs({ [1] = "windup_swing", [2] = "windup_pull", [3] = "windup_swing", [4] = "windup_heavy", [5] = "windup_swing", [6] = "windup_flap", [7] = "windup_flap" }) do
	if CFG.WINDUP.byBodyType[bt] ~= key then mapOk = false end
end
check(mapOk and CFG.WINDUP.bagBoss == "chain_rattle" and CFG.WINDUP.bagBossCreature == "z1_t0", "wind-up key per body type: 1 3 5 swing, 2 pull, 4 heavy, 6 7 flap; the Bag Brute (z1_t0) chain_rattle")

-- fixtures --------------------------------------------------------------------------------------------------------------------------
local T = 1000
local function clock() return T end
local function tick(s) T += (s or 2) end
local H = Audio.handlers
local fakeId = a.Sounds.thud.bag1[1]
local function m5Table(wired)
	local t = {}
	for k, row in pairs(a.Sounds.m5) do
		local ids = {}
		for i = 1, #row.ids do ids[i] = if wired then fakeId else 0 end
		t[k] = { ids = ids, volume = row.volume, group = row.group, space = row.space }
	end
	return t
end
local function setup(wired, m4)
	Audio._setup({ dry = true, sounds = m4 or {}, sounds5 = m5Table(wired), clock = clock })
	tick(30)
end
local cam = workspace.CurrentCamera
local camPos = cam and cam.CFrame.Position or Vector3.zero
local root = Instance.new("Folder")
root.Name = "AudioM5Check"
root.Parent = workspace
local function fakeBoss(cid, where)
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
	m.Parent = root
	return m
end
local near = fakeBoss("z1_t1", camPos + Vector3.new(6, 0, 0))
local bt1 = Skin.creature("z1_t1").bodyType
local function attack(bodyType, cid, windupS, extra)
	local now = workspace:GetServerTimeNow()
	local t = { fightId = 1, seq = 1, windupAt = now, strikeAt = now + windupS, mode = "counter", creatureId = cid, bodyType = bodyType }
	for k, v in pairs(extra or {}) do t[k] = v end
	return t
end

-- 2. id 0 ---------------------------------------------------------------------------------------------------------------------------
local w0 = #warnings
setup(false)
local allNil = true
for _, k in ipairs(MAP) do
	tick(30)
	if Audio.play(k, { own = true }) ~= nil then allNil = false end
end
local snap = Audio.snapshot()
check(allNil and snap.sounds == 0 and snap.parts == 0 and sum(Audio.counts) == 0, "id 0: all 32 keys play nothing and make no Sound and no Part", ("sounds %d parts %d"):format(snap.sounds, snap.parts))
check(sum(Audio.silent) == 32 and workspace:FindFirstChild("HFB_Audio") == nil, "id 0: 32 silent requests, no emitter folder", sum(Audio.silent))
check(Audio.preload() == 0, "id 0: the tier A preload has nothing to load")
-- every hooked event, id 0
local function runAll()
	H.fight.windup(attack(bt1, "z1_t1", 1.0))
	H.fight.countered(attack(bt1, "z1_t1", 1.0))
	H.fight.countered(attack(bt1, "z1_t1", 1.0, { mode = "dodge" }))
	H.fight.hit({ hearts = 2, last = false })
	tick(1)
	H.fight.hit({ hearts = 0, last = true })
	H.fight.moved({})
	H.fight.ended({})
	for _, kind in ipairs({ "tab", "tick", "pop", "badge", "celebrate", "reveal", "chest_shake", "chest_open", "stamp", "rebirth", "zone_card", "tut_step", "tut_done", "fly", "buy", "equip", "bogus" }) do
		tick(3)
		H.kit(kind, if kind == "reveal" then 5 else nil)
	end
	H.net["Zones.Entered"]({ zone = 1, first = true })
	H.net["Rewards.Result"]({ action = "group", ok = true })
	H.net["Rewards.Result"]({ action = "tutorial", ok = true })
	H.net["Boosts.State"]({ timed = {} })
	H.net["Boosts.State"]({ timed = { power2x = { left = 600, endsAt = 1 } } })
	H.net["Boosts.State"]({ timed = {} })
	H.net["Zones.Entered"]("garbage")
	H.net["Rewards.Result"]({ ok = false })
	H.net["Boosts.State"](nil)
	H.fight.windup("garbage")
	Audio.onMove(near, "attack", "windup")
	Audio.onMove(near, "staggered", "start")
	H.fight.hit({})
end
local okRun, errRun = pcall(runAll)
-- W1-FIX: the counter's stagger is a real task.delay; let it land here (id 0, silent), not inside the wired section's first wait
task.wait((CFG.COUNTER_STAGGER_DELAY_S or 0.05) + 0.15)
check(okRun, "id 0: every M5 hook runs without error (windup, countered, dodge, hit, moved, ended, 14 kit kinds, three remotes, garbage payloads)", tostring(errRun))
check(sum(Audio.counts) == 0 and Audio.snapshot().sounds == 0 and #warnings == w0 and #errors == 0, "id 0: nothing played, no Sound anywhere, no warning, no error", #warnings - w0 .. " warnings, " .. #errors .. " errors")

-- 3. fake wiring --------------------------------------------------------------------------------------------------------------------
setup(true)
local allPlay, failedKeys = true, {}
for _, k in ipairs(MAP) do
	tick(30)
	if Audio.play(k, { own = true }) == nil then allPlay = false table.insert(failedKeys, k) end
end
check(allPlay, "wired: all 32 keys play", table.concat(failedKeys, ","))
local sn = Audio.snapshot()
local voicesExpected = 0
for _, k in ipairs(MAP) do voicesExpected += math.max(CFG.KEYS_M5[k].max, #a.Sounds.m5[k].ids) end
check(sn.sounds >= 32 and sn.sounds <= voicesExpected, "wired: one pool per key, voices = max(max, takes)", ("%d sounds, at most %d"):format(sn.sounds, voicesExpected))
-- W2 merge: the M7 giant keys join the preload only with GIANT on (Studio default on); this row counts the M5 keys alone (AudioM7 proves M7's)
local flagsWas = Audio._flags
Audio._flags = { GIANT = false }
local pre = Audio.preload()
Audio._flags = flagsWas
local preExpected = 0
for _, k in ipairs(CFG.TIER_A_M5) do preExpected += math.max(CFG.KEYS_M5[k].max, #a.Sounds.m5[k].ids) end
check(pre == preExpected and pre == 27, "wired: the M5 preload covers the 11 fight keys, 27 voices", pre)

local events = {}
local function ev(label, fn, expected, wait) table.insert(events, { label = label, fn = fn, expected = expected, wait = wait }) end
-- W1-FIX: this row is body type 1; it passed the frog's own body type (bt1 = 2 since the M3 skin: windup_pull), a check bug
ev("FightEvents windup, body type 1 (swing)", function() H.fight.windup(attack(1, nil, 1.0)) end, { windup_swing = 1 })
ev("windup, body type 2 (pull)", function() H.fight.windup(attack(2, nil, 1.0)) end, { windup_pull = 1 })
ev("windup, body type 4 (heavy)", function() H.fight.windup(attack(4, nil, 1.0)) end, { windup_heavy = 1 })
ev("windup, body type 6 (flap)", function() H.fight.windup(attack(6, nil, 1.0)) end, { windup_flap = 1 })
ev("windup, body type 7 (flap)", function() H.fight.windup(attack(7, nil, 1.0)) end, { windup_flap = 1 })
ev("windup, the Bag Brute z1_t0 (chain rattle, not swing)", function() H.fight.windup(attack(5, "z1_t0", 1.0)) end, { chain_rattle = 1 })
ev("windup, body type 5 other boss (swing)", function() H.fight.windup(attack(5, "z2_t2", 1.0)) end, { windup_swing = 1 })
ev("windup 1.4 s (the riser starts 0.15 s late, once)", function() H.fight.windup(attack(1, nil, 1.4)) end, { windup_swing = 1 }, 0.4)
ev("windup then moved (the riser is cancelled before a late start)", function() H.fight.windup(attack(1, nil, 1.4)) H.fight.moved({}) end, {}, 0.4)
ev("windup then ended", function() H.fight.windup(attack(1, nil, 1.0)) H.fight.ended({}) end, { windup_swing = 1 })
ev("windup with garbage payload", function() H.fight.windup("x") H.fight.windup(nil) end, {})
ev("countered: sting, then the stagger 0.05 s later", function() H.fight.countered(attack(1, nil, 1.0)) end, { counter_sting = 1, stagger = 1 }, 0.2)
ev("countered in dodge mode: dodge only", function() H.fight.countered(attack(1, nil, 1.0, { mode = "dodge" })) end, { dodge = 1 })
ev("hit with 2 hearts left: strike_hit + heart_break", function() H.fight.hit({ hearts = 2, last = false }) end, { strike_hit = 1, heart_break = 1 })
ev("hit on the last heart: strike_hit + heart_last", function() H.fight.hit({ hearts = 0, last = true }) end, { strike_hit = 1, heart_last = 1 })
ev("hit with no hearts field (the server said nothing): strike_hit only", function() H.fight.hit({}) end, { strike_hit = 1 })
ev("moved / ended play nothing", function() H.fight.moved({}) H.fight.ended({}) end, {})
ev("BossMoves attack windup at another player's boss (3D)", function() Audio.onMove(near, "attack", "windup") end, { [CFG.WINDUP.byBodyType[bt1]] = 1 })
ev("BossMoves staggered at another player's boss (3D)", function() Audio.onMove(near, "staggered", "start") end, { stagger = 1 })
ev("Kit tab", function() H.kit("tab") end, { ui_tab = 1 })
ev("Kit pop", function() H.kit("pop") end, { ui_pop = 1 })
ev("Kit tut_done (a step done) = ui_pop", function() H.kit("tut_done") end, { ui_pop = 1 })
ev("Kit badge twice (one per 2 s)", function() H.kit("badge") tick(0.5) H.kit("badge") end, { ui_badge = 1 })
ev("Kit celebrate", function() H.kit("celebrate") end, { reward_card = 1 })
ev("Kit reveal (tier 5)", function() H.kit("reveal", 5) end, { reveal_sting = 1 })
ev("Kit chest_shake", function() H.kit("chest_shake") end, { chest_shake = 1 })
ev("Kit chest_open (day 1 to 6)", function() H.kit("chest_open", { day = 3 }) end, { chest_open = 1 })
ev("Kit chest_open day 7", function() H.kit("chest_open", { day = 7 }) end, { streak_day7 = 1 })
ev("Rewards.Result daily with a boss, then Kit chest_open = streak_day7", function() H.net["Rewards.Result"]({ action = "daily", ok = true, creatureId = "z2_t3" }) H.kit("chest_open") end, { streak_day7 = 1 })
ev("Kit stamp", function() H.kit("stamp") end, { ui_stamp = 1 })
ev("Kit rebirth", function() H.kit("rebirth") end, { rebirth_sting = 1 })
ev("Kit tut_step twice (one per 0.5 s)", function() H.kit("tut_step") tick(0.1) H.kit("tut_step") end, { tut_step = 1 })
ev("Kit zone_card, first", function() H.kit("zone_card", { first = true }) end, { zone_first = 1 })
ev("Kit zone_card, repeat", function() H.kit("zone_card", { first = false }) end, { zone_repeat = 1 })
ev("Zones.Entered first, then the Kit's zone_card: one sting", function() H.net["Zones.Entered"]({ zone = 2, first = true }) H.kit("zone_card") end, { zone_first = 1 })
ev("Zones.Entered repeat", function() H.net["Zones.Entered"]({ zone = 2, first = false }) end, { zone_repeat = 1 })
ev("Rewards.Result group", function() H.net["Rewards.Result"]({ action = "group", ok = true }) end, { group_claim = 1 })
ev("Rewards.Result inviteCredit", function() H.net["Rewards.Result"]({ action = "inviteCredit", ok = true }) end, { invite_reward = 1 })
ev("Rewards.Result inviteWelcome", function() H.net["Rewards.Result"]({ action = "inviteWelcome", ok = true }) end, { invite_reward = 1 })
ev("Rewards.Result tutorial (T14 claim)", function() H.net["Rewards.Result"]({ action = "tutorial", ok = true }) end, { tut_done = 1 })
ev("Rewards.Result daily (no sound of its own), failed ones", function() H.net["Rewards.Result"]({ action = "daily", ok = true }) H.net["Rewards.Result"]({ action = "group", ok = false, reason = "notMember" }) end, {})
ev("Boosts.State: the join snapshot is silent, a new boost starts, it ends", function()
	H.net["Boosts.State"]({ timed = { income2x = { left = 300, endsAt = 1 } }, nowUnix = 1 })
	H.net["Boosts.State"]({ timed = { income2x = { left = 290, endsAt = 1 } }, nowUnix = 11 }) -- the same boost counting down: nothing
	H.net["Boosts.State"]({ timed = { income2x = { left = 280, endsAt = 1 }, power2x = { left = 600, endsAt = 2 } }, nowUnix = 21 })
	tick(10)
	H.net["Boosts.State"]({ timed = { power2x = { left = 590, endsAt = 2 } }, nowUnix = 31 })
end, { boost_start = 1, boost_end = 1 })
local function runEvents(label, list)
	local bad, ran = {}, 0
	for _, e in ipairs(list) do
		ran += 1
		tick(30)
		H.fight.ended({})
		local before = table.clone(Audio.counts)
		local ok, err = pcall(e.fn)
		if e.wait then task.wait(e.wait) end
		local d = delta(before, Audio.counts)
		if not ok then table.insert(bad, e.label .. " ERROR " .. tostring(err))
		elseif not same(d, e.expected) then table.insert(bad, e.label .. " got " .. show(d) .. " want " .. show(e.expected)) end
	end
	check(#bad == 0, label .. ": " .. ran .. " hooked events each play exactly their keys", #bad > 0 and table.concat(bad, " | ") or nil)
end
setup(true)
runEvents("wired", events)
-- the riser of a 1.0 s attack was asked to start at the strike-aligned position (log), the 3D ones are at a point
setup(true)
H.fight.windup(attack(1, nil, 1.0))
local e1 = Audio.log[#Audio.log]
check(e1 and e1.key == "windup_swing" and e1.space == "2D" and math.abs(e1.speed - 1) < 0.001 and e1.from < 0.02, "windup 1.0 s: windup_swing, 2D, x1 from 0", e1 and ("%s %s %s %s"):format(e1.key, e1.space, e1.speed, e1.from) or "no entry")
tick(30)
H.fight.windup(attack(6, nil, 0.6))
local e2 = Audio.log[#Audio.log]
check(e2 and e2.key == "windup_flap" and math.abs(e2.speed - 1.5) < 1e-6 and math.abs(e2.from - 0.1) < 0.03, "windup 0.6 s: windup_flap at x1.5 from 0.1 s (the riser ends at the strike)", e2 and ("%s %s"):format(e2.speed, e2.from) or "no entry")
tick(30)
Audio.onMove(near, "attack", "windup")
local e3 = Audio.log[#Audio.log]
check(e3 and e3.space == "3D" and e3.from == 0, "another player's boss: the wind-up cue plays 3D at the boss from its start")
tick(30)
H.kit("reveal", 5)
local e4 = Audio.log[#Audio.log]
check(e4 and e4.key == "reveal_sting" and math.abs(e4.speed - CFG.REVEAL_STEP ^ 2) < 1e-6, "reveal: one tone step (x1.059) per tier above Rare (tier 5 = x1.059^2)", e4 and e4.speed or "no entry")

-- the strike gate and the heart sound: one pair per 0.34 s; the M4 heart_lost is skipped once a fight-back attack was seen and the M5 heart keys are wired
setup(true)
H.fight.hit({ hearts = 2 })
H.fight.hit({ hearts = 1 })
check(Audio.counts.strike_hit == 1 and Audio.counts.heart_break == 1, "two hits inside 0.34 s: one strike_hit and one heart sound", show(Audio.counts))
tick(0.5)
H.fight.hit({ hearts = 1 })
check(Audio.counts.strike_hit == 2 and Audio.counts.heart_break == 2, "a hit 0.5 s later plays again")
local m4Heart = { heart_lost = { ids = { fakeId }, volume = 0.5, group = "Gameplay", space = "2D" } }
Audio._setup({ dry = true, sounds = m4Heart, sounds5 = m5Table(true), clock = clock })
tick(30)
Audio.onFeel("playerHit", {})
check(Audio.counts.heart_lost == 1, "playerHit with no fight-back attack seen: the M4 heart_lost plays as before")
tick(30)
H.fight.windup(attack(1, nil, 1.0))
tick(30)
local before = table.clone(Audio.counts)
Audio.onFeel("playerHit", {})
check(same(delta(before, Audio.counts), {}), "playerHit after a fight-back wind-up with the M5 heart keys wired: no second heart sound (the hit's own plays)")
Audio._setup({ dry = true, sounds = m4Heart, sounds5 = m5Table(false), clock = clock })
tick(30)
H.fight.windup(attack(1, nil, 1.0))
tick(30)
Audio.onFeel("playerHit", {})
check(Audio.counts.heart_lost == 1, "playerHit after a wind-up with the M5 heart keys NOT wired: heart_lost still plays")

-- the bag boss: its thump replaces the body-hit set, its defeat the hit_large
local m4Hits = {
	hit_small = { ids = { fakeId }, volume = 0.45, group = "Gameplay", space = "2D" },
	hit_large = { ids = { fakeId }, volume = 0.45, group = "Gameplay", space = "2D" },
}
Audio._setup({ dry = true, sounds = m4Hits, sounds5 = m5Table(true), clock = clock })
tick(30)
H.net["Fight.State"]({ state = "started", creatureId = "z1_t0", hearts = 3 })
Audio.onBeat({ burstId = 1, n = 1, grade = "one", context = "fight", noContact = false })
check(Audio.counts.bagboss_thud == 1 and (Audio.counts.hit_small or 0) == 0, "bag boss fight: a landed beat plays bagboss_thud, not hit_small", show(Audio.counts))
tick(30)
local takes = {}
for i = 1, 30 do
	tick(1)
	Audio.onBeat({ burstId = 1, n = 1, grade = "one", context = "fight", noContact = false })
	takes[Audio.log[#Audio.log].take] = true
end
local nTakes = 0
for _ in pairs(takes) do nTakes += 1 end
check(nTakes == 3, "bagboss_thud rotates its 3 takes", nTakes)
local thudN = Audio.counts.bagboss_thud
tick(30)
Audio.onFeel("bossDefeated", { boss = nil, creatureId = "z1_t0" })
task.wait(1.0)
check(Audio.counts.bagboss_defeat == 1 and (Audio.counts.hit_large or 0) == 0, "bag boss defeated: bagboss_defeat, and no hit_large on top", show(Audio.counts))
H.net["Fight.State"]({ state = "win" })
tick(30)
H.net["Fight.State"]({ state = "started", creatureId = "z1_t1", hearts = 3 })
Audio.onBeat({ burstId = 2, n = 1, grade = "one", context = "fight", noContact = false })
check(Audio.counts.hit_small == 1 and Audio.counts.bagboss_thud == thudN, "another boss: the normal hit_small again")
H.net["Fight.State"]({ state = "win" })

-- the tick roll: at most 6 a roll, 0.06 s apart, +4 % each
setup(true)
local speeds = {}
for i = 1, 12 do
	H.kit("tick")
	if #Audio.log > #speeds then speeds[#speeds + 1] = Audio.log[#Audio.log].speed end
	tick(0.07)
end
check((Audio.counts.ui_count or 0) == 6, "a count-up roll: at most 6 ui_count ticks", ("%s (dropped %s silent %s requested %s)"):format(tostring(Audio.counts.ui_count), tostring(Audio.dropped.ui_count), tostring(Audio.silent.ui_count), tostring(Audio.requested.ui_count)))
check(#speeds == 6 and speeds[6] > 1.1, "the sixth tick of a roll is about +20 % up in pitch (+4 % each, within the +-4 % variation)", speeds[6])
tick(1)
H.kit("tick", "cash")
check((Audio.counts.ui_count or 0) == 6 and Audio.counts.cash_tick == nil, "a new roll after 0.5 s idle (cash ticks use cash_tick: unwired in this table, so silent)")
-- the stack rule: at most 2 fun-layer sounds inside 0.1 s
setup(true)
H.kit("tab") H.kit("pop") H.kit("stamp") H.kit("pop")
check(sum(Audio.counts) == 2, "stack rule: four fun-layer sounds inside 0.1 s -> two", show(Audio.counts))
-- the Tutorial controller says active: no badge and no boost_end
setup(true)
local Tut = require(SP.Controllers.Tutorial)
local realActive = Tut.active
Tut.active = function() return true end
H.kit("badge")
H.net["Boosts.State"]({ timed = { power2x = { left = 100, endsAt = 1 } } })
H.net["Boosts.State"]({ timed = {} })
Tut.active = realActive
check((Audio.counts.ui_badge or 0) == 0 and (Audio.counts.boost_end or 0) == 0, "tutorial running: no ui_badge, no boost_end", show(Audio.counts))
-- the music ducks under the big moments
setup(true)
Audio.play("tut_done", { own = true })
local dk = Audio.duckMult
check(dk <= 0.5 + 1e-6, "tut_done ducks the music to x0.5", dk)

-- 4. voice limits -------------------------------------------------------------------------------------------------------------------
setup(true)
local limitBad = {}
for _, k in ipairs({ "strike_hit", "windup_swing", "chain_rattle", "ui_count", "ui_pop", "bagboss_thud", "zone_first", "streak_day7" }) do
	tick(30)
	local before = Audio.counts[k] or 0
	for i = 1, 200 do Audio.play(k, { own = true }) end
	local got = (Audio.counts[k] or 0) - before
	if got > CFG.KEYS_M5[k].max or got < 1 then table.insert(limitBad, ("%s %d (max %d)"):format(k, got, CFG.KEYS_M5[k].max)) end
end
check(#limitBad == 0, "voice limits: 200 requests of one key are accepted up to its max, never more", table.concat(limitBad, "; "))
for _, k in ipairs(MAP) do
	tick(30)
	Audio.play(k, { own = true })
end
tick(30)
local snapA = Audio.snapshot()
for i = 1, 200 do
	tick(0.05)
	Audio.play(MAP[(i % #MAP) + 1], { own = true })
end
local snapB = Audio.snapshot()
check(snapB.sounds == snapA.sounds and snapB.parts == snapA.parts, "200 mixed requests: no Sound or Part is created after the pools exist", ("%d -> %d, %d -> %d"):format(snapA.sounds, snapB.sounds, snapA.parts, snapB.parts))
-- priority: eight low-priority Gameplay voices, then a counter sting takes one
setup(true)
Audio.bumped = 0
local filler = { "windup_swing", "windup_swing", "windup_swing", "windup_pull", "windup_pull", "windup_pull", "dodge", "group_claim" }
for _, k in ipairs(filler) do Audio.play(k, { own = true }) end
local sting = Audio.play("counter_sting", { own = true })
local low = Audio.play("boost_end", { own = true })
check(sting ~= nil and (Audio.bumped or 0) == 1 and low == nil, "the Gameplay cap is 8: counter_sting (96) takes the lowest voice, boost_end (55) is dropped", ("sting %s bumped %s low %s"):format(tostring(sting ~= nil), tostring(Audio.bumped), tostring(low)))
check(CFG.GROUP_VOICES.Gameplay == 8 and CFG.GROUP_VOICES.UI == 3, "group caps unchanged: Gameplay 8, UI 3")

-- clean up --------------------------------------------------------------------------------------------------------------------------
Audio._setup({})
Audio.destroy()
root:Destroy()
for _, g in ipairs(SoundService:GetChildren()) do
	if g:IsA("SoundGroup") and g.Name:find("^HFB_") then g:Destroy() end
end
local f = workspace:FindFirstChild("HFB_Audio")
if f then f:Destroy() end
conn:Disconnect()
check(#errors == 0, "no error was logged during the whole check", #errors > 0 and errors[1] or nil)
print(("AudioM5: %d passed, %d failed"):format(passed, failed))
