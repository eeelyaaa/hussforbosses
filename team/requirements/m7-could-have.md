# M7: "You could have had" lines (the manager, 2026-12-02; flag PET_PROMPTS)
The manager asked how to push Robux sales ("tell people hey if you buy this pet or buy this thing you can get 2x"), picked idea #1 and said
"we should add #1 behind the same m7 flag". The words are the spec; the numbers below are TEAM CALLs (decisions.md, M7-CH-1..7).

## What shows where
- After a **pad collect** (tap or auto-collect: Counters.popCash with the Penny Pig chip) for a player WITHOUT Penny Pig (pass_2x_cash):
  "With Penny Pig: $24,800 instead of $12,400". After a **bag burst** (Counters.popPower with the Muscle Mole chip) without Muscle Mole
  (pass_2x_power): "With Muscle Mole: +2,400 Power instead of +1,200". Amount = the real amount just collected; "with" = amount x the pet's
  real multiplier in Config.Pets.BENEFITS (2 and 2), full numbers with separators, shortened only from 1e9.
- Other pets are not listed: Rocket Duck (walk speed), Zen Panda (zone width), Heart Hedgehog (+2 hearts), Vault Hamster (pad cap) are not a
  multiplier of an amount just collected; Brawl Badger x1.5 is a damage number (Feel, not a collect). Add one = one row in
  Config.PetPrompts.COULD_HAVE.PETS and one Names string.
- One gold line (a button, 14 px, 44 px tall, pet face), HUD root, centred at 34% of the height, clear of the thumbstick and the Huss / jump
  buttons on a short touch screen. Never a world label. One at a time; leaves by itself after 8 s, and at once when a fight, a screen or the
  tutorial takes over. Tap = that pet's card in Pets (real Robux price) with offer "couldHave"; nothing prompts until BUY.
- No countdown, no "only", no "last chance", no "hurry". The free route is never hidden: nothing is taken away from the collect.

## Rules
- Behind PET_PROMPTS: off = nothing asked, nothing drawn, server refuses ('off'). Never for an owner (client filter + server 'owned').
- Never: in the tutorial (server `tutorialDone`, client `Hud.tutorialHolds`), the first 5 minutes of a session (a first session's clock
  starts at the join), a fight, with a screen open, with a Robux prompt open, over another line or a pet tile, within 2 min of a pet tile.
- Caps (server, session memory, nothing in the save): the same pet not within 15 min; any two lines 4 min apart; 3 lines a session.
- Server decides: client asks Shop.CouldHave { pet } (new two-way event, rate 2), the server answers { pet, ok, reason? }; the line is drawn
  only on ok. A refusal backs the client off 30 s ('session' / 'off' stop it for the session, 'owned' stops that pet).
- Analytics: OfferShown with offer "couldHave" and result shown / opened / bought (existing event, no new name).

## Files
`Config/PetPrompts.lua` (COULD_HAVE), `Systems/Offers.lua` (askCouldHave, canShowCouldHave; `validReport` accepts couldHave; pending window),
`Shared/Net.lua` (Shop.CouldHave), `Ui/CouldHave.lua` (new), `Ui/Counters.lua` (calls CouldHave.consider after a chip pop),
`Skins/brickbrawl|stub/Names.lua` (`ui.couldHave`), checks `studio/checks/CouldHave.lua` (+ GoalsInstall, FlagsOffM7 O8).
