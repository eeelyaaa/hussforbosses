# M75-BOARD-PWR: the owner's Power on every plot board (gui-m75improve, 2026-12-02)

Status: BUILT, STUDIO CHECKS NOT RUN (the studio lock stayed with other agents; the Studio MCP also showed "Connection closed" at session start). Static checks run: `tools/check_guard.py` 0 problems, `tools/check_labels.py` 2 BillboardGui creations 0 problems.

## What changed
- `src/StarterPlayer/StarterPlayerScripts/Controllers/NameBoards.lua` (only file): under the owner's name, on both faces, a Power row: the Power fist icon (`Skin.Icons.power` via `Kit.Icon`) + the number in `Counters.short` (12.7K, 1.2M). Same SurfaceGui in studs (PixelsPerStud 50): shrinks with distance, no BillboardGui, no new Part (nothing to z-fight). Name takes the top 62% of the room (max 86 px, was 100), the row the rest; width is what limits a long name, so 20-character names fit as before. Row hidden and name centred as before when the plot is free or the owner's Power is unknown.
- Data source, no server line needed: the owner's Player attribute `Stat_power`, which `Data/Session.sendChanged` already sets on every Power change (REL-HUD-2) and which replicates to all clients. The owner is the plot Model's `OwnerUserId`. Updates by the Player's attribute-changed signal (number only) and re-lays out when the row appears or goes.
- Seams for checks: `NameBoards.powerOf(uid)`, `NameBoards._powerFor`, `NameBoards.powerLabels(board)`.
- Not a flag: display of an existing value, safe for the next bug-fix build. Flag-off game unchanged otherwise (no other file touched for this).

## Checks written (not run): `studio/checks/BoardPower.lua` (installer) + `BoardPower.client.lua` + `BoardPower.server.lua`
Run: after sync, `HFB_SaveOff` and `HFB_AgentGuard` set, `run("checks/BoardPower.lua")`, start play, wait about 45 s, read "BOARDPOWER" lines (`BOARDPOWER-DONE fails=0` and `BOARDPOWER-CLIENT-DONE fails=0` expected), stop, run again with `Workspace.BoardPowerRemove = true`. Covers: own Power equals the mirrored `Stat_power`, changes 12700 / 1234567 / 950 / 0 / 2.5e12 update the row (12.7K and 1.2M asserted literally, the rest equal `Counters.short`), 20 wide and 20 mixed characters with the row (name fits one line, name above row, row inside the face), empty plot blank, a stand-in owner's plot shows THEIR Power (client seam for the non-real id) and updates, release blanks it, both faces, gui in studs, z-fight 0 (no Part, no BillboardGui on the board).

## On-screen checks owed (main session, `UNVERIFIED` until looked at)
1. Play, stand at the hub: each plot board shows the name with the red fist and the Power under it, both faces; look at 874x402 and 640x300 and from 40 studs away (shrinks like the board).
2. Punch: the number on the own board rises live.
3. Two devices: the other player's Power shows on THEIR board for you, and updates (Player attributes replicate; only a second client proves it).
4. A 20-character name (`classictestsaccount`-length): nothing clipped at the posts.
5. A free plot: blank, no fist.
