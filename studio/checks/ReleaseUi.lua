if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- REL-UI (gui-designer gui-relfix, 2026-11-30): the manager's seven UI fixes before release, one row family each. Edit mode, studio lock held,
-- after a sync:   require(game.ServerStorage.DevSync:Clone()).run("checks/ReleaseUi.lua")
-- At 874x402, 640x300, 1024x768, 1280x720 and 1920x1080 (fake payloads only: no remote, no prompt, nothing saved):
--   U1 (item 1, "remove the background color from text boxes. let it be transparent"): no TextClear patch anywhere on the HUD and the screens;
--      the boxes that held text on a white fill are bare (Earns, DescWell, Strip, Note, BoughtCash, Settings / Upgrades rows, ...); the words in
--      them are white (or their own colour) with the ink outline
--   U2 (item 2, "i captured a bumble brute and there was no picture"; phone only): every creature id (Ids.ALL_CREATURES: the 36, the Bag Brute,
--      Champ Roo) resolves to a ViewportFrame holding its real model (Kit.Portrait), never the silhouette; the boss panel's picture is that view
--   U3 (item 3, "the border elements ... are cut off on the cards. specifically left side"): in the Shop, Pets, Upgrades and Spin, every outlined
--      frame (cards, plates, buttons, lips) that sits in a scroller has its whole outline rectangle (frame +- its UIStroke) inside the scroller's
--      window horizontally and inside its canvas vertically (rotated pieces skipped)
--   U4 (item 4, "the upgrade should show cash at the top next to the header. maybe near the x"): Upgrades and the boss panel carry a cash plate
--      in the header, left of the X, inside the header, clear of the title, showing "$" + Counters.short(cash) and following setCash live
--   U5 (item 5, "the x buttons ... are not have a gap on the bottom cleanly"): on every modal the X's face, lip and outlines keep the small gap
--      (Hud.closeGap) to the header's bottom, top and right edges
--   U6 (item 6, "can't scroll down to the bottom of the shop on mobile"): the Shop, Pets and Upgrades scrollers are not nested in the modal's
--      own scroll, their canvas holds the last element (bottom + outline + lip) plus the edge, and scrolled to the end the last card (the Shop's
--      spin cards) shows whole in the window
--   U7 (item 7, "the little green indicators ... seem to start like halfway through"; phone only): the boss panel's level bar for levels 1..20
--      (and Champ Roo under a level cap): the cells left to right are Cell1..Cell20 and exactly the first `level` are green; a burst of quick
--      upgrade results lands in order too
-- Leaves nothing behind.
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SPS = StarterPlayer:WaitForChild("StarterPlayerScripts")
local Ui = SPS:WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Counters = require(Ui.Counters)
local BossPanel = require(Ui.BossPanel)
local BagPanel = require(Ui.BagPanel)
local Offline = require(Ui.Offline)
local Rebirth = require(Ui.Rebirth)
local Settings = require(Ui.Settings)
local Toasts = require(Ui.Toasts)
local Upgrades = require(Ui.Upgrades)
local Shop = require(Ui.Shop)
local Spin = require(Ui.Spin)
local StarterOffer = require(Ui.StarterOffer)
local Pets = require(Ui.Pets)
local ShopCtl = require(SPS.Controllers.Shop)
local SpinCtl = require(SPS.Controllers.Spin)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Ids = require(Shared.Ids)
local C, U, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Names

local VPS = {
	{ name = "phone 874x402", vp = Vector2.new(874, 402), mouse = false, phone = true },
	{ name = "small phone 640x300", vp = Vector2.new(640, 300), mouse = false, phone = true },
	{ name = "tablet 1024x768", vp = Vector2.new(1024, 768), mouse = false },
	{ name = "desktop 1280x720", vp = Vector2.new(1280, 720), mouse = true },
	{ name = "desktop 1920x1080", vp = Vector2.new(1920, 1080), mouse = true },
}

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then
		passed += 1
	else
		failed += 1
		print("ReleaseUi: FAIL " .. what .. (detail and (" -- " .. tostring(detail)) or ""))
	end
