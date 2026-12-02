if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- REL-HUD-3 Run Speed chip check (gui-designer, gui-speed-button). Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/SpeedChip.lua")
-- At 640x300, 874x402 (simulated notch: Kit.testInsets 62 left / 62 right / 21 bottom), 1024x768 and 1280x720 builds the HUD with every slot
-- stand-in (shop, upgrades, pets | rewards, rebirth, settings | sell + drop) and measures the SPEED chip: exists, inside the safe area, 44 px
-- touch floor, overlaps nothing, no other tile moved or wrapped against the same HUD with the chip hidden (Run Speed maxed), the badge rule,
-- hidden at max, hidden in a fight, the press opens Upgrades with the Run Speed row inside the visible list, the gamepad chain.
-- Prints INFO lines with the measured room. Removes what it built; never touches a profile (edit mode, stand-in payloads only).
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Counters = require(Ui.Counters)
local Toasts = require(Ui.Toasts)
local Upgrades = require(Ui.Upgrades)
local Alerts = require(Ui.Alerts)
local Config = require(ReplicatedStorage.Shared.Config)
local Skin = require(ReplicatedStorage.Shared.Skin)

local VPS = {
	{ name = "small phone 640x300", vp = Vector2.new(640, 300), mouse = false },
	{ name = "iPhone usable 750x381 notch", vp = Vector2.new(750, 381), mouse = false, insets = { left = 62, right = 62, top = 0, bottom = 21 } },
	{ name = "iPhone 874x402 notch", vp = Vector2.new(874, 402), mouse = false, insets = { left = 62, right = 62, top = 0, bottom = 21 } },
	{ name = "tablet 1024x768", vp = Vector2.new(1024, 768), mouse = false },
	{ name = "desktop 1280x720", vp = Vector2.new(1280, 720), mouse = true },
}
local passed, failed = 0, 0
local lines = {}
local function check(ok, what, detail)
	if ok then
		passed += 1
	else
		failed += 1
		local l = ("FAIL %s%s"):format(what, detail and (" [" .. detail .. "]") or "")
		print("SpeedChip: " .. l)
		table.insert(lines, l)
	end
end
local function info(s)
	print("SpeedChip: INFO " .. s)
	table.insert(lines, "INFO " .. s)
end
local function rect(root, obj)
	local p = obj.AbsolutePosition - root.AbsolutePosition
	return { x0 = p.X, y0 = p.Y, x1 = p.X + obj.AbsoluteSize.X, y1 = p.Y + obj.AbsoluteSize.Y }
end
local function overlap(a, b)
	return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5
end
local function fmt(r)
	return ("x %.0f..%.0f y %.0f..%.0f"):format(r.x0, r.x1, r.y0, r.y1)
end
local function noop() end

local WALK_MAX = Config.Training.TRACKS.walk.max
local CARRY_MAX = Config.Training.TRACKS.carry.max
local function levels(walk, carry)
	local t = {}
	for _, k in ipairs({ "walk", "carry", "focus", "hearts", "mult", "cash", "vault" }) do
		t[k] = if k == "walk" then walk elseif k == "carry" then (carry or 1) else 1
	end
	return t
end
local function nextOf(lv)
	local t = {}
	for k, l in pairs(lv) do
		local c = Config.Training.cost(k, l)
		if c then
			t[k] = c
		end
	end
	return t
end
local function feed(cash, walk, hidden, carry)
	local lv = levels(walk, carry)
	Counters.setCash(cash)
	Upgrades.onProfile({ cash = cash })
	Upgrades.onBagState({ tier = 1, strengthLevel = 1, speedLevel = 1, nextStrengthCost = Config.Bag.nextStrengthCost(1), nextSpeedCost = Config.Bag.nextSpeedCost(1) })
	Upgrades.onState({ levels = lv, next = nextOf(lv), hidden = hidden or {}, affordable = true })
end

local started = false
local function setup(v)
	Kit.testInsets = v.insets
	Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
	local root = Hud.root()
	Toasts.build(root)
	Hud.tile("shop", Skin.Names.ui.tiles.shop, 1, noop)
	Hud.tile("rebirth", Skin.Names.ui.tiles.rebirth, 2, noop)
	Hud.tile("settings", Skin.Names.ui.tiles.settings, 3, noop)
	Hud.tile("sell", "SELL", 6, noop)
	Hud.tile("drop", "DROP", 7, noop)
	if not started then
		started = true
		Upgrades.start({}) -- builds the modal, registers Hud.onOpen("speed"), the tileAdded listener
	else
		Upgrades.build()
		Upgrades.syncSpeedChip(true)
	end
	Upgrades._noGamepad = true
	Upgrades._sender = noop
	return root
