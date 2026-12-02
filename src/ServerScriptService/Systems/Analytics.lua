--!strict
-- Systems/Analytics: the ONE caller of AnalyticsService (G14; m5-design.md section 9; M5-AN-1, W3).
-- Server only, published games only: in Studio (and whenever HFB_SaveOff is set) every call is validated, de-duplicated and
-- rate-limited exactly the same, logged to Analytics.log and printed as "[HFB-Analytics] <kind> <name> ...", and then NOT sent.
-- Names are frozen in Config.Analytics (an unknown name warns and is dropped). Never yields, never errors (every public
-- function runs under pcall), never takes a value from a client (call sites pass server-derived values only), never sends
-- personal data (no names, no ids: the engine already ties an event to the player; fields are fixed words and small numbers).
--
-- Public API (the call sites are ONE line each; helpers build the funnel sessions):
--   Analytics.onboarding(player, step)                         number or name; Funnel.mark is the one caller
--   Analytics.funnel(player, funnelName, sessionId?, step, fields?)   sessionId nil = this player's current session of that funnel
--   Analytics.begin(player, funnelName): string                a new GUID session (HttpService:GenerateGUID); endSession drops it
--   Analytics.shop(player, stepName, source?)                  Shop funnel: "Opened" starts a session; any later step starts one
--                                                              (Opened with the source) when none is open; "Purchased" ends it
--   Analytics.trip(player, stepName)                           Trip funnel: "LeftBase" starts a session; "BossPlaced" ends it
--   Analytics.upgradeOpened(player) / Analytics.rebirthStep(player, stepName)
--   Analytics.economy(player, sku, amount, endingBalance, fields?)   flow, type and currency come from Config.Analytics.ECONOMY
--   Analytics.economyNow(player, sku, amount, fields?)          the same, endingBalance read from the live profile
--   Analytics.padCollect(player, amount)                        summed; one pad_collect event a minute at most per player
--   Analytics.custom(player, eventName, value?, fields?, onceKey?)   fields = { [name]: value } in the event's own order, or an array
--   Analytics.clientReady(player): boolean                      TUT-BAG-1: the ClientReady event, once per visit (called by Systems/ClientReady)
--   Analytics.once(player, key): boolean                     true the first time (per player per server visit)
--   Analytics.purchased(player, key, amount?)                   a Shop product/pass confirmed: Shop.Purchased step + the IAP economy event
-- Seams for checks (Studio only in effect: the real service is never touched there):
--   Analytics.sender      { onboarding, funnel, economy, custom } = the four AnalyticsService calls (replace with recorders)
--   Analytics.testLive    true = behave as a published server (send through Analytics.sender); nil = real rule (not Studio)
--   Analytics.testSaveOff overrides the HFB_SaveOff hook (false = ignore it while a gate run keeps it on); nil = read the hook
--   Analytics.sent        the last 200 sends: { kind, args... }; Analytics.log = every accepted call (sent or not)
--   Analytics.counts      { minute, calls, dropped, duplicates, rateLimited }
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local TestHooks = require(Shared.TestHooks)
local Ids = require(Shared.Ids)

local Analytics = {}
Analytics.STUB = false
Analytics.log = {} :: { any }
Analytics.sent = {} :: { any }
Analytics.counts = { minute = 0, calls = 0, dropped = 0, duplicates = 0, rateLimited = 0, sent = 0, errors = 0, orphans = 0, econQueued = 0, econMerged = 0, econFlushed = 0 }
Analytics.testLive = nil :: boolean?
Analytics.testSaveOff = nil :: boolean?
Analytics.clock = os.clock :: () -> number -- a check may replace it to move time

local A = Config.Analytics
local isStudio = RunService:IsStudio()

-- ------------------------------------------------------------------------------------------------ the real service
local service: any = nil
local function getService(): any
	if service == nil then
		local ok, s = pcall(function()
			return game:GetService("AnalyticsService")
		end)
		service = if ok then s else false
	end
	return service
end

local function enumItem(enumType: any, name: string): any
	local ok, v = pcall(function()
		return enumType[name]
	end)
	return if ok then v else nil
end

Analytics.sender = {
	onboarding = function(player: Player, step: number, stepName: string)
		getService():LogOnboardingFunnelStepEvent(player, step, stepName)
	end,
	funnel = function(player: Player, funnelName: string, sessionId: string, step: number, stepName: string, fields: any?)
		getService():LogFunnelStepEvent(player, funnelName, sessionId, step, stepName, fields)
	end,
	economy = function(player: Player, flow: string, currency: string, amount: number, ending: number, txType: string, sku: string, fields: any?)
		local flowEnum = enumItem(Enum.AnalyticsEconomyFlowType, flow)
		local txEnum = enumItem(Enum.AnalyticsEconomyTransactionType, txType)
		if flowEnum == nil or txEnum == nil then
			error("unknown economy enum " .. flow .. "/" .. txType)
		end
		getService():LogEconomyEvent(player, flowEnum, currency, amount, ending, txEnum.Name, sku, fields)
	end,
	custom = function(player: Player, eventName: string, value: number, fields: any?)
		getService():LogCustomEvent(player, eventName, value, fields)
	end,
} :: { [string]: any }

