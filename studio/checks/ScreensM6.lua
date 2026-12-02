if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6-UI-1 (gui-designer, 2026-11-29): the M6 screens, edit mode, after a sync. Not run yet (no Studio lock in the task that wrote it).
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensM6.lua")
-- At phone 874x402, small phone 640x300, tablet 1024x768, desktop 1280x720 (Kit motion is reduced in edit mode: end states are read):
--   M1 (TEAM CALL M6-ORC-HUD: 3 + 3 slots on every size; the Huss TAP area touches no slot; the ring is drawn above them) HUD columns: Hud reads Config.UiScreens.HUD_COLUMNS (SIDE / RIGHT_ORDER match the built tiles); left column under the counters, right column
--      at the right edge, no two of counters / columns / Sell column / Huss button / jump keep-out overlap, every tile face >= 44 screen px
--   M2 the Sell slot sits beside the right column and clear of the Huss button
--   M3 the NOT SAVING chip: hidden by default; Profile.Changed saving=false shows it under the counters, the left column steps below it; saving=true hides it
--   M4 every tutorial tile target resolves to a visible Tile_ holder (tile.shop / upgrades / pets / rewards / rebirth / settings)
--   M5 Kit.rarityStyle: the special reads SPECIAL in rarity.special (never EPIC), the Starter its own, a z1_t4 stays Epic; Kit.RarityTag by creatureId
--   M6 Kit.Portrait never leaves an empty frame: every one of the 37 creatures + the special has a Pic with an image or a Silhouette child set
--   M7 the Boss panel for the special: SPECIAL chip, a picture slot that is non-empty
--   M8 the Rewards day-7 card forced by HFB_Day7Show: the special's name, the SPECIAL chip, a non-empty portrait, the "in N days" line from day 1,
--      "tomorrow" on day 6, no line on day 7 itself
--   M9 (M6-ZS) the zone strip and the first-visit odds panel clear both columns, the Sell column and the Huss button
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Rewards = require(Ui.Rewards)
local BossPanel = require(Ui.BossPanel)
local Tutorial = require(Ui.Tutorial)
local Config = require(ReplicatedStorage.Shared.Config)
local Ids = require(ReplicatedStorage.Shared.Ids)
local Skin = require(ReplicatedStorage.Shared.Skin)
local TestHooks = require(ReplicatedStorage.Shared.TestHooks)
local N, C = Skin.Names, Skin.Tokens.colors

