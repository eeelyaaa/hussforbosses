# M7.5 Friction walk (pass 2): a player new to Zone 7, on a phone and on a gamepad

Game-designer (opus), 2026-12-02. Task M75-ECON (`m7.5-plan.md`). The script the W3 friction pass runs, as the first-time walk-through
in `vault/playbooks/quality-bar.md` (pass 2), for what M7.5 adds. Owners of the pass: gui-designer (screens) and game-designer (flow).
The lines it expects are `m7.5-economy.md` section 7; the numbers are sections 2 to 6.

**How to run it.** Play mode in Studio with `ZONE7`, `RED_PANDA` and `BAG7` on (Studio default). One player, a save that has done the
tutorial. Do the walk twice: **phone** (device emulator, the smallest phone in the kit's list, landscape; touch only) and **gamepad**
(Studio's Controller Emulator, say so in the report; no mouse, no keyboard). Play it as someone who has never seen zone 7: read only what
the screen shows. The subagent part (hooks, state) needs `studio`; what a person sees is the main session's (`computer`), so items marked
**[look]** are `UNVERIFIED` until the main session has looked.

**What to record per step:** pass / finding; taps (phone) or presses (gamepad) and seconds; what told the player what to do (visual cue,
sound, words); every hesitation (each one is a finding); a capture for each [look].

## 0. Setup (hooks; clear them all after)
| # | Do | Hook |
|---|---|---|
| S1 | Rebirths 1, Power 15,000,000, zones beaten 1-6, cash $50M, Run Speed 13, Carry Speed 6 (the usual state at the first zone 7 visit, `m7.5-economy.md` 2.2 and 4) | `HFB_SetRebirths`, `HFB_SetPower`, `HFB_SetZonesBeaten`, `HFB_SetCash`; the two tracks by the panel or the existing track hooks |
| S2 | Reset the zone 7 first-time flags so the card and READY show | `HFB_ZoneReadyReset`, `HFB_ZoneCardShow` (only to re-show; the first pass must be the real one) |
| S3 | Second state for part B: Rebirths 2, Power 30,000,000, Strength 30 | `HFB_SetRebirths`, `HFB_SetPower`, `HFB_SetStrength` |
| S4 | Red panda for part C: week 2 of the day-7 track | `HFB_Day7Week`, `HFB_DailyDay`, or `HFB_SetSpecial` (`sp_scrap`) |
| S5 | Flags off for part D | `HFB_Flag` (`ZONE7`, `RED_PANDA`, `BAG7` off) |

## 1. The walk: phone (touch) and gamepad, step by step

### A. Getting to zone 7 (state S1)
| # | Step | Phone: pass when | Gamepad: pass when |
|---|---|---|---|
| A1 | Look at the HUD at the bag | The goal chip reads **ZONE 7: 25M** (not "REBIRTH: 20M"; `m7.5-economy.md` 2.3) and is readable, not under the thumbstick or the Huss button **[look]** | The same chip; the L1 HUD walk reaches every slot, the chip is not a dead stop |
| A2 | Punch to 20M | The REBIRTH tile shows it is ready (its "!" or glow) while the chip still says ZONE 7: a player can see both choices **[look]** | D-pad right opens Rebirth; the screen shows the zone 7 line **"Zone 7 not beaten yet"** (or the longer form); B closes it |
| A3 | Punch to 25M | **ZONE 7 READY!** shows once, after any fight / carry / prompt; the arrow points at gate 7 for 60 s **[look]** | Same; nothing needs a press to clear; no menu steals the selection |
| A4 | Walk to gate 7 (about 1,436 studs; 24 s at 60 studs a second, 40 s at 36) | Nothing on the way says "wrong way"; the gate reads as open from zone 6 (lit opening, the bone arch beyond) **[look]**. Record the seconds | Left stick only; the camera on the right stick; record the seconds |
| A5 | Cross gate 7 | Top strip **NEW ZONE! / ZONE 7 / Dino Studs**; odds panel bottom right for 6 s: **Bosses from 25M Power**, **You: 25M**, **Watch out: Big Stomp**, **Visitors from other zones: 31%**, tiers with two creatures on one row ("Nip Raptor or Munch Fern 26%"). Panel inside the safe area, clear of the Huss button, text at the kit's minimum size **[look]** | The panel takes no selection and needs no press; it fades on its own; prompts show gamepad glyphs |
| A6 | The Big Stomp throat, empty-handed | The shadow grows before each foot (0.9 s warning); a gap of 24 studs is always open; walking through without being told is possible **[look]**. Count tries to get through | Same with the stick |
| A7 | The room | All ten creatures can be told apart at phone size by shape; difficulty rings in the right colour (25M Common at 25M Power = fair) **[look]**. Hook `HFB_ForceRoam` for any creature not seen in 3 minutes | Same |

### B. The first fight and the carry home (state S1, then S3)
| # | Step | Phone: pass when | Gamepad: pass when |
|---|---|---|---|
| B1 | Walk into a zone 7 Common's ring | The Huss button reads **FIGHT**; one tap starts it | RT starts it; the prompt glyph is RT |
| B2 | Fight and win (Nip Raptor; then once more against the `b` creature, Munch Fern) | The fight reads as the other zones' (same bar, counter cue, clock); the personality move does not hide the counter cue **[look]** | Same with RT; B runs |
| B3 | Pick up the boss | Three small raptors appear and run beside you, speed lines start (no text needed). Carry speed **75** studs a second here (S1), **45** at base speed **[look]**; record what told the player "you are fast now" | Same; nothing to press |
| B4 | Carry through Big Stomp | Shadow first, then the foot; the stomp is fair at 75 studs a second (no hit while a gap is open) | Same |
| B5 | Take a hit on purpose (any hazard) | The boss drops, **PACK LOST** over the boss (world label that shrinks with distance), the raptors scatter with a yelp, the grab works (walk into it, or GRAB) within 8 s, and the rest of the carry is at normal carry speed (60 here) **[look]** | GRAB on its usual button; glyph correct |
| B6 | Carry home (about 1,475 studs: 20 s with the pack, 25 s without at S1; 33 s / 55 s at base speed). Record seconds and hits | Nothing on the HUD blocks the lane ahead on a phone **[look]** | Same |
| B7 | Place it on the plot | PLACE as on any boss; the Boss panel says **Zone 7**, its income ($200K a second x2 rebirth x Cash Boost at level 1) and the first upgrade **$6,000,000** | A opens the panel; D-pad to UPGRADE; B closes |
| B8 | Rebirth screen after beating zone 7 | **"Zone 7 beaten: your specials can reach level 20"** | D-pad right; the line is in the selection's reach if it scrolls |
| B9 | State S3: Strength 31 | The bag is the **Fossil Bag**, reads above the Star Bag at a glance **[look]** | - |
| B10 | A carry stack (rebirth 2: 3 bosses) in zone 7 | The pack runs with the whole pile; one hit ends it for the whole pile and drops the pile | Same |

### C. Rascal Ringtail (state S4)
| # | Step | Phone: pass when | Gamepad: pass when |
|---|---|---|---|
| C1 | Week 1: open Rewards | The NEXT WEEK card shows a black silhouette and **???** (not COMING SOON while `RED_PANDA` is on) **[look]** | L1 to the Rewards slot, A; the card is reachable; B closes |
| C2 | Week 2, day 7: claim | **Rascal Ringtail is at your crate**; take it from the crate and place it | CLAIM with A; crate take-out with the interact button |
| C3 | Its Boss panel | **Earns like a Zone 7 Rare** and the long line with "Every 45 seconds it runs to your fullest cash pad" | A opens; B closes |
| C4 | Stand at the bag for 3 minutes | It dashes to the fullest pad about 4 times (every 45 s), slaps it, the cash number rises at the HUD; Big Scary every 14 s or so; nothing pops a window **[look]** | Same |
| C5 | Own Auto Collect too (`HFB_PassOwned`) | Nothing breaks: pads stay near empty, the panda still runs, cash is never counted twice (HUD cash = sum of collects) | - |
| C6 | Leave and rejoin | It collected nothing while away; the "While you were away" panel pays as before | Collect with A |

### D. Flags off (state S5)
| # | Step | Pass when |
|---|---|---|
| D1 | `ZONE7` off | The lane ends at the cracked M6 wall; no gate 7, no zone 7 creature anywhere, the chip reads REBIRTH: 20M at S1, no "Zone 7" line on the Rebirth screen, the strip slot shows "???" **[look]** |
| D2 | `RED_PANDA` off | The NEXT WEEK card is Champ Roo's rule (COMING SOON); no panda anywhere |
| D3 | `BAG7` off | Strength 31 shows the Star Bag |

## 2. Gamepad across the walk (Controller Emulator)
- Every step above done with no mouse and no touch: stick to move, RT to punch and fight, A to choose and interact, B to close and run,
  D-pad right Rebirth, D-pad up Shop, L1 the HUD slots. **M7.5 adds no new action**: `docs/controls.md` is re-read and the gui-designer's
  M75-UI says so in the table; any cell found missing here is a gap row in that table.
- Prompts show the gamepad glyph wherever a prompt appears (FIGHT, GRAB, PLACE, CLAIM).
- No new screen or panel takes the selection without a way out by B; the odds panel and PACK LOST take none.
- Text readable from a sofa: the strip, the odds panel and PACK LOST at the TV size in the emulator list **[look]**.
- Real-console checks (performance in zone 7 with the pack and the stomp, Roblox's console review) are `UNVERIFIED` and go on the
  two-device checklist.

## 3. Report format (per device)
Steps passed / total; taps or presses and seconds for A1 -> A5 (bag to "NEW ZONE!") and B1 -> B7 (first zone 7 fight to placed); the
captures for every [look]; every hesitation as a numbered finding with its owner (gui-designer: words, size, place; game-designer: flow
and numbers; animator-vfx: a cue that did not read; builder: the world).

## 4. Questions for the manager's playtest (agents cannot judge these)
1. From "ZONE 7 READY!" to the first zone 7 boss on your plot: did it feel like a new place, or like zone 6 with bigger numbers?
2. Big Stomp: did you see the shadow in time every time? Did a hit ever feel unfair?
3. The Stampede: did the speed feel like a reward or like losing control? When the pack scattered, did you know why?
4. The walk out to zone 7 and back: too long, about right, or did you stop noticing it?
5. Rascal Ringtail: did you notice it collecting while you trained? Would you still buy Auto Collect if you had it?
6. Zone 7 vs rebirth at 20M: did you rebirth, or push on to see zone 7 first? Did the screen tell you enough to choose?
