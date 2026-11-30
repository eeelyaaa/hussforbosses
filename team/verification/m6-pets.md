# M6-PET: the pets, traced end to end (scripter-m6pets, 2026-11-30)

The manager, 2026-11-30 (decisions.md, "third message"): "I don't think heart hedgehog works, and zen panda doesn't look to work
either. I didn't check the vault hamster but you should check it."

Spec: the brief lists pets under "Not in version 1"; they came in later as the manager's F9, specified in
`requirements/m3-feedback-design.md` section 5 (table 5.2, rules 5.3) and section 2 (the formulas), numbers in `Config.Pets`.
TEAM CALLs: `M6-PET-1`, `M6-PET-2` in `decisions.md`.

## What the manager's session really has (measured, Studio MCP, 2026-11-30)
- `UserOwnsGamePassAsync(28683760, id)` in edit mode: **true for all 7 pet passes** (and Auto Punch). So the manager owns every pet
  and every benefit is always on in his play (D 5.3: benefits are owned, not followed).
- Play mode, stand-in profile, Roblox's real answers: `Boosts.summary` = hearts 5, zone 1.25, padCap 21600, power 2, income 2,
  walk 30, carryShare 1, damage 1.5; the `Boost_` attributes the client reads match. Pets followed by default: Muscle Mole, Penny
  Pig, Rocket Duck (the first three in `Config.Pets.ORDER`), so Heart Hedgehog, Zen Panda and Vault Hamster never follow unless
  chosen in the Pets screen.
- Race: after emptying the pass cache, the pet_vault answer took **0.39 s**; a stand-in rejoin went live in **0.35 s**. Until the
  answers land, padCap is 7200 and income 1x.

## Per pet

### Heart Hedgehog (`pet_guard`, `pass_pet_guard` 2100320261)
| Link | Result | Evidence |
|---|---|---|
| Intended | +2 hearts in every fight (m3-feedback-design 5.2 row `pet_guard`; 2: "Hearts per fight = 3 + (hearts - 1) + (2 with pet_guard); at most 8") | |
| 1 Ownership | works: the manager owns it for real; Studio grant by `HFB_PassOwned` | MCP read; Pets/d d3 |
| 2 Saved / sent | works (petsShown; Pets.State owned list holds it) | Pets/b, c, d |
| 3 Follower | works when chosen; not shown by default (4th in ORDER) | Pets/d d1 |
| 4 Server effect | **works**: `Fight.begin` reads Boosts hearts = 5 | Pets/a a6 (fight 5 hearts), e2 |
| 5 Seen | **broken**: the fight overlay draws the 5 hearts, but the Upgrades panel said "Hearts in a fight 3 -> 4" for an owner, so the screen contradicted the pet; nothing said the pet was counted | ScreensUp before: no pet rows; code read `Ui/Upgrades.effectAt` |
| Verdict | Server always worked. To the player it read as not working. Fixed by M6-PET-2 (the panel shows 5 -> 6, "Hearts in a fight, with Heart Hedgehog") | |

### Zen Panda (`pet_focus`, `pass_pet_focus` 2099132306)
| Link | Result | Evidence |
|---|---|---|
| Intended | perfect zone 1.25x wider, bag and fights (5.2 row `pet_focus`; 2: "w3 x (1 + 0.03 x (focus-1)) x (1.25 with pet_focus)") | |
| 1-3 | as Heart Hedgehog | |
| 4 Server effect | **works**: `Punch.zoneFor` w3 0.080 -> 0.100 s at the bag (x1.25); the client's Hold bar draws from the same `Boost_zone` | Pets/a a4, e2, e5 |
| 5 Seen | **broken**: the Upgrades panel said "Bigger Perfect zone +0% -> +3%" for an owner; the wider yellow band has nothing to compare to when the pet was always owned | code read |
| Verdict | Server always worked; read as not working. Fixed by M6-PET-2 ("+25% -> +29%", "with Zen Panda") | |

