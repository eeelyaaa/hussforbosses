# M7 W2: zone goals, Huss Meter bar, NEXT WEEK card, carry lines, ring words (guiA-m7w2, 2026-12-02)
Game repo only. Not saved, not published, not committed. Studio left in edit mode, StarterGui empty, lock released.

## Built
- `Ui/ZoneGoal.lua` (new, flag ZONE_GOALS): next-zone chip in the top slot, left of the event chip (stacked under it when no room); zone icon, "ZONE n at P", thin Power bar; REBIRTH goal past the last zone; READY moment (Profile.Notice zoneReady: green chip, punch, burst, sound `zoneReady`, arrow via Arrow owner `zoneReady`, ARROW_S). Display only, no button. `ZoneGoal.onReady(fn)` hook for the animator's avatar burst. Starts Ring's labels.
- `Ui/MeterBar.lua` (new, flag HUSS_METER): bar under the chips; states fill / near / full / rest; applies at most once per PUBLISH_S; hidden in fight, tutorial, away from bag/plot, toast up, banner holds slot. Sound moments meterNear / meterFull / meterRest.
- `Controllers/Ring.lua`: TOO STRONG (> Config.ZoneGoals.TOO_STRONG_RATIO, fallback 2.5) as a studs-sized WorldLabel on the ring edge and on the fight button text; "1.5x YOU" on the giant's ring (GIANT). The fight still starts.
- `Controllers/Arrow.lua`: default rank for owner `zoneReady` = 40.
- `Ui/Rewards.lua`: NEXT WEEK card (silhouette + "???", COMING SOON, owned = picture + name) in the chip band, only when State carries nextOwned and DAY7_ROTATION is on.
- `Ui/Rebirth.lua`: `Rebirth.carryGain`; "Carry 2 bosses at once" (rebirth 1), "3" (rebirth 2) in YOU GET and the confirm text (CARRY_STACK).
- Names (both skins): `ui.zoneGoal`, `ui.meter`, `ui.rewards` nextWeek/nextUnknown/comingSoon, `ui.rebirth` carryLine/carryInline and `{carry}` in getBody/confirmText; plus gui B's `ui.petTile`, `ui.bonusChips`, `ui.giantBeaten`. No Tokens or Icons change (existing zone1..6, power2x, rebirth icons). `Ui/Hud.lua` unchanged (chips use the event slot).
## Checks (edit mode, after sync)
ScreensM7Goals 772/0 (new; 4 sizes, overlap rows vs Huss button, hold bar, counters, left/right/Sell columns, event chip, each other, fight plate, edge; flags off; gamepad: no buttons) · HudViews 287/0 · HudDesktopCenter 192/0 · TextFit 1121/0 · CheckSkin 13/0 · ScreensRewards 250/0 · ScreensM7Chip 518/0 · ScreensA 3025/0.
## UNVERIFIED (on screen, orchestrator)
1. 874x402 and 640x300, flags on, bag pad: zone chip left of the event chip, meter bar centred under them, nothing over Huss button/columns.
2. Desktop 1920x1080: same; right/left columns centred (REL-HUD-5) clear.
3. Play: reach a zone's Power: READY chip, burst, arrow to the gate for 60 s, gone when past it.
4. Near a boss > 2.5x: TOO STRONG on the ring edge (shrinks with distance) and the FIGHT button; fight still starts. Giant ring "1.5x YOU".
5. Meter: bar moves once a second, near orange, full callout, grey RESTING; hidden in fight.
6. Rewards day 7 at 640x300: NEXT WEEK card beside the SPECIAL chip band. Rebirth screen at rebirth 1/2 with CARRY_STACK on.
## Lines for other owners
- scripter D (Ids.lua): add `zoneReady` to `Ids.NOTICES` if Profile.Notice validates kinds. Scripter C: add `TOO_STRONG_RATIO = 2.5` to Config.ZoneGoals (client falls back to 2.5).
- audio-specialist: sound kinds emitted via Kit.emitSound: zoneReady, meterNear, meterFull, meterRest. animator: ZoneGoal.onReady(fn) for the avatar burst.
- Toasts is unowned: the bar hides itself while a toast shows instead.
## Not built
"BEATEN. Next in" fight face is gui B's FightOverlay (Names line applied). Base rarity treatment (held).
