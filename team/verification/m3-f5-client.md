# M3-F5-3: roam client (scripter, sonnet, 2026-11-28)

Spec: the manager's F2 ("a walking animation as they walk around") and F5 ("walk around their region entirely ... that square
shouldn't be visible"), `requirements/m3-feedback-design.md` section 2, contract `m3-feedback-contract.md`, server notes
`verification/m3-f1-f5-server.md` ("What M3-F5-3 must know"). Folds M3-26 (zone binding, `Input.on`).
Status: **CODE DONE, Studio and on-screen UNVERIFIED** (see "Studio" below for what ran).

## Files (game repo)
- `Controllers/BossVisuals.lua` (rewritten pad half): roamer records from the leg, `Shared/Roam.at(leg, Clock.now())` position and heading each frame, `BossMoves.walk` / `place`, ground ring, tag, leave and arrive burst, beaten fade, fight freeze, stand-ins at tier size, BossFx registration, `hidePads`, `inRange`. API in its header.
- `Controllers/Pads.lua` (the roam controller; keeps its name for Main and TestClient): reads `Zones.Roam`, `Zones.RoamBeaten`, `Profile.Changed` (Power for the colours). `Zones.Pads` / `PadBeaten` are no longer read.
- `Controllers/Fight.lua` (START part): `inStartRing` = the roamer in range, `requestStart` sends `{ roamerId }`, the started handler finds the roamer's boss, the Huss button label reads FIGHT in range.
- `Controllers/Input.lua`: `Input.on(event, fn)`.
- `Controllers/Watchers.lua` (not on my list; two small functions): `bossNear` / `padBoss` read the roamers.
- `ReplicatedStorage/Shared/Skin.lua`, `Skins/brickbrawl/Names.lua`, `Skins/stub/Names.lua`: `Names.hudWords.fight`.
- `docs/controls.md`, `studio/checks/RoamClient.lua` + `RoamClient.client.lua` (installer and probe).

## How it works
- Per roamer id: the latest leg (`Zones.Roam`), the creature `c` / variant `v` (a Titan draws at 1.3x), the beaten flag (`RoamBeaten`, `backAt` brings an anchor back). Nothing is sent per frame; the boss, ring and tag are placed from the leg and the server clock.
- A clone is made when the roamer is within 190 studs of the camera and dropped past 240 (zone leave / streaming out); the 12 nearest are animated (`BossMoves.walk(speed, heading)` while `Roam.walking`, `walk(0, heading)` at a waypoint so it turns and stops), the rest are static. A held leg (`f`) stands and faces `b - a`.
- The fighter's own fight: `Fight.State started` freezes the roamer at `bossPos` facing the player (Fight plays `guard`); `win` keeps it for the carry's hop (8 s at most), then it rejoins its leg as this player's faded copy (Local transparency 0.75, ring and tag off); `loss` / `run` release it.
- `x`: 0.5 s fade and 8 cubes flying out, then the roamer is dropped. A new roll (`c`) fades in with the cubes flying in.
- Pads: their parts, decals, GUIs and the world's own pad bosses are not drawn on this client (swept every 2 s).

## Pads can now be retired server-side (for the orchestrator)
Nothing on the client needs `Zones.Pads`, `Zones.PadBeaten`, `Config.Zones.PADS/PATROL` or `Shared/Patrol` any more. What still references them (not mine to change):
- `Shared/Patrol.lua` (header says retiring): callers left are `studio/checks/ClientA.client.lua`, `studio/checks/Punch2.lua`, `studio/checks/CheckLib.nearBoss`, and `studio/checks/Zones.lua` / `ScreensA` style checks that read `HFB_BossPad`.
- `Controllers/Arrow.lua` (bossPad `z1_fixed` target for the first-session arrow: it points at the pad's position, so it needs a roamer target or the pad model kept invisible), `Controllers/TestClient.lua` (`Pads.snapshot` shape changed to roamers).
- `Controllers/Fight.lua` still idles tagged pad bosses (`playIdle(bossOf(pad))`, harmless once the pads go).
- Server: `Systems/Zones` pad registration, `Fight.canStart` `padId` path (still accepted), and the six `Boss_*` templates sit inside pad models in the world: **keep them (Persistent) when the pads go** (the server reads their boxes, the client takes its templates from them).
- `Shared/Net.lua` `Zones.Pads` / `PadBeaten` and their comments.

## Ui change needed (not mine)
None required: the FIGHT word is set through `HussButton.parts().label`. A cleaner version is a `start` look inside `Ui/HussButton.setMode` (label word + colour), which the gui-designer can take over; then drop `setButtonWord` from `Controllers/Fight`.

## Repo scans (2026-11-28)
`check_guard` 109 studio scripts, 0 without the guard. `check_skin` 0 hits, 0 lex failures. `check_streaming` 0. `check_labels` 1 BillboardGui creation (WorldLabel), 0 problems. `check_nosteal` 4 hits, all in `studio/BuildPlots.lua` (not mine). No Luau parser installed: syntax is UNVERIFIED until a sync.

## Studio
Probe: `studio/checks/RoamClient.lua` (installer) + `RoamClient.client.lua`. Run (edit mode, studio lock held, `python tools/devsync.py` running):
1. `require(game.ServerStorage.DevSync:Clone())()` (sync src/), then `require(game.ServerStorage.DevSync:Clone()).run("checks/RoamClient.lua")`.
2. Start play, wait about 55 s, read the console for `ROAMPROBE` lines; the last is `ROAMPROBE-DONE fails=<n>`. Stop play, clear HFB_ attributes (`HFB_ForceInput`), run the installer with `HFB_RoamClientRemove = true`, release the lock.
Expect PASS on: full set 30; six zones draw >= 4 roamers each with tag and ring, error <= 1 stud; at most 12 animated; no pad part visible; FIGHT label in range; keyboard start, run ends it; gamepad / touch / prompt send the request; the held roamer stands; instance counts stable over 16 s; no orphan clones; nothing drawn back in the hub.

Result: see "Run log" below (empty = not run).

## Run log

## On-screen list for the orchestrator (UNVERIFIED until someone looks)
1. A roamer walks with the walk cycle between waypoints on a phone-size view (874 x 402), stops and idles at each, turns to face the next target (not a snap).
2. No square under any boss in any zone; a flat ring in the difficulty colour moves with it, only within about 40 studs.
3. The Huss button reads FIGHT inside the ring (and the start prompt glyph shows); tap, key (mouse / F / E) and gamepad (R2 / X) each start the fight; HUSS! again after.
4. The tag over the head is readable at 20 to 60 studs and shrinks with distance; a visitor (a creature from another zone) shows `from <zone>`.
5. A fought boss stands and faces its fighter for another player too; the beaten copy is faded for the winner only and the anchor returns after 10 s.
6. A leave (cubes out) and an arrival (cubes in) burst; no pop of a clone at the edge of the draw distance while walking in.
7. Stand-ins (the 30 unmodelled creatures) draw at their tier's height, with the tag colour of their tier.
