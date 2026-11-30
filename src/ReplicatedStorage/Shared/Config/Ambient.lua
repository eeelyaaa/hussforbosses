-- Ambient: every number of the map's ambient life (M6-AMB-1, animator-vfx, 2026-11-29; requirements/m6-map-build-spec.md 2.5 and 2.6).
-- Read by Controllers/Ambient (client only). Tags and attributes are the builders' contract (verification/m6-amb1-ambient.md).
-- No colour, asset id or display name here. Tests and probes override at runtime, never by editing this file.
return {
	-- Distance buckets, studs from the camera. A piece in bucket n updates HZ[n] times a second; beyond FAR_STUDS it rests where it
	-- is (frozen, not restored: it cannot be seen moving that far). Under a frame-time squeeze the far, then the mid bucket stop.
	NEAR_STUDS = 45,
	MID_STUDS = 85,
	FAR_STUDS = 120,
	HZ = { 15, 8, 4 },

	-- The frame-time cap. BUDGET_MS is a hard per-frame deadline for the whole controller (refresh slice + movers); work left over
	-- carries to the next frame (round-robin cursors). CAP_MS is the figure the checks assert as the average.
	BUDGET_MS = 0.32,
	CAP_MS = 0.4,
	MAX_PER_FRAME = 80, -- pieces moved in one frame at most (spec 2.5)
	WINDOW_FRAMES = 60, -- frames per squeeze window
	SQUEEZE_BREAKS = 30, -- breaks of the budget in one window that move the squeeze one level up (max 2)
	RELAX_WINDOWS = 3, -- clean windows in a row that move it one level down
	REFRESH_SLICE = 48, -- pieces whose distance bucket is re-read each frame, round-robin
	TELEPORT_STUDS = 40, -- a camera move bigger than this since the last full pass re-reads every piece at once
	POLL_S = 0.5, -- seconds between the slow pass: Reduced motion, FxQuality, graphics level, emitters, lights

	-- Limits on what a builder attribute may ask for (a wrong number is clamped, never trusted).
	MAX_SWAY_DEG = 8,
	MAX_BOB_STUDS = 3,
	MAX_SPIN_DPS = 180,
	MAX_PATH_RADIUS = 200,
	MAX_PATH_SPEED = 30,
	MAX_SPAN = 80,
	MIN_PERIOD = 0.5,
	MAX_PERIOD = 30,

	-- Defaults when an attribute is missing (the spec's default numbers).
	DEFAULT = {
		SWAY_DEG = 5, SWAY_PERIOD = 2.4,
		BOB_AMP = 0.5, BOB_PERIOD = 4,
		SPIN_DPS = 20,
		PATH_SPEED = 3, PATH_RADIUS = 6, PATH_PAUSE = 4,
		FLICKER_LOW = 0, FLICKER_HIGH = 0.5, FLICKER_HZ = 1,
		EMIT_RANGE = 120,
	},

	-- Path motions.
	CIRCLE_BOB = 0.5, -- studs of bob while circling
	CIRCLE_BOB_HZ = 0.8,
	FLUTTER_JITTER = 0.5, -- studs either way, up and down
	HOP_HEIGHT = 0.4,
	HOP_SECONDS = 0.35,
	JUMP_HEIGHT = 2.5,
	JUMP_LENGTH = 3,
	JUMP_SECONDS = 1.1,

	-- Lights (spec 2.6): on only when every condition holds.
	LIGHT = {
		MAX_ON = 6, -- the nearest this many
		RADIUS = 90, -- studs from the camera
		LOW_QUALITY_MAX = 3, -- a saved graphics level from 1 to this (0 = automatic, 4 to 10 = higher) keeps the lights off
	},
	LIGHTS_ON_TOUCH = false, -- PERF-H flips this only after measuring the phone profile (spec 2.6)
}
