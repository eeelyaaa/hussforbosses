# M5 playtest bugs P1, P2, P6 (scripter-p126, opus, 2026-11-28)
The manager's words (decisions.md, 2026-11-28): "P1. why does removing all pets equip all three", "P2. the UI's above each boss
seem to flash really fast", "P6. auras don't follow the bosses". Screenshot `m5-manager-playtest/zone1.webp`.

## How it was run
Studio lock `scripter-p126` (acquired at once, released after cleanup). New check, kept for the gate:
- `studio/checks/PlaytestBugs.lua` (installer, edit mode) puts in the client probe `PlaytestBugs.client.lua` (LocalScript
  `HFB_BugProbe`), the RemoteEvent `BugProbe` and the runner `PlaytestBugsRun.lua` (ModuleScript `ServerStorage.HFB_BugRun`).
- Play: `run_script_in_play_mode` (start_play, timeout 58) with `return require(game.ServerStorage.HFB_BugRun)()`; about 31 s.
  Remove: `HFB_BugProbeRemove = true`, run the installer again.
- The client probe walks the real avatar through zone 1 (10 s) and zone 6 (10 s) among the walking roamers and samples EVERY
  frame. The runner checks P1 on the real joined player and puts that player's `petsShown` / `petsChosen` back exactly.

**Sync note:** the gui-designer was editing `Ui/Kit`, `Upgrades`, `BagPanel`, `Hud` (mtimes 2 min old), so no full sync. The five
changed modules (`Systems/Pets`, `Data/Schema`, `Config/Rebirth`, `Controllers/BossFx`, `Controllers/BossVisuals`) were set from
the sync server's `/files` and each swapped once for a fresh instance (one module each, no tree). The place is ahead of its last
full sync for those five only; the orchestrator's next full sync settles it. `Shared/Net.lua` changed a comment only.

## Repro (before the fix, same probe, two runs)
| Bug | Measured | Rows |
|---|---|---|
| P1 | owned {power, cash, zoom}; Show {} -> `Pets.shown` = all three | FAIL "toggle the last off: ZERO follow" (got pet_power,pet_cash,pet_zoom); the record has no way to say "none" |
| P2 | 13 tags, 73 to 80 mode/height changes in 10 s | FAIL mode changes 2 in 1 s, 3 in 2 s; FAIL height offset changes 3 to 4 times in 1 s |
| P6 | 68 aura-pad frames in zone 6, every one on the invisible template | FAIL aura on a hidden template (68 / 64 pad-frames); ring 26.4 studs from any drawn boss; 708 / 745 cube-frames away from a boss |

## Causes
- **P1** `Systems/Pets.shown`: an empty saved list meant "the default, the first 3 owned", whatever the player did. The rule was
  written into the server header and asserted by `checks/Pets.lua` b5 ("an empty list is accepted and means the default").
- **P2** `Controllers/BossVisuals` slowTick re-picked each tag's mode from scratch every 0.25 s with hard edges (rank 6/7, 45
  studs) and lifted every text tag by its distance RANK (1 stud a rank), so two roamers swapping distance made both tags jump, and
  a tag on an edge popped full/power/dot. Each 4 Hz change was a pop (Visible on/off). No duplicate tag per boss was found (0
  frames with a second BillboardGui, 0 strays); the screenshot's stacked "Chomp Frog" pair is two frogs at different depths whose
  tags cover each other on screen.
- **P6** `Controllers/BossFx.discover` tracks every `HFB_Boss` model in the workspace, which includes the Persistent `Boss_*`
  templates on the retired Fixed pads (drawn invisible by `BossVisuals.hidePads`). `Boss_z5_t5` / `Boss_z6_t6` got standing auras
  at the pad spot, which never move; the bosses the player sees walk away from them. Also: a moving boss's aura was placed at 10
  to 30 Hz (`FAR_HZ`/`NEAR_HZ`), trailing a walking boss.

