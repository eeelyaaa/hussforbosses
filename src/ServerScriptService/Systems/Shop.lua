--!strict
-- Systems/Shop: quotes, the purchase prompt and its guard, Shop.State (brief system 13; m2-contract.md C "Shop",
-- "Receipt rules", [M2-02 M3, S3, S4]). Built by M2-18. Grants are Systems/Receipts (products) and Systems/Passes
-- (passes); the spin is Systems/Spin; the Starter Pack grant and offer are Systems/StarterPack.
--
-- c2s: Shop.Open {}, Shop.Buy { key, quoteKey? }. s2c: Shop.Quotes, Shop.State, Shop.Grant (owner).
-- API:
--   Shop.prompt(player, key, ctx?) -> boolean   the one way a purchase prompt opens.
--                                               false when the guard says no (Shop.busyReason) or the id is 0.
--   Shop.busyReason(player) -> string?          'prompt' (one open: never two) | 'fight' | 'carry' | nil
--   Shop.amountFor(player, key) -> number       a cash pack's amount now (pure on the profile and the pass cache)
--   Shop.peekHeld / clearHeld / takeHeld        the amount held when the server prompted that cash pack (Receipts
--                                               peeks, and clears only after the grant is written: M2-27 SF2)
--   Shop.dropQuotes(player)                     quotes forgotten (rebirth, S4)
--   Shop.sendState(player), Shop.sendQuotes(player), Shop.grant(player, payload)
--   Shop.setPromptFn(fn(player, kind, id))      checks replace Roblox's dialog (playbook: never open it in a check)
--   M6-SAVE-FIX: a developer product is refused ('notSaving', no prompt) while not Session.isSaving (A2);
--   Shop.readPrice / cachedPrice / loadPrices / pricesPayload / sendPrices, Shop.setInfoFn (checks), Shop.Prices (A3).
--   M7 W2: Shop.onOfferBuy(fn(player, key, offer)) (the pet tile's attribution; flag PET_PROMPTS; see Shop.Buy below).
-- No yield in a handler: pass ownership and policy come from their caches (Passes.owns, Policy.get).
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Analytics = require(script.Parent.Analytics) -- AN-1 (G14)
local Net = require(Shared.Net)
local Ids = require(Shared.Ids)
local Session = require(script.Parent.Parent.Data.Session)
local Passes = require(script.Parent.Passes)
local Policy = require(script.Parent.Policy)
local Fight = require(script.Parent.Fight)
local Carry = require(script.Parent.Carry)
local Income = require(script.Parent.Income)

local Shop = {}

type Quote = { amount: number, quoteKey: string, expiresAt: number }
type Prompt = { key: string, kind: string, id: number, at: number }

local quotes: { [any]: { [string]: Quote } } = {}
local held: { [any]: { [string]: { amount: number, at: number } } } = {}
local prompts: { [any]: Prompt } = {}

Shop.stats = { prompts = {} :: { any }, refused = {} :: { [string]: number }, grants = {} :: { any } }

local function now(): number
	return workspace:GetServerTimeNow()
end

local function isReal(player: any): boolean
	return typeof(player) == "Instance" and player.Parent == Players
end

local function promptRoblox(player: any, kind: string, id: number)
	if kind == "pass" then
		MarketplaceService:PromptGamePassPurchase(player, id)
	else
		MarketplaceService:PromptProductPurchase(player, id)
	end
end
local promptFn: (any, string, number) -> () = promptRoblox

function Shop.setPromptFn(fn: ((any, string, number) -> ())?)
	promptFn = fn or promptRoblox
end

-- Shop keys that belong to a feature behind a flag (Config.Features): refused while that flag is off (Shop.buy).
Shop.FLAGGED = { pass_auto_collect = "AUTO_COLLECT" } :: { [string]: string }

function Shop.id(key: string): number
	local ids = (Config :: any).Shop.IDS
	local id = ids and ids[key]
	return if typeof(id) == "number" then id else 0
end

-- ------------------------------------------------------------------------------------------------ state
function Shop.promptOpen(player: any): Prompt?
	local pr = prompts[player]
	if pr and os.clock() - pr.at > Config.Shop.PROMPT_TIMEOUT_S then
		prompts[player] = nil -- S3: a Finished event that never came frees the player after the timeout
		pr = nil
	end
	return pr
end

function Shop.sendState(player: any)
	if not isReal(player) then
		return
	end
	local p = Session.get(player)
	local pol = Policy.get(player)
	Net.fire("Shop", "State", player, {
		passes = Passes.ownedKeys(player),
		policy = { randomItemsRestricted = pol.randomItemsRestricted },
		starterPackGiven = p ~= nil and p.starterPackGiven == true,
		promptOpen = Shop.promptOpen(player) ~= nil,
	})
end

-- ------------------------------------------------------------------------------------------------ prices (M6 A3)
-- The Robux price of each shop key, read from Roblox once per key (cached for the server's life; one key = one id).
-- Shop.readPrice yields (GetProductInfo); nothing else here does. A key with no cached price is absent from the
-- payload and the client shows the skin's Names.ui.prices fallback.
local prices: { [string]: number } = {}
local priceFailed: { [string]: boolean } = {}
local function readInfo(kind: string, id: number): any
	return MarketplaceService:GetProductInfo(id, if kind == "pass" then Enum.InfoType.GamePass else Enum.InfoType.Product)
end
local infoFn: (string, number) -> any = readInfo
Shop.priceStats = { calls = 0, errors = 0, ok = 0, noPrice = 0 }

-- Checks replace Roblox's lookup (never call the real one in a check); nil restores it.
function Shop.setInfoFn(fn: ((string, number) -> any)?)
	infoFn = fn or readInfo
end

-- The cached price, or nil. Never yields.
function Shop.cachedPrice(key: string): number?
	return prices[key]
end

-- Reads one key's price (pcall, PRICE_TRIES tries with PRICE_BACKOFF_S between). An answer without a price (off
-- sale) is not retried. Returns the price or nil. Yields.
function Shop.readPrice(key: string): number?
	if prices[key] then
		return prices[key]
	end
	local id = Shop.id(key)
	if id <= 0 then
		return nil
	end
	local kind = if Ids.isPass(key) then "pass" else "product"
	local tries = Config.Shop.PRICE_TRIES
	for i = 1, tries do
		Shop.priceStats.calls += 1
		local ok, info = pcall(infoFn, kind, id)
		if ok and type(info) == "table" then
			local v = info.PriceInRobux
			if Net.isInt(v, 1, 1e7) then
				prices[key] = v
				priceFailed[key] = nil
				Shop.priceStats.ok += 1
				return v
			end
			Shop.priceStats.noPrice += 1
			break -- answered with no price: asking again gives the same answer
		end
		Shop.priceStats.errors += 1
		if i < tries then
			local gaps = Config.Shop.PRICE_BACKOFF_S
			task.wait(gaps[i] or gaps[#gaps] or 1)
		end
	end
	priceFailed[key] = true
	return nil
end

-- s2c payload: { prices = { [key] = number } }, only the keys read.
function Shop.pricesPayload(): { [string]: any }
	return { prices = table.clone(prices) }
end

function Shop.sendPrices(player: any)
	if isReal(player) then
		Net.fire("Shop", "Prices", player, Shop.pricesPayload())
	end
end

-- Every key with an id, one after another (gentle on the lookup's limit), then the payload to everyone here.
-- `onlyFailed`: the later retry of the keys whose read failed. Yields.
function Shop.loadPrices(onlyFailed: boolean?)
	for _, key in ipairs(Ids.SHOP_KEYS) do
		if not prices[key] and (not onlyFailed or priceFailed[key]) then
			Shop.readPrice(key)
		end
	end
	for _, pl in ipairs(Players:GetPlayers()) do
		Shop.sendPrices(pl)
	end
end

-- Checks only: forget every cached price.
function Shop._resetPrices()
	table.clear(prices)
	table.clear(priceFailed)
end

function Shop.grant(player: any, payload: { [string]: any })
	table.insert(Shop.stats.grants, { userId = player.UserId, payload = payload, at = os.clock() })
	if #Shop.stats.grants > 100 then
		table.remove(Shop.stats.grants, 1)
	end
	if isReal(player) then
		Net.fire("Shop", "Grant", player, payload)
	end
end

local function notice(player: any, kind: string, n: number?)
	if isReal(player) then
		Net.fire("Profile", "Notice", player, { kind = kind, n = n })
	end
end

local function refuse(player: any, key: string, reason: string): string
	Shop.stats.refused[reason] = (Shop.stats.refused[reason] or 0) + 1
	Shop.grant(player, { key = key, ok = false, reason = reason })
	return reason
end

-- ------------------------------------------------------------------------------------------------ the guard
function Shop.busyReason(player: any): string?
	if Shop.promptOpen(player) then
		return "prompt"
	end
	if Fight.get(player) ~= nil then
		return "fight"
	end
	if Carry.get(player) ~= nil then
		return "carry"
	end
	return nil
end

-- The one prompt opener. ctx is the caller's. Never yields.
function Shop.prompt(player: any, key: string, ctx: any?): boolean
	if not Net.isOneOf(key, Ids.SHOP_KEYS) or not Session.get(player) then
		return false
	end
	local id = Shop.id(key)
	if id <= 0 then
		return false
	end
	local busy = Shop.busyReason(player)
	if busy then
		Shop.stats.refused["busy:" .. busy] = (Shop.stats.refused["busy:" .. busy] or 0) + 1
		return false
	end
	local kind = if Ids.isPass(key) then "pass" else "product"
	-- M6-SAVE-FIX (audit A2): no developer product prompt while the profile is not saving (temp, lost, leaving):
	-- whatever it bought could not be written (Receipts answers NotProcessedYet), so the player would pay and see
	-- nothing until a later join. Passes stay: Roblox owns them and they are read from Roblox on every join.
	if kind == "product" and not Session.isSaving(player) then
		Shop.stats.refused["prompt:notSaving"] = (Shop.stats.refused["prompt:notSaving"] or 0) + 1
		return false
	end
	prompts[player] = { key = key, kind = kind, id = id, at = os.clock() }
	table.insert(Shop.stats.prompts, { userId = player.UserId, key = key, kind = kind, id = id, at = os.clock() })
	if #Shop.stats.prompts > 100 then
		table.remove(Shop.stats.prompts, 1)
	end
	local ok, err = pcall(promptFn, player, kind, id)
	if not ok then
		prompts[player] = nil
		warn("[HFB] Shop.prompt: prompt call failed: " .. tostring(err))
		return false
	end
	Analytics.shopPrompt(player, key, kind) -- AN-1 Shop.PromptShown; REL-AN-2 + the ShopPrompt event (item, kind, source)
	Shop.sendState(player)
	return true
end

-- A prompt closed (Finished event, or a check standing in for it).
function Shop.promptClosed(player: any, id: number, purchased: boolean)
	local pr = prompts[player]
	if not pr or pr.id ~= id then
		return
	end
	prompts[player] = nil
	if not purchased then
		local h = held[player]
		if h then
			h[pr.key] = nil
		end
		Shop.grant(player, { key = pr.key, ok = false, reason = "cancelled" })
	end
	Shop.sendState(player)
end

-- ------------------------------------------------------------------------------------------------ cash packs
-- Total income a second of the player's placed bosses now, with their multipliers (rebirth, 2x Cash).
function Shop.incomePerSecond(player: any): number
	local p = Session.get(player)
	if not p then
		return 0
	end
	local mult = Income.multNoTimed(player, p) -- M5 G2 (R-1 P3): a cash pack is not doubled by a timed 2x Cash
	local total = 0
	for _, b in ipairs(p.bosses) do
		total += Income.rate(p, b, mult)
	end
	return total
end

function Shop.amountFor(player: any, key: string): number
	local pack = Config.Shop.PACKS[key]
	if not pack then
		return 0
	end
	-- REL75-CASH-4 (requirements/rel75-cash.md 2.1 item 3): a pack pays today's dollars, so the earn scale is divided back out
	-- (pack.seconds of the unscaled income). x 2/3 then / 2/3 can land a hair under a whole dollar, so a value within
	-- 1e-6 + v x 1e-12 of a whole dollar snaps to it before the floor (never more than that hair: the spec's flat + 1e-6 was under the
	-- float error above about $4M, Rel75Cash D3 measured $60B packs a dollar short). At EARN_SCALE = 1 nothing is divided or snapped:
	-- today's formula exactly (Rel75Cash E1).
	local v = Shop.incomePerSecond(player) * pack.seconds
	local es = Config.Income.EARN_SCALE
	if es ~= 1 then
		v /= es
		local r = math.floor(v + 0.5)
		if math.abs(v - r) <= 1e-6 + v * 1e-12 then
			v = r
		end
	end
	return math.max(pack.min, math.floor(v))
end

function Shop.sendQuotes(player: any)
	local q: { [string]: Quote } = {}
	local t = now()
	for _, key in ipairs(Ids.CASH_PACKS) do
		q[key] = { amount = Shop.amountFor(player, key), quoteKey = HttpService:GenerateGUID(false), expiresAt = t + Config.Shop.QUOTE_S }
	end
	quotes[player] = q
	if isReal(player) then
		Net.fire("Shop", "Quotes", player, { packs = q })
	end
end

function Shop.quoteOf(player: any, key: string): Quote?
	local q = quotes[player]
	return q and q[key]
end

-- The held amount for a pack receipt: peeked for the plan, cleared only once the grant is written (M2-27 SF2), so
-- a write that fails leaves it for the redelivered receipt.
function Shop.peekHeld(player: any, key: string): number?
	local h = held[player]
	local e = h and h[key]
	if not e then
		return nil
	end
	if now() - e.at > Config.Shop.HELD_S then
		h[key] = nil
		return nil
	end
	return e.amount
end
function Shop.clearHeld(player: any, key: string)
	local h = held[player]
	if h then
		h[key] = nil
	end
end
function Shop.takeHeld(player: any, key: string): number?
	local v = Shop.peekHeld(player, key)
	Shop.clearHeld(player, key)
	return v
end

-- A prompt already open keeps its held amount (the dialog shows it; TEAM CALL M2-18-4).
function Shop.dropQuotes(player: any)
	quotes[player] = nil
end

-- ------------------------------------------------------------------------------------------------ Shop.Buy
-- M7 W2 (m7-contract.md section 1, PET_PROMPTS): Shop.Buy { key, quoteKey?, offer? }. fn(player, key, offer) runs when a Buy that
-- carried `offer` opened its prompt (Systems/Offers: the pet tile's "bought" attribution). Never yields.
local offerBuyFns: { (any, string, string) -> () } = {}
function Shop.onOfferBuy(fn: (any, string, string) -> ())
	table.insert(offerBuyFns, fn)
end

-- Returns nil when the prompt opened, else the refusal reason (also sent as Shop.Grant).
function Shop.buy(player: any, payload: any): string?
	local key = payload.key
	if not Net.isOneOf(key, Ids.SHOP_KEYS) then
		Shop.stats.refused.bad = (Shop.stats.refused.bad or 0) + 1
		return "bad"
	end
	if payload.quoteKey ~= nil and not Net.isShortString(payload.quoteKey, 40) then
		Shop.stats.refused.bad = (Shop.stats.refused.bad or 0) + 1
		return "bad"
	end
	local p = Session.get(player)
	if not p then
		return refuse(player, key, "state")
	end
	Analytics.shop(player, "ItemViewed", if key == "pass_starter_pack" then "offer" else "pointOfNeed") -- AN-1 (the card tap; the source only counts when no shop session is open)
	if Shop.id(key) <= 0 then
		return refuse(player, key, "unknown")
	end
	-- Auto Collect (requirements/auto-collect-pass.md; TEAM CALL ACP-S-3): a key behind a feature flag is refused like a stand-in
	-- id while its flag is off on this server (no prompt for a feature players cannot have yet, whatever a client sends).
	local flagName = Shop.FLAGGED[key]
	if flagName ~= nil and not (Config :: any).Features.on(flagName) then
		return refuse(player, key, "unknown")
	end
	-- M6-SAVE-FIX (A2): a product while the profile is not saving: refused before the quote, the client's toast is
	-- Names.ui.reasons.notSaving ("try again in a moment"). Shop.prompt refuses it too (any other caller).
	if not Ids.isPass(key) and not Session.isSaving(player) then
		return refuse(player, key, "notSaving")
	end
	if Ids.isPass(key) and Passes.owns(player, key) then
		return refuse(player, key, "owned")
	end
	if key == "pass_starter_pack" and p.starterPackGiven then
		return refuse(player, key, "owned")
	end
	if table.find(Ids.SPIN_PRODUCTS, key) and Policy.get(player).randomItemsRestricted then
		return refuse(player, key, "restricted")
	end
	if key == "pass_perfect_auto_punch" and not Passes.owns(player, "pass_auto_punch") then
		return refuse(player, key, "needAuto") -- offered in the game only to Auto Punch owners (brief 2, 13)
	end
	local amount: number? = nil
	if Config.Shop.PACKS[key] then
		local q = Shop.quoteOf(player, key)
		if not q or payload.quoteKey ~= q.quoteKey or now() > q.expiresAt then
			Shop.sendQuotes(player)
			notice(player, "quoteStale")
			return refuse(player, key, "stale")
		end
		amount = q.amount
	end
	if not Shop.prompt(player, key) then
		notice(player, "promptBusy")
		return refuse(player, key, "busy")
	end
	if amount then
		held[player] = held[player] or {}
		held[player][key] = { amount = amount, at = now() } -- the shown offer is the granted offer ([M2-02 M3])
	end
	-- M7 W2 (PET_PROMPTS): the prompt opened from a pet tile's card. Attribution only, after every check above: the offer never changes
	-- the price, the guard or the eligibility. Ignored while the flag is off or when it is not a short string; Systems/Offers validates it
	-- against the tile it offered (the key, the pass, the window) before counting it.
	local offer = payload.offer
	if offer ~= nil and Net.isShortString(offer, 32) and (Config :: any).Features.on("PET_PROMPTS") then
		for _, fn in ipairs(offerBuyFns) do
			local ok, err = pcall(fn, player, key, offer)
			if not ok then
				warn("[HFB] Shop.onOfferBuy listener error: " .. tostring(err))
			end
		end
	end
	return nil
end

function Shop.start()
	Net.onServerEvent("Shop", "Open", function(player, _payload)
		if not Session.get(player) then
			return
		end
		Analytics.shop(player, "Opened", "tile") -- AN-1
		Shop.sendQuotes(player)
		Shop.sendState(player)
		Passes.retryFailed(player) -- on demand: a pass check that failed on join is asked again (M2-27 SF3)
	end)
	Net.onServerEvent("Shop", "Buy", function(player, payload)
		Shop.buy(player, payload)
	end)
	-- M6 A3: read-only; answers the cached prices (no lookup on a request), rate-limited by Net (Shop.Prices rate).
	Net.onServerEvent("Shop", "Prices", function(player, _payload)
		Shop.sendPrices(player)
	end)
	task.spawn(function()
		Shop.loadPrices(false)
		task.wait(Config.Shop.PRICE_RETRY_LATER_S)
		Shop.loadPrices(true)
	end)

	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, isPurchased)
		local player = Players:GetPlayerByUserId(userId)
		if player then
			Shop.promptClosed(player, productId, isPurchased == true)
		end
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		Shop.promptClosed(player, passId, purchased == true)
	end)

	-- A pass confirmed (or lost, in Studio): the shop and the grant result.
	Passes.onChanged(function(player, key, owned, fresh, why)
		Shop.sendState(player)
		-- ADMIN-GIFT: a pet the creator gave is not a purchase: no "GOT IT" card (the receiver gets the gift toast instead)
		if why == "gift" then
			return
		end
		-- TUT-FIX-2: the grant (the client's "GOT IT! ... OWNED" card) only for a pass that became owned in this session (a confirmed
		-- purchase, the hook). A join's first answer (fresh) is not a purchase: measured in the orchestrator's real play look, the Studio
		-- account's Starter Pack answer on join drew "Starter Pack OWNED" over tutorial step 1.
		if owned and not fresh and Session.get(player) then
			Shop.grant(player, { key = key, ok = true })
		end
	end)
	Session.onJoin(function(player)
		Shop.sendState(player)
		Shop.sendPrices(player) -- M6 A3 (empty until the first read lands; loadPrices sends again then)
		Policy.onReady(player, function()
			Shop.sendState(player)
		end)
	end)
	Session.onChanged(function(player, key, _v)
		if key == "starterPackGiven" then
			Shop.sendState(player)
		end
	end)
	Policy.onChange(function(player)
		Shop.sendState(player)
	end)
	local rb = script.Parent:FindFirstChild("Rebirth")
	if rb then
		local ok, Rebirth = pcall(require, rb)
		if ok and type(Rebirth) == "table" and type((Rebirth :: any).onRebirth) == "function" then
			(Rebirth :: any).onRebirth(function(player)
				Shop.dropQuotes(player) -- S4: a quote of the old income is never bought after a rebirth
			end)
		end
	end
	Players.PlayerRemoving:Connect(function(p)
		quotes[p] = nil
		held[p] = nil
		prompts[p] = nil
	end)
end

return Shop
