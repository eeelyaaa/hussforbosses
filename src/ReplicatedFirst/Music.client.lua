--!nonstrict
-- ReplicatedFirst/Music.client.lua (M4-05, scripter-sound; vault pattern session-music-from-replicatedfirst-rotation-own-dates).
-- Session music, started as early as the shared modules replicate (before the character spawns) and never restarted: this script runs
-- once per join, so a respawn or a window opening cannot restart a track. The track list is Skin.Sounds.m4.music.ids (track A, track B);
-- ids of 0 are not uploaded: with none wired the script exits at once, creates nothing and says nothing (silence is the state until
-- the manager decides on the Higgsfield music licence: manager-todo.md). One track at a time, the next fades in over
-- Config.Audio.MUSIC_CROSSFADE_S as the current one fades out; a lone track crossfades into a second copy of itself.
-- The Sounds sit in the SoundGroup "HFB_Music" (found or made here), whose volume is the Music slider and the ducking: Controllers/Audio
-- owns that. Start volume of a Sound is the skin row's `volume`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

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
if not (okS and okC) then
	return
end
local sounds = Skin.Sounds
local row = sounds and sounds.m4 and sounds.m4.music
if type(row) ~= "table" or type(row.ids) ~= "table" then
	return
end
local urls = {}
for _, id in ipairs(row.ids) do
	local u = Skin.assetUrl(id)
	if u then
		table.insert(urls, u)
	end
end
if #urls == 0 then
	return -- id 0: no music wired
end
local CFG = Config.Audio

local group = SoundService:FindFirstChild("HFB_Music", true)
if not group then
	local g = Instance.new("SoundGroup")
	g.Name = "HFB_Music"
	g.Volume = 1
	g.Parent = SoundService
	group = g
end

-- the rotation: one Sound per listed track (a lone track gets a second copy so it can crossfade into itself)
local list = {}
for i = 1, math.max(2, #urls) do
	local s = Instance.new("Sound")
	s.Name = "Music_" .. i
	s.SoundId = urls[(i - 1) % #urls + 1]
	s.Looped = false
	s.Volume = 0
	s.RollOffMaxDistance = 0
	s.SoundGroup = group
	s.Parent = group
	table.insert(list, s)
end
task.spawn(function()
	pcall(game:GetService("ContentProvider").PreloadAsync, game:GetService("ContentProvider"), list)
end)

local function lengthOf(s: Sound): number
	if s.TimeLength <= 0 then
		local done = false
		s.Loaded:Once(function()
			done = true
		end)
		local t0 = os.clock()
		while not done and not s.IsLoaded and os.clock() - t0 < 10 do
			task.wait(0.1)
		end
	end
	return if s.TimeLength > 0 then s.TimeLength else 30
end

local function fade(s: Sound, to: number, secs: number)
	TweenService:Create(s, TweenInfo.new(secs, Enum.EasingStyle.Linear), { Volume = to }):Play()
end

task.spawn(function()
	local volume = row.volume or 0.12
	local i = 1
	local cross = CFG.MUSIC_CROSSFADE_S
	local cur = list[i]
	cur.TimePosition = 0
	cur:Play()
	fade(cur, volume, CFG.MUSIC_FIRST_FADE_S)
	while true do
		local len = lengthOf(cur)
		task.wait(math.max(1, len - cross))
		local nxt = list[i % #list + 1]
		nxt.TimePosition = 0
		nxt.Volume = 0
		nxt:Play()
		fade(nxt, volume, cross)
		fade(cur, 0, cross)
		local old = cur
		task.delay(cross + 0.1, function()
			old:Stop()
		end)
		cur = nxt
		i = i % #list + 1
	end
end)
