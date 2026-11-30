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
BossFx.SPECIAL_RING_RATE = 4 -- M6-CR-S1: the day-7 special's aura ring (cubes, step and interval are Config.Rewards.DAY7.AURA_*); one emitter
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

-- M5-F-4 (P3, requirements/m5-design.md 1.7; verification/m5-f4-fight-moves.md): the fight-back dressing on the boss being fought, any tier.
-- One telegraph at a time (the local fight), built once and pooled: a red ground ring, a voxel "!" of two blocks, the red body tint,
-- and for tier >= ATTACK_MIN_TIER the existing charge burst. Particles stay inside PHONE_HIT_CAP per hit (24) at quality 1.
-- Colours are Skin.Effects.feel.hit (red) and Tokens flashYellow; the moves are Shared/Moves.
BossFx.FIGHT = {
	RING = {
		DIAMETER_H = 1.2, MIN_D = 5, GROW = { 0.85, 1.0 }, -- ground ring diameter = boss H x this, grows 85 to 100 percent over the wind-up
		ALPHA = { 0.7, 0.3 }, -- transparency at the start and at the strike (the ring gets stronger); the pulse takes up to 0.15 off
		HZ = { 2.5, 8 }, HELD_HZ_MULT = 1.5, -- pulses a second at the start / at the strike; faster once the pose is held
		THICK = 0.2,
	},
	BANG = { -- the voxel "!" over the head: bar + dot, 2.5 studs in all
		BAR = Vector3.new(0.6, 1.5, 0.6), DOT = Vector3.new(0.6, 0.6, 0.6), GAP = 0.4, LIFT = 1.0, PULSE = 0.12, BOB = 0.15,
	},
	TINT = { MAX = 0.5, HZ = 20, START = 0.3 }, -- body colour toward red: START share at the beginning growing to MAX at the strike
	HOLD_MAX_S = 1.5, -- the telegraph clears itself this long after the strike time if no counter / hit / moved event cleared it
	MIN_WINDUP_S = 0.15, -- a wind-up event that arrives with less than this left still plays this long
	-- the blow landing on the avatar: a red ring on the ground that grows, and a cube burst at the chest
	HIT = {
		RING_FROM = 1.5, RING_TO = 7, RING_S = 0.3, RING_ALPHA = 0.35,
		CUBES = { [0] = 0, 8, 10, 12 }, SHOCK = { [0] = 4, 8, 10, 12 },
	},
	-- the counter: the boss reels; a yellow ring at its feet and a burst at its chest (phone total 17)
	COUNTER = {
		RING_TO_H = 1.6, RING_S = 0.4, RING_ALPHA = 0.3,
		CUBES = { [0] = 0, 10, 12, 16 }, SHOCK = { [0] = 3, 6, 8, 10 }, STAR = 1,
	},
	RINGS = 3, -- pooled expanding rings (hit, counter, spare)
}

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

-- M6-CR-S2 (m6-creatures-b.md s4, s10): creature glow and puffs. Aurora Owl's wing-tip bands step through Effects.creatureFx.z4_t6.aurora (3 colours), one step every
-- AURORA_STEP_S, band n offset n steps (a hard step, the stepped-motion rule); a signature wind-up makes all bands one colour for AURORA_SYNC_S. Cannon Turtle's
-- fuse cube (its Sig_Neon) is Neon for FUSE_BLINK.on seconds every FUSE_BLINK.every (a fizz), plain the rest. PUFF: a signature's impact bursts
-- Effects.creatureFx.<id>.puffN cubes in the row's `puff` colours at the striking part (phone: half). GLOW_RANGE: beyond it (studs from the camera) nothing steps.
BossFx.AURORA_STEP_S = 2 / 3
BossFx.AURORA_SYNC_S = 0.35
BossFx.FUSE_BLINK = { every = 1.5, on = 0.1, pieces = { z3_t5 = "Sig_Neon" } } -- creature id -> the Neon piece that blinks
BossFx.PUFF = { life = 0.5, speed = { 4, 8 }, size = 0.4, gravity = 12 }
BossFx.GLOW_RANGE = 150

-- M6-CR-S3 (m6-creatures-c.md s1, s3, s4): batch C's creature effects, driven from what BossMoves is playing on the model (BossMoves.current / baseInfo), so they
-- run the same on a fight boss, a roamer, a placed boss and the review line's clones.
-- FUSE_RUN: Cinder Newt's ember row. Every `every` s the pieces (neck to tail tip, in this order) light one after another `step` s apart, each holding `hold` s, then
-- drop to dim (Effects.creatureFx.<id>.fuse = { lit, dim }). When an attack, last heart or wind-up starts, a run plays at `fast` s a step; a gloat or cheer lights the
-- whole row at once `flash.n` times (`flash.on` s lit, `flash.off` s dim).
BossFx.FUSE_RUN = {
	every = 2, step = 0.1, hold = 0.3, fast = 0.03, flash = { n = 2, on = 0.08, off = 0.07 },
	pieces = { z5_t1 = { "Body_Neon1", "Body_Neon2", "Body_Neon3", "TailB_Neon1", "TailB_Neon2" } },
}
-- LOOP_PUFF: a small puff from the head while a base loop plays. `loops[name]` = the loop times (seconds into that loop) of a puff (the boar's snort lands on its
-- guard's paw: sig/z5_t3 keys the head jerk at 0.3 s and 1.8 s), or `every` = seconds between puffs in any base loop (the gorilla's crest). `onAttack`: also a puff
-- when an attack, last heart or wind-up starts. `at`: "front" (the snout: the Head part's front face) or "top" (the crater: its top face). Colours and counts are
-- Effects.creatureFx.<id>[key] / [key .. "N"]; `rise` = studs a second up (the crest smoke drifts up 0.1 H and fades), `life` seconds.
BossFx.LOOP_PUFF = {
	z5_t3 = { key = "snort", loops = { guard = { 0.3, 1.8 } }, onAttack = true, at = "front", speed = { 3, 6 }, rise = 1, life = 0.5, size = 0.45 },
	z5_t4 = { key = "smoke", every = 2, at = "top", speed = { 0.2, 0.4 }, rise = 0.45, life = 1.6, size = 0.5 },
}
-- ERUPT: Molten Gorilla's crater: the `erupt` cubes (Effects.creatureFx.<id>.erupt / eruptN) burst up out of the top of the Head at the slam's impact (the attack's,
-- the last heart's and the strike's impactAt) and when a gloat or cheer starts. Phone: half.
BossFx.ERUPT = { ids = { z5_t4 = true }, speed = { 8, 13 }, gravity = 30, life = 0.7, size = 0.5 }

return BossFx