end
local function same(a: Color3, b: Color3): boolean
	return math.abs(a.R - b.R) < 0.02 and math.abs(a.G - b.G) < 0.02 and math.abs(a.B - b.B) < 0.02
end
local function frames(n)
	for _ = 1, n or 2 do
		task.wait()
	end
end
local function modalFrame(name)
	return Hud.layer() and Hud.layer():FindFirstChild("Modal_" .. name)
end
local function drawn(o: Instance, stop: Instance?): boolean
	local cur = o
	while cur and cur ~= stop do
		if cur:IsA("GuiObject") and not cur.Visible then
			return false
		end
		if cur:IsA("ScreenGui") and not cur.Enabled then
			return false
		end
		cur = cur.Parent
	end
	return true
end
local function rotatedUpTo(o: Instance, stop: Instance): boolean
	local cur = o
	while cur and cur ~= stop do
		if cur:IsA("GuiObject") and math.abs(cur.Rotation) > 0.01 then
			return true
		end
		cur = cur.Parent
	end
	return false
end

-- the scroller (or clipping frame) that clips o: the nearest ancestor ScrollingFrame / ClipsDescendants frame
local function clipOf(o: Instance): GuiObject?
	local cur = o.Parent
	while cur and cur:IsA("GuiObject") do
		if cur:IsA("ScrollingFrame") or cur.ClipsDescendants then
			return cur
		end
		cur = cur.Parent
	end
	return nil
end

-- U3: every outlined frame under `tree` whose clip ancestor is a scroller: its outline rect inside the window (x) and the canvas (y)
local function outlineAudit(tree: Instance)
	local out = { checked = 0, bad = {} }
	for _, st in ipairs(tree:GetDescendants()) do
		if st:IsA("UIStroke") and st.Enabled and st.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual and st.Parent and st.Parent:IsA("GuiObject")
			and not st.Parent:IsA("TextLabel") and not st.Parent:IsA("TextBox") then
			local d = st.Parent
			local sf = clipOf(d)
			if sf and sf:IsA("ScrollingFrame") and drawn(d, sf) and not rotatedUpTo(d, sf) and d.AbsoluteSize.X > 2 and d.AbsoluteSize.Y > 2 then
				-- a tile's own corner pieces and a hit area carry no visible outline worth judging; text strokes were skipped above
				local t = st.Thickness
				local x0, y0 = d.AbsolutePosition.X - t, d.AbsolutePosition.Y - t
				local x1, y1 = d.AbsolutePosition.X + d.AbsoluteSize.X + t, d.AbsolutePosition.Y + d.AbsoluteSize.Y + t
				local wx0 = sf.AbsolutePosition.X
				local wx1 = wx0 + sf.AbsoluteWindowSize.X
				local cy0 = sf.AbsolutePosition.Y - sf.CanvasPosition.Y
				local cy1 = cy0 + sf.AbsoluteCanvasSize.Y
				out.checked += 1
				if x0 < wx0 - 0.5 or x1 > wx1 + 0.5 or y0 < cy0 - 0.5 or y1 > cy1 + 0.5 then
					table.insert(out.bad, ("%s: outline x %.1f..%.1f (window %.1f..%.1f) y %.1f..%.1f (canvas %.1f..%.1f)"):format(d:GetFullName(), x0, x1, wx0, wx1, y0, y1, cy0, cy1))
				end
			end
		end
	end
	return out
end

