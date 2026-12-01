# Release playthrough: the first session of a new player, scripted (qa-playthrough, 2026-11-30)

The manager: "make sure the game is good and no bugs". One scripted first session in Studio play mode, on the real client and server,
on the in-memory temp profile (`HFB_SaveOff = true`, `HFB_TutorialReset = true`, `HFB_AgentGuard` armed). Held `studio` the whole time;
the manager's real profile was never loaded (every phase refuses to start unless the session is the `temp` profile with `why = off`).
No game code was changed. Nothing committed, saved or published.

## What ran
Files added (all under `studio/checks/`): `PlaythroughInstall.lua` (edit mode: installs and removes), `Playthrough.lua` (server, play mode,
phases `t`, `drop`, `screens` a/b, `zone2`, `end`), `Playthrough.client.lua` (the client probe `HFB_PtProbe`: reads the live HUD, opens each
screen, runs the no-overlap sweep copied from `ReleasePlaytest.lua`). It reuses `CheckLib`, the `carry:` mode of `CheckProbe.lua`, and the
real client's `TestClient` (`AutoRelease`, `AutoInteract`). Everything is removed again (TmpChecks, both probes); Workspace attributes are
`HussForBosses` only; Studio is in stop mode. Run order and result (one play per phase, each under 60 s; a Studio call times out near 90 s):

| Phase (steps) | Result | Time |
|---|---|---|
| `t` (1, 2, 3, 4, 9): join, banner, bag, tutorial fight, carry, place, earn, collect, upgrades, analytics order | 36 pass / 0 fail | 50 s |
| `drop` (5, 6): drop flow, hazard hit, grab back | 13 / 0 | 19 s |
| `screens` a (7, banner up, 1920x1080 and 874x402) | 4 / 0 after the check fixes below | 33 s |
| `screens` b (7, tutorial done, 1920x1080, 874x402, 640x300, tiles) | 6 / 0 | 47 s |
| `zone2` (8) | 6 / 0 | 56 s |
| `end` (10 and the reverse) | 12 / 0 | 10 s |
Total on the final runs: **77 pass, 0 fail**, 4 `UNVERIFIED` rows. Data store calls counted in every phase (a wrapper on `Store.forUser`): **0**.

First runs that failed, and why (all were the check's own, none the game's): the console row counted my own `[HFB] TestReport` warnings; the
Upgrades row has a level bar (not pips) for Punch Strength; I bought Strength before the tutorial's CLAIM so FirstTrackUpgradeBought (step 17)
came before TutorialComplete (15); the 1920x1080 override was judged against the 1367x628 play window; the forced log hit kept hitting while
my script kept walking (7 Analytics rate-limit warnings: the rate limiter working); the first 2 phases of screens exceeded the call limit
(split in two). Each was fixed in the check and re-run.

## Rows
Honest note on method: the bag, the fight, the carry's draw and every HUD read go through the real client. The walk is `PivotTo` steps at the
server's carry speed (a Studio character cannot be steered by script and also be the real client), the cash pad and plot walk-ins are
teleports, and the 1920x1080 and phone sizes are the HUD's own viewport override inside a 1367x628 play window. The Studio device emulator
and a real phone were not used.