end

local function tileRects(root)
	local out = {}
	for _, d in ipairs(root:GetDescendants()) do
		if d.Name:sub(1, 5) == "Tile_" and d:IsA("GuiObject") and d.Parent and d.Parent.Name:sub(1, 5) ~= "Tile_" then
			out[d.Name] = { r = rect(root, d), vis = d.Visible, parent = d.Parent.Name }
		end
	end
	return out
end

local function walkOnce(v)
	local tag = v.name
	local root = setup(v)
	local s = Kit.scale()
	task.wait(2.4) -- the tiles' stagger window
	-- BEFORE: the chip hidden (Run Speed and Carry Speed both maxed)
	feed(5000, WALK_MAX, nil, CARRY_MAX)
	task.wait(0.3)
	local before = tileRects(root)
	local chipBefore = root:FindFirstChild("Tile_speed", true)
	check(chipBefore ~= nil and chipBefore.Visible == false, tag .. ": the chip is hidden when Run Speed and Carry Speed are both maxed")
	-- AFTER: Run Speed level 1, cash for the first level
	feed(Config.Training.cost("walk", 1) + 700, 1)
	task.wait(0.4)
	local after = tileRects(root)
	local chip = root:FindFirstChild("Tile_speed", true)
	check(chip ~= nil and chip.Visible and chip.Parent.Visible, tag .. ": the chip shows with Run Speed not maxed")
	if not chip then
		Hud.destroy()
		return
	end
	local cr = rect(root, chip)
	local W, H = v.vp.X, v.vp.Y
	local ins = v.insets or { left = 0, right = 0, top = 0, bottom = 0 }
	local topBar = game:GetService("GuiService").TopbarInset.Max.Y
	check(cr.x0 >= ins.left - 0.5 and cr.x1 <= W - ins.right + 0.5 and cr.y0 >= topBar - 0.5 and cr.y1 <= H - ins.bottom + 0.5, tag .. ": the chip is inside the safe area", fmt(cr))
	local face = chip:FindFirstChild("Face", true)
	local fr = face and rect(root, face) or cr
	check(fr.x1 - fr.x0 >= 43.5 and fr.y1 - fr.y0 >= 43.5, tag .. ": touch target >= 44 px", ("%.1f x %.1f"):format(fr.x1 - fr.x0, fr.y1 - fr.y0))
	-- label fits and is the same size as the UPGRADES label
	local lab, upLab = nil, nil
	for _, d in ipairs(chip:GetDescendants()) do
		if d:IsA("TextLabel") and d.Text ~= "" then
			lab = d
		end
	end
	local up = root:FindFirstChild("Tile_upgrades", true)
	for _, d in ipairs(up:GetDescendants()) do
		if d:IsA("TextLabel") and d.Text ~= "" then
			upLab = d
		end
	end
	check(lab ~= nil and lab.Text == Skin.Names.ui.tiles.speed, tag .. ": the label is the skin's word", lab and lab.Text or "none")
	check(lab ~= nil and lab.TextBounds.X <= lab.AbsoluteSize.X + 1.5, tag .. ": the label fits", lab and ("%.0f > %.0f"):format(lab.TextBounds.X, lab.AbsoluteSize.X) or "")
	check(lab ~= nil and upLab ~= nil and math.abs(lab.TextSize * s - upLab.TextSize * s) < 0.6, tag .. ": the label is as big as the UPGRADES label")
	-- overlaps: every other visible tile, counters, save chip, Huss button and band, jump and thumb keep-outs, event slot
	local others = {}
	for name, t in pairs(after) do
		if name ~= "Tile_speed" and t.vis then
			others[name] = t.r
		end
	end
	local cp = Counters.parts()
	if cp then
		others.powerPlate = rect(root, cp.powerPlate)
		others.cashPlate = rect(root, cp.cashPlate)
	end
	local hp = Hud.huss.parts()
	local hr = rect(root, hp.hit)
	others.hussBand = { x0 = hr.x0 - Skin.Tokens.ui.bandThickPx * s, y0 = hr.y0 - Skin.Tokens.ui.bandThickPx * s, x1 = hr.x1 + Skin.Tokens.ui.bandThickPx * s, y1 = hr.y1 + Skin.Tokens.ui.bandThickPx * s }
	local ko = Kit.keepOut(Vector2.new(W / s, H / s))
	if not v.mouse then
		others.jump = { x0 = ko.jump.x0 * s, y0 = ko.jump.y0 * s, x1 = ko.jump.x1 * s, y1 = ko.jump.y1 * s }
		others.thumb = { x0 = ko.thumb.x0 * s, y0 = ko.thumb.y0 * s, x1 = ko.thumb.x1 * s, y1 = ko.thumb.y1 * s }
	end
	local ev = Hud.eventSlot()
	if ev then
		others.eventSlot = rect(root, ev)
	end
	if Hud._chip and Hud._chip.chip and Hud._chip.chip.Visible then
		others.playtimeChip = rect(root, Hud._chip.chip)
	end
	local clean, hit = true, ""
	for name, r in pairs(others) do
		if overlap(cr, r) then
			clean = false
			hit ..= name .. " " .. fmt(r) .. "; "
		end
	end
	check(clean, tag .. ": the chip overlaps nothing (tiles, counters, Huss button, jump, thumb zone, event slot)", fmt(cr) .. " hits " .. hit)
	-- no existing tile moved or wrapped against the chip-hidden layout
	local moved = ""
	for name, t in pairs(before) do
		local a = after[name]
		if name ~= "Tile_speed" and (not a or a.vis ~= t.vis or math.abs(a.r.x0 - t.r.x0) > 0.5 or math.abs(a.r.y0 - t.r.y0) > 0.5 or math.abs(a.r.x1 - t.r.x1) > 0.5 or math.abs(a.r.y1 - t.r.y1) > 0.5) then
			moved ..= name .. " "
		end
	end
	check(moved == "", tag .. ": no existing tile moved or resized against the same HUD with the chip hidden", moved)
	-- columns: how many distinct x columns each side has (measured, reported)
	local function cols(side)
		local xs, n = {}, 0
		for name, t in pairs(after) do
			if t.vis and t.parent == side and not xs[math.floor(t.r.x0 + 0.5)] then
				xs[math.floor(t.r.x0 + 0.5)] = true
				n += 1
			end
		end
		return n
	end
	-- free room: left block right edge -> chip, and what is next to the chip's right edge
	local leftEdge, rowTiles = 0, ""
	for name, t in pairs(after) do
		if t.vis and t.parent == "Tiles" then
			leftEdge = math.max(leftEdge, t.r.x1)
		end
	end
	local nearestRight, nearestName = math.huge, "none"
	for name, r in pairs(others) do
		if r.x0 >= cr.x1 - 0.5 and r.y0 < cr.y1 and r.y1 > cr.y0 and r.x0 - cr.x1 < nearestRight then
			nearestRight, nearestName = r.x0 - cr.x1, name
		end
	end
	local thumbGap = if v.mouse then "n/a (no thumb zone)" else ("%.0f px above thumb zone (zone top y %.0f, chip bottom y %.0f; zone ends x %.0f)"):format(others.thumb.y0 - cr.y1, others.thumb.y0, cr.y1, others.thumb.x1)
	info(("%s: chip %.0f x %.0f px at %s; left block ends x %.0f; next thing to its right on the same rows: %s at %.0f px; %s; left columns %d, right columns %d (rewards/rebirth/settings), Sell row cols %d"):format(tag, cr.x1 - cr.x0, cr.y1 - cr.y0, fmt(cr), leftEdge, nearestName, nearestRight, thumbGap, cols("Tiles"), cols("TilesR"), cols("TilesS")))
	-- badge rule
	check(Alerts.active("speed") == true and chip:FindFirstChild("Badge", true) ~= nil, tag .. ": affordable: the '!' badge shows")
	feed(Config.Training.cost("walk", 1) - 1, 1)
	task.wait(0.6)
	check(Alerts.active("speed") == false and chip:FindFirstChild("Badge", true) == nil, tag .. ": one short of the price: no badge")
	feed(Config.Training.cost("walk", 1), 1)
	task.wait(0.3)
	check(Alerts.active("speed") == true, tag .. ": exactly the price: the badge shows")
	feed(5000, 1, { walk = true })
	task.wait(0.2)
	check(chip.Visible == true and Upgrades.chipTrack() == "carry", tag .. ": Run Speed hidden by the server: the chip points at Carry Speed")
	feed(5000, 1, { walk = true, carry = true })
	task.wait(0.2)
	check(chip.Visible == false, tag .. ": both tracks hidden by the server: hidden")
	feed(1e12, WALK_MAX - 1)
	task.wait(0.2)
	check(chip.Visible == true and Alerts.active("speed") == true, tag .. ": one level from max still shows (with the badge)")
	feed(5000, WALK_MAX, nil, CARRY_MAX)
	task.wait(0.2)
	check(chip.Visible == false and Alerts.active("speed") == false, tag .. ": both maxed: hidden, no badge")
	feed(Config.Training.cost("walk", 1) + 700, 1)
	task.wait(0.3)
	-- fight rule
	Hud.fight.show({ creatureId = "z1_t1", band = "hard", health = 150, maxHealth = 250, hearts = 3, bossName = Skin.Names.creatures.z1_t1, tierWord = Skin.Names.tiers[1] })
	task.wait(0.2)
	check(chip.Visible == false or not chip.Parent.Visible, tag .. ": hidden in a fight like the other tiles")
	Hud.fight.hide()
	task.wait(0.3)
	check(chip.Visible == true, tag .. ": back after the fight")
	-- CARRY SPEED while carrying (the manager: "make it say 'carry speed' when the person is carrying")
	do
		local function faceWord()
			return chip:FindFirstChild("Label")
		end
		local function iconsShown()
			local run, car = chip:FindFirstChild("Icon", true), chip:FindFirstChild("Icon_fastCarry", true)
			return run and run.Visible, car and car.Visible
		end
		local walkC, carryC = Config.Training.cost("walk", 1), Config.Training.cost("carry", 1)
		feed(walkC + carryC + 1000, 1)
		task.wait(0.3)
		local rest = rect(root, chip)
		local runShows = iconsShown()
		check(faceWord().Text == Skin.Names.ui.tiles.speed and runShows == true and Upgrades.chipTrack() == "walk", tag .. ": not carrying: SPEED with the run shoe, points at Run Speed")
		Upgrades._carryingFn = function() return true end
		Upgrades.syncSpeedChip()
		task.wait(0.4)
		local rr1 = rect(root, chip)
		local a, b = iconsShown()
		check(faceWord().Text == Skin.Names.ui.tiles.carry and a == false and b == true and Upgrades.chipTrack() == "carry", tag .. ": carrying: CARRY SPEED with the fast-carry icon, points at Carry Speed", faceWord().Text)
		check(math.abs(rr1.x0 - rest.x0) < 0.5 and math.abs(rr1.y0 - rest.y0) < 0.5 and math.abs(rr1.x1 - rest.x1) < 0.5 and math.abs(rr1.y1 - rest.y1) < 0.5, tag .. ": the label switch does not move or resize the chip", fmt(rest) .. " -> " .. fmt(rr1))
		local cl = faceWord()
		check(cl.TextBounds.X <= cl.AbsoluteSize.X + 1.5, tag .. ": CARRY SPEED fits the chip", ("%.0f > %.0f"):format(cl.TextBounds.X, cl.AbsoluteSize.X))
		local fr1 = chip:FindFirstChild("Face", true) and rect(root, chip:FindFirstChild("Face", true)) or rr1
		check(fr1.x1 - fr1.x0 >= 43.5 and fr1.y1 - fr1.y0 >= 43.5, tag .. ": carrying: touch target >= 44 px")
		-- nothing collides while carrying: the Sell and DROP row is on (stand-ins), plus everything the chip avoided before
		local hits = ""
		for name, r in pairs(others) do
			if overlap(rr1, r) then
				hits ..= name .. " "
			end
		end
		check(hits == "", tag .. ": carrying (Sell and DROP row showing): the wider chip overlaps nothing", fmt(rr1) .. " hits " .. hits)
		local sellR, dropR = rect(root, root:FindFirstChild("Tile_sell", true)), rect(root, root:FindFirstChild("Tile_drop", true))
		info(("%s: carrying: chip x %.0f..%.0f (%.0f wide); Sell/DROP row starts at x %.0f; gap %.0f px; Huss band starts at x %.0f"):format(tag, rr1.x0, rr1.x1, rr1.x1 - rr1.x0, math.min(sellR.x0, dropR.x0), math.min(sellR.x0, dropR.x0) - rr1.x1, others.hussBand.x0))
		-- badge follows the CARRY track while carrying (cash around both first-level prices)
		local okBadge = true
		local why = ""
		for _, cash in ipairs({ carryC - 1, carryC, walkC - 1, walkC, math.max(walkC, carryC) + 5 }) do
			feed(cash, 1)
			task.wait(0.25)
			local want = cash >= carryC
			if Alerts.active("speed") ~= want then
				okBadge, why = false, why .. ("cash %d wants %s; "):format(cash, tostring(want))
			end
		end
		check(okBadge, tag .. ": carrying: the '!' follows whether the next Carry Speed level is affordable (carry $" .. carryC .. ", run $" .. walkC .. ")", why)
		feed(5000, 1)
		-- Fast Carry pass owner: Carry Speed is hidden by the server: the chip stays the Run Speed button while carrying
		feed(5000, 1, { carry = true })
		task.wait(0.3)
		check(faceWord().Text == Skin.Names.ui.tiles.speed and Upgrades.chipTrack() == "walk" and chip.Visible, tag .. ": carrying, Carry Speed hidden (pass owner): stays the Run Speed button")
		Upgrades.parts().state.focused = nil
		Hud.open("speed")
		task.wait(0.9)
		check(Upgrades.parts().rows.walk ~= nil and Upgrades.parts().state.focused == "walk", tag .. ": pass owner carrying: the press opens at Run Speed")
		Upgrades.close()
		task.wait(0.4)
		-- Carry Speed maxed while carrying: back to Run Speed; both maxed: hidden
		feed(5000, 1, nil, CARRY_MAX)
		task.wait(0.3)
		check(faceWord().Text == Skin.Names.ui.tiles.speed and Upgrades.chipTrack() == "walk" and chip.Visible, tag .. ": carrying, Carry Speed maxed: back to the Run Speed button")
		feed(5000, WALK_MAX, nil, CARRY_MAX)
		task.wait(0.3)
		check(chip.Visible == false and Upgrades.chipTrack() == nil, tag .. ": carrying, both maxed: hidden")
		feed(5000, WALK_MAX, nil, 1)
		task.wait(0.3)
		check(chip.Visible and Upgrades.chipTrack() == "carry", tag .. ": carrying, Run Speed maxed: CARRY SPEED")
		Upgrades._carryingFn = function() return false end
		Upgrades.syncSpeedChip()
		task.wait(0.3)
		check(chip.Visible and Upgrades.chipTrack() == "carry" and faceWord().Text == Skin.Names.ui.tiles.carry, tag .. ": not carrying, Run Speed maxed, Carry Speed open: the button stays, pointing at Carry Speed")
		-- press while carrying opens at the Carry Speed row
		feed(5000, 1, nil, 1)
		Upgrades._carryingFn = function() return true end
		Upgrades.syncSpeedChip()
		task.wait(0.3)
		Kit.forceMotion(true)
		Upgrades.parts().state.focused = nil
		Hud.open("speed")
		task.wait(0.9)
		local pp = Upgrades.parts()
		local cl2, crow = pp.list, pp.rows and pp.rows.carry
		if cl2 and crow then
			local lr, rr = rect(root, cl2), rect(root, crow.row)
			check(rr.y0 >= lr.y0 - 0.5 and rr.y1 <= lr.y1 + 0.5 and pp.state.focused == "carry", tag .. ": carrying: the press opens with the Carry Speed row fully inside the visible list", ("row y %.0f..%.0f, list y %.0f..%.0f"):format(rr.y0, rr.y1, lr.y0, lr.y1))
			check(Kit.attentionOwner() == crow.block, tag .. ": carrying: the Carry Speed row's block holds the attention cue")
		else
			check(false, tag .. ": carrying: Upgrades parts after the press")
		end
		Kit.forceMotion(false)
		Upgrades.close()
		task.wait(0.4)
		Upgrades._carryingFn = nil
		feed(Config.Training.cost("walk", 1) + 700, 1)
		Upgrades.syncSpeedChip()
		task.wait(0.3)
	end
	-- gamepad chain
	Hud.linkPad()
	local upFace = up:FindFirstChild("Face", true)
	check(upFace and upFace.NextSelectionRight == face and face.NextSelectionLeft == upFace, tag .. ": gamepad: D-pad right from UPGRADES reaches the chip, left returns")
	local seen, queue = {}, {}
	local first = nil
	for _, t in ipairs({ "shop" }) do
		first = root:FindFirstChild("Tile_" .. t, true)
		first = first and first:FindFirstChild("Face", true)
	end
	table.insert(queue, first)
	while #queue > 0 do
		local f = table.remove(queue)
		if f and not seen[f] then
			seen[f] = true
			for _, p in ipairs({ "NextSelectionUp", "NextSelectionDown", "NextSelectionLeft", "NextSelectionRight" }) do
				table.insert(queue, f[p])
			end
		end
	end
	check(seen[face] == true, tag .. ": gamepad: the chip is reachable by D-pad from the first slot (L1 menu chain)")
	local allReach = true
	for name, t in pairs(after) do
		local f = root:FindFirstChild(name, true)
		f = f and f:FindFirstChild("Face", true)
		if t.vis and f and not seen[f] then
			allReach = false
		end
	end
	check(allReach, tag .. ": gamepad: every visible slot is still reachable")
	-- the press: opens Upgrades at the Run Speed row
	Kit.forceMotion(true) -- edit mode has no motion unless a check asks (the cue is a Kit.attention tween)
	Hud.open("speed")
	task.wait(0.9)
	local mf = Hud.layer():FindFirstChild("Modal_Upgrades")
	check(mf ~= nil and mf.Visible and Upgrades.isOpen(), tag .. ": the chip opens the Upgrades screen")
	local parts = Upgrades.parts()
	local list, row = parts.list, parts.rows and parts.rows.walk
	if list and row then
		local lr, rr = rect(root, list), rect(root, row.row)
		check(rr.y0 >= lr.y0 - 0.5 and rr.y1 <= lr.y1 + 0.5, tag .. ": the Run Speed row is fully inside the visible list", ("row y %.0f..%.0f, list y %.0f..%.0f (canvas %.0f of %.0f)"):format(rr.y0, rr.y1, lr.y0, lr.y1, list.CanvasPosition.Y, list.AbsoluteCanvasSize.Y))
		check(rr.y0 - lr.y0 < (lr.y1 - lr.y0) * 0.6, tag .. ": the row sits in the upper part of the list", ("%.0f px from the top of a %.0f px list"):format(rr.y0 - lr.y0, lr.y1 - lr.y0))
		local strip = list:FindFirstChild("Section_move") or list:FindFirstChildWhichIsA("Frame")
		local mv = list:FindFirstChild("Section_" .. (Upgrades.SECTIONS[2] and Upgrades.SECTIONS[2].key or "move"))
		for _, sec in ipairs(Upgrades.SECTIONS) do
			if sec.tracks.walk then
				mv = list:FindFirstChild("Section_" .. sec.key)
			end
		end
		if mv then
			local sr = rect(root, mv)
			info(("%s: the MOVE strip %s in the list (strip y %.0f..%.0f, list y %.0f..%.0f)"):format(tag, if sr.y0 >= lr.y0 - 0.5 then "is visible" else "is scrolled just above", sr.y0, sr.y1, lr.y0, lr.y1))
		end
		check(Kit.attentionOwner() == row.block, tag .. ": the row's block holds the attention cue")
		task.wait(1.4)
		check(Kit.attentionOwner() ~= row.block, tag .. ": the cue is over after 1 to 2 seconds")
		check(Upgrades.opens ~= nil, tag .. ": open counted")
	else
		check(false, tag .. ": Upgrades parts after the chip's open", tostring(list) .. " " .. tostring(row))
	end
	Kit.forceMotion(false)
	Upgrades.close()
	task.wait(0.5)
	Hud.open("upgrades")
	task.wait(0.8)
	local p2 = Upgrades.parts()
	check(p2.list ~= nil and p2.list.CanvasPosition.Y < 1, tag .. ": the UPGRADES tile still opens at the top", p2.list and ("%.0f"):format(p2.list.CanvasPosition.Y) or "no list")
	Upgrades.close()
	task.wait(0.4)
	Hud.destroy()
	Kit.testInsets = nil
end

local ok, err = pcall(function()
	for _, g in ipairs(StarterGui:GetChildren()) do
		if g.Name == "HussHud" then
			g:Destroy()
		end
	end
	for _, v in ipairs(VPS) do
		walkOnce(v)
	end
end)
Kit.testInsets = nil
pcall(function()
	Hud.destroy()
end)
Upgrades._sender = nil
Upgrades._carryingFn = nil
if not ok then
	check(false, "script error", tostring(err))
end
table.insert(lines, ("%d passed, %d failed"):format(passed, failed))
local old = game:GetService("ServerStorage"):FindFirstChild("SpeedChipResult")
if old then old:Destroy() end
local sv = Instance.new("StringValue")
sv.Name = "SpeedChipResult"
sv.Value = table.concat(lines, " | ")
sv.Parent = game:GetService("ServerStorage")
print(("SpeedChip: %d passed, %d failed"):format(passed, failed))
print(failed == 0 and "PASS SpeedChip" or "FAIL SpeedChip")
