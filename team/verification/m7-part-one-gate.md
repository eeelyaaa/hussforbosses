# M7 part one gate (`requirements/m7-plan.md`, "Gate, part one", items 1-14), 2026-12-03

scripter-presave2 (opus), on the pre-save build (`42c70a9` + uncommitted work; evidence `verification/release-2026-12-03-presave.md`, "the
regression"). Item 7's TOO STRONG is out (the manager, 2026-12-02: "no TOO STRONG anywhere"). PASS = the named check ran today and passed;
UNVERIFIED = needs the main session's eyes (computer use) or a step that has not happened yet; FAIL = a check failed.

| # | Item (short) | Status | Proof |
|---|---|---|---|
| 1 | R0: save v6 loads empty v5 and v5 + Champ Roo; reconcile keeps new keys; PROTECTED / CLAIMS / KEPT | **PASS** | SaveV6 49/0, SaveV7 23/0 (edit); Saving/a-e 60/0, 20/0, 24/0, 47/0, 14/0 (play) |
| 2 | Boss Hour on the hour by the server clock, 10 min, late joiner sees the same time left; mid-hour server start with > 30 s shows the giant with the right time | **PASS** (scripted) | GiantA/a 21/0 (start on the hour, State on the real clock, the same endsAt for a later joiner, 20 s left = not shown, 300 s left = shown with the right time). Two real clients agreeing within a second on a published server: in the release two-device checklist |
| 3 | Giant Power 1.5x own (floor 40), always `hard`; one win per hour; refusals in order tutorial, closed, wonThisHour; nothing on loss / leave / timeout; failed write grants nothing | **PASS** | GiantA/b 15/0, GiantA/c 10/0 |
| 4 | First win to the crate once; wins 2-5 a star each (+25% own income per star, x2 at four); sold -> back with stars; later wins = timed boost only; survives rejoin and rebirth | **PASS** | GiantA/d 11/0 (+ GiantA/b first win) |
| 5 | No remote without validation; security read finds no CRITICAL or HIGH | **PASS** | `audits/m7-security.md`: H1 (carry in a fight) fixed in W2 merge, CarryStack/e 12/0 today; addendum 2026-12-03 on `Shop.CouldHave` (type, rate 2/s, server-side state, cannot touch price or eligibility, O(1) per call) and `Shop.openAt` (client only): 0 CRITICAL, 0 HIGH. FlagsOffM7 O10f: the real remote refuses 'off' on Live |
| 6 | HUD chip and list fit at 874x402 and 640x300, cover nothing, text rule; times in local time from the server clock | **PASS** (scripted) / on-screen **UNVERIFIED** | ScreensM7Chip 635/0, ScreensEvent 472/0, HudViews 287/0, TextFit 1121/0, Calendar 49/0. Since M7-HUD (the manager) there is no event chip on the HUD: the list is the EVENTS tab in Rewards (ScreensRewards 350/0). Look: item 13 |
| 7 | Zone goals: chip, READY once per zone (never in the tutorial), UNDERDOG (2x+, server-judged, caps, no reward); no zone locked (TOO STRONG removed by the manager) | **PASS** | ZoneGoals/a 24/0, Underdog/a 19/0, ScreensM7Goals 1261/0 ("no ordinary boss gets a ring word"); grep: no TOO_STRONG / tooStrong / "TOO STRONG" in `src/` or `studio/` |
| 8 | Event ends at its end, chip switches to Titan Hours; a server started after the end never shows the giant | **PASS** | GiantA/a ("after END nothing and no next; before START the next is START"), Calendar 49/0, ScreensM7Chip 635/0 |
| 9 | Meter: server-counted releases only (fights excluded), target follows player count (down mid-fill, never up), 10 min rest, reward under the 2 h cap | **PASS** | Meter 34/0 (rows C counts incl. fight context 0, D target, E reward under the cap, F rest, G publish); ScreensM7Goals (bar, reward chip); FlagsOffM7 O4/O4b (off on Live). Live count by real releases: W1 evidence (`m7-meter-calendar.md`, Huss/a + Huss/c), not re-measured today |
| 10 | Pet prompts: caps (session, day, tile, first session / 5 min, fight / carry / prompt, owned, price); free route first; bonus chips on the spec's spots | **PASS** (scripted) / on-screen **UNVERIFIED** | PetPrompts/a 27/0, /b 13/0, ScreensM7Pets 381/0, CouldHave 149/0 edit + 32/0 play (the could-have line's own caps). Chips on the screen: item 13 |
| 11 | Rotation: next week's special as a silhouette ("COMING SOON"); no second Champ Roo (star rule); `SPECIAL_LEVEL_CAP` = the seven-entry table | **PASS** | Rotation/a 22/0, Accept7 29/0 edit + 11/0 play, Upgrades/a 24/0 (cap table {3,6,9,12,15,18,20}) |
| 12 | Hub triangles in view and client script time with the giant present measured vs M6; cracked wall inside the part budget | **PASS** (measured and reported), with a caveat | `m7-model-import.md` (scripter-giantwire): giant 11,724 tris; zone 1 in view +23.9k tris, hub gate +37.6k (baselines move 5-10k), giant's own client share +0.28-0.35 ms. Frame time in that run is invalid (unfocused window, 66.7 ms); a focused re-measure by the main session is worth doing before the GIANT release. Wall tease 25 parts, tube 21 (builder, `m7-tease-tube.md`). With GIANT off (Live today) the giant adds nothing: its template is no longer sent (regression section 2) |
| 13 | The orchestrator has looked: giant in zone 1, a whole Boss Hour on a phone size, the chip in hub and fight, meter bar and tube, a pet tile and bonus chips | **UNVERIFIED** (on-screen: the orchestrator) | camera lines in `m7-model-import.md`, `m7-could-have.md`, `locked-spots.md`, `m7-goals-meter-ui.md`; regression section 7 |
| 14 | Full regression no new failure; the place saved; the repo committed | regression **PASS**; save and commit **UNVERIFIED** (pending: the main session) | the regression: every check passes in its own run; only the accepted rows (ScreensTutorial step 6, UiFun A6/A8, Assets autoCollect icon) and flaky rows (CoreLoop/a first run, Pets/d d2 once, TutorialPhone 2 of 3) remain |

