--!nonstrict
-- Controllers/Audio (M1-13, audio-specialist; M4-05, scripter-sound). The player's sounds.
--
-- M1 (kept exactly; the manager's huss recordings and their timing are untouched):
--   * ONE F voice per burst: a pool of two Sounds created once and preloaded; playBurst(grade) is called by BurstClock in the same
--     frame as t0 and calls Play() at once. PlaybackSpeed is 1.0 and never changed (fatigue and Auto Punch change Volume only).
--   * A refused tap fades F over 30 ms, Run or knockdown over 40 ms. Perfect: the sting at the same instant as F (M4: the
--     `perfect_sting` key when wired, else the M1 stand-in); the three thuds 2 dB louder. A thud on every beat that touches.
--   * Audio.singleHuss(): strict alternation 02 A / 01 A, 01 A at x singleHuss01Gain.
--   * Groups "Burst" and "Effects" (M1-04), now inside "Gameplay".
-- M4 (team/requirements/m4-sound-map.md, 83 keys; ids etc. in Skin.Sounds.m4, numbers in Config.Audio):
--   Audio.play(key, opts?) -> Sound?      the play-by-key API. opts = { pos = Vector3? (3D at that point), speed = x, db = dB, gain = x,
--                                         take = n, own = bool }. Returns nil (silently) when the key has no wired id (id 0), when
--                                         its voices are all busy (counted in Audio.dropped) or when a higher-priority sound holds
--                                         the group's voices. Never an error, never a warning, never an Instance for an id 0.
--   Audio.setVolumes(music, effects)      Settings sliders: Music and Ambience groups <- music, UI, Gameplay, Pets, Events <- effects.
--   Audio.duck(name, mult, hold?) / Audio.release(name)   Music ducking (the lowest running multiplier wins; Ambience never).
--   Audio.setZone(z)                      ambience bed by zone (0 = hub), crossfade; driven by ZoneLighting.onZone.
--   Audio.snapshot()                      counts, dropped, instances, ducks, groups (for checks).
--   Audio._setup{ dry, sounds } / Audio.handlers   test seams (below).
-- Voices: every key has a small pool of Sounds built once (tier A at start and preloaded; the rest on first use and loaded then), one
-- Sound per take, duplicated up to the key's `max`; a play takes an idle one, so nothing is created per play at steady state.
-- A voice is busy for its length (TimeLength, else Config.Audio.KEYS[key].len) / PlaybackSpeed. A group has a voice cap (UI 3,
-- Gameplay 8): a higher-priority key takes over the lowest running voice, else the new sound is dropped. Space: a key whose skin row says
-- 3D plays from a pooled invisible Part (linear rolloff min / max studs); 2D keys play from their SoundGroup.
-- Subscribed from here (nothing edits the others): Feel.onEvent, BossMoves.onMove, BurstClock.onBeat, Fight.State / Heart, Bag.State,
-- Profile.Changed, Events.Announce, Offline.Result, Shop.Grant / SpinResult, Upgrades.State, Carry.State, Kit.onSound,
-- ZoneLighting.onZone, Settings.onChange. Ids come only through Shared/Skin (Skin.Sounds, Skin.assetUrl).
-- M5 (M5-S-2, team/requirements/m5-sound-map.md, 32 more keys in Skin.Sounds.m5 / Config.Audio.KEYS_M5, same play path; id 0 = silent):
--   FightEvents windup / countered / hit / moved / ended (the wind-up riser meets strikeAt: Audio.windupPlan; counter sting + stagger; strike hit +
--   heart_break / heart_last), BossMoves for another player's wind-up and stagger (3D), the bag boss's thump and defeat, Kit kinds tab / tick / pop /
--   badge / celebrate / reveal / chest_shake / chest_open / stamp / rebirth / zone_card / tut_step / tut_done, Zones.Entered, Rewards.Result,
--   Boosts.State. Audio.play opts.from = start TimePosition. AudioM5 (studio/checks/AudioM5.lua) is the check.
-- Test seam: when the ReportBeats hook is on, each finished burst sends a Profile.TestReport "audio" (below).
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared:WaitForChild("Skin"))
local TestHooks = require(Shared:WaitForChild("TestHooks"))
local Config = require(Shared:WaitForChild("Config"))
local Ids = require(Shared:WaitForChild("Ids"))
local Weights = require(Shared:WaitForChild("Weights"))
local BurstClock = require(script.Parent:WaitForChild("BurstClock"))

local CFG = Config.Audio
local PERFECT_THUD_GAIN = 10 ^ (CFG.PERFECT_THUD_DB / 20) -- +2 dB (sound-direction, "The punch family")
local function dbGain(db: number): number
	return 10 ^ (db / 20)
end

local Audio = {}
Audio.stats = { fPlays = 0, played = 0, fades = 0, thuds = 0, stings = 0, swishes = 0, singles = 0 }
Audio.fLog = {} :: { { at: number, grade: string, burstId: number? } } -- every F Play() (for the sync test)
Audio.loadReport = {} :: { [string]: { status: string, length: number } } -- name -> PreloadAsync result
Audio.groups = {} :: { [string]: SoundGroup }
Audio.counts = {} :: { [string]: number } -- accepted plays per requested key (M4)
Audio.resolved = {} :: { [string]: number } -- accepted plays per key actually played (after a fall-back)
Audio.requested = {} :: { [string]: number }
Audio.dropped = {} :: { [string]: number } -- all voices busy, or outranked in the group
Audio.silent = {} :: { [string]: number } -- asked for, not wired (id 0): nothing played, nothing made
Audio.targets = {} :: { [string]: number } -- group volume targets (checks read these, not the tween)
Audio.log = {} :: { { key: string, take: number, speed: number, volume: number, space: string, at: number, from: number? } } -- ring of 120
Audio.dead = {} :: { [string]: boolean } -- content ids a preload reported failed
Audio.thudPicks = {} :: { [number]: number } -- BUG-PERM-1: M1 thud plays per take index (checks read it)
Audio.loaded = false

type Handle = { sound: Sound, gen: number, base: number }

local Sounds: any = Skin.Sounds
local volumes: any = Sounds.volumes
local M4: any = Sounds.m4 or {}
local M5: any = Sounds.m5 or {} -- M5-S-2: the 32 M5 keys (Skins Sounds.m5), same row shape; looked up after M4
local M6: any = Sounds.m6 or {} -- M6-AU-1: music by area, lane_wind, hit_weight1..4, bag_hit_chain, special_reveal; looked up after M5
local M7: any = Sounds.m7 or {} -- M7 W2 (audio-m7w2): the giant, Boss Hour start, win, meter, UNDERDOG!, ZONE READY; looked up after M6
local M75: any = Sounds.m75 or {} -- M75-SND: zone 7's bed and gate, Big Stomp, the Stampede, Rex, the panda, bag 7's thud; looked up after M7
local function rowOf(key: string): any
	return M4[key] or M5[key] or M6[key] or M7[key] or M75[key]
end
local function cfgOf(key: string): any
	return CFG.KEYS[key] or CFG.KEYS_M5[key] or CFG.KEYS_M6[key] or CFG.KEYS_M7[key] or CFG.KEYS_M75[key]
end
-- the flag a key sits behind (M7's table, then M7.5's); nil = none
local function flagKeyOf(key: string): string?
	return CFG.M7.FLAGS[key] or CFG.M75.FLAGS[key]
end
-- the rolloff a key asks for itself (it governs a fall-back too, which is another key's file)
local function keyRolloff(key: string): { number }?
	local k = CFG.KEYS_M7[key] or CFG.KEYS_M75[key]
	return if k then k.rolloff else nil
end
-- M7: the flag a key sits behind (Config.Audio.M7.FLAGS); a check may force one with Audio._flags = { GIANT = true }
Audio._flags = nil :: { [string]: boolean }?
local function flagOn(name: string?): boolean
	if not name then
		return true
	end
	local ov = Audio._flags
	if ov and ov[name] ~= nil then
		return ov[name]
	end
	local F = (Config :: any).Features
	if F and type(F.client) == "function" then
		local ok, on = pcall(F.client, name)
		return ok and on == true
	end
	return false
end
local dry = false -- _setup: nothing is really played; voices stay busy for their length on os.clock
local clock: () -> number = os.clock
local rng = Random.new()

local built = false
local fVoices: { Sound } = {}
local fGen: { [Sound]: number } = {}
local nextVoice = 1
local thudSounds: { Sound } = {}
local lastThud = 0
local swishSound: Sound? = nil
local stingSound: Sound? = nil
local singleSounds: { Sound } = {}
local nextSingle = 1
local pendingF: { count: number, at: number }? = nil -- F plays since the last beat 1
local fByBurst: { [number]: { count: number, at: number } } = {}
local fPlayingUntil = 0 -- F (the burst voice) is playing until this clock time (boss voices play 3 dB lower meanwhile)

local function isDry(): boolean
	return dry or TestHooks.get("AudioDry") == true
end

-- ================================================================================================ groups
local function group(name: string, volume: number, parent: Instance?): SoundGroup
	local g = SoundService:FindFirstChild("HFB_" .. name, true)
	if not g then
		local ng = Instance.new("SoundGroup")
		ng.Name = "HFB_" .. name
		ng.Volume = volume
		ng.Parent = parent or SoundService
		g = ng
	end
	Audio.groups[name] = g :: SoundGroup
	return g :: SoundGroup
end

local function buildGroups()
	for _, name in ipairs(CFG.GROUPS) do
		group(name, 1)
	end
	local gameplay = Audio.groups.Gameplay
	group("Burst", 1, gameplay)
	group("Effects", 1, gameplay)
end

local function makeSound(name: string, id: any, volume: number, g: SoundGroup): Sound?
	local url = Skin.assetUrl(id)
	if not url then
		return nil -- 0 = not uploaded: not wired, never a silent default
	end
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = url
	s.Volume = volume
	s.PlaybackSpeed = 1
	s.RollOffMaxDistance = 0
	s.SoundGroup = g
	s.Parent = g
	return s
end

-- ================================================================================================ M1 pools
local markDead: (string) -> ()
local function preloadList(all: { Instance })
	if #all == 0 then
		return
	end
	task.spawn(function()
		local ok, err = pcall(ContentProvider.PreloadAsync, ContentProvider, all, function(contentId: string, status: Enum.AssetFetchStatus)
			for _, s in ipairs(all) do
				if s:IsA("Sound") and s.SoundId == contentId then
					Audio.loadReport[s.Name] = { status = status.Name, length = s.TimeLength }
					if status ~= Enum.AssetFetchStatus.Success and status ~= Enum.AssetFetchStatus.Loading then
						if RunService:IsStudio() then
							warn(("[HFB] Audio: %s (%s) did not load: %s"):format(s.Name, contentId, status.Name))
						end
						markDead(contentId) -- BUG-PERM-1: out of every rotation for the session
					end
				end
			end
		end)
		if not ok then
			warn("[HFB] Audio: PreloadAsync failed: " .. tostring(err))
		end
		for _, s in ipairs(all) do
			local r = s:IsA("Sound") and Audio.loadReport[s.Name]
			if r then
				r.length = (s :: Sound).TimeLength
			end
		end
		Audio.loaded = true
	end)
end

local function build()
	if built then
		return
	end
	built = true
	buildGroups()
	local burstG = Audio.groups.Burst
	local fxG = Audio.groups.Effects
	local all: { Instance } = {}
	local function add(s: Sound?)
		if s then
			table.insert(all, s)
		end
	end
	for i = 1, 2 do
		local s = makeSound("F" .. i, Sounds.burstVoice, volumes.burst, burstG)
		if s then
			table.insert(fVoices, s)
			fGen[s] = 0
			s.Played:Connect(function()
				Audio.stats.played += 1
			end)
			add(s)
		end
	end
	for i, id in ipairs(Sounds.singleHuss) do
		local s = makeSound("Single" .. i, id, volumes.single, burstG)
		if s then
			singleSounds[i] = s
			add(s)
		end
	end
	for i, id in ipairs(Sounds.thud.bag1) do
		local s = makeSound("Thud" .. i, id, volumes.thud, fxG)
		if s then
			table.insert(thudSounds, s)
			add(s)
		end
	end
	swishSound = makeSound("Swish", Sounds.swish, volumes.swish, fxG)
	stingSound = makeSound("Sting", Sounds.sting, volumes.sting, fxG)
	add(swishSound)
	add(stingSound)
	preloadList(all)
end

-- ================================================================================================ M4 key voices
local rows: { [string]: any } = {} -- key -> { ids = { {take, id} ... } } (wired takes only)
local pools: { [string]: any } = {} -- key -> pool
local groupActive: { [string]: { any } } = {} -- group -> running voice records
local lastStep: { [string]: number } = {}
local lastTake: { [string]: number } = {}
local lastResultAt = -1e9 -- clock time of the last accepted non-UI sound (a press that also plays a result is dropped)
local emitterFolder: Folder? = nil
local made = { sounds = 0, parts = 0 }

local function wiredTakes(key: string): { { take: number, id: number } }
	local r = rows[key]
	if r then
		return r
	end
	local out = {}
	local row = rowOf(key)
	if type(row) == "table" and type(row.ids) == "table" then
		for i, id in ipairs(row.ids) do
			if type(id) == "number" and id > 0 and not Audio.dead[Skin.assetUrl(id) :: string] then
				table.insert(out, { take = i, id = id })
			end
		end
	end
	rows[key] = out
	return out
end

local function isWired(key: string): boolean
	return #wiredTakes(key) > 0
end

-- BUG-PERM-1: a content id that failed to load ("Requester does not have permission", a timeout, a removed asset) is dropped for the
-- session: the M1 thud skips it (thud()), every M4..M6 key's take list is recomputed without it (a key with no live take falls back or is
-- silent, as an id 0), and a pool's voices of that id are never picked again. Learnt from PreloadAsync's status (preloadList, and the
-- preload every new pool starts); a check may call Audio.markDead with any content id.
markDead = function(contentId: string)
	if type(contentId) ~= "string" or Audio.dead[contentId] then
		return
	end
	Audio.dead[contentId] = true
	table.clear(rows)
	for _, pool in pairs(pools) do
		for _, v in ipairs(pool.voices) do
			if v.sound.SoundId == contentId then
				v.dead = true
				v.busyUntil = 0
			end
		end
	end
	if RunService:IsStudio() then
		warn(("[HFB] Audio: %s did not load; dropped from its rotation for this session"):format(contentId))
	end
