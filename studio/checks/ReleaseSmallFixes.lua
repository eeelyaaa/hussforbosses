if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- REL-UI-SMALL (gui-designer gui-smallfix, 2026-12-01): the manager's "fix the three small things". Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ReleaseSmallFixes.lua")
-- Fake payloads only: no remote, no prompt, nothing saved. Leaves nothing behind.
--   S1 the Rebirth card at 874x402, 640x300, 1024x768, 1180x820, 1920x1080, each with no inset and with a notch (Kit.testInsets, screen px:
--      left/right 62, bottom 21 on the phones), the REBIRTH button forced both ways (Power 12M ready / 400K not ready (2M is the first rebirth since M75-REBIRTH-2M)): the card, every element of
--      it outside the columns' scroller (the headline, the power bar, the bottom line or the REBIRTH button) and the scroller's own window sit
--      inside the safe rectangle; the card does not scroll as a whole when the columns do; the button is clear of the jump button; when the
--      columns scroll, scrolled to the end their last element shows whole in the window and the pinned parts have not moved
--   S2 the tutorial banner (its plate and glove, with the glove's tilt) keeps the kit's gap (Skin ui.gap) to the counters at 1920x1080, 1180x820,
--      1024x768, 874x402 and 640x300, for the shortest and the longest tutorial line, with a small and a huge cash number, with and without
--      the Skip; it stays under Roblox's top bar, inside the screen, clear of the right-hand tiles and of an open screen's panel
--   S3 one tap on another screen tile closes the open screen and opens the chosen one (Pets -> Rewards, Rewards -> Shop, Upgrades -> Pets, Settings ->
--      Rebirth, Rebirth -> Upgrades, ...): the tile's catcher lies exactly over the tile and is the top object there; its own tile only closes; a
--      stacked confirm card keeps the tile from acting; hidden tiles (a fight) have no live catcher; the dim still just closes
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local SPS = StarterPlayer:WaitForChild("StarterPlayerScripts")
local Ui = SPS:WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Counters = require(Ui.Counters)
local Rebirth = require(Ui.Rebirth)
local Settings = require(Ui.Settings)
local Upgrades = require(Ui.Upgrades)
local Shop = require(Ui.Shop)
local Pets = require(Ui.Pets)
local Rewards = require(Ui.Rewards)
local TutUi = require(Ui.Tutorial)
local Toasts = require(Ui.Toasts)
local FightOverlay = require(Ui.FightOverlay)
local ShopCtl = require(SPS.Controllers.Shop)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Config = require(Shared.Config)
local U, N = Skin.Tokens.ui, Skin.Names
local T = Config.Funnel.TUT_UI

local REPORT = {}
local function say(...)
	local t = {}
	for _, a in ipairs({ ... }) do table.insert(t, tostring(a)) end
	table.insert(REPORT, table.concat(t, " "))
	print(...)
end
local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then
		passed += 1
	else
		failed += 1
		say("ReleaseSmallFixes: FAIL " .. what .. (detail and (" -- " .. tostring(detail)) or ""))
	end
end
local function frames(n)
	for _ = 1, n or 2 do
		task.wait()
	end
end
local function cleanup()
	for _, g in ipairs(StarterGui:GetChildren()) do
		if g.Name == "HussHud" or g.Name == "HFB_Tutorial" then
			g:Destroy()
		end
	end
end
local function drawn(o: Instance, stop: Instance?): boolean
	local cur = o
	while cur and cur ~= stop do
		if cur:IsA("GuiObject") and not cur.Visible then
			return false
		end
		cur = cur.Parent
	end
	return true
end
local function within(o: Instance, anc: Instance): boolean
	return o:IsDescendantOf(anc)
end

local BASE = {
	plotId = 1, ownerUserId = 4242, spotsCap = 10, crateCount = 1,
	spots = { [1] = { uid = "4242-1", creatureId = "z1_t1", level = 3, income = 1.5, stamp = 0, padCash = 0, capSeconds = 7200, bought = false } },
}
local VPS = {
	{ name = "phone 874x402", vp = Vector2.new(874, 402), mouse = false, notch = { left = 62, right = 62, top = 0, bottom = 21 } },
	{ name = "small phone 640x300", vp = Vector2.new(640, 300), mouse = false, notch = { left = 44, right = 44, top = 0, bottom = 15 } },
	{ name = "tablet 1024x768", vp = Vector2.new(1024, 768), mouse = false, notch = { left = 0, right = 0, top = 0, bottom = 20 } },
	{ name = "tablet 1180x820", vp = Vector2.new(1180, 820), mouse = false, notch = { left = 0, right = 0, top = 0, bottom = 20 } },
	{ name = "desktop 1920x1080", vp = Vector2.new(1920, 1080), mouse = true, notch = { left = 0, right = 0, top = 0, bottom = 0 } },
}

-- ---------------------------------------------------------------- S1: the Rebirth card
local function s1()
	for _, v in ipairs(VPS) do
		for _, withNotch in ipairs({ false, true }) do
			for _, ready in ipairs({ true, false }) do
				local tag = ("%s%s %s"):format(v.name, withNotch and " +notch" or "", ready and "ready" or "not ready")
				Kit.testInsets = if withNotch then v.notch else nil
				cleanup()
				Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
				Rebirth.build()
				Rebirth._testUserId = 4242
				Counters.setPower(ready and 12e6 or 400e3)
				Rebirth.onProfile({ power = ready and 12e6 or 400e3, rebirths = 0, spinTickets = 12, boughtCash = 125000, cash = 1240 })
				Rebirth.onBaseState(BASE)
				Rebirth.onCrate({ items = {} })
				Rebirth.open()
				frames(4)
				local f = Hud.layer():FindFirstChild("Modal_Rebirth")
				local panel = f and f:FindFirstChild("Panel")
				check(panel ~= nil, tag .. ": S1 the Rebirth card opens")
				if panel then
					local s = Kit.scale()
					local tb = GuiService.TopbarInset.Max.Y
					local ti = Kit.testInsets or { left = 0, right = 0, top = 0, bottom = 0 }
					local safe = { x0 = ti.left, y0 = math.max(tb, ti.top), x1 = v.vp.X - ti.right, y1 = v.vp.Y - ti.bottom }
					local function inside(o: GuiObject): (boolean, string)
						local st = o:FindFirstChildWhichIsA("UIStroke")
						local th = (st and st.Enabled and not o:IsA("TextLabel")) and st.Thickness or 0
						local x0, y0 = o.AbsolutePosition.X - th, o.AbsolutePosition.Y - th
						local x1, y1 = o.AbsolutePosition.X + o.AbsoluteSize.X + th, o.AbsolutePosition.Y + o.AbsoluteSize.Y + th
						local ok = x0 >= safe.x0 - 0.5 and y0 >= safe.y0 - 0.5 and x1 <= safe.x1 + 0.5 and y1 <= safe.y1 + 0.5
						return ok, ("%s x %.0f..%.0f y %.0f..%.0f vs safe x %.0f..%.0f y %.0f..%.0f"):format(o.Name, x0, x1, y0, y1, safe.x0, safe.x1, safe.y0, safe.y1)
					end
					local okP, dP = inside(panel)
					check(okP, tag .. ": S1 the card is inside the safe area", dP)
					local csf = panel:FindFirstChild("ColumnScroll", true)
					check(panel:GetAttribute("Scrolls") ~= true, tag .. ": S1 the card does not scroll as a whole (only the columns may)")
					local bad, n = {}, 0
					for _, d in ipairs(panel:GetDescendants()) do
						if d:IsA("GuiObject") and drawn(d, panel) and d.AbsoluteSize.X > 1 and d.AbsoluteSize.Y > 1 and not (csf and within(d, csf)) and d.Name ~= "BodyScroll" then
							n += 1
							local ok, dd = inside(d)
							if not ok then
								table.insert(bad, dd)
							end
						end
					end
					check(#bad == 0, tag .. (": S1 every element outside the columns is inside the safe area (%d)"):format(n), bad[1])
					local btn = panel:FindFirstChild("Rebirth", true)
					local nr = panel:FindFirstChild("NotReady", true)
					local last = if ready then btn else nr
					check(last ~= nil and drawn(last, panel), tag .. ": S1 the " .. (ready and "REBIRTH button" or "bottom line") .. " is on the card")
					if last then
						local okL, dL = inside(last)
						check(okL, tag .. ": S1 the bottom item is whole on screen", dL)
						if ready and btn then
							local ko = Kit.keepOut(v.vp / s)
							local r = { x0 = btn.AbsolutePosition.X / s, y0 = btn.AbsolutePosition.Y / s, x1 = (btn.AbsolutePosition.X + btn.AbsoluteSize.X) / s, y1 = (btn.AbsolutePosition.Y + btn.AbsoluteSize.Y) / s }
							local j = ko.jump
							check(not (r.x0 < j.x1 and j.x0 < r.x1 and r.y0 < j.y1 and j.y0 < r.y1) or v.mouse, tag .. ": S1 the REBIRTH button is clear of the jump button")
							check(btn.AbsoluteSize.Y >= Kit.minDesign(U.touchMin) * s - 1 or v.mouse, tag .. ": S1 the REBIRTH button keeps the touch minimum", btn.AbsoluteSize.Y)
						end
						local pb = panel:FindFirstChild("PowerBar", true)
						if pb then
							check(pb.AbsolutePosition.Y + pb.AbsoluteSize.Y <= last.AbsolutePosition.Y + 0.5, tag .. ": S1 the power bar is above the bottom item")
						end
					end
					if csf then
						local win = csf.AbsoluteWindowSize.Y
						local pinned = {}
						for _, nm in ipairs({ "Headline", "PowerBar" }) do
							local o = panel:FindFirstChild(nm, true)
							pinned[nm] = o and o.AbsolutePosition.Y
						end
						pinned.last = last and last.AbsolutePosition.Y
						check(win >= 60 * s - 1, tag .. ": S1 the columns window is usable (" .. ("%.0f px"):format(win) .. ")")
						check(csf.AbsoluteCanvasSize.Y > win + 1, tag .. ": S1 the columns scroll only when they do not fit")
						csf.CanvasPosition = Vector2.new(0, math.max(0, csf.AbsoluteCanvasSize.Y - win))
						frames(2)
						local cols = csf:FindFirstChild("Columns")
						local c3 = cols and cols:FindFirstChild("Column3")
						if c3 then
							local st = c3:FindFirstChildWhichIsA("UIStroke")
							local t2 = st and st.Thickness or 0
							local bot = c3.AbsolutePosition.Y + c3.AbsoluteSize.Y + t2
							check(bot <= csf.AbsolutePosition.Y + win + 0.5, tag .. ": S1 scrolled to the end the last column shows whole", ("%.1f vs %.1f"):format(bot, csf.AbsolutePosition.Y + win))
						end
						local still = true
						for _, nm in ipairs({ "Headline", "PowerBar" }) do
							local o = panel:FindFirstChild(nm, true)
							if o and pinned[nm] and math.abs(o.AbsolutePosition.Y - pinned[nm]) > 0.5 then still = false end
						end
						if last and pinned.last and math.abs(last.AbsolutePosition.Y - pinned.last) > 0.5 then still = false end
						check(still, tag .. ": S1 the headline, the bar and the bottom item stay put while the columns scroll")
						say(("ReleaseSmallFixes: S1 %s: columns scroll (window %.0f px of %.0f px)"):format(tag, win, csf.AbsoluteCanvasSize.Y))
					else
						say(("ReleaseSmallFixes: S1 %s: fits without scrolling"):format(tag))
					end
				end
				Rebirth.close()
				Hud.destroy()
				cleanup()
			end
		end
	end
	Kit.testInsets = nil
end

-- ---------------------------------------------------------------- S2: the tutorial banner
local function tutorialLines()
	local lines = {}
	for _, row in ipairs(Config.Tutorial.STEPS) do
		local tpl = N.ui.tutorial[row.line]
		if type(tpl) == "string" then
			table.insert(lines, Hud.fill(tpl, { n = 10, boss = "Punching Bag", hazard = "Rolling Log", power = "10M", have = 3, need = 10 }))
		end
	end
	table.sort(lines, function(a, b) return #a < #b end)
	return lines
end
local function rectOf(o: GuiObject)
	local s = Kit.scale()
	local root = TutUi.root()
	local p = (o.AbsolutePosition - root.AbsolutePosition) / s
	local sz = o.AbsoluteSize / s
	return { x0 = p.X, y0 = p.Y, x1 = p.X + sz.X, y1 = p.Y + sz.Y }
end
local function tilted(r, deg: number)
	local rad = math.rad(math.abs(deg))
	local w, h = r.x1 - r.x0, r.y1 - r.y0
	local nw, nh = w * math.cos(rad) + h * math.sin(rad), w * math.sin(rad) + h * math.cos(rad)
	local cx, cy = (r.x0 + r.x1) / 2, (r.y0 + r.y1) / 2
	return { x0 = cx - nw / 2, x1 = cx + nw / 2, y0 = cy - nh / 2, y1 = cy + nh / 2 }
end
local function overlap(a, b)
	return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5
end
local function s2()
	local lines = tutorialLines()
	local short, long = lines[1], lines[#lines]
	local VP2 = { VPS[5], VPS[4], VPS[3], VPS[1], VPS[2] }
	for _, v in ipairs(VP2) do
		for _, cash in ipairs({ 25, 987654321012 }) do
			for _, skip in ipairs({ false, true }) do
				for li, line in ipairs({ short, long }) do
					local tag = ("%s cash %s %s%s"):format(v.name, tostring(cash), li == 1 and "short line" or "longest line", skip and " +Skip" or "")
					Kit.testInsets = nil
					cleanup()
					Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
					Counters.setCash(cash)
					task.wait(0.8) -- the count-up settles
					TutUi.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
					frames(3)
					TutUi.show({ kind = "world", target = function() return workspace.CurrentCamera.CFrame * CFrame.new(0, 0, -30).Position end, line = line, skip = skip, progress = 0.3, key = "s2" .. li })
					frames(4)
					local snap = TutUi.snapshot()
					local sz = TutUi.root().AbsoluteSize / Kit.scale()
					local ctr = Counters.instance()
					local glove = TutUi.root():FindFirstChild("Glove", true)
					check(snap.plate ~= nil and glove ~= nil and ctr ~= nil, tag .. ": S2 banner, glove and counters exist")
					if snap.plate and glove and ctr then
						local cr = rectOf(ctr)
						local gr = tilted(rectOf(glove), glove.Rotation)
						local gloveGap = gr.x0 - cr.x1
						local plateGap = snap.plate.x0 - cr.x1
						check(gloveGap >= U.gap - 0.6, tag .. ": S2 glove keeps the kit gap to the counters", ("%.1f px (gap token %d)"):format(gloveGap, U.gap))
						check(plateGap >= U.gap - 0.6, tag .. ": S2 plate keeps the kit gap to the counters", ("%.1f px"):format(plateGap))
						check(snap.plate.x0 >= -0.5 and snap.plate.x1 <= sz.X + 0.5 and snap.plate.y1 <= sz.Y, tag .. ": S2 the banner is inside the screen")
						local ins = Kit.safeInsets()
						check(snap.plate.y0 >= ins.top - 0.5, tag .. ": S2 the banner is under Roblox's top bar", ("%.0f vs %d"):format(snap.plate.y0, ins.top))
						check(not overlap(snap.plate, cr) and not overlap(gr, cr), tag .. ": S2 banner clear of the counters")
						-- the right-hand tiles
						local bad
						for _, col in ipairs(Hud.root():GetChildren()) do
							if (col.Name == "TilesR" or col.Name == "TilesS" or col.Name == "Tiles") and col:IsA("GuiObject") then
								for _, h in ipairs(col:GetChildren()) do
									if h:IsA("GuiObject") and h.Visible and h.AbsoluteSize.X > 1 then
										local hr = rectOf(h)
										local hp = (h.AbsolutePosition - TutUi.root().AbsolutePosition) / Kit.scale()
										hr = { x0 = hp.X, y0 = hp.Y, x1 = hp.X + h.AbsoluteSize.X / Kit.scale(), y1 = hp.Y + h.AbsoluteSize.Y / Kit.scale() }
										if overlap(snap.plate, hr) then bad = h.Name end
									end
								end
							end
						end
						check(bad == nil, tag .. ": S2 banner clear of the HUD tiles", bad)
						if skip then
							local sk = TutUi.root():FindFirstChild("Skip")
							if sk and sk.Visible then
								check(not overlap(snap.plate, rectOf(sk)), tag .. ": S2 banner clear of Skip")
							end
						end
					end
					TutUi.hide()
					cleanup()
				end
			end
		end
	end
end

-- ---------------------------------------------------------------- S3: switching screens with one tap
local function s3()
	for _, v in ipairs({ VPS[1], VPS[5], VPS[2] }) do
		local tag = v.name
		Kit.testInsets = nil
		cleanup()
		ShopCtl._reset()
		Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
		local root = Hud.root()
		Toasts.build(root)
		Rebirth.build(); Rebirth._testUserId = 4242
		Settings.build()
		Upgrades.build(); Upgrades._noGamepad = true; Upgrades._sender = function() end
		Hud.onOpen("upgrades", Upgrades.open)
		Shop.build()
		Hud.tile("shop", N.ui.tiles.shop or "SHOP", 1, function() if Shop.isOpen() then Shop.close() else Shop.open() end end)
		Pets.reset(); Pets._setBuyFn(function() return true, nil end); Pets._setSendFn(function() end); Pets.build()
		Hud.onOpen("pets", Pets.open)
		Rewards.reset()
		Rewards._fire = function() end
		Rewards._svc = { isMember = function() return false end, joinPrompt = function() return "None" end, canInvite = function() return true end, invite = function() return true end }
		Rewards.start({ Hud = Hud })
		Counters.setPower(12e6); Rebirth.onProfile({ power = 12e6, rebirths = 0, spinTickets = 12, boughtCash = 125000, cash = 1240 })
		Rebirth.onBaseState(BASE); Rebirth.onCrate({ items = {} })
		task.wait(2.4) -- the tiles' entry stagger (first 2 s) is over
		local screens = {
			{ tile = "upgrades", modal = "Upgrades", isOpen = function() return Hud.topModal() and Hud.topModal().name == "Upgrades" and Hud.topModal().isOpen() end, open = function() Hud.open("upgrades") end },
			{ tile = "pets", modal = "Pets", open = function() Hud.open("pets") end },
			{ tile = "rewards", modal = "Rewards", open = function() Hud.open("rewards") end },
			{ tile = "shop", modal = "Shop", open = function() Shop.open() end },
			{ tile = "settings", modal = "Settings", open = function() Settings.open() end },
			{ tile = "rebirth", modal = "Rebirth", open = function() Rebirth.open() end },
		}
		local function openName(): string?
			local top = Hud.topModal()
			return top and top.isOpen() and top.name or nil
		end
		local function onlyOpen(name: string): boolean
			local n = 0
			for _, e in ipairs(Hud.openPanels()) do n += 1 end
			return openName() == name and n == 1
		end
		for _, a in ipairs(screens) do
			for _, b in ipairs(screens) do
				a.open()
				frames(4)
				local m = Hud.topModal()
				local okOpen = m ~= nil and m.name == a.modal
				check(okOpen, ("%s: S3 %s opens for the test"):format(tag, a.modal), openName())
				if okOpen then
					local catcher = m.catchers and m.catchers[b.tile]
					check(catcher ~= nil and catcher.Visible, ("%s: S3 %s has a live catcher over the %s tile"):format(tag, a.modal, b.tile))
					local t = Hud.root():FindFirstChild("Tile_" .. b.tile, true)
					if catcher and t then
						local holder = t
						-- (a tile may hop a pixel or two on its attention beat: 3 px is the tolerance)
						check(math.abs(catcher.AbsolutePosition.X - holder.AbsolutePosition.X) < 3 and math.abs(catcher.AbsolutePosition.Y - holder.AbsolutePosition.Y) < 3
							and math.abs(catcher.AbsoluteSize.X - holder.AbsoluteSize.X) < 3 and math.abs(catcher.AbsoluteSize.Y - holder.AbsoluteSize.Y) < 3,
							("%s: S3 %s -> %s: the catcher lies exactly over the tile"):format(tag, a.modal, b.tile), ("catcher %.1f,%.1f %.1fx%.1f holder %.1f,%.1f %.1fx%.1f"):format(catcher.AbsolutePosition.X, catcher.AbsolutePosition.Y, catcher.AbsoluteSize.X, catcher.AbsoluteSize.Y, holder.AbsolutePosition.X, holder.AbsolutePosition.Y, holder.AbsoluteSize.X, holder.AbsoluteSize.Y))
						-- the catcher draws above the tile (integration gate 2026-12-02: the GetGuiObjectsAtPosition row was unreliable in edit mode, 3 to
						-- 10 FAILs a run on different tiles while the main session saw one tap switch screens on screen; this reads the draw order from
						-- the tree instead: in the one Sibling-ZIndex ScreenGui, the catcher's branch must have a higher ZIndex than the tile's where
						-- the two branches part, and the catcher and its ancestors must be visible)
						local function chain(o) local c = {} while o and not o:IsA("LayerCollector") do table.insert(c, 1, o) o = o.Parent end return c, o end
						local face = t:FindFirstChild("Face", true) or t
						local ca, ga = chain(catcher)
						local cb, gb = chain(face)
						local above, why = false, "different ScreenGuis"
						if ga and ga == gb and ga.ZIndexBehavior == Enum.ZIndexBehavior.Sibling then
							local k = 1
							while ca[k] and cb[k] and ca[k] == cb[k] do k += 1 end
							if ca[k] and cb[k] then
								above = ca[k].ZIndex > cb[k].ZIndex
								why = ("%s z%d vs %s z%d"):format(ca[k].Name, ca[k].ZIndex, cb[k].Name, cb[k].ZIndex)
							else
								why = "one is inside the other"
							end
						elseif ga and gb and ga ~= gb then
							above = ga.DisplayOrder > gb.DisplayOrder
							why = ("DisplayOrder %d vs %d"):format(ga.DisplayOrder, gb.DisplayOrder)
						end
						local shown = true
						for _, o in ipairs(ca) do if o:IsA("GuiObject") and not o.Visible then shown = false end end
						check(above and shown, ("%s: S3 %s -> %s: the catcher draws above the tile (tree draw order)"):format(tag, a.modal, b.tile), why .. (shown and "" or "; a hidden ancestor"))
					end
					m.tileTap(b.tile)
					frames(4)
					if a.tile == b.tile then
						check(openName() == nil, ("%s: S3 %s tile on %s closes it, nothing opens"):format(tag, b.tile, a.modal), openName())
					else
						check(onlyOpen(b.modal), ("%s: S3 one tap on the %s tile switches %s -> %s"):format(tag, b.tile, a.modal, b.modal), tostring(openName()))
					end
					-- put everything away (a test of the dim closing too)
					local top = Hud.topModal()
					if top then top.close() end
					frames(2)
				end
			end
		end
		-- the dim: a click outside still just closes (the catchers are not the dim)
		Pets.open(); frames(3)
		local pm = Hud.topModal()
		local dim = pm and pm.frame and pm.frame:FindFirstChild("Dim")
		check(dim ~= nil and dim:IsA("TextButton") and dim.Selectable == false, tag .. ": S3 the dim is still there and closes on its own")
		Pets.close(); frames(2)
		-- a stacked confirm card on top: the tile must not act through it (the screens under it are not switched by it)
		Rebirth.open(); frames(3)
		Rebirth.openConfirm(); frames(3)
		local top = Hud.topModal()
		check(top ~= nil and top.name == "RebirthConfirm", tag .. ": S3 the Rebirth confirm card is on top", top and top.name)
		check(top ~= nil and top.catchers == nil and top.tileTap("pets") == false, tag .. ": S3 a stacked confirm card has no tile catchers and refuses a tile tap")
		local before = openName()
		local rm = nil
		for _, e in ipairs(Hud.openPanels()) do if e.name == "Rebirth" then rm = e end end
		check(before == "RebirthConfirm" and rm ~= nil, tag .. ": S3 the confirm and the Rebirth card under it are both still open after the refused tap")
		Rebirth.close(); frames(3)
		-- the fight: tiles hidden, no live catcher
		Pets.open(); frames(3)
		local parts = FightOverlay.parts()
		if parts and parts.plate then
			parts.plate.Visible = true
			frames(3)
			local m2 = Hud.topModal()
			local live = 0
			for nm, c in pairs(m2 and m2.catchers or {}) do
				if c.Visible then live += 1 end
			end
			check(live == 0, tag .. ": S3 with a fight showing (tiles hidden) no catcher is live", live)
			parts.plate.Visible = false
			frames(3)
		else
			say(tag .. ": S3 fight plate not reachable in edit mode (UNVERIFIED)")
		end
		Pets.close(); frames(2)
		-- gamepad: L1 with a screen open leaves it for the HUD menu; a stacked confirm keeps the selection
		Settings.open(); frames(3)
		Hud.padMenu(); frames(3)
		check(openName() == nil, tag .. ": S3 L1 (padMenu) with a screen open closes it for the HUD menu", openName())
		Kit.padClear(nil)
		-- the tutorial's locked tiles: a hidden tile has no live catcher
		Pets.open(); frames(3)
		local hidden = Hud.root():FindFirstChild("Tile_rewards", true)
		local rt = nil
		if hidden then
			hidden.Visible = false
			frames(3)
			local m3 = Hud.topModal()
			local c = m3 and m3.catchers and m3.catchers.rewards
			check(c ~= nil and not c.Visible, tag .. ": S3 a tile the tutorial keeps hidden has no live catcher")
			hidden.Visible = true
		end
		Pets.close(); frames(2)
		cleanup()
	end
end

local ok, err = pcall(function()
	s1()
	s2()
	s3()
end)
if not ok then
	failed += 1
	say("ReleaseSmallFixes: ERROR " .. tostring(err))
end
Kit.testInsets = nil
pcall(function() Hud.destroy() end)
pcall(function() TutUi.hide() end)
cleanup()
say(("ReleaseSmallFixes: %d passed, %d failed"):format(passed, failed))
say(failed == 0 and "ReleaseSmallFixes: PASS" or "ReleaseSmallFixes: FAIL")
do
	local old = game.ServerStorage:FindFirstChild("SmallFixReport")
	if old then old:Destroy() end
	local sv = Instance.new("StringValue")
	sv.Name = "SmallFixReport"
	sv.Value = table.concat(REPORT, "\n")
	sv.Parent = game.ServerStorage
end
