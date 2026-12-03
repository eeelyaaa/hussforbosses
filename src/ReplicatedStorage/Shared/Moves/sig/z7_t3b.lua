--!nonstrict
-- Moves/sig/z7_t3b: Sail Back (M75-MOVES), a biped with legs (the `legged` set). Sig = the fan sail on the spine (rides the Body; its Neon edge is Sig_Neon, 84 triangles).
-- Personality: THE SAIL FLASHES BEFORE EACH ATTACK, so it teaches the counter.
--   attack    0.45 s: 0.00-0.04 the sail pops to 1.2 and tilts back 12 (the tell: its Neon edge is the biggest lit thing on the model; flashAt 0.04 flashes the whole boss
--             white for 0.05 s at the same moment), holds raised and shaking through the wind-up while both fists go up over the head (200); 0.15-0.21 a step in and the
--             fists hammer down together (70, pop 1.2: impact 0.21 s, strike part FistR), the sail snaps back to 1.0; 0.33 s the left fist jabs (impact 2).
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the gloat (the sail fans open to 1.2 with each pump).
--   idle      the bob plus the sail rippling (pitch +-6, 1.5 s each way): "nothing else has a sail".
local Legged = require(script.Parent.Parent.legged)
local Biped = require(script.Parent.Parent.biped)
local Geo = require(script.Parent.Parent._geo7)
local Lib = require(script.Parent.Parent._lib)
local Z = require(script.Parent.Parent._z7)
local K, rest, R = Lib.K, Lib.rest, Z.R

local geo = Geo.z7_t3b

local function strike(windup, endT)
	local keys = Biped.strike(windup, endT, { "FistR", "FistL" }, { over = 200, hit = 70 })
	local ti = windup + 0.06
	-- the tell: the sail pops and tilts back at once, quivers through the wind-up, snaps back on the impact
	local up = { r = { -12, 0, 0 }, s = 1.2 }
	table.insert(keys, K(0, "Quad", { Sig = rest(), LegL = rest(), LegR = rest() }))
	table.insert(keys, K(0.04, "Quad", { Sig = up }))
	table.insert(keys, K(windup - 0.05, "Quad", { Sig = { r = { -14, 0, 0 }, s = 1.2 }, LegL = R(-10) }))
	table.insert(keys, K(windup, "Quad", { Sig = { r = { -10, 0, 0 }, s = 1.2 }, LegL = R(-10) }))
	table.insert(keys, K(ti, "Quad", { Sig = { r = { 6, 0, 0 }, s = 1 }, LegL = R(18), LegR = R(-8) }))
	table.insert(keys, K(endT, "Back", { Sig = rest(), LegL = rest(), LegR = rest() }))
	-- the second beat: the left fist jabs on (Biped.strike raised and hammered both)
	table.insert(keys, K(windup + 0.18, "Quad", { FistL = { r = { 32, 0, 0 }, p = { 0, 0, -0.2 }, s = 1.2 } }))
	return Lib.sorted(Lib.mergeSameTime(keys))
end

local function gloat(t0)
	local keys = Legged.gloat(geo, t0)
	local fan = { s = 1.2 }
	table.insert(keys, K(t0 + 0.05, "Quad", { Sig = fan }))
	table.insert(keys, K(t0 + 0.11, "Quad", { Sig = rest() }))
	table.insert(keys, K(t0 + 0.17, "Quad", { Sig = fan }))
	table.insert(keys, K(t0 + 0.23, "Quad", { Sig = rest() }))
	return Lib.sorted(Lib.mergeSameTime(keys))
end

local pair = Lib.attackPair(strike, gloat, { strike = "FistR", second = true })
pair.attack.flashAt = 0.04 -- the tell flashes the boss white once (BossMoves flashAt)
pair.lastHeart.flashAt = 0.04
pair.gloat = { length = 0.35, keys = gloat(0) }
pair.cheer = pair.gloat

local function ripple()
	local extra = {}
	for i = 0, 3 do
		table.insert(extra, { 0.9 + i * 1.5, "Sine", { Sig = R(((i % 2 == 0) and 6 or -6)) } })
	end
	table.insert(extra, { 5.4, "Sine", { Sig = rest() } })
	return extra
end
pair.idle = Z.idle(0.03, ripple(), { "Sig" })
pair.halfIdle = Z.idle(0.015, ripple(), { "Sig" })
return pair
