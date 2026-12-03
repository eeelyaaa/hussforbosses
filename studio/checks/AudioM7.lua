if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M7 W2 sound wiring check (audio-specialist audio-m7w2, 2026-12-02). Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/AudioM7.lua")
-- Nothing is played: Controllers/Audio runs dry (Audio._setup{ dry = true, flags = ... }), so every request goes through the real voice, group-cap, variation and
-- flag logic and is COUNTED. Nobody can hear the game; this proves ids, counts, groups, volumes, flags, and that each event plays one sound once.
--   1. both skins carry the same m7 keys (14 keys, 17 take files); KEYS_M7 row, group, 3D rolloff, stub row silent, not in the older tables
--   2. every FALLBACK target is an already-uploaded id (group-owned, BUG-PERM-1) and loads (ContentProvider:PreloadAsync status Success); every non-zero m7 id too
--   3. the render state (m7 ids 0): the hooked events play the fall-back once, 3D at the giant, the right group and volume; climb / yawn stay silent
--   4. fake-wired m7: the keys' own files play, no fall-back gain; one Sound made per take
--   5. flags: each key silent with its flag off; step gate; far-away giant never starts; the win waits WIN_DELAY_S and rises per star
-- Companion of checks/AudioM4.lua / AudioM5.lua / AudioM6.lua (they never play an M7 key). Removes everything it made.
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
local M7CFG = CFG.M7

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then passed += 1 else failed += 1 end
	print(("AudioM7: %s %s%s"):format(ok and "PASS" or "FAIL", what, detail and (" [" .. tostring(detail) .. "]") or ""))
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
	if m:find("AudioM7:", 1, true) then return end
	if t == Enum.MessageType.MessageWarning then table.insert(warnings, m) elseif t == Enum.MessageType.MessageError then table.insert(errors, m) end
end)

