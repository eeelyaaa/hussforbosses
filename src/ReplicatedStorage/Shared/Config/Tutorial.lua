--!strict
-- Config.Tutorial: the first-join tutorial (G15). M5-C-1 (m5-contract.md section 3; m5-design.md section 8 verbatim).
-- Owners from W2: M5-T-1 (Systems/Tutorial, server: which step, done-when, rewards) and M5-T-2 (Ui/Tutorial +
-- Controllers/Tutorial, client: darken, hole, arrow, strip). Step ids: Ids.TUTORIAL_STEPS; lines: Names.ui.tutorial.
-- No colour here (the dim is Tokens' ink); sizes in seconds, studs and shares of the screen.
-- Tests override at runtime; never edit this file for a test.
local Tutorial = {}

-- kind: "screen" darkens to DIM (0..1 ink) with a soft-edged hole on `target` and a bouncing arrow at the hole;
--       "world" does not darken (VIGNETTE at the edges), the voxel arrow and its beacon stand over `target`.
-- target: a name the client resolves (section 7 of the contract: Ui/Tutorial.setTarget registers them).
-- doneBy: "server" = Systems/Tutorial sees it on server state; "client" = the client sends Tutorial.Advance (screen-only
--         steps the server cannot see; the server still checks it is that step and the step's own rule).
-- funnel: the onboarding funnel step numbers this step completes (Config.Analytics.ONBOARDING); nil = none.
-- line: the key under Names.ui.tutorial.
Tutorial.STEPS = {
	{ id = "walkToBag", kind = "screen", target = "bagPad", line = "walkToBag", doneBy = "server", funnel = { 2 } },
	{ id = "firstHuss", kind = "screen", target = "hussButton", line = "firstHuss", doneBy = "server", funnel = { 3 } },
	{ id = "holdRelease", kind = "screen", target = "hussButton+holdBar", line = "holdRelease", doneBy = "server", funnel = { 4 } },
	{ id = "powerGoal", kind = "world", target = "powerGoal", line = "powerGoal", doneBy = "server", funnel = { 5 } },
	{ id = "goToBoss", kind = "world", target = "bagBoss", line = "goToBoss", doneBy = "server", funnel = { 6, 7 } },
	{ id = "counter", kind = "screen", target = "fightBoss+hussButton", line = "counter", doneBy = "server", funnel = { 8 }, dim = 0.4 },
	{ id = "win", kind = "world", target = "fightBoss", line = nil, doneBy = "server", funnel = { 9 } },
	{ id = "carryHome", kind = "world", target = "emptySpot", line = "carryHome", doneBy = "server", funnel = { 10 } },
	{ id = "place", kind = "world", target = "emptySpot", line = "place", doneBy = "server", funnel = { 11 } },
	{ id = "collect", kind = "world", target = "cashPad", line = "collect", doneBy = "server", funnel = { 12 } },
	{ id = "bossUpgrade", kind = "screen", target = "placedBoss>bossPanel.upgrade", line = "bossUpgrade", doneBy = "server", funnel = { 13 } },
	{ id = "upgradesScreen", kind = "screen", target = "tile.upgrades>upgrades.strength", line = "upgradesScreen", doneBy = "client", funnel = { 14 } },
	{ id = "petsRebirth", kind = "screen", target = "tile.pets>tile.rebirth", line = "petsTile", doneBy = "client", funnel = nil },
	{ id = "done", kind = "screen", target = "rewardCard", line = "done", doneBy = "client", funnel = { 15 } },
}

Tutorial.DIM = 0.6 -- screen steps: the screen darkened to 60%
-- (T6 counter uses its own dim 0.4 in its row: the boss and the button stay lit)
Tutorial.VIGNETTE = 0.25 -- world steps: a 25% vignette, no full darken
Tutorial.SKIP_FROM = 5 -- the small Skip shows from T5 (the hold must be learned first); skipping forfeits the reward
Tutorial.IDLE_PULSE_S = 45 -- no progress this long: the line pulses and the beacon flashes
Tutorial.GOAL_TOAST_S = 7 -- M6 N8: the "Next: get {power} Power, then beat a {boss}!" toast after the tutorial stays this long (other toasts 2.6 s)
-- Rejoin mid-tutorial: a fight or carry step resumes at its walking step (D 8).
Tutorial.RESUME = { [6] = 5, [7] = 5, [9] = 8 }

-- Step rules (D 8 table)
Tutorial.HOLD = { GHOST_EVERY = 3, COMPLETE_AFTER = 8 } -- T3: a ghost fill to the yellow after every 3 one-huss releases; done anyway after 8
Tutorial.POWER_GOAL_CREATURE = "z1_t0" -- T4: Power >= Config.Zones.POWER of this (10, the bag boss; ReachedFirstBossPower)
Tutorial.HAZARD_HINT_STUDS = 30 -- T8: within 30 studs of the hazard the line becomes the "watch the log" hint
Tutorial.UPGRADES_DWELL_S = 8 -- T12: done when the screen is opened and closed, or after 8 s on it
Tutorial.TILE_SHOW_S = 2.5 -- T13: the Pets tile 2.5 s, then the Rebirth tile 2.5 s (a tap moves on)
-- T6: the first wind-up of the tutorial fight lasts Config.Fight.ATTACK.TUTORIAL_WINDUP_S (2.0 s; one source, in Fight).

-- Rewards (D 8 T9, T14)
Tutorial.REWARD = { cash = 100, boost = "power2x", seconds = 10 * 60 } -- T14 CLAIM, once (the write that sets tutorialDone)
-- T9: the first boss pad starts with this, once per account (welcomePadCash). PACE-3 tutorial affordability (2026-12-01; live data:
-- players quit at T11; the manager: "you often don't immediately have enough cash for the first upgrade"): 25 -> 200, so T11's boss
-- upgrade (Bag Brute $15, Chomp Frog $30) AND T12's Strength row (level 2, $150) are both affordable the moment each is pointed at.
Tutorial.PAD_WELCOME_CASH = 200

-- While the tutorial runs (D 8): Auto Punch off (owners keep the toggle after T14), HUD badges hidden, the Starter Pack
-- offer and the daily pop-up wait for T14.
Tutorial.HOLD_BACK = { autoPunch = true, badges = true, starterOffer = true, dailyPopup = true }

-- M5-T-1 (Systems/Tutorial, server): how the steps are watched.
Tutorial.POLL_S = 0.1 -- the server looks at each tutorial player's state this often (releases, pad, gate 1, plot, collects)
-- T5 target. REL-BOSS-1 (the manager, 2026-12-01: "make sure that tutorial boss is shown specific for user. and if another user takes
-- that boss, you send them to another one or spawn another one for them in the area"): every boss is shared now (one fighter, one
-- capture), so Systems/Tutorial gives each tutorial player THEIR OWN target and keeps it while it stays free for them:
--   1. a live Bag Brute (TARGET_CREATURE: z1_anchor2 or a spare) that is free (no other fight, not captured) and not already
--      another tutorial player's target, nearest first;
--   2. else a SPARE Bag Brute spawned for them in the bag boss's area (Roam.spawnSpare, SPARE.AWAY studs from every player);
--   3. else (the spare cap reached) a free Bag Brute shared with another tutorial player, then the rest of TARGET_ROAMERS
--      (Chomp Frog), then any free zone 1 boss.
-- The target is re-checked every POLL_S; the moment another player fights or captures it, the next pick is made.
-- Spares: at most SPARE.MAX at once per server; a spare nobody targets for SPARE.IDLE_S (and nobody fights) leaves and is removed;
-- a captured spare is removed (never respawned).
Tutorial.TARGET_CREATURE = "z1_t0"
Tutorial.TARGET_ROAMERS = { "z1_anchor2", "z1_anchor" }
Tutorial.SPARE = { MAX = 3, IDLE_S = 20, AWAY = 8 }
-- T12 to T14 (doneBy client): Tutorial.Advance is refused 'early' sooner than this after the step began (seconds). The
-- client's own pacing (UPGRADES_DWELL_S, TILE_SHOW_S, a tap) is longer; this only stops a scripted Advance chain.
Tutorial.ADVANCE_MIN_S = { [12] = 1.0, [13] = 1.0, [14] = 0.5 }
-- T8 / T9 with nothing carried (a rejoin lost the carry, the boss was lost) for this long: back to T5 (beat another)
Tutorial.CARRY_GONE_S = 2
-- T5 / T6 / T7 after a lost fight: back to T4, goal = max(the bag boss's Power, the beaten-you boss's Power); a run: T5
Tutorial.BACK_ON_LOSS = 4
Tutorial.BACK_ON_RUN = 5

-- TUT-FIX (applied at G3): the client asks for its State (Tutorial.Advance step 0) every REQUEST_EVERY_S until one arrives,
-- at most REQUEST_TRIES times (the join's State goes out before the client's handler exists)
Tutorial.REQUEST_EVERY_S = 2
Tutorial.REQUEST_TRIES = 10

-- M5 G3 (TEAM CALL M5-G3-c): T4 (powerGoal) never flashes by. With the goal met it completes once it has shown
-- POWER_GOAL_MIN_S AND the player has walked POWER_GOAL_WALK_STUDS closer to gate 1 (whichever is later); a player who
-- stands still moves on POWER_GOAL_WALK_CAP_S after the goal was met (T4 has no arrow to the gate, so it never sticks).
-- TUT-FIX-2 (the manager's phone playtest: "after getting 10 power there is a very brief delay before it says go beat the bag brute. it should
-- be immediate"): the dwell is gone. MIN_S and WALK_CAP_S are 0, so T4 completes in the evaluation that sees the Power goal met (the server
-- evaluates on the Power change itself, not only on its POLL_S tick). The names stay so the rule and its checks read the same.
Tutorial.POWER_GOAL_MIN_S = 0
Tutorial.POWER_GOAL_WALK_STUDS = 8
Tutorial.POWER_GOAL_WALK_CAP_S = 0

-- M5 G3 (TEAM CALL M5-G3-b): the first fight teaches the counter. While the tutorial is at T5 / T6 and no counter has
-- landed in the fight, a non-counter beat cannot take the boss below this share of its health; the counter's release
-- (x COUNTER_MULT) can finish it. Outside the tutorial nothing changes.
Tutorial.FIRST_FIGHT_FLOOR = 0.1

-- TUT-ZONE1 (2026-12-01; Explore: the biggest early quit was T5 goToBoss, then T1 walkToBag and T8 carryHome): a TEMPORARY trail of flat voxel
-- dashes on the ground along the walkable route from the player to the world step's target (Controllers/TutorialTrail), with a wave marching
-- toward it. Studs and seconds; the colours are Tokens'. Set ENABLED = false to take it out (nothing else depends on it).
-- STEPS: the aim names (Controllers/Tutorial ARROW_FOR) that lay a trail; STOP = studs short of the target by aim name.
Tutorial.TRAIL = {
	ENABLED = true,
	STEPS = { bagPad = true, bagBoss = true, emptySpot = true, droppedBoss = true, cashPad = true },
	STOP = { bagPad = 3, bagBoss = 9, emptySpot = 3, droppedBoss = 3, cashPad = 3 },
	STOP_STUDS = 3,
	DROP = { bagBoss = 4, droppedBoss = 4 }, -- the target's point is this far above the ground (the boss arrow aims 4 studs up)
	SPACING = 6, -- studs between dashes
	FIRST_STUDS = 7, -- the first dash is at least this far ahead of the player along the route
	CLEAR_STUDS = 5, -- no dash within this many studs (flat) of the player, whatever the route does
	MAX_AHEAD = 96, -- the dashes reach this far along the route
	MAX_MARKERS = 18,
	INK = { 3.2, 0.16, 3.6 }, -- the dark outline slab (across, thick, along)
	INK_Y = 0.13,
	TIP = { 2.2, 0.16, 2.8 }, -- the yellow dash on it
	TIP_Y = 0.28,
	WAVE_SPEED = 18, -- studs/s the bright wave moves toward the target
	WAVE_PERIOD = 42, -- studs between wave fronts
	WAVE_LEN = 13, -- studs of route lit by each front (about two dashes)
	WAVE_GROW = 1.15, -- the wave only swells the dash (no colour change, no lift: it read as stray white slabs)
	PULSE_S = 1.6, -- the no-progress flash: every dash swells, the wave twice as fast
	UPDATE_S = 0.1, -- dashes re-placed this often (the player walks 16 studs/s)
	RECALC_S = 1.2, -- the route is looked at again at most this often ...
	RECALC_MOVE_STUDS = 6, -- ... when the player moved this far from where it began ...
	RECALC_TARGET_STUDS = 8, -- ... or the target moved this far
	AGENT_RADIUS = 2.5,
	AGENT_HEIGHT = 5,
	WAYPOINT_SPACING = 12,
	NAV_RETRY_BACK = 8, -- no route to the target itself: try this many studs short of it, toward the player
}

-- TUT-ZONE1-2 / TUT-BAG-1 (gui-look, 2026-12-02; the manager's yes in requirements/analytics-fixes-2026-12-02.md; spec requirements/tutorial-drop-2.md):
-- the tutorial turns the camera to the way (Controllers/TutorialLook). At T5 the gate, the beacon and the trail's first dashes were behind the camera at
-- every plot; at T1 the camera could look anywhere. Client only, the avatar is never turned, CameraType is never changed, input is never blocked: a drag
-- of the camera (touch, right mouse button, right stick) stops it at once. ENABLED = false takes all of it out.
Tutorial.LOOK = {
	ENABLED = true,
	STEPS = { bagPad = true, bagBoss = true }, -- aim names (Controllers/Tutorial ARROW_FOR): T1 and T2/T3 off the pad, T5. Not T8 to T10 (they follow the fight camera)
	OFF_DEG = 25, -- turn only when the aim is more than this far (flat) from where the camera looks
	TURN_S = 0.6, -- the ease (Quad Out); a snap with reduced motion
	DELAY_S = 0.4, -- after the step begins, so the step-done flash reads first (T5)
	AHEAD_STUDS = 40, -- the aim is the point this far along the trail's route (shows the plot's gap AND the gate side); no route: the target itself
	ROUTE_WAIT_S = 1.0, -- wait at most this long for the trail's route before using the target
	PITCH_DEG = 14, -- the camera looks this far down, so the dashes on the ground are in view
	IDLE_S = 8, -- a walking step with no progress this long: the pulse + the turn again
	PROGRESS_STUDS = 8, -- "progress" = the flat distance to the target dropped by this much since the last mark
	MAX_NUDGES = 3, -- per step entry; after that the old IDLE_PULSE_S rule (45 s) carries on
	QUIET_AFTER_HUSS_S = 3, -- no camera turn within this long of a HUSS beat (the pulse still plays)
	DRAG_STICK = 0.2, -- the right stick counts as a camera drag past this deflection
	DRAG_TOUCH_FROM = 0.35, -- a moving touch whose x is right of this share of the screen counts as a camera drag (the left is the walk thumbstick)
	POLL_S = 0.1,
}

return Tutorial
