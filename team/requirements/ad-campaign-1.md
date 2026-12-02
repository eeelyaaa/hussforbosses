# Huss for Bosses: ad campaign 1 (the first 3 to 4 days after publishing)

Written 2026-11-30 by live-ops. A plan only: nothing was uploaded, submitted, created or spent; no Studio, no locks, no
commit. **The manager runs the campaign and spends the money.** The team prepares the images, the video, the text and
the daily sheet.

**The manager's words (2026-11-30):**
- "I'm thinking 16/day budget. maybe $10 on engagement $5 on plays. run it for 3-4 days. watch our event funnels and
  traffic and what players do, what happens, catch any bugs etc. and make improvements from there."
- With a screenshot of the Ads Manager "Creatives" step: "we should plan an ad campaign with a lot of options. see what
  has best CTR. also we need to create a promotional video."
- "cool let's create one for that first campaign that we run. like planning for it."

**Said once:** $10 + $5 is **$15**, not 16. This plan uses $10 + $5 = $15 a day as itemised. If 16 was meant, say where
the extra $1 goes (question Q2).

**Sources.** Docs digest **new today**: `vault/roblox-docs/ads-manager-campaigns.md` (2026-11-30: the live Ads Manager
page, its GitHub source, "Advertising for creators", the thumbnails page, the Kids and Select page, the DevForum recap of
2026-10-02). Also `game-page-icon-description-genre-maturity-audience.md` (2026-11-24), `experience-events.md`
(2026-11-30), `analytics-funnels-and-events.md` (2026-11-13, re-checked 2026-11-28). **Not read: Roblox's Advertising
Standards article** (it refuses automated access): a person reads it before money is spent (section 6).
Game files: `requirements/release-art.md`, `verification/release-art-layout.md`, `assets-src/page/export/`,
`requirements/release-page-text.md`, `release-readiness.md`, `manager-todo.md`, `verification/m6-photo-mode.md`,
`assets.md` (audio), `src/ReplicatedStorage/Shared/Config/Analytics.lua`, `Config/Funnel.lua`,
`Skins/brickbrawl/Names.lua`, `pack/brief.md` ("Who it is for").

