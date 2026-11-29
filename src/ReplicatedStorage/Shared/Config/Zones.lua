--!strict
-- Config.Zones: roll odds, boss Power and base income by creature id, the roaming bosses (brief system 4 and 5; m1-contract.md E).
-- The whole 36-creature table is the brief's (system 5). Owned by M2-10 (m2-contract.md A).
local Zones = {}

-- (PADS, ROLL_S, ROLL_STAGGER and PATROL were retired with the pads at the M3 W3 integration, 2026-11-28: the
-- roaming bosses are Config.Zones.ROAM below, Systems/Roam.)
-- Roll odds by zone, percent for tiers 1..6 (Common .. Mythic), each row 100 (brief system 5 table).
Zones.ROLL_ODDS = {
	{ 50, 28, 14, 6, 1.7, 0.3 },
	{ 46, 28, 15, 8, 2.5, 0.5 },
	{ 42, 28, 16, 10, 3.3, 0.7 },
	{ 38, 27, 18, 12, 4, 1 },
	{ 34, 26, 20, 13, 5.5, 1.5 },
	{ 30, 25, 21, 15, 7, 2 },
}

-- The lane's centre line (structure, the test strip's: X 206, running +Z). Systems/Roam's fallback roam areas are laid
-- out along it when the world has no HFB_RoamArea box for a zone.
Zones.LANE = { origin = Vector3.new(206, 0, 0), axis = Vector3.new(0, 0, 1) }


-- Boss Power by creature id (brief system 5 table).
Zones.POWER = {
	z1_t1 = 25, z1_t2 = 40, z1_t3 = 65, z1_t4 = 100, z1_t5 = 150, z1_t6 = 225,
	z2_t1 = 250, z2_t2 = 400, z2_t3 = 650, z2_t4 = 1000, z2_t5 = 1500, z2_t6 = 2250,
	z3_t1 = 2500, z3_t2 = 4000, z3_t3 = 6500, z3_t4 = 10000, z3_t5 = 15000, z3_t6 = 22500,
	z4_t1 = 25000, z4_t2 = 40000, z4_t3 = 65000, z4_t4 = 100000, z4_t5 = 150000, z4_t6 = 225000,
	z5_t1 = 250000, z5_t2 = 400000, z5_t3 = 650000, z5_t4 = 1000000, z5_t5 = 1500000, z5_t6 = 2250000,
	z6_t1 = 2500000, z6_t2 = 4000000, z6_t3 = 6500000, z6_t4 = 10000000, z6_t5 = 15000000, z6_t6 = 22500000,
	z1_t0 = 10, -- M5 (D 3): the punching-bag boss, rarity Starter (health 100); never rolled
}

-- Base income, cash per second at boss level 1 (brief system 5 table).
Zones.INCOME = {
	z1_t1 = 1, z1_t2 = 2, z1_t3 = 4, z1_t4 = 8, z1_t5 = 20, z1_t6 = 60,
	z2_t1 = 8, z2_t2 = 16, z2_t3 = 32, z2_t4 = 64, z2_t5 = 160, z2_t6 = 480,
	z3_t1 = 60, z3_t2 = 120, z3_t3 = 240, z3_t4 = 480, z3_t5 = 1200, z3_t6 = 3600,
	z4_t1 = 450, z4_t2 = 900, z4_t3 = 1800, z4_t4 = 3600, z4_t5 = 9000, z4_t6 = 27000,
	z5_t1 = 3500, z5_t2 = 7000, z5_t3 = 14000, z5_t4 = 28000, z5_t5 = 70000, z5_t6 = 210000,
	z6_t1 = 28000, z6_t2 = 56000, z6_t3 = 112000, z6_t4 = 224000, z6_t5 = 560000, z6_t6 = 1680000,
	z1_t0 = 0.5, -- M5 (D 3): half a Chomp Frog; first upgrade COST(0.5, 1) = $15
}

-- Zones.Clock is re-sent every 30 s (contract C).
Zones.CLOCK_EVERY_S = 30

