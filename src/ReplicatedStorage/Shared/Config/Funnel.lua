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
	-- M5-T-2: the first-session funnel (the five steps above) is REPLACED by the tutorial (Controllers/Tutorial aims this arrow, one guide at
	-- a time). LEGACY = true brings the old flag-driven funnel back (a rollback switch; nothing sets it).
	LEGACY = false,
	-- M5-T-2: aiming owners and their rank: the highest rank with an aim wins, so the tutorial beats an event's zone arrow (M5-EV-1 aims as "event").
	-- M6 N8: "goal" = the guide after the tutorial (Controllers/Tutorial: the bag until the Power is the first boss's, then that boss), under both
	RANK = { tutorial = 100, event = 50, goal = 10 },
	-- M5-T-2: the no-progress flash (Arrow.pulse): the column and outline blink this many times, this long each (seconds)
	PULSE = { BLINKS = 4, BLINK_S = 0.18 },
	-- M5-T-2: the studs the tip floats above the aimed point by default, and the column's step flag for aims (true = a beacon)
	AIM_LIFT = 6,
}

-- M5-EV-1 (G14 notes, M4 gap): Controllers/EventGuide aims the arrow (owner "event", rank 50 in ARROW.RANK) at a live event's Titan, or at the
-- gate of its zone when the Titan is not drawn on this client yet, while an event runs; not in a fight, not in the tutorial.
Funnel.EVENT_ARROW = {
	OWNER = "event",
	POLL_S = 0.5, -- how often the guide re-reads the event, the fight and the tutorial
	ARRIVE_STUDS = 40, -- the player this close to the aim point has found it: the arrow rests until the banner is tapped or a new event starts
	RUSH = true, -- a Rare Rush (no single boss) aims at its zone's gate too
	GATE_LIFT = 14, -- studs above the gate line for the zone-gate aim (the Titan aim uses the LIFT.boss key)
	GROUND_Y = 0, -- the lane's ground height for the gate aim (Config.Zones.ROAM.FALLBACK_AREA.GROUND_Y when present)
}

-- M5-T-2 (m5-fun-ui.md 3.10): the tutorial overlay's numbers. Design px (the Kit's scale), seconds. No colours (Skin tokens), no text (Skin names).
Funnel.TUT_UI = {
	HOLE_PAD = 10, -- the hole is the target's bounds + this on every side
	RIM_PX = 3, -- the white rim on the hole's edge
	RIM_INK_PX = 2, -- and the ink line outside it
	RING_PX = 6, -- each of the three hard steps outside the hole (15, 30, 45 percent of the dim, then the full dim)
	RING_STEPS = 3,
	CORNER = 4,
	MOVE_S = 0.25, -- the hole to a new target (Quad Out)
	LEVEL_S = 0.15, -- a change of dim level (Linear)
	WORLD_TRACK = 25, -- a projected 3D target: the shown hole closes on the live one at this rate (1/s); the live one is read every WORLD_READ_S
	WORLD_READ_S = 0.1,
	WORLD_BOX_PX = 110, -- the hole around a projected point or a model (at least this wide and tall)
	VIGNETTE_SHARE = 0.14, -- world steps: four edge bands, this share of the short side, at Config.Tutorial.VIGNETTE
	EDGE_KEEP_PX = 20, -- the counter step leaves this band at the screen edge undimmed (the red hit flash lives there)
	ARROW_PX = 72, -- the bouncing screen arrow
	ARROW_GAP = 8,
	ARROW_BOUNCE = 14,
	ARROW_S = 0.45,
	POINTER_PX = 56, -- the edge-of-screen pointer toward an off-screen world target
	POINTER_MARGIN = 10,
	PLATE_W = 460,
	PLATE_MIN_W = 260,
	PLATE_H = 56,
	PLATE_H2 = 80,
	LINE_PX = 22,
	LINE_PAD = 14, -- text well padding, each side
	GLOVE_PX = 60,
	GLOVE_OVERLAP = 20,
	GLOVE_TILT = 10,
	TOP_GAP = 8,
	PROGRESS_H = 6,
	CHIP_W = 220,
	CHIP_H = 24,
	CHIP_ICON = 36,
	SKIP_W = 84,
	SKIP_H = 44,
	CONFIRM_W = 380,
	CONFIRM_H = 150,
	CLAIM_W = 180,
	CLAIM_H = 52,
	GHOST_S = 0.9, -- the T3 ghost fill rising to the yellow band
	GHOST_HOLD_S = 0.5, -- the band flashes this long when it arrives
	DONE_FLASH_S = 0.15,
	NUDGE_SHAKE_PX = 4,
	-- TUT-PHONE-1 / TUT-ARROW-1 (the manager, 2026-12-01, after playing the published game on a phone). A phone = a touch layout (not the mouse
	-- scale) whose Kit scale is at most PHONE_MAX_SCALE (874x402 is 1.0; the biggest phones are about 1.07, tablets 1.3 and up). On a phone the
	-- banner is one short line and a thin bar, a world step has no dim and no box (the arrows point), and the arrows are a little smaller.
	PHONE_MAX_SCALE = 1.2,
	PHONE = {
		PLATE_W = 320, -- the plate is as wide as its line needs, at most this
		PLATE_MIN_W = 150,
		PLATE_H = 34,
		PLATE_H2 = 52,
		LINE_PX = 16, -- design px; the kit's 14 px text floor lifts it on the 640x300 phone
		LINE_PAD = 8,
		GLOVE_PX = 30,
		PROGRESS_H = 4,
		PROGRESS_GAP = 3,
		CHIP_W = 170,
		CHIP_ICON = 28,
		VIGNETTE_SHARE = 0.04,
		ARROW_PX = 60,
		TEXT_PAD = 8, -- plate padding above and below the line
	},
	-- TUT-ARROW-1: a world target on screen within this many studs of the player: the arrow steps aside (outside the target's box) and shows no
	-- distance; farther, the arrow's tip sits on the target's screen position and a distance in studs hangs under it.
	ARROW_CLOSE_STUDS = 14,
	DIST_GAP = 2,
	POINTER_STEP = 8, -- the edge pointer slides along the screen edge in steps of this to get clear of the banner, tiles and touch controls
	POINTER_BOUNCE = 8,
}

return Funnel
