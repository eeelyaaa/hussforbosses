# M3-20 lighting (lighting-specialist, 2026-11-27)
Status: files written and repo-checked; **in-place run UNVERIFIED** (studio lock never granted: 3 agents queued ahead, ~15 min each; Studio MCP also showed CONNECTION_CLOSED in this session). On-screen look UNVERIFIED.

## Repo checks (run)
- `python tools/check_guard.py`: 88 scripts, 0 without the guard. `python tools/check_skin.py`: 0 hits.
- Both skins carry the same Lighting keys (hand-diffed; CheckSkin B runs it in Studio). Stub: `enabled = false`.

## Files
`src/ReplicatedStorage/Skins/brickbrawl/Lighting.lua` (keys: `enabled, tweenS, base, atmosphere, bloom, depthOfField, colorCorrection, sunRays, zones[1..6], phone`; M3-21 reads `zones[z].{atmosphereColor, atmosphereDensity, tint, outdoorAmbient}`, `phone.*`, `tweenS`, `enabled`), `Skins/stub/Lighting.lua` (+ one line in `stub/init.lua`), `studio/SetupLighting.lua`.

## Numbers
Style guide section "Lighting and atmosphere" kept, except TEAM CALL M3-20-1 (decisions.md): ClockTime 13.0, Ambient `#8A91A6`, ColorShift_Bottom `#C9D6F0`, Exposure 0.15, Saturation 0.14. Phone: DepthOfField off, Bloom 0.15, same colour. Space stays daytime. Sky/Clouds not touched (M3-17).

## To run (orchestrator, holding `studio`)
1. sync: `require(game.ServerStorage.DevSync:Clone())()`  2. `...:Clone().run("SetupLighting.lua")` (expect `SetupLighting: N passed, 0 failed`; it prints whether `LightingStyle` / `PrioritizeLightingQuality` exist, section 13 item)  3. `run("CheckSkin.lua")` expect 13/0.
Set `PHONE = true` at the top of SetupLighting for the phone preview, then back to false.

## On-screen checks (main session; all UNVERIFIED)
1. Hub centre and each zone lane gate, looking down the lane: shade inside the 24-stud walls is blue and readable (HUD text, a Common boss), no black; the shadow of a wall does not cover the lane. If it does: lower ClockTime toward 12 or raise Ambient.
2. Studs read on ground and walls at phone viewport 874x402 and desktop, at Editor quality levels 1, 5, 10 (world uses legacy stud surface per M3-11, so edge depth is baked, not from a normal map).
3. Compare with style-guide references 8 and 12 to 14: bright, saturated, soft blue shadows, slight haze, far blur subtle.
4. Atmosphere at the next gate is still visible from 100 studs (fog does not hide it).
5. PHONE = true: colour matches desktop; only blur and bloom reduced.
6. Zones 2 to 6 look (after M3-21): each tint distinct, none dark.

## M3-20b: corrections from `requirements/m3-world-look.md` section 7 (lighting-specialist, 2026-11-28)
Reason: orchestrator's look found the grass floor pale yellow (`verification/m3-w1-look/`). Only `Skins/brickbrawl/Lighting.lua` changed; same keys, so the stub and `SetupLighting.lua` need no edit. Repo checks: `check_guard` 95 scripts / 0 missing; `check_skin` 0 hits. Not synced, not run in Studio (orchestrator's gate).

| Key | Before | After |
|---|---|---|
| clockTime / latitude | 13.0 / 35 | 12.5 / 20 |
| brightness / exposureCompensation | 3 / 0.15 | 2.25 / -0.15 |
| colorShiftTop | #FFF4D6 | #FFFFFF |
| environmentDiffuseScale | 1 | 0.5 |
| atmosphere haze / glare | 1.2 / 0.1 | 0.4 / 0 |
| atmosphere density (base, zone 1) | 0.28 | 0.22 |
| zone densities 1..6 | .28 .32 .26 .36 .38 .34 | .22 .26 .20 .28 .30 .26 (colours, tints, outdoorAmbient kept) |
| bloom i / size / threshold | 0.3 / 24 / 0.95 | 0.2 / 24 / 1.4 |
| depthOfField focus / inFocus / far | 60 / 90 / 0.18 | 80 / 150 / 0.08 |
| colorCorrection brightness / contrast / saturation | 0.02 / 0.08 / 0.14 | 0 / 0.12 / 0.25 |
| phone bloomIntensity | 0.15 | 0.1 |

Shade reasoning with 40-stud walls (M3-20-1 revised): sun path is east-west. Latitude 20 lifts the noon sun to about 70 degrees, so a 40 wall shadow is about 15 studs (zone 32 walls about 12), under a third of a 36-wide lane and the 412 x 216 yard is mostly sunlit. ClockTime 12.5 is fine; if on-screen check 1 shows a shadow band over 20 studs, go to 12.0 (only that key). Ambient and ColorShift_Bottom unchanged, so shade stays blue (spec L13: shade V >= 0.35).

On-screen list (orchestrator; UNVERIFIED): spec section 8 L1 (floor pixel hue 85-130, S >= 0.45, V 0.55-0.90) and L13 (shade V >= 0.35). If L1 fails, change only exposureCompensation in 0.05 steps down to -0.3 and report. Also: Neon (lava core, boss glows) still blooms, white kerbs/text do not; far wall checker visible at ~200 studs; phone vs desktop colour the same.
