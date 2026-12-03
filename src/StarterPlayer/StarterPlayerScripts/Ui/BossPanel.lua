--!nonstrict
-- Ui/BossPanel: the placed boss's panel (brief system 9; ui-kit/phone-boss-panel.png), plain function version (M2-13).
--   BossPanel.open(info)   info = { uid, creatureId, level, income (cash/s now), spot (spotIndex), nextCost?, sell?, levelCap?, capped?, capZone? }
--                          (whoever handles "Interact" at a placed boss calls it, M2-12; the data is one spot of Base.State)
--   BossPanel.close()      BossPanel.isOpen()
-- The server decides the price, the payment and the level: the buttons only send Boss.Upgrade { uid } and Base.PickUp { spotIndex }.
-- While open it follows Base.State (income, level, gone = closes), Boss.Result (level, nextCost), Profile.Changed (cash).
-- Display only: "After" and a missing nextCost are derived from the brief's rule (income x (1 + 0.25 x (L - 1)); cost 30 x base x 1.3^(L-1));
-- Config.Upgrades may override INCOME_STEP, COST_MULT, COST_GROWTH, MAX_LEVEL once M2-11 fills it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Counters = require(script.Parent.Counters)
local ScreenFun = require(script.Parent.ScreenFun)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Net = require(Shared.Net)
local Ids = require(Shared.Ids)
local Config = require(Shared.Config)
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names
local SC = Config.UiScreens.BOSS
local FUN = Config.UiFun

local BossPanel = { AUTO_START = true }
local modal = nil
local info = nil
local cash = 0
BossPanel.fx = 0 -- upgrade moments played (the check reads it)
BossPanel._fresh = false
local fxUpgrade = nil -- { prevIncome } after a Boss.Result ok: the next build plays the buy moment

local function cfg(key: string, default: number): number
	local u = Config.Upgrades
	local v = u and u[key]
	return if type(v) == "number" then v else default
end

local function incomeAt(base: number, level: number): number
	return base * (1 + cfg("INCOME_STEP", 0.25) * (level - 1))
end

local function baseIncome(i): number
	return i.income / (1 + cfg("INCOME_STEP", 0.25) * (i.level - 1))
end

-- the own plot's BestZone (display only; 1 when there is no own plot or no LocalPlayer, as in the edit-mode screen checks)
local function ownBestZone(): number
	local okB, BaseCtl = pcall(require, script.Parent.Parent.Controllers.Base)
	if not (okB and type(BaseCtl) == "table" and BaseCtl.bestZoneOf and BaseCtl.ownPlotId) then
		return 1
	end
	local ok, bz = pcall(function()
		return BaseCtl.bestZoneOf(BaseCtl.ownPlotId())
	end)
	return if ok and typeof(bz) == "number" then bz else 1
end

