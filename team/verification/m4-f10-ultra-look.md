# M4-F10-3 evidence: the Titan look (animator-titan, 2026-11-28)
Spec: TEAM CALL M3-R4 (`requirements/m3-replan.md`), `requirements/m3-boss-motion-and-auras.md` (aura + phone budget), `verification/m4-f10-events-server.md` "For M4-F10-3". Manager's words: "events in game like ultra rare bosses spawning", "big bosses should have effects when they attack. aura around them and stuff."

## Built
- `Controllers/BossFx.lua`: a model with `Variant = "titan"` is tier 6 for effects whatever its creature's tier.
  - Standing aura, roaming Titan (model has `RoamerId`): 16 orbiting cubes (x1.3 size, radius 0.62 H, 4 s period), ring 18/s, sparks 9/s, pulse every 2 s (8/12/16 by level), range x1.4. Stronger than tier 6 (12 cubes, ring 12/s). Priority in the aura budget: the fought boss, then a roaming Titan, then nearest. The 2-aura phone budget (particles 40, emitters 3) still holds: full-aura rates scale down together.
  - Placed Titan (no `RoamerId`): 8 cubes, ring 6/s, no sparks, no pulse.
  - Tint: part colours 22 percent toward `Effects.titan.tint`, originals restored on remove (pooled models).
  - Defeat burst bigger (34 cubes + 28 shock + confetti, second shock 0.2 s later; phone capped at 60). Hits use tier 6 counts (phone 24 cap).
  - Arrival (`BossFx.arrive`, armed by a `titanHere` announcement, plays when that Titan is drawn within 20 s; none for a late joiner): slam ring in two waves, 20 rising cubes, sky beam of 10 stacked Neon blocks 90 studs high (phone 5, level 0 three, 3 studs wide, tapering). Ends in 1.35 s; one pooled attack set + one pooled beam set. Phone arrival particles 13+9+10 = 32 at most. Feel hook: `Feel.play("titanArrive", {at})` within 80 studs only if `Config.Feel.EVENTS.titanArrive` exists (pcall).
  - New API: `BossFx.setVariant`, `BossFx.applyVariant/applyTint`, `BossFx.arrive`; `BossFx.counts(kind, tier, lvl, titan?)`; `stats()` adds `titans`, `titansFull`, `arrivals`.
- `Config/BossFx.lua` `TITAN` table (all numbers). `Skins/brickbrawl/Effects.lua` + `Skins/stub/Effects.lua`: `titan = { main, accent, tint }` (gold-white: arrowYellow + white; stub greys).
- Hooks: `HFB_FxShow = <id>:titanArrive | titanAura | titanDefeat` (makes that boss a Titan by setting `Variant`); `Shared/TestHooks.lua` doc and `team/test-hooks.md` updated.
- `studio/checks/BossFx.lua` section 9 (Titan rows): skin keys, tier-4 creature gets aura only as Titan, cube count, tint and restore, stronger than tier 6, phone priority + budget, range 85 studs, placed Titan modest, defeat/hit counts, arrival at levels 0 to 3 (busy set, beam blocks, gone after 1.6 s), FxShow hook, cleanup.

## Scans (this agent)
`check_guard.py` 129/0, `check_skin.py` 0 hits, `check_streaming.py` 0 unmarked. Luau not compiled locally.

## Studio run
**UNVERIFIED: no Studio run.** Queued on the `studio` lock for about 45 minutes (holder scripter-perfgate renewed its lease); the queue entry was withdrawn. Nothing ran: the Titan code, the new `studio/checks/BossFx.lua` section 9 and the arrival were never executed (no Luau compile here either).
Wave gate to run: sync, then `require(game.ServerStorage.DevSync:Clone()).run("checks/BossFx.lua")`; expect the earlier 72 PASS plus the section 9 rows (about 30), 0 FAIL. Afterwards clear HFB_ attributes (`TestHooks.clearAll`) and check FxClient is gone.

## Patches for the orchestrator (files I do not own)
1. `Controllers/Base.lua` `showPlaced`, right after `local model = BossVisuals.make(...)` / `if not model then return end` (placed Titan keeps the modest aura and tint; its scale stays at the plot's MAX_HEIGHT):
```lua
if data.variant == "titan" then
	model:SetAttribute("Variant", "titan")
	local okF, Fx = pcall(require, script.Parent.BossFx)
	if okF then pcall(Fx.add, model) end
end
```
   `Controllers/Carry.lua` lines 142 and 183 (after each `BossVisuals.make`): the same with `p.variant` / the carry state's variant (optional, a carried Titan then shows tint + the modest aura; BossFx removes it when the model leaves the world).
2. `Controllers/BossVisuals.lua`: nothing required (1.3 scale, "TITAN <name>" tag, `Variant` attribute already there). Optional, tag chip in the Titan gold: in `buildTag` after `local word = ...`, `if rec.v == "titan" then chipColor = Skin.need("Effects.titan").main end` and use it for `chip.BackgroundColor3` and the dot.
3. `Config/Feel.lua` `EVENTS` row (not added; BossFx skips Feel when absent): `titanArrive = { trauma = 0.5, punch = { pos = -0.3, up = 0.1, pitch = 0, roll = 0, dur = 0.4 }, haptic = { strength = 0.6, dur = 0.15, kind = "GameplayExplosion" } }`. Audio: a Titan arrival sting (hand to the audio-specialist: low boom + rising shimmer, 1.3 s).

## On-screen list (UNVERIFIED until looked at; save to `verification/m4-f10-ultra-look/`)
1. `HFB_EventStart = titan,now=1` (or `HFB_FxShow = z6_t6:titanArrive` near a z6_t6): slam rings, rising cubes and the sky beam, readable from the zone gate, over inside 1.5 s, nothing over the Huss button.
2. `HFB_FxShow = z4_t4:titanAura`, `z6_t6:titanAura`: gold-white aura clearly bigger than the plain z6_t6 aura; model tint reads as gold, still the same creature.
3. Phone emulator (`HFB_FxQuality = 1`): Titan + several tier 6 bosses in view; read `HFB_FxReport` (particles <= 40) and frame time; the Titan keeps its aura.
4. `HFB_FxShow = z6_t6:titanDefeat`: bigger burst than `z6_t6:defeat`.
5. A placed Titan on a base pad (after the Base patch): modest aura, tinted.
