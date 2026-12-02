# Pets screen: header band and list height (gui-petshead, 2026-12-02)

Manager (phone): "about the placement of the pets shop UI. its header should be same height as upgrades and shop UI. it's a little hard to scroll."

## Cause
`Hud.modal` gives Pets the same title band as Upgrades and Shop (the header heights were already equal). The difference was UNDER it: Pets drew the
follow strip (count, pips, hint, UNFOLLOW ALL; 30 px, more when the hint wraps on a phone) as a fixed band above the list and took its height
(+6 gap) off the list's room, so the list was 54 to 90 px shorter than Upgrades' and Shop's (Hud.modalRoom) and read as a taller dead header.
The panel also used a different width rule (`dw - 24 - safe insets`) from theirs.

## Fix (Ui/Pets.lua only; no Kit change)
- The strip is now the first item inside the ScrollingFrame's canvas; the cards start below it. The list is `UDim2.new(1, 0, 0, Hud.modalRoom())`
  like Shop and Upgrades, so it fills the whole body and the strip scrolls away with the cards.
- Panel width `math.min(780, dw - 24)`, the same as Shop.
- Kept: `Pets.open({pet, offer, stack})` (the focused card's Y now includes the strip, so the offered card still lands at the top), `offer` on BUY.

## Measured list height (screen px, edit-mode emulation), before -> after (= Hud.modalRoom, Shop's)
| viewport | before | after (Shop / room) |
|---|---|---|
| 874x402 | 253.0 | 307.0 (+54) |
| 640x300 | 166.2 | 215.3 (+49) |
| 1024x768 | 598.7 | 663.1 (+64) |
| 1280x720 | 571.2 | 630.5 (+59) |
| 1920x1080 | 865.0 | 954.0 (+89) |
Title band (Header): equal to Shop's and Upgrades' within 2 px at all five, before and after.

## Checks (Studio, after sync)
- ScreensPets: 474/0 (new rows per viewport: strip inside the scroll; list = modal room within 2 px; title band and list as tall as Shop's; title band as Upgrades'; panel top edge as theirs, and x/width as Shop's). Run against the old Pets.lua it failed 15 of those rows with the numbers above.
- ScreensM7Pets 381/0, HudViews 287/0, ScreensUp 3177/0, TextFit 1121/0, ReleaseUi 430/0. Gamepad.lua only installs the Play probe (not played; removed again): UNVERIFIED, the on-screen list item 5 covers it. UiFun failed A4, A6, A8 on FunProbe / Kit Heartbeat (Kit.lua and Hud.lua are being edited by other agents; none touches Pets), not caused by this change.

## On-screen checks owed (orchestrator, computer use, Pets from the HUD)
1. 874x402 and 640x300, touch: open Pets; the blue title band is the same height as Upgrades' and Shop's; the cards' list starts right under it with the "N of 3 following" strip as its first row, and the list reaches the panel's bottom edge.
2. Drag the list with a finger from any card: it scrolls; the strip scrolls off the top; the last card reaches the bottom fully.
3. UNFOLLOW ALL (with a follower) is tappable in the strip; the hint wraps without clipping at 640x300.
4. Open from a pet tile (offer): the offered card is at the top of the list, BUY on it still shows the Robux price.
5. Gamepad: D-pad/stick moves between FOLLOW/BUY buttons and the list scrolls to the selection.
