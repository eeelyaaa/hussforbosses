# M7 "you could have had" line (gui-couldhave, sonnet, 2026-12-02)
Flag PET_PROMPTS. Spec `requirements/m7-could-have.md`, TEAM CALLs `decisions.md` M7-CH-1..7. Game repo only; not saved, published or committed.

## Checks (Studio MCP, lock gui-couldhave, one DevSync of 254 files, skin brickbrawl; stand-in profile in play: `HFB_SaveOff` + `HFB_AgentGuard`)
| Check | Mode | Result |
|---|---|---|
| CouldHave (UI half: words and numbers, flag off, owner, blocked, one ask at a time, back-off, the line at 4 sizes, tap opens the card, offer on BUY, leaves, both skins) | edit | 149 / 0 (first run 144/5: counters' "24.8K" vs the example; fixed to full numbers) |
| CouldHave a (server: caps in order, owners never, no save write, reports, Shop.Buy attribution, analytics, flag off, OfferForce) | play | 32 / 0 |
| ScreensM7Pets / ScreensPets / TextFit | edit | 381/0, 474/0, 1121/0 |
| PetPrompts a / b, Robux a / b, Analytics a | play | 27/0, 12/0, 53/0, 10/0, 31/0 |
| FlagsOffM7 (26 Live-off flags off from the start; new O8 row) | play | 11 / 0 |
| check_skin / check_features / check_analytics / check_labels / check_streaming / check_guard | repo | 0 problems each |
Not re-run: Robux c, Offline, Pets (not touched). Left: Studio in edit mode, Workspace attributes `HussForBosses` only, TmpChecks removed, lock released.

## On-screen checks owed (main session, computer use; UNVERIFIED)
Set up: the test account must NOT own Penny Pig / Muscle Mole (passes off), tutorial done, 5+ minutes in, `HFB_OfferForce = couldHave` in Studio lifts the time caps.
1. Phone 874x402 and small phone 640x300: collect a pad with Penny Pig not owned: the gold line "With Penny Pig: $x instead of $y" centred, not over the thumbstick / Huss button, text readable, two lines on 640x300 is fine; numbers = 2x the "+$" pop.
2. Same after a bag burst: "With Muscle Mole: +n Power instead of +m".
3. Tap the line: Pets opens with that pet's card at the top and its real Robux price; nothing prompts; BUY opens Roblox's prompt (stand-in: stubbed).
4. Wait 8 s: it leaves; open a screen / start a fight with it up: it goes at once. A second collect within 4 min: no line. After 3 lines: none.
5. Owner of the pet: never a line (chips as before). Flag off (`HFB_Flag_PET_PROMPTS = off`): nothing.
6. Desktop 1920x1080 and a tablet: line size and spot. Gamepad: the line is not selectable (by decision); PETS tile reaches the card.
Screenshot plan (to `team/verification/m7-could-have/`): `phone-cash.png`, `small-cash.png`, `phone-power.png`, `card-opened.png`, `desktop.png`, `tablet.png`.
Real purchase attribution (bought) in a published game: UNVERIFIED, two-device checklist.
