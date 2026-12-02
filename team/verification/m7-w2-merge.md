# M7 W2 merge (scripter-w2merge, opus, 2026-12-02)

The W2 cross-owner lines, the security review's fixes (`audits/m7-security.md` H1, M1, M2, L1; added by the orchestrator mid-task),
E2E/m4a E11, the never-run audio checks, and the wave-end smoke on the combined build. TEAM CALLs M7-W2M-1..8 in `decisions.md`.
Game repo only (plus one ro-team inbox note). Not saved, not published, nothing committed. Not touched: `Config/Feel.lua`,
`Controllers/Feel.lua` (the animator's).

## 1. Lines applied
| Line (from) | Change | File(s) |
|---|---|---|
| Punch for a carrier in a fight (m7-carry-stack) | `stateWhy`: `if not p or (p.carry ~= nil and not (p.carry.state == "carrying" and Fight.get(player) ~= nil))` | `Systems/Punch.lua` |
| FIGHT while the stack has room (m7-carry-stack) | `inStartRing` uses `carryFull()` (`Controllers/Carry.full()`); the old `carrying()` helper removed (no other caller) | `Controllers/Fight.lua` |
| Carry strings (m7-carry-stack) | `ui.reasons.carryingFull`, `ui.carry.stackFirst` "2 ON YOUR HEAD!", `ui.carry.stackCount` "x{n}" (both skins; the top label already read stackCount) | `Skins/*/Names.lua` |
| Rebirth carry keys | kept gui A's `ui.rebirth.carryLine` / `carryInline` (built and wired in `Ui/Rebirth`); scripter E's `carry2` / `carry3` not added (TEAM CALL M7-W2M-1) | none |
| CarryLimit toast, one-time pop | `Toasts.reason("carrying")` says `carryingFull` while `CarryLimit` >= 2; a Fight.State `refused carrying` toasts only while the attribute exists (flag off: as released); `Carry.State.stackFirst` pops "2 ON YOUR HEAD!" once | `Ui/Toasts.lua` |
| Shop.Buy offer (gui B) | `Shop.buy(key, offer?)` sends `{ key, quoteKey, offer }` (offer dropped unless a 1..32 char string) | `Controllers/Shop.lua` |
| Bonus chips (gui B, spec 7.3) | Muscle Mole "x2" on the bag burst's Power pop; Penny Pig "x2" on the pad collect pop (tap and auto-collect); Rocket Duck "FULL SPEED" for 1 s at a pickup; gold `SelectionBox` (0.08 studs, studs-sized) on spots 16/17 of the owner's own plot with the Extra Spots pass. All through `BonusChips` (flag + owned) | `Ui/Counters.lua`, `Main.client.lua`, `Controllers/Base.lua`, `Controllers/AutoCollectFeedback.lua`, `Controllers/Carry.lua` |
| Brawl Badger "x1.5" | NOT applied: the damage number lives in `Controllers/Feel.lua` (animator). Line in section 6 | (Feel) |
| NEXT WEEK card vs payload (scripter D) | Mismatch found: the server sent `nextOwned = nil` with no next special, the card draws only on `nextOwned ~= nil`, so COMING SOON never showed. Server now sends `false` there (TEAM CALL M7-W2M-2; Rotation R1b rebased). Card 7 `give`: "+1 STAR" for star, "BACK!" for back (replaces the name, shorter than "Champ Roo"); `full` stays the Epic card. Names `giveStar` / `giveBack` both skins | `Systems/Rewards.lua`, `Ui/Rewards.lua`, `Skins/*/Names.lua`, `studio/checks/Rotation.lua` |
| DailyClaimed `give` | field 2 `give` (new / star / back / full, rotation day 7 only; absent otherwise) | `Config/Analytics.lua`, `Systems/Rewards.lua`, `studio/checks/Analytics.lua` a15 |

## 2. Security fixes (`audits/m7-security.md`)
| Finding | Fix | File(s) |
|---|---|---|
| **H1** carrier in a fight skips the movement check; Base does not refuse in a fight | `Carry.step` held branch: the spot the server put the carrier on (taken at the first held step; re-taken when the hold changes, fight -> knockdown) is kept; further than `Config.CarryStack.HOLD_RADIUS` (6 studs, flat) is pulled back (`heldMoved` log, `pulledBack` stat); when the hold ends the movement samples start from the held spot. `Base.tryPlace / trySwap / trySell / tryPickUp / tryTakeCrate` answer `'fight'` while `Fight.get` or `Fight.isFrozen` (as `tryDrop`) | `Systems/Carry.lua`, `Systems/Base.lua`, `Config/CarryStack.lua` |
| **M1** giant boost shown though refused | the reveal's `boost` is true only when `Boosts.addTimed` granted it; a refusal logs `winRefused why=boost` | `Systems/Giant.lua` |
| **M2** crate take leaves the top boss with no spot | `tryTakeCrate` does not count a held spot boss's own spot as free for the new boss | `Systems/Base.lua` |
| **L1** `_failNextWrite` ungated | acts only under `RunService:IsStudio()`; listed in `test-hooks.md` as a seam | `Systems/Giant.lua`, `team/test-hooks.md` |

Check rows (new phase **CarryStack/e**, `studio/checks/CarryStack.lua`): e1 a carrier in a fight moved 200 studs to the plot is pulled back
within 6 studs; e2 still carrying and fighting; e3-e7 Place / Sell / Swap / PickUp / TakeCrate answer `fight`; e8 knockdown after a loss:
Place `fight` and pulled back to the knock spot; e9 after the hold a raw 200-stud jump is a teleport, pulled back; e10 M2: all spots full,
spot 1's boss on the head, a crate take answers `full`. **12 / 0.** M1 is read from code, not run (no seam makes `Boosts.addTimed` refuse);
GiantA a-d pass with it. The fight-win case of M2 (a fight win on top of a held spot boss with no free spot) is not changed: that top can
still be sold or the stack dropped; noted in section 7.

## 3. E2E/m4a E11 (the Titan banner)
**Cause: the check, not the game.** With CALENDAR on (Studio default since W1), `Ui/EventBanner.chipOwns()` hands the slot to
`Ui/EventChip`, which shows the running Titan with its timer; the small banner is the CALENDAR-off path, so the probe's `bv` stayed false.
The probe (`studio/checks/EventBannerProbe.client.lua`) now also reports the chip (`co` owns, `cv` visible, `ck` kind, `cr` running, `ct`
timer; `ct` left out of the change key); E11 passes on the banner (CALENDAR off) or the chip showing the Titan running (CALENDAR on), and
says which. Same cause found in **ScreensFight F3** "the small event banner showed" (490/4 at 4 sizes): that row now forces
`EventChip._calendarOn = false` for its banner block and restores it. E2E/m4a **14 / 0**, ScreensFight **506 / 0**.

## 4. Audio (never run before)
| Check | First run | Cause | After |
|---|---|---|---|
| AudioM7 | 50/1 "silent requests make no Sound and no emitter folder" | order: run right after other edit checks that left `HFB_Audio` for a moment; alone it passes | **51/0** (twice) |
| AudioM4 | 60/2 | (1) the same order row; (2) "every Feel.EVENTS row has a sound decision": W1/W2 Feel rows (giant x7, meter x4, underdog, zoneReady, stackHop/HopTall/Topple) were not in the check's table. Giant rows are proven by AudioM7 (skipped here); the rest are silent in `Audio.onFeel` by decision (TEAM CALL M7-W2M-6) | **62/0** |
| AudioM5 | 46/1 "M5 preload covers 27 voices" (28) | with GIANT on, the M7 giant keys join `Audio.preload`; the row now counts with `Audio._flags = { GIANT = false }` | **47/0** |
| AudioM6 | 59/0 | | **59/0** |
Ear checks stay the manager's (m7-audio.md); 17 renders still to upload (fall-backs play).

## 5. Smoke (Studio MCP, lock `scripter-w2merge`, 2026-12-02 ~18:40-20:40 local; one DevSync (253 files); stand-in profile, `HFB_SaveOff` + `HFB_AgentGuard` set in edit mode and read back before Play)
| Check | Mode | Result |
|---|---|---|
| ContractM7 / Features / CheckSkin | edit | 28/0 / 13/0 / 14/0 |
| Calendar / Meter / GiantFeel | edit | 49/0 / 34/0 / 31/0 |
| ScreensM7Chip / ScreensM7Goals / ScreensM7Pets | edit | 518/0 / 772/0 / 381/0 |
| ScreensFight / ScreensUp / ScreensRewards | edit | 506/0 (after the F3 fix; 490/4 before) / 3177/0 / 250/0 |
| HudViews / HudDesktopCenter / TextFit / RunButtonDesktop | edit | 287/0 / 192/0 / 1121/0 / 112/0 |
| AudioM7 / M4 / M5 / M6 | edit | 51/0 / 62/0 / 47/0 / 59/0 (section 4) |
| Accept7 (edit) | edit | 29/0 with `HFB_SaveOff` cleared for the run (25/4 "loads temp" with SaveOff set: its in-memory store needs the save path; harness, not code) |
| Accept7 play | play | 11/0 |
| FlagsOffM7 (26 Live-off flags forced off from server start) | play | **10/0** |
| CarryStack a / b / c / d / **e (new)** | play | 24/0 / 13/0 / 19/0 / 14/0 / **12/0** |
| CarryStackVis (server half inline; probe installed and removed) | play | 13/0 client rows, incl. the label "x3" now that `stackCount` exists |
| RelCarry a, b, c, d1, d2, v1-v4, s1-s6 | play | 16, 10, 16, 16, 12, 12, 14, 9, 10, 4, 6, 6, 4, 6, 5: all 0 FAIL. c and v1 failed only when batched after a (c: `z1_anchor` not live; v1: DROP rows), both pass fresh |
| CarryVisible | play | 55 PASS, server 0 / client 0 fails |
| ZoneGoals / Underdog / PetPrompts a / b | play | 25/0 / 19/0 / 27/0 / 12/0 |
| Shop.Buy offer round trip (new, inline) | play | the real `Controllers/Shop.buy("product_spin_1", "fightLost")` -> server `Shop.onOfferBuy` got `product_spin_1 / fightLost`, prompt stubbed (ids 0 set to 1 for the run). Every pass is owned by the test account, so a product carried it |
| Rotation / FlagWorld | play | 22/0 (R1b rebased) / 14/0 |
| GiantA a / b / c / d (each fresh) | play | 21/0 / 15/0 / 10/0 / 11/0 |
| CoreLoop a / b | play | 20/0 / 36/0 |
| Saving a / b / c / d / e | play | 60/0 / 20/0 / 24/0 / 47/0 / 14/0 |
| Rewards a-e / f (fresh) | play | 36/0, 16/0, 32/0, 18/0, 12/0 / 28/0 |
| Tutorial a; b, c, d; e; f; g; h; i; j | play | 18/0; 12/0, 9/0, 20/0; 9/0; 6/0; 5/0; 5/0; 6/0; 10/0 |
| E2E all / m4a / m4b | play | 20/0 / **14/0** (E11 fixed) / 9/0 |
| Robux a, b / c (fresh) | play | 53/0, 10/0 / 18/0 |
| Offline a / b (fresh) / c (fresh) | play | 20/0 / 9/0 / 8/0 |
| Pets a, b, c / d / e | play | 24/0, 28/0, 17/0 / 9/0 / 13/0 |
| Analytics/a | play | 31/0 (30/1 before the a15 rebase for DailyClaimed `give`) |
| Extra (files I changed): Base a, b; Hazards a, b, c; Rebirth a, b, c | play | 39/0, 15/0; 28/0, 26/0, 9/0; 19/0, 7/0, 8/0 |
| `check_guard` / `check_skin` / `check_features` / `check_analytics` / `check_labels` | repo | 337 scripts 0 without / 0 hits / 29 flags 0 problems / 22 custom 0 problems / 0 problems |
| `gate_scans.py` | repo | **6 of 7**: `check_streaming` "1 unmarked one-shot lookup", `Controllers/Feel.lua:2043` `workspace:FindFirstChild("HFB_ClientFx")` (the animator's file, being edited now; line in section 6) |

Harness: `studio/checks/CheckLib.lua` prints FAIL lines only while the server global `_G.HFB_CheckQuiet` is true (a batch runner's
choice; unset = as before). Left: Studio in edit mode (`stop`), Workspace attributes `HussForBosses` only, Gate cleanup run (no
TmpChecks, no probes in StarterPlayerScripts, no `Workspace.FlagWorld`), StarterGui empty, lock released. Not saved.

## 6. Lines for other owners
- **animator (`Controllers/Feel.lua`)**: (1) Brawl Badger "x1.5" on the first damage number of a fight: in the `netOn("Fight", "Beat", ...)`
  handler keep `local lastBeatBoss = nil` (cleared on Fight.State win / loss / run) and pass `first = boss ~= lastBeatBoss` to
  `damageNumber`; in `Feel.damageNumber` after `slot.label.Text = "-" .. short(amount)` add
  ```lua
  if first then
  	local okB, BC = pcall(require, script.Parent.Parent.Ui.BonusChips)
  	if okB and type(BC) == "table" and BC.active("pet_brawler") then
  		local w = BC.word("badger")
  		if w ~= "" then slot.label.Text ..= " " .. w end -- M7 PET_PROMPTS: owners only, flag on (studs-sized: the pop's own label)
  	end
  end
  ```
  (2) `check_streaming`: `Controllers/Feel.lua:2043` `workspace:FindFirstChild("HFB_ClientFx")` needs `-- stream-ok: <why>` or a wait.
  (3) Rocket Duck "speed lines" at pickup (spec 7.3): the chip is in (`Controllers/Carry.duckChip`); the lines are Feel's (`carryPickup`
  row with `BonusChips.active("pet_zoom")`).
- **scripter (part two / next wave)**: M2's fight-win twin: a fight win while holding a spot boss with no free spot leaves the new top
  sellable only. Option: `Fight.canStartRoamer` refuses 'full' then, or `tryPlace` places the spot boss from any stack position.

## 7. Not verified / open
- M1 not exercised at runtime (no seam to make `Boosts.addTimed` refuse); read from code.
- The Shop.Buy offer with PET_PROMPTS off: the second client send hit the client's own pending-prompt `busy` (the stubbed prompt never
  resolves), so the off path is covered by FlagsOffM7 / PetPrompts, not by this round trip.
