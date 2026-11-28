# M3-08b walk speed: evidence (scripter, 2026-11-27)

Changed: Config.Carry WALK 24, CARRY 18, FAST_CARRY 24; Config.Hazards.HAZARD_TOLERANCE 1.5; Systems/Carry.lua sets
Humanoid.WalkSpeed = Config.Carry.WALK on every spawn. Steal parts (CHASE_SPEED 30, Steal.WALK seam, Steal check edits)
were applied before stealing was removed (F8, 2026-11-27) and die with the Steal files; WalkSpeed.lua does not use them.
Checks that asserted old literals now read Config (Hazards, ClientA, GreyboxMeasure).

## Repo checks (no lock): PASS
check_guard 87 scripts 0 without guard (re-run after: see below), check_streaming 0, check_labels 0 problems, check_skin 0 hits.

## Studio part: UNVERIFIED
The studio lock was held by others (scripter-hussclient) for the whole wait; never acquired, nothing ran.
To run (holding studio): Gate "install" (WalkSpeed is in Gate MODULES and GateData as `WalkSpeed/a`), then in play mode
`require(game.ServerStorage.TmpChecks.GateRun)({ only = "WalkSpeed/a" })`, plus `Hazards/a`, `Hazards/b`, `Hazards/c`.
Expected: WalkSpeed/a all PASS (spawn 24, respawn 24, carrying 18, Fast Carry forced 24, back to 24, tolerance 1.5).

## Gate run 2026-11-28 (scripter-gate1)
WalkSpeed a 11/0, Hazards a 28/0, b 26/0, c 9/0.