end
Audio.markDead = function(contentId: string)
	markDead(contentId)
end

-- The upload list's fall-backs (same family only). Returns the key to play and a PlaybackSpeed multiplier; nil = silence.
local resolvedGain: number? = nil -- M7: the gain of the fall-back the last resolve() chose (nil = none); read right after the call
local function resolve(key: string): (string?, number)
	resolvedGain = nil
	if isWired(key) then
		return key, 1
	end
	local fb = CFG.M7.FALLBACK[key] or CFG.M75.FALLBACK[key] -- M7 / M7.5 (PROVISIONAL): an uploaded sound at another speed until the key's own render is uploaded
	if fb then
		if isWired(fb.key) then
			resolvedGain = fb.gain
			return fb.key, fb.speed or 1
		end
		return nil, 1
	end
	if string.match(key, "^voice_z%d$") then
		if isWired(CFG.FALLBACK_VOICE) then
			return CFG.FALLBACK_VOICE, 1
		end
		return nil, 1
	end
	local prefix, bt = string.match(key, "^(%a+_b)(%d)$")
	if prefix and (prefix == "windup_b" or prefix == "impact_b" or prefix == "step_b") then
		local n = tonumber(bt) :: number
		local base = prefix .. "1"
		if n > 1 and isWired(base) then
			return base, math.max(0.5, 1 - (n - 2) * CFG.BODY_PITCH_STEP)
		end
		return nil, 1
	end
	if string.match(key, "^bed_z%d$") and isWired(CFG.FALLBACK_BED) then
		return CFG.FALLBACK_BED, 1
	end
	return nil, 1
end