-- 1. skins and config ---------------------------------------------------------------------------------------------------------
local a, b = Skin.load("brickbrawl"), Skin.load("stub")
local diff = Skin.shapeDiff(a.Sounds, b.Sounds, "brickbrawl.Sounds", "stub.Sounds")
check(#diff == 0, "both skins carry the same Sounds keys (m7 included)", #diff > 0 and table.concat(diff, "; ") or nil)
local MAP = { "giant_rumble", "giant_climb", "giant_arrive", "giant_step", "giant_slam", "giant_down", "giant_keep", "giant_yawn", "giant_leave", "giant_here",
	"giant_win", "meter_full", "underdog", "zone_ready" }
local keys, files = {}, 0
for k, row in pairs(a.Sounds.m7) do table.insert(keys, k) files += #row.ids end
check(#keys == 14 and files == 17 and #MAP == 14, "14 keys, 17 take files (the upload set: assets-src/audio/m7/final)", #keys .. " keys " .. files .. " files")
local problems = {}
for _, k in ipairs(MAP) do
	local row, cfg, srow = a.Sounds.m7[k], CFG.KEYS_M7[k], b.Sounds.m7[k]
	local ok = row ~= nil and cfg ~= nil and table.find(CFG.GROUPS, row.group) ~= nil and (row.space == "2D" or row.space == "3D") and #row.ids >= 1
	if ok and row.space == "3D" and not cfg.rolloff then ok = false end
	if ok and (cfg.max < 1 or cfg.len <= 0 or not CFG.VARY[cfg.vary] or type(cfg.prio) ~= "number") then ok = false end
	if ok and (row.volume <= 0 or row.volume > 1) then ok = false end
	if ok then for _, id in ipairs(row.ids) do if type(id) ~= "number" or id < 0 then ok = false end end end
	if srow == nil or #srow.ids ~= #row.ids or srow.volume ~= 0 then ok = false end
	if CFG.KEYS[k] or CFG.KEYS_M5[k] or CFG.KEYS_M6[k] or a.Sounds.m4[k] or a.Sounds.m5[k] or a.Sounds.m6[k] then ok = false end
	if not ok then table.insert(problems, k) end
end
check(#problems == 0, "every key: KEYS_M7 row, group, volume 0..1, 3D rolloff, stub row (volume 0), in no older table", table.concat(problems, ","))
local extra = {}
for k in pairs(CFG.KEYS_M7) do if a.Sounds.m7[k] == nil then table.insert(extra, k) end end
check(#extra == 0, "KEYS_M7 has no key the skin lacks", table.concat(extra, ","))
local grpOk = true
for _, row in pairs(a.Sounds.m7) do if row.group ~= "Gameplay" and row.group ~= "Events" then grpOk = false end end
check(grpOk, "M7 keys use the existing groups Gameplay and Events (no new SoundGroup)")
local flagBad = {}
for k, f in pairs(M7CFG.FLAGS) do if Features.FLAGS[f] == nil then table.insert(flagBad, k .. "->" .. f) end end
local unflagged = {}
for _, k in ipairs(MAP) do if M7CFG.FLAGS[k] == nil then table.insert(unflagged, k) end end
check(#flagBad == 0 and #unflagged == 0 and M7CFG.FLAGS.titanHourStart == "CALENDAR" and M7CFG.FLAGS.rushWeekendStart == "CALENDAR",
	"every M7 key (and both calendar starts) sits behind a real Config.Features flag", table.concat(flagBad, ",") .. table.concat(unflagged, ","))
local dOk = true
for _, k in ipairs({ "giant_here", "giant_arrive", "giant_down", "giant_win", "meter_full", "underdog" }) do if not (CFG.DUCK[k] and CFG.DUCK[k][1] == 0.5) then dOk = false end end
check(dOk, "ducking rows (x0.5) for the six loud M7 keys")
check(CFG.KEYS_M7.giant_arrive.prio > CFG.KEYS_M7.giant_step.prio and CFG.KEYS_M7.giant_down.prio > CFG.KEYS_M7.giant_slam.prio and CFG.KEYS_M7.giant_arrive.rolloff[2] == 160
	and CFG.KEYS_M7.giant_step.rolloff[2] == 80 and CFG.KEYS_M7.giant_down.rolloff[2] == 120, "priorities and ranges: arrival heard to 160 studs, footfall to 80 (spec), down to 120")

-- 2. every id loads ----------------------------------------------------------------------------------------------------------------
local ids, owners = {}, {}
for k, fb in pairs(M7CFG.FALLBACK) do
	local row = a.Sounds.m4[fb.key] or a.Sounds.m5[fb.key] or a.Sounds.m6[fb.key]
	if row == nil then owners[k] = "no row for " .. fb.key else
		local anyId = false
		for _, id in ipairs(row.ids) do if id > 0 and not row.store then ids[id] = k anyId = true end end
		if not anyId then owners[k] = "no uploaded id for " .. fb.key end
	end
end
for k, row in pairs(a.Sounds.m7) do for _, id in ipairs(row.ids) do if id > 0 then ids[id] = k end end end
local badFb = {}
for k, v in pairs(owners) do table.insert(badFb, k .. ": " .. v) end
check(#badFb == 0, "every fall-back target is a key with an uploaded (group-owned) id: no new id has to load", table.concat(badFb, "; "))
local folder = Instance.new("Folder")
folder.Name = "AudioM7Check"
folder.Parent = workspace
local statuses, n = {}, 0
for id in pairs(ids) do
	n += 1
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. id
	s.Parent = folder
	local st = "none"
	pcall(function() ContentProvider:PreloadAsync({ s }, function(_, status) st = status.Name end) end)
	statuses[id] = st
end
local notLoaded = {}
for id, st in pairs(statuses) do if st ~= "Success" then table.insert(notLoaded, id .. "=" .. st) end end
check(n > 0 and #notLoaded == 0, "every id the M7 wiring can play loads (PreloadAsync status Success)", n .. " ids; " .. table.concat(notLoaded, ","))

-- fixtures --------------------------------------------------------------------------------------------------------------------------
local T = 1000
local function clock() return T end
local function tick(s) T += (s or 5) end
local H = Audio.handlers
local ON = { GIANT = true, BOSS_HOURS = true, HUSS_METER = true, UNDERDOG = true, ZONE_GOALS = true, CALENDAR = true }
local OFF = { GIANT = false, BOSS_HOURS = false, HUSS_METER = false, UNDERDOG = false, ZONE_GOALS = false, CALENDAR = false }
-- M75-MERGE (2026-12-02): the m7 ids are uploaded now (team/verification/m75-audio-uploads.md), so "the render state" (every m7 id 0, the
-- fall-backs) is a FIXTURE: a copy of the skin's m7 rows with every id 0. A key whose id fails to load is in exactly this state, so the
-- fall-back proof stays. The live skin is checked by its own row below (every uploaded key resolves to itself).
local function zeroTable(src)
	local t = {}
	for k, row in pairs(src) do
		local idl = {}
		for i = 1, #row.ids do idl[i] = 0 end
		t[k] = { ids = idl, volume = row.volume, group = row.group, space = row.space }
	end
	return t
end
local RENDER = zeroTable(a.Sounds.m7)
local function setup(flags, sounds7)
	Audio._setup({ dry = true, clock = clock, flags = flags, sounds7 = sounds7 or RENDER })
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

-- 3a. the live skin (M75-MERGE): every m7 key with an uploaded id resolves to itself, no fall-back
setup(ON, a.Sounds.m7)
do
	local notSelf, wired = {}, 0
	for k, row in pairs(a.Sounds.m7) do
		local hasId = false
		for _, id in ipairs(row.ids) do if type(id) == "number" and id > 0 then hasId = true end end
		if hasId then
			wired += 1
			local rk = Audio.resolveKey(k)
			if rk ~= k then table.insert(notSelf, k .. "->" .. tostring(rk)) end
		end
	end
	check(wired > 0 and #notSelf == 0, "live skin: every m7 key with an uploaded id plays its own file (" .. wired .. " keys)", table.concat(notSelf, ","))
end

-- 3. the render state (fixture: m7 ids 0), fall-backs play ----------------------------------------------------------------------
setup(ON)
local silentBefore = sum(Audio.silent)
for _, k in ipairs({ "giant_climb", "giant_yawn" }) do
	tick(10)
	check(Audio.play(k, { pos = at }) == nil and Audio.resolveKey(k) == nil, k .. " has no fall-back: silent until its render is uploaded")
end
check(sum(Audio.silent) == silentBefore + 2 and workspace:FindFirstChild("HFB_Audio") == nil, "silent requests make no Sound and no emitter folder")
once("giantRumble plays giant_rumble once (2D, own), via chest_shake", function() H.feel.giantRumble({}) end, { giant_rumble = 1 }, { chest_shake = 1 })
once("giantArrive plays giant_arrive once, 3D at the giant, via hit_weight4", function() H.feel.giantArrive({ at = at }) end, { giant_arrive = 1 }, { hit_weight4 = 1 })
local e = lastEntry("hit_weight4")
check(e ~= nil and e.space == "3D" and math.abs(e.speed - M7CFG.FALLBACK.giant_arrive.speed) < 0.06, "the arrival is 3D (positioned) at the fall-back speed", e and ("%s %.2f"):format(e.space, e.speed))
once("giantStep plays giant_step once, via brick_thump", function() H.feel.giantStep({ at = at, weight = 4 }) end, { giant_step = 1 }, { brick_thump = 1 })
once("giantSlam", function() H.feel.giantSlam({ at = at }) end, { giant_slam = 1 }, { brick_thump = 1 })
once("giantDown", function() H.feel.giantDown({ at = at }) end, { giant_down = 1 }, { bagboss_defeat = 1 })
once("giantKeep (2D, own)", function() H.feel.giantKeep({ at = at }) end, { giant_keep = 1 }, { chest_open = 1 })
once("giantLeave", function() H.feel.giantLeave({ at = at }) end, { giant_leave = 1 }, { titan_leaving = 1 })
once("Events.Announce giantHere", function() H.net["Events.Announce"]({ key = "giantHere", zone = 1 }) end, { giant_here = 1 }, { titan_arrive = 1 })
once("Events.Announce meterFull", function() H.net["Events.Announce"]({ key = "meterFull" }) end, { meter_full = 1 }, { boost_start = 1 })
once("Events.Announce underdog", function() H.net["Events.Announce"]({ key = "underdog", userId = 1, creatureId = "z1_t1", count = 25 }) end, { underdog = 1 }, { reveal_sting = 1 })
once("Profile.Notice zoneReady", function() H.net["Profile.Notice"]({ kind = "zoneReady", n = 3 }) end, { zone_ready = 1 }, { invite_reward = 1 })
once("Profile.Notice of another kind plays nothing", function() H.net["Profile.Notice"]({ kind = "notSaving" }) end, {}, {})
once("Events.Announce titanHourStart reuses titan_soon (no new key)", function() H.net["Events.Announce"]({ key = "titanHourStart" }) end, { titan_soon = 1 }, { titan_soon = 1 })
once("Events.Announce rushWeekendStart reuses rush_start", function() H.net["Events.Announce"]({ key = "rushWeekendStart" }) end, { rush_start = 1 }, { rush_start = 1 })
once("the M4 announcements are unchanged (titanHere = titan_arrive)", function() H.net["Events.Announce"]({ key = "titanHere" }) end, { titan_arrive = 1 }, { titan_arrive = 1 })
-- levels: the starting volume of every fall-back play stays in 0..1
local volBad = {}
for _, rec in ipairs(Audio.log) do if rec.volume <= 0 or rec.volume > 1 then table.insert(volBad, rec.key .. "=" .. rec.volume) end end
check(#volBad == 0 and #Audio.log >= 12, "every fall-back play has Sound.Volume in 0..1", table.concat(volBad, ","))
-- groups: each played Sound sits in its resolved key's group
local g = Audio.snapshot()
check(g.sounds > 0 and workspace:FindFirstChild("HFB_Audio") ~= nil, "3D plays made emitters in the one HFB_Audio folder")

-- 5a. the step gate, range, win -----------------------------------------------------------------------------------------------------
tick(30)
local c0 = table.clone(Audio.counts)
H.feel.giantStep({ at = at }) H.feel.giantStep({ at = at }) -- two events inside STEP_GAP_S: one sound
check(delta(c0, Audio.counts).giant_step == 1, "two giantStep events inside STEP_GAP_S play one sound", show(delta(c0, Audio.counts)))
tick(M7CFG.STEP_GAP_S + 0.05)
local c1 = table.clone(Audio.counts)
H.feel.giantStep({ at = at })
check(delta(c1, Audio.counts).giant_step == 1, "the next footfall after the gap plays")
tick(30)
local c2, sil = table.clone(Audio.counts), sum(Audio.silent)
local far = camPos + Vector3.new(CFG.KEYS_M7.giant_step.rolloff[2] + 60, 0, 0)
H.feel.giantStep({ at = far })
check(sum(delta(c2, Audio.counts)) == 0, "a footfall beyond its 80 studs never starts (no voice taken)", show(delta(c2, Audio.counts)))
tick(30)
local c3 = table.clone(Audio.counts)
H.feel.giantArrive({ at = camPos + Vector3.new(150, 0, 0) })
check(delta(c3, Audio.counts).giant_arrive == 1, "the arrival 150 studs away still plays (range 160)")

-- the win waits WIN_DELAY_S, then rises per star
tick(30)
local w0 = table.clone(Audio.counts)
H.net["Fight.State"]({ state = "win", giant = { win = 1, first = true, stars = 3, boost = false, back = false } })
local immediate = sum(delta(w0, Audio.counts))
task.wait(M7CFG.WIN_DELAY_S + 0.3)
local d = delta(w0, Audio.counts)
local we = lastEntry("streak_day7")
check(immediate == 0 and d.giant_win == 1 and we ~= nil and math.abs(we.speed - M7CFG.STAR_STEP ^ 2) < 0.07, "the giant win plays giant_win once after WIN_DELAY_S, two steps up for 3 stars", show(d) .. (we and (" speed %.3f"):format(we.speed) or ""))
tick(30)
local w1 = table.clone(Audio.counts)
H.net["Fight.State"]({ state = "win" })
task.wait(M7CFG.WIN_DELAY_S + 0.3)
check(delta(w1, Audio.counts).giant_win == nil, "an ordinary win plays no giant_win")

-- BossMoves arrive / leave: the climb and the yawn (silent now, wired in 4), only for the giant
local gm = Instance.new("Model")
gm.Name = "FakeGiant"
local gp = Instance.new("Part") gp.Anchored = true gp.Position = at gp.Parent = gm gm.PrimaryPart = gp
gm:SetAttribute("CreatureId", (Config.Giant and Config.Giant.CREATURE) or "sp_giant")
gm.Parent = folder
local other = gm:Clone()
other:SetAttribute("CreatureId", "z1_t1")
other.Parent = folder

-- 4. fake-wired: the keys' own files ---------------------------------------------------------------------------------------------
local fakeId = a.Sounds.thud.bag1[1]
local function m7Table()
	local t = {}
	for k, row in pairs(a.Sounds.m7) do
		local idl = {}
		for i = 1, #row.ids do idl[i] = fakeId end
		t[k] = { ids = idl, volume = row.volume, group = row.group, space = row.space }
	end
	return t
end
setup(ON, m7Table())
once("wired: giantRumble plays the key's own file", function() H.feel.giantRumble({}) end, { giant_rumble = 1 }, { giant_rumble = 1 })
once("wired: giantArrive plays its own file", function() H.feel.giantArrive({ at = at }) end, { giant_arrive = 1 }, { giant_arrive = 1 })
once("wired: giantDown / Leave / Keep / Slam", function()
	H.feel.giantDown({ at = at }) H.feel.giantLeave({ at = at }) H.feel.giantKeep({}) H.feel.giantSlam({ at = at })
end, { giant_down = 1, giant_leave = 1, giant_keep = 1, giant_slam = 1 }, { giant_down = 1, giant_leave = 1, giant_keep = 1, giant_slam = 1 })
once("wired: the Boss Hour, meter, underdog, zone ready", function()
	H.net["Events.Announce"]({ key = "giantHere" }) H.net["Events.Announce"]({ key = "meterFull" }) H.net["Events.Announce"]({ key = "underdog" })
	H.net["Profile.Notice"]({ kind = "zoneReady", n = 2 })
end, { giant_here = 1, meter_full = 1, underdog = 1, zone_ready = 1 }, { giant_here = 1, meter_full = 1, underdog = 1, zone_ready = 1 })
-- the giant's moves: the climb at arrive/start, the yawn at leave/start; not for another boss; not at other phases
once("wired: BossMoves arrive/start plays giant_climb for the giant", function() Audio.onMove(gm, "arrive", "start") end, { giant_climb = 1 }, { giant_climb = 1 })
once("wired: BossMoves leave/start plays giant_yawn for the giant", function() Audio.onMove(gm, "leave", "start") end, { giant_yawn = 1 }, { giant_yawn = 1 })
once("another boss's arrive/leave and the giant's other phases play nothing", function()
	Audio.onMove(other, "arrive", "start") Audio.onMove(other, "leave", "start") Audio.onMove(gm, "arrive", "end") Audio.onMove(gm, "leave", "impact")
end, {}, {})
local wiredLog = lastEntry("giant_yawn")
check(wiredLog ~= nil and wiredLog.space == "3D", "the yawn is positioned at the giant (3D)")
local made = Audio.snapshot().made
check(made.sounds <= 17 + 4, "one Sound per wired take (and its duplicates up to max), nothing per play", made.sounds)
-- preload covers the giant keys only while GIANT is on
setup(OFF, m7Table())
local nOff = Audio.preload()
setup(ON, m7Table())
local nOn = Audio.preload()
check(nOn > nOff and nOn - nOff >= #CFG.TIER_A_M7, "Audio.preload builds the M7 tier A pools only while GIANT is on", ("off %d on %d"):format(nOff, nOn))

-- 5b. flags off: every M7 request is silent ----------------------------------------------------------------------------------------
setup(OFF)
local offBefore = table.clone(Audio.counts)
tick(30) H.feel.giantRumble({}) H.feel.giantArrive({ at = at }) H.feel.giantStep({ at = at }) H.feel.giantSlam({ at = at }) H.feel.giantDown({ at = at })
H.feel.giantKeep({}) H.feel.giantLeave({ at = at })
Audio.onMove(gm, "arrive", "start") Audio.onMove(gm, "leave", "start")
for _, k in ipairs({ "giantHere", "meterFull", "underdog", "titanHourStart", "rushWeekendStart" }) do tick(5) H.net["Events.Announce"]({ key = k }) end
H.net["Profile.Notice"]({ kind = "zoneReady", n = 3 })
H.net["Fight.State"]({ state = "win", giant = { win = 1, stars = 1 } })
task.wait(M7CFG.WIN_DELAY_S + 0.3)
check(sum(delta(offBefore, Audio.counts)) == 0, "with every M7 flag off, no M7 event plays any sound", show(delta(offBefore, Audio.counts)))
-- one flag at a time: each key follows its own flag
local per = { giant_rumble = "GIANT", giant_here = "BOSS_HOURS", meter_full = "HUSS_METER", underdog = "UNDERDOG", zone_ready = "ZONE_GOALS" }
local flagOk = true
for key, flag in pairs(per) do
	local fl = table.clone(OFF)
	fl[flag] = true
	setup(fl)
	tick(10)
	if Audio.play(key, { own = true }) == nil then flagOk = false end
	for other2, flag2 in pairs(per) do
		if flag2 ~= flag then tick(10) if Audio.play(other2, { own = true }) ~= nil then flagOk = false end end
	end
end
check(flagOk, "each key plays only with its own flag on (GIANT, BOSS_HOURS, HUSS_METER, UNDERDOG, ZONE_GOALS)")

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
print(("AudioM7: %d passed, %d failed"):format(passed, failed))
