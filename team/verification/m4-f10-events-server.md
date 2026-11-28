# M4-F10-1 Events server: verification (scripter-events, opus, 2026-11-28)

Spec: `requirements/m3-feedback-design.md` section 6 (D 6.1 Titan, 6.2 Rare Rush; 6.3 is M5). Contract:
`requirements/m3-feedback-contract.md` sections 0, 1, 6. TEAM CALLs M4-F10-1-1 to -5 in `decisions.md`.

## What was built
- `src/ServerScriptService/Systems/Events.lua` (stub filled): the schedule on the server clock (`Zones.now`), the Titan
  (soon, spawn through `Roam.spawnTitan`, leaving, close at `endsAt`, gone), the per-Titan win list by UserId, Rare Rush
  through `Roam.setRush`, `Events.State` / `Events.Announce`, the late-joiner State (on join and again after the
  character), a sink on both s2c remotes (client sends counted and dropped), hooks EventStart / EventStop / EventTimes,
  the M5 seams `Events.announceGlobal(payload)` (no-op, counts) and a Titan Hour rule function (normal rule while
  `GLOBAL.TITAN_HOUR.WINDOWS_UTC` is empty). API: `titan()`, `rush()`, `state()`, `timing()`, `raw()`, `stats`, `start()`.
- `Config/Events.lua`: D's values kept; added `TITAN.MORE_BATCH_S = 8` (TEAM CALL -3).
- Named minimal edits elsewhere (each commented `M4-F10-1`):
  - `Systems/Roam.lua`: `spawnTitan` gives each Titan a unique roll id (TEAM CALL -4; fixes a refused second Titan).
  - `Systems/Fight.lua` `canStartRoamer`: a Titan past `endsAt` refuses `closed` (TEAM CALL -2).
  - `Systems/Carry.lua`: `variant` on the carry (validated), passed from the fight win, sent in `Carry.State`.
  - `Systems/Base.lua`: `variant` saved on placing (fight and crate origins), kept on pick-up and crate take, in
    `Base.State` spots and `Base.Crate` items, in the sale value; GrantBoss `variant=titan`.
  - `Systems/Income.lua`: `variantMult`, `perSecond(creatureId, level, variant?)`, `rate` and `onPad` copies carry it
    (Offline and Shop read through these, so they pay x5 too).
  - `Shared/TestHooks.lua` + `team/test-hooks.md`: EventStart, EventStop, EventTimes; GrantBoss doc.
- Checks: `studio/checks/Events.lua` (phases a, s, s2, b, c, d, e) and the client probe
  `studio/checks/EventsClient.client.lua`.

## Roam a's two open rows
Already settled by the M3 gate fix (`verification/m3-w3-gate.md`, "Gate fixes"): rush own weight 55 is D 6.2's own
arithmetic (the check was wrong), and `ROAM.MIN_LIVE = 4` holds the live count. Nothing more for F10-1.

## Results (Studio MCP, lock `scripter-events`, 2026-11-28 07:19 to 07:40; released)
Exact runs: edit mode `require(game.ServerStorage.DevSync:Clone())()` (full sync), then `checks/CheckLib.lua` and
`checks/Events.lua` installed as `ServerStorage.TmpChecks.{CheckLib, Events}` (`"return function(...)\n" .. src ..
"\nend\n"`), `checks/EventsClient.client.lua` installed as `StarterPlayerScripts.HFB_EventsProbe`. Then one
`run_script_in_play_mode` (start_play) each: `require(game.ServerStorage.TmpChecks.Events)({ phase = X })`.
After the run: probe and `TmpChecks.Events` removed (`TmpChecks.CheckLib` left, now the current copy), play stopped, no
attribute of mine left.