-- U5: the X of a modal keeps the small gap to its header's edges (face + lip + their outlines)
local function closeGapRow(tag: string, name: string)
	local f = modalFrame(name)
	local head = f and f:FindFirstChild("Header", true)
	local x = head and head:FindFirstChild("Close")
	if not (head and x) then
		check(false, tag .. ": U5 " .. name .. " has a header and an X")
		return
	end
	if not x.Visible then
		return
	end
	local face, lip = x:FindFirstChild("Face"), x:FindFirstChild("Lip")
	local o = U.outlinePx
	local fs = face and face:FindFirstChildWhichIsA("UIStroke")
	local ls = lip and lip:FindFirstChildWhichIsA("UIStroke")
	local ofs = fs and fs.Thickness or o
	local ols = ls and ls.Thickness or o
	local g = if type(Hud.closeGap) == "function" then (select(1, Hud.closeGap())) else (U.closeGapPx or U.gap / 2)
	local need = g * Kit.scale()
	local hTop, hBot = head.AbsolutePosition.Y, head.AbsolutePosition.Y + head.AbsoluteSize.Y
	local hRight = head.AbsolutePosition.X + head.AbsoluteSize.X
	local bTop = face.AbsolutePosition.Y - ofs
	local bBot = lip.AbsolutePosition.Y + lip.AbsoluteSize.Y + ols
	local bRight = math.max(face.AbsolutePosition.X + face.AbsoluteSize.X + ofs, lip.AbsolutePosition.X + lip.AbsoluteSize.X + ols)
	local gB, gT, gR = hBot - bBot, bTop - hTop, hRight - bRight
	check(gB >= need - 0.5 and gT >= need - 0.5 and gR >= need - 0.5, tag .. ": U5 " .. name .. " X keeps the small gap to the header (bottom, top, right)",
		("bottom %.1f top %.1f right %.1f px, needs %.1f"):format(gB, gT, gR, need))
end

-- U4: the cash plate in a modal's header
local function headerCashRow(tag: string, name: string)
	local f = modalFrame(name)
	local head = f and f:FindFirstChild("Header", true)
	local plate = head and head:FindFirstChild("HeaderCash")
	check(plate ~= nil, tag .. ": U4 " .. name .. " shows the cash plate in its header")
	if not plate then
		return
	end
	local val = plate:FindFirstChild("Value")
	local icon = plate:FindFirstChild("Icon")
	local x = head:FindFirstChild("Close")
	local title = head:FindFirstChild("Title")
	local cash = 12345
	Counters.setCash(cash)
	frames(3)
	-- a cash change can rebuild the screen (a new header, a new plate): read the plate again
	local function again()
		f = modalFrame(name)
		head = f and f:FindFirstChild("Header", true)
		plate = head and head:FindFirstChild("HeaderCash") or plate
		val = plate and plate:FindFirstChild("Value")
		icon = plate and plate:FindFirstChild("Icon")
		x = head and head:FindFirstChild("Close")
		title = head and head:FindFirstChild("Title")
	end
	again()
	local want = N.ui.cashPrefix .. Counters.short(cash)
	check(val ~= nil and val.Text == want, tag .. ": U4 " .. name .. " header cash reads " .. want .. " and follows setCash", val and val.Text)
	Counters.setCash(1240)
	frames(3)
	again()
	check(val ~= nil and val.Text == N.ui.cashPrefix .. Counters.short(1240), tag .. ": U4 " .. name .. " header cash follows a spend", val and val.Text)
	local l0 = math.min(plate.AbsolutePosition.X, icon and icon.AbsolutePosition.X or math.huge)
	local r0 = plate.AbsolutePosition.X + plate.AbsoluteSize.X
	local t0 = math.min(plate.AbsolutePosition.Y, icon and icon.AbsolutePosition.Y or math.huge)
	local b0 = math.max(plate.AbsolutePosition.Y + plate.AbsoluteSize.Y, icon and (icon.AbsolutePosition.Y + icon.AbsoluteSize.Y) or -math.huge)
	local hT, hB = head.AbsolutePosition.Y, head.AbsolutePosition.Y + head.AbsoluteSize.Y
	check(t0 >= hT - 0.5 and b0 <= hB + 0.5, tag .. ": U4 " .. name .. " cash plate and icon inside the header", ("%.1f..%.1f of %.1f..%.1f"):format(t0, b0, hT, hB))
	check(x ~= nil and r0 <= x.AbsolutePosition.X - 1, tag .. ": U4 " .. name .. " cash plate sits left of the X", x and ("plate right %.1f, X left %.1f"):format(r0, x.AbsolutePosition.X))
	if title and title.Text ~= "" then
		local tr = title.AbsolutePosition.X + title.AbsoluteSize.X
		check(tr <= l0 + 0.5, tag .. ": U4 " .. name .. " the title box stops before the cash plate", ("title right %.1f, plate left %.1f"):format(tr, l0))
	end
	check(val ~= nil and val.TextFits, tag .. ": U4 " .. name .. " the amount fits its plate")
