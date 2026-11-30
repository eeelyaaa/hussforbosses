if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6-AU-1 REAL-PLAY audio probe (audio-specialist, 2026-11-29). A CLIENT probe, installed by the gate driver as
-- StarterPlayer.StarterPlayerScripts.HFB_AudioM6Probe (guard line stripped) and removed after; Studio only, never ships.
-- Nobody can hear: it reads which Sound objects are PLAYING and at what Volume, over time, and what the code did.
--   workspace attribute AudioM6Probe = "load"   one-off: PreloadAsync on the two store music ids and the 16 effect ids, report status + TimeLength
--   AudioM6Probe = "sample"                     start sampling every 0.25 s (the wind step) for AudioM6Probe_S seconds (default 20), then report
--   AudioM6Probe = "hit:<w>"                    HFB_HitWeight = w and Audio.onFeel("playerHit") now; report the hit_weight Sounds playing + volumes
--   AudioM6Probe = "bag:<chain>"                HFB_BagChain = chain, three Audio.onBeat beats (n = 1..3) 0.3 s apart; report the bag_hit_chain voices
--   AudioM6Probe = "read"                       one report now
-- Reports go through Profile.TestReport name "audm6" (< 1 KB each): { t = clock, area, zone, musicPlaying = { name = vol }, wind = {on,vol,speed,playing},
-- group = { Music = vol, Ambience = vol }, ... }. The gate drives it: stand in the hub, then walk through the gate into the lane and run, stop, run,
-- and compare: hub = Music_hub_* playing, wind 0; lane = Music_lane_* playing (hub paused), wind 0.06 only while speed >= 6 and not in a fight.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local HttpService = game:GetService("HttpService")
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local RS = game:GetService("ReplicatedStorage")
local Net = require(RS:WaitForChild("Shared"):WaitForChild("Net"))
local Skin = require(RS.Shared.Skin)
local Audio = require(script.Parent:WaitForChild("Controllers"):WaitForChild("Audio"))

local function send(t)
	local js = HttpService:JSONEncode(t)
	pcall(function() Net.get("Profile", "TestReport"):FireServer({ name = "audm6", json = js:sub(1, 900) }) end)
	print("[AudM6] " .. js:sub(1, 900))
end
local function r3(x) return math.floor((x or 0) * 1000 + 0.5) / 1000 end

local function snap()
	local music = {}
	local mg = SoundService:FindFirstChild("HFB_Music", true)
	if mg then
		for _, s in ipairs(mg:GetChildren()) do
			if s:IsA("Sound") and s.IsPlaying then music[s.Name] = r3(s.Volume) .. "@" .. math.floor(s.TimePosition) end
		end
	end
	local g = {}
	for _, n in ipairs({ "Music", "Ambience", "Gameplay" }) do
		local x = Audio.groups[n]
		g[n] = x and r3(x.Volume) or nil
	end
	local w = Audio.wind
	return {
		t = r3(os.clock()), area = Audio.area, hub = SoundService:GetAttribute("HFB_Area"), music = music, group = g,
		wind = { on = w.on, vol = w.sound and r3(w.sound.Volume) or nil, playing = w.sound and w.sound.IsPlaying or false, speed = r3(w.speed) },
		bed = Audio.bed, duck = r3(Audio.duckMult),
	}
end

local function loadTest()
	local out = { store = {}, fx = {} }
	local M6 = Skin.Sounds.m6
	local function test(label, id, bucket)
		local s = Instance.new("Sound")
		s.SoundId = Skin.assetUrl(id) or ""
		s.Volume = 0
		s.Parent = SoundService -- M6-G1: an unparented Sound never reports its TimeLength (every row read 0 s)
		local status = "none"
		pcall(ContentProvider.PreloadAsync, ContentProvider, { s }, function(_, st) status = st.Name end)
		local t0 = os.clock()
		while not s.IsLoaded and os.clock() - t0 < 5 do task.wait(0.1) end
		bucket[label] = status .. "/" .. r3(s.TimeLength) .. "s" .. (s.IsLoaded and "" or "/notLoaded")
		s:Destroy()
	end
	test("lobby", M6.music_lobby.ids[1], out.store)
	test("lane", M6.music_lane.ids[1], out.store)
	for _, k in ipairs({ "lane_wind", "hit_weight1", "hit_weight2", "hit_weight3", "hit_weight4", "bag_hit_chain" }) do
		for i, id in ipairs(M6[k].ids) do test(k .. "_" .. i, id, out.fx) end
	end
	send(out.store)
	send(out.fx)
end

local function voices(prefix)
	local out = {}
	for _, g in pairs(Audio.groups) do
		for _, d in ipairs(g:GetDescendants()) do
			if d:IsA("Sound") and d.Name:find(prefix, 1, true) == 1 and d.IsPlaying then out[d.Name] = r3(d.Volume) end
		end
	end
	return out
end

local sampling = false
local function sample(secs)
	if sampling then return end
	sampling = true
	task.spawn(function()
		local rows, t0 = {}, os.clock()
		while os.clock() - t0 < secs do
			local s = snap()
			local mu = {}
			for k in pairs(s.music) do table.insert(mu, k) end
			table.sort(mu)
			table.insert(rows, ("%.1f|%s|%s|w%s%.3f|%.1f"):format(os.clock() - t0, s.area, table.concat(mu, "+"), s.wind.on and "1" or "0", s.wind.vol or 0, s.wind.speed))
			task.wait(0.25)
		end
		-- 900 chars per report: send in chunks
		local chunk = {}
		for _, row in ipairs(rows) do
			table.insert(chunk, row)
			if #table.concat(chunk, ";") > 760 then send({ rows = table.concat(chunk, ";") }) chunk = {} end
		end
		if #chunk > 0 then send({ rows = table.concat(chunk, ";") }) end
		sampling = false
	end)
end

local function act(cmd)
	if cmd == "load" then
		loadTest()
	elseif cmd == "read" then
		send(snap())
	elseif cmd == "sample" then
		sample(tonumber(workspace:GetAttribute("AudioM6Probe_S")) or 20)
	elseif cmd:sub(1, 4) == "hit:" then
		local w = tonumber(cmd:sub(5)) or 1
		workspace:SetAttribute("HFB_HitWeight", w)
		Audio.onFeel("playerHit", { weight = w })
		task.wait(0.15)
		send({ hit = w, playing = voices("hit_weight"), strike = voices("strike_hit"), duck = r3(Audio.duckMult) })
		workspace:SetAttribute("HFB_HitWeight", nil)
	elseif cmd:sub(1, 4) == "bag:" then
		local c = tonumber(cmd:sub(5)) or 1
		workspace:SetAttribute("HFB_BagChain", c)
		local seen = {}
		for n = 1, 3 do
			Audio.onBeat({ n = n, grade = "tap", context = "bag", burstId = 9000 + n })
			task.wait(0.05)
			local v = voices("bag_hit_chain")
			for k, x in pairs(v) do seen[k] = x end
			task.wait(0.25)
		end
		send({ chain = c, voices = seen })
		workspace:SetAttribute("HFB_BagChain", nil)
	end
end

workspace:GetAttributeChangedSignal("AudioM6Probe"):Connect(function()
	local v = workspace:GetAttribute("AudioM6Probe")
	if typeof(v) == "string" and v ~= "" then
		workspace:SetAttribute("AudioM6Probe", nil)
		local ok, err = pcall(act, v)
		if not ok then send({ err = tostring(err) }) end
	end
end)