## Fixes
- **P1** new saved key `petsChosen` (Schema DEFAULTS false, PROTECTED, claim `Pets`, validated as boolean or nil, Rebirth KEPT).
  `Pets.resolve(owned, saved, chosen)`: chosen (or an older record with a non-empty list) -> the saved list minus unowned, which
  may be EMPTY; never chose and nothing saved -> the default. Every Show and every purchase writes `petsChosen = true`. Purchase
  rule from `requirements/m5-design.md` section 11: once chosen, a bought pet joins only below FOLLOW_MAX, never pushing one out.
  No version bump (reconcile fills false; the manager's record loaded as `petsChosen=false` with its list kept).
- **P2** hysteresis on each edge (text kept to rank 8, entered at rank 6; power-only from 49 studs, full again at 41), a 1.2 s
  minimum hold per mode change, a fixed height (rank stagger removed), a farther tag that covers a nearer one on screen drops to
  its dot (enter 0.8, clear 1.15 tag heights), every change fades over 0.18 s (transparency tweens; `TagMode` attribute on the
  gui). Still at 4 Hz.
- **P6** `BossFx.add` refuses a model inside an `HFB_BossPad` (never drawn); a hidden model (`CarryHidden`, PrimaryPart fully
  transparent) shows no aura while hidden; a boss that moved since its last placement is placed on that frame (still bosses keep
  their rate); the ring and orbit turn with the boss's heading; `H` is re-read at 4 Hz so a rescaled boss's ring, cubes and orbit
  follow. Removal unchanged (AncestryChanged, pool park).

## After the fix (PlaytestBugs, two runs)
**27 PASS / 0 FAIL** on the last run (P1 11, P2 9, P6 6, probe finished 1; before the fix the same rows gave 8 to 9 FAIL). P2: 20 to 24 changes in 10 s, max 1 mode change
in 1 s, 0 height changes, longest on-screen cover 0.40 s. P6: 199 aura-pad frames, 170 on a boss that moved that frame (a walking
roamer drawn as a Titan on this client), worst ring offset 0.00 studs, 0 on a template, 0 cubes out. P1: zero follow after the
last toggle, kept through write + load, the four resolve rows, restore exact (`petsShown` pet_cash,pet_zoom,pet_power; chosen false).
- `checks/BossFx.lua` (edit mode, fresh modules): **105 PASS / 0 FAIL**.
- Scans: `gate_scans.py` 6 of 6 clean (guard 136 scripts, skin 0 hits, labels 0, streaming 0, nosteal 0, assets 180/180).
- After: play stopped, probes, RemoteEvents and runner removed, 0 `HFB_` attributes, the manager's profile as it was.

## Not run (and why)
- `checks/Pets.lua` b and c: they rewrite the joined player's profile and c6 REBIRTHS it; the manager's profile has their
  progress. Rows b4, b5, c4, c5 were changed to the new rule (b5 asserted the bug); run them on a throwaway profile at the gate.
  The purchase rule (joins only below 3 once chosen) is therefore **code only** (C).
- `checks/RoamClient` (tags and roamers regression): two play calls timed out at the MCP's limit (the probe needs about 55 s).
  Run it at the gate with the orchestrator's longer runner.

## New check rows (would have caught each bug)
| Row | Bug |
|---|---|
| P1 toggle the last off: ZERO pets follow; chose none survives write + load; resolve never-chose / chose-none / old record / chosen-unowned | P1 |
| P2 per tag, every frame for 10 s walking: mode changes <= 1 in 1 s and <= 2 in 2 s; height changes <= 1 in 1 s; Enabled no flip; one BillboardGui per drawn roamer; no stray; no two text tags covering each other on screen > 1.5 s | P2 |
| P6 every frame for 10 s walking: no aura on a hidden template; every ring within 1.5 studs of a drawn boss; every cube within 1.2 H; at least 30 frames of an aura on a boss that moved that frame | P6 |

## On-screen list for the main session (UNVERIFIED until looked at)
1. Pets screen: turn every pet off -> none follow; rejoin -> still none; turn one on -> only that one.
2. Zone 1, walk among 5+ frogs with the camera turning: tags hold steady, change by a short fade, no up/down jumping; a far
   frog behind a near one shows its dot, not a second name on top. Phone emulator too.
3. Zone 5/6: Legendary/Mythic roamers walk with their cubes and ground ring on them; no aura floating on an empty pad.
4. Carry a tier 5/6 boss home and place it: the aura rides with the carried boss (hidden during the hop), then sits on the pad.
5. A Titan (Rare event or `HFB_FxShow`): the aura moves and turns with it.
6. Gui-designer follow-up from the design (section 11): an UNFOLLOW ALL button on the Pets screen (`Ui/Pets` sends `{ shown = {} }`).
