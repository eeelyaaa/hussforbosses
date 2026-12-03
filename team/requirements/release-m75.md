# Release M7.5, Friday 2026-12-04: Zone 7 "Dino Studs" and its Event

Producer, 2026-12-03. The manager's words (the spec, in full in `decisions.md`, "the manager's answers after the M7.5 playtest"): "we should get things ready for a publish and create an event for this update. I say we target Friday morning or evening with this event." / "get rid of things behind a flag since everything we can get ready for a release with event, instead of publishing earlier. if we decide to even publish the event tonight, we can decide that".
Publishing is the manager's, always. The team saves the place, prepares the build and says when it is ready.

## 1. What ships (plain list, for players)
Zone 7, the Event and everything the three flags hide:
- **Zone 7, "Dino Studs":** a new zone past gate 7 at the end of the lane, ten creatures in six tiers (Nip Raptor, Munch Fern, Bonk Dome, Swoop Ptero, Club Tail, Sail Back, Triple Horn, Spike Stego, Tower Neck, Rumble Rex who falls apart into a pile of bricks), its own odds panel and zone strip with the skull badge.
- **Big Stomp:** the zone's hazard in the throat at the start: a shadow grows, then the foot lands.
- **The Stampede:** win a zone 7 fight, carry the boss home with three raptors running with you and a faster carry; a hit scatters them ("PACK LOST"). Now at maximum speed in zone 7 until you are back through gate 7 (REL75-STAMP-1, see 6).
- **The red panda, Rascal Ringtail:** the weekly special; every 45 seconds, while you are online, it fetches your fullest cash pad.
- **The Fossil Bag (bag 7):** for Strength 31 to 35.
- Zone 7 also opens levels 19 and 20 for the specials (the Roo cap table of Q-M7-CT-1, default; confirm it is in the build).
Unflagged parts of M7.5 (ship with any publish, flags or not):
- **First rebirth at 2,000,000 Power** (was 1,000,000; rebirths 2 to 10 unchanged). Players between 1M and 2M who have not rebirthed lose the ready badge until 2M.
- **Power on the board** at each plot (owner's name and Power, short numbers).
- **Stud plates behind notices** such as Underdog (blue, Titan notices orange); Underdog wording "UNDERDOG! {player} beat {creature}, {x}x stronger!".
- Bug fixes: hazards line up with their shadows right after joining (clock offset), selling a carried special asks you to hold.
Also in the code line since the last publish, if M7 part one (commit `c1a5014`) has not gone out yet: the giant and Boss Hours, the calendar and Rush Weekend, the Huss Meter, zone goals, Underdog, pet prompts, the day-7 rotation, carry stacks, the teaser, HUD changes, creator gifts, the EVENTS tab in Rewards. **Step 0 below finds out which.**

## 2. What does not ship
Every flag of an unbuilt feature stays `Live = false`: `BOSS_BOOK`, `STARS`, `PERKS`, `BAG_UPGRADES`, `FUSION`, `BIG_BASE`, `QUESTS`, `GLOVES`, `LIKES`, `BOSS_RUSH`, `BOXING_RING`, `SEASON`, `BASE_RARITY` (rarity on base pads, M8). The boss lab, the test-power helper, the photo helper and every `HFB_*` attribute are not in the place. The Lucky Spin does not gain zone 7 (policy). The manager's idea of zones gated by rebirths (a side zone needing 5 rebirths) is a future idea, not scheduled.
Reading to correct (REL75-FLAGS-1): "get rid of things behind a flag" is read as "the finished M7.5 flags go Live in this release".

## 3. The order of steps, with owners
Today is Thursday 2026-12-03. Each step has its evidence file named; nothing is done until the file says so.
| # | Step | Owner | Needs | Evidence |
|---|---|---|---|---|
| 0 | Find out what the live game is: read the live place version (Creator Hub error report / version history) against the saves (commits `c1a5014`, `0ab13ba`, `62a84f8`); say whether M7 part one is live | main session | none | note in `build-state.md` |
| 1 | Studio reverted: test-power helper, lab, ZONE7 off in edit mode, PreSaveFlagWorld SAFE TO SAVE | main session | `studio` | DONE 2026-12-03 |
| 2 | `ZONE7`, `RED_PANDA`, `BAG7` `Live = true`, a gate row each (`verification/m75-release.md`); the flag check passes; release regression (edit and play, flags forced on and then off, six-zone sets, save checks v6 and later, no old code over a newer save) | scripter (opus) | `studio` | `verification/m75-release.md` |
| 3 | REL75-STAMP: Stampede at maximum speed (80) in zone 7 until back through gate 7; rebaseline the Stampede speed rows; re-run the Big Stomp hit tolerance (M75-HZ-5) and carry checks at 80; one line on the economy | scripter (opus) | after 2 starts; before 7 | check file + decisions |
| 4 | REL75-EVT: Zone 7 event card and the Event's details in FigCraft (name "ZONE 7 IS OPEN", subtitle, description, picture from a real capture of the built zone, no Zone 7 art not from the game, Higgsfield unlimited models only); no Event created yet | art-director | none for text; capture needs `computer`+`studio` | PNG + `.figcraft` path in the chat |
| 5 | On-screen looks still owed, in Studio play with the flags live: board Power, zone 7 at 874x402 and 640x300, the Stampede and Big Stomp in motion, the panda's dash and slap, Neon amber not white, the zone 7 badge on strip and chip, the rebirth screens at 1.5M and 2M, the DROP card in a Stampede, first-sight pop-in after the perf fix, gamepad through the controller emulator. Full list `handoff-m75.md` section 6 | main session | `computer`+`studio` | `verification/m75-looks/` |
| 6 | Live-path proof: a play session that starts the server with the flags `Live` (not Studio) shows the zone 7 world and the odds, and the lab is gone | scripter or main session | `studio` | in `m75-release.md` |
| 7 | Final cleanup and save: lab, photo helper, `HFB_*` attributes absent; `PreSaveFlagWorld` prints SAFE TO SAVE; Save to Roblox; local commit in the game repo (never pushed) | main session | all above DONE | commit id on the board |
| 8 | The main session tells the manager: "saved, regression passed, committed" | main session | step 7 | chat |
| 9 | Device type check (Desktop, Mobile, Tablet, Console on; VR off), then **publish** | **manager** | step 8 | manager says "published" |
| 10 | Migrate to latest update, then Shut Down All Servers | **manager** | step 9 | manager says so |
| 11 | Read back the live version; published-only checks (section 5); the manager approves the event card, then the Event is created for the start time they chose (Friday morning or evening; Pacific, entered as local time, read back in UTC) | main session | steps 4, 9, manager's approval | event id in `decisions.md` |
| 12 | Two-device sitting with the manager (`two-device-checklist.md`) | manager + main session | step 11 | the checklist |
Timing note: the Rush Weekend card starts Fri 4 Dec 4:00 PM Pacific (Sat 00:00 UTC) and is only true if the game is published before then. A Friday-evening Zone 7 start overlaps it; Friday morning does not. Publishing tonight is possible only if steps 2 to 8 finish tonight; that is the manager's call.

## 4. Quality passes
Function (steps 2, 3, 6), Friction (done in M7.5: `requirements/m75-friction-pass.md`), Feel (scripted only, nobody has seen or heard it: the manager's playtest was pass 5 and found the room and the badge good), Look (done, `audits/m75-look.md`; the manager approved: "zone 7 looks good and badge looks good"). Remaining on-screen items go in step 5; anything not looked at stays `UNVERIFIED` on the board.

## 5. UNVERIFIED and published-only (two-device / real console)
- Real phone: first sight of each zone 7 creature (frame time, hitch), memory with zone 7 on, frame time in the room with the pack, pop-in at gate 7.
- Real console / controller: the whole of zone 7 and the Stampede with a gamepad; Roblox's console review. Only a real console answers performance.
- Published-only: the live game with all three flags on shows gate 7, the room, bag 7 at Strength 31; each board shows its own owner's Power on two devices; rebirth refused at 1.9M and allowed at 2M; selling a carried and a placed Champ Roo both need the hold; a fast carrier can still be stomped; "PACK LOST" shows to the other device; hazards line up from the first second on a slow connection; the CALENDAR flag live (Rush Weekend) and the Event page; Zone 7 audio heard by a person (15 new sound keys never heard; the Stampede loop's seam).
- The Higgsfield "unlimited" models cost nothing: confirm the cost reads 0 before each use.

## 6. Open points for the main session
- REL75-STAMP-1's reading of "until the user passes back through the first gate" (gate 7) is the orchestrator's; the manager may correct it. The risk is the Big Stomp throat at 80 studs a second.
- Whether M7 part one is already live (step 0) decides the size of the update note and of the two-device list.
- The manager's Studio profile was written by the test-power helper (power 300M, zones 1 to 6 beaten): a Studio-only profile, not Live. Restoring it is not covered by "revert any changes in studio" unless the manager says so.
- The `HFB_*` test hooks stay in code (Studio only, nil outside); "remove ... power settings" is read as the helper in the place.

## 7. Rollback
Each of the three flags is one value: `ZONE7`, `RED_PANDA`, `BAG7` back to `Live = false` in `Shared/Config/Features.lua`, then a publish and a server restart. Per flag: `ZONE7` off hides gate 7, the room, the odds and the zone 7 creatures again (the lane's end wall is whole); `RED_PANDA` off hides the panda; `BAG7` off clamps the bag at tier 6. Saved fields stay in players' saves while a flag is off. To confirm before relying on it (UNVERIFIED): what a flag-off server shows for a zone 7 boss already placed on a base (the contract says tag readers ignore stored pieces); the scripter's flags-off regression (step 2) covers the empty case, and the placed case is added to it. The unflagged parts (2M first rebirth, Power on boards, stud notices) have no flag: a rollback is a re-publish of the previous place version.
Do not publish old code over a newer save version.

## 8. Update note for players (the game's own words; nothing sold; no dates)
> ZONE 7 IS OPEN: the wall at the end of the lane is down.
> Ten new dino creatures to beat, and Big Stomp in the way: watch the shadow.
> Carry a boss out with the Stampede, a raptor pack that runs with you. Rascal Ringtail, the red panda, fetches your cash pad for you.
> New Fossil Bag for strong punchers. Your first rebirth now needs 2,000,000 Power. Each plot shows its owner's Power.
