--!nonstrict
-- Ui/Toasts: short messages top centre (M2-13; wording is B16, TEAM CALL M2-13-3).
--   Toasts.show(text, kind?, life?)   kind "info" (plate blue, M75-NOTICE-STUDS; it was a flat white well), "warn" (alarm orange), "good" (cash green); life = seconds on screen
--                              (default 2.6; M6 N8: the next-goal toast after the tutorial is a two-line instruction and stays longer)
--   Toasts.notice(kind, n?)    a Profile.Notice kind from Ids.NOTICES, text from Skin.Names.ui.notices
--   Toasts.reason(reason)      a refusal reason (Result.reason), text from Skin.Names.ui.reasons
-- Wired to Profile.Notice and to every failed Result of the screens' remotes (Bag, Boss, Base, Rebirth, Offline).
-- M5-U-1 (A-2 3.1): a toast comes in with Pop 0.9 -> 1 (0.15 s Back Out; the 16 px rise is left out because the toasts sit in a list layout,
-- which owns their Position) and leaves in 0.12 s (Quad In); a warning toast also shakes its text 4 px. Reduced: appears and goes at once.
-- Not a decision-maker: the server's reason is only shown. At most 3 on screen, 2.6 s each, the oldest goes first.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Skin = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Skin"))
local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names
local TOAST = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")).UiFun.TOAST

local Toasts = { AUTO_START = true }
local holder = nil
local MAX, LIFE = 3, 2.6
local TOAST_W = U.toastW

function Toasts.build(parent: Instance)
	if holder then
		holder:Destroy()
	end
	holder = Instance.new("Frame")
	holder.Name = "Toasts"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Position = UDim2.new(0.5, 0, 0, 58)
	holder.Size = UDim2.fromOffset(TOAST_W, 100)
	holder.ZIndex = 60
	holder.Parent = parent
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Vertical
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 4)
	list.Parent = holder
	return holder
end

function Toasts.instance()
	return holder
end

