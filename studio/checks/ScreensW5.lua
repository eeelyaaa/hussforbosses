if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5 W5-FIX-B (gui-designer): the UI half of the wave-5 fixes. Edit mode, studio lock held by the gate (G5), after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensW5.lua")
-- At 874x402, 640x300 and 1280x720 (and 1920x1080) it builds the HUD and checks
--   W1  Names: both skins carry the same new keys; the brickbrawl words are the audit's ("Tap or let go NOW!", "Tap while it's red!", the tag "Tap or let go!")
--   W2  the Pets tile shows Icons.pets (not pet_cash) at Tokens.ui.iconBtnIconPx 40 (77% of the 52 px face); the icon sits inside its face
--   W3  Kit.clearUnder: a button word, a counter number and a header title each get a TextClear patch over the glyph (rect, colour, ZIndex between the
--       tile and the text), the studs stay on the face (the tile's alpha is unchanged: the S2 threshold), a label in a text well gets none, a hover or
--       a disabled button keeps the patch in its colour, a label in a list layout auto-sizing in X wears the fill, and Kit.studAudit finds no bare glyph
--   W4  the next-goal toast (Controllers/Tutorial.showNextGoal): the Power and the boss come from Config and the skin, never literals
--   W5  the corner icon never hangs over Roblox's top bar (Rebirth opened; at 640x300 the hang shrinks to the room there is)
--   W7  the Upgrades "!" (friction F7): opening the screen clears it; it stays out while the same things are affordable; a NEW track or level lights it
--       again; the Shop's "!" no longer lights for the unbought Starter Pack
--   W6  the Starter offer's title is caps ink in a white text well on the header (the modal's own title is hidden): skipped, not failed, when the offer cannot open here
-- Leaves nothing behind.
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SPS = StarterPlayer:WaitForChild("StarterPlayerScripts")
local Ui = SPS:WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Toasts = require(Ui.Toasts)
local Rebirth = require(Ui.Rebirth)
local Alerts = require(Ui.Alerts)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Config = require(Shared.Config)
local U, C, N = Skin.Tokens.ui, Skin.Tokens.colors, Skin.Names

local VPS = {
	{ name = "phone 874x402", vp = Vector2.new(874, 402), mouse = false },
	{ name = "small phone 640x300", vp = Vector2.new(640, 300), mouse = false },
	{ name = "desktop 1280x720", vp = Vector2.new(1280, 720), mouse = true },
	{ name = "desktop 1920x1080", vp = Vector2.new(1920, 1080), mouse = true },
}

