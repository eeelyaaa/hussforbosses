# Release: the owner's name on the plot name board (scripter, scripter-nameboard, 2026-12-01)

The manager, verbatim: "one quality of life. should we put the users name on this board?" (with a screenshot of the blank blue board over their plot's entrance). Yes: it is what the board was built for.

## What the board shows
The owner's Roblox DisplayName (already filtered by Roblox), on BOTH faces of the plot's NameBoard (16 x 4 x 1, blue): white Montserrat Heavy (the kit font) with the ink stroke, one line, centred, margin 6% each side and 12% top and bottom. A free plot, and a plot just released, is blank (no placeholder). No own-board distinction: the kit's gold is the Robux colour and flashYellow is hit feedback only, so nothing obvious fitted (skipped as asked).

## How it is wired
- Server, `Systems/Plots.lua`: new `Plots.start()` (Main starts it like every system). It keeps the attribute `OwnerName` (string) on each plot's `NameBoard` part in step with the plot's `OwnerUserId`: set when Session assigns the plot (or the stand-in seam does), "" when released. Name = `Player.DisplayName` (stand-in: its Name), control characters stripped, max 24. The server is the only writer; no remote. It watches `OwnerUserId` and the plot's children, so nobody else had to change (Session, Base untouched).
- Client, new `Controllers/NameBoards.lua` (AUTO_START): for every part tagged `HFB_NameBoard` (tag added and removed signals, so plots that stream in later, and boards that arrive after or before the attribute, both work) it makes a SurfaceGui per face (the thin axis's two sides; the baked yard-face SurfaceGui from BuildPlots is reused, the second face is created), PixelsPerStud 50 (sized in studs, shrinks with distance; no BillboardGui), TextScaled with MaxTextSize 110 px (2.2 studs), no wrap. It reads the attribute on arrival and on change.
- Skin: `Names.ui.plotBoard = "{name}"` (brickbrawl) and `"plotBoard"` (stub). Colours, font and stroke come from Skin tokens and the kit font; no literal outside Skins/.
- `studio/BuildPlots.lua` NOT changed (the part, tag and baked gui exist). The place needs no rebuild.

## Draw cost added
8 boards x 2 SurfaceGuis (one already existed per board from BuildPlots) = 8 new SurfaceGuis, each one TextLabel and a UIStroke, static text (no per-frame code, no Heartbeat; one attribute-change connection per streamed board). 8 more small SurfaceGui draws at most, only where in range.

## Result of the long names (measured with TextService on the real font, label box 704 x 152 px)
"Abc": 110 px (2.2 studs tall, 176 px wide); "eeelya": 110 px; "StandIn5": 110 px; 20 mixed characters: 59 px (1.2 studs), 697 of 704 px wide; 20 x "W" (worst case, wider than any real name): 34 px (0.7 studs), 700 of 704 px. All one line, inside the board.
Note: in a Studio play session the SurfaceGuis are not rendered by the headless client, so TextScaled does not resolve (TextSize reads the default 8); the sizes above are the measured TextScaled result, and the on-screen list below confirms them by eye.

## TEAM CALL wording
"Name" alone, not "Name's base": "{name}'s base" is 7 more characters, which forces the same 16 stud board to a smaller text for every long name; the plain name reads biggest and it is a sign over the entrance anyway. The pattern lives in the skin (`ui.plotBoard`) so a different wording is one string.

## Checks (stand-in profile: HFB_SaveOff + HFB_AgentGuard; play stopped; every HFB_ attribute cleared; lock released)
`studio/checks/NameBoard.lua` (+ `.client.lua`, `.server.lua`): in play, 0 fails (client 0, server 0), 8 steps:
| Step | Result |
|---|---|
| own plot: server OwnerName == DisplayName ("eeelya"); client both faces (Left, Right) show it, opposite faces, studs-sized, text fits | PASS |
| unassigned plot: blank on both faces, labels hidden | PASS |
| set by hand on a spare plot: 3 characters, 20 wide, 20 mixed: both faces show it, fits one line inside the label | PASS |
| set back to "": blank | PASS |
| stand-in assigned a plot (seam): board shows its name on both faces; released: server attribute "" and both faces blank | PASS |
| own board unchanged at the end | PASS |
Also: Plots8 (edit) 20/0; HudViews (edit) 287/0; CoreLoop/a 19 pass, 1 fail ("every HFB_ attribute the check set is cleared | HFB_SaveOff"): the one fail is my own setting of HFB_SaveOff in the play call (the check reports an attribute it did not set; cleared by me afterwards); every behavioural row passed. `tools/check_skin.py` 0 hits, `check_guard.py` 275 scripts 0 without the guard, `check_labels.py` 2 BillboardGui creations 0 problems. The first sync of this session also re-ran CheckSkin's scripted parts: 13/0.

## On-screen checks for the orchestrator (UNVERIFIED until someone looks)
1. Hub, stand on your plot's driveway facing the entrance from the hub side: the board over the entrance reads your display name, white on blue with a dark outline, centred, one line.
2. Walk in and turn round inside the plot: the same name reads correctly (not mirrored) from the yard side.
3. A short name is big but not filling the board; the board of a free plot stays blank. Look at plot 2 or 8 from the hub.
4. Phone size (874x402): the name is readable from the spawn; zoom out and it shrinks with the board.
5. Needs two devices (UNVERIFIED, published only): a second real player joining shows their name on their plot, and a leave blanks it.
