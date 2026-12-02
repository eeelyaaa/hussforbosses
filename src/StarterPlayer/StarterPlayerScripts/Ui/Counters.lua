--!nonstrict
-- Ui/Counters: the Power plate (Huss red) and the cash plate (cash green), top left (style guide 6, "Counter plates").
--   setPower(n)   setCash(n)   popPower(amount, big, fromPos?, chip?)   popCash(amount, fromScreen?, coins?, chip?)  (popCash: M1-14; chip: M7 bonus chip)
-- M5-U-1 (A-2 3.1): the plates are 38 px tall with a 24 px number and a 44 px icon overlapping the edge by 10 (Config.UiFun.COUNTER). A rise of
-- 1 percent or more (or any rise a flyer carries) rolls with Kit.countTo (0.4 s) and bumps the plate; a smaller rise sets the text and bumps; a
-- fall (a spend) counts down in 0.25 s with no pop and the number shakes 3 px. A rise a flyer carries waits for the first landing, then rolls.
-- M2 (B16, TEAM CALL M2-13-1): below 10,000 full with separators (1,240); from 10,000 shortened with one decimal cut down,
-- never rounded up, and ".0" dropped (48.2K, 10.4M, 10M); suffixes from Skin.Names.ui.suffix. Counters.short(n) is the one rule. The plates are studded, 32 px tall,
-- 3 px ink outline, icon 36 px overlapping the left edge by 8 px, number 18 px white with an ink outline, not pressable.
-- Icons are plain stand-ins while Skin.Icons.power / cash are 0 (M3 uploads).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Skin = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Skin"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Net = require(Shared:WaitForChild("Net"))
local BoostRead = require(Shared:WaitForChild("BoostRead"))
local FUN = Config.UiFun
local CHIP = Config.UiScreens.CHIP
local CNT = FUN.COUNTER
local C, U, TY = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type

local Counters = {}
local S = nil
local boostState = nil -- the last Boosts.State payload (kept across a HUD rebuild)
local boostListening = false
-- REL-HUD-2: the last Power and cash the HUD was told, kept across a HUD rebuild and across a value that arrives before the plates exist; nil until the first.
-- The first value of each is set as is (no roll-up from 0), and Counters.build draws the last ones from its first frame.
local lastStat = { power = nil, cash = nil } :: { power: number?, cash: number? }
local TIMED_ICON = { power2x = "power2x", income2x = "cash2x" } -- the chip's icon per timed boost (structure; the pictures are the skin's)

local CASH_PREFIX = Skin.Names.ui.cashPrefix
local MIN_PLATE_W = 96

