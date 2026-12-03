--!strict
-- Config.Giant: the event creature of M7 part one (requirements/roadmap/m7-spec.md section 1; contract requirements/m7-contract.md
-- section 3). The Boss Hour CLOCK is Config.Events.BOSS_HOURS; this module is the creature, its fight and its rewards.
-- R0-2 stub (tech-lead, 2026-12-02): keys and the values the spec states; "-- W0-GD sets" marks what the game-designer's
-- requirements/m7-numbers.md confirms or changes. Nothing reads this module until W1 (scripter A, Systems/Giant). Behind the flags
-- GIANT (creature, fight, rewards) and BOSS_HOURS (the schedule): the giant runs only while both are on.
-- Tests override at runtime; never edit this file for a test.
local Giant = {}

Giant.CREATURE = "sp_giant" -- = Ids.SAVE_SPECIALS[2] = Ids.SPECIALS[2] (joined with its skin rows, W1 merge; contract 2)
Giant.ROAMER = "z1_giant" -- Ids.parseRoamer -> 1, "giant", nil (contract 2)
Giant.ZONE = 1 -- zone 1's room
Giant.SPAWN = { ALONG_MIN = 110, ALONG_MAX = 190 } -- spec 1.2: a fixed loop in the far half (Zones.M5.TITAN_SPAWN band)
Giant.LOOP_POINTS = 6 -- m7-numbers 1.1 (the loop's waypoints; Systems/Roam fits them to the room's keep-outs)
Giant.WALK_SPEED = 3 -- m7-numbers 1.1 (studs/s; the Titan's row)
Giant.LOOP_PAUSE_S = 2 -- stands this long at each waypoint (scripter A, W1; a slow giant's beat)
Giant.LOOP_ACROSS = 0.55 -- the loop's half-width as a share of the room's half-width (shrunk further if a keep-out is in the way)
Giant.NOTICES = false -- spec 1.2: "it notices nobody and steps around nobody"

-- The fight (spec 1.2). Power is read ONCE at fight start: max(POWER_FLOOR, POWER_MULT x the player's Power).
-- M7R2-H (the manager, 2026-12-02: "also giant should be a little harder I think." then "2x"): the manager's number. Was 1.5.
-- The fight's damage is read at this same ratio (Fight.overPowerMult(POWER_MULT)): health x1.33 and damage per punch x0.49 against 1.5.
Giant.POWER_MULT = 2
Giant.POWER_FLOOR = 40
Giant.BAND = "hard" -- always this band (Ids.BANDS), whatever the ratio (spec 1.2 correction)
Giant.NEEDS_TUTORIAL_DONE = true -- refused 'tutorial' before tutorialDone

-- Rewards (spec 1.3). Win n counts wins in DIFFERENT Boss Hours (events.giant.wins).
Giant.FIRST_WIN = "keep" -- win 1: the giant to the crate as a special (specials.sp_giant = { got, stars = 0 })
Giant.STAR_WINS = { 2, 5 } -- wins 2..5: one star each (Config.Specials.STAR_STEP of its own income per star)
Giant.LATER_BOOST = { key = "power2x", seconds = 600 } -- win 6 and later: Boosts.addTimed (under Boosts.TIMED_CAP_S)
Giant.SOLD_RETURNS = true -- (proposal) a player who sold it gets it back with its stars in place of that win's star or boost

-- Size and look (art-director / animator-vfx; structure only, the look is the skin's).
Giant.ROOM_HEIGHT = 28 -- m7-numbers 1.1: twice a Mythic (14); the animator may lower it, never below 21. Systems/Roam scales the
-- template (Boss_sp_giant, or the skin's stand-in row) to this height in the room; without either it uses a box of this height
Giant.SPOT_HEIGHT = 9 -- m7-numbers 1.1 (on a plot spot; Champ Roo's)
Giant.ARRIVE_S = 2.5 -- spec 1.6: climbs over the far wall and drops in (it stands still this long after it appears)
Giant.LEAVE_S = 2.5 -- m7-numbers 1.1 (matches ARRIVE_S)

-- Q-M7-GD-1 (open manager question; requirements/m7-numbers.md 4.3): the build uses option (a), "earns like an Epic of the best zone,
-- levels like Champ Roo". Each option is ONE value: the tier it earns like is Ids.SPECIAL_TIERS.sp_giant (4 = Epic, 3 = Rare); the
-- income share is Config.Specials.ROWS.sp_giant.incomeMult; LEVELS = false stops its level-ups (Systems/Upgrades reads it: a line sent
-- to that file's owner, scripter B).
Giant.LEVELS = true



return Giant