### Step 1: join fresh (play 1, phase `t`)
- 1a PASS spawn at own plot (Plot1 owner = player, 0.0 studs from own SpawnPoint)
- 1b PASS brand-new profile: Power 0, cash 0, tutorial T1, enrolled in the onboarding funnel
- 1c PASS temp profile, saving off, 0 data store calls
- 1d PASS tutorial banner on the client: "WALK TO YOUR PUNCHING BAG", T1
- 1e PASS no errors or warnings in the server console, none in the client console (whole session; my own TestReport lines excluded)
### Step 2: the bag
- 2a PASS walking onto the bag completes T1
- 2b PASS four bursts through the real client (one, one, two, three huss): Power 1, 2, 6, 14; every burst accepted
- 2c PASS Power gained (14) = sum of the server's accepted beat values (14)
- 2d, 2f PASS HUD Power and cash, number and label text, equal the server (after the bursts and at T5 with Power 30)
### Step 3: first zone 1 boss
- 3a PASS Bag Brute fight starts at the ring (T6, 2.0 s wind-up), 3b PASS won (counter on the wind-up, real client releases)
- 3c PASS carried (server) and T8 shows
- 3d PASS client draws the boss ONCE over the head on 31 of 31 frames while walking 18 studs (flat 0.27, 0.5 above the head)
- 3e PASS carried home past the log hazard (log forced clear), T9
- 3f PASS placed by the client's interact on spot 1; 3g PASS after placing nothing on the head (client)
- 3h PASS it earns: pad cash 25.5 to 85.5 after 120 s of server clock; 3i PASS collect pays out 25.5 and T11 shows
- 3j PASS HUD cash equals the server after the collect (26.5 shows as "$26": see Finding 3)
### Step 4: upgrades
- 4a PASS boss upgrade 1 to 2 ($15), T12; 4g PASS T12 to T14 CLAIM, tutorial done, reward paid; 4h PASS banner gone on the client
- 4b, 4c PASS Upgrades screen, Punch Strength: "LV 1", bar "LEVEL 1 / 30", button "$150" = server cost 150
- 4d PASS buy through the real remote: level 1 to 2, cash 5000 to 4850 (exactly the price)
- 4e PASS after the buy: "LV 2", "LEVEL 2 / 30", button "$400" = server's next cost 400; 4f PASS HUD cash "$4,850" = server
### Step 5: drop flow (play 2, phase `drop`, tutorial done profile, Power 100000)
- 5a PASS boss A (z1_t2) beaten and carried; 5b PASS A drawn once over the head (client, 31/31 frames)
- 5c PASS DROP through the real `Carry.Drop { sure = true }` ends the carry; A exists nowhere; 5d PASS nothing on the head (client)
- 5e PASS boss B (z1_t1) beaten after the drop, new uid; 5f PASS B drawn once over the head (31/31)
- 5g PASS picking A up again is refused (`state`): see Finding 2, DROP throws the boss away, so "pick A up later" cannot happen
### Step 6: hazard while carrying
- 6a PASS the real Rolling Log hit the carrier (`HFB_LogForce = hit`, one `HazardHit`), boss dropped
- 6b PASS client: nothing on the head, boss lies on the ground (`dropped = true`)
- 6c PASS grab back inside the window, same uid; 6d PASS drawn once over the head again, nothing on the ground
### Step 7: screens (play 3 and 4, phases `screens` a and b)
Shop, Upgrades, Rewards, Pets, Settings, Rebirth, Bag, Spin, DropConfirm each: open, 0 overlapping interactive elements, 0 buttons crossing their
card or panel, panel inside the viewport, close. StarterOffer: swept once (opened first time, 0 issues); `show(true)` does nothing on later calls
in a session, so at 874x402, 640x300 and with the banner up it did not open (7i, UNVERIFIED).
- 7a PASS 1920x1080 with the tutorial banner up (T5): 9 swept, banner pieces (plate, rims, dim, arrow, Skip) never over an open panel, Skip and arrow
  hidden while open, plate back after each close
- 7b PASS the same at 874x402
- 7d, 7e, 7f PASS tutorial done at 1920x1080, 874x402, 640x300
- 7g PASS the HUD row holds all six tiles: Upgrades, Pets, Shop, Rewards, Rebirth, Settings (Sell and Drop tiles hidden while not carrying)
- zone strip: read on the real path in zone 2 (row 8a): the odds panel shows and sits under the screens' layer
- 7h UNVERIFIED not driven: Boss panel, Offline summary, Event banner, Fun layer, Confirm (each has its own edit-mode sweep)
### Step 8: zone 2 under-powered (play 5, phase `zone2`)
- 8a PASS walked across gate 2: not blocked, EnteredZone2 marked, zone strip shown
- 8b PASS `canStart` answers nothing at Power 30 against a Power-250 boss; 8c PASS the fight starts (z2_t1)
- 8d PASS (see Finding 1): same perfect-release skill, zone 1 anchor at Power 30: win in 2 s; zone 2 anchor at Power 30: win in 15 s; zone 2 anchor at
  Power 1: loss on the 30 s clock. 0 hearts lost in all three.
### Step 9: analytics (phase `t`)
- 9a PASS first onboarding step logged is Joined (step 1)
- 9b PASS onboarding Joined, OnBagPad, FirstHuss, FirstGoodRelease, ReachedFirstBossPower, EnteredZone1, FirstFightStarted, FirstCounter, FirstBossBeaten,
  CarriedHome, FirstBossPlaced, FirstCashCollected, FirstBossUpgraded, OpenedUpgrades, TutorialComplete (15), then FirstTrackUpgradeBought (17): in order, none twice
- 9c PASS Trip funnel 1 to 6 in order (LeftBase, EnteredZone, FightStarted, FightWon, PastHazard, BossPlaced)
- 9d PASS custom SessionStart, FightEnd, BossCaptured fired; SessionEnd fired at the leave (10b)
- 9e UNVERIFIED Studio sends nothing: that Roblox receives it is a published-game check (Creator Hub funnel tabs)
### Step 10 and the reverse (play 6, phase `end`)
- 10a PASS leave path ran to the end; 10b PASS SessionEnd logged; 10c PASS 0 data store calls
- 11a PASS rejoin: a fresh in-memory profile, join path ran; 11b PASS still 0 store calls; 11c PASS no carry, no fight
- 11d PASS the bag takes a burst again (0 to 8); 11e PASS a fight can start; 11f PASS HUD equals the server; 11g PASS no modal left open

