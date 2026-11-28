# M4-05 sound wiring (scripter-sound, 2026-11-28)
Nothing here can be heard. Every result is a count from the dry-mode controller (`Audio._setup{dry=true}`); how any of it sounds is `UNVERIFIED` until the manager has listened. All ids are still 0 (the orchestrator pastes them after the tier A upload), so today the game's M1 sounds are unchanged and every M4 key is silent.

## What was built
- `Skins/{brickbrawl,stub}/Sounds.lua`: `m4` table, 83 keys, same keys and shape in both skins, every id 0 (music = `{A, B}`). `Shared/Skin.lua` schema checks `Sounds.m4`.
- `Shared/Config/Audio.lua` (new): groups, voice caps, variation, tier pitch, ducking, fall-backs, per-key len/max/prio/rolloff.
- `Controllers/Audio.lua`: play-by-key API, pooled voices, group caps with priority takeover, 3D from pooled Parts, SoundGroups with Settings volumes, Music ducking, zone beds, dry mode; hooks listed in its header. M1 huss code paths unchanged (F, singles, fade, the stand-in thud and sting stay when the M4 keys are id 0).
- `ReplicatedFirst/Music.client.lua` (new): rotation with 2 s crossfade; exits silently with no id. **Higgsfield music licence is still the manager's open question; music id stays 0.**
- Hook-ups: `Config.Feel.EVENTS.eventAnnounce`; `Kit.onSound`; `ZoneLighting.onZone`; `Settings.onChange`; `Hud.setPadExtra` + EventBanner (gamepad focus); `Net.lua` `variant?` comments; hooks `AudioDry`, `AudioShow`.
- Built later at the M4 gate (M4-GATE-2, scripter-m4gate): pet idle chirp, carry footsteps and landing, dropped-boss deflate, crate knock, spin ticks (AudioM4 62/0). Still not built: the green-number cash tick (no such number in the UI; the affordable dot tick exists) and the point sources.

## Event -> sound as wired
| Source | Plays |
|---|---|
| BurstClock beat, bag | tier `thud_bag<n>` (pitch 1.04..0.96 across the tier; M1 stand-in for tier 1 or unwired); beat 3 of a three x0.90 +3 dB + `brick_thump` |
| BurstClock beat, fight | `hit_small` (Good) / `hit_medium` (a three) / `hit_large` + `brick_thump` (beat 3); M1 thud until any hit key is wired |
| playBurst perfect | `perfect_sting` if wired (ducks music), else the M1 sting |
| Feel bossHit n=1 / bossHitPerfect | zone voice grunt (tier pitch; -3 dB while F plays) |
| Feel playerHit / lastHeart | `heart_lost` (+ heartbeat loop at one heart) / stops it |
| Feel hazardHit, carryPickup, bossPlaced, incomeCollect (+4 %/pad), upgradeBought, petEquipped, refusal | `hazard_hit` (+grunt), `pop_lift`, `brick_thump`+`cash_tick`, `cash_collect`, `upgrade_buy`, `pet_equip`, `ui_refuse` (1 per 0.5 s) |
| Feel bossDefeated | voice, `hit_large` +0.45 s, `boss_defeat` +0.50 s, `pop_lift` +0.80 s |
| BossMoves walk step | `step_b<bt>` (Titan: `titan_step`), 3D, 70/110 studs, 1 per boss per 0.25 s |
| BossMoves attack/lastHeart windup, impact, impact2; enrageRoar | `windup_b`, `impact_b` (+`element_z` on a signature), 2nd beat x1.10 -4 dB, last heart +2 dB x0.92; `enrage_roar` tier 4+ |
| Fight.State | started: `fight_start` + call + Music duck x0.5 held; loss/run: `fight_lost`; win: release duck |
| Events.Announce | `titan_soon`, `titan_arrive`, `announce`, `titan_leaving`, `rush_start`, `rush_end` |
| Offline.Result, Shop.Grant, Shop.SpinResult | `cash_big` (+`coin_run`), `upgrade_buy` stepped by tier + Music x0.25 |
| Upgrades.State affordable | `cash_tick` (1 per 10 s, not in a fight) |
| Bag.State next tier | `brick_snap` |
| Kit | press (one frame later, dropped if a result sound just played), refuse, toggle, hover (mouse), Hud.modal open/close |
| ZoneLighting.onZone | bed crossfade 1.5 s (zone beds fall back to the hub bed) |
Silent on purpose / covered elsewhere: hussThree/Near/Tap/Over, bagHit(Big), bossWindup, zoneEntered, eventAnnounce (see TEAM CALLs M4-05-2, -3).