| Phase | Pass / fail | Duration | Notes |
|---|---|---|---|
| a | 14 / 1 | 3 s | values, 10,000 tier picks 59.71 / 30.34 / 9.95 %, income 18,000/s for a z3_t6 Titan (x5), sale 360,000, rush rows (zone 3 own 55) |
| s | 5 / 1 | 28 s | 240x timers: 3 spawns, gaps 10.63, 4.13 s; NOTE mean 7.38 s = **29.5 min** at 1x (D: about 29); one at a time; titanSoon before each; zone 1 when nobody has beaten a zone |
| s2 | 9 / 1 | 20 s | sure spawn gaps 5.43, 5.40 (sure 5 + soon 0.25 + under a roll); rush: none with no beaten zone, then 4 starts in zone 4 only, start to start 2.60 / 4.10 / 3.87 (3 +/- 1), each 1 s. First run failed the gap row only (5.93 > 5.85: the check's tolerance forgot the roll period; widened, re-run passed) |
| b | 23 / 1 | 11 s | titanSoon {3} -> titanHere {z3_t6, 3}; Power 45,000 (2x), box 18.2 vs 14 (1.3x), Zones.Roam full send, State; client probe got both announcements and the State; respawn re-sends State with the Titan; fight health 450,000 (10 x 2 x Power); win -> carrying variant titan, titanBeaten, one win, zonesBeaten 3; placed: saved variant titan, pad 18,000/s = 5x; **Leave + Rejoin: still variant titan** (saved), second start `beaten`; EventStop -> gone, titanGone once |
| c | 16 / 1 | 16 s | titanLeaving {2}; at endsAt with another fight holding it: `closed`, State cleared, still on the map, no titanGone yet; last release -> leaves, titanGone once. A fight started 1.2 s before the end runs past endsAt (Titan held), wins and pays variant titan; EventStop mid-fight: fight finishes and pays, record removed. Six winners: 3 named + one titanMore {3}; repeat winner not counted |
| d | 8 / 1 | 12 s | 10,000 rolls each: before 0.56 pts off normal; during 2.0 max (z1_t2 6.05 vs 5.60) of the rush table; zone 3 unchanged (0.92); after endsAt back to normal (0.47); own-zone share 77.5 % -> 61.6 % (table 76.38 -> 61.90); rushStart / rushEnd / State; client got them |
| e | 11 / 1 | 5 s | 94 malformed and forged client sends to Events.State / Announce: 94 counted and ignored, nothing changed; Fight.Start on z1..z6_titan with no Titan `bad` |

The one fail in every phase is CheckLib's "every HFB_ attribute cleared": `HFB_PerfOnly`, `HFB_BuildZonesLog`,
`HFB_BuildPlotsLog`, `HFB_BuildHubLog` are in the place from other tasks (perf gate, builders), not set by this check;
left alone. No errors and no `[HFB]` warnings in any phase.

Found and fixed on the way (before any run): the second Titan in a zone reused roll id 1 (TEAM CALL -4). Check-only
fixes: after `LoadCharacter` CheckLib's `ctx.char`/`ctx.hrp` must be re-pointed (L.tp moved the dead body: first B5 `ring`).

## Not verified / limits
- One player in Studio: "every client" is one client receiving `FireAllClients`; stand-in winners for titanMore went
  through Events' own onEnd listener (`Events._onFightEndForCheck`), not real second players. Two-client test goes on
  the pre-release two-device list: two players fight the same Titan, both paid, banner on both.
- Real timers (15 to 40 min, 5 min life, 20 min rush) only scaled 240x; a live 45-minute idle session would show one Titan.
- With test timers where life <= LEAVING_S, titanLeaving is sent at spawn (not a live case: 300 > 30).
- Cross-server (`titanBeatenGlobal`, Titan Hour) is M5: seams only.

## For M4-F10-2 (banner) and M4-F10-3 (Titan look)
- `Events.Announce` keys and fields as the contract: `titanSoon {zone}`, `titanHere {zone, creatureId}`,
  `titanBeaten {userId, creatureId}` (first three wins), `titanMore {count}` (the extra wins of an 8 s batch),
  `titanLeaving {seconds}` (30 s before `endsAt`), `titanGone {creatureId}` (when it has really left: up to 30 s after
  `endsAt` if a fight held it), `rushStart {zone, minutes}` (3), `rushEnd {zone}`. `{player}` = display name of userId.
- `Events.State { titan?, soonAt?, rush? }` arrives on join, about 1 s after each character spawn, and on every change.
  `titan` is present only while it can be fought (it clears at `endsAt`): use it for the zone-strip Titan arrow; a late
  joiner gets no banner replay, only the State (the banner may show a "Titan up" line from it). `soonAt` has no zone in
  the contract: the zone comes in the `titanSoon` announcement.
- Rare Rush: gate and roam-ring gold tint while `State.rush` is set; the Zone odds card should use the rush rows
  (`Zones.mixRow(zone, true)` / `oddsRow(zone, true)` on the server; the client needs the same formula or a shared copy).
- Titan look: roamer legs carry `v = "titan"` (Zones.Roam), Fight.State `variant`, Carry.State `variant` (head copy),
  Base.State spots `variant` (placed Titan on the plot), Base.Crate items `variant`. Scale 1.3 is `Config.Events.TITAN.SCALE`
  (the server's fight box already uses it). `Ui/BossPanel`'s "after upgrade" income is computed on the client: it must
  multiply by `Config.Events.TITAN.INCOME_MULT` for a Titan (the "now" number comes from the server and is right).
- Net payload comments for `Carry.State`, `Base.State` spots and `Base.Crate` items need `variant?` added (tech-lead).
