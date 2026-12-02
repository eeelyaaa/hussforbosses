--!strict
-- Systems/Offline: "While you were away" (brief system 11; m2-contract.md C "Offline.*" with [M2-02 M9]). M2-14.
--
-- The amount is the fill of the player's own pads while away, never new money. On join (and on the Rejoin and LeaveAt
-- hooks) the server works out, for each boss on a spot, with the saved leave time `leftAt` and its own clock
-- (Zones.now(): server time + the ClockOffset hook, the same clock the pads fill on):
--     earned = onPad(now) - onPad(leftAt)      (Income.onPad: whole seconds, the 2-hour pad cap, cash already on the
--                                               pad counting toward the cap, rebirth and 2x Cash multipliers)
-- floored to whole cash. Shown (Offline.Summary) only when away >= MIN_AWAY_S and the total > 0.
-- Offline.Collect {} (only while a summary is pending, once): ONE mutate settles each listed boss's pad and moves
-- min(earned, padCash) from that pad to cash (earned cash). A boss no longer on the same spot (sold, picked up and
-- placed elsewhere, rebirth) pays 0, and a pad already walked over pays only what is left on it, so the
-- summary can never pay on top of the pads. Auto Punch and Power never run offline (nothing here touches them).
-- M6-D7-1: the day-7 special earns offline at B AT LOGOUT: Income.onPad reads B from the saved bosses (no carry is saved), which
-- are the bosses on their spots when the player left; a boss placed after the join moves B only after Income settles the
-- special at the old B (Income.refreshBest), so the offline stretch is never re-priced.
--
-- API: Offline.compute(player) -> summary?   Offline.pending(player) -> summary?   Offline.collect(player) -> number?
--      Offline.cancel(player)  (Systems/Rebirth: a rebirth clears the pads, so the pending summary closes, pays 0)
-- Hook LeaveAt (state, Studio): seconds n: leftAt and every pad stamp move back n seconds (as if the player had left
--      n seconds ago with the pads as they are), then the join's computation runs again (summary if >= 60 s).
-- M7 W2 (scripter C, 2026-12-02; m7-spec 7.2, 7.3; m7-contract.md section 1), only while PET_PROMPTS is on, Offline.Summary gains:
--   cappedS    seconds EVERY pad with income was full (the least of the pads: each pad's fill moment from the cash it held at the
--              leave, its rate and the owner's pad cap now; the true "your pads were full for ..."), when > 0
--   vaultCash  the Vault Hamster's share (owners only): what the pads earned at the cap now minus what they would have earned at the
--              cap without the pet's +4 h (Config.Pets.BENEFITS.pet_vault), when > 0 (the bonus chip's "+$")
--   offer      'offlineCapped' when Systems/Offers lets the tile show (cappedS >= its OVER_CAP_S and every cap; decided once per summary)
-- With the flag off the payload is exactly M6's.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Analytics = require(script.Parent.Analytics) -- AN-1 (G14)
local Net = require(Shared.Net)
local TestHooks = require(Shared.TestHooks)
local Session = require(script.Parent.Parent.Data.Session)
local Zones = require(script.Parent.Zones)
local Income = require(script.Parent.Income)
local Passes = require(script.Parent.Passes) -- M6-PET-1: the join's summary waits for the pass answers (Passes.answered)
local Offers = require(script.Parent.Offers) -- M7 W2: the offlineCapped pet tile (PET_PROMPTS)

local Offline = {}

type Entry = { amount: number, spot: number }
type Pending = { seconds: number, total: number, perBoss: { [string]: Entry }, at: number, gen: number, cappedS: number?, vaultCash: number?, offer: string? }

local pendings: { [Player]: Pending } = {}
local gens: { [Player]: number } = {}

Offline.stats = { summaries = {} :: { any }, collects = {} :: { any } }

local function push(list: { any }, e: any)
	table.insert(list, e)
	if #list > 50 then
		table.remove(list, 1)
	end
end

