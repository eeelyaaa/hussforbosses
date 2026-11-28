--!strict
-- Config.BossFx: auras around big bosses and attack effects (M3-F4-1; requirements/m3-boss-motion-and-auras.md
-- sections 4, 5, 7). Moved here from the local table in Controllers/BossFx.lua by M3-FC-1 (numbers unchanged); values
-- owned by the animator-vfx (M3-F4-1, then M4-F10-3 ultra rows). Numbers only: colours and textures are Skin.Effects.
-- Tests override at runtime (Controllers/BossFx reads this table live as BossFx.CFG).
local BossFx = {}

BossFx.AURA_MIN_TIER = 5 -- standing aura from Legendary (style guide: never below Legendary; Q-FX1)
BossFx.ATTACK_MIN_TIER = 4 -- wind-up charge, impact, enrage, defeat effects from Epic
BossFx.ENRAGE_AT = 0.3 -- health / max at or below which a fight boss enrages (BossFx and BossMoves.setEnraged)
-- per quality level 0 (off) .. 3 (desktop)
BossFx.FULL = { [0] = 0, 2, 4, 8 } -- aura bosses at full (cubes plus emitters)
BossFx.LITE = { [0] = 0, 4, 99, 99 } -- aura bosses lite (half the cubes, no emitters)
BossFx.EMITTERS = { [0] = 0, 3, 4, 5 } -- emitters on one boss
BossFx.PARTICLES = { [0] = 0, 40, 80, 160 } -- estimated live aura particles on screen (rate x lifetime, summed)
BossFx.RANGE = { [0] = 0, 70, 90, 120 } -- studs; beyond it nothing runs
BossFx.NEAR_HZ = { [0] = 1, 20, 30, 30 }
BossFx.FAR_HZ = { [0] = 1, 10, 15, 15 }
BossFx.NEAR_STUDS = 40
BossFx.HITX = { [0] = 0.25, 0.5, 0.75, 1.0 } -- hit and burst count multiplier
BossFx.PULSE = { [0] = 0, 6, 8, 10 }
BossFx.PHONE_HIT_CAP = 24 -- style guide: particles per hit on a phone (quality <= 1)
BossFx.CONFETTI = 60
BossFx.CELEBRATION_CAP = 60 -- style guide: a celebration's particles on a phone
BossFx.POOL_AURA_MAX = 8 -- idle aura sets kept per cube count
BossFx.ATTACK_SETS = 16
BossFx.SELECT_EVERY = 0.25
-- governor
BossFx.SLOW_FRAME = 1 / 40
BossFx.SLOW_FOR = 2
BossFx.FAST_FRAME = 1 / 55
BossFx.FAST_FOR = 10
-- aura look
BossFx.ORBIT_CUBES = { [5] = 6, [6] = 12 }
BossFx.ORBIT_PERIOD = { [5] = 6, [6] = 5 }
BossFx.RING_RATE = { [5] = 8, [6] = 12 }
BossFx.RING_LIFE = 1.1
BossFx.SPARK_RATE = 5
BossFx.SPARK_LIFE = 1.6
BossFx.PULSE_EVERY = 3
-- attack counts by tier 4, 5, 6 (desktop)
BossFx.WINDUP = { charge = { 4, 6, 8 }, ground = { 6, 8, 10 } }
BossFx.IMPACT = { strike = { 4, 4, 4 }, cubes = { 6, 10, 14 }, shock = { 10, 14, 18 }, dust = { 3, 3, 3 }, star = { 1, 1, 1 } }
BossFx.ENRAGE = { shock = 16, cubes = 10 }
BossFx.DEFEAT = { cubes = { 10, 14, 20 }, shock = { 12, 16, 20 } }
BossFx.DEFEAT_AT = 0.35
-- M3-F4-1 fix run (animator, m3-f4-auras.md "Fix run 2026-11-28"; moved here from Controllers/BossFx defaults at the W3
-- integration). Footfall dust on BossMoves walk/step: tier >= minTier, within `range` studs of the camera, `count` grey
-- cubes a contact (phone: every second contact; level 0: none), life s, speed studs/s, gravity studs/s^2, size studs.
BossFx.STEP_DUST = { minTier = 4, range = 50, count = 2, life = 0.4, speed = 2, gravity = 10, size = 0.3 }
-- Tier 1 to 3 strike cubes on an attack / lastHeart impact, by quality level (0 off, 1 phone 3, 2 and 3 desktop 4), in
-- the striking part's own colour; life s, size studs.
BossFx.STRIKE_CUBES = { count = { [0] = 0, 3, 4, 4 }, life = 0.4, size = 0.35 }

-- M4-F10-3 the Titan (ultra-rare event boss, TEAM CALL M3-R4): a Titan is drawn as a full-aura boss whatever its creature's
-- tier (effects use tier 6 counts), takes priority in the aura budget, and has the strongest aura in the game. Roaming Titan =
-- the model carries RoamerId; a Titan on a base pad (no RoamerId) keeps the modest PLACED_* aura. Numbers only; colours are
-- Skin.Effects.titan.
BossFx.TITAN = {
	CUBES = 16, PERIOD = 4, RING_RATE = 18, SPARK_RATE = 9, PULSE_EVERY = 2, PULSE = { [0] = 0, 8, 12, 16 },
	CUBE_SCALE = 1.3, -- orbiting cube size multiplier
	RANGE_MULT = 1.4, -- a roaming Titan's aura range (budget range x this)
	TINT = 0.22, -- how far the creature's part colours move toward Effects.titan.tint (0 = none)
	PLACED_CUBES = 8, PLACED_RING_RATE = 6,
	DEFEAT = { cubes = 34, shock = 28 }, -- desktop, before HITX; confetti stays CONFETTI; phone total capped at CELEBRATION_CAP
	-- arrival (<= 1.5 s): ground slam ring (two waves) + rising cubes + a sky beam of stacked Neon blocks
	ARRIVE = {
		ring = 26, ringLife = 0.55, shock = 26, shock2 = 18, shock2At = 0.22, rise = 20, riseLife = 0.9,
		beamBlocks = { [0] = 3, 5, 8, 10 }, beamWidth = 3, beamHeight = 90, stepS = 0.03, holdS = 0.45, fadeS = 0.6,
		busyS = 1.5, window = 20, -- a titanHere announcement arms an arrival for this many seconds
		shakeRange = 80, feelEvent = "titanArrive", -- Feel row (Config.Feel.EVENTS.titanArrive); skipped when the row does not exist
	},
}

return BossFx
