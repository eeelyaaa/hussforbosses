# M3-05 hold bar (gui-designer, 2026-11-26)

Pass: Function (Friction/Feel/Look follow at M4/M5). Files: `Ui/HussBar.lua` (new), `Ui/HussButton.lua` (ring and hit band removed, bar and glyph added, `landed` by hussies), tokens in
`Skins/brickbrawl|stub/Tokens.lua` (`untimed*` -> `one*`, new `two*`, `bar*`, `holdGlyph*`) and `Shared/Skin.lua` SCHEMA, checks `studio/checks/HoldBar.lua` (new), `HoldBarShow.lua` (new, on-screen sheet),
`HudViews.lua` and `PerfectFloat.lua` (updated). Not touched: any controller, `Hud.lua`, `FightOverlay.lua`, input, server, sounds.

## The view API (what M3-04 calls)
| Call | Does |
|---|---|
| `holdStart(startAt, zone)` | zone = `Punch.Hold.zone` / `Config.Punch.zone` shape `{ T, w3, w2, barEnd, centre }` in seconds; startAt in SERVER time (`GetServerTimeNow`), may be in the future (queued behind a burst: no fill until it arrives). A table first is read as `(zone, startAt)` (contract I writes it that way). Calling again with the server's zone snaps the bands. |
| `holdEnd(grade, how)` | fill freezes where the release landed, a mark (flash yellow three, white two, grey one; whole fill flashes yellow when `how == 'over'`), then drops back (0.3 s hold, 0.15 s drop). A release before `BAR_SHOW_S` (0.10 s, a tap) draws nothing. |
| `setZone(zone)` | the idle bar: bands only (call on `Punch.Schedule`, Power or rebirth change) |
| `cancelHold()` | drop at once (fight start, refused hold) |
| `landed('one'/'two'/'three')` | one = small star + squash; two = the star and squash twice, at beat 0 and 0.213 s, no word; three = flash, big star, PERFECT floats (M2-08 unchanged). `perfect/good/untimed` still map to three/two/one. |
| `setSpent(bool)` | unchanged |
| `setHoldHint(bool)` | the press-and-hold glyph on the button's face, pulsing; M3-04/Main turns it off on the first two- or three-huss release |
| `setRing(x)` | retired, a no-op until `Controllers/Ring.lua` goes (it still calls it) |
The bar draws in `bag` and `fight` modes only (`start`/`hidden`: none, and a hold in progress ends). The fill reads `workspace:GetServerTimeNow()` each frame (`HussBar.setClock` swaps it for checks).

## Look and place
Vertical track left of the Huss button, 24 x 184 design px, bottom level with the button's bottom, 14 px gap: at 874x402 x 592..616, y 136..320, button tap area x 630..750; fight plate ends y 128, so the bar sits 8 px under it; the right thumb keeps the space above the button for PERFECT.
Track = `pipEmpty` with a 2 px ink outline; fill = white, rising once, linear, to `barEnd`; near-miss zone = `flashYellow` x 0.65; perfect zone = `flashYellow` with a 2 px ink centre line; a 10 px-wider white edge marks the fill's top so it reads over the zones. No new colour, no text, no asset. The Huss button is unchanged (position, size, red, label); the ring and the yellow hit band are gone, and the room the band took stays empty so the button does not move.

