# M5 A-2: the "fun UI" spec (G4)

Owner: art-director (`art-a2`, fable), 2026-11-28. Paper only: nothing was run in Studio.
Source, the manager's words (`decisions.md`, 2026-11-28): "UIs need to be more fun. yes they're functional, but not as
fun"; "rebirth, shop, icons should all show little exclamation mark if there is something that has need for action";
"things that pop up on screen on UI" (zone entry); "a more in depth tutorial on first join where screen goes darker
and arrow appears". Standing rules: studs on every UI element, text in clean wells (P4), only real models and
generated icons, no flat dark-card look.

Builders: **M5-U-1** (Kit, Hud, Counters, Toasts, Alerts) builds everything marked **P1**, and that includes every
Kit primitive in section 2, because Kit is frozen after wave 1. **P2** = the screen passes (UF-1, UF-2, RU-1, T-2,
ZC-1, the fight UI task). **P3** = wave 5 polish (FX-2), only if time allows.

All sizes are design px in the 874 x 402 frame. Durations in seconds. Easing = `Enum.EasingStyle` / direction.
Colours are token names from `Skins/<skin>/Tokens.lua` (`C.<name>`); hex given for reading only, **no hex in code**.
Numbers below live in a new `Shared/Config/UiFun.lua` (auto-loaded by `Config/init.lua`, no edit there), read as
`Config.UiFun`; no new Tokens key is needed for P1.

---

## 1. Diagnosis: why it reads functional, not fun

Looked at: `verification/m5-manager-playtest/rebirth-screen.png`, `after-pets-screen.jpg`,
`after-hud-badge-pets-icon.jpg`, `m3-w4-look/upgrades-screen.jpg`, `m3-w6-look/phone-hud.jpg`, the kit boards, and the
three scouted games' shop frames (`vault/observations/assets/2026-11-26-*`).

| # | What the captures show | What the fun games do instead (principle, unverified scout notes) | Fixed by |
|---|---|---|---|
| D1 | Nothing moves. `Hud.modal` builds the panel in place; `Kit.Button` snaps between states; counters set their text | Everything arrives with a pop and answers a press | 2.1 to 2.4 |
| D2 | **The biggest thing on Upgrades and Rebirth is a disabled grey button** (three grey `$150 / $100 / $300` in a column; a grey REBIRTH under `POWER 94 / 10M`). The screen's hero says "no" | The hero is the reward: a huge number and a picture; the price is a bright tag | 3.2, 3.5 |
| D3 | Rows are white rectangles with 14 px mixed-case text. `Power per punch x1.00 -> x1.35` is the most exciting fact on the screen and it is the smallest | "+150K SPEED" in the biggest type on the card | 3.2, 4.2 |
| D4 | Numbers are small and flat: HUD counters 18 px in a 32 px plate, level as an ink bar with no fill | Chunky outlined numbers, coloured per stat | 3.1, 4.2 |
| D5 | No celebration in the UI: a buy changes a number. The Feel layer throws confetti at the avatar, behind the open panel | A burst on the thing you bought, coins flying to the counter | 2.6, 2.7, 3.x |
| D6 | Every screen is the same rectangle: blue strip, X, white boxes. Nothing breaks the frame, nothing is tilted, no screen has its own picture | A big icon hanging off the header corner, tilted stickers, a colour per screen | 3.x, 4.1 |
| D7 | Pets: the picture is 96 px in a pale box, the benefit ("2x POWER") is a 16 px title, and the two buttons (OWNED gold, FOLLOWING blue) are the loudest things. Gold means Robux in this game; OWNED must not be gold | The item pictured big, its benefit as a sticker on the picture | 3.3 |
| D8 | Rebirth is three paragraphs. The reward (x2 Power) is one line of 14 px body text | The multiplier is the headline | 3.5 |
| D9 | The HUD tiles are static; the badge appears without a sound or a hop | Badges hop; the main action breathes | 2.5, 3.1 |

What already works and stays: one stud grid, text wells, ink outlines, the lip, Montserrat Black, the icon set, the
palette jobs. This spec adds motion, scale and placement. It adds **no new colour**.

