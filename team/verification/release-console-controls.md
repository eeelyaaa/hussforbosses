# REL-CONSOLE: console controls (scripter-console, opus, 2026-12-01)

The manager, verbatim (2026-12-01): "I do want console to bbe enabled... so I enabled it. please try to do a test of console controls yourself".
A console player has a gamepad and nothing else. Docs digest: `vault/roblox-docs/console-gamepad-and-ui-selection.md`. TEAM CALLs CONSOLE-1..5
in `decisions.md`. Repo: the game repo (`projects/huss-for-bosses`); the digest and an inbox note are in `ro-team`.

## How it was tested
- Studio MCP, holding `studio` (scripter-console). Synced `src/` with DevSync. Every play on the stand-in or a TutorialReset temp profile with
  `HFB_SaveOff` and `HFB_AgentGuard` armed: the manager's profile was never loaded. End state: play stopped, Gate cleanup run, Workspace
  attributes `HussForBosses` only, no probes, no TmpChecks, lock released. Nothing saved, committed or published.
- New check `studio/checks/Gamepad.lua` (installs) + `Gamepad.client.lua` (the client probe), run in play with `HFB_ForceInput = gamepad`.
- **Limit:** code can't press a real gamepad button (VirtualInputManager needs RobloxScript). Input's bindings were driven with stand-in
  InputObjects through `Input._began/_ended` (the handler a real press reaches). The engine's D-pad walk was checked as reachability (explicit
  NextSelection links, else the nearest selectable in that direction), A as the button's own action, B as `Hud.padBack()` (what Hud's ButtonB
  listener runs). The emulator list at the end covers what only a person can confirm.

## Audit (before the fixes, by reading the code; after, from the check)