## Console
Server and client consoles: 0 errors, 0 warnings in every phase on the final runs (my own `[HFB] TestReport` lines excluded; in the first runs
the only warnings were those and the 7 analytics rate-limit lines caused by my script standing in the forced log).

## Findings, ranked by how much a new player would feel them
There is no bug in the scripted path. These are the things worth a look:
1. **Zone 2's first boss is easy for a perfect-timing player at low Power** (design, not a defect). `Power 30` vs the zone 2 boss's Power 250: a win in
   15 s with 0 hearts lost; zone 1's anchor falls in 2 s at the same Power. Zones are not locked (as asked) and the fight does take longer, but "hard"
   is not shown by this script. A person with imperfect timing and a phone may see it differently: a manager playtest question (on-screen list 3).
   The check's "perfect" releases never lose a heart, so the boss's fight-back was not exercised against a fallible player.
2. **"DROP, then pick A up again later" is not possible by design**: DROP discards the boss (`Base.tryDrop` to `Carry.discard`, nothing paid) and a
   hazard-dropped boss can be grabbed back only until a new fight starts. If the manager expects a dropped boss to stay on the ground to come back
   for, that is a change request, not a bug. The DROP confirm text should say it is thrown away (not seen: on-screen list 2).
3. **Fractional cash shows rounded down**: server cash 26.5, HUD "$26", while `Counters.short(26.5)` is "27" (`Ui/Counters.lua` `change`/`countTo` path).
   Cosmetic, small numbers only.
4. **Standing in a forced log hits repeatedly** (about every 0.36 s, 50 `HazardHit` events in 20 s with my script walking on after the drop; the
   analytics limiter dropped 7). Only seen with `HFB_LogForce = hit` and a script that keeps walking; with stop-on-hit the run logs one hit. A real
   player is pushed back 6 studs per hit (`RelCarry`), so this probably does not happen; check by hand once (on-screen list 4).
5. Test-harness artefacts, not game faults: `TutorialReset` logs SessionStart, SessionEnd, SessionStart and Joined twice at play start; `StarterOffer.show(true)`
   opens once per session.

## Not covered (said plainly)
- Real input: no mouse, touch or gamepad press; Huss releases are `TestClient`'s `AutoRelease` through the real `Input.fire` path.
- A real phone, the Studio device emulator, and real framerate (a backgrounded Studio client runs slow).
- How anything looks or sounds. A script passing is not the screen passing.
- Walking: the carry's walk is stepped by script; the real hazard test used the log with the hook forcing it.
- Rejoin of a SAVED record (SaveOff makes every rejoin a fresh profile); the save checks (`SaveV6`, `RelCarry` R3, `Tutorial` f) own that.
- Zones 3 to 6, Titan and Rare Rush events, pets, rebirth, spin, daily claim, purchases and the Starter offer's purchase.
- Boss panel, Offline summary, Event banner, Fun layer, Confirm screens (edit-mode sweeps exist).
- Published-only: analytics reaching Roblox, badges, real purchases, group, invites, cross-server.

## On-screen checks (for the main session, `computer`)
1. Play a first session as a person: the banner text at each tutorial step is readable at 874x402 and 1920x1080, no button under another.
2. Tap DROP while carrying: the confirm says the boss is thrown away; it is gone from the head and nothing lies on the ground.
3. Walk into zone 2 at the tutorial's Power: is the first boss hard and fair, does the zone strip read, does it feel sensible that zones are open?
4. Carry through the log: one hit drops the boss and pushes you back; stand still in its path once to see whether repeated hits trap you.
5. Open every screen at the phone emulator size (874x402) once and look: Shop, Upgrades, Rewards, Pets, Settings, Rebirth, Bag, Spin, Starter offer.
6. Watch the cash counter climb on a collect: "$26" for 26.5 is expected from Finding 3.
7. Leave and rejoin a real (saved) profile mid-carry and mid-tutorial: nothing stuck (not run here; SaveOff).

Re-run: sync, `run("checks/PlaythroughInstall.lua")`, set `HFB_SaveOff` and `HFB_TutorialReset` in edit mode, then per phase
`require(game.ServerStorage.TmpChecks.Playthrough)({ phase = "t" })` (also `drop`, `screens` with `part = "a"` and `"b"`, `zone2`, `end`) in
`run_script_in_play_mode` (start_play); remove with `HFB_PtRemove = true` and the same run; clear every `HFB_` attribute.
