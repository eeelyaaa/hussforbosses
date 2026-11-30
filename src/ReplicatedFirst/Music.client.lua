--!nonstrict
-- ReplicatedFirst/Music.client.lua (M4-05 scripter-sound; M6-AU-1 audio-specialist: music BY AREA, N2 / blocker 4).
-- Session music, started as early as the shared modules replicate and never restarted: this script runs once per join, so a respawn or a
-- window opening cannot restart a track. Two tracks, FREE CREATOR STORE ids (referenced, not uploaded), from Skin.Sounds.m6:
-- music_lobby plays in the hub, music_lane on the lane (Config.Audio.AREA.MUSIC). The area comes from SoundService attribute "HFB_Area"
-- (Controllers/Audio.setZone writes it from ZoneLighting.onZone; absent = hub), and the HFB_MusicArea hook ('hub' | 'lane') overrides it.
-- A change of area crossfades over Config.Audio.MUSIC_CROSSFADE_S: the old track fades out and PAUSES (its place is kept), the new one
-- resumes where it left (or starts at 0 the first time), so re-entering an area never restarts its track. A full track has an ending:
-- each track plays as two copies that crossfade into each other near the end (a lone track crossfades into a second copy of itself).
-- Fall-back: a track whose id fails to load (PreloadAsync status or no length) is dead; its area plays the other track; both dead = silence.
-- With no m6 music wired it falls back to the old Skin.Sounds.m4.music rotation (ids of 0 = silence, nothing made, nothing said).
-- Sounds sit in the SoundGroup "HFB_Music" (the Music slider and ducking: Controllers/Audio owns that). Start volume = the skin row's `volume`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")

local Shared = ReplicatedStorage:WaitForChild("Shared", 30)
if not Shared then
	return
end
local okS, Skin = pcall(function()
	return require(Shared:WaitForChild("Skin"))
end)
local okC, Config = pcall(function()
	return require(Shared:WaitForChild("Config"))
end)
local okT, TestHooks = pcall(function()
	return require(Shared:WaitForChild("TestHooks"))
end)
if not (okS and okC) then
	return
end
local sounds = Skin.Sounds
local CFG = Config.Audio
local AREA = CFG.AREA

local function urlsOf(row: any): { string }
	local out = {}
	if type(row) == "table" and type(row.ids) == "table" then
		for _, id in ipairs(row.ids) do
			local u = Skin.assetUrl(id)
			if u then
				table.insert(out, u)
			end
		end
	end
	return out
end

local m6 = sounds and sounds.m6
local slotRows = {
	hub = m6 and m6[AREA.MUSIC.hub],
	lane = m6 and m6[AREA.MUSIC.lane],
}
local slotUrls = { hub = urlsOf(slotRows.hub), lane = urlsOf(slotRows.lane) }
local legacy = sounds and sounds.m4 and sounds.m4.music
if #slotUrls.hub == 0 and #slotUrls.lane == 0 then
	-- nothing from M6: the old rotation, one track for both areas
	local u = urlsOf(legacy)
	if #u == 0 then
		return -- no music wired: nothing made, nothing said
	end
	slotRows = { hub = legacy, lane = legacy }
	slotUrls = { hub = u, lane = u }
end

local group = SoundService:FindFirstChild("HFB_Music", true)
if not group then
	local g = Instance.new("SoundGroup")
	g.Name = "HFB_Music"
	g.Volume = 1
	g.Parent = SoundService
	group = g
end

-- one entry per area: the two copies, which is current, whether it is dead
local tracks = {}
for _, area in ipairs({ "hub", "lane" }) do
	local urls = slotUrls[area]
	if #urls > 0 then
		local copies = {}
		for i = 1, 2 do
			local s = Instance.new("Sound")
			s.Name = "Music_" .. area .. "_" .. i
			s.SoundId = urls[1]
			s.Looped = false
			s.Volume = 0
			s.RollOffMaxDistance = 0
			s.SoundGroup = group
			s.Parent = group
			table.insert(copies, s)
		end
		tracks[area] = {
			copies = copies,
			cur = 1,
			volume = (slotRows[area] and slotRows[area].volume) or 0.12,
			dead = false,
			started = false,
		}
	end