local function nextCostOf(i): number?
	if i.level >= cfg("MAX_LEVEL", 20) then
		return nil
	end
	if i.nextCost then
		return i.nextCost
	end
	-- M6-SEC H1: the special is priced at Config.Upgrades.specialPriceZone(the plot's BestZone, the saved zonesBeaten), the server's
	-- one rule; never from its income (which follows B alone)
	if Ids.isSpecial(i.creatureId) then
		local okB, BaseCtl = pcall(require, script.Parent.Parent.Controllers.Base)
		local okS, ShopCtl = pcall(require, script.Parent.Parent.Controllers.Shop)
		local bz = ownBestZone()
		local beaten = if okS and type(ShopCtl) == "table" and ShopCtl.zonesBeaten then ShopCtl.zonesBeaten() else {}
		local base = okB and type(BaseCtl) == "table" and BaseCtl.baseIncomeAt and BaseCtl.baseIncomeAt(i.creatureId, Config.Upgrades.specialPriceZone(bz, beaten))
		return if typeof(base) == "number" then Config.Upgrades.COST(base, i.level) else nil
	end
	-- REL75-CASH 2.2 item 8: priced from the Config row (the server's Upgrades.cost reads the unscaled base), never from i.income,
	-- which carries the earn scale and the player's multipliers. Fallback only: the server always sends nextCost.
	local row = Config.Zones.INCOME[i.creatureId]
	if typeof(row) == "number" then
		return Config.Upgrades.COST(row, i.level)
	end
	return math.floor(cfg("COST_MULT", 30) * baseIncome(i) * cfg("COST_GROWTH", 1.3) ^ (i.level - 1) + 0.5)
end

-- TEAM CALL M6-ORC-ROO: at the special's level cap (Base.State's levelCap, compared with the level the panel shows)
local function isCapped(i): boolean
	return typeof(i.levelCap) == "number" and i.level >= i.levelCap and i.level < cfg("MAX_LEVEL", 20)
end

local function perSecond(v: number): string
	local text = if v < 1000 then string.format("%.2f", v) else Counters.short(v)
	return N.ui.cashPrefix .. text .. N.ui.perSecond
end

local function send(family: string, name: string, payload)
	task.spawn(function()
		local ok, r = pcall(Net.get, family, name)
		if ok then
			r:FireServer(payload)
		end
	end)
end

-- NET-RATE-1 (live: Boss.Upgrade refused for rate on fast UPGRADE taps): a remote with a Config.Punch.CLIENT_GAP_S entry is sent at most
-- once per gap; a faster tap waits its turn (up to CLIENT_QUEUE_MAX queued) instead of being sent and dropped silently by the server.
-- BossPanel.pace = { sent, queued, overflow } for checks; BossPanel._sender replaces the send (checks, no server needed).
BossPanel.pace = { sent = 0, queued = 0, overflow = 0 }
BossPanel._sender = nil
local paceNext: { [string]: number } = {}
local paceWaiting: { [string]: number } = {}
local function sendPaced(family: string, name: string, payload): boolean
	local key = family .. "." .. name
	local fire = BossPanel._sender or send
	local gaps = Config.Punch.CLIENT_GAP_S
	local gap = if type(gaps) == "table" then gaps[key] else nil
	if type(gap) ~= "number" or gap <= 0 then
		BossPanel.pace.sent += 1
		fire(family, name, payload)
		return true
	end
	local now = os.clock()
	local at = math.max(now, paceNext[key] or 0)
	if at > now and (paceWaiting[key] or 0) >= (Config.Punch.CLIENT_QUEUE_MAX or 4) then
		BossPanel.pace.overflow += 1 -- a mash far past the gap: this tap is not sent (the queued ones still land)
		return false
	end
	paceNext[key] = at + gap
	if at <= now then
		BossPanel.pace.sent += 1
		fire(family, name, payload)
	else
		paceWaiting[key] = (paceWaiting[key] or 0) + 1
		BossPanel.pace.queued += 1
		task.delay(at - now, function()
			paceWaiting[key] = math.max(0, (paceWaiting[key] or 1) - 1)
			BossPanel.pace.sent += 1
			fire(family, name, payload)
		end)
	end
	return true
end
BossPanel.sendPaced = sendPaced

local function build(body: Frame)
	local zone, tier = Ids.parseCreature(info.creatureId)
	local th = math.max(U.buttonH, Kit.minDesign(U.touchMin))
	-- M5-B-2: the Starter (z1_t0, tier 0) has no tier colour or word: its rarity token and word (Skin rarity.starter)
	local starter = tier == 0
	local tierColor = Kit.rarityStyle(info.creatureId, tier) -- M6 UI-1: by Ids.rarityOf (starter grey, special champion teal, the six tiers)
	local leftW = 200
	-- picture slot (the render comes with the art pass; a tier-coloured plate with the tier word until then)
	local pic = Kit.Plate(body, { name = "Picture", fill = tierColor, size = UDim2.fromOffset(leftW, 2 * th + 96), quiet = true })
	pic.ZIndex = 3
	-- the creature's rarity (its tier, M3 feedback design 1.4) as the kit's rarity tag
	local chip = Kit.RarityTag(pic, { name = "TierWord", creatureId = info.creatureId, tier = tier, position = UDim2.new(0.5, 0, 1, -8), anchor = Vector2.new(0.5, 1) })
	chip.ZIndex = 4
	-- M6 UI-1: the picture is never an empty frame: Kit.Portrait draws the uploaded portrait (Ids.portraitKey: the special has its own key), or a
	-- rarity silhouette while there is none
	local px = 2 * th + 96 - U.tierChipH - 24
	local pic2 = Kit.Portrait(pic, Ids.portraitKey(info.creatureId), { name = "Portrait", size = px, position = UDim2.new(0.5, 0, 0, 8), anchor = Vector2.new(0.5, 0), fill = tierColor, creatureId = info.creatureId }) -- M7.5: creatureId so a second creature (z7_t2b) and the panda draw their real model
	pic2.ZIndex = 4
	for _, d in ipairs(pic2:GetDescendants()) do
		if d:IsA("GuiObject") then
			d.ZIndex = 4
		end
	end
	for _, d in ipairs(chip:GetDescendants()) do
		if d:IsA("GuiObject") then
			d.ZIndex = 5
		end
	end
	-- M7.5: the red panda's runner, one short line under the picture (the left column is shorter than the right one; 2 or 3 lines at 200 wide)
	local runnerH = 0
	BossPanel._runnerLine = nil
	do
		local own = N.m6 and N.m6.special and N.m6.special[info.creatureId]
		local row = Config.Specials and Config.Specials.ROWS and Config.Specials.ROWS[info.creatureId]
		if own and own.runner and row and row.collectEveryS then
			local rt = Hud.fill(own.runner, { s = row.collectEveryS })
			runnerH = math.ceil(Kit.measure(rt, TY.small, leftW, true).Y) + 4
			local rl = Kit.Text(body, { name = "RunnerLine", text = rt, size = TY.small, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(0, 2 * th + 96 + 6), sizeU = UDim2.fromOffset(leftW, runnerH) })
			rl.TextWrapped = true
			rl.TextYAlignment = Enum.TextYAlignment.Top
			rl.ZIndex = 4
			BossPanel._runnerLine = rl
			runnerH += 6
		end
	end
	local rx = leftW + 12
	local right = Instance.new("Frame")
	right.Name = "Right"
	right.BackgroundTransparency = 1
	right.Position = UDim2.fromOffset(rx, 0)
	right.Size = UDim2.new(1, -rx, 1, 0)
	right.ZIndex = 3
	right.Parent = body
	local zoneText = string.upper(Hud.fill(N.ui.boss.zone, { n = zone or "", name = N.zones[zone or 1] or "" }))
	if Ids.isSpecial(info.creatureId) then
		-- M6-G1 (the grows reader, D7-1 / UI-1): the special has no zone of its own; its line says what it earns like (the own plot's BestZone)
		local bz = ownBestZone()
		local d7 = N.m6 and N.m6.day7
		-- M7.5: a special may carry its own one-line slot (Rascal Ringtail earns like a Rare, Champ Roo like an Epic): N.m6.special[id].growsShort
		local own = N.m6 and N.m6.special and N.m6.special[info.creatureId]
		local line = (own and own.growsShort) or (d7 and d7.growsShort)
		if line then
			zoneText = string.upper(Hud.fill(line, { zone = bz }))
		end
	end
	local zoneLine = Kit.Text(right, { name = "Zone", text = zoneText, size = TY.small, align = Enum.TextXAlignment.Left, sizeU = UDim2.new(1, 0, 0, 22) })
	zoneLine.ZIndex = 4
	local lvl = Kit.Text(right, { name = "Level", text = Hud.fill(N.ui.boss.level, { n = info.level }), size = TY.name, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(0, 24), sizeU = UDim2.new(0, 110, 0, 24) })
	lvl.ZIndex = 4
	-- level bar: 20 cells
	local maxL = cfg("MAX_LEVEL", 20)
	local bar = Instance.new("Frame")
	bar.Name = "LevelBar"
	bar.BackgroundTransparency = 1
	bar.Position = UDim2.fromOffset(116, 30)
	bar.Size = UDim2.new(1, -116, 0, 12)
	bar.ZIndex = 4
	bar.Parent = right
	-- TEAM CALL REL-UI-7 (the manager: "the little green indicators ... seem to start like halfway through"): the cells sat in a UIListLayout
	-- with no SortOrder and every LayoutOrder 0, so the engine ordered the ties by Name: Cell1, Cell10..Cell19, Cell2, Cell20, Cell3..Cell9
	-- (level 5 lit the 1st, 12th, 14th, 15th, 16th slots). Each cell is now placed by its index (no layout, nothing to sort): cell i is the
	-- i-th from the left, and cells 1..level are green.
	local cells = {}
	for i = 1, maxL do
		local cell = Instance.new("Frame")
		cell.Name = "Cell" .. i
		cell.LayoutOrder = i
		cell.BorderSizePixel = 0
		cell.BackgroundColor3 = i <= info.level and C.cashGreen or C.pipEmpty
		cell.Position = UDim2.fromScale((i - 1) / maxL, 0)
		cell.Size = UDim2.new(1 / maxL, -2, 1, 0)
		cell.ZIndex = 4
		cell.Parent = bar
		cells[i] = cell
	end
	-- earns now -> after: Kit.nowNext in cash green (A-2 3.6); the swap animates after a buy
	local maxed = info.level >= maxL
	local afterIncome = incomeAt(baseIncome(info), info.level + 1)
	local well = Kit.Bare(right, { name = "Earns", fill = C.white, size = UDim2.new(1, 0, 0, 72), position = UDim2.fromOffset(0, 52), quiet = true, outline = U.wellOutlinePx })
	well.ZIndex = 3
	local head = Kit.Text(well, { name = "Head", text = N.ui.boss.earnsNow, size = TY.small, color = C.ink, plain = true, body = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(10, 4), sizeU = UDim2.new(0.5, -14, 0, 20) })
	head.ZIndex = 4
	if not maxed then
		local after = Kit.Text(well, { name = "AfterHead", text = N.ui.boss.after, size = TY.small, color = C.ink, plain = true, body = true, align = Enum.TextXAlignment.Right, position = UDim2.new(1, -10, 0, 4), anchor = Vector2.new(1, 0), sizeU = UDim2.new(0.5, -14, 0, 20) })
		after.ZIndex = 4
	end
	local nowT = perSecond(if fxUpgrade then fxUpgrade.prevIncome else info.income)
	local nextT = if maxed then "" else perSecond(if fxUpgrade then info.income else afterIncome)
	local rightW = (modal and modal.params.width or 560) - 2 * U.panelPad - 200 - 12 - 20
	local bigSize = FUN.TYPE.big
	if Kit.measure(nowT, bigSize, 100000).X + Kit.measure(nextT, bigSize, 100000).X + 44 > rightW then
		bigSize = TY.title -- two long amounts: the smaller of the two number sizes, never shrunk below it
	end
	local nn = Kit.nowNext(well, { name = "NowNext", now = nowT, next = nextT, color = C.cashGreen, size = bigSize, position = UDim2.fromOffset(10, 26) })
	nn.arrow.Visible = not maxed
	nn.nextLabel.Visible = not maxed
	for _, d in ipairs(nn.frame:GetDescendants()) do
		if d:IsA("GuiObject") then
			d.ZIndex = 4
		end
	end
	nn.frame.ZIndex = 4
	-- upgrade
	local cost = nextCostOf(info)
	local text = if cost then (N.ui.boss.upgrade .. "  " .. N.ui.cashPrefix .. Counters.short(cost)) else N.ui.boss.maxLevel
	-- TEAM CALL M6-ORC-ROO: the day-7 special's level cap (Base.State levelCap / capped / capZone, the server's; never worked out here).
	-- At the cap the button keeps the kit's disabled look with no price, and the line under it says which zone opens more levels;
	-- under the cap the line says "Level a / cap"; at the top level (20) it is any maxed boss (no line).
	local capText = nil
	if Ids.isSpecial(info.creatureId) and typeof(info.levelCap) == "number" and not maxed then
		if isCapped(info) then
			cost = nil
			text = N.ui.boss.upgrade
			local zn = typeof(info.capZone) == "number" and N.zones[info.capZone] or nil
			capText = if zn and N.ui.boss.capLine then Hud.fill(N.ui.boss.capLine, { zone = zn }) else N.ui.reasons.specialCap
		elseif N.ui.boss.capLevel then
			capText = Hud.fill(N.ui.boss.capLevel, { a = info.level, b = info.levelCap })
		end
	end
	-- REL-PT-7 (the generic overlap row, 640 x 300: UPGRADE's lip and outline reached PICK UP / SELL by 1 px): the row gap is the lip and both
	-- outlines (screen px, so more design px on a phone) plus 4, never under the old 12; the cap line starts under UPGRADE's lip and outline
	local o = math.ceil(U.outlinePx / math.max(Kit.scale(), 0.01))
	local rowGap = math.max(12, U.lipPx + 2 * o + 4)
	local capTop = th + U.lipPx + o + 2
	local capH = if capText then math.max(0, capTop + 20 + 4 - th - rowGap) else 0
	local up = Kit.Button(right, { name = "Upgrade", text = text, fill = C.cashGreen, textSize = TY.button, size = UDim2.new(1, 0, 0, th), position = UDim2.fromOffset(0, 134) })
	up.root.ZIndex = 3
	up.setEnabled(cost ~= nil and cash >= cost)
	BossPanel._capLine = nil
	if capText then
		local cl = Kit.Text(right, { name = "CapLine", text = capText, size = TY.small, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(0, 134 + capTop), sizeU = UDim2.new(1, 0, 0, 20) })
		cl.ZIndex = 4
		BossPanel._capLine = cl
	end
	up.onActivated(function()
		sendPaced("Boss", "Upgrade", { uid = info.uid })
	end)
	local pick = Kit.Button(right, { name = "PickUp", text = N.ui.boss.pickUp, fill = C.white, ink = true, textSize = TY.button, size = UDim2.fromOffset(170, th), position = UDim2.fromOffset(0, 134 + th + rowGap + capH) })
	pick.root.ZIndex = 3
	pick.onActivated(function()
		send("Base", "PickUp", { spotIndex = info.spot })
		modal.close()
	end)
	-- M6 N12 (the manager: "is there no way to sell a boss?"): SELL $X beside PICK UP, on every input (it is a Kit button: click, tap,
	-- gamepad select). It opens the shared confirm (Confirm.sellPlaced); a bought boss or a Titan gets the same hold-to-sell card as every boss (REL-SELL-1).
	-- The value shown is the confirm's estimate (20 x the income now); the server computes the real one. Hidden while the tutorial
	-- runs (its T10 / T11 need this boss; the server refuses it then too).
	local tutorialOn = false
	pcall(function()
		local T = require(script.Parent.Parent.Controllers.Tutorial)
		tutorialOn = type(T.active) == "function" and T.active() == true
	end)
	if not tutorialOn then
		local okC, Confirm = pcall(require, script.Parent.Confirm)
		-- M6-SEC M1: the server's sale value (Base.State `sell`: rebirth and passes, never the timed 2x Cash); the estimate only without it
		local amount = if typeof(info.sell) == "number" then info.sell elseif okC then Confirm.estimate(info.income) else info.income * 20
		local sellText = Hud.fill(N.ui.boss.sell or N.ui.confirm.sell, { amount = Counters.short(amount) })
		local sx = 170 + 12
		local sell = Kit.Button(right, { name = "Sell", text = sellText, fill = C.white, ink = true, textSize = TY.button, size = UDim2.new(1, -sx, 0, th), position = UDim2.fromOffset(sx, 134 + th + rowGap + capH) })
		sell.root.ZIndex = 3
		-- REL-SELL-1 / REL-SELL-2 (the manager, 2026-12-01): every boss sells the one way: SELL opens the shared card (Confirm.sellPlaced)
		-- and the sale is a HOLD on its button (Config.Base.SELL_HOLD_S). The card has no timer (it stays until CANCEL, the X, B or a
		-- completed hold), so the player can read the price and try again after an early release. Before: an ordinary boss was two
		-- taps in a 3 s window (SELL_CONFIRM_S), a precious one the hold card.
		sell.onActivated(function()
			if not okC then
				return
			end
			local d = { creatureId = info.creatureId, level = info.level, amount = amount, bought = info.bought or false, titan = info.variant == "titan", precious = true, income = info.income, spotIndex = info.spot }
			modal.close()
			task.defer(function()
				Confirm.sellPlaced(d)
			end)
		end)
		BossPanel._sellButton = sell
	else
		BossPanel._sellButton = nil
	end
	-- A-2 3.6: the card slams in as the panel opens (once); after an upgrade the buy moment runs on it: the coins drain from the cash plate to the button,
	-- a burst in the tier colour and white at the picture (which slams), the new level's cell pops, NOW -> NEXT swaps
	if BossPanel._slam then
		BossPanel._slam = false
		task.delay(SC.SLAM_AT, function()
			if pic.Parent then
				Kit.slam(pic)
			end
		end)
	end
	if fxUpgrade then
		local fxd = fxUpgrade
		fxUpgrade = nil
		BossPanel.fx += 1
		task.defer(function()
			if not pic.Parent then
				return
			end
			local root = Hud.root()
			local parts = Counters.parts()
			if root and parts and parts.cashPlate then
				Kit.fly(root, { icon = "cash", from = Kit.toDesign(root, parts.cashPlate), to = up.face, count = Config.UiScreens.UPG.DRAIN_COUNT, noBump = true })
			end
			task.delay(Config.UiScreens.UPG.BURST_AT, function()
				if not pic.Parent then
					return
				end
				if root then
					Kit.burst(root, Kit.toDesign(root, pic), { count = "buy", colors = { tierColor, C.white }, spread = 70 })
				end
				Kit.slam(pic)
				if cells[info.level] then
					Kit.popScale(cells[info.level], 1.25, 0.06, 0.10)
					Kit.emitSound("pop", cells[info.level])
				end
			end)
			task.delay(Config.UiScreens.UPG.NOWNEXT_AT, function()
				if nn.frame.Parent then
					nn.set(perSecond(info.income), if maxed then "" else perSecond(afterIncome), true)
				end
			end)
		end)
	end
	return math.max(2 * th + 96 + runnerH, 134 + 2 * th + rowGap + capH + U.lipPx) + 4, up.face
end

local function open()
	if not modal then
		return
	end
	local focus
	BossPanel._slam = not modal.isOpen()
	modal.open(function(body)
		local h, f = build(body)
		focus = f
		return h
	end)
end

function BossPanel.open(i)
	if not modal or typeof(i) ~= "table" or typeof(i.creatureId) ~= "string" then
		return
	end
	info = table.clone(i)
	info.level = info.level or 1
	info.income = info.income or 0
	modal.params.titleText = string.upper(N.creatures[info.creatureId] or "")
	local parts = Counters.parts()
	if parts then
		cash = parts.cash
	end
	open()
end

function BossPanel.close()
	if modal then
		modal.close()
	end
end

function BossPanel.isOpen()
	return modal ~= nil and modal.isOpen()
end

-- the seams the remotes call (and the check's local fake calls with contract payloads)
function BossPanel.onResult(p)
	if not (info and typeof(p) == "table" and p.uid == info.uid and p.ok) then
		return
	end
	local old = info.level
	local prevIncome = info.income
	info.level = p.level or (old + 1)
	info.income = incomeAt(baseIncome({ income = info.income, level = old }), info.level)
	fxUpgrade = { prevIncome = prevIncome } -- the next build plays the buy moment once
	info.nextCost = p.nextCost
	if typeof(info.sell) == "number" then -- M6-SEC M1: the sale grows with the level until Base.State's own value arrives
		info.sell = info.sell * incomeAt(1, info.level) / incomeAt(1, old)
	end
	if modal and modal.isOpen() then
		modal.refresh()
	end
end

function BossPanel.onBaseState(p)
	if not (info and typeof(p) == "table" and p.ownerUserId == (BossPanel._testUserId or (Players.LocalPlayer and Players.LocalPlayer.UserId) or -1) and typeof(p.spots) == "table") then
		return
	end
	for idx, s in pairs(p.spots) do
		if type(s) == "table" and s.uid == info.uid then
			info.level, info.income, info.spot = s.level, s.income, idx
			-- M6-SEC H1 / M1: the server's price and sale value (it was dropped here and re-derived from the income, which
			-- carries the timed 2x Cash and, for the special, B alone)
			info.nextCost = if typeof(s.nextCost) == "number" then s.nextCost else nil
			info.sell = if typeof(s.sell) == "number" then s.sell else nil
			info.levelCap = if typeof(s.levelCap) == "number" then s.levelCap else nil -- M6-ORC-ROO: the special's cap, the server's
			info.capped = s.capped == true
			info.capZone = if typeof(s.capZone) == "number" then s.capZone else nil
			if modal and modal.isOpen() then
				modal.refresh()
			end
			return
		end
	end
	if modal and modal.isOpen() then -- the boss left its spot (picked up)
		modal.close()
	end
end

function BossPanel.onProfile(p)
	if typeof(p) == "table" and typeof(p.cash) == "number" then
		cash = p.cash
		if modal and modal.isOpen() then
			modal.refresh()
		end
	end
end

function BossPanel.build()
	modal = Hud.modal("Boss", { title = "", width = 640, cash = true }) -- REL-UI-4: an upgrade is bought here too: the cash plate left of the X
	info = nil
end

function BossPanel.start()
	if not Hud.root() then
		return
	end
	BossPanel.build()
	task.spawn(function()
		for _, e in ipairs({ { "Boss", "Result", BossPanel.onResult }, { "Base", "State", BossPanel.onBaseState }, { "Profile", "Changed", BossPanel.onProfile } }) do
			local ok, r = pcall(Net.get, e[1], e[2])
			if ok then
				r.OnClientEvent:Connect(e[3])
			end
		end
	end)
end

return BossPanel
