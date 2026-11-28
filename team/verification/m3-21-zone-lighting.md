# M3-21 zone lighting controller (scripter-zonelight, 2026-11-28)
Status: code written and repo-checked; **Studio run UNVERIFIED until the section "Run log" below is filled** (see it for the lock state).

## Files
- `src/StarterPlayer/StarterPlayerScripts/Controllers/ZoneLighting.lua` (new, `AUTO_START = true`, started by Main's seam in name order: **no Main edit needed**).
- `studio/checks/ZoneLighting.lua` (edit-mode, headless, never touches the place's lighting).
- `Shared/TestHooks.lua` + `team/test-hooks.md`: `ZoneLightForce` (0..6), `ZoneLightPhone` (boolean).

## Behaviour
Zone from the lane position (same gates as Feel); 0 = hub = base captured at start. On a zone change: one smoothstep ease over `Skin.Lighting.tweenS` (1.0 s) of Atmosphere Color/Density, ColorCorrection TintColor, Lighting.OutdoorAmbient to `zones[z]`. Interrupted ease restarts from the current value. Heartbeat connected only while easing; poll 0.25 s writes nothing when the zone is unchanged. Reduced motion (Feel.options or Roblox setting) = snap. Phone fallback (touch and no keyboard): DepthOfField off, Bloom intensity, SunRays per `phone`, once at start. No ClockTime write. `enabled = false` (stub) = off. No colour literal (all from the skin). Feel's `HFB_FeelDesat` is never touched.
Repo checks run: `check_guard` 114 studio scripts 0 missing; `check_skin` 0 hits.

## Run (orchestrator or whoever holds `studio`)
1. sync: `require(game.ServerStorage.DevSync:Clone())()` then `require(game.ServerStorage.DevSync:Clone()).run("checks/ZoneLighting.lua")` (edit mode). Expect `ZoneLighting: N passed, 0 failed` (about 30 rows: six zones reached within tweenS, hub = base, 0 writes at rest, no jump on interrupt, reduced-motion snap, phone applied/not applied, Feel untouched, stub off).
2. Play-mode live (optional, under 60 s): set `workspace:SetAttribute("HFB_ZoneLightForce", 3)`, wait 1.5 s, read `Lighting.Atmosphere.Density` (0.20) and `ColorCorrection.TintColor` (#F2FCFF); set 0, wait 1.5 s: base back; clear the attribute. `HFB_ZoneLightPhone = true` then false for the phone block.

## On-screen list (main session; UNVERIFIED)
1. Walk gate 1 to gate 6 in play: each zone's tint and haze change smoothly over about 1 s, no pop, none dark (m3-20 list item 6).
2. Walk back to the hub: the look returns to the base.
3. Reduced motion on (Settings): the change snaps.
4. Phone size: far blur gone, colour the same as desktop.
5. A fight in a zone: the Feel desaturate still dips and returns; the zone tint stays.

## Run log
(not run yet)
