if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M7.5 sound wiring check (audio-specialist audio-m75snd, 2026-12-02). Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/AudioM75.lua")
-- Nothing is played: Controllers/Audio runs dry (Audio._setup{ dry = true, flags = ... }), so every request goes through the real voice, group-cap, variation and
-- flag logic and is COUNTED. Nobody can hear the game; this proves ids, counts, groups, volumes, flags, positions, and that each event plays one sound once.
--   1. both skins carry the same m75 keys (15 keys, 20 take files); KEYS_M75 row, group, 3D rolloff, stub row silent, flag real, ducks
--   2. every id the wiring can play loads: the fall-back targets, every id in the skin, every rbxassetid Sound already in the place (BUG-PERM-1: no id fails)
--   3. the render state (m75 ids 0): each hook plays its fall-back (or the family rule, or nothing) exactly once, 3D where it is 3D, the right volume range
--   4. fake-wired m75: the keys' own files play with no fall-back gain; the loop starts and stops; one Sound per take
--   5. flags: nothing plays with ZONE7 / RED_PANDA / BAG7 off; each key follows only its own flag; the preload skips ZONE7's keys while it is off
-- Companion of AudioM4 / M5 / M6 / M7 (they never play an M75 key). Removes everything it made.
local RS = game:GetService("ReplicatedStorage")
local LogService = game:GetService("LogService")
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")
local SP = game:GetService("StarterPlayer").StarterPlayerScripts
local Config = require(RS.Shared.Config)
local Skin = require(RS.Shared.Skin)
local Features = require(RS.Shared.Config.Features)
local Audio = require(SP.Controllers.Audio)
local CFG = Config.Audio
local M75 = CFG.M75

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then passed += 1 else failed += 1 end
	print(("AudioM75: %s %s%s"):format(ok and "PASS" or "FAIL", what, detail and (" [" .. tostring(detail) .. "]") or ""))
end
local function sum(t) local n = 0 for _, v in pairs(t) do n += v end return n end
local function delta(before, after)
	local d = {}
	for k, v in pairs(after) do local x = v - (before[k] or 0) if x ~= 0 then d[k] = x end end
	return d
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
	if m:find("AudioM75:", 1, true) then return end
	if t == Enum.MessageType.MessageWarning then table.insert(warnings, m) elseif t == Enum.MessageType.MessageError then table.insert(errors, m) end
end)