-- ================================================================================================================
-- M3 feedback (M3-FC-1; requirements/m3-feedback-contract.md section 3; numbers m3-feedback-design.md "D" verbatim).
-- (The pads' PADS / ROLL_S / PATROL are retired: ROAMERS / ROAM below.)
-- ================================================================================================================

-- ---------------------------------------------------------------- F1 rarity mix (D 1.1, 1.2). Owner: M3-FC-1.
-- Every roll in zone z: home zone h by ZONE_MIX[z][h] (percent, each row 100), then tier t by ROLL_ODDS[z][t] (above,
-- the VISITED zone's row). P(z<h>_t<t> in zone z) = ZONE_MIX[z][h] x ROLL_ODDS[z][t] / 100. Power, income, band and
-- zonesBeaten follow the creature (its home zone), never the zone it stands in (D 1.3).
-- Rows = zone visited, columns = the creature's home zone 1..6.
Zones.ZONE_MIX = {
	{ 96.375, 3, 0.5, 0.1, 0.02, 0.005 },
	{ 20, 76.38, 3, 0.5, 0.1, 0.02 },
	{ 7, 20, 69.4, 3, 0.5, 0.1 },
	{ 2.5, 7, 20, 67, 3, 0.5 },
	{ 1, 2.5, 7, 20, 66.5, 3 },
	{ 0.5, 1, 2.5, 7, 20, 69 },
}

-- ---------------------------------------------------------------- F5 region bounds (D 2.1; M3-R3). Owner: M3-FC-1.
-- In each zone's own frame: `along` = studs past that zone's gate along the lane axis (Zones.LANE.axis), `across` =
-- studs from the lane centre line. The gate's position comes from the world (M3-14 / M3-F5-2 builds it); the builder
-- places one invisible box per zone (tag HFB_RoamArea, attribute Zone) sized from these numbers, never typed into the
-- build script, and the roam server checks the box against them (within 0.5 stud) at start.
Zones.REGION = {
	ROOM_START = 30, -- the pad room runs 30 .. 120 studs past the gate (0 .. 30 is the hazard's walled throat)
	ROOM_END = 120,
	ROOM_WIDTH = 76, -- wall to wall
	THROAT_LEN = 30, -- never entered by a roamer
	CLEAR_ALONG = 4, -- kept clear of the throat and of the next gate
	SHOULDER = 4, -- band along each side wall where props stand; roamers never enter it (TEAM CALL M3-FC-1-3)
	-- So the roam area is along 34 .. 114, across -34 .. +34:
	ROAM_ALONG_MIN = 34,
	ROAM_ALONG_MAX = 114,
	ROAM_HALF_WIDTH = 34,
	-- Keep-outs: props inside the room become invisible boxes (tag HFB_RoamBlock, prop footprint + BLOCK_PAD each side);
	-- a roam target inside one is drawn again. The builder reports the blocked share (target under BLOCKED_MAX).
	BLOCK_PAD = 2,
	BLOCKED_MAX = 0.15,
}
Zones.ROAM_AREA_TAG = "HFB_RoamArea"
Zones.ROAM_BLOCK_TAG = "HFB_RoamBlock"

-- ---------------------------------------------------------------- F5 roam tunables (D 2.1 to 2.5). Owner: M3-F1-1+F5-1
-- (W3) from here on; seeded with D's numbers by M3-FC-1 so the roam server starts from the design.
Zones.ROAM = {
	ROLLING = 4, -- rolling roamers per zone (z<z>_roam1..4), plus the anchor z<z>_anchor (always the zone's Common)
	LIFE_S = 60, -- each rolling roamer lives 60 s ...
	STAGGER_S = 15, -- ... the four staggered by 15 s (a new boss every 15 s per zone; 240 rolls an hour, as M2)
	ANCHOR_BACK_S = 10, -- the anchor is "beaten" for that player this long (hook PadFastBack overrides)
	MIN_LEG = 12, -- a new target at least 12 studs away ...
	TARGET_SPACING = 10, -- ... and at least 10 from every other roamer's current target in the zone
	TURN_S = 0.3, -- face the target over 0.3 s, then walk
	LEAVE_S = 0.5, -- end of life: 0.5 s leave (cube burst); the next roll appears ...
	SPAWN_AWAY = 20, -- ... at a random point of the area at least 20 studs from every player in the zone
	FIGHT_EXTEND_MAX_S = 30, -- a roamer in a fight stops and stays, its life extended up to +30 s
	FIGHT_RANGE_PAD = 6, -- FIGHT_RANGE = the boss box's ground half-extent + 6 studs (the Huss button shows FIGHT)
	RING_SHOW = 40, -- the ground ring (fight range, difficulty colour) shows within 40 studs of the camera
	SLACK = 1.5, -- extra studs on the server's range test (latency allowance)
	WATCH_EVERY_S = 0.3, -- non-fighters see a fought boss's reactions at most once per 0.3 s (unchanged rule)
	-- walk speed (studs/s) and the pause at each target (uniform, s), by tier band; a Titan has its own row
	SPEED = { [1] = 5, [2] = 5, [3] = 4, [4] = 4, [5] = 3, [6] = 3, titan = 3 },
	PAUSE = {
		[1] = { 1.5, 3.5 }, [2] = { 1.5, 3.5 },
		[3] = { 2, 4 }, [4] = { 2, 4 },
		[5] = { 2.5, 4.5 }, [6] = { 2.5, 4.5 },
		titan = { 3, 5 },
	},
	-- The client draws a roamer in another section of the strip (hub, zone n) only if the sight line from the camera passes
	-- through every gate wall between (the wall is 40 tall; the opening is GATE_HALF either side of the lane centre, plus
	-- a margin so a boss does not pop at the opening's edge). Gate n stands at FALLBACK_AREA.GATE_FIRST + GATE_STEP x (n - 1).
	VIEW = { GATE_HALF = 18, MARGIN = 6 },
	MIN_LIVE = 4, -- a zone never has fewer live bosses than this (anchor + 3 rolling; one leave at a time)
	-- The fallback the performance-optimizer may take after M3-41 (D 2.2): 3 rolling, 45 s (the M2 roll rate exactly).
	FALLBACK = { ROLLING = 3, LIFE_S = 45 },

	-- M3-F1-1+F5-1 (scripter, 2026-11-28): the server's own tunables, not in D (TEAM CALLs M3-F15-1..4 in decisions.md).
	TRIES = 24, -- random draws for a target or a spawn point before giving up (stay / farthest draw)
	TICK_S = 0.1, -- the server's roam clock: lives, leaves, spawns and new legs are checked 10 times a second
	LAG_S = 0.3, -- Fight.Start range: the nearest of the roamer's server positions over the last LAG_S (the press
	--              travelled to the server meanwhile); with SLACK this is the latency allowance
	HOLD_FACE = 0.05, -- a held leg's b - a (studs) pointing at the most recent fighter
	PLAYER_IN_ZONE = 10, -- a player counts for SPAWN_AWAY when within the roam area grown by this many studs
	BOX_TOLERANCE = 0.5, -- the HFB_RoamArea box must match REGION within this (studs), else a warning (box still used)
	-- No HFB_RoamArea box for a zone (the M2 strip, before M3-F5-2 places them): the area is built from REGION on the
	-- strip's frame, gate of zone n at LANE.origin + LANE.axis x (GATE_FIRST + GATE_STEP x (n - 1)), ground GROUND_Y.
	FALLBACK_AREA = { GATE_FIRST = 236, GATE_STEP = 120, GROUND_Y = 0 },
	-- A creature with no template model on the server (Boss_* tagged HFB_Boss): its box from its skin height, this wide.
	EXTENT_FALLBACK = { WIDTH_PER_H = 1.2 },
}

-- ================================================================================================================
-- M5 zones: longer, a little wider, fewer bosses (G7; M5-C-1, m5-contract.md section 3; m5-design.md 2.1 to 2.3
-- verbatim). NOT LIVE YET: the world is still the M4 strip (gates 236 + 120 n), so REGION / ROAM above keep the M4
-- numbers and the place plays as before.
--   * Builders (M5-Z-1) build from Zones.M5.* directly (REGION, FALLBACK_AREA, LANE_END_Z), never from literals.
--   * M5-Z-2 (owner of this file in W1) flips M5_LAYOUT to true in the SAME wave as Z-1's rebuild; then the block below
--     copies every M5 value into REGION and ROAM in place (tables keep their identity, so every reader, client and
--     server, gets the M5 bounds with no other edit), and the G1 gate runs the coordinate sweep on the new world.
-- ================================================================================================================
Zones.M5_LAYOUT = false

Zones.M5 = {
	-- D 2.1: along = studs past the zone's gate, across = from the lane centre (X 206). Throat and hazards unchanged.
	REGION = {
		ROOM_START = 30, -- the throat stays 0 .. 30
		ROOM_END = 200, -- GATE_STEP: the room runs 30 .. 200 (170 long; was 90)
		ROOM_WIDTH = 92, -- wall to wall, +8 each side (was 76)
		THROAT_LEN = 30,
		CLEAR_ALONG = 4,
		SHOULDER = 4,
		ROAM_ALONG_MIN = 34,
		ROAM_ALONG_MAX = 196,
		ROAM_HALF_WIDTH = 42,
		BLOCK_PAD = 2,
		BLOCKED_MAX = 0.15,
	},
	-- Gate of zone n at Z = GATE_FIRST + GATE_STEP x (n - 1): 236, 436, 636, 836, 1036, 1236.
	FALLBACK_AREA = { GATE_FIRST = 236, GATE_STEP = 200, GROUND_Y = 0 },
	LANE_END_Z = 1436, -- the lane's end wall (was 956)
	-- D 2.3 roam numbers (copied into ROAM on the flip; every other ROAM key keeps its value).
	ROAM = {
		ROLLING = 2, -- rolling roamers per zone (z<z>_roam1..2)
		LIFE_S = 60,
		STAGGER_S = 30, -- a new roll every 30 s per zone if nobody captures
		ANCHOR_BACK_S = 10, -- an anchor beaten by you is gone for you this long, then comes back with the spawn burst
		TARGET_SPACING = 20,
		SPAWN_AWAY = 20,
		MIN_LIVE = 3, -- anchor + 2 rolling; zone 1: MIN_LIVE_BY_ZONE
		MIN_LIVE_BY_ZONE = { [1] = 4 }, -- zone 1: 2 anchors (the bag boss and Chomp Frog) + 2 rolling
	},
	-- D 2.3 "if captured it respawns" (TEAM CALL M5-GD-3): a rolling roamer's first win captures it for everyone (after
	-- every running fight on it ends); a new roll appears RESPAWN_S later, SPAWN_AWAY from every player, fresh LIFE_S.
	RESPAWN_S = 6,
	-- Anchors per zone, in roamer order (Ids.roamer(z, "anchor", k)): k = 1 the zone's Common (as today); zone 1 adds k = 2,
	-- the punching-bag boss (D 3): leash LEASH studs around (ALONG, ACROSS), walk SPEED studs/s (heavy).
	ANCHORS = {
		[1] = {
			{ creatureId = "z1_t1" },
			{ creatureId = "z1_t0", ALONG = 50, ACROSS = -14, LEASH = 30, SPEED = 3 },
		},
	},
	-- D 2.3 events: a Rare Rush zone runs RUSH_ROLLING rolling roamers (two extra spawn at the start; at the end the extras
	-- finish their life and are not replaced). A Titan spawns in the far half, TITAN_AWAY from every player.
	RUSH_ROLLING = 4,
	TITAN_SPAWN = { ALONG_MIN = 110, ALONG_MAX = 190, AWAY = 30 },
	-- D 7: the zone pop-up. Zones.Entered goes out on the inward crossing of gate n's line (+Z), not carrying, not in a
	-- fight, at most once per zone per ENTERED_DEBOUNCE_S; never on the way out.
	ENTERED_DEBOUNCE_S = 20,
	CARD_FIRST_S = 4.0, -- the first-time card (tap closes it after CARD_TAP_AFTER_S)
	CARD_TAP_AFTER_S = 0.8,
	CARD_REPEAT_S = 2.0, -- the repeat banner
}

-- The flip (M5-Z-2, W1). In place, so held references (BossVisuals' FALLBACK, Feel, ZoneLighting, Roam) see it.
if Zones.M5_LAYOUT then
	for k, v in pairs(Zones.M5.REGION) do
		Zones.REGION[k] = v
	end
	for k, v in pairs(Zones.M5.FALLBACK_AREA) do
		Zones.ROAM.FALLBACK_AREA[k] = v
	end
	for k, v in pairs(Zones.M5.ROAM) do
		Zones.ROAM[k] = v
	end
end

-- Whether the M5 layout is live (readers that must branch, e.g. a check that runs on both worlds).
function Zones.m5Live(): boolean
	return Zones.M5_LAYOUT == true
end

-- The gate Z of zone n on the live layout (one formula; checks and builders read this, never 236 + 120 n).
function Zones.gateZ(n: number): number
	local F = Zones.ROAM.FALLBACK_AREA
	return F.GATE_FIRST + F.GATE_STEP * (n - 1)
end

return Zones