-- True when a call goes to the sender: a published server with SaveOff not set. Seams for checks: testLive overrides "published"
-- (nil = not Studio), testSaveOff overrides the HFB_SaveOff hook (nil = read the hook; a gate run keeps the hook on).
function Analytics.live(): boolean
	local saveOff = if Analytics.testSaveOff ~= nil then Analytics.testSaveOff else TestHooks.get("SaveOff") == true
	if saveOff then
		return false
	end
	if Analytics.testLive ~= nil then
		return Analytics.testLive
	end
	return not isStudio
end

-- ------------------------------------------------------------------------------------------------ per-player state
type PState = {
	joinedAt: number,
	onb: { [number]: boolean },
	seen: { [string]: boolean },
	seenN: number,
	sessions: { [string]: string },
	bucket: number,
	bucketAt: number,
	padSum: number,
	padAt: number,
	inPlot: boolean,
	once: { [string]: boolean },
	onceN: number,
	eligibleFor: number,
	shopSource: string?,
	visit: string?, -- TUT-BAG-1: "first" | "return" as SessionStart's rule read it at the join
	readyLogged: boolean?, -- TUT-BAG-1: ClientReady sent for this visit
	econ: { [string]: any }, -- NET-RATE-1: economy events waiting (a coalescing window, or refused by the rate limit and kept for the tick)
}
local states: { [Player]: PState } = {}

local function stateOf(player: Player): PState
	local s = states[player]
	if not s then
		local now = Analytics.clock()
		s = {
			joinedAt = now, onb = {}, seen = {}, seenN = 0, sessions = {}, bucket = A.RATE_PLAYER.BURST, bucketAt = now,
			padSum = 0, padAt = 0, inPlot = false, once = {}, onceN = 0, eligibleFor = -1, econ = {},
		}
		states[player] = s
	end
	return s
end

local function playerOk(player: any): boolean
	return typeof(player) == "Instance" and player:IsA("Player")
end

local function drop(why: string)
	Analytics.counts.dropped += 1
	warn(A.PRINT_PREFIX .. " dropped: " .. why)
end

