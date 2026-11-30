# Huss for Bosses: release page text (title, description, group text, questionnaire, Saturday event card)

Written 2026-11-30 by live-ops. Text only: nothing was pasted, submitted, created or published, `src/` and Studio were not
touched, no locks, no commit. For: the manager, who pastes and submits (steps in `manager-todo.md`, section "Release page text").

Replaces the text parts of `pack/game-page/game-page.md` (Description, Group description, Maturity answers). The pack file
stays as the record of what was approved on 2026-11-25; this file is what to paste now. The art side is
`requirements/release-art.md`.

Sources: `pack/game-page/game-page.md`, `pack/brief.md`, `decisions.md` (F8, M6, the manager's 2026-11-30 messages),
`handoff-m6.md`, `requirements/release-art.md` section 6, `requirements/next-update-options.md` (the game-designer's options;
**a recommendation, not a decision**), `src/.../Skins/brickbrawl/Names.lua` (real names), and the code listed per item in
section 4. Docs digests: `vault/roblox-docs/game-page-icon-description-genre-maturity-audience.md` (checked 2026-11-24, 6 days
old; its own note says re-check before any launch, and the questionnaire page "changed recently"),
`paid-random-items-policy.md` (checked 2026-11-25), `experience-events.md` and `experience-events-and-update-announcements.md`
(both 2026-11-30). **I did not re-read the live Roblox pages today** (no fetch was run for this task): the limits and question
wording below are from those digests and are marked UNVERIFIED where the page itself should be looked at.

---

## 1. Title

**Keep `Huss for Bosses`.** The manager decided it on 2026-11-25 ("title line 1, no subtitle"). The pack's rules for it, all
still true:
- No subtitle, no bracket tags. A tag such as `[UPDATE]` may be added only after a real update, never at launch (and not on
  Saturday unless the update is live).
- Nothing in it promises Robux, a reward or a ranking.
- Nothing in the title breaks a Roblox rule that I can find: it is the game's own name, with no other game's name in it, and
  after F8 it never promised stealing (the other two candidate titles, "Punch & Steal" and "Punch, Carry, Steal", are dead).
- `UNVERIFIED`: the title length limit is not in any digest. The title is 16 characters, so it fits any plausible limit.

## 2. Description

Roblox's limits (digest, "experimental" descriptions page): about 1,000 characters, aim under 950; the first ~160 show in
search and on mobile before "more"; no hashtags; do not list controls; no content unsuitable for all ages. Order follows the
page's suggestion: hook, loop and selling points, then extras.

The manager's idea comes first, in the manager's order (punch, huss huss huss, grow Power, fight zone bosses, carry home, they
earn, upgrade, rebirth); what is real now comes after it as one line each. Paste this (**931 characters; the first line is 122**):

```
Huss for Bosses: punch the bag, huss huss huss, and grow your Power. Beat voxel bosses, carry them home and let them earn!

PUNCH: Tap as the ring closes to throw three punches at your bag. Every hit builds Power.
FIGHT: Run the lane through 6 zones and beat 36 voxel bosses. Stronger ones are harder and earn more.
CARRY: Lift your boss and get it home past each zone's hazard.
EARN: Place bosses on your base to earn cash, even while you are away. Upgrade them or sell them.
EVENTS: Titans and Rare Rushes show up in the zones. Carry a Titan home and it earns extra.
PETS: Pets follow you and give bonuses.
DAILY: Claim a reward each day. Day 7 gives Champ Roo, a boxing kangaroo.
REBIRTH: Start over stronger, with more room for bosses.

Plays on phone, tablet, PC and gamepad.
Sells optional passes and items, including pets and a Lucky Boss Spin with random results. All outcomes and odds are shown in the game before you buy.
```

**Optional variant, "new update every Saturday" (switch on only once the manager has decided the Saturday slot is kept).**
Put this line right under the hook (the digest's suggested place for "an optional short update line"), and to stay under 950
drop the "Plays on phone, tablet, PC and gamepad." line (devices are an "extras" item in the digest):

```
A new update every Saturday.
```

Result: 921 characters. Do not use it for one update: the line promises every week, and the team's own cautions say a weekly
pace can burn the team out (`visible-live-ops-event-cadence.md`; `next-update-options.md` section 4, "On a weekly slot").
If the slot is kept every other week, write "A new update every other Saturday." (the digest wants the schedule to be true).

**Why each line is true now** (code or record; nothing is claimed that is not in this table):

| Line | What the game does | Where |
|---|---|---|
| Punch the bag, huss huss huss, three punches, ring | One timed tap launches three jabs to the manager's recording; hits build Power | `pack/brief.md` system 1; `CLAUDE.md` "The game" |
| 6 zones | Brick Meadow, Sand Blocks, Pirate Plates, Ice Blocks, Lava Bricks, Space Baseplate | `Skins/brickbrawl/Names.lua` `zones` |
| 36 voxel bosses | 6 zones x 6 tiers, all modelled, 0 stand-ins (Bag Brute and Champ Roo are extra, so "36" stays true) | `Names.lua` `creatures`; `handoff-m6.md` row 26 |
| Stronger ones are harder and earn more | Power bands, tier income | brief systems 3, 4 |
| Hazard per zone | Rolling Log, Tumble Cactus, Swinging Anchor, Sliding Ice Block, Lava Burst Row, Orbit Meteor | `Names.lua` `hazards` |
| Earn cash, even while you are away; upgrade; sell | Offline cash (capped at 2 hours a pad); upgrade; SELL on a placed boss | `Config/Offline.lua`; `handoff-m6.md` row 16 |
| Titans and Rare Rushes | Titan: a giant boss, 5 minutes, once per player, earns 5x when placed. Rare Rush: 3 minutes, bigger bosses show up more | `Config/Events.lua` |
| Pets follow you and give bonuses | Seven pets, up to three follow; each gives a bonus | `Config/Pets.lua` |
| Daily reward, day 7 gives Champ Roo | 7-card daily track, card 7 grants Champ Roo | `Config/Rewards.lua`; `handoff-m6.md` row 11 |
| Rebirth: stronger, more room | Bag Power x2, income x1.5, one more spot per rebirth | `next-update-options.md` section 1 (from `Config/Rebirth.lua`) |
| Devices | Phone, tablet, PC, gamepad all work (pack line, kept) | `pack/brief.md` "Devices"; `docs/controls.md` |
| Passes and items, pets, Lucky Boss Spin | Passes (all seven pets are passes), cash packs, the Starter Pack, Lucky Boss Spin x1/x3/x10 | `Names.lua` `products` |
| Odds shown before you buy | The Spin screen builds its six odds columns first; its Buy and Spin buttons stay greyed unless all six were listed and total 100 | `Ui/Spin.lua` lines 100-158 |

**Left out on purpose:** stealing, lock, shield, attacking items (F8); the group-join and invite rewards (the group reward is
off on the live game by default, and a reward for joining a group or inviting friends is not something Roblox's pages allow or
forbid, so the page does not advertise it: `social-rewards-policy.md`, Q-M5-R1); any price, Robux amount, "free", timer or
"#1"; the pet prices; what Titans or events pay beyond "earns extra" (the numbers may be tuned); anything about Saturday
before the update is live. Pets are described as "give bonuses" and the last line says pets are sold, so the page does not
imply they are free.

**Check before pasting:** (1) the line "Plays on phone, tablet, PC and gamepad" is the pack's claim and was not looked at on a
real console or phone in the records I read (the two-device checklist is not run): keep it only if the manager is content; the
variant above drops it anyway. (2) The first 160 characters are the hook line plus the start of PUNCH: the hook carries the
search words (punch, bosses, voxel, Power, carry, earn).

## 3. Group description

Group is Huss for Bosses, community id 432262304. Paste:

```
Home of Huss for Bosses: punch the bag, beat voxel bosses, carry them home and fill your base with bosses that earn cash. Updates and news are posted here.
```

155 characters. It keeps the pack's closing ("Updates and news are posted here"), drops "steal from your friends", and promises no
Robux, reward or release date. `UNVERIFIED`: the group description limit (not in the digests; the text is short). Only post
"updates and news" if someone will: if the group wall stays empty, cut the last sentence.

## 4. Maturity questionnaire: what changed

The manager submits these (Creator Dashboard > the experience > Publish settings > Content rating, per the digest; the page's
wording may have moved: `UNVERIFIED`, read the form). The pack's own rule stands: answer by what the game does, because a
mismatch can get the label replaced. I read the code, not the live questionnaire, so each answer says how sure I am.

| # | Question | Pack answer (2026-11-25) | Answer now | Changed? | Reason and reference |
|---|---|---|---|---|---|
| 1 | **Paid item trading** | Open: "the manager answers, not settled by the docs"; it rested on stealing | **No** | Yes, settled by F8 | The game has no trading, gifting, marketplace or any route that moves an item from one player to another. Stealing, the lock and the shield were removed (F8, `requirements/m3-no-stealing.md`, `decisions.md` M3-F8). Reading `src/` for `steal`, `thief`, `shield`, `trade`, `gift`: no live code; the only leftovers are two lines in `Data/Migrations.lua` that clear an old `shieldReadyAt` field. `Shared/Net.lua` has no remote that targets another player's items. A bought boss (Starter Pack Ram, spin boss) can only be placed, carried, upgraded, or **sold back to the game for cash** (`handoff-m6.md` row 16), which is not a trade between players. The code never calls `IsPaidItemTradingAllowed`, and with no transfer route it has nothing to gate. **Sure: high on the code.** The one residual doubt: the docs do not define "trade" (`paid-random-items-policy.md`), but there is no player-to-player transfer for it to cover. |
| 2 | **Paid random items** | Yes | **Yes** (unchanged) | No, but say exactly what it is | Lucky Boss Spin, sold as three developer products (x1, x3, x10 tickets: `Config/Shop.lua` `SPIN_TICKETS`; `Names.lua` `products`). A ticket spent on a zone the player has beaten gives one boss of that zone, tier by a fixed table: Common 40%, Uncommon 28%, Rare 17%, Epic 10%, Legendary 4%, Mythic 1% = 100% (`Shared/SpinTable.lua`; `Systems/Spin.lua`). The server rolls from the same table the screen prints. Every outcome is a boss: no result where the payment is lost. No pass, pet or boost changes the odds (SpinTable header). A player who is restricted (`ArePaidRandomItemsRestricted`, or no answer in 10 s, or a failed call counts as restricted: `Config/Policy.lua`, `Systems/Policy.lua`) cannot buy tickets or spin: the card, the screen and the three products are hidden (`Controllers/Spin.lua` `available()`, `Controllers/Shop.lua` line 270; `Ui/Shop.lua`). **Sure: high on the code. `UNVERIFIED` on screen:** nobody has looked at the odds screen or the hidden-for-restricted path (G3 and the Friction review did not run: `handoff-m6.md`), and `Policy` was only tested with the hooks, not with a real restricted account. Policy pages change: re-read the page before launch. |
| 3 | **Paid random items: other things that could count** | not asked | **Nothing else** | New check | Cash packs buy a fixed amount of cash (`Config/Shop.lua` `PACKS`); the Starter Pack is fixed ($5,000 and a zone 1 Epic); passes and pets are fixed benefits. Rare Rush, Titan, and roaming bosses are random but free (no Robux or bought currency in them). Cash bought with Robux is not spent on any random result: the spin takes tickets, not cash. I grepped `Systems/` for random calls: events, roaming and the spin only. **Sure: high.** |
| 4 | **Violence** | Yes, mild / unrealistic, repeated; the reason named a stunned thief | **Yes, mild / unrealistic, repeated** | Answer same, reason rewritten | Cartoon punching of cube creatures, which flop and are carried home; creatures strike the player (hearts, knock-back, a glass-style sound, not injury). No other player can be punched (no PvP since F8, no thief to stun). Nobody dies, no bodies, no realistic harm. The M6 hit-weight work (heavier hits for bigger bosses) is shake and sound, not realism (`handoff-m6.md` row 19). **Sure: medium-high**: nobody has looked at the heavy-hit effects on screen (`UNVERIFIED`); if the manager sees anything that looks like realistic harm, answer moderate. |
| 5 | Blood / Fear / Crude humor / Language / Romance / Alcohol / Sensitive issues / Gambling | none | **none** | No | Nothing added. Gambling: the spin is a paid random item (row 2), has no casino imagery and is not "unplayable gambling" (nothing is cashed out). The M6 map has a voxel skull panel on the zone 3 gate (`handoff-m6.md` row 4): a block skull on a pirate gate, cartoon, no blood. Answer none, but **the manager should look at it on screen** since the questionnaire's fear question is the one it could touch. `UNVERIFIED`. |
| 6 | Social hangout / free-form creation / media sharing / feeds / content from other games / generative AI | all no | **all no** | No | Eight base plots in a shared hub, with Roblox's own chat; no hangout features, no building, no media, no feed, no AI chat. The invite reward card is a rewards feature, not a social space (not checked against the code line by line). |

Also unchanged: Kids and Select (the manager pays or advertises, the pack's plan), the genre (Simulation, subgenre
`UNVERIFIED`: read the subgenre names on the genre page; genre can be changed only once every three months), and the
expected label (Minimal or Mild; Roblox assigns it, never promised on the page).

**Mark as unsure, manager to look:** row 4 (heavy hits), row 5 (skull panel), and the real restricted-account path in row 2.
Rows 1 and 3 I am confident in from the code.

## 5. Saturday 2026-12-05: the Experience Event card

Facts (digests, 2026-11-30): fields are an optional thumbnail, category, **title**, **subtitle**, optional description, start
and end date and time, the place, public or private; no character limits are stated (`UNVERIFIED`: the form's own limits); up
to 10 live or upcoming events; **Notify Me** is Roblox's button and sends an inbox notice when the event **starts**, so the
update must be live before that minute; the picture is `release-art.md` D8 ("???", no other text). An event is a promise:
"a teaser for an update promises that update on that date." The card text must describe something that is true by Saturday.

**What the update is is not decided.** The game-designer's recommendation (`next-update-options.md` section 4) is "The Giant":
a giant boss walks into zone 1 every hour for 10 minutes, anyone can fight it, the first win gives it to your crate, run
from Saturday to Sunday 13 December. Nothing in it is built or agreed. So each piece below has a pattern, a version for that
recommendation (use only if the manager picks it), and a placeholder.

**Title pattern.** Name the kind of thing in the game's own words, hide the thing itself, no "free", no rewards, no
Robux, no "new" in the title unless true:

| Version | Title | Subtitle |
|---|---|---|
| Pattern | `{KIND IN CAPS} IS COMING` or `{THEME} + {KIND}` | `Something {adjective} {verb} on Saturday.` |
| If "The Giant" is picked (designer's draft) | `THE GIANT + BOSS HOURS` | `Something huge wakes up on Saturday.` |
| Generic fallback, true for any update that is a boss, event or zone | `A NEW BOSS EVENT IS COMING` (change BOSS to ZONE if the update is a zone, to PETS if pets) | `Press Notify Me. It starts Saturday.` |
| Placeholder, update not decided | `{KIND} IS COMING` | `{one teasing line, no reward, no number}` |

**Description before the update goes live.** The designer's draft is `???`. The docs say an event's description should
portray it accurately, and `???` says nothing. Preferred, because it is still a mystery and still accurate:

```
A new update lands on Saturday 5 December. Press Notify Me and we will tell you when it starts.
```

Use `???` instead only if the manager wants the picture, title and description all hidden (it matches their reference
screenshot); the picture already carries the "???".

**The text to swap in once the update is live** (edit the event's description; do not edit it if it was submitted for
featuring, which a 5-day lead time does not allow anyway). The pattern is: one line of what it is, one line of where, the
real end date only if it ends.

```
{What it is, in one line.} {Where to find it.} {Ends {date}, only if it really ends.}
```

For "The Giant", only if built exactly like the draft:

```
Every hour a giant boss walks into Zone 1 for 10 minutes. Anyone can fight it, at any Power. Beat it and take it home. Ends Sunday 13 December.
```

Update announcement (the older 60-character form, at most one every three days, specific): `New: a giant boss every hour. Beat it, keep it!` (47). Use only for the Giant, and only if "keep it" is true when it ships. Placeholder: `New: {what}. {the verb the player does}!`

**Time:** the designer's default is Saturday 14:00 UTC (9:00 AM US Eastern), a draft, not a decision. Whatever is picked, keep it.
**Honesty checks before creating the card:** the end date is the real end; the update is live before the event's start minute;
nothing on the card is sold or priced; the Titan or giant shown is one the player really meets. Create the card as soon as the
game is public so Notify Me collects sign-ups. If launch week turns up a save or tutorial fault and Saturday's update slips,
change the event's date; do not leave a card that promises a date that will not hold.

## 6. Diff table: old line from the pack, new line, why

| Where | Old (pack, 2026-11-25) | New | Why |
|---|---|---|---|
| Title | `Huss for Bosses` | same | Decided; no rule broken. Lines 2 and 3 of the pack's table ("Punch & Steal", "Punch, Carry, Steal") are dead after F8 |
| Hook | "Huss for Bosses: a punch-and-steal boss collecting game. Time your huss huss huss punches to power up, beat voxel bosses, carry them home and guard your base!" | "Huss for Bosses: punch the bag, huss huss huss, and grow your Power. Beat voxel bosses, carry them home and let them earn!" | "punch-and-steal" and "guard your base" are F8-removed; the new hook is the manager's own idea in order |
| PUNCH | "Tap as the ring closes to launch a three-punch combo on your bag. Every hit builds Power." | "Tap as the ring closes to throw three punches at your bag. Every hit builds Power." | Plainer; "combo" was a bug-prone word (the pack already reworded it once). Same meaning |
| FIGHT | "Run down the lane through 6 zones and out-punch 36 bosses. Stronger bosses are harder to beat and earn more." | "Run the lane through 6 zones and beat 36 voxel bosses. Stronger ones are harder and earn more." | Shorter for the 950 limit; adds "voxel" (a search word) |
| CARRY | "Lift your boss and dodge each zone's hazard on the way home." | "Lift your boss and get it home past each zone's hazard." | Same fact, shorter |
| EARN | "Place bosses at your base to earn cash, even while you are away. Upgrade them, then buy Punch Strength and Punch Speed." | "Place bosses on your base to earn cash, even while you are away. Upgrade them or sell them." | Adds selling (it exists: N12); drops the stat names to save space |
| STEAL | "Sneak into other bases and carry off their bosses. Punch thieves to get yours back, and raise your lock shield before you leave." | removed | F8: no stealing, lock or shield anywhere |
| (new) EVENTS | none ("no events ... because version 1 has none") | "Titans and Rare Rushes show up in the zones. Carry a Titan home and it earns extra." | Both exist (`Config/Events.lua`) |
| (new) PETS | none ("no pets") | "Pets follow you and give bonuses." | Seven pets exist (`Config/Pets.lua`) |
| (new) DAILY | none | "Claim a reward each day. Day 7 gives Champ Roo, a boxing kangaroo." | Daily track and Champ Roo exist (`Config/Rewards.lua`; M6) |
| REBIRTH | "Start over stronger, with more room for bosses." | same | Still true |
| Devices | "Plays on phone, tablet, PC and gamepad." | same (dropped in the Saturday variant to save space) | Kept; claim not seen on a real device |
| Paid line | "Sells optional passes and items, including a Lucky Boss Spin with random results. All outcomes and odds are shown in the game before you buy." | "... optional passes and items, including pets and a Lucky Boss Spin ..." | Pets are sold as passes; say so. The odds claim is true (`Ui/Spin.lua`) |
| Update line | none | optional "A new update every Saturday." | Variant only, off until the manager decides the slot |
| Group description | "Home of Huss for Bosses: punch the bag, beat the bosses, carry them home, and steal from your friends. Updates and news are posted here." | "Home of Huss for Bosses: punch the bag, beat voxel bosses, carry them home and fill your base with bosses that earn cash. Updates and news are posted here." | "steal from your friends" removed (F8) |
| Questionnaire: paid item trading | Open question resting on stolen bosses and `IsPaidItemTradingAllowed` | No | No steal, no trade, no gift: nothing moves between players |
| Questionnaire: violence reason | "a punched thief is stunned for 1.5 seconds" | Cartoon punching of cube creatures; creatures strike the player; no PvP | The thief is gone |
| Questionnaire: paid random items | Yes, "Lucky Boss Spin ... bought with Robux and gives a random boss" | Yes, with exact odds, tickets and restricted-player behaviour | Same answer; now stated from the code |
| Pack text "No ... pets, events or leaderboards, because version 1 has none" | said so | no longer true for pets and events (still no leaderboard, no quests, no codes, no trading) | M3-M6 added them |

## Not confirmed

- The live Roblox pages (description limits, the questionnaire's current questions, event form limits) were not re-read today.
- Nobody has looked at the odds screen, the hidden spin for a restricted account, the heavy-hit effects or the zone 3 skull
  panel on screen; no restricted real account has been tested.
- The Saturday update, its event time and whether the weekly slot is kept are undecided.
- Where the description, questionnaire and group description fields sit in the Creator Dashboard (steps in `manager-todo.md`
  use the digest's paths and say where the wording was unclear).
