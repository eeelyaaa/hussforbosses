# M75-REBIRTH-2M: first rebirth back to 2M (scripter-m75rebirth, opus, 2026-12-02 night)

The manager: "also one more change. let's change it back to make it 2 million for rebirth 1, and progressively harder after that."
Decision `decisions.md` "First rebirth back to 2M"; TEAM CALL M75-RB-1 (rebirths 2 to 10 unchanged). **Unflagged**: rides the manager's
next publish, so it is safe with every M7.5 flag off (it touches no flag, no remote, no saved field).

## What changed

| File | Change |
|---|---|
| `src/ReplicatedStorage/Shared/Config/Rebirth.lua` | `REQUIRED[1]` 1e6 -> **2e6**; history comment (10M brief -> 1M PACE-2 2026-12-01 -> 2M the manager 2026-12-02) and the model figure |
| `src/StarterPlayer/StarterPlayerScripts/Ui/Rebirth.lua` (gui A's, finished) | `FALLBACK_REQUIRED[1]` 1e6 -> 2e6 and its header comment. The screen reads `Config.Rebirth.REQUIRED` first; the fallback only matched the old value |
| `src/StarterPlayer/StarterPlayerScripts/Controllers/Tutorial.lua` | the `or 1e6` fallback after `Config.Rebirth.REQUIRED[1]` -> `or 2e6` (the live read was already Config) |
| `src/StarterPlayer/StarterPlayerScripts/Ui/ZoneGoal.lua` (gui A's, finished) | header comment example "REBIRTH at 1,000,000" -> 2,000,000 (comment only; the code reads Config) |
| `studio/checks/Rebirth.lua` | phase a: the table row asserts `REQUIRED[1] == 2e6`; the refusal row's label "1,999,999 < 2M"; the accepted rebirth now runs at **exactly** `REQUIRED[1]` (was 12M), so a/ proves the boundary both ways |
| `studio/checks/ZoneGoals.lua` | a3 label "(2M)" (the row already compared with Config) |
| `studio/checks/ScreensA.lua` | comments only ("2M since M75-REBIRTH-2M", "2.4M"); the rows read Config |
| `studio/checks/ReleaseSmallFixes.lua` | header comment only (12M ready / 400K not ready still straddle 2M) |
| `tools/ptr_econ.py` | `REBIRTH_1` 10e6 -> 2e6 (it was never moved to 1M at PACE-2) and its docstring |

## Everything that reads the number (grep: `1e6`, `1000000`, `1M`, "1 million", `REQUIRED`, `FALLBACK_REQUIRED`, `rebirthNeed`, `Eligible`)
Already follows Config, nothing to change: `Systems/Rebirth` (`required(n)` = `Config.Rebirth.REQUIRED[n + 1]`; the refusal and the remote
handler `Net.onServerEvent("Rebirth","Request") -> Rebirth.request`), `Systems/Analytics.checkEligible` (the Rebirth funnel's Eligible step
uses `Rebirth.required`), `Config/ZoneGoals.nextGoal`, `Ui/ZoneGoal.goal`, `Ui/Rebirth.required()` (card bar, button, tile-ready alert),
`Controllers/Tutorial` (the `{power}` word), Names (`rebirthNeed = "Reach {n} Power to rebirth"`, `{n}` filled from Config).
Checks that read Config (pass with 2M as written): FirstSession 10, Pets c6, Robux 16, Training (rebirth row sets exactly REQUIRED[1]),
UiFun U4, RedPanda 11, E2EG3 N9 (`need + 1`), ScreensA rebirth rows, ScreensM7Goals Z2, ZoneGoals a3/a4, Rebirth b (11M, 12M; REQUIRED[2]).
Not touched on purpose: `Data/Migrations.lua` `V6_REBIRTH_REQUIRED` (frozen past save step) and SaveV6 M5/M7; Leaderboards, HoldBar,
BossLock, RelModel, Roam, Zones, E2EM5 M10 and E2EG3 N6 use 1e6 as a Power value with no rebirth meaning; history in `decisions.md`,
`board.md`, `build-state.md`, `lessons.md`; `m7.5-economy.md` 2.3 says "rebirth 1 needs 1M" (a dated paper record; the point it makes
still holds, see below). Nothing in Zone7Tables, Curves, SpeedChip or ScreensUp holds the first-rebirth number (Zone7Tables B8/C11 use
rebirth 2 at 20M; Curves has no rebirth row).

## Pace (paper)
Model: the M75-ECON bot (`m7.5-economy.md`: session scratchpad `m75/m75econ.py`, PACE-3 config `final.py` NEW), only `req[0]` changed;
runner `scratchpad/rb2m/run_rb2m.py`, 21 seeds, 5 h. The F / 1M row reproduces the economy file exactly (35:09 / 82:41 / 146:39), so it
is the same model. Bot times (never loses, never idles); a real player is slower (about x1.4 for a fast player, PACE-3).

| Run (what is on) | First rebirth 1M -> **2M** | Step 2 (20M) | Step 3 | Step 4 |
|---|---|---|---|---|
| Live today: M7 part one on (Titans, Titan Hours, meter, carry stack; ZONE7 off) | 35:09 -> **41:36** (+6.5 min, +18%) | 47:47 -> 49:28 | 63:17 -> 62:38 | 68:35 -> 68:44 |
| PACE-3 bot, nothing of M7 | 36:31 -> **42:46** | 55:27 -> 57:00 | 70:06 -> 69:13 | 79:36 -> 78:42 |
| M7 part one + zone 7 + Stampede | 35:41 -> **41:55** | 45:57 -> 48:46 | 63:28 -> 63:09 | 66:56 -> 67:50 |

- **Progressively harder holds:** rebirth 2 at 20M takes longer than rebirth 1 at 2M in every variant (49:28 vs 41:36 Live), and every
  later step is longer again. No table change needed; nothing for the manager to fix.
- The old figure of 47 min for 2M (`first-rebirth-pacing.md`) was under the pre-PACE-3 economy; with today's Config it is about 42 min.

## The goal chip at 2M (run 1)
`nextGoal(power, 0)`: zones 2..6 first (thresholds 250, 2.5K, 25K, 250K, 2.5M), then `REBIRTH: REQUIRED[1]`. Zone 6's Common needs
2.5M, above 2M, so a run-1 player sees "ZONE 6: 2.5M" while between 2M and 2.5M and is already rebirth-ready; the REBIRTH tile's ready
badge says so. Same shape as at 1M (it showed ZONE 6 from 250K to 2.5M while ready from 1M), now a smaller gap (2M to 2.5M, not 1M to
2.5M). Past 2.5M the chip reads "REBIRTH: 2M" (six zones, measured above). **With ZONE7 on, run 1's chip also skips the rebirth:**
past 2.5M it reads "ZONE 7: 25M" (measured: 3M, 0 rebirths, seven zones -> zone 7 at 25M), the same rule the economy paper found for run
2; true at 1M too, so not new with this change; the REBIRTH tile's ready badge is what tells a run-1 player. With ZONE7 on, run 2's chip reads "ZONE 7: 25M" instead of "REBIRTH: 20M" (economy
paper 2.3; unchanged by this task). Checks: ZoneGoals a3 (3M, 0 rebirths -> rebirth 1 at REQUIRED[1]), ScreensM7Goals Z2.

## Live effect (for the manager)
- Players with **1M to 2M Power and 0 rebirths** lose the ready state (tile badge, REBIRTH button) until they reach 2M. Their Power is
  not touched.
- Nobody who has rebirthed is touched: rebirth 2 onward is unchanged, and the count is saved, not the threshold.
- **No saved field changes** (Save stays v7; the table is read live, never stored).
- The analytics Rebirth funnel's Eligible step for rebirth 1 now fires at 2M (expect a dip in Eligible on the publish day).
- A server still on old code allows the first rebirth at 1M until it restarts: **Shut Down All Servers after the publish** (line in
  `manager-todo.md`).

## Offline checks run
- `python tools/check_features.py`: 29 flags, 13 on for Live, **0 problems**; ZONE7, RED_PANDA, BAG7 off for Live.
- `python tools/check_guard.py`: 386 studio scripts, 0 without the guard.
- `tools/ptr_econ.py` parses.

## Studio checks (turn 21:59:09 - 22:07:54, lock `scripter-m75rebirth`; edit mode only)
On taking the lock: mode `stop`; the console showed builder-m75bag7's finished BagLook7 / WorldHub runs, nothing still printing. Left by
earlier turns and cleared by me: `HFB_WorldHubLog` (builder's log), `HFB_ForceSkin = stub` (cleared with Gate `disarm`; no stub boss
folder existed). Then `DevSync` sync (Config read back: `REQUIRED[1] = 2000000`, `[2] = 20000000`, Env Studio).

| Check | Result | Note |
|---|---|---|
| ScreensM7Goals (edit) | **1261 / 0** | Z2 rows: the chip past the last zone reads "REBIRTH at 2,000,000", the next one 20M after a rebirth. Noise: `Features` lines 96-101 "Attempted to call require with invalid argument(s)" printed several times (Features.writeCopy in edit mode); not a row failure, not mine |
| ScreensA (edit) | **3020 / 5** | Every rebirth row passes (A17 not ready, button at 1.2 x REQUIRED[1] = 2.4M, "POWER 2.4M / 2M", REBIRTH 1). The 5 FAILs are one row at five viewports: "the top bag says so" (BagPanel at tier 6 / Strength 30 with BAG7 on in Studio: tier 6 is no longer the top). BAG7S / gui A's, not this task |
| Inline edit-mode rows (Config.ZoneGoals.nextGoal + the table) | **7 / 0** | 1.5M r0 -> zone 6 at 2.5M; 2.2M r0 -> zone 6 at 2.5M; 3M r0 six zones -> rebirth 1 at 2M; 3M r0 seven zones -> zone 7 at 25M; 21M r1 six zones -> rebirth 2 at 20M; 21M r1 seven zones -> zone 7 at 25M; table 2M, 20M .. 22B, 10 rows, rising |
| Zone7Tables (edit) | **NOT RUN: load error** | `Systems/Income` fails to load because `Systems/Bag` does not parse (below) |
| Rebirth a / b / c (play) | **NOT RUN** | `Systems/Bag` does not parse, so `Systems/Rebirth`, `Income`, `Rewards`, `RedPanda` and every play session that starts `Main.server` are broken in the synced tree |
| ZoneGoals a (play), Curves m5 (play) | **NOT RUN** | same blocker |

**Blocker (not my file; reported, not fixed):** `src/ServerScriptService/Systems/Bag.lua` line 352 (M75-BAG7S, scripter D):
`(Config :: any).Features.onChanged(function(name: string)` starts a statement with `(` right after the `Net.onServerEvent(...)` line,
and Luau refuses it: "Ambiguous syntax: this looks like an argument list for a function call, but could also be a start of new
statement; use ';' to separate statements". Smallest fix: begin the line with `;` or bind it first
(`local Features = (Config :: any).Features` then `Features.onChanged(...)`).

**End state at release:** mode `stop`; Workspace attributes `HussForBosses` only (the `HFB_AgentGuard` that the DevSync sync re-arms
was cleared); no `ServerStorage.TmpChecks`; StarterGui and SoundService empty. Place not saved, nothing committed.

## Ordered run list for the merge agent (after `Systems/Bag.lua` parses)
1. Sync. Gate `install`, then `checks/GoalsInstall.lua`. `HFB_SaveOff = true`, `HFB_AgentGuard = os.time() + 1800` in their own call;
   read both back; read them again at the top of each play script.
2. Play: `require(game.ServerStorage.TmpChecks.GateRun)({ ids = { "Rebirth/a", "Rebirth/b", "Rebirth/c" } })` in ONE session (b waits
   out a's cooldown). Expect a: the table row (2M), "Power REQUIRED[1] - 1 (1,999,999 < 2M): refused 'power', nothing changed",
   "accepted at exactly REQUIRED[1] (2M)", the cooldown row at REQUIRED[2]; b and c unchanged.
3. Play: `require(TmpChecks.StandIn)(); require(TmpChecks.ZoneGoals)({ phase = "a" })` (a3 "rebirth 1 at REQUIRED[1] (2M)").
4. Edit: `checks/Zone7Tables.lua` (B8 / C11: rebirth 2 at 20M, unchanged). Edit: ScreensA again once the BagPanel row is settled.
5. Regressions that set Power from `REQUIRED[1]` (they pass by construction, run as part of the gate): Training (rebirth row),
   FirstSession 10, Pets c6, Robux 16, RedPanda 11, E2EG3 N9, UiFun U4. Curves/m5 has no rebirth row (optional here).
6. Six-zone runs with the Live flag set (TEAM CALL M75-Z-3). Gate `cleanup`; end state as above.

## On-screen checks owed (main session; UNVERIFIED until looked at)
- Rebirth screen, 874x402 and 640x300, with Power 1.5M and 0 rebirths: no REBIRTH button, the well "Reach 2M Power to rebirth", bar
  "POWER 1.5M / 2M"; then Power 2M: button present, the tile's ready badge hopping.
- Zone chip, 0 rebirths, Power 2.2M: "ZONE 6: 2.5M" (six zones). With ZONE7 on and Power 3M it reads "ZONE 7: 25M".
