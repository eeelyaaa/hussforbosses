# M3-F: lighting base, six zone shifts, the phone fallback; style guide section 13 lighting
Tasks M3-20 (lighting-specialist, sonnet), M3-21 (scripter, sonnet). Quality pass: **Function**, then Look (M3-23).

## The brief (the pack)
`build-plan.md` M3 "Lighting: the base table and the six client-side zone shifts; the phone fallback"; style guide section 13 settled here: every lighting, atmosphere and post-effect number and the zone tints, tuned against references 8 and 12 to 14; whether `LightingStyle` and `PrioritizeLightingQuality` exist on this Studio; Space Baseplate at ClockTime 20 (see M3-27). Never a dark zone, night that hides the lane, or fog that hides the next gate (style guide).

| Id | Task | Owner | Model | Inputs | Owned files | Depends on | Checks | Evidence |
|---|---|---|---|---|---|---|---|---|
| M3-20 L | `Skins/*/Lighting.lua`: base table, six zone shifts (tints, atmosphere, post effects), the phone fallback (fewer effects, same colour), `studio/SetupLighting.lua`; reports which properties exist on this Studio | lighting-specialist | sonnet | style guide, concepts 8 and 12 to 14, M3-14 | `Skins/*/Lighting.lua`, `studio/SetupLighting.lua` | M3-14 | property existence report; screenshots at each gate at desktop and phone-fallback; fog never hides the next gate | `verification/m3-20-lighting.md` |
| M3-21 | `Controllers/ZoneLighting.lua`: the client eases between shifts by the player's zone (position along the lane), nothing server-side, off in the stub skin | scripter | sonnet | M3-20 keys | `Controllers/ZoneLighting.lua` | M3-20 (key names agreed in the requirement) | probe: the shift follows the lane position; no flash on a gate | `verification/m3-21-zone-lighting.md` |

## Acceptance criteria
1. A base table and six zone shifts by skin; the phone fallback keeps readability; the section 13 lighting items answered.
2. Screenshots per zone from its gate (`UNVERIFIED` until the main session looks; the art-director reviews at M3-23).

## Not asked for (do not build)
A day-night cycle; weather; dynamic shadows beyond Roblox defaults; a lighting setting for players.
