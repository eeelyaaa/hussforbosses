# TUT-LOOK-HOLD: the tutorial camera turn flipped back (2026-12-04, scripter-tutlook, opus)

The manager, Studio play test of the tutorial: "in the tutorial when camera flips around to show the bag brute. it flips back to where it was before after it finishes moving." Approved fix ("Yes, fix it").

## Cause (measured in play, Studio MCP, lock `scripter-tutlook`, in-memory TutorialReset profile, HFB_SaveOff + HFB_AgentGuard)
- The default camera in a **Follow** movement mode (touch's `Default` maps to Follow, `CameraUtils.lua`; a computer player can also pick Follow) does not take its
  direction from `Camera.CFrame`. Each frame `ClassicCamera:Update` (isFollowCamera branch) turns the camera back to the direction of ITS OWN last output
  (`lastCameraTransform`) unless the player is panning or the gap is under `0.4 * dt` rad. Our turn writes after the camera (Camera + 1), so it showed only while it was being written.
  Source read: the PlayerModule shipped with this Studio (`Versions/version-7f4fdf0456f844a4/.../PlayerModule.module/CameraModule/ClassicCamera.lua` lines 143-218; `CameraModule.lua` 216-239).
- The mouse/keyboard Classic camera (this Studio's UserGameSettings: ComputerCameraMovementMode Default = Classic) reads `Camera.CFrame` back, so it was never affected.
  Gamepad uses the computer mode (Classic) too. Our own modules (Feel, Fight, Ui/Tutorial, Loading, Kit) were grepped: none writes the camera after the turn.
- A LocalScript cannot set `Player.DevTouchCameraMode` ("lacking capability RobloxScript", measured), so a mode switch was not an option; CameraType is not changed (header rule).

| Case (T5, real tutorial step change) | before | end of turn | +0.05 s | +1 s | +3 s |
|---|---|---|---|---|---|
| Classic (mouse), old code | 148.0 | -100.0 | -100.0 | -100.0 | -100.0 |
| Follow, old code | 0.0 | -100.0 | **0.0** | 0.0 | 0.0 |
| Follow, fixed | -32.0 | -100.0 | -100.0 | -100.0 | -100.0 (6 s: -99.6, hold over) |
| Classic, fixed (main check) | -32.0 | -100.0 | | -100.0 | -100.0 |

## Fix (`src/StarterPlayer/StarterPlayerScripts/Controllers/TutorialLook.lua`)
- After the eased turn (and the T1 snap, and the nudge turn) the view is HELD at the turned direction (written at Camera + 1, as the turn is). Before the camera runs
  (new RenderStep at Camera - 1) the camera's own direction is walked toward it at 0.3 rad/s, inside its 0.4 rad/s dead zone, which the Follow camera takes as its own.
  When its own direction is within 0.75 deg the hold stops writing; the camera then follows from the new direction as normal. 90 deg takes about 5 s, 150 deg about 9 s; cap 20 s.
- A camera that kept our last write (Classic) is detected on the next frame and the hold ends there (frames held 0 on the mouse run).
- A drag (right-side touch, right mouse drag, right stick) ends turn and hold at once (a pan makes the camera adopt what it shows). A step change or a screen opening
  stops the MOVE but keeps the hold where the view is (a step entry dropping the hold flipped it back in the first Follow run). A fight (CameraType not Custom) ends it.
- Checks-only API: `Look._turnTo(point, snap)`; snapshot adds `settling, follow, holds, follows, framesHeld, capped`.

## Checks
- `studio/checks/TutorialLook.client.lua` (extended): T1 cover snap holds 1 s / 3 s with no re-snap; T5 direction holds 1 s / 3 s (and moved > OFF_DEG from before); nudge 1 holds 3 s.
  **41 pass, 0 fail** on the mouse (Classic) camera. Not reached in the 86 s MCP window: the Scriptable-camera and ENABLED = false sections (code paths unchanged; ENABLED = false is covered below).
- `studio/checks/TutorialLookFollow.client.lua` (NEW; installer `checks/TutorialLook.lua` with `HFB_TutorialLookFollow = true`, sets StarterPlayer.DevComputerCameraMovementMode = Follow for the run, the remove run puts UserChoice back):
  **19 pass, 0 fail**. T1 cover snap (before 58.2, end -32.0, 1/3/6 s -32.0, one snap), T5 turn (before -32.0, end -100.0, 1 s -100.0, 3 s -100.0, 6 s -99.6), nudge turn (before -10.4, end -100.0, 1/3/6 s -99.6), drag ends the hold at once, ENABLED = false = no turn, no hold.
- ScreensTutorial **6008 / 3** (the known step 6 red-flash rows, same as presave3). FirstSession/all **13 / 0** (GateRun, stand-in).
- Earlier runs on the way: Follow probe 16/3 and 17/2 (harness: a step entry and a nudge cut the probe's own pointing turn; the step-entry case was also a real flip, fixed by the freeze).

## End state
Play stopped; Workspace attributes: HussForBosses only; TutorialLook probe, RemoteEvent, listener and the gate's TmpChecks removed (Gate cleanup PASS);
StarterPlayer Dev camera modes UserChoice / UserChoice (as found); StarterGui empty. Not saved, not committed. Lock released.

## UNVERIFIED (on-screen, main session)
1. Device emulator, phone 874x402 (touch, the Follow camera), fresh profile (HFB_SaveOff + HFB_TutorialReset): punch to 10 Power facing the bag. The camera swings to the trail once and STAYS there; for a few seconds the view stays put even if you walk, then follows as normal. Drag the right half: the camera answers at once, no jump back.
2. Same phone: the loading screen fades onto the bag and stays on it.
3. Same phone at T5: stand still 8 s, the nudge turn stays.
4. Desktop mouse: same as 1, right mouse drag during the swing stops it. Gamepad (controller emulator): right stick stops it.
5. Residual: a camera pan that starts on the LEFT 35% of a phone screen (outside the thumbstick) does not stop the hold, so for up to ~5-9 s the view would not follow that pan.
