# M3-F9-5: pet follow visuals (scripter, sonnet, 2026-11-28)

Studio: lock taken (`scripter-petfollow`), released. Status: **CODE DONE; SetupPets and the client probe PASS (probe on the stub skin, see
"Blocker"); on-screen looks UNVERIFIED (main session).** Nothing committed.

## Files
- `src/StarterPlayer/StarterPlayerScripts/Controllers/Pets.lua`: filled (was the stub). Reads `Pets.Followers` and `Pets.State`; clones
  `ReplicatedStorage.PetTemplates.<Models.pets[id].model>`; draws followers and plot pets; `Pets.seam` for checks.
- `src/ReplicatedStorage/Shared/Config/PetsLook.lua`: new (every number: rates, budgets, distances, per-pet follow pose and tell).
- `src/ReplicatedStorage/Skins/brickbrawl/Models.lua`, `Skins/stub/Models.lua`: `pets` rows, same keys (id, mesh ids per group, texture).
- `src/ReplicatedStorage/Shared/TestHooks.lua` + `team/test-hooks.md`: client hook `PetForce`.
- `studio/SetupPets.lua` (re-runnable, builds `ReplicatedStorage.PetTemplates`), `studio/checks/PetsClient.lua` (installer / remover) and
  `PetsClient.client.lua` (the probe).

## What was run
1. Repo scans, game repo root: `check_guard` 107 scripts 0 missing; `check_skin` 0 hits (128 files); `check_streaming` 0; `check_labels` 0 problems
   (no BillboardGui added); `check_nosteal` 4 hits, all in `studio/BuildPlots.lua` (another owner's, retired-lock-tag checks).
2. Sync (nothing under `src/` changed in the 3 minutes before), then `run("SetupPets.lua")`: **0 FAIL**. Per pet: groups equal the data file's,
   rest pose of every joint, identity rotations, Motor6D count, PrimaryPart Body anchored and the rest unanchored/massless/no collision/no query,
   feet on y 0, bounding box equal to the look file (max diff 0.00), Neon only on `pet_zoom.SigFlame` and `pet_focus.Sig`, every MeshPart white with
   texture and mesh, every MeshId equal to the skin row's. 7 templates.
3. Client probe `checks/PetsClient.lua` (installed, play mode, removed after): **fails=0**, run with `HFB_ForceSkin = stub` (see Blocker) and
   templates temporarily cloned as `Pet_<id>_stub`:
   - follow offset: slots (-2.5, 4), (2.5, 4), (0, 7), worst error 0.00; facing dot 1.000; hop pets at lift 0, hover pets at 1 (0.98, 1.14 in the bob);
   - a teleport of 80 studs: all pets beside the owner within 3 frames; and back;
   - walking: moving true, the mole hops 0.50, the pig leans 0.17 rad; stopped: moving false, hops finished; the duck leans standing (0.17), the pig does not;
   - camera behind the avatar: the middle pet fades to 0.99 (this run it was the near-camera rule, 5 studs away); from above the fade clears;
   - budget: 10 owners x 3 = 30 wanted, **24 drawn**, own 3 always, an owner at 400 studs not drawn, kept owners all nearer than dropped ones;
     phone: 12 drawn, own 3 kept; **24 followers = 24 models, 82 parts, 164 instances**; step cost **0.204 ms** (desktop Studio);
   - cleanup: an owner removed = its pets destroyed; empty rows = no records, 0 models under `HFB_ClientPets`; end: 0 left;
   - every tell moves its part (flex dev 0.26, flap 0.35, rocket 0.25 with flame scale to 1.10, jab 0.28, heart 0.09 scale 1.15, ring 3.1, door 1.2);
     hop pets lift 0.50 / 0.30 (guard) while the owner walks; floaters peak 1.15; pig, duck lean, panda does not.
   - the local player's plot had its Bag streamed in: `plot pets standing: 4 of 4` with seven forced.
4. Cleaned up: `HFB_ForceSkin`, `HFB_PetForce`, `HFB_PetsClientRemove` cleared; probe, RemoteEvent and listener removed; stub templates removed; play stopped;
   studio lock released. No background loop.

## Blocker found (not mine; not fixed)
`src/ReplicatedStorage/Skins/brickbrawl/Lighting.lua` line 40 has a syntax error (`colorShiftTop = hex("#FFFFFF") -- warm shift removed: it
yellowed the grass,` the comma is inside the comment). It is the lighting-specialist's M3-20b edit (file time 00:19). With it synced, `CheckSkin.lua` stops
("Expected ',' after table constructor element") and the brickbrawl skin cannot load, so **no check could run on `brickbrawl`**. The probe was run on the
stub skin instead. Needs: fix the comma, resync, rerun `CheckSkin.lua` (my `Models.pets` rows must pass the shape parity between the skins) and the
on-screen list below.

## Behaviour as built (see TEAM CALLs M3-F9-5-1 to 3)
- Up to 3 shown pets of every player follow in a loose triangle behind, smoothed, facing the owner; a jump lifts them about half; no gameplay, no remote.
- Own pets always; others within 110 studs; 24 followers (phone 12); plot pets (owned, not shown) in a row beside the plot's Bag, 150 studs, 12 (phone 4), still.
- Out of the way: fade near the camera and on the camera-to-avatar line (own); no collision, no raycast hit.
- Fights: nothing special yet (the look file's "sit and cheer" is the animator's dressing; `Config.PetsLook.PETS` is where it would go).

## UNVERIFIED, for the main session (on screen)
Hook for all of these: set Workspace attribute `HFB_PetForce` in play mode (a client hook; clear it after). `pet_zoom` shows one duck; a list of seven shows 3 followers
and 4 on the plot beside the bag.
1. `HFB_PetForce = pet_power`: the mole hops behind-left while you run, still when you stop; the fists pump every 2 s. Then `pet_cash` (wings flap, floats,
   leans), `pet_zoom` (leans always, rocket shakes, flame flickers and grows when running), `pet_brawler` (jab triplet every 3 to 5 s), `pet_guard` (low hops,
   heart beats), `pet_focus` (floats seated, ring turns, no lean), `pet_vault` (door opens every 5 to 7 s: **check the swing direction, sign unverified**).
2. At phone size (874 x 402): `pet_power,pet_cash,pet_zoom` follow; the avatar is not hidden by the middle pet; the Huss button view and a punch are clear.
3. All seven: 3 follow, 4 stand beside the bag on the plot at the right height, facing the way the bag faces, not inside the bag or the spots.
4. Each pet's look next to the avatar (texture, white colour, Neon only on the duck's flame and the panda's ring).
5. Two players: the other player's pets are seen following them (two-device or a second client; Studio's server needs two test clients).
Published-only: pets on a real server with 8 players (`Followers` rows from the real server), a pet pass bought mid-session appearing at once.
