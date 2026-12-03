if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M2-28: the M2 gate's data: the play calls (in run order), the edit-mode checks, and the row map S1..S27
-- (team/requirements/m2-gate.md; M3-F8 retired rows S10, S16 and S18 with their systems). Gate.lua installs this as ServerStorage.TmpChecks.GateData ("local GATE_DATA ... return
-- GATE_DATA" around it), GateRun.lua (play mode) and Gate.lua (edit mode, "summary") read it. It only sets GATE_DATA.
--
-- A call id is "<Check>/<phase>". `module` is the TmpChecks module, `arg` its argument: { phase = x } for a table-style check,
-- the phase string for Saving and SkinCheck3. `est` is the measured seconds (a first run's guess; GateRun's budget uses the clock,
-- not this). A row's `needs` are call ids ("edit:..." = edit mode, "scan:..." = tools/gate_scans.py, "doc:..." = read by hand).
GATE_DATA = {
	PLAY = {
		{ est = 14, id = "CoreLoop/a", module = "CoreLoop", arg = { phase = "a", skin = "brickbrawl" } },
		{ est = 13, id = "CoreLoop/b", module = "CoreLoop", arg = { phase = "b", skin = "brickbrawl" } },
		{ est = 15, id = "Refusals/a", module = "Refusals", arg = { phase = "a" } },
		{ est = 17, id = "Refusals/b", module = "Refusals", arg = { phase = "b" } },
		{ est = 41, id = "BurstValues/a", module = "BurstValues", arg = { phase = "a" } },
		{ est = 35, fresh = true, id = "BurstValues/b", module = "BurstValues", arg = { phase = "b" } },
		{ est = 45, fresh = true, id = "NoDelay/a", module = "NoDelay", arg = { phase = "a", seconds = 30 } },
		{ est = 15, id = "Punch2/a", module = "Punch2", arg = { phase = "a" } },
		{ est = 26, id = "Punch2/b", module = "Punch2", arg = { phase = "b" } },
		{ est = 41, id = "Punch2/c", module = "Punch2", arg = { phase = "c" } },
		{ est = 4, id = "Bag/a", module = "Bag", arg = { phase = "a" } },
		{ est = 12, id = "Bag/b", module = "Bag", arg = { phase = "b" } },
		{ est = 4, id = "Zones/a", module = "Zones", arg = { phase = "a" } },
		{ est = 20, id = "Zones/c", module = "Zones", arg = { phase = "c" } },
		{ est = 4, id = "Hazards/a", module = "Hazards", arg = { phase = "a" } },
		{ est = 15, id = "Hazards/b", module = "Hazards", arg = { phase = "b" } },
		{ est = 9, id = "Hazards/c", module = "Hazards", arg = { phase = "c" } },
		{ est = 6, id = "WalkSpeed/a", module = "WalkSpeed", arg = { phase = "a" } },
		{ est = 14, id = "Base/a", module = "Base", arg = { phase = "a" } },
		{ est = 3, id = "Base/b", module = "Base", arg = { phase = "b" } },
		{ est = 3, id = "Upgrades/a", module = "Upgrades", arg = { phase = "a" } },
		{ est = 7, id = "Offline/a", module = "Offline", arg = { phase = "a" } },
		{ est = 7, id = "Offline/b", module = "Offline", arg = { phase = "b" } },
		{ est = 25, id = "Offline/c", module = "Offline", arg = { phase = "c" } }, -- M6-PET-1: the join waits for the pass answers (Vault Hamster, Penny Pig)
		{ est = 10, id = "Offline/r", module = "Offline", arg = { phase = "r" } }, -- REL75-CASH section 7 items 3, 4
		{ est = 4, id = "Rebirth/a", module = "Rebirth", arg = { phase = "a" } },
		{ id = "Rebirth/b", module = "Rebirth", arg = { phase = "b" } },
		{ est = 3, id = "Rebirth/c", module = "Rebirth", arg = { phase = "c" } },
		{ id = "Policy/a", module = "Policy", arg = { phase = "a" } },
		{ id = "Robux/a", module = "Robux", arg = { phase = "a" } },
		{ id = "Robux/b", module = "Robux", arg = { phase = "b" } },
		{ id = "Robux/c", module = "Robux", arg = { phase = "c" } },
		{ id = "Spin/a", module = "Spin", arg = { phase = "a" } },
		{ fresh = true, id = "FirstSession/all", module = "FirstSession", arg = { phase = "all" } },
		{ id = "Saving/a", module = "Saving", arg = "a", phaseArg = true },
		{ id = "Saving/b", module = "Saving", arg = "b", phaseArg = true },
		{ id = "Saving/c", module = "Saving", arg = "c", phaseArg = true },
		{ id = "SkinCheck3/save", module = "SkinCheck3", arg = "save", phaseArg = true },
		{ id = "MovesM2Real/z4z6", module = "MovesM2Real", ids = { "z4_t4", "z6_t6" } },
		{ est = 35, id = "MovesM2Real/z2", module = "MovesM2Real", ids = { "z2_t2" } }, -- M4-50: split, the two together run past the MCP's 60 s
		{ est = 35, id = "MovesM2Real/z5", module = "MovesM2Real", ids = { "z5_t5" } },
		{ id = "MovesM2Real/z3", module = "MovesM2Real", ids = { "z3_t3" } },
		{ id = "FrogMoves/-", module = "FrogMoves" },
		{ est = 30, id = "Curves/a-good10", module = "Curves", arg = { phase = "a", speed = 10, secs = 15, modes = "good" } },
		{ id = "FightCamera/a", special = "fightcamera", arg = "a" },
		{ id = "FightCamera/b", special = "fightcamera", arg = "b" },
		{ id = "FightCamera/a2", special = "fightcamera", arg = "a2" }, -- M4-INT-4: two spots a call
		{ id = "FightCamera/b2", special = "fightcamera", arg = "b2" },
		-- M3 (scripter-integ, 2026-11-28): the W2/W3 batched gate. Saving/d needs TmpChecksData (checks/Saving.lua installs it):
		-- Saving rows here read TmpChecks.Saving, installed by Gate like the M2 phases.
		{ est = 20, id = "Saving/d", module = "Saving", arg = "d", phaseArg = true },
		-- M7-R0 (data-m7v6, 2026-11-30): save v6 on the DataStore check store (round trip, server hop, the leave flush, a v5 Roo owner)
		{ est = 20, id = "Saving/e", module = "Saving", arg = "e", phaseArg = true },
		{ est = 8, id = "Roam/a", module = "Roam", arg = { phase = "a" } },
		{ est = 8, id = "Roam/b", module = "Roam", arg = { phase = "b" } },
		{ est = 18, id = "Roam/c", module = "Roam", arg = { phase = "c" } },
		{ est = 25, id = "Pets/a", module = "Pets", arg = { phase = "a" } },
		{ est = 20, id = "Pets/b", module = "Pets", arg = { phase = "b" } },
		{ est = 20, id = "Pets/c", module = "Pets", arg = { phase = "c" } },
		{ est = 35, id = "Pets/d", module = "Pets", arg = { phase = "d" } }, -- M4-GATE-1: a fresh profile and Roblox's real pass answers
		{ est = 15, id = "Pets/e", module = "Pets", arg = { phase = "e" } }, -- M6-PET: Heart Hedgehog, Zen Panda, Vault Hamster at the readers
		{ est = 15, id = "Huss/a", module = "Huss", arg = { phase = "a" } },
		{ est = 20, fresh = true, id = "Huss/b", module = "Huss", arg = { phase = "b" } },
		{ est = 25, fresh = true, id = "Huss/c", module = "Huss", arg = { phase = "c" } },
		{ est = 25, fresh = true, id = "Huss/d", module = "Huss", arg = { phase = "d" } },
		{ est = 24, fresh = true, id = "Huss/e", module = "Huss", arg = { phase = "e" } },
		{ est = 30, fresh = true, id = "Huss/e2", module = "Huss", arg = { phase = "e2" } },
		-- M3-50 (scripter-perfgate, 2026-11-28): G12 (MovesM3, split as its header says) and G16 (Training)
		{ est = 25, id = "Training/a", module = "Training", arg = { phase = "a" } },
		{ est = 30, id = "Training/b", module = "Training", arg = { phase = "b" } },
		{ est = 30, id = "Training/c", module = "Training", arg = { phase = "c" } },
		{ est = 30, id = "MovesM3/z1-3", module = "MovesM3", globals = { M3_ONLY = { "z1_t1", "z2_t2", "z3_t3" } } },
		{ est = 30, id = "MovesM3/z4-6", module = "MovesM3", globals = { M3_ONLY = { "z4_t4", "z5_t5", "z6_t6" } } },
		{ est = 15, id = "MovesM3/global", module = "MovesM3", globals = { M3_ONLY = {}, M3_GLOBAL = true } },
		-- M4 integration (scripter-integ2, 2026-11-28): the events server, one call per phase (needs HFB_EventsProbe, Gate installs it)
		{ est = 5, id = "Events/a", module = "Events", arg = { phase = "a" } },
		{ est = 30, id = "Events/s", module = "Events", arg = { phase = "s" } },
		{ est = 22, id = "Events/s2", module = "Events", arg = { phase = "s2" } },
		{ est = 14, id = "Events/b", module = "Events", arg = { phase = "b" } },
		{ est = 18, id = "Events/c", module = "Events", arg = { phase = "c" } },
		{ est = 14, id = "Events/d", module = "Events", arg = { phase = "d" } },
		{ est = 7, id = "Events/e", module = "Events", arg = { phase = "e" } },
		-- the end-to-end player: phase all, then m4a and m4b, each in its own session, in this order (they build on the saved record)
		{ est = 45, id = "E2E/all", module = "E2E", arg = { phase = "all" } },
		{ fresh = true, est = 45, id = "E2E/m4a", module = "E2E", arg = { phase = "m4a" } },
		{ fresh = true, est = 35, id = "E2E/m4b", module = "E2E", arg = { phase = "m4b" } },
		-- M4-50 (scripter-m4gate): the sync test with the real sounds' wiring, one frame cap a call (it reads _G.HFB_SYNC_CAPS)
		{ est = 45, id = "SyncTest/60", module = "SyncTest", globals = { HFB_SYNC_CAPS = { 60 } } },
		{ est = 45, id = "SyncTest/30", module = "SyncTest", globals = { HFB_SYNC_CAPS = { 30 } } },
		{ est = 50, id = "SyncTest/15", module = "SyncTest", globals = { HFB_SYNC_CAPS = { 15 } } },
		-- M5 G0 (scripter-g0, 2026-11-28): Saving/c then the real v3 -> v4 step on a copy of the manager's v3 record (ProfileGuard backup)
		{ est = 30, id = "MigrateV3/savingC", module = "MigrateV3", arg = { savingC = true } },
		-- M5 G1 (scripter-g1, 2026-11-28): the fight-back (M5-F-1 server, M5-F-2 client probe), attacks ON
		{ est = 10, id = "FightBack/a", module = "FightBack", arg = { phase = "a", fightAttack = true } },
		{ est = 30, fresh = true, id = "FightBack/b", module = "FightBack", arg = { phase = "b", fightAttack = true } },
		{ est = 40, fresh = true, id = "FightBack/c", module = "FightBack", arg = { phase = "c", fightAttack = true } },
		{ est = 30, fresh = true, id = "FightBack/c2", module = "FightBack", arg = { phase = "c2", fightAttack = true } },
		{ est = 40, fresh = true, id = "FightBack/d", module = "FightBack", arg = { phase = "d", fightAttack = true } },
		{ est = 40, fresh = true, id = "FightBack/e", module = "FightBack", arg = { phase = "e", fightAttack = true } },
		-- W5-FIX-A: the fight clock (M5-GD-11) and the newcomer ramp; a is one 30 s fight plus the cooldown row
		{ est = 5, id = "FightClock/p", module = "FightClock", arg = { phase = "p" } },
		{ est = 40, fresh = true, id = "FightClock/a", module = "FightClock", arg = { phase = "a" } },
		{ est = 45, fresh = true, id = "FightClock/b", module = "FightClock", arg = { phase = "b" } },
		{ est = 20, fresh = true, id = "FightClock/c", module = "FightClock", arg = { phase = "c" } },
		{ est = 20, fresh = true, id = "FightClock/d", module = "FightClock", arg = { phase = "d" } },
		{ est = 15, fresh = true, id = "FightClock/n", module = "FightClock", arg = { phase = "n" } },
		{ est = 30, fresh = true, id = "FightBackClient/a", special = "fightbackclient" },
		{ est = 30, id = "Zones/e", module = "Zones", arg = { phase = "e" } },
		{ est = 30, id = "Events/r", module = "Events", arg = { phase = "r" } },
		{ est = 5, id = "Curves/m5", module = "Curves", arg = { phase = "m5", seeds = 30 } },
		{ est = 30, id = "FightBackFx/z1z2", module = "FightBackFx", globals = { FB_ONLY = { "z1_t1", "z2_t2" } } },
		{ est = 30, id = "FightBackFx/z3z4", module = "FightBackFx", globals = { FB_ONLY = { "z3_t3", "z4_t4" } } },
		{ est = 30, id = "FightBackFx/z5z6", module = "FightBackFx", globals = { FB_ONLY = { "z5_t5", "z6_t6" } } },
		{ est = 30, id = "FightBackFx/z1t0", module = "FightBackFx", globals = { FB_ONLY = { "z1_t0" } } }, -- M5 G2: the Bag Brute (B-2)
		{ est = 480, fresh = true, id = "Fairness/four", module = "Fairness", arg = { fightAttack = true, attacks = 5, conds = "redline:0:60:0,redline:0:15:0,redline:0:15:250,react:300:15:250" } },
		-- W1-FIX: RESOLVE_S 0.45 re-measured at 60 / 30 / 15 fps, each without and with SendLag 200/300, and the reacting player
		{ est = 840, fresh = true, id = "Fairness/w1", module = "Fairness", arg = { fightAttack = true, attacks = 5, conds = "redline:0:60:0,redline:0:30:0,redline:0:15:0,redline:0:60:250,redline:0:30:250,redline:0:15:250,react:300:15:250" } },
		{ est = 120, fresh = true, id = "E2EM5/all", module = "E2EM5", arg = { fightAttack = true } },
		-- M5 G2 (scripter-g2, 2026-11-29): wave 2 (M5-R-1 patch P1, M5-T-1 rows). Tutorial b -> c -> d share one tutorial run (one session)
		{ est = 12, id = "Rewards/a", module = "Rewards", arg = { phase = "a" } },
		{ est = 8, id = "Rewards/b", module = "Rewards", arg = { phase = "b" } },
		{ est = 15, id = "Rewards/c", module = "Rewards", arg = { phase = "c" } },
		{ est = 22, id = "Rewards/d", module = "Rewards", arg = { phase = "d" } },
		{ est = 4, id = "Rewards/e", module = "Rewards", arg = { phase = "e" } },
		{ est = 30, fresh = true, id = "Rewards/f", module = "Rewards", arg = { phase = "f" } }, -- M6 G1: the day-7 special (D7-1; needs StarterPlayerScripts.HFB_Day7Probe, Gate installs it)
		{ est = 15, id = "Tutorial/a", module = "Tutorial", arg = { phase = "a" } },
		{ est = 20, fresh = true, id = "Tutorial/b", module = "Tutorial", arg = { phase = "b" } },
		{ est = 30, id = "Tutorial/c", module = "Tutorial", arg = { phase = "c" } },
		{ est = 40, id = "Tutorial/d", module = "Tutorial", arg = { phase = "d" } },
		{ est = 25, fresh = true, id = "Tutorial/e", module = "Tutorial", arg = { phase = "e" } },
		{ est = 45, fresh = true, id = "Tutorial/f", module = "Tutorial", arg = { phase = "f" } },
		{ est = 45, fresh = true, id = "Tutorial/g", module = "Tutorial", arg = { phase = "g" } },
		{ est = 30, fresh = true, id = "Tutorial/h", module = "Tutorial", arg = { phase = "h" } },
		-- M5 G3 (scripter-g3, 2026-11-29): wave 3 (M5-AN-1)
		{ est = 30, fresh = true, id = "Tutorial/i", module = "Tutorial", arg = { phase = "i" } }, -- M5-G3-b: the counter lesson cannot be skipped
		{ est = 45, fresh = true, id = "Tutorial/j", module = "Tutorial", arg = { phase = "j" } }, -- W5-FIX-A: walkToBag off the pad, counterLost, no clock
		{ est = 6, id = "Analytics/a", module = "Analytics", arg = { phase = "a" } },
		{ est = 10, id = "Analytics/b", module = "Analytics", arg = { phase = "b" } },
		{ est = 10, id = "Analytics/c", module = "Analytics", arg = { phase = "c" } }, -- REL-AN: orphan guards and the five new events
		{ est = 3, id = "Analytics/d", module = "Analytics", arg = { phase = "d" } }, -- REL-AN: audit of what this session's run logged (run after a play check)
		{ est = 120, fresh = true, id = "E2EG3/all", module = "E2EG3", arg = {} }, -- G3 step 3: the loop after the tutorial with the fun layer + analytics
		{ est = 150, fresh = true, id = "E2EG5/all", module = "E2EG5", arg = {} }, -- M5 G5 step 3: heart, newcomer frog fight on the clock, tap-only time loss, hazards 1-3 carry, first rush, FightEnd results
		-- release fixes (scripter-relfix, 2026-11-30; verification/release-carry-fixes.md): REL-CARRY-1 rows R1-R7, REL-CARRY-2 rows D1-D9
		{ est = 35, fresh = true, id = "RelCarry/a", module = "RelCarry", arg = { phase = "a" } },
		{ est = 40, fresh = true, id = "RelCarry/b", module = "RelCarry", arg = { phase = "b" } },
		{ est = 35, fresh = true, id = "RelCarry/c", module = "RelCarry", arg = { phase = "c" } },
		{ est = 45, fresh = true, id = "RelCarry/v1", module = "RelCarry", arg = { phase = "v1" } }, -- REL-CARRY-7: the client draws the carry
		{ est = 45, fresh = true, id = "RelCarry/v2", module = "RelCarry", arg = { phase = "v2" } }, -- REL-CARRY-7: the client draws the carry
		{ est = 45, fresh = true, id = "RelCarry/v3", module = "RelCarry", arg = { phase = "v3" } }, -- REL-CARRY-7: the client draws the carry
		{ est = 45, fresh = true, id = "RelCarry/v4", module = "RelCarry", arg = { phase = "v4" } }, -- REL-CARRY-7: the client draws the carry
		-- REL-CARRY-10 / 11 (DROP = the hazard drop) and REL-HAZ-1 (standing in a hazard), scripter-dropstay 2026-11-30
		{ est = 45, fresh = true, id = "RelCarry/d1", module = "RelCarry", arg = { phase = "d1" } },
		{ est = 45, fresh = true, id = "RelCarry/d2", module = "RelCarry", arg = { phase = "d2" } },
		{ est = 50, fresh = true, id = "RelCarry/s1", module = "RelCarry", arg = { phase = "s1" } },
		{ est = 50, fresh = true, id = "RelCarry/s2", module = "RelCarry", arg = { phase = "s2" } },
		{ est = 50, fresh = true, id = "RelCarry/s3", module = "RelCarry", arg = { phase = "s3" } },
		{ est = 40, fresh = true, id = "RelCarry/s4", module = "RelCarry", arg = { phase = "s4" } },
		{ est = 50, fresh = true, id = "RelCarry/s5", module = "RelCarry", arg = { phase = "s5" } },
		{ est = 50, fresh = true, id = "RelCarry/s6", module = "RelCarry", arg = { phase = "s6" } },
		-- REL-BOSS-1 (scripter-boss-lock, 2026-12-01; verification/release-boss-lock.md): one fighter, one capture, the tutorial's own target
		{ est = 45, fresh = true, id = "BossLock/a", module = "BossLock", arg = { phase = "a" } },
		{ est = 30, fresh = true, id = "BossLock/t", module = "BossLock", arg = { phase = "t" } },
		-- integration gate 2026-12-02 (scripter-gate): PACE-3's welcome covers any first zone 1 boss (Systems/Base.tryPlace)
		{ est = 10, id = "WelcomeCash/a", module = "WelcomeCash", arg = { phase = "a" } },
		-- the 2026-12-01 evening fixes (REL-MODEL-1, REL-UPG-3, NET-RATE-1); each was run in its own session by its owner
		{ est = 50, fresh = true, id = "RelModel/a", module = "RelModel", arg = { phase = "a" } }, -- the client probe: Workspace.RelModelProbe = "install" + checks/RelModelEdit.lua first
		{ est = 40, fresh = true, id = "UpgradesStale/a", module = "UpgradesStale", arg = { phase = "a" } }, -- checks/UpgradesStale.lua in edit mode first (TmpChecksUpgStale)
		{ est = 40, fresh = true, id = "PermRate/a", module = "PermRate", arg = { phase = "a" } }, -- checks/PermRate.lua in edit mode first (TmpChecksPermRate)
	},
	-- after "arm" (HFB_ForceSkin = "stub" set in EDIT mode before play starts): skin check part 2 and part 3's load half
	STUB = {
		{ id = "CoreLoop/a stub", module = "CoreLoop", arg = { phase = "a", skin = "stub" } },
		{ id = "CoreLoop/b stub", module = "CoreLoop", arg = { phase = "b", skin = "stub" } },
		{ id = "SkinCheck3/load", module = "SkinCheck3", arg = "load", phaseArg = true },
	},
	-- edit mode (Gate "prepare"), each through DevSync.run or TmpChecks
	EDIT = {
		{ id = "edit:CheckSync", file = "CheckSync.lua" },
		{ id = "edit:CheckSkin", file = "CheckSkin.lua", noArm = true },
		{ id = "edit:Refusals/live", tmp = "Refusals", arg = { phase = "live" } },
		{ id = "edit:BoughtScan", file = "checks/BoughtScan.lua" },
		{ id = "edit:HudViews", file = "checks/HudViews.lua" },
		{ id = "edit:PerfectFloat", file = "checks/PerfectFloat.lua" },
		{ id = "edit:ScreensA", file = "checks/ScreensA.lua" },
		{ id = "edit:ScreensB", file = "checks/ScreensB.lua" },
		{ id = "edit:ScreensC", file = "checks/ScreensC.lua" },
		-- M3-50: the M3 edit-mode checks (Gate mode 'edit' with HFB_GateOnly = "<id>,<id>" runs a few at a time)
		{ id = "edit:BuildHub", file = "BuildHub.lua" },
		-- M6-G2: BuildHub alone removes the plots' entrance planters (they live in Hub.Fill.Planters and BuildPlots makes them): WorldHub then failed 2 rows.
		-- The builder's order (m6-b-hub.md): BuildHub, BuildPlots, then SetStreamingModes (Plots Atomic again: BuildBags checks it), then BuildBags (the Looks)
		{ id = "edit:BuildPlots", file = "BuildPlots.lua" },
		{ id = "edit:SetStreamingModes", file = "SetStreamingModes.lua" },
		{ id = "edit:BuildBags", file = "BuildBags.lua" },
		{ id = "edit:World", file = "checks/World.lua" },
		{ id = "edit:Plots8", file = "checks/Plots8.lua" },
		{ id = "edit:HazardWay", file = "checks/HazardWay.lua" },
		{ id = "edit:StandIns", file = "checks/StandIns.lua" },
		{ id = "edit:Feel", file = "checks/Feel.lua" },
		{ id = "edit:BossFx", file = "checks/BossFx.lua" },
		{ id = "edit:ZoneLighting", file = "checks/ZoneLighting.lua" },
		{ id = "edit:UiKit", file = "checks/UiKit.lua" },
		{ id = "edit:UiLook", file = "checks/UiLook.lua" },
		{ id = "edit:ScreensUp", file = "checks/ScreensUp.lua" },
		{ id = "edit:ScreensPets", file = "checks/ScreensPets.lua" },
		-- M4-50: the M4 edit-mode checks
		{ id = "edit:AudioM4", file = "checks/AudioM4.lua" },
		{ id = "edit:ScreensEvent", file = "checks/ScreensEvent.lua" },
		{ id = "edit:Assets", file = "checks/Assets.lua" },
		-- M5 G1: the wave-1 edit-mode checks
		{ id = "edit:ContractM5", file = "checks/ContractM5.lua" },
		{ id = "edit:FightBackFx", file = "checks/FightBackFx.lua" },
		{ id = "edit:ScreensFight", file = "checks/ScreensFight.lua" },
		{ id = "edit:UiFun", file = "checks/UiFun.lua" },
		{ id = "edit:AudioM5", file = "checks/AudioM5.lua" },
		{ id = "edit:TextFit", file = "checks/TextFit.lua" },
		-- M5 G2: the wave-2 edit-mode checks
		{ id = "edit:ScreensRewards", file = "checks/ScreensRewards.lua" },
		{ id = "edit:ScreensZoneCard", file = "checks/ScreensZoneCard.lua" },
		{ id = "edit:ScreensTutorial", file = "checks/ScreensTutorial.lua" },
		{ id = "edit:BagBoss", file = "checks/BagBoss.lua" },
		-- M5 G5 (scripter-g5, 2026-11-29): W5-FIX-B's new check and the hub fill check (WF-1)
		{ id = "edit:ScreensW5", file = "checks/ScreensW5.lua" },
		{ id = "edit:WorldHub", file = "checks/WorldHub.lua" },
	},
	ROWS = {
		{ id = "S1", text = "System 1: untimed, Good, Perfect, Miss values; windows; rate (P3)", needs = { "Punch2/a", "Punch2/b" } },
		{ id = "S2", text = "System 2: buy Strength and Speed, costs, bag tiers, Auto Punch and Perfect Auto Punch rules", needs = { "Bag/a", "Bag/b" } },
		{ id = "S3", text = "System 3: Power only rises, never spent", needs = { "Bag/a" } },
		{ id = "S4", text = "System 4: fight ratio, band, health, hearts, B22, win writes zones beaten, loss rules", needs = { "Punch2/c", "Zones/c", "Roam/c" } },
		{ id = "S5", text = "System 5: 6 zones, rolls (F1 mix), roaming bosses, per-player beaten (pads retired at M3 W3)", needs = { "Zones/a", "Zones/c", "Roam/a", "Roam/b", "Roam/c" } },
		{ id = "S6", text = "System 6: six hazards, carry speed, drop, grab, Fast Carry", needs = { "Hazards/a", "Hazards/b", "Hazards/c" } },
		{ id = "S7", text = "System 7: spots, place, pick up, duplicates, sell, swap, crate", needs = { "Base/a" } },
		{ id = "S8", text = "System 8: income from stamps, 2-hour cap, collect", needs = { "Base/b" } },
		{ id = "S9", text = "System 9: boss upgrades to 20", needs = { "Upgrades/a" } },
		{ id = "S11", text = "System 11: offline earnings at 30 s, 10 min, 3 h", needs = { "Offline/a", "Offline/b" } },
		{ id = "S12", text = "System 12: rebirth reset and kept lists", needs = { "Rebirth/a", "Rebirth/b" } },
		{ id = "S13", text = "System 13: shop, receipts, spin", needs = { "Robux/a", "Robux/b", "Robux/c", "Spin/a" } },
		{ id = "S14", text = "System 14: saving set", needs = { "Saving/a", "Saving/b", "Saving/c" } },
		{ id = "S15", text = "Saving: save, leave, rejoin; locked profile refused; shutdown saves; migration; content by id (Play-stop save too)", needs = { "Saving/a", "Saving/b", "Saving/c", "edit:PlayStop" } },
		{ id = "S17", text = "Robux: purchase ids once, cash pack, spin 100,000 rolls, odds list, zone picker, restricted, no prompt in fight/carry, Perfect Auto Punch", needs = { "Robux/a", "Robux/b", "Robux/c", "Spin/a" },
			unverified = "a real purchase dialog and the web buyer in a published game" },
		{ id = "S19", text = "Rebirth: reset and kept lists exact, buyer's bosses back lowest first, bought-cash rule, zones beaten survive", needs = { "Rebirth/a", "Rebirth/b" } },
		{ id = "S20", text = "Bought mark: only Spin and Starter Pack set it; no remote writes it or boughtCash", needs = { "Rebirth/c", "edit:BoughtScan", "Robux/a" } },
		{ id = "S21", text = "First session: funnel names once, 19 onboarding steps once, enrolled only", needs = { "FirstSession/all" } },
		{ id = "S22", text = "Six bosses: groups and pivots named exactly; one set of offsets per body type; triangle counts", needs = { "MovesM2Real/z4z6", "MovesM2Real/z2", "MovesM2Real/z5", "MovesM2Real/z3", "FrogMoves/-" } },
		{ id = "S23", text = "Skin check, all three parts (3: a save under brickbrawl loads under stub); stub CoreLoop re-run", needs = { "edit:CheckSkin", "scan:check_skin", "SkinCheck3/save", "SkinCheck3/load", "CoreLoop/a stub", "CoreLoop/b stub" } },
		{ id = "S24", text = "P1 label scan; P7 stud distance; P3 and P4 checks", needs = { "scan:check_labels", "FightCamera/a", "FightCamera/b", "edit:PerfectFloat" },
			blocking = "P7 stud distance has no scripted check (it is on-screen row O6)" },
		{ id = "S25", text = "Exploit review of the contract and of the code: no must-fix", needs = { "doc:S25" } },
		{ id = "S26", text = "Measured curves against the brief's tables (game-designer, m2-26-curves.md)", needs = { "Curves/a-good10", "doc:S26" } },
		{ id = "S27", text = "The M1 CheckAll still passes", needs = { "edit:CheckSync", "edit:CheckSkin", "edit:Refusals/live", "CoreLoop/a", "CoreLoop/b", "Refusals/a", "Refusals/b", "BurstValues/a", "BurstValues/b", "NoDelay/a", "edit:HudViews", "CoreLoop/a stub", "CoreLoop/b stub", "scan:check_guard" } },
	},

	-- M3-50: the M3 gate rows G1..G22 (team/requirements/m3-gate.md). Same needs syntax as ROWS; "client:<Name>" = a probe run by hand
	-- (RoamClient, PetsClient, Perf136), "doc:<G>" = read by hand. Gate mode 'summary3' prints the table.
	ROWS3 = {
		{ id = "G1", text = "Release huss: tap, hold, zones, rate caps, auto; exploit review no must-fix", needs = { "Huss/a", "Huss/b", "Huss/c", "Huss/d", "Huss/e", "Huss/e2", "NoDelay/a", "doc:G1" } },
		{ id = "G2", text = "M1 CheckAll and the M2 gate rows still pass (steal/shield rows removed by F8)", needs = { "edit:CheckSync", "edit:CheckSkin", "edit:Refusals/live", "edit:BoughtScan", "edit:HudViews", "edit:PerfectFloat",
			"CoreLoop/a", "CoreLoop/b", "Refusals/a", "Refusals/b", "BurstValues/a", "BurstValues/b", "NoDelay/a", "Punch2/a", "Punch2/b", "Punch2/c", "Bag/a", "Bag/b", "Zones/a", "Zones/c", "WalkSpeed/a",
			"Base/a", "Base/b", "Upgrades/a", "Offline/a", "Offline/b", "Rebirth/a", "Rebirth/b", "Rebirth/c", "Robux/a", "Robux/b", "Robux/c", "Spin/a", "FirstSession/all", "Saving/a", "Saving/b", "Saving/c", "FrogMoves/-", "Curves/a-good10", "FightCamera/a", "FightCamera/b", "FightCamera/a2", "FightCamera/b2", "scan:check_guard", "scan:check_streaming" } },
		{ id = "G3", text = "Hub counts: 4 walls at 24+, gate opening, header, track, start line (BuildHub re-run)", needs = { "edit:BuildHub" }, unverified = "no jump over any wall: m3-12-hub.md (a play test, not re-run)" },
		{ id = "G4", text = "8 plots in the U: fence, bag, 17 spots and pads, crate, signs, spawn faces its bag, no lock pad", needs = { "edit:Plots8" } },
		{ id = "G5", text = "6 gates, 6 walled regions = Config.Zones, lane, mountains, ground colours, no spawn square, stud water, Clouds sky", needs = { "edit:World" } },
		{ id = "G6", text = "props by name on the shoulder band, landmarks at least 40 tall (amended: 6 props + 1 landmark a zone)", needs = { "edit:World" } },
		{ id = "G7", text = "6 hazards with tracks; hit checks; a way through at every moment; position shown 0.6 s ahead", needs = { "Hazards/a", "Hazards/b", "Hazards/c", "edit:HazardWay" } },
		{ id = "G8", text = "Models: six bosses with groups, 36 ids resolve (30 stand-ins), pets, bags, glove", needs = { "edit:StandIns", "edit:CheckSkin", "MovesM2Real/z4z6", "MovesM2Real/z2", "MovesM2Real/z5", "MovesM2Real/z3", "FrogMoves/-", "edit:World" } },
		{ id = "G9", text = "Stud look on built parts and every UI surface; token colours; text >= 14 px; targets >= 44 px; check_labels; ZFIGHT 0", needs = { "edit:World", "edit:UiLook", "edit:UiKit", "edit:HudViews", "edit:ScreensA", "edit:ScreensB", "edit:ScreensC", "edit:ScreensUp", "edit:ScreensPets", "scan:check_labels" } },
		{ id = "G10", text = "Every asset id in the skin table loads, belongs to the group, is in assets.md", needs = { "doc:G10" }, blocking = "no scripted check exists (the planned Assets check was never written; M3-45 inventory not run); the uploads are the main session's" },
		{ id = "G11", text = "Run times gate to gate and base to zone 1; corridors leave a carrier no way round a hazard", needs = { "edit:Plots8", "Hazards/c" }, unverified = "HubMeasure run times: measured at M3-43 (m3-43-hub-measure.md), a 3-call play script not re-run here" },
		{ id = "G12", text = "Six bosses play every move; no fight move on a placed or carried boss; the next hold can start during every move", needs = { "MovesM3/z1-3", "MovesM3/z4-6", "MovesM3/global" } },
		{ id = "G13", text = "Rarity mix within 2% over 10,000 rolls a zone; every zone can roll lower and higher", needs = { "Zones/a", "Roam/a" } },
		{ id = "G14", text = "Roaming: inside region, coverage, fight by key/tap/gamepad, refused out of range, client within 1 stud", needs = { "Roam/a", "Roam/b", "Roam/c", "client:RoamClient" } },
		{ id = "G15", text = "Auras and attack effects: tiers, particle limits, off past the distance", needs = { "edit:BossFx", "edit:Feel" } },
		{ id = "G16", text = "Cash upgrades: cost once, refused without cash and at cap, saves, effects measured", needs = { "Training/a", "Training/b", "Training/c" } },
		{ id = "G17", text = "Pets: grant once, equip limits, benefits, saved; follow; id 0 makes no Marketplace call", needs = { "Pets/a", "Pets/b", "Pets/c", "client:PetsClient" } },
		{ id = "G18", text = "No stealing: nothing for steal, shield or lock remains; old saves load; retired receipts answered", needs = { "scan:check_nosteal", "Saving/c", "Robux/b" } },
		{ id = "G19", text = "Skin check, all three parts", needs = { "edit:CheckSkin", "scan:check_skin", "SkinCheck3/save", "SkinCheck3/load", "CoreLoop/a stub", "CoreLoop/b stub" } },
		{ id = "G20", text = "Performance first measurement with 136 placed (the budgets, after the M3-50 fixes)", needs = { "client:Perf136" } },
		{ id = "G21", text = "Section 13 items settled and written down; the 30 designs and three body types listed BLOCKED", needs = { "doc:G21" }, blocking = "a paper row (the files named in m3-gate.md) the orchestrator reads" },
		{ id = "G22", text = "Stud look matches the manager's grey part (screenshot pair) and StudDistance at 5, 40, 100 studs", needs = { "edit:UiKit" }, blocking = "no StudDistance script exists; the screenshot pair is on-screen row OS7 (main session, computer lock)" },
	},

	-- M4-50: the M4 gate rows (build-plan "M4: Feel and sound", exit checks; m4-integration.md). Same needs syntax as ROWS3; the M3 rows G1..G22
	-- run again beside them (summary3). Mode 'summary4' prints this table.
	ROWS4 = {
		{ id = "F1", text = "The feedback list (main action, success, failure, can't-yet, earning, purchase, level-up, rare boss, rebirth, UI open/close/press): each row's Feel event and sound decision fire", needs = { "edit:Feel", "edit:AudioM4" },
			unverified = "what is seen and heard: on-screen and listening lists (HFB_FeelShow, HFB_AudioShow)" },
		{ id = "F2", text = "Sound wiring by counts: every key plays once per event, voice caps, mix groups at their volumes, ducking, settings, fall-backs, the new triggers (carry step and landing, deflate, crate, spin ticks, pet chirp)", needs = { "edit:AudioM4" },
			blocking = "all 83 M4 sound ids are 0 (not uploaded): nothing is audible and no id loads; the dry-mode counts are the scripted half" },
		{ id = "F3", text = "Huss sync with the sound wiring at 60, 30 and 15 fps: one F per landed burst, beats in order and never early, F within 2 ms of t0", needs = { "SyncTest/60", "SyncTest/30", "SyncTest/15" } },
		{ id = "F4", text = "Particle counts inside the phone limits; no soft texture, PointLight or screen flash; auras and the Titan keep their budget", needs = { "edit:BossFx", "edit:Feel" } },
		{ id = "F5", text = "Avatar animations play on every client (second client) and on the owner's screen", needs = { "E2E/all" }, blocking = "a second client cannot be run through the Studio MCP; the owner's clips run in E2E, the on-screen list looks at them" },
		{ id = "F6", text = "Every uploaded sound file's length, lead silence, peak and loudness against the mix table", needs = {}, blocking = "nothing uploaded (ids 0); tools/audio measures the files in assets-src/audio/m4/final/ before the upload" },
		{ id = "F7", text = "Events server: Titan and Rare Rush schedule, spawn, fight, carry, place, saved, clean ends, refusals", needs = { "Events/a", "Events/s", "Events/s2", "Events/b", "Events/c", "Events/d", "Events/e" } },
		{ id = "F8", text = "Event banner UI: late join, big plate, notices, fight overlap, reduced motion, stud audit, overlap with the Huss button; and on the real client end to end", needs = { "edit:ScreensEvent", "E2E/m4a", "E2E/m4b" },
			unverified = "the banner's look and the gamepad focus: on-screen list (HFB_EventStart)" },
		{ id = "F9", text = "Pets follow for a new player: a fresh profile and Roblox's real pass answers show the owned pets within 6 s, the join's state is sent again, and after buying one", needs = { "Pets/a", "Pets/b", "Pets/c", "Pets/d", "client:PetsClient" },
			unverified = "the pets drawn on screen on a fresh profile (HFB_PetForce shows them without owning)" },
		{ id = "F10", text = "End to end by the real client: join, huss, upgrade, fight, carry, place, income, pet, Titan, Rare Rush, every screen, leave and rejoin", needs = { "E2E/all", "E2E/m4a", "E2E/m4b" } },
		{ id = "F11", text = "Performance after M4: 136 placed, phone profile, within the budgets", needs = { "client:Perf136" }, blocking = "Perf136 is a 7-minute timeline; last measured at M4 integration (m4-integration.md section 6: all budgets met); no performance-relevant file changed since" },
		{ id = "F12", text = "Asset ids: all load, belong to the group, are in assets.md", needs = { "edit:Assets", "scan:check_assets" } },
		{ id = "F13", text = "Skin separation, streaming, labels, no-stealing and guard scans", needs = { "scan:check_guard", "scan:check_skin", "scan:check_labels", "scan:check_streaming", "scan:check_nosteal" } },
		{ id = "F14", text = "The M3 gate rows G1..G22 still pass (summary3)", needs = { "doc:F14" } },
	},

	-- M5 G5 (scripter-g5, 2026-11-29): the M5 gate rows H1..H32 (team/requirements/m5-gate.md). Same needs syntax; "play:<Name>" = a play run
	-- driven by hand (TutorialLive, HubMeasure, EGProbe), "client:<Name>" = a client probe, "doc:<H>" = read by hand. Mode 'summary5'.
	ROWS5 = {
		{ id = "H1", text = "Fight-back server: first slot an attack, GAP per band, counter window on the release stamp, late = hit, RESOLVE_S, hit cancels the hold, stall attack, x1.5 x brawler, rebirth wind-up, MODE dodge, no Auto in a fight; + the 30 s clock, SF1 lag rule, newcomer ramp (W5-FIX-A)",
			needs = { "FightBack/a", "FightBack/b", "FightBack/c", "FightBack/c2", "FightBack/d", "FightBack/e", "FightClock/p", "FightClock/a", "FightClock/b", "FightClock/c", "FightClock/d", "FightClock/n", "Fairness/w1" } },
		{ id = "H2", text = "Fight-back client: telegraph on windupAt at 60/30/15 fps, ring, strike line, COUNTER!, hit flash, clock plate, FightCamera at four sizes", needs = { "FightBackClient/a", "SyncTest/60", "SyncTest/30", "SyncTest/15", "edit:ScreensFight", "FightCamera/a", "FightCamera/b", "FightCamera/a2", "FightCamera/b2" },
			unverified = "how it reads on a phone: on-screen V1" },
		{ id = "H3", text = "Moves: windup and staggered on every body type and the seven signatures, '!' block, red ring, nothing over the Huss button", needs = { "MovesM3/z1-3", "MovesM3/z4-6", "MovesM3/global", "FightBackFx/z1z2", "FightBackFx/z3z4", "FightBackFx/z5z6", "FightBackFx/z1t0", "edit:FightBackFx", "edit:BossFx" } },
		{ id = "H4", text = "Zones: six rooms 200 x 92 = Config.Zones, gates, end wall 1436, no sign boards, no chevrons, hazards in throats, landmarks in bays, ZFIGHT 0, Regions Nonatomic", needs = { "edit:World" } },
		{ id = "H5", text = "Roam: live per zone, capture leaves for all, respawn 6 s / 20 studs, anchors per winner back in 10 s, Rare Rush 4, Titan far half, rarity mix, z1_t0 never rolled, first rush at 5 min", needs = { "Roam/a", "Roam/b", "Roam/c", "Zones/a", "Zones/e", "Events/a", "Events/s", "Events/s2", "Events/r", "E2EM5/all" } },
		{ id = "H6", text = "Walk times hub -> zone 1/3/6 and across a zone within 10% of m5-design 2.2; a way through every hazard", needs = { "play:HubMeasure", "edit:HazardWay", "edit:Plots8" } },
		{ id = "H7", text = "Bag boss z1_t0: ids, skin, save, counts 37/36, Power 10, $0.50/s, first upgrade $15, groups and pivots, Starter chip, never rolled", needs = { "edit:BagBoss", "edit:StandIns", "edit:CheckSkin", "FightBackFx/z1t0" } },
		{ id = "H8", text = "Voxel arrow: no cone, beacon kept, every tutorial world step and the event arrow on their targets", needs = { "FirstSession/all", "play:TutorialLive/walk", "edit:ScreensTutorial", "play:EGProbe" } },
		{ id = "H9", text = "Daily: one claim a UTC day, missed day pauses, quote = grant, one save write, day 7 boss, timed boosts", needs = { "Rewards/a", "Rewards/d" } },
		{ id = "H10", text = "Group: IsInGroupAsync only at a claim, once per account, 1 per 10 s, failure = try again", needs = { "Rewards/b" }, unverified = "a real group join (published, two-device list)" },
		{ id = "H11", text = "Invite: invitee gift once, no self-referral, inviter credit on FirstBossPlaced, caps, inbox, referralDone", needs = { "Rewards/c" }, unverified = "a real invite from a phone, the credit in another server (published)" },
		{ id = "H12", text = "Rewards screen: strip, claim, group and invite cards in every state, auto-open once a day after the guard, Rewards tile", needs = { "edit:ScreensRewards", "Rewards/e" } },
		{ id = "H13", text = "Alerts '!': the rule table, Upgrades clears on open and re-arms, no Starter Pack Shop badge, Settings never, none in the tutorial", needs = { "edit:ScreensW5", "edit:TextFit", "edit:HudViews" } },
		{ id = "H14", text = "Zone entry (M6-ZS): inward only, 20 s debounce, a small top strip every entry (shorter on repeats), the odds panel bottom right on the first visit only (zonesSeen saved), no button or dim, queued before the event banner; dropped during the tutorial with the odds owed to the next entry", needs = { "edit:ScreensZoneCard", "Zones/e", "play:TutorialLive/walk" } },
		{ id = "H15", text = "Tutorial server: 14 steps in and out of order, skip forfeits, rejoin resumes, Auto Punch off, holds, reward once, old saves never; T12 needs the Upgrades screen (SF3); walkToBag, counterLost, no clock", needs = { "Tutorial/a", "Tutorial/b", "Tutorial/c", "Tutorial/d", "Tutorial/e", "Tutorial/f", "Tutorial/g", "Tutorial/h", "Tutorial/i", "Tutorial/j" } },
		{ id = "H16", text = "Tutorial client: darken + hole at four sizes, the hole follows a 3D target, one line, input never blocked, Skip; REAL play session: every step drawn and nothing else open", needs = { "edit:ScreensTutorial", "play:TutorialLive/walk", "play:TutorialLive/skip" } },
		{ id = "H17", text = "End to end M5: a fresh profile runs T1-T14, a counter, a capture, a placement, the daily claim, no error; the manager's profile untouched", needs = { "E2EM5/all", "E2EG3/all", "play:TutorialLive/walk", "E2EG5/all" } },
		{ id = "H18", text = "Analytics: every name of m5-design s9 from one place, Studio prints only, rate under the limit; FightEnd result time", needs = { "Analytics/a", "Analytics/b", "scan:check_analytics" }, unverified = "the funnels on the Creator Dashboard (published)" },
		{ id = "H19", text = "Fun UI: A-2 motion, count-up, celebrations, Reduced motion, no text on studs (P4 incl. titles), TextFit 0 cut, 14 px, 44 px, Huss 96 px", needs = { "edit:UiFun", "edit:TextFit", "edit:UiLook", "edit:UiKit", "edit:ScreensW5" } },
		{ id = "H20", text = "Upgrades in one place: nine tracks in groups; the bag panel holds the bag, Auto Punch and UPGRADES", needs = { "edit:ScreensUp", "edit:ScreensA" } },
		{ id = "H21", text = "Pets: unfollow all keeps zero through a rejoin, portraits, Pets HUD icon, benefits stay on", needs = { "Pets/a", "Pets/b", "Pets/c", "Pets/d", "edit:ScreensPets", "edit:ScreensW5" } },
		{ id = "H22", text = "Tags steady and auras on the moving roamer over 20 s", needs = { "edit:BossFx" }, unverified = "the 20 s look of tags and auras on 4 roamers: on-screen V2, V3" },
		{ id = "H23", text = "World fill: recipes and counts per zone and in the hub, none in a roam area or hazard way, landmarks, skyline, budget lines", needs = { "edit:World", "edit:WorldHub" } },
		{ id = "H24", text = "Hazards 2-6 detail built and coloured from the skin; carry through hazards", needs = { "Hazards/a", "Hazards/b", "Hazards/c", "edit:HazardWay" } },
		{ id = "H25", text = "Sound: every key with an id loads, mix group, voice limits, music 0", needs = { "edit:AudioM4", "edit:AudioM5" }, unverified = "what it sounds like: the manager's listen (V15)" },
		{ id = "H26", text = "Assets: every non-zero id loads, belongs to the group, is in assets.md", needs = { "edit:Assets", "scan:check_assets" } },
		{ id = "H27", text = "Performance final: the M5 budget table (triangles, draw calls, shadow calls, loaded parts at hub and gate, script time, bytes)", needs = { "client:PerfG5" } },
		{ id = "H28", text = "M1-M4 rows still pass (summary, summary3, summary4)", needs = { "doc:H28" } },
		{ id = "H29", text = "Skin check, all three parts, final", needs = { "edit:CheckSkin", "scan:check_skin", "SkinCheck3/save", "SkinCheck3/load", "CoreLoop/a stub", "CoreLoop/b stub" } },
		{ id = "H30", text = "Policy pass: odds shown and 100%, restricted players, no countdown / struck price / urgent words, group and invite texts, rebirth confirm", needs = { "Policy/a", "scan:policy_strings" } },
		{ id = "H31", text = "Quality: the exploit review, /audit, the Look review and the friction walk-through have no must-fix open", needs = { "doc:H31" } },
		{ id = "H32", text = "Style guide section 13 settled (verification/m5-perf2.md, PERF-2)", needs = { "doc:H32" } },
	},
}
