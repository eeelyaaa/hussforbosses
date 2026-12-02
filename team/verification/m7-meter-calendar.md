# M7 W1: the Server Huss Meter, the calendar windows, SPECIAL_LEVEL_CAP (scripter B, 2026-12-02)

Agent `scripterB-m7w1` (opus). Brief: `requirements/m7-w1-common.md`; spec `roadmap/m7-spec.md` 4 and 5; contract `m7-contract.md`
sections 1, 3, 4, 8, 9; numbers `m7-numbers.md` 1.4 and 1.7 (they win over the spec). Plan gate, part one: items 8, 9 and 11's cap table.

## What changed (game repo `huss-for-bosses`, not committed)
| File | Change |
|---|---|
| `src/ReplicatedStorage/Shared/Calendar.lua` (new) | Pure windows: `bossHour`, `titanHour`, `rushWeekend` (contract signatures), `windows(kind, now, n)`, `upcoming(now, n, kinds?)`, `chip(now, kinds?)` (the giant wins every tie; nothing running = the soonest next of giant / Titan Hour; Rush Weekend only while it runs; after the end the giant has no next, so it shows Titan Hours), `serverNow()` (os.time + `HFB_CalendarOffset`) |
| `src/ServerScriptService/Systems/Calendar.lua` (new) | `Profile.Seen { key = 'calendar' }`: off / bad / dup (once per session) / state / already; one mutate sets `flags.CalendarSeen`. Registers only if the Net entry exists |
| `src/ServerScriptService/Systems/Meter.lua` (new) | The meter (behind HUSS_METER, live on/off by `Features.onChanged`): counts only `Punch.onPaid`; target at fill start, lowered by leaves, never raised; full = `Boosts.addTimed(power2x, 180)` for everyone present (waits up to 20 s for a loading profile), `History.add meterFills`, `flags.MeterSeen`, `Events.Announce meterFull` (only while Ids has the key); rest 600 s; attributes `Count/Target/RestUntil/FilledAt` on `ReplicatedStorage.HussMeter` (throttled to PUBLISH_S, at once on fill / rest); hooks `MeterSet`, `MeterTarget` |
| `src/ServerScriptService/Systems/Punch.lua` | The `onPaid` seam only: `Punch.onPaid(fn)`, fired once in `land`'s bag branch (`{ context='bag', grade, auto }`), each listener in its own thread; `Punch._firePaidForTest` (Studio only) |
| `src/ReplicatedStorage/Shared/Config/Meter.lua` | m7-numbers 1.4: `TARGET { 300, 560, 800, 1020, 1220, 1400, 1560, 1700 }`, `REWARD power2x 180`, `TUBE_HEIGHT 16` |
| `src/ReplicatedStorage/Shared/Config/Upgrades.lua` | `SPECIAL_LEVEL_CAP { 3, 6, 9, 12, 15, 18, 20 }`; `specialLevelCap(zonesBeaten, zoneCount?)` (capZone never above zoneCount, default 6); `specialCapShown(zonesBeaten, level, zoneCount?)` (the shown cap is never below the level) |
| `studio/checks/Calendar.lua`, `studio/checks/Meter.lua` (new) | edit-mode checks below |
| `studio/checks/Upgrades.lua` | roo1-roo6 rebased on the seven-entry table (roo4 now checks zone 6 -> 18 with capZone nil) |
| `src/ServerScriptService/Systems/Upgrades.lua` | no edit needed: it refuses on the real cap, which is unchanged in shape |

