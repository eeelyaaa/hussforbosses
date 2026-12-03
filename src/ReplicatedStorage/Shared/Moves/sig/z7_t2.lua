--!nonstrict
-- Moves/sig/z7_t2: Bonk Dome (M75-MOVES), a charger (charger.lua: Headbutt Ram's set, the diagonal-pair walk, hooves planted by their lowest corner). Head = the bone dome,
-- FistL / FistR = the front legs, LegL / LegR = the hind legs. Personality: PAWS, CHARGES, HEADBUTTS, SEES STARS after its own headbutt.
--   attack    0.45 s: the charger's own (paws the right hoof twice as the wind-up builds, half a step back and a crouch, the rush of 0.2 H landing the dome on the impact
--             frame at 0.21 s, strike part Head: BossFx's cubes are the STARS, Effects creatureFx.z7_t2 puff yellow and white) and then THE DIZZY: the dome rings and the head
--             wobbles (roll +-8, 0.06 s a swing, settling), the body staggering a hair side to side, until 0.45 s.
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, the dizzy longer, then the charger's gloat.
--   idle      the charger's, plus a head-shake every 3 s ("sees stars" by itself): roll +-10 twice.
local Charger = require(script.Parent.Parent.charger)
local Geo = require(script.Parent.Parent._geo7)
local Lib = require(script.Parent.Parent._lib)
local Z = require(script.Parent.Parent._z7)
local K, rest, R = Lib.K, Lib.rest, Z.R

local geo = Geo.z7_t2

local function strike(windup, endT)
	local keys = Charger.strike(geo, windup, endT) -- (keys, tBop)
	local ti = windup + 0.06
	-- the dome's keys after the impact are replaced by the dizzy wobble
	local out = {}
	for _, k in ipairs(keys) do
		if k.pose.Head and k.t > ti + 1e-6 then
			local pose = {}
			for g, p in pairs(k.pose) do
				if g ~= "Head" then
					pose[g] = p
				end
			end
			if next(pose) ~= nil then
				table.insert(out, { t = k.t, ease = k.ease, pose = pose })
			end
		else
			table.insert(out, k)
		end
	end
	local butt = { r = { -30, 0, 0 }, p = { 0, -0.02, -0.15 } }
	local function wob(r, z)
		return { r = { r, 0, z }, p = { 0, -0.02, -0.12 } }
	end
	table.insert(out, K(ti + 0.03, "Quad", { Head = wob(-22, 8) }))
	table.insert(out, K(ti + 0.09, "Quad", { Head = wob(-16, -8) }))
	table.insert(out, K(ti + 0.15, "Quad", { Head = wob(-10, 6) }))
	table.insert(out, K(ti + 0.20, "Quad", { Head = wob(-4, -4) }))
	-- (the Back recovery key of the original keeps the final rest: the head's own was dropped above, so add it)
	table.insert(out, K(endT, "Back", { Head = rest() }))
	-- the body staggers a hair with it
	table.insert(out, K(ti + 0.08, "Quad", { Body = { p = { 0, 0, -0.2 }, r = { 0, 3, 0 }, s = { 1.06, 0.94, 1.06 } } }))
	table.insert(out, K(ti + 0.14, "Quad", { Body = { p = { 0, 0, -0.2 }, r = { 0, -3, 0 }, s = { 1.04, 0.96, 1.04 } } }))
	return Lib.sorted(Lib.mergeSameTime(out))
end

-- M75-MERGE: the charger's gloat holds the head tucked 14 on its last key; Z7Moves F asks every overlay to end at rest, so the
-- last key brings the head home too (same time, same "Back" ease as the body's return)
local function gloatKeys(t0)
	local keys = Charger.gloatKeys(geo, t0)
	local last = keys[#keys]
	last.pose.Head = rest()
	return keys
end

local pair = Lib.attackPair(strike, gloatKeys, { strike = "Head", second = true })
pair.gloat = { length = 0.35, keys = gloatKeys(0) }
pair.cheer = pair.gloat

-- M75-LAB: the walk. Bonk Dome's FistL / FistR hang 0.37 H ABOVE the pad at rest (the pivot is at 0.54 H, the box 0.17 H below it): they are the arms, not forefeet, so
-- only LegL / LegR stand on the pad (Lib.plantFeet in charger.lua planted all four and dipped the Body 0.37 H, the corner rule then lifted it back and the hooves hung
-- 0.125 H up: Z7Moves E2). The set's walk with the hind legs planted by Lib.lowAt (Z7.groundFeet) and the arms swinging as the set has them (kept off the pad).
-- Z7Moves E2's FEET list for z7_t2 should read { "LegL", "LegR" } (a check file, not mine: reported).
do
	local set = Charger.build(geo)
	local walk = table.clone(set.walk)
	walk.keys = {}
	for _, k in ipairs(set.walk.keys) do
		local pose = {}
		for g, p in pairs(k.pose) do pose[g] = { p = p.p and table.clone(p.p), r = p.r and table.clone(p.r), s = p.s } end
		for _, g in ipairs({ "FistL", "FistR" }) do
			if pose[g] then pose[g].p = nil end
		end
		table.insert(walk.keys, { t = k.t, ease = k.ease, pose = pose })
	end
	pair.walk = Z.groundFeet(walk, geo, { "LegL", "LegR" }, function(g, ph)
		local cs = math.cos(2 * math.pi * ph)
		return 0.025 * math.max(0, g == "LegR" and cs or -cs)
	end, { "FistL", "FistR" })
end

-- idle: the charger's own is built by charger.lua; this one keeps its bob and adds the head-shake (a 6.0 s loop like it)
do
	local extra = {}
	for i, t in ipairs({ 2.9, 3.0, 3.1, 3.2 }) do
		table.insert(extra, { t, "Quad", { Head = R(0, 0, ((i % 2 == 1) and 10 or -10)) } })
	end
	table.insert(extra, { 3.35, "Quad", { Head = rest() } })
	pair.idle = Z.idle(0.03, extra)
end
return pair
