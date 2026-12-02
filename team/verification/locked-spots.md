# Locked spots say how they open (gui-lockedspots, 2026-12-02)
Spec: decisions.md "Locked base spots say how they open" + LOCKED-SPOTS-2 (show within 5 studs).
Code: Controllers/LockedSpots.lua, Ui/Shop.lua `openAt`, Names.ui.lockedSpots (both skins). Check: studio/checks/LockedSpots.lua (edit mode).

## Scripted result
Studio edit mode, stand-in place, synced, 2026-12-02 (lock held, released):
- checks/LockedSpots.lua: 45 passed, 0 failed (labels on exactly the locked spots at 0 / 1 / 5 rebirths and with / without the pass; gone after a live unlock; owner only; studs not pixels; hidden far, shown at 4.9 studs from the edge, still shown at 5.2 (hysteresis), hidden at 6, fades over 0.15 s; tap and prompt on only while shown; EXTRA SPOTS routes to the Extra Spots pass card, REBIRTH n to the Rebirth screen; no remote or buy in the module). First run had one wrong row of mine (k3 geometry); fixed.
- TextFit 1121 / 0, ReleaseUi 430 / 0, ScreensA 3025 / 0 (Ui/Shop changed), SkinCheck3 ran with no error. BaseScreens and ClientA (play mode, Base look rows) not run: nothing they assert changed (spots 16/17 stay "h").
- NOT run: the real shop scrolling to the Extra Spots card (`Shop.openAt`, needs the screen harness open): UNVERIFIED, on-screen item 3.

## On-screen checks owed (UNVERIFIED until the main session looks)
Phone 874x402 and small phone 640x300, play mode, own plot, camera top-down like the manager's view:
1. Far from a locked spot: nothing written on any locked spot (the green squares are bare).
2. Walk to within about 5 studs of the edge of spot 11 (ghost square): "REBIRTH 1" fades in over it, readable, plate in the kit grey; step away: it fades out. Spots 12-15 read REBIRTH 2..5 as you reach them.
3. Spot 16/17 corner (no pass): "EXTRA SPOTS" over a gold "R$ <price>" shows near; tap it (touch) or press E / X: the shop opens scrolled to the Extra Spots card, nothing prompts until BUY.
4. Tap a REBIRTH label: the Rebirth screen opens. Close with B / X: back to the plot.
5. Rebirth with spot 11 locked: its label is gone, REBIRTH 2 remains at spot 12. Buy the pass live (stand-in): both extra labels vanish.
6. Label size from the normal camera distance on the phone is legible; zoomed out it shrinks like the world, and it hides under the HUD buttons.
7. Another player's plot (visitor view): no labels.
