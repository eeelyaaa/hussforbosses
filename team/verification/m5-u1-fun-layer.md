# M5-U-1: the fun layer (Kit motion kit, HUD, counters, toasts, badges)

Owner: gui-designer (`gui-u1`, sonnet), 2026-11-28. Spec: `requirements/m5-fun-ui.md` sections 2 and 3.1, 4.2, 5, 6.
Code written and re-read for syntax and block balance; nothing was run in Studio (wave 1 rule: only Z-1 holds the lock).
Every pass/fail below is therefore UNVERIFIED until G1 runs the checks.

## What changed
| File | Change |
|---|---|
| `Shared/Config/UiFun.lua` (new) | every number of the fun layer (open, press, counts, bump, bar, tab, attention, badge, burst, fly, celebrate, counter plates 38 / 24 / 44, number sizes 34 / 26 / 24, toasts, icon fallbacks, `REBIRTH.STAR`) |
| `Ui/Kit.lua` | the whole motion kit (below); `Kit.Button` squash press + wobble + gamepad pop + `PressTween`; `Kit.Counter` takes height / icon / overlap; `Kit.Badge` 22 px with ctl; `Kit.ProgressBar.set(f, text, animate)` shine; `Kit.TabBar` pop, tab sound, `(key, dir)`; `Kit.Icon` fallback |
| `Ui/Hud.lua` | `Hud.modal` plays `Kit.openPop` only on closed -> open (a `refresh()` rebuild appears at rest), `Kit.closePop` on close (stack change immediate, frame gone after 0.12 s, reopen during a close destroys the leaving frame); tiles stagger in once per build, icons tilt -4 and 0 while pressed; `Hud.badge(name, text, fill, still)` (22 px "!", appear on off -> on, hop on the 3.0 s beat, goes with a shrink); `Hud.topLayer()`; `Hud.start` hands Reduced motion to the Kit; calls `Ui/FunShow` |
| `Ui/Counters.lua` | plates 38 / number 24 / icon 44 over the edge by 10; rises roll with `Kit.countTo` + `Kit.bump`, a rise a flyer carries waits for the first landing, falls count down in 0.25 s with a 3 px shake and no pop; `popCash` also flies six coins (`coins == false` turns it off) |
| `Ui/Toasts.lua` | pop in 0.9 -> 1 Back Out, out in 0.12 s, a warn toast shakes its text; reduced: at once |
| `Ui/Alerts.lua` | passes `still` for Rebirth after its screen opened once (it stops hopping, stays lit) |
| `Ui/FunShow.lua` (new) | the test hook `HFB_FunShow` (client): plays one moment, last frame stays 3 s |
| `Shared/TestHooks.lua`, `team/test-hooks.md` | one new line each: `FunShow` (the hook list had to carry it; the gate owner may move it) |
| `Skins/brickbrawl/Icons.lua`, `Skins/stub/Icons.lua` | keys `crown chestClosed chestOpen rewards group invite counter bossBag` = 0 (not uploaded) |
| `studio/checks/UiFun.lua` (new) | rows A1 to A12, A15 (below); `studio/checks/HudViews.lua`: the plate-height row now reads `Config.UiFun.COUNTER.H` (38) |

### Kit primitives (all P1 and the P2-only ones, because Kit freezes)
`Kit.setReduced / reduced / setReducedSource / refreshReduced / onReduced / forceMotion / motionLive / motionStats`; `scaleChild`; `popScale` (clamped 0.85..1.25), `shake`, `slam`, `tilt` (stickers 8, cards 3, refuses text wells and body text), `stagger(items, step, max, delay0)`, `dropIn`, `openPop`, `closePop`, `swap`; `countTo`, `bump`, `nowNext`; `ProgressBar.set(..., animate)`; `TabBar.select`; `attention(obj, priority, opts)` (pulse or `mode = "hop"`), `attentionOwner`; `Badge` + `badgeAppear / badgeHop / badgeStop / badgeHopping / badgeGoes`; `burst` (pool 32), `fly` (pool 12), `warmPools`; `celebrate` (queue of one, tap after 0.6 s, `reveal`, `hold = math.huge`); `cornerIcon`, `stamp`, `Pips`, `SaveBar`, `outlineLabel`, `contrast`, `setTopLayer`. Sound kinds emitted through `Kit.emitSound`: `tab tick pop badge fly celebrate stamp reveal` (plus the existing ones); keys per `m5-sound-map.md` are the audio-specialist's branch in `Audio.kitSound` (an unknown kind is ignored today).

### Cost
No `RenderStepped` / `Heartbeat` / `while` in any file of this task (UiFun scans the sources for it). Idle loops are `TweenService` tweens with `RepeatCount -1`: at most one pulse (`attention`) and six badge hops. A count-up runs a `NumberValue.Changed` handler for the roll only (<= 0.8 s). `Kit.motionStats()` = `{ started, running, pulses, hops, countUps, perFrame (always 0), burstPool, flyPool, burstsLive, flyersLive }`.

