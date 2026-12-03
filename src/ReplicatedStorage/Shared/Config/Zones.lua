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
	sp_champ = 100, -- M6-CT-1: the day-7 special (= z1_t4; never fought, display only; see INCOME below)
	-- M7 (scripter A, W1): the giant. Display only and the row every creature-keyed reader needs (Carry's POWER test for a crate
	-- take-out, Base, the panels): its FIGHT Power is per fighter, read at fight start (Systems/Giant.powerFor: max(40, Config.Giant.POWER_MULT x Power)).
	sp_giant = 40,
}

-- Base income, cash per second at boss level 1.
-- M5-D-1 (m5-economy.md section 3): the brief's table, zones 2 to 6 scaled x1.25 .. x1.79 for the 200-stud zones
-- (applied by M5-Z-2 with the zone flip; zone 1 unchanged). The brief's table was: z2 8 .. 480, z3 60 .. 3,600,
-- z4 450 .. 27,000, z5 3,500 .. 210,000, z6 28,000 .. 1,680,000.
-- PACE-3 (the manager, 2026-12-01: "a little slower on everything"; requirements/pace-3-slower-economy.md): zone 1 unchanged (the
-- tutorial and first upgrades), zones 2..6 x0.9, x0.8, x0.75, x0.7, x0.6, two figures. Was: z2 10 .. 600, z3 85 .. 5,000,
-- z4 720 .. 43,000, z5 6,300 .. 375,000, z6 50,000 .. 3,000,000. Every placed boss of zones 2..6 earns that much less at once.
Zones.INCOME = {
	z1_t1 = 1, z1_t2 = 2, z1_t3 = 4, z1_t4 = 8, z1_t5 = 20, z1_t6 = 60,
	z2_t1 = 9, z2_t2 = 18, z2_t3 = 36, z2_t4 = 72, z2_t5 = 180, z2_t6 = 540,
	z3_t1 = 68, z3_t2 = 140, z3_t3 = 270, z3_t4 = 540, z3_t5 = 1400, z3_t6 = 4000,
	z4_t1 = 540, z4_t2 = 1100, z4_t3 = 2200, z4_t4 = 4400, z4_t5 = 11000, z4_t6 = 32000,
	z5_t1 = 4400, z5_t2 = 8800, z5_t3 = 18000, z5_t4 = 35000, z5_t5 = 88000, z5_t6 = 260000,
	z6_t1 = 30000, z6_t2 = 60000, z6_t3 = 120000, z6_t4 = 240000, z6_t5 = 600000, z6_t6 = 1800000,
	z1_t0 = 0.5, -- M5 (D 3): half a Chomp Frog; first upgrade COST(0.5, 1) = $15
	-- M6-CT-1 (audit A4; m6-contract.md section 2): the day-7 special has a row in INCOME and POWER, so every reader keyed by creature
	-- id (Carry's POWER test, BoughtMark, Base, Upgrades, the client panels) answers for it. Both are the zone-1 Epic's (z1_t4): the
	-- FLOOR it earns when its owner has no other boss placed (B = 1). M6-D7-1 makes its income live (B = the owner's best placed
	-- zone: Income.perSecond's bestZone argument). Its POWER is display only (it is never fought).
	sp_champ = 8,
	sp_giant = 8, -- M7 (scripter A, W1): the zone-1 Epic's floor, as sp_champ; its live income follows B and its stars (Systems/Income)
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
	-- M5-Z-3 (client, BossVisuals; its defaults): a respawn / an anchor's return fades in over POP_S, rising POP_RISE studs
	POP_S = 0.6,
	POP_RISE = 1.2,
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
	-- M5-D-1 (m5-economy.md section 10): the old 3 / 45 s fallback would ADD bosses to the M5 rooms; the performance
	-- levers are now FLOOR_CELL and the streaming radius, so the fallback is the M5 count itself.
	FALLBACK = { ROLLING = 2, LIFE_S = 60 },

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
	-- M5 W1-FIX (the orchestrator's look, item 1: "no fight started in three tries"; TEAM CALL M5-W1F-1): a roaming boss
	-- NOTICES a player inside its engage radius (its fight range + PAD): it stops, turns to face them and holds HOLD_S
	-- (a notice leg, server-owned, sent like any leg). Bounded: one player at a time per boss and one boss at a time per
	-- player; the hold ends early when that player is past the fight range + KEEP_PAD, starts a fight with another boss or
	-- leaves; after a notice the boss walks on and notices nobody for COOLDOWN_S, so nobody can freeze it for long.
	-- It re-faces a moving player when they are more than REFACE_DEG off, at most every REFACE_EVERY_S.
	NOTICE = { PAD = 4, HOLD_S = 4, KEEP_PAD = 8, COOLDOWN_S = 6, REFACE_DEG = 25, REFACE_EVERY_S = 0.5 },
	-- ... and its path never goes through a player: while it cools down after a notice (or for a player it cannot notice:
	-- in a fight, or noticed by another boss) a new leg keeps (ground half-extent + CLEAR) studs from that player's root,
	-- and a walking boss whose next AHEAD_S of walk passes one that close re-picks its waypoint from where it is, at most
	-- once every SIDESTEP_EVERY_S. Otherwise it walks on and the notice stops it in front of the player.
	AVOID = { CLEAR = 3, SIDESTEP_EVERY_S = 1.5, AHEAD_S = 4 },
}

-- ================================================================================================================
-- M5 zones: longer, a little wider, fewer bosses (G7; M5-C-1, m5-contract.md section 3; m5-design.md 2.1 to 2.3
-- verbatim). LIVE since M5-Z-2 (W1, 2026-11-28): M5_LAYOUT = true, so the block at the end of this file copies every
-- M5 value into REGION, ROAM and ROAM.FALLBACK_AREA above when the module loads. The M4 numbers above stay as the
-- record and the way back: M5_LAYOUT = false (edit + sync) puts the whole game on the M4 strip again.
--   * Builders (M5-Z-1) build from Zones.M5.* directly (REGION, FALLBACK_AREA, LANE_END_Z), never from literals.
--   * The G1 gate runs the coordinate sweep on the new world (checks read Zones.gateZ(n), never 236 + 120 n).
-- ================================================================================================================
Zones.M5_LAYOUT = true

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
		-- M5 meaning (TEAM CALL M5-Z2-1): the live count of a zone when nothing is leaving or respawning, anchor + 2
		-- rolling; zone 1: MIN_LIVE_BY_ZONE. A roamer whose LIFE is over leaves only while every other boss of its zone is
		-- live (so at most one natural leave at a time: never below MIN_LIVE - 1). A CAPTURE is not held back (the boss
		-- was won), so for its RESPAWN_S a zone can show MIN_LIVE - 1 (two captures at once: - 2). (M4's MIN_LIVE 4 was
		-- "anchor + 4 rolling, minus one leave"; with 3 a zone, that reading would let nothing ever leave.)
		MIN_LIVE = 3,
		MIN_LIVE_BY_ZONE = { [1] = 4 }, -- zone 1: 2 anchors (the bag boss and Chomp Frog) + 2 rolling
	},
	-- D 2.3 "if captured it respawns" (TEAM CALL M5-GD-3): a rolling roamer's first win captures it for everyone (after
	-- every running fight on it ends); a new roll appears RESPAWN_S later, SPAWN_AWAY from every player, fresh LIFE_S.
	-- REL-BOSS-3 (the manager, 2026-12-01: "crowding sounds good"): 6 -> 3, every captured boss (rollers, anchors, the Bag Brute;
	-- REL-BOSS-1). The client's leave burst (ROAM.LEAVE_S 0.5) and arrival pop (POP_S 0.6) fit well inside it.
	RESPAWN_S = 3,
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
	-- (Systems/Roam reads Config.Events.RUSH.ROLLING / STAGGER_S, the economy's patch list; checks/Roam asserts the two
	-- agree.)
	RUSH_ROLLING = 4,
	TITAN_SPAWN = { ALONG_MIN = 110, ALONG_MAX = 190, AWAY = 30 },
	-- D 7: the zone pop-up. Zones.Entered goes out on the inward crossing of gate n's line (+Z), not carrying, not in a
	-- fight, at most once per zone per ENTERED_DEBOUNCE_S; never on the way out.
	ENTERED_DEBOUNCE_S = 20,
	CARD_FIRST_S = 4.0, -- the first-time card (tap closes it after CARD_TAP_AFTER_S)
	CARD_TAP_AFTER_S = 0.8,
	CARD_REPEAT_S = 2.0, -- the repeat banner
	-- M6-ZS (the manager, 2026-11-30): CARD_FIRST_S / CARD_REPEAT_S now hold the top strip (first visit / repeat); the odds panel (first
	-- visit only, bottom right) stays a little longer for whoever wants to read it. Nothing is tapped any more (CARD_TAP_AFTER_S is unused).
	ODDS_HOLD_S = 6.0,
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

-- ================================================================================================================
-- M7 part two: Zone 7 (R0-2 contract, requirements/m7-contract.md section 3; m7-spec 3.2, 3.3 verbatim). INERT DATA: nothing
-- reads Zones.Z7 until P2-W1, and the tables above stay byte for byte what ships (ROLL_ODDS, ZONE_MIX, POWER, INCOME, the spin's
-- picker). P2-W1 (tech-lead + scripter) wires the switch: while the flag ZONE7 is off every roll, zone loop and room reads the six
-- zones above; while on, the readers take the seven-zone rows below (Zones.count / Zones.mixRow / Zones.oddsRow, contract 6).
-- Ten creatures in six tiers: tiers 1..4 have a second creature "z7_t<t>b" sharing the tier's Power and income (a roll picks
-- the tier, then one of the two at 50 / 50).
-- ================================================================================================================
Zones.Z7 = {
	POWER = {
		z7_t1 = 25e6, z7_t2 = 40e6, z7_t3 = 65e6, z7_t4 = 100e6, z7_t5 = 150e6, z7_t6 = 225e6,
		z7_t1b = 25e6, z7_t2b = 40e6, z7_t3b = 65e6, z7_t4b = 100e6,
	},
	-- M7.5 (M75-CT, TEAM CALL M75-2; m7-numbers.md 2.1 wins over the spec): PACE-3's trend continued (x0.5 at zone 7, the x6.7 step of
	-- zones 5 to 6), tier shape 1, 2, 4, 8, 20, 60. The four `b` rows earn as their tier. Was the spec's 400K, 800K, 1.6M, 3.2M, 8M, 24M.
	INCOME = {
		z7_t1 = 200000, z7_t2 = 400000, z7_t3 = 800000, z7_t4 = 1.6e6, z7_t5 = 4e6, z7_t6 = 12e6,
		z7_t1b = 200000, z7_t2b = 400000, z7_t3b = 800000, z7_t4b = 1.6e6,
	},
	ROLL_ODDS = { 26, 24, 22, 17, 8.5, 2.5 }, -- ROLL_ODDS[7]
	-- ZONE_MIX with zone 7: rows = zone visited 1..7, columns = home zone 1..7 (each row 100; zone 1 never shows a zone 7 visitor)
	ZONE_MIX = {
		{ 96.375, 3, 0.5, 0.1, 0.02, 0.005, 0 },
		{ 20, 76.375, 3, 0.5, 0.1, 0.02, 0.005 },
		{ 7, 20, 69.38, 3, 0.5, 0.1, 0.02 },
		{ 2.5, 7, 20, 66.9, 3, 0.5, 0.1 },
		{ 1, 2.5, 7, 20, 66, 3, 0.5 },
		{ 0.5, 1, 2.5, 7, 20, 66, 3 },
		{ 0.2, 0.5, 1, 2.5, 7, 20, 68.8 },
	},
	SECOND_TIERS = { 1, 2, 3, 4 }, -- tiers with a second creature "z7_t<t>b"
	SECOND_SHARE = 0.5,
	LANE_END_Z = 1636, -- replaces M5.LANE_END_Z while ZONE7 is on (the room runs to 1636)
	BIG_BAG_SHIFT = 200, -- the Big Bag (plinth Z 1456..1496 -> 1656..1696) and the hills behind it move this far down the lane
	READY_POWER = 25e6, -- "ZONE 7 READY" (= POWER.z7_t1; ZoneGoals reads POWER, this is for the check)
}

