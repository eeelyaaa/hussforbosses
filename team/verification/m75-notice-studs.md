# M75-NOTICE-STUDS: notices on the stud surface (gui-m75improve, 2026-12-02)

Status: BUILT, STUDIO CHECKS NOT RUN (studio lock held by other agents for the whole session; Studio MCP "Connection closed" at start). `check_guard.py`, `check_labels.py` pass.

## Notice kinds found
Restyled (were flat white wells, no studs; now a stud plate with white heavy words in the ink outline, as REL-UI-1 draws every label; same size, position, timing, wording):
- `Ui/EventBanner.lua` `buildNotice` (the manager's UNDERDOG! line and all of its family): titanSoon, titanBeaten, titanMore, titanLeaving, titanGone, rushEnd, titanBeatenGlobal, giantSoon, giantLeaving, giantGone, titanHourStart, rushWeekendStart, underdog, meterFull. Colour: Titan notices alarm orange, Rush notices plate blue, every other (underdog, meterFull, giant, calendar starts) plate blue (no red toast per the style guide).
- `Ui/Toasts.lua` `Toasts.show` kind "info" (plain white): every `Toasts.notice` line (spotsFull, crateDelivered, rebirthNotReady, quoteStale, notSaving is warn), refusal `reason` toasts are warn already, "next goal" and tutorial lines. Now plate blue studded. warn (orange) and good (green) toasts were already studded.
Already fine: the brief plates (titanHere, rushStart, giantHere, studded in event colour), the timer chip, the Rare Rush "NOW" chip, `Toasts` warn / good, zone card (gui A), the meter bar.
Not changed, not a notice or not mine:
- `Controllers/Feel.lua` BossCard ("boss defeated" tier card): a flat tier-coloured frame, white only as the fallback when a creature has no tier. Not white in practice; if the manager wants studs there, one line after `f` is built in `buildCard` (line ~697): `if S.kit then S.kit.StudTile(f) end`, then its two labels keep their white outlined words. Not done: Feel is another owner's file and its own ScreenGui has its own UIScale.
- Ui/ZoneGoal.lua "ZONE n READY!" (green, gui A's file, not opened), Ui/Hud.lua PlaytimeChip (white chip, gui A's file), Ui/Tutorial.lua speech plate (white text well, a dialog not a notice; its own owner), Controllers/Carry.lua DropPlate (world label, white square with the seconds, a timer not a notice).

## Rule note for the manager
The brief said "text in a clean well with a solid patch behind the glyphs". The live rule since REL-UI-1 (manager, 2026-11-30: "remove the background colour from text boxes") draws text straight on the studs, and `Kit.clearUnder` is off (`CLEAR_OFF`). I followed the live rule so notices match every other UI. If the clean-well look is wanted, it is a Kit decision (turning `CLEAR_OFF` off), not per notice.

## Kit
No change to `Ui/Kit.lua`.

## Checks written (not run): `studio/checks/NoticeStuds.lua`
Edit mode after a sync: `run("checks/NoticeStuds.lua")`; set `Workspace.NoticeStudsVp` to 1..5 to run one viewport per call (874x402, 640x300, 1024x768, 1280x720, 1920x1080). Every notice key above with literal expected wording, stud tile present and exactly one grid, not white, fits, inside the plate, stud audit strict (REL-UI-1), size <= 340 x 76, clear of Huss button, hold bar, counters, slot stacks, inside screen; toasts info / warn / good and `Toasts.notice`.
Regressions to run (not run): ScreensEvent, ScreensM7Chip, ScreensM7Goals, Underdog check, ScreensFight, FightHeader, TextFit, ScreensC, ScreensW5, CheckSkin, UiLook; flags-off: only Toasts and EventBanner styling changed, no flag involved.

## On-screen checks owed (main session, UNVERIFIED)
1. Force each notice: `HFB_EventShow = "underdog"`, `"meterFull"`, `"titanBeaten:3:z3_t5"`, `"titanGone:3:z3_t5"` at 874x402 and 640x300: stud plate, white outlined words, readable, no overlap with the fight header, HUD tiles, the meter.
2. A zone-1 info toast (spend with a full base): blue stud plate.
3. Two-line underdog text: plate grows to fit, not clipped.