### Vault Hamster (`pet_vault`, `pass_pet_vault` 2098658341)
| Link | Result | Evidence |
|---|---|---|
| Intended | +4 h pad cap, so up to 4 more hours of offline earnings (5.2 row `pet_vault`; 2: "Pad cap seconds = 3600 x (2 + (vault - 1)) + (14400 with pet_vault)") | |
| 1-3 | as above | |
| 4 Server effect | **broken at the join**: `Systems/Offline` worked out "While you were away" in its `Session.onJoin` fn, before Roblox's pass answers arrived, so the summary used the base 2 h cap (and 1x income without Penny Pig). The extra hours stayed on the pads (walk-over), but the summary showed and paid 2 h. Online, `Income.capSeconds` = 21600 worked | Offline/c before: c1 7200 instead of 10800 |
| 5 Seen | the away panel showed the 2 h total; the Upgrades panel said "Pads hold 2 h -> 3 h" | Offline/c before; code read |
| Verdict | Fixed by M6-PET-1 (server) and M6-PET-2 (panel: "6 h -> 7 h", "with Vault Hamster") | |

### The other four
| Pet | Server effect | Seen | Notes |
|---|---|---|---|
| Muscle Mole (`pet_power`) | works (Pets/a a1, a7) | Upgrades "Power gain multiplier" now shows the pet's x2 and names it (M6-PET-2) | |
| Penny Pig (`pet_cash`) | online works (a2); **offline had the same join race** (1x for an owner): fixed by M6-PET-1 | "Boss income multiplier" shows x2 with the pet | Offline/c c3 before 3601 (1x), after 7202 (2x) |
| Rocket Duck (`pet_zoom`) | works (a3: WalkSpeed 30, carry = run) | "Run speed" shows 30 with the pet; Carry Speed stays hidden for owners (server `hidden`) | |
| Brawl Badger (`pet_brawler`) | works (a6: x1.5 per beat) | no Upgrades track uses `damage`; unchanged | |

## The fixes
- **M6-PET-1 (server).** `Systems/Passes.answered(player)` (every pass has its first answer, a failed ask, or a hook value).
  `Systems/Offline` at a join copies the profile and the clock, waits for `Passes.answered` up to `Config.Offline.PASS_WAIT_S` (6 s),
  then computes the summary on that copy, so the join's income-gate settle that runs meanwhile cannot empty the stretch; the sends
  still go at 2, 6, 15 s from the join. `Systems/Boosts` joinResume (the timed-boost income gate) waits for the same answers, so a
  live timed income boost never settles the pads at the base cap before Vault Hamster's answer. Nothing the client sends is read.
