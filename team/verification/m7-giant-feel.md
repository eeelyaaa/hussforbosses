# M7 W1: the giant's moves, arrival and defeat (animator-vfx, anim-m7w1, 2026-12-02)

Brief: `requirements/m7-w1-common.md`; spec `roadmap/m7-spec.md` 1.6 / 1.7; contract `m7-contract.md` 4 (Client), 7 (W1 files);
look `m7-giant-look.md` (A Grumble Hill, PROVISIONAL); model `verification/m7-model-import.md` (built, **not imported yet**).
Everything is behind the flag GIANT (`Features.client`): with it off Controllers/Giant draws nothing and the Feel rows are never played.

## Files (game repo, all mine for W1)
| File | What |
|---|---|
| `src/ReplicatedStorage/Shared/Moves/sig/sp_giant.lua` (new) | the giant's moves: guard, the two-fist slam (attack, lastHeart), hits, stagger, gloat, defeat (topple), getUp (dizzy), arrive, leave, walk, idle, halfIdle, cheer |
| `src/StarterPlayer/StarterPlayerScripts/Controllers/Giant.lua` (new) | arrival, rumble, steps, slam ring, topple, keep (crate flight), getUp stars, leave fade; the stand-in rig; hook GiantShow (when listed) |
| `src/ReplicatedStorage/Shared/Config/Feel.lua` | rows giantRumble, giantArrive, giantStep, giantSlam, giantDown, giantKeep, giantLeave; `Feel.GIANT` numbers |
| `src/StarterPlayer/StarterPlayerScripts/Controllers/Feel.lua` | giant rows: `falloff` (camera / punch / haptic fade with distance), the giant's blows at weight 4, `Feel.zoneAt`, `Feel.giantId` |
| `studio/checks/GiantFeel.lua` (new) | edit rows A-D, play rows P1-P11 (below) |

## The Feel pass: what the player sees, hears and feels
Sound is W2 (audio-specialist): every row below is a `Feel.onEvent` name Audio can hang a sound on (the spec 1.7 names).