-- Top centre, in the counter row's height (below the real top bar); under the fight plate while a fight shows.
function Toasts.place()
	if not holder then
		return
	end
	local top = math.ceil((game:GetService("GuiService").TopbarInset.Max.Y + 10) / Kit.scale())
	-- the event banner slot (top centre) is reserved: while it holds a banner the toasts drop below it
	local slot = Hud.eventSlot()
	local banner = slot ~= nil and #slot:GetChildren() > 0
	-- M5 W5: the fight clock hangs under the fight plate; the toasts drop below it
	local fo = Hud.fight
	local clockRoom = 0
	if fo and type(fo.clockShowing) == "function" and fo.clockShowing() then
		clockRoom = fo.CLOCK_H + fo.CLOCK_GAP + 4
	end
	local y = top + (if Hud.fightShowing() then 90 + clockRoom else 0) + (if banner then U.eventBannerH + 6 else 0)
	-- REL-FIGHT-HDR (the manager, 2026-12-01: an orange toast sat exactly over the fight header's name): a toast that was already up when the plate
	-- arrived stayed at the top (place() ran only when a toast was shown), and the fixed 90 fell short of a plate pushed down by the top bar. While the
	-- plate shows, the toasts start under its REAL bottom (its resting place, not mid-drop) and under the clock plate when that shows.
	if Hud.fightShowing() and fo and type(fo.parts) == "function" then
		local okF, fp = pcall(fo.parts)
		local pl = okF and fp and fp.plate
		if pl and pl.Visible then
			local tgt = fp.plateTarget or pl.Position
			local bottom = tgt.Y.Offset + pl.Size.Y.Offset
			if clockRoom > 0 then
				bottom += fo.CLOCK_GAP + fo.CLOCK_H
			end
			y = math.max(y, math.ceil(bottom + 8) + (if banner then U.eventBannerH + 6 else 0))
		end
	end
	-- M5 G5: the fixed 90 + clock room fell 24 px short of the clock's real bottom (plate 132..164 vs toasts at 140, ScreensFight F11):
	-- read the drawn clock plate and start below it
	if clockRoom > 0 and type(fo.parts) == "function" then
		local okP, parts = pcall(fo.parts)
		local cp = okP and parts and parts.clock and parts.clock.plate
		local r0 = Hud.root()
		if cp and r0 and cp.AbsoluteSize.Y > 0 then
			local s = Kit.scale()
			local bottom = (cp.AbsolutePosition.Y + cp.AbsoluteSize.Y - r0.AbsolutePosition.Y) / s
			y = math.max(y, math.ceil(bottom + 6))
		end
	end
	-- UI look pass: on a narrow phone the slot stack (cells widen to their labels) reaches the centre: slide right to clear it
	local x = nil
	local root = Hud.root()
	local tiles = root and root:FindFirstChild("Tiles")
	if root and tiles and tiles.Visible and tiles.AbsoluteSize.X > 0 then
		local s = Kit.scale()
		local rootW = root.AbsoluteSize.X / s
		local tilesRight = (tiles.AbsolutePosition.X - root.AbsolutePosition.X + tiles.AbsoluteSize.X) / s
		local want = tilesRight + 8 + TOAST_W / 2
		if want > rootW / 2 then
			x = math.min(want, rootW - TOAST_W / 2 - 8)
		end
	end
	-- REL-PT-1 (the new-user playtest: every screen must stay readable): the toasts sit above the screens' layer, so while a screen is open
	-- they never cross its header (title, cash plate, X). Above the panel where they fit (the top bar's free middle counts); else below it;
	-- else just under the header, over the top of the body (never over the header).
	local panels = if type(Hud.openPanels) == "function" then Hud.openPanels() else {}
	local top = panels[#panels]
	if top and root and top.panel.AbsoluteSize.Y > 0 then
		local s = Kit.scale()
		local p0 = (top.panel.AbsolutePosition - root.AbsolutePosition) / s
		local o = U.outlinePx / math.max(s, 0.01)
		local py0, py1 = p0.Y - o, p0.Y + top.panel.AbsoluteSize.Y / s + o
		local rootH = root.AbsoluteSize.Y / s
		local need = Toasts.height()
		local hb = py0
		if top.header and top.header.AbsoluteSize.Y > 0 then
			hb = (top.header.AbsolutePosition.Y - root.AbsolutePosition.Y + top.header.AbsoluteSize.Y) / s
		end
		local ty
		if py0 - 4 - need >= 4 then
			ty = math.max(4, py0 - 4 - need)
		elseif py1 + 4 + need <= rootH - 4 then
			ty = py1 + 4
		else
			ty = hb + 6 + 2 * math.ceil(U.outlinePx / math.max(s, 0.01)) -- clear of the header's outline and its own
		end
		local cx = (top.panel.AbsolutePosition.X - root.AbsolutePosition.X + top.panel.AbsoluteSize.X / 2) / s
		holder.Position = UDim2.new(0, cx, 0, ty)
		holder:SetAttribute("OverScreen", top.name)
		return
	end
	holder:SetAttribute("OverScreen", nil)
	-- REL-FIGHT-HDR: during a fight the hold bar (a tall strip right of centre on a small phone) runs up under the toasts' row: the toasts narrow and
	-- slide left to end short of it (never past the counter stack's right edge); wide screens keep the full width
	local width, cx = TOAST_W, x or (root and root.AbsoluteSize.X / Kit.scale() / 2) or 0
	if Hud.fightShowing() and root then
		local okB, bp = pcall(function()
			return require(script.Parent.HussBar).parts()
		end)
		local bar = okB and bp and bp.root
		if bar and bar.AbsoluteSize.X > 0 then
			local s = Kit.scale()
			local bx0 = (bar.AbsolutePosition.X - root.AbsolutePosition.X) / s
			local by0 = (bar.AbsolutePosition.Y - root.AbsolutePosition.Y) / s
			local bx1 = bx0 + bar.AbsoluteSize.X / s
			local rows = Toasts.height()
			if y + rows > by0 - 4 and cx + width / 2 > bx0 - 6 and cx - width / 2 < bx1 + 6 then
				local leftLimit = 8
				if tiles and tiles.Visible and tiles.AbsoluteSize.X > 0 then
					leftLimit = (tiles.AbsolutePosition.X - root.AbsolutePosition.X + tiles.AbsoluteSize.X) / s + 8
				end
				local right = bx0 - 6
				width = math.max(150, math.min(TOAST_W, right - leftLimit))
				cx = math.clamp(cx, leftLimit + width / 2, right - width / 2)
			end
		end
	end
	holder.Size = UDim2.fromOffset(width, holder.Size.Y.Offset)
	holder.Position = UDim2.new(0, cx, 0, y)
end

-- the height the shown toasts take (design px), at least one line's plate
function Toasts.height(): number
	local h, n = 0, 0
	if holder then
		local s = Kit.scale()
		for _, c in ipairs(holder:GetChildren()) do
			if c:IsA("GuiObject") and c.AbsoluteSize.Y > 0 then
				h += c.AbsoluteSize.Y / s
				n += 1
			end
		end
	end
	return math.max(h + math.max(0, n - 1) * 4, Kit.textSize(TY.small) + 12) + 2 * math.ceil(U.wellOutlinePx / math.max(Kit.scale(), 0.01))
end

local order = 0
function Toasts.show(text: string, kind: string?, life: number?)
	if not holder then
		return
	end
	Toasts.place()
	local children = {}
	for _, c in ipairs(holder:GetChildren()) do
		if c:IsA("Frame") then
			table.insert(children, c)
		end
	end
	table.sort(children, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	while #children >= MAX do
		table.remove(children, 1):Destroy()
	end
	-- M75-NOTICE-STUDS: every toast is a stud plate with white outlined words; the plain "info" toast (zone READY, saving notes, the next-goal
	-- line) was a flat white well and is now plate blue, the kit's colour for a neutral message
	local fill = (kind == "warn" and C.alarmOrange) or (kind == "good" and C.cashGreen) or C.plateBlue
	order += 1
	local plate = Kit.Plate(holder, { name = "Toast", fill = fill, size = UDim2.new(1, 0, 0, 0), outline = U.wellOutlinePx }) -- studded on every colour, kit board 03
	plate.AutomaticSize = Enum.AutomaticSize.Y
	plate.LayoutOrder = order
	plate.ZIndex = 61
	-- UI look pass: the padding lives on the label, so the stud tile covers the whole (automatic-height) plate
	local label = Kit.Text(plate, { name = "Text", text = text, size = TY.small, color = C.white, body = true, position = UDim2.fromOffset(10, 0), sizeU = UDim2.new(1, -20, 0, 0) })
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	pad.Parent = label
	label.TextWrapped = true
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.ZIndex = 62
	Toasts.place() -- REL-PT-1: again with this toast's height (above an open screen's panel it needs its room)
	task.defer(Toasts.place)
	for _, d in ipairs(plate:GetChildren()) do
		if d.Name == "Studs" then
			d.ZIndex = 61
		end
	end
	if not Kit.reduced() then
		local ps = Kit.scaleChild(plate, "Pop")
		ps.Scale = TOAST.IN_FROM
		Kit.tween(ps, { Scale = 1 }, TOAST.IN_T, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		if kind == "warn" then
			Kit.shake(label, TOAST.SHAKE_PX, 1)
		end
	end
	task.delay(if type(life) == "number" and life > 0 then life else LIFE, function()
		if plate.Parent then
			if Kit.reduced() then
				plate:Destroy()
				return
			end
			local ps = Kit.scaleChild(plate, "Pop")
			Kit.tween(ps, { Scale = 0.9 }, TOAST.OUT_T, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Kit.tween(plate, { BackgroundTransparency = 1 }, TOAST.OUT_T, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Kit.tween(label, { TextTransparency = 1 }, TOAST.OUT_T, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(TOAST.OUT_T + 0.01, function()
				plate:Destroy()
			end)
		end
	end)
	return plate
end

function Toasts.notice(kind: string, n: number?)
	local text = N.ui.notices[kind]
	if not text then
		return
	end
	local warn = kind == "notSaving" or kind == "saveFailed" or kind == "promptBusy"
	Toasts.show(Hud.fill(text, { n = n }), warn and "warn" or "info")
end

function Toasts.reason(reason: string?)
	-- M7 CARRY_STACK (W2 merge): a 'carrying' refusal while the stack holds 2+ says the head is full. CarryLimit exists only while the
	-- flag is on (Systems/Carry), so off this is the old line.
	if reason == "carrying" and N.ui.reasons.carryingFull then
		local lp = game:GetService("Players").LocalPlayer
		local lim = lp and lp:GetAttribute("CarryLimit")
		if typeof(lim) == "number" and lim >= 2 then
			Toasts.show(N.ui.reasons.carryingFull, "warn")
			return
		end
	end
	Toasts.show(N.ui.reasons[reason or "generic"] or N.ui.reasons.generic, "warn")
end

function Toasts.start(ctx)
	local root = Hud.root()
	if not root then
		return
	end
	Toasts.build(root)
	if type(Hud.onModalOpened) == "function" then
		Hud.onModalOpened(function()
			task.defer(Toasts.place) -- REL-PT-1: a screen opening under a shown toast moves it off the header
		end)
	end
	-- M6 N8: a banner that arrives (or leaves) while a toast is up moves the toasts at once; place() ran only when a toast was shown, so
	-- a banner dropping in afterwards could sit over a two-line toast (one candidate for the manager's cut-off line; not reproduced)
	-- REL-FIGHT-HDR: the fight plate and its clock come and go on their own; while a toast is up the holder follows them every frame
	game:GetService("RunService").Heartbeat:Connect(function()
		if holder and holder.Parent and holder:FindFirstChild("Toast") then
			Toasts.place()
		end
	end)
	task.spawn(function()
		local slot = nil
		for _ = 1, 20 do
			slot = Hud.eventSlot()
			if slot then
				break
			end
			task.wait(0.5)
		end
		if slot then
			slot.ChildAdded:Connect(function()
				task.defer(Toasts.place)
			end)
			slot.ChildRemoved:Connect(function()
				task.defer(Toasts.place)
			end)
		end
	end)
	task.spawn(function()
		local function listen(family, name, fn)
			local ok, r = pcall(Net.get, family, name)
			if ok then
				r.OnClientEvent:Connect(fn)
			end
		end
		listen("Profile", "Notice", function(p)
			if typeof(p) == "table" and typeof(p.kind) == "string" then
				Toasts.notice(p.kind, if typeof(p.n) == "number" then p.n else nil)
			end
		end)
		for _, fam in ipairs({ { "Bag", "Result" }, { "Boss", "Result" }, { "Base", "Result" }, { "Offline", "Result" } }) do
			listen(fam[1], fam[2], function(p)
				if typeof(p) == "table" and p.ok == false then
					Toasts.reason(p.reason)
				end
			end)
		end
		-- M4-Q1 fix 5: a lost fight and a refused start say why. Loss = the hearts ran out (no reason); a death or leave says nothing.
		-- Refusals worth words: cooldown ('closed' is the roamer's own cooldown) and beaten -> "Wait a moment."
		-- M7 W1 merge (m7-spec 1.6; verification/m7-giant.md line 9): the giant's own refusals in the skin's words. A 'closed' while a giant
		-- is up (Events.State.giant) is the player's own post-loss cooldown on it: that falls through to the usual "Wait a moment.", never
		-- "The giant is asleep". Flags off: no giant roamer exists, so nothing here runs.
		local function giantRefusal(p): boolean
			local okC, Config = pcall(function()
				return require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
			end)
			local roamer = okC and Config.Giant and Config.Giant.ROAMER
			local g = N.ui.giantRefusals
			if not roamer or p.padId ~= roamer or typeof(g) ~= "table" then
				return false
			end
			local up, nextText = false, nil
			local okE, EC = pcall(function()
				return require(script.Parent.EventChip)
			end)
			if okE and type(EC) == "table" and type(EC.giantNow) == "function" then
				up, nextText = EC.giantNow()
			end
			local function withTime(line: string?): string
				if not line then
					return N.ui.reasons.state or N.ui.reasons.generic
				end
				if string.find(line, "{time}", 1, true) and not nextText then
					return N.ui.reasons.state or N.ui.reasons.generic -- no next start known (the event is over): no half sentence
				end
				return (string.gsub(line, "{time}", function()
					return nextText or ""
				end))
			end
			if p.reason == "tutorial" then
				Toasts.show(g.tutorial or N.ui.reasons.generic, "warn")
				return true
			elseif p.reason == "wonThisHour" then
				Toasts.show(withTime(g.wonThisHour), "warn")
				return true
			elseif p.reason == "closed" and not up then
				Toasts.show(withTime(g.closed), "warn")
				return true
			end
			return false
		end
		listen("Fight", "State", function(p)
			if typeof(p) ~= "table" then
				return
			end
			if p.state == "refused" and giantRefusal(p) then
				return
			end
			if p.state == "loss" and p.reason == "time" then
				Toasts.show(N.ui.toasts.timeUp or "", "warn") -- M5 W5: the fight clock ran out (the overlay says TIME!)
			elseif p.state == "loss" and p.reason == nil then
				-- M5 W5 (friction F2): in the tutorial a loss with the Power in hand was a missed counter: the T4 line says so, no "Too strong"
				local okT, T = pcall(function()
					return require(script.Parent.Parent.Controllers.Tutorial)
				end)
				if not (okT and type(T) == "table" and T.active and T.active() and T.enoughPower and T.enoughPower()) then
					Toasts.show(N.ui.toasts.fightLost, "warn")
				end
			elseif p.state == "refused" and p.reason == "carrying" and typeof(game:GetService("Players").LocalPlayer:GetAttribute("CarryLimit")) == "number" then
				Toasts.reason("carrying") -- M7 CARRY_STACK (W2 merge): a fight start refused at the stack limit (flag off: no attribute, no toast, as released)
			elseif p.state == "refused" and p.reason == "taken" then
				Toasts.reason("taken") -- REL-BOSS-1: another player got there first (a same-frame start, or a stale FIGHT on screen)
			elseif p.state == "refused" and (p.reason == "cooldown" or p.reason == "closed" or p.reason == "beaten") then
				-- REL-FIGHT-HDR: a refusal that lands while a fight is running or showing (a second FIGHT tap, the HUSS tap that starts it) is noise:
				-- the fight IS on. Only a refusal with no fight up says "Wait a moment."
				local active = false
				local okA, F = pcall(function()
					return require(script.Parent.Parent.Controllers.Fight)
				end)
				if okA and type(F) == "table" and type(F.active) == "function" and F.active() ~= nil then
					active = true
				end
				if not active and not Hud.fightShowing() then
					Toasts.reason("cooldown")
				end
			end
		end)
		-- M7 CARRY_STACK (W2 merge): the first stacked win ever pops "2 ON YOUR HEAD!" once (Carry.State.stackFirst, sent once by the
		-- server with flags.StackSeen; the same field Controllers/Carry keeps in Carry.info().stackFirst). Flag off: never sent.
		local stackFirstShown = false
		listen("Carry", "State", function(p)
			if typeof(p) == "table" and p.stackFirst == true and not stackFirstShown then
				local line = N.ui.carry and N.ui.carry.stackFirst
				if typeof(line) == "string" and line ~= "" then
					stackFirstShown = true
					Toasts.show(line, "good")
				end
			end
		end)
		listen("Rebirth", "Result", function(p)
			if typeof(p) ~= "table" then
				return
			end
			if p.ok then
				Toasts.show(Hud.fill(N.ui.rebirth.done, { n = p.rebirths or "" }), "good")
			else
				Toasts.reason(p.reason)
			end
		end)
	end)
end

return Toasts
