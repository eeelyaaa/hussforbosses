# M5 TUT-FIX: the tutorial in a real play session (scripter-tutfix, opus, 2026-11-29)

Bug (orchestrator's look, `verification/m5-w2-look/README.md`): with `HFB_SaveOff` + `HFB_TutorialReset`, a fresh profile joins, the
server logs `onboarding Joined ... step=1`, and after 18 s nothing of the tutorial is on screen. ScreensTutorial passed 6058/0.

## 1. Reproduction (before any fix)
New client probe `studio/checks/TutorialLive.client.lua` (LocalScript in ReplicatedFirst, installed by `checks/TutorialLive.lua`), lines
to the server over a test RemoteEvent. Play session, `HFB_SaveOff` + `HFB_TutorialReset` set in edit mode, as the orchestrator did:
- Server: `Tutorial.step(player) = 1`, active, log `start 1`. So the server ran T1.
- Client, every 3 s for 18 s: `Controllers/Tutorial.state() = nil`, `active() = false`; `HFB_Tutorial` ScreenGui built and Enabled;
  Ui snapshot `built=true active=false holes=0 dim=0`. No client warning or error. Main.client reached `[HFB] client up`.
- A probe connection of its own to `Tutorial.State`, made at client t = 0.0, heard nothing either.
- At 10 s the server called `Tutorial.send(player, true)` once more: the client got it at once and drew T1 (dim 0.60, one hole, the arrow,
  "WALK TO YOUR PUNCHING BAG", voxel arrow over the bag).

## 2. Root cause
`Systems/Tutorial` sends `Tutorial.State` once, at the join (`begin` -> `send(force)`), when the PLAYER connects: that is before the
client has loaded its scripts, so no client handler exists and the event is lost (measured: neither the controller nor a probe connected
at the client's first frame ever got it). After that `send` dedupes by signature, so nothing changed means nothing was ever sent again.
The client drew nothing because it never had a State. (The same class of bug was met before in this game: `Config.Pets.RESEND_S`,
Bag's resend on spawn.)

Second bug found in the same run: `HFB_TutorialReset` set BEFORE play is consumed by `TestHooks.onSet` at server start, with no player
yet, and was silently dropped (`attrReset nil`, no reset). The look only worked because a SaveOff profile is fresh anyway.

Why 6058 edit-mode rows missed it: ScreensTutorial builds the overlay in StarterGui and calls `Ui.show` / `Tutorial.preview` itself; no
remote, no join, no timing between server and client. Every row was true of the overlay and none of them was about whether the
client ever gets told to draw it. Systems/Tutorial's own check (Tutorial a-h) reads the SERVER's state. Nothing read the real client.

## 3. The fix (owned files)
- `Controllers/Tutorial.lua`: after connecting the State handler the client ASKS: `Tutorial.Advance { step = 0 }` = the state request,
  again every 2 s until a State arrives (10 tries).
- `Systems/Tutorial.lua`: `VALIDATE.Advance` accepts 0..14; `advance` answers step 0 with `send(player, true)` (any player: a done one
  gets `done`, so the client draws nothing). No Result, changes nothing, Net's limiter (rate 2) bounds it.
- `Systems/Tutorial.lua`: the TutorialReset hook, when set before play, waits for the first player's join path (a session and the
  tutorial's join decision, 20 s at most), then resets.
- `Controllers/Tutorial.lua` (found by the live walk at T14): the T13 -> T14 Advance answers `ok, step = 14`, arriving right after the
  State that drew the reward card; the Result handler took it for the CLAIM answer, closed the card and opened Rewards, leaving the
  player on T14 with no CLAIM button. Now only the CLAIM's own Result (`Tutorial.claim()`, a pending flag) closes the card.
- `checks/Tutorial.lua`: a8 row (step 0 now valid); e1 row read the onboarding step only since t0, but Analytics logs each onboarding
  step once per player per SERVER and the play-start join already logged it (row was failing before this fix too).

Patches for other owners (G3 applies):
1. `studio/checks/ContractM5.lua` line 78 (B5): `not T.Advance({ step = 0 })` -> `T.Advance({ step = 0 })` and add `and not T.Advance({ step = -1 })`; label "an int step 0..14 (0 = state request)".
2. `src/ReplicatedStorage/Shared/Net.lua` line 347 comment, Tutorial.Advance: add "step 0 = the client's state request after its handler is connected (the join's State is lost: TUT-FIX); answered with a State, no Result".
3. `src/ReplicatedStorage/Shared/Config/Tutorial.lua`: `Tutorial.REQUEST_EVERY_S = 2` and `Tutorial.REQUEST_TRIES = 10` (the controller reads them with these defaults now).
4. For F-1 / the designer (NOT applied; a fight-rule change): **the counter lesson (T6) is skipped by a good first release.** Measured: one
   three-huss release beat the Bag Brute 1.2 s into the fight, before its first wind-up (the first slot opens OPEN_LEAD_S after the
   burst); T6 and T7 then pass in 0.1 s and the player never sees "IT'S ATTACKING! LET GO TO COUNTER!". With taps the wind-up came and
   T6 drew correctly. Suggested: in `Systems/Fight`, while `Tutorial.stepId(player)` is `goToBoss` or `counter` and no counter has
   happened, damage cannot take the tutorial boss below one hit until its first wind-up has resolved (counter or strike).
5. For the designer (information): with a three-huss release in T3 the Power is past 10 already, so T4 ("GET 10 POWER" + chip) shows for
   one poll (0.2 s, measured twice). Per the design (facts already true complete at once), but the step is effectively invisible.

## 4. ScreensZoneCard Z7 (FX-2, routed here)
`Ui/ZoneCard.lua`, TEAM CALL TUT-FIX/FX-2: on phones the first-time card (440 x 205-230) reaches the Huss button and the hold bar and
there is no room beside them. While either shows (the player is at a bag or a boss ring), the first-time card yields: the compact banner
(zone name + Power) shows now and the full card is OWED, shown as soon as both are gone (within 12 s); a full card already up when the
button comes up under it steps aside the same way (`ZoneCard._poll`, every 0.2 s from `start`). A gate is normally crossed with the
button hidden, so the full card is what players see. The check reads the full card with the button hidden (Z1-Z7) and the new Z7b rows
with it up: tablet and desktop keep the full card (it fits), phones get banner -> owed card -> steps aside -> expires.
Result: **ScreensZoneCard 328/0** (was 300/4). Live: the walk saw exactly one zone card on the way into zone 1 (kind first) and none on
the way back out (1 -> 1).

## 5. The live walk (after the fix): TutorialLive walk 138/0, skip 6/0
Fresh in-memory profile (`HFB_SaveOff`, AgentGuard armed), Studio window 1367 x 478, inset 58. The scripted player walks onto the pad,
releases (tap, then perfect), walks into zone 1 to the Bag Brute (z1_anchor2), taps until the 2.0 s wind-up, counters, wins, walks home
carrying (path-found, LogForce clear), places (Interact), stands on the cash pad, opens the boss panel by its prompt and sends the
UPGRADE payload, opens Upgrades, waits through Pets/Rebirth, presses CLAIM (`Controllers/Tutorial.claim`). State on the client 2.2 s
after the join. T1-T14 in 87 s. Hole rects in SCREEN px (AbsolutePosition + inset: the overlay root reads y = -58), padded by HOLE_PAD.

| Step | Drawn (client) | Hole vs real target / world arrow | Line (fits at desktop, 874x402, 640x300) | Completes |
|---|---|---|---|---|
| T1 walk to bag | dim 0.60, 1 hole, rim, arrow | bag pad projection: 0.0 px; voxel arrow flat 0.0 stud | WALK TO YOUR PUNCHING BAG, fits x3 | on the pad, 3.3 s |
| T2 first huss | dim 0.60, 1 hole | Huss button 0.0 px at desktop, 874x402, 640x300 | TAP HUSS!, fits x3 | one-huss release |
| T3 hold | dim 0.60, 2 holes | Huss button + hold bar 0.0 px x3 sizes | HOLD... LET GO ON THE YELLOW!, fits x3 | three-huss release |
| T4 Power goal | vignette 0.25, chip, no voxel arrow | (no target) | GET 10 POWER, fits x3 | Power 10 (read via SetPower 0 + step hook: see 3.5) |
| T5 go to boss | vignette 0.25, Skip shown | voxel arrow over the Brute: 0.7 stud | GO BEAT THE BAG BRUTE!, fits | fight start |
| T6 counter | dim 0.40 (only in the wind-up), 3 holes | Huss button 0.0 px; boss box centre 1.8 px (animated) | IT'S ATTACKING! LET GO TO COUNTER!, fits; `counterRetry` after a missed one | counter |
| T7 win | vignette, no plate, no arrow (earlier run; in this run the counter's release won, T7 lasted 0 s) | none | none (by design) | the win |
| T8 carry home | vignette | voxel arrow over the empty spot 1: 0.0 stud | CARRY IT HOME!, fits; `carryHazard` near the log | inside the plot |
| T9 place | vignette | spot 1: 0.0 stud | PUT IT ON A SPOT, fits | Place press |
| T10 collect | vignette | cash pad 1: 0.5 stud | WALK OVER YOUR CASH, fits | collect |
| T11 boss upgrade | dim 0.60 | stage 1 placed boss 0.0 px; stage 2 UPGRADE button 0.0 px x3 sizes | UPGRADE YOUR BOSS: IT EARNS MORE, fits x3 | level 2 |
| T12 Upgrades | dim 0.60 | Upgrades tile 0.0 px x3; Strength row 0.0 px x3 | SPEND CASH ON UPGRADES HERE / STRENGTH = MORE POWER EVERY HUSS, fits x3 | 8 s on the screen |
| T13 Pets / Rebirth | dim 0.60 | Pets tile 0.0 px, Rebirth tile 0.0 px (desktop) | PETS GIVE YOU BONUSES / REBIRTH AT 10M POWER FOR 2X POWER, fits | both tiles |
| T14 CLAIM | reward card + CLAIM, no dim, no plate | (card) | (card) | CLAIM: done; Rewards opens |
| End | nothing: 0 dim frames, vignette 0, no plate, no arrow, no reward, Arrow owner nil | | | |

Skip only from T5 (Skip hidden T1-T4, shown T5-T13). Notes: emulated sizes check GUI holes and plates (the HUD's and the overlay's
viewport override); world projections only at the real window (the camera is not emulated). Earlier runs in this session found the
probe's own inset bug (58 px) and the T14 card bug above.

Other live runs:
- **skip** 6/0: T5 by the step hook, Skip shown, confirm opens, SKIP -> server done (`TutorialSkipped` 5), nothing on screen after.
- **rejoin mid-tutorial** (stand-in store `HFB_Studio_GateStandIn`, inline StandIn): on T7, Leave + Rejoin -> server step 5 (saved 5),
  client draws T5 (vignette, GO BEAT THE BAG BRUTE!, voxel arrow).
- **done / pre-M5 profile**: the stand-in record (tutorialDone true) joined: client State `done`, nothing drawn for 4 s; then the pre-M5
  shape (step 0, not done, not new) rejoined: marked done (`doneOld` 1), nothing drawn for 6 s. The stand-in ended as it began
  (tutorialDone true, step 0, welcomePadCash true).
- **TutorialReset set before play** (after the fix): reset ran once the player joined (`TutorialReset -> session temp, step 1`), T1 drawn.

Regression: ScreensTutorial 6058/0, ScreensZoneCard 328/0, Tutorial/a 18/0, Tutorial/e 9/0, Tutorial/f 6/0. Repo scans: guard 0,
skin 0, streaming 0, labels 0, nosteal 0, assets 0 missing.

## 6. G3 runs (expected)
Sync, then: ScreensTutorial 6058/0; ScreensZoneCard 328/0; ContractM5 with patch 1 (B5 PASS; FAIL without it); Tutorial a-h (a 18, b 12,
c 9, d 17, e 9, f 6, g 5, h 5, all /0); TutorialLive walk 138/0 and skip 6/0 (procedure in `requirements/m5-gate.md`, "TutorialLive").

## 7. On-screen list for the orchestrator (computer use; phone emulator 874x402 and 640x300, then desktop)
1. Fresh profile: `HFB_SaveOff = true` (and optionally `HFB_TutorialReset = true`, which now works set before play). Start play. Within
   3 s: the screen darkens with a hole on the bag pad, the white rim, the bouncing yellow arrow, the plate "WALK TO YOUR PUNCHING BAG",
   the tall voxel arrow and beacon over the bag. **This is the bug's row.**
2. Walk the loop by hand T1-T14 (about 2 min): each hole on its button (Huss, hold bar, UPGRADE, Upgrades tile, Strength row, Pets,
   Rebirth); the red counter line only during the 2.0 s wind-up (tap gently so the Brute survives to its first wind-up: see patch 4);
   T14 card stays up until CLAIM is pressed, then Rewards opens; nothing of the tutorial left.
3. Skip: `HFB_TutorialStep = 5`, press Skip, the confirm, SKIP: all gone.
4. Zone card: walk into zone 1 with the button hidden: the full card; stand in a boss ring near the gate at 874x402 and walk in again
   after 20 s with `HFB_ZoneCardShow = 1`: the compact banner, then the full card once you step out of the ring.
5. Manager's own profile (no hooks, no checks run since `HFB_AgentGuard` was cleared): no tutorial (done), as before.
UNVERIFIED until looked at: all of the above on screen; a real phone (touch, the real inset).

## 8. End state
Play stopped; Gate cleanup run (TmpChecks removed, every HFB_ attribute cleared, HFB_AgentGuard included); probe, RemoteEvent and
listener removed; `TutorialLiveMode` cleared; the `HFB_Studio_TutorialLive` log key removed. Every session's first join was `temp`
(SaveOff + AgentGuard): the manager's record was never loaded. The place holds the synced fix; NOT saved. Lock released. No loop.
