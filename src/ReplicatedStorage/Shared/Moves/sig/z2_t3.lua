--!nonstrict
-- Moves/sig/z2_t3: Prickle Gecko's signature, "spins and whips its spiky tail, then a toe-pad jab" (m6-creatures-a.md s7). It shares the scorpion's rig
-- (Moves/_geo z2_t2's row, tailed.lua's guard, walk and pad extras unchanged), so only the attack is its own.
--   attack    0.45 s: 0.00 to 0.15 the body dips and turns 70 away while both tail segments drop back (TailA 58, TailB 45: horizontal behind); 0.15 to 0.21 the
--             body spins one full turn and a little more (430 degrees) as the tail arches over (-42, 34) and the club lands at the player's chest on the
--             impact frame (0.21 s, impact star at the club, the strike part is TailB); the right toe-pad fist jabs out 0.25 H 0.12 s later (0.33 s, pop 1.2);
--             back to guard by 0.45.
--   lastHeart 1.0 s: the same with a 0.2 s wind-up (impact 0.26, jab 0.38), then the 0.35 s gloat (the tail raised high).
-- The turn is a yaw about the feet (the tail root stays at the body, so a flat sweep never touches the pad); it ends at -360 (the same heading as 0) for
-- every key from the impact on, so nothing unwinds. A yawed body is never also tipped (tailed.lua T.strike).
local Tailed = require(script.Parent.Parent.tailed)
local Geo = require(script.Parent.Parent._geo)
local Lib = require(script.Parent.Parent._lib)

local geo = Geo.creatures.z2_t2 -- the scorpion's row, as the sheet says
local OPTS = {
	windA = { 58, 0, 0 }, windB = { 45, 0, 0 }, hitA = { -42, 0, 0 }, hitB = { 34, 0, 0 }, stab = 10,
	yawWind = 70, yawHit = -360, yawPunch = -360,
}

-- every Body key from the impact on carries the heading -360 (= 0): the spin ends where it started, with no turn back
local function unwind(keys, ti)
	for _, k in ipairs(keys) do
		local b = k.pose.Body
		if b and k.t >= ti - 1e-6 then
			local r = b.r or { 0, 0, 0 }
			k.pose.Body = { p = b.p, r = { r[1], -360, r[3] }, s = b.s }
		end
	end
	return keys
end

local attackKeys = unwind(Tailed.strike(geo, 0.15, 0.45, OPTS), 0.21)
local attack = { length = 0.45, impactAt = 0.21, strike = "TailB", impact2At = 0.33, keys = attackKeys }

local lastKeys = Tailed.strike(geo, 0.2, 0.65, OPTS)
for _, k in ipairs(Tailed.gloat(geo, 0.65)) do
	table.insert(lastKeys, k)
end
local lastHeart = { length = 1.0, impactAt = 0.26, strike = "TailB", impact2At = 0.38, keys = unwind(Lib.sorted(Lib.mergeSameTime(lastKeys)), 0.26) } -- M6-G1: the gloat starts where the strike ends

return { attack = attack, lastHeart = lastHeart }