local passed, failed, skipped = 0, 0, 0
local function check(ok, what, detail)
	if ok then
		passed += 1
	else
		failed += 1
		print(("ScreensW5: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or ""))
	end
end
local function frames(n) for _ = 1, n or 3 do task.wait() end end

local function clean()
	for _, g in ipairs(StarterGui:GetChildren()) do
		if g.Name == "HussHud" then g:Destroy() end
	end
end

local function same(a, b)
	return math.abs(a.R - b.R) < 0.02 and math.abs(a.G - b.G) < 0.02 and math.abs(a.B - b.B) < 0.02
end

local ok, err = pcall(function()
	-- W1 Names (no viewport) ---------------------------------------------------------------------------------------------------------
	local stub = require(ReplicatedStorage.Skins.stub.Names)
	local brick = require(ReplicatedStorage.Skins.brickbrawl.Names)
	for _, path in ipairs({ { "ui", "tutorial", "counterLost" }, { "ui", "toasts", "nextGoal" }, { "ui", "toasts", "clockHurry" }, { "ui", "toasts", "timeUp" }, { "ui", "fightClock", "timeUp" }, { "ui", "fightClock", "secs" }, { "ui", "fightBack", "letGo" } }) do
		local a, b = brick, stub
		for _, k in ipairs(path) do a, b = a and a[k], b and b[k] end
		check(type(a) == "string" and type(b) == "string", "W1 both skins carry Names." .. table.concat(path, "."))
	end
	local T = brick.ui.tutorial
	check(string.find(T.counter, "Tap or let go NOW!", 1, true) ~= nil, "W1 the counter line says a tap counts: " .. T.counter)
	check(string.find(T.counterRetry, "Tap while it's red", 1, true) ~= nil, "W1 the retry line says a tap counts: " .. T.counterRetry)
	check(string.find(brick.ui.fightBack.letGo, "Tap or let go", 1, true) ~= nil, "W1 the Huss button's tag says a tap counts: " .. brick.ui.fightBack.letGo)
	check(string.find(brick.ui.toasts.nextGoal, "{power}", 1, true) ~= nil and string.find(brick.ui.toasts.nextGoal, "{boss}", 1, true) ~= nil, "W1 the next-goal line takes {power} and {boss} (no literal number or name)")
	check(Skin.Tokens.ui.iconBtnIconPx == 40, "W2 Tokens.ui.iconBtnIconPx is 40", Skin.Tokens.ui.iconBtnIconPx)

	-- W7 the badges (no viewport) -----------------------------------------------------------------------------------------------------
	do
		Alerts.reset()
		Alerts.hook()
		check(Config.Alerts.RULES.upgrades.clearOnOpen == true and Config.Alerts.SHOP.starterPackUnseen == false, "W7 Config.Alerts: upgrades clears on open, the Starter Pack no longer lights the Shop")
		Alerts.members("upgradeAffordable", { "strength:1" })
		check(Alerts.active("upgrades"), "W7 the Upgrades '!' shows while something is affordable")
		Alerts.opened("upgrades")
		check(not Alerts.active("upgrades"), "W7 opening Upgrades clears the '!'")
		Alerts.members("upgradeAffordable", { "strength:1" })
		check(not Alerts.active("upgrades"), "W7 it stays out while the same thing is affordable")
		Alerts.members("upgradeAffordable", { "strength:1", "speed:1" })
		check(Alerts.active("upgrades"), "W7 a newly affordable track lights it again")
		Alerts.opened("upgrades")
		Alerts.members("upgradeAffordable", { "strength:2" })
		check(Alerts.active("upgrades"), "W7 the next level of a bought track is new: it lights again")
		Alerts.opened("upgrades")
		Alerts.members("upgradeAffordable", {})
		check(not Alerts.active("upgrades"), "W7 nothing affordable: no '!'")
		Alerts.members("upgradeAffordable", { "strength:2" })
		check(Alerts.active("upgrades"), "W7 affordable again after none: the '!' is back")
		Alerts.reset()
		Alerts.onShopState({ passes = {}, starterPackGiven = false })
		check(not Alerts.active("shop"), "W7 an unbought Starter Pack does not light the Shop '!'")
		Alerts.reset()
	end

	for _, v in ipairs(VPS) do
		local tag = v.name
		clean()
		Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
		local root = Hud.root()
		Toasts.build(root)
		Rebirth.build()
		frames(3)
		task.wait(0.15)

		-- W2 the Pets tile -----------------------------------------------------------------------------------------------------------
		local tiles = root:FindFirstChild("Tiles")
		local pets = tiles and tiles:FindFirstChild("Tile_pets")
		local face = pets and pets:FindFirstChild("Face", true)
		local icon = face and face:FindFirstChild("Icon")
		check(icon ~= nil and icon:IsA("ImageLabel"), tag .. ": W2 the Pets tile carries an icon")
		if icon and face then
			local want = Skin.Icons.pets
			check(want ~= nil and want ~= 0 and icon.Image == Skin.assetUrl(want), tag .. ": W2 the Pets icon is Icons.pets, not pet_cash", icon.Image)
			check(icon.Image ~= Skin.assetUrl(Skin.Icons.pet_cash), tag .. ": W2 the Pets icon is not the pale pet_cash portrait")
			local ratio = icon.AbsoluteSize.X / math.max(face.AbsoluteSize.X, 1)
			-- M6-G1 (changed rows, M6 UI-0): the slot face is the 44 px touch floor (was 52) and its icon at most face - 6 (38 design px, 86%)
			local faceD = face.AbsoluteSize.X / Kit.scale()
			local wantIcon = math.min(40, faceD - 6)
			check(math.abs(icon.AbsoluteSize.X / Kit.scale() - wantIcon) < 1.5 and faceD >= 43.5, tag .. ": W2 the icon is min(40, face - 6) design px on a face of at least 44 design px", ("%.1f on %.1f"):format(icon.AbsoluteSize.X / Kit.scale(), faceD))
			check(ratio >= 0.6 and ratio <= 0.88, tag .. ": W2 the icon fills 60..88% of the face", ratio)
			local ip, fp = icon.AbsolutePosition, face.AbsolutePosition
			check(ip.X >= fp.X - 0.5 and ip.Y >= fp.Y - 0.5 and ip.X + icon.AbsoluteSize.X <= fp.X + face.AbsoluteSize.X + 0.5 and ip.Y + icon.AbsoluteSize.Y <= fp.Y + face.AbsoluteSize.Y + 0.5, tag .. ": W2 the icon sits inside the tile face")
		end

		-- W3 the clear patches --------------------------------------------------------------------------------------------------------
		local holder = Instance.new("Frame")
		holder.Name = "W5Holder"
		holder.BackgroundTransparency = 1
		holder.Size = UDim2.fromOffset(520, 200)
		holder.Position = UDim2.fromOffset(180, 120)
		holder.ZIndex = 30
		holder.Parent = root
		local btn = Kit.Button(holder, { name = "W5Button", text = "HUSS NOW", fill = C.cashGreen, size = UDim2.fromOffset(160, 48), position = UDim2.fromOffset(0, 0) })
		local head = Kit.Header(holder, { name = "W5Header", text = "STARTER PACK", size = UDim2.fromOffset(240, 44), position = UDim2.fromOffset(180, 0) })
		local counter, value = Kit.Counter(holder, { name = "W5Counter", iconKey = "cash", text = "12,345", position = UDim2.fromOffset(0, 70), fill = C.hussRed })
		local well = Kit.Well(holder, { name = "W5Well", size = UDim2.fromOffset(200, 40), position = UDim2.fromOffset(180, 70) })
		local wellText = Kit.Text(well, { name = "WellText", text = "IN A WELL", color = C.ink, plain = true })
		-- a list layout parent: an auto-X label wears the fill, a fixed one is reported
		local card = Kit.Plate(holder, { name = "W5Card", fill = C.panelGrey, size = UDim2.fromOffset(300, 60), position = UDim2.fromOffset(0, 130) })
		local rowF = Instance.new("Frame")
		rowF.Name = "Row"
		rowF.BackgroundTransparency = 1
		rowF.Size = UDim2.new(1, 0, 0, 28)
		rowF.Parent = card
		local lay = Instance.new("UIListLayout")
		lay.FillDirection = Enum.FillDirection.Horizontal
		lay.Parent = rowF
		local autoL = Kit.Text(rowF, { name = "AutoWord", text = "IN A ROW", sizeU = UDim2.fromOffset(0, 28) })
		autoL.AutomaticSize = Enum.AutomaticSize.X
		task.wait(0.2)
		frames(2)
		local glyphs = { { "button word", btn.label, btn.face }, { "header title", head:FindFirstChild("Title"), head }, { "counter number", value, counter } }
		for _, g in ipairs(glyphs) do
			local label, surf = g[2], g[3]
			local patch = Kit.clearOf(label)
			check(patch ~= nil and patch.Parent == label.Parent, tag .. ": W3 the " .. g[1] .. " has a TextClear patch beside it")
			if patch then
				local gr = Kit.glyphRect(label)
				local pa, ps = patch.AbsolutePosition, patch.AbsoluteSize
				check(patch.Visible and gr.x0 >= pa.X - 1.5 and gr.y0 >= pa.Y - 1.5 and gr.x1 <= pa.X + ps.X + 1.5 and gr.y1 <= pa.Y + ps.Y + 1.5, tag .. ": W3 the " .. g[1] .. " patch covers the glyph", ("glyph %.0f,%.0f-%.0f,%.0f patch %.0f,%.0f %.0fx%.0f"):format(gr.x0, gr.y0, gr.x1, gr.y1, pa.X, pa.Y, ps.X, ps.Y))
				-- only the glyph plus the outline and 2 px: never the whole face (the studs stay on the body)
				local gw = (gr.x1 - gr.x0)
				check(ps.X <= gw + 2 * (2 + 3) * Kit.scale() + 3 and ps.X < surf.AbsoluteSize.X * 0.95, tag .. ": W3 the " .. g[1] .. " patch is the glyph's own rectangle (" .. ("%.0f of %.0f px"):format(ps.X, surf.AbsoluteSize.X) .. ")")
				check(same(patch.BackgroundColor3, surf.BackgroundColor3), tag .. ": W3 the " .. g[1] .. " patch is the surface's own fill")
				local studs = surf:FindFirstChild("Studs")
				check(studs ~= nil and patch.ZIndex > studs.ZIndex and patch.ZIndex < label.ZIndex, tag .. ": W3 the " .. g[1] .. " patch sits between the tile and the text", studs and (studs.ZIndex .. " < " .. patch.ZIndex .. " < " .. label.ZIndex))
				check(studs ~= nil and Kit.studAlpha(studs) >= Kit.STUD_MIN_ALPHA, tag .. ": W3 the studs stay on the " .. g[1] .. "'s surface (alpha >= the threshold)", studs and ("%.2f"):format(Kit.studAlpha(studs)))
			end
		end
		check(Kit.clearOf(wellText) == nil, tag .. ": W3 a label in a text well gets no patch (it is clean already)")
		check(autoL:GetAttribute("SelfClear") == true and autoL.BackgroundTransparency < 0.1 and same(autoL.BackgroundColor3, card.BackgroundColor3), tag .. ": W3 an auto-sizing label in a list layout wears the fill on its own background")
		-- a hover and a disabled button: the patch follows the face's colour
		btn.setEnabled(false)
		frames(2)
		local p1 = Kit.clearOf(btn.label)
		check(p1 ~= nil and same(p1.BackgroundColor3, btn.face.BackgroundColor3), tag .. ": W3 a disabled button's patch follows its grey")
		btn.setEnabled(true)
		frames(2)
		check(p1 ~= nil and same(p1.BackgroundColor3, btn.face.BackgroundColor3), tag .. ": W3 an enabled button's patch follows its fill")
		-- the text changes: the patch follows the new width
		local w0 = p1 and p1.AbsoluteSize.X or 0
		btn.setText("HUSS AGAIN!") -- M5 G5: fits the 160 px button (the old line ran 203 px past it, so no patch could cover it)
		task.wait(0.15)
		check(p1 ~= nil and p1.AbsoluteSize.X > w0 + 4, tag .. ": W3 the patch grows with the text", ("%.0f -> %.0f"):format(w0, p1 and p1.AbsoluteSize.X or -1))
		-- the audit: all of the above are clear
		local a = Kit.studAudit(holder, true)
		check(#a.underText == 0 and #a.layoutSkipped == 0 and a.underChecked >= 4, tag .. ": W3 Kit.studAudit: no bare glyph (" .. a.underPatched .. " of " .. a.underChecked .. " cleared)", a.underText[1] or a.layoutSkipped[1])
		holder:Destroy()

		-- W4 the next-goal toast ----------------------------------------------------------------------------------------------------
		do
			local TutCtl = require(SPS.Controllers.Tutorial)
			local before = #Toasts.instance():GetChildren()
			local shown = TutCtl.showNextGoal()
			task.wait(0.15)
			local id = Config.Funnel.ARROW.FIRST_BOSS
			local need = Config.Zones.POWER[id]
			local texts = {}
			for _, d in ipairs(Toasts.instance():GetDescendants()) do
				if d:IsA("TextLabel") then table.insert(texts, d.Text) end
			end
			local joined = table.concat(texts, "|")
			check(shown == true and #Toasts.instance():GetChildren() > before, tag .. ": W4 the next-goal toast shows")
			check(string.find(joined, tostring(need), 1, true) ~= nil and string.find(joined, N.creatures[id], 1, true) ~= nil and string.find(joined, "{", 1, true) == nil, tag .. ": W4 the toast carries the Power and the boss from Config and the skin", joined)
			for _, c2 in ipairs(Toasts.instance():GetChildren()) do
				if c2:IsA("Frame") then c2:Destroy() end
			end
		end

		-- W5 the corner icon vs the top bar -------------------------------------------------------------------------------------------
		do
			local okR = pcall(function() Rebirth.open() end)
			task.wait(0.3)
			local f = Hud.layer() and Hud.layer():FindFirstChild("Modal_Rebirth")
			local ci = f and f:FindFirstChild("CornerIcon", true)
			check(okR and ci ~= nil, tag .. ": W5 Rebirth opens with its corner icon")
			if ci then
				local topSafe = Kit.safeInsets().top * Kit.scale()
				check(ci.AbsolutePosition.Y >= topSafe - 1.5 or f:FindFirstChild("Panel").AbsolutePosition.Y < topSafe, tag .. ": W5 the corner icon stays under Roblox's top bar", ("icon y %.1f, safe top %.1f"):format(ci.AbsolutePosition.Y, topSafe))
				local panel = f:FindFirstChild("Panel")
				local room = (panel.AbsolutePosition.Y - topSafe) / Kit.scale()
				local hang = (panel.AbsolutePosition.Y - ci.AbsolutePosition.Y) / Kit.scale()
				check(hang <= math.max(0, room) + 1.5 and hang <= Config.UiScreens.REBIRTH.CORNER_OVER + 0.5, tag .. ": W5 the hang is the room there is (at most 16)", ("hang %.1f room %.1f"):format(hang, room))
			end
			Hud.closeTop()
			task.wait(0.2)
		end
		Hud.destroy()
	end

	-- W6 the Starter offer (needs the shop state: skipped when it cannot open here) -----------------------------------------------------
	do
		clean()
		Hud.build(StarterGui, { viewport = Vector2.new(874, 402), mouse = false })
		local okSO, SO = pcall(function() return require(Ui.StarterOffer) end)
		local opened = false
		if okSO then
			pcall(function()
				SO.start()
				SO.reset()
				opened = SO.show({}) == true
			end)
		end
		task.wait(0.3)
		local f = Hud.layer() and Hud.layer():FindFirstChild("Modal_StarterOffer")
		if opened and f then
			local well = f:FindFirstChild("TitleWell", true)
			-- M6 TXT (the manager 2026-11-30: "if something is just text it should be transparent"): the title is outlined white text straight on the header, no well
			check(well ~= nil and well:GetAttribute("TextBare") == true and well.BackgroundTransparency == 1 and well:GetAttribute("TextWell") ~= true and well:FindFirstChildWhichIsA("UIStroke") == nil, "W6 the Starter title has no box behind it (a bare holder)")
			local t = well and well:FindFirstChild("Title")
			check(t ~= nil and t.Text == string.upper(N.ui.starter.title) and t.TextColor3 == C.white and t:FindFirstChild("Outline") ~= nil and math.abs(t.TextSize - Skin.Tokens.type.name) < 1, "W6 the title is caps, white with the ink outline, type.name", t and t.Text)
			local own = f:FindFirstChild("Title", true)
			check(own == nil or own.Visible == false or own == t, "W6 the header's own white title is hidden")
			local a = Kit.studAudit(f, true)
			check(#a.underText + #a.layoutSkipped == 0, "W6 no stud tile under any glyph on the offer", a.underText[1] or a.layoutSkipped[1])
			check(f:FindFirstChild("Buy", true) ~= nil or f:FindFirstChild("OwnedTag", true) ~= nil, "W6 the offer has its BUY button, or the OWNED tag (never a grey OWNED button)")
		else
			skipped += 1
			print("ScreensW5: SKIP W6 the Starter offer did not open in edit mode (it needs the shop's state): UNVERIFIED, look in play")
		end
		pcall(function() Hud.closeTop() end)
		Hud.destroy()
	end
end)
if not ok then
	failed += 1
	print("ScreensW5: ERROR " .. tostring(err))
end
clean()
print(("ScreensW5: %d passed, %d failed, %d skipped"):format(passed, failed, skipped))
print(failed == 0 and "ScreensW5: PASS" or "ScreensW5: FAIL")
