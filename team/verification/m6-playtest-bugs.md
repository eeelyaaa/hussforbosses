# M6-BUG: the manager's M5 playtest bugs N1, N3, N5, N6, N8, N12 (scripter-m6bugs, opus, 2026-11-29)

Spec: the manager's words, `decisions.md` "The manager's feedback after the M5 playtest (2026-11-29)"; screenshots
`verification/m6-manager-playtest/` (converted with PIL and looked at: `tutorial-line.webp` shows a 1 px light line across the
whole screen at y 398 of 644, exactly on the bottom edge of the T1 hole's rim; sampled pixels: (40,105,28) dimmed grass above and
below, (106,199,74) undimmed grass on the line, from x 0 to x 1370).
Every item was reproduced in a REAL play session first (the client probe `studio/checks/TutorialLive.client.lua`, new modes
`bagpad`, `invite` and the `walk` + `TutorialLivePost` continuation; the server half by `run_script_in_play_mode`). Stand-in
profile only: `HFB_SaveOff` + `HFB_TutorialReset` + `HFB_AgentGuard` (armed by DevSync) on every run; every session started
`temp`; the manager's profile was never loaded.

## Results at a glance
| Item | Reproduced (before) | Cause | After |
|---|---|---|---|
| N1 line across the screen | bagpad walk: 294 seams on 43 of 384 frames, dim cell edges up to 0.494 px off a whole pixel | dim cells placed by UDim **Offset (a whole number of design px)**, rounded once in Position and again in Size, then x UIScale: neighbouring rows ended / started a design px apart | 0 seams, 0.000 px, on 555 + 2,143 frames (T1-T13, desktop and the 874x402 / 640x300 overrides) |
| N3 no Huss spotlight on the way back | 5 of 5 returns to the pad FAIL (line and hole stayed on "WALK TO YOUR PUNCHING BAG") | the controller kept "the sub last drawn" ON the State table (`s._lastSub`); every State is a new table, so a State with no sub (back on the pad) compared nil with "" and was never redrawn | 5 of 5 PASS, hole on the Huss button 0.0 px within 0.2-0.3 s |
| N8 "cut off" + "didn't let me go farther" | walk + 2 min post: toast fits at every size; nothing open, nothing eating input, avatar moves; **the guide arrow GONE** for the whole 2 minutes (owner nil) | after the tutorial nothing aims the arrow (the legacy funnel is off, only the tutorial and events aim it), and the only direction was a 2.6 s two-line toast | the goal guide: arrow on the bag until the Power is the Chomp Frog's, then on the Chomp Frog, until that fight starts; the toast stays 7 s; toasts re-place when a banner arrives |
| N6 invite cash | proven with numbers (below); the card never said what the friend gets or that a credit was waiting | the reward path works; the card did not explain it | card says both sides and "Rewards on the way: n"; State carries friendCash / pending |
| N12 sell a boss | existed only as PICK UP then the SELL tile while carrying inside the plot | two hidden steps; no SELL on the placed boss's panel | SELL $X on the panel; the designer's confirm rule (two taps / hold-to-sell for precious); server `trySellPlaced` |
| N5 level over placed bosses | did not exist | | LV n + name, WorldLabel in studs, within `Config.Perf.PLACED.LABEL_DIST` (70) |

## N1: the line across the screen
- Repro (committed code, `bagpad` mode, desktop 1367x633, UIScale 0.6-ish): a RenderStepped sampler reads every visible `Dim` cell's
  AbsolutePosition / AbsoluteSize each frame: worst edge 0.494 px off a whole pixel; 294 "separate rounding" seams (top = round(y),
  bottom = round(y) + round(h) differs from the next cell's top) on 43 of 384 frames, worst at T3 (205 seams, the hole moving between
  the button and the bar) and T1 (the world-projected bag hole, moving with the camera).