## Scripted (Studio MCP, edit mode, studio lock held, synced 131 files)
- `checks/HoldBar.lua`: **376 passed, 0 failed**, five viewports (phone 874x402, small 640x300, tablet 1024x768, desktop 1280x720, 1920x1080), per viewport: ring and band art gone; track >= 180 design px; bar bottom level with the button; bar (edge included) clear of the Huss tap area, fight plate, Run, pips, counters, the three prompts, the jump keep-out and the thumbstick zone; Kit.audit (Huss >= 96, no touch target < 44, no text < 13 px); the bar carries no text and takes no input; five zones from `Config.Punch.zone` (Power 1, 25, 1e6 floor, floor + 10 rebirths, Speed 10): perfect and near drawn heights equal the payload widths within 1 px, centred on `centre`, 2 px centre line; a hold on a controlled clock: queued hold draws nothing, none in the first 0.10 s, fill = elapsed / barEnd within 1.2 px, fill's top is on the perfect zone's lower edge at `centre - w3`, on the centre line at `centre`, leaves at `centre + w3`, stops at the top; overheld flash; drop back; a three release leaves a flash-yellow mark; a tap draws no bar; `cancelHold`; modes; the glyph (on the face, no words, no input, clear of the HUSS word, >= 28 px, pulses); `landed` one / two (second hit at beat 2) / three (PERFECT float) / `perfect`; `setSpent`.
- Readings (screen px, perfect band / near band of the track): phone 21.6 / 53.9 of 184.0 at Power 1 and 25 (w3 80 ms), 10.2 / 25.5 at the floor (38 ms at Power 1e6), 15.3 / 38.3 with 10 rebirths; small phone 15.8 / 39.5 of 134.7 (7.5 px at the floor); tablet 25.3 of 215.6 (12.0 floor); desktop 1280 23.7 of 202.1 (11.2); 1920 35.5 of 303.2 (16.8). Huss tap area 120.0, 96.7 (small phone), 140.6, 131.8, 197.7.
- `PerfectFloat` **74 / 0** (updated to `three/two/one`). `HudViews` **250 / 0** (ring checks replaced by bar-mode checks). `ScreensA` **1944 / 0**, `ScreensB` **2164 / 0**, `ScreensC` **5762 / 0** (same counts as M3-30). `UiKit` **365 / 0**.
- `check_skin.py` 0 hits, `check_guard.py` 85 scripts clean, `check_labels.py` 0 problems, `check_streaming.py` 0.
- `CheckSkin` 12 passed, **1 failed: B "brickbrawl has Dressing.hub, stub does not"**: not mine (the builder's new `Dressing.hub`); the stub needs the key. My new `ui` tokens are in both skins and in the SCHEMA (A1, A2 pass).
- `HoldBarShow.lua` itself was written after the last lock turn and NOT run (the lock was held by another agent): first use may need a fix. Not run: play mode, a real touch, the real jump button, a real phone's insets.

## Open points
1. **M3-01-9 glyph vs "no hint text".** `m3-release-huss.md` "Not asked for" lists "a tutorial or hint text". The glyph is an icon with no words (a ring around a dot, pulsing, on the button's face), so it is not text; M3-01-9 itself flagged it to the producer. It is drawn from frames (no board-04 icon exists for it). If the manager wants art for it, it is one `Kit.Icon` swap.
2. At 640x300 the perfect band at the Power floor is 7.5 screen px (5.1% of a 135 px bar), under the 9 px the numbers file asked for on a design-px basis (it is 10.2 design px). The bar cannot grow on that screen (it would meet the fight plate); the ms floor is the server's. Look at it on a small phone.
3. The two text labels under 14 px at 640x300 (13.2 px, tier chip word and health number) are the known 1.3x floor cap, not the bar's.

## On-screen checks owed (main session; UNVERIFIED until looked at)
Show: edit mode, lock held, sync, `workspace:SetAttribute("HoldBarShow","phone")` (or small / tablet / desktop / desktop2), `require(game.ServerStorage.DevSync:Clone()).run("checks/HoldBarShow.lua")`. It loops with the real clock: perfect (PERFECT floats), near (two pops), early, overheld, tap, at Power 1, 25, 1e6, and 1e6 with 10 rebirths. Remove: set `HoldBarShow` to `""`, run again.
1. Bar beside the button at phone and small: readable, not under the thumb, clear of the plate and prompts; zones readable at the floor.
2. Fill linear, mark after release, drop back; no bar flash on a tap.
3. The glyph on the button: understood as press-and-hold? Does the pulse read, and the button still looks like the baseline (`m3-00-baseline/`)?
4. The two-hit pop vs the one and three.
