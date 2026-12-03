# Controls

From `team/pack/brief.md`, "Controls" (the source; brief team call 26). Every action works on all three inputs.
The Huss button is one button whose job follows where the player stands: on the bag pad it punches the bag, in a
roaming boss's fight range (it reads FIGHT; M3-F5-3) it starts the fight and then punches. There is no spawn square any more: a
flat ring on the ground under each boss, in your difficulty colour, shows the range within 40 studs.

| Action | Keyboard and mouse | Gamepad | Touch |
|---|---|---|---|
| Move | W A S D | Left stick | Thumbstick |
| Look | Right mouse drag | Right stick | Drag |
| Jump | Space | A | Jump button |
| Punch (Huss): bag, fight. M3: tap = one huss; press and hold fills the bar, let go to huss (perfect zone = three) | Left mouse button or F (press, hold, release) | Right trigger (press, hold, release) | Huss button (touch down, hold, lift) |
| Interact: place, pick up from crate, grab a dropped boss, open boss panel, open bag panel. With a stack on the head (M7 CARRY_STACK, rebirth 1+): place acts on the TOP boss (press again on another spot for the next); grab takes the WHOLE dropped pile back | E | X | The prompt button on the object |
| Run from a fight | Backspace, or click Run | B | Run button |
| Sell the carried boss (inside your base; M7 CARRY_STACK: the TOP boss of a stack only). REL-SELL-1: opens the card; the sale is a HOLD (`Config.Base.SELL_HOLD_S`, 0.8 s, a fill runs across HOLD TO SELL; letting go early empties it and the card stays) | Click Sell, then press and hold HOLD TO SELL with the mouse, or hold Enter | D-pad down opens the card; hold A on HOLD TO SELL (bound in `Controllers/Input` since REL-CARRY-2) | Sell button, then press and hold HOLD TO SELL |
| Sell a placed boss (its panel's SELL, any boss, any rarity or level). REL-SELL-1 / REL-SELL-2: the same card and the same hold as the carried sale; the card has no timer | Click SELL on the panel, then hold HOLD TO SELL (mouse, or Enter) | Select SELL, A; then hold A on HOLD TO SELL; B closes | Tap SELL, then press and hold HOLD TO SELL |
| Drop the carried boss, anywhere (M7 CARRY_STACK: the WHOLE stack, as a hazard hit; REL-CARRY-2; REL-CARRY-10, the manager 2026-11-30: it stays on the ground as after a hazard hit). Opens the DROP card; tap DROP to confirm (a Titan: hold HOLD TO DROP). A beaten boss lies at your feet for `Config.Carry.GRAB_S` (8 s): walk into it or press GRAB, or it is gone; a crate or spot boss goes back to the crate or its spot | G, or click Drop | Y | Drop button (beside Sell in your base, in Sell's place outside it) |
| Open or close the shop | B, or click Shop (bound in `Controllers/Input` since REL-CONSOLE: B and D-pad up were documented but nothing fired them) | D-pad up | Shop button |
| Open rebirth | N, or click Rebirth | D-pad right | Rebirth button |
| Open settings | M, or click the gear | D-pad left | Gear tile |
| Open or close the creator's pet gift panel (ADMIN-GIFT; ONLY the creator's account gets the GIFT button and these keys: the server sends access to Config.Admin.CREATORS alone). In the panel: GIVE / REMOVE per player and pet; a user-id box for a player not in the server (FIND, then SAVE GIFT / WAITING) | T, or click GIFT (top bar, right of Roblox's buttons) | R1; D-pad or stick between buttons, A presses, B closes | Tap GIFT |
| Reach the HUD slots (Upgrades, Pets, Rewards, Bag... every slot) (REL-CONSOLE, TEAM CALL CONSOLE-1) | Click the slot | L1: the selection goes to the top slot; D-pad or stick walks the slots (and up to the event banner and the tutorial's Skip), A opens one, B or L1 leaves | Tap the slot |
| Open Upgrades at the Run Speed row (REL-HUD-3, HUD-SWAP: the SPEED chip right of the UPGRADES tile, below PETS on a phone; shows until Run Speed is maxed, "!" while the next level is affordable; hidden in the tutorial and in a fight) | Click the chip | L1, then D-pad right from UPGRADES (the chip; on a phone the chip is the grid's last cell, below PETS: D-pad down from PETS), A opens; the screen lands on the Run Speed row and the selection on its buy button; B closes | Tap the chip |
| Open the Playtime gifts (PTR-3; shown only while the server's PlaytimeRewards.State says the feature is on): the PLAYTIME tab of the Rewards screen | Click the Rewards slot, then the PLAYTIME tab; or click the countdown chip beside the Rewards slot (it opens straight on that tab) | L1, D-pad to Rewards, A; then D-pad left or right to PLAYTIME (the tab bar is the first row), A. The chip is not a stop: the Rewards slot is the way in | Tap the Rewards slot then the PLAYTIME tab, or tap the countdown chip |
| Move between the 8 gifts (PTR-3) | Mouse over a tile (the kit's hover) | D-pad or stick: down from the tab bar enters the grid (2 rows of 4, no wrap), left and right along a row, up from the top row returns to the tab | Tap a tile |
| Claim a playtime gift (PTR-3; a locked tile shakes and says when it opens, a claimed one does nothing) | Click the green tile | A on the green tile | Tap the green tile |
| Move in a menu and choose | Mouse | D-pad or left stick, A to choose. Every screen opens with a button selected (the kit's yellow ring), a list scrolls to follow it, and the stick can't leave the screen | Tap |
| Close a menu | Click X, or the key that opened it | B (the selection clears, so the D-pad shortcuts work again; "While you were away" has no close: Collect) | Tap X |

Prompts show the glyph for the input in use. The hold bar (M3; it replaced the ring) must be readable and the Huss button reachable with the right
thumb on the smallest phone; it stays clear of Roblox's jump button and top bar.

Built in `src/StarterPlayer/StarterPlayerScripts/Controllers/Input` (M1 for punch, interact and run; the rest with
their systems). A binding is done when it works on keyboard and mouse, gamepad and touch.

## What each action sends (M2-01, `team/requirements/m2-contract.md` section C)
The client only asks; the server decides (`Shared/Net.lua` has every payload). Bindings are added to
`Controllers/Input` by its owner (M2-07 in batch 2: `shop`, `rebirth`, `settings`, `sell`, `run`,
`menu` actions next to `punch` and `interact`); screens and controllers subscribe to the action, they never read
keys themselves.

| Action | Remote |
|---|---|
| Punch on the bag or in a fight (M3, `m3-contract.md` C) | `Punch.Press` on input down, `Punch.Release` on input up (the server judges `tap` / `far` / `near` / `perfect`); `Punch.Report` retires at M3 |
| Punch within a roaming boss's range, no fight, not carrying, or (M7 CARRY_STACK) carrying fewer than your limit (the button reads FIGHT) | `Fight.Start { roamerId }` (on input down; that press does not open a hold). Keyboard: left mouse or F (or E on the prompt); gamepad: right trigger (or X); touch: a tap on the FIGHT button. `Input.on("punch", fn)` is the generic subscription |
| Run from a fight | `Fight.Run` |
| Place / pick up / swap / sell / take from the crate | `Base.Place` / `Base.PickUp` / `Base.Swap` / `Base.Sell` / `Base.TakeCrate` |
| Grab a dropped boss | `Carry.Grab` |
| Drop the carried boss (after the DROP card's confirm) | `Carry.Drop { sure = true }` (rate 1 a second; answered by `Base.Result { action = "drop" }` and `Carry.State` dropped) |
| Upgrade a boss (boss panel) | `Boss.Upgrade` |
| Buy Strength / Speed, Auto Punch toggles (bag panel) | `Bag.BuyStrength` / `Bag.BuySpeed` / `Bag.AutoToggle` / `Bag.PerfectToggle` |
| Open the shop / buy / spin | `Shop.Open` / `Shop.Buy` / `Shop.Spin` |
| Rebirth (second confirm) | `Rebirth.Request { confirmed = true }` |
| Collect "While you were away" | `Offline.Collect` |
| Settings sliders | `Profile.Settings` |

## Free keys and buttons (checked 2026-11-30, REL-CARRY-2)
In use: keyboard W A S D, Space, F, E, B, N, M, G, Backspace, Enter (menus), left mouse; gamepad A, B, X, Y, right trigger, L1 (the HUD menu,
REL-CONSOLE), the D-pad (up shop, right rebirth, left settings, down sell; while a menu holds the selection the D-pad and B are the menu's).
Roblox's own on a gamepad: the Select / View button (it selects a GUI by itself, GuiService.AutoSelectGuiEnabled), Start (Roblox's menu). Roblox's own: Esc, Tab, `/`, I and O (zoom), Shift (shift lock). A new binding picks
from what is left (keyboard Q, R, Z, C, V, H; gamepad L2). ADMIN-GIFT (2026-12-02) took keyboard T and gamepad R1 for the creator's gift panel only (bound in `Ui/AdminGift` while the server has granted access; for every other player they do nothing) and is added here and to `Input.BINDINGS` in the same change.

## A dropped boss and a new fight (REL-CARRY-1, the manager 2026-11-30)
A boss knocked off your head by a hazard, or put down with DROP (REL-CARRY-10), lies on the ground for 8 s (grab it back, or walk into
it; after a DROP, walking in counts once you have stepped away from it). Starting a fight with another boss while it lies there is allowed:
the dropped boss is gone at the fight's start, and the boss you beat goes on your head. Taking a boss from your crate or picking one up from
a spot while it lies there is allowed too (REL-CARRY-11): the dropped boss is gone, the new one goes on your head.

## Standing in a hazard (REL-HAZ-1, 2026-11-30)
One pass of a hazard is one hit: after any hit (a carrier's drop, or a small push) a player is not hit again for
`Config.Hazards.HIT_COOLDOWN_S` (2 s).

## Console (REL-CONSOLE, the manager 2026-12-01: "I do want console to bbe enabled")
A console player has a gamepad only. Every screen is reached and used with the gamepad column above; the checks are `studio/checks/Gamepad.lua`
and `team/verification/release-console-controls.md`. On a gamepad the words follow the input: the tutorial lines and the fight's LET GO tag say
RT where touch says Tap (Names `<key>Pad`). The virtual cursor (GamepadService) stays off: selection navigation is the game's way.

## Carrying a stack (M7 CARRY_STACK, behind its flag; requirements/m7-carry-stack.md)
No new input on any device: the same buttons act on a stack. From rebirth 1 a player carries up to 2 bosses on the head, from rebirth 2
up to 3. While there is room, a boss in range still shows FIGHT (gamepad right trigger or X, F / left mouse, a tap) and the win goes on
top. Place, Swap and Sell (E / X / the prompt; D-pad down for the Sell card) act on the TOP boss, one by one. DROP (G, Y, the Drop
button) and a hazard hit drop the whole stack in one pile with one timer; GRAB (E / X / the prompt, or walking into it) takes the whole
pile back. With the flag off everything above is the single carry.

## Zone 7, the red panda and bag 7 (M7.5, behind ZONE7 / RED_PANDA / BAG7; re-read by M75-UI, 2026-12-02)
No new action and no new binding on any device. Everything new is either information on screen (nothing takes a tap) or an existing control:

| New thing | Keyboard and mouse | Gamepad | Touch |
|---|---|---|---|
| Zone 7 strip, odds panel, Big Stomp tag, "NEW ZONE!" (information only; they never take focus and never block the stick) | Look | Look (the strip and panel are Active = false, so the selection never lands on them) | Look |
| The goal chip "ZONE 7: 25M" and "ZONE 7 READY!" (information) | Look | Look | Look |
| Rebirth screen, last line of YOU KEEP ("Zone 7 beaten: your specials can reach level 20" / "Zone 7 not beaten yet") | N or click Rebirth, read | D-pad right, A opens; the column scrolls with the stick on a short screen; B closes | Tap Rebirth |
| Boss panel of a zone 7 boss and of Rascal Ringtail (its two lines: "Earns like a Zone n Rare", "Every 45 s it runs to your fullest cash pad and collects it"; information) | Interact (E) at the placed boss, or click it | Interact (X); the selection starts on UPGRADE, D-pad down to PICK UP / SELL, A chooses, B closes | The prompt button; tap UPGRADE / PICK UP / SELL |
| NEXT WEEK card in Rewards showing Rascal Ringtail (information) | Click the Rewards slot | L1, D-pad to Rewards, A; B closes | Tap the Rewards slot |
| Bag panel naming bag 7 "Fossil Bag" (Strength 31 to 35) | Click the BAG prompt or press E at the bag | X at the bag; A on UPGRADES; B closes | The prompt button |
| STAMPEDE! / PACK LOST plates (information, top third, 2.2 s and 1.6 s; never take focus) | Look | Look | Look |
| Carrying home through Big Stomp and the Stampede's speed | Same as every carry: W A S D, G drops | Left stick, Y drops | Thumbstick, Drop button |

The gamepad column has no gap: every control above is one that already exists in the table at the top (Interact, the menu keys, L1 and the D-pad, B to close).