## Verdict for part one: NOT DONE YET, nothing FAILS
Items 1-12 pass by script (6 and 10 also need eyes). Item 13 (the orchestrator's looks) and item 14's save + commit are what is left; both are
the main session's. No item FAILS. The build itself is READY to save (regression verdict).

## 2026-12-02 (evening): the ten part-one flags go Live with the manager's next publish (M7R2-G)
The manager, 2026-12-02: "just enalbe all the flags. i will ship them with my next publish. no reason to hide them anymore. but keep our
testing settings with the giant enabled right away etc."

The manager's playtest of M7 in Studio today stands in for item 13's looks; their changes from it (round 2, `verification/m7-round2.md`,
`verification/release-2026-12-02-m7-part-one.md`) changed items 3 (the giant is 2x now, the manager's number), 4 (every win delivers a giant,
M7R2-I), 8 (Boss Hours every 4 h with no end, M7R2-C; "the event ends" no longer applies) and the meter's counts (3 / 2 / 1). Flags turned on for
Live: GIANT, BOSS_HOURS, CALENDAR, ZONE_GOALS, UNDERDOG, HUSS_METER, PET_PROMPTS, DAY7_ROTATION, ZONE7_TEASE, CARRY_STACK. Still off: ZONE7,
RED_PANDA, BAG7, BASE_RARITY and every M8+ flag.

GATE: PASS
Still UNVERIFIED (named, not hidden):
- the manager's on-screen look is in progress (their Studio playtest; no phone or console look of the round-2 changes yet);
- performance with the giant standing: today's three-window reading (focused window, 60 fps held, p95 under 20 ms, +13k to +21k triangles in view)
  is in `release-2026-12-02-m7-part-one.md`; a real phone and console are still unmeasured;
- 17 M7 sounds are on stand-ins;
- the play-mode checks of today's round-2 changes ran in `release-2026-12-02-m7-part-one.md` (READY to save; GiantA a-d, FlagsOffM7 23/0 with the Live flag set); what they cannot show is its on-screen list;
- behaviour only a published game shows (two real servers agreeing on a Boss Hour, real phones, console review).