**Patterns used** (file, evidence level):
- `vault/patterns/ad-creatives-compare-different-concepts-judge-by-who-stays.md`: **docs, candidate**. The base of section 3 and 4.
- `vault/patterns/soft-launch-then-grow-ads-never-rescue.md`: **multi-source, promoted**. Ads buy information, not ranking.
- `vault/patterns/honest-clear-icon-thumbnail-and-title.md`: **docs, promoted**. Every image is real and honest.
- `vault/patterns/diagnose-by-metric-then-change-one-thing.md`: **docs, promoted**. Section 4: one weak stat, one change.
- `vault/patterns/funnels-logged-on-server-named-by-action.md`: **docs, promoted**. The funnel names below.
- `vault/patterns/update-safely-test-group-and-first-48-hours.md`: **multi-source, promoted**. The kill switch.
- Not used for the page video: `explainer-video-one-prop-per-idea.md` and `before-after-glow-up-showcase-hook.md`
  (both **unverified**; a narrated or before/after format breaks Roblox's video rules).

Anything marked **(proposal)** is the team's own idea, not a doc or a pattern.

---

## 0. Three facts from the docs that change the plan

1. **There is no "Engagement" goal in Ads Manager's docs today.** The goals are **Plays**, **Earnings (Limited)** and
   **Qualify for Kids and Select**. (The team's own notes from 2026-11-13 listed Engagement; the page has changed.)
   Earnings needs a spending history a new game does not have. Section 2 maps the manager's "engagement" bucket.
2. **A newly published game can be played only by age-checked players aged 16 and over**, until it passes the Kids and
   Select evaluation: **100 unique plays by "highly engaged", age-checked players within 60 days**. The brief's audience
   is "roughly 8 to 16". So at launch most of the intended audience **cannot join at all**, whatever the ad targets.
   Ads Manager has a goal built for exactly this gate: "Qualify for Kids and Select".
3. **The live form is ahead of the docs.** The docs say 10 images per campaign and no video. The manager's screenshot shows
   "Image assets (0/25)" and "Include your game details page video". A Roblox post of 2026-10-02 said sponsored tiles
   would get the game page's gameplay video. Plan for the form: up to 25 images plus the page video.

## 1. What the 3 to 4 days must answer (in this order)

| # | Question | Read from | Can it be answered at $15 a day? |
|---|---|---|---|
| 1 | **Does the game work for strangers on phones?** Bugs, errors, and where new players stop in the tutorial | Onboarding funnel filtered by device (filters work on step 1, `Joined`); `SessionEnd` phase; server errors; player reports | **Yes.** Even 50 to 100 strangers show the big drops and the crashes. The best use of the money |
| 2 | **Which creative earns clicks?** | Ads Manager: clicks / impressions per image (CTR is not a column: compute it) | **Only for big gaps, and only pooled.** See below |
| 3 | **What does a play cost?** | Ads Manager: CPP per campaign | **Yes**, as a first figure. Day 1 is the learning period: read days 2 and 3 |
| 4 | **Do players come back the next day?** | `ReturnedNextDay` (unique users), Creator Hub Retention D1 | **Roughly.** Tens of people, not hundreds; the last day's players can only be read the day after |

**What it cannot answer:** whether the game will grow on Home (ads players are left out of the ranking signals); how
8 to 15 year olds play it (they can't join yet); small differences between images; anything about money (too few
buyers); D7 retention (the run is shorter than a week).

### Sample sizes, honestly
No official source gives a cost per play, a cost per impression or a CTR. The vault's only figures are creator claims
("typical" CTR 1 to 2%; a creator's own 5 to 7%; forum replies 1 to 12%). The team has no own-game ad numbers yet.
**So day 1 sets the baseline.** Until then, here is the arithmetic, with three **assumed** costs (not data):

Assumptions: CTR 1.5%; 70% of clicks become a play. Plays = spend / CPP; clicks = plays / 0.7; impressions = clicks / 0.015.

| If a play costs | Plays a day ($15) | Clicks a day | Impressions a day | Plays in 3.5 days ($52.50) |
|---|---|---|---|---|
| $0.03 | 500 | 714 | 47,600 | 1,750 |
| $0.08 | 188 | 268 | 17,900 | 656 |
| $0.20 | 75 | 107 | 7,100 | 263 |

The image test runs in the $5 Plays campaign (section 2). Over 3.5 days ($17.50), split evenly over 16 images:

| If a play costs | Plays (Plays campaign) | Impressions per image | Clicks per image |
|---|---|---|---|
| $0.03 | 583 | 3,470 | 52 |
| $0.08 | 219 | 1,300 | 20 |
| $0.20 | 88 | 520 | 8 |

**Reading:** at the middle guess, each image gets about 20 clicks, and the noise on 20 clicks is about +-45%. One image
against another will not be readable. **Halves and thirds of the set will be** (8 images pooled = about 10,000
impressions), which is why section 3 is built as a grid. To read the real numbers on day 2: take the Plays campaign's
CPP and CTR and redo the two tables with them.

D1: with about 200 new players a day and a D1 near 10% (a guess), that is 20 returning players, +-9. Enough to see
"nobody comes back" or "a good share comes back", not to compare images.

## 2. Campaign structure (Ads Manager terms)

Ads Manager has **campaigns only** (one goal, one audience, one budget each, then creatives). There are no ad sets.

| | **Campaign A: "HFB K&S test 1"** (the manager's "$10 on engagement") | **Campaign B: "HFB Plays test 1"** (the manager's "$5 on plays") |
|---|---|---|
| Goal | **Qualify for Kids and Select** if the form offers it (needs the game's Kids and Select requirements: see Q1). If the form shows an "Engagement" goal and not this one, use Engagement and note what the form says. If neither: no campaign A; see Q1 | **Plays** |
| Why | "Engagement" is not a goal in the docs. This goal buys age-checked, highly engaged players, the ones that count toward the 100 plays that open the game to 9 to 15 year olds. It is the closest real option to "engagement", and it unlocks the brief's audience. The docs: higher cost per play, its own budget, **it stops by itself when the goal is met**, allow 3 to 5 days | Broad, cheapest plays: the strangers-on-phones test and the image test |
| Budget | **Daily, $10** | **Daily, $5** |
| Bid | Automatic (the only option) | Automatic |
| Audience | All Players (a new game has no Recent or Lapsed audience) | All Players |
| Location | See Q4. Default: **United States, Canada, United Kingdom, Australia, New Zealand, Ireland** (the game's text is English only) | Same |
| Age | **Leave at default.** The game is 16+ age-checked only until Kids and Select opens; narrowing age only shrinks the pool | Default |
| Gender, genre | Leave at default (they also cut the audience to players eligible for personalized ads) | Default |
| Device | **Leave all devices on.** "Phone first" is read from the funnel's device split, not forced: forcing phones would hide whether PC players do better | All devices |
| Creatives | The page video (once approved) + the 3 existing ad images (`ad-1-fight`, `ad-2-base`, `ad-3-punch`) | **The full image grid (section 3), 16 images**, plus the page video once approved |
| Join options | Start place default. Launch data: `ks1` (only if proposal P1 is built) | Launch data: `plays1` (only with P1) |
| Pay | Ad credits are the only way for a group ad account. Converting Robux to credits **cannot be undone**. The manager's step | Same |

**Schedule (proposal):**
- **Tue 1 Dec:** publish; the two-device check; the analytics check (section 6). Submit both campaigns in the evening
  (review takes up to 24 hours) with a start time in the future (a campaign can be cancelled with a refund until 6 hours
  before its start).
- **Start Wed 2 Dec, 00:00 in the ad account's time zone** (whole days make the daily budget and the daily sheet line up).
- **End Sat 5 Dec, 12:00 UTC**, two hours before the Saturday update (14:00 UTC), so the read is of the release build and
  not of the update. That is 3.5 days. If the publish slips a day, keep the same end: a shorter run beats a mixed one.
- Players of a day are read the next day: the last D1 read is Sunday 6 Dec.
- If Campaign A hits its 100 plays early, it stops by itself. That is a success, not a fault.

**Leave at default:** bidding, audience type, age, gender, genre, start place. **Do not pause a campaign to tidy it:**
each pause restarts a 24 to 48 hour learning period (DevForum, 2026-10-02). Switch single images off instead (whether
that also restarts learning is not documented: UNVERIFIED).

## 3. The creative test: 16 images as a grid

**Build:** 9 images exist (the three concepts x three text levels), 7 are new captures. Each id reads back to its
variables. The page video is the 17th creative (section 5).

**Variables.** Concept: **P** punch (the action, the bag, "huss huss huss"), **F** fight, **B** base (the collection),
**L** line-up (the creatures), **S** scale (tiny player, giant boss), **C** carry home. Text: **0** none,
**1** one line in the top half, **W** the HUSS FOR BOSSES wordmark (plus the line where there is one). Framing:
close / wide. Boss and zone colour where named.

**Captions:** only the approved words (`release-art.md` section 4): **HUSS HUSS HUSS!** and **36 BOSSES**, in the kit's
type, top half, nothing in the bottom 15%. No other words (proposal: no new caption is invented for the test).

| Id | Concept | Variables (what it is compared with) | Source | Lighting pass | Caption |
|---|---|---|---|---|---|
| P1-0 | Punch at the bag, wide-ish front three-quarter, 4 bosses behind | Text 0 (vs P1-1, P1-W) | **Exists**: `thumb-1-punch-1920x1080.png` | done (Higgsfield) | none |
| P1-1 | same | Text 1 | **Exists**: `thumb-1-punch-1920x1080-caption.png` | done | HUSS HUSS HUSS! |
| P1-W | same | Text W | **Exists**: `ad-3-punch-1920x1080.png` | done | wordmark + HUSS HUSS HUSS! |
| F1-0 | Fight: Titan Bit Shark, zone 3 beach (blue) | Text 0; big boss; blue zone | **Exists**: `thumb-2-fight-1920x1080.png` | done | none |
| F1-1 | same | Text 1 | **Exists**: `thumb-2-fight-1920x1080-caption.png` | done | HUSS HUSS HUSS! |
| F1-W | same | Text W | **Exists**: `ad-1-fight-1920x1080.png` | done | wordmark |
| B1-0 | Base: 7 bosses on pads incl. Star Golem, cash on pads | Text 0 | **Exists**: `thumb-3-base-1920x1080.jpg` | done | none |
| B1-1 | same | Text 1 | **Exists**: `thumb-3-base-1920x1080-caption.jpg` | done | 36 BOSSES |
| B1-W | same | Text W | **Exists**: `ad-2-base-1920x1080.png` | done | wordmark + 36 BOSSES |
| P2-1 | Punch, **close**: glove meeting the bag, side on | Close vs P1-1 (wide); same text | **Capture**: shot `punch`, variant 2 (profile), boy, the four default bosses, camera in with `[` until glove and bag fill the middle; zone: your plot | website (manager) | HUSS HUSS HUSS! |
| F2-0 | Fight, **small boss close**: glove on the Chomp Frog's face | Boss (frog z1_t1 vs Titan shark F1-0); close | **Capture**: shot `icon`, variant 1, creature **z1_t1** (Chomp Frog), zone 1 Brick Meadow, framed 16:9 (not the 1:1 crop) | website (manager) | none |
| F3-0 | Fight, Titan **Timber Bear**, zone 1 (green) | Zone colour green vs F1-0 blue | **Capture**: shot `fight`, variant 1, Titan **z1_t5** in zone 1. Needs the helper to take a zone and creature (scripter, small) or the hooks by hand: `HFB_EventStart = titan,zone=1,creature=z1_t5,now=1` (`release-art.md` S3 fallback) | website (manager) | none |
| F4-0 | Fight, Titan **Ember Drake**, zone 5 Lava Bricks (red/orange) | Zone colour red vs F1-0, F3-0 | **Capture**: shot `fight`, variant 1, `HFB_SetZonesBeaten = 1,2,3,4`, `HFB_EventStart = titan,zone=5,creature=z5_t5,now=1` (same helper option) | website (manager) | none |
| S1-0 | **Scale**: the boy small in the foreground, the Titan Bit Shark filling the frame | Scale framing vs F1-0 | **Capture**: shot `fight`, variant 3 (low), creature z3_t3 (the helper's default) | website (manager) | none |
| L1-0 | **Line-up**: zone 1's six bosses small to huge, side by side | The creatures as the hook | **Capture**: shot `base`, variant 3 (low, 7 studs), `HFB_GrantBoss` **z1_t1 .. z1_t6** to spots 1..6 (Chomp Frog, Bop Bunny, Bumble Brute, Headbutt Ram, Timber Bear, Bloom Stag), camera from the side so they read as a row | website (manager) | none |
| C1-0 | **Carry home**: Headbutt Ram on the boy's head, the Rolling Log passing | The carry as the hook | **Capture**: shot `carry`, variant 1, creature **z1_t4**, zone 1 past the Rolling Log | **Higgsfield in session, 1 credit (Seedream)** | none |

**How the grid reads (pooled, so it survives small numbers):**
- **Text:** all "0" vs all "1" vs all "W" (and the three exact triplets P1, F1, B1, where only the text changes).
- **Concept:** P (P1-0, P1-1, P1-W, P2-1) vs F (F1-*, F2-0, F3-0, F4-0) vs B (B1-*) vs the singles S1, L1, C1.
- **Big boss vs small boss:** F1-0 vs F2-0. **Close vs wide:** P1-1 vs P2-1. **Zone colour:** F1-0 vs F3-0 vs F4-0.
- **Lit vs straight:** the 9 existing images are Higgsfield-lit; the new ones are lit only if the manager runs the website
  pass. If they go in straight, compare new with new and old with old: a lit image may win for its finish, not its idea.

**Credits.** About 1.99 remain. One pass fits: **C1-0 on Seedream, 1 credit** (the carry is the one concept the page and
ads don't show yet, and it is a simple frame that a generator is least likely to change). Balance after: about 0.99.
Run `estimate_image_cost` first; state the cost and the balance after. The other six: straight captures (levels,
crop, sharpen in FigCraft), **or** the manager runs them free on the Higgsfield website with this prompt (the
release-art template that worked, `release-art.md` section 3):

> Improve this Roblox game screenshot for a game page. It is the real game: keep it the same picture.
> KEEP EXACTLY: the camera angle and framing; every character, creature and object, with its shape, cube proportions,
> colours and position; the player's avatar, clothes and red boxing gloves; the square stud texture on every block and the
> plain un-studded cubes of the creatures; the sky. [SHOT LINE]
> IMPROVE ONLY: lighting (warm early-afternoon sun, soft bluish shadows, a little rim light on the characters), depth (a slight
> haze and soft blur on far things), crisp clean edges, slightly richer colour within the same hues.
> DO NOT: add or remove any character, creature, object, effect or building; change any face or expression; add text,
> letters, numbers, logos, watermarks, UI or frames; make surfaces glossy or plastic; add glows, lens flares, bokeh or
> gradients; change the style to 3D render, painting or cartoon drawing.

Shot lines: **P2-1** "the red glove hitting the red punching bag, side on, the bag swinging". **F2-0** "the red glove
touching the green voxel frog's face, the flat yellow impact star between them, the grey studded road below". **F3-0**
"the giant brown voxel bear boss in the green meadow zone, the avatar punching it, the yellow impact star". **F4-0** "the
giant voxel drake boss in the lava zone, the avatar punching it, the orange lava and dark bricks". **S1-0** "the small avatar
in front, the giant voxel shark boss towering over it on the beach". **L1-0** "six voxel bosses in a row from small to
huge, each on its pad". **C1-0** "the avatar carrying the voxel ram boss on its head, the rolling log passing beside it".
Settings on the website: image-to-image, the capture as the only reference, 16:9, 2k if offered.

**Rules every image passes before upload** (art-director's Look check, `release-art.md` section 5): every creature is in
`Names.lua` and in the game; the zone is the real built zone; the avatar is Roblox's default boy (the manager's choice,
2026-11-30); **no player username or player name tag visible** (personal information; the bosses' own name and LV plates are part of the world and may show); no shop, price, Robux, "free", timer or
"#1"; nothing from the retired steal or shield systems; nothing that copies another game's look; the generated version
matches its capture model for model. Each is 1920 x 1080, under 3 MB, nothing essential in the bottom 15%, text legible
at a 320 x 180 tile.

**Who makes them:** the orchestrator (holds `computer` then `studio`) captures the seven in one session with the photo
helper and lays them out in `assets-src/page/release-art.figcraft` (or a new `ads-1.figcraft`); exports to
`assets-src/page/export/ads-1/` named by id (`P2-1.png` and so on). The scripter adds the helper's zone and creature
option for F3, F4 and L1 if the hooks by hand are not enough (model: sonnet). The art-director runs the Look check.
`RemovePhotoMode.lua` runs after the captures and before the publish (`release-readiness.md`).

## 4. How to read CTR honestly

**CTR is not the goal.** A click that leaves in a minute is money lost. Read every image's CTR next to what its players
did: Ads Manager's **Playtime / Plays** for that image (if the form breaks plays down by image: UNVERIFIED, look on day 1)
and the game's funnel for the campaign.

**Rules (proposal, from the arithmetic in section 1):**
1. **No comparing in the first 24 hours** (learning period). Write the numbers down, decide nothing.
2. **Minimum before comparing one image:** 2,000 impressions **and** 30 clicks. Below that, read only the pooled groups.
3. **Noise band:** an image's clicks are uncertain by about +-2 x the square root of its clicks. At 30 clicks that is
   +-11 clicks (+-37%); at 100 clicks, +-20%. Two images differ only when their bands don't overlap: roughly **1.6x at
   30 clicks each, 1.4x at 60 each**. A 10 to 20% gap is noise at this budget.
4. **Cut a loser** (switch the image off, don't pause the campaign): at 3,000+ impressions, its CTR is under half the
   campaign's average, or its players' playtime per play is under half the average. At most two cuts a day.
5. **Add a challenger** only after a cut, only from the winning group (for example a second Text-1 image if Text 1 wins),
   and only if it is ready by day 2 (asset review can take 24 to 48 hours). Up to 25 slots are free; empty slots are fine.
6. **The winner** is the image or group with the best **cost per play x minutes per player** together, not the best CTR.
   A high CTR with short playtime is click-bait, even if every pixel is real. It goes in `/retro` as such.

**The game's own funnel (names from `Config/Analytics.lua`; server-logged, published game only, charts about 24 h late,
"View Events" near live):**
- **Onboarding funnel** (one time per player): `Joined`, `OnBagPad`, `FirstHuss`, `FirstGoodRelease`,
  `ReachedFirstBossPower`, `EnteredZone1`, `FirstFightStarted`, `FirstCounter`, `FirstBossBeaten`, `CarriedHome`,
  `FirstBossPlaced`, `FirstCashCollected`, `FirstBossUpgraded`, `OpenedUpgrades`, `TutorialComplete`,
  `FirstDailyClaimed`, `FirstTrackUpgradeBought`, `Zone2BossPlaced`, `Zone3BossPlaced`. Filter step 1 by **device**
  for "does it work on phones".
- **The five to watch:** `OnBagPad` (found the bag), `FirstHuss` (the core action works), `FirstBossBeaten` (first
  fight), `FirstBossPlaced` (the loop closed), `TutorialComplete`.
- **Recurring funnels:** Trip (`LeftBase` .. `BossPlaced`), Shop, Upgrade, Rewards, Group, Invite, Rebirth.
- **Custom events:** `SessionEnd` (minutes; field `phase` = the tutorial step a player quit at, or `loop`), `FightEnd`
  (result win/loss/run/time), `TutorialSkipped`, `HazardHit`, `BossDropped`, `BossCaptured`, `EventJoined`,
  `DailyClaimed`, `ReturnedNextDay` (**the D1 signal**), `ReferralCredited`. (`BossDropped` is in the code but missing
  from the list in `manager-todo.md`.)

**What the funnel cannot do:** tell which image a player came from. Launch data is per campaign, not per image, and the
game does not read it today. **(Proposal P1, optional, needs the manager's yes before the publish:** the server reads
`GetJoinData().LaunchData` on the first join and puts it in a custom field on `Joined` ("ks1", "plays1", "organic"),
so the onboarding funnel splits by campaign. A small scripter task with a check; it adds a field, not a new step, so the
frozen names stay. Default: **not built**; then compare campaigns through Ads Manager's playtime and the Acquisition page.)

### The daily 10 minutes (same time each day; the manager fills it in, the team reads it)
Where: Ads Manager (both campaigns, the image table), Creator Hub > Analytics > Funnels (onboarding), Explore (custom
events), Acquisition, and the server error report.

| Day | Spend A / B | Impr. B | Clicks B | CTR B (clicks / impr.) | Plays A / B | CPP A / B | Playtime per play A / B | K&S progress (x / 100) | Joined | FirstHuss | FirstBossBeaten | FirstBossPlaced | TutorialComplete | Phone share of Joined | ReturnedNextDay (users) | Errors seen / bugs reported |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Tue 1 (read 22:15 PST by the evening chat; ads live from 14:30 PST) | $0.06 / $2.00 | 17,191 | 229 | 1.3% | not yet (48 h delay) | not yet | not yet | 0 (as of 18:00) | 20 (7 days, 2 are test accounts; data to 20:00) | 19 | 15 | 14 | 12 | not read | too early | 111 after the 22:04 publish (95 "Failed to load sound: Requester does not have permission"), 0 before; 0 reports (Feedback empty, community channels empty) |
| Wed 2 (read 11:20 PST by the day chat; spend/impr./clicks are campaign totals since Dec 1) | $6.18 / $5.68 | 35,937 | 520 | 1.4% | — / — (still in the 48 h delay) | — | — | 5 (as of Dec 2 08:00) | 115 (7 days; data to Dec 2 09:00) | 101 | 84 | 75 | 63 | not read | 1 user (most players joined Dec 1 evening: too early) | 150 in the last day, one spike ~22:30 Dec 1 then near 0, all first seen V841 (before V963 went live ~07:45); 0 reports (Feedback 2 upvotes, no comments; community channels empty) |
| Thu 3 | | | | | | | | | | | | | | | | |
| Fri 4 | | | | | | | | | | | | | | | | |
| Sat 5 (to 12:00 UTC) | | | | | | | | | | | | | | | | |

**Tue 1 notes.** Both campaigns on, status Learning, both scheduled Dec 1 14:30 to Dec 7 23:59 PST (Plays now has an end
date), gameplay video attached to both. Kids & Select ($10/day) delivered only 227 impressions, 5 clicks (2.2%): it is
barely serving while the game is 16+ only. Learning period: compare nothing yet (rule 1).

**Wed 2 notes (day chat, 11:20 PST).** Both still Learning. Kids & Select now serves: 9,984 impressions, 151 clicks (1.5%),
$6.18 in all, so about $6 of its $10 today. Plays: 35,937 impr., 520 clicks (1.4%), about $3.70 of its $6 today. No plays,
CPP or playtime yet. Image table not read today.
- Onboarding (7 days, 115 users): Joined 115 > OnBagPad 106 > FirstHuss 101 > ReachedFirstBossPower 100 > **EnteredZone1 86
  (-14%, the biggest tutorial drop)** > FirstBossBeaten 84 > CarriedHome 77 > FirstBossPlaced 75 > FirstBossUpgraded 67 >
  TutorialComplete 63 (55%) > Zone2BossPlaced 48 > Zone3BossPlaced 27.
- Playtime (75 users reached 2 min): 5 min 41 (55%), 10 min 33, 15 min 24, 30 min 11, 60 min 4.
- SessionEnd by phase (unique users, 28 days): loop 63, **t5 16**, t1 10, t11 7, t8 7, t2 4, t12 4, t9 2, t3/t7/t10 1.
  Tue 1 was loop 16, t5 4, t1 3, t11 3, t8 2, t2 1. Nearly all of today's data is from before V963.
- FightEnd (28 days): win 529, run 74, time 53, loss 28.
- ServerIssue: all `remoteRate`, by remote: Punch.Huss 72, Boss.Upgrade 11, Fight.Start 4, Rewards.InviteReport 4,
  Upgrades.Buy 3, Shop.Buy 2, Carry.Drop 1 (Tue 1: 26). Punch.Huss went 8/s -> 20/s in b799e51; check it after V963.
- New warning: `Moves.tailed:131: attempt to index nil with 'A'` (Base play/loop failed x9, BossVisuals Moves.warm z4_t1/t2/t4):
  zone 4 squat/biped bosses built with the tailed rig, the same wrong-body-type glitch as REL-MODEL-1. First seen V841.
- Server: "Failed to load sound: Request asset was not found" x14 (first V773). Pass sales 0. Group 12 members.
- Performance page: too few players for charts.

Image table, Tue 1, Plays campaign (rows as Ads Manager lists them; image described by its text and picture):
| Image | Spent | Impr. | Clicks | CTR |
|---|---|---|---|---|
| "HUSS", boy at the bag (a) | $0.08 | 753 | 9 | 1.2% |
| "HUSS HUSS HUSS!", red bag + blue boss (a) | $0.10 | 1,086 | 13 | 1.2% |
| "HUSS", boy at the bag (b) | $0.59 | 4,891 | 66 | 1.3% |
| "HUSS HUSS HUSS!", blue dragon, light sky | $0.58 | 3,854 | 61 | 1.6% |
| no text, red bag + blue boss | $0.08 | 658 | 6 | 0.9% |
| no text, boy at the bag | $0.13 | 1,323 | 14 | 1.1% |
| "HUSS HUSS HUSS!", red bag + blue boss (b) | $0.28 | 2,595 | 37 | 1.4% |
| "HUSS FOR BOSSES", blue dragon | $0.08 | 813 | 7 | 0.9% |
| "HUSS FOR BOSSES / HUSS HUSS HUSS!", red bag | $0.12 | 1,218 | 16 | 1.3% |
Kids & Select: 6 images, 227 impressions in all (one row read: 44 impr., 1 click). Nothing reaches the 2,000 / 30 bar
except rows 3, 4 and 7; even those are inside each other's noise band.

Plus once a day, the image table: id, impressions, clicks, CTR, plays, playtime (copy the Ads Manager rows; the team
does the pooling). Paste both into the chat or `team/lessons.md`; the team turns them into the day's one change
(`diagnose-by-metric-then-change-one-thing`): the biggest funnel drop, one guess, one fix, shipped as a bug-fix build.

## 5. The promotional video (the game page video, used by the ad checkbox)

**What Roblox requires** (thumbnails page, 2026-11-30): real gameplay only, any camera angle; small brightness/contrast
changes; the game's logo; highlight cuts; in-game UI text; **music from Roblox's catalog**. Rejected: anything not in the
game, **graphics beyond what players see**, voice-over or narration, **music with lyrics**, **promotional text or
claims**. Free, **3 uploads a month (rejections count)**, reviewed, uploaded at Creator Dashboard > the game >
Configurations > Places > the place > **Videos**. **Not stated anywhere: file format, size, length, resolution**
(UNVERIFIED; working assumption MP4 H.264, 16:9, 30 fps, 1280 x 720 or 1920 x 1080, under 30 s: read the upload dialog).
Whether the video plays with sound on Home or in a sponsored tile is not stated: **it must read with the sound off.**

**Storyboard, 24 seconds, real gameplay only, HUD on (the HUD is in-game UI text, allowed), the default boy:**

| Time | Shot | What is seen | Sound |
|---|---|---|---|
| 0.0-2.5 | Punch at the bag | Ring closes, one tap, three jabs, PERFECT; Power ticks up | The huss huss huss recording on the jabs |
| 2.5-5.0 | Into a zone | The boy runs through the zone 1 gate; the zone card names Brick Meadow | Lane music, footsteps |
| 5.0-10.0 | The fight | Boss wind-up, the hold bar, a counter, PERFECT, the boss flops | Hits, the perfect sting |
| 10.0-14.0 | Carry home | The boss on the boy's head, the Rolling Log rolling past | Carry and log sounds |
| 14.0-17.5 | Place it | The boss lands on a pad; cash appears and is collected | Cash sound |
| 17.5-21.5 | Montage | Six bosses, about 0.6 s each, one per zone (Chomp Frog, Snap Scorpion, Bit Shark, Frost Byte, Ember Drake, Star Golem) | Music, a huss on each cut |
| 21.5-24.0 | End card | The game icon and the HUSS FOR BOSSES wordmark (a logo overlay is allowed) | Last huss, music out |

**On-screen words:** only the game's own UI and the end-card wordmark. No "play now", no "36 bosses", no "best": a
promotional line can get the video rejected.

**Sound, under the licence rule:** the huss recordings are the manager's own, uploaded by the group
(`assets.md`: `a_huss4_full_levelled.wav`, `a_huss1.wav`; source files in `assets-src/audio/`, the three-huss
`f_group1_no_breath.wav`); the effects are the team's uploads; the music is the two free Creator Store tracks the game
uses (`assets.md`: "Just A Normal Day Underscore B" 9046515443 and "In A Pickle Underscore C" 9046513297, APM, catalog).
The rules allow catalog music; the audio-specialist confirms both are instrumental (no lyrics) before the cut. The
music files are not on disk and must not be ripped: they reach the video only by recording the game's own output.

**Three ways to make it:**

| | A. ffmpeg screen capture by the orchestrator (recommended) | B. OBS by the manager | C. Higgsfield image-to-video on the stills |
|---|---|---|---|
| How | ffmpeg's `gdigrab` records the Studio viewport region at 30 fps (a real video, not bursts) while the photo helper plays each shot; ffmpeg cuts and joins them | The manager records the same scripted shots in OBS | A generator animates the thumbnails |
| Pixels | Native: about 985 x 554 today; **1600+ wide if the manager maximises Studio and closes the side panels** | Same window, OBS scaling | Up to the model |
| Sound | The game's own sound, if the manager routes Studio's output to the installed **VB-Audio Virtual Cable** for the session (ffmpeg then records "CABLE Output"); otherwise silent capture and a bed of the team's own huss and effect files (no music) | Desktop audio, simplest | None of the game's |
| Manager's time | 5 minutes (audio routing, then undo) + watching the cut | 20 to 30 minutes | None |
| Rules | Real gameplay: passes | Passes | **Fails**: generated motion is "graphics beyond what players see" and not real gameplay. Cost unknown and above the 1.99 credits. Fit only for social posts, and even then it shows things the game doesn't |
| Risk | `gdigrab` can record black from some GPU windows: test 2 seconds first (UNVERIFIED on this machine; ffmpeg has `gdigrab` and `dshow` and sees the cable, checked today) | Manager time; timing by hand | Rejection |

**Recommendation: A**, with B as the fallback if the test clip is black.
Steps and owners:
1. **Scripter (sonnet):** a `video` mode in the Studio-only photo helper: HUD **on**, CoreGui player list and player name tags
   **off**, the boy, scripted moves for each storyboard shot (the walk with `Humanoid:MoveTo`, the fight with
   `AutoRelease = perfect`, the carry walk past the log, the placement, the montage camera on each boss), one shot per
   `HFB_PhotoVariant`. Checks in `studio/checks/PhotoMode*.lua`. Removed by `RemovePhotoMode.lua` like the rest.
2. **Manager:** maximise Studio and close the side panels for the session; route Studio's output to "CABLE Input" in
   Windows' volume mixer (a system setting, so it is the manager's), and route it back after.
3. **Orchestrator** (holds `computer`, then `studio`): a 2-second test clip, then each shot 2 or 3 takes:
   `ffmpeg -f gdigrab -framerate 30 -offset_x X -offset_y Y -video_size WxH -draw_mouse 0 -i desktop -f dshow -i audio="CABLE Output (VB-Audio Virtual Cable)" -t 8 -c:v libx264 -crf 16 -pix_fmt yuv420p -c:a aac shot1.mp4`
   then trim, join with hard cuts, scale to 1280 x 720 (or 1920 x 1080 if captured 1600+ wide) with lanczos, end card
   2.5 s from the icon and wordmark, `loudnorm` to about -14 LUFS, `-movflags +faststart`. Files in
   `assets-src/page/video/` (raw takes gitignored like other raw video).
4. **Art-director:** the end card in FigCraft; the Look check on the cut. **Audio-specialist:** levels and the no-lyrics check.
5. **Manager:** watches it, approves, uploads it under Videos (one of the 3 monthly uploads), waits for review, then ticks
   "Include your game details page video" in both campaigns. If review is not back by the start, start without it and
   add it later (edit, not pause).

## 6. Before any money is spent (the manager's checklist)

| # | Check | Who | Done |
|---|---|---|---|
| 1 | The release build published (save v6 in it, `RemoveBaseExamples.lua`, `RemovePhotoMode.lua`, `HFB_` attributes cleared: `release-readiness.md` section 2) | team prepares, manager publishes | |
| 2 | The two-device check passed on real phones (`two-device-checklist.md`), above all first join, the tutorial, saving, a purchase | manager | |
| 3 | Description pasted, content questionnaire submitted (`release-page-text.md`), genre set | manager | |
| 4 | Icon and thumbnails uploaded **and through moderation** (not "pending"); 2 or more thumbnails active for Home | manager (or the main session on the manager's word) | |
| 5 | The 7 new ad images made and passed the Look check; the 16 uploaded to Ads Manager's asset library and approved (allow 24 to 48 hours) | team, then manager | |
| 6 | **Roblox's Advertising Standards read by a person** (https://en.help.roblox.com/hc/en-us/articles/13722260778260; it refuses automated access). Look for: what it says about **depictions of fighting or violence** (our images are cartoon punching of block creatures: no blood, no weapons, no harm to people); **text claims** (only "HUSS HUSS HUSS!" and "36 BOSSES", which is true); rules for ads that **reach young players** (no pressure to buy, no Robux or prizes, nothing scary); **personal information** (no username on any image or in the video); rules on AI-improved images. Tell the team anything that touches an image | manager | |
| 7 | **Analytics arriving:** join the live game once with a fresh account; in Creator Hub use **View Events** to see `Joined`, `OnBagPad`, `FirstHuss` arrive; then one `FightEnd` and one `SessionEnd` | manager (10 min) | |
| 8 | Kids and Select requirements, only for Campaign A: creator verification, 2-Step Verification, the label (Minimal or Mild expected), the fee or a Plus/Premium subscription held 2 months (Publish Settings > Manage Audience) | manager | |
| 9 | Ad credits bought (cannot be undone), group Ad Manager permission set, both campaigns reviewed, schedule set (section 2) | manager | |
| 10 | Someone can watch for 48 hours from the start (bugs ship as bug-fix builds at any time) | team + manager | |

**Kill switch (pause both campaigns on day 1 if any of these happens; pausing restarts learning, which is the right
price here):**
- Any report of lost progress, a save that didn't load, or a rollback; or save errors in the server error report.
- A server error loop or crash (Developer Console > Server, or the error report), or players stuck at spawn.
- After 50+ `Joined`: fewer than half reach `FirstHuss` (strangers can't start the game).
- A purchase that charged and didn't give, or a purchase dialog that fails.
- An ad image or the page is rejected or moderated: pause, fix, resubmit.

**Not a reason to pause:** a high cost per play or a low CTR on day 1 (the learning period), or one weak image (switch it
off instead).

## 7. Questions only the manager can answer (each has a default)

| # | Question | Default if no answer |
|---|---|---|
| Q1 | "Engagement" is not a goal in the docs. What goals does your form list? Is the game set up for Kids and Select (verification, 2-Step, the fee or Plus/Premium for 2 months)? | $10 goes to **Qualify for Kids and Select** if offered and set up; Engagement if the form has it instead; if neither, **one Plays campaign at $15** |
| Q2 | $15 or $16 a day? | **$15** ($10 + $5 as you itemised) |
| Q3 | The image test lives in the $5 Plays campaign, so it reads slowly. Flip to $10 Plays and $5 Kids and Select, or keep your split? | **Keep your split** ($10 / $5); the grid is read pooled |
| Q4 | Where: English-speaking countries, or everywhere? | **US, CA, UK, AU, NZ, IE** (the game's text is English only) |
| Q5 | Build P1 (the funnel split by campaign through launch data) before publishing? | **No**; compare campaigns in Ads Manager instead |

## Board and repos
- New in **ro-team**: `vault/roblox-docs/ads-manager-campaigns.md` (digest, 2026-11-30); a pointer line in
  `vault/roblox-docs/discovery-thumbnails-referrals-ads.md`.
- New in **huss-for-bosses**: this file; the ads steps in `team/manager-todo.md` ("Ad campaign 1").
- Tasks for the orchestrator to launch: the scripter's helper options (zone and creature for the fight shot; the
  `video` mode), the seven captures and their layout, the one 1-credit Seedream pass on C1-0, the video capture and cut,
  the art-director's Look check, the audio-specialist's no-lyrics check. All `UNVERIFIED` until someone has looked on screen.
- The two patterns above still say "Engagement goal" and "up to 10 thumbnails": a note for the curator
  (`/curate`), not changed here.

## The manager's budget answer (2026-11-30)
Verbatim: "10 to engagement 6 on ads. whatever engagement means. on reddit everyone says engagement. maybe they mean qualify for kids select. so that one."
So: **$16 a day**. Campaign A, goal Qualify for Kids and Select: $10 a day. Campaign B, goal Plays: $6 a day (the plan above says $5: read $6; four days is about $64 in all). Q1, Q2 and Q3 are answered by this; where the plan says $15 a day, read $16.

## Reading the results (the manager, 2026-12-01)
"note that after ads are running for a few days i'll ask the agent team to use computer use and check the results themselves. maybe i'll ask for tips each day on the stuff."
So: when asked, the main session opens Ads Manager and the experience's Analytics in the manager's Chrome (read only: no campaign, budget or creative is changed without the manager's word), fills the daily table in section 4, and answers with: what the numbers say, the one weakest stat, one change to try, and what not to conclude yet. A daily "tips" ask gets the same short form. Day 1 is the learning period: judge from days 2 and 3.

## Advertising Standards read (2026-12-01; the manager pasted the page; digest: `vault/roblox-docs/advertising-standards.md`)
Checked against it by the orchestrator: the three thumbnails, ad-1-fight, ad-2-base, ad-3-punch, the icon, promo video v6, the description and the promo line.
- OK: no free-Robux or reward claims, no prices, no "only/just", no "buy" wording, no links or QR codes, English only, no real faces, no personal data; cartoon voxel fighting with no blood or gore; nothing on AI-improved images in the standards.
- To watch: (1) the video's music licence is the manager's to confirm (IP rule); (2) the video's bag shot shows the game's own HUD with the HUSS button: gameplay footage, not a fake button, but the rule against imitating system UI is why no ad IMAGE should carry a button; (3) avoid any line implying the game makes the player strong or popular in real life ("grow your Power" is the game's stat, fine); (4) animal-shaped bosses are punched: keep ad frames on the boss fighting back or the win pose, not a boss cowering.
- Not answered by the page: how the under-13 "rated Teen / PEGI 12 or equivalent" limit treats a Roblox experience whose regional IARC ratings vary (ours: Roblox Mild, ESRB E10+, PEGI 3, USK 12). Ads Manager's own audience settings decide who is shown the ad.
