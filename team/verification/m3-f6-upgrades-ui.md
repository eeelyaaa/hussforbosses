# M3-F6-2 Upgrades screen + fight hearts (gui-designer, 2026-11-28)
Pass: Function (Friction written in; Feel is simple, M4 polishes). Status: **code done, repo scans clean, UNVERIFIED in Studio** (no studio lock taken, no sync; the wave gate runs it).

## Changed
- `Ui/Upgrades.lua` (was the stub): `open/close/isOpen/start`, opens from `Hud.onOpen("upgrades")`. Spec below.
- `Ui/FightOverlay.lua`: `layoutHearts(n)`, `setHearts` up to 8, `show` draws `info.hearts` (3..8). Plate size unchanged.
- `Skins/brickbrawl|stub/Names.lua`: `Names.upgrades.<track>` (9) and `ui.upgrades` (title, hint, level, maxed, badge, resetNote, effects[track], effectsMax[track]); `ui.reasons` + fight, carrying, included, bad (both skins, same keys).
- `studio/checks/ScreensUp.lua`; `team/test-hooks.md` (one line), board, decisions (M3-F6-2-1, -2), lessons.
- Not touched: Kit, Hud (frozen), BagPanel (still opens from the bag sign for Auto Punch), Toasts.

## Screen
Header UPGRADES + X (Kit.CloseButton in Hud.modal; B / Esc = Hud.closeTop). Panel 600 wide (or screen - 24), list height capped by the safe insets. Inside a ScrollList: a hint well, nine rows, a reset-note well. Row (80 px, or button height + 22): studded blue icon tile; name (16 px); "now -> next" line (14 px), e.g. "Run speed 24 -> 25.5"; level bar "LEVEL 1 / 9"; price button 124 wide, button height >= 44 on screen. States: default green "$300"; unaffordable = kit grey (a tap shakes it, nothing sent); capped = "MAX" in the spent look, taps ignored. Buy: press scale from Kit.Button, a pop on the bought row and its effect line, a shake plus a toast on a refusal (Upgrades.Result; Bag.Result toasts come from Toasts). One press sends one remote (0.6 s lock per track): `Upgrades.Buy { track, expect = level }`, or `Bag.BuyStrength` / `BuySpeed`. HUD slot badge "!" while anything shown is affordable. Hidden tracks (State.hidden, carry with pet_zoom) have no row. Gamepad: first buy button selected on open, rows in list order (SelectionOrder), hit areas not selectable.
All numbers: Config (Training, Bag, Punch.HOLD_T, Boosts base, Carry, Fight, Base); prices: the server's State.next and Bag.State, Config as the fallback before the first State. Missing or malformed payloads change nothing.

## Repo scans (2026-11-28)
check_guard 0 missing (98); check_skin 0 hits; check_labels 0 problems; gate_scans 4 of 4 clean; check_nosteal 0 hits.

## Studio run (orchestrator, wave gate; edit mode, after one sync)
`require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensUp.lua")` and re-run `checks/HudViews.lua` (hearts). Expected: 0 FAIL, "ScreensUp: PASS". It covers: sizes at 874x402, 640x300, 1024x768, 1280x720, 1920x1080; strict stud audit (every Frame/TextButton with a stroke) and Kit.studAudit; text >= 13.5 px on screen and fits; touch targets; nine rows in Config order; every name, effect, price and level text built from Config; affordable/grey states at cash 1240 and 10; one remote per press (right family/name/payload, double press = one); Result/State follow-up; refusal toast; MAX state; hidden track; scroll list; badge; X and Hud.closeTop; malformed state; fight plate with 3, 4, 6, 8 hearts (inside plate, clear of the health number and of each other, plate and Run clear of the Huss button).
Show hooks (set the Workspace attribute, run, set to "" and run again to remove): `ScreensUpShow` = rich | poor | max | hidden | hearts8 | hearts5 | hearts3, `ScreensUpVp` = phone | small | tablet | desktop.

## On-screen checks (main session; UNVERIFIED until looked) at 874 x 402, 640 x 300, 1280 x 720 mouse
1. `rich`: header, X, hint well, rows; stud tile visible on panel, header, X, every row, icon tile, level bar, buttons; text readable over the quiet tile (if busy, a token change only). 2. Row reads with no explanation: icon, name, "A -> B", bar, price. 3. Enabled green buttons vs grey; the first four affordable at $1,240. 4. `poor`: all grey, badge gone. 5. `max`: MAX on every row, no arrow. 6. `hidden`: no Carry Speed row. 7. Scroll with finger / wheel to the last row and the reset note; the scroll bar never covers a button. 8. Nothing under 14 px; every button >= 44 px at 640 x 300. 9. `hearts8` and `hearts5` at all three sizes: hearts in one row inside the plate, left of "150 / 250", Run and plate clear of the Huss button; lost hearts grey. 10. Tap Upgrades on the HUD with the panel open: it closes/reopens, no duplicate.
Play-mode (not edit mode): buy walk with cash -> level and price update from Upgrades.State; refusals toast (fight, carrying, cash); Strength/Speed away from the bag pad -> "Stand on your bag pad."

## Needs / flagged
- Decision: should Bag.BuyStrength / BuySpeed accept the buy anywhere (design 3.2) or stay at the pad? Today the panel's first two rows refuse away from the pad.
- Hud change (owner of Hud): `Hud.badge(name, text, fill?)` so the dot can be green as the design says.
- Icons wanted (generated later; currently reused): carry (stand-in: grab), focus (timer), vault (offlineEarnings), mult (power). No new key was added to Icons.
- `Config.Training` has no per-track display text; the effect wording lives in `Names.ui.upgrades.effects`.
- Nothing committed. Repo: huss-for-bosses (ro-team untouched).
