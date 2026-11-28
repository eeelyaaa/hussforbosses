# M4-F10-2 event banner and server announcement UI (gui-banner, 2026-11-28)
Files: `src/.../Ui/EventBanner.lua` (filled), `Names.events` + `Names.ui.events` (brickbrawl, stub), `studio/checks/ScreensEvent.lua`, test hook `HFB_EventShow` (TestHooks + test-hooks.md). Nothing committed.
Behaviour: see the header of EventBanner.lua and TEAM CALLs M4-F10-2-1/2 in decisions.md.

## Checks (Studio MCP, edit mode, lock gui-banner, after a sync; no play mode, no HFB_ set; lock released)
| Check | Result |
|---|---|
| ScreensEvent (4 viewports: 874x402, 640x300, 1024x768, 1280x720) | 356 / 0 |
| UiLook / HudViews | 346 / 0, 262 / 0 (smallest text 14.0 px) |
| Repo: check_guard, check_skin, check_labels | clean |
ScreensEvent covers: late join (banner at once, 2:17 then 1:17, no big plate), announce -> big -> small, notices in order, queue cap, end toast + banner removed, Rush, two events alternate, card (Titan "Once per player.", Rush none, live timer), fight (big skipped, notice waits and plays after, banner under the fight plate, a fight ends a plate), reduced motion (transparent start, no drop, no shake, no shrink) vs motion, garbage payloads, overdue state, strict stud audit, 14 px text, 44 px targets, overlap rows.
Measured (design px): banner 340x40 at (267,10); big plate 400x92 (280,16)-(680,108) at 874x402; on 640x300 the stack reaches x=332, so the plate slides right to (340,20)-(740,112); fight banner under the plate at y 134-176, kept left of the Huss button and hold bar (x <= 574 / 517).
Not tested: Skin check on stub (new Names rows exist there; check_skin clean), real Events remotes (scripter's Events.lua was a stub when checked).

## On-screen checks owed (orchestrator; UNVERIFIED until looked at)
Hook: set Workspace attribute in play mode, then clear: `HFB_EventShow` = `titanHere:3:z3_t5` (big then small), `rushStart:2`, `titanBeaten`, `titanGone:3:z3_t5`, `titan:3:z3_t5:137` (late join), `clear`.
1. 874x402 and 640x300: big plate studs visible, orange Titan / blue Rush, headline readable, chip on the creature row, nothing over the Huss button, hold bar, counters.
2. Drop-in plus one shake, shrink into the small banner; Settings > Reduced motion ON: fade only.
3. Tap the banner: card opens, X closes. During a fight: banner sits under the fight plate.
4. Icons: Icons.titan / rareRush / event are 0, so label-only; wire when uploaded.
## Needs from others
Arrow API to aim at a zone (none today); animator-vfx `Config.Feel.EVENTS.eventAnnounce` row + audio sting; gamepad: Hud.linkPad could include the banner button; with Events.lua real, confirm `endsAt` is server time (GetServerTimeNow); Toasts drop a fixed 46 px under the slot (fine for one banner).