end

-- U6: a scroller is not nested and reaches its last element
local function reachRow(tag: string, name: string, sf: ScrollingFrame?, lastPattern: string?)
	check(sf ~= nil, tag .. ": U6 " .. name .. " has its scroller")
	if not sf then
		return
	end
	local nested = sf.Parent and sf.Parent:FindFirstAncestorWhichIsA("ScrollingFrame")
	check(nested == nil, tag .. ": U6 " .. name .. " scroller is not inside the modal's own scroll (one drag reaches the end)", nested and nested:GetFullName())
	check(sf.ScrollingEnabled and sf.ScrollingDirection ~= Enum.ScrollingDirection.X, tag .. ": U6 " .. name .. " scrolls vertically")
	-- the lowest outline + lip in the canvas
	local cy0 = sf.AbsolutePosition.Y - sf.CanvasPosition.Y
	local lowest, lowestName = 0, nil
	for _, d in ipairs(sf:GetDescendants()) do
		if d:IsA("GuiObject") and drawn(d, sf) and d.AbsoluteSize.Y > 0 and clipOf(d) == sf then
			local st = d:FindFirstChildWhichIsA("UIStroke")
			local t = (st and not d:IsA("TextLabel")) and st.Thickness or 0
			local b = d.AbsolutePosition.Y + d.AbsoluteSize.Y + t - cy0
			if b > lowest then
				lowest, lowestName = b, d:GetFullName()
			end
		end
	end
	local canvas = sf.AbsoluteCanvasSize.Y
	check(canvas >= lowest - 0.5, tag .. ": U6 " .. name .. " canvas holds the last element (" .. ("%.0f >= %.0f"):format(canvas, lowest) .. ")", lowestName)
	sf.CanvasPosition = Vector2.new(0, math.max(0, canvas - sf.AbsoluteWindowSize.Y))
	frames(2)
	if lastPattern then
		local wy0 = sf.AbsolutePosition.Y
		local wy1 = wy0 + sf.AbsoluteWindowSize.Y
		local seen, whole = 0, 0
		-- the LAST row only (the elements whose bottom is the lowest of the pattern): the earlier rows are scrolled out of view on purpose
		local maxB = -math.huge
		for _, d in ipairs(sf:GetDescendants()) do
			if d:IsA("GuiObject") and string.find(d.Name, lastPattern) and drawn(d, sf) then
				maxB = math.max(maxB, d.AbsolutePosition.Y + d.AbsoluteSize.Y)
			end
		end
		for _, d in ipairs(sf:GetDescendants()) do
			if d:IsA("GuiObject") and string.find(d.Name, lastPattern) and drawn(d, sf) and d.AbsolutePosition.Y + d.AbsoluteSize.Y >= maxB - 1 then
				seen += 1
				local st = d:FindFirstChildWhichIsA("UIStroke")
				local t = st and st.Thickness or 0
				if d.AbsolutePosition.Y - t >= wy0 - 0.5 and d.AbsolutePosition.Y + d.AbsoluteSize.Y + t <= wy1 + 0.5 then
					whole += 1
				end
			end
		end
		check(seen > 0 and whole == seen, tag .. ": U6 " .. name .. " scrolled to the end, every " .. lastPattern .. " shows whole", ("%d of %d whole"):format(whole, seen))
	end
	sf.CanvasPosition = Vector2.zero
end

local BASE = {
	plotId = 1, ownerUserId = 4242, spotsCap = 10, crateCount = 1,
	spots = { [1] = { uid = "4242-1", creatureId = "z1_t1", level = 3, income = 1.5, stamp = 0, padCash = 0, capSeconds = 7200, bought = false } },
}
local QUOTES = { packs = {
	product_cash_small = { amount = 4500, quoteKey = "q1", expiresAt = workspace:GetServerTimeNow() + 300 },
	product_cash_medium = { amount = 18000, quoteKey = "q2", expiresAt = workspace:GetServerTimeNow() + 300 },
	product_cash_large = { amount = 72000, quoteKey = "q3", expiresAt = workspace:GetServerTimeNow() + 300 },
	product_cash_huge = { amount = 216000, quoteKey = "q4", expiresAt = workspace:GetServerTimeNow() + 300 },
} }

