# Release art captures (orchestrator, 2026-11-30)

How a capture is made (worked out on the first session, 09:55-09:58):
- Edit mode, before Play: Workspace `HFB_SaveOff=true`, `HFB_TutorialStep=14` (does NOT end the tutorial: the banner still shows; the HUD is hidden anyway),
  `HFB_FxQuality=3`, `HFB_AutoRelease="perfect"`, `HFB_FightAttack=false`, `HFB_SetPower=5000`.
- Play, Server view, command bar: a plain avatar by `Humanoid:ApplyDescription` (skin head and arms, blue torso, dark legs; gloves stay), then `HFB_GrantBoss`
  one value at a time (wait for the server to clear it), then `HFB_ClockOffset=3600` for cash on the pads.
- Client view, command bar: every ScreenGui off, CoreGui off, ProximityPromptService off, and a render-step camera `_G.HFB_shot(eyeFn, atFn, fov)`.
  Roblox's own top-left buttons cannot be hidden: crop them (top 78 native px).
- Native pixels: PowerShell `Graphics.CopyFromScreen`. The screen is 2560 x 1080; Studio's viewport starts at (843, 215) and is 1369 x 635, but the Claude app
  covers its right side in a real capture (computer use's own screenshots hide that window), so only x 843..1838 is clean: 995 x 560 after the crop.
  A bigger source needs Studio moved or maximised with the Claude window out of the way: ask the manager, or generate at 2k from this size.
- The character fades when the camera is close and the game turns the avatar itself: the punch and fight shots need a small Studio-only photo helper
  (fixed poses, fade off, named shots) rather than command-bar lines.

| File | Shot | State |
|---|---|---|
| `S4_base_b.png` | S4 the base: seven bosses on their pads with LV plates, cash piles and amounts, plain avatar at the front | usable source, 995 x 560; the right-hand boss is cut by the frame |
| (none yet) | S1 icon, S2 punch, S3 Titan fight, S5 teaser | not captured |

## 2026-11-30 14:10-14:20: captures with the photo helper, and generation
Captured with `HFB_Photo` (the default boy): `picked/base.png` (base v1, closer and higher), `picked/punch.png` (punch v1, closer), `picked/fight.png` (fight v3),
`picked/icon_src.png` (square crop of the fight). The helper's `icon` shot did not frame (variants 1-2 show the avatar alone, 3 the frog from behind): the icon
comes from the Titan fight instead. The mouse cursor is in the raw captures (removed in generation).
Higgsfield, `gpt_image_2_6`, image-to-image, medium: fight 2k 1.75, punch 2k 1.75, base 2k 1.75, icon 1k from the improved fight 1.00 = 6.25 credits.
Balance 10.24 -> 3.99. Results in `../generated/`, sized exports in `../export/` (thumbnails 1920 x 1080 PNG, icon 512 and 1024, no text yet).
Known flaws: a blurred pet under the avatar in the fight thumbnail; the frog on the punch thumbnail is simplified; the base thumbnail's avatar is cut at the bottom.

2026-11-30 14:30: Seedream 5.0 Lite edits through the connector cost 1 credit each (the website shows them unlimited): the fight picture (blurred pet removed) and the base picture (the boy standing whole in the middle). Balance 3.99 -> 1.99. Layout rebuilt with both.
