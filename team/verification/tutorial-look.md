# Tutorial LOOK (camera turns to the way) and the ClientReady event

2026-12-02, gui-look. TUT-ZONE1-2 + TUT-BAG-1, spec `requirements/tutorial-drop-2.md` sections 3 and 4. Cause: at T5 the gate, beacon and trail start were behind the
camera at every plot (it still looked at the bag); at T1 the camera could look anywhere; and the funnel could not tell "never loaded" from "left at T1".

## What changed
- `src/ReplicatedStorage/Shared/Config/Tutorial.lua`: `Tutorial.LOOK` (ENABLED = true, all numbers of the spec, plus DRAG_STICK, DRAG_TOUCH_FROM, POLL_S).
- `src/StarterPlayer/StarterPlayerScripts/Controllers/TutorialLook.lua` (NEW): the turn (render step at Camera priority + 1, Quad Out, snap under `HussLoading` and with reduced motion),
  aim = point 40 studs along `Trail.snapshot().route` at T5 (waits <= 1 s for it, else the target), the bag pad at T1 and T2/T3 walkToBag; stop on drag (touch right of 35% of the screen,
  right mouse button + move, Thumbstick2 > 0.2); no turn with a screen open, in the review place, with a Scriptable camera or a fight; 8 s no-progress nudge (pulse + turn), 3 at most.
  Never turns the avatar, never changes CameraType, never blocks input.
- `Controllers/Tutorial.lua` (3 narrow hooks): require + `Look.init`, `Look.poll(lookAim(n, s), n)` in `refresh`, a second `BurstClock.onBeat` calling `Look.noteBeat`.
- `ClientReady`: `Config/Analytics.lua` (CUSTOM row, `WAIT_BUCKETS`), `Systems/Analytics.lua` (`Analytics.clientReady`, `visit` kept at the join, once per visit), `Systems/ClientReady.lua` (`answer` calls it in a pcall after the answer is out).
- Deviation from the spec, logged as TEAM CALL TUTLOOK-1: new module instead of inline; the T5 entry turn is not held back by a HUSS beat (the nudge turn is).

## Checks written
- `studio/checks/TutorialLook.lua` (installer) + `TutorialLook.client.lua` (probe, "TLOOK" lines): T1 under a stand-in cover at 150/90/180 deg (snap within 25, pad in view, camera left alone after the cover), 10 deg = no turn;
  T5 turn (time, one turn, aim, dashes >= 3, gate or beacon in view at 874x402, persists 0.5 s, CameraType Custom); already facing = no turn; drag stops it and it does not resume; nudge restarts on 12 studs of progress, 3 nudges, no fourth;
  HUSS beats = pulse but no turn; a screen open; Scriptable camera; ENABLED = false. Own plot only.
- `studio/checks/Analytics.lua`: a15 now 23 names with a ClientReady row; new c14a-d (no Ready = no event, once, value/visit/wait, bucket edges, cap 60, through `ClientReady.answer`).

## Run (2026-12-02, Studio, lock held, in-memory profile, HFB_SaveOff + HFB_AgentGuard last; place cleaned, lock released)
- **TutorialLook: 41 pass, 0 fail** (3 runs; the first had 6 fails, see Fixes). T1 snap at 150/90/180 deg off, pad in view, camera left alone after the cover; T5 turn took 1.06 s (limit 1.3), one turn, aim in view at 874x402, 15 of 15 dashes and the gate in view, persists 0.5 s (a plain CFrame write holds under the default camera: no Scriptable fallback needed); already facing = no turn; drag stops within a frame and does not resume; nudge restarts on progress, nudges 1-3 each turn the camera, no fourth in 12 s more; HUSS beats = pulse, no turn; Upgrades screen open and Scriptable camera = no turn; ENABLED = false = nothing.
- **Analytics a: 31/0** (a15 with the 23rd name). **Analytics c: 18 pass, 1 fail (c12 Shop.prompt, `ok false n 0`)**: not mine; it fails the same with c14 moved after it. c14a-d (ClientReady) all pass. A real join also logged `custom ClientReady value=1` once.
- **Tutorial a 18/0, c 9/0, e 9/0, f 6/0, g 5/0, h 5/0, i 6/0, j 10/0. Tutorial b 10 pass, 2 fail (b1 flags empty on the fresh stand-in, b2 Joined not logged after the stand-in)**: not mine; identical with `Analytics.clientReady` neutralised. **Tutorial d NOT run** (it continues from b+c and b+c+d would pass the ~60 s MCP limit); the T8 to T14 server rules are untouched by this change.
- **TutorialTrail: 59/0. TutorialPhone: 270/0** (edit mode).
- Left clean: Gate and probes removed, every HFB_ attribute cleared, Workspace attribute HussForBosses only, StarterGui and SoundService empty, no FeatureFlags.

## Fixes made while running
1. Nudge never came: progress was measured as "distance to the target dropped", and the roaming Bag Brute moves, so it kept resetting the timer (6 fails). Progress is now the player getting 8 studs nearer to the target as it is now (`markPos`), immune to the boss wandering.
2. Probe race: the 0.1 s poll can snap the camera before the probe reads "before"; the check now takes its counter first and logs the set angle.

## On-screen checks for the main session (UNVERIFIED until looked at)
1. Phone 874x402 and 640x300, fresh profile: the loading screen fades onto the bag, in view, arrow on it, at plots 1, 8 and 4 (note where the camera looked before the snap).
2. Reach 10 Power facing the bag: the camera swings once (0.6 s), shows the dashes leaving the plot and the gate or beacon. A thumb dragging the right half stops it at once and it does not resume.
3. Stand still 8 s at T5: pulse and one more turn (3 at most). Tap HUSS every second: pulses, no turn.
4. Gamepad (controller emulator): right stick stops it. Desktop: right mouse drag stops it.
5. Published only: `ClientReady` in View Events after a live join (fields visit, wait).
