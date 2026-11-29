--!strict
-- Systems/Boosts: every per-player boost in one place (M3-FC-1; TEAM CALL M3-R2; requirements/m3-feedback-contract.md
-- section 4). Upgrades, pets, passes and events each register a PROVIDER; the systems that use a boost read it here
-- through ONE line each (Bag.mult, Fight start/applyBeat, Punch.zoneFor, Income.mult, Carry.speed / walk), so a benefit
-- is counted once, wherever it comes from.
--
--   Boosts.register(name, fn)       fn(player, profile) -> { [key]: { mult: number?, add: number? } } (or nil). Cheap,
--                                   never yields, reads only server state (the profile, Passes.owns). One per name.
--   Boosts.get(player, key) -> number   clamp((base + sum add) x product mult, min, max) (Config.Boosts.KEYS[key]);
--                                   never yields; recomputed on every read unless Config.Boosts.CACHE_S > 0.
--   Boosts.carrySpeed(player) -> number   walk x carryShare (studs/s): the speed the server holds a carrier to.
--   Boosts.refresh(player, settle?) drop the cache, recompute, write the replicated summary, tell the listeners. A
--                                   provider calls it whenever its answer changes (a buy, an equip, a rebirth, an event).
--                                   settle = true (a pass bought or flipped, not a join's first answer): when income or
--                                   padCap changed, every placed pad is first settled at the PREVIOUS published values
--                                   (Boosts.setSettle, registered by Systems/Income), so a pass never pays for time
--                                   already past (M3-06 SF2, TEAM CALL M3-06-SF2; Training's rule).
--   Boosts.onChanged(fn(player))    after a refresh whose values changed (Carry re-applies speeds from it).
--   Boosts.summary(player) -> { [key]: number }   every key's value now.
--   Boosts.breakdown(player, key) -> { [provider]: { mult, add } }   for checks and the Upgrades panel's "why".
--
-- Replicated summary (the HUD's, never trusted back): Player attribute "Boost_<key>" = the value, for every key in
-- Ids.BOOST_KEYS; read on the client with Shared/BoostRead. The server never reads these attributes.
--
-- Built-in provider "pets" (TEAM CALL M3-FC-1-2): every owned pet's benefit (Config.Pets.BENEFITS), ownership from
-- Systems/Passes. It is here, not in Systems/Pets, because pet benefits depend only on owning the pass and the three
-- M2 passes (2x Power, 2x Cash, Fast Carry) must keep working before M3-F9-4 lands: Bag, Income and Carry stopped
-- checking those passes when their touch line went in. Systems/Pets (following, the shown list) does not re-register it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Ids = require(Shared.Ids)
local Session = require(script.Parent.Parent.Data.Session)

local Boosts = {}

export type Part = { mult: number?, add: number? }
export type Provider = (Player, any) -> { [string]: Part }?

local providers: { [string]: Provider } = {}
local order: { string } = {}
local cache: { [Player]: { at: number, values: { [string]: number } } } = {}
local listeners: { (Player) -> () } = {}
local published: { [Player]: { [string]: number } } = {} -- the values of the last refresh (change detection)
local settler: ((Player, { [string]: number }) -> ())? = nil -- Systems/Income's settle-at-old-values (SF2)

-- Systems/Income registers its settle here (Income requires Boosts, so Boosts cannot require Income).
function Boosts.setSettle(fn: (Player, { [string]: number }) -> ())
	settler = fn
end

Boosts.stats = { computes = 0, refreshes = 0, providerErrors = 0, settles = 0 }
-- Profile keys whose change re-publishes the summary (Session.onChanged). A provider reading another key adds it here.
Boosts.WATCH_KEYS = { upgrades = true, rebirths = true } :: { [string]: boolean }

function Boosts.register(name: string, fn: Provider)
	assert(typeof(name) == "string" and type(fn) == "function", "Boosts.register(name, fn)")
	if providers[name] == nil then
		table.insert(order, name)
	end
	providers[name] = fn
	for p in pairs(cache) do
		cache[p] = nil
	end
end

function Boosts.unregister(name: string)
	providers[name] = nil
	local i = table.find(order, name)
	if i then
		table.remove(order, i)
	end
	for p in pairs(cache) do
		cache[p] = nil
	end
end

local function keySpec(key: string): any
	local k = Config.Boosts.KEYS[key]
	assert(k, "Boosts: unknown key " .. tostring(key))
	return k
end

-- Every provider's parts for one player: { [provider]: { [key]: Part } }. A provider that errors counts as nothing.
local function collect(player: Player): { [string]: { [string]: Part } }
	local p = Session.get(player)
	local out = {}
	for _, name in ipairs(order) do
		local fn = providers[name]
		if fn then
			local ok, parts = pcall(fn, player, p)
			if ok and type(parts) == "table" then
				out[name] = parts
			elseif not ok then
				Boosts.stats.providerErrors += 1
				warn(("[HFB] Boosts provider %s failed: %s"):format(name, tostring(parts)))
			end
		end
	end
	return out
end

local function finite(x: any): boolean
	return typeof(x) == "number" and x == x and math.abs(x) ~= math.huge
end

local function compute(player: Player): { [string]: number }
	Boosts.stats.computes += 1
	local all = collect(player)
	local values = {}
	for _, key in ipairs(Ids.BOOST_KEYS) do
		local spec = keySpec(key)
		local add, mult = 0, 1
		for _, parts in pairs(all) do
			local part = parts[key]
			if type(part) == "table" then
				if finite(part.add) then
					add += part.add :: number
				end
				if finite(part.mult) and (part.mult :: number) > 0 then
					mult *= part.mult :: number
				end
			end
		end
		local v = (spec.base(Config) + add) * mult
		if spec.min then
			v = math.max(spec.min, v)
		end
		if spec.max then
			v = math.min(spec.max, v)
		end
		if spec.int then
			v = math.floor(v + 0.5)
		end
		values[key] = v
	end
	return values
end

local function valuesFor(player: Player): { [string]: number }
	local c = cache[player]
	local now = os.clock()
	if c and Config.Boosts.CACHE_S > 0 and now - c.at < Config.Boosts.CACHE_S then
		return c.values
	end
	local values = compute(player)
	cache[player] = { at = now, values = values }
	return values
end

-- The one read. Never yields.
function Boosts.get(player: Player, key: string): number
	keySpec(key)
	if typeof(player) ~= "Instance" or not player:IsA("Player") then
		return Config.Boosts.KEYS[key].base(Config)
	end
	return valuesFor(player)[key]
end

function Boosts.carrySpeed(player: Player): number
	return Boosts.get(player, "walk") * Boosts.get(player, "carryShare")
end

function Boosts.summary(player: Player): { [string]: number }
	return table.clone(valuesFor(player))
end

function Boosts.breakdown(player: Player, key: string): { [string]: Part }
	keySpec(key)
	local out = {}
	for name, parts in pairs(collect(player)) do
		if type(parts[key]) == "table" then
			out[name] = parts[key]
		end
	end
	return out
end

local function publish(player: Player, values: { [string]: number })
	if player.Parent ~= Players then
		return
	end
	for key, v in pairs(values) do
		local attr = Config.Boosts.ATTR_PREFIX .. key
		if player:GetAttribute(attr) ~= v then
			player:SetAttribute(attr, v)
		end
	end
end

function Boosts.refresh(player: Player, settle: boolean?)
	Boosts.stats.refreshes += 1
	local before = published[player]
	local values = compute(player)
	if settle == true and before ~= nil and settler ~= nil and (before.income ~= values.income or before.padCap ~= values.padCap) then
		-- SF2: settle the pads at the old income and cap before the new ones apply (never yields)
		Boosts.stats.settles += 1
		local ok, err = pcall(settler :: any, player, before)
		if not ok then
			warn(("[HFB] Boosts settle for %d failed: %s"):format(player.UserId, tostring(err)))
		end
	end
	published[player] = values
	cache[player] = { at = os.clock(), values = values }
	publish(player, values)
	local changed = before == nil
	if before then
		for k, v in pairs(values) do
			if before[k] ~= v then
				changed = true
				break
			end
		end
	end
	if changed then
		for _, fn in ipairs(listeners) do
			task.spawn(fn, player)
		end
	end
end

function Boosts.onChanged(fn: (Player) -> ())
	table.insert(listeners, fn)
end

-- ---------------------------------------------------------------- built-in provider: pets (owned pet passes)
local passesMod: any = nil
local function passes(): any
	if passesMod == nil then
		passesMod = false
		local m = script.Parent:FindFirstChild("Passes")
		if m and m:IsA("ModuleScript") then
			local ok, P = pcall(require, m)
			if ok and type(P) == "table" and type((P :: any).owns) == "function" then
				passesMod = P
			end
		end
	end
	return if passesMod then passesMod else nil
end

function Boosts.ownsPet(player: Player, petId: string): boolean
	local P = passes()
	local pass = Config.Pets.PASS[petId]
	return P ~= nil and pass ~= nil and P.owns(player, pass) == true
end

Boosts.register("pets", function(player: Player, _p: any)
	local out: { [string]: Part } = {}
	for _, petId in ipairs(Ids.PETS) do
		if Boosts.ownsPet(player, petId) then
			for key, part in pairs(Config.Pets.BENEFITS[petId] or {}) do
				local o = out[key] or { mult = 1, add = 0 }
				o.mult = (o.mult :: number) * (part.mult or 1)
				o.add = (o.add :: number) + (part.add or 0)
				out[key] = o
			end
		end
	end
	return out
end)

-- ---------------------------------------------------------------- built-in provider: timed (M5-C-1)
-- m5-contract.md section 4; D 4.1. profile.boosts = { [Config.Boosts.TIMED key] = unix expiry (os.time) }, saved, so a
-- boost survives a rejoin and runs in real time. While os.time() < expiry: { [TIMED[k].key] = { mult = TIMED[k].mult } }.
-- Different timed boosts and pets multiply (the product rule). Offline earnings must not read them (TIMED_OFFLINE false:
-- Systems/Offline computes from the levels and passes, M5-R-1 checks it). Granted only by Boosts.addTimed.
local function unixNow(): number
	return os.time()
end

-- The live timed boosts of a profile-shaped table: { [timedKey] = expiry } for every one still running.
function Boosts.timedLive(profile: any, now: number?): { [string]: number }
	local out = {}
	local t = now or unixNow()
	local b = type(profile) == "table" and profile.boosts
	if type(b) == "table" then
		for k, exp in pairs(b) do
			if Config.Boosts.TIMED[k] ~= nil and type(exp) == "number" and exp > t then
				out[k] = exp
			end
		end
	end
	return out
end

Boosts.register("timed", function(_player: Player, p: any)
	local out: { [string]: Part } = {}
	for k in pairs(Boosts.timedLive(p)) do
		local row = Config.Boosts.TIMED[k]
		local o = out[row.key] or { mult = 1 }
		o.mult = (o.mult :: number) * row.mult
		out[row.key] = o
	end
	return out
end)

local timedSent: { [Player]: string } = {} -- what Boosts.State last said (change detection)
local function timedSignature(live: { [string]: number }): string
	local keys = {}
	for k, exp in pairs(live) do
		table.insert(keys, k .. "=" .. exp)
	end
	table.sort(keys)
	return table.concat(keys, ",")
end

-- Sends Boosts.State to the owner (on join, after a grant, when one ends). Never yields.
function Boosts.sendTimed(player: Player)
	local p = Session.get(player)
	if not p or player.Parent ~= Players then
		return
	end
	local now = unixNow()
	local live = Boosts.timedLive(p, now)
	local timed = {}
	for k, exp in pairs(live) do
		timed[k] = { endsAt = exp, left = exp - now }
	end
	timedSent[player] = timedSignature(live)
	local ok, Net = pcall(require, Shared.Net)
	if ok then
		pcall(function()
			Net.fire("Boosts", "State", player, { timed = timed, nowUnix = now })
		end)
	end
end

-- Grants a timed boost: seconds added to what is left (or from now), at most Config.Boosts.TIMED_CAP_S from now; one
-- save write with the "Boosts" claim. Callers: Rewards (daily, group, invite), Tutorial (T14). Returns true on success.
-- Income is settled at the old values first (refresh with settle), so the boost never pays for time already past.
local boostsClaim: any = nil
function Boosts.addTimed(player: Player, timedKey: string, seconds: number): boolean
	if Config.Boosts.TIMED[timedKey] == nil or typeof(seconds) ~= "number" or seconds ~= seconds or seconds <= 0 or seconds > 86400 then
		return false
	end
	boostsClaim = boostsClaim or Session.claim("Boosts")
	local now = unixNow()
	local ok = Session.mutate(player, function(p: any)
		local b = if type(p.boosts) == "table" then p.boosts else {}
		local from = math.max(now, tonumber(b[timedKey]) or 0)
		b[timedKey] = math.min(from + seconds, now + Config.Boosts.TIMED_CAP_S)
		for k, exp in pairs(b) do -- drop ended ones so the record stays small
			if type(exp) ~= "number" or exp <= now then
				b[k] = nil
			end
		end
		p.boosts = b
	end, boostsClaim)
	if ok then
		Boosts.refresh(player, true)
		Boosts.sendTimed(player)
	end
	return ok
end

local started = false
function Boosts.start()
	if started then
		return
	end
	started = true
	-- M5-C-1: a timed boost that ends is noticed by the safety-net loop below (at most REPUBLISH_S late): settle and
	-- re-send. Boosts.State on every profile load.
	if type((Session :: any).onJoin) == "function" then
		(Session :: any).onJoin(function(player: Player)
			task.defer(Boosts.sendTimed, player)
		end)
	end
	task.spawn(function()
		while true do
			task.wait(Config.Boosts.REPUBLISH_S)
			for _, player in ipairs(Players:GetPlayers()) do
				local p = Session.get(player)
				if p and timedSent[player] ~= nil and timedSignature(Boosts.timedLive(p)) ~= timedSent[player] then
					Boosts.refresh(player, true)
					Boosts.sendTimed(player)
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		timedSent[player] = nil
	end)
	local P = passes()
	if P and type(P.onChanged) == "function" then
		P.onChanged(function(player: any, _key: string, _owned: boolean, fresh: boolean?)
			if typeof(player) == "Instance" and player:IsA("Player") then
				-- a bought or flipped pass settles first (SF2); a join's first answer is not a change in what was owned
				Boosts.refresh(player, fresh ~= true)
			end
		end)
	end
	-- A saved value a provider reads changed (an upgrade bought, a rebirth's reset, the profile loading): refresh, so
	-- Training does not have to remember to (it may still call refresh itself; a second refresh changes nothing).
	Session.onChanged(function(player: Player, key: string, _value: any)
		if Boosts.WATCH_KEYS[key] and typeof(player) == "Instance" and player.Parent == Players then
			Boosts.refresh(player)
		end
	end)
	local function join(player: Player)
		task.defer(Boosts.refresh, player)
	end
	-- W3 integration (Training c found it): the profile loads AFTER PlayerAdded and the first CharacterAdded, so the
	-- character spawned at the base walk 24 and a returning player's Run Speed / pets reached the Humanoid only at the
	-- next republish, and not at all when the cached values already matched (a Rejoin). On every profile load: forget
	-- the published values and refresh, so the onChanged listeners (Carry's speed apply) always run.
	if type((Session :: any).onJoin) == "function" then
		(Session :: any).onJoin(function(player: Player)
			published[player] = nil
			Boosts.refresh(player)
		end)
	end
	Players.PlayerAdded:Connect(join)
	for _, player in ipairs(Players:GetPlayers()) do
		join(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		cache[player] = nil
		published[player] = nil
	end)
	-- Safety net: re-publish every few seconds (a profile that loads after join, a provider that forgot to refresh).
	task.spawn(function()
		while true do
			task.wait(Config.Boosts.REPUBLISH_S)
			for _, player in ipairs(Players:GetPlayers()) do
				Boosts.refresh(player)
			end
		end
	end)
end

return Boosts