- **M6-PET-2 (client, display only).** `Ui/Upgrades`: a track whose Boosts key a pet also gives shows the total the server uses,
  (base + track + pet add) x pet mult, clamped like `Config.Boosts.KEYS`, and its label says "..., with <pet>"
  (`Names.ui.upgrades.withPet`, both skins). Ownership from `Ui/Pets.owned` (Pets.State, else the shop's pass answers); refreshed on
  Pets.State and Shop.State. Rows are measured for the longer label. Seams `Upgrades._setPetOwnedFn`, `Upgrades._texts`.

## Check rows, before -> after (Studio MCP, stand-in store, `HFB_SaveOff` + AgentGuard; the manager's profile never loaded)
"Before" = the new rows run against the old code (checks installed without syncing `src/`), then `src/` synced and run again.

| Check | Before | After | New rows |
|---|---|---|---|
| Offline/c (new) | 4 / 4 FAIL (c1 total 7200 want 10800; c1 no wait; c2 cap field missing; c3 3601 want 7200) | **8 / 0** | c0 the race reproduced with PASS_WAIT_S 0; c1 Vault Hamster answers 1 s after the join: 3 h counted, cap 21600, waited 0.63 s, Collect pays once; c2 no pet: 2 h, nothing granted; c3 Penny Pig 2x offline |
| Pets/e (new) | 13 / 0 (the server already worked) | **13 / 0** | e1 none owned 3 / 1 / 7200, following unowned refused `notOwned`; e2 5 hearts, w3 x1.25, cap 21600; e3 20 follow/unfollow: no stacking or drop, pets add exactly 2; e4 one pet moves only its own key; e5 after Leave + Rejoin, Boost_ attributes; e6 off again |
| Pets/d | not run before (8 rows at M6-G2) | **9 / 0** | d3 Roblox's real answers: the three owned and on though not following |
| ScreensUp | 2301 / 1 (ERROR: no `_setPetOwnedFn`) | **3065 / 0** | PET2 rows at 874 x 402 and 640 x 300, pets owned and not: NOW -> NEXT with the pet (hearts 5 -> 6, focus 25 -> 29, vault 6 -> 7, walk 30 -> 31.88, carry 100, mult / cash 2 -> 2.1), label names the pet only when owned, label inside its row, plus the full panel audit (text fits, touch targets) |

Reruns after the fix (all 0 FAIL): Offline a 20, b 9; Pets a 24, b 28, c 17; Rewards a 36, b 16, c 32, d 18, e 12 (the income gate
and timed boosts, which the Boosts change touches); ContractM6 42; SaveFix 32 (run with no `HFB_SaveOff` set); TextFit 741; UiLook 376;
ScreensPets 434; repo scans 7 of 7 clean (`python tools/gate_scans.py`). Not run: the full gate, Training/Upgrades play checks (server
untouched), a real client probe of the Upgrades panel in play mode.

Place state at the end: TmpChecks removed (Gate cleanup), every `HFB_` attribute cleared, `HFB_StartAtReviewLine = true` set (it was
`false` when this task started, not `true` as the brief said; set to `true` as instructed). Not saved.

## On-screen list for the orchestrator (UNVERIFIED until someone looks)
Never use the manager's profile: in edit mode set `Workspace.HFB_SaveOff = true` and remove `HFB_StartAtReviewLine` before Play;
put `HFB_StartAtReviewLine = true` back and clear `HFB_SaveOff` after. Ownership: the Studio account owns all seven for real, so
the pets are on without anything set. To see them OFF, set `HFB_PassOwned = "pass_pet_guard=off,pass_pet_focus=off,pass_pet_vault=off"`
(add `pass_2x_power=off,pass_2x_cash=off,pass_fast_carry=off,pass_pet_brawler=off` for all off); clear it to have them again.
1. **Upgrades panel, 874 x 402 and 640 x 300**, pets owned: Extra Hearts shows **5 -> 6** and "Hearts in a fight, with Heart
   Hedgehog"; Steady Hands **+25% -> +29%** "..., with Zen Panda"; Pad Vault **6 h -> 7 h** "..., with Vault Hamster"; Run Speed 30,
   Strength Multiplier and Cash Boost x2 with their pets. No label runs past its row. Then with the PassOwned line above: 3 -> 4,
   +0% -> +3%, 2 h -> 3 h and no pet names (the panel updates when the hook flips, or reopen it).
2. **A fight** (any zone 1 roamer), pets owned: the fight plate shows **5 hearts**; with `pass_pet_guard=off` a new fight shows 3.
3. **The bag's hold bar**: the yellow Perfect band is 25% wider with Zen Panda than with `pass_pet_focus=off` (compare two screenshots
   at the same Power and Punch Speed).
4. **Pets screen**: choose Heart Hedgehog, Zen Panda, Vault Hamster to follow; they appear beside the avatar; the cards read
   "+2 HEARTS", "PERFECT +25%", "PADS +4 HOURS".
5. **While you were away** (needs a real leave: play, place a boss, stop, wait, play again on the stand-in store, or the
   `HFB_LeaveAt` hook with 10800): with Vault Hamster the total is 3 h of income, not 2 h.

## Open
- The point-of-need offers in D 5.5 (`Config.Pets.OFFER`: Heart Hedgehog on the fight-lost toast, Vault Hamster on a capped away
  panel) were never built; not added here (no new feature without the orchestrator).
- Nothing on the fight plate says which hearts come from the pet; the panel now says it. A marked bonus heart is a design call.
- The manager owns every pet, so he cannot feel "with vs without" in normal play; the PassOwned line above is how to compare.