-- Whether the M5 layout is live (readers that must branch, e.g. a check that runs on both worlds).
function Zones.m5Live(): boolean
	return Zones.M5_LAYOUT == true
end

-- The gate Z of zone n on the live layout (one formula; checks and builders read this, never 236 + 120 n).
function Zones.gateZ(n: number): number
	local F = Zones.ROAM.FALLBACK_AREA
	return F.GATE_FIRST + F.GATE_STEP * (n - 1)
end

-- ================================================================================================================
-- M7.5 THE ZONE SWITCH (M75-CT, tech-lead, 2026-12-02; requirements/m7.5-contract.md section 1). The ONE place that says how many zones
-- exist now. Every reader of the zone count (loops, clamps, isInt checks, the roll's rows, the lane's end) reads these, never a literal 6
-- or 7. With the flag ZONE7 off every function answers exactly what the shipped tables say (count 6, the six-column ZONE_MIX rows, the
-- M5 lane end), so the Live game is unchanged byte for byte.
--   SERVER (and Studio edit mode): Config.Features.on("ZONE7") (the server's answer, Studio hook HFB_Flag_ZONE7 included).
--   CLIENT: Config.Features.client("ZONE7") (the server's published copy; for drawing only, never a rule).
-- `on` (optional, every function): a check passes true / false to read either world without a hook.
-- The rows returned are the shipped tables themselves: READ ONLY (callers that change a row, e.g. the Rare Rush, clone it first).
-- ================================================================================================================
Zones.ZONE7_FLAG = "ZONE7"

local RunService = game:GetService("RunService")

-- Features is a sibling module (Config requires both; Features requires Config only lazily), required at call time.
local function features(): any
	return require(script.Parent.Features) :: any
end

-- Is zone 7 live here? Server / edit mode: Features.on; a running client: Features.client.
function Zones.zone7On(on: boolean?): boolean
	if on ~= nil then
		return on == true
	end
	local F = features()
	if RunService:IsServer() or not RunService:IsRunning() then
		return F.on(Zones.ZONE7_FLAG) == true
	end
	return F.client(Zones.ZONE7_FLAG) == true
end

-- How many zones exist now: #ZONE_MIX (6) off, #Z7.ZONE_MIX (7) on.
function Zones.count(on: boolean?): number
	return if Zones.zone7On(on) then #Zones.Z7.ZONE_MIX else #Zones.ZONE_MIX
end

-- Is `zone` an integer 1..count()? (the replacement for Net.isInt(z, 1, 6) on zone numbers)
function Zones.isLive(zone: any, on: boolean?): boolean
	return typeof(zone) == "number" and zone == zone and zone % 1 == 0 and zone >= 1 and zone <= Zones.count(on)
end

-- { 1 .. count() } (a fresh list).
function Zones.liveZones(on: boolean?): { number }
	local out = {}
	for z = 1, Zones.count(on) do
		table.insert(out, z)
	end
	return out
end

-- The visited zone's home-zone weights, percent, row 100: the seven-column Z7 row while on, else the shipped six-column row. nil for a
-- zone that does not exist now.
function Zones.mixRow(zone: number, on: boolean?): { number }?
	if not Zones.isLive(zone, on) then
		return nil
	end
	return if Zones.zone7On(on) then Zones.Z7.ZONE_MIX[zone] else Zones.ZONE_MIX[zone]
end

-- The visited zone's tier weights, percent, row 100: rows 1..6 are the shipped ROLL_ODDS (zone 7 changes none of them), row 7 is
-- Z7.ROLL_ODDS while on. nil for a zone that does not exist now.
function Zones.oddsRow(zone: number, on: boolean?): { number }?
	if not Zones.isLive(zone, on) then
		return nil
	end
	return Zones.ROLL_ODDS[zone] or (if zone == #Zones.Z7.ZONE_MIX then Zones.Z7.ROLL_ODDS else nil)
end

-- The lane's end wall (inner face + 2): Z7.LANE_END_Z (1636) while on, else M5.LANE_END_Z (1436).
function Zones.laneEndZ(on: boolean?): number
	return if Zones.zone7On(on) then Zones.Z7.LANE_END_Z else Zones.M5.LANE_END_Z
end

-- How far the Big Bag and its hills stand from where they were built: Z7.BIG_BAG_SHIFT (200) while on, else 0 (FlagWorld's Shift
-- directive moves them; readers that need the bag's place add this).
function Zones.bigBagShift(on: boolean?): number
	return if Zones.zone7On(on) then Zones.Z7.BIG_BAG_SHIFT else 0
end

-- M7.5 (M75-ZONES, W1; m7.5-contract.md 2.2): zone 7's POWER / INCOME rows merged into POWER / INCOME at load, ALWAYS (additive keys;
-- the 36, z1_t0, sp_champ and sp_giant rows byte for byte), so the 32 readers that index POWER[id] / INCOME[id] answer for zone 7's ids.
-- Inert while ZONE7 is off: nothing can create a z7 id (no roamer, roll, spin or grant), and in the same change Systems/Income.baseOf
-- answers nil for a creature whose home zone is above Zones.count() (a Studio-made record on a flag-off server earns 0, as before).
for id, v in pairs(Zones.Z7.POWER) do
	Zones.POWER[id] = v
end
for id, v in pairs(Zones.Z7.INCOME) do
	Zones.INCOME[id] = v
end

return Zones
