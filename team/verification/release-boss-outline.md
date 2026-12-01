# Release: boss outline experiment + Power icon on the world label (animator-vfx, vfx-outline, 2026-12-01)

The manager, verbatim: "can we try adding a black outline to all the bosses? however roblox games do that. I want to see how it'll change the look of the game. and maybe we can record the video with that." Scope change: "btw, I only want outlines on bosses and pets, not on everything". Decisions: OUTLINE-1..3, `decisions.md`. Docs digest: `vault/roblox-docs/highlight-limits.md` (255 per client now, the old 31 is out of date; a disabled Highlight still holds a slot; first one on screen costs most, up to 1 ms GPU on mobile).

## What was built
- `Controllers/BossVisuals`: outline manager. `BossVisuals.outline(model, on, opts)` registers a candidate (opts.always = carried, opts.rec = roamer, opts.pet/own = pets). A pick every `Config.Perf.OUTLINE_TICK_S` (0.25 s, not per frame) keeps at most `OUTLINE_BUDGET` (20): fought and carried first, the local player's own pets next, then the rest by distance to the camera (behind-camera ones last, `OUTLINE_MAX_DIST` 220), hysteresis `OUTLINE_STICKY` 12 studs and `OUTLINE_MIN_HOLD_S` 1 s. A model whose body LocalTransparencyModifier is 0.5 or more (carry hop, beaten ghost, fade-in, the placed LOD block, leaving), is hidden, or is not in the workspace loses its Highlight; pooled roamers release theirs. Highlight: fill clear, outline opaque, black, DepthMode Occluded; colour/alphas from `Skin.Effects.bossOutline` (both skins).
- Used by: roamers (`createBoss`), carried and dropped boss (`Controllers/Carry`), placed bosses (`Controllers/Base`), following pets (`Controllers/Pets`), the photo helper's `bosses` clones (`studio/photo/Client.lua`; its fight and base shots use the real roamer and placed code, so they are covered). Not on portraits (ViewportFrames; none under PlayerGui).
- One switch `Config.Perf.BOSS_OUTLINE = true`; hook `HFB_BossOutline` (client, boolean, read every pick) in `TestHooks.HOOKS` and `team/test-hooks.md`.
- Job 2: the roamer tag's Power row is "[fist] number": `PowerIcon` (the HUD counter's `Skin.Icons.power` via `Kit.Icon`) left of the number, laid out in studs from the digit count (`layoutPower`), icon 0.85 of the row height and square in studs, number TextScaled in the space left (7 digits shrink, never pushed off). Difficulty colour on the number unchanged; the tag fades the icon with the number (power-only and dot modes). Tag size and WorldLabel unchanged.

## Checks (stand-in profile: HFB_SaveOff + HFB_AgentGuard; play stopped; every HFB_ attribute cleared; lock released)
`studio/checks/BossOutline.lua` + `.client.lua` (parts a, b, c; each run under the MCP's 60 s): 
| Row | Result |
|---|---|
| outlines on drawn bosses, count equals Highlights, never over budget, none under PlayerGui, black/clear/opaque/Occluded | PASS |
| 30 clones + roamers: exactly 20 held, 20 Highlights | PASS |
| fought boss keeps it among 30 candidates | PASS |
| hidden boss loses it, shown it may return, budget holds | PASS |
| hook false = 0 outlines, true = back to 20 | PASS |
| pets (3 forced) all outlined with 30 clones around; pets lose theirs with the hook off | PASS |
| every outline sits on a boss or pet model (20 of 20, 0 stray) | PASS |
| carried boss (server GrantBoss) outlined, kept among 30 clones | PASS |
| label: icon is the power asset, fits for 25, 250, 2,500, 25,000, 100,000, 1,500,000, 9,999,999; icon square | PASS 14/14 |
Total BossOutline: 0 fails across the three parts. HudViews (edit) 287/0. Roam/a 30/0. CoreLoop/a 20/0. RelCarry/v1 12/0 on the rerun (the first run failed one SERVER setup row, "a rolling roamer beaten after the third drop", which passed on the rerun; the 11 client drawing rows passed both times). `tools/check_skin.py` 0 hits, `check_guard.py` 272 scripts 0 without the guard, `check_labels.py` 0 problems.

## Cost (measured, and what the measurement is worth)
- Studio ran this session at 15 fps (66.7 ms a frame, vsync/throttle bound), so frame time with 0 vs 20 outlines is identical to 0.01 ms in the hub with a carried boss + 30 clones and in zone 1 with 30 clones (66.66 vs 66.67; 66.65 vs 66.66). It says only that nothing spikes, not what a phone pays. `Stats` render CPU/GPU read 0 in Studio. NOT measured: GPU cost, MicroProfiler, any phone. The docs put the first Highlight at up to 1 ms GPU on mobile.
- CPU of the manager itself, measured: one pick with 69 candidates and 20 outlined = 0.14 ms, 4 a second = 0.56 ms per second of play; with the switch off 0.002 ms.
- UNVERIFIED on a phone: GPU cost of 20 outlines at full screen. Test plan: two-device checklist, a mid phone in zone 1 with the hook on vs off, watch frame time.

## On-screen checks for the orchestrator (cannot be judged by script)
1. Zone 1, stand 15 studs from the anchor, flip `HFB_BossOutline` (false/true) and compare: a clean black line around each roamer, no fill, nothing through walls (look at a boss behind the gate wall from the hub).
2. Carry a boss: outlined on the head; drop it: outlined on the ground; place it: placed bosses near the camera outlined, far ones not.
3. Own pets: outlined; stand where more than 20 bosses are in view: the farthest lose theirs without flicker as you turn.
4. Fight: the fought boss keeps its outline during wind-ups; check the line against the voxel look and bright zone floors.
5. World label over a roamer at phone size (device emulator 874x402) and desktop: fist at the digit height, left of the number, number still the band colour; a 6-7 digit boss (zone 4-6 high tiers, or Titan) keeps the number inside the plate. Compare with the HUD Power fist top left.
6. Photo helper `bosses` shot with the switch on.