## Deviations (each is a TEAM CALL in `decisions.md`, M5-U1-1 to 5)
- Outside play the Kit is "reduced" so the existing edit-mode checks read end states (M5-U1-1).
- Toasts do not rise 16 px (list layout owns Position) (M5-U1-3).
- NOW -> NEXT slides a ghost label (M5-U1-4).
- Kit.Counter's default stays 32 / 36 / 8 (skin); only Ui/Counters passes 38 / 44 / 10 (M5-U1-2).
- Not built here by design: the Huss button's breathing ring (P2, `Ui/HussButton.lua`), the boost chip (RU-1), every screen's own layout (UF-1, UF-2, RU-1, T-2, ZC-1). They call the Kit pieces above.
- `Hud.modal`'s stagger covers the body's direct children; a screen that builds its list in a child frame (not directly in the body) gets no row stagger until it calls `Kit.stagger` on its rows (UF-2's job, listed in its brief).

## G1 runs and expected result (one sync first)
| Run | Mode | Expect |
|---|---|---|
| `checks/UiFun.lua` | edit mode | structural rows (source scan, A1 on HUD + five screens, A15 at four sizes, pools) PASS; the timing rows print `UNVERIFIED` if tweens do not advance in edit mode (the probe line says so) |
| `checks/UiFun.lua` | a play-mode batch (stand-in profile, `GateRun` norm) | A2, A3, A4, A5, A6, A7, A8, A9, A10, A11, A12 PASS; `UiFun: PASS` with 0 UNVERIFIED |
| `checks/HudViews.lua`, `UiKit.lua`, `UiLook.lua`, `TextFit.lua` (529 / 0), `ScreensA/B/C/Up/Pets/Event`, `ShopClient`, `Alerts` | edit mode | unchanged counts: motion is off outside play, so only the plate height (38) and the 6 px lower tile row differ; watch HudViews at 640 x 300 (tile row, fight plate under the taller counters) and TextFit's counter number (24) |
Repo scans (run): `check_guard` 1 file without the guard, `studio/checks/ZoneWalk.lua` (Z-1's, not mine); `check_skin` 0 hits, 1 file that does not lex (`Skins/stub/init.lua` line 63, not touched by this task); `check_streaming`, `check_labels`, `check_nosteal`, `check_assets` clean.

## On-screen list for the orchestrator (phone emulator 874 x 402, then 640 x 300, then 1920 x 1080)
Set `workspace:SetAttribute("HFB_FunShow", "<value>")` (set it to "" between runs, or a different value; the same value twice does not fire). Values: `open` (panel pops from low and small with Back Out, four rows arrive one after another, closes itself after 3 s with a quick shrink), `press` (three buttons: squash on press, bounce on release, a tiny wobble on mouse hover), `gain` (six coins fly to the cash tile, tile bumps, number rolls up after the first landing), `spend` (cash counts down, number shakes), `bump`, `bar` (fill + shine, pop when full), `numbers` (NOW -> NEXT swap with a slam, a big number rolling with ticks), `max` (blue MAX tag, crown fallback = the trophy icon, big burst), `badge` ("!" on UPGRADES and REBIRTH appear with a pop and hop together about every 3 s), `attention` (only the green HERO button pulses; at 3 s the white RING one starts), `burst`, `rebirth` (star card, multiplier counts 1.0 -> 2.0, blue and white burst), `reveal` (grey square shakes, then the portrait slams in on the Epic tier colour, EPIC in the big well), `celebrate`, `toast`, `reduced` (Reduced motion on for 6 s: run any other value inside the window; nothing bounces, flies or pulses; sounds stay).
Look for: counters visibly bigger than `m3-w6-look/phone-hud.jpg` and still clear of the top bar at 640 x 300; no text cut during an open; the tab bar's slide; the badge hop every 3 s not nagging (manager's call); the open at 0.18 s snappy or slow (manager's call).

## UNVERIFIED
Everything above (nothing was run). Specific risks to read on the first run:
1. `TweenInfo` `DelayTime` with `RepeatCount -1` and `Reverses`: the badge hop and the Rewards bounce assume the delay applies before every cycle (spec 2.5); if it only applies once the hop will repeat every 0.24 s: fix is a `task.delay` loop per cycle, one line in `Kit.badgeHop` / `arbitrate`.
2. `GuiService.ReducedMotionEnabled` is read through a pcall; if the property does not exist the engine default is simply "off".
3. `UIScale` and a Back Out tween on a panel anchored at the centre: the 0.85 start should grow from the centre; if it grows from a corner, `Kit.openPop` needs the panel's `AnchorPoint` applied to the UIScale pivot (UIScale scales about the centre of the element in current engines).
4. The icons `crown`, `chestClosed`, `chestOpen`, `rewards`, `group`, `invite`, `counter`, `bossBag` are NOT uploaded (id 0): the MAX tag shows the trophy, the chests show the stand-in square until the uploader fills the ids in both `Icons.lua` files and `team/assets.md`.
5. Sounds: `Kit.emitSound` kinds are emitted; nothing plays until `Audio.kitSound` gains the branches (S-task / audio-specialist).

## Patches wanted in others' files (for G1)
None required. Optional for the audio-specialist: `Controllers/Audio.kitSound` branches for `tab tick pop badge fly celebrate stamp reveal` (tick: `cash_tick` when `obj:GetAttribute("TickCash")` is true, else `ui_count`).