| Row | Before | After (evidence) |
|---|---|---|
| a. Move, look, jump (A) | Roblox's default controls (left stick, right stick, A): not game code | unchanged; emulator item 1 |
| a. Punch RT tap and hold-release, bag and fight; start a fight | bound (`Input.BINDINGS.punch` = ButtonR2); HussButton follows `Input.onPressed` | G1f PASS (one press, one release, source gamepad); CoreLoop/a 20/0, FightBack/a 16/0 |
| a. Run (B) | bound; B also fired Run while a menu held the selection | G1g PASS (B with a selection is the menu's), G1h PASS (B with none is Run) |
| a. Interact (X): place, crate, grab, boss panel, bag panel | bound (ButtonX; ProximityPrompt GamepadKeyCode X in Controllers/Base) | G1a PASS; panels: G3.bag PASS; boss panel not opened by the probe (needs a placed boss): emulator item 6 |
| a. Drop (Y), DROP card, Titan hold | bound (ButtonY); the card had no selection on a non-console device | G1a PASS; G3.drop / dropTitan PASS (CANCEL selected first, B closes); A-hold on HOLD TO DROP: emulator item 7 |
| a. Sell (D-pad down) | bound | G1a PASS; D-pad down no longer sells while the HUD menu holds the selection (CONSOLE-3) |
| a. Shop (D-pad up) | **BROKEN**: documented, but `Input.BINDINGS` had no `shop` row; `Controllers/Shop` listened for an action nothing fired (keyboard B too) | fixed: G1b, G1c PASS (D-pad up opens), G1d/G1e PASS |
| a. Rebirth (D-pad right), settings (D-pad left) | bound in Rebirth / Settings | G3.rebirth, G3.settings PASS; they ignore their D-pad key while a menu holds the selection |
| b. Upgrades, Pets, Rewards (daily, group, invite), Bag slot | **NO gamepad way in** (only Roblox's own Select button, whose pick is the engine's) | L1 HUD menu (CONSOLE-1): G2a-G2f PASS (6 slots reached, B and L1 leave); G3.upgrades / pets / rewards PASS |
| b. Spin | from the shop's Spin card or the ticket counter (both selectable inside the shop) | G3.spin PASS (11 stops reached) |
| b. Zone strip / odds | display only, no button (by design, M6-ZS) | nothing to reach |
| b. Offline "while you were away" | opens itself; had no selection unless on a gamepad-only device | G3.offline PASS: COLLECT selected, B does not close it (no X by design) |
| b. Starter offer | opens itself; same | not opened by the probe (refused by its controller in that state: owned / given): UNVERIFIED, emulator item 8. It is a `Hud.modal` whose builder returns BUY as focus, so it gets the same default selection |
| b. Tutorial CLAIM and Skip | CLAIM selected (always, also on mouse/touch); **Skip had no gamepad way in**; B did not answer the skip question | G7a PASS (Skip is up from the top slot in the L1 menu; forced visible at step 1 where it is hidden), G7b-G7e PASS |
| c. Default selection in every screen | only Upgrades and screens passing a focus, and only on a gamepad-only device (never in Studio's emulator or a PC with a pad) | G3.*a PASS for shop, upgrades, pets, rewards, rebirth, settings, bag, spin, offline, drop, dropTitan |
| c. D-pad reaches every button | default engine pick; Kit's invisible Hit areas were a second stop behind every button | G3.*b PASS (all stops reached); G8a PASS (no Hit area is selectable) |
| c. Lists follow the selection | none | G3.shopc, upgradesc, petsc, rewardsc PASS (first run FAILed by 15 px: fixed with a measured correction) |
| c. Selection visible in the kit's style | Roblox's default highlight | G2d PASS: `Kit.selectionImage` (arrowYellow ring between ink lines) as `PlayerGui.SelectionImageObject`; look: emulator item 3 |
| c. Selection cleared on close | not done (the engine may pick a NEW selection when the selected object vanishes) | G3.*e PASS for every screen |
| c. A modal on top | not handled | G5a-G5c PASS (card takes it, closing gives it back to the screen under it); G4 PASS (a rebuild keeps it) |
| d. Robux prompt opened from a gamepad-chosen button | prompts open on Activated (A); selection not restored | G6 PASS (`Kit.padRestore` on PromptGamePass/ProductPurchaseFinished and GuiService.MenuClosed, the restore path called directly); a real prompt: emulator item 9 (the prompt itself is published-only for real purchases) |
| e. Glyphs | prompts (place / grab / start) switch E / X / RT by input (Prompts.lua) | unchanged |
| e. "Tap" words on a gamepad | tutorial "Tap HUSS!", counter lines, fight tag "Tap or let go!", pets toast "Tap FOLLOWING" | `<key>Pad` wording in the skin (CONSOLE-5): G7f, G7g PASS, G10 PASS; shop text "every auto tap" is a game word, kept |
| f. Tutorial with gamepad only | T1 walk (stick), T2/T3 RT, T6 counter RT, T8 carry, T9 place X, T10 collect (walk), T11 boss upgrade (X then A), T12 Upgrades: **no way to open Upgrades before** | Upgrades now via L1; Tutorial a/b/c/e 48/0 on the server; the probe's pieces G7*; full run on a pad: emulator item 5 |
| g. TouchEnabled / hover gates | Kit hover is mouse only; touch layouts read TouchEnabled (a console has none, so it gets the desktop-free non-mouse scale) | no change needed |
| g. On-screen HUSS and jump buttons | jump is Roblox's TouchGui (touch only); the Huss button draws on every input (it carries the hold bar, pips, LET GO tag); its pressed look follows RT | by design (G8c/G8d UNVERIFIED: look in the emulator, item 2) |
| g. Virtual cursor | off (GamepadService opt-in) | kept off (CONSOLE-4), G8b PASS |
| g. Text size at 1920 x 1080 | Roblox's console guideline gives no px number | smallest text HUD 30.8 px (UPGRADES label), shop 30.8 px, scale 2.20 (a console has no mouse scale): G9a/G9b recorded, no fix needed |

## What was fixed (files)
- `src/StarterPlayer/StarterPlayerScripts/Ui/Kit.lua`: Hit areas not selectable; `padActive / selectionImage / padFirst / padStop / padSelect /
  padClear / padFollow / padRestore / startPad`; glyphs `menu` LB, `drop`.
- `Ui/Hud.lua`: modal SelectionGroup + default selection + reselect on rebuild + clear on close + give back to the screen under it; builder's
  second answer is focus; L1 menu (`Hud.padMenu`, `padOnHud`), `Hud.padBack` (B in one place), `onPadBack`, `setPadSkip`, `topModal`.
- `Controllers/Input.lua`: `shop` (B, D-pad up) and `menu` (L1) bindings; B and the D-pad are the menu's while a selection is held.
- `Ui/Tutorial.lua`: Skip in the HUD menu, B answers the skip question, selection only on a gamepad, confirm is a SelectionGroup.
- `Controllers/Tutorial.lua`: gamepad wording for lines with a `<key>Pad`; `_fillLine` seam for the check.
- `Ui/HussButton.lua`: hit area not selectable; LET GO tag's gamepad words. `Ui/Pets.lua`: gamepad limit toast.
- `Ui/Upgrades.lua`: first row selected whenever the gamepad is in use. `Ui/Rebirth.lua`, `Ui/Settings.lua`: D-pad key ignored while a menu holds the selection.
- Skins: `Tokens.ui.padRingPx`, Names `letGoPad`, tutorial `*Pad`, `limitPad` (brickbrawl and stub).
- `docs/controls.md`, `team/test-hooks.md`, `studio/checks/Gamepad.lua`, `studio/checks/Gamepad.client.lua`.
- Phone layout: nothing moved (HudViews, ScreensM6, ScreensUp, ReleasePlaytest P7 overlap sweep, TextFit all 0 FAIL).

## Check totals (this session, after the fixes)
| Check | Result |
|---|---|
| Gamepad (new, play) | 78 PASS / 0 FAIL / 6 UNVERIFIED (first run 70/3: scroll-follow x2, a check wording rule; second 77/1: the step-1 skip row, now informational) |
| HudViews | 287 / 0 |
| ScreensM6 | 365 / 0 |
| ScreensUp | 3093 / 0 (smallest text 14.0 px on the phone sizes) |
| ReleasePlaytest (P1-P7, the overlap sweep) | 1370 / 0 (a second run started while the first was still going gave 16 false FAILs: overlapping HUD builds; rerun alone 1370/0) |
| TextFit | 1121 / 0 |
| CoreLoop/a | 20 / 0 |
| FightBack/a | 16 / 0 |
| RelCarry/c | 16 / 0 |
| Tutorial a / b / c / e | 18/0, 12/0, 9/0, 9/0 (d not rerun: needs b and c in the same session past the MCP's time limit) |
| tools/check_skin.py, check_guard.py, check_labels.py | 0 hits / 0 without the guard / 0 problems |

## Still open
- Everything a person must see with Studio's Controller Emulator (list below) and a real console (performance, Roblox's console review: two-device list).
- No on-screen "LB" hint tells a console player that L1 opens the slots (a new HUD element: design call; alternative is a small glyph plate by
  the top slot while the gamepad is in use, `Kit.Glyph("menu")` already exists). Roblox's own Select / View button also enters UI selection.
- The starter offer was not opened by the probe (row UNVERIFIED).
- Console guideline "disable the chat window for console": not done (a Roblox chat setting, not a controls fix; manager's call).
- Content ratings for console: Creator Hub, the manager's (Roblox requires them for console).

## On-screen checks for the orchestrator (Studio, Test > Controller Emulator; computer use + studio lock; UNVERIFIED until looked at)
1. Play at 1920 x 1080 with the emulator: left stick moves, right stick looks, A jumps.
2. The Huss button shows; holding RT presses it (pressed look), the hold bar fills, letting go hussies; no touch jump button or thumbstick drawn.
3. L1: a yellow ring with ink edges on the top slot (Shop). D-pad walks both columns (and up to the banner / Skip when shown); A opens Upgrades,
   Pets, Rewards; B closes the screen and the ring is gone; L1 again or B leaves the slots. D-pad up then opens the shop directly.
4. In the shop and Upgrades: the ring starts on a button, D-pad down walks every card and row, the list scrolls with it, the stick never leaves
   the panel, A buys (cash) / opens the Robux prompt; close the prompt: the ring is back on the same button.
5. A fresh profile (HFB_TutorialReset + HFB_SaveOff): play the tutorial to the CLAIM with the pad only; the lines read "Press RT to HUSS!" and
   the counter lines say RT; the fight tag reads "RT OR LET GO!"; T12 opens Upgrades through L1; A on CLAIM claims.
6. X on a placed boss opens the boss panel with UPGRADE selected; X at the bag opens the bag panel.
7. Y while carrying opens DROP with CANCEL ringed; D-pad right to DROP, A drops; a Titan: hold A on HOLD TO DROP until it fills.
8. Starter offer (after the tutorial): BUY is ringed; B closes it.
9. Rewards: group / invite / daily claim reachable with the D-pad; A on each.
10. Switch to the keyboard and mouse mid-screen: no ring is forced on mouse users; the tutorial lines go back to the touch / mouse words.
