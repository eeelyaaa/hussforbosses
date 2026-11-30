# M6-LT-1 lighting to the direction-A mockups (lighting-specialist, 2026-11-29)
Status: values written, repo scans run, NOT synced, NOT looked at (no Studio lock; orchestrator applies with each builder turn). Everything on screen is UNVERIFIED.

## Scans (run): check_guard 175/0, check_skin 0 hits, check_streaming 0, check_labels 0, check_nosteal 0, check_assets 0 missing, check_analytics 0. Only `Skins/brickbrawl/Lighting.lua` and `studio/SetupLighting.lua` changed. Key contract unchanged (no edit to ZoneLighting, stub skin, both skins keep the same keys).

## Old -> new (spec 3.10 "from" values were stale: it assumed M3 numbers; the live values after M3-20b are used)
| Key | Old | New | Why |
|---|---|---|---|
| base colorShiftTop | #FFFFFF | #FFF8EC | Mockup A: warm early-afternoon sun. Spec says #FFE8B8, but that family yellowed the grass in M3-20b; one third of the way. Fallback: #FFFFFF |
| atmosphere haze | 0.4 | 0.7 | Mockup A soft haze toward the far gate. Spec's 1.5 was relative to a 1.2 that no longer exists; 0.4 was set to stop yellow wash. Z-a test (next gate's tower bands 8% V apart) decides; else 0.4 |
| sunRays | off, 0.25 / 1 | on, 0.10 / 0.8 | Mockup A zone 1 shows light shafts over the wall. Desktop only: phone row keeps sunRaysEnabled false, controller applies it on touch |
| zone 5 atmosphereColor | #FFC9A8 | #FFB894 | Spec: lava-orange sky in mockup 5. Density 0.30 kept |
| zone 5 tint | #FFE8D6 | #FFE0CC | Spec; shoulder prop in shade must keep V >= 0.30 |
| Saturation, zones 1-4 and 6, density, ambient, bloom, DoF, phone | kept | kept | Saturation is already 0.25 (above the spec's 0.16 target); mockup asks nothing more. Phone fallback unchanged: no DoF, bloom 0.1, no rays |

## Preview path
`studio/SetupLighting.lua`: `PHONE = true` (phone fallback) and new `ZONE = 1..6` (applies that zone's row; read-back checks follow). Re-run: sync, `require(game.ServerStorage.DevSync:Clone()).run("SetupLighting.lua")`, expect `N passed, 0 failed`. Set ZONE back to 1 and PHONE false after. Live zone shifts: hook `HFB_ZoneLightForce` (ZoneLighting).

## On-screen list (orchestrator; all UNVERIFIED)
1. Hub gate (X ~207, Z ~170) looking down the lane, ZONE 1 desktop: sun warm but grass hue 85-130 and S >= 0.45 (L1); gate haze soft, next gate bands still readable. If grass yellows: colorShiftTop back to #FFFFFF.
2. Zone 1 mid-lane, camera facing the sun-side wall top: a faint ray shaft, no white wash over HUD or the boss label (TextFit brightest frame). If washed: rays intensity 0.05 or off.
3. Hub plot at the bag, camera low: shade under the awning blue not black (V >= 0.35).
4. Zone 3 gate, looking out through the arch: sea and sky bright, haze not greying the lighthouse.
5. Zone 5 (ZONE = 5 or walk in): orange haze, shoulder prop in shade V >= 0.30, floor still reads grey.
6. Skyline from each gate: bands lighter and bluer with distance (spec 3.9), haze 0.7 not hiding towers.
7. Phone (PHONE = true, 874x402): same colour, no rays, no DoF; compare with desktop.
8. Zones 2, 4, 6 unchanged: confirm none looks different from M5.
UNVERIFIED: all of the above, plus rays cost on a real low-end desktop (perf row at PERF-H).
