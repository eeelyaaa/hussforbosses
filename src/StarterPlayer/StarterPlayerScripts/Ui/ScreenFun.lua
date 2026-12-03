--!nonstrict
-- Ui/ScreenFun (M5 UF-1 / UF-2, A-2 `requirements/m5-fun-ui.md` section 3): what the fun pass over the screens shares, built only from the
-- Kit's frozen primitives. Numbers: Config.UiScreens. Words: Names.ui.fun (a key the skin does not carry yet shows as its own key name:
-- the G3 patch in `verification/m5-uf2-fun-screens-b.md` adds them, both skins).
--   word(key, values?)            the skin's word for a fun-pass key
--   color(name)                   a Tokens colour by its name (Config.UiScreens holds names, never values)
--   corner(m, iconKey, px?)       the 72 px corner icon hanging off a modal's header corner, tilted; the title moves right of it
--   switch(parent, on, fn)        the ON / OFF switch: the knob slides in 0.10 s and pops (Auto Punch, Settings toggles)
--   sticker(parent, p)            a tilted Kit.Tag sticker with outlined white text (still: the slam is the caller's)
--   cash(n) / perSecond(n)        "$1.2K" and "$8/s" in the skin's words
--   rate(n)                       a boss's rate, two decimals below $1,000 ("$0.33/s"), as Ui/BossPanel (REL75-CASH)
--   reveal(creatureId, opts?)     the new-rarity reveal card (Kit.celebrate with the "what is it" beat): boss portrait on its tier colour, the tier
--                                 word huge, NEW! ribbon, "$income/s"
--   rebirthMoment(n, step)        the REBIRTH card: the star, "x<multiplier>" counting up from the old one, a blue and white burst
--   grantCard(key, p)             the "GOT IT!" card of a purchase
--   groupCard(p)                  "THANKS!" card of a group / invite claim
--   start()                       once: the first Rare-or-higher boss of a tier each session reveals itself after Feel's defeat card
-- Display only: no remote is sent, nothing here decides or saves (the tier memory is this session's, in this file).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared:WaitForChild("Skin"))
local Config = require(Shared:WaitForChild("Config"))
local Net = require(Shared:WaitForChild("Net"))
local Ids = require(Shared:WaitForChild("Ids")) -- M6 UI-1: rarityOf / portraitKey
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names
local SC = Config.UiScreens
local FUN = Config.UiFun

local ScreenFun = {}
local started = false
local seenTier: { [number]: boolean } = {}

local function fill(text: string, values: { [string]: any }?): string
	if not values then
		return text
	end
	return (string.gsub(text, "{(%w+)}", function(k)
		local v = values[k]
		return if v == nil then nil else tostring(v)
	end))
end
ScreenFun.fill = fill

function ScreenFun.word(key: string, values: { [string]: any }?): string
	local t = N.ui.fun and N.ui.fun[key]
	return fill(if type(t) == "string" then t else key, values)
end

function ScreenFun.color(name: string?): Color3
	return (name and C[name]) or C.plateBlue
end

local function counters()
	local ok, m = pcall(function()
		return require(script.Parent.Counters)
	end)
	return ok and m or nil
end

function ScreenFun.cash(n: number): string
	local Counters = counters()
	return N.ui.cashPrefix .. (if Counters then Counters.short(n) else Kit.commas(n))
end

function ScreenFun.perSecond(n: number): string
	return ScreenFun.cash(n) .. N.ui.perSecond
end

-- REL75-CASH (requirements/rel75-cash.md 2.2 item 5): a boss's rate as Ui/BossPanel's perSecond shows it, two decimals below $1,000,
-- so a Bag Brute at the earn scale reads "$0.33/s", not "$0/s" (Counters.short rounds to whole dollars).
function ScreenFun.rate(n: number): string
	if n < 1000 then
		return N.ui.cashPrefix .. string.format("%.2f", n) .. N.ui.perSecond
	end
	return ScreenFun.perSecond(n)
end

-- ---------------------------------------------------------------- pieces

-- The corner icon: hangs off the header's left end, tilted, 16 px over the panel's corner. Kit.openPop drops it in last. Call inside the
-- modal's builder (m.panel exists then). The title moves right of it.
function ScreenFun.corner(m, key: string, px: number?)
	if not (m and m.panel) then
		return nil
	end
	local size = px or SC.REBIRTH.CORNER
	local over = SC.REBIRTH.CORNER_OVER
	local old = m.panel:FindFirstChild("CornerIcon")
	if old then
		old:Destroy()
	end
	local icon = Kit.cornerIcon(m.panel, key, { size = size, position = UDim2.fromOffset(-over, -over), deg = SC.REBIRTH.CORNER_DEG })
	-- M5 W5 (UF-2 report, unverified 3): on the smallest phone the panel's top sits close under Roblox's top bar, and a 16 px hang goes over it.
	-- The hang is clamped to the room between the panel's top and the safe top (Kit.safeInsets: the bar plus its gap), 0 at the least; it is worked
	-- out again whenever the panel moves or the scale changes (the modal lays itself out after this builder returns).
	local panel = m.panel
	local function hang()
		if not (panel.Parent and icon.Parent) then
			return
		end
		local frame = panel.Parent
		local s = Kit.scale()
		local topDesign = (panel.AbsolutePosition.Y - frame.AbsolutePosition.Y) / s
		local room = topDesign - Kit.safeInsets().top
		local h = math.clamp(room, 0, over)
		icon.Position = UDim2.fromOffset(-over, -h)
	end
	panel:GetPropertyChangedSignal("AbsolutePosition"):Connect(hang)
	panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(hang)
	task.defer(hang)
	if m.title then
		local x = size - over + 10
		m.title.Position = UDim2.fromOffset(x, 0)
		m.title.Size = UDim2.new(1, -(x + 60), 1, 0)
	end
	return icon
end

-- A tilted sticker: Kit.Tag in a job colour with outlined white text. p: text, fill (Color3), height, size (text), deg, position, anchor, name, still.
-- Returns tag, label.
function ScreenFun.sticker(parent: Instance, p)
	local tag, label = Kit.stamp(parent, { name = p.name or "Sticker", text = p.text, fill = p.fill or C.cashGreen, height = p.height or SC.SHOP.STICKER_H, size = p.size or TY.small, deg = p.deg or -6, position = p.position, anchor = p.anchor, still = p.still ~= false })
	return tag, label
end

-- The switch (A-2 3.6): the knob slides across in 0.10 s (Quad Out) and pops, the word and the colour follow, the toggle sound plays. `fn(on)` carries the
-- new state to the server; nothing is rebuilt, so the slide is seen. Reduced: the knob is at its end at once.
function ScreenFun.switch(parent: Instance, on: boolean, fn)
	local th = math.max(U.buttonH - 12, Kit.minDesign(U.touchMin))
	local btn = Instance.new("TextButton")
	btn.Name = "Toggle"
	btn.Text = ""
	btn.AutoButtonColor = false
	btn.BackgroundColor3 = on and C.cashGreen or C.pipEmpty
	btn.Size = UDim2.fromOffset(92, th)
	btn.Position = UDim2.new(1, -4, 0.5, 0)
	btn.AnchorPoint = Vector2.new(1, 0.5)
	btn.ZIndex = 4
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, U.radiusPx)
	cr.Parent = btn
	local st = Instance.new("UIStroke")
	st.Color = C.ink
	st.Thickness = U.outlinePx
	st.Parent = btn
	local KW = 0.42
	local function knobPos(isOn: boolean): UDim2
		return if isOn then UDim2.new(1 - KW, -4, 0.5, 0) else UDim2.new(0, 4, 0.5, 0)
	end
	local knob = Instance.new("Frame")
	knob.Name = "Knob"
	knob.BackgroundColor3 = C.white
	knob.AnchorPoint = Vector2.new(0, 0.5)
	knob.Position = knobPos(on)
	knob.Size = UDim2.new(KW, 0, 1, -10)
	knob.ZIndex = 5
	local kc = Instance.new("UICorner")
	kc.CornerRadius = UDim.new(0, U.radiusPx)
	kc.Parent = knob
	local ks = Instance.new("UIStroke")
	ks.Color = C.ink
	ks.Thickness = U.wellOutlinePx
	ks.Parent = knob
	Kit.StudTile(knob) -- UI look pass: the switch and its knob carry the stud tile
	knob.Parent = btn
	Kit.StudTile(btn)
	local word = Kit.Text(btn, { name = "Word", text = on and N.ui.bag.on or N.ui.bag.off, size = TY.small, align = on and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right, position = UDim2.fromOffset(on and 10 or -10, 0) })
	word.ZIndex = 5
	btn.Parent = parent
	btn:SetAttribute("On", on)
	btn.Activated:Connect(function()
		on = not on
		btn:SetAttribute("On", on)
		btn.BackgroundColor3 = on and C.cashGreen or C.pipEmpty
		word.Text = on and N.ui.bag.on or N.ui.bag.off
		word.TextXAlignment = on and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
		word.Position = UDim2.fromOffset(on and 10 or -10, 0)
		Kit.emitSound("toggle", btn)
		if Kit.reduced() then
			knob.Position = knobPos(on)
		else
			Kit.tween(knob, { Position = knobPos(on) }, SC.BAG.SWITCH_T, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			Kit.popScale(knob, SC.BAG.SWITCH_POP, 0.05, 0.08)
		end
		fn(on)
	end)
	return btn
end

-- ---------------------------------------------------------------- reward moments (3.9)

local function topLayerOk(): boolean
	local ok, Hud = pcall(function()
		return require(script.Parent.Hud)
	end)
	return ok and Hud.topLayer() ~= nil
end

-- creatureId -> zone, tier
local function parse(creatureId: string): (number?, number?)
	local z, t = string.match(creatureId, "^z(%d+)_t(%d+)$")
	return tonumber(z), tonumber(t)
end

-- The new-rarity reveal: a grey square shakes (the "what is it" beat), then the boss slams in on its tier colour with the tier word huge.
-- opts: hold, ribbon (default "NEW!"). Returns the handle, or nil when the screen layer is not up.
function ScreenFun.reveal(creatureId: string, opts)
	opts = opts or {}
	-- M6 UI-1: colour, word and portrait by Ids.rarityOf / Ids.portraitKey (the special: champion teal, SPECIAL, its own key; a key
	-- with no image yet draws the rarity silhouette in Kit.celebrate, never an empty frame)
	local zone, tier = parse(creatureId)
	local special = Ids.isSpecial(creatureId)
	if not special and (not zone or not tier or tier < 1 or tier > 6) or not topLayerOk() then
		return nil
	end
	local col, word = Kit.rarityStyle(creatureId, tier)
	local portrait = Ids.portraitKey(creatureId)
	local income = Config.Zones.INCOME and Config.Zones.INCOME[creatureId]
	if special then
		-- M6-G1 (D7-1's patch): the special earns at the own plot's BestZone, not its own Zones row ($8/s at any B); lazy require (no cycle)
		local okB, BaseCtl = pcall(require, script.Parent.Parent.Controllers.Base)
		if okB and type(BaseCtl) == "table" and BaseCtl.baseIncome then
			income = BaseCtl.baseIncome(creatureId, BaseCtl.ownPlotId()) or income
		end
	end
	if typeof(income) == "number" then
		income *= Config.Income.EARN_SCALE -- REL75-CASH 2.2 item 5: the server's perSecond at level 1 (the base row x the earn scale)
	end
	return Kit.celebrate({
		ribbon = opts.ribbon or ScreenFun.word("newBoss"),
		title = N.creatures[creatureId] or creatureId,
		portrait = portrait,
		fill = col,
		big = word,
		bigColor = col,
		sub = if income then ScreenFun.rate(income) else nil,
		reveal = true,
		hold = opts.hold or SC.REVEAL.HOLD,
		burst = { colors = { col, C.white } },
		onClose = opts.onClose,
	})
end

-- The REBIRTH card: star (or the arrows), "x<new>" counting up from the old multiplier, blue and white burst. n = the rebirth number.
function ScreenFun.rebirthMoment(n: number, oldMult: number, newMult: number)
	if not topLayerOk() then
		return nil
	end
	local fmt = function(v: number): string
		local t = if v % 1 == 0 then string.format("%d", v) else string.format("%.1f", v)
		return ScreenFun.word("multFmt", { n = t })
	end
	Kit.emitSound("rebirth", { n = n })
	return Kit.celebrate({
		ribbon = ScreenFun.word("rebirthRibbon", { n = n }),
		title = ScreenFun.word("youGot"),
		icon = if FUN.REBIRTH.STAR then "rebirthStar" else "rebirth",
		big = newMult,
		bigFrom = oldMult,
		fmt = fmt,
		bigDur = SC.REBIRTH.COUNT_DUR,
		bigColor = C.hussRed,
		sub = ScreenFun.word("rebirthSub"),
		hold = SC.REBIRTH.CARD_HOLD,
		burst = { colors = { C.plateBlue, C.white } },
	})
end

-- The purchase card. p: icon (Skin key), title, cash (a number: shown counted up in cash green and flown to the plate afterwards), big (a word
-- instead of a number), burstColors. Returns the handle.
function ScreenFun.grantCard(p)
	if not topLayerOk() then
		return nil
	end
	local numeric = type(p.cash) == "number" and p.cash > 0
	return Kit.celebrate({
		ribbon = ScreenFun.word("gotIt"),
		title = p.title,
		icon = p.icon,
		big = if numeric then p.cash else (p.big or ""),
		fmt = if numeric then ScreenFun.cash else nil,
		bigColor = C.cashGreen,
		hold = SC.GRANT.HOLD,
		burst = { colors = p.burstColors or { C.shopGold, C.white } },
		onClose = function()
			if numeric then
				local Counters = counters()
				local parts = Counters and Counters.parts()
				local Hud = require(script.Parent.Hud)
				local root = Hud.root()
				if parts and root and parts.cashPlate then
					Kit.fly(root, { icon = "cash", from = Vector2.new(root.AbsoluteSize.X / Kit.scale() / 2, root.AbsoluteSize.Y / Kit.scale() * FUN.CELEBRATE.AT_Y), to = parts.cashPlate, count = FUN.COUNTER.FLY_COUNT })
				end
			end
		end,
	})
end

-- "THANKS!" for a group / invite claim. p: icon, cash, sub.
function ScreenFun.groupCard(p)
	if not topLayerOk() then
		return nil
	end
	return Kit.celebrate({
		ribbon = ScreenFun.word("thanks"),
		title = p.title or "",
		icon = p.icon,
		big = p.cash or 0,
		fmt = ScreenFun.cash,
		bigColor = C.cashGreen,
		sub = p.sub,
		hold = SC.GROUP_CARD.HOLD,
		burst = { colors = { C.cashGreen, C.white } },
	})
end

-- ---------------------------------------------------------------- the boss win (client memory only)

function ScreenFun.seenTier(tier: number): boolean
	return seenTier[tier] == true
end

function ScreenFun.resetSession()
	seenTier = {}
end

-- Called with a Fight.State win payload. The first boss of each tier at MIN_TIER or higher this session reveals itself AFTER_S after the
-- defeat card (Feel's own card is not touched; this one comes second, never on top of it).
function ScreenFun.onWin(creatureId: string?)
	if type(creatureId) ~= "string" then
		return false
	end
	local _, tier = parse(creatureId)
	if not tier or tier < SC.REVEAL.MIN_TIER or seenTier[tier] then
		return false
	end
	seenTier[tier] = true
	task.delay(SC.REVEAL.AFTER_S, function()
		ScreenFun.reveal(creatureId)
	end)
	return true
end

function ScreenFun.start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		local ok, r = pcall(Net.get, "Fight", "State")
		if ok and r then
			r.OnClientEvent:Connect(function(p)
				if typeof(p) == "table" and p.state == "win" then
					ScreenFun.onWin(p.creatureId)
				end
			end)
		end
	end)
end

return ScreenFun
