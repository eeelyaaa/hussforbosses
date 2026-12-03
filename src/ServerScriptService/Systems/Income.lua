--!strict
-- Systems/Income: what a placed boss earns and collecting it (brief systems 8, 9, 12; m2-contract.md C, D).
-- No loop per boss: each saved boss holds `padCash` (cash settled on its pad) and `padStamp` (server time it was last
-- settled). The cash on its pad at server time `now`, in whole seconds (TEAM CALL M1-11e) and capped at two hours of
-- its income (brief 8):
--     rate   = Config.Zones.INCOME[creatureId] x EARN_SCALE x LEVEL_MULT(level) x REBIRTH_MULT(rebirths) x (2 with 2x Cash)
--              (REL75-CASH: Config.Income.EARN_SCALE applied once, in perSecond; baseOf / baseFor stay unscaled for prices)
--     secs   = clamp(floor(now - padStamp), 0, cap)            (a stamp from the future counts 0: M2-02 N7)
--     onPad  = max(padCash, min(padCash + rate x secs, rate x cap))
--     cap    = the owner's Boosts padCap (M3-F6-1: Config.Base.PAD_CAP_S + Pad Vault track + pet_vault, 2 h .. 10 h);
--              callers may pass it, else it is the owner's found from the boss uid ("<userId>-<n>", Session.newUid).
-- Settling writes onPad into padCash and moves padStamp on by secs (or to now when the pad is full, so it stopped
-- filling at the cap). The multipliers apply to the whole unsettled stretch when it settles (M2-02 N5), EXCEPT that
-- anything raising income or padCap settles every pad at the old values first: Training's cash/vault buys, and a pass
-- bought or flipped (M3-06 SF2, TEAM CALL M3-06-SF2: Income.settleAt through Boosts.refresh's settle).
-- A boss its owner is carrying (picked up, origin "spot") earns nothing while carried: its rate is 0.
-- Collect: the owner's root within COLLECT_RANGE of the cash pad (server-side test each Heartbeat): one mutate settles
-- that pad and moves its padCash to cash (Session.ops.addCash, earned). Sends Base.Collected; the first collect > 0
-- marks the funnel's FirstCashCollected.
-- For other systems (Offline M2-14, Rebirth M2-14): Income.mult, Income.rate, Income.settleOp (pure, on a
-- profile table inside their own mutate), Income.onPad.
-- M6-D7-1 (m6-contract.md s6, TEAM CALL M6-CT1-4; m6-design.md GD-1 s1.2): the day-7 special (Ids.isSpecial) earns like an Epic
-- of B = Income.bestZone(p), the highest Ids.homeZone among the owner's placed bosses that are not specials and not being
-- carried (1 if none): base = Config.Zones.INCOME[Ids.creature(B, DAY7.INCOME_TIER)] x DAY7.INCOME_MULT. Every other id ignores B.
-- Income.perSecond(creatureId, level, variant, bestZone?) takes B; Income.rate / settleOp / onPad find it from the profile.
-- Settle before B changes (vault/inbox/notes/2026-11-28-settle-accruals-before-rate-or-cap-upgrades.md): Base settles every
-- special's pad first thing in each mutate that changes the placed set (Income.settleSpecials), and a listener here catches
-- every other path (a carry that ends, the GrantBoss hook, rebirth): when B moves it settles the specials at the OLD B up to
-- now, then publishes the plot attribute `BestZone` (int 1..6) the client's income readers use.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Ids = require(Shared.Ids) -- M6-D7-1: the special's income follows the best placed zone
local Analytics = require(script.Parent.Analytics) -- AN-1 (G14)
local Net = require(Shared.Net)
local Session = require(script.Parent.Parent.Data.Session)
local Zones = require(script.Parent.Zones)
local Bag = require(script.Parent.Bag)
local Funnel = require(script.Parent.Funnel)
local Boosts = require(script.Parent.Boosts) -- M3-FC-1: income (Cash Boost track, pet_cash = the 2x Cash pass)

local Income = {}

-- Studs above the cash pad's top the root may be and still collect (a jump onto the pad counts).
local PAD_HEIGHT = 8

Income.stats = { collects = {} :: { any }, settles = {} :: { any } }

-- M4-F10-1: a boss variant's income factor (a Titan: Config.Events.TITAN.INCOME_MULT, D 6.1); 1 for an ordinary boss.
function Income.variantMult(variant: string?): number
	if variant == "titan" then
		return Config.Events.TITAN.INCOME_MULT
	end
	return 1
end

-- M6-D7-1: B, the owner's best placed zone: the highest Ids.homeZone among p.bosses that are not specials and not the boss
-- carried off its spot (p.carry origin "spot"); 1 if none. Pure, never yields.
function Income.bestZone(p: any): number
	local z = 1
	if type(p) == "table" and type(p.bosses) == "table" then
		local c = p.carry
		local carriedUid = if type(c) == "table" and c.origin == "spot" then c.uid else nil
		for _, b in ipairs(p.bosses) do
			if type(b) == "table" and not Ids.isSpecial(b.creatureId) and (carriedUid == nil or b.uid ~= carriedUid) then
				local hz = Ids.homeZone(b.creatureId)
				if typeof(hz) == "number" and hz > z then
					z = hz
				end
			end
		end
	end
	return math.clamp(math.floor(z), 1, Config.Zones.count()) -- M7.5: the live zones (6; 7 while ZONE7 is on)
end

-- M6-SEC H1 (TEAM CALL M6-SEC-1): the zone a special's UPGRADE is priced at for this owner: Config.Upgrades.specialPriceZone of
-- B and the saved zonesBeaten (so picking up or selling the top boss never makes it cheaper). Income still uses B. Pure.
function Income.upgradeZone(p: any): number
	return Config.Upgrades.specialPriceZone(Income.bestZone(p), if type(p) == "table" then p.zonesBeaten else nil)
end

-- M6-D7-1: a creature's base income a second (level 1, no multipliers), or nil for an unknown id. The special's is the Epic
-- (DAY7.INCOME_TIER) of zone bestZone (1 when not given) x DAY7.INCOME_MULT; every other id ignores bestZone.
-- M7 (scripter A, W1; contract section 4): every special earns like its tier (Ids.SPECIAL_TIERS; Champ Roo DAY7.INCOME_TIER) of B x its
-- row's incomeMult (Config.Specials.ROWS; Champ Roo DAY7.INCOME_MULT) x (1 + Specials.STAR_STEP x stars). Champ Roo's M6 numbers are the
-- stars = 0 case, unchanged. stars: the owner's specials[id].stars (nil / 0 = none; clamped to STARS_MAX).
function Income.starMult(stars: number?): number
	local S = (Config :: any).Specials
	local n = if typeof(stars) == "number" and stars == stars then math.clamp(math.floor(stars), 0, if S then S.STARS_MAX else 4) else 0
	return 1 + (if S then S.STAR_STEP else 0.25) * n
end

-- The stars of a special for its owner's profile (0 when none or not a special).
function Income.starsOf(p: any, creatureId: string): number
	local sp = type(p) == "table" and type(p.specials) == "table" and p.specials[creatureId]
	local n = if type(sp) == "table" then sp.stars else nil
	return if typeof(n) == "number" and n == n and n > 0 then n else 0
end

function Income.baseOf(creatureId: string, bestZone: number?, stars: number?): number?
	if Ids.isSpecial(creatureId) then
		local D = (Config.Rewards :: any).DAY7
		local S = (Config :: any).Specials
		local row = S and S.ROWS and S.ROWS[creatureId]
		local champ = creatureId == Ids.SPECIAL
		local tier = if champ then D.INCOME_TIER else ((Ids :: any).SPECIAL_TIERS and (Ids :: any).SPECIAL_TIERS[creatureId] or D.INCOME_TIER)
		local mult = if champ or type(row) ~= "table" then D.INCOME_MULT else row.incomeMult
		local z = math.clamp(math.floor(tonumber(bestZone) or 1), 1, Config.Zones.count())
		local b = Config.Zones.INCOME[Ids.creature(z, tier)]
		if typeof(b) ~= "number" then
			return nil
		end
		return b * mult * Income.starMult(stars)
	end
	local base = Config.Zones.INCOME[creatureId]
	if typeof(base) ~= "number" then
		return nil
	end
	-- M7.5 (M75-ZONES; m7.5-contract.md 2.2): zone 7's rows are merged into INCOME at load, always. The gate: a creature whose home
	-- zone does not exist now (above Config.Zones.count(): zone 7 while ZONE7 is off) has no income (nil, so it earns 0, as before
	-- the merge). Only a Studio-made record can hold one on a flag-off server.
	local home = Ids.homeZone(creatureId)
	if typeof(home) == "number" and home > Config.Zones.count() then
		return nil
	end
	return base
end

-- The base income of a saved boss for its owner now (B read from the profile only for a special).
function Income.baseFor(p: any, boss: any): number?
	if Ids.isSpecial(boss.creatureId) then
		return Income.baseOf(boss.creatureId, Income.bestZone(p), Income.starsOf(p, boss.creatureId))
	end
	return Income.baseOf(boss.creatureId)
end

-- Cash a second of one boss at a level, before the player's multipliers (M1 name). variant: the saved boss's (M4-F10-1).
-- bestZone (M6-D7-1, TEAM CALL M6-CT1-4): B for the special (1 when not given); every other id ignores it.
-- M7: stars (a special's specials[id].stars; nil = 0) multiply a special's base (Income.starMult).
function Income.perSecond(creatureId: string, level: number, variant: string?, bestZone: number?, stars: number?): number
	local base = Income.baseOf(creatureId, bestZone, stars)
	if base == nil then
		return 0
	end
	-- REL75-CASH-1 (requirements/rel75-cash.md 2.1): the one place the earn scale applies; baseOf / baseFor stay unscaled (prices)
	return base * Config.Income.EARN_SCALE * Config.Income.LEVEL_MULT(level) * Income.variantMult(variant)
end

-- The rebirth multiplier for a rebirth count (Config.Rebirth.INCOME_MULT wins when M2-14 sets one).
function Income.rebirthMult(rebirths: number): number
	local R = (Config :: any).Rebirth
	if R and type(R.INCOME_MULT) == "function" then
		return R.INCOME_MULT(rebirths)
	end
	return Config.Income.REBIRTH_MULT(rebirths)
end

-- The player's multiplier on every boss: rebirth x Boosts income (Cash Boost track x pet_cash, which is the 2x Cash
-- pass: Boosts counts it, this module no longer checks the pass). Never yields.
function Income.mult(player: Player?, p: any?): number
	local prof = p or (player and Session.get(player))
	local n = if prof and typeof(prof.rebirths) == "number" then prof.rebirths else 0
	return Income.rebirthMult(n) * (if player ~= nil then Boosts.get(player, "income") else 1)
end

-- M5 G2 (M5-R-1 P2/P3): the same without the timed boosts (daily/group 2x Cash): offline summaries and cash packs ignore them.
function Income.multNoTimed(player: Player?, p: any?): number
	local prof = p or (player and Session.get(player))
	local n = if prof and typeof(prof.rebirths) == "number" then prof.rebirths else 0
	return Income.rebirthMult(n) * (if player ~= nil then Boosts.get(player, "income", { without = "timed" }) else 1)
end

-- Is this boss on its owner's head (picked up)? Reads the profile's runtime carry.
local function carried(p: any, boss: any): boolean
	local c = p and p.carry
	return c ~= nil and c.origin == "spot" and c.uid == boss.uid
end

-- Cash a second of a saved boss for its owner now (0 while the owner carries it). bz (M6-D7-1): B to use for a special
-- instead of the profile's (the settle at the OLD B); nil = Income.bestZone(p).
function Income.rate(p: any, boss: any, mult: number, bz: number?): number
	if carried(p, boss) then
		return 0
	end
	local z: number? = nil
	local stars: number? = nil
	if Ids.isSpecial(boss.creatureId) then
		z = bz or Income.bestZone(p)
		stars = Income.starsOf(p, boss.creatureId) -- M7: a special's stars (0 for Champ Roo until DAY7_ROTATION)
	end
	return Income.perSecond(boss.creatureId, boss.level, boss.variant, z, stars) * mult
end

-- M3-F6-1: a player's pad cap in seconds (Boosts padCap: the Pad Vault track and pet_vault). Never yields.
function Income.capSeconds(player: Player?): number
	if player ~= nil then
		return Boosts.get(player, "padCap")
	end
	return Config.Base.PAD_CAP_S
end

-- The cap of a boss's owner when the caller did not pass one: the owner is the user id in the uid (every boss uid is
-- Session.newUid's "<userId>-<n>"); an owner not in this server (or a uid of another shape) gets the base cap.
local function ownerCap(boss: any): number
	local uid = boss and boss.uid
	local id = if typeof(uid) == "string" then tonumber(string.match(uid, "^(%-?%d+)%-%d+$")) else nil
	return Income.capSeconds(if id then Players:GetPlayerByUserId(id) else nil)
end

-- Whole seconds the pad has filled for, capped (cap: seconds, default the base cap). Pure.
function Income.secondsOn(stamp: number, now: number, cap: number?): number
	return math.clamp(math.floor(now - stamp), 0, cap or Config.Base.PAD_CAP_S)
end

-- Settles one boss's pad in place (pure on the table; call inside a mutate). Returns the cash now on the pad.
-- capS: the owner's pad cap in seconds (Income.capSeconds); nil = found from the boss uid. bz: see Income.rate (M6-D7-1).
function Income.settleOp(p: any, boss: any, now: number, mult: number, capS: number?, bz: number?): number
	if now <= boss.padStamp then
		return boss.padCash
	end
	local capSecs = capS or ownerCap(boss)
	local secs = Income.secondsOn(boss.padStamp, now, capSecs)
	local rate = Income.rate(p, boss, mult, bz)
	local cap = rate * capSecs
	local full = boss.padCash + rate * secs
	if full >= cap then
		boss.padCash = math.max(boss.padCash, cap)
		boss.padStamp = now
	else
		boss.padCash = full
		boss.padStamp += secs
	end
	return boss.padCash
end

-- M6-D7-1: settles every special's pad on the profile table (pure; inside a mutate, BEFORE anything changes the placed set,
-- so the stretch so far is paid at the B it was earned at). bz: the B to settle at (nil = the table's own). Returns how many.
function Income.settleSpecials(p: any, now: number, mult: number, capS: number?, bz: number?): number
	local n = 0
	if type(p) == "table" and type(p.bosses) == "table" then
		for _, b in ipairs(p.bosses) do
			if Ids.isSpecial(b.creatureId) then
				Income.settleOp(p, b, now, mult, capS, bz)
				n += 1
			end
		end
	end
	return n
end

-- M3-06 SF2: settles every placed pad of the player at OLD boost values (old = the previous published Boosts values,
-- { income, padCap, ... }), in one mutate, before a pass's new income or cap applies. Never yields.
function Income.settleAt(player: Player, old: { [string]: number })
	local p = Session.get(player)
	if not p or typeof(old.income) ~= "number" or typeof(old.padCap) ~= "number" then
		return
	end
	local now = Zones.now()
	local mult = Income.rebirthMult(if typeof(p.rebirths) == "number" then p.rebirths else 0) * old.income
	local cap = old.padCap
	local ok = Session.mutate(player, function(q: any)
		for _, b in ipairs(q.bosses) do
			Income.settleOp(q, b, now, mult, cap)
		end
	end)
	table.insert(Income.stats.settles, { userId = player.UserId, at = now, mult = mult, cap = cap, ok = ok })
	if #Income.stats.settles > 50 then
		table.remove(Income.stats.settles, 1)
	end
end
Boosts.setSettle(Income.settleAt)

-- Cash on a boss's pad now, without changing anything. onPad(p, boss, now, mult); the M1 form onPad(spotView, now?)
-- (a `spots` view entry { uid, creatureId, level, stamp }, as M1's checks call it) is still answered, for that boss
-- found in its owner's profile, at multiplier 1.
function Income.onPad(p: any, boss: any, now: number?, mult: number?, capS: number?): number
	if boss == nil or type(boss) == "number" then
		local view = p
		if type(view) ~= "table" then
			return 0
		end
		local t = (boss :: number?) or Zones.now()
		local entry = { uid = view.uid, creatureId = view.creatureId, level = view.level, padCash = view.padCash or 0, padStamp = view.stamp or view.padStamp or t, variant = view.variant }
		return Income.settleOp(nil, entry, t, 1)
	end
	now = now or Zones.now()
	mult = mult or 1
	local copy = { uid = boss.uid, creatureId = boss.creatureId, level = boss.level, padCash = boss.padCash, padStamp = boss.padStamp, variant = boss.variant }
	return Income.settleOp(p, copy, now, mult, capS)
end

local function bossAt(p: any, spotIndex: number): any
	for _, b in ipairs(p.bosses) do
		if b.spot == spotIndex then
			return b
		end
	end
	return nil
end

local function record(player: Player, spotIndex: number, amount: number, now: number)
	table.insert(Income.stats.collects, { userId = player.UserId, spotIndex = spotIndex, amount = amount, at = now })
	if #Income.stats.collects > 100 then
		table.remove(Income.stats.collects, 1)
	end
	if player.Parent == Players then
		Net.get("Base", "Collected"):FireClient(player, { spotIndex = spotIndex, amount = amount })
	end
	if amount > 0 then
		Analytics.padCollect(player, amount) -- AN-1: pad_collect, summed, one event a minute at most
		Funnel.mark(player, "FirstCashCollected")
	end
end

-- Base calls this after a mutate that took a pad's cash (a sale, a swap, a boss leaving its spot): the same
-- Base.Collected, the stats and the funnel as a walk-over collect.
function Income.collected(player: Player, spotIndex: number, amount: number)
	if amount > 0 then
		record(player, spotIndex, amount, Zones.now())
	end
end

-- Collects one spot's pad for its owner. Returns the amount (0 when the pad is empty).
function Income.collect(player: Player, spotIndex: number): number
	local p = Session.get(player)
	if not p then
		return 0
	end
	local b = bossAt(p, spotIndex)
	if not b then
		return 0
	end
	local now = Zones.now()
	local mult = Income.mult(player, p)
	if Income.onPad(p, b, now, mult) <= 0 then
		return 0
	end
	local amount = 0
	local ok = Session.mutate(player, function(q)
		local qb = bossAt(q, spotIndex)
		if not qb then
			return
		end
		amount = Income.settleOp(q, qb, now, mult)
		qb.padCash = 0
		if amount > 0 then
			Session.ops.addCash(q, amount, false)
		end
	end)
	if not ok or amount <= 0 then
		return 0
	end
	record(player, spotIndex, amount, now)
	return amount
end

-- The Auto Collect pass (requirements/auto-collect-pass.md; Systems/AutoCollect is the only caller): collects EVERY pad of the
-- player's own placed bosses in ONE mutate, each exactly as a walk-over collect does (settleOp at Income.mult, then padCash = 0,
-- then Session.ops.addCash earned). Only the owner's own profile bosses are read: a boss in the crate is not in p.bosses, and the
-- boss the owner is carrying off its spot is skipped (its pad keeps what it had, as a walk-over would find it after the carry).
-- No mutate when no pad holds cash. Records the stats and the funnel mark like a walk-over collect, but sends NO per-spot
-- Base.Collected and no pad_collect analytics (the caller sends Base.AutoCollected and the auto_collect source).
-- Returns (amount added, ascending spot indexes emptied); (0, {}) when nothing was collected or the mutate was refused.
function Income.collectAll(player: Player): (number, { number })
	local p = Session.get(player)
	if not p or type(p.bosses) ~= "table" or #p.bosses == 0 then
		return 0, {}
	end
	local now = Zones.now()
	local mult = Income.mult(player, p)
	local any = false
	for _, b in ipairs(p.bosses) do
		if typeof(b.spot) == "number" and not carried(p, b) and Income.onPad(p, b, now, mult) > 0 then
			any = true
			break
		end
	end
	if not any then
		return 0, {}
	end
	local total = 0
	local spots: { number } = {}
	local per: { [number]: number } = {}
	local ok = Session.mutate(player, function(q)
		total = 0
		table.clear(spots)
		table.clear(per)
		for _, qb in ipairs(q.bosses) do
			if typeof(qb.spot) == "number" and not carried(q, qb) then
				local amount = Income.settleOp(q, qb, now, mult)
				if amount > 0 then
					qb.padCash = 0
					total += amount
					per[qb.spot] = amount
					table.insert(spots, qb.spot)
				end
			end
		end
		if total > 0 then
			Session.ops.addCash(q, total, false)
		end
	end)
	if not ok or total <= 0 then
		return 0, {}
	end
	table.sort(spots)
	for _, i in ipairs(spots) do
		table.insert(Income.stats.collects, { userId = player.UserId, spotIndex = i, amount = per[i], at = now, auto = true })
		if #Income.stats.collects > 100 then
			table.remove(Income.stats.collects, 1)
		end
	end
	Funnel.mark(player, "FirstCashCollected")
	return total, spots
end

-- The cash pads of a plot by SpotIndex (cached per plot model; re-read when one is added).
local padCache: { [Instance]: { [number]: BasePart } } = {}
local function padsOf(plot: Model): { [number]: BasePart }
	local c = padCache[plot]
	if c then
		return c
	end
	c = {}
	for _, d in ipairs(plot:GetChildren()) do
		local i = d:GetAttribute("SpotIndex")
		if d:IsA("BasePart") and typeof(i) == "number" and d.Name == "CashPad_" .. i then
			c[i] = d
		end
	end
	padCache[plot] = c
	local conns = {}
	local function drop()
		padCache[plot] = nil
		for _, k in ipairs(conns) do
			k:Disconnect()
		end
	end
	table.insert(conns, plot.ChildAdded:Connect(drop))
	table.insert(conns, plot.ChildRemoved:Connect(drop))
	table.insert(conns, plot.AncestryChanged:Connect(drop))
	return c
end

local function step()
	local now = Zones.now()
	for _, player in ipairs(Players:GetPlayers()) do
		local p = Session.get(player)
		local plot = Session.plot(player)
		if p and plot and plot:GetAttribute("OwnerUserId") == player.UserId and #p.bosses > 0 then
			local r = Bag.root(player)
			if r then
				local mult: number? = nil
				for i, pad in pairs(padsOf(plot)) do
					local d = r.Position - pad.Position
					local above = r.Position.Y - (pad.Position.Y + pad.Size.Y / 2)
					if Vector3.new(d.X, 0, d.Z).Magnitude <= Config.Base.COLLECT_RANGE and above >= -1 and above <= PAD_HEIGHT then
						local b = bossAt(p, i)
						if b then
							mult = mult or Income.mult(player, p)
							if Income.onPad(p, b, now, mult :: number) > 0 then
								Income.collect(player, i)
							end
						end
					end
				end
			end
		end
	end
end

-- ------------------------------------------------------------------ M6-D7-1: B changes, the BestZone attribute
-- lastBest[player] = the B the player's specials have been earning at since their last settle. Strong keys, swept on leave.
local lastBest: { [any]: number } = {}
local inSettle: { [any]: boolean } = {}
Income.stats.bestZone = {} :: { any }

local function hasSpecial(p: any): boolean
	for _, b in ipairs(p.bosses) do
		if Ids.isSpecial(b.creatureId) then
			return true
		end
	end
	return false
end

-- Re-reads B for the player; if it moved, settles every special pad at the OLD B up to now (one mutate), then sets the
-- plot's `BestZone`. Safe to call any time (a no-op when B is unchanged); the nested mutate re-fires "bosses", which finds
-- B unchanged and stops.
function Income.refreshBest(player: any)
	local p = Session.get(player)
	if not p then
		lastBest[player] = nil
		return
	end
	if inSettle[player] then
		return
	end
	local bz = Income.bestZone(p)
	local old = lastBest[player]
	lastBest[player] = bz
	if old ~= nil and old ~= bz and hasSpecial(p) then
		inSettle[player] = true
		local now = Zones.now()
		local mult = Income.mult(if typeof(player) == "Instance" then player else nil, p)
		local ok = Session.mutate(player, function(q: any)
			Income.settleSpecials(q, now, mult, nil, old)
		end)
		inSettle[player] = nil
		table.insert(Income.stats.bestZone, { userId = player.UserId, from = old, to = bz, at = now, ok = ok })
		if #Income.stats.bestZone > 50 then
			table.remove(Income.stats.bestZone, 1)
		end
	end
	local plot = Session.plot(player)
	if plot and plot:GetAttribute("OwnerUserId") == player.UserId and plot:GetAttribute("BestZone") ~= bz then
		plot:SetAttribute("BestZone", bz)
	end
end

function Income.start()
	RunService.Heartbeat:Connect(step)
	Session.onChanged(function(player, key, _value)
		if key == "bosses" or key == "carry" then
			Income.refreshBest(player)
		end
	end)
	Session.onJoin(function(player)
		lastBest[player] = nil
		Income.refreshBest(player)
	end)
	-- swept once the profile is gone (a carry ended by the leave hooks still settles at the old B before the final write)
	Players.PlayerRemoving:Connect(function(player)
		task.spawn(function()
			while Session.get(player) ~= nil do
				task.wait(Config.Rewards.DAY7.SWEEP_POLL_S)
			end
			lastBest[player] = nil
			inSettle[player] = nil
		end)
	end)
end

return Income
