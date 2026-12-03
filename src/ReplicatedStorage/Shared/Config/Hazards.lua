--!strict
-- Config.Hazards: the six zone hazards (brief system 6; m1-contract.md E; m2-contract.md C). Shapes and timings
-- are the brief's draft numbers; where the brief gives none the value is a TEAM CALL (M2-11, team/decisions.md).
-- Positions are pure functions of the server clock in Shared/Hazards. Tests override at runtime, never by editing.
local Hazards = {}

-- 1 Rolling Log: 12 studs long, about 6 thick, crosses the lane in 3 s, waits 1 s at each side.
Hazards.LOG = { length = 12, thickness = 6, cross_s = 3, wait_s = 1 }
-- 2 Tumble Cactus: 8 wide, 14 studs/s down the throat toward the bases in a zigzag, one every 6 s.
--   run = studs of throat it crosses (the 30-stud throat); zigs = side-to-side legs over the run (TEAM CALL M2-11-1);
--   bounce = how high it hops, studs (look and hit both; a hop is in the player's favour).
Hazards.CACTUS = { width = 8, speed = 14, every_s = 6, run = 30, zigs = 2, bounce = 1.5 }
-- 3 Swinging Anchor: covers the middle 24 of 36 studs, one swing (side to side) every 3 s. The head is a box
--   across x along x tall, its bottom `lift` above the lane (TEAM CALL M2-11-1).
Hazards.ANCHOR = { cover = 24, swing_s = 3, head_across = 4, head_along = 3, head_height = 5, lift = 0.5, pivot_height = 18 }
-- 4 Sliding Ice Block: 10 x 10, 20 studs/s side to side, waits 1 s each side; `height` tall.
Hazards.ICE = { size = 10, height = 6, speed = 20, wait_s = 1 }
-- 5 Lava Burst Row: six tiles across the lane; each glows 0.8 s then erupts 0.6 s, one after another; a sweep takes 4 s
--   and the next sweep runs back. tile_along = tile depth along the lane; height = how high an eruption reaches.
Hazards.LAVA = { tiles = 6, tile_along = 6, glow_s = 0.8, erupt_s = 0.6, sweep_s = 4, height = 8 }
-- 6 Orbit Meteor: circles low over the lane, radius 14, a lap every 4 s; the rock is a ball `radius`, its centre
--   `height` above the lane. The circle is centred in the middle of the throat.
Hazards.METEOR = { circle_r = 14, lap_s = 4, radius = 3, height = 3.5 }

-- 7 Big Stomp (M7.5, flag ZONE7; requirements/m7.5-contract.md section 3; spec 3.4, m7-numbers 2.2). Written by M75-CT, wired by M75-HZ
--   (Shared/Hazards id 7, Systems/Hazards, Controllers/Hazards). Three footprints 12 across x 8 along in the 36 x 30 throat, one per along slice. Print k's centre in the TRACK frame (a =
--   across, +X; l = along, + toward the bases): ACROSS[k], ALONG[k]. Timing: print k's phase = (t - (k - 1) x step_s) mod (prints x
--   step_s) = 3.6 s; [0, warn_s) the shadow grows (never hits), [warn_s, warn_s + down_s) the foot is down (the hit box: the print,
--   foot_h tall from the lane), then lifted. Order: k = 1 at the gate side (Z 1441) first, then the middle, then the room side.
Hazards.STOMP = {
	prints = 3, print_across = 12, print_along = 8, warn_s = 0.9, down_s = 0.5, step_s = 1.2, foot_h = 6,
	ACROSS = { 12, 0, -12 }, -- world X 218, 206, 194
	ALONG = { 10, 0, -10 }, -- world Z 1441, 1451, 1461 (home = the throat's middle, Z 1451; + along is toward the hub)
	-- M75-HZ (TEAM CALL M75-HZ-1): the CLIENT's foot motion only (Controllers/Hazards; never a rule, the server reads the windows above).
	-- up_y: the lifted foot's underside above the lane (over the 32-stud walls); fall_s: the drop, ending exactly at warn_s (the foot
	-- touches the print the moment the hit box starts); rise_s: the lift after down_s.
	up_y = 36, fall_s = 0.25, rise_s = 0.6,
	-- M75-SEC L2 (TEAM CALL M75-HZ-5): the server's hit slack for hazard 7 is at most this (studs), so a pack carrier at 80 studs/s
	-- is still stomped (toleranceFor(80) = 6.67 would leave no hit area). Hazards 1..6 keep toleranceFor unchanged.
	tol_max = 3,
}

