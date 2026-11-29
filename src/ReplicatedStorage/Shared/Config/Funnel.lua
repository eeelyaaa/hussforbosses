--!strict
-- Config.Funnel: the first-session arrow and the funnel log (contract F). Owned by M2-21. Numbers in studs and seconds; no colours
-- (the arrow's yellow is Skin.Tokens.colors.arrowYellow). Tests override at runtime; never edit this file for a test.
local Funnel = {}

-- The arrow is a real part in the world, sized in studs, so it shrinks with distance like everything else (world-label rule).
Funnel.ARROW = {
	POLL_S = 0.25, -- how often the step and its target are looked up again (the bounce runs every frame)
	HEAD = 2.8, -- the head is a cube standing on its corner, this many studs a side
	SHAFT = { 1.4, 3, 1.4 }, -- studs
	BOB = 1.2, -- studs up and down
	BOB_S = 0.9, -- seconds per bounce
	SPIN_DEG_S = 90, -- M5 G1 (m5-world-fill.md 7.1): the voxel arrow turns about Y this many degrees a second (the old arrow does not)
	-- M5: the "boss" step's target, tried in order; a roamer this player beat (or one not in the world, the M4 layout) is skipped.
	-- The first fight is the bag boss (Config.Tutorial POWER_GOAL_CREATURE), then zone 1's Common.
	BOSS_ROAMERS = { "z1_anchor2", "z1_anchor" },
	-- studs from the target part's top (a model's pivot) to the arrow's tip, by step
	LIFT = { bag = 6, boss = 22, home = 8, cash = 6, upgrade = 12 },
	-- M4-Q1 fix 1: a thin hard-edged column standing up from the arrow so the cue clears the 40-stud hub walls (the pack's "in sight
	-- from every bag pad"). Studs, so it shrinks with distance like the arrow (world-label rule). Only the steps listed show it.
	COLUMN = { WIDTH = 1.2, HEIGHT = 48, STEPS = { boss = true, home = true } },
	-- M4-Q1 fix 2: the first boss's creature id; the arrow stays on the cash pad until the wallet holds its level 1 -> 2 upgrade cost
	-- (Config.Upgrades.COST(Config.Zones.INCOME[id], 1), $30 for the first boss).
	FIRST_BOSS = "z1_t1",
}

return Funnel