### Where this goes past the approved style guide (said once; each is a TEAM CALL in `decisions.md`)
| Guide rule | What this spec does | Why |
|---|---|---|
| Motion: "One pulsing thing on screen at a time"; Never: "More than one thing pulsing" | One continuous pulse at a time, enforced by an arbiter (2.5). Badges do not pulse: they hop once every 3.0 s, all on the same beat | The manager asked for a "!" on several tiles at once; a shared beat reads as one thing. m5-design section 6's "slow pulse (1.2 s)" becomes this hop |
| Counter plates 32 px, number 18 px | HUD counters 38 px, number 24 px, icon 44 px (3.1) | D4. Three Config numbers to undo |
| Never: "soft glows" (and T-2's "soft-edged hole", the brief's "breathing glow") | The Huss button's "glow" is a hard white ring that breathes (3.1). The tutorial hole has three hard steps, not a blur (3.10) | Keeps the no-glow rule and still gives both effects |
| Rebirth: gold star "only in the YOU GET line's words" | The star icon also appears in the rebirth **celebration card** after the rebirth (3.5), never on the button or header | It is the thing the player just won. One line to switch to the Rebirth arrows: `Config.UiFun.REBIRTH.STAR = false` |
| Palette: "nothing that warns is red" vs m5-design 1.7 (wind-up is red) | The wind-up ring and strike line use `C.band.brutal` (#FF4B4B), not `hussRed`: a Huss-red ring on the Huss-red button cannot be seen (3.7) | The designer's call stands; the token differs so it reads |
| Type sizes stop at 22 | Two number sizes above it: 26 and 34 (4.2) | D3, D4 |

Nothing here uses a tier colour on a button, a gradient, a blur, a see-through panel, a timer or "% off" on an offer,
a second font, or italic type.

---

## 2. The motion kit (`Ui/Kit.lua`, all P1, built by U-1)

### 2.0 Rules for every primitive
- **Reduced motion.** `Kit.setReduced(on: boolean)` / `Kit.reduced(): boolean`. Default `GuiService.ReducedMotionEnabled`.
  `Hud.start` sets it from `Feel.options().reducedMotion` and again from `Settings.onChange`. With it on, every
  primitive goes straight to its end state: no scale, no slide, no rotation, no loop, no burst, no flyers. Sounds and
  colour-state changes still happen. Each row below has a "Reduced" column.
- **Cost.** No `RenderStepped`, `Heartbeat` or `while` loop for any idle state. Idle loops are one `TweenService`
  tween with `RepeatCount = -1` on a `UIScale` (or `Position`). Limits, checked by `Kit.motionStats()`:
  at most **1** pulse tween, **6** badge hop tweens, **0** Lua callbacks per frame at rest. Transient effects may run
  a `NumberValue.Changed` handler for at most 0.6 s (count-up). Pools made once: 32 burst squares, 12 flyers.
  No instance is created per frame. A burst on touch devices (`not Kit.isMouse()`) uses `BURST_TOUCH = 0.5` x count.
- **UIScale names.** Each primitive owns one child `UIScale` by name so they never fight: `Pop` (exists), `Open`,
  `Pulse`, `Hop`. They multiply. A squash never goes past 1.25 or under 0.85 (style guide).
- **Text stays put.** No primitive changes a TextLabel's `TextSize` or a well's size; TextFit must still pass.
- **Sound.** Primitives call `Kit.emitSound(kind, obj)` with the kinds in section 5. No primitive plays audio itself.

### 2.1 Open and close (`Kit.openPop`, `Kit.closePop`; wired once in `Hud.modal`)
| | Value | Reduced |
|---|---|---|
| Open, panel | `Open` UIScale 0.85 -> 1.0 and Position +12 px low -> rest, **0.18 s, Back Out** (overshoot peaks about 1.02) | appears at rest |
| Open, dim | `BackgroundTransparency` 1 -> `1 - U.dimAlpha`, 0.12 s Linear | set at once |
| Open, content | `Kit.stagger(items)`: each direct child of the body (rows, cards, wells), in layout order: from `Pop` 0.90 and 8 px low, **0.12 s Back Out**, each **0.03 s** after the last; items past the 8th start with the 8th. Whole open is done by 0.45 s | none |
| Close | `Open` 1.0 -> 0.9, **0.12 s, Quad In**, dim to 1 in 0.12 s, then destroy | destroyed at once |
- `Hud.modal`: play the open **only on the closed -> open change**. `m.refresh()` rebuilds the frame (`build()`);
  a rebuild must appear at rest with no animation and no stagger. `m.close()` keeps `m.opened = false` and the stack
  change immediate (so a second open is not blocked) and destroys the frame after the 0.12 s; opening the same modal
  during its close cancels the close.
- The header icon (3.x "corner icon") drops in last: `Pop` 1.25 -> 1.0, 0.12 s Quad Out, at 0.10 s.

### 2.2 Button press (inside `Kit.Button`; every button gets it, no opt-in)
`refresh()` now tweens to a pose instead of setting `face.Position`. Poses are on `face` only (`root` keeps the layout
cell, `lip` never moves except its existing enabled/disabled position).
| State | `face.Size` | `face.Position` | Time, easing | Reduced |
|---|---|---|---|---|
| Rest | `(1,0,1,0)` | `(0,0,0,0)` | | same |
| Hover (mouse) | rest | `(0,0,0,-1)` + one wobble: `face.Rotation` 0 -> -2 -> 2 -> 0, 0.06 s each, Sine | 0.18 s | lift only |
| Gamepad selection gained | rest | rest + the same wobble + `Kit.popScale(root, 1.04, 0.05, 0.08)` | | none |
| Pressed | `(1.04,0,0.94,0)` | `(-0.02,0,0.06,U.pressedDropPx)` (wider, shorter, 4 px down: the lip shows 1 px) | **0.06 s, Quad Out** | Position `(0,0,0,4)` only, set at once |
| Released, step 1 | `(0.97,0,1.06,0)` | `(0.015,0,-0.06,0)` | **0.07 s, Quad Out** | skip |
| Released, step 2 | rest | rest | **0.12 s, Back Out** | set at once |
| Disabled tap | unchanged: `Kit.shake(face, 6, 2)` + `refuse` | | | no shake; sound only |
- Fill changes (hover lighten, pressed x0.9) stay instant.
- A release inside 0.06 s of the press still plays press then release (queue, do not skip): a quick tap must squash.
- Attribute `face:SetAttribute("PressTween", true)` on every button (the check reads it).

### 2.3 Numbers
| Primitive | Does | Values | Reduced |
|---|---|---|---|
| `Kit.countTo(label, from, to, opts)` | Rolls a number. `opts.fmt(n) -> string` (default `Counters.short`), `opts.dur` | 0.4 s Quad Out on a `NumberValue`; the text is written only when the formatted string changes; `Kit.popScale(label, 1.12, 0.05, 0.10)` at the start; emits `tick` at most 6 times, evenly spaced, when `opts.tick` is true | text set at once |
| `Kit.bump(plate, big?)` | A stat tile answers a gain | `Kit.popScale(plate, big and 1.2 or 1.1, 0.06, 0.10)`; fill -> `Kit.lighten(fill, 0.25)` for 0.10 s then back (set, not tweened); the icon child: `Rotation` -12 -> 0, 0.2 s Back Out. At most one bump per plate per 0.10 s | fill flash only |
| `Kit.slam(obj)` | A big number or a stamp lands | `Pop` 1.6 -> 1.0, **0.10 s Quad In**, then `Kit.shake(obj, 4, 1)` | appears at rest |
| `Kit.nowNext(parent, p)` | The "NOW -> NEXT" block (3.2). `p = { now, next, color, size }` | NOW in `TYPE.big` (26) plain ink on the well (no transparency: nothing in the UI is see-through); an arrow glyph (the `upgrade` icon rotated 90 deg, 20 px); NEXT in `TYPE.big` in `p.color` with the ink outline. `set(now, next, animate)`: with `animate`, NEXT slides left onto NOW in 0.15 s Quad In, NOW's text becomes it with `Kit.slam`, the new NEXT pops in (`Pop` 0.85 -> 1, 0.12 s Back Out) | texts set at once |

### 2.4 Bars, tabs, lists
| Primitive | Values | Reduced |
|---|---|---|
| `ProgressBar.set(f, text, animate)` | With `animate`: `bar.Size` tweens **0.25 s Quad Out**. When it ends and `f` grew: a **shine**, one opaque frame 14 px wide, full bar height + 8, `Rotation = 20`, colour `Kit.lighten(fill, 0.25)`, inside the bar (`bar.ClipsDescendants = true`), from x = -20 px to bar width + 20 in **0.35 s Linear**, then hidden. Never loops. At `f >= 1`: `Kit.popScale(back, 1.08, 0.06, 0.12)` and emit `pop` | size set at once, no shine |
| `TabBar.select(key)` | The chosen tab: `Kit.popScale(root, 1.06, 0.05, 0.10)`; emit `tab`. `Kit.swap(body, dir)`: the new content starts 16 px to the side the tab is on and slides to rest in **0.12 s Quad Out** (no fade) | no slide |
| `Kit.stagger(items, step?, max?)` | As 2.1 (`step` 0.03, `max` 8). Also used when a ScrollList is first filled. Never on a refresh | none |
| `Kit.tilt(obj, deg)` | Sets `Rotation` (stickers, ribbons, corner icons). Limits: stickers and ribbons at most 8 deg, cards at most 3 deg, **never a text well or body text** | same (static) |

### 2.5 Attention: one pulse, and the badge hop
- `Kit.attention(obj, priority) -> release()`. Only the highest-priority live claim runs: `Pulse` UIScale 1.0 <-> 1.06,
  **0.8 s, Sine InOut**, reverses, repeats. The others sit at 1.0. When the owner releases, the next takes over.
  | Priority | Claimed by |
  |---|---|
  | 100 | the tutorial's arrow (it bounces instead, 3.10) |
  | 90 | the last heart in a fight (3.7) |
  | 80 | a CLAIM button (rewards, tutorial done, offline Collect) |
  | 60 | an open modal's one hero button, **only when it is enabled** (Upgrades: the first affordable row's price button; Rebirth: REBIRTH when ready; Shop: none, a Robux button never pulses) |
  | 20 | the Huss button's breathing ring (3.1) |
  Reduced: nothing pulses.
- `Kit.Badge` gains `appear()` and `hop`:
  | | Values | Reduced |
  |---|---|---|
  | Appears | `Pop` 0 -> 1.25 -> 1.0 (0.10 s Quad Out, 0.10 s Quad In), `Rotation` 0 -> 12 (stays tilted 12 deg), emit `badge` | shown, tilted |
  | Hop | `Hop`: Position y -4 px and back, 0.12 s Quad Out each way, **every 3.0 s**, started at `3.0 - (os.clock() % 3.0)` so every badge hops on the same beat. One tween per badge (`RepeatCount -1`, `Reverses`, `DelayTime 2.76`) | none |
  | Rebirth's badge | hops until the Rebirth screen is opened once this session, then stays lit and still (m5-design section 6) | |
  | Goes | `Pop` 1 -> 0, 0.08 s Quad In | hidden |
  The badge keeps the kit's square plate (radius 4): the Huss button is the only round thing (m5-design says "circle";
  the style guide wins). Size 22 x 22, "!" in 16 px Black white with the ink outline, top-right of the tile, 6 px
  outside the tile's corner.