local function payload(s: Pending): any
	local per = {}
	for uid, e in pairs(s.perBoss) do
		per[uid] = e.amount
	end
	-- M7 W2: the PET_PROMPTS fields (set only while the flag is on, so an off server sends M6's payload)
	return { seconds = s.seconds, total = s.total, perBoss = per, cappedS = s.cappedS, vaultCash = s.vaultCash, offer = s.offer }
end

-- M7 W2: (cappedS, vaultCash) for a summary (pure read). p = the profile copy the summary was worked out on, total = its total.
-- cappedS: the least, over the pads with income, of the seconds the pad was full (nil without one). vaultCash: owners of the Vault
-- Hamster only, total minus the same stretch worked out at the cap without the pet's hours (nil when 0).
function Offline.capInfo(player: Player, p: any, now: number, mult: number, total: number): (number?, number?)
	local cap = Income.capSeconds(player)
	local minFull: number? = nil
	for _, b in ipairs(p.bosses) do
		local rate = Income.rate(p, b, mult)
		if rate > 0 then
			local c0 = Income.onPad(p, b, p.leftAt, mult, cap) -- the cash the pad held at the leave
			local fullAt = p.leftAt + math.max(0, (rate * cap - c0) / rate)
			local full = math.max(0, math.floor(now - fullAt))
			minFull = if minFull == nil then full else math.min(minFull, full)
		end
	end
	local vaultCash: number? = nil
	local pass = Config.Pets.PASS.pet_vault
	local extra = Config.Pets.BENEFITS.pet_vault.padCap.add
	if pass and typeof(extra) == "number" and extra > 0 and Passes.owns(player, pass) then
		local less = math.max(0, cap - extra)
		local lessTotal = 0
		for _, b in ipairs(p.bosses) do
			local before = Income.onPad(p, b, p.leftAt, mult, less)
			local after = Income.onPad(p, b, now, mult, less)
			lessTotal += math.max(0, math.floor(after - before))
		end
		if total - lessTotal > 0 then
			vaultCash = total - lessTotal
		end
	end
	return if minFull and minFull > 0 then minFull else nil, vaultCash
end

local function send(player: Player, s: Pending)
	if player.Parent == Players then
		Net.get("Offline", "Summary"):FireClient(player, payload(s))
	end
end

-- Works out what the pads earned while away. Pure read; returns the summary or nil (nothing to show).
-- M6-PET-1: from / at = the join's copy of the profile and the join's clock (begin takes them before it waits for the pass
-- answers, so a settle that runs meanwhile, Boosts.joinResume's, cannot empty the stretch); nil = the live profile, now.
function Offline.compute(player: Player, from: any?, at: number?): (Pending?, number)
	local p = from or Session.get(player)
	if not p or type(p.leftAt) ~= "number" or p.leftAt <= 0 then
		return nil, 0
	end
	local now = at or Zones.now()
	local away = math.floor(now - p.leftAt)
	if away < Config.Offline.MIN_AWAY_S then
		return nil, away
	end
	local mult = Income.multNoTimed(player, p) -- M5 G2 (R-1 P2): timed boosts never count offline
	local per: { [string]: Entry } = {}
	local total = 0
	for _, b in ipairs(p.bosses) do
		local before = Income.onPad(p, b, p.leftAt, mult)
		local after = Income.onPad(p, b, now, mult)
		local e = math.floor(after - before)
		if e > 0 then
			per[b.uid] = { amount = e, spot = b.spot }
			total += e
		end
	end
	if total <= 0 then
		return nil, away
	end
	local s: Pending = { seconds = away, total = total, perBoss = per, at = now, gen = 0 }
	if Config.Features.on("PET_PROMPTS") then
		s.cappedS, s.vaultCash = Offline.capInfo(player, p, now, mult, total) -- M7 W2
	end
	return s, away
end

function Offline.pending(player: Player): any
	local s = pendings[player]
	return s and payload(s)
end

-- Auto Collect (requirements/auto-collect-pass.md): os.clock() seconds since the pending summary was held, or nil when none is
-- pending; and whether this join's summary has been worked out yet (false from the join until begin has computed it, which
-- can wait up to PASS_WAIT_S for the pass answers), so nothing drains the pads before the summary reads them.
local heldAt: { [Player]: number } = {}
local decided: { [Player]: boolean } = {}
function Offline.pendingAge(player: Player): number?
	if pendings[player] == nil then
		return nil
	end
	return os.clock() - (heldAt[player] or os.clock())
end
function Offline.ready(player: Player): boolean
	return decided[player] == true
end

-- Computes and (if there is something) holds the summary, then sends it at each SEND_AT_S while not collected.
local function begin(player: Player, atJoin: boolean?)
	gens[player] = (gens[player] or 0) + 1
	local gen = gens[player]
	local started = os.clock()
	-- M6-PET-1: a join waits for every pass's first answer (Vault Hamster's pad cap, Penny Pig's income) before it computes,
	-- on a copy of the pads and the clock as they were at the join (the income gate's join settle runs in the meantime)
	local snap, at = nil, nil
	if atJoin == true and not Passes.answered(player) then
		local live = Session.get(player)
		if live then
			snap = table.clone(live)
			local bosses = {}
			for i, b in ipairs(live.bosses) do
				bosses[i] = table.clone(b)
			end
			snap.bosses = bosses
			at = Zones.now()
		end
	end
	if snap ~= nil then
		while not Passes.answered(player) and os.clock() - started < Config.Offline.PASS_WAIT_S do
			task.wait(0.05)
			if gens[player] ~= gen or player.Parent ~= Players or not Session.get(player) then
				return
			end
		end
	end
	local waited = os.clock() - started
	local s, away = Offline.compute(player, snap, at)
	push(Offline.stats.summaries, { userId = player.UserId, away = away, shown = s ~= nil, total = s and s.total or 0, at = os.clock(), waited = waited, answered = Passes.answered(player) })
	TestHooks.reports.offline = { userId = player.UserId, away = away, shown = s ~= nil, summary = s and payload(s) or nil, waited = waited, answered = Passes.answered(player), capSeconds = Income.capSeconds(player) }
	if not s then
		pendings[player] = nil
		decided[player] = true
		return
	end
	s.gen = gen
	-- M7 W2: the offlineCapped tile, decided once per summary (Systems/Offers writes offers and holds every cap)
	if Config.Features.on("PET_PROMPTS") then
		local okO, offer = pcall(Offers.offlineCapped, player, s.cappedS)
		if okO then
			s.offer = offer
		else
			warn("[HFB] Offline: Offers.offlineCapped failed: " .. tostring(offer))
		end
		TestHooks.reports.offline.summary = payload(s)
	end
	pendings[player] = s
	heldAt[player] = os.clock()
	decided[player] = true
	print(("[HFB][offline] %d away %d s, earned $%d on %d pads"):format(player.UserId, away, s.total, (function()
		local n = 0
		for _ in pairs(s.perBoss) do
			n += 1
		end
		return n
	end)()))
	for _, t in ipairs(Config.Offline.SEND_AT_S) do
		task.wait(math.max(0, started + t - os.clock())) -- from the join (the pass wait counts toward the first send)
		local cur = pendings[player]
		if cur ~= s or gens[player] ~= gen then
			return
		end
		send(player, s)
	end
end

local function result(player: Player, ok: boolean, reason: string?, amount: number?)
	if player.Parent == Players then
		Net.get("Offline", "Result"):FireClient(player, { ok = ok, reason = reason, amount = amount })
	end
end

-- Collect: one mutate that takes the offline amount from the pads. Returns the amount paid (nil when refused).
function Offline.collect(player: Player): number?
	local s = pendings[player]
	if not s then
		result(player, false, "none")
		return nil
	end
	pendings[player] = nil -- collect once: a second Collect finds nothing pending
	local now = Zones.now()
	local mult = Income.multNoTimed(player) -- M5 G2 (R-1 P2)
	local paid = 0
	local ok = Session.mutate(player, function(q)
		paid = 0
		for _, b in ipairs(q.bosses) do
			local e = s.perBoss[b.uid]
			if e and b.spot == e.spot then
				local onPad = Income.settleOp(q, b, now, mult)
				local take = math.min(e.amount, onPad)
				if take > 0 then
					b.padCash = onPad - take
					Session.ops.addCash(q, take, false)
					paid += take
				end
			end
		end
	end)
	if not ok then
		pendings[player] = s -- nothing applied: the player may try again
		result(player, false, "none")
		return nil
	end
	push(Offline.stats.collects, { userId = player.UserId, shown = s.total, paid = paid, at = os.clock() })
	if paid > 0 then
		Analytics.economyNow(player, "offline", paid) -- AN-1
	end
	TestHooks.reports.offlineCollect = { userId = player.UserId, shown = s.total, paid = paid }
	result(player, true, nil, paid)
	return paid
end

-- A rebirth (or anything else that clears the pads) ends the pending summary: the screen closes, nothing is paid.
function Offline.cancel(player: Player)
	gens[player] = (gens[player] or 0) + 1
	if pendings[player] then
		pendings[player] = nil
		result(player, false, "none")
	end
end

function Offline.start()
	Net.onServerEvent("Offline", "Collect", function(player, _payload)
		Offline.collect(player)
	end)
	Session.onJoin(function(player)
		decided[player] = false -- Auto Collect waits until this join's summary is worked out
		begin(player, true)
	end)
	Players.PlayerRemoving:Connect(function(player)
		pendings[player] = nil
		gens[player] = nil
		heldAt[player] = nil
		decided[player] = nil
	end)
	-- Studio: LeaveAt n -> leftAt = now - n and every pad stamp n seconds earlier, then the join's computation again.
	TestHooks.onSet("LeaveAt", function(v)
		if not Net.isNumber(v, 0, 1e7) then
			if v ~= nil then
				warn("[HFB] hook LeaveAt ignored: " .. tostring(v))
			end
			return
		end
		for _, player in ipairs(Players:GetPlayers()) do
			if Session.get(player) then
				local now = Zones.now()
				local ok = Session.mutate(player, function(q)
					q.leftAt = math.max(0, now - v)
					for _, b in ipairs(q.bosses) do
						b.padStamp = math.max(0, b.padStamp - v)
					end
				end)
				if ok then
					task.spawn(begin, player)
				else
					warn("[HFB] hook LeaveAt: mutate refused")
				end
			end
		end
	end)
end

return Offline