| Moment | Sees | Feels (Feel row) | Hears (W2, for the audio-specialist) |
|---|---|---|---|
| 60 s warning (`giantSoon`) | the banner (gui) | `giantRumble` x3 over 1.2 s, trauma 0.14 each + a long low buzz; only in the hub and zone 1; Screen shake / Reduced motion respected (Feel) | `giantRumble`: low rumble, 1.5-2 s, felt more than heard |
| Arrival (hour start, 2.5 s) | eyes dark; it hauls itself over the far wall hand over hand (0-1.15 s), tops out stretched tall, DROPS (QuadIn) and lands at 1.6 s squashed with its fists slamming down; a ring of cubes runs out 45 studs (0.7 s, sinking); nearby roamers hop (`notice`, up to 6, staggered); 0.25 s later the eyes flicker on (off/on 4 times) and stay lit | `giantArrive`: trauma 0.6, a punch down, dust 14 + cubes 10, a strong buzz; all fading with distance to 160 studs | `giantArrive`: a climb scrape then a huge thud at 1.6 s (the impact), one-shot |
| Walking | heavy rock side to side, squash on each contact, fists swinging, the tree swaying behind; BossFx's footfall dust (tier 4) | `giantStep` each contact within 80 studs: trauma 0.12 x distance, dust 3, a tick; weight 4 in the info | `giantStep`: weight-4 footfall, heard to 80 studs (spec) |
| Its attack (fight) | the wind-up (the hard band's 1.0 s): both fists straight up over the hill, body stretched tall and leaning back, the tree bent back; held from 0.67 s with BossFx's shake, red ring and "!" telegraph; the slam drives both fists into the ground in front, body pitched forward | the player's own `hit` / `lastHeart` now at weight 4 (was 2: a special read as 9 studs); `giantSlam` at the fists: a small cube ring, dust 8, cubes 8, trauma 0.15 within 60 studs | `giantAttack` (wind-up roar / creak) and the slam thud on the impact |
| Countered | the biped-style reel (stagger), the tree whipping | `counter` (unchanged) | `giantCounter` |
| The win (the winner's screen) | it wobbles, lurches, TOPPLES BACKWARD onto its back at 0.55 s (cubes scatter), bounces, lies | `giantDown`: trauma 0.45, cubes 24, dust 16, a long buzz (fades to 120 studs), on top of `bossDefeated` (card, confetti) | `giantDown`: a big topple crash |
| Later wins | after 0.8 s it pushes up on its fists, sits, stands, sways dizzy with 5 yellow cubes circling over its face (1.45 s), walks on | - | dizzy "tweety" loop optional |
| First win (`Fight.State giant.first`) | 0.5 s after it lies down: it fades into a crate that grows at its chest (0.55 s), the crate arcs to the player's own plot crate (1.1 s), then the giant fades back in and gets up dizzy (it is still roaming for the others) | `giantKeep`: confetti 30, a notification buzz | `giantKeep`: whoosh + pop |
| Hour end (endsAt - 2.5 s) | a big yawn (stretched, fists up), a crouch, a leap up and back, falls away behind; fades out over 0.6 s from the leap | `giantLeave` at the leap: trauma 0.25, dust 10 (to 120 studs) | `giantLeave`: yawn, then a whoosh |

Feel.GIANT numbers and the reasons are in `Config/Feel.lua`. Every one is a starting point for the manager's playtest.

## Lines for other owners (I do not edit these files)
1. **scripter A, `Shared/TestHooks.lua` HOOKS** (and `team/test-hooks.md`), so the manager and the checks can see each moment on demand:
   `GiantShow = { kind = "client", type = "string", doc = "'arrive' | 'slam' | 'down' | 'keep' | 'getUp' | 'leave' | 'rumble' | 'stars' | 'walk' | 'idle' | 'standIn' | 'standInOff': Controllers/Giant plays that moment on the drawn giant, else on a stand-in rig made 40 studs ahead of the camera (needs the GIANT flag); cleared after use (M7 W1 animator)" },`
   Controllers/Giant only listens when the entry exists (`TestHooks.HOOKS.GiantShow`).
2. **scripter A, Systems/Roam (the giant's legs):** (a) the arrival: the giant appears at the loop point nearest zone 1's far wall, FACING AWAY from it (toward the gate), and stands still for ARRIVE_S (already so), because `arrive` starts 0.95 H (27 studs) behind and 0.5 H up of where it lands: with its back to the far wall it comes over that wall. (b) The leave: for its last LEAVE_S seconds before endsAt it stands still, facing away from the far wall again, so `leave` (a leap up and back) goes out over the wall; the roamer is removed at endsAt (as now).
3. **Import (modeler / main session, `studio/ImportGiant.lua` / `verification/m7-model-import.md`):** (a) import `Body_Neon` **untextured** (Material Neon, Color = the skin's eye colour `#FFF0A6` set from the skin, as Aurora Owl's bands): every Body_Neon cube is the eye colour, so it looks the same, and Controllers/Giant can then take the eyes dark (Effects.feel.ink) and light them; with the atlas texture it can only swap Neon for SmoothPlastic (pale yellow, not dark). (b) **Add a `Head` joint** (the face step as its own group, or an empty small part jointed to Body named Head): Controllers/BossMoves waits for Body, Head, FistL and FistR (its `REQUIRED`) before animating a model in a streamed workspace and stalls 10 s without a Head (`streamingNeedsWait`). The giant's moves never key Head, so any Head at rest is right. Or: BossMoves' owner lets a model with the `CreatureId` sp_giant skip Head.
4. **Audio-specialist (W2):** the rows above are the names to hang sounds on (`Feel.onEvent`); `giantStep` carries `weight = 4`, `at` (the feet) for 3D placement.
5. **Ring owner (W2, `Controllers/Ring`):** BossFx's fight telegraph ring is DIAMETER_H 1.2 x H = 34 studs on the giant; if it reads too big beside the "1.5x YOU" ground ring, cap it for H > 20 (BossFx is not mine).

## Checks (Studio MCP, lock `anim-m7w1`, 2026-12-02; place marker true, StreamingEnabled true)
Synced (`DevSync: 244 files, 2 updated, 240 modules swapped` after the fix), then in edit mode:
| Check | Result |
|---|---|
| `checks/GiantFeel.lua` edit rows A1-A17, B1-B4, C1-C4, D1-D3 | **31 PASS, 0 FAIL** |
| `checks/Feel.lua` (every Config.Feel row, the seven giant rows included) | **69 passed, 0 failed** |
| `checks/FightBackFx.lua` (edit part) | **0 failures** |
| `checks/BossFx.lua` | **106 lines, 0 FAIL** |
| `tools/gate_scans.py` | **7 of 7 clean** (skin, guard, streaming, labels, nosteal, assets, analytics) |
| GiantFeel play rows P1-P11 (`run_script_in_play_mode`, server side, the stand-in rig 600 studs up, stand-in profile `HFB_SaveOff` + `HFB_AgentGuard` set last and read back) | first run **8 PASS, 3 FAIL**: a stack overflow (getUp cut the held defeat, whose `end` started getUp again) and P2 read during the server's start-up hitch. Fixed (getUp marks the model `rising`; a defeat counts only after it ran 0.75 s; the play part waits 3 s first). Second run **11 PASS, 0 FAIL** |

Second run's move log on the stand-in: `arrive/impact@1.64 arrive/end@2.50 attack/impact@3.20 (0.21 in) defeat/impact@4.74 (0.57 in) defeat/end@4.99 getUp/start@4.99 getUp/end@7.59 ... (keep) defeat/end@8.80, crate, getUp/start@10.99 ... leave/end@17.05`; stats: arrivals 1, lands 1, eyesLit 1, slams 1, downs 2, getUps 2, stars 2, keeps 1, leaves 1. Every move ended at rest (body within 0.05 studs), no fx piece left.

**Cost.** BossMoves stepping the giant through its arrival with the landing ring live: avg **0.050 ms**, peak **0.291 ms** a frame (157 frames, server-side probe, the stand-in). Controllers/Giant itself: a 5 Hz table lookup, a Heartbeat only while an effect lives (at most 18 + 12 + 5 + 1 pooled parts), the onMove listener returns at the first line for any other boss. **UNVERIFIED:** client script time at the hub / zone 1 with the REAL giant drawn (M6 budget: client scripts <= 2 ms / frame): the model is not imported, so no roamer can be drawn yet. Owed with the import (the perf probe of `verification/m6-perf-h.md` with `GiantForce start`).

Left: Studio in edit mode, Workspace attributes `HussForBosses` only, no check folder or stand-in left, lock released. Not saved.

## Not verified here (on-screen checks for the main session: computer use, after the import and with GIANT + BOSS_HOURS on in Studio)
Until the import, every row can be seen on the stand-in rig with `HFB_GiantShow` once scripter A lists the hook (line 1 above).
1. Desktop 1920x1080, camera in zone 1 about 40 studs from the arrival point, `HFB_GiantForce = start`: the giant climbs over the FAR wall (not out of the floor or a side wall) and drops in; the ring of cubes runs out on the ground; nearby roamers hop; the eyes are dark during the climb and flicker on after the landing; the camera bumps once. Again from the hub gate (falloff: a small bump only).
2. Phone emulator (iPhone 14, landscape), in a giant fight at Power 100: the wind-up (both fists straight up over the hill) is readable from the fight camera for most of the 1.0 s before the slam; the counter window feels fair; the slam ring sits between the fists, on the ground.
3. Win the fight: it topples BACKWARD onto its back (not into the ground: the 0.26 H lift), bounces, then (first win) fades into a crate that flies to your own plot's crate; (a later win, `HFB_SetGiant wins=1`) it gets up dizzy with five yellow cubes circling over its face and walks on.
4. Walk beside it: footfall bumps within about 80 studs, none from the hub; the walk reads heavy (rock, squash, fists swinging, the tree swaying), no foot sliding that jars at 3 studs/s (the cycle is clamped to 2.0 s).
5. `HFB_GiantForce = soon` while in the hub: three small rumbles; none in zone 3.
6. Hour end (`HFB_GiantForce = start,s=10`): the yawn, the leap away over the far wall and the fade; it does not leave while you are fighting it.
7. Screen shake off and Reduced motion (Settings): no camera motion from any giant row; the rings and stars still play.
8. The eyes with the real import: dark during the climb only if `Body_Neon` is untextured (line 3a); with the atlas texture they only lose their glow.
