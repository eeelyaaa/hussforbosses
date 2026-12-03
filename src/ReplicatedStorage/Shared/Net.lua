--!strict
-- Net: every remote in the game, created in one place, with its payload contract written beside it.
-- M1 entries: team/requirements/m1-contract.md section C (M1-01, tech-lead). M2 entries: m2-contract.md section C
-- (M2-01, tech-lead). Families from the build plan ("Remotes, by family"); B8 in team/decisions.md.
--
-- Conventions:
--   * Instances live at ReplicatedStorage.Remotes.<Family>.<Name>; only the server creates them (Net.serverInit).
--   * Name = what happens, as a verb or noun phrase in PascalCase: Punch.Report, Punch.Result, Fight.Start.
--   * kind = "event" (RemoteEvent) or "unreliable" (UnreliableRemoteEvent, for cosmetic broadcasts only).
--     "function" (RemoteFunction) stays supported but no entry uses it: Shop.Open replies with Shop.Quotes (M2-01).
--   * dir = "c2s", "s2c" or "both". Every payload is ONE table with the key names below.
--   * Every c2s remote is hooked with Net.onServerEvent, which rate-limits per player (the entry's rate, or
--     Config.Punch.RATE for the M1 entries; Net.rateFor), over the limit = dropped silently and counted in TestHooks.reports._dropped) and drops a payload that is
--     not a plain table. The handler still validates type, range, state and distance of every field
--     (roblox-networking skill); no client value is trusted except the burst report's grade and tap time,
--     which the server bounds (build plan, "Client and server boundaries").
--   * Server time = Workspace:GetServerTimeNow(); client durations use os.clock().
--   * reserved = declared and created, but nothing sends it yet (the milestone that will is named).
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Config = require(script.Parent.Config)
local TestHooks = require(script.Parent.TestHooks)

export type Kind = "event" | "unreliable" | "function"
export type Dir = "c2s" | "s2c" | "both"
export type Spec = { kind: Kind, dir: Dir, payload: string, reserved: string?, rate: number?, owner: string?, studioOnly: boolean?, passive: boolean? }
-- passive = true (Leaderboards, 2026-12-01): a c2s request that asks only for a re-send; Net.onActivity ignores it (not a sign the
-- player is at the keyboard, so it can never keep the playtime clock, and with it the weekly time board, running).

local Net = {}

-- M1 entries: ev(dir, payload, reserved?). Their rate stays in Config.Punch.RATE (M1 checks read it there).
local function ev(dir: Dir, payload: string, reserved: string?): Spec
	return { kind = "event", dir = dir, payload = payload, reserved = reserved }
end
local function unrel(dir: Dir, payload: string, reserved: string?): Spec
	return { kind = "unreliable", dir = dir, payload = payload, reserved = reserved }
end
-- M2 entries (m2-contract.md section C, M2-01): owner = the task that writes the handler or the sender; rate =
-- calls per second per player for a c2s remote (required). Until the owner lands, nothing listens or sends.
local function c2s(payload: string, rate: number, owner: string): Spec
	return { kind = "event", dir = "c2s", payload = payload, rate = rate, owner = owner }
end
local function s2c(payload: string, owner: string): Spec
	return { kind = "event", dir = "s2c", payload = payload, owner = owner }
end
local function s2cUnrel(payload: string, owner: string): Spec
	return { kind = "unreliable", dir = "s2c", payload = payload, owner = owner }
end

