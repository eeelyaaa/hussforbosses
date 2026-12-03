--!nonstrict
-- Moves/sig/z7_t4b: Spike Stego (M75-MOVES), a tailed striker (tailed.lua's set: the scorpion's guard, the tail arching up and back, TailB the spiked tip riding TailA; LegL /
-- LegR hind legs, the fists the front paws). The plates are part of the Body mesh (two rows, amber Neon cubes down the middle: Body_Neon), so "the plates rattle" is the
-- BODY shivering down its length. Personality: THE PLATES RATTLE LIKE DOMINOES, THEN THE TAIL WHIP.
--   attack    0.45 s: 0.00-0.15 the body shivers (roll +-3, 0.03 s a side, ending at the wind-up pose) and the tail spikes rattle (TailB +-8 about its lift) as the tail is drawn
--             back and up (55 / 40, the template's); 0.15-0.21 the whip: the tail sweeps across (TailA yaw 50 -> -50) and down (-42 / 34) to land its spikes in front (impact
--             0.21 s, strike part TailB, the spikes popping 1.2); the right paw swipes at 0.33 s. Sound: Config.Audio.RATTLE (sig_rattle on the wind-up).
--   lastHeart 1.0 s: the same, a 0.2 s wind-up, then the gloat.
--   walk      the tailed walk with the hind legs added (Z7.legWalk).
local Tailed = require(script.Parent.Parent.tailed)
local Geo = require(script.Parent.Parent._geo7)
local Lib = require(script.Parent.Parent._lib)
local Z = require(script.Parent.Parent._z7)
local K, rest = Lib.K, Lib.rest

local geo = Geo.z7_t4b

local function strike(windup, endT)
	-- the template's tail with the whip's sweep: TailA yaws +50 in the wind-up and -50 at the impact (absolute angles, the template subtracts the guard and nests TailB)
	local keys = Tailed.strike(geo, windup, endT, { windA = { 55, 50, 0 }, hitA = { -42, -50, 0 } })
	-- the rattle: the body shivers through the wind-up (roll +-3, 0.03 s a side), ending on the pose the template holds
	local t, s = 0.03, 3
	while t < windup - 0.06 do
		table.insert(keys, K(t, "Quad", { Body = { r = { 0, 0, s } } }))
		s = -s
		t += 0.03
	end
	return Lib.sorted(Lib.mergeSameTime(keys))
end

local pair = Lib.attackPair(strike, function(t0)
	return Tailed.gloat(geo, t0)
end, { strike = "TailB", second = true })
pair.gloat = { length = 0.35, keys = Tailed.gloat(geo, 0) }
pair.cheer = pair.gloat

do
	local set = Tailed.build(geo)
	pair.walk = Z.legWalk(set.walk, geo)
end
return pair