-- M5 UF-2 (A-2 3.1, RU-1 left it unbuilt): the boost chip with minutes left. One chip per active timed boost, hung under the plate of the stat it boosts
-- (Power boosts under the Power plate, income boosts under the cash plate): a plate-blue tag with the boost's icon and "12m", slammed in; in its last minute
-- an alarm-orange tag (a warning, by its job). No pulse. One delayed re-check per chip at the next change (a minute boundary or the end), never a loop.
-- REL-HUD-1 (the manager, 2026-12-01: "we need an indication that the 2x power is in effect. maybe by the power level of the user just a
-- small 2x text"): the chip says the multiplier before the minutes ("2x 8m"), from Config.Boosts.TIMED[tk].mult and the skin's boostChip string.
local function chipWord(minutes: number, mult: number?): string
	local R = Skin.Names.ui.rewards
	local t = R and R.timeM or "{m}"
	local time = (string.gsub(t, "{m}", tostring(minutes)))
	local f = R and R.boostChip
	if type(mult) ~= "number" or type(f) ~= "string" then
		return time
	end
	local out = string.gsub(f, "{x}", tostring(mult))
	return (string.gsub(out, "{time}", function() return time end))
end

local function refreshChip(tk: string)
	if not S then
		return
	end
	local spec = Config.Boosts.TIMED[tk]
	local left = BoostRead.timedLeft(boostState, tk, workspace:GetServerTimeNow())
	local ch = S.chips[tk]
	if left <= 0 or not spec then
		if ch then
			ch.frame:Destroy()
			S.chips[tk] = nil
		end
		return
	end
	local plate = if spec.key == "power" then S.powerPlate else S.cashPlate
	local minutes = math.ceil(left / 60)
	local warn = left <= CHIP.WARN_S
	if not ch or not ch.frame.Parent then
		local frame, label = Kit.Tag(plate, { name = "BoostChip_" .. tk, text = "", fill = C.plateBlue, textColor = C.white, size = TY.small, height = CHIP.H, position = UDim2.fromOffset(CHIP.X, CNT.H - CHIP.DROP) })
		Kit.outlineLabel(label)
		label.Position = UDim2.fromOffset(CHIP.ICON + 6, 0)
		frame.ZIndex = 5
		label.ZIndex = 7
		local icon = Kit.Icon(frame, TIMED_ICON[tk] or tk, { name = "Icon", size = CHIP.ICON, position = UDim2.fromOffset(4, (CHIP.H - CHIP.ICON) / 2) })
		icon.ZIndex = 7
		Kit.tilt(frame, CHIP.DEG)
		ch = { frame = frame, label = label, gen = 0 }
		S.chips[tk] = ch
		Kit.slam(frame)
	end
	ch.label.Text = chipWord(minutes, spec.mult)
	ch.warn = warn
	local fill = if warn then C.alarmOrange else C.plateBlue
	ch.frame.BackgroundColor3 = fill
	local inset = ch.frame:FindFirstChild("Inset")
	local edge = inset and inset:FindFirstChild("Edge")
	if edge then
		edge.Color = Kit.shade(fill, U.insetShade or 0.82)
	end
	ch.gen += 1
	local gen = ch.gen
	local wake = if minutes > 1 then left - (minutes - 1) * 60 + 0.05 else left + 0.05
	task.delay(wake, function()
		if S and S.chips[tk] == ch and ch.gen == gen then
			refreshChip(tk)
		end
	end)
end

function Counters.refreshBoosts()
	if not S then
		return
	end
	for tk in pairs(Config.Boosts.TIMED) do
		refreshChip(tk)
	end
end

-- a Boosts.State payload (the server's; display only). Also the check's seam.
function Counters.setBoostState(p)
	boostState = if typeof(p) == "table" then p else nil
	Counters.refreshBoosts()
end

-- B16: the one number-shortening rule for every screen.
function Counters.short(n: number): string
	n = math.floor(n + 0.5)
	if n < 10000 then
		return Kit.commas(n)
	end
	local suf = Skin.Names.ui.suffix
	local v, i = n, 0
	while v >= 1000 and i < #suf do
		v /= 1000
		i += 1
	end
	local t = math.floor(v * 10 + 1e-6) / 10
	if t >= 1000 and i < #suf then
		t /= 1000
		i += 1
	end
	local s = if t % 1 == 0 then string.format("%d", t) else string.format("%.1f", t)
	return s .. suf[i]
end

function Counters.height(): number
	return CNT.H
end

local function plate(parent: Instance, name: string, fill: Color3, iconKey: string, standIn: Color3)
	return Kit.Counter(parent, { name = name, fill = fill, iconKey = iconKey, standIn = standIn, minWidth = MIN_PLATE_W, text = "0", size = FUN.TYPE.counter, height = CNT.H, iconPx = CNT.ICON, overlap = CNT.OVERLAP })
end

-- REL-UI-4 (the manager, 2026-11-30: "the upgrade should show cash at the top next to the header. maybe near the x"): a copy of the HUD cash
-- plate (same Kit.Counter, cash green, the cash icon, "$" + Counters.short) for a modal header (Hud.modal p.cash). It follows the cash live:
-- every Counters.setCash sets it too (and bumps it on a rise). Sized by the header (sizeHeaderCash): the plate, its icon and its number
-- scale down together so plate and icon stay inside the header with the close button's gap.
-- REL-UI-9 (the manager, 2026-12-01: buying in Upgrades "doesn't update the money counter on the overlay"): this was a weak-keyed table.
-- A label held only by the game tree has no strong Lua reference, so the garbage collector dropped its entry after a while and the header
-- copy stopped following the cash. Strong keys now; an entry leaves when its label is destroyed (below) or found without a parent.
local headerCash = {} -- value label -> true
local function headerFmt(n: number): string
	return CASH_PREFIX .. Counters.short(n)
end
function Counters.headerCash(parent: Instance)
	local f, v = Kit.Counter(parent, { name = "HeaderCash", fill = C.cashGreen, iconKey = "cash", standIn = C.white, minWidth = MIN_PLATE_W, text = headerFmt(S and S.cash or 0), size = FUN.TYPE.counter, height = CNT.H, iconPx = CNT.H, overlap = CNT.OVERLAP })
	f.ZIndex = 5
	for _, d in ipairs(f:GetDescendants()) do
		if d:IsA("GuiObject") then
			d.ZIndex = math.max(d.ZIndex, 6)
		end
	end
	headerCash[v] = true
	v.Destroying:Connect(function()
		headerCash[v] = nil
	end)
	f:SetAttribute("HeaderCash", true)
	return f
end
-- the plate's height h (design px): the icon is as tall as the plate (it must not pass the header's edge), the number fits in it
function Counters.sizeHeaderCash(f: Frame, h: number)
	local min = f:FindFirstChildWhichIsA("UISizeConstraint")
	if min then
		min.MinSize = Vector2.new(MIN_PLATE_W, h)
	end
	f.Size = UDim2.fromOffset(MIN_PLATE_W, h)
	local v = f:FindFirstChild("Value")
	local icon = f:FindFirstChild("Icon")
	local ip = h
	if icon then
		icon.Size = UDim2.fromOffset(ip, ip)
		icon.Position = UDim2.fromOffset(-CNT.OVERLAP, 0)
	end
	if v then
		v.Position = UDim2.fromOffset(ip - CNT.OVERLAP + 6, 0)
		v.Size = UDim2.fromOffset(0, h)
	end
end
-- the room the plate takes at height h with the longest number a header shows (the short form never passes "999.9K" width much)
function Counters.headerCashWidth(h: number): number
	local text = CASH_PREFIX .. "999.9" .. (Skin.Names.ui.suffix[1] or "K")
	return math.max(MIN_PLATE_W, h - CNT.OVERLAP + 6 + math.ceil(Kit.measure(text, FUN.TYPE.counter, 100000).X) + 12) + CNT.OVERLAP -- the icon hangs OVERLAP past the left edge
end
function Counters.headerCashLabels()
	local out = {}
	for l in pairs(headerCash) do
		if l.Parent then
			table.insert(out, l)
		end
	end
	return out
end
local function setHeaderCash(n: number, rose: boolean)
	for l in pairs(headerCash) do
		if l.Parent then
			l.Text = headerFmt(n)
			if rose and l.Parent:IsA("GuiObject") then
				Kit.bump(l.Parent)
			end
		else
			headerCash[l] = nil
		end
	end
end

function Counters.build(parent: Instance, position: UDim2?)
	Counters.destroy()
	S = { root = parent }
	local holder = Instance.new("Frame")
	holder.Name = "Counters"
	holder.BackgroundTransparency = 1
	holder.AutomaticSize = Enum.AutomaticSize.X
	holder.Size = UDim2.fromOffset(0, CNT.H + 4)
	holder.Position = position or UDim2.fromOffset(16, 48)
	holder.Parent = parent
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.Padding = UDim.new(0, 14)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = holder
	S.holder = holder

	S.powerPlate, S.powerValue = plate(holder, "PowerPlate", C.hussRed, "power", C.flashYellow)
	S.powerPlate.LayoutOrder = 1
	S.cashPlate, S.cashValue = plate(holder, "CashPlate", C.cashGreen, "cash", C.white)
	S.cashPlate.LayoutOrder = 2
	S.cashValue.Text = CASH_PREFIX .. Counters.short(lastStat.cash or 0) -- TUT-FIX-2 (look review M4e): one format from the first frame, "$0" (was "0" until cash first changed)
	S.power, S.cash = lastStat.power or 0, lastStat.cash or 0
	S.powerValue.Text = Counters.short(S.power) -- REL-HUD-2: a rebuild shows the last Power from its first frame
	S.chips = {}
	S.flyLand, S.rollGen = { power = 0, cash = 0 }, { power = 0, cash = 0 }
	if not boostListening then
		boostListening = true
		task.spawn(function()
			local ok, r = pcall(Net.get, "Boosts", "State")
			if ok and r then
				r.OnClientEvent:Connect(Counters.setBoostState)
			end
		end)
	end
	Counters.refreshBoosts() -- a chip drawn before a HUD rebuild is drawn again
	return holder
end

function Counters.destroy()
	if S then
		S.holder:Destroy()
		S = nil
	end
end

function Counters.instance()
	return S and S.holder
end

function Counters.parts()
	return S
end

-- one stat's change: roll up (rise), roll down (spend), or just set
local function change(kind: string, n: number)
	local prev = S[kind]
	S[kind] = n
	if lastStat[kind] == nil then
		prev = n -- REL-HUD-2: the first value is shown as is, never rolled up from 0
	end
	lastStat[kind] = n
	local label = if kind == "power" then S.powerValue else S.cashValue
	local plateObj = if kind == "power" then S.powerPlate else S.cashPlate
	local fmt = if kind == "cash" then function(x: number): string
		return CASH_PREFIX .. Counters.short(x)
	end else Counters.short
	if prev == n or Kit.reduced() or not Kit.motionLive() then
		label.Text = fmt(n)
		if prev ~= n and n > prev then
			Kit.bump(plateObj)
		end
		return
	end
	S.rollGen[kind] += 1
	local gen = S.rollGen[kind]
	if n > prev then
		local flying = os.clock() < S.flyLand[kind] + 0.6
		local rise = (n - prev) / math.max(prev, 1)
		if rise >= CNT.MIN_RISE or flying then
			local function roll()
				if S == nil or S.rollGen[kind] ~= gen or not label.Parent then
					return
				end
				Kit.countTo(label, prev, n, { fmt = fmt, dur = FUN.COUNT.T, cash = kind == "cash" })
				Kit.bump(plateObj)
			end
			local wait = S.flyLand[kind] - os.clock()
			if flying and wait > 0 then
				task.delay(wait, roll) -- the count-up starts at the first landing
			else
				roll()
			end
		else
			label.Text = fmt(n)
			Kit.bump(plateObj)
		end
	else
		Kit.countTo(label, prev, n, { fmt = fmt, dur = CNT.FALL_T, noPop = true })
		Kit.shake(label, CNT.SHAKE_PX, 1)
	end
end

function Counters.setPower(n: number)
	if not S then
		lastStat.power = n
		return
	end
	change("power", n)
end

-- REL-HUD-2: seeds Power and cash from the server's Player attributes "Stat_power" / "Stat_cash" (Data/Session mirrors them before every Profile.Changed),
-- for a client whose listener connected after the join snapshot was fired. Display only; a later Profile.Changed overrides it.
function Counters.seedFrom(player: Instance?)
	if not player then
		return
	end
	local p, c = player:GetAttribute("Stat_power"), player:GetAttribute("Stat_cash")
	if typeof(p) == "number" then
		Counters.setPower(p)
	end
	if typeof(c) == "number" then
		Counters.setCash(c)
	end
end

function Counters.setCash(n: number)
	if not S then
		lastStat.cash = n
		return
	end
	local prev = S.cash
	change("cash", n)
	setHeaderCash(n, n > (prev or 0)) -- REL-UI-4: the header copies follow
end

-- keep a pop's start point (design px) out from under Roblox's top bar: its half height (15) plus 10 screen px below TopbarInset
local function clampBelowTopbar(root: GuiObject, from: Vector2): Vector2
	-- the root's origin is the screen's top (IgnoreGuiInset), so TopbarInset (screen px) / scale is design px here
	local minY = (game:GetService("GuiService").TopbarInset.Max.Y + 10) / Kit.scale() + 15
	return Vector2.new(from.X, math.max(from.Y, minY))
end

-- M7 W2 merge (PET_PROMPTS, m7-spec 7.3): a paid pet's bonus chip rides beside a pop ("x2"). Ui/BonusChips decides (flag + owned);
-- nothing is drawn for anyone else, and with the flag off nothing changes. chip = { pet = petId, key = Names.ui.bonusChips key }.
local function attachChip(label: TextLabel, text: string, textSize: number, chip)
	if typeof(chip) ~= "table" then
		return
	end
	local ok, BonusChips = pcall(require, script.Parent.BonusChips)
	if not (ok and type(BonusChips) == "table" and type(BonusChips.make) == "function") then
		return
	end
	local okM, plate = pcall(BonusChips.make, label, chip.pet, chip.key)
	if not okM or not plate then
		return
	end
	local w = Kit.measure(text, textSize, 400).X
	plate.AnchorPoint = Vector2.new(0, 0.5)
	plate.Position = UDim2.new(0.5, math.ceil(w / 2) + 4, 0.5, 0)
	plate.ZIndex = label.ZIndex
end

-- M7 COULD-HAVE (PET_PROMPTS): a pop that carries a pet chip is a gain that pet doubles. For a player who does NOT own the pet, Ui/CouldHave asks the
-- server whether the "with <pet>: ... instead of ..." line may show (the server holds every cap); it never draws for an owner or with the flag off.
local function considerCouldHave(chip, amount)
	if typeof(chip) ~= "table" or typeof(chip.pet) ~= "string" then
		return
	end
	local ok, CouldHave = pcall(require, script.Parent.CouldHave)
	if ok and type(CouldHave) == "table" and type(CouldHave.consider) == "function" then
		pcall(CouldHave.consider, chip.pet, amount)
	end
end

-- "+N" flies to the Power plate (0.35 s, Quad In) and the plate bumps; the third punch (big) is bigger.
-- fromPos: a Vector2 in design px relative to the root; default is below and right of the plate.
function Counters.popPower(amount: number, big: boolean?, fromPos: Vector2?, chip: any?)
	if not S then
		return
	end
	local root = S.root
	local target = Kit.toDesign(root, S.powerPlate)
	local from = clampBelowTopbar(root, fromPos or (target + Vector2.new(40, 90)))
	local label = Kit.Text(root, {
		name = "PowerPop",
		text = "+" .. Counters.short(amount),
		size = big and 26 or TY.huss,
		anchor = Vector2.new(0.5, 0.5),
		position = UDim2.fromOffset(from.X, from.Y),
		sizeU = UDim2.fromOffset(120, 30),
	})
	label.ZIndex = 20
	attachChip(label, label.Text, big and 26 or TY.huss, chip) -- M7: Muscle Mole "x2" (Main.client passes it for a bag burst)
	considerCouldHave(chip, amount)
	S.flyLand.power = os.clock() + 0.35
	Kit.tween(label, { Position = UDim2.fromOffset(target.X, target.Y) }, 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	local plateRef = S.powerPlate
	task.delay(0.35, function()
		label:Destroy()
		if plateRef.Parent then
			Kit.popScale(plateRef, big and 1.2 or 1.1, 0.06, 0.1)
		end
	end)
end

-- "+$N" flies to the cash plate (0.35 s, Quad In) and the plate bumps. fromScreen: a Vector2 in screen px (the HUD ignores the
-- GuiInset, so viewport px); default is below and right of the plate. (M1-14)
function Counters.popCash(amount: number, fromScreen: Vector2?, coins: boolean?, chip: any?)
	if not S then
		return
	end
	local root = S.root
	local target = Kit.toDesign(root, S.cashPlate)
	local from = clampBelowTopbar(root, if fromScreen then (fromScreen - root.AbsolutePosition) / Kit.scale() else (target + Vector2.new(40, 90)))
	local label = Kit.Text(root, {
		name = "CashPop",
		text = "+" .. CASH_PREFIX .. Counters.short(amount),
		size = TY.huss,
		anchor = Vector2.new(0.5, 0.5),
		position = UDim2.fromOffset(from.X, from.Y),
		sizeU = UDim2.fromOffset(140, 30),
	})
	label.ZIndex = 20
	attachChip(label, label.Text, TY.huss, chip) -- M7: Penny Pig "x2" (Controllers/Base and AutoCollectFeedback pass it for a pad collect)
	considerCouldHave(chip, amount)
	S.flyLand.cash = os.clock() + 0.35
	if coins ~= false then
		-- A-2 3.1: a cash collect, claim or sell also flies six coins to the plate (the count-up waits for the first landing)
		Kit.fly(root, { icon = "cash", from = from, to = S.cashPlate, count = CNT.FLY_COUNT, noBump = true })
	end
	Kit.tween(label, { Position = UDim2.fromOffset(target.X, target.Y) }, 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	local plateRef = S.cashPlate
	task.delay(0.35, function()
		label:Destroy()
		if plateRef.Parent then
			Kit.popScale(plateRef, 1.1, 0.06, 0.1)
		end
	end)
end

return Counters