- `Ui/Rewards` "+1 STAR" / "BACK!" card words: no check drives a star/back card at 640x300 (TextFit and ScreensRewards pass with the
  default card); on-screen item 6.
- Real purchases, two real accounts seeing piles: published two-device checklist.

## 8. On-screen checks owed (main session, computer use; UNVERIFIED)
1. Rebirth 1 (`HFB_SetRebirths 1`), carry a boss, walk to a zone 1 boss, phone 874x402 and desktop: the Huss button reads FIGHT; HUSS the
   fight to a win with real taps: the boss hops on top, "2 ON YOUR HEAD!" toast once, top label "LEVEL n x2".
2. At the limit (2 carried at rebirth 1): FIGHT does not show; a Base refusal with 'carrying' toasts "Hands full! Place a boss first."
3. Pet owners (any owned pass in the test account): bag HUSS shows a gold "x2" chip riding the Power pop (big the first time, small after);
   a pad collect's "+$" pop carries "x2"; picking up a boss shows "FULL SPEED" under the centre for 1 s; spots 16/17 of the own plot
   carry a thin gold edge (not on another player's plot). All gone with `HFB_Flag_PET_PROMPTS = "off"` before Play.
4. Rewards, `HFB_DailyDay` 7 with DAY7_ROTATION on and Champ Roo alone: the NEXT WEEK card reads "NEXT WEEK  COMING SOON" (it never showed
   before this merge).
5. A Titan up (`HFB_EventStart "titan,zone=1"`): the event chip shows the Titan and its timer (CALENDAR on); with `HFB_Flag_CALENDAR = "off"`
   the small banner does.
6. Day 7 with Roo owned (star) and with Roo sold (back) at 640x300: the card reads "+1 STAR" / "BACK!" and fits.