local function folder(): Folder
	if emitterFolder and emitterFolder.Parent then
		return emitterFolder
	end
	-- M4 integration (TEAM CALL M4-INT-2): this client's own folder, held by reference; never looked up by name in the
	-- streamed Workspace (check_streaming). A new one is made only when ours is gone (destroyed by a check's cleanup).
	local f = Instance.new("Folder")
	f.Name = "HFB_Audio"
	f.Parent = workspace
	emitterFolder = f
	return f
end

local function emitterFor(voice: any): BasePart
	if voice.part and voice.part.Parent then
		return voice.part
	end
	local p = Instance.new("Part")
	p.Name = "E_" .. voice.sound.Name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Parent = folder()
	made.parts += 1
	voice.part = p
	return p
end

-- Builds a key's pool once: one Sound per wired take, duplicated (first takes first) up to the key's max. Returns nil for an id-0 key.
local function ensurePool(key: string): any
	local pool = pools[key]
	if pool then
		return pool
	end
	local takes = wiredTakes(key)
	if #takes == 0 then
		return nil
	end
	local row = rowOf(key)
	local cfg = cfgOf(key) or { max = 1, len = 0.5 }
	buildGroups()
	local g = Audio.groups[row.group] or Audio.groups.Gameplay
	pool = { key = key, voices = {}, group = g, cfg = cfg, row = row }
	local count = math.max(cfg.max, #takes)
	for j = 1, count do
		local t = takes[(j - 1) % #takes + 1]
		local s = Instance.new("Sound")
		s.Name = key .. "_" .. j
		s.SoundId = Skin.assetUrl(t.id) :: string
		s.Volume = row.volume
		s.PlaybackSpeed = 1
		s.RollOffMode = Enum.RollOffMode.Linear
		s.RollOffMinDistance = 8
		s.RollOffMaxDistance = 60
		s.SoundGroup = g
		s.Parent = g
		made.sounds += 1
		table.insert(pool.voices, { sound = s, take = t.take, id = t.id, busyUntil = 0, in3D = false, part = nil, rec = nil })
	end
	-- M4-INT-5: a key that can play in 3D gets its emitter parts with the pool (one per voice), so the pool is whole at first use
	if cfg.rolloff or cfg.rolloffOther then
		for _, v in ipairs(pool.voices) do
			emitterFor(v)
		end
	end
	pools[key] = pool
	-- BUG-PERM-1: learn a take that cannot load before (or while) it is first asked for; tier A's preload covers its own keys again (harmless)
	if not isDry() then
		local list: { Instance } = {}
		for _, v in ipairs(pool.voices) do
			table.insert(list, v.sound)
		end
		task.spawn(function()
			pcall(ContentProvider.PreloadAsync, ContentProvider, list, function(contentId: string, status: Enum.AssetFetchStatus)
				if status ~= Enum.AssetFetchStatus.Success and status ~= Enum.AssetFetchStatus.Loading then
					markDead(contentId)
				end
			end)
		end)
	end
	return pool
end

local function pruneGroup(gname: string, now: number): { any }
	local list = groupActive[gname]
	if not list then
		list = {}
		groupActive[gname] = list
	end
	for i = #list, 1, -1 do
		if list[i].busyUntil <= now then
			table.remove(list, i)
		end
	end
	return list
end

local function variation(key: string, cfg: any): (number, number)
	local v = CFG.VARY[cfg.vary]
	if not v then
		return 1, 0
	end
	if v.steps then
		local n = #v.steps
		local i = rng:NextInteger(1, n)
		if n > 1 and i == lastStep[key] then
			i = i % n + 1
		end
		lastStep[key] = i
		return v.steps[i], (rng:NextNumber() * 2 - 1) * (v.db or 0)
	elseif v.spread then
		return 1 + (rng:NextNumber() * 2 - 1) * v.spread, (rng:NextNumber() * 2 - 1) * (v.db or 0)
	end
	return 1, 0
end

local function listenerPos(): Vector3?
	local cam = workspace.CurrentCamera
	return cam and cam.CFrame.Position or nil
end

local duckFor: (string) -> () -- forward (ducking below)

function Audio.play(key: string, opts: any?): Sound?
	opts = opts or {}
	Audio.requested[key] = (Audio.requested[key] or 0) + 1
	local rk, fallSpeed = resolve(key)
	local fallGain = resolvedGain
	if not rk or not flagOn(flagKeyOf(key)) then
		Audio.silent[key] = (Audio.silent[key] or 0) + 1
		return nil
	end
	local pool = ensurePool(rk)
	if not pool then
		Audio.silent[key] = (Audio.silent[key] or 0) + 1
		return nil
	end
	local now = clock()
	local cfg, row = pool.cfg, pool.row
	local gname = row.group
	local pos: Vector3? = opts.pos
	local space3D = pos ~= nil and opts.own ~= true
	-- distance cull: a sound whose rolloff ends before the listener never starts (it would only take a voice)
	if space3D then
		local lp = listenerPos()
		local ro = opts.rolloff or keyRolloff(key) or cfg.rolloff or cfg.rolloffOther
		if lp and ro and (pos :: Vector3 - lp).Magnitude > ro[2] then
			return nil
		end
	end
	-- the take: never the same twice running, an idle voice of that take first, else any idle voice
	local takes = wiredTakes(rk)
	local wantTake = opts.take
	if not wantTake then
		if #takes > 1 then
			local i = rng:NextInteger(1, #takes)
			if takes[i].take == lastTake[rk] then
				i = i % #takes + 1
			end
			wantTake = takes[i].take
		else
			wantTake = takes[1].take
		end
	end
	local busyN = 0
	for _, v in ipairs(pool.voices) do
		if v.busyUntil > now then
			busyN += 1
		end
	end
	if busyN >= cfg.max then -- the key's own limit (the map's "max instances")
		Audio.dropped[key] = (Audio.dropped[key] or 0) + 1
		return nil
	end
	local voice = nil
	for _, v in ipairs(pool.voices) do
		if v.busyUntil <= now and v.take == wantTake and not v.dead then
			voice = v
			break
		end
	end
	if not voice then
		for _, v in ipairs(pool.voices) do
			if v.busyUntil <= now and not v.dead then
				voice = v
				break
			end
		end
	end
	if not voice then
		Audio.dropped[key] = (Audio.dropped[key] or 0) + 1
		return nil
	end
	-- the group's voice cap: a higher-priority key takes over the lowest running voice, else this one is dropped
	local cap = CFG.GROUP_VOICES[gname]
	if cap then
		local list = pruneGroup(gname, now)
		if #list >= cap then
			local lowest, li = nil, 0
			for i, rec in ipairs(list) do
				if not lowest or rec.prio < lowest.prio then
					lowest, li = rec, i
				end
			end
			if lowest and cfg.prio > lowest.prio then
				table.remove(list, li)
				lowest.voice.busyUntil = 0
				if not isDry() then
					lowest.voice.sound:Stop()
				end
				Audio.bumped = (Audio.bumped or 0) + 1
			else
				Audio.dropped[key] = (Audio.dropped[key] or 0) + 1
				return nil
			end
		end
	end
	-- speed and level
	local vSpeed, vDb = variation(rk, cfg)
	local speed = math.clamp((opts.speed or 1) * fallSpeed * vSpeed, 0.2, 4)
	local gain = (opts.gain or 1) * (fallGain or 1) * dbGain((opts.db or 0) + vDb)
	local volume = row.volume * gain
	local s = voice.sound
	s.PlaybackSpeed = speed
	s.Volume = volume
	if space3D then
		local part = emitterFor(voice)
		part.CFrame = CFrame.new(pos :: Vector3)
		local ro = opts.rolloff or keyRolloff(key) or cfg.rolloff or cfg.rolloffOther or { 8, 60 }
		s.RollOffMode = Enum.RollOffMode.Linear
		s.RollOffMinDistance = ro[1]
		s.RollOffMaxDistance = ro[2]
		if s.Parent ~= part then
			s.Parent = part
		end
		voice.in3D = true
	elseif voice.in3D or s.Parent ~= pool.group then
		s.Parent = pool.group
		s.RollOffMaxDistance = 0
		voice.in3D = false
	end
	-- W1-FIX: dry mode (checks) times a voice by the key's own length: its fixture ids are other keys' files (a 0.3 s thud made
	-- the 0.04 s count tick hold its two voices, 4-5 of 6 ticks, depending on whether the file had loaded)
	local len = if s.TimeLength > 0 and not isDry() then s.TimeLength else cfg.len
	local from = math.clamp(tonumber(opts.from) or 0, 0, math.max(0, len - 0.02)) -- M5: start inside the file (a riser that must end at the strike)
	voice.busyUntil = now + (len - from) / speed + 0.01
	lastTake[rk] = voice.take
	if cap then
		local rec = { voice = voice, prio = cfg.prio, busyUntil = voice.busyUntil }
		table.insert(groupActive[gname], rec)
	end
	if gname ~= "UI" and gname ~= "Ambience" and gname ~= "Music" then
		lastResultAt = now
	end
	if not isDry() then
		s.TimePosition = from
		s:Play()
	end
	Audio.counts[key] = (Audio.counts[key] or 0) + 1
	Audio.resolved[rk] = (Audio.resolved[rk] or 0) + 1
	table.insert(Audio.log, { key = rk, take = voice.take, speed = speed, volume = volume, space = if space3D then "3D" else "2D", at = now, from = from })
	if #Audio.log > 120 then
		table.remove(Audio.log, 1)
	end
	duckFor(key)
	return s
end

-- ================================================================================================ volumes and ducking
local settingMusic, settingEffects = 1, 1
local ducks: { [string]: { mult: number, token: number } } = {}
local duckToken = 0
local duckMult = 1
local groupTweens: { [string]: Tween } = {}

local function setGroup(name: string, v: number, tweenS: number?)
	Audio.targets[name] = v
	local g = Audio.groups[name]
	if not g then
		return
	end
	local old = groupTweens[name]
	if old then
		old:Cancel()
		groupTweens[name] = nil
	end
	if tweenS and tweenS > 0 and not isDry() then
		local tw = TweenService:Create(g, TweenInfo.new(tweenS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Volume = v })
		groupTweens[name] = tw
		tw:Play()
	else
		g.Volume = v
	end
end

local function applyVolumes(tweenS: number?)
	for _, name in ipairs(CFG.GROUPS) do
		if CFG.MUSIC_GROUPS[name] then
			local duck = if name == "Music" or CFG.DUCKS_AMBIENCE then duckMult else 1
			setGroup(name, settingMusic * duck, if duck ~= 1 or tweenS then tweenS else nil)
		else
			setGroup(name, settingEffects)
		end
	end
end

function Audio.setVolumes(music: number?, effects: number?)
	if type(music) == "number" then
		settingMusic = math.clamp(music, 0, 1)
	end
	if type(effects) == "number" then
		settingEffects = math.clamp(effects, 0, 1)
	end
	buildGroups()
	applyVolumes(nil)
end

local function recomputeDuck()
	local now = clock()
	local m = 1
	for name, d in pairs(ducks) do
		if d.mult < m then
			m = d.mult
		end
	end
	if m ~= duckMult then
		local attack = m < duckMult
		duckMult = m
		buildGroups()
		applyVolumes(if attack then CFG.DUCK_ATTACK_S else CFG.DUCK_RELEASE_S)
	end
	Audio.duckMult = duckMult
	return now
end

-- Duck Music (and Ambience if Config says so) to `mult` of its setting. hold = seconds; nil = until Audio.release(name).
function Audio.duck(name: string, mult: number, hold: number?)
	duckToken += 1
	local my = duckToken
	ducks[name] = { mult = mult, token = my }
	recomputeDuck()
	if hold then
		task.delay(hold, function()
			local d = ducks[name]
			if d and d.token == my then
				ducks[name] = nil
				recomputeDuck()
			end
		end)
	end
end

function Audio.release(name: string)
	if ducks[name] then
		ducks[name] = nil
		recomputeDuck()
	end
end

duckFor = function(key: string)
	local d = CFG.DUCK[key]
	if d then
		Audio.duck(key, d[1], d[2])
	end
end

-- ================================================================================================ ambience beds
local beds: { [string]: { sound: Sound, fade: Tween? } } = {}
local currentBed: string? = nil
Audio.bed = nil :: string?

local function bedFade(b: any, to: number, stopAfter: boolean)
	if b.fade then
		b.fade:Cancel()
		b.fade = nil
	end
	if isDry() then
		b.sound.Volume = to
		return
	end
	local tw = TweenService:Create(b.sound, TweenInfo.new(CFG.BED_FADE_S, Enum.EasingStyle.Linear), { Volume = to })
	b.fade = tw
	tw.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed and stopAfter and b.sound.Volume <= 0.001 then
			b.sound:Pause()
		end
	end)
	tw:Play()
end

-- M6 (AU-1): the AREA (Config.Audio.AREA): hub = zone 0, lane = zones 1..6; HFB_MusicArea ('hub' | 'lane') overrides the avatar's zone.
-- The area is published on SoundService's attribute HFB_Area (client-local) for ReplicatedFirst/Music.client.lua.
local lastZone = 0
Audio.area = "hub" :: string
local function areaFor(zone: number): string
	local hook = TestHooks.get("MusicArea")
	if hook == "hub" or hook == "lane" then
		return hook
	end
	return if zone == CFG.AREA.HUB_ZONE then "hub" else "lane"
end
local windWired: () -> boolean -- forward (wind, below)
local windSetArea: (string) -> () -- forward

function Audio.setZone(zone: number)
	lastZone = zone
	local area = areaFor(zone)
	Audio.area = area
	pcall(function()
		SoundService:SetAttribute("HFB_Area", area)
	end)
	windSetArea(area)
	-- the bed of the effective zone: the hub has none, and the wind beds on the lane are replaced by the run-gated lane_wind
	local ez = zone
	if TestHooks.get("MusicArea") == "hub" then
		ez = 0
	elseif TestHooks.get("MusicArea") == "lane" and zone == 0 then
		ez = 1
	end
	local want: string? = if ez == 0 then "bed_hub" else "bed_z" .. tostring(ez)
	if want ~= nil and not flagOn(flagKeyOf(want)) then
		want = nil -- M7.5: bed_z7 only while ZONE7 is on (a zone 7 that is not live has no bed)
	end
	if windWired() then
		if ez == 0 and not CFG.AREA.HUB_BED then
			want = nil
		elseif want ~= nil then
			for _, k in ipairs(CFG.AREA.WIND.REPLACES) do
				if k == want then
					want = nil
				end
			end
		end
	end
	local rk = if want then resolve(want) else nil
	if rk == currentBed then
		return
	end
	local old = currentBed and beds[currentBed]
	currentBed = rk
	Audio.bed = rk
	if old then
		bedFade(old, 0, true)
	end
	if not rk then
		return
	end
	local b = beds[rk]
	if not b then
		local row = rowOf(rk)
		local takes = wiredTakes(rk)
		buildGroups()
		local s = Instance.new("Sound")
		s.Name = rk
		s.SoundId = Skin.assetUrl(takes[1].id) :: string
		s.Looped = true
		s.Volume = 0
		s.RollOffMaxDistance = 0
		s.SoundGroup = Audio.groups[row.group] or Audio.groups.Ambience
		s.Parent = s.SoundGroup
		made.sounds += 1
		b = { sound = s }
		beds[rk] = b
		local url = s.SoundId
		task.spawn(function()
			pcall(ContentProvider.PreloadAsync, ContentProvider, { s })
		end)
	end
	if not isDry() then
		b.sound:Resume()
		if not b.sound.IsPlaying then
			b.sound:Play()
		end
	end
	bedFade(b, rowOf(rk).volume, false)
	Audio.counts[rk] = (Audio.counts[rk] or 0) + 1
end

-- ================================================================================================ lane wind (M6, N2/N9)
-- ONE soft looped Sound: silent in the hub and when still; on the lane it fades in while the player runs (flat root speed >= RUN_SPEED),
-- out when still, in a fight. Decided every AREA.WIND.DECIDE_S, a tween only on a change of state; never restarted while up.
local wind = { sound = nil :: Sound?, on = false, area = "hub", tween = nil :: Tween?, volume = 0, key = "lane_wind", speed = 0 }
Audio.wind = wind

windWired = function(): boolean
	return isWired("lane_wind") or (CFG.AREA.FALLBACK.lane_wind ~= nil and isWired(CFG.AREA.FALLBACK.lane_wind.key))
end

-- the row the wind plays: lane_wind, else the fall-back bed at its own lower volume
local function windRow(): (any?, number)
	if isWired("lane_wind") then
		return rowOf("lane_wind"), rowOf("lane_wind").volume
	end
	local fb = CFG.AREA.FALLBACK.lane_wind
	if fb and isWired(fb.key) then
		return rowOf(fb.key), fb.volume
	end
	return nil, 0
end

-- pure: does the wind play? (checks call this with chosen values)
function Audio.windGate(speed: number, area: string, inFight: boolean): boolean
	return area == "lane" and not inFight and speed >= CFG.AREA.WIND.RUN_SPEED
end

local function windSound(): Sound?
	if wind.sound and wind.sound.Parent then
		return wind.sound
	end
	local row, vol = windRow()
	if not row then
		return nil
	end
	buildGroups()
	local takes = wiredTakes(if isWired("lane_wind") then "lane_wind" else CFG.AREA.FALLBACK.lane_wind.key)
	local s = Instance.new("Sound")
	s.Name = "lane_wind"
	s.SoundId = Skin.assetUrl(takes[1].id) :: string
	s.Looped = true
	s.Volume = 0
	s.RollOffMaxDistance = 0
	s.SoundGroup = Audio.groups[row.group] or Audio.groups.Ambience
	s.Parent = s.SoundGroup
	made.sounds += 1
	wind.sound = s
	wind.volume = vol
	task.spawn(function()
		pcall(ContentProvider.PreloadAsync, ContentProvider, { s })
	end)
	return s
end

local function windSet(on: boolean)
	if wind.on == on then
		return
	end
	local s = windSound()
	if not s then
		return
	end
	wind.on = on
	local W = CFG.AREA.WIND
	local to = if on then wind.volume else 0
	if wind.tween then
		wind.tween:Cancel()
		wind.tween = nil
	end
	if isDry() then
		s.Volume = to
		return
	end
	if on and not s.IsPlaying then
		s:Play() -- first start, or after a pause; a sound that is already up is never restarted
	end
	local tw = TweenService:Create(s, TweenInfo.new(if on then W.FADE_IN_S else W.FADE_OUT_S, Enum.EasingStyle.Linear), { Volume = to })
	wind.tween = tw
	tw.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed and not wind.on and s.Parent then
			s:Pause()
		end
	end)
	tw:Play()
end

windSetArea = function(area: string)
	wind.area = area
	if area ~= "lane" then
		windSet(false)
	end
end

local function rootSpeed(): number
	local c = Players.LocalPlayer and Players.LocalPlayer.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if r and r:IsA("BasePart") then
		local v = r.AssemblyLinearVelocity
		return Vector3.new(v.X, 0, v.Z).Magnitude
	end
	return 0
end

local fightCid: string? = nil -- the own fight's creature (Fight.State); declared here so the wind gate can read it
local function windStep()
	local sp = rootSpeed()
	wind.speed = sp
	windSet(Audio.windGate(sp, wind.area, fightCid ~= nil))
end
Audio.windStep = windStep

-- ================================================================================================ boss helpers
local controllers: { [string]: any } = {}
local function ctl(name: string): any
	local c = controllers[name]
	if c ~= nil then
		return c or nil
	end
	local inst = script.Parent:FindFirstChild(name)
	local ok, mod = false, nil
	if inst then
		ok, mod = pcall(require, inst)
	end
	controllers[name] = if ok and type(mod) == "table" then mod else false
	return controllers[name] or nil
end

local function ownBoss(model: Instance?): boolean
	local Fight = ctl("Fight")
	local f = Fight and type(Fight.active) == "function" and Fight.active()
	return f ~= nil and f ~= false and f.boss ~= nil and f.boss == model
end

local function bossFacts(model: Instance?, cidOverride: string?): (number, number, number, boolean)
	local cid = cidOverride or (model and model:GetAttribute("CreatureId"))
	local zone, tier = Ids.parseCreature(cid)
	local row = if cid then Skin.creature(cid) else nil
	local titan = model ~= nil and model:GetAttribute("Variant") == "titan"
	return zone or 1, tier or 3, (row and row.bodyType) or 1, titan
end

local function bossPoint(model: Instance?): Vector3?
	if model and model.Parent and model:IsA("Model") then
		return model:GetPivot().Position
	end
	return nil
end

local function selfPoint(): Vector3?
	local c = Players.LocalPlayer and Players.LocalPlayer.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return r and r.Position or nil
end

-- A boss's voice (call, grunt, defeat, gloat) at its tier pitch; 2D in the player's own fight, else 3D at the boss. -3 dB while F plays.
local function bossVoice(model: Instance?, cid: string?, use: string, extraSpeed: number?, extraDb: number?)
	local zone, tier = bossFacts(model, cid)
	local speed = (CFG.TIER_VOICE[tier] or 1) * (extraSpeed or 1)
	local gain = 1
	if clock() < fPlayingUntil then
		gain = CFG.F_VOICE_DUCK
	end
	local own = model == nil or ownBoss(model)
	local pos = if own then nil else bossPoint(model)
	if not own and not pos then
		return nil
	end
	return Audio.play("voice_z" .. zone, { speed = speed, db = extraDb, gain = gain, pos = pos, own = own })
end
Audio.bossVoice = bossVoice

-- ================================================================================================ M1 sounds, extended
local bag = { tier = 1, level = 1 }

-- One thud per beat that touches; takes rotate, never the same twice in a row.
-- BUG-PERM-1 (live v841: 95 x "Failed to load sound" for thud take 1): a take whose content id failed to load (Audio.dead, from the
-- preload's status) is out of the rotation for the session; with no live take left the thud is silent (the punch itself never waits on it).
local function thud(perfect: boolean)
	local live = {}
	for i, s in ipairs(thudSounds) do
		if not Audio.dead[s.SoundId] then
			table.insert(live, i)
		end
	end
	if #live == 0 then
		Audio.silent.thud = (Audio.silent.thud or 0) + 1
		return
	end
	local j = math.random(1, #live)
	if #live > 1 and live[j] == lastThud then
		j = j % #live + 1
	end
	local i = live[j]
	lastThud = i
	Audio.thudPicks[i] = (Audio.thudPicks[i] or 0) + 1
	local s = thudSounds[i]
	s.Volume = volumes.thud * (if perfect then PERFECT_THUD_GAIN else 1)
	if not isDry() then
		s:Play()
	end
	Audio.stats.thuds += 1
end

-- The bag's thud of the current tier: thud_bag<tier> when uploaded (its PlaybackSpeed steps 1.04 .. 0.96 across the tier's five
-- levels), else the M1 stand-in set. Beat 3 of a three: x0.90 speed, +3 dB and the shared brick thump.
-- M6 (N10): the bag's chain. Own counter (bursts inside Config.Feel.BAG_CHAIN.WINDOW_S of each other; HFB_BagChain overrides it), read
-- at beat 1 of a burst. bag_hit_chain layer k = min(beat, Weights.bagLayers(chain)) (chain 1-2: the small accent only; 3-4: up to the
-- accent + low thump; 5+: up to body + sub + knock), PlaybackSpeed by Weights.bagPitch, x1.15 on a perfect burst, x0.5 on Auto Punch.
-- It plays ON TOP of the thud, own bag only (another player's punch is already a 3D thud).
local bagChain = { n = 0, at = -1e9 }
Audio.bagChain = bagChain
local function bagChainLayer(ev: any)
	if ev.n == 1 then
		local forced = Weights.forcedChain()
		if forced ~= nil then
			bagChain.n = forced
		else
			local now = clock()
			bagChain.n = if now - bagChain.at > Config.Feel.BAG_CHAIN.WINDOW_S then 1 else bagChain.n + 1
			bagChain.at = now
		end
	end
	local layers = Weights.bagLayers(bagChain.n)
	if layers < 1 then
		return
	end
	local k = math.min(math.max(ev.n or 1, 1), layers)
	local row = rowOf("bag_hit_chain")
	if not row or not isWired("bag_hit_chain") then
		return -- fall-back: silence (AREA.FALLBACK has no row)
	end
	local lv = if row.layerVolumes and row.layerVolumes[k] then row.layerVolumes[k] else row.volume
	local mult = 1
	if ev.auto == true then
		mult = CFG.AREA.BAG_AUTO_MULT
	elseif ev.grade == "three" or ev.grade == "perfect" then
		mult = CFG.AREA.BAG_PERFECT_MULT
	end
	Audio.play("bag_hit_chain", { own = true, take = k, speed = Weights.bagPitch(bagChain.n), gain = lv / row.volume * mult })
end

local function bagThud(ev: any)
	bagChainLayer(ev)
	local perfect = ev.grade == "three" or ev.grade == "perfect"
	local big = ev.n == 3 and ev.grade == "three"
	local key = if bag.tier >= 2 then "thud_bag" .. bag.tier else nil
	if key and isWired(key) and flagOn(flagKeyOf(key)) then
		local step = (bag.level - 1) % 5
		local s = Audio.play(key, {
			speed = (1.04 - step * 0.02) * (if big then CFG.BIG_THUD.speed else 1),
			db = (if perfect then CFG.PERFECT_THUD_DB else 0) + (if big then CFG.BIG_THUD.db else 0),
			own = true,
		})
		if s then
			Audio.stats.thuds += 1
		end
	else
		thud(perfect)
	end
	if big then
		Audio.play("brick_thump", { own = true })
	end
end

-- M5 (S-2): the own fight's creature (Fight.State started .. end), whether a FightEvents attack has been seen in it, and the wind-up cue key.
local fightAttackSeen = false
local function windupKeyFor(bt: number, cid: string?): string
	local W = CFG.WINDUP
	if cid ~= nil and cid == W.bagBossCreature then
		return W.bagBoss
	end
	return W.byBodyType[bt] or "windup_swing"
end

local function anyHitWired(): boolean
	return isWired("hit_small") or isWired("hit_medium") or isWired("hit_large")
end

-- A landed punch in a fight, at the beat (the avatar's contact frame): the body-hit set, size by the release grade; the M1 thud
-- until the set is uploaded.
local function fightHit(ev: any)
	-- M5: the punching-bag boss is leather: its own thump (3 takes) instead of the body-hit set, once its file is wired
	if fightCid ~= nil and fightCid == CFG.WINDUP.bagBossCreature and isWired("bagboss_thud") then
		if Audio.play("bagboss_thud", { own = true }) then
			Audio.stats.thuds += 1
		end
		if ev.n == 3 and ev.grade == "three" then
			Audio.play("brick_thump", { own = true })
		end
		return
	end
	if not anyHitWired() then
		thud(ev.grade == "three" or ev.grade == "perfect")
		return
	end
	local big = ev.n == 3 and ev.grade == "three"
	local order = if big then { "hit_large", "hit_medium", "hit_small" } elseif ev.grade == "three" then { "hit_medium", "hit_small", "hit_large" } else { "hit_small", "hit_medium", "hit_large" }
	for _, k in ipairs(order) do
		if isWired(k) then
			if Audio.play(k, { own = true }) then
				Audio.stats.thuds += 1
			end
			break
		end
	end
	if big then
		Audio.play("brick_thump", { own = true })
	end
end

-- The F voice. Called by BurstClock in the same frame as t0 (step 2 of the burst order).
function Audio.playBurst(grade: string): Handle?
	build()
	if #fVoices == 0 then
		return nil
	end
	local s = fVoices[nextVoice]
	nextVoice = nextVoice % #fVoices + 1
	fGen[s] += 1
	local base = volumes.burst
	local at = os.clock()
	if not isDry() then
		s:Stop()
		s.Volume = base
		s.TimePosition = 0
		s:Play()
	end
	fPlayingUntil = at + (if s.TimeLength > 0 then s.TimeLength else 0.6)
	Audio.stats.fPlays += 1
	table.insert(Audio.fLog, { at = at, grade = grade })
	if #Audio.fLog > 300 then
		table.remove(Audio.fLog, 1)
	end
	if pendingF then
		pendingF.count += 1
	else
		pendingF = { count = 1, at = at }
	end
	if grade == "three" or grade == "perfect" then
		-- the M4 sting when uploaded (the key also ducks the music), else the M1 stand-in; never both
		if isWired("perfect_sting") then
			if Audio.play("perfect_sting", { own = true }) then
				Audio.stats.stings += 1
			end
		elseif stingSound then
			stingSound.Volume = volumes.sting
			if not isDry() then
				stingSound:Play()
			end
			Audio.stats.stings += 1
			duckFor("perfect_sting")
		end
	end
	return { sound = s, gen = fGen[s], base = base }
end

-- A refused tap (30 ms) or Run / knockdown (40 ms): fade F to nothing, then stop it and put its volume back.
function Audio.fadeBurst(handle: Handle?, ms: number)
	if not handle then
		return
	end
	local s = handle.sound
	if fGen[s] ~= handle.gen then
		return -- the voice has been reused since
	end
	Audio.stats.fades += 1
	local tween = TweenService:Create(s, TweenInfo.new(ms / 1000, Enum.EasingStyle.Linear), { Volume = 0 })
	tween.Completed:Once(function()
		if fGen[s] == handle.gen then
			s:Stop()
			s.Volume = handle.base
		end
	end)
	tween:Play()
end

-- Single huss for a punch thrown alone: 02 A then 01 A, strictly alternating; 01 A is x gain.
function Audio.singleHuss(): Sound?
	build()
	if #singleSounds == 0 then
		return nil
	end
	local i = nextSingle
	nextSingle = nextSingle % #singleSounds + 1
	local s = singleSounds[i]
	s.Volume = volumes.single * (if i == 2 then Sounds.singleHuss01Gain else 1)
	if not isDry() then
		s:Play()
	end
	Audio.stats.singles += 1
	return s
end

-- ================================================================================================ event handlers (M4)
local handlers = { feel = {}, net = {} } :: any
Audio.handlers = handlers

local lastRefuseAt = -1e9
local lastHoverAt = -1e9
local lastTickAt = { green = -1e9, dot = -1e9 }
local collectChain = { n = 0, at = -1e9 }
local fightHearts = { hearts = 0 }
local carriedCid: string? = nil
local lastHeartImpactAt = -1e9
local heartToken = 0
local lastAffordable = false

local function refuse()
	local now = clock()
	if now - lastRefuseAt < CFG.REFUSE_GAP_S then
		return
	end
	lastRefuseAt = now
	Audio.play("ui_refuse", { own = true })
end

local function stopHeartbeat()
	heartToken += 1
end

local function startHeartbeat()
	heartToken += 1
	local my = heartToken
	local H = CFG.HEARTBEAT
	task.spawn(function()
		while heartToken == my do
			Audio.play("heartbeat", { own = true, take = 1 })
			task.wait(H.dubGap)
			if heartToken ~= my then
				break
			end
			Audio.play("heartbeat", { own = true, take = 2, gain = H.dubGain })
			task.wait(H.period - H.dubGap)
		end
	end)
end

-- Feel events (Controllers/Feel.onEvent: every event, after its feedback). Each handler says which keys it plays; the rest are
-- covered elsewhere on purpose (listed in verification/m4-05-sound-wiring.md).
handlers.feel.bossHit = function(info)
	-- the grunt on punch 1 only; the hit itself plays at the beat (fightHit), not when the server confirms
	if info and info.n == 1 then
		bossVoice(info.boss, nil, "grunt", nil, nil)
	end
end
handlers.feel.bossHitPerfect = function(info)
	bossVoice(info and info.boss, nil, "grunt", 0.88, 3)
end
local gates: { [string]: number } = {}
-- true when `name` has not fired within `gap` seconds (and stamps it)
local function gate(name: string, gap: number): boolean
	local now = clock()
	if now - (gates[name] or -1e9) < gap then
		return false
	end
	gates[name] = now
	return true
end
-- M6 (N15): the boss's blow on the player, by weight (Shared/Weights: the same number drives the camera). hit_weight<w> = the layered
-- impact (3 rotated takes, volume ladder .40 .50 .62 .78 in the skin), weight 1 also strike_hit x0.8, the old heart_break UNDER it at
-- HEART_SOUND_DB, a duck of the music by the weight's row. Whichever of Feel.playerHit / FightEvents hit arrives first plays it; the other
-- is inside the same gate. The row's `db` is NOT applied again: the skin volumes already carry that ladder. Returns true when played.
local function weightedWired(w: number): boolean
	return isWired("hit_weight" .. w)
end
local function weightedHit(info: any): boolean
	local w = math.clamp(math.floor((tonumber(info and info.weight) or 1) + 0.5), 1, 4)
	if not weightedWired(w) then
		return false -- fall-back (AREA.FALLBACK.hit_weight): the caller plays today's strike_hit + heart_break
	end
	if not gate("hitw", CFG.STRIKE_GATE_S) then
		return true
	end
	Audio.play("hit_weight" .. w, { own = true })
	if w == 1 then
		Audio.play("strike_hit", { own = true, gain = CFG.AREA.HIT_WEIGHT1_STRIKE_MULT })
	end
	local d = Weights.row(w).duck
	if d then
		Audio.duck("hitw", 10 ^ (d.db / 20), d.s)
	end
	Audio.lastWeighted = { weight = w, at = clock() }
	return true
end
Audio.weightedHit = weightedHit
-- the quiet old glass layer: heart_break under the weight layers (heart_last on the last heart is unchanged)
local function heartLayer(last: boolean)
	if not gate("heartsnd", CFG.STRIKE_GATE_S) then
		return
	end
	if last then
		lastHeartImpactAt = clock()
		Audio.play("heart_last", { own = true })
	else
		Audio.play("heart_break", { own = true, db = Config.Feel.HIT_WEIGHT.HEART_SOUND_DB })
	end
end

handlers.feel.playerHit = function(info)
	local weighted = typeof(info) == "table" and info.weight ~= nil and weightedHit(info)
	-- M5: in a fight-back fight the strike's FightEvents 'hit' plays the heart sound (heart_break / heart_last, once the files are wired); the
	-- M4 heart_lost stays for every other loss (and until those files are uploaded)
	if weighted then
		if fightAttackSeen then
			heartLayer(false) -- FightEvents hit adds heart_last on the last heart, once, below
		end
	elseif not (fightAttackSeen and (isWired("heart_break") or isWired("heart_last"))) then
		Audio.play("heart_lost", { own = true })
	end
	if fightHearts.hearts == 1 then
		startHeartbeat() -- one heart left: lub-dub until the fight ends
	end
end
handlers.feel.lastHeart = function(_info)
	stopHeartbeat()
	lastHeartImpactAt = clock()
end
handlers.feel.hazardHit = function(_info)
	Audio.play("hazard_hit", { own = true })
	if carriedCid then
		bossVoice(nil, carriedCid, "grunt")
	end
end
handlers.feel.bossDefeated = function(info)
	local boss = info and info.boss
	local cid = info and info.creatureId
	bossVoice(boss, cid, "defeat")
	if cid ~= nil and cid == CFG.M75.REX then
		-- M7.5: Rumble Rex falls apart into a pile of bricks and one glove waves; starts with the collapse, boss_defeat / hit_large / pop_lift keep their schedule
		local at = bossPoint(boss) or selfPoint()
		Audio.play("rex_collapse", { pos = at, own = at == nil })
	end
	local D = CFG.DEFEAT
	if cid ~= nil and cid == CFG.WINDUP.bagBossCreature and isWired("bagboss_defeat") then
		Audio.play("bagboss_defeat", { own = true }) -- M5: the chain snaps, the bag thuds down (its own thud replaces the hit_large)
	else
		task.delay(D.hit, function()
			Audio.play("hit_large", { own = true })
		end)
	end
	task.delay(D.sting, function()
		Audio.play("boss_defeat", { own = true })
	end)
	task.delay(D.pop, function()
		Audio.play("pop_lift", { own = true })
	end)
end
handlers.feel.carryPickup = function(_info)
	Audio.play("pop_lift", { own = true })
end
handlers.feel.bossPlaced = function(info)
	Audio.play("brick_thump", { pos = info and info.at or selfPoint() })
	Audio.play("cash_tick", { own = true })
end
handlers.feel.incomeCollect = function(_info)
	local now = clock()
	if now - collectChain.at > CFG.COLLECT_RESET_S then
		collectChain.n = 0
	end
	collectChain.n = math.min(collectChain.n + 1, CFG.COLLECT_MAX_STEPS)
	collectChain.at = now
	Audio.play("cash_collect", { own = true, speed = 1 + (collectChain.n - 1) * CFG.COLLECT_STEP })
end
handlers.feel.upgradeBought = function(_info)
	Audio.play("upgrade_buy", { own = true })
end
handlers.feel.petEquipped = function(_info)
	Audio.play("pet_equip", { own = true })
end
-- M6 (audit A6): a sale (placed or carried boss) answers with the cash sound; one per SELL_GAP_S.
handlers.feel.bossSold = function(_info)
	if not gate("sell", 0.25) then
		return
	end
	Audio.play("cash_collect", { own = true })
end
handlers.feel.refusal = function(_info)
	refuse()
end
-- Silent on purpose / covered elsewhere (a name here means "seen, nothing to play from this event"): the release huss and the bag
-- beats are played by BurstClock's beat path in the same frame (no second sound from Feel), bossWindup's sound is the wind-up cue
-- BossMoves announces, zoneEntered is the bed crossfade (ZoneLighting.onZone), eventAnnounce is Events.Announce read directly,
-- titanArrive (M4 integration) is the camera and haptic of BossFx.arrive: its sound is titan_arrive from Events.Announce titanHere.
for _, name in ipairs({ "hussThree", "hussNear", "hussTap", "hussOver", "bagHit", "bagHitBig", "bossWindup", "zoneEntered", "eventAnnounce", "titanArrive" }) do
	handlers.feel[name] = handlers.feel[name] or function() end
end

function Audio.onFeel(name: string, info: any)
	local h = handlers.feel[name]
	if h then
		h(info or {})
	end
end

-- BossMoves.onMove(boss, moveName, phase). Cheap and synchronous.
local lastBossStep: { [Instance]: number } = {} -- strong (never weak-keyed by Instance); swept of dead models when it grows
local lastBossStepN = 0
local function attackCue(model: Model, kind: string, moveName: string, phase: string)
	local zone, tier, bt = bossFacts(model)
	local own = ownBoss(model)
	local pos = if own then nil else bossPoint(model)
	if not own and not pos then
		return
	end
	local speed = CFG.TIER_ATTACK[tier] or 1
	local db = 0
	if kind == "impact" then
		if moveName == "lastHeart" then
			speed *= CFG.LAST_HEART_IMPACT.speed
			db = CFG.LAST_HEART_IMPACT.db
		elseif phase == "impact2" then
			speed *= CFG.SECOND_IMPACT.speed
			db = CFG.SECOND_IMPACT.db
		end
	end
	Audio.play(kind .. "_b" .. bt, { speed = speed, db = db, pos = pos, own = own })
	if kind == "windup" then
		-- M7.5: Spike Stego's plates rattle down its back before the tail whip (the warning of its signature attack): 3D at the creature, in its own fight too
		local cidR = model:GetAttribute("CreatureId")
		if type(cidR) == "string" and CFG.M75.RATTLE[cidR] then
			local okR, MovesR = pcall(require, Shared:WaitForChild("Moves"))
			local sigR = if okR then MovesR.sig(cidR, bt) else nil
			if sigR and sigR[moveName] then
				local at = bossPoint(model)
				Audio.play("sig_rattle", { pos = at, own = at == nil })
			end
		end
	end
	if kind == "windup" and not own then
		-- M5: a boss winding up at another player: the body type's cue, 3D at the boss, from its start at x1 (the strike time is not known here)
		-- (asked for only when wired: an unwired key stays out of the M4 request counts)
		local cidM = model:GetAttribute("CreatureId")
		local wk = windupKeyFor(bt, if type(cidM) == "string" then cidM else nil)
		if isWired(wk) then
			Audio.play(wk, { speed = if tier >= CFG.WINDUP.slowTier then CFG.WINDUP.slow else 1, pos = pos })
		end
	end
	if kind == "impact" and phase == "impact" then
		local cid = model:GetAttribute("CreatureId")
		local okM, Moves = pcall(require, Shared:WaitForChild("Moves"))
		-- M6-G2: with the body type (Moves.sig caches its pad-safe copy); without it a boxed creature's signature was made pad-safe again on EVERY impact
		local sig = if okM and type(cid) == "string" then Moves.sig(cid, bt) else nil
		if sig and sig[moveName] then
			Audio.play("element_z" .. zone, { speed = speed, pos = pos, own = own }) -- a signature move: the zone's element layer
		end
	end
end

-- M7: the giant's own moves. `arrive` starts the climb (the landing thud is the Feel row giantArrive at 1.6 s), `leave` starts the yawn (the leap's
-- whoosh is giantLeave at 1.9 s). Only for the giant's creature; 3D at the giant.
local function giantMove(model: any, moveName: string): boolean
	local gc = (Config :: any).Giant
	if model:GetAttribute("CreatureId") ~= ((gc and gc.CREATURE) or "sp_giant") then
		return false
	end
	Audio.play(if moveName == "arrive" then "giant_climb" else "giant_yawn", { pos = bossPoint(model) })
	return true
end

function Audio.onMove(model: any, moveName: string, phase: string)
	if not model then
		return
	end
	if (moveName == "arrive" or moveName == "leave") and phase == "start" and giantMove(model, moveName) then
		return
	end
	if moveName == "walk" then
		-- REL-AUDIO-1 (the manager, 2026-11-30: "i don't like the walking sound of the bosses. let's just remove it."): a walking
		-- boss (roamer or Titan) makes no sound. step_b1..7 and titan_step are retired (ids 0 in the skins, out of TIER_A), so nothing
		-- plays and nothing preloads; BossFx's footfall dust is a look, not a sound, and stays.
		return
	elseif moveName == "attack" or moveName == "lastHeart" then
		if phase == "windup" then
			attackCue(model, "windup", moveName, phase)
		elseif phase == "impact" or phase == "impact2" then
			if phase == "impact2" and moveName ~= "attack" then
				return
			end
			attackCue(model, "impact", moveName, phase)
		end
	elseif moveName == "staggered" and phase == "start" then
		-- M5 (F-4's staggered move): another player's counter; the own fight's stagger comes with the counter sting (FightEvents 'countered')
		if not ownBoss(model) and isWired("stagger") then
			local pos = bossPoint(model)
			if pos then
				Audio.play("stagger", { pos = pos })
			end
		end
	elseif CFG.M75.PANDA.SCARY_MOVES[moveName] and phase == "start" then
		-- M7.5: the red panda's Big Scary, if the animator plays it as a BossMoves move (the Feel event pandaScary is the other way in)
		if model:GetAttribute("CreatureId") == "sp_scrap" then
			Audio.pandaScary(model, nil)
		end
	elseif moveName == "enrageRoar" and phase == "start" then
		local _, tier = bossFacts(model)
		if tier >= 4 then
			Audio.play("enrage_roar", { pos = bossPoint(model) })
		end
	end
end

-- M7 (audio-m7w2): the giant's Feel rows (Controllers/Giant fires them with info.at, the point on the ground). Each plays 3D at that point (rolloff per key in
-- Config.Audio.KEYS_M7) while GIANT is on; the rumble and the keep are 2D (own). giantStep carries weight 4: one sound per footfall, never two inside STEP_GAP_S.
local function giantAt(info: any): Vector3?
	if typeof(info) == "table" and typeof(info.at) == "Vector3" then
		return info.at
	end
	return nil
end
handlers.feel.giantRumble = function(_info)
	Audio.play("giant_rumble", { own = true })
end
handlers.feel.giantArrive = function(info)
	Audio.play("giant_arrive", { pos = giantAt(info) })
end
handlers.feel.giantStep = function(info)
	if gate("giantstep", CFG.M7.STEP_GAP_S) then
		Audio.play("giant_step", { pos = giantAt(info) })
	end
end
handlers.feel.giantSlam = function(info)
	Audio.play("giant_slam", { pos = giantAt(info) })
end
handlers.feel.giantDown = function(info)
	Audio.play("giant_down", { pos = giantAt(info) })
end
handlers.feel.giantKeep = function(_info)
	Audio.play("giant_keep", { own = true })
end
handlers.feel.giantLeave = function(info)
	Audio.play("giant_leave", { pos = giantAt(info) })
end

-- ================================================================================================ M7.5 (M75-SND, m75-sound-map.md)
-- Zone 7's gate, Big Stomp, the Stampede, the red panda. Each plays through Audio.play (flag, id-0 fall-back, voices, rolloff, ducking all there). The
-- sources are state the other W2 owners already publish; nothing here drives a second pattern timer:
--   * gate7_open: the server's ZONE7 flag turning on while this client is in (Features.clientChanged: a join never replays it), 3D at the old end wall.
--   * Big Stomp: Controllers/Hazards.stompSnapshot() (the posed state of each print): "up" -> "warn" = stomp_warn (from the phase, so it ends at the
--     foot), "warn" -> "down" = stomp_foot. Read every STOMP.POLL_S while the player is in zone 7.
--   * the Stampede: the own Player's attributes Stampede (true / nil) and StampedeLostAt (a server time).
--   * the panda: the owner's Player attribute PandaRun = "<spot>:<server time>" (a dash out now, the slap at dashS, the dash back after it).
local CollectionService = game:GetService("CollectionService")

function Audio.gate7Point(): Vector3
	local Z = (Config :: any).Zones
	return Vector3.new(Z.LANE.origin.X, CFG.M75.GATE.Y, Z.M5.LANE_END_Z)
end
Audio.gate7Plays = 0
function Audio.gate7Open(at: Vector3?): Sound?
	local s = Audio.play("gate7_open", { pos = at or Audio.gate7Point() })
	if s then
		Audio.gate7Plays += 1
	end
	return s
end

-- ---------------------------------------------------------------- Big Stomp
local stomp = { prev = {} :: { [number]: string }, warn = {} :: { [number]: Sound }, warns = 0, feet = 0 }
Audio.stomp = stomp
local function stopStompWarn(k: number)
	local s = stomp.warn[k]
	stomp.warn[k] = nil
	if s and not isDry() then
		pcall(function()
			s:Stop()
		end)
	end
end
-- snap = { [k] = { state = "up" | "warn" | "down", phase = seconds into the print's cycle, centre = Vector3 } } (Controllers/Hazards.stompSnapshot's shape), nil = no stomp drawn
function Audio.stompTick(snap: any)
	if snap == nil then
		for k in pairs(stomp.warn) do
			stopStompWarn(k)
		end
		table.clear(stomp.prev)
		return
	end
	local C = CFG.M75.STOMP
	local warnS = (Config :: any).Hazards.STOMP.warn_s
	for k, pr in pairs(snap) do
		local was = stomp.prev[k]
		local now = pr.state
		stomp.prev[k] = now
		if now == "warn" and was ~= "warn" and typeof(pr.centre) == "Vector3" then
			local rk, sp = resolve("stomp_warn")
			local from = if rk then math.max(0, (pr.phase or 0) * sp) else 0 -- the riser's end meets the foot: start inside the file by what has elapsed
			local s = Audio.play("stomp_warn", { pos = pr.centre, from = from })
			if s then
				stomp.warns += 1
				stomp.warn[k] = s
			end
		elseif now == "down" and was ~= "down" then
			stomp.warn[k] = nil -- the warning has played out at the foot
			if typeof(pr.centre) == "Vector3" and (was ~= nil or (pr.phase or 0) - warnS <= C.LATE_S) then
				if Audio.play("stomp_foot", { pos = pr.centre }) then
					stomp.feet += 1
				end
			end
		elseif now == "up" and was == "warn" then
			stopStompWarn(k) -- the pad was switched off before the foot landed
		end
	end
end
-- One poll: only while the player is in zone 7 with ZONE7 on; a snapshot not posed lately (the hazard is culled by distance) is ignored.
function Audio.stompStep()
	if lastZone ~= CFG.M75.ZONE or not flagOn("ZONE7") then
		if next(stomp.prev) ~= nil then
			Audio.stompTick(nil)
		end
		return
	end
	local H = ctl("Hazards")
	if not (H and type(H.stompSnapshot) == "function") then
		return
	end
	local snap, t = H.stompSnapshot()
	local Clock = ctl("Clock")
	if snap ~= nil and t ~= nil and Clock and type(Clock.now) == "function" and Clock.now() - t > CFG.M75.STOMP.STALE_S then
		snap = nil
	end
	Audio.stompTick(snap)
end

-- ---------------------------------------------------------------- the Stampede
local stampede = { on = false, looping = false, token = 0, sound = nil :: Sound?, tween = nil :: Tween?, lostSeen = nil :: number?, starts = 0, scatters = 0 }
Audio.stampede = stampede
local function stampedeLoopSound(): Sound?
	if stampede.sound and stampede.sound.Parent then
		return stampede.sound
	end
	if not isWired("stampede_loop") then
		return nil -- no good stand-in: silent until its render is uploaded
	end
	buildGroups()
	local row = rowOf("stampede_loop")
	local takes = wiredTakes("stampede_loop")
	local s = Instance.new("Sound")
	s.Name = "stampede_loop"
	s.SoundId = Skin.assetUrl(takes[1].id) :: string
	s.Looped = true
	s.Volume = 0
	s.RollOffMaxDistance = 0
	s.SoundGroup = Audio.groups[row.group] or Audio.groups.Gameplay
	s.Parent = s.SoundGroup
	made.sounds += 1
	stampede.sound = s
	task.spawn(function()
		pcall(ContentProvider.PreloadAsync, ContentProvider, { s })
	end)
	return s
end
local function stampedeLoop(on: boolean)
	if stampede.looping == on then
		return
	end
	local s = if on then stampedeLoopSound() else stampede.sound
	if on and not s then
		return
	end
	stampede.looping = on
	if not s then
		return
	end
	if stampede.tween then
		stampede.tween:Cancel()
		stampede.tween = nil
	end
	local vol = rowOf("stampede_loop").volume
	if on then
		s.Volume = vol
		if not isDry() then
			s:Play()
		end
	elseif isDry() then
		s.Volume = 0
	else
		local tw = TweenService:Create(s, TweenInfo.new(CFG.M75.STAMPEDE.LOOP_FADE_S, Enum.EasingStyle.Linear), { Volume = 0 })
		stampede.tween = tw
		tw.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed and not stampede.looping and s.Parent then
				s:Stop()
			end
		end)
		tw:Play()
	end
end
-- The own player's Stampede attribute: one start per pickup, the loop LOOP_DELAY_S after it, stopped (0.15 s fade) the moment it goes false.
function Audio.stampedeSet(on: boolean)
	on = on == true and flagOn("ZONE7")
	if on == stampede.on then
		return
	end
	stampede.on = on
	stampede.token += 1
	if on then
		stampede.starts += 1
		Audio.play("stampede_start", { own = true })
		local my = stampede.token
		task.delay(CFG.M75.STAMPEDE.LOOP_DELAY_S, function()
			if stampede.token == my and stampede.on then
				stampedeLoop(true)
			end
		end)
	else
		stampedeLoop(false)
	end
end
-- The own player's StampedeLostAt attribute (set only when a hazard hit scattered the pack): one scatter per value.
function Audio.stampedeLost(value: any)
	if type(value) ~= "number" or value == stampede.lostSeen then
		return
	end
	stampede.lostSeen = value
	if Audio.play("stampede_scatter", { own = true }) then
		stampede.scatters += 1
	end
end

-- ---------------------------------------------------------------- the red panda
local panda = { token = {} :: { [number]: number }, dashes = 0, slaps = 0, scary = 0, lastScary = {} :: { [any]: number } }
Audio.panda = panda
-- where the panda stands (the owner's placed spot) and where its pad is; nil, nil = not drawn here. A check may replace it.
Audio.pandaPoint = function(userId: number, spotIndex: number): (Vector3?, Vector3?)
	for _, spot in ipairs(CollectionService:GetTagged("HFB_Spot")) do
		if spot:IsA("BasePart") and spot:GetAttribute("SpotIndex") == spotIndex then
			local plot = spot.Parent
			if plot and plot:GetAttribute("OwnerUserId") == userId then
				local pad = plot:FindFirstChild("CashPad_" .. spotIndex)
				return spot.Position, if pad and pad:IsA("BasePart") then pad.Position else spot.Position
			end
		end
	end
	return nil, nil
end
local function dashSeconds(): number
	local rows = (Config :: any).Specials and (Config :: any).Specials.ROWS
	local r = rows and rows.sp_scrap
	return (r and tonumber(r.dashS)) or CFG.M75.PANDA.DASH_S_DEFAULT
end
-- A PandaRun value on `userId`'s player ("<spot>:<server time>"): the dash out now, the slap when the server collects, the dash back after it.
-- Each is one Play, 3D at the panda, and only while RED_PANDA is on. The owner's cash_collect is the existing Base.Collected -> Feel incomeCollect.
function Audio.pandaRun(userId: number, value: any)
	if type(value) ~= "string" or not flagOn("RED_PANDA") then
		return
	end
	local spot = tonumber(string.match(value, "^(%d+):"))
	if not spot then
		return
	end
	local at, pad = Audio.pandaPoint(userId, spot)
	if not at then
		return
	end
	local P = CFG.M75.PANDA
	panda.token[userId] = (panda.token[userId] or 0) + 1
	local my = panda.token[userId]
	local function live(): boolean
		return panda.token[userId] == my
	end
	if Audio.play("panda_dash", { pos = at }) then
		panda.dashes += 1
	end
	local dashS = dashSeconds()
	task.delay(dashS, function()
		if live() and Audio.play("panda_slap", { pos = pad or at }) then
			panda.slaps += 1
		end
	end)
	task.delay(dashS + P.BACK_AFTER_SLAP_S, function()
		if live() and Audio.play("panda_dash", { pos = at }) then
			panda.dashes += 1
		end
	end)
end
-- Big Scary (client-only, about every 14 s): 3D at the panda, never two inside SCARY_GAP_S for one panda. `model` = the panda's model (or any key
-- that names it); `at` = a point when the caller has one.
function Audio.pandaScary(model: any, at: Vector3?)
	local pos = at or bossPoint(model)
	if not pos then
		return nil
	end
	local P = CFG.M75.PANDA
	local now = clock()
	local key = model or "any"
	if now - (panda.lastScary[key] or -1e9) < P.SCARY_GAP_S then
		return nil
	end
	local s = Audio.play("panda_scary", { pos = pos })
	if s then
		panda.lastScary[key] = now
		panda.scary += 1
	end
	return s
end
handlers.feel.pandaScary = function(info)
	Audio.pandaScary(info and info.boss or info and info.model, info and info.at)
end

-- Net handlers (the s2c remotes this controller reads; also called by checks as handlers.net["Family.Name"](payload)).
local ANNOUNCE = {
	titanSoon = "titan_soon", titanHere = "titan_arrive", titanBeaten = "announce", titanMore = "announce", titanLeaving = "titan_leaving",
	rushStart = "rush_start", rushEnd = "rush_end", titanBeatenGlobal = "announce",
}
local ANNOUNCE_M7 = { giantHere = "giant_here", meterFull = "meter_full", underdog = "underdog" }
handlers.net["Events.Announce"] = function(p)
	if typeof(p) ~= "table" then
		return
	end
	local key = ANNOUNCE[p.key]
	if key then
		Audio.play(key, { own = true }) -- 2D, the whole server on purpose (as the banner)
		return
	end
	-- M7: the Boss Hour start, the meter, UNDERDOG! (2D, the whole server, as the banner), and the two calendar starts (the uploaded callouts again)
	local k7 = ANNOUNCE_M7[p.key]
	if k7 then
		Audio.play(k7, { own = true })
		return
	end
	local reuse = CFG.M7.CALENDAR_REUSE[p.key]
	if reuse and flagOn(CFG.M7.FLAGS[p.key]) then
		Audio.play(reuse.key, { own = true, speed = reuse.speed })
	end
end
-- Profile.Notice zoneReady (Systems/ZoneGoals, once per zone per player, never in the tutorial): "ZONE n READY!"
handlers.net["Profile.Notice"] = function(p)
	if typeof(p) == "table" and p.kind == "zoneReady" then
		Audio.play("zone_ready", { own = true })
	end
end
handlers.net["Fight.State"] = function(p)
	if typeof(p) ~= "table" then
		return
	end
	if p.state == "started" then
		fightCid = if typeof(p.creatureId) == "string" then p.creatureId else nil
		fightAttackSeen = false
		fightHearts.hearts = if typeof(p.hearts) == "number" then p.hearts else 0
		stopHeartbeat()
		Audio.duck("fight", CFG.DUCK.fight[1], 600) -- released by the fight's end; 600 s is only a failsafe
		Audio.play("fight_start", { own = true })
		bossVoice(nil, p.creatureId, "call")
		-- the boss it is in: the model is drawn by the time the call matters; the voice is 2D (own fight)
	elseif p.state == "loss" or p.state == "run" then
		fightCid = nil
		stopHeartbeat()
		Audio.release("fight")
		local wait = math.max(0, lastHeartImpactAt + CFG.LAST_HEART_IMPACT.lossAfter - clock())
		if wait > 0 then
			task.delay(wait, function()
				Audio.play("fight_lost", { own = true })
			end)
		else
			Audio.play("fight_lost", { own = true })
		end
	elseif p.state == "win" then
		fightCid = nil
		stopHeartbeat()
		Audio.release("fight")
		if typeof(p.giant) == "table" then
			-- M7: the giant win, a tone step higher per star above the first; after boss_defeat's sting so the two do not stack
			local stars = if typeof(p.giant.stars) == "number" then p.giant.stars else 0
			local speed = CFG.M7.STAR_STEP ^ math.clamp(stars - 1, 0, 4)
			task.delay(CFG.M7.WIN_DELAY_S, function()
				Audio.play("giant_win", { own = true, speed = speed })
			end)
		end
	end
end
handlers.net["Fight.Heart"] = function(p)
	if typeof(p) == "table" and typeof(p.hearts) == "number" then
		fightHearts.hearts = p.hearts
	end
end
handlers.net["Bag.State"] = function(p)
	if typeof(p) ~= "table" then
		return
	end
	local tier = if typeof(p.tier) == "number" then p.tier else bag.tier
	if typeof(p.strengthLevel) == "number" then
		bag.level = p.strengthLevel
	end
	if tier ~= bag.tier then
		local was = bag.tier
		bag.tier = tier
		if tier > was and bag.seen then
			Audio.play("brick_snap", { pos = selfPoint() }) -- the next bag: a snap at the bag
		end
	end
	bag.seen = true
end
handlers.net["Profile.Changed"] = function(p)
	if typeof(p) == "table" and typeof(p.strengthLevel) == "number" then
		bag.level = p.strengthLevel
		bag.tier = Config.Bag.TIER(p.strengthLevel) -- M75-SND (scripter D's line): 7 for Strength 31..35 only while BAG7 is on, else 6
	end
end
-- M4-GATE-2 triggers (the map's rows that the first wiring left unbuilt; all silent while their key has no id):
--   carry steps and the landing step (carry_step, 3D at the carrier), the dropped boss that ran out (pop_deflate), the delivery crate
--   (crate_knock), the spin's slowing ticks (ui_press x1.3 down to x1.0, the reveal follows), the pet's idle chirp (pet_chirp, own pet only,
--   one per CHIRP_GAP_S, never in a fight). No per-frame work: a timed loop while carrying, a timed loop for the chirp.
local carryLoopToken = 0
local carryLandConn: any = nil
local droppedBoss = false
local lastChirpAt = -1e9
local lastCrateCount: number? = nil

local function stopCarrySteps()
	carryLoopToken += 1
	if carryLandConn then
		carryLandConn:Disconnect()
		carryLandConn = nil
	end
end

local function humanoid(): Humanoid?
	local c = Players.LocalPlayer and Players.LocalPlayer.Character
	return c and c:FindFirstChildOfClass("Humanoid") or nil
end

local function carryStep(landing: boolean)
	Audio.play("carry_step", { pos = selfPoint(), db = if landing then CFG.CARRY_LAND_DB else nil })
end
Audio.handlers.carryStep = carryStep

local function startCarrySteps()
	stopCarrySteps()
	local token = carryLoopToken
	local hum = humanoid()
	if hum and not isDry() then
		carryLandConn = hum.StateChanged:Connect(function(_old, new)
			if new == Enum.HumanoidStateType.Landed and carriedCid then
				carryStep(true)
			end
		end)
	end
	task.spawn(function()
		while token == carryLoopToken and carriedCid do
			local h = humanoid()
			if CFG.CARRY_STEPS == true and h and h.MoveDirection.Magnitude > 0.1 and h.FloorMaterial ~= Enum.Material.Air then
				carryStep(false)
			end
			local speed = if h then math.max(h.WalkSpeed, 8) else 24
			task.wait(CFG.CARRY_STEP_S * 24 / speed)
		end
	end)
end

handlers.net["Carry.State"] = function(p)
	if typeof(p) == "table" then
		if p.state == "carrying" and typeof(p.creatureId) == "string" then
			droppedBoss = false
			local was = carriedCid
			carriedCid = p.creatureId
			if was == nil then
				startCarrySteps()
			end
		elseif p.state == "dropped" then
			carriedCid = nil
			stopCarrySteps()
			droppedBoss = true
		elseif p.state == "none" or p.state == "placed" then
			carriedCid = nil
			stopCarrySteps()
			if p.state == "none" and droppedBoss then
				Audio.play("pop_deflate", { own = true }) -- the dropped boss's 5 s ran out
			end
			droppedBoss = false
		end
	end
end
handlers.net["Base.Crate"] = function(p)
	if typeof(p) ~= "table" or typeof(p.items) ~= "table" then
		return
	end
	local n = #p.items
	if lastCrateCount ~= nil and n > lastCrateCount then
		Audio.play("crate_knock", { pos = selfPoint() }) -- a boss arrived in the crate (the join's first state is not an arrival)
	end
	lastCrateCount = n
end

-- The pet's idle chirp: called every CHIRP_LOOP_S seconds; plays at the player's own shown pet, never in a fight, at most one per
-- CHIRP_GAP_S (counted from the last one that was heard). Returns the Sound or nil.
local function petChirp()
	if clock() - lastChirpAt < CFG.CHIRP_GAP_S then
		return nil
	end
	local Fight = ctl("Fight")
	if Fight and Fight.active and Fight.active() then
		return nil
	end
	local Pets = ctl("Pets")
	if not (Pets and Pets.seam and Pets.seam.records) then
		return nil
	end
	local lp = Players.LocalPlayer
	local me = Audio._userId or (lp and lp.UserId)
	for _, rec in pairs(Pets.seam.records()) do
		if rec.kind == "follow" and rec.owner == me and rec.body and rec.body.Parent then
			local s = Audio.play("pet_chirp", { pos = rec.body.Position })
			if s then
				lastChirpAt = clock()
			end
			return s
		end
	end
	return nil
end
Audio.handlers.petChirp = petChirp
Audio._userId = nil :: number? -- test seam: the local player's id when there is no LocalPlayer (edit mode)
handlers.net["Offline.Result"] = function(p)
	if typeof(p) == "table" and p.ok then
		Audio.play("cash_big", { own = true })
		Audio.play("coin_run", { own = true })
	end
end
handlers.net["Shop.Grant"] = function(p)
	if typeof(p) == "table" and p.ok then
		Audio.play("cash_big", { own = true })
		-- M4-INT-5: the coin run is for cash PACKS (product_cash_*), not every key with "cash" in it (the 2x Cash pass)
		if typeof(p.key) == "string" and string.sub(p.key, 1, 8) == "product_" and string.find(p.key, "cash", 1, true) then
			Audio.play("coin_run", { own = true })
		end
	end
end
handlers.net["Shop.SpinResult"] = function(p)
	if typeof(p) == "table" and p.ok then
		local t = if typeof(p.tier) == "number" then math.clamp(math.floor(p.tier), 1, 6) else 1
		Audio.duck("spin", CFG.DUCK.spin[1], CFG.DUCK.spin[2])
		-- the slowing ticks (M4-GATE-2), then the reveal; with the tick key silent the reveal plays at once, as before
		local first = Audio.play("ui_press", { own = true, speed = CFG.SPIN_TICKS[1].speed })
		if first then
			for i = 2, #CFG.SPIN_TICKS do
				local row = CFG.SPIN_TICKS[i]
				task.delay(row.at, function()
					Audio.play("ui_press", { own = true, speed = row.speed })
				end)
			end
			task.delay(CFG.SPIN_REVEAL_DELAY_S, function()
				Audio.play("upgrade_buy", { own = true, speed = CFG.SPIN_SPEED[t] })
			end)
		else
			Audio.play("upgrade_buy", { own = true, speed = CFG.SPIN_SPEED[t] })
		end
	end
end
handlers.net["Upgrades.State"] = function(p)
	if typeof(p) ~= "table" then
		return
	end
	local aff = p.affordable == true
	if aff and not lastAffordable then
		local now = clock()
		local Fight = ctl("Fight")
		local fighting = Fight and Fight.active and Fight.active()
		if now - lastTickAt.dot >= CFG.CASH_TICK_DOT_S and not fighting then
			lastTickAt.dot = now
			Audio.play("cash_tick", { own = true })
		end
	end
	lastAffordable = aff
end

-- ================================================================================================ M5 (S-2, m5-sound-map.md)
-- The fight-back (Controllers/FightEvents: windup, countered, hit, moved, ended), the Kit's fun-layer kinds, the reward / zone / boost / tutorial
-- remotes. Every handler is guarded (a module or remote that is not there yet only means that source stays silent) and plays through Audio.play, so
-- an M5 key with id 0 is silent. Wave-2 systems (Rewards, Tutorial, zone card, alerts) are wired to their contract signals.
local stackLog: { number } = {}
-- the fun layer: never more than STACK.n sounds inside STACK.window (m5-fun-ui section 5)
local function stackOk(): boolean
	local now = clock()
	local S = CFG.STACK
	for i = #stackLog, 1, -1 do
		if now - stackLog[i] >= S.window then
			table.remove(stackLog, i)
		end
	end
	if #stackLog >= S.n then
		return false
	end
	table.insert(stackLog, now)
	return true
end
local function tutorialActive(): boolean
	local T = ctl("Tutorial")
	return T ~= nil and type(T.active) == "function" and T.active() == true
end

-- The wind-up plan for one key (pure; checks read it): speed, start TimePosition and start delay so a riser ends at strikeAt.
-- windupS = the attack's wind-up length, rem = seconds left to strikeAt now (<= windupS), tier = the boss's tier.
function Audio.windupPlan(key: string, windupS: number, rem: number, tier: number): (number, number, number)
	local W = CFG.WINDUP
	local slow = if tier >= W.slowTier then W.slow else 1
	if W.align[key] ~= "end" then
		return slow, 0, 0
	end
	local len = (CFG.KEYS_M5[key] or { len = 1 }).len
	local speed = math.clamp(len / math.max(windupS, 0.05), W.speedMin, W.speedMax) * slow
	local from = math.max(0, len - rem * speed)
	local delay = math.max(0, rem - (len - from) / speed)
	return speed, from, delay
end

local windupToken = 0
local windupSound: Sound? = nil
local windupEndsAt = -1e9
local function stopWindup()
	windupToken += 1
	local s = windupSound
	windupSound = nil
	if s and clock() < windupEndsAt and not isDry() then
		pcall(function()
			s:Stop()
		end)
	end
end

handlers.fight = {}
handlers.fight.windup = function(info)
	if typeof(info) ~= "table" then
		return
	end
	stopWindup()
	fightAttackSeen = true
	local cid = if typeof(info.creatureId) == "string" then info.creatureId else fightCid
	local _zone, tier, bt = bossFacts(info.boss, cid)
	local bodyType = tonumber(info.bodyType) or bt
	local key = windupKeyFor(bodyType, cid)
	local W = CFG.WINDUP
	local a, b = tonumber(info.windupAt), tonumber(info.strikeAt)
	local windupS = if a and b and b > a then b - a else W.defaultS
	local rem = if b then math.clamp(b - workspace:GetServerTimeNow(), 0, windupS) else windupS
	local speed, from, delay = Audio.windupPlan(key, windupS, rem, tier)
	local len = (CFG.KEYS_M5[key] or { len = 1 }).len
	local function start()
		windupSound = Audio.play(key, { own = true, speed = speed, from = from })
		windupEndsAt = clock() + (len - from) / speed
	end
	if delay > 0.01 then
		local my = windupToken
		task.delay(delay, function()
			if windupToken == my then
				start()
			end
		end)
	else
		start()
	end
end
handlers.fight.countered = function(info)
	stopWindup()
	if typeof(info) == "table" and info.mode == "dodge" then
		Audio.play("dodge", { own = true })
		return
	end
	Audio.play("counter_sting", { own = true })
	task.delay(CFG.COUNTER_STAGGER_DELAY_S, function()
		Audio.play("stagger", { own = true })
	end)
end
handlers.fight.hit = function(info)
	stopWindup()
	if not gate("strike", CFG.STRIKE_GATE_S) then
		return
	end
	-- M6: the weighted blow (the creature of this fight; Titan variant is not on this event, so the base weight) unless Feel.playerHit just did
	local hitInfo = if Audio.lastWeighted and clock() - Audio.lastWeighted.at < CFG.STRIKE_GATE_S then Audio.lastWeighted else (if fightCid then Weights.hit(fightCid, nil) else nil)
	local weighted = hitInfo ~= nil and weightedHit(hitInfo)
	if not weighted then
		Audio.play("strike_hit", { own = true })
	end
	-- the heart sound only when the server said a heart was lost (hit carries hearts left): the last heart or one of several
	local hearts = if typeof(info) == "table" then tonumber(info.hearts) else nil
	if hearts ~= nil then
		if info.last == true or hearts <= 0 then
			if weighted then
				heartLayer(true)
			else
				lastHeartImpactAt = clock()
				Audio.play("heart_last", { own = true })
			end
		elseif weighted then
			heartLayer(false)
		else
			Audio.play("heart_break", { own = true })
		end
	end
end
handlers.fight.moved = function(_info)
	stopWindup()
end
handlers.fight.ended = function(_info)
	stopWindup()
	fightAttackSeen = false
end

-- zone sting: from Zones.Entered (the server's first / repeat word) and the Kit's zone_card kind; one per ZONE_GAP_S
local lastEnteredFirst = false
local function zoneSting(first: boolean)
	if not gate("zone", CFG.ZONE_GAP_S) then
		return
	end
	Audio.play(if first then "zone_first" else "zone_repeat", { own = true })
end
handlers.net["Zones.Entered"] = function(p)
	if typeof(p) ~= "table" then
		return
	end
	lastEnteredFirst = p.first == true
	zoneSting(lastEnteredFirst)
end

-- Rewards.Result: the group and invite rewards and the tutorial's reward (T14 claim). The daily claim's chest sounds come with the card's own
-- Kit kinds (chest_shake, chest_open); the result only marks day 7 (a boss in the result) so the chest_open there is the streak sting.
local day7At = -1e9
local lastChestAt = -1e9
handlers.net["Rewards.Result"] = function(p)
	if typeof(p) ~= "table" or p.ok ~= true then
		return
	end
	if p.action == "group" then
		Audio.play("group_claim", { own = true })
	elseif p.action == "inviteCredit" or p.action == "inviteWelcome" then
		Audio.play("invite_reward", { own = true })
	elseif p.action == "tutorial" then
		Audio.play("tut_done", { own = true })
	elseif p.action == "daily" and p.creatureId ~= nil then
		day7At = clock()
	end
end

-- Boosts.State: a boost appears (boost_start; after a chest sound it waits BOOST_AFTER_CHEST_S) or leaves (boost_end, not in the tutorial).
-- The first message of a session is the join snapshot: nothing plays for boosts that were already running.
local boostLive: { [string]: boolean } = {}
local boostSeen = false
handlers.net["Boosts.State"] = function(p)
	local nowLive: { [string]: boolean } = {}
	if typeof(p) == "table" and typeof(p.timed) == "table" then
		for k, v in pairs(p.timed) do
			if typeof(v) == "table" and (tonumber(v.left) or 0) > 0 then
				nowLive[k] = true
			end
		end
	end
	if boostSeen then
		local started, ended = false, false
		for k in pairs(nowLive) do
			if not boostLive[k] then
				started = true
			end
		end
		for k in pairs(boostLive) do
			if not nowLive[k] then
				ended = true
			end
		end
		if started then
			if clock() - lastChestAt < CFG.CHEST_RECENT_S then
				task.delay(CFG.BOOST_AFTER_CHEST_S, function()
					Audio.play("boost_start", { own = true })
				end)
			else
				Audio.play("boost_start", { own = true })
			end
		elseif ended and not tutorialActive() then
			Audio.play("boost_end", { own = true })
		end
	end
	boostLive, boostSeen = nowLive, true
end

-- the Kit's tick: a count-up step. Cash counts use cash_tick, others ui_count; at most COUNT.max a roll, COUNT.gap apart, +COUNT.step speed each.
local tickRoll = { n = 0, at = -1e9 }
local function kitTick(obj: any)
	local now = clock()
	local C = CFG.COUNT
	if now - tickRoll.at > C.idle then
		tickRoll.n = 0
	end
	if tickRoll.n >= C.max or now - tickRoll.at < C.gap or not stackOk() then
		return
	end
	tickRoll.n += 1
	tickRoll.at = now
	local cash = obj == "cash" or (typeof(obj) == "table" and (obj.cash == true or obj.kind == "cash"))
	Audio.play(if cash then "cash_tick" else "ui_count", { own = true, speed = 1 + (tickRoll.n - 1) * C.step })
end

-- Kit sounds (Ui/Kit.onSound): one sound per press; a press that also plays a result plays only the result.
-- M5 kinds (m5-fun-ui.md section 5): tab, tick, pop, badge, celebrate, reveal, chest_shake, chest_open, stamp, rebirth, zone_card, tut_step, tut_done;
-- "fly", "buy" and "equip" stay silent here (their sounds are played from the results already). An unknown kind is ignored.
local function kitSound(kind: string, obj: any)
	if kind == "press" then
		local at = clock()
		if CFG.PRESS_DEFER then
			task.defer(function()
				if lastResultAt >= at - CFG.PRESS_RESULT_WINDOW_S then
					return
				end
				Audio.play("ui_press", { own = true })
			end)
		else
			Audio.play("ui_press", { own = true })
		end
	elseif kind == "refuse" then
		refuse()
	elseif kind == "toggle" then
		Audio.play("ui_toggle", { own = true })
	elseif kind == "open" then
		Audio.play("ui_open", { own = true })
	elseif kind == "close" then
		Audio.play("ui_close", { own = true })
	elseif kind == "hover" then
		local now = clock()
		if now - lastHoverAt >= CFG.HOVER_GAP_S then
			lastHoverAt = now
			Audio.play("ui_hover", { own = true })
		end
	elseif kind == "tab" then
		if stackOk() then
			Audio.play("ui_tab", { own = true })
		end
	elseif kind == "tick" then
		kitTick(obj)
	elseif kind == "pop" or kind == "tut_done" then -- a bar full, a button turning affordable, a pip filling; a tutorial step done
		if stackOk() then
			Audio.play("ui_pop", { own = true })
		end
	elseif kind == "badge" then
		if not tutorialActive() and gate("badge", CFG.BADGE_GAP_S) and stackOk() then
			Audio.play("ui_badge", { own = true })
		end
	elseif kind == "celebrate" then
		Audio.play("reward_card", { own = true })
	elseif kind == "reveal" then
		local tier = if typeof(obj) == "number" then obj elseif typeof(obj) == "table" then (tonumber(obj.tier) or table.find(Ids.RARITY, obj.rarity)) else nil
		local steps = math.max(0, (tier or CFG.REVEAL_RARE_TIER) - CFG.REVEAL_RARE_TIER)
		Audio.play("reveal_sting", { own = true, speed = CFG.REVEAL_STEP ^ steps })
	elseif kind == "chest_shake" then
		lastChestAt = clock()
		Audio.play("chest_shake", { own = true })
	elseif kind == "chest_open" then
		lastChestAt = clock()
		local day7 = (typeof(obj) == "table" and (obj.day == 7 or obj.streak == true)) or clock() - day7At < CFG.CHEST_RECENT_S
		Audio.play(if day7 then "streak_day7" else "chest_open", { own = true })
	elseif kind == "stamp" then
		if stackOk() then
			Audio.play("ui_stamp", { own = true })
		end
	elseif kind == "rebirth" then
		Audio.play("rebirth_sting", { own = true })
	elseif kind == "zone_card" then
		zoneSting(if typeof(obj) == "table" and typeof(obj.first) == "boolean" then obj.first else lastEnteredFirst)
	elseif kind == "tut_step" then
		if gate("tutStep", CFG.TUT_STEP_GAP_S) and stackOk() then
			Audio.play("tut_step", { own = true })
		end
	end
end
handlers.kit = kitSound

-- A burst's beat (BurstClock.onBeat): beat 1 closes the F count of that burst; a beat that touches plays the bag's thud (tier set, M1
-- stand-in until uploaded) or, in a fight, the body-hit set. Same frame as the avatar's contact.
function Audio.onBeat(ev: any)
	if ev.n == 1 then
		if pendingF then
			fByBurst[ev.burstId] = pendingF
			pendingF = nil
		end
	end
	if not ev.noContact then
		if ev.context == "fight" then
			fightHit(ev)
		else
			bagThud(ev)
		end
	end
end

-- ================================================================================================ wiring
local conns: { any } = {}
local started = false

local function netOn(family: string, name: string, fn: (any) -> ())
	handlers.net[family .. "." .. name] = handlers.net[family .. "." .. name] or fn
	task.spawn(function()
		local Net = require(Shared:WaitForChild("Net"))
		local ok, r = pcall(Net.get, family, name)
		if ok and r and r.OnClientEvent then
			table.insert(conns, r.OnClientEvent:Connect(function(p)
				local ok2, err = pcall(handlers.net[family .. "." .. name], p)
				if not ok2 then
					warn(("[HFB] Audio: %s.%s handler failed: %s"):format(family, name, tostring(err)))
				end
			end))
		end
	end)
end

-- Preload tier A only (the rest loads when first used). Builds those keys' pools now so the first play makes nothing.
function Audio.preload()
	local all: { Instance } = {}
	for li, list in ipairs({ CFG.TIER_A, CFG.TIER_A_M5, CFG.TIER_A_M6, CFG.TIER_A_M7, CFG.TIER_A_M75 }) do
		for _, key in ipairs(list) do
			if key ~= "music" and key ~= "bed_hub" and (li < 4 or (li == 4 and flagOn("GIANT")) or (li == 5 and flagOn("ZONE7"))) then
				local pk: string? = key
				if li >= 4 then
					pk = (resolve(key)) -- the key itself once uploaded, else its fall-back's pool (so the first play makes nothing)
				end
				local pool = if pk then ensurePool(pk) else nil
				if pool then
					for _, v in ipairs(pool.voices) do
						table.insert(all, v.sound)
					end
				end
			end
		end
	end
	if not isDry() then
		preloadList(all)
	end
	return #all
end

function Audio.init()
	if started then
		return
	end
	started = true
	build()
	buildGroups()
	Audio.setVolumes(1, 1)
	local lastBurst = 0
	BurstClock.onBeat(Audio.onBeat)
	BurstClock.onDone(function(burstId: number, entries: { any })
		local rec = fByBurst[burstId]
		fByBurst[burstId] = nil
		lastBurst = burstId
		if TestHooks.get("ReportBeats") ~= true then
			return
		end
		local ok, TestClient = pcall(function()
			return require(script.Parent:WaitForChild("TestClient", 2))
		end)
		if ok and TestClient and TestClient.report then
			local first = entries[1]
			TestClient.report("audio", {
				id = burstId,
				f = rec and rec.count or 0, -- F Play() calls attributed to this burst
				dMs = rec and first and math.floor((rec.at - first.t0) * 1000000 + 0.5) / 1000 or nil, -- F start minus t0
				played = Audio.stats.played, -- Sound.Played events so far (all F voices)
				fPlays = Audio.stats.fPlays,
				thuds = Audio.stats.thuds,
				stings = Audio.stats.stings,
				swishes = Audio.stats.swishes,
				fades = Audio.stats.fades,
			})
		end
	end)
	-- M3: the bag has no Miss any more (an over-held bar lets go as one huss), and a fight Miss is silent (the boss's
	-- wind-up marks it), so the swish is not played from here (the sound stays loaded; no new sound ids).

	-- M4: every other source. Each connect is guarded: a missing module only means that source stays silent.
	task.spawn(function()
		Audio.preload()
		local Feel = ctl("Feel")
		if Feel and type(Feel.onEvent) == "function" then
			table.insert(conns, Feel.onEvent(Audio.onFeel))
		end
		local BM = ctl("BossMoves")
		if BM and BM.onMove and type(BM.onMove.Connect) == "function" then
			table.insert(conns, BM.onMove:Connect(Audio.onMove))
		end
		-- M5: the fight-back's client hub (Controllers/FightEvents, one emitter: Controllers/Fight). Guarded: absent = no fight-back sounds.
		local FE = ctl("FightEvents")
		if FE and type(FE.on) == "function" then
			for name, fn in pairs(handlers.fight) do
				local ok, off = pcall(FE.on, name, fn)
				if ok and off then
					table.insert(conns, off)
				end
			end
		end
		local zl = ctl("ZoneLighting")
		if zl and type(zl.onZone) == "function" then
			table.insert(conns, zl.onZone(Audio.setZone))
		end
		local ui = Players.LocalPlayer:WaitForChild("PlayerScripts"):FindFirstChild("Ui")
		local kitMod = ui and ui:WaitForChild("Kit", 10)
		if kitMod then
			local ok, Kit = pcall(require, kitMod)
			if ok and type(Kit) == "table" and type(Kit.onSound) == "function" then
				table.insert(conns, Kit.onSound(kitSound))
			end
		end
		local settingsMod = ui and ui:WaitForChild("Settings", 10)
		if settingsMod then
			local ok, Settings = pcall(require, settingsMod)
			if ok and type(Settings) == "table" and type(Settings.onChange) == "function" then
				table.insert(conns, Settings.onChange(function(music, effects)
					Audio.setVolumes(music, effects)
				end))
			end
		end
	end)
	for _, r in ipairs({
		{ "Events", "Announce" }, { "Fight", "State" }, { "Fight", "Heart" }, { "Bag", "State" }, { "Profile", "Changed" }, { "Carry", "State" },
		{ "Offline", "Result" }, { "Shop", "Grant" }, { "Shop", "SpinResult" }, { "Upgrades", "State" }, { "Base", "Crate" },
		{ "Zones", "Entered" }, { "Rewards", "Result" }, { "Boosts", "State" }, -- M5
		{ "Profile", "Notice" }, -- M7: zoneReady
	}) do
		netOn(r[1], r[2], handlers.net[r[1] .. "." .. r[2]])
	end
	-- M6: the wind's run gate, every AREA.WIND.DECIDE_S (the same step the real-play probe samples); and the MusicArea hook re-applies the area
	task.spawn(function()
		while started do
			task.wait(CFG.AREA.WIND.DECIDE_S)
			windStep()
		end
	end)
	table.insert(conns, workspace:GetAttributeChangedSignal(TestHooks.PREFIX .. "MusicArea"):Connect(function()
		Audio.setZone(lastZone)
	end))
	pcall(function()
		SoundService:SetAttribute("HFB_Area", Audio.area)
	end)
	-- the pet's idle chirp: one try every CHIRP_LOOP_S (no per-frame work)
	task.spawn(function()
		while started do
			task.wait(CFG.CHIRP_LOOP_S)
			petChirp()
		end
	end)
	-- M7.5: Big Stomp (a poll of the posed state while in zone 7), the own Stampede attributes, every player's PandaRun, and the gate's opening.
	task.spawn(function()
		while started do
			task.wait(CFG.M75.STOMP.POLL_S)
			Audio.stompStep()
		end
	end)
	local lp = Players.LocalPlayer
	if lp then
		Audio.stampedeSet(lp:GetAttribute("Stampede") == true)
		stampede.lostSeen = (function()
			local v = lp:GetAttribute("StampedeLostAt")
			return if type(v) == "number" then v else nil
		end)() -- a value already there at join is not a new scatter
		table.insert(conns, lp:GetAttributeChangedSignal("Stampede"):Connect(function()
			Audio.stampedeSet(lp:GetAttribute("Stampede") == true)
		end))
		table.insert(conns, lp:GetAttributeChangedSignal("StampedeLostAt"):Connect(function()
			Audio.stampedeLost(lp:GetAttribute("StampedeLostAt"))
		end))
	end
	local function watchPanda(pl: Player)
		local attr = CFG.M75.PANDA.ATTRIBUTE
		table.insert(conns, pl:GetAttributeChangedSignal(attr):Connect(function()
			Audio.pandaRun(pl.UserId, pl:GetAttribute(attr))
		end))
	end
	for _, pl in ipairs(Players:GetPlayers()) do
		watchPanda(pl)
	end
	table.insert(conns, Players.PlayerAdded:Connect(watchPanda))
	table.insert(conns, Players.PlayerRemoving:Connect(function(pl)
		panda.token[pl.UserId] = nil
	end))
	do
		local feats = (Config :: any).Features
		local firstSeen = false
		local was = false
		if feats and type(feats.clientChanged) == "function" then
			table.insert(conns, feats.clientChanged("ZONE7", function(on: boolean)
				if firstSeen and on and not was then
					Audio.gate7Open() -- the wall cracks open: once per flag change (never for a player who joins after)
				end
				firstSeen, was = true, on
			end))
		end
	end
	-- Studio hook: AudioShow = '<key>' plays it once, 2D, and clears itself
	if RunService:IsStudio() then
		local function onShow()
			local v = TestHooks.get("AudioShow")
			if typeof(v) == "string" and v ~= "" then
				workspace:SetAttribute(TestHooks.PREFIX .. "AudioShow", nil)
				Audio.play(v, { own = true })
			end
		end
		table.insert(conns, workspace:GetAttributeChangedSignal(TestHooks.PREFIX .. "AudioShow"):Connect(onShow))
		task.defer(onShow)
	end
end

-- ================================================================================================ test seams
local function resetM4()
	for _, pool in pairs(pools) do
		for _, v in ipairs(pool.voices) do
			if v.part then
				v.part:Destroy()
			end
			v.sound:Destroy()
		end
	end
	for _, b in pairs(beds) do
		b.sound:Destroy()
	end
	pools, rows, beds, groupActive, lastStep, lastTake = {}, {}, {}, {}, {}, {}
	currentBed, Audio.bed = nil, nil
	made.sounds, made.parts = 0, 0
	lastResultAt, lastRefuseAt, lastHoverAt = -1e9, -1e9, -1e9
	collectChain.n, collectChain.at = 0, -1e9
	ducks, duckMult, Audio.duckMult = {}, 1, 1
	stopHeartbeat()
	fightHearts.hearts, carriedCid, lastAffordable, lastHeartImpactAt = 0, nil, false, -1e9
	stopCarrySteps()
	droppedBoss, lastChirpAt, lastCrateCount = false, -1e9, nil
	lastTickAt.green, lastTickAt.dot = -1e9, -1e9
	table.clear(gates)
	table.clear(stackLog)
	stopWindup()
	fightCid, fightAttackSeen = nil, false
	bagChain.n, bagChain.at = 0, -1e9
	Audio.lastWeighted = nil
	if wind.sound then
		wind.sound:Destroy()
	end
	wind.sound, wind.on, wind.tween, wind.area = nil, false, nil, "hub"
	lastZone, Audio.area = 0, "hub"
	tickRoll.n, tickRoll.at = 0, -1e9
	lastEnteredFirst, day7At, lastChestAt = false, -1e9, -1e9
	table.clear(boostLive)
	boostSeen = false
	bag.tier, bag.level, bag.seen = 1, 1, nil
	-- M7.5
	Audio.stompTick(nil)
	stampede.on, stampede.looping, stampede.starts, stampede.scatters, stampede.lostSeen = false, false, 0, 0, nil
	stampede.token += 1
	if stampede.tween then
		stampede.tween:Cancel()
		stampede.tween = nil
	end
	if stampede.sound then
		stampede.sound:Destroy()
		stampede.sound = nil
	end
	stomp.warns, stomp.feet = 0, 0
	table.clear(panda.token)
	table.clear(panda.lastScary)
	panda.dashes, panda.slaps, panda.scary = 0, 0, 0
	Audio.gate7Plays = 0
	lastBossStep, lastBossStepN = {}, 0
	for _, t in ipairs({ Audio.counts, Audio.resolved, Audio.requested, Audio.dropped, Audio.silent }) do
		table.clear(t)
	end
	table.clear(Audio.log)
	Audio.bumped = 0
end

-- Audio._setup{ dry = bool, sounds = m4 table?, clock = fn? }: fresh pools and counters. dry: nothing is really played (a voice
-- stays busy for its length on the clock). sounds: a replacement for Skin.Sounds.m4 (a check wires fake ids to test the limits).
function Audio._setup(o: any?)
	o = o or {}
	resetM4()
	dry = o.dry == true
	clock = o.clock or os.clock
	M4 = o.sounds or Sounds.m4 or {}
	-- a check wires fake ids for the M5 keys with sounds5; a check that replaces the M4 table only (AudioM4) gets NO M5 keys, so it stays as it was
	M5 = o.sounds5 or (if o.sounds then {} else Sounds.m5 or {})
	M6 = o.sounds6 or (if o.sounds then {} else Sounds.m6 or {})
	M7 = o.sounds7 or (if o.sounds then {} else Sounds.m7 or {})
	M75 = o.sounds75 or (if o.sounds then {} else Sounds.m75 or {})
	Audio._flags = o.flags
	buildGroups()
	return Audio
end

function Audio._advance() end -- placeholder so a check can call it; the clock is the checker's own function

function Audio.snapshot()
	local sounds, parts = 0, 0
	for _, g in pairs(Audio.groups) do
		for _, d in ipairs(g:GetDescendants()) do
			if d:IsA("Sound") then
				sounds += 1
			end
		end
	end
	local f = if emitterFolder and emitterFolder.Parent then emitterFolder else nil
	if f then
		parts = #f:GetChildren()
		for _, d in ipairs(f:GetDescendants()) do
			if d:IsA("Sound") then
				sounds += 1
			end
		end
	end
	return {
		sounds = sounds, parts = parts, made = table.clone(made), counts = table.clone(Audio.counts), dropped = table.clone(Audio.dropped),
		silent = table.clone(Audio.silent), duck = duckMult, targets = table.clone(Audio.targets), bumped = Audio.bumped or 0, bed = Audio.bed, area = Audio.area, wind = wind.on,
	}
end

function Audio.isWired(key: string): boolean
	return isWired(key)
end
-- M7 (checks): the key that would really play for `key` (itself, or its fall-back), the speed and gain; nil = silence
function Audio.resolveKey(key: string): (string?, number, number?)
	local rk, sp = resolve(key)
	return rk, sp, resolvedGain
end

function Audio.destroy()
	for _, c in ipairs(conns) do
		if type(c) == "function" then
			pcall(c)
		elseif typeof(c) == "RBXScriptConnection" then
			c:Disconnect()
		elseif type(c) == "table" and type(c.Disconnect) == "function" then
			c:Disconnect()
		end
	end
	table.clear(conns)
	started = false
end

return Audio