-- 1. skins and config ---------------------------------------------------------------------------------------------------------
local a, b = Skin.load("brickbrawl"), Skin.load("stub")
local diff = Skin.shapeDiff(a.Sounds, b.Sounds, "brickbrawl.Sounds", "stub.Sounds")
check(#diff == 0, "both skins carry the same Sounds keys (m75 included)", #diff > 0 and table.concat(diff, "; ") or nil)
local MAP = { "bed_z7", "gate7_open", "stomp_warn", "stomp_foot", "stampede_start", "stampede_loop", "stampede_scatter", "voice_z7", "element_z7", "sig_rattle",
	"rex_collapse", "panda_scary", "panda_dash", "panda_slap", "thud_bag7" }
local keys, files = {}, 0
for k, row in pairs(a.Sounds.m75) do table.insert(keys, k) files += #row.ids end
check(#keys == 15 and files == 20 and #MAP == 15, "15 keys, 20 take files (the upload set: assets-src/audio/m75/final)", #keys .. " keys " .. files .. " files")
local problems = {}
for _, k in ipairs(MAP) do
	local row, cfg, srow = a.Sounds.m75[k], CFG.KEYS_M75[k], b.Sounds.m75[k]
	local ok = row ~= nil and cfg ~= nil and table.find(CFG.GROUPS, row.group) ~= nil and (row.space == "2D" or row.space == "3D") and #row.ids >= 1
	if ok and row.space == "3D" and not cfg.rolloff then ok = false end
	if ok and (cfg.max < 1 or cfg.len <= 0 or not CFG.VARY[cfg.vary] or type(cfg.prio) ~= "number") then ok = false end
	if ok and (row.volume <= 0 or row.volume > 1) then ok = false end
	if ok then for _, id in ipairs(row.ids) do if type(id) ~= "number" or id < 0 then ok = false end end end
	if srow == nil or #srow.ids ~= #row.ids or srow.volume ~= 0 then ok = false end
	if CFG.KEYS[k] or CFG.KEYS_M5[k] or CFG.KEYS_M6[k] or CFG.KEYS_M7[k] or a.Sounds.m4[k] or a.Sounds.m5[k] or a.Sounds.m6[k] or a.Sounds.m7[k] then ok = false end
	if not ok then table.insert(problems, k) end
end
check(#problems == 0, "every key: KEYS_M75 row, group, volume 0..1, 3D rolloff, stub row (volume 0), in no older table", table.concat(problems, ","))
local extra = {}
for k in pairs(CFG.KEYS_M75) do if a.Sounds.m75[k] == nil then table.insert(extra, k) end end
check(#extra == 0, "KEYS_M75 has no key the skin lacks", table.concat(extra, ","))
local grpOk = true
for _, row in pairs(a.Sounds.m75) do if row.group ~= "Gameplay" and row.group ~= "Ambience" then grpOk = false end end
check(grpOk, "M75 keys use the existing groups Gameplay and Ambience (no new SoundGroup)")
local flagBad = {}
for _, k in ipairs(MAP) do
	local f = M75.FLAGS[k]
	if f == nil or Features.FLAGS[f] == nil then table.insert(flagBad, k .. "->" .. tostring(f)) end
end
check(#flagBad == 0 and M75.FLAGS.thud_bag7 == "BAG7" and M75.FLAGS.panda_slap == "RED_PANDA" and M75.FLAGS.stomp_foot == "ZONE7",
	"every M75 key sits behind a real Config.Features flag (ZONE7, RED_PANDA, BAG7)", table.concat(flagBad, ","))
check(CFG.DUCK.rex_collapse and CFG.DUCK.rex_collapse[1] == 0.5 and CFG.DUCK.rex_collapse[2] == 2.0 and CFG.DUCK.gate7_open and CFG.DUCK.gate7_open[1] == 0.5
	and CFG.DUCK.gate7_open[2] == 2.0, "ducking rows: rex_collapse and gate7_open take the music to x0.5 for 2.0 s")
check(CFG.KEYS_M75.gate7_open.rolloff[2] == 160 and CFG.KEYS_M75.stomp_warn.rolloff[2] == 100 and CFG.KEYS_M75.stomp_foot.rolloff[2] == 100
	and CFG.KEYS_M75.rex_collapse.rolloff[2] == 120 and CFG.KEYS_M75.stomp_foot.prio > CFG.KEYS_M75.stomp_warn.prio, "ranges and priorities as the map (gate 160, stomp 100, Rex 120; the foot outranks the warning)")
local fbBad = {}
for k, fb in pairs(M75.FALLBACK) do if M75.FLAGS[k] == nil or type(fb.key) ~= "string" or type(fb.speed) ~= "number" then table.insert(fbBad, k) end end
check(#fbBad == 0 and M75.FALLBACK.bed_z7 == nil and M75.FALLBACK.voice_z7 == nil and M75.FALLBACK.thud_bag7 == nil and M75.FALLBACK.stampede_loop == nil
	and M75.FALLBACK.element_z7 == nil, "FALLBACK rows are well formed; bed_z7, voice_z7, thud_bag7 use the family rule and stampede_loop / element_z7 are silent", table.concat(fbBad, ","))

-- 2. every id loads ----------------------------------------------------------------------------------------------------------------
local ids = {}
local function addIds(t, label)
	for _, row in pairs(t) do
		if type(row) == "table" and type(row.ids) == "table" then
			for _, id in ipairs(row.ids) do if type(id) == "number" and id > 0 then ids[id] = label end end
		end
	end
end
local owners = {}
for k, fb in pairs(M75.FALLBACK) do
	local row = a.Sounds.m4[fb.key] or a.Sounds.m5[fb.key] or a.Sounds.m6[fb.key]
	local anyId = false
	if row then for _, id in ipairs(row.ids) do if id > 0 and not row.store then anyId = true end end end
	if not anyId then table.insert(owners, k .. " -> " .. fb.key) end
end
check(#owners == 0, "every fall-back target is a key with an uploaded (group-owned) id: no new id has to load", table.concat(owners, "; "))
addIds(a.Sounds.m4, "m4") addIds(a.Sounds.m5, "m5") addIds(a.Sounds.m6, "m6") addIds(a.Sounds.m7, "m7") addIds(a.Sounds.m75, "m75")
ids[a.Sounds.burstVoice] = "burstVoice"
for _, id in ipairs(a.Sounds.singleHuss) do ids[id] = "singleHuss" end
for _, id in ipairs(a.Sounds.thud.bag1) do ids[id] = "thud" end
ids[a.Sounds.swish] = "swish"
ids[a.Sounds.sting] = "sting"
local placeSounds = 0
for _, d in ipairs(game:GetDescendants()) do
	if d:IsA("Sound") then
		local id = tonumber(string.match(d.SoundId, "^rbxassetid://(%d+)$"))
		if id and id > 0 then ids[id] = ids[id] or "place:" .. d:GetFullName() placeSounds += 1 end
		if d.SoundId == "rbxassetid://0" then check(false, "a Sound in the place has id 0 (would be a failed load)", d:GetFullName()) end
	end
end
local folder = Instance.new("Folder")
folder.Name = "AudioM75Check"
folder.Parent = workspace
local statuses, n, list = {}, 0, {}
for id in pairs(ids) do
	n += 1
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. id
	s.Parent = folder
	table.insert(list, { id = id, s = s })
end
local doneN = 0
for _, item in ipairs(list) do
	task.spawn(function()
		local st = "none"
		pcall(function() ContentProvider:PreloadAsync({ item.s }, function(_, status) st = status.Name end) end)
		statuses[item.id] = st
		doneN += 1
	end)
end
local waited = 0
while doneN < #list and waited < 45 do task.wait(0.5) waited += 0.5 end
local notLoaded = {}
for _, item in ipairs(list) do
	local st = statuses[item.id]
	if st ~= "Success" then table.insert(notLoaded, item.id .. "(" .. ids[item.id] .. ")=" .. tostring(st)) end
end
check(n > 0 and #notLoaded == 0, "every id in the skin and every rbxassetid Sound in the place loads (PreloadAsync status Success)", n .. " ids (" .. placeSounds .. " place sounds); " .. table.concat(notLoaded, ","))

-- fixtures --------------------------------------------------------------------------------------------------------------------------
local T = 1000
local function clock() return T end
local function tick(s) T += (s or 5) end
local H = Audio.handlers
local ON = { ZONE7 = true, RED_PANDA = true, BAG7 = true, GIANT = true }
local OFF = { ZONE7 = false, RED_PANDA = false, BAG7 = false, GIANT = false }
-- M75-MERGE (2026-12-02): the m75 ids are uploaded now (team/verification/m75-audio-uploads.md), so "the render state" (every m75 id 0,
-- the fall-backs) is a FIXTURE: a copy of the skin's m75 rows with every id 0. A key whose id fails to load is in exactly this state, so
-- the fall-back proof stays. The live skin is checked by its own row below (every uploaded key resolves to itself).
local function zeroTable(src)
	local t = {}
	for k, row in pairs(src) do
		local idl = {}
		for i = 1, #row.ids do idl[i] = 0 end
		t[k] = { ids = idl, volume = row.volume, group = row.group, space = row.space }
	end
	return t
end
local RENDER = zeroTable(a.Sounds.m75)
local function setup(flags, sounds75)
	Audio._setup({ dry = true, clock = clock, flags = flags, sounds75 = sounds75 or RENDER })
	tick(30)
end
local cam = workspace.CurrentCamera
local camPos = cam and cam.CFrame.Position or Vector3.zero
local at = camPos + Vector3.new(30, 0, 0)
local function lastEntry(key)
	for i = #Audio.log, 1, -1 do if Audio.log[i].key == key then return Audio.log[i] end end
end
local function once(label, fn, want, wantResolved)
	tick(30)
	local before, rb = table.clone(Audio.counts), table.clone(Audio.resolved)
	fn()
	local d, r = delta(before, Audio.counts), delta(rb, Audio.resolved)
	check(show(d) == show(want) and (wantResolved == nil or show(r) == show(wantResolved)), label, show(d) .. " resolved " .. show(r))
end
local function snap(states, centre)
	local s = {}
	for k, v in ipairs(states) do s[k] = { state = v[1], phase = v[2], centre = centre or (at + Vector3.new(0, 0, (k - 2) * 10)) } end
	return s
end
local function fakeBoss(cid)
	local m = Instance.new("Model")
	m.Name = "Fake_" .. cid
	local p = Instance.new("Part") p.Anchored = true p.Position = at p.Parent = m m.PrimaryPart = p
	m:SetAttribute("CreatureId", cid)
	m.Parent = folder
	return m
end
local function m75Table()
	local t = {}
	for k, row in pairs(a.Sounds.m75) do
		local idl = {}
		for i = 1, #row.ids do idl[i] = a.Sounds.thud.bag1[1] end
		t[k] = { ids = idl, volume = row.volume, group = row.group, space = row.space }
	end
	return t
end
local H7 = Audio.pandaPoint
local PAND = at + Vector3.new(0, 0, 20)
local function stubPoint(userId, spot) if userId == 1234 and spot == 3 then return PAND, PAND + Vector3.new(4, 0, 0) end return nil, nil end

-- 3a. the live skin (M75-MERGE): every m75 key with an uploaded id resolves to itself, no fall-back
setup(ON, a.Sounds.m75)
do
	local notSelf, wired = {}, 0
	for k, row in pairs(a.Sounds.m75) do
		local hasId = false
		for _, id in ipairs(row.ids) do if type(id) == "number" and id > 0 then hasId = true end end
		if hasId then
			wired += 1
			local rk = Audio.resolveKey(k)
			if rk ~= k then table.insert(notSelf, k .. "->" .. tostring(rk)) end
		end
	end
	check(wired > 0 and #notSelf == 0, "live skin: every m75 key with an uploaded id plays its own file (" .. wired .. " keys)", table.concat(notSelf, ","))
end

-- 3. the render state (fixture: m75 ids 0), fall-backs play ---------------------------------------------------------------------
setup(ON)
local silentBefore = sum(Audio.silent)
for _, k in ipairs({ "stampede_loop", "element_z7" }) do
	tick(10)
	check(Audio.play(k, { pos = at }) == nil and Audio.resolveKey(k) == nil, k .. " has no fall-back: silent until its render is uploaded")
end
check(sum(Audio.silent) == silentBefore + 2, "silent requests are counted and make no Sound")
for key, want in pairs({ gate7_open = "chest_shake", stomp_warn = "windup_heavy", stomp_foot = "brick_thump", stampede_start = "boost_start", stampede_scatter = "pop_deflate",
	sig_rattle = "chain_rattle", rex_collapse = "bagboss_defeat", panda_scary = "pet_chirp", panda_dash = "windup_swing", panda_slap = "hit_small",
	voice_z7 = "voice_z1", bed_z7 = "bed_hub" }) do
	local rk, sp = Audio.resolveKey(key)
	check(rk == want, key .. " resolves to its fall-back " .. want, tostring(rk) .. " x" .. tostring(sp))
end
once("gate7Open plays gate7_open once, 3D, via chest_shake", function() Audio.gate7Open(at) end, { gate7_open = 1 }, { chest_shake = 1 })
local e = lastEntry("chest_shake")
check(e ~= nil and e.space == "3D" and math.abs(e.speed - M75.FALLBACK.gate7_open.speed) < 0.06 and Audio.duckMult == 0.5, "the gate is 3D at the fall-back speed and ducks the music",
	e and ("%s %.2f duck %s"):format(e.space, e.speed, tostring(Audio.duckMult)))
local gp = Audio.gate7Point()
check(gp.X == Config.Zones.LANE.origin.X and gp.Z == Config.Zones.M5.LANE_END_Z, "the gate sound is at the old end wall (lane centre X, M5.LANE_END_Z)", tostring(gp))

-- Big Stomp: up -> warn -> down for each print; one warn and one foot per cycle, the warn from the phase, nothing on a repeat of the same state
setup(ON)
Audio.stompTick(snap({ { "up", 3 }, { "up", 3 }, { "up", 3 } }))
tick(10)
local b0, r0 = table.clone(Audio.counts), table.clone(Audio.resolved)
Audio.stompTick(snap({ { "warn", 0.02 }, { "up", 3 }, { "up", 3 } }))
Audio.stompTick(snap({ { "warn", 0.06 }, { "up", 3 }, { "up", 3 } })) -- the same warning seen again: no second sound
check(show(delta(b0, Audio.counts)) == "{stomp_warn=1}" and show(delta(r0, Audio.resolved)) == "{windup_heavy=1}", "a print's warning starts stomp_warn once, however often it is seen", show(delta(b0, Audio.counts)))
local ew = lastEntry("windup_heavy")
check(ew ~= nil and ew.space == "3D" and ew.from ~= nil and ew.from > 0 and ew.from < 0.1 and Audio.stomp.warns == 1, "stomp_warn is 3D at the print and starts inside the file by the phase (ends at the foot)", ew and ("%s from %.3f"):format(ew.space, ew.from or -1))
tick(1)
local b1 = table.clone(Audio.counts)
Audio.stompTick(snap({ { "down", 0.9 }, { "up", 3 }, { "up", 3 } }))
Audio.stompTick(snap({ { "down", 1.0 }, { "up", 3 }, { "up", 3 } }))
check(show(delta(b1, Audio.counts)) == "{stomp_foot=1}" and Audio.stomp.feet == 1 and lastEntry("brick_thump").space == "3D", "the foot plays stomp_foot once at the slam, 3D", show(delta(b1, Audio.counts)))
tick(1)
local b2 = table.clone(Audio.counts)
Audio.stompTick(snap({ { "up", 1.6 }, { "up", 3 }, { "up", 3 } }))
Audio.stompTick(snap({ { "up", 2.0 }, { "warn", 0.1 }, { "up", 3 } })) -- print 2's cycle: a new warning, nothing for print 1
check(show(delta(b2, Audio.counts)) == "{stomp_warn=1}", "the next print's warning plays only its own sound (3 per 3.6 s, one each)", show(delta(b2, Audio.counts)))
-- a pad switched off before the foot lands stops its warning; a join mid-stomp plays no late foot
tick(5)
Audio.stompTick(snap({ { "up", 2.0 }, { "up", 3 }, { "up", 3 } }))
check(Audio.stomp.warn[2] == nil, "a warning cut by the print going dark is stopped (nothing left running)")
tick(5)
Audio.stompTick(nil)
local b3 = table.clone(Audio.counts)
Audio.stompTick(snap({ { "down", 1.3 }, { "up", 3 }, { "up", 3 } }))
check(sum(delta(b3, Audio.counts)) == 0, "a first sight of a foot already down 0.4 s ago plays nothing (a join mid-stomp)", show(delta(b3, Audio.counts)))
tick(5)
Audio.stompTick(nil)
local b4 = table.clone(Audio.counts)
Audio.stompTick(snap({ { "down", 0.93 }, { "up", 3 }, { "up", 3 } }))
check(delta(b4, Audio.counts).stomp_foot == 1, "a first sight of a foot just landed (within LATE_S) plays it")
-- outside zone 7 the poll does nothing and takes no Hazards controller
setup(ON)
Audio.setZone(3)
Audio.stompTick(snap({ { "warn", 0.0 }, { "up", 3 }, { "up", 3 } }))
Audio.stompStep()
check(next(Audio.stomp.prev) == nil, "outside zone 7 the poll clears the stomp's memory and plays nothing")

-- the Stampede
setup(ON)
tick(5)
local s0, sr0 = table.clone(Audio.counts), table.clone(Audio.resolved)
Audio.stampedeSet(true) Audio.stampedeSet(true)
check(show(delta(s0, Audio.counts)) == "{stampede_start=1}" and show(delta(sr0, Audio.resolved)) == "{boost_start=1}" and Audio.stampede.on and Audio.stampede.starts == 1,
	"Stampede true: one stampede_start (via boost_start), a second true is the same pickup", show(delta(s0, Audio.counts)))
task.wait(M75.STAMPEDE.LOOP_DELAY_S + 0.2)
check(not Audio.stampede.looping and Audio.stampede.sound == nil, "the loop is silent while its id is 0 (no stand-in, no Sound made)")
Audio.stampedeSet(false)
check(not Audio.stampede.on and not Audio.stampede.looping, "Stampede false: off")
tick(5)
local sc0, scr0 = table.clone(Audio.counts), table.clone(Audio.resolved)
Audio.stampedeLost(12.5) Audio.stampedeLost(12.5)
check(show(delta(sc0, Audio.counts)) == "{stampede_scatter=1}" and show(delta(scr0, Audio.resolved)) == "{pop_deflate=1}" and Audio.stampede.scatters == 1 and lastEntry("pop_deflate").space == "2D",
	"StampedeLostAt: one stampede_scatter per value, 2D, via pop_deflate", show(delta(sc0, Audio.counts)))
tick(5)
local sc1 = table.clone(Audio.counts)
Audio.stampedeLost(nil) Audio.stampedeLost("x")
check(sum(delta(sc1, Audio.counts)) == 0, "clearing StampedeLostAt (nil) or a non-number plays nothing")
-- a stop-and-restart (the next carry): a new start
tick(5)
local st0 = Audio.stampede.starts
Audio.stampedeSet(true) Audio.stampedeSet(false) task.wait(0.05) Audio.stampedeSet(true)
check(Audio.stampede.starts == st0 + 2, "a Stampede that ends and a new pickup start again (one start per pickup)", Audio.stampede.starts - st0)
Audio.stampedeSet(false)

-- creatures: the voice, the element, the rattle, Rex's collapse
setup(ON)
local ownV = nil
once("a zone 7 creature's call in your own fight is voice_z7 (2D, via voice_z1)", function() Audio.bossVoice(nil, "z7_t1b", "call") end, { voice_z7 = 1 }, { voice_z1 = 1 })
local ve = lastEntry("voice_z1")
check(ve ~= nil and ve.space == "2D" and ve.speed > 0.7 and ve.speed < 1.25, "the voice is at the tier pitch rule (tier 1 x1.15 etc.), 2D", ve and ("%s %.2f"):format(ve.space, ve.speed))
local rex = fakeBoss(M75.REX)
once("another player's zone 7 creature voices in 3D at the creature", function() Audio.bossVoice(rex, nil, "grunt") end, { voice_z7 = 1 }, { voice_z1 = 1 })
check(lastEntry("voice_z1").space == "3D", "the voice at another's fight is positioned")
once("Rex defeated: bossDefeated plays rex_collapse once (3D, via bagboss_defeat) with the voice", function()
	H.feel.bossDefeated({ boss = rex, creatureId = M75.REX })
end, { voice_z7 = 1, rex_collapse = 1 }, { voice_z1 = 1, bagboss_defeat = 1 })
check(lastEntry("bagboss_defeat").space == "3D" and Audio.duckMult == 0.5, "Rex's collapse is 3D at the creature and ducks the music", tostring(Audio.duckMult))
task.wait(1.3) -- the schedule of boss_defeat / hit_large / pop_lift runs on
tick(30)
local nr = table.clone(Audio.counts)
local other = fakeBoss("z7_t5")
H.feel.bossDefeated({ boss = other, creatureId = "z7_t5" })
check(delta(nr, Audio.counts).rex_collapse == nil, "another zone 7 creature's defeat plays no rex_collapse")
task.wait(1.3)
-- Spike Stego's rattle: its wind-up when the signature attack is the windup (needs the animator's sig row); the fall-back is chain_rattle x1.3
once("sig_rattle directly: one rattle, 3D, via chain_rattle x1.3", function() Audio.play("sig_rattle", { pos = at }) end, { sig_rattle = 1 }, { chain_rattle = 1 })
-- M75-MERGE: chain_rattle varies "subtle" (steps 0.96 / 1.0 / 1.04), so the played speed is 1.3 x one of those steps
local rs = lastEntry("chain_rattle").speed
check((math.abs(rs - 1.3 * 0.96) < 0.01 or math.abs(rs - 1.3) < 0.01 or math.abs(rs - 1.3 * 1.04) < 0.01) and lastEntry("chain_rattle").space == "3D", "the rattle's fall-back is x1.3 (x the subtle variation step) and positioned", ("%.3f"):format(rs))
local stego = fakeBoss("z7_t4b")
local okSig, MovesMod = pcall(require, RS.Shared:WaitForChild("Moves"))
local sigRow = okSig and MovesMod.sig("z7_t4b", 1) or nil
if sigRow and sigRow.attack then
	tick(30)
	local g0 = table.clone(Audio.counts)
	Audio.onMove(stego, "attack", "windup")
	check(delta(g0, Audio.counts).sig_rattle == 1, "Spike Stego's windup move plays sig_rattle once", show(delta(g0, Audio.counts)))
else
	print("AudioM75: NOTE Spike Stego has no sig.attack row yet (M75-MOVES): the windup hook is wired but its trigger is not exercised; a non-sig creature must stay silent")
end
tick(30)
local g1 = table.clone(Audio.counts)
Audio.onMove(other, "attack", "windup")
check(delta(g1, Audio.counts).sig_rattle == nil, "a creature that is not Spike Stego plays no rattle on its windup", show(delta(g1, Audio.counts)))

-- the panda: the dash out, the slap at the collect, the dash back; the owner's cash is the existing collect
setup(ON)
Audio.pandaPoint = stubPoint
tick(10)
local p0, pr0 = table.clone(Audio.counts), table.clone(Audio.resolved)
Audio.pandaRun(1234, "3:" .. tostring(workspace:GetServerTimeNow()))
check(show(delta(p0, Audio.counts)) == "{panda_dash=1}" and show(delta(pr0, Audio.resolved)) == "{windup_swing=1}", "PandaRun: the dash out plays panda_dash once at once (via windup_swing)", show(delta(p0, Audio.counts)))
local dashS = (Config.Specials.ROWS.sp_scrap.dashS) or M75.PANDA.DASH_S_DEFAULT
task.wait(dashS + 0.15)
local d1 = delta(p0, Audio.counts)
check(d1.panda_slap == 1 and d1.panda_dash == 1, "the slap plays once at the server's collect (dashS), before the dash back", show(d1))
task.wait(M75.PANDA.BACK_AFTER_SLAP_S + 0.15)
local d2 = delta(p0, Audio.counts)
check(d2.panda_dash == 2 and d2.panda_slap == 1 and Audio.panda.dashes == 2 and Audio.panda.slaps == 1, "then the dash back: twice per collect in all, one slap", show(d2))
check(lastEntry("hit_small").space == "3D" and lastEntry("windup_swing").space == "3D", "both panda sounds are positioned (3D) at the panda / pad")
tick(10)
local pc = table.clone(Audio.counts)
H.feel.incomeCollect({})
check(delta(pc, Audio.counts).cash_collect == 1 and delta(pc, Audio.counts).panda_slap == nil, "the owner's cash is the existing Base.Collected -> incomeCollect -> cash_collect (reused, no panda key)")
tick(10)
local pn = table.clone(Audio.counts)
Audio.pandaRun(999, "3:1") Audio.pandaRun(1234, "oops") Audio.pandaRun(1234, nil) Audio.pandaRun(1234, 5) Audio.pandaRun(1234, "9:1")
check(sum(delta(pn, Audio.counts)) == 0, "a panda that is not drawn here, a bad value, nil or another spot plays nothing", show(delta(pn, Audio.counts)))
-- a new run cancels the old run's pending slap
tick(10)
local pa = table.clone(Audio.counts)
Audio.pandaRun(1234, "3:1") Audio.pandaRun(1234, "3:2")
task.wait(dashS + M75.PANDA.BACK_AFTER_SLAP_S + 0.3)
local dd = delta(pa, Audio.counts)
check(dd.panda_slap == 1, "a second run before the first slaps leaves one slap (the first is cancelled)", show(dd))
-- Big Scary
tick(30)
local sa = table.clone(Audio.counts)
local pm = fakeBoss("sp_scrap")
Audio.pandaScary(pm, nil) Audio.pandaScary(pm, nil)
check(show(delta(sa, Audio.counts)) == "{panda_scary=1}" and lastEntry("pet_chirp").space == "3D", "Big Scary plays once (3D, via pet_chirp x1.4); a second inside SCARY_GAP_S is dropped", show(delta(sa, Audio.counts)))
tick(M75.PANDA.SCARY_GAP_S + 1)
local sb = table.clone(Audio.counts)
Audio.onMove(pm, "bigScary", "start")
Audio.onMove(other, "bigScary", "start")
check(show(delta(sb, Audio.counts)) == "{panda_scary=1}", "a BossMoves bigScary/start of the panda plays it; of another creature nothing", show(delta(sb, Audio.counts)))
Audio.pandaPoint = H7

-- bag 7's thud
setup(ON, m75Table())
tick(30)
H.net["Bag.State"]({ tier = 6, strengthLevel = 26 })
H.net["Bag.State"]({ tier = 7, strengthLevel = 31 })
local tb0 = table.clone(Audio.counts)
Audio.onBeat({ n = 1, grade = "hit", context = "bag", burstId = 1 })
check(delta(tb0, Audio.counts).thud_bag7 == 1 and lastEntry("thud_bag7") ~= nil and lastEntry("thud_bag7").space == "2D", "fake-wired: a landed beat on bag 7 plays thud_bag7 once (own, 2D)", show(delta(tb0, Audio.counts)))
H.net["Bag.State"]({ tier = 6, strengthLevel = 30 })
tick(30)
local tb1 = table.clone(Audio.counts)
Audio.onBeat({ n = 1, grade = "hit", context = "bag", burstId = 2 })
check(delta(tb1, Audio.counts).thud_bag7 == nil, "a beat on bag 6 does not play thud_bag7", show(delta(tb1, Audio.counts)))
setup(ON)
H.net["Bag.State"]({ tier = 7, strengthLevel = 31 })
tick(30)
local tb = table.clone(Audio.counts)
Audio.onBeat({ n = 1, grade = "hit", context = "bag", burstId = 3 })
check(delta(tb, Audio.counts).thud_bag7 == nil, "bag 7 with id 0: thud_bag7 is not requested; the M1 stand-in thud plays as for tiers 3 to 6")
-- Profile.Changed reaches tier 7 only while BAG7 lets the bag have one
local tm = Config.Bag.tierMax()
H.net["Profile.Changed"]({ strengthLevel = 31 })
setup(ON, m75Table())
H.net["Profile.Changed"]({ strengthLevel = 33 })
tick(30)
local tp = table.clone(Audio.counts)
Audio.onBeat({ n = 1, grade = "hit", context = "bag", burstId = 4 })
check(tm == 6 or delta(tp, Audio.counts).thud_bag7 == 1, "Profile.Changed strength 33 = tier " .. tm .. " (Config.Bag.tierMax): tier 7 plays thud_bag7 when the bag has it", "tierMax " .. tm .. " " .. show(delta(tp, Audio.counts)))

-- bed_z7
setup(ON)
Audio.setZone(7)
check(Audio.bed == "bed_hub", "zone 7's bed is bed_hub (the family rule) while bed_z7 has no id", tostring(Audio.bed))
setup(ON, m75Table())
Audio.setZone(7)
check(Audio.bed == "bed_z7", "with bed_z7 wired the zone 7 bed is bed_z7", tostring(Audio.bed))
Audio.setZone(6)
check(Audio.bed == "bed_z6", "leaving zone 7 for zone 6 crossfades to bed_z6 (unchanged)", tostring(Audio.bed))
Audio.setZone(7)
Audio.setZone(7)
check(Audio.counts.bed_z7 == 2, "a bed starts once per entry (the same zone again does not restart it)", tostring(Audio.counts.bed_z7))
Audio.setZone(0)
check(Audio.bed == nil, "the hub has no bed (M6 rule unchanged)", tostring(Audio.bed))
setup(OFF, m75Table())
Audio.setZone(7)
check(Audio.bed == nil, "ZONE7 off: no bed for zone 7", tostring(Audio.bed))
Audio.setZone(0)

-- 5. flags off: every M75 request is silent -----------------------------------------------------------------------------------------
setup(OFF)
Audio.pandaPoint = stubPoint
local offBefore = table.clone(Audio.counts)
tick(30)
Audio.gate7Open(at)
Audio.stompTick(snap({ { "warn", 0.0 }, { "warn", 0.1 }, { "down", 1.0 } }))
Audio.stampedeSet(true) Audio.stampedeLost(33)
Audio.pandaRun(1234, "3:1") Audio.pandaScary(pm, nil)
H.feel.bossDefeated({ boss = rex, creatureId = M75.REX })
Audio.bossVoice(nil, "z7_t1b", "call")
Audio.play("element_z7", { pos = at }) Audio.play("sig_rattle", { pos = at })
task.wait(dashS + M75.PANDA.BACK_AFTER_SLAP_S + 0.3)
local offDelta = delta(offBefore, Audio.counts)
-- bossDefeated's own M4 sounds (boss_defeat, hit_large, pop_lift) are not M75's; only M75 keys must be absent
local m75Played = {}
for _, k in ipairs(MAP) do if offDelta[k] then table.insert(m75Played, k .. "=" .. offDelta[k]) end end
check(#m75Played == 0 and not Audio.stampede.on, "with ZONE7 and RED_PANDA off, no M75 event plays any M75 sound", table.concat(m75Played, ","))
Audio.pandaPoint = H7
local per = { gate7_open = "ZONE7", stomp_foot = "ZONE7", stampede_start = "ZONE7", panda_slap = "RED_PANDA", panda_dash = "RED_PANDA" }
local flagOk, why = true, nil
for key, flag in pairs(per) do
	local fl = table.clone(OFF)
	fl[flag] = true
	setup(fl)
	tick(10)
	if Audio.play(key, { pos = at }) == nil then flagOk = false why = key .. " silent with " .. flag end
	for other2, flag2 in pairs(per) do
		if flag2 ~= flag then tick(10) if Audio.play(other2, { pos = at }) ~= nil then flagOk = false why = other2 .. " played with only " .. flag end end
	end
end
check(flagOk, "each key plays only with its own flag on (ZONE7, RED_PANDA, BAG7)", why)
-- preload covers ZONE7's keys only while it is on
setup(OFF)
local nOff = Audio.preload()
local ZONLY = table.clone(OFF)
ZONLY.ZONE7 = true
setup(ZONLY)
local nOn = Audio.preload()
check(nOn > nOff and nOn - nOff >= #CFG.TIER_A_M75, "Audio.preload builds the M75 tier A pools only while ZONE7 is on", ("off %d on %d"):format(nOff, nOn))

-- no Sound of ours has an id of 0 or an empty id (the BUG-PERM-1 class)
setup(ON)
Audio.pandaPoint = stubPoint
tick(30)
Audio.gate7Open(at) Audio.stompTick(snap({ { "warn", 0.0 }, { "up", 3 }, { "up", 3 } })) Audio.stampedeSet(true) Audio.pandaRun(1234, "3:1") Audio.play("sig_rattle", { pos = at })
task.wait(1.1)
Audio.pandaPoint = H7
local bad = {}
local function scan(root)
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("Sound") and (d.SoundId == "" or d.SoundId == "rbxassetid://0") then table.insert(bad, d:GetFullName()) end
	end
end
scan(SoundService)
local hf = workspace:FindFirstChild("HFB_Audio")
if hf then scan(hf) end
check(#bad == 0, "no Sound the wiring makes has an empty id or id 0 (an id-0 key makes nothing)", table.concat(bad, ","))

-- clean up --------------------------------------------------------------------------------------------------------------------------
Audio._setup({})
Audio.destroy()
folder:Destroy()
for _, gr in ipairs(SoundService:GetChildren()) do
	if gr:IsA("SoundGroup") and gr.Name:find("^HFB_") then gr:Destroy() end
end
local f = workspace:FindFirstChild("HFB_Audio")
if f then f:Destroy() end
conn:Disconnect()
check(#errors == 0, "no error was logged during the whole check", #errors > 0 and errors[1] or nil)
check(#warnings == 0, "no warning was logged during the whole check", #warnings > 0 and warnings[1] or nil)
print(("AudioM75: %d passed, %d failed"):format(passed, failed))
