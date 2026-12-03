--!strict
-- Config.Meter: the Server Huss Meter (requirements/roadmap/m7-spec.md section 5; contract requirements/m7-contract.md section 3).
-- R0-2 stub (tech-lead, 2026-12-02): the spec's values; "-- W0-GD sets" = the game-designer's m7-numbers.md confirms or changes it.
-- Read by Systems/Meter (scripter B, W1). Flag HUSS_METER. The client sends NOTHING for the meter: the
-- server counts the bag releases it paid (Punch.onPaid seam) and publishes the state as attributes (contract section 4).
-- Tests override at runtime; never edit this file for a test.
local Meter = {}

-- Target by players present at the START of a fill (index = player count; more players than entries = the last entry).
-- It may go DOWN mid-fill when players leave, never up (a join never empties the bar).
-- W1 (scripter B, 2026-12-02): requirements/m7-numbers.md 1.4, TEAM CALL M7-GD-2 (the spec's row doubled; Q-M7-GD-2 offers the way back:
-- the spec's row was { 150, 280, 400, 510, 610, 700, 780, 850 }).
-- METER-10X (the manager, 2026-12-02: "I think it should be a lot more than 300. it should be a hard number to hit."): 10x the doubled row
-- (TEAM CALL on the exact 10x; change later = this one row). Was { 300, 560, 800, 1020, 1220, 1400, 1560, 1700 }.
Meter.TARGET = { 3000, 5600, 8000, 10200, 12200, 14000, 15600, 17000 }

-- What one paid bag release adds (Ids.RELEASE_GRADES: 'three' = PERFECT). Auto Punch and Perfect Auto Punch count AUTO each.
-- Fight punches never count.
-- M7R2-A (the manager, 2026-12-02: "when we get in green and hit twice, it should add two to huss meter. when perfect it should add 3.
-- when hit once it adds once."): the count is the hits. Was { three = 2, two = 1, one = 1 }.
Meter.COUNT = { three = 3, two = 2, one = 1 }
Meter.AUTO = 1

Meter.REWARD = { key = "power2x", seconds = 180 } -- m7-numbers 1.4 (TEAM CALL M7-GD-2; spec 300). Boosts.addTimed for every player present at the fill (under TIMED_CAP_S)
Meter.REST_S = 600 -- releases do not count while resting
Meter.NEAR_FRAC = 0.9 -- meterNear (the tube shakes, the bar glows)
Meter.PUBLISH_S = 1 -- the attributes change at most once a second while the bar moves (a fill, a rest start and end: at once)
Meter.TUBE_HEIGHT = 16 -- m7-numbers 1.4: eight 2-stud bricks; the builder may change it for the hub's sight lines (studs; the hub tube, sized in studs so it shrinks with distance)

return Meter