## Orchestrator list: key -> file to upload -> where the id goes
Files are in `assets-src/audio/m4/final/`; record each id in `team/assets.md`, then paste into `src/ReplicatedStorage/Skins/brickbrawl/Sounds.lua`, `m4.<key>.ids[n]` (n = the take number; `music` ids[1] = track A, ids[2] = track B). Upload tier A first (30 files, A in the last column); each tier works without the next. Do not touch the stub skin (it stays 0).

| Key | File to upload (assets-src/audio/m4/final/) | Where the id goes (Skins/brickbrawl/Sounds.lua, `m4.<key>.ids[n]`) | Tier |
|---|---|---|---|
| perfect_sting | perfect_sting_1.wav | ids[1] | A |
| perfect_sting | perfect_sting_2.wav | ids[2] | B/C |
| hit_medium | hit_medium_1.wav | ids[1] | A |
| hit_medium | hit_medium_2.wav | ids[2] | B/C |
| hit_medium | hit_medium_3.wav | ids[3] | B/C |
| boss_defeat | boss_defeat_1.wav | ids[1] | A |
| boss_defeat | boss_defeat_2.wav | ids[2] | B/C |
| titan_arrive | titan_arrive_1.wav | ids[1] | A |
| rush_start | rush_start_1.wav | ids[1] | A |
| pet_equip | pet_equip_1.wav | ids[1] | A |
| upgrade_buy | upgrade_buy_1.wav | ids[1] | A |
| ui_press | ui_press_1.wav | ids[1] | A |
| music | music_1.wav | ids[1] (track A) | A (conditional: licence) |
| music | music_alt_1.wav | ids[2] (track B) | C |
| ui_open | ui_open_1.wav | ids[1] | A |
| ui_close | ui_close_1.wav | ids[1] | A |
| ui_refuse | ui_refuse_1.wav | ids[1] | A |
| ui_toggle | ui_toggle_1.wav | ids[1] | B/C |
| ui_hover | ui_hover_1.wav | ids[1] | B/C |
| hit_small | hit_small_1.wav | ids[1] | A |
| hit_small | hit_small_2.wav | ids[2] | B/C |
| hit_small | hit_small_3.wav | ids[3] | B/C |
| hit_large | hit_large_1.wav | ids[1] | A |
| hit_large | hit_large_2.wav | ids[2] | B/C |
| hit_large | hit_large_3.wav | ids[3] | B/C |
| brick_thump | brick_thump_1.wav | ids[1] | A |
| brick_thump | brick_thump_2.wav | ids[2] | B/C |
| brick_snap | brick_snap_1.wav | ids[1] | B/C |
| brick_snap | brick_snap_2.wav | ids[2] | B/C |
| pop_lift | pop_lift_1.wav | ids[1] | A |
| pop_lift | pop_lift_2.wav | ids[2] | B/C |
| pop_deflate | pop_deflate_1.wav | ids[1] | B/C |
| crate_knock | crate_knock_1.wav | ids[1] | B/C |
| crate_knock | crate_knock_2.wav | ids[2] | B/C |
| carry_step | carry_step_1.wav | ids[1] | A |
| carry_step | carry_step_2.wav | ids[2] | B/C |
| carry_step | carry_step_3.wav | ids[3] | B/C |
| carry_step | carry_step_4.wav | ids[4] | B/C |
| carry_step | carry_step_5.wav | ids[5] | B/C |
| carry_step | carry_step_6.wav | ids[6] | B/C |
| hazard_hit | hazard_hit_1.wav | ids[1] | A |
| hazard_hit | hazard_hit_2.wav | ids[2] | B/C |
| heart_lost | heart_lost_1.wav | ids[1] | A |
| heartbeat | heartbeat_1.wav | ids[1] | B/C |
| heartbeat | heartbeat_2.wav | ids[2] | B/C |
| fight_start | fight_start_1.wav | ids[1] | A |
| fight_lost | fight_lost_1.wav | ids[1] | A |
| enrage_roar | enrage_roar_1.wav | ids[1] | B/C |
| enrage_roar | enrage_roar_2.wav | ids[2] | B/C |
| cash_tick | cash_tick_1.wav | ids[1] | A |
| cash_tick | cash_tick_2.wav | ids[2] | B/C |
| cash_tick | cash_tick_3.wav | ids[3] | B/C |
| cash_collect | cash_collect_1.wav | ids[1] | A |
| cash_big | cash_big_1.wav | ids[1] | A |
| coin_run | coin_run_1.wav | ids[1] | B/C |
| pet_chirp | pet_chirp_1.wav | ids[1] | B/C |
| pet_chirp | pet_chirp_2.wav | ids[2] | B/C |
| pet_chirp | pet_chirp_3.wav | ids[3] | B/C |
| pet_chirp | pet_chirp_4.wav | ids[4] | B/C |
| titan_soon | titan_soon_1.wav | ids[1] | B/C |
| titan_leaving | titan_leaving_1.wav | ids[1] | B/C |
| rush_end | rush_end_1.wav | ids[1] | B/C |
| announce | announce_1.wav | ids[1] | A |
| titan_step | titan_step_1.wav | ids[1] | B/C |
| titan_step | titan_step_2.wav | ids[2] | B/C |
| titan_step | titan_step_3.wav | ids[3] | B/C |
| thud_bag2 | thud_bag2_1.wav | ids[1] | B/C |
| thud_bag2 | thud_bag2_2.wav | ids[2] | B/C |
| thud_bag2 | thud_bag2_3.wav | ids[3] | B/C |
| thud_bag3 | thud_bag3_1.wav | ids[1] | B/C |
| thud_bag3 | thud_bag3_2.wav | ids[2] | B/C |
| thud_bag3 | thud_bag3_3.wav | ids[3] | B/C |
| thud_bag4 | thud_bag4_1.wav | ids[1] | B/C |
| thud_bag4 | thud_bag4_2.wav | ids[2] | B/C |
| thud_bag4 | thud_bag4_3.wav | ids[3] | B/C |
| thud_bag5 | thud_bag5_1.wav | ids[1] | B/C |
| thud_bag5 | thud_bag5_2.wav | ids[2] | B/C |
| thud_bag5 | thud_bag5_3.wav | ids[3] | B/C |
| thud_bag6 | thud_bag6_1.wav | ids[1] | B/C |
| thud_bag6 | thud_bag6_2.wav | ids[2] | B/C |
| thud_bag6 | thud_bag6_3.wav | ids[3] | B/C |
| step_b1 | step_b1_1.wav | ids[1] | A |
| step_b1 | step_b1_2.wav | ids[2] | B/C |
| step_b1 | step_b1_3.wav | ids[3] | B/C |
| step_b2 | step_b2_1.wav | ids[1] | B/C |
| step_b2 | step_b2_2.wav | ids[2] | B/C |
| step_b2 | step_b2_3.wav | ids[3] | B/C |
| step_b3 | step_b3_1.wav | ids[1] | B/C |
| step_b3 | step_b3_2.wav | ids[2] | B/C |
| step_b3 | step_b3_3.wav | ids[3] | B/C |
| step_b4 | step_b4_1.wav | ids[1] | B/C |
| step_b4 | step_b4_2.wav | ids[2] | B/C |
| step_b4 | step_b4_3.wav | ids[3] | B/C |
| step_b5 | step_b5_1.wav | ids[1] | B/C |
| step_b5 | step_b5_2.wav | ids[2] | B/C |
| step_b5 | step_b5_3.wav | ids[3] | B/C |
| step_b6 | step_b6_1.wav | ids[1] | B/C |
| step_b6 | step_b6_2.wav | ids[2] | B/C |
| step_b6 | step_b6_3.wav | ids[3] | B/C |
| step_b7 | step_b7_1.wav | ids[1] | B/C |
| step_b7 | step_b7_2.wav | ids[2] | B/C |
| step_b7 | step_b7_3.wav | ids[3] | B/C |
| windup_b1 | windup_b1_1.wav | ids[1] | A |
| windup_b1 | windup_b1_2.wav | ids[2] | B/C |
| windup_b2 | windup_b2_1.wav | ids[1] | B/C |
| windup_b2 | windup_b2_2.wav | ids[2] | B/C |
| windup_b3 | windup_b3_1.wav | ids[1] | B/C |
| windup_b3 | windup_b3_2.wav | ids[2] | B/C |
| windup_b4 | windup_b4_1.wav | ids[1] | B/C |
| windup_b4 | windup_b4_2.wav | ids[2] | B/C |
| windup_b5 | windup_b5_1.wav | ids[1] | B/C |
| windup_b5 | windup_b5_2.wav | ids[2] | B/C |
| windup_b6 | windup_b6_1.wav | ids[1] | B/C |
| windup_b6 | windup_b6_2.wav | ids[2] | B/C |
| windup_b7 | windup_b7_1.wav | ids[1] | B/C |
| windup_b7 | windup_b7_2.wav | ids[2] | B/C |
| impact_b1 | impact_b1_1.wav | ids[1] | A |
| impact_b1 | impact_b1_2.wav | ids[2] | B/C |
| impact_b2 | impact_b2_1.wav | ids[1] | B/C |
| impact_b2 | impact_b2_2.wav | ids[2] | B/C |
| impact_b3 | impact_b3_1.wav | ids[1] | B/C |
| impact_b3 | impact_b3_2.wav | ids[2] | B/C |
| impact_b4 | impact_b4_1.wav | ids[1] | B/C |
| impact_b4 | impact_b4_2.wav | ids[2] | B/C |
| impact_b5 | impact_b5_1.wav | ids[1] | B/C |
| impact_b5 | impact_b5_2.wav | ids[2] | B/C |
| impact_b6 | impact_b6_1.wav | ids[1] | B/C |
| impact_b6 | impact_b6_2.wav | ids[2] | B/C |
| impact_b7 | impact_b7_1.wav | ids[1] | B/C |
| impact_b7 | impact_b7_2.wav | ids[2] | B/C |
| voice_z1 | voice_z1_1.wav | ids[1] | A |
| voice_z1 | voice_z1_2.wav | ids[2] | B/C |
| voice_z1 | voice_z1_3.wav | ids[3] | B/C |
| voice_z2 | voice_z2_1.wav | ids[1] | B/C |
| voice_z2 | voice_z2_2.wav | ids[2] | B/C |
| voice_z2 | voice_z2_3.wav | ids[3] | B/C |
| voice_z3 | voice_z3_1.wav | ids[1] | B/C |
| voice_z3 | voice_z3_2.wav | ids[2] | B/C |
| voice_z3 | voice_z3_3.wav | ids[3] | B/C |
| voice_z4 | voice_z4_1.wav | ids[1] | B/C |
| voice_z4 | voice_z4_2.wav | ids[2] | B/C |
| voice_z4 | voice_z4_3.wav | ids[3] | B/C |
| voice_z5 | voice_z5_1.wav | ids[1] | B/C |
| voice_z5 | voice_z5_2.wav | ids[2] | B/C |
| voice_z5 | voice_z5_3.wav | ids[3] | B/C |
| voice_z6 | voice_z6_1.wav | ids[1] | B/C |
| voice_z6 | voice_z6_2.wav | ids[2] | B/C |
| voice_z6 | voice_z6_3.wav | ids[3] | B/C |
| element_z1 | element_z1_1.wav | ids[1] | B/C |
| element_z1 | element_z1_2.wav | ids[2] | B/C |
| element_z2 | element_z2_1.wav | ids[1] | B/C |
| element_z2 | element_z2_2.wav | ids[2] | B/C |
| element_z3 | element_z3_1.wav | ids[1] | B/C |
| element_z3 | element_z3_2.wav | ids[2] | B/C |
| element_z4 | element_z4_1.wav | ids[1] | B/C |
| element_z4 | element_z4_2.wav | ids[2] | B/C |
| element_z5 | element_z5_1.wav | ids[1] | B/C |
| element_z5 | element_z5_2.wav | ids[2] | B/C |
| element_z6 | element_z6_1.wav | ids[1] | B/C |
| element_z6 | element_z6_2.wav | ids[2] | B/C |
| bed_hub | bed_hub_1.wav | ids[1] | A |
| bed_z1 | bed_z1_1.wav | ids[1] | B/C |
| bed_z2 | bed_z2_1.wav | ids[1] | B/C |
| bed_z3 | bed_z3_1.wav | ids[1] | B/C |
| bed_z4 | bed_z4_1.wav | ids[1] | B/C |
| bed_z5 | bed_z5_1.wav | ids[1] | B/C |
| bed_z6 | bed_z6_1.wav | ids[1] | B/C |

