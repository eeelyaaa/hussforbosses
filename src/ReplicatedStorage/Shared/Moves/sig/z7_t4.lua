--!nonstrict
-- Moves/sig/z7_t4: Triple Horn (M75-MOVES), a charger (charger.lua: the diagonal-pair walk, hooves planted by their lowest corner). Head = the frill and the three horns,
-- FistL / FistR = the front legs, LegL / LegR = the hind. Personality: HIDES BEHIND ITS FRILL TO GUARD, THEN RAMS.
--   attack    0.45 s: 0.00-0.15 the HEAD TUCKS DOWN 34 more than the guard (the frill stands up like a shield; the derived wind-up holds and shakes this pose, 0.6 to 1.4 s in a
--             real fight), the body sinks 0.03 H and both front hooves scrape (twice); 0.15-0.21 the RAM: the body rushes 0.25 H, the head comes up out of the shield and drives
--             forward (the horns lead: impact 0.21 s, strike part Head); 0.33 s the right hoof stamps (impact 2).
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the charger's gloat (rears, hooves paw the air).
--   idle      the charger's bob plus the frill-shield flick every 3 s: the head tucks 30 for 0.4 s and comes back.
local Charger = require(script.Parent.Parent.charger)
local Geo = require(script.Parent.Parent._geo7)
local Lib = require(script.Parent.Parent._lib)
local Z = require(script.Parent.Parent._z7)
local K, rest, R = Lib.K, Lib.rest, Z.R

local geo = Geo.z7_t4

local function strike(windup, endT)
	local keys = Charger.strike(geo, windup, endT) -- (keys, tBop)
	local ti = windup + 0.06
	for _, k in ipairs(keys) do
		local h = k.pose.Head
		if h and k.t > 1e-6 and k.t <= windup + 1e-6 then
			k.pose.Head = { r = { -34, 0, 0 }, p = { 0, -0.02, 0.02 } } -- the shield
		end
	end
	-- the ram drives the head forward and up out of the shield (the charger's own at ti is -30 down: keep it, then lift)
	table.insert(keys, K(windup + 0.03, "Quad", { Head = { r = { -20, 0, 0 }, p = { 0, 0, -0.08 } } }))
	return Lib.sorted(Lib.mergeSameTime(keys))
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

do
	local extra = {
		{ 2.6, "Quad", { Head = R(-30) } }, { 3.0, "Quad", { Head = R(-30) } }, { 3.3, "Quad", { Head = rest() } },
	}
	pair.idle = Z.idle(0.03, extra)
end
return pair