### 2.6 Burst (`Kit.burst(root, at, p)`)
Hard squares from the pool, in `root` (the modal's frame or the HUD layer), ZIndex above the panel.
`p = { count, colors = {Color3...}, spread }`. Each square: 6 to 10 px, opaque, 1 px ink `UIStroke`, starts at `at`,
flies to a random point on a ring 0.5 to 1.0 x `spread` away with +20 px of fall added, `Rotation` +/- 180, `Size` to
0 in the last third; **0.45 s Quad Out**. Counts: `small` 8, `buy` 14, `big` 24 (x 0.5 on touch). Reduced: nothing.

### 2.7 Fly to a tile (`Kit.fly(root, p)`)
`p = { icon = key, from = Vector2 (design px in root), to = GuiObject, count, onLand }`. `count` icons (20 px, at most
8) start within 18 px of `from`, 0.04 s apart, each **0.35 s Quad In** to the centre of `to`; each landing calls
`Kit.bump(to)`; `onLand` runs at the first landing (start the count-up there). Emits `fly` once at the start.
`Counters.popPower / popCash` keep their "+N" text flyer and add this for cash rewards of a claim (count 6).
Reduced: no flyers; `onLand` at once.

### 2.8 Celebration card (`Kit.celebrate(p) -> { close }`)
One shared card for every reward moment (3.9), in the HUD's top layer, one at a time (a second waits).
`p = { ribbon, title, big, bigColor, sub, icon | portrait, fill, burst = { colors }, hold, onClose }`.
| Part | Look |
|---|---|
| Card | 300 x 210, centred at 45 percent of the screen height, `Kit.Panel` (grey, studs, 3 px ink, hard shadow), no header, no close button: tap anywhere on it after 0.6 s closes it; else it leaves after `hold` (default 2.2 s) |
| Picture | 112 x 112 well at top centre, overlapping the card's top edge by 36 px, fill `p.fill` (a tier colour for a boss, `petCard` for a pet, white else), the icon or portrait at 96 px |
| Ribbon | a `Kit.Tag` 26 px tall, `plateBlue`, white outlined 14 px caps, tilted -6 deg, top-left corner of the picture, 8 px outside |
| Title | `TYPE.title` 22, white outlined, on the studs, `Kit.strongStroke` |
| Big number | `TYPE.hero` 34, `p.bigColor` with the ink outline, in a white text well 220 x 46 (ink text if the colour fails 4.5:1 on white: use the outlined white-on-`bigColor` well instead, fill = `bigColor`) |
| Sub | 14 px Bold ink in the same well, one line |
Motion: card `Kit.openPop`; picture `Kit.slam` at 0.08 s; `Kit.burst(big)` at the picture at 0.14 s; the big number
`Kit.countTo` from 0 (0.5 s, ticks on) at 0.2 s; leaves with `Kit.closePop`. No dim behind it (play goes on).
Reduced: appears complete, same hold.

---

## 3. Personality per screen

### 3.1 HUD (`Ui/Hud.lua`, `Ui/Counters.lua`, `Ui/Alerts.lua`, `Ui/Toasts.lua`: P1, U-1)
| Item | Spec |
|---|---|
| Counter plates | Height 38 (was 32), number `TYPE.counter` 24 (was 18), icon 44 overlapping the left edge by 10 (was 36 / 8). Fills unchanged (`hussRed` Power, `cashGreen` cash). Run `HudViews` and `TextFit`; the plates must still clear `TopbarInset` at 640 x 300. If a 7-character value ("$999.9M") does not fit, the plate grows wider, the number never shrinks |
| Gain | `Counters.setPower / setCash`: a rise of 1 percent or more, or any rise delivered by a flyer, uses `Kit.countTo` (0.4 s) + `Kit.bump`; a smaller rise sets the text and bumps (rate-limited). A fall (a spend) counts down in 0.25 s with no pop and the plate does `Kit.shake(plate, 3, 1)` |
| Fly-to-tile | Bag punch: the existing "+N" flyer stays. Cash collect, claim, sell: `Kit.fly` with the `cash` icon, count 6, from the source (pad projected to screen, or the button pressed), then the count-up |
| Boost chip (RU-1, P2) | Under the counter it boosts: a `Kit.Tag` 22 px, `plateBlue`, the `power2x` or `cash2x` icon at 20 px + "12m". Appears with `Kit.slam`; in its last 60 s the text is `alarmOrange`-filled tag (a warning, by its job). No pulse |
| Tiles | On `Hud.build`: the tiles `Kit.stagger` in (once per HUD build, not on resize). A tile press uses 2.2. Each tile's icon tilts -4 deg at rest and goes to 0 while pressed |
| Badges | 2.5. `Alerts.apply` calls `appear()` only on an off -> on change |
| Huss button (`Ui/HussButton.lua`, **P2**, not in U-1's files) | "Breathing ring": one white ring frame behind the button (`UIStroke` 4 px white on a transparent round frame + a 2 px ink ring outside it), claimed through `Kit.attention(ring, 20)` with its own values: scale 1.00 <-> 1.10, **1.2 s Sine InOut**. Shown only while the player stands on their bag pad or in a fight **and** no hold is open **and** the timing ring is not drawn. Hidden the instant a hold starts. Never yellow (flash yellow is hit feedback). Press: 2.2's squash at the button's own scale limits (1.4 big huss stays as built) |
| Toasts | In: from 16 px low, `Pop` 0.9 -> 1, 0.15 s Back Out. Out: 0.12 s Quad In. An orange "can't do that" toast also `Kit.shake(toast, 4, 1)` |

### 3.2 Upgrades (`Ui/Upgrades.lua`, P2, UF-2; includes look review F8, F9)
Row, 620 wide x 76 tall (was a 56 px list row), a white text well:
| Part | Spec |
|---|---|
| Group colour | A group has one accent, from the palette jobs: **PUNCH `hussRed`** (your punch), **MOVE `plateBlue`**, **FIGHT `hussRed`** (hearts are Huss red), **CASH `cashGreen`**. It colours the `Kit.SectionHeader` strip, the row's left edge block and the NEXT number. Never the buy button |
| Left block | 64 x 64, the group accent with studs, 2 px ink outline, the track's icon at 56 px **straight on it, tilted -6 deg, overlapping the block's top by 6 px** (F8: no plate-blue square). Icons: the ones each row has today |
| Title | "PUNCH STRENGTH" 16 px Black caps ink; right of it a level tag "LV 3" (`Kit.Tag`, 22 px, accent fill, white outlined) |
| NOW -> NEXT | `Kit.nowNext`, 26 px: e.g. `x1.00` -> `x1.35`. NEXT in the accent with the ink outline. The words around the number ("Power per punch") go under it in 14 px Bold ink, one line, wrapping allowed (the row grows, as P45 built) |
| Level pips | Replaces the ink bar (F9) when max <= 10: square pips 12 px, 3 px apart, filled = accent, empty = `pipEmpty`, 2 px ink outline. Max above 10 (Strength 30): `Kit.ProgressBar` 14 px, track `pipEmpty`, fill = accent, "LEVEL 7 / 30" 14 px white outlined |
| Buy button | 132 x 52, right side. Affordable: `cashGreen`, the `cash` icon 28 px + price 18 px Black. **Not affordable: still disabled grey (the guide), but with a saving bar**: a 6 px strip along the button's bottom inside the face, track `pipEmpty`, fill `cashGreen`, value = cash / price, and the label is the price. It turns green with `Kit.popScale(root, 1.12, 0.06, 0.12)` + emit `pop` the moment cash reaches the price while the screen is open |
| MAX | The button is replaced by a `Kit.Tag` 132 x 40 `plateBlue` "MAX" 18 px white outlined, tilted -4 deg, with the **`crown` icon (new, 4.3)** 32 px on its top-left corner, tilted -12 deg. No grey button |
| Order of rows | Unchanged (four groups, m5-design section 10). The first affordable row's button holds the modal's pulse (2.5) |

**The buy** (on `Upgrades.Result` ok; runs on the row, 0.6 s in all):
1. 0.00: the button does its release pop (2.2); emit `buy` (`upgrade_buy`).
2. 0.00: **coin drain**: `Kit.fly` reversed: 5 `cash` icons from the HUD cash plate to the button, 0.25 s Quad In;
   the cash counter counts down (3.1).
3. 0.25: `Kit.burst(buy)` at the left block, colours { accent, white }; the left block `Kit.slam`.
4. 0.25: the new level pip fills with `Kit.popScale(pip, 1.25, 0.06, 0.10)` (or the bar `set(..., true)` with shine).
5. 0.30: `Kit.nowNext.set(now, next, true)`; the level tag `Kit.slam`.
6. On reaching max: step 5's NEXT is replaced by the MAX tag with `Kit.slam`, `Kit.burst(big)` { `plateBlue`, white }.
A refused buy: the existing row shake + `refuse`. The Feel layer's `upgradeBought` (confetti at the avatar, haptic)
still fires; nothing here doubles its sound.

### 3.3 Pets (`Ui/Pets.lua`, P2, UF-2)
Card 300 x 150 (two columns in a 640 panel), `Kit.Card`, studded grey.
| Part | Spec |
|---|---|
| Picture | 128 x 128 well on the left, fill `petCard` (#D8E9FF), the pet's real portrait at 120 px, **overlapping the card's top edge by 10 px** (it breaks the frame). Under the pet a **shelf**: a 100 x 10 `plateBlue` studded bar with a 3 px lip (`Kit.shade(plateBlue, 0.72)`), 2 px ink outline, at the well's bottom, the pet standing on it |
| Benefit sticker | "2x POWER" as a sticker on the picture's bottom-right corner, 8 px outside it: a `Kit.Tag` 30 px tall, fill by the benefit's job (`hussRed` for Power and damage, `cashGreen` for cash and vault, `plateBlue` for speed, focus, guard), 20 px Black white outlined, **tilted -6 deg** |
| Name | 16 px Black caps, white outlined with `Kit.strongStroke`, on the studs, top right |
| Description | white text well, 14 px Bold ink, sized by `Kit.measure` (this also clears P45's one TextFit fail at 640 x 300) |
| Buttons | One row, 44 px tall: **FOLLOW** (white) / **FOLLOWING** (`cashGreen`, the `done` icon; a state, tap to unfollow). Owned is a `Kit.Tag` "OWNED" with the `done` icon in `cashGreen`, not a gold button (**gold means Robux**). Not owned: the gold Robux price button, as the shop |
| Tilt | Cards alternate `Kit.tilt` -1.5 / +1.5 deg; a hovered, selected or just-equipped card goes to 0 with `Kit.popScale(card, 1.04, 0.06, 0.10)` |
| Equip | On `Pets.Result` ok: the picture `Kit.slam`, `Kit.burst(buy)` { `petCard`, white } at it, the sticker hops (`Pop` 1.25), emit `equip` (`pet_equip`) |
| Header line | "FOLLOWING 3 OF 3": three pips (as 3.2) instead of the sentence's number; the sentence stays in its well |

### 3.4 Shop, Spin, Starter offer, Confirm, Prompts (P2, UF-1)
| Item | Spec |
|---|---|
| Featured banner (`Ui/Shop.lua`) | First thing in the scroll, 600 x 96: the Starter Pack while it is neither owned nor given; else the best-value cash pack (the Large). `shopGold` studded plate, its icon at 88 px on the left tilted -6 deg and overlapping the top by 8 px, the name in 22 px ink, one line in a white well, the gold price button 140 x 52 at the right. A `plateBlue` ribbon tag "BEST START" / "MOST CASH" (Names keys, both skins), tilted -6 deg, top-left. **No timer, no "% off", no struck-out price, no pulse on the price button** |
| Price tags | Every Robux price button gets the kit's Robux button as now (gold, ink text). A cash pack's amount is shown as a **sticker** on its icon: `cashGreen` tag, 20 px white outlined, tilted -6 deg ("+$50K") |
| Sale ribbons | **None.** No product is on sale in the brief. If one ever is, the ribbon is `alarmOrange` "SALE" and the old price is not shown. Do not build it now |
| Cards | 64 px icons become 80 px and overlap the card's top by 8 px; cards `Kit.stagger` in on open and on tab change |
| Owned pass | `Kit.Tag` "OWNED" `cashGreen` with the `done` icon, tilted -4 deg (was a grey disabled button) |
| Purchase done | On `Shop.Grant`: `Kit.celebrate{ ribbon = "GOT IT!", title = product name, icon = product icon, big = the cash amount (cash packs) in cashGreen, burst = { shopGold, white } }`; for cash, `Kit.fly` to the cash plate after the card closes. Sound `cash_big` (exists) |
| Spin result (`Ui/Spin.lua`) | Uses the rarity reveal (3.9) |
| Starter offer | Opens with 2.1; its two cards `Kit.slam` in 0.08 s apart. The close button stays full size |
| Confirm | Opens with 2.1. The orange confirm does not pulse |
| Prompts | A prompt plate appears with `Pop` 0.9 -> 1 (0.12 s Back Out) and its glyph plate hops once (`Pop` 1.15) |
| `mult` icon | Regenerated with "x2" (F13), a UF-1 item already in the plan |

### 3.5 Rebirth (`Ui/Rebirth.lua`, P2, UF-2)
The screen (640 wide):
| Part | Spec |
|---|---|
| Corner icon | The `rebirth` arrows icon at 72 px hanging off the header's left end (overlaps the panel's top-left corner by 16 px, tilted -8 deg). The title moves right of it |
| Headline | Replaces nothing, added above the three wells: a `plateBlue` studded plate 600 x 64 with **"x2 POWER"** in `TYPE.hero` 34 white outlined at the left and **"x1.5 CASH"** the same at the right, "+1 BOSS SPOT" in 18 px between them. These are the YOU GET facts as numbers (the words stay in the YOU GET well) |
| Progress | `Kit.ProgressBar` 600 x 24 (was 16), fill `plateBlue`, text "POWER 94 / 10M" 18 px white outlined; on open `set(f, text, true)` (fill + shine) |
| Three wells | As P45 built (text wells, measured). Each well's title gets its icon at 28 px: RESETS `swap`, YOU KEEP `locked`, YOU GET `upgrade` |
| Button, not ready | No grey slab under the wells. A white text well 300 x 44: "Reach 10M Power to rebirth" 14 px Bold ink, with the `locked` icon. (The guide's "locked by progress" look, as a line rather than a big dead button) |
| Button, ready | REBIRTH, white, 220 x 56, the `rebirth` icon 32 px, holds the modal pulse (2.5). Its press opens the "REBIRTH NOW?" panel as built |

**The moment** (after `Rebirth.Result` ok, the modal closes first): `Kit.celebrate{ ribbon = "REBIRTH <n>!",
title = "YOU GOT", icon = "rebirthStar" (or "rebirth" when `REBIRTH.STAR = false`), big = "x<total Power multiplier>",
bigColor = hussRed, sub = "Power on every huss", hold = 3.0, burst = { plateBlue, white } }`.
The big number counts up from the old multiplier to the new one in 0.8 s with ticks. Then the HUD Power counter
counts **down** to 0 (0.4 s) and bumps. The world's rebirth burst (style guide section 7) is the animator's and is
not built here. Sound: `rebirth` (section 5).

### 3.6 Bag panel, Boss panel, Offline, Settings (P2, UF-2)
| Screen | Spec |
|---|---|
| Bag panel | Corner icon `bagPanel` 72 px (as 3.5). "Power per huss" as one big number: `TYPE.hero` 34 `hussRed` outlined in a white well, "per huss" 14 px under it. The next bag as a `Kit.ProgressBar` (Strength now / Strength needed, fill `plateBlue`: progress bars are plate blue) with the next bag's tier name. UPGRADES button white, 48 px, the `upgrade` icon. Auto Punch switch: the handle slides in 0.10 s Quad Out with `Kit.popScale(handle, 1.15, 0.05, 0.08)`, emit `toggle` |
| Boss panel | The boss card `Kit.slam` on open. "earns now -> after" as `Kit.nowNext` in `cashGreen` ("$8/s" -> "$12/s"). The upgrade buy runs 3.2's buy steps 1 to 5 on the card (burst colours { tier colour, white }) |
| Offline | The amount in `TYPE.hero` 34 `cashGreen` outlined, `Kit.countTo` from 0 in 0.8 s with ticks; Collect holds the pulse (80); on Collect `Kit.fly` 8 cash icons to the cash plate. Sounds as now (`cash_big`, `coin_run`) |
| Settings | Quiet on purpose. Opens with 2.1; slider handle `Kit.popScale(handle, 1.15, 0.05, 0.08)` on grab; toggles slide as the Auto Punch switch. Row icons 36 px. No burst, no pulse |

### 3.7 Fight overlay (`Ui/FightOverlay.lua`, `Ui/HussButton.lua`, `Ui/HussBar.lua`: P2, the wave 1 fight UI task; values for m5-design 1.7)
| Item | Spec |
|---|---|
| Plate in | Drops from above in 0.15 s Quad Out, `Kit.shake(plate, 4, 1)` (the guide's banner rule) |
| Hearts | 28 px (were smaller than the boss name; hearts are the stakes). At rest still. **One heart left**: that heart claims the pulse (90) with a lub-dub: `Pulse` 1.0 -> 1.18 (0.08 s) -> 1.0 (0.10 s) -> 1.12 (0.08 s) -> 1.0, one cycle per **0.85 s**, in step with Feel's `heartbeat` (start it from the same call). Reduced: still, and the heart's outline is white instead of ink |
| Heart lost | Feel's `playerHit` already pops the heart to 1.4 and throws shards: do not double it. Add only: the remaining hearts `Kit.shake` 3 px once |
| Health bar | `set(f, nil, true)` with a 0.12 s tween (not 0.25: hits come fast) and no shine. A hit of 10 percent or more: the bar `Kit.popScale(back, 1.06, 0.04, 0.08)` |
| Wind-up warning | Colour `C.band.brutal`. (a) The closing ring: 6 px `band.brutal` with a 2 px ink line each side, from 1.6 x the button to 1.075 x at `strikeAt` (linear, the server times). (b) The button's 4 px outline is `band.brutal` during the wind-up and back to ink at the strike. (c) The hold bar's strike line: 4 px `band.brutal` with 1 px ink each side across the bar. (d) A word plate above the button, where PERFECT pops: **"LET GO!"** 20 px Black white outlined on a `band.brutal` tag 28 px tall, in with `Kit.slam`, out at the strike. (e) The hearts plate `Kit.popScale(plate, 1.08, 0.06, 0.10)` once. One onset per wind-up (photosensitivity rule in `m3-feel.md`: under 3 a second; the shortest wind-up is 0.60 s) |
| Counter | "COUNTER!" 26 px Black `flashYellow` with the ink outline (hit feedback: its job), `Pop` 1.3 x the PERFECT pop (1.35 x 1.3 = 1.75 start, settling to 1.0 in 0.12 s Quad In), with the new COUNTER burst icon (I-1) 72 px behind it for 0.25 s. `Kit.burst(buy)` { `flashYellow`, white } at the button |
| Reduced | No ring motion: the ring is drawn at its end size and its colour steps ink -> `band.brutal` at the wind-up start; the word plate and strike line still show |

### 3.8 Zone entry pop-up (zone card task ZC-1, P2; m5-design section 7)
| | First time (4.0 s) | Repeat (2.0 s) |
|---|---|---|
| Size, place | 440 x 156, top centre, 8 px under the safe top; in the event banner's slot layer | 340 x 40, the event banner's slot |
| In | From y = -170 to rest, **0.22 s Back Out**; then `Kit.shake(card, 4, 1)` | From y = -50, 0.15 s Quad Out |
| Out | Up to y = -170, 0.15 s Quad In. A tap after 0.8 s does the same | same, -50 |
| Look | `Kit.Panel` (grey studs). Left: the zone badge icon (`zone1`..`zone6`) at 96 px, overlapping the left and top edges by 12 px, tilted -6 deg, `Kit.slam` at 0.10 s. Ribbon "NEW ZONE!" `plateBlue` tag tilted -6 deg, top-right corner 8 px outside. "ZONE 3" 14 px caps; the zone name **26 px Black** white outlined, `Kit.strongStroke`. One white text well, two lines of 14 px Bold ink: "Bosses from 2,500 Power" + "Your Power: 1,200" where the number sits on an **ink `Kit.Tag` (22 px), in the difficulty band colour for the zone's Common, with the ink outline** (band colours are text colours, never fills); "Watch out: {hazard}" with the `hazard` icon 20 px | A `plateBlue` studded plate: zone badge 36 px overlapping the left edge by 8, the zone name 18 px, "from 2,500" 14 px, your Power in the band colour on an ink tag |
| Odds chips | Six tier chips (the kit's chip: 22 px, tier colour, 2 px ink outline), each reading **the tier word and the percent, "RARE 12%"**, 14 px caps white outlined; two rows of three, each chip 132 wide, 3 px apart. They `Kit.stagger` in (0.04 s step). Under them "Visitors from other zones: 8%" 14 px in the well. RARE RUSH / TITAN: a `plateBlue` tag (not orange: it is news, not a warning) with the `rareRush` / `titan` icon at 20 px, under the ribbon | none |
| Once | Way in only, once per entry (the trigger rules are m5-design's). Never over the fight plate. One card at a time: the event banner queue waits |
| Sound | `zone_card` (section 5). Feel's `zoneEntered` (white edge, camera ease) still fires |
| Reduced | Appears at rest, no shake, no stagger; same times |

At 640 x 300 the first-time card is 156 design px of 411 available: it fits; `TextFit` must pass on all six zones' names.

### 3.9 Reward moments (all use `Kit.celebrate`, 2.8)
| Moment | Trigger | Card | Priority |
|---|---|---|---|
| Boss defeated | exists: Feel's `bossDefeated` card (name and tier word, 1.3 s). **No change.** No `Kit.celebrate` here (two cards would stack) | | done |
| **New-rarity reveal** | The first boss of a tier **Rare or higher** the player wins this session, per tier (client memory, nothing saved); every Lucky Spin result; the day 7 boss | Shown 1.4 s after the defeat (after Feel's card). `ribbon = "NEW!"`, picture = the boss's real portrait on its tier colour, `title` = the boss name, the big line = **the tier word** in `TYPE.hero` 34 white outlined on a well filled with the tier colour (a boss card, where tier colours are allowed), `sub` = "$<income>/s", burst { tier colour, white } count `big`, hold 2.6 s. Before the picture slams, the well shows a `pipEmpty` square for 0.3 s that shakes (`Kit.shake(pic, 4, 2)`), then the slam: the "what is it" beat | P2 (Spin: UF-1; fights: the fight UI task) |
| Daily claim (the chest) | CLAIM on today's tile | On the tile itself, 1.5 s, tap skips to the end: (1) 0.00 the tile's icon swaps to **`chestClosed` (new)** and shakes `Kit.shake(icon, 4, 3)`, emit `chest_shake`; (2) 0.35 swaps to **`chestOpen` (new)** with `Kit.slam`, `Kit.burst(big)` with { `cashGreen`, white } for cash or { `plateBlue`, white } for a boost or the boss (never `shopGold`: gold is Robux), emit `chest_open`; (3) 0.45 the reward icon (`cash`, `power2x`, `cash2x`, or the boss portrait) rises 34 px out of the chest with `Pop` 0 -> 1.25 -> 1, and the amount appears above it in 26 px, counting up (0.5 s, ticks); (4) 1.00 `Kit.fly` 6 icons to the cash plate (cash), the boost chip's place (boost) or the screen's bottom centre (boss, to the crate), (5) 1.20 the tile stamps **CLAIMED**: a `cashGreen` `Kit.Tag` 26 px, white outlined, tilted -8 deg, `Kit.slam`; the tile's fill goes to `panelGrey` x 0.9 and its icon to the `done` check | P2 (RU-1) |
| Day 7 | as above, then the rarity reveal for the Epic boss | | P2 |
| Group / invite claim | CLAIM | `Kit.celebrate{ ribbon = "THANKS!", icon = the group / invite icon (I-1), big = cash amount cashGreen, sub = "+ 2x Power 30 min" }`, then `Kit.fly` | P2 (RU-1) |
| Tutorial done (T14) | the step | `Kit.celebrate{ ribbon = "TUTORIAL DONE!", icon = "bossBeaten", big = "$100", sub = "+ 2x Power 10 min", hold = until CLAIM }` with a green CLAIM button 180 x 52 under the well (pulse 80) | P2 (T-2) |
| Boss placed / income collect | exist in Feel (world). UI adds only the fly-to-tile of 3.1 | | P1 |

### 3.10 Tutorial overlay (`Ui/Tutorial.lua`, P2, T-2; steps and lines are m5-design section 8)
Friendly, big, never in the way.
| Part | Spec |
|---|---|
| Dim | Four ink frames around the hole, `BackgroundTransparency` 0.40 (60 percent dim; 0.60 on T6; world steps: no dim, see vignette). Changes of level take 0.15 s Linear. `Active = false` on every frame: input always passes |
| Hole | A rectangle (not a circle, the Huss button too: square holes read as blocks and cost four frames), the target's bounds + 10 px on every side, corner radius 4. **Three hard steps instead of a soft edge**: outside the hole, three nested frame rings each 6 px wide at 15, 30, 45 percent ink before the full 60. The hole moves to a new target in 0.25 s Quad Out (position and size together). A projected 3D target updates its position at most 10 times a second by tween (0.1 s Linear), not per frame |
| Hole rim | A 3 px white outline with a 2 px ink line outside it on the hole's edge. It does not pulse (the arrow owns the motion) |
| Arrow | The `firstArrow` icon at 72 px, 8 px from the hole on the side with the most room, in this order: above (pointing down, rotation 0), left (rotation -90), right (90), below (180). It bounces 14 px along its axis: **0.45 s Sine InOut, reversing, repeating** (one tween on Position; attention priority 100, so nothing else pulses). On a new target it `Kit.slam`s |
| Speech plate | Top centre, 8 px under the safe top (the fixed strip): a white text well 460 x 56, 3 px ink outline, hard shadow 5 px; the line in **22 px Black ink caps** ("TAP HUSS!"), one line, shrinking never: a longer line wraps to two and the plate grows to 80. T6's line is ink on the well with a `band.brutal` tag "!" at its left (not red text on white: 3.4:1 fails). Left end: the **`hussGlove` icon at 60 px, overlapping the plate's left edge by 20 px, tilted -10 deg**: the glove is the one who talks. On each new line: the plate `Kit.popScale(plate, 1.08, 0.06, 0.12)`, the glove `Rotation` -10 -> 10 -> -10 in 0.24 s, emit `tut_step` |
| Progress | Under the plate, a 6 px `Kit.ProgressBar` (fill `plateBlue`, no text), value = step / 14, `set(..., true)` on each step |
| Step done | The hole's rim flashes white -> `cashGreen` for 0.15 s, `Kit.burst(small)` { `cashGreen`, white } at the target, emit `tut_done`; then the next step |
| Goal chip (T4) | Under the plate: `Kit.ProgressBar` 220 x 24, fill `plateBlue`; text "POWER 3 / 10" 18 px; the `power` icon 36 px at its left end, overlapping |
| Skip | From T5: a white button 76 x 36 in a 44 px touch area, top right under the safe top, "SKIP" 14 px ink. Same size family as any small button. Its confirm is the kit's Confirm |
| World steps | No dim. A vignette: Feel's edge frames are not reused (other owner): four ink edge bands, each 14 percent of the short side, at 25 percent, one hard step. The voxel arrow and beacon are the world's (T-2 / Arrow) |
| 45 s nudge | The plate `Kit.shake(plate, 4, 2)` and the glove wobble, once every 45 s without progress |
| Reduced | Arrow still; hole jumps; no plate pop, no burst; dim levels set at once |
| Layer | Its own ScreenGui above the HUD and under `HFB_FeelTop`; `Kit.celebrate` and the zone card draw above the dim |
| During it | No badges (design). The Huss button's breathing ring is off (the arrow owns attention) |

### 3.11 Rewards screen (`Ui/Rewards.lua`, P2, RU-1; rules are m5-design sections 4 and 5)
Panel 640 wide. Header `plateBlue`, corner icon = the Rewards gift (I-1) at 72 px, tilted -8 deg.
| Part | Spec |
|---|---|
| Strip | Seven tiles in one row, 6 px apart: days 1 to 6 are **76 x 96**, day 7 is **112 x 96** (604 wide in the 620 body). A tile: studded plate, 3 px ink outline, radius 4; "DAY 3" 14 px caps white outlined at the top; the reward icon at 44 px (day 7: the boss portrait 64 px on the **Epic tier colour** well, a boss card); the amount in a white text well at the bottom, 14 px Black ink ("$250", "2x 15m") |
| Tile fills | Future: `panelGrey`. Claimed: `panelGrey` x 0.9, icon replaced by `done`, a small CLAIMED tag as 3.9. **Today: `cashGreen`**, raised 10 px above the row, 3 px lip, and it **bounces**: `Hop` y -6 px and back, 0.16 s Quad Out each way, every 1.6 s (one tween; it holds attention priority 80 instead of a scale pulse, so nothing else pulses while it bounces). Day 7 while future: `plateBlue` (it is the prize, not a tier button) |
| CLAIM | A green button 160 x 52 centred under the strip, "CLAIM DAY 3", the day's icon 28 px. After the claim it becomes a white text well: "Next reward in 5h 12m" 14 px Bold ink (updates once a minute, no per-second ticking) |
| Track line | Behind the tiles, a 6 px `plateBlue` bar linking them; the part up to today is filled, the rest `pipEmpty` |
| Group card | 304 x 92, studded grey card: the group emblem 64 px in a white well at left; "JOIN THE GROUP" 16 px; the reward as two stickers ("+$1,000" `cashGreen`, "2x POWER 30m" `hussRed`, 14 px, tilted -4 deg); button 112 x 44: JOIN (white) / CLAIM (green, pulse 80 when it is the only claim) / TRY AGAIN (white); done: CLAIMED tag |
| Invite card | 304 x 92, same build: the invite icon (I-1) 64 px; "INVITE FRIENDS"; stickers "+CASH" `cashGreen`, "2x CASH 15m" `cashGreen`; INVITE (white) 112 x 44; "Friends who joined: 2 (today 1/5)" in a text well |
| Open | 2.1; the seven tiles `Kit.stagger` (0.04 s step) |
| Height | 44 header + 10 + 106 strip + 8 + 52 claim + 8 + 92 cards + 10 = 330. At 640 x 300 the modal scrolls as a whole (P45's `BodyScroll`) |
| Reduced | Today's tile is raised and green but still |

---

## 4. Colour, type, icons

### 4.1 Where colour comes back onto the white kit
Colour returns through five things only, each from an existing token with its job intact:
1. **Accent blocks**: a studded block of a job colour behind an icon (3.2's left block, the headline plates in 3.5).
2. **Stickers and ribbons** (`Kit.Tag`, tilted): `plateBlue` for news ("NEW!", "MAX", "BEST START"), `cashGreen` for
   cash amounts and done states (OWNED, CLAIMED), `hussRed` for Power amounts.
3. **Big numbers** in the stat's colour with the ink outline: Power `hussRed`, cash `cashGreen`, multipliers of a
   track in its group accent.
4. **Pictures on colour**: a boss on its tier colour (cards only), a pet on `petCard`.
5. **Bursts**: two colours, the accent and white.

Hard lines (unchanged, checked in section 6): tier colours only on chips, boss cards and boss name tags, **never on
a button, a sticker or a ribbon**; `shopGold` only where Robux is spent (so not on OWNED, not on bursts for earned
rewards, not on the daily chest's burst); `alarmOrange` only for warnings; `flashYellow` only for hit feedback
(PERFECT, COUNTER); `hussRed` fills only for the punch and Power (a Power sticker and a PUNCH block are the punch;
the "!" badge stays as P45 built it); white text always with the ink outline; body text only in white wells in ink.

### 4.2 Number sizes (`Config.UiFun.TYPE`; Montserrat Black, outlined when white or coloured)
| Key | Design px | Where |
|---|---|---|
| `hero` | 34 | One per screen at most: the celebrate card's number, Rebirth's "x2 POWER", Offline's amount, the bag's Power per huss |
| `big` | 26 | NOW -> NEXT, the zone name on the zone card, COUNTER!, the amount rising from the chest |
| `counter` | 24 | HUD counters |
| title 22, huss 20, button 18, name 16, small 14, body 14 | as the guide | unchanged |
Nothing under 14. A `hero` or `big` number never wraps: it shortens (`Counters.short`) instead.

### 4.3 Icons
Existing keys used by this spec (all uploaded): `power`, `cash`, `punchStrength`, `punchSpeed`, `focus`, `mult`,
`run`, `fastCarry`, `heart`, `heartLost`, `vault`, `cash2x`, `power2x`, `upgrade`, `done`, `locked`, `swap`,
`rebirth`, `rebirthStar`, `bagPanel`, `shop`, `settings`, `music`, `effects`, `hussGlove`, `firstArrow`, `hazard`,
`bossBeaten`, `zone1`..`zone6`, `rareRush`, `titan`, `starterPack`, the cash packs, `spin1/3/10`, the six portraits,
the pet icons, `pets`. Sizes: corner icon 72, card icon 80, block icon 56, counter 44, in a button 28, in a sticker 20.

Already coming from I-1 (used here): Pets (remade), Rewards gift, group, invite, 2x Power chip, 2x Cash chip, day 7
frame, `starter` chip, COUNTER burst.

**New icons this spec needs** (not in I-1; generation is a separate task; board-04 style: cube-built, ink outline,
white rim, flat colours, no gloss):
| Key | Description | Used |
|---|---|---|
| `crown` | A chunky gold crown built from cubes, three square points, a `plateBlue` stud gem in the middle | MAX tag (3.2) |
| `chestClosed` | A closed treasure chest built from stud blocks: brown wood body, grey bands, a `cashGreen` square lock plate (not gold: it is an earned reward, and the Starter Pack is the gold chest) | daily claim (3.9) |
| `chestOpen` | The same chest, lid up, green bill stacks and white cubes showing inside | daily claim (3.9) |
Until they exist: `crown` falls back to `bossBeaten` (the trophy), both chests to the Rewards gift icon (the claim
then skips step 1's swap and slams the gift instead). No other new art. Ribbons, stickers, stamps and the "!" are
kit plates with text, not art.

---

## 5. Sound hooks

Kit and the screens call `Kit.emitSound(kind, obj)`; `Controllers/Audio.kitSound` maps the kind to a key. Kinds that
exist: `press`, `refuse`, `toggle`, `open`, `close`, `hover`. **New kinds** and their keys (the audio-specialist adds
the keys in `Skins/*/Sounds.lua` and the branch in `kitSound`; until then `kitSound` ignores an unknown kind, so
U-1 can ship first):
| Kind | Interaction | Key (m4-sound-map) | Until the key exists |
|---|---|---|---|
| `press` | every button press (one per press; a result within the window replaces it) | `ui_press` | |
| `refuse` | disabled tap, refused buy | `ui_refuse` | |
| `toggle` | switches | `ui_toggle` | |
| `open` / `close` | modal, zone card repeat banner out | `ui_open` / `ui_close` | |
| `hover` | mouse only | `ui_hover` | |
| `tab` | tab change | **new `ui_tab`** | `ui_toggle` |
| `tick` | count-up steps (at most 6 a roll, never under 0.06 s apart) | `cash_tick` for cash; **new `ui_count`** for others | `cash_tick` |
| `pop` | bar full, a button turning affordable, a pip filling | **new `ui_pop`** | `pop_lift` |
| `badge` | a "!" appears (at most one per 2 s) | **new `ui_badge`** | `ui_toggle` |
| `fly` | flyers leave | `coin_run` (cash), none for others | |
| `buy` | upgrade bought | `upgrade_buy` (already played from `Upgrades.Result`: do not play twice) | |
| `equip` | pet follows | `pet_equip` (already played) | |
| `celebrate` | `Kit.celebrate` opens | **new `reward_card`** | `boss_defeat` |
| `reveal` | the rarity reveal's slam | **new `reveal_sting`** (pitch up one step per tier above Rare) | `perfect_sting` |
| `chest_shake` / `chest_open` | daily claim | **new `chest_shake`, `chest_open`** | `crate_knock` / `cash_big` |
| `stamp` | CLAIMED / OWNED / MAX slams | **new `ui_stamp`** | `brick_snap` |
| `rebirth` | the rebirth card | **new `rebirth_sting`** | `boss_defeat` |
| `zone_card` | zone card in | the zone-arrival sting (m5-design 7; S-task) | `ui_open` |
| `tut_step` / `tut_done` | tutorial line / step done | **new `tut_step`**, `ui_pop` | `ui_open` / `pop_lift` |
| `windup`, `counter` | fight (3.7) | `windup_b<n>` (exists), the counter sting (S-1) | |
Rule: one sound per press, as M4 set it; a moment's steps never stack more than two sounds inside 0.1 s.
Haptics ride on the Feel rows that already fire (`upgradeBought`, `petEquipped`, `incomeCollect`, `bossDefeated`,
`refusal`). Wanted from the animator-vfx, not from U-1: Feel rows `rewardClaimed`, `rebirthDone`, `rarityReveal`
(haptic 0.5 / 80 ms each) so claims are felt on a phone.

---

## 6. Acceptance

### 6.1 Measurable rows for `studio/checks/UiFun.lua` (U-1 writes it; UF-1, UF-2, RU-1, T-2 add their rows)
| # | Row | Pass when | P |
|---|---|---|---|
| A1 | Every `Kit.Button` face in every screen (all `Screens*` builders) has attribute `PressTween` | 100 percent | P1 |
| A2 | Press pose: after a simulated press, `face.Size` reaches (1.04, 0.94) within 0.06 s +/- one frame; after release, back to (1,1) and Position (0,0) within 0.25 s | exact end values | P1 |
| A3 | Open: a modal's `Open` scale starts at 0.85 and is 1.0 at 0.18 s (+/- 0.03); the open is over by 0.45 s with stagger | | P1 |
| A4 | `m.refresh()` on an open modal starts no tween (`Kit.motionStats().running` unchanged) | | P1 |
| A5 | Close: frame gone 0.12 s (+/- 0.03) after `close()`; reopen during a close works | | P1 |
| A6 | Idle cost: HUD at rest for 2 s: `Kit.motionStats()` reports pulses <= 1, badge hops <= 6, per-frame callbacks 0 | | P1 |
| A7 | Attention: with a modal hero and the Huss ring both claiming, only the modal's `Pulse` tween plays; after the modal closes, the ring's does | | P1 |
| A8 | Badges: two badges' hops start within one frame of each other; Rebirth's stops after its first open | | P1 |
| A9 | `Kit.countTo` ends on the exact formatted target; text writes <= 30 per roll | | P1 |
| A10 | Reduced motion on: A2, A3, A5 reach end state within one frame; no burst square or flyer becomes visible; no `Pulse` or `Hop` tween exists | | P1 |
| A11 | Pools: burst squares 32, flyers 12, no instance count growth over 20 buys | | P1 |
| A12 | Scale limits: no `UIScale.Scale` sampled above 1.25 or under 0.85 during any primitive, except `Kit.slam`'s start (1.6, at most 0.10 s), the badge's 0 start, and the Huss button's own 1.4 | | P1 |
| A13 | TextFit, UiKit, UiLook, HudViews, Screens* still pass at 874 x 402, 640 x 300, 1280 x 720, 1920 x 1080, sampled **after** the open animation ends | 0 fails | P1 |
| A14 | Colour scan of every screen: no button, tag or sticker with a tier colour; no `shopGold` on a non-Robux element (OWNED is not gold); no `Kit.attention` claim on a gold button | 0 hits | P2 |
| A15 | Counters: plate 38, number 24; clear of `TopbarInset` at all four sizes | | P1 |
| A16 | Upgrades: no disabled grey button on a maxed row (a MAX tag instead); a not-affordable button has the saving strip with value = cash / price | | P2 |
| A17 | Rebirth not ready: no button of class Kit.Button named REBIRTH is visible; ready: one, enabled | | P2 |
| A18 | Tutorial: every dim frame `Active == false`; hole = target bounds + 10 px (+/- 1) at the four sizes; the arrow never overlaps the hole | | P2 |
| A19 | Zone card: first-time 4.0 s, repeat 2.0 s (+/- 0.1); not shown on the way out; one at a time with the event banner | | P2 |
| A20 | Rewards: seven tiles in one row at 874 x 402 with no clip; exactly one tile has the `Hop` tween | | P2 |

### 6.2 The orchestrator's look (on screen, `UNVERIFIED` until seen; phone 874 x 402 first, then 640 x 300, then desktop 1920 x 1080)
One new hook is asked of the contract / gate owner (`Shared/TestHooks.lua`, `test-hooks.md`): **`HFB_FunShow`**
(string): plays one moment on demand and leaves its last frame up for 3 s. Values and what must be seen:
| Hook value (or existing hook) | Must see |
|---|---|
| (play) open Upgrades with `HFB_SetCash 5000` | The panel pops in from slightly low and small; rows arrive one after another; coloured blocks (red, blue, green) with tilted icons; NOW -> NEXT numbers bigger than the titles; the first green button pulsing, nothing else pulsing |
| buy an upgrade | Coins leave the cash tile, a burst at the row, the pip pops, the numbers swap; the cash tile counts down |
| `HFB_FunShow = "max"` | A blue MAX tag with a crown where the button was; no grey button |
| `HFB_SetCash 0`, Upgrades | Grey buttons with a thin green saving strip; they are not the biggest thing on the row |
| HUD at rest with `HFB_SetPower 10000000` | "!" on REBIRTH and UPGRADES hopping together about every 3 s; counters visibly bigger than in `m3-w6-look/phone-hud.jpg`; the Huss ring breathing only on the bag pad |
| `HFB_FunShow = "gain"` | The cash tile bumps, flashes lighter, counts up; six coins fly in |
| Pets (`checks/ScreensPets.lua` on-screen mode) | Pets pictured large on a blue shelf, breaking the card's top edge; a tilted benefit sticker; OWNED is a green tag, not a gold button |
| Rebirth (`ScreensAShow = "rebirth"`), not ready and with `HFB_SetPower 10000000` | "x2 POWER" as the headline; the bar fills with a shine; not ready: no big grey button; ready: a white REBIRTH button pulsing |
| `HFB_FunShow = "rebirth"` | The card: star, the multiplier counting up, a blue and white burst |
| Shop (`ScreensCShow = "shop"`) | A gold featured banner on top with a tilted ribbon; no timer, no "% off"; green OWNED tags |
| `HFB_FunShow = "reveal"` | A grey square shakes, then the boss slams in on its tier colour, the tier word huge, NEW! ribbon |
| `HFB_DailyDay`, Rewards screen, claim | Seven tiles, today's green and bouncing; the chest shakes, opens, the reward rises and flies to the cash tile; CLAIMED stamps on at a tilt |
| `HFB_ZoneCardShow` (first, repeat) | The big card slides down with a bounce: badge hanging off the corner, zone name large, six tier chips with percents arriving in turn; the repeat is a thin blue banner. Walking out: nothing |
| `HFB_TutorialReset` + `HFB_SaveOff` | The screen darkens with a stepped square hole on the target, a big yellow arrow bouncing at it, the white plate with the glove and one short line in big caps; Skip appears at step 5; the thumbstick and buttons still work under the dim |
| `HFB_FightWindup 2.0` | The red ring closing on the Huss button, "LET GO!" above it, the strike line on the bar; with one heart left, that heart beating |
| Settings: Reduced motion on, then repeat three of the above | Everything appears in place; nothing bounces, flies or pulses |
| Any screen, a still frame mid-open | No text cut, no stud under text, nothing see-through but the dim |

Questions only the manager's playtest answers (stills cannot): does the open pop feel snappy or slow at 0.18 s; is the
badge hop every 3 s lively enough or nagging; is the count-up tick pleasant; does the tutorial's arrow bounce read as
friendly; is the daily chest worth its 1.5 s.

---

## Patterns and playbooks applied
`vault/playbooks/art-director.md`, `quality-bar.md` (Feel and Look passes); `feedback-on-every-action.md` (docs);
`menu-tile-badges-new-and-coming-soon.md` (unverified); `one-instruction-at-a-time-in-a-fixed-strip.md`
(unverified); the three 2026-11-26 scout notes for principles only (big numbers, the item pictured large, tilted
tags, bright price buttons): unverified, no layout, asset or colour scheme copied.

## Suggestions from the vault (optional; not in this spec; the manager picks)
- A rotating sunburst behind reward pictures (seen in all three scouted games; unverified). Left out: it needs a new
  generated image and a permanent rotation, and the guide rules out beams and glows.
- A rounder display face for big numbers (Luckiest Guy or Fredoka One, both built into Roblox; the style guide names
  them as the one-token swap). Unverified that it reads better; it would change every screen.