- First fix tried, measured, failed: snapping edges to 1/scale design px. Still 0.500 px off: a UDim `Offset` is an integer, so the
  snapped value was rounded to a whole design px again (the Kit's own comment says it: "UDim Offset is a whole number").
- Fix (`Ui/Tutorial.lua`): `placeCell` puts every dim cell and vignette band on WHOLE SCREEN PIXELS by Scale (a float) of the root's
  own size: px = round(designX x scale), Position = px / root.AbsoluteSize. Touching cells share the same pixel edge exactly.
- After: `bagpad` 0 seams / 0.000 px on 168 frames; `walk` 0 / 0.000 on 555 frames (T1, T2, T3, T6, T11, T12, T13, all three sizes);
  the last walk 0 / 0.000 on 2,143 frames. ScreensTutorial 6061/0 (it reads cells by absolute rect).
- New rows: `B/W N1 every dim cell edge is on a whole screen pixel` and `N1 no seam between touching dim cells on any frame`
  (TutorialLive, every mode that draws the dim).
- Why M5 missed it: every overlay row compared the HOLE with its target (within 4 px) and the dim's opacity steps; none read the
  cells against each other at the pixel the renderer draws. A 1 px gap is invisible to a 4 px tolerance.

## N3: back on the pad, no Huss spotlight
- Repro (`bagpad`, committed code): T1 onto the pad (T2 drawn on the Huss button, 0.0 px), then three times off (server sub
  `walkToBag`, plate "WALK TO YOUR PUNCHING BAG": PASS) and back on: the server sent the State with sub nil within 1.2 s every time,
  but the plate kept the walk line and the hole stayed on the bag (600.6 px off the button) for the full 3 s: FAIL x3 at T2, x2 at T3.
- Cause (`Controllers/Tutorial.lua` refresh): `if changed or ... or line ~= (s._lastSub or "")` with `s._lastSub = line` written on
  the State table `s`. Each `Tutorial.State` is a fresh table: going OFF the pad the new table has sub "walkToBag" vs "" (redrawn);
  going back ON it has sub nil vs (nil or "") = "" (equal: never redrawn).
- Fix: the drawn sub lives in the module (`drawnSub`), reset when the tutorial hides.
- After: 5 of 5 returns PASS (0.2-0.3 s, 0.0 px, the step's own line again), `bagpad` 21/0.
- New rows: `B T2/T3 cycle k back on the pad: the Huss button is spotlit again within 3 s` and `... the plate says the step's line`.
- Why M5 missed it: the W5-FIX-A rows walked OFF the pad once (the walk-to-bag line showed) and never back on; and they drove
  `Tutorial.preview` / single States, not a stream of fresh State tables.

## N8: after the tutorial
- Repro (`walk` + `TutorialLivePost`, committed code + N1/N3 fixes): the full T1-T14 walk 297 rows PASS, then two minutes as a player:
  - the toast "Next: get 25 Power, then beat a Chomp Frog!" FITS: desktop TextFits true (232x16 in 282x46, plate (531,68)-(836,114)),
    874x402 (199x28 in 240x40), 640x300 (156x28 in 176x37), and with the longest creature name "Glacier Mammoth" and "999.9K" at 640x300
    (152x42 in 176x51) and desktop. Its two lines are "Next: get 25 Power, then beat a" / "Chomp Frog!": the manager's words are
    exactly the first line.
  - open: none; held: none; full-screen input sinks: none; WalkSpeed 30, not anchored; the avatar moves (MoveTo 25 studs: 23.9).
  - **the arrow: owner nil, not shown, for all 123 s** (sampled every 10 s). Nothing told the player where to go.
- Causes: (1) no guide after the tutorial: `Config.Funnel.ARROW.LEGACY = false` retired the flag-driven funnel and only the tutorial and
  events aim the arrow; (2) the only direction was a 2.6 s toast (Toasts' LIFE) whose second line holds the goal's name.
  The "cut off" itself did not reproduce: the toast fits at every size measured. Candidates not reproduced: the toast read while it
  fades (2.6 s for two lines), or a top-centre banner arriving after the toast was placed (Toasts.place ran only at show).
- Fix: `Controllers/Tutorial.lua` the goal guide (owner "goal", `Config.Funnel.ARROW.RANK.goal = 10`, under events 50 and the tutorial
  100): from the next-goal toast until a fight with `Config.Funnel.ARROW.FIRST_BOSS` (z1_t1) starts, the arrow stands over the own bag
  pad while Power < that boss's, then over the nearest unbeaten Chomp Frog roamer. The toast stays `Config.Tutorial.GOAL_TOAST_S` (7 s);
  `Ui/Toasts` takes a life argument and re-places the toasts when the event banner slot gains or loses a banner.
- After: the arrow shows at once after CLAIM (owner goal, name boss, Power 40 >= 25) and stays over the Chomp Frog's roam point.
  Final walk (301/0): following the arrow (the long stretch teleported, the last 40 studs walked) reached the Chomp Frog at +26 s,
  a fight with z1_t1 started (from `Fight.State`), the goal guide cleared, the player won and carried it home. Power was 40-48 after
  the tutorial in every walk, so the "bag" branch of the guide (Power under 25) was not exercised live: its row passes vacuously.
  Seen on the way, not changed (outside N8): after that first win the player carries the boss with no arrow home.
- New rows: `P toast fits [size]` (every toast seen in the session, plus the longest creature name), `P the guide arrow shows after the
  tutorial (owner goal)`, `P with Power short of the next boss it points at the bag`, `P the avatar moves`, `P nothing open eats input`,
  `P following the arrow ... leads to a fight with the next goal's boss`, `P the goal guide ends once that fight starts`; TextFit now
  MEASURES every toast line with real values (4 lines x 4 sizes = 16 rows; it showed toasts before and never measured them).
- Why M5 missed it: the E rows ended at "the next-goal toast shows once"; nothing played on after the tutorial, so the missing arrow
  had no row. The toast was counted, not read.

## N6: does inviting actually give cash? (numbers from a real session)
Run: `HFB_ReferredBy = 1234` + TutorialReset + SaveOff, the server half in `run_script_in_play_mode`, the client half `invite` mode.
Server half `studio/checks/M6BugsServer.lua` 18/0 (its first run 16/1: the check read only the FIRST economy event, `pad_collect:12`,
before `sell_boss:120`; fixed to look for any), client half (`invite` mode) 5/0.
| Step | What pays, when | Measured |
|---|---|---|
| Friend's first join | `GetJoinData().ReferredByPlayerId` read on the server (10 tries, 1 s apart; `HFB_ReferredBy` in Studio) into `referredBy` | referredBy = 1234, "[HFB][rewards] ... was invited by 1234" |
| Friend's tutorial ends (finished or skipped) | the friend gets **$500 + 2x Power 15 min**, once | cash 0 -> 500; `invite_welcome` 500 logged |
| Friend places a first boss (first session only) | one credit written to the inviter's inbox (`HFB_<Env>_Referrals`, key `inviter_<id>`, UpdateAsync) | before: 0 pending; after: 1 pending for 1234, `referralDone` true |
| Inviter's server reads the inbox | at join + 5 s, every 120 s, and at once when the friend is on the same server; **one credit per 60 s, 5 a UTC day**; each = **max($1,000, 10 min of the inviter's income) + 2x Cash 15 min** | two credits waiting: the poll paid 1 (+$1,000 at $0.00/s income), State `pending 1`; a second poll at once paid 0 (the 60 s gap) |
| The card | | "Your friend gets $500 when they finish the tutorial. You get $7,800 + 2x Cash 15 min when they place their first boss." / "Friends who joined: 1 (today 1/5)" / "Rewards on the way: 1" |
- Roblox in Studio: `CanSendGameInviteAsync` answered **true** and `PromptGameInvite` returned (funnel `Pressed`, `PromptShown`); the card
  then shows "Invites go out as notifications". Whether Studio draws Roblox's invite dialog on screen is for the on-screen look. (A
  Studio-only "published game" line was tried and removed: Studio says yes, and ScreensRewards R6 wants the account line.)
- Why the manager could not verify: with one account nobody can be invited, and the card never said what each side gets or that a
  credit was on its way. Changes: `Systems/Rewards` State.invite gains `friendCash / friendBoost / friendSeconds`, `pending` (the
  inbox count as last read) and `welcomed`; `Ui/Rewards` invite card shows the how-line and the waiting line (`inviteHow`,
  `inviteWaiting` in the skin).
- Same-server credit with two real players, a real phone invite, `ReferredByPlayerId` from a real invite and the inviter offline then
  joining: published only, on the two-device list below.

## N12: selling a boss
- Existed: `Base.trySell` (the CARRIED boss inside the own plot) behind the SELL tile that shows only while carrying, so a placed boss
  needed PICK UP first. Nobody found it (the manager asked if it exists).
- Built (smallest version, on the existing panel; `TEAM CALL M6-PL-9`; the confirm rule is the game designer's, `m6-design.md` s4):
  - Server `Base.trySellPlaced(player, spotIndex, sure)` through `Base.Sell { spotIndex, sure? }` (`{}` stays the carried sale):
    own plot, a boss on that spot, PLACE_RANGE, not carrying, tutorial done; value 20 x income/s (`Base.sellValue`), its pad cash paid in
    the same write; `Analytics.economyNow sell_boss`. `Base.precious` (bought, Titan, `Ids.SPECIAL`, level >= 5, top earner, last boss)
    refuses without `sure = true`.
  - Panel: SELL $X beside PICK UP (hidden in the tutorial). Ordinary boss: the first tap turns it into "SELL FOR $X?" (orange, 3 s), the
    second tap sells. Precious: the shared confirm card "{boss}, level n, earns $Y/s. Sell it for $X?" (+ the bought / Titan line) with
    HOLD TO SELL $X (0.8 s fill; mouse, touch, gamepad A, Enter); only the full hold sends `sure`.
- Measured (server, real session, 18/0 with N6): placed sale +$132 (value 120 + pad 12), boss gone, `sell_boss:120` logged; Titan refused
  'confirm' then sold with sure ($400); bought refused then sold with sure ($160); level 6 refused 'confirm'; an ordinary level 1 (not
  the top earner, not the last) sold without sure ($80); out of range 'range'; spot 99 'bad'; empty 'spot'; carrying 'state'; the
  carried sale still works.
  Edit mode `ScreensA` 2202/0 at five sizes: SELL $30 on the panel, first tap asks, second sends `{ spotIndex = 2 }`, the ask times out
  in 3 s; precious (bought, Titan, "level 5+ / top earner / last boss"): the card text, a 0.3 s hold sends nothing, a 0.8 s hold sends
  `{ spotIndex = 2, sure = true }`. Not measured: "SELL FOR $X?" with a 6-figure amount in the ~218 px button (on-screen list).
- Why M5 missed it: the M2 sell rows tested the carried sale the brief describes; no row asked "can a player sell the boss they are
  looking at".

## N5: level over placed bosses
- `Controllers/Base` `_levelTag`: a WorldLabel (5 x 1.9 studs, LIFT 1.2 over the model's top) with "LV n" (`ui.fun.lv`) and the name,
  maxDistance `Config.Perf.PLACED.LABEL_DIST` (70, the full-detail ring), parented to the boss model; an upgrade updates the text.
- Measured (invite session): 3 tags "LV 6/Chomp Frog", "LV 7/Chomp Frog", "LV 2/Roll Beetle", sizes in studs (Offset 0), not
  AlwaysOnTop, MaxDistance <= 150; WorldLabel f 1.00 / 0.66 (the cap shrinking a near one). `check_labels` 0 problems.
- Look (size, clutter with 17 bosses, overlap with the roam tags) is the gui-designer's M6-UI-1 row and the on-screen list.

## Counts
| Run | Result |
|---|---|
| TutorialLive bagpad (before / after) | 8/13 -> 21/0 (19/2 between: N3 fixed, N1 not yet) |
| TutorialLive walk + post (before, N1 N3 fixed) | 297/1 (the 1: the probe never moved because there was no arrow) |
| TutorialLive walk + post (after) | 301/0 (the two runs before it: 300/1 and 297/1, both the probe's own following, fixed: it waited on carry state nil, which reads "placed"; then it sampled the fight between 3 s waits) |
| TutorialLive invite + M6BugsServer | client 5/0, server 18/0 |
| ScreensA | 2202/0 |
| ScreensTutorial | 6061/0 |
| ScreensRewards | 184/0 (R6 failed 4x while a Studio-only "published game" line existed; removed: Studio answers true) |
| TextFit | 602/3: +16 toast rows all PASS; the 3 FAIL are G9 alert badges (`Tile_upgrades` / `Tile_rebirth` badges), not in this diff: the HUD two-column work in `Ui/Hud.lua` (M6-UI) is in the same sync |
| Repo scans | guard 174/0, skin 0, labels 0, streaming 0, nosteal 0, assets 0 missing, analytics 0 |

## On-screen list (main session, computer use; desktop, then 874x402 and 640x300)
1. Fresh profile (SaveOff + TutorialReset): T1-T3 and T6: no light line across the screen at rest, while the hole moves (T3: button to
   bar), and while the dim fades in and out. Compare with `m6-manager-playtest/tutorial-line.webp`.
2. T2: walk off the pad, back on, three times: the Huss button is spotlit again each time with "TAP HUSS!".
3. After CLAIM and closing Rewards: the toast reads both lines for about 7 s; the voxel arrow stands over the Chomp Frog (or the bag
   with less than 25 Power) and leads there; it goes away once that fight starts.
4. A placed boss's panel: SELL $X; tap once (orange "SELL FOR $X?"), wait 3 s (back), tap twice (sold, cash pop). A bought or Titan
   boss or one at level 5+: the card with HOLD TO SELL; a short press does nothing; holding sells. Gamepad: hold A on the button.
5. Base: "LV n / name" over each placed boss, shrinking with distance, gone beyond about 70 studs, not over the HUD.
6. Rewards: the Invite card's how-line, the count line and "Rewards on the way" fit at 640x300. Does Studio show Roblox's invite dialog?
UNVERIFIED until looked at: all of the above.

## Two-device list (published game only)
- A real invite from a phone: the friend joins through it (`ReferredByPlayerId` = the inviter), finishes or skips the tutorial: +$500 and
  2x Power 15 min; places a first boss: the inviter, on the SAME server, gets max($1,000, 10 min of income) + 2x Cash 15 min within a
  few seconds; the card's count goes up.
- The same with the inviter OFFLINE: the inviter joins later: the credit lands about 5 s after join; with the inviter on ANOTHER
  server: within 120 s.
- A friend who already played the game before: no gift, no credit.

## End state
Play stopped; probe, RemoteEvent, listener and log key removed; TmpChecks absent; TutorialLiveMode, TutorialLivePost and every HFB_
attribute cleared (left on Workspace: the marker `HussForBosses` and `HFP_SaveOff = true`). Found at the start, before any run of
mine: `HFB_TutorialReset = true` and the misspelled `HFP_SaveOff = true`. `HFP_` is not a hook, so saving was NOT off: the next play
would have reset the tutorial on whatever profile loaded once the AgentGuard expired. I cleared `HFB_TutorialReset` (the end rule: no
HFB_ attributes) and left `HFP_SaveOff` (harmless, not mine) for the orchestrator to remove. The place holds the synced code; NOT
saved. DevSync was not running when I started; I started it (`python tools/devsync.py`). Lock released. Nothing committed.
