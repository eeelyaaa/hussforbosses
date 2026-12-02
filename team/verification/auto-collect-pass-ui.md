# Auto Collect pass: client (card, icon, feedback)

Owner: gui-autocollect, 2026-12-01. Decisions ACP-UI-1..4. Studio edit mode, stand-in payloads only, no purchase prompt, no profile touched, no Play.

## Scripted results (after one DevSync)
- `checks/AutoCollectFeedback.lua`: 22 passed, 0 failed (first message pops at once; three messages in 10 s = one pop at once + one summed pop when the window ends, total kept, pops 10 s apart; jittered 10 s ticks; sound once per 60 s; junk payloads ignored; fractions; source scans: coins=false, no FireServer, no Feel burst, remote behind pcall).
- `checks/ScreensC.lua` (shop, 5 viewports: 874x402, 640x300, 1024x768, 1280x720, 1920x1080): 6942 passed, 0 failed. New rows per viewport: flag off = no card and no words, other 10 cards unchanged; flag on = card in the passes row inside the panel, title, line, cash-green fill, R$ 99 (and Roblox's price wins), real icon id wired, sticker off by flag and drawn inside the card when forced on, gamepad face selectable and row order Auto Punch / Perfect / Auto Collect, owned tag, text audit (>= 13 px, fits, touch target), stud tile, flag off again removes it.
- `CheckSkin`: 13 passed. ScreensA 3025/0, ScreensB 990/0 in the same sync.
- Unrelated: console shows `FightOverlay:257 attempt to index nil with 'Padding'` during the sync (not touched here).

## UNVERIFIED (on-screen, main session)
See the list in the report: card look at four sizes, real icon loading (moderation), gamepad A/B, "+$N" every 10 s in play.
