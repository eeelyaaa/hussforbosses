# M6 photo mode (Studio-only release-art helper), scripter, 2026-11-30

Installed in the place now: Script `HFB_PhotoModeServer` (ServerScriptService), LocalScript `HFB_PhotoModeClient` and ModuleScript `HFB_PhotoMode`
(StarterPlayerScripts), from `studio/photo/{Server,Client,Rigs}.lua` by `studio/BuildPhotoMode.lua`. **Run `studio/RemovePhotoMode.lua` before publishing**
(on a live server the server script deletes them first anyway; the build proves it in a sandbox). The place was not saved.

## How to use it (five lines)
1. Edit mode: Workspace `HFB_SaveOff = true` (else the helper refuses and says why), and `HFB_Photo = "base" | "punch" | "fight" | "icon" | "carry"` (S4, S2, S3, S1, S6). Optional `HFB_PhotoVariant = 1|2|3`.
2. Press Play and wait for the console lines `Photo: server ready <shot>` then `Photo: ready <shot> variant n` (about 10 s); the HUD, CoreGui and prompts are off, the avatar never fades, the camera is the helper's.
3. Keys in play: **1 / 2 / 3** variant, **[ / ]** camera distance -/+ 10%, **; / '** camera height -/+ 1 stud, **P** one jab. Switching shots in play: change `HFB_Photo` on the server (the helper sets the new shot up); clear it to give the camera back.
4. `punch`, `fight`, `icon` loop by themselves (`HFB_AutoRelease = perfect` is set for you): grab bursts. `fight` and `icon` set the fight up again about 3 s after each win (`Photo: the fight lasted n s`); the Titan fight runs about 11 to 13 s, the frog about 4 s.
5. Before the next real play session clear what the helper set (`HFB_Photo`, `HFB_PhotoVariant`); the helper clears its own hooks when the shot ends.

## What each shot sets (all through the game's own hooks, one state hook at a time, waiting for the server to consume it)
Every shot: `HFB_FxQuality 3`, `Wipe`, the boy, `TutorialStep 14`, `SetPower 5000`. The helper never loads a real profile.
- **base** (S4): `GrantBoss` z1_t1, z2_t2, z3_t3, z4_t4, z5_t5, z2_t6, z6_t6 `to=1..7`, `ClockOffset 3600`; avatar at plot (25, 12) facing the camera (turned per variant). Rig: f = into the plot, variants from the yard: V1 straight, elevation 24; V2 38 degrees, 16; V3 42 degrees the other way, low 7. FOV 70.
- **punch** (S2): first four bosses, `AutoRelease perfect`; avatar on the bag pad facing the bag (held). V1 front three-quarter (115 degrees from behind, yard side), V2 profile, V3 wide and low (the four bosses force a wide frame: about 77 studs). FOV 50.
- **fight** (S3): `SetZonesBeaten 1,2`, `EventStart titan,zone=3,creature=z3_t3,now=1`, Power 0.12 x the Titan's, `FightAttack false`, `AutoRelease perfect`; the avatar is put in range on the hub side, the Punch auto-press (or my fallback) starts the fight the way a client does (`Fight.requestStart`). V1 behind the left shoulder, V2 left side, V3 low. FOV 60.
- **icon** (S1): `ForceRoam z1_roam1=z1_t1`, Power 0.12 x the frog's, as fight. Camera fitted to the glove and the frog's face inside the central square of the safe box (the 1:1 crop), the avatar joins only if it costs under 1.6x the distance. V1 130 degrees, V2 100, V3 155; low. FOV 50.
- **carry** (S6): `GrantBoss z1_t4`, `LogForce clear`; avatar 9 studs inside zone 1 past the Rolling Log (Z 248), facing the hub, held standing (no walk cycle). V1/V2 front sides, V3 side low. FOV 60.

## The boy (the manager, 2026-11-30: Roblox's classic default boy)
`ApplyDescription`: Institutional white (f8f8f8) head, torso, arms, legs, default smile (144075659), Pal Hair 63690008, Blue and Black Motorcycle Shirt 144076358, Dark Green Jeans 144076760. Each id is checked by `MarketplaceService:GetProductInfo` in the run (name must match, creator must be Roblox, id 1; a failing item is left off): all three printed **VERIFIED** (`Photo: item hair 63690008 = 'Pal Hair' by creator 1 (Roblox)` and the same for the shirt and the jeans). The game's gloves stay. Studio-only: players' avatars are untouched.

## Framing rule
`PhotoMode.SAFE = {x0 = 0, x1 = 0.72, y0 = 0.12, y1 = 1}` (the left 72%, below the top 12%). The camera puts the subject centre at the centre of the 16:9 box inside it (a lens offset) and fits the distance so every required point is inside the box with a margin (icon: the central square). Native Studio viewport in the checks: 1367 x 635.

## Check rows (`studio/checks/PhotoMode.lua` arms, `PhotoModePlay.lua` per shot in play on the SaveOff + AgentGuard profile, `PhotoModeEnd.lua` cleans up)
Run on every shot x 3 variants (PASS = the engine's `WorldToViewportPoint` on the real camera): the helper is ready; HUD off (0 enabled ScreenGuis, CoreGui off, prompts off); every subject (avatar head, bag, each placed boss, Titan, frog, log) inside the safe box; the character's `LocalTransparencyModifier` is 0 after the camera update (sampled at priority Last+1); the camera is the helper's; the avatar faces its target within 15 degrees (base: the camera; punch: the bag; fight, icon: the boss); the boy has a face; the applied hair, shirt and pants are the verified Roblox items and the body colours are white; every granted boss is placed and framed; no error in the log; and after `RemovePhotoMode.lua` no `HFB_Photo*` script is left (PASS), Workspace attributes were `HussForBosses` only (PASS).
Last results: base 31 pass 1 fail (the hair read-back, a bug in the check, fixed), punch 32/0 (after the fix), fight 28/0, icon 28/0, carry 24/0 (those three before the boy change; the boy rows ran on base and punch). Scans: `check_guard` 258 scripts 0 missing, `check_skin`, `check_streaming`, `check_labels`, `check_assets` clean; `check_nosteal` has one hit in `BuildPlots.lua` (not mine).

## Fixes found on the way
Roblox's camera fades the character through `LocalTransparencyModifier`; the helper re-zeroes every character part after the camera step at Last priority. The avatar is held by setting the root's CFrame each Stepped and at render (AutoRotate off). The fight shot re-arms without a Wipe (`Carry.take` drops the carried boss a win leaves, which blocks the next fight). The first icon and fight Power (5000, 2 x) ended the fight in 2 to 4 s; 0.12 x gives 4 s (frog) and 11 to 13 s (Titan).

## Could not assert without eyes (UNVERIFIED, on screen)
Whether each variant looks good (composition, the bag or bosses hidden behind others, the fence in front of a low camera, the glove touching the frog on the frame, the yellow impact star); whether the boy reads right (hair, shirt print) at the shot's size; that the hub deck or walls do not block V2/V3 of the carry shot; the cash piles on the pads in the base shot; the Roblox top-left buttons (cannot be hidden: the safe box keeps the subject out of the top 12%); the avatar's hold looks natural mid-jab; that a viewport other than 1367 x 635 still frames inside the box (the fit uses the live viewport, asserted only at this size). The helper does not walk the carry avatar. Hooks are listed in `team/test-hooks.md` and `Shared/TestHooks.lua` (Photo, PhotoVariant).