-- The 17 families (M5-C-1 added Rewards, Tutorial, Boosts; m5-contract.md section 1). Earlier: the 14 families (build plan "Remotes, by family"; m1-contract.md C, m2-contract.md C; M3-FC-1 added Upgrades, Pets,
-- Events, m3-feedback-contract.md section 1). Reasons in results are the
-- short strings listed per family; a client shows a toast or a greyed button from the reason, never a server text.
Net.FAMILIES = {
	Punch = {
		-- s2c to owner. On join, on entering the bag pad or a fight, on a Speed change. The client draws every ring from it.
		Schedule = ev("s2c", "{ speedLevel: number, ringClose: number, burstLen: number, cycle: number }"),
		-- c2s. tapServerTime = client GetServerTimeNow() at the tap, absent on a Miss with no tap; sanity-checked
		-- (future <= TAP_TIME_FUTURE_S, age <= TAP_TIME_PAST_S); the server's receipt time schedules the beats.
		-- Refused with "place" when the player is not in that context (bag: own bag pad; fight: a running fight).
		-- M2 (contract B, M2-06): grade 'untimed' = one punch, no burst, at most one per ring (Ids.REPORT_GRADES).
		-- M2 (contract C, M2-10): auto=true only with grade good/perfect, Auto Punch owned and on (perfect: Perfect
		-- Auto Punch owned and on), owner on own bag pad, never in a fight; one auto burst per ring (B20).
		Report = ev("c2s", "{ seq: number, context: 'bag'|'fight', grade: 'perfect'|'good'|'untimed'|'miss', tapServerTime: number?, auto: boolean? }"),
		-- s2c to owner. gains = value of each punch (three for a burst, one for untimed); t0 = server time accepted.
		-- accepted=false: client fades F over 30 ms and cancels.
		-- reason: 'rate'|'place'|'state'|'grade'|'busy'|'untimedBusy'|'pass'; W5-FIX-A: 'over' (a fight up received at/after endsAt).
		Result = ev("s2c", "{ seq: number, accepted: boolean, reason: string?, context: string, grade: string, auto: boolean?, gains: {number}?, t0: number? }"),
		-- s2c, players within 150 studs except the owner, one per accepted burst or untimed punch (M2-06 sends, M2-16 plays).
		Burst = unrel("s2c", "{ userId: number, context: string, grade: string, auto: boolean?, t0: number }", "M2-06 sends, M2-16 plays"),

		-- M3 (m3-contract.md section C, M3-02; numbers m3-release-huss-numbers.md): the release huss (the manager's
		-- note 3 of 2026-11-26). Schedule and Report above are RETIRING: M3-03 drops the Report handler and sends the M3
		-- Schedule payload, M3-04 drops the Report sender, M3-07 deletes the Report entry once no check calls it.
		-- Punch.Schedule M3 payload (on join, bag pad, fight start, Speed, rebirth): { speedLevel: number, T: number,
		--   w3: number, w2: number, barEnd: number, oneBusy: number, burstLen: number, context: 'bag'|'fight' }
		--   (seconds; Config.Punch.zone at the player's Power then; the client recomputes with the same function).
		-- c2s, ONE remote for both edges of the Huss input (TEAM CALL M3-02-1: one remote keeps press and release in
		-- order on the wire; rate 8 = 4 press/release pairs a second). Only on the own bag pad or in a running fight;
		-- elsewhere the press does what it did (Fight.Start) and opens no hold.
		--   phase 'down': opens ONE hold. at = client GetServerTimeNow() at the input (context only; bounded by
		--     TAP_TIME_FUTURE_S / TAP_TIME_PAST_S against receipt, else the receipt time). Hold start = max(press,
		--     the server's busy end): a press during the busy time is KEPT and its bar starts when the busy ends.
		--     Zone frozen from the server's Power, rebirths, Speed and the fight band (Config.Punch.zone). seq strictly
		--     greater than the last down's. auto=true: Systems/AutoPunch.refuse first (bag only, pass + toggle, one
		--     per AutoPunch.CYCLE_TOLERANCE x CYCLE). Answered by Punch.Hold. Refused: 'place'|'state'|'holding'|
		--     'rate'|'pass'|'seq'.
		--   phase 'up': seq = the open hold's (else dropped, counted noHold, unanswered). at = client server time at
		--     the input. Judged hold = at - client hold start, unless it differs from the receipt-time hold by more
		--     than HOLD_SLACK_S (then the receipt-time hold; counted holdMismatch). takeover=true: a hand release of
		--     an auto hold (the better of hand and auto). Answered by Punch.Result.
		Huss = c2s("{ seq: number, phase: 'down'|'up', at: number, context: ('bag'|'fight')?, auto: boolean?, takeover: boolean? }", 20, "M3-03 handles, M3-04 sends"), -- NET-RATE-1: 8 -> 20 (10 taps/s; Punch.lua judges busy/seq/timing)
		-- s2c to owner, answering every accepted or refused 'down'. startAt = the server's hold start (server time;
		-- later than the press when it came during the busy time); zone in seconds (Config.Punch.zone's table).
		-- M5 G2 (M5-T-1 P4): reason also 'tutorial' (an Auto Punch down while the tutorial runs)
		-- W5-FIX-A (P3): reason also 'over' (a fight down received at/after the fight's endsAt)
		Hold = s2c("{ seq: number, accepted: boolean, reason: string?, startAt: number?, zone: { T: number, w3: number, w2: number, barEnd: number, centre: number }? }", "M3-03 sends, M3-04/M3-05 read"),
		-- Punch.Result M3 payload (same remote; M3-03 sends after each 'up' or a server-resolved hold):
		--   { seq, accepted, reason?, context, grade: 'one'|'two'|'three', how: 'tap'|'early'|'late'|'over'|'zone',
		--     hussies: 1|2|3, heldS: number (judged), offMs: number (h - centre), auto?, gains: {number}, t0, busyUntil }
		--   reason: 'rate'|'cancelled'|'state'|'place'|'busy' (down and up both inside the busy time: no punch). A hold the server cancels (fight start or end, left the pad,
		--   died, carrying, knocked down, left the game) sends accepted=false reason='cancelled', no punch. A hold with
		--   no release by barEnd + OVERHOLD_SLACK_S is resolved by the server: accepted, grade 'one', how 'over'.
		-- Punch.Burst M3 payload: { userId, context, grade (release grade), hussies, auto?, t0 }.
		-- M5 (m5-contract.md section 1): Punch.Result gains counter: boolean? (a fight release that countered the boss's
		--   wind-up, Fight.Attack 'countered') and why: 'hit'? (with reason 'cancelled': the boss's strike cancelled the open
		--   hold, no punch). Auto holds never open in a fight (M5-F-1: Auto Punch is bag only, AutoPunch.refuse 'place').
	},
	Fight = {
		-- c2s. roamerId = a live roamer (Ids.parseRoamer). Within its fight range of the roamer's SERVER position (ground
		-- half-extent + Config.Zones.ROAM.FIGHT_RANGE_PAD + SLACK, over the last LAG_S), not carrying, not knocked down,
		-- not beaten by this player, not on its PAD_COOLDOWN_S, no fight running (Systems/Fight.canStartRoamer).
		-- M3 W3 integration: the pads are retired; a { padId } payload starts nothing.
		Start = ev("c2s", "{ roamerId: string }"),
		-- c2s. Ends the running fight as a loss with no knockdown ('run').
		Run = ev("c2s", "{}"),
		-- s2c to owner, at start, win, loss, run (and refused). band: 'easy'|'fair'|'hard'|'veryHard'|'brutal'|'impossible'.
		-- M2: bossPos (started) = where the server froze the boss for this fight (the patrol position at start).
		State = ev("s2c", "{ fightId: number, state: 'started'|'win'|'loss'|'run'|'refused', reason: string?, padId: string, creatureId: string, bossPower: number, playerPower: number, ratio: number, band: string, goodMs: number, perfectMs: number, health: number, maxHealth: number, hearts: number, spot: Vector3?, bossPos: Vector3?, roamerId: string?, variant: string? }"),
		-- (padId carries the roamer id too, for the M2 readers; roamerId and variant 'titan' added at the W3 integration)
		-- W5-FIX-A (P3, M5-GD-11 fight clock): + endsAt: number? (server time the boss wins at; nil = no clock, the tutorial's
		-- T5/T6 fight), timeLimitS: number?, timeLeft: number?, clockHint: true? (started, the profile's first clocked fight),
		-- newcomer: number? (started, 1..3: the newcomer ramp lengthened this wind-up); state 'loss' with reason 'time'.
		-- s2c to owner, one per applied punch at its beat. won=true on the punch that empties the bar (B22).
		-- M2: size 'single' = an untimed punch (damage = Power x 1, contract B2).
		Beat = ev("s2c", "{ fightId: number, burstSeq: number, n: number, size: 'good'|'perfect'|'single', big: boolean, damage: number, health: number, won: boolean }"),
		-- s2c to owner, on a Miss (a ring with no tap): one heart lost; last=true when it was the last.
		Heart = ev("s2c", "{ fightId: number, hearts: number, last: boolean }"),
		-- s2c, players within 150 studs except the fighter; at most one per 0.3 s per boss. kind: 'hit'|'attack'|'defeat'|'win'.
		Watch = unrel("s2c", "{ padId: string, userId: number, kind: string, size: string? }", "M2-06 sends, M2-16 plays"),
		-- M3 (m3-contract.md section E; M3-03 sends): Fight.State started drops goodMs/perfectMs (no ring windows) and
		-- gains zoneMult (the band's). Fight.Beat.size = the release grade 'one'|'two'|'three'; n = 1..hussies.
		-- Fight.Heart gains why: 'stall' (no press by busy end + barEnd + STALL_SLACK_S) | 'one' (a one-huss release
		-- from Config.Fight.ONE_HUSS_HEART_FROM up).
		-- M3-FC-1 (m3-feedback-contract.md section 1; F5, D 2.4), handled by M3-F1-1+F5-1 (Fight start entry):
		-- Fight.Start on a ROAMING boss: payload { roamerId: string } (Ids.parseRoamer must accept it; padId RETIRES with
		--   the pads, accepted until F1-1 lands). Server rules, in order: roamerId parses and is live (Systems/Roam has it)
		--   -> 'bad'; not carrying -> 'carrying'; no fight running -> 'running'; not beaten by this player (anchor: inside
		--   Config.Zones.ROAM.ANCHOR_BACK_S; a roll: once per roll) -> 'beaten'; the root's flat distance to the roamer's
		--   SERVER position at receipt time (Roam.positionAt(roamerId, now)) <= boss ground half-extent +
		--   Config.Zones.ROAM.FIGHT_RANGE_PAD + ROAM.SLACK -> 'ring'; the player's own roam start cooldown -> 'closed'.
		--   On start the roamer stops (Roam.hold(roamerId, fightId)) and its life extends up to ROAM.FIGHT_EXTEND_MAX_S;
		--   bossPos = the roamer's position then; spot = a fight spot from it, clear of the region walls and keep-outs.
		-- Fight.State gains: roamerId?, hearts = Boosts hearts (up to 8), variant? ('titan').
		-- REL-BOSS-1 (2026-12-01): every roamer is shared, one fighter and one capture. After 'beaten' (and a Titan's 'closed'):
		--   another player's fight holds it, or another player captured it -> state 'refused', reason 'taken' (toast
		--   Names.ui.reasons.taken). The claim is Roam.hold inside the same handler run, so one of two same-frame starts wins.
		--   Anchors are no longer per player: the first win captures any roamer (Titan included) for everyone; it leaves
		--   (Zones.Roam x = true) at the fight's release and an anchor returns RESPAWN_S later. Zones.RoamBeaten no longer
		--   carries backAt (kept optional in the payload for old clients' code paths). A held roamer's leg has f = true:
		--   clients draw it "in a fight" for everyone but the fighter (no FIGHT prompt, no ring, the beaten ghost).

		-- M5-C-1 (m5-contract.md section 1; m5-design.md 1.2 to 1.8, P3: fights fight back). Sent by Systems/Fight
		-- (M5-F-1), read by Controllers/Fight (M5-F-2), which raises the client view events (Controllers/FightEvents).
		-- s2c to OWNER: the boss's attack. Sent at slot open, SEND_AHEAD_S (0.35) before windupAt, so the client starts the
		-- telegraph on time at up to 350 ms latency; again on every change of that attack (seq = the fight's attack
		-- counter, from 1). Server times (GetServerTimeNow). state (Ids.ATTACK_STATES):
		--   'windup'    the attack is coming: wind-up from windupAt, strike at strikeAt (tutorial T6: Tutorial.windupOverride)
		--   'countered' an accepted release judged inside [windupAt - EARLY_GRACE_S, strikeAt + LATE_GRACE_S]: the boss
		--               staggers; the release's Punch.Result says counter=true and Fight.Beat carries the x1.5 damage
		--   'hit'       no counter by strikeAt + LATE_GRACE_S (resolved at strikeAt + RESOLVE_S): one heart (Fight.Heart
		--               why 'hit'), an open hold cancelled (Punch.Result accepted=false reason 'cancelled' why 'hit')
		--   'moved'     a release before windupAt - EARLY_GRACE_S: a normal release; this attack moves to the next slot
		--               (a new 'windup' with seq + 1 follows)
		-- mode: Config.Fight.ATTACK.MODE ('counter' | 'dodge'); in dodge mode 'countered' means dodged (no damage bonus).
		-- Size: about 60 B, at most 2 per attack (windup + result): a fight of 8 attacks < 1 KB. Nothing c2s: the counter
		-- is the ordinary Punch.Huss release, judged on its stamp (the HOLD_SLACK_S trust rule), never a separate claim.
		Attack = s2c("{ fightId: number, seq: number, state: 'windup'|'countered'|'hit'|'moved', windupAt: number, strikeAt: number, mode: ('counter'|'dodge')? }", "M5-F-1 sends, M5-F-2 reads"),
		-- M5 changes to the payloads above (comments only; the remotes are the same instances):
		--   Fight.State 'started' gains attackMode ('counter'|'dodge') and windupS (this fight's band wind-up, with the
		--     rebirth factor; the tutorial override is in each Fight.Attack, not here).
		--   Fight.Heart gains why 'hit' (Ids.HEART_WHY); 'stall' and 'one' retire with M5-F-1 (a stall becomes an attack,
		--     a tap never costs a heart): payload { fightId, hearts, last, why: 'hit' }.
		--   Fight.Beat gains counter: boolean? (true on every beat of a countering release: damage already x COUNTER_MULT).
		--   Fight.Watch kind gains 'windup' | 'countered' (watchers, the existing one-per-0.3 s rule).
	},
	Bag = {
		-- c2s. Own plot, within Config.Bag.PAD_RANGE (14) of own bag pad, level < cap (30 / 10), cash >= server cost; one mutate.
		BuyStrength = c2s("{}", 5, "M2-10"),
		BuySpeed = c2s("{}", 5, "M2-10"),
		-- c2s. The pass must be owned (Perfect: pass_perfect_auto_punch). Saved nowhere: per session, off on join.
		AutoToggle = c2s("{ on: boolean }", 2, "M2-10"),
		PerfectToggle = c2s("{ on: boolean }", 2, "M2-10"),
		-- s2c to owner, on join and on any change. Costs are the server's; nil at the cap.
		State = s2c("{ tier: number, strengthLevel: number, speedLevel: number, nextStrengthCost: number?, nextSpeedCost: number?, autoOn: boolean, perfectOn: boolean, autoOwned: boolean, perfectOwned: boolean }", "M2-10"),
		-- s2c to owner, after each c2s. action: 'buyStrength'|'buySpeed'|'auto'|'perfect'; reason: 'cash'|'cap'|'place'|'pass'|'state'.
		Result = s2c("{ action: string, ok: boolean, reason: string?, level: number? }", "M2-10"),
	},
	Base = {
		-- s2c to every player, on join and on change of that plot. Cash on a pad = min(padCash + income * (now - stamp),
		-- income * capSeconds). bought = the mark's source or false (the BOUGHT tag). ownerUserId 0 = plot free.
		-- M4-F10-1 (comment added by M4-05): a Titan carries `variant?: 'titan'` (a field of each spots[n] entry); absent on every other boss.
		-- M6-SEC (H1, M1): each spot also has nextCost (the server's upgrade price; the special's at max(B, highest zone beaten)) and
		-- sell (the sale value: rebirth and passes, never the timed 2x Cash); carrySell? = the owner's carried boss's sale value.
		-- TEAM CALL M6-ORC-ROO: the day-7 special's spot also has levelCap (Config.Upgrades.specialLevelCap of the saved zonesBeaten),
		-- capped (level >= levelCap below the top level: Boss.Upgrade answers 'specialCap') and capZone (the zone whose first win opens more).
		State = ev("s2c", "{ plotId: number, ownerUserId: number, spotsCap: number, crateCount: number, spots: { [number]: { uid: string, creatureId: string, level: number, income: number, stamp: number, padCash: number, capSeconds: number, bought: 'spin'|'pack'|false, nextCost: number?, sell: number?, levelCap: number?, capped: boolean?, capZone: number? }? }, carrySell: number? }"),
		-- c2s. Carrying, the plot and spot are the player's, the spot is empty and unlocked, within Config.Base.PLACE_RANGE.
		Place = ev("c2s", "{ spotIndex: number }"),
		-- s2c to owner. The server collects when the owner's character is within Config.Base.COLLECT_RANGE of the cash pad.
		Collected = ev("s2c", "{ spotIndex: number, amount: number }"),
		-- s2c to owner (requirements/auto-collect-pass.md; Config.Features AUTO_COLLECT). The Auto Collect pass: once per server tick
		-- (Config.AutoCollect.EVERY_S) that took cash, amount = cash added (> 0; fractional like Collected's, the client floors it), spots = the spot indexes whose pads were
		-- emptied (ascending). No c2s remote: a client cannot start, speed up or aim a collect. Never sent while the flag is off.
		AutoCollected = s2c("{ amount: number, spots: { number } }", "auto-collect-pass"),
		-- c2s. Own plot, boss on that spot, within PLACE_RANGE, not carrying; the pad's cash stays on the pad (brief 8).
		PickUp = c2s("{ spotIndex: number }", 4, "M2-11"),
		-- c2s. Carrying, spot occupied, own plot, in range: the placed boss is
		-- sold (server value), the carried one takes the spot; one mutate. The client asked its one confirm first.
		Swap = c2s("{ spotIndex: number }", 4, "M2-11"),
		-- c2s. {} = the CARRIED boss: carrying, inside own plot. Value = Config.Base.SELL_MULT (20) x income/s at its level, server computed.
		-- M6 N12: { spotIndex, sure? } = the PLACED boss on that spot (its panel's SELL): own plot, in PLACE_RANGE, not carrying, tutorial
		-- done; a bought or Titan boss needs sure = true (sent by the stronger confirm), else Result reason 'state' (internal 'confirm').
		Sell = c2s("{ spotIndex: number?, sure: boolean? }", 2, "M2-11"),
		-- c2s. uid is in the caller's crate, not carrying, inside own plot: the boss goes on the head (Carry.State).
		TakeCrate = c2s("{ uid: string }", 4, "M2-11"),
		-- s2c to owner, on join and on change. bought = source or false.
		-- M4-F10-1 (comment added by M4-05): a Titan carries `variant?: 'titan'` (a field of each items[n] entry); absent on every other boss.
		Crate = s2c("{ items: { { uid: string, creatureId: string, level: number, bought: 'spin'|'pack'|false } } }", "M2-11"),
		-- s2c to owner, after each c2s. action: 'place'|'pickUp'|'swap'|'sell'|'takeCrate'|'drop' (REL-CARRY-2, from Carry.Drop);
		-- reason: 'range'|'state'|'spot'|'full'|'notYours'. amount = cash from a sale or a swap.
		Result = s2c("{ action: string, ok: boolean, reason: string?, spotIndex: number?, amount: number? }", "M2-11"),
	},
	Boss = {
		-- c2s. The caller owns uid on one of its spots, within PLACE_RANGE of it, level < 20, cash >= server cost; one mutate.
		Upgrade = c2s("{ uid: string }", 12, "M2-11"), -- NET-RATE-1: 5 -> 12 (BossPanel paces taps under it; cash/cap/range on the server)
		-- s2c to owner. reason: 'cash'|'cap'|'range'|'notYours'|'specialCap' (TEAM CALL M6-ORC-ROO: the day-7 special at the level cap its
		-- highest beaten zone allows, Config.Upgrades.specialLevelCap; Base.State's levelCap / capped / capZone say which zone opens more).
		Result = s2c("{ uid: string, ok: boolean, reason: string?, level: number?, nextCost: number? }", "M2-11"),
	},
	Carry = {
		-- REL-CARRY-12 (not a remote; noted here so the carry's whole client contract is in one place): every client also sees every
		-- player's carry as attributes on the Player, written only by Systems/Carry (publish, from Carry.send), drawn for the OTHER
		-- players by Controllers/CarryOthers: CarryState 'carrying'|'dropped'|nil, CarryCreature string, CarryUid string, CarryLevel
		-- number, CarryVariant 'titan'?, CarrySpeed number, CarryDropPos Vector3? and CarryGraceEnds number? (dropped only). All nil
		-- with no carry. No client value is read back by the server.
		-- s2c to owner. graceEnds = server time the dropped boss is gone (Config.Carry.GRAB_S).
		-- M2: speed = the server's carry cap.
		-- M4-F10-1 (comment added by M4-05): a Titan carries `variant?: 'titan'` (a field of the payload); absent on every other boss.
		State = ev("s2c", "{ state: 'none'|'carrying'|'dropped'|'placed', uid: string?, creatureId: string?, level: number?, bought: string?, speed: number?, dropPos: Vector3?, graceEnds: number? }"),
		-- c2s. Only the player who dropped it, within Config.Carry.GRAB_RANGE, before graceEnds.
		Grab = ev("c2s", "{ uid: string }"),
		-- REL-CARRY-2 (the manager, 2026-11-30: "need a drop button when holding a boss ... to get rid of it"). c2s. Drop the
		-- CARRIED boss: carrying (not dropped, not in a fight), anywhere; sure must be true (sent only by the DROP card,
		-- Ui/DropConfirm). REL-CARRY-10: the hazard drop (Carry.drop) at the player's feet: a fight boss lies there for
		-- Config.Carry.GRAB_S (Carry.Grab or walking in takes it back), a crate or spot boss goes back to the crate or its spot.
		-- Answered by Base.Result { action = 'drop' } and Carry.State; only the caller's own carry is touched. Systems/Base (Base.tryDrop).
		Drop = c2s("{ sure: boolean }", 1, "REL-CARRY"),
	},
	Zones = {
		-- (Pads and PadBeaten retired with the pads at the M3 W3 integration: Zones.Roam / RoamBeaten replace them.)
		-- s2c to every player, on join and every Config.Zones.CLOCK_EVERY_S. Hazards and patrol re-anchor only here.
		-- offset = the server's ClockOffset hook (0 live); the client uses it as sent and never derives an offset from arrival
		-- time (TEAM CALL M75-CLK-1: a late join-time message read as a -0.35 s offset). serverTime stays for logs and old checks.
		Clock = ev("s2c", "{ serverTime: number, offset: number }"),

		-- M3-FC-1 (m3-feedback-contract.md section 1; F1 + F5, D 2.3/2.5). Sent by Systems/Roam (M3-F1-1+F5-1), drawn by
		-- Controllers/Roam (M3-F5-3). RoamBeaten carries the anchor's backAt.
		-- s2c to EVERY player (roamers are shared: same creature, same place for everyone). Server-owned legs; clients
		-- tween. One message carries every leg that changed in that server step (batched, at most one send per
		-- Heartbeat); full=true is the whole set (on join to that player only, and after a Titan arrives or leaves).
		--   legs[i] = { id: roamerId ('z3_roam2'), c: creatureId?, v: variant? ('titan'), a: Vector3 (from), b: Vector3
		--     (to), t: number (server time the leg starts walking, after the turn), s: number (studs/s; 0 = standing),
		--     p: number (server time the pause at b ends), e: number? (server time this roamer's life ends; nil = anchor),
		--     f: boolean? (held by a fight: standing still until a new leg), x: boolean? (gone: leave burst, drop it) }
		--   c and v are sent when the roll is new (and in a full set); a leg-only update leaves them out.
		-- Size budget (roblox-networking "rate x bytes x recipients"): a leg about 60 B; 30 roamers x one leg each 5 to
		-- 12 s = about 3 legs/s per server, 8 players: about 1.5 KB/s total; a full set about 2 KB, once per join. Reliable
		-- (a lost leg would leave a boss in the wrong place), so not Unreliable.
		-- Position at time T (both sides, Shared/Roam.at): before t: a; t..t+|b-a|/s: lerp; after: b.
		Roam = s2c("{ full: boolean?, legs: { { id: string, c: string?, v: string?, a: Vector3, b: Vector3, t: number, s: number, p: number, e: number?, f: boolean?, x: boolean? } } }", "M3-F1-1+F5-1 sends, M3-F5-3 reads"),
		-- s2c to owner: which roamers this player has beaten (faded to them only, refused 'beaten'). On join (full) and on
		-- each change. backAt = server time an anchor is fightable again for this player (nil for a roll: once per roll).
		RoamBeaten = s2c("{ full: boolean?, beaten: { { id: string, backAt: number? } }, cleared: { string }? }", "M3-F1-1+F5-1 sends, M3-F5-3 reads"),

		-- M5-C-1 (m5-contract.md section 1; m5-design.md 7, G5: the zone pop-up). Sent by Systems/Zones (M5-Z-2), shown by
		-- Ui/ZoneCard (M5-ZC-1). s2c to OWNER, when the player's root crosses gate n's line moving +Z (away from the hub),
		-- not carrying, not in a fight, at most once per zone per Config.Zones.M5.ENTERED_DEBOUNCE_S; never on the way out.
		-- The server decides first vs repeat (saved zonesSeen; it adds the zone in the same step, claim "Zones") and takes the
		-- odds snapshot, so the card always shows the LIVE odds (a Rare Rush included). Nothing c2s: the client never says it
		-- entered a zone (the server already knows the root's position).
		--   zone 1..6; first: true = the 4 s card with odds, false = the 2 s banner; power = the zone's lowest Common Power
		--   ("Bosses from"); odds = 6 percents for tiers 1..6 (Zones.ROLL_ODDS or the rush row; the Starter never listed);
		--   homeShare = the zone's own share of ZONE_MIX (visitors = 100 - it); rush/titan = chips when live there.
		--   About 120 B, once per gate crossing.
		Entered = s2c("{ zone: number, first: boolean, power: number, odds: { number }?, homeShare: number?, rush: boolean?, titan: boolean? }", "M5-Z-2 sends, M5-ZC-1 reads"),
	},
	-- M3-FC-1 (m3-feedback-contract.md section 1; F6/F7, D 3). The cash upgrade tracks of Ids.UPGRADE_TRACKS_NEW
	-- (strength and speed keep Bag.BuyStrength / Bag.BuySpeed). Handled and sent by Systems/Training (M3-F6-1);
	-- shown by Ui/Upgrades (M3-F6-2).
	Upgrades = {
		-- c2s. track one of Ids.UPGRADE_TRACKS_NEW ('bad'); level < Config.Training.TRACKS[track].max ('cap'); cash >= the
		-- server's Config.Training.cost(track, level) ('cash'); not in a fight ('fight') and not carrying ('carrying') per
		-- Config.Training.REFUSE_*; track 'carry' refused for a pet_zoom owner ('included'); expect (optional) = the level
		-- the client thinks it is buying FROM: if given and different, refused 'stale' (no double buy from a double tap).
		-- One mutate: spend (earned cash first, the bought-cash rule) and level up; then Boosts.refresh(player).
		Buy = c2s("{ track: string, expect: number? }", 12, "M3-F6-1"), -- NET-RATE-1: 5 -> 12 (Training.BUY_RATE still caps accepted buys)
		-- s2c to owner, on join and after every change (a buy, a rebirth, a pet that changes what is shown).
		--   levels: every new track's level; next: the server's price of the next purchase (absent at the cap);
		--   hidden: tracks not shown to this player ('carry' with pet_zoom); affordable: any purchase affordable now (the
		--   HUD tile's green dot). "now -> next" is drawn from Config.Training; the live values are the Boost_<key> attributes.
		-- REL-UPG-3: also c2s {} (passive, Net rate 1/s): "I have no State, send one" (Ui/Upgrades on open with none yet). The server answers
		-- with a forced State and Bag.State, at most one answer per Config.Ready.UPGRADES_REQUEST_COOLDOWN_S per player; extra keys ignored.
		State = { kind = "event", dir = "both", rate = 1, passive = true, owner = "M3-F6-1, REL-UPG-3", payload = "c2s {} | s2c { levels: { [string]: number }, next: { [string]: number }, hidden: { [string]: boolean }, affordable: boolean }" },
		-- s2c to owner, after each Buy. reason: 'bad'|'cap'|'cash'|'fight'|'carrying'|'included'|'stale'|'save'.
		Result = s2c("{ track: string, ok: boolean, reason: string?, level: number? }", "M3-F6-1"),
	},
	-- M3-FC-1 (m3-feedback-contract.md section 1; F9, D 5). Pets are passes: buying goes through Shop.Buy with the pet's
	-- pass key (Config.Pets.PASS); ownership is Systems/Passes. Handled and sent by Systems/Pets (M3-F9-4); followers drawn
	-- by Controllers/Pets (M3-F9-5); the screen is Ui/Pets (M3-F9-6).
	Pets = {
		-- c2s. shown = the pets that follow, in order: an array of 0..Config.Pets.FOLLOW_MAX distinct Ids.PETS the player
		-- OWNS ('bad' for a malformed list, 'notOwned', 'tooMany'). Saved as profile.petsShown with petsChosen = true (one
		-- mutate): an empty list means NO pet follows (M5 P1), never the default. Changes nothing a pet does.
		Show = c2s("{ shown: { string } }", 2, "M3-F9-4"),
		-- s2c to owner, on join and on change: owned pet ids, and the followers.
		State = s2c("{ owned: { string }, shown: { string } }", "M3-F9-4"),
		-- s2c to EVERY player, on join (full=true, to that player) and on change: who has which followers, for drawing
		-- other players' pets. Stand-on-plot pets are drawn from the same list (owned minus shown, on the owner's plot).
		Followers = s2c("{ full: boolean?, players: { { userId: number, shown: { string }, owned: { string } } } }", "M3-F9-4"),
		-- s2c to owner, after each Show. reason: 'bad'|'notOwned'|'tooMany'|'save'.
		Result = s2c("{ ok: boolean, reason: string?, shown: { string }? }", "M3-F9-4"),
	},
	-- M3-FC-1 (m3-feedback-contract.md section 1; F10, D 6). One-server events. Sent by Systems/Events (M4-F10-1), shown
	-- by Ui/EventBanner (M4-F10-2). Nothing c2s: no client starts or affects an event.
	Events = {
		-- s2c to every player, on join (to that player) and on change: the running events.
		--   titan: { zone, creatureId, roamerId, endsAt } while one is up; soonAt = server time one is announced to come.
		--   rush: { zone, endsAt } while a Rare Rush runs.
		State = s2c("{ titan: { zone: number, creatureId: string, roamerId: string, endsAt: number }?, soonAt: number?, rush: { zone: number, endsAt: number }? }", "M4-F10-1"),
		-- s2c to every player: one announcement. key from Ids.EVENT_ANNOUNCES; args fill the skin text's {slots} by id
		-- (zone number, creatureId, the player's userId for {player}: the client shows the DISPLAY name, never a
		-- server-built text), count, seconds, minutes. The banner queues them (Config.Events.BANNER_S each).
		Announce = s2c("{ key: string, zone: number?, creatureId: string?, userId: number?, count: number?, seconds: number?, minutes: number? }", "M4-F10-1"),
	},
	-- M5-C-1 (m5-contract.md section 1; m5-design.md 4 and 5, G10-G12). Handled and sent by Systems/Rewards (M5-R-1),
	-- shown by Ui/Rewards (M5-RU-1). Policy: vault/roblox-docs/social-rewards-policy.md. Validators: Systems/Rewards.VALIDATE.
	-- Reasons (Rewards.Result.reason): 'bad' (malformed) | 'stale' (quote expired: a new Quote follows) | 'claimed' (today's
	-- card already taken) | 'state' (fight, carry or the tutorial) | 'notMember' (IsInGroupAsync said no: TRY AGAIN) |
	-- 'error' (a Roblox call failed: TRY AGAIN, never a grant) | 'wait' (GroupClaim inside CLAIM_GAP_S) | 'once' (the group
	-- reward was already given) | 'save' (the write failed; nothing granted).
	Rewards = {
		-- both. c2s {} (rate 2): "the Rewards screen opened, quote me". s2c to owner: the quote, also sent on join and after
		-- every claim. Each card's amounts are computed from the player's income NOW and are what a claim within
		-- Config.Rewards.QUOTE_S (300 s) grants (shown = granted). quoteKey: an opaque string the server keeps per player.
		Quote = { kind = "event", dir = "both", payload = "c2s {} | s2c { quoteKey: string, expiresAt: number (server time), day: number (UTC day), index: number (today's card 1..7), claimable: boolean, cards: { { kind: 'cash'|'boost'|'boss', cash: number?, boost: string?, seconds: number?, creatureId: string? } } (7), nextDayAt: number (server time of the next UTC midnight) }", rate = 2, owner = "M5-R-1" },
		-- c2s. Claim today's daily card. quoteKey must be the live quote ('stale' + a new Quote otherwise); today's UTC day >
		-- daily.lastDay ('claimed'); not in a fight / carrying / the tutorial ('state'). Grant and the daily update in ONE
		-- save write (claim Rewards; cash through Session ops; a boost through Boosts.addTimed; the day 7 boss to the crate).
		Claim = c2s("{ quoteKey: string }", 2, "M5-R-1"),
		-- c2s. The client's GroupService:PromptJoinAsync said Joined or AlreadyMember (or the player pressed CLAIM / TRY AGAIN
		-- as a member). The server: groupRewarded not set ('once'); not within CLAIM_GAP_S of the last ('wait');
		-- player:IsInGroupAsync(Config.GroupId) in a pcall ('error' on failure), true -> grant + groupRewarded in ONE write;
		-- false -> 'notMember'. The server never calls IsInGroupAsync earlier (its cache may keep an early "no").
		GroupClaim = c2s("{}", 1, "M5-R-1"),
		-- c2s, analytics only (the Group funnel; never grants or changes state). stage (Ids.GROUP_PROMPT_STAGES):
		-- 'cardShown' | 'promptShown' | 'result' with status (Ids.GROUP_PROMPT_STATUS). Accepted once per stage per session.
		GroupPromptReport = c2s("{ stage: 'cardShown'|'promptShown'|'result', status: string? }", 2, "M5-R-1"),
		-- c2s, analytics only (the Invite funnel). stage (Ids.INVITE_STAGES): 'pressed' | 'promptShown' | 'unavailable' |
		-- 'closed' | 'error'. Attribution never comes from the client: it is GetJoinData().ReferredByPlayerId on the server.
		InviteReport = c2s("{ stage: 'pressed'|'promptShown'|'unavailable'|'closed'|'error' }", 8, "M5-R-1"), -- NET-RATE-1: 2 -> 8 (one press sends up to 3 stages)
		-- s2c to owner, on join and on every change: what the screen and the "!" need (badge rule D 6).
		--   daily = { index, claimable, lastDay, weeks, nextDayAt }; group = { rewarded, cash (the amount a claim gives now),
		--   seconds }; invite = { total, today, cap, cash (an inviter credit now), welcome (this player's gift is waiting),
		--   M6 N6: friendCash / friendBoost / friendSeconds (the invited friend's gift), pending (credits waiting in this player's
		--   inbox, as last read), welcomed (this player was invited and got the gift) };
		--   autoOpen: true once per UTC day when the screen should open by itself (after the tutorial, guard clear).
		State = s2c("{ daily: { index: number, claimable: boolean, lastDay: number, weeks: number, nextDayAt: number }, group: { rewarded: boolean, cash: number, seconds: number }, invite: { total: number, today: number, cap: number, cash: number, welcome: boolean }, autoOpen: boolean? }", "M5-R-1"),
		-- s2c to owner, after each c2s (and when an invite credit or welcome gift lands). action (Ids.REWARD_ACTIONS):
		-- 'daily' | 'group' | 'inviteWelcome' | 'inviteCredit' | 'tutorial'. cash, boost/seconds, uid/creatureId (the day 7
		-- boss), friendUserId (inviteCredit: the client shows the friend's display name, never a server text).
		Result = s2c("{ action: string, ok: boolean, reason: string?, cash: number?, boost: string?, seconds: number?, uid: string?, creatureId: string?, friendUserId: number? }", "M5-R-1"),
	},
	-- M5-C-1 (m5-contract.md section 1; m5-design.md 8, G15). Handled and sent by Systems/Tutorial (M5-T-1), drawn by
	-- Controllers/Tutorial + Ui/Tutorial (M5-T-2). Every step watches server state; only steps whose Config.Tutorial row
	-- says doneBy = 'client' (screen-only: T12, T13, T14) take Tutorial.Advance. Validators: Systems/Tutorial.VALIDATE.
	Tutorial = {
		-- s2c to owner, on join and on every change. step 0 = not started / none; 1..14 = Config.Tutorial.STEPS[step];
		-- done = finished or skipped (the client then draws nothing); skippable = step >= SKIP_FROM; goal = the T4 Power
		-- goal; sub = a sub-line key inside the step ('counterRetry', 'carryHazard', 'carryDropped', 'winLost',
		-- 'upgradesStrength', 'rebirthTile', 'holdNice'); target = a server-known target (a roamer id for T5/T6, a spot
		-- index for T8/T9, a boss uid for T11).
		-- M5 G2 (M5-T-1 P4): line = the Names.ui.tutorial key to show (the sub if set, else the row's line); ones = one-huss
		-- bag releases so far in T3 (the client's ghost every HOLD.GHOST_EVERY).
		-- W5-FIX-A (P3): subs also 'counterLost' (T4 / T5 after a tutorial loss with Power >= the boss's) and 'walkToBag'
		-- (T2 / T3 while off the own bag pad; the client aims the bag arrow).
		State = s2c("{ step: number, done: boolean, skippable: boolean, goal: number?, sub: string?, line: string?, ones: number?, target: { roamerId: string?, spotIndex: number?, uid: string? }? }", "M5-T-1"),
		-- c2s. step must equal the current step ('stale'), whose row is doneBy 'client' ('bad'). T12: the Upgrades screen
		-- was opened and closed or UPGRADES_DWELL_S passed on it (the server checks it saw Upgrades opened); T13: both tiles
		-- shown; T14: CLAIM (the reward and tutorialDone in ONE write, claim Tutorial).
		-- step 0 = the client's state request after its handler is connected (the join's State is lost: TUT-FIX); answered
		-- with a State, no Result.
		Advance = c2s("{ step: number }", 2, "M5-T-1"),
		-- c2s. confirmed exactly true (the confirm's second press); current step >= Config.Tutorial.SKIP_FROM ('early');
		-- marks it done with no reward (the invite welcome gift still comes); the TutorialSkipped custom event.
		Skip = c2s("{ confirmed: true }", 1, "M5-T-1"),
		-- s2c to owner, after Advance / Skip. reason: 'bad' | 'stale' | 'early' | 'save'.
		Result = s2c("{ action: 'advance'|'skip', ok: boolean, reason: string?, step: number? }", "M5-T-1"),
	},
	-- M5-C-1 (m5-contract.md section 4; D 4.1): timed boosts. Sent by Systems/Boosts. s2c to owner, on join and on every
	-- change: timed = { [Config.Boosts.TIMED key] = { endsAt (unix seconds, os.time), left (seconds at send) } } for
	-- the live ones only; nowUnix = the server's os.time() at send (the HUD chip counts minutes from left). The boosted
	-- VALUES stay the Boost_<key> attributes (Shared/BoostRead), as in M3. Nothing c2s.
	Boosts = {
		State = s2c("{ timed: { [string]: { endsAt: number, left: number } }, nowUnix: number }", "M5-C-1 (Systems/Boosts timed provider); M5-RU-1 reads (the HUD chip)"),
	},
	-- Analytics (G14) has NO remotes: AnalyticsService works only from the server (Systems/Analytics). Steps the server
	-- cannot see (a Group prompt shown, an invite prompt) come in through Rewards.GroupPromptReport / InviteReport.
	Rebirth = {
		-- c2s. confirmed must be exactly true (the second press). Power >= requirement, rebirths < 10, not carrying,
		-- no fight; at most one per Config.Rebirth.COOLDOWN_S (5); one save op.
		Request = c2s("{ confirmed: true }", 1, "M2-14"),
		-- s2c to owner. reason: 'power'|'max'|'state'|'cooldown'|'save'.
		Result = s2c("{ ok: boolean, reason: string?, rebirths: number?, placed: number?, crated: number? }", "M2-14"),
	},
	Shop = {
		-- c2s. The server replies with Shop.Quotes (fresh cash pack amounts) and Shop.State.
		Open = c2s("{}", 2, "M2-18"),
		-- s2c to owner. Cash pack amounts from the player's income now, each with a key valid Config.Shop.QUOTE_S (300).
		Quotes = s2c("{ packs: { [string]: { amount: number, quoteKey: string, expiresAt: number } } }", "M2-18"),
		-- c2s. key from Ids.PASSES / Ids.PRODUCTS. quoteKey required for a cash pack and must be the live quote (else
		-- 'stale' + new Quotes). Refused: not listed, pass owned, spin while restricted, Perfect Auto Punch without
		-- Auto Punch, a prompt already open, or the player in a fight or carrying. The server prompts.
		Buy = c2s("{ key: string, quoteKey: string? }", 1, "M2-18"),
		-- c2s. zone 1..6 on the saved zonesBeaten list, spinTickets >= 1, not restricted; ticket and boss one mutate.
		Spin = c2s("{ zone: number }", 1, "M2-18"),
		-- c2s. The Starter Pack offer was drawn on screen (funnel StarterPackShown). Accepted once per session, only
		-- after the server sent Shop.Offer.
		OfferSeen = c2s("{ key: string }", 1, "M2-18"),
		-- s2c to owner, on join and on change. passes: owned keys only.
		State = s2c("{ passes: { [string]: boolean }, policy: { randomItemsRestricted: boolean }, starterPackGiven: boolean, promptOpen: boolean }", "M2-18"),
		-- s2c to owner, after a prompt closes or a receipt is granted. reason: 'cancelled'|'stale'|'busy'|'owned'|
		-- 'restricted'|'needAuto'|'state'|'unknown'|'notSaving' (M6-SAVE-FIX A2: a developer product while the profile
		-- is not saving; no prompt opened).
		Grant = s2c("{ key: string, ok: boolean, reason: string?, amount: number?, uid: string?, creatureId: string? }", "M2-18"),
		-- s2c to owner. reason: 'zone'|'tickets'|'restricted'.
		SpinResult = s2c("{ ok: boolean, reason: string?, zone: number, creatureId: string?, tier: number?, uid: string? }", "M2-18"),
		-- s2c to owner. The Starter Pack offer, once per session after the first upgrade, until bought; the client
		-- shows it after the boss panel closes.
		Offer = s2c("{ key: string }", "M2-18"),
		-- M6-SAVE-FIX (audit A3), read-only. c2s {} (rate 1): "send me the prices"; changes nothing, does no lookup.
		-- s2c to owner, on join, after the server's price read at start (and its one later retry), and on request:
		-- prices = Robux per shop key as Roblox answered MarketplaceService:GetProductInfo (PriceInRobux), read once per
		-- key on the server and cached; a key whose read failed is absent and the client keeps Names.ui.prices.
		Prices = { kind = "event", dir = "both", payload = "c2s {} | s2c { prices: { [string]: number } }", rate = 1, owner = "M6-SAVE-FIX" },
		-- M7 COULD-HAVE [PET_PROMPTS, gui-couldhave 2026-12-02]: the "you could have had" line. c2s { pet: string } (rate 2): "may I show the line for
		-- this pet now?" (the client asks right after a collect / burst that a pet it does not own would have doubled; the server decides every cap,
		-- Systems/Offers.askCouldHave, and records nothing in the save). s2c { pet: string, ok: boolean, reason: string? }: ok = draw it. Off
		-- (flag) or refused: ok = false, nothing drawn. The tap on the line is reported with Shop.OfferSeen { key = the pet's pass key, offer = 'couldHave' }.
		CouldHave = { kind = "event", dir = "both", payload = "c2s { pet: string } | s2c { pet: string, ok: boolean, reason: string? }", rate = 2, owner = "M7-COULDHAVE" },
	},
	Offline = {
		-- s2c to owner, once on join when away >= 60 s and earned > 0. perBoss: { [uid] = amount }.
		Summary = s2c("{ seconds: number, total: number, perBoss: { [string]: number } }", "M2-14"),
		-- c2s. Only while a summary is pending; a second collect is refused.
		Collect = c2s("{}", 1, "M2-14"),
		-- s2c to owner. reason: 'none'.
		Result = s2c("{ ok: boolean, reason: string?, amount: number? }", "M2-14"),
	},
	Profile = {
		-- s2c to owner, partial: only the fields that changed (all of them once on join). After each applied bag beat:
		-- the new power. saving=false: the profile failed to load and is a temp profile (Profile.Notice notSaving).
		Changed = ev("s2c", "{ power: number?, cash: number?, boughtCash: number?, strengthLevel: number?, speedLevel: number?, rebirths: number?, spinTickets: number?, zonesBeaten: {number}?, flags: { [string]: boolean }?, settings: { music: number, effects: number, shake: boolean, reducedMotion: boolean }?, saving: boolean?, upgrades: { [string]: number }?, petsShown: { string }? }"),
		-- M3-FC-1: upgrades and petsShown join the public keys (Schema.PUBLIC, M3-FC-2).
		-- c2s, STUDIO ONLY (ignored unless RunService:IsStudio()); json <= 1 KB; stored in TestHooks.reports[name].
		-- studioOnly (M2-02 N3): not created on a live server, so nothing queues on a remote nobody listens to.
		TestReport = { kind = "event", dir = "c2s", payload = "{ name: string, json: string }", studioOnly = true },
		-- c2s. Each 0..1, rounded to 0.05 by the server; one mutate (M2-09 handles it).
		Settings = c2s("{ music: number?, effects: number?, shake: boolean?, reducedMotion: boolean? } (each optional, at least one; the rest keep their saved value)", 2, "M2-09"),
		-- s2c to owner: a toast the server decides. kind from Ids.NOTICES; n = the number it shows, if any.
		Notice = s2c("{ kind: string, n: number? }", "any system"),
		-- c2s. The Upgrades or Rebirth screen opened (the Upgrade and Rebirth funnels' step 1, G14). screen one of
		-- Config.Analytics.SCREENS ('upgrades'|'rebirth'); anything else is ignored. Server: Systems/Analytics. (M5 G3 applied)
		-- W5-FIX-A (P3, SF3): also read by Systems/Tutorial (own listener and limiter): T12 Advance needs 'upgrades' seen at T11/T12.
		ScreenOpened = c2s("{ screen: string }", 2, "M5-AN-1"),
	},
} :: { [string]: { [string]: Spec } }

Net.FAMILY_COUNT = 17

-- ================================================================================================================
-- M6-CT-1 (requirements/m6-contract.md section 1). NO new remote and no new family for the contract: the hit weight, the bag
-- chain and the music area are client-only (computed from what the client already has: the fight boss model's CreatureId /
-- Variant attributes, the bag beats, ZoneLighting's zone). Two payloads GROW for the day-7 special (M6-D7-1 sends them); the
-- growth is appended here so this block stays apart from other tasks' edits to the table above (the wave gate merges).
-- ================================================================================================================
do
	local R = Net.FAMILIES.Rewards
	R.Quote.payload ..= " | M6-D7-1: once Config.Rewards.DAY7.LIVE, cards[7] = { kind: 'special', creatureId: Ids.SPECIAL, cash: number } (no tier; the client shows Names.creatures[creatureId], the SPECIAL chip and Ids.portraitKey(creatureId))"
	R.Result.payload ..= " | M6-D7-1: a day-7 claim has creatureId = Ids.SPECIAL and uid (the crate entry), plus cash"
end

-- ================================================================================================================
-- PTR-2 (requirements/playtime-rewards.md 4.2; scripter-playtime, 2026-12-01): the playtime gifts. Family PlaytimeRewards, behind
-- Config.Features PLAYTIME_REWARDS. Handled and sent by Systems/PlaytimeRewards; drawn by Ui/Rewards (PLAYTIME tab), Ui/Hud (chip),
-- Ui/Alerts (the "!"). Appended as its own block so it stays apart from other tasks' edits to the table above.
-- The client NEVER sends a time, an amount or an activity flag. Flag off: State c2s answers nothing, Claim answers Result 'off'.
-- Reasons (Result.reason): 'bad' (shape) | 'off' (flag) | 'state' (no profile, tutorial not done, in a fight, a claim already in
-- progress) | 'stale' (quote key unknown, expired, or of another day: a fresh State follows) | 'notYet' (seconds today < at) |
-- 'claimed' (already taken today) | 'save' (the write failed: nothing granted, nothing set).
-- ================================================================================================================
do
	local PT = (Config :: any).PlaytimeRewards
	local claimRate = if PT and typeof(PT.CLAIM_RATE) == "number" then PT.CLAIM_RATE else 2
	local stateRate = if PT and typeof(PT.STATE_RATE) == "number" then PT.STATE_RATE else 2
	Net.FAMILIES.PlaytimeRewards = {
		-- both. c2s {} (rate STATE_RATE): "the tab opened, send me a fresh one"; extra keys ignored; flag off: nothing sent.
		-- s2c to owner: on join, on an unlock, on a claim, on an active change, on the day change, on a c2s request (debounced
		-- STATE_DEBOUNCE_S except the request and the claim). Amounts are the server's, from the income NOW
		-- (Rewards.cashFor(Rewards.incomePerSecond, minutes x CASH_SCALE, min)), and a Claim with this quoteKey before expiresAt
		-- grants exactly them (shown = granted). held = the tutorial is not done (claimable is then 0). day / nextDayAt / expiresAt /
		-- nowUnix are unix seconds (os.time). gifts has #Config.PlaytimeRewards.GIFTS entries (8), in order.
		State = { kind = "event", dir = "both", rate = stateRate, owner = "PTR-2", payload = "c2s {} | s2c { enabled: boolean, day: number, seconds: number, active: boolean, held: boolean, claimable: number, gifts: { { index: number, at: number, kind: 'cash'|'boost'|'both', cash: number?, boost: string?, seconds: number?, state: 'locked'|'ready'|'claimed', big: boolean? } }, quoteKey: string, expiresAt: number, nextDayAt: number, nowUnix: number }" },
		-- c2s. index = an int 1..#GIFTS (Net.isInt), quoteKey = a string 1..64 (Net.isShortString). Refusals in this order, each
		-- answered on Result: bad, off, state, stale, notYet, claimed. Grant: ONE Session.mutate (claim "PlaytimeRewards") that
		-- re-checks the day and the bit on the record copy, sets the bit, adds the cash (earned, Session.ops.addCash(x, cash, false))
		-- and flushes the seconds; then Boosts.addTimed with no yield in between. A failed write: 'save', nothing granted.
		Claim = c2s("{ index: number, quoteKey: string }", claimRate, "PTR-2"),
		-- s2c to owner. The client's only source for the claim moment. action 'claim' (after each Claim) | 'carryOver' (the
		-- UTC day turned with unlocked, unclaimed gifts: granted at the turn, or at the next join; ok = true; index absent).
		-- cash = the cash granted (absent when 0); boost / seconds = the boost granted (a carry-over with two boost kinds: the
		-- longest here, and every one in `boosts`); boosts = { [Config.Boosts.TIMED key] = seconds } and indices = the gifts granted
		-- (carryOver only; both added by PTR-S-4, the rest is plan 4.2 as written).
		Result = s2c("{ action: 'claim'|'carryOver', ok: boolean, index: number?, reason: string?, cash: number?, boost: string?, seconds: number?, boosts: { [string]: number }?, indices: { number }? }", "PTR-2"),
	}
	Net.FAMILY_COUNT = 18 -- PTR-2: + PlaytimeRewards
end

-- ================================================================================================================
-- Leaderboards (scripter-leaderboards, 2026-12-01; team/verification/leaderboards.md "Contract"): the three weekly boards. Family
-- Leaderboards, behind Config.Features LEADERBOARDS. Sent by Systems/Leaderboards; drawn by Controllers/Leaderboards (builder-leaderboards).
-- No c2s remote changes a score: the only c2s is a passive re-send request. Flag off: nothing is sent, the request gets no answer.
-- ================================================================================================================
do
	Net.FAMILIES.Leaderboards = {
		-- both. s2c to owner: at join (after the player's own values are read), after every refresh of the server's cached top lists
		-- (one per refresh per player, every REFRESH_S 90 s + 0..30 s jitter), at the week rollover. c2s {} (Net rate 1/s, and at most
		-- one answer per Config.Leaderboards.REQUEST_COOLDOWN_S 10 s per player; passive: not activity): re-sends the cached payload,
		-- extra keys ignored. weekId = floor((unix - 345600) / 604800) (UTC weeks from Monday 00:00); endsAt = unix seconds of the next
		-- Monday 00:00 UTC. boards has exactly the keys time, power, cash, bosses. B = { top: { { rank: number, userId: number, name: string,
		-- value: number } } (0..10, rank order 1..n), you: { value: number, rank: number?, beyond: boolean } }. value = a whole number 0..2^53: time =
		-- seconds, power = Power, cash = cash earned, bosses = bosses captured (fight wins carried off; the client formats power and cash with Counters.short like the HUD). name = the
		-- display name, or "" when it could not be resolved (the client shows the skin's fallback word). you.rank only when the player is
		-- in the fetched top 100 (the server fetches 100, sends 10; the rank may lag the live you.value by one refresh); beyond =
		-- value > 0 and not in a full fetch of 100 (show "100+"); value 0 = no rank, beyond false. userId < 0 only for Studio stand-ins and the LbFake hook.
		State = { kind = "event", dir = "both", rate = 1, owner = "scripter-leaderboards", passive = true, payload = "c2s {} | s2c { weekId: number, endsAt: number, boards: { time: B, power: B, cash: B, bosses: B } }, B = { top: { { rank: number, userId: number, name: string, value: number } }, you: { value: number, rank: number?, beyond: boolean } }" },
	}
	Net.FAMILY_COUNT = 19 -- Leaderboards: + Leaderboards
end

-- ================================================================================================================
-- M7 (requirements/m7-contract.md section 1; scripter A owns this block in W1). NO new remote for the giant or the meter. ONE new c2s
-- remote (Profile.Seen, the calendar's "!"). Payload growth is appended here; with every M7 flag off no payload carries an M7 field.
-- Net.FAMILY_COUNT stays 19 (no new family).
-- ================================================================================================================
do
	-- c2s { key: 'calendar' } (rate 1/s): the client opened the calendar list. key in { 'calendar' } else 'bad' (dropped); flag CALENDAR
	-- on; once per session per key (later ones dropped); sets flags.CalendarSeen = true in one mutate. No answer. Handled by
	-- Systems/Calendar (scripter B); sent by Ui/EventChip (gui-designer).
	Net.FAMILIES.Profile.Seen = c2s("{ key: 'calendar' }", 1, "M7 scripter B (Systems/Calendar)")
	local E = Net.FAMILIES.Events
	E.State.payload ..= " | M7: + giant: { hour: number, endsAt: number, roamerId: string }? (a giant is up), giantNext: number? (server time"
		.. " of the next Boss Hour start; Boss Hours have no end since M7R2-C) [GIANT and BOSS_HOURS]; + titanHour: { endsAt: number }?, titanHourNext: number?,"
		.. " rushWeekend: { endsAt: number }?, rushWeekendNext: number? [CALENDAR]. Times on the server clock (GetServerTimeNow)"
	E.Announce.payload ..= " | M7 keys: giantSoon (zone, seconds), giantHere (zone), giantLeaving (zone, seconds), giantGone (zone),"
		.. " titanHourStart, rushWeekendStart (CALENDAR), meterFull (HUSS_METER, scripter B), underdog (userId, creatureId, count; W2)"
	local F = Net.FAMILIES.Fight
	F.Start.payload ..= " | M7: roamerId 'z1_giant' while a Boss Hour is live (GIANT and BOSS_HOURS); refused first in the order"
		.. " tutorial, closed, wonThisHour, then every existing refusal"
	F.State.payload ..= " | M7: + giant: { win: number, first: boolean, stars: number, boost: boolean, back: boolean }? on a giant win"
		.. " (Fight.decorate); refused reasons + 'tutorial' | 'closed' | 'wonThisHour' (the giant). W2 adds offer: 'fightLost'? and"
		.. " underdog: number? through Fight.decorate"
	local Bs = Net.FAMILIES.Base
	Bs.State.payload ..= " | M7: each special spot + stars: number? (1..4, only when it has any; GIANT / DAY7_ROTATION)"
	-- M7 W2 (scripter D, the W2 owner of this block; contract section 1 rows, and the day-7 rotation's own growth)
	local R = Net.FAMILIES.Rewards
	R.Quote.payload ..= " | M7 W2 [DAY7_ROTATION]: cards[7] + special: string (this week's special), give: 'new'|'star'|'back'|'full'"
		.. " (Ids.DAY7_GIVES), stars: number (the special's stars after the claim); creatureId = what the claim grants or stars (the special;"
		.. " for 'full' the Epic of the best zone, and kind 'boss' + tier, the pre-M6 row). A claim whose card no longer matches the profile"
		.. " (sold, starred, week moved) answers 'stale' + a new Quote, nothing granted"
	R.Result.payload ..= " | M7 W2 [DAY7_ROTATION]: a day-7 claim + special, give, stars (uid only when something went to the crate)"
	R.State.payload ..= " | M7 W2 [DAY7_ROTATION]: + nextSpecial: string? (next week's special; nil = COMING SOON, the rotation has one"
		.. " entry), nextOwned: boolean? (false = the silhouette with '???')"
	local Ca = Net.FAMILIES.Carry
	Ca.State.payload ..= " | M7 W2 [CARRY_STACK, scripter E]: + stack: { { uid, creatureId, level, bought, variant? } }? bottom to top, only"
		.. " with 2 or more; the payload's own fields stay the TOP boss"
	local O = Net.FAMILIES.Offline
	O.Summary.payload ..= " | M7 W2 [PET_PROMPTS, scripter C]: + cappedS: number? (seconds the pads were full), vaultCash: number? (cash the"
		.. " pet_vault's extra hours held), offer: 'offlineCapped'?"
	local Sh = Net.FAMILIES.Shop
	Sh.OfferSeen.payload ..= " | M7 W2 [PET_PROMPTS, scripter C]: + offer: string? = 'the pet tile was opened' (in Config.PetPrompts.ORDER AND"
		.. " offered to this player within OPEN_WINDOW_S, else dropped; once per offer); ignored while PET_PROMPTS is off"
	Sh.Buy.payload ..= " | M7 W2 [PET_PROMPTS, scripter C]: + offer: string? (attribution only, same validation; never changes price or"
		.. " eligibility); ignored while PET_PROMPTS is off"
	local Pr = Net.FAMILIES.Profile
	Pr.Notice.payload ..= " | M7 W2 [ZONE_GOALS, scripter C]: kind 'zoneReady' (n = the zone)"
end

-- ================================================================================================================
-- REL-UPG-3 (scripter-upgstale, 2026-12-01): the "client ready, resend" step. A RemoteEvent fired before ANY handler is connected is queued
-- and handed to the first handler that connects (create.roblox.com/docs/scripting/events/remote); a second module that connects later never
-- sees it. Several client modules listen to the same join-time state (Audio connects first, Ui/Upgrades last), so a quick join's snapshot
-- could reach only Audio, and states sent "only when changed" never came again (the Upgrades panel read every level as 1, REL-UPG-3).
-- Handled by Systems/ClientReady, sent by Controllers/ClientReady (after every client module has started).
-- ================================================================================================================
do
	-- both. c2s {} (passive, Net rate 1/s; extra keys ignored): "every listener is connected". The server answers at most once per
	-- Config.Ready.COOLDOWN_S per player (a request inside the window is dropped silently). Answer, owner only: s2c { phase = 'begin',
	-- expect = { "Family.Name" } } (the states it is about to re-send), then every join-time owner state again, forced (each an idempotent
	-- state, never a one-off event), then s2c { phase = 'done' }. Reliable events arrive in order, so 'done' means "all of them are in".
	-- A request before the profile is live is held and answered Config.Ready.JOIN_SETTLE_S after the join (the join's own sends go first).
	Net.FAMILIES.Profile.Ready = { kind = "event", dir = "both", rate = 1, passive = true, owner = "REL-UPG-3", payload = "c2s {} | s2c { phase: 'begin'|'done', expect: { string }? }" }
end

-- ================================================================================================================
-- ADMIN-GIFT (scripter-gift, 2026-12-02; team/decisions.md "Creator pet gifts"): the creator gives pets for free. Handled and sent by
-- Systems/AdminGift; drawn by Ui/AdminGift. No new family (Net.FAMILY_COUNT stays 19). Who is the creator is decided ONLY on the server
-- (Config.Admin.CREATORS, checked on every Gift call). A call from anyone else is refused silently: no answer, nothing written, one
-- ServerIssue 'adminRefused' row. Non-creators are never sent GiftAccess or GiftState.
-- ================================================================================================================
do
	local A = (Config :: any).Admin
	local giftRate = if A and typeof(A.GIFT_RATE) == "number" then A.GIFT_RATE else 4
	-- c2s (creators only). action 'list' = send me GiftState; 'give' / 'remove' need userId (Net.isInt; a player in THIS server) and petId
	-- (one of Config.Pets.ORDER). Refusals (answered on GiftState with ok false, creators only): 'bad' (shape) | 'rate' (over ACTION_RATE)
	-- | 'target' (not in this server, or no live profile) | 'owned' (give: already owned, bought or given) | 'notGifted' (remove: no gift
	-- to take back; a bought pet is never removed) | 'save' (the write failed: nothing changed).
	-- Offline (TEAM CALL ADMIN-GIFT-2): 'pend' / 'unpend' add or take back a PENDING gift for userId (an int >= 1, petId as above; a userId
	-- in this server gets the normal give instead), 'peek' (userId only) reads it. Each answers GiftState with pending = { userId, name, pets }.
	Net.FAMILIES.Profile.Gift = c2s("{ action: 'list'|'give'|'remove'|'peek'|'pend'|'unpend', userId: number?, petId: string? }", giftRate, "ADMIN-GIFT (Systems/AdminGift)")
	-- s2c, ONLY to a creator: on join (again at Config.Admin.RESEND_S) { on = true }: build the GIFT button. { on = false } only to a player
	-- who was told on = true and no longer is (the Studio AdminAs hook).
	Net.FAMILIES.Profile.GiftAccess = s2c("{ on: boolean }", "ADMIN-GIFT (Systems/AdminGift)")
	-- s2c, ONLY to a creator: after every Gift call and when the server's players or their pets change. players = everyone in this server
	-- (<= Config.Admin.MAX_ROWS): pets[petId] = 'bought' (Roblox) | 'gift' | 'both'; a pet not owned is absent.
	Net.FAMILIES.Profile.GiftState = s2c("{ ok: boolean, action: string?, reason: string?, userId: number?, petId: string?, pending: { userId: number, name: string, pets: { string } }?, players: { { userId: number, name: string, user: string, pets: { [string]: 'bought'|'gift'|'both' } } } }", "ADMIN-GIFT (Systems/AdminGift)")
	-- s2c to the RECEIVER of a gift: petId given, from = the giver's display name (else user name). The client toasts it (Names.ui.adminGift.toast).
	Net.FAMILIES.Profile.Gifted = s2c("{ petId: string, from: string }", "ADMIN-GIFT (Systems/AdminGift)")
end

-- PTR-2 (requirements/playtime-rewards.md 4.1): Net.onActivity(fn(player, family, name)), SERVER only. fn runs whenever any c2s
-- remote of the contract (every c2s / both entry; not the Studio-only TestReport) is received from that player with a table
-- payload (the shape check). Activity is "this player is at the keyboard", for the playtime clock's idle pause; nothing else may
-- read it. TEAM CALL PTR-S-1: it listens on the remotes itself instead of a line inside Net.onServerEvent (that function was not
-- edited while other agents work in this file), so a call the rate limiter drops still counts as activity (harmless: the player
-- is pressing things). Errors in fn never reach the remote's connection.
local activityFns: { (Player, string, string) -> () } = {}
local activityHooked = false
function Net.onActivity(fn: (Player, string, string) -> ())
	assert(RunService:IsServer(), "Net.onActivity is server only")
	table.insert(activityFns, fn)
	if activityHooked then
		return
	end
	activityHooked = true
	for family, specs in pairs(Net.FAMILIES) do
		for name, s in pairs(specs) do
			if (s.dir == "c2s" or s.dir == "both") and s.kind ~= "function" and not s.studioOnly and not s.passive then
				local ok, r = pcall(Net.get, family, name)
				if ok and r then
					r.OnServerEvent:Connect(function(player: Player, payload: any)
						if typeof(payload) ~= "table" then
							return
						end
						for _, f in ipairs(activityFns) do
							pcall(f, player, family, name)
						end
					end)
				end
			end
		end
	end
end

local CLASS = { event = "RemoteEvent", unreliable = "UnreliableRemoteEvent", ["function"] = "RemoteFunction" }

-- Server only, once, from Main.server.lua, before any system starts.
function Net.serverInit()
	assert(RunService:IsServer(), "Net.serverInit is server only")
	local root = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
	root.Name = "Remotes"
	for family, specs in pairs(Net.FAMILIES) do
		local folder = root:FindFirstChild(family) or Instance.new("Folder")
		folder.Name = family
		for name, spec in pairs(specs) do
			if spec.studioOnly and not RunService:IsStudio() then
				continue
			end
			local existing = folder:FindFirstChild(name)
			if existing and existing.ClassName ~= CLASS[spec.kind] then
				existing:Destroy()
				existing = nil
			end
			if not existing then
				local r = Instance.new(CLASS[spec.kind])
				r.Name = name
				r.Parent = folder
			end
		end
		folder.Parent = root
	end
	root.Parent = ReplicatedStorage
end

local function spec(family: string, name: string): Spec
	local specs = Net.FAMILIES[family]
	local s = specs and specs[name]
	assert(s, ("Net: no remote %s.%s in the contract"):format(family, name))
	return s :: Spec
end
Net.spec = spec

-- Either side: the remote instance for Family.Name. Errors on a name that is not in FAMILIES.
function Net.get(family: string, name: string): any
	spec(family, name)
	local root = ReplicatedStorage:WaitForChild("Remotes", 10)
	assert(root, "Net: ReplicatedStorage.Remotes missing (server not started?)")
	local f = (root :: Instance):WaitForChild(family, 10)
	assert(f, ("Net: family %s not created"):format(family))
	local r = (f :: Instance):WaitForChild(name, 10)
	assert(r, ("Net: remote %s.%s not created"):format(family, name))
	return r
end

-- Rate limit: at most `perSec` calls per player per remote in any 1 s window (sliding).
local stamps: { [Player]: { [string]: { number } } } = {}
if RunService:IsServer() then
	Players.PlayerRemoving:Connect(function(p)
		stamps[p] = nil
	end)
end

function Net.rateOk(player: Player, key: string, perSec: number): boolean
	local byKey = stamps[player]
	if not byKey then
		byKey = {}
		stamps[player] = byKey
	end
	local list = byKey[key]
	if not list then
		list = {}
		byKey[key] = list
	end
	local now = os.clock()
	while #list > 0 and now - list[1] >= 1 do
		table.remove(list, 1)
	end
	if #list >= perSec then
		local d = TestHooks.reports._dropped
		d[key] = (d[key] or 0) + 1
		return false
	end
	table.insert(list, now)
	return true
end

-- NET-RATE-2: the remotes' front door is a token bucket: `perSec` tokens a second, up to `burst` saved (default 2 x perSec, at least 2).
-- Same sustained limit as the old 1 s window, but a lag burst (events queued during a stall, delivered in one frame) is not refused.
-- Net.rateOk (sliding window) stays for accepted-action guards (Training.BUY_RATE, Offers, Tutorial).
Net.BURST = {} :: { [string]: number } -- per "Family.Name" override; none needed today
local buckets: { [Player]: { [string]: { tokens: number, at: number } } } = {}
if RunService:IsServer() then
	Players.PlayerRemoving:Connect(function(p)
		buckets[p] = nil
	end)
end
function Net.limitOk(player: Player, key: string, perSec: number, burst: number?): boolean
	local cap = burst or Net.BURST[key] or math.max(2, perSec * 2)
	local byKey = buckets[player]
	if not byKey then
		byKey = {}
		buckets[player] = byKey
	end
	local now = os.clock()
	local b = byKey[key]
	if not b then
		b = { tokens = cap, at = now }
		byKey[key] = b
	end
	b.tokens = math.min(cap, b.tokens + (now - b.at) * perSec)
	b.at = now
	if b.tokens < 1 then
		local d = TestHooks.reports._dropped
		d[key] = (d[key] or 0) + 1
		return false
	end
	b.tokens -= 1
	return true
end

-- Calls per second allowed for a c2s remote: the entry's rate (M2), else Config.Punch.RATE["Family.Name"] (M1).
function Net.rateFor(family: string, name: string): number?
	local s = spec(family, name)
	if s.rate then
		return s.rate
	end
	return Config.Punch.RATE[family .. "." .. name]
end

-- REL-AN-2: server only, set by Systems/Analytics.start: told of every c2s drop below (why 'rate' | 'shape'); it reports each
-- (player, remote, why) once per server visit. Never lets an error reach the remote's connection.
Net.onDropped = nil :: ((Player, string, string) -> ())?
local function dropped(player: Player, key: string, why: string)
	local fn = Net.onDropped
	if fn then
		pcall(fn, player, key, why)
	end
end

-- Server: hook a c2s remote. Rate-limited by Net.rateFor (required for every c2s remote); a payload that is not
-- a table is dropped. handler(player, payload) does every other check.
function Net.onServerEvent(family: string, name: string, handler: (Player, any) -> ()): RBXScriptConnection
	assert(RunService:IsServer(), "Net.onServerEvent is server only")
	local s = spec(family, name)
	assert(s.dir ~= "s2c", ("Net: %s.%s is server-to-client"):format(family, name))
	local key = family .. "." .. name
	assert(typeof(Net.rateFor(family, name)) == "number", "Net: no rate limit for " .. key)
	return Net.get(family, name).OnServerEvent:Connect(function(player: Player, payload: any)
		local perSec = Net.rateFor(family, name) :: number
		if not Net.limitOk(player, key, perSec) then -- NET-RATE-2: token bucket (burst 2 x rate)
			dropped(player, key, "rate")
			return
		end
		if typeof(payload) ~= "table" then
			dropped(player, key, "shape")
			return
		end
		handler(player, payload)
	end)
end

-- Server: send a s2c remote to one player / to everyone / to players within `radius` studs of `pos` except `except`.
-- Unreliable payloads must stay under 900 bytes (engine cap 1000).
function Net.fire(family: string, name: string, player: Player, payload: any)
	Net.get(family, name):FireClient(player, payload)
end
function Net.fireAll(family: string, name: string, payload: any)
	Net.get(family, name):FireAllClients(payload)
end
function Net.fireNear(family: string, name: string, pos: Vector3, radius: number, except: Player?, payload: any)
	local r = Net.get(family, name)
	for _, p in ipairs(Players:GetPlayers()) do
		local root = p ~= except and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root and ((root :: BasePart).Position - pos).Magnitude <= radius then
			r:FireClient(p, payload)
		end
	end
end

-- Validation helpers for handlers (NaN and infinity first: they defeat < and >).
function Net.isNumber(x: any, lo: number?, hi: number?): boolean
	if typeof(x) ~= "number" or x ~= x or math.abs(x) == math.huge then
		return false
	end
	if lo and x < lo then
		return false
	end
	if hi and x > hi then
		return false
	end
	return true
end

function Net.isInt(x: any, lo: number?, hi: number?): boolean
	return Net.isNumber(x, lo, hi) and x % 1 == 0
end

function Net.isOneOf(x: any, set: { string }): boolean
	if typeof(x) ~= "string" then
		return false
	end
	return table.find(set, x) ~= nil
end

function Net.isShortString(x: any, maxLen: number): boolean
	return typeof(x) == "string" and #x <= maxLen and utf8.len(x) ~= nil
end

return Net
