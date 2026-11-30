# M6-FE-1: heavier boss hits, the bag's answer, selling (animator-vfx, 2026-11-29)
The manager's words: "bosses hitting you should have more intense effect than a glass sound. especially those that are bigger than you/more rare"; "the punching bag [should have] a 'hit' effect on it ... small shake when hit with each huss ... chained husses amplify the effect"; audit A6 (selling has no feel). Numbers are GD-1 (`m6-design.md` s2, s3) through `Config.Feel.HIT_WEIGHT / BAG_HIT / BAG_CHAIN` and `Shared/Weights`; nothing new was invented. The sound side is AU-1's.

## What changed (files)
- `src/ReplicatedStorage/Shared/Config/Feel.lua`: EVENTS rows `bossImpact` and `bossSold` (new); the `hit` / `playerHit` base rows now take the weight-1 row's values (so base row and table agree).
- `src/StarterPlayer/StarterPlayerScripts/Controllers/Feel.lua`:
  - **Weight**: `Feel.play("hit" | "playerHit" | "lastHeart" | "bossImpact")` adds `weight, tier, rarity, sizeRatio, titan` to the info (`Weights.hit` of the fight boss's `CreatureId` / `Variant`; a boss it cannot read falls back to a Common; `HFB_HitWeight` forces it) and plays that weight's row (cached per event and weight, no per-frame allocation): trauma, hit stop (0 at w1), kick, punch, edge, desat peak (-0.7 at w4), dust, cube debris, haptic, knock-back, knee dip (a camera `up` punch, 0.25 s). The last heart plays at least a weight-3 row, trauma >= 0.8, edge >= 0.7, plus its pulse. Listeners (Audio) hear `playerHit` with the weight fields.
  - **Knock-back** (`beginSlide` / `stepSlide`): the local root slides away from the boss over 0.15 s, eased out, clamped so the gap never passes the fight's first-blow gap + 1.5. An anchored root slides nothing and the camera kick takes +0.1 per weight above 1 (clamped to `SHAKE.MAX_DIR`). Client only.
  - **Watchers**: `BossMoves.onMove` impact of a boss that is not ours, within 40 studs -> `bossImpact` (weight row's trauma x 0.25, dust, cubes; no stop, edge, haptic, kick, slide).
  - **Bag**: per-bag state (own and others'): highlight flash (one pooled `Highlight` per bag, white, 0.02 in / 0.06 out), jitter 22 Hz, pendulum swing about the top of the body (impulses add, total clamped to 18 degrees, halves in 0.6 s), extra dust and cubes by grade, camera trauma on a perfect beat 3 = `Weights.bagBeat` (amp applied, capped 0.20). The M3 recoil (tilt, squash, dust) stays. Everything returns to the exact base CFrame and Size.
  - **Chain**: +1 per burst on its first beat with contact (cap 6); no burst for 2.0 s -> -1 every 0.5 s (read lazily, no timer); reset by a miss (`hussOver`), a fight starting, leaving the bag (polled 4x a second). Auto Punch bursts chain with amp capped 1.30. `Weights.forcedChain()` (`HFB_BagChain`) replaces the count while set.
  - **Info on `bagHit` / `bagHitBig`**: `chain, amp, grade, beat, auto, own` (+ `n`, `big`, `trauma`). `grade` = perfect | near | tap.
  - **Other players' bags**: `Punch.Burst` (context bag, not ours) within 60 studs of us: the three beats at `Config.Punch.BEAT` play `bagHit` with `own = false` (3D bag only: no camera, haptic, glove, bar), at most 4 other bags animate at once. Sound for them is AU-1's within 40 studs (`info.at`, `info.body`).
  - **Sold (A6)**: `Base.Result` ok + action `sell` -> `Feel.play("bossSold", { cash })`: light trauma, 16 coins + 6 dust, a small punch, a haptic. Audio hears `bossSold` (AU-1 maps `sell` / `cash_collect` to it).
  - **Reduced motion / Screen shake off**: no camera motion, no knock-back, no knee dip, no cube debris, no bag jitter or swing; the bag flash x 0.35 (`REDUCED_ALPHA_MULT`); hit stop as the M3 setting (off); overlay rules unchanged. Particles never over `MAX_HIT` 24 per emit; the hit w4 emits 12 + 10.
  - Test seams: `Feel.chain()`, `Feel.bagSwing(body)`, `Feel._chainLand()`, `Feel._chainReset()`. `FeelShow` previews `hit`, `lastHeart`, `bossImpact`, `bagHit`, `bagHitBig`, `bossSold`.
- `studio/checks/FeelM6.lua` (new, edit mode), `studio/checks/FeelM6Probe.client.lua` (new, real-play probe). `Sway.lua` not touched (the swing lives in Feel).

## Gate runs (nothing run: no Studio lock, no sync, as briefed; everything below is UNVERIFIED until the gate runs it)
1. Sync, then edit mode: `require(game.ServerStorage.DevSync:Clone()).run("checks/FeelM6.lua")`. Expect **0 failed** (about 60 PASS rows: A1..A6 info and weights, B1..B7 rows, C1..C5 camera back to base for weights 1..4, 10 w4 hits, an owner-moved camera, D reduced and shake-off, E1..E3 knock-back, F1..F13 swing growth / cap / decay / exact return / flash / chain counter, G1..G2 other bags, H1..H6 sold, pools, Highlights <= 2, nothing left).
2. `checks/Feel.lua` (the M3 check) after FE-1: **needs a patch in the wave gate** (not my file): its section 1 compares each event's `fired` channels with the row's keys, and with the weight rows `hit`, `playerHit`, `lastHeart` and `bossImpact` now also fire hit stop / dust / dip / slide by the boss's weight (the check's boss is `z2_t3` = weight 2). Patch: pass `weight = 1` in its `Feel.play(name, {...})` call for `hit` and `playerHit` and `bossImpact`, and skip the extras diff for `lastHeart` (it deliberately plays a weight-3 row). Everything else in that check should be unchanged (pools, onset rate, camera).
3. `ContractM6` C3 / C7 should still pass (Config values unchanged; INFO_M6 unchanged).
4. Repo scans (run): check_guard 186/0, check_skin 0 hits, check_streaming 0, check_labels 0, check_nosteal 0 hits, check_assets 0 missing, check_analytics 0 problems.

## Real-play probe (gate driver installs `studio/checks/FeelM6Probe.client.lua` as `StarterPlayerScripts.HFB_FeelM6Probe`, guard line stripped)
- In a play session: `workspace:SetAttribute("FeelM6Probe", "hit")` -> report `fem6` `{probe:"hit", ok, rows:[{w, peakPos, peakAng, restS, endErr}]}`: for each weight the camera is held Scriptable at a fixed base, one real `Feel.play("hit")`, sampled each rendered frame for 2.2 s. Expect `ok = true`, `endErr` < 1e-4 for all four, `peakPos` rising 1 -> 4, `restS` about 0.5 to 1.2.
- Stand within 30 studs of the own bag, `"bag"` -> `{probe:"bag", ok, rows:[{chain, peak, at06, back}]}` for chains 1, 3, 6 via `HFB_BagChain`: expect peaks 11 / 14.3 / 18 (capped), `at06` about half of the peak (envelope; the cosine adds up to 15 percent), `back = true` after 8 s.
- `"sold"` -> the fired channels of `bossSold`.

## On-screen list for the orchestrator (needs computer use; an agent cannot see it)
Hooks: `HFB_HitWeight` (1..4), `HFB_BagChain` (0..6), `FeelShow` = `hit` | `lastHeart` | `bossImpact` | `bagHit` | `bagHitBig` | `bossSold`.
1. Phone viewport 874x402, stand in front of a boss: set `HFB_HitWeight` 1, 2, 3, 4 and `FeelShow = hit` each time. Look for: w1 a short jolt; w4 a clearly heavy hit (shake, camera dip, red edge frames the screen edges only, the screen greys, dust and cubes at the feet, the avatar steps back about 1.5 studs). Each heavier than the last. Screenshot each.
2. `FeelShow = lastHeart` at weight 1: reads as a weight-3 hit with the heartbeat edge starting.
3. Real fights: a Common (weight 1), a Legendary (3), a Mythic and a Titan (4). Does "bigger / rarer" feel heavier? Watch for the knock-back fighting the fight camera or the ring (it should never leave the start gap + 1.5).
4. Bag: `FeelShow = bagHitBig` with `HFB_BagChain` 1, 3, 6: the bag flashes white for a blink, jitters, swings on the gallows; chain 6 swings about 18 degrees and is visibly bigger than chain 1; it settles and sits exactly where it was. Then a real Huss burst chain on the bag (tap on each ring): the swing grows over six bursts; miss once and it resets; stop 2 s and it decays step by step.
5. Another player's bag within 60 studs (needs a second client): it flashes and swings for you with no camera shake.
6. Sell a boss: coins pop, a small thud, haptic; no sound from Feel (AU-1).
7. Settings: Reduced motion on, repeat 1 and 4: no camera motion, no step back, no swing; the edge is softened.
8. Phone cost: during a w4 hit with 3 other bags swinging, frame rate steady (Highlights 1 per bag, particles <= 24 an emit).

## Questions for the manager's playtest
Is weight 2 (Rare and Epic) enough of a step from weight 1 on a phone? Is the knock-back welcome or in the way when you want to keep punching? Does the bag at chain 6 feel rewarding or too much? Should Auto Punch's bag (capped at 1.30) move less than that?

## Not done / decisions needed
- Pad ring clamp for the knock-back: the clamp is the start gap + 1.5 (contract); the ring itself is not read. If the first blow comes after the player was pushed, the gap is taken then.
- `Fight` freezes WalkSpeed, not the root: the slide therefore applies in a real fight (a CFrame write on an unanchored root). If the server's range check reads the replicated position, a 1.5 stud slide is inside its slack, but this is UNVERIFIED in play.
- `Punch.Burst`'s `grade` is read as `three | two | one`, as Hold's releases; UNVERIFIED against a second client.