-- Studs of slack in the player's favour in the server's hit test (contract E).
Hazards.HAZARD_TOLERANCE = 1.5 -- 1.0 before M3-08b: scaled with carry speed 12 -> 18
-- M3-F6-1 (D 3.1): the tolerance grows with each player's own carry speed (Carry Speed / Run Speed tracks, pet_zoom), so
-- a faster player is not hit unfairly: HAZARD_TOLERANCE x carrySpeed / TOLERANCE_REF_SPEED, never below
-- HAZARD_TOLERANCE (18 studs/s gives exactly 1.5; LVL-1: the base carry is 27 -> 2.25, 54 -> 4.5, the highest carry 75 -> 6.25).
Hazards.TOLERANCE_REF_SPEED = 18
-- REL75-HAZ-1 (the manager, 2026-12-03: "all hazards should work as before and break apart a stampede"): true = a carrier with the Stampede's
-- pack gets the slack of their carry speed WITHOUT the pack (Systems/Carry Carry.plainSpeed), so hazards 1..7 hit them exactly as they hit
-- that carrier without it, and a hit drops the stack and loses the pack (Carry.drop why "hazard"). false = the slack grows with the pack's
-- speed (at 80+ hazards 1..6 could not hit at all). Carriers without the pack: unchanged either way.
Hazards.PACK_TOL_FROM_PLAIN = true
function Hazards.toleranceFor(carrySpeed: number): number
	if typeof(carrySpeed) ~= "number" or carrySpeed ~= carrySpeed or carrySpeed <= Hazards.TOLERANCE_REF_SPEED then
		return Hazards.HAZARD_TOLERANCE
	end
	return Hazards.HAZARD_TOLERANCE * math.min(carrySpeed, 80) / Hazards.TOLERANCE_REF_SPEED -- LVL-1: clamp 60 -> 80 (top speed 75)
end
-- Every hazard shows where it will be at least 0.6 s ahead (brief system 6): the client draws the pose at t + WARN_S.
Hazards.WARN_S = 0.6

-- A hazard hit on a player who is not carrying: a small push (brief: "a small push only"), studs, and the
-- fewest seconds between two such pushes on one player (TEAM CALL M1-11d; the brief gives no number).
Hazards.SMALL_PUSH = 2
Hazards.PUSH_COOLDOWN_S = 1
-- REL-HAZ-1 (the manager, 2026-11-30: "test out the standing"): after ANY hit (a carrier's drop or a small push, forced or not) the
-- same player is not hit again for HIT_COOLDOWN_S seconds, so one pass of a hazard is one hit. Sized from the passes (Shared/Hazards):
-- the ice block's 1 s wait at a side plus its leave is ~1.5 s at one spot (it pushed twice before), the closest two separate passes
-- at one spot are the ice block's (2.3 s apart at the lane centre); 2 s sits between. The small push keeps its own PUSH_COOLDOWN_S too.
Hazards.HIT_COOLDOWN_S = 2

-- The check's "always leaves a way through" rule: at every moment, at every slice of the throat, a stretch of lane at
-- least this many studs wide is clear of the hazard (a carrier is about 2 to 3 wide: brief system 6).
Hazards.MIN_WAY = 3

return Hazards
