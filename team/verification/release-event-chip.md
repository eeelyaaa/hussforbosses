# EVT-UI-1: event brief banner, then a timer chip (gui-designer `gui-event-chip`, 2026-12-01)

The manager: "same thing with event notifications, like rare rush notification. it just takes up a lot of screen. it should maybe do a brief notification and then move to a timer a little to the side with an alert symbol or something."

## How it worked before
Ui/EventBanner.lua, in Hud.eventSlot() (top centre). Arrival (titanHere, rushStart): plate 400 x 92 design px for 4 s (Config.Events.BANNER_S), icon + headline + creature/rush line + countdown. Then a 340 x 40 banner at top centre for the whole event (3 min Rush, 5 min Titan), tap = card. Notices (soon, leaving, beaten, over): 340 x 40 to 76 plate, 4 s.

## Now
Arrival: compact plate, 300 x 50 (icon, headline, one short line: creature name or the rush line), Config.Events.NOTIFY_S = 3 s, shrinks and flies into the chip. Chip: 84 x 32, the event's icon + m:ss from the server's endsAt (Events.State), right of centre (about 96 design px), kept clear of counters, both slot stacks, Huss button and hold bar by the same fit() rules the banner used. Last Config.Events.CHIP_WARN_S = 10 s: warning colour (Titan orange to red, Rush blue to orange) + a pop each second (none under reduced motion). Tap the chip (or gamepad select on it, it is the same pad stop as the old banner): plate again for 3 s. Tap the plate: the old card. Gone when the State drops the event.
Tutorial: chip hidden while Hud.tutorialHolds() (the old banner was not; new, so it cannot meet the tutorial's plate). Fight: arrival skipped, chip sits under the fight plate (unchanged). Zone card: chip hidden while it shows (unchanged). Notices unchanged.

## Covered area (measured by ScreensEvent E11, design px of the 874 frame, share of screen)
| Screen | Before: arrival 4 s | Before: banner, whole event | After: plate 3 s | After: chip, rest of event |
|---|---|---|---|---|
| 874x402 phone | 400x92 = 10.5% | 340x40 = 3.9% | 300x50 = 4.3% | 84x32 = 0.77% |
| 640x300 floor | 10.3% | 3.8% | 4.2% | 0.75% |
| 1024x768 tablet | 6.4% | 2.4% | 2.6% | 0.47% |
| 1280x720 desktop | 4.8% | 1.8% | 2.0% | 0.35% |
Time on screen: arrival 4.35 s to 3.35 s; persistent cover down by about 80% (3.9% to 0.77% on a phone).

## Check results (Studio edit mode, DevSync, stand-in states; no profile loaded, no HFB_ attributes set)
- ScreensEvent: 472 passed, 0 failed (4 viewports 874x402, 640x300, 1024x768, 1280x720). Rows replaced: E1 "banner at least 250 wide" (now chip 80-100 x <= 36), E2 creature/rarity chip/countdown rows (now Sub line, no countdown, no chip), E2 and E7 hold BANNER_S to NOTIFY_S, E4 RushLine to Sub. New E11: plate <= 300x50 and below the top bar, leaves after 3 s, chip appears with m:ss, size, inside safe area, clear of Huss button, hold bar, counters, Tiles, TilesR, TilesS and the playtime chip, counts down, no warning colour before 10 s, warning colour at 9.5 s, reshow plays the same text for 3 s then the chip is back, chip gone when State clears.
- Regression: HudViews 287/0, ScreensZoneCard 872/0, ScreensFight 506/0, ScreensPlaytime 400/0. ScreensA was started, see the report. checks/Events.lua (server) not runnable standalone here (needs TmpChecks from the Gate); the server was not touched.
- Not run by me: 1920x1080 and 1180x820 for ScreensEvent (it runs 1280x720 as its desktop and 1024x768 as tablet), simulated notch insets for the chip (it uses the same fit() as the banner, which reads the notch via the counters and the right column).
UNVERIFIED (on screen, main session): the fly-in tween and pop, the warning pulse by eye, a real phone tap, gamepad.
