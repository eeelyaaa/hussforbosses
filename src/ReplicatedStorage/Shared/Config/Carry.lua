--!strict
-- Config.Carry: carrying a boss (brief system 6; style guide "Carried" and "Carry rock"; m1-contract.md E,
-- m2-contract.md C2). Speeds in studs a second.
local Carry = {}

Carry.WALK = 36 -- walk speed; 1.5x of the old 24 (LVL-PLAN-1, LVL-1, the manager 2026-12-01); set on every spawn by Systems/Carry
Carry.CARRY = 27 -- 75% while carrying (27 / 36 = 0.75; was 18, LVL-1)
Carry.FAST_CARRY = 36 -- with the Fast Carry pass (full run speed; was 24, LVL-1; nothing reads it, kept consistent)
Carry.FAST_PASS = "pass_fast_carry"
-- REL-CARRY-13 (the manager, 2026-12-01: "character should not slow down when carrying a boss. they should maintain their
-- walkspeed."): false = a carrier keeps their own run speed (Boosts walk: upgrades, pets, passes). true = the old rule, run speed x
-- carryShare (CARRY / WALK = 75%, the Carry Speed track and Fast Carry raise it). Read only by Systems/Carry Carry.speed.
-- REL-CARRY-14 (the manager, same day, on learning the Carry Speed track exists: "let's not remove that. sorry."): back to true.
Carry.SLOWDOWN = true
Carry.DROP_PUSH = 6 -- a hazard hit while carrying: boss drops, carrier pushed back about 6 studs
Carry.GRAB_S = 8 -- the dropper has 8 s to grab it again (W5-FIX-A, friction #8 / F9: 5 -> 8, the log passes first)
Carry.GRAB_RANGE = 12 -- Carry.Grab: within 12 studs of the dropped boss
Carry.WALK_IN_GRAB = 3 -- walking into a dropped boss grabs it: studs, flat (brief: "by walking into it")

-- Movement check ([M2-02 M7], contract C2), sampled every Heartbeat on the flat (falls are not counted):
--   a single step longer than speed x dt x STEP_MULT + STEP_PAD studs is a teleport;
--   the distance over any WINDOW_S window may not exceed speed x WINDOW_MULT + WINDOW_PAD studs.
-- A carry that breaks either is pulled back to its last good position (TEAM CALL M2-11-4).
Carry.STEP_MULT = 2
Carry.STEP_PAD = 4
-- REL75-STAMP-4: in the Stampede's fast phase (and its grace) ONLY, the step is measured from the newest sample at least STEP_SPAN_S old
-- (client replication bursts average out); every other carrier keeps the one-frame step exactly as before
Carry.STEP_SPAN_S = 0.25
Carry.WINDOW_S = 1
Carry.WINDOW_MULT = 1.25
Carry.WINDOW_PAD = 2

-- A boss of your own (taken from the crate or picked up from a spot) cannot leave your base (brief system 7): a carrier
-- whose root goes more than BASE_MARGIN studs outside the plot's 50 x 92 is put back where it last stood inside.
Carry.BASE_MARGIN = 0.5

-- The look on the head (style guide): feet 0.5 above the head, never taller than 6, leans back 8, rocks 4 each way.
Carry.HEAD_GAP = 0.5
Carry.MAX_HEIGHT = 6
Carry.LEAN_DEG = 8
Carry.ROCK_DEG = 4

return Carry