## Checks run (Studio MCP, `studio` lock held 03:29 to about 03:45 UTC; one DevSync, 244 files; `HFB_SaveOff` set as the last edit step before every Play; stand-in profiles only)
| Check | Result | What it covers |
|---|---|---|
| `checks/Calendar.lua` (edit) | **49 / 0** (run twice) | A1-A7 Boss Hours, every edge, 214 hours, **gate 8: none after the end**; B Titan Hours incl. across midnight; C Rush Weekend Sat 00:00 to Mon 06:00; D1-D12 the chip (giant wins ties, **switches to Titan Hours after the end**, flags off = no giant); E upcoming / windows / `serverNow` + `CalendarOffset`; F0 Net entry (c2s, rate 1), F1-F7 `Profile.Seen` off / bad / written once / dup / already / no profile |
| `checks/Meter.lua` (edit) | **34 / 0** | A config (the doubled row, 180 s, 600 s), no meter remote, ONE `firePaid` in the bag branch; B flag off / on; C PERFECT 2, two 1, one 1, Auto 1, fight 0; **D target: join never raises, leaves lower it, a lower target can fill at once**; **E reward +180 s to everyone present, added to a running 2x, under the 2-hour cap (7150 + 180 -> 7200)**, MeterSeen, meterFills, the meterFull announce; **F rest 600 s, releases ignored, a rest-time joiner gets nothing**; G publish throttle, the real `ReplicatedStorage.HussMeter` on / gone off; H the hooks |
| Upgrades/a (play, GateRun) | **24 / 0** | roo1-roo6 on `{ 3, 6, 9, 12, 15, 18, 20 }`; zone 6 beaten -> cap 18, capZone nil (never zone 7); over-cap specials keep their level |
| Huss/a (play, real bag releases) | **30 / 0** | the meter counted all **11** bag releases the server log has, count **15** = the sum by grade, board `Count 15 / Target 300` |
| Huss/c (play, real fights) | **23 / 0** | **8 fight releases, meter count 0** (fight punches excluded) |
| Bag/a, Bag/b (play) | **22 / 0, 11 / 0** | |
| Punch2/a, Punch2/b (play) | 2 / 0, 2 / 0 | both phases are retired since M3-03 (they point at Huss.lua, run above) |
| Features (edit) | **14 / 0** | |
| HUSS_METER off look (play, by hook) | PASS | forced off from the start: no `ReplicatedStorage.HussMeter`, the flag copy false, a paid release ignored; turned on live: board appears (Target 300), a PERFECT counts 2; off again: board gone |
| ScreensUp (edit) | 3172 / **5 FAIL** | "HUD slot shows the affordable badge" at all five sizes: the Upgrades HUD tile's badge (client UI, `Ui/Hud` / the new `Ui/EventChip` area). Not a file of mine; nothing I changed reaches the client UI. Reported to the orchestrator, not fixed |
| `tools/gate_scans.py` | 7 / 7 | (an analytics call site for `MeterFilled` was removed: its `Config.Analytics.CUSTOM` row is not a W1 file) |
| `tools/check_guard.py`, `tools/check_features.py` | 0 problems | |

Left behind: Studio in edit mode, Workspace attributes `HussForBosses` only, no `TmpChecks`, no `HussMeter`, lock released. Place not saved.

## Lines for other owners
- **scripter A, `Shared/Net.lua`**: `Profile.Seen` is already merged (`c2s("{ key: 'calendar' }", 1, ...)`); `Systems/Calendar` registered on it in play (`stats.remote = true`).
- **scripter A, `Shared/Ids.lua`**: `"meterFull"` is already in the M7 EVENT_ANNOUNCES loop (E5 passed with the announce).
- **scripter A, `Shared/TestHooks.lua` + `test-hooks.md`**: `MeterSet`, `MeterTarget` already merged (H2 passed).
- **scripter A, `Systems/Base.lua` line 205 (NOT yet applied)**, the shown cap never below the special's own level (contract conflict 1, "clamp display"):
  `local lcap, capZone = Config.Upgrades.specialCapShown(p.zonesBeaten, b.level)` (replacing `Config.Upgrades.specialLevelCap(p.zonesBeaten)`;
  the next two lines stay: `capped = b.level >= lcap and b.level < LEVEL_CAP` gives the same true / false as today). P2-W1 passes `Zones.count()` as the third argument.
- **Analytics owner (`Config/Analytics.lua`, not W1)**: `MeterFilled = { value = "seconds", fields = { "players" } }, -- m7-spec 8: seconds a fill took; players present` then `Systems/Meter` sends it from `Meter.stats.lastFill` (one line).
- **gui-designer, `Config/Calendar.lua`**: `SEEN_REPORT = "calendarSeen" -- ... (no new remote)` is stale: the report is `Profile.Seen { key = 'calendar' }` (contract M7-CT-4).

## On-screen checks owed (orchestrator, computer use)
1. Phone 874x402, hub: with HUSS_METER on, `ReplicatedStorage.HussMeter` exists (the bar and tube are W2's, so nothing to see yet from W1 alone). After W2: punch at the bag and watch the bar move once a second at most; `HFB_MeterSet = full` -> banner "HUSS METER FULL", 2x Power in the tray, the bar grey with "RESTING".
2. Any size: tap the event chip's list once -> the "!" goes (Profile.Seen -> `flags.CalendarSeen`), and stays gone after a rejoin.
3. `HFB_CalendarOffset` to just after 2026-12-14 12:00 UTC: the chip shows Titan Hours, no giant (gate 8).

## Unverified
- Two real clients sharing one meter (the fill time by server size) and real-player fill times: Studio has one client; the target maths is checked with stand-ins. The two-device checklist should list "two players punch, one meter".
- The real `power2x` grant on a player whose profile loads during the fill (the 20 s wait) is coded, not exercised.