local wired = false
local function setup(v)
	ShopCtl._reset(); SpinCtl._reset()
	ShopCtl._noSend(true); SpinCtl._noSend(true)
	StarterOffer.reset()
	Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
	local root = Hud.root()
	Toasts.build(root)
	BossPanel.build(); BagPanel.build(); Offline.build(); Rebirth.build(); Settings.build()
	BossPanel._testUserId, Rebirth._testUserId = 4242, 4242
	Upgrades.build(); Upgrades._noGamepad = true
	Upgrades._sender = function() end
	Hud.onOpen("upgrades", Upgrades.open)
	Shop.build()
	Spin.build()
	StarterOffer.build()
	Pets.reset()
	Pets._setBuyFn(function() return true, nil end)
	Pets._setSendFn(function() end)
	Pets.build()
	if not wired and not ShopCtl._releaseUiWired then
		wired = true
		ShopCtl._releaseUiWired = true
		ShopCtl.onChange(Shop.refresh)
		SpinCtl.onChange(Spin.refresh)
	end
	frames(1)
	return root
end

local BARE_NAMES = { Earns = true, Earned = true, DescWell = true, Strip = true, Note = true, BoughtCash = true, WellHint = true, WellReset = true, NotReady = true, BagHero = true }
local function u1(tag: string, tree: Instance, screen: string)
	local patches, notBare, plain = 0, {}, {}
	for _, d in ipairs(tree:GetDescendants()) do
		if d.Name == "TextClear" and d:IsA("GuiObject") then
			patches += 1
		end
		local rowLike = (screen == "Settings" or screen == "Upgrades") and string.match(d.Name, "^Row_") ~= nil and d:IsA("Frame")
		if d:IsA("Frame") and (BARE_NAMES[d.Name] or rowLike) then
			if d:GetAttribute("TextBare") ~= true or d.BackgroundTransparency < 1 then
				table.insert(notBare, d:GetFullName())
			end
			for _, l in ipairs(d:GetDescendants()) do
				if l:IsA("TextLabel") and l.Text ~= "" and Kit.onBare and Kit.onBare(l) then
					local ol = l:FindFirstChild("Outline")
					if not (ol and ol:IsA("UIStroke") and ol.Enabled and same(ol.Color, C.ink)) or Kit.contrast(l.TextColor3, C.ink) < 4.5 then
						table.insert(plain, l:GetFullName())
					end
				end
			end
		end
	end
	check(patches == 0, tag .. ": U1 " .. screen .. " no TextClear patch behind any word", patches)
	check(#notBare == 0, tag .. ": U1 " .. screen .. " the boxes that held text are bare (no fill)", notBare[1])
	check(#plain == 0, tag .. ": U1 " .. screen .. " the words in them carry the ink outline, 4.5:1 or better", plain[1])
end

local ok, err = pcall(function()
	for vi, v in ipairs(VPS) do
		local tag = v.name
		local root = setup(v)
		Counters.setPower(10.4e6); Counters.setCash(1240)
		frames(3)
		u1(tag, root, "HUD")

		-- the boss panel: U1, U4, U5
		BossPanel.onProfile({ cash = 1240 })
		BossPanel.open({ uid = "4242-1", creatureId = "z1_t1", level = 3, income = 1.5, spot = 1 })
		frames(3)
		local bf = modalFrame("Boss")
		check(bf ~= nil, tag .. ": the boss panel opens")
		if bf then
			u1(tag, bf, "Boss")
			closeGapRow(tag, "Boss")
			headerCashRow(tag, "Boss")
		end

		-- U2 (phone only): every creature's picture is its real model
		if vi == 1 then
			local holder = Instance.new("Frame")
			holder.Name = "ReleaseUiPortraits"
			holder.BackgroundTransparency = 1
			holder.Size = UDim2.fromOffset(120, 120)
			holder.Parent = root
			local bad = {}
			for _, id in ipairs(Ids.ALL_CREATURES) do
				local pic = Kit.Portrait(holder, Ids.portraitKey(id), { name = "Pic_" .. id, size = 100, fill = C.white })
				local model = pic and pic:FindFirstChildWhichIsA("Model")
				local parts = 0
				if model then
					for _, d in ipairs(model:GetDescendants()) do
						if d:IsA("BasePart") then
							parts += 1
						end
					end
				end
				local good = pic ~= nil and pic:IsA("ViewportFrame") and pic:GetAttribute("ModelView") == true and pic:GetAttribute("Silhouette") ~= true
					and pic.CurrentCamera ~= nil and model ~= nil and parts > 0
				if not good then
					table.insert(bad, id .. " (" .. (pic and pic.ClassName or "nil") .. (pic and pic:GetAttribute("Silhouette") and ", silhouette" or "") .. ")")
				end
			end
			check(#bad == 0, ("%s: U2 every creature (%d) resolves to a ViewportFrame of its real model, never the silhouette"):format(tag, #Ids.ALL_CREATURES), bad[1] and (table.concat(bad, ", ")))
			holder:Destroy()
			-- the boss panel shows it (the Bumble Brute the manager captured, the Bag Brute, Champ Roo, and every batch)
			local panelBad = {}
			for _, id in ipairs(Ids.ALL_CREATURES) do
				BossPanel.open({ uid = "4242-1", creatureId = id, level = 1, income = 1, spot = 1, levelCap = if Ids.isSpecial and Ids.isSpecial(id) then 10 else nil })
				frames(2)
				local f = modalFrame("Boss")
				local p = f and f:FindFirstChild("Portrait", true)
				if not (p and p:IsA("ViewportFrame") and p:GetAttribute("CreatureId") == id) then
					table.insert(panelBad, id .. " (" .. (p and p.ClassName or "no Portrait") .. ")")
				end
			end
			check(#panelBad == 0, tag .. ": U2 the boss panel shows the real model for every creature", panelBad[1] and table.concat(panelBad, ", "))

			-- U7: the level bar, every level, in order
			local maxL = 20
			local function barRow(id: string, level: number, cap: number?)
				BossPanel.open({ uid = "4242-1", creatureId = id, level = level, income = 1, spot = 1, levelCap = cap })
				frames(2)
				local f = modalFrame("Boss")
				local bar = f and f:FindFirstChild("LevelBar", true)
				if not bar then
					return false, "no LevelBar"
				end
				local cells = {}
				for _, c in ipairs(bar:GetChildren()) do
					if c:IsA("Frame") and string.match(c.Name, "^Cell%d+$") then
						table.insert(cells, c)
					end
				end
				table.sort(cells, function(a, b)
					return a.AbsolutePosition.X < b.AbsolutePosition.X
				end)
				if #cells ~= maxL then
					return false, #cells .. " cells"
				end
				for k, c in ipairs(cells) do
					if c.Name ~= "Cell" .. k then
						return false, ("slot %d from the left is %s"):format(k, c.Name)
					end
					local green = same(c.BackgroundColor3, C.cashGreen)
					if green ~= (k <= level) then
						return false, ("level %d: slot %d is %s"):format(level, k, green and "green" or "grey")
					end
				end
				return true
			end
			local levelBad = {}
			for level = 1, maxL do
				local good, why = barRow("z1_t1", level)
				if not good then
					table.insert(levelBad, why)
				end
			end
			check(#levelBad == 0, tag .. ": U7 levels 1..20: the first `level` cells, left to right, are green; the rest grey", levelBad[1])
			local capBad = {}
			for level = 1, 10 do
				local good, why = barRow(Ids.SPECIAL, level, 10)
				if not good then
					table.insert(capBad, why)
				end
			end
			check(#capBad == 0, tag .. ": U7 Champ Roo under its level cap (10): the bar lights in order", capBad[1])
			-- quick upgrades: five results without waiting, then the bar
			BossPanel.open({ uid = "4242-1", creatureId = "z2_t3", level = 2, income = 2, spot = 1 })
			frames(1)
			for l = 3, 7 do
				BossPanel.onResult({ uid = "4242-1", ok = true, level = l })
			end
			task.wait(0.8)
			local f = modalFrame("Boss")
			local bar = f and f:FindFirstChild("LevelBar", true)
			local order = {}
			if bar then
				for _, c in ipairs(bar:GetChildren()) do
					if c:IsA("Frame") then
						table.insert(order, c)
					end
				end
				table.sort(order, function(a, b)
					return a.AbsolutePosition.X < b.AbsolutePosition.X
				end)
			end
			local quickOk = #order == maxL
			for k, c in ipairs(order) do
				quickOk = quickOk and (same(c.BackgroundColor3, C.cashGreen) == (k <= 7))
			end
			check(quickOk, tag .. ": U7 five quick upgrades (3..7) leave cells 1..7 green, in order")
		end
		BossPanel.close()
		frames(2)

		-- upgrades: U1, U3, U4, U5, U6
		Upgrades.onProfile({ cash = 50000 })
		Upgrades.onBagState({ strengthLevel = 2, speedLevel = 1, nextStrengthCost = 400, nextSpeedCost = 100 })
		Upgrades.onState({ levels = {}, next = {}, hidden = {}, affordable = true })
		Hud.open("upgrades")
		frames(3)
		local uf = modalFrame("Upgrades")
		check(uf ~= nil, tag .. ": Upgrades opens")
		if uf then
			u1(tag, uf, "Upgrades")
			closeGapRow(tag, "Upgrades")
			headerCashRow(tag, "Upgrades")
			local a = outlineAudit(uf)
			check(#a.bad == 0, tag .. ": U3 Upgrades every outline inside its scroller (" .. a.checked .. ")", a.bad[1] and (a.bad[1] .. " (+" .. (#a.bad - 1) .. ")"))
			reachRow(tag, "Upgrades", uf:FindFirstChild("List", true), "^WellReset$")
		end
		Upgrades.close()
		frames(2)

		-- shop: U1, U3, U5, U6 (the spin cards whole at the end)
		Shop.setPlot(nil)
		ShopCtl._onQuotes(QUOTES)
		ShopCtl._onState({ passes = { pass_auto_punch = true }, policy = { randomItemsRestricted = false }, starterPackGiven = false, promptOpen = false })
		SpinCtl._onState({ passes = { pass_auto_punch = true }, policy = { randomItemsRestricted = false }, starterPackGiven = false, promptOpen = false })
		ShopCtl._onProfile({ boughtCash = 5000, spinTickets = 2, zonesBeaten = { 1, 2 } })
		SpinCtl._onProfile({ boughtCash = 5000, spinTickets = 2, zonesBeaten = { 1, 2 } })
		Shop.onProfile({ boughtCash = 5000 })
		ShopCtl.open()
		frames(3)
		local sf = modalFrame("Shop")
		check(sf ~= nil, tag .. ": Shop opens")
		if sf then
			u1(tag, sf, "Shop")
			closeGapRow(tag, "Shop")
			local p = sf:FindFirstChild("Panel")
			check(p ~= nil and p:GetAttribute("Scrolls") ~= true, tag .. ": U6 Shop: the panel itself does not scroll (the card list is the one scroller)")
			local scroll = sf:FindFirstChild("Scroll", true)
			local a = outlineAudit(sf)
			check(#a.bad == 0, tag .. ": U3 Shop every card outline inside its scroller (" .. a.checked .. ")", a.bad[1] and (a.bad[1] .. " (+" .. (#a.bad - 1) .. ")"))
			reachRow(tag, "Shop", scroll, "^Card_spin_card$")
		end
		ShopCtl.close()
		frames(2)

		-- spin: U3, U5 (its body scrolls in the modal when it is taller than the screen)
		SpinCtl.selectZone(1)
		SpinCtl.open()
		frames(3)
		local spf = modalFrame("Spin")
		if spf then
			u1(tag, spf, "Spin")
			closeGapRow(tag, "Spin")
			local a = outlineAudit(spf)
			check(#a.bad == 0, tag .. ": U3 Spin every outline inside its scroller (" .. a.checked .. ")", a.bad[1] and (a.bad[1] .. " (+" .. (#a.bad - 1) .. ")"))
		end
		SpinCtl.close()
		frames(2)

		-- pets: U1, U3, U5, U6
		Pets.onState({ owned = { "pet_power", "pet_guard" }, shown = { "pet_power" } })
		Pets.open()
		frames(3)
		local pf = modalFrame("Pets")
		check(pf ~= nil, tag .. ": Pets opens")
		if pf then
			u1(tag, pf, "Pets")
			closeGapRow(tag, "Pets")
			local a = outlineAudit(pf)
			check(#a.bad == 0, tag .. ": U3 Pets every card outline inside its scroller (" .. a.checked .. ")", a.bad[1] and (a.bad[1] .. " (+" .. (#a.bad - 1) .. ")"))
			reachRow(tag, "Pets", pf:FindFirstChild("Scroll", true), "^Card_pet_")
		end
		Pets.close()
		frames(2)

		-- the rest of the modals: U1, U5
		BagPanel.onState({ tier = 1, strengthLevel = 2, speedLevel = 1, autoOwned = false, perfectOwned = false })
		BagPanel.open()
		frames(3)
		if modalFrame("Bag") then
			u1(tag, modalFrame("Bag"), "Bag")
			closeGapRow(tag, "Bag")
		end
		BagPanel.close()
		Rebirth.onProfile({ power = 10.4e6, rebirths = 0, spinTickets = 12, boughtCash = 125000, cash = 1240 })
		Rebirth.onBaseState(BASE); Rebirth.onCrate({ items = {} })
		Rebirth.open()
		frames(3)
		if modalFrame("Rebirth") then
			u1(tag, modalFrame("Rebirth"), "Rebirth")
			closeGapRow(tag, "Rebirth")
		end
		Rebirth.close()
		Settings.onProfile({ settings = { music = 0.8, effects = 1 } })
		Settings.open()
		frames(3)
		if modalFrame("Settings") then
			u1(tag, modalFrame("Settings"), "Settings")
			closeGapRow(tag, "Settings")
		end
		Settings.close()
		StarterOffer.show(true)
		frames(3)
		if modalFrame("StarterOffer") then
			u1(tag, modalFrame("StarterOffer"), "StarterOffer")
			closeGapRow(tag, "StarterOffer")
		end
		StarterOffer.close()
		-- the scripter's DROP confirm (REL-CARRY, bare text through Hud.textBox): U1, U5 and the text rules (no cut, straight on the studs)
		local okD, DropConfirm = pcall(require, Ui:FindFirstChild("DropConfirm"))
		if okD and type(DropConfirm) == "table" and DropConfirm.open then
			DropConfirm.open({ creatureId = "z1_t4", level = 3, bought = "pack" })
			frames(3)
			local df = modalFrame("DropConfirm")
			check(df ~= nil, tag .. ": DropConfirm opens")
			if df then
				u1(tag, df, "DropConfirm")
				closeGapRow(tag, "DropConfirm")
				local ta = Kit.textAudit(df)
				check(#ta.cut == 0, tag .. ": DropConfirm no string cut (" .. ta.checked .. ")", ta.cut[1] and ta.cut[1].name)
				local sa = Kit.studAudit(df, true)
				check(#(sa.underText or {}) == 0, tag .. ": DropConfirm every glyph straight on the studs and readable", (sa.underText or {})[1])
				local tb = df:FindFirstChild("DropText", true)
				check(tb ~= nil and tb:GetAttribute("TextBare") == true, tag .. ": DropConfirm text is a bare box")
			end
			DropConfirm.close()
		end
		Hud.destroy()
	end
end)
if not ok then
	failed += 1
	print("ReleaseUi: ERROR " .. tostring(err))
end
pcall(function() Upgrades._sender = nil end)
pcall(function() Hud.destroy() end)
pcall(function() ShopCtl._noSend(false); SpinCtl._noSend(false) end)
for _, g in ipairs(StarterGui:GetChildren()) do
	if g.Name == "HussHud" then
		g:Destroy()
	end
end
print(("ReleaseUi: %d passed, %d failed"):format(passed, failed))
print(failed == 0 and "ReleaseUi: PASS" or "ReleaseUi: FAIL")