## Verification status: UNVERIFIED (no Studio turn)
The `studio` lock was held by `scripter-perfgate` (lease renewed to about 1 h) with `animator-titan` ahead of me for the whole window; I left the queue and ran nothing in Studio. **My code has never run.** Repo scans after the edits: check_skin 0 hits, check_guard 0 unguarded, check_nosteal 0 hits, check_labels 0 problems.
To run (holding `studio`, edit mode, after one full sync): `require(game.ServerStorage.DevSync:Clone())()` then `.run("checks/AudioM4.lua")`; expect `AudioM4: N passed, 0 failed` (it prints every PASS/FAIL, clears the SoundGroups and `workspace.HFB_Audio` it makes, plays nothing). Then re-run M4-07: `studio/checks/SyncTest.lua` at FrameCap 60/30/15 (the M1 huss path is unchanged: F, singles, thuds still go through the same calls; only `Sound:Play` is skipped under `AudioDry`). Fix syntax slips first if the sync reports a script error in `Controllers/Audio.lua`.
On-screen / ear checks (main session, UNVERIFIED): set `HFB_AudioShow` = a key to hear it once; Kit press/open/close; zone bed crossfade with `HFB_ZoneLightForce`; gamepad d-pad up from the HUD slots reaches the event banner (`HFB_EventShow = titanHere:3:z3_t5`); Settings sliders move Music/Ambience and the other groups live.