-- Per-minute global budget and the per-player bucket. bypassPlayer: one-time onboarding marks.
local function allow(player: Player, bypassPlayer: boolean): boolean
	local now = Analytics.clock()
	local minute = math.floor(now / 60)
	if Analytics.counts.minute ~= minute then
		Analytics.counts.minute = minute
		Analytics.counts.calls = 0
	end
	local budget = math.floor((A.RATE.BASE + A.RATE.PER_CCU * #Players:GetPlayers()) * A.GLOBAL_SHARE)
	if Analytics.counts.calls >= budget then
		Analytics.counts.rateLimited += 1
		return false
	end
	if not bypassPlayer then
		local s = stateOf(player)
		s.bucket = math.min(A.RATE_PLAYER.BURST, s.bucket + (now - s.bucketAt) * A.RATE_PLAYER.PER_MIN / 60)
		s.bucketAt = now
		if s.bucket < 1 then
			Analytics.counts.rateLimited += 1
			return false
		end
		s.bucket -= 1
	end
	Analytics.counts.calls += 1
	return true
end

local function push(list: { any }, e: any)
	table.insert(list, e)
	if #list > 200 then
		table.remove(list, 1)
	end
end

local function sendNow(kind: string, player: Player, ...: any)
	if not Analytics.live() then
		return
	end
	local args = { ... }
	local n = select("#", ...)
	push(Analytics.sent, { kind = kind, userId = player.UserId, args = args, n = n, t = Analytics.clock() })
	local ok, err = pcall(function()
		(Analytics.sender :: any)[kind](player, table.unpack(args, 1, n))
	end)
	if ok then
		Analytics.counts.sent += 1
	else
		Analytics.counts.errors += 1
		warn(A.PRINT_PREFIX .. " send failed: " .. tostring(err))
	end
end

local function record(kind: string, name: string, player: Player, extra: string?, data: any?)
	local e: any = data or {}
	e.kind, e.name, e.userId, e.extra, e.t = kind, name, player.UserId, extra, Analytics.clock()
	push(Analytics.log, e)
	if isStudio then
		print(("%s %s %s user=%s %s"):format(A.PRINT_PREFIX, kind, name, tostring(player.UserId), extra or ""))
	end
end

-- Custom fields: { CustomField01 = "...", ... } or nil. `fields` is an array (in the event's field order) or a map read by
-- `order`. Values become short words: letters, digits and - _ + . only (no spaces, no ids, no names).
local function cleanField(v: any): string?
	if typeof(v) == "number" then
		if v ~= v or v == math.huge or v == -math.huge then
			return nil
		end
		v = if v % 1 == 0 then tostring(v) else ("%.2f"):format(v)
	elseif typeof(v) == "boolean" then
		v = tostring(v)
	end
	if typeof(v) ~= "string" or v == "" then
		return nil
	end
	local s = (v :: string):gsub("[^%w%-_%+%.]", "_")
	return string.sub(s, 1, A.FIELD_MAX_LEN)
end

local function buildFields(order: { string }?, fields: any): { [string]: string }?
	if typeof(fields) ~= "table" then
		return nil
	end
	local out: { [string]: string } = {}
	local n = 0
	local function put(v: any)
		if n >= #A.FIELD_KEYS then
			return
		end
		local c = cleanField(v)
		if c then
			n += 1
			out[A.FIELD_KEYS[n]] = c
		end
	end
	if fields[1] ~= nil then
		for i = 1, #A.FIELD_KEYS do
			put(fields[i])
		end
	elseif order then
		for _, key in ipairs(order) do
			put(fields[key])
		end
	end
	if next(out) == nil then
		return nil
	end
	return out
end

-- weeks / rebirth bucket word: "0", "1", "2-4", "5+"
function Analytics.bucket(n: number): string
	local word = A.BUCKETS[1][2]
	for _, row in ipairs(A.BUCKETS) do
		if n >= row[1] then
			word = row[2]
		end
	end
	return word
end

-- ------------------------------------------------------------------------------------------------ the four calls
local function protect(name: string, fn: (...any) -> ()): (...any) -> ()
	return function(...)
		local ok, err = pcall(fn, ...)
		if not ok then
			Analytics.counts.errors += 1
			warn(("%s %s failed: %s"):format(A.PRINT_PREFIX, name, tostring(err)))
		end
	end
end

Analytics.onboarding = protect("onboarding", function(player: Player, step: any)
	if not playerOk(player) then
		return drop("onboarding: no player")
	end
	local n = if typeof(step) == "number" then step else table.find(A.ONBOARDING, step)
	if typeof(n) ~= "number" or n % 1 ~= 0 or n < 1 or n > #A.ONBOARDING then
		return drop("onboarding step " .. tostring(step))
	end
	local s = stateOf(player)
	if s.onb[n] then
		Analytics.counts.duplicates += 1
		return
	end
	if not allow(player, true) then
		return drop("rate: onboarding " .. A.ONBOARDING[n])
	end
	s.onb[n] = true
	record("onboarding", A.ONBOARDING[n], player, "step=" .. n, { step = n })
	sendNow("onboarding", player, n, A.ONBOARDING[n])
end) :: (Player, any) -> ()

local function newGuid(): string
	local ok, g = pcall(function()
		return HttpService:GenerateGUID(false)
	end)
	return if ok then g else ("g%d%d"):format(os.time(), math.random(1, 1e9))
end

function Analytics.begin(player: Player, funnelName: string): string
	local id = newGuid()
	if playerOk(player) then
		stateOf(player).sessions[funnelName] = id
	end
	return id
end

function Analytics.endSession(player: Player, funnelName: string)
	if playerOk(player) then
		stateOf(player).sessions[funnelName] = nil
	end
end

function Analytics.session(player: Player, funnelName: string): string?
	return if playerOk(player) then stateOf(player).sessions[funnelName] else nil
end

Analytics.funnel = protect("funnel", function(player: Player, funnelName: string, sessionId: string?, step: any, fields: any?)
	local f = A.FUNNELS[funnelName]
	if not playerOk(player) or not f then
		return drop("funnel " .. tostring(funnelName))
	end
	local n = if typeof(step) == "number" then step else table.find(f.steps, step)
	if typeof(n) ~= "number" or n % 1 ~= 0 or n < 1 or n > #f.steps then
		return drop(("funnel %s step %s"):format(funnelName, tostring(step)))
	end
	local s = stateOf(player)
	local sid = sessionId
	if sid == nil then
		sid = s.sessions[funnelName]
		if sid == nil then
			sid = newGuid()
			s.sessions[funnelName] = sid
		end
	end
	if typeof(sid) ~= "string" or sid == "" or #sid > 80 then
		return drop("funnel session id for " .. funnelName)
	end
	local key = ("%s|%s|%d"):format(funnelName, sid, n)
	if s.seen[key] then
		Analytics.counts.duplicates += 1 -- only the first time a step is logged counts (docs); repeats would still use the rate limit
		return
	end
	if not allow(player, false) then
		return drop(("rate: funnel %s %s"):format(funnelName, f.steps[n]))
	end
	if s.seenN >= A.DEDUPE_CAP then
		s.seen, s.seenN = {}, 0
	end
	s.seen[key] = true
	s.seenN += 1
	local cf = buildFields(A.FUNNEL_FIELDS[funnelName], fields)
	record("funnel", funnelName, player, ("step=%d %s session=%s"):format(n, f.steps[n], sid), { step = n, stepName = f.steps[n], sessionId = sid, fields = cf })
	sendNow("funnel", player, funnelName, sid, n, f.steps[n], cf)
end) :: (Player, string, string?, any, any?) -> ()

local function sendEconomy(player: Player, sku: string, amount: number, endingBalance: number, cf: any?)
	local e = A.ECONOMY[sku]
	record("economy", sku, player, ("%s %s %s amount=%s end=%s"):format(e.flow, e.type, e.currency, tostring(amount), tostring(endingBalance)),
		{ flow = e.flow, txType = e.type, currency = e.currency, amount = amount, ending = endingBalance, fields = cf })
	sendNow("economy", player, e.flow, e.currency, amount, endingBalance, e.type, sku, cf)
end

Analytics.economy = protect("economy", function(player: Player, sku: string, amount: number, endingBalance: number, fields: any?)
	local e = A.ECONOMY[sku]
	if not playerOk(player) or not e then
		return drop("economy sku " .. tostring(sku))
	end
	if typeof(amount) ~= "number" or amount ~= amount or amount <= 0 or amount == math.huge or typeof(endingBalance) ~= "number" or endingBalance ~= endingBalance or endingBalance < 0 or endingBalance == math.huge then
		return drop("economy amounts for " .. sku)
	end
	-- NET-RATE-1 (live: "dropped: rate: economy boss_upgrade" x5, "pad_collect" x1): an economy event is never dropped for rate. A SKU in
	-- ECONOMY_COALESCE (one event per tap: boss_upgrade, the upg_* tracks) sends its first event at once and then sums the same (sku, fields)
	-- for ECONOMY_COALESCE_S into one event; an event the limiter refuses waits in the same table and the tick sends it when allowed;
	-- whatever is still waiting goes out at the player's leave (Analytics.flushEconomy).
	local cf = buildFields(A.ECONOMY_FIELDS[sku], fields)
	local key = sku .. "|" .. (if cf then table.concat({ cf.CustomField01 or "", cf.CustomField02 or "", cf.CustomField03 or "" }, "|") else "")
	local st = stateOf(player)
	local pend = st.econ[key]
	if pend then
		pend.amount += amount
		pend.ending = endingBalance
		pend.n += 1
		Analytics.counts.econMerged += 1
		return
	end
	local coalesce = A.ECONOMY_COALESCE and A.ECONOMY_COALESCE[sku] == true
	if not allow(player, false) then
		Analytics.counts.econQueued += 1
		st.econ[key] = { sku = sku, cf = cf, amount = amount, ending = endingBalance, n = 1, at = Analytics.clock(), waiting = true }
		return
	end
	sendEconomy(player, sku, amount, endingBalance, cf)
	if coalesce then
		st.econ[key] = { sku = sku, cf = cf, amount = 0, ending = endingBalance, n = 0, at = Analytics.clock(), waiting = false }
	end
end) :: (Player, string, number, number, any?) -> ()

-- NET-RATE-1: send what waits in a player's economy table. force (the leave): everything with an amount, past the per-player bucket
-- (the global budget still applies; refused there = dropped with a warning, the one way an economy event is lost). Otherwise: a refused
-- event when the limiter allows, a coalescing window when it has run ECONOMY_COALESCE_S (an empty window just closes).
function Analytics.flushEconomy(player: Player, force: boolean?)
	local st = states[player]
	if not st then
		return
	end
	local now = Analytics.clock()
	local win = A.ECONOMY_COALESCE_S or 15
	for key, pend in pairs(st.econ) do
		local due = force or pend.waiting or now - pend.at >= win
		if due then
			if pend.amount <= 0 then
				st.econ[key] = nil
			elseif allow(player, force == true) then
				st.econ[key] = nil
				Analytics.counts.econFlushed += 1
				sendEconomy(player, pend.sku, pend.amount, pend.ending, pend.cf)
			elseif force then
				st.econ[key] = nil
				drop("rate: economy " .. pend.sku .. " (at leave)")
			end
		end
	end
end

Analytics.once = function(player: Player, key: string): boolean
	if not playerOk(player) then
		return false
	end
	local s = stateOf(player)
	if s.once[key] then
		return false
	end
	if s.onceN >= A.DEDUPE_CAP then
		s.once, s.onceN = {}, 0
	end
	s.once[key] = true
	s.onceN += 1
	return true
end

Analytics.custom = protect("custom", function(player: Player, eventName: string, value: number?, fields: any?, onceKey: string?)
	local def = A.CUSTOM[eventName]
	if not playerOk(player) or not def then
		return drop("custom " .. tostring(eventName))
	end
	local v = if value == nil then 1 else value
	if typeof(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then
		return drop("custom value for " .. eventName)
	end
	if onceKey and not Analytics.once(player, eventName .. "|" .. onceKey) then
		Analytics.counts.duplicates += 1
		return
	end
	if not allow(player, false) then
		return drop("rate: custom " .. eventName)
	end
	local cf = buildFields(def.fields, fields)
	record("custom", eventName, player, "value=" .. tostring(v), { value = v, fields = cf })
	sendNow("custom", player, eventName, v, cf)
end) :: (Player, string, number?, any?, string?) -> ()

-- ------------------------------------------------------------------------------------------------ helpers (read the profile)
local function profileOf(player: Player): any
	local ok, Session = pcall(function()
		return require(script.Parent.Parent.Data.Session)
	end)
	if not ok then
		return nil
	end
	return (Session :: any).get(player)
end

function Analytics.economyNow(player: Player, sku: string, amount: number, fields: any?)
	local e = A.ECONOMY[sku]
	local p = profileOf(player)
	if not e or not p then
		return drop("economyNow " .. tostring(sku)) -- unknown sku, or no profile to read the balance from
	end
	local ending = if e.currency == "SpinTickets" then p.spinTickets else p.cash
	Analytics.economy(player, sku, amount, ending, fields)
end

-- pad_collect: summed per player, flushed as one event once a minute at most (Config.Analytics.PAD_COLLECT_EVERY_S).
function Analytics.padCollect(player: Player, amount: number)
	if not playerOk(player) or typeof(amount) ~= "number" or amount ~= amount or amount <= 0 then
		return
	end
	local s = stateOf(player)
	s.padSum += amount
	if Analytics.clock() - s.padAt >= A.PAD_COLLECT_EVERY_S then
		Analytics.flush(player)
	end
end

function Analytics.flush(player: Player)
	local s = states[player]
	if not s or s.padSum <= 0 then
		return
	end
	local sum = math.floor(s.padSum)
	s.padSum = 0
	s.padAt = Analytics.clock()
	if sum > 0 then
		Analytics.economyNow(player, "pad_collect", sum)
	end
end

-- REL-AN-1: was this step of that funnel session already logged on this server visit (the de-dupe key of Analytics.funnel)?
local function stepSeen(player: Player, funnelName: string, sid: string?, stepName: string): boolean
	local f = A.FUNNELS[funnelName]
	local n = f and table.find(f.steps, stepName)
	if not sid or not n then
		return false
	end
	return stateOf(player).seen[("%s|%s|%d"):format(funnelName, sid, n)] == true
end

-- REL-AN-1: a later step with no step 1 behind it is not logged (the docs: a later step marks every earlier one complete, so an orphan
-- step would fill the funnel). Counted for checks.
local function orphan(funnelName: string, stepName: string)
	Analytics.counts.orphans = (Analytics.counts.orphans or 0) + 1
	if isStudio then
		print(("%s orphan %s.%s not logged (no step 1 in this session)"):format(A.PRINT_PREFIX, funnelName, stepName))
	end
end

-- REL-AN-2: a first-ever mark that is not an onboarding step (Config.Analytics.FIRST_TIME) through Funnel's saved once-flag; Funnel sends
-- the FirstTime event (enrolled players only). Funnel requires this module, so it is fetched when used.
function Analytics.firstTime(player: Player, name: string)
	if not playerOk(player) or table.find(A.FIRST_TIME, name) == nil then
		return
	end
	pcall(function()
		local F = require(script.Parent:FindFirstChild("Funnel") :: any) :: any
		F.mark(player, name)
	end)
end

function Analytics.shop(player: Player, stepName: string, source: string?)
	if not playerOk(player) then
		return
	end
	if table.find(A.SHOP_SOURCES, source :: any) == nil then
		source = "tile"
	end
	local s = stateOf(player)
	if stepName == "Opened" then
		s.shopSource = source
		Analytics.funnel(player, "Shop", Analytics.begin(player, "Shop"), "Opened", { source = source })
		return
	end
	if Analytics.session(player, "Shop") == nil then
		s.shopSource = source
		Analytics.funnel(player, "Shop", Analytics.begin(player, "Shop"), "Opened", { source = source })
	end
	Analytics.funnel(player, "Shop", nil, stepName)
	if stepName == "Purchased" then
		Analytics.endSession(player, "Shop")
	end
end

-- REL-AN-2: a Robux prompt really opened (Shop.prompt, after the call succeeded): the Shop funnel's PromptShown and the ShopPrompt
-- event naming the item (funnel steps carry no item; filters apply to step 1 only).
function Analytics.shopPrompt(player: Player, key: string, kind: string)
	if not playerOk(player) then
		return
	end
	Analytics.shop(player, "PromptShown")
	Analytics.custom(player, "ShopPrompt", 1, { item = key, kind = kind, source = stateOf(player).shopSource or "tile" })
end

function Analytics.trip(player: Player, stepName: string)
	if not playerOk(player) then
		return
	end
	if stepName == "LeftBase" then
		Analytics.funnel(player, "Trip", Analytics.begin(player, "Trip"), "LeftBase")
		return
	end
	-- REL-AN-1: only inside a trip that started at the base (a zone entered from the spawn, a crate boss placed at home: not a trip)
	local sid = Analytics.session(player, "Trip")
	if sid == nil then
		return orphan("Trip", stepName)
	end
	if stepName == "BossPlaced" and not stepSeen(player, "Trip", sid, "FightWon") then
		return orphan("Trip", stepName) -- a boss moved or placed from the crate during a trip that won nothing
	end
	Analytics.funnel(player, "Trip", sid, stepName)
	if stepName == "BossPlaced" then
		Analytics.endSession(player, "Trip")
	end
end

-- An upgrade bought (a track, or a boss level): the sink event and, for a track bought with the Upgrades screen open on this
-- visit, the Upgrade funnel's step 2. REL-AN-1: a boss level (the boss panel, not the Upgrades screen) is not an Upgrade-funnel step,
-- and a Bought with no Opened behind it is not logged.
function Analytics.upgradeBought(player: Player, sku: string, cost: number, fields: any?)
	Analytics.economyNow(player, sku, cost, fields)
	if sku == "boss_upgrade" or not playerOk(player) then
		return
	end
	if Analytics.session(player, "Upgrade") == nil then
		return orphan("Upgrade", "Bought")
	end
	Analytics.funnel(player, "Upgrade", nil, "Bought")
end

function Analytics.upgradeOpened(player: Player)
	if playerOk(player) then
		Analytics.funnel(player, "Upgrade", Analytics.begin(player, "Upgrade"), "Opened")
	end
end

-- Rebirth funnel: one session per rebirth number, "<userId>-r<rebirths>" (deterministic: the screen may open any time).
function Analytics.rebirthStep(player: Player, stepName: string, rebirths: number?)
	if not playerOk(player) then
		return
	end
	local r = rebirths
	if r == nil then
		local p = profileOf(player)
		r = if p then p.rebirths else 0
	end
	local sid = ("%d-r%d"):format(player.UserId, r :: number)
	-- REL-AN-1: the screen opened before the player can rebirth is not step 2 (it would mark Eligible complete); a rebirth is eligible by
	-- the server's own rule, so Rebirthed logs Eligible first when this visit has not (a player eligible since an earlier visit)
	if stepName == "Opened" and not stepSeen(player, "Rebirth", sid, "Eligible") then
		return orphan("Rebirth", "Opened")
	end
	if stepName == "Rebirthed" and not stepSeen(player, "Rebirth", sid, "Eligible") then
		Analytics.funnel(player, "Rebirth", sid, "Eligible")
	end
	Analytics.funnel(player, "Rebirth", sid, stepName)
	if stepName == "Rebirthed" then
		Analytics.firstTime(player, "FirstRebirth") -- REL-AN-2
	end
end

-- A Shop product or pass confirmed. amount = what the product gave (cash or tickets) for its IAP economy event.
-- REL-AN-1: a pass is confirmed once per server visit (a repeated purchase hint confirms it again: not a second purchase).
-- REL-AN-2: the ShopPurchase event names the item; FirstPurchase marks the first ever.
function Analytics.purchased(player: Player, key: string, amount: number?)
	if not playerOk(player) or typeof(key) ~= "string" then
		return
	end
	local isPass = A.PRODUCT_SKU[key] == nil
	if isPass and not Analytics.once(player, "purchased|" .. key) then
		Analytics.counts.duplicates += 1
		return
	end
	Analytics.shop(player, "Purchased", if key == "pass_starter_pack" then "offer" else nil)
	Analytics.custom(player, "ShopPurchase", 1, { item = key, kind = if isPass then "pass" else "product" })
	local sku = A.PRODUCT_SKU[key]
	if sku and typeof(amount) == "number" and amount > 0 then
		Analytics.economyNow(player, sku, amount)
	end
	Analytics.firstTime(player, "FirstPurchase")
end

-- REL-AN-2: a server problem worth seeing on the dashboard (ServerIssue), once per player per server visit per (kind, where). Session
-- (save failed, stopped saving, temp profile) and Net (a c2s remote dropped by its rate limit or for a non-table payload) call it.
function Analytics.issue(player: any, kind: string, where: string?)
	if not playerOk(player) or table.find(A.ISSUE_KINDS, kind) == nil then
		return
	end
	local w = if typeof(where) == "string" and where ~= "" then where else "none"
	if not Analytics.once(player, "issue|" .. kind .. "|" .. w) then
		return
	end
	Analytics.custom(player, "ServerIssue", 1, { kind = kind, where = w, placeVersion = game.PlaceVersion }) -- NET-RATE-2: split builds
end

-- ------------------------------------------------------------------------------------------------ start: listeners
local started = false
local conns: { RBXScriptConnection } = {}

local function lazy(...: string): any
	local node: any = script.Parent
	for _, name in ipairs({ ... }) do
		node = node and node:FindFirstChild(name)
	end
	if not node then
		return nil
	end
	local ok, m = pcall(require, node)
	return if ok and type(m) == "table" then m else nil
end

local function highestZone(p: any): number
	local hz = 0
	for _, z in ipairs(p.zonesBeaten or {}) do
		if typeof(z) == "number" and z > hz then
			hz = z
		end
	end
	return hz
end

local function onFightStart(player: Player, f: any)
	Analytics.trip(player, "FightStarted")
	-- EventJoined: the first fight in an active event's zone, once per event (its end time is the event's identity)
	local zone, kind = Ids.parseRoamer(f.padId)
	if zone then
		local Events = lazy("Events")
		if Events then
			local t = if type(Events.titan) == "function" then Events.titan() else nil
			local r = if type(Events.rush) == "function" then Events.rush() else nil
			if t and t.zone == zone then
				Analytics.custom(player, "EventJoined", 1, { kind = "titan", zone = zone }, "titan" .. tostring(t.endsAt))
			elseif r and r.zone == zone then
				Analytics.custom(player, "EventJoined", 1, { kind = "rush", zone = zone }, "rush" .. tostring(r.endsAt))
			end
		end
	end
	local _ = kind
end

local function onFightEnd(player: Player, f: any, state: string)
	-- W5-FIX-A P4: a loss on the fight clock reports 'time' (f.endReason is set in Fight.finish before the listeners run)
	local result = if state == "win" then "win" elseif state == "run" then "run" elseif f.endReason == "time" then "time" else "loss"
	local seconds = math.max(0, workspace:GetServerTimeNow() - (f.startedAt or workspace:GetServerTimeNow()))
	local counters = f.counters or 0
	local attacks = if f.attack then (f.attack.seq or 0) else 0
	local rate = if counters <= 0 then "none" elseif attacks > 0 and counters >= attacks then "all" else "some"
	Analytics.custom(player, "FightEnd", math.floor(seconds), { result = result, band = f.band, counterRate = rate })
	if state ~= "win" and state ~= "run" then
		Analytics.firstTime(player, "FirstFightLost") -- REL-AN-2 (a loss or the fight clock; a run is not a loss)
	end
	if state == "win" then
		Analytics.trip(player, "FightWon")
		local zoneFought, kind = Ids.parseRoamer(f.padId)
		local homeZone, tier = Ids.parseCreature(f.creatureId)
		local k = if f.variant == "titan" then "titan" elseif kind == "anchor" then "anchor" else "roll"
		-- M7 (W1 merge): the Boss Hour giant is never captured (no carry; its win is GiantWin, sent by Systems/Giant)
		if not f.giant then
			Analytics.custom(player, "BossCaptured", tier or 0, { zoneFought = zoneFought, homeZone = homeZone, kind = k })
		end
	end
end

local function sessionEnd(player: Player)
	Analytics.flush(player)
	pcall(Analytics.flushEconomy, player, true) -- NET-RATE-1: nothing waiting is lost at the leave
	local s = states[player]
	local p = profileOf(player)
	if not s or not p then
		return
	end
	local minutes = math.floor((Analytics.clock() - s.joinedAt) / 60)
	local phase = if p.tutorialDone == true or (p.tutorialStep or 0) <= 0 then "loop" else "t" .. tostring(p.tutorialStep)
	Analytics.custom(player, "SessionEnd", minutes, { phase = phase, highestZone = highestZone(p), rebirthBucket = Analytics.bucket(p.rebirths or 0) })
end

local function gapBucket(days: number): string
	local word = A.GAP_BUCKETS[1][2]
	for _, row in ipairs(A.GAP_BUCKETS) do
		if days >= row[1] then
			word = row[2]
		end
	end
	return word
end

local checkEligible: (Player) -> ()

local function onJoin(player: Player)
	local s = stateOf(player)
	s.joinedAt = Analytics.clock()
	local p = profileOf(player)
	local returning = p ~= nil and typeof(p.leftAt) == "number" and p.leftAt > 0
	local days = if returning then math.max(0, math.floor((os.time() - p.leftAt) / 86400)) else 0
	s.visit = if returning then "return" else "first"
	if returning and days >= 1 then
		Analytics.custom(player, "ReturnedNextDay", math.min(days, 7), { rebirthBucket = Analytics.bucket(p.rebirths or 0) })
	end
	-- REL-AN-2: every join (one per Session.onJoin; capped at 30 days in the value)
	if p then
		Analytics.custom(player, "SessionStart", math.min(days, 30), { visit = if returning then "return" else "first", gap = gapBucket(days), rebirthBucket = Analytics.bucket(p.rebirths or 0) })
	end
	-- REL-AN-1: a player already able to rebirth logs the Rebirth funnel's step 1 on this visit (else the screen's Opened is an orphan)
	pcall(checkEligible, player)
end

-- TUT-BAG-1: the client was ready (Systems/ClientReady's first answer of this visit). Once per visit; seconds since the join, capped at 60.
-- Called inside a pcall by ClientReady, after the answer went out: it never delays it. Returns true when it logged.
function Analytics.clientReady(player: Player): boolean
	if not playerOk(player) then
		return false
	end
	local s = stateOf(player)
	if s.readyLogged then
		return false
	end
	s.readyLogged = true
	local secs = math.min(60, math.max(0, math.floor(Analytics.clock() - s.joinedAt)))
	local word = A.WAIT_BUCKETS[1][2]
	for _, row in ipairs(A.WAIT_BUCKETS) do
		if secs >= row[1] then
			word = row[2]
		end
	end
	local visit = s.visit
	if visit == nil then
		local p = profileOf(player)
		visit = if p ~= nil and typeof(p.leftAt) == "number" and p.leftAt > 0 then "return" else "first"
	end
	Analytics.custom(player, "ClientReady", secs, { visit = visit, wait = word })
	return true
end

function checkEligible(player: Player)
	local Rebirth = lazy("Rebirth")
	local p = profileOf(player)
	if not Rebirth or not p or type(Rebirth.required) ~= "function" then
		return
	end
	local need = Rebirth.required(p.rebirths)
	local s = stateOf(player)
	if need and p.power >= need and s.eligibleFor ~= p.rebirths then
		s.eligibleFor = p.rebirths
		Analytics.rebirthStep(player, "Eligible", p.rebirths)
	end
end

-- Trip LeftBase: the player was inside the own plot and is now TRIP_MARGIN studs outside it.
function Analytics.tick()
	local Carry = lazy("Carry")
	for _, player in ipairs(Players:GetPlayers()) do
		local s = states[player]
		if s then
			if Carry and type(Carry.insideOwnPlot) == "function" then
				if Carry.insideOwnPlot(player, 0) then
					s.inPlot = true
				elseif s.inPlot and not Carry.insideOwnPlot(player, A.TRIP_MARGIN) then
					s.inPlot = false
					Analytics.trip(player, "LeftBase")
				end
			end
			if s.padSum > 0 and Analytics.clock() - s.padAt >= A.PAD_COLLECT_EVERY_S then
				Analytics.flush(player)
			end
			if next(s.econ) ~= nil then
				Analytics.flushEconomy(player, false) -- NET-RATE-1
			end
		end
	end
end

function Analytics.start()
	if started then
		return
	end
	started = true
	local Session = require(script.Parent.Parent.Data.Session) :: any
	Session.onJoin(onJoin)
	Session.onLeaving(function(player: Player)
		pcall(sessionEnd, player)
	end)
	table.insert(conns, Players.PlayerRemoving:Connect(function(player)
		task.delay(3, function()
			if player.Parent ~= Players then
				states[player] = nil -- (after Session's leave has read it)
			end
		end)
	end))
	Session.onChanged(function(player: Player, key: string)
		if key == "power" or key == "rebirths" then
			checkEligible(player)
		end
	end)
	local Fight = lazy("Fight")
	if Fight then
		Fight.onStart(onFightStart)
		Fight.onEnd(onFightEnd)
	end
	local Passes = lazy("Passes")
	if Passes and type(Passes.onPurchased) == "function" then
		Passes.onPurchased(function(player: Player, key: string)
			Analytics.purchased(player, key)
		end)
	end
	-- Profile.ScreenOpened (the patch for Net.lua and the two screens): the Upgrade and Rebirth funnels' step 1
	local Net = require(Shared.Net) :: any
	-- REL-AN-2: a c2s remote dropped by Net (its rate limit, or a payload that is not a table) -> ServerIssue, once per remote per visit
	Net.onDropped = function(player: Player, key: string, why: string)
		Analytics.issue(player, if why == "rate" then "remoteRate" else "remoteShape", key)
	end
	pcall(function()
		Net.onServerEvent("Profile", "ScreenOpened", function(player: Player, payload: any)
			if not Net.isOneOf(payload.screen, A.SCREENS) then
				return
			end
			if payload.screen == "upgrades" then
				Analytics.upgradeOpened(player)
			else
				Analytics.rebirthStep(player, "Opened")
			end
		end)
	end)
	task.spawn(function()
		while started do
			task.wait(A.TICK_S)
			pcall(Analytics.tick)
		end
	end)
end

-- Checks only: forget one player's de-dupe, bucket, session and pad state; and the module's own handlers, callable with a fake fight.
function Analytics.reset(player: Player)
	states[player] = nil
	if playerOk(player) then
		push(Analytics.log, { kind = "reset", name = "reset", userId = player.UserId, t = Analytics.clock() }) -- REL-AN: the audit (check phase d) restarts its de-dupe here
	end
end
Analytics.test = { onFightStart = onFightStart, onFightEnd = onFightEnd, sessionEnd = sessionEnd, onJoin = onJoin, checkEligible = checkEligible }

function Analytics.stop() -- for checks: ends the tick loop and forgets every player's state
	started = false
	for _, c in ipairs(conns) do
		c:Disconnect()
	end
	table.clear(conns)
	table.clear(states)
end

return Analytics
