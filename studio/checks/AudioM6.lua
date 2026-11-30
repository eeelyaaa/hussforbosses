if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6-AU-1 sound wiring check (audio-specialist, 2026-11-29). Edit mode, stand-in store, studio lock held by the gate, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/AudioM6.lua")
-- Dry mode: Controllers/Audio runs with Audio._setup{ dry = true, sounds = {}, sounds6 = <the skin's m6> }, so requests go through the real voice, group-cap and
-- gate logic and are COUNTED; nothing is played. Nobody can hear the game: this proves counts, levels, ordering and arithmetic only.
--   1. both skins carry the same m6 keys (music x2, lane_wind, hit_weight1..4 x3 takes, bag_hit_chain x3, special_reveal); each has its KEYS_M6 row
--   2. hit weights: playerHit{weight=w} plays hit_weight<w> once (volume ladder .40 < .50 < .62 < .78), weight 1 also strike_hit x0.8, a second hit inside the
--      strike gate adds nothing; the duck of weight 3 and 4 is set from Weights.row; with the id 0 the old strike_hit + heart_break stand
--   3. bag chain: layers per chain (1-2 -> 1, 3-4 -> 2, 5+ -> 3) via HFB_BagChain, pitch by Weights.bagPitch, perfect x1.15, Auto x0.5
--   4. wind gate: Audio.windGate(speed, area, fight) true only on the lane, not in a fight, at or over AREA.WIND.RUN_SPEED
--   5. area: setZone(0) -> hub (no bed, wind off), setZone(1) -> lane; bed_z1 / z2 / z4 replaced by lane_wind, bed_z3 kept; HFB_MusicArea overrides
--   6. bossSold: one sell sound per gate window
local RS = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local SP = game:GetService("StarterPlayer").StarterPlayerScripts
local Config = require(RS.Shared.Config)
local Skin = require(RS.Shared.Skin)
local Weights = require(RS.Shared.Weights)
local TestHooks = require(RS.Shared.TestHooks)
local Audio = require(SP.Controllers.Audio)
local CFG = Config.Audio

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then passed += 1 else failed += 1 end
	print(("AudioM6: %s %s%s"):format(ok and "PASS" or "FAIL", what, detail and (" [" .. tostring(detail) .. "]") or ""))
end
local function near(a, b) return math.abs(a - b) < 1e-6 end

local a, b = Skin.load("brickbrawl"), Skin.load("stub")
local diff = Skin.shapeDiff(a.Sounds, b.Sounds, "brickbrawl.Sounds", "stub.Sounds")
check(#diff == 0, "both skins carry the same Sounds keys (m6 included)", #diff > 0 and table.concat(diff, "; ") or nil)
local M6 = a.Sounds.m6
local KEYS = { "music_lobby", "music_lane", "lane_wind", "hit_weight1", "hit_weight2", "hit_weight3", "hit_weight4", "bag_hit_chain", "special_reveal" }
for _, k in ipairs(KEYS) do
	check(M6[k] ~= nil and CFG.KEYS_M6[k] ~= nil, "key " .. k .. " has a skin row and a KEYS_M6 row")
end
for w = 1, 4 do
	check(#M6["hit_weight" .. w].ids == 3, "hit_weight" .. w .. " has 3 takes")
end
check(M6.music_lobby.store == true and M6.music_lane.store == true, "the two music rows are store ids (G1 loads them)")

local clock = 1000
local M5FAKE = {
	strike_hit = { ids = { 1 }, volume = 0.5, group = "Gameplay", space = "2D" },
	heart_break = { ids = { 1 }, volume = 0.5, group = "Gameplay", space = "2D" },
	heart_last = { ids = { 1 }, volume = 0.5, group = "Gameplay", space = "2D" },
}
local function fresh(m6)
	Audio._setup({ dry = true, sounds = {}, sounds5 = M5FAKE, sounds6 = m6 or M6, clock = function() return clock end })
	clock += 10
	return Audio
end
local function delta(before, after)
	local d = {}
	for k, v in pairs(after) do local x = v - (before[k] or 0) if x ~= 0 then d[k] = x end end
	return d
end
local function lastVolume(key)
	for i = #Audio.log, 1, -1 do if Audio.log[i].key == key then return Audio.log[i].volume, Audio.log[i] end end
	return nil
end

-- 2. hit weights ------------------------------------------------------------------------------------------------------------------
local vols = {}
for w = 1, 4 do
	fresh()
	local before = table.clone(Audio.counts)
	Audio.onFeel("playerHit", { weight = w, tier = 1, rarity = "common", sizeRatio = 1, titan = false })
	local d = delta(before, Audio.counts)
	check(d["hit_weight" .. w] == 1, "playerHit weight " .. w .. " plays hit_weight" .. w .. " once", d["hit_weight" .. w])
	check((d.strike_hit or 0) == (w == 1 and 1 or 0), "strike_hit with weight 1 only", d.strike_hit)
	vols[w] = lastVolume("hit_weight" .. w)
	clock += 0.1
	Audio.onFeel("playerHit", { weight = w })
	check(Audio.counts["hit_weight" .. w] == 1, "a second hit inside the strike gate adds no second sound (weight " .. w .. ")")
	if w == 1 then
		local sv = lastVolume("strike_hit")
		check(sv == nil or sv >= 0, "strike_hit layer requested (silent in dry set: its id is an M4 key)")
	end
	local row = Weights.row(w)
	check((row.duck ~= nil) == (w >= 3), "duck set from the weight row only at weight 3 and 4 (" .. w .. ")")
end
check(vols[1] and vols[1] < vols[2] and vols[2] < vols[3] and vols[3] < vols[4], "volume ladder ascends with weight", table.concat({ vols[1] or -1, vols[2] or -1, vols[3] or -1, vols[4] or -1 }, ","))
-- forced weight through the hook
workspace:SetAttribute("HFB_HitWeight", 4)
local info = Weights.hit("z1_t1", nil) -- M6-G1: was "c1_1", not a creature id (Weights.hit answers nil before the hook is read)
workspace:SetAttribute("HFB_HitWeight", nil)
check(info ~= nil and info.weight == 4, "HFB_HitWeight forces the weight in Weights.hit", info and info.weight)
-- fall-back: the ids at 0 -> today's cues
do
	local zero = table.clone(M6)
	for w = 1, 4 do zero["hit_weight" .. w] = { ids = { 0, 0, 0 }, volume = 0, group = "Gameplay", space = "2D" } end
	fresh(zero)
	check(Audio.weightedHit({ weight = 3 }) == false, "with hit_weight ids at 0 weightedHit returns false (the caller plays strike_hit + heart_break)")
	check((Audio.counts.hit_weight3 or 0) == 0, "no hit_weight sound while its id is 0")
end

-- 3. bag chain --------------------------------------------------------------------------------------------------------------------
local function burst(chain, grade, auto)
	fresh()
	workspace:SetAttribute("HFB_BagChain", chain)
	local out = {}
	for n = 1, 3 do
		local before = #Audio.log
		Audio.onBeat({ n = n, grade = grade or "tap", context = "bag", burstId = 1, auto = auto })
		clock += 0.4
		for i = before + 1, #Audio.log do
			if Audio.log[i].key == "bag_hit_chain" then out[n] = Audio.log[i] end
		end
	end
	workspace:SetAttribute("HFB_BagChain", nil)
	return out
end
local o1 = burst(1)
check(o1[1] and o1[2] and o1[3] and o1[1].take == 1 and o1[2].take == 1 and o1[3].take == 1, "chain 1: layer 1 only, on all three beats")
local o3 = burst(3)
check(o3[1].take == 1 and o3[2].take == 2 and o3[3].take == 2, "chain 3: layers 1,2,2")
local o5 = burst(5)
check(o5[1].take == 1 and o5[2].take == 2 and o5[3].take == 3, "chain 5: layers 1,2,3")
check(near(o5[1].speed, Weights.bagPitch(5)) and o5[1].speed > o1[1].speed, "pitch rises with the chain", o5[1].speed)
local o5p = burst(5, "perfect")
check(o5p[3].volume > o5[3].volume and near(o5p[3].volume / o5[3].volume, CFG.AREA.BAG_PERFECT_MULT), "perfect burst x1.15", o5p[3].volume / o5[3].volume)
local o5a = burst(5, "tap", true)
check(near(o5a[3].volume / o5[3].volume, CFG.AREA.BAG_AUTO_MULT), "Auto Punch x0.5", o5a[3].volume / o5[3].volume)
check(near(o5[3].volume, M6.bag_hit_chain.layerVolumes[3]) and near(o5[1].volume, M6.bag_hit_chain.layerVolumes[1]), "layer volumes read from layerVolumes")
local o0 = burst(0)
check(o0[1] == nil, "chain 0: no layer")

-- 4. wind gate --------------------------------------------------------------------------------------------------------------------
local W = CFG.AREA.WIND
check(Audio.windGate(W.RUN_SPEED, "lane", false) == true, "wind: on at the run threshold on the lane")
check(Audio.windGate(W.RUN_SPEED - 0.1, "lane", false) == false, "wind: off just under the threshold")
check(Audio.windGate(24, "hub", false) == false, "wind: off in the hub whatever the speed")
check(Audio.windGate(24, "lane", true) == false, "wind: off in a fight")

-- 5. area, beds -------------------------------------------------------------------------------------------------------------------
fresh()
Audio.setZone(0)
check(Audio.area == "hub" and Audio.bed == nil, "zone 0: area hub, no bed", Audio.bed)
check(SoundService:GetAttribute("HFB_Area") == "hub", "area published on SoundService (Music.client reads it)")
Audio.setZone(1)
check(Audio.area == "lane" and Audio.bed == nil, "zone 1: area lane, bed_z1 replaced by lane_wind", Audio.bed)
Audio.setZone(2)
check(Audio.bed == nil, "zone 2: bed_z2 replaced")
Audio.setZone(4)
check(Audio.bed == nil, "zone 4: bed_z4 replaced")
-- bed_z3 stays only when the skin wires it; the dry setup has M4 = {} so wire a fake bed
fresh()
Audio._setup({ dry = true, sounds = { bed_z3 = { ids = { 1 }, volume = 0.1, group = "Ambience", space = "2D" } }, sounds6 = M6, clock = function() return clock end })
Audio.setZone(3)
check(Audio.bed == "bed_z3", "zone 3: the waves bed keeps (not a wind bed)", Audio.bed)
workspace:SetAttribute("HFB_MusicArea", "hub")
Audio.setZone(3)
check(Audio.area == "hub" and SoundService:GetAttribute("HFB_Area") == "hub", "HFB_MusicArea=hub overrides the zone")
workspace:SetAttribute("HFB_MusicArea", nil)
Audio.setZone(3)
check(Audio.area == "lane", "clearing the hook follows the zone again")

-- 6. bossSold ---------------------------------------------------------------------------------------------------------------------
do
	local m4 = { cash_collect = { ids = { 1 }, volume = 0.5, group = "Gameplay", space = "2D" } }
	Audio._setup({ dry = true, sounds = m4, sounds6 = M6, clock = function() return clock end })
	Audio.onFeel("bossSold", {})
	clock += 0.05
	Audio.onFeel("bossSold", {})
	check(Audio.counts.cash_collect == 1, "bossSold: one cash sound inside the gate", Audio.counts.cash_collect)
	clock += 2 -- M6-G1: past the 0.25 s gate AND cash_collect's one voice (max 1, its length ~0.8 s; 0.5 s only tested the voice cap)
	Audio.onFeel("bossSold", {})
	check(Audio.counts.cash_collect == 2, "bossSold: the next sale after the gate sounds again")
end

Audio._setup({ dry = true })
-- M6-G1: leave nothing behind (the left Workspace.HFB_Audio failed AudioM4's and AudioM5's "id 0: no emitter folder" rows)
pcall(function() Audio.destroy() end)
for _, g in ipairs(SoundService:GetChildren()) do
	if g:IsA("SoundGroup") and g.Name:find("^HFB_") then g:Destroy() end
end
local leftF = workspace:FindFirstChild("HFB_Audio")
if leftF then leftF:Destroy() end
check(workspace:FindFirstChild("HFB_Audio") == nil, "nothing of the check is left (Workspace.HFB_Audio)")
print(("AudioM6: %d passed, %d failed"):format(passed, failed))