end
if next(tracks) == nil then
	return
end
-- the load test: a failed status or a file with no length marks the track dead (its area then plays the other track)
for area, t in pairs(tracks) do
	task.spawn(function()
		local failed = false
		local ok = pcall(ContentProvider.PreloadAsync, ContentProvider, t.copies, function(_id, status)
			if status ~= Enum.AssetFetchStatus.Success then
				failed = true
			end
		end)
		if not ok or failed or t.copies[1].TimeLength <= 0 then
			t.dead = true
			warn(("[HFB] Music: %s track did not load; its area falls to the other track"):format(area))
		end
	end)
end

local function areaNow(): string
	if okT then
		local hook = TestHooks.get("MusicArea")
		if hook == "hub" or hook == "lane" then
			return hook
		end
	end
	local a = SoundService:GetAttribute("HFB_Area")
	return if a == "lane" then "lane" else "hub"
end
-- the track an area plays: its own, else the other's, else nothing
local function trackFor(area: string): string?
	local other = if area == "hub" then "lane" else "hub"
	if tracks[area] and not tracks[area].dead then
		return area
	end
	if tracks[other] and not tracks[other].dead then
		return other
	end
	return nil
end

local function fade(s: Sound, to: number, secs: number)
	TweenService:Create(s, TweenInfo.new(secs, Enum.EasingStyle.Linear), { Volume = to }):Play()
end

local function lengthOf(s: Sound): number
	return if s.TimeLength > 0 then s.TimeLength else 60
end

local playingName: string? = nil -- the track that has the floor

-- take a track out: both copies fade down, then pause (TimePosition kept)
local function leave(name: string)
	local t = tracks[name]
	for _, s in ipairs(t.copies) do
		if s.IsPlaying then
			fade(s, 0, CFG.MUSIC_CROSSFADE_S)
			task.delay(CFG.MUSIC_CROSSFADE_S + 0.1, function()
				if s.Volume <= 0.001 and playingName ~= name then
					s:Pause()
				end
			end)
		end
	end
end

-- the track comes in: resume where it was (first time: from 0), the current copy fades up
local function enter(name: string, first: boolean)
	local t = tracks[name]
	local s = t.copies[t.cur]
	local other = t.copies[3 - t.cur]
	if other.IsPlaying and other.Volume <= 0.05 then
		other:Stop()
	end
	if not t.started then
		s.TimePosition = 0
		t.started = true
	end
	s.Volume = if s.IsPlaying then s.Volume else 0
	s:Resume()
	if not s.IsPlaying then
		s:Play()
	end
	fade(s, t.volume, if first then CFG.MUSIC_FIRST_FADE_S else CFG.MUSIC_CROSSFADE_S)
end

-- the driver: every 0.25 s pick the area's track, switch with a crossfade when it differs (never when it is the same: no restart),
-- and roll the playing track into its second copy near its end
task.spawn(function()
	local cross = CFG.MUSIC_CROSSFADE_S
	local first = true
	while true do
		local want = trackFor(areaNow())
		if playingName ~= nil and tracks[playingName].dead then
			-- the playing track died: leave it for the other
			local old = playingName
			playingName = nil
			for _, s in ipairs(tracks[old].copies) do
				s:Stop()
			end
		end
		if want ~= nil and want ~= playingName then
			local old = playingName
			playingName = want
			if old then
				leave(old)
			end
			enter(want, first)
			first = false
		end
		if playingName then
			local t = tracks[playingName]
			local cur = t.copies[t.cur]
			if cur.IsPlaying and cur.TimePosition >= lengthOf(cur) - cross - 0.2 then
				local nxt = t.copies[3 - t.cur]
				nxt.TimePosition = 0
				nxt.Volume = 0
				nxt:Play()
				fade(nxt, t.volume, cross)
				fade(cur, 0, cross)
				local old = cur
				t.cur = 3 - t.cur
				task.delay(cross + 0.1, function()
					if old.Volume <= 0.001 then
						old:Stop()
					end
				end)
			end
		end
		task.wait(0.25)
	end
end)
