# M5 contract (M5-C-1, tech-lead, 2026-11-28)

The contract in code for all of M5 (plan `m5-plan.md`, W0 row M5-C-1). Numbers: `m5-design.md` (**D**), verbatim.
Spec: the manager's G1-G16, P1-P6 (`decisions.md`, 2026-11-28). Format as `m3-feedback-contract.md`. After this wave
`Net.lua`, `Ids.lua`, `Config/init.lua`, `TestHooks.lua`, `Schema.lua`, `Migrations.lua`, `Main.*` belong to the wave
gate agent (plan, hot-file table): a task that needs a change there lists it in its report.

## 0. Save shape (FIRST: v3 -> v4)

Schema version **3 -> 4**. One migration step `v3 -> v4` (`Migrations.steps[3]`): add every key below at its default,
then the three seeds in the last table. Nothing a player owns changes. Every new key is **protected** (written only with
its owner's claim, `Schema.CLAIMS`) and **kept through rebirth** (`Config.Rebirth.KEPT`; D 4.2 "kept through rebirth";
the Rebirth check asserts RESET + KEPT name every key once). None is in `Schema.PUBLIC`: each reaches its owner's client
through its own family's State remote (section 1).

| Key | Type / default | Claim (writer) | Validation (`Schema.validate`) | D |
|---|---|---|---|---|
| `daily` | `{ lastDay = 0, nextIndex = 1, weeks = 0 }` | `Rewards` | table; `lastDay` int >= 0 (UTC day number `floor(os.time() / 86400)` of the last claim, 0 = never); `nextIndex` int 1..7 (`#Config.Rewards.DAILY`); `weeks` int >= 0 | 4.2 |
| `boosts` | `{}` = `{ [timedKey] = expiry }` | `Boosts` | table; every key in `Config.Boosts.TIMED`; every value a number >= 0 (unix seconds, `os.time()`); expiry - now <= `TIMED_CAP_S` is enforced at the write, not on load (a clock step must not refuse a record) | 4.1 |
| `groupRewarded` | `false` | `Rewards` | boolean | 5.2 |
| `referredBy` | `0` | `Rewards` | int >= 0 (the inviter's user id from `GetJoinData().ReferredByPlayerId`, set once on the first ever join; 0 = none; never the player's own id) | 5.3 |
| `referralWelcomed` | `false` | `Rewards` | boolean (the invitee's $500 + 2x Power gift given) | 5.3 |
| `referralDone` | `false` | `Rewards` | boolean (this invitee's credit has been written for the inviter: same server or the inbox) | 5.3 |
| `invites` | `{ total = 0, day = 0, today = 0, lastAt = 0 }` | `Rewards` | table; `total`, `today` ints >= 0; `day` int >= 0 (UTC day of `today`); `lastAt` number >= 0 (unix, last credit; the 60 s gap) | 5.3 |
| `tutorialStep` | `0` | `Tutorial` | int 0..14 (`#Config.Tutorial.STEPS`; 0 = not started) | 8 |
| `tutorialDone` | `false` | `Tutorial` | boolean (finished or skipped; the T14 reward is granted in the same write that sets it, so "once" needs no other key) | 8 |
| `welcomePadCash` | `false` | `Tutorial` | boolean (the first pad's $25 given; written by `Systems/Base` with the `Tutorial` claim, T-1) | 8 T9 |
| `zonesSeen` | `{}` | `Zones` | array of distinct ints 1..6 (the first-time zone card, D 7) | 7 |

**Creature 37 (`z1_t0`, the punching-bag boss) in saved data:** `bosses[i].creatureId` and `crate[i].creatureId` accept it
(`Ids.parseCreature("z1_t0")` -> `1, 0`; `Schema.validate` already goes through `parseCreature`). A win adds its home zone
1 to `zonesBeaten` (unchanged rule, `Ids.homeZone`). The day 7 Epic and the invite gifts save nothing new (a boss entry
and cash). The 19 onboarding funnel marks keep riding on `flags[name]` (keys up to 40 characters; every name fits).

**Migration seeds (v3 -> v4), TEAM CALL M5-C1-4:**
| Seed | Rule | Why |
|---|---|---|
| tutorial | `flags.FirstBossPlaced == true` -> `tutorialDone = true`, `tutorialStep = 14` | D 8: "players whose save already has FirstBossPlaced (everyone from before M5) never see it" (the manager's own save) |
| pad cash | same condition -> `welcomePadCash = true` | the $25 is a first-pad welcome; an old player's first pad is long placed |
| zones | `zonesSeen = copy(zonesBeaten)` | a zone whose boss was beaten was walked into; its "NEW ZONE!" card would be wrong |

`daily`, `boosts`, `groupRewarded`, the referral keys and `invites` start at their defaults for everyone (a v3 player
gets day 1 on their first M5 claim, can still claim the group reward once, and was never referred: `referredBy` is set
only on a first ever join).

Rebirth: all eleven keys KEPT. Claims: `Rewards` = daily, groupRewarded, referredBy, referralWelcomed, referralDone,
invites; `Boosts` = boosts; `Tutorial` = tutorialStep, tutorialDone, welcomePadCash; `Zones` = zonesSeen.
Record size: about 300 bytes more per record (well under `Config.Data.RECORD_WARN_BYTES`).

## 1. Remotes (`Shared/Net.lua`; 17 families now, payload comment on every entry)
Every c2s entry has a rate and goes through `Net.onServerEvent`; its system's `VALIDATE[name]` checks the shape (type,
range, set) first, then the handler checks state, gaps, quotes and ownership. Reasons are short strings; the client shows
a toast from `Names.ui.rewards.reason*` / the usual reasons, never a server text.

| Remote | Dir | Rate | Payload | Server rules -> reason | Sender / handler |
|---|---|---|---|---|---|
| `Fight.Attack` (new) | s2c owner | | `{ fightId, seq, state = windup\|countered\|hit\|moved, windupAt, strikeAt, mode? }` (server times) | sent at slot open, 0.35 s before `windupAt` (D 1.5); again on each change of that attack; ~60 B, 2 per attack | F-1 sends; F-2 reads and emits `Controllers/FightEvents` |
| `Fight.State` (grows) | s2c | | `started` adds `attackMode`, `windupS` | | F-1 |
| `Fight.Heart` (grows) | s2c | | `why = 'hit'` (`Ids.HEART_WHY`; `stall`, `one` retire with F-1) | | F-1 |
| `Fight.Beat` (grows) | s2c | | `counter: boolean?` (damage already x `COUNTER_MULT`) | | F-1 |
| `Fight.Watch` (grows) | s2c near | | kind adds `windup`, `countered` (one per 0.3 s per boss, as now) | | F-1; F-4 plays |
| `Punch.Result` (grows) | s2c | | `counter: boolean?`; `why: 'hit'?` with `reason = 'cancelled'` | the strike cancels an open hold; **counter = the ordinary release judged on its stamp** (the existing `HOLD_SLACK_S` trust rule); nothing new c2s | F-1 |
| `Zones.Entered` (new) | s2c owner | | `{ zone, first, power, odds?, homeShare?, rush?, titan? }` | inward gate crossing, not carrying, not fighting, 20 s debounce per zone; first = not in `zonesSeen` (added in the same step, claim Zones); odds = live row (rush included); Starter never listed | Z-2 sends; ZC-1 reads |
| `Rewards.Quote` (new) | both | 2/s | c2s `{}`; s2c `{ quoteKey, expiresAt, day, index, claimable, cards[7], nextDayAt }` | quote on screen open, join, after a claim; valid `QUOTE_S` 300 | RU-1 asks; R-1 answers |
| `Rewards.Claim` | c2s | 2/s | `{ quoteKey }` | shape -> `bad`; quote live -> `stale` (+ new Quote); today > `daily.lastDay` -> `claimed`; not fight / carry / tutorial -> `state`; grant + `daily` in ONE write -> `save` | RU-1; R-1 |
| `Rewards.GroupClaim` | c2s | 1/s | `{}` | `groupRewarded` -> `once`; `CLAIM_GAP_S` 10 -> `wait`; `IsInGroupAsync` pcall -> `error`; false -> `notMember`; true -> grant + flag in ONE write | RU-1 (after `PromptJoinAsync` Joined/AlreadyMember or CLAIM); R-1 |
| `Rewards.GroupPromptReport` | c2s | 2/s | `{ stage, status? }` (`Ids.GROUP_PROMPT_*`) | analytics only (Group funnel), once per stage per session, never grants | RU-1; R-1 -> Analytics |
| `Rewards.InviteReport` | c2s | 2/s | `{ stage }` (`Ids.INVITE_STAGES`) | analytics only (Invite funnel); attribution is never the client's | RU-1; R-1 -> Analytics |
| `Rewards.State` | s2c owner | | `{ daily{index, claimable, lastDay, weeks, nextDayAt}, group{rewarded, cash, seconds}, invite{total, today, cap, cash, welcome}, autoOpen? }` | join and every change; drives the "!" (D 6) | R-1; RU-1 |
| `Rewards.Result` | s2c owner | | `{ action, ok, reason?, cash?, boost?, seconds?, uid?, creatureId?, friendUserId? }` | `action` in `Ids.REWARD_ACTIONS`; inviteCredit names the friend by user id (client shows the display name) | R-1; RU-1 |
| `Tutorial.State` | s2c owner | | `{ step, done, skippable, goal?, sub?, target{roamerId?, spotIndex?, uid?}? }` | join and every change | T-1; T-2 |
| `Tutorial.Advance` | c2s | 2/s | `{ step }` | int 1..14 -> `bad`; = current step -> `stale`; that row `doneBy = 'client'` (T12, T13, T14 only) -> `bad`; T12 needs the server to have seen Upgrades open; T14 = reward + `tutorialDone` in ONE write -> `save` | T-2; T-1 |
| `Tutorial.Skip` | c2s | 1/s | `{ confirmed = true }` | exactly true -> `bad`; step >= `SKIP_FROM` 5 -> `early`; done, no reward | T-2; T-1 |
| `Tutorial.Result` | s2c owner | | `{ action = advance\|skip, ok, reason?, step? }` | | T-1; T-2 |
| `Boosts.State` (new) | s2c owner | | `{ timed = { [key] = { endsAt, left } }, nowUnix }` (unix seconds) | join, grant, end (section 4) | **C-1 built it** (Systems/Boosts); RU-1 reads (HUD chip) |

- **Zone pop-up: no c2s remote.** The trigger is server-decided (`Zones.Entered`), because "first time" is a saved fact
  (`zonesSeen`) and the odds must be the live ones (Rare Rush). The client never reports entering a zone.
- **Analytics: no remotes.** `AnalyticsService` is server only; the two prompt reports above feed the steps the server
  cannot see.
- Budget (roblox-networking "rate x bytes x recipients"): Fight.Attack <= 0.2 KB per attack (plan budget), Entered once
  per gate crossing, Rewards/Tutorial/Boosts State only on change. All reliable (each is state the client must not miss).

## 2. Ids (`Shared/Ids.lua`)
- `Ids.CREATURES` = **37**: the 36 then `z1_t0` LAST (indices of the 36 unchanged). `Ids.ROLLABLE` = the 36 (rolls, spin,
  zone-card odds). `Ids.STARTER_CREATURE = "z1_t0"`, `isStarter`, `isRollable`, `RARITY_STARTER = "starter"`,
  `rarityOf(id)` ("starter" or `RARITY[tier]`). `parseCreature("z1_t0") -> 1, 0` (tier 0 for zone 1 only);
  `homeZone("z1_t0") = 1`. Zone 1's second anchor roamer: `Ids.roamer(1, "anchor", 2) = "z1_anchor2"`, parsed as
  `1, "anchor", 2` (`z<z>_anchor` unchanged).
- **Tier-0 call sites for M5-B-2** (they index 1..6 tier tables and must handle the Starter when `z1_t0` goes live):
  `Systems/Roam.lua:117` (speed/pause by tier: use `Zones.M5.ANCHORS[1][2].SPEED`), `Systems/Events.lua:367`,
  `Controllers/Audio.lua:713`, `Controllers/BossFx.lua:940`, `Controllers/BossVisuals.lua:373` (tag colour:
  `Tokens.colors.rarity.starter`), `Ui/BossPanel.lua:67`, `Ui/Confirm.lua:73`, `Ui/EventBanner.lua:360`. Nothing reaches
  them before B-2/Z-2 make the bag boss live.
- `HEART_WHY` += `hit`. `ATTACK_STATES` (windup, countered, hit, moved), `ATTACK_MODES` (counter, dodge),
  `TIMED_BOOSTS` (power2x, income2x), `DAILY_KINDS` (cash, boost, boss), `REWARD_ACTIONS` (daily, group, inviteWelcome,
  inviteCredit, tutorial), `GROUP_PROMPT_STAGES` / `GROUP_PROMPT_STATUS`, `INVITE_STAGES`, `TUTORIAL_STEPS` (14 ids,
  T1..T14), `ALERT_SLOTS` (shop, upgrades, pets, rebirth, rewards, settings) with `ALERT_REASONS` per slot (D 6).
- `Ids.FUNNEL` (the brief's 12) is **unchanged**: Systems/Funnel and FirstSession read it. The 19 onboarding names live in
  `Config.Analytics.ONBOARDING`; M5-T-1 moves `Funnel.mark` to them through the W2 gate (plan: "Ids.FUNNEL list via the gate").

## 3. Config (`Shared/Config/*`; D's numbers verbatim)
| Module | Keys | Owner after this wave |
|---|---|---|
| `Config.Fight.ATTACK` (+ `Fight.windupS(band, rebirths)`) | MODE counter; WINDUP_S 1.40/1.20/1.00/0.85/0.70/0.60; GAP 2/1/1/1/1/1; LEAD_S 0.35; OPEN_LEAD_S 1.0; EARLY_GRACE_S 0.05; LATE_GRACE_S 0.10; RESOLVE_S 0.30; COUNTER_MULT 1.5; HIT_BUSY_S 0.45; WINDUP_REBIRTH 0.02 cap 10; TUTORIAL_WINDUP_S 2.0; SEND_AHEAD_S 0.35 | F-1 (W1) |
| `Config.Zones.M5` + `M5_LAYOUT` (false) + `gateZ(n)`, `m5Live()`; `POWER.z1_t0` 10, `INCOME.z1_t0` 0.5 | REGION room 30..200, width 92, roam 34..196 x +/-42; FALLBACK_AREA gates 236 + 200(n-1); LANE_END_Z 1436; ROAM rolling 2, life 60, stagger 30, anchor back 10, spacing 20, spawn away 20, MIN_LIVE 3 (zone 1: 4); RESPAWN_S 6; ANCHORS (zone 1: z1_t1, then z1_t0 at along 50 / across -14, leash 30, speed 3); RUSH_ROLLING 4; TITAN_SPAWN along 110..190, 30 away; ENTERED_DEBOUNCE_S 20; CARD 4.0 / tap 0.8 / repeat 2.0 | Z-2 (W1) |
| `Config.Rewards` (new) | DAILY (7 rows, D 4.1), DAY_S 86400, MISSED_DAY pause, QUOTE_S 300, AUTO_OPEN_DELAY_S 5; GROUP 15 min / $1,000 + power2x 30 min, CLAIM_GAP_S 10; INVITE invitee $500 + power2x 15 min, inviter 10 min / $1,000 + income2x 15 min, cap 5 a UTC day, 60 s apart, store `HFB_<Env>_Referrals` (key `inviter_<id>`), inbox 50, poll 120 s, join data 10 x 1 s | R-1 (W2) |
| `Config.Tutorial` (new) | STEPS (14: id, kind, target, line, doneBy, funnel; T6 dim 0.4), DIM 0.6, VIGNETTE 0.25, SKIP_FROM 5, IDLE_PULSE_S 45, RESUME {6->5, 7->5, 9->8}, HOLD ghost 3 / done 8, POWER_GOAL_CREATURE z1_t0, HAZARD_HINT_STUDS 30, UPGRADES_DWELL_S 8, TILE_SHOW_S 2.5, REWARD $100 + power2x 10 min, PAD_WELCOME_CASH 25, HOLD_BACK | T-1 / T-2 (W2) |
| `Config.Analytics` (new; names FROZEN) | ONBOARDING (19), FUNNELS (7, steps, session rule), SHOP_SOURCES, CURRENCIES (Cash, SpinTickets), ECONOMY (every SKU: flow, type, currency), CUSTOM (9, value, fields), FIELD_KEYS, PAD_COLLECT_EVERY_S 60, RATE | AN-1 (W3) |
| `Config.Boosts.TIMED` | power2x -> power x2, income2x -> income x2; TIMED_CAP_S 7200; TIMED_OFFLINE false | R-1 (W2) |
| `Config.Rebirth.KEPT` | + the 11 v4 keys | gate |

**The zone switch (what keeps the place playing on the M4 world).** `Config.Zones.M5_LAYOUT = false`: `REGION`, `ROAM`
and `ROAM.FALLBACK_AREA` keep the M4 numbers, so the roam server, BossVisuals' gate culling, Feel and ZoneLighting all
still see gates at 236 + 120 n. The M5 numbers sit in `Config.Zones.M5`. In W1: **Z-1 builds from `Config.Zones.M5.*`
directly** (never literals); **Z-2 flips `M5_LAYOUT = true`** in the same wave; the file's own block then copies every M5
value into `REGION`, `ROAM`, `FALLBACK_AREA` in place (table identity kept, so module-level references held by clients
see it); G1 runs the coordinate sweep (checks reading `236 + 120 n` move to `Config.Zones.gateZ(n)`). Until the flip
nothing in the running game changes.

## 4. Boosts: timed provider (`Systems/Boosts.lua`, built by C-1; client chip from `Boosts.State`)
- Built-in provider **`timed`**: `profile.boosts[k]` = unix expiry; while `os.time() < expiry` gives
  `{ [TIMED[k].key] = { mult = TIMED[k].mult } }`. Multiplies with the pets and the tracks (product rule): 2x Power boost
  x 2x Power pet = 4x on `power`; `income2x` on `income`.
- `Boosts.addTimed(player, timedKey, seconds) -> boolean`: adds to what is left (or from now), capped at 2 h from now; one
  mutate with the `Boosts` claim; then `refresh(player, true)` (pads settled at the old income first) and `Boosts.State`.
  The only writer of `boosts`. Callers: Rewards (daily day 3/5, group, invite both sides), Tutorial (T14).
- `Boosts.timedLive(profile, now?)`, `Boosts.sendTimed(player)`. `Boosts.State` on every profile load, after a grant, and
  when one ends (the 3 s loop notices it: at most `REPUBLISH_S` of 2x income paid after the end; settled then).
- **Owed by R-1 (found, not fixed: Offline is not C-1's file):** `Systems/Offline.lua:72` and `:142` use `Income.mult`,
  which is `Boosts.get(player, "income")`, so an `income2x` running at the leave or the join WOULD count offline. D 4.1
  says offline ignores timed boosts: R-1 gives Offline the income multiplier without the `timed` provider (e.g. a
  `Boosts.get(player, key, { without = "timed" })` option) and adds the row to `checks/Rewards.lua` d. Harmless until a
  boost can be granted (R-1 is the first granter).

## 5. Test hooks (`Shared/TestHooks.lua` + `test-hooks.md`, the nine of the plan)
`FightAttack` (config bool, false = no attacks for the old checks), `FightWindup` (config s), `DailyDay` (config UTC day),
`DailyReset` (state), `GroupMember` (config bool), `ReferredBy` (config user id, first join only), `TutorialStep` (state
1..14), `TutorialReset` (state: a fresh **in-memory** profile, never saved; TEAM CALL M5-PL-9), `ZoneCardShow` (client).
Honoured by the task named in `test-hooks.md`; setting one before its task lands does nothing.

## 6. Stubs and who fills them
| File | Stub API (exists now) | Filled by |
|---|---|---|
| `Systems/Analytics.lua` | `onboarding(player, step)`, `funnel(player, name, sessionId, step, fields?)`, `economy(player, sku, amount, endingBalance, fields?)`, `custom(player, name, value?, fields?)`; validates every name against `Config.Analytics` (unknown = warn + drop); Studio prints `[HFB-Analytics] ...`; `log`, `counts`; `STUB = true` | AN-1 (W3) |
| `Systems/Rewards.lua` | `VALIDATE.{Quote, Claim, GroupClaim, GroupPromptReport, InviteReport}`, `today()` (honours DailyDay), `cashFor`, `cards(profile, incomePerS, highestZone)` (pure: the quote's 7 cards), `claimable(profile, today?)` (never before `tutorialDone`), `state`, `onGranted`, `start` (hooks nothing yet) | R-1 (W2) |
| `Systems/Tutorial.lua` | `VALIDATE.{Advance, Skip}`, `step`, `isActive`, `stepId`, **`windupOverride(player)`** (F-1 reads it at every attack slot; nil in the stub), **`holdsBack(player, what)`** (autoPunch, badges, starterOffer, dailyPopup), `onStep`, `start` | T-1 (W2) |
| `Controllers/FightEvents.lua` | section 7 | complete (F-2 emits) |
| `Controllers/Tutorial.lua` | `state`, `active`, `onState`, `advance`, `skip`, `start` (listens to Tutorial.State) | T-2 (W2) |
| `Ui/Tutorial.lua` | the spotlight API (section 7) | T-2 (W2) |
| `Ui/Rewards.lua` | `open`, `close`, `isOpen`, `start` (registers `Hud.onOpen('rewards', open)`) | RU-1 (W2) |
| `Ui/ZoneCard.lua` | `show(entered)`, `busy`, `start` (listens to Zones.Entered) | ZC-1 (W2) |
Main.server `ORDER_AFTER` = Analytics, Boosts, (M3 order), Events, **Rewards, Tutorial**. Main.client starts by name, after
EventBanner: `Ui/Rewards`, `Ui/ZoneCard`, `Ui/Tutorial`, `Controllers/Tutorial`; `ctx.FightEvents` is in the ctx.
Every stub is `AUTO_START = false` and safe: the place plays exactly as before.

## 7. Client interfaces (code against these; do not edit another task's file)
- **Fight-back telegraph hooks: `Controllers/FightEvents`** (one emitter, Controllers/Fight, M5-F-2).
  `on(name, fn(info)) -> disconnect`, `emit(name, info)`, `current()`, `untilStrike(info)`, `progress(info)` (0 at
  windupAt .. 1 at strikeAt: the closing red ring's clock). Names: `windup` (fired at windupAt on the server clock, not on
  receipt), `countered`, `hit`, `moved`, `ended`. info = `{ fightId, seq, windupAt, strikeAt, mode, boss?, creatureId?,
  bodyType? }`; `countered` + `damage?`; `hit` + `hearts, last, holdCancelled`. Listeners: F-3 overlay (rim, ring, strike
  line from `Hold`'s fill at `strikeAt`, COUNTER!/DODGE! from `Names.ui.fightBack`, edge flash), F-4 (BossMoves
  `windup`/`staggered`, the "!" block, red ring), Feel (`counter` hit stop 60 ms + light shake, `hit` flinch, `windupStart`),
  S-2 Audio (boss_windup per body type, chain rattle for z1_t0, counter sting, strike hit, stagger).
- **HUD slot for Daily/Rewards:** slot name **`rewards`** replaces `bag` in `Hud.SLOTS` (D 10; RU-1 owns `Ui/Hud` in W2;
  Kit is frozen then): label `Names.ui.tiles.rewards`, icon `Skin.Icons.rewards` (I-1's gift icon; main session wires it).
  Screens register with `Hud.onOpen('rewards', fn)` (Ui/Rewards already does); the "!" goes through `Hud.badge('rewards',
  ...)` from `Ui/Alerts` with the `Ids.ALERT_REASONS.rewards` rules; the boost chip under Power or cash reads `Boosts.State`.
- **Tutorial spotlight API: `Ui/Tutorial`.** `setTarget(name, getter)` (screens register `hussButton`, `holdBar`,
  `tile.<slot>`, `upgrades.strength`, `bossPanel.upgrade`; Controllers/Tutorial resolves the world names `bagPad`,
  `cashPad`, `emptySpot`, `placedBoss`, `bagBoss`, `fightBoss`, `powerGoal` from the world and `Tutorial.State.target`),
  `target(name)`, `show({ kind, target, dim?, vignette?, line, lineColor?, skip?, arrow?, chip? })`, `hide()`, `pulse()`,
  `onSkip(fn)`, `onClaim(fn)`. Target strings in `Config.Tutorial.STEPS`: `a+b` = one hole around both, `a>b` = a then
  b. Input is never blocked (no Active frame over the game). Badges hide while `Controllers/Tutorial.active()`.
- **Zone card:** `Ui/ZoneCard.show(Zones.Entered payload)`, in `Hud.eventSlot()`; the event banner waits while
  `ZoneCard.busy()` (ZC-1 owns both in W2).

## 8. Changes C-1 made outside the new files (one line or block each)
`Data/Schema.lua` (v4), `Data/Migrations.lua` (step 3), `Config/Rebirth.lua` (KEPT), `Config/Fight.lua` (ATTACK block
only), `Config/Zones.lua` (z1_t0 rows, the M5 block, gateZ), `Config/Boosts.lua` (TIMED), `Systems/Boosts.lua` (timed
provider, addTimed, State), both `Main.*`, both skins' `Names`, `Tokens` (`colors.rarity.starter`), `Models` (z1_t0
stand-in row, base z3_t3 the swayer, tier 1 height). Checks kept true: `checks/StandIns.lua` (37 ids, 31 stand-ins until
B-2), `checks/Saving.lua` phase c/d made version-relative (it restored a stand-in by deleting `steps[3]`, which is now the
real v3 -> v4 step), `checks/Training.lua` (record version >= 3). New check: `checks/ContractM5.lua` (edit mode).
