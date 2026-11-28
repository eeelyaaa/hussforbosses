# M3-F4-1 evidence: auras and attack effects (animator-vfx, 2026-11-27)
Spec: `requirements/m3-boss-motion-and-auras.md` sections 4, 5, 7, 8 and its "Interface (agreed)". Manager's words (decisions 2026-11-27): "big bosses should have effects when they attack. aura around them and stuff."

## Files
- `src/StarterPlayer/StarterPlayerScripts/Controllers/BossFx.lua` (new). `src/ReplicatedStorage/Skins/brickbrawl/Effects.lua`, `Skins/stub/Effects.lua` (new file, same keys; `stub/init.lua` line changed to require it).
- `studio/checks/BossFx.lua`; hooks `FxShow`, `FxQuality`, `FxTexture`, `FxReport` in `Shared/TestHooks.lua` and `team/test-hooks.md`.

## Ran (this agent, no Studio, no lock)
- `python tools/check_guard.py`: 86 scripts, 0 without the guard. `python tools/check_skin.py`: 0 hits (no colour literal or asset id outside Skins/). `python tools/check_streaming.py`: 0 unmarked lookups.
- Luau was not compiled here (no luau-analyze): **Function is UNVERIFIED until the wave gate syncs and runs `checks/BossFx.lua`.**

## Built
- Standing aura, tier 5 and 6 only: 6 / 12 orbiting Neon cubes (Anchored, no collide/query/touch, no shadow), a Disc ground-ring emitter, tier 6 rising sparks and a 3 s pulse. Colours from `Effects.tierFx` (golem override `creatureFx.z6_t6`), enrage recolours to `Effects.enrage` and doubles the ring rate.
- Attack effects, tier 4 and up: wind-up charge (Sphere inward on the striking group, Disc inward on the ground), impact (strike + tier cubes, shock Disc capped at 0.7 H or the model's `RingRadius` attribute, dust, star when `Effects.star` exists), last heart (x1.5, second shock 0.15 s later, cubes flash accent, tier 6 cubes swell on wind-up), enrage burst (once, on `enrageRoar` or `setHealth` at <= 30 percent), defeat burst plus confetti after 0.35 s with the cubes flying off. Cash cheer (any tier) from `BossMoves.cheer`.
- Budget: levels 0 to 3 by table (full 2/4/8, lite 4/any, emitters 3/4/5, particles 40/80/160, range 70/90/120, hit x 0.5/0.75/1); one 4 Hz selection (fighting boss first, then nearest; off screen after 0.75 s grace and beyond range are released); full-aura rates scaled together under the particle cap; frame-time governor (down below 1/40 s for 2 s, up above 1/55 s for 10 s, never above the start level; `HFB_FxQuality` pins). 16 pooled attack sets and pooled aura sets, parked unparented; no Debris, one Heartbeat.
- Phone hit cap 24 (`BossFx.counts` proves it for windup/impact/lastHeart/enrage; defeat celebration cap 60).

## Scripted check (`studio/checks/BossFx.lua`), what it proves when run
skins carry the same Effects keys; aura on exactly tiers 5 and 6; tier 3 no attack effect, tier 4 yes and no standing aura; no Light/Highlight/Beam/Trail, LightEmission 0, parts anchored; budgets at levels 1 to 3 with 20 and with 6 aura bosses; range (60 yes, 85 no at phone; 140 no on desktop; behind camera no); governor down, up, ceiling, pin; Emit counts; 40 plays reuse at most 16 sets and all return; cheer; removal and AncestryChanged leave FxClient empty; `destroy()` removes the folder.

## On-screen list for the orchestrator (all UNVERIFIED until looked at; save to `verification/m3-51-fx-looks/`)
1. `HFB_FxTexture = empty` on the review line: does `Texture = ""` draw a hard square? If it draws nothing or a soft sprite, the white square upload (`Effects.square`, manager-todo Q-FX2) is needed. Then `square`.
2. `HFB_FxShow = z5_t5:aura` and `z6_t6:aura`: Disc ring flat on the ground, Surface-only, cubes orbiting at 0.5 H and the tier 6 pulse; from the fight camera angle and from 60 studs. If the Disc is not horizontal, fallback in the requirement (eight attachments).
3. `FxShow = z4_t4:windup`, `impact`, `lastHeart`, `enrage`, `defeat` (and z5, z6): reads inside 0.45 s from the fight camera, nothing over the Huss button, ring unobstructed; the shock stays inside the pad ring.
4. `HFB_FxQuality = 1` with 8 aura bosses in view: read `HFB_FxReport` (particles <= 40, emitters <= 3 per boss), frame time on the phone emulator.
5. A real fight on z5/z6: fight camera, charge on the striking fist, cash cheer on collect.

## Gate run 2026-11-28 (scripter-gate1)
BossFx: 1 FAIL (level 0 aura off) then crash: Controllers/BossFx.lua:921 `for rec in pairs(tracked)` (iterates models; needs `for _, rec in`). Rows after line 172 not run.

## Fix run 2026-11-28 (animator-fix1; studio lock; edit mode `require(DevSync:Clone()).run("checks/BossFx.lua")` after swapping in the module)
- Code: `BossFx.step` iterated `tracked` (model -> rec) with `for rec in pairs(...)`: fixed to `for _, rec in pairs(tracked)`. Every other `pairs` loop in the file read: none of the same kind.
- Check faults (fixed in `studio/checks/BossFx.lua`, each confirmed against the code first): `level 0` counted the two attack sets still busy from section 1 (no `step` had returned them), so the row now counts aura parts; section 4 never removed its `near` boss (13 parts, and the wrong counts in setHealth, removal, fresh-aura and world-removal rows); 7b ran while ten impact sets were still busy (it now waits 1.5 s and steps first).
- Built, both cheap: **footfall dust** on BossMoves `walk`/`step` (tier >= 4, within 50 studs of the camera, 2 grey cubes a contact, phone every second contact, level 0 none) and **tier 1-3 strike cubes** on attack/lastHeart `impact` (4, phone 3, level 0 none, the striking part's own colour). One shared dust emitter part and four strike emitter parts in turn, moved to each spot (the particles are world-space), parented to FxClient only while particles live; no new skin keys. Phone cost: at most 12 walkers x 2 cubes every second contact (about 24 live at 0.4 s life with 12 walkers), 3 cubes per tier 1-3 hit.
- Result: **72 PASS / 0 FAIL** (the first run of the fixed module gave 68 / 4, all four from the `near` leak). New rows: strike cubes 4 desktop / 3 phone / 0 at level 0, no attack set used; dust 0 for tier 2, 8 for 4 steps on desktop, 4 on phone, 0 at 60 studs; both emitters gone from FxClient once their particles end. After the run: no FxClient, no BossFxCheck, 0 HFB_ attributes.
- Numbers for the two new pieces sit as defaults in `Controllers/BossFx.lua` (`STEP_DUST`, `STRIKE_CUBES`; read from `Config.BossFx` if it carries those keys): the tech-lead owns that file's shape (asked on the board).
On-screen additions for the orchestrator: 6. `HFB_FxShow = z4_t4:walk` and `z6_t6:walk` on the review line: a little grey dust at each foot contact, under the feet, gone in about 0.4 s. 7. A tier 1-3 fight (z2_t2): 4 cubes in the tail tip's colour at the sting's impact, nothing else.
