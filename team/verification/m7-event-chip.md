# M7 W1: HUD event chip and hours list (gui-m7w1, 2026-12-02)
Files: `Ui/EventChip.lua` (new), `Ui/EventBanner.lua` (giant kind, callout, suppresses its timer chip while CALENDAR is on, `slotFree`, `chipSpot`), `Config/Calendar.lua` (display values), `Skins/brickbrawl|stub/Names.lua` (8 announce keys, giant words, `ui.calendar`), `studio/checks/ScreensM7Chip.lua`.

## Studio results (edit mode, synced, lock held, released)
| Check | Result |
|---|---|
| `checks/ScreensM7Chip.lua` | PASS 518 / 0 (874x402, 640x300, 1024x768, 1280x720 mouse). Flag off = M6 timer chip; priority and formats; "!" and list open/close; 7 rows local time at UTC-8, UTC+0, UTC+5:30; giant rows drop after the event and with BOSS_HOURS off; overlap rows vs Huss button, hold bar, counters, Tiles/TilesR/TilesS, fight plate, screen edge; stud audit, 14 px text, 44 px touch |
| `checks/HudViews.lua` | PASS 287 / 0 |
| `checks/HudDesktopCenter.lua` | PASS 192 / 0 (REL-HUD-5 columns still edge-centred) |
| `checks/TextFit.lua` | PASS 1121 / 0 |
| `CheckSkin.lua` | PASS 13 / 0 (shape B: 0 differences; part 2 hooks disarmed by hand afterwards) |
| `checks/ScreensEvent.lua` (regression of the banner) | PASS |
| `checks/Gamepad.lua` | NOT RUN IN PLAY: only installed its probe (a play-mode check); probe removed. UNVERIFIED, see below |

Chip rectangles (design px): 874x402 (457,10)-(609,42) "GIANT HERE 8:12", longest "TITAN HOUR in 2h 14m" (436,10)-(630,42) next to the Huss button at x 582 (y 152+, no overlap); 640x300 (419,14)-(639,46); desktop (581,10)-(776,42). Full text fit at every size; the time-only and icon-only fallbacks were not needed except in a fight (icon only, under the fight plate).

## On-screen checks owed (orchestrator, computer use) - UNVERIFIED until looked at
- Chip look in each state (idle blue, giant red, Titan Hour orange, Rush green), the "!" on its corner, the tick, at 874x402 and 640x300.
- List modal: 7 rows readable, text straight on the studs, scroll on 640x300.
- giantHere callout then the chip returning; fight: icon only under the plate.
- Gamepad (play, controller emulator): D-pad reaches the chip, A opens the list, B closes it.

## Lines for other owners
- Scripter A: `Ids.EVENT_ANNOUNCES` + giantSoon, giantHere, giantLeaving, giantGone, titanHourStart, rushWeekendStart, underdog, meterFull (both skins already carry them); `Events.State` fields giant {hour, endsAt}, giantNext, titanHour {endsAt}, titanHourNext, rushWeekend {endsAt}, rushWeekendNext.
- Scripter B: `Profile.Seen { key = 'calendar' }`, `flags.CalendarSeen` in `Profile.Changed` public flags, Player attributes `GiantWins` and `GiantWonHour`.