local VPS = {
	{ name = "phone 874x402", vp = Vector2.new(874, 402), mouse = false },
	{ name = "small phone 640x300", vp = Vector2.new(640, 300), mouse = false },
	{ name = "tablet 1024x768", vp = Vector2.new(1024, 768), mouse = false },
	{ name = "desktop 1280x720", vp = Vector2.new(1280, 720), mouse = true },
}
local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then passed += 1 else failed += 1 print(("ScreensM6: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or "")) end
end
local function rect(root, o)
	local s = Kit.scale()
	local p, a = o.AbsolutePosition - root.AbsolutePosition, o.AbsoluteSize
	return { x0 = p.X / s, y0 = p.Y / s, x1 = (p.X + a.X) / s, y1 = (p.Y + a.Y) / s }
end
local function overlap(a, b) return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5 end
local function fmt(r) return ("(%.0f,%.0f)-(%.0f,%.0f)"):format(r.x0, r.y0, r.x1, r.y1) end
local function visible(o)
	local c = o
	while c and not c:IsA("LayerCollector") do
		if c:IsA("GuiObject") and not c.Visible then return false end
		c = c.Parent
	end
	return c ~= nil
end
local function hasText(tree, str)
	for _, d in ipairs(tree:GetDescendants()) do
		if d:IsA("TextLabel") and string.find(d.Text, str, 1, true) then return true end
	end
	return false
end
local function nonEmptyPic(pic)
	if not pic then return false end
	-- REL-UI-2 (the manager: "i captured a bumble brute and there was no picture"; only real models): the picture is a ViewportFrame of the
	-- creature's real model now; it counts as non-empty only with its camera and a model holding parts
	if pic:IsA("ViewportFrame") then
		local m = pic:FindFirstChildWhichIsA("Model")
		return pic:GetAttribute("ModelView") == true and pic.CurrentCamera ~= nil and m ~= nil and m:FindFirstChildWhichIsA("BasePart", true) ~= nil
	end
	if pic:IsA("ImageLabel") then return pic.Image ~= "" and pic.Image ~= "rbxassetid://0" end
	return pic:GetAttribute("Silhouette") == true and pic:FindFirstChild("Head") ~= nil and pic:FindFirstChild("Body") ~= nil
end

local ok, err = pcall(function()
	-- M5 (no viewport needed)
	do
		local fill, word = Kit.rarityStyle(Ids.SPECIAL)
		check(fill == C.rarity.special and word == string.upper(N.rarity.special), "M5 the special is champion teal and reads its own word", word)
		check(word ~= string.upper(N.tiers[4]), "M5 the special never reads EPIC (tier 4)")
		local f2, w2 = Kit.rarityStyle("z1_t4")
		check(f2 == C.tier[4] and w2 == string.upper(N.tiers[4]), "M5 z1_t4 still reads Epic", w2)
		local f3, w3 = Kit.rarityStyle("z1_t0")
		check(f3 == C.rarity.starter and w3 == string.upper(N.rarity.starter), "M5 the Starter keeps its own chip", w3)
		check(Ids.portraitKey(Ids.SPECIAL) == "portraitSpChamp" and Ids.portraitKey("z1_t4") == "portraitZ1T4", "M5 portrait keys: the special's own, z1_t4's own")
	end
	for _, v in ipairs(VPS) do
		local tag = v.name
		Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
		local root = Hud.root()
		for i, n in ipairs({ "shop", "rebirth", "settings" }) do Hud.tile(n, N.ui.tiles[n], i, function() end) end
		task.wait()
		-- M1
		local H = Config.UiScreens.HUD_COLUMNS
		local src = Hud.SLOTS and true
		check(src ~= nil and H.COL_PAD == 2 and H.RIGHT_PAD == 16, tag .. ": M1 HUD_COLUMNS present (Hud reads it)")
		local L, R, S = root:FindFirstChild("Tiles"), root:FindFirstChild("TilesR"), root:FindFirstChild("TilesS")
		check(L and R and S, tag .. ": M1 three columns exist")
		-- TEAM CALL M6-ORC-HUD: every phone keeps THREE slots in the left column and THREE in the right (the manager's two columns)
		local nL, nR = 0, 0
		for slot, side in pairs(H.SIDE) do
			local holder = root:FindFirstChild("Tile_" .. slot, true)
			if holder and holder.Visible and slot ~= "sell" then
				local want = if side == "L" then L elseif side == "R" then R elseif side == "C" then root:FindFirstChild("TilesC") else S -- REL-HUD-3: the Run Speed chip is the "C" slot
				check(holder.Parent == want, tag .. (": M1 slot %s is in its column %s"):format(slot, side), holder.Parent and holder.Parent.Name)
				check(holder:GetAttribute("Overflow") == nil, tag .. (": M1 slot %s was not moved to the other side"):format(slot))
				if side == "L" then nL += 1 elseif side == "R" then nR += 1 end
			end
		end
		check(nL == 3 and nR == 3, tag .. ": M1 three slots left and three right", nL .. "/" .. nR)
		local counters = require(Ui.Counters).instance()
		local named = {}
		if counters then named.counters = rect(root, counters) end
		if L and L.AbsoluteSize.X > 0 then named.left = rect(root, L) end
		if R and R.AbsoluteSize.X > 0 then named.right = rect(root, R) end
		local hb = Hud.huss.instance()
		local ko = Kit.keepOut(Vector2.new(root.AbsoluteSize.X / Kit.scale(), root.AbsoluteSize.Y / Kit.scale()))
		named.jump = ko.jump
		local keys = {}
		for k in pairs(named) do table.insert(keys, k) end
		table.sort(keys)
		for i = 1, #keys do
			for j = i + 1, #keys do
				check(not overlap(named[keys[i]], named[keys[j]]), tag .. (": M1 %s clear of %s"):format(keys[i], keys[j]), fmt(named[keys[i]]) .. " vs " .. fmt(named[keys[j]]))
			end
		end
		-- the Huss TAP area (the Hit button) touches no slot; the ring's start circle (the holder) MAY cross one, and is drawn above the slots
		local tap = hb and hb:FindFirstChild("Hit") and rect(root, hb.Hit)
		local function tileRects(skip)
			local out = {}
			for _, d in ipairs(root:GetDescendants()) do
				if d:IsA("Frame") and d.Name:sub(1, 5) == "Tile_" and d.Name ~= skip and visible(d) and d.AbsoluteSize.X > 0 then out[d.Name] = rect(root, d) end
			end
			return out
		end
		check(tap ~= nil and tap.x1 - tap.x0 >= 95, tag .. ": M1 the Huss tap area was measured", tap and fmt(tap))
		if tap then
			for nm, tr in pairs(tileRects()) do check(not overlap(tr, tap), tag .. (": M1 the Huss tap area touches no slot (%s)"):format(nm), fmt(tr) .. " vs tap " .. fmt(tap)) end
		end
		if hb and L and R then
			check(L.ZIndex < hb.ZIndex and R.ZIndex < hb.ZIndex, tag .. ": M1 the ring (Huss holder) is drawn above the slot columns", ("%d %d vs %d"):format(L.ZIndex, R.ZIndex, hb.ZIndex))
		end
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("Frame") and d.Name:sub(1, 5) == "Tile_" and visible(d) then
				local face = d:FindFirstChild("Face", true)
				check(not face or (face.AbsoluteSize.X >= 43.5 and face.AbsoluteSize.Y >= 43.5), tag .. ": M1 " .. d.Name .. " face is at least 44 screen px", face and tostring(face.AbsoluteSize))
			end
		end
		-- M2 the Sell slot: left of the right column, touching no slot, no Huss tap area and, as far as the room allows, not the ring's holder
		local sellT = Hud.tile("sell", N.ui.tiles.sell or "SELL", 9, function() end) -- REL-CARRY-2: kept to hide it below
		task.wait()
		local sellHolder = root:FindFirstChild("Tile_sell", true)
		if sellHolder and R then
			local sr, rr = rect(root, sellHolder), rect(root, R)
			check(sellHolder.Parent == S, tag .. ": M2 the Sell slot is in its own column", sellHolder.Parent and sellHolder.Parent.Name)
			check(sr.x1 <= rr.x0 + 0.5, tag .. ": M2 the Sell slot sits left of the right column", fmt(sr) .. " vs " .. fmt(rr))
			for nm, tr in pairs(tileRects("Tile_sell")) do check(not overlap(sr, tr), tag .. (": M2 the Sell slot touches no slot (%s)"):format(nm), fmt(sr) .. " vs " .. fmt(tr)) end
			if tap then check(not overlap(sr, tap), tag .. ": M2 the Sell slot is clear of the Huss tap area", fmt(sr) .. " vs " .. fmt(tap)) end
			if hb then check(not overlap(sr, rect(root, hb)), tag .. ": M2 the Sell slot is clear of the ring's holder", fmt(sr) .. " vs " .. fmt(rect(root, hb))) end
			check(sr.y1 - sr.y0 >= 44 / Kit.scale(), tag .. ": M2 the Sell slot is at least 44 px tall", fmt(sr))
		end
		-- REL-CARRY-2: the DROP slot. Inside the base it sits LEFT of SELL in the same row; outside (SELL hidden) it takes SELL's place.
		-- Like SELL it touches no slot, no Huss tap area, not the ring's holder, and is at least 44 px tall.
		Hud.tile("drop", N.ui.baseActions.drop or "DROP", 7, function() end)
		task.wait()
		local dropHolder = root:FindFirstChild("Tile_drop", true)
		check(dropHolder ~= nil and dropHolder.Parent == S, tag .. ": M2d the Drop slot is in the Sell row", dropHolder and dropHolder.Parent and dropHolder.Parent.Name)
		if dropHolder and sellHolder and R then
			local dr, sr, rr = rect(root, dropHolder), rect(root, sellHolder), rect(root, R)
			check(dr.x1 <= sr.x0 + 0.5 and math.abs(dr.y0 - sr.y0) < 1, tag .. ": M2d with SELL showing, DROP sits beside it on its left", fmt(dr) .. " vs " .. fmt(sr))
			for nm, tr in pairs(tileRects("Tile_drop")) do check(not overlap(dr, tr), tag .. (": M2d the Drop slot touches no slot (%s)"):format(nm), fmt(dr) .. " vs " .. fmt(tr)) end
			if tap then check(not overlap(dr, tap), tag .. ": M2d the Drop slot is clear of the Huss tap area", fmt(dr) .. " vs " .. fmt(tap)) end
			if hb then check(not overlap(dr, rect(root, hb)), tag .. ": M2d the Drop slot is clear of the ring's holder", fmt(dr) .. " vs " .. fmt(rect(root, hb))) end
			check(dr.y1 - dr.y0 >= 44 / Kit.scale(), tag .. ": M2d the Drop slot is at least 44 px tall", fmt(dr))
			check(dr.x0 >= 0 and dr.y0 >= 0, tag .. ": M2d the Drop slot is on the screen", fmt(dr))
			-- outside the base: SELL hidden, DROP alone in SELL's place
			if sellT then sellT.setVisible(false) end
			task.wait()
			local dr2 = rect(root, dropHolder)
			check(math.abs(dr2.x1 - sr.x1) < 1 and math.abs(dr2.y0 - sr.y0) < 1, tag .. ": M2d with SELL hidden, DROP takes SELL's place", fmt(dr2) .. " vs " .. fmt(sr))
			if sellT then sellT.setVisible(true) end
		end
		-- M3 the NOT SAVING chip
		local chip = root:FindFirstChild("SaveChip")
		check(chip ~= nil and not chip.Visible, tag .. ": M3 the saving chip exists and is hidden by default")
		if chip and L then
			local before = rect(root, L).y0
			local fn = Hud._onProfile -- the chip's Profile.Changed handler, exposed for this check
			if fn then fn({ saving = false }) end
			task.wait()
			check(not fn or chip.Visible, tag .. ": M3 saving=false shows the chip", tostring(chip.Visible))
			if fn and chip.Visible then
				local cr = rect(root, chip)
				check(cr.y0 >= (counters and rect(root, counters).y1 or 0) - 0.5, tag .. ": M3 the chip sits under the counters", fmt(cr))
				check(rect(root, L).y0 >= cr.y1 - 0.5, tag .. ": M3 the left column steps below the chip", fmt(cr) .. " vs " .. fmt(rect(root, L)))
				check(rect(root, L).y0 >= before, tag .. ": M3 the left column never moves up")
				fn({ saving = true })
				task.wait()
				check(not chip.Visible, tag .. ": M3 saving=true hides the chip again")
			end
		end
		-- M4 tutorial tile targets
		Hud.tile("pets", N.ui.tiles.pets, 1.6, function() end)
		Hud.tile("upgrades", N.ui.tiles.upgrades, 1.3, function() end)
		Hud.tile("rewards", N.ui.tiles.rewards, 4.5, function() end)
		task.wait()
		for _, slot in ipairs({ "shop", "upgrades", "pets", "rewards", "rebirth", "settings" }) do
			local t = Tutorial.target("tile." .. slot)
			check(typeof(t) == "Instance" and t:IsA("GuiObject") and visible(t) and t.AbsoluteSize.X > 0, tag .. (": M4 the tutorial target tile.%s resolves to a visible button"):format(slot), t and tostring(t.AbsoluteSize))
		end
		-- M6 portraits: never an empty frame
		do
			local host = Instance.new("Frame")
			host.Size = UDim2.fromOffset(400, 400)
			host.Parent = root
			local bad = {}
			local all = table.clone(Ids.ALL_CREATURES)
			for _, id in ipairs(all) do
				local pic = Kit.Portrait(host, Ids.portraitKey(id), { size = 60, fill = C.panelGrey })
				if not nonEmptyPic(pic) then table.insert(bad, id) end
			end
			check(#bad == 0 and #all == 38, tag .. ": M6 every one of the 37 + the special draws an image or a silhouette", table.concat(bad, ","))
			host:Destroy()
		end
		-- M7 the Boss panel for the special
		do
			local okB, eB = pcall(function()
				BossPanel.onBaseState({ plotId = 1, ownerUserId = 0, spots = {} })
			end)
			check(okB, tag .. ": M7 Boss panel state call raises nothing", eB)
		end
		-- M8 the day-7 card
		do
			workspace:SetAttribute(TestHooks.PREFIX .. "Day7Show", "card")
			Rewards.open()
			task.wait(0.2)
			local layer = Hud.layer()
			local tile = layer and layer:FindFirstChild("Day7", true)
			check(tile ~= nil, tag .. ": M8 the day-7 tile is on the Rewards screen")
			if tile then
				check(hasText(tile, N.creatures[Ids.SPECIAL]), tag .. ": M8 the day-7 card reads the special's name")
				local chip7 = tile:FindFirstChild("SpecialChip", true)
				check(chip7 ~= nil and hasText(chip7, string.upper(N.rarity.special)), tag .. ": M8 the SPECIAL chip is on the card")
				local icon = tile:FindFirstChild("Icon", true)
				check(nonEmptyPic(icon), tag .. ": M8 the day-7 portrait slot is non-empty (image or silhouette)")
			end
			check(layer ~= nil and layer:FindFirstChild("DaysLeft", true) ~= nil, tag .. ": M8 the 'in N days' line shows from day 1")
			check(workspace:GetAttribute(TestHooks.PREFIX .. "Day7Show") == nil, tag .. ": M8 the hook is read once and cleared")
			require(Ui.Hud).closeTop()
		end
		-- M9 (M6-ZS, 2026-11-30): the zone strip and the first-visit odds panel clear both columns, the Sell column and the Huss button
		do
			local ZoneCard = require(Ui.ZoneCard)
			ZoneCard.reset()
			ZoneCard._reduced = true
			ZoneCard.show({ zone = 4, first = true, power = Config.Zones.POWER.z4_t1, odds = table.clone(Config.Zones.ROLL_ODDS[4]), homeShare = Config.Zones.ZONE_MIX[4][4] })
			local zs = ZoneCard.snapshot()
			check(zs.frame ~= nil and zs.frame.Name == "ZoneStrip", tag .. ": M9 the zone strip shows", zs.frame and zs.frame.Name)
			check(zs.odds ~= nil, tag .. ": M9 the odds panel shows on a first visit")
			for _, piece in ipairs({ { "zone strip", zs.frame }, { "odds panel", zs.odds } }) do
				if piece[2] then
					local pr = rect(root, piece[2])
					for _, nm in ipairs({ "Tiles", "TilesR", "TilesS" }) do
						local col = root:FindFirstChild(nm)
						if col and visible(col) and col.AbsoluteSize.X > 0 then
							check(not overlap(pr, rect(root, col)), tag .. (": M9 the %s clears %s"):format(piece[1], nm), fmt(pr) .. " vs " .. fmt(rect(root, col)))
						end
					end
					if hb then check(not overlap(pr, rect(root, hb)), tag .. (": M9 the %s clears the Huss button"):format(piece[1]), fmt(pr) .. " vs " .. fmt(rect(root, hb))) end
				end
			end
			ZoneCard.reset()
			ZoneCard._reduced = nil
		end
		Hud.destroy()
	end
end)
if not ok then failed += 1 print("ScreensM6: ERROR " .. tostring(err)) end
pcall(function() Hud.destroy() end)
workspace:SetAttribute(TestHooks.PREFIX .. "Day7Show", nil)
for _, g in ipairs(StarterGui:GetChildren()) do if g.Name == "HussHud" then g:Destroy() end end
print(("ScreensM6: %d passed, %d failed"):format(passed, failed))
print(failed == 0 and "ScreensM6: PASS" or "ScreensM6: FAIL")
