if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M7 W2 (gui-designer B): the pet tiles, the bonus chips and the giant's BEATEN button (m7-spec 7.2, 7.3, 1.6 item 7; contract sections 1, 4, 7).
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensM7Pets.lua")     (edit mode, studio lock held, after a sync)
-- Driven with the check seams (PetTile._on / BonusChips._on / _owned, FightOverlay._giantOn / _giantRange, EventChip._now) so no server is needed.
-- At 874x402, 640x300, tablet 1024x768 and desktop 1280x720 (mouse) it builds the HUD and checks:
--   P1 flags off: no tile, no chip, no outline, no tick, the giant's word never replaced: the released look
--   P2 offlineCapped tile in "While you were away": the true time, the free route FIRST and at least as large as the pet row, 44 px targets, 14 px
--      text, clear of COLLECT; owned = no tile; the pet row opens that pet's card STACKED over the open panel (COLLECT still there), reports
--      Shop.OfferSeen { key, offer }, and a BUY on that card carries the offer; the free route presses COLLECT first, then opens the upgrade
--   P3 Vault Hamster line "Vault Hamster: +$12,400" for owners only, big the first time then small
--   P4 fightLost tile under the loss toast: free route first, leaves after LOSS_LIFE_S, a new fight clears it, hearts of an owner draw no tile
--   P5 Heart Hedgehog: the two extra hearts carry the gold outline and the "+2" chip (owners only, big then small), gone from the chip after its moment
--   P6 Zen Panda: a tick on each edge of the zone without the pet and the extra width in a lighter shade (owners only)
--   P7 BEATEN: "BEATEN." / "Next in 51:40" over the Huss button while the giant is in range and this hour is won; not for another hour, out of range
--      or flags off
--   P8 look: stud audit, no text under 14 px on screen, touch targets 44 px, no string cut, every rect inside the screen
-- Leaves nothing behind (HUD destroyed, seams cleared). Strings missing from the skin (Names applied by gui-designer A) are filled for the run and removed.
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Toasts = require(Ui.Toasts)
local Offline = require(Ui.Offline)
local Pets = require(Ui.Pets)
local PetTile = require(Ui.PetTile)
local BonusChips = require(Ui.BonusChips)
local HussBar = require(Ui.HussBar)
local HussButton = require(Ui.HussButton)
local FightOverlay = require(Ui.FightOverlay)
local EventChip = require(Ui.EventChip)
local Skin = require(ReplicatedStorage.Shared.Skin)
local Config = require(ReplicatedStorage.Shared.Config)
local N, C = Skin.Names, Skin.Tokens.colors

local VPS = {
	{ name = "phone 874x402", vp = Vector2.new(874, 402), mouse = false },
	{ name = "small phone 640x300", vp = Vector2.new(640, 300), mouse = false },
	{ name = "tablet 1024x768", vp = Vector2.new(1024, 768), mouse = false },
	{ name = "desktop 1280x720", vp = Vector2.new(1280, 720), mouse = true },
}

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then
		passed += 1
	else
		failed += 1
		print(("ScreensM7Pets: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or ""))
	end
end

-- the skin's lines, filled in for the run when gui-designer A has not applied them yet (and removed after)
local filled = {}
local function fillName(tbl, key, value)
	if tbl[key] == nil then
		tbl[key] = value
		table.insert(filled, function() tbl[key] = nil end)
	end
end
fillName(N.ui, "petTile", {
	fightLost = { say = "2 more hearts would help.", free = "Extra Hearts upgrade: {price}", pet = "Heart Hedgehog: +2 hearts in every fight." },
	offlineCapped = { say = "Your pads were full for {t}.", free = "Pad Vault upgrade: {price}", pet = "Vault Hamster: pads hold 4 hours more." },
})
fillName(N.ui, "bonusChips", { hearts = "+{n}", vault = "Vault Hamster: +{cash}", mole = "x2", pig = "x2", duck = "FULL SPEED", badger = "x1.5" })
fillName(N.ui, "giantBeaten", "BEATEN. Next in {time}")

local function rect(root, o)
	local s = Kit.scale()
	local p, a = o.AbsolutePosition - root.AbsolutePosition, o.AbsoluteSize
	return { x0 = p.X / s, y0 = p.Y / s, x1 = (p.X + a.X) / s, y1 = (p.Y + a.Y) / s }
end
local function overlap(a, b)
	return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5
end
local function fmt(r) return ("(%.0f,%.0f)-(%.0f,%.0f)"):format(r.x0, r.y0, r.x1, r.y1) end

local function auditTree(tag, tree, touch, leaf)
	local a = Kit.studAudit(tree, true)
	check((leaf or a.checked > 0) and #a.flat == 0, tag .. ": P8 every surface carries the stud tile (" .. a.studded .. " of " .. a.checked .. ")", a.flat[1])
	check(#a.weak == 0, tag .. ": P8 every tile is visible", a.weak[1])
	check(#(a.underText or {}) + #(a.layoutSkipped or {}) == 0, tag .. ": P8 every glyph straight on the studs and readable", (a.underText or {})[1] or (a.layoutSkipped or {})[1])
	local au = Kit.audit(tree)
	check(#au.smallText == 0, tag .. ": P8 no text under 14 px on screen (" .. au.texts .. " looked at)", au.smallText[1] and (au.smallText[1].name .. (" %.1f px"):format(au.smallText[1].px)))
	if touch then
		check(#au.smallTarget == 0, tag .. ": P8 every touch target 44 px (" .. au.targets .. ")", au.smallTarget[1] and (au.smallTarget[1].name .. (" %.0fx%.0f"):format(au.smallTarget[1].w, au.smallTarget[1].h)))
	end
	local fit = Kit.textAudit(tree)
	check(#fit.cut == 0, tag .. ": P8 no string cut", fit.cut[1] and (fit.cut[1].name .. " " .. fit.cut[1].text))
end

local function setup(v)
	Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
	local root = Hud.root()
	Toasts.build(root)
	for i, n in ipairs({ "shop", "upgrades", "pets", "rewards", "rebirth", "settings", "bag" }) do
		Hud.tile(n, N.ui.tiles[n], i, function() end)
	end
	Hud.huss.setMode("fight")
	Offline.build()
	Pets.build()
	task.wait()
	return root
end

for _, g in ipairs(StarterGui:GetChildren()) do
	if g.Name == "HussHud" then g:Destroy() end
end

local sent = {}
local function reset()
	PetTile._on, BonusChips._on, BonusChips._owned = nil, nil, nil
	FightOverlay._giantOn, FightOverlay._giantRange, FightOverlay._motion = nil, nil, nil
	EventChip._now, EventChip._wonHour, EventChip._calendarOn, EventChip._bossHoursOn = nil, nil, nil, nil
	PetTile._sendFn = function(p) table.insert(sent, p) end
	BonusChips.reset()
	Pets.reset()
end
local realOpenFree = PetTile.openFree

local ok, err = pcall(function()
	for _, v in ipairs(VPS) do
		local tag = v.name
		local touch = not v.mouse
		reset()
		local root = setup(v)
		local rootW, rootH = root.AbsoluteSize.X / Kit.scale(), root.AbsoluteSize.Y / Kit.scale()
		local summary = { seconds = 21600, total = 12500, vaultCash = 12400, cappedS = 12000, offer = "offlineCapped" }
		local function body() return Hud.openPanels()[1] end
		local function closeAll()
			Offline.onResult({ ok = true, amount = 0 })
			Pets.close()
			task.wait()
		end

		-- P1 flags off ---------------------------------------------------------------------------------------------------------------------
		PetTile._on, BonusChips._on, FightOverlay._giantOn = false, false, false
		Offline.show(summary)
		task.wait()
		check(root:FindFirstChild("PetTile_offlineCapped", true) == nil, tag .. ": P1 flag off: no offlineCapped tile")
		check(root:FindFirstChild("BonusChip", true) == nil, tag .. ": P1 flag off: no Vault Hamster line")
		closeAll()
		check(PetTile.build(root, "fightLost", { width = 260 }) == nil, tag .. ": P1 flag off: PetTile.build makes nothing")
		BonusChips._owned = { pet_guard = true, pet_focus = true, pet_vault = true }
		Hud.fight.show({ creatureId = "z2_t3", band = "hard", health = 100, maxHealth = 100, hearts = 5 })
		check(root:FindFirstChild("BonusMark", true) == nil and root:FindFirstChild("BonusChip", true) == nil, tag .. ": P1 flag off: no outline and no +2 on the hearts")
		HussButton.setZone(Config.Punch.zone(25, 0, 1))
		local bar = HussBar.parts()
		check(not bar.tickHi.Visible and not bar.zenHi.Visible, tag .. ": P1 flag off: no Zen tick and no lighter band")
		FightOverlay._giantRange = true
		check(FightOverlay.beatenText() == nil, tag .. ": P1 flag off: no BEATEN text")
		Hud.fight.hide()
		reset()

		-- P2 offlineCapped tile ------------------------------------------------------------------------------------------------------------
		PetTile._on, BonusChips._on = true, true
		Offline.show(summary)
		task.wait(0.1)
		local tile = root:FindFirstChild("PetTile_offlineCapped", true)
		check(tile ~= nil, tag .. ": P2 the tile is in the open panel")
		if tile then
			local say = tile:FindFirstChild("Say")
			check(say and string.find(say.Text, "3 h 20 min", 1, true) ~= nil, tag .. ": P2 the true time is said (12,000 s = 3 h 20 min)", say and say.Text)
			local free, pet = tile:FindFirstChild("FreeRoute"), tile:FindFirstChild("PetOffer")
			check(free ~= nil and pet ~= nil, tag .. ": P2 a free route and a pet offer")
			if free and pet then
				local fr, pr, tr = rect(root, free), rect(root, pet), rect(root, tile)
				check(fr.y1 <= pr.y0 + 0.5 or fr.x1 <= pr.x0 + 0.5, tag .. ": P2 the free route is listed first (above, or beside it on its left)", fmt(fr) .. " " .. fmt(pr))
				check((fr.y1 - fr.y0) >= (pr.y1 - pr.y0) - 0.5 and (fr.x1 - fr.x0) >= (pr.x1 - pr.x0) - 0.5, tag .. ": P2 the free route is at least as large as the pet row", fmt(fr) .. " " .. fmt(pr))
				check(string.find(free.Face.Label.Text, "Pad Vault upgrade: $", 1, true) ~= nil, tag .. ": P2 the free route shows the track's real price", free.Face.Label.Text)
				check(string.find(pet.Face.Label.Text, "Vault Hamster", 1, true) ~= nil, tag .. ": P2 the pet row names the pet", pet.Face.Label.Text)
				local collect = root:FindFirstChild("Collect", true)
				check(collect ~= nil and not overlap(tr, rect(root, collect)), tag .. ": P2 the tile is clear of COLLECT", collect and (fmt(tr) .. " " .. fmt(rect(root, collect))))
				local panel = body() and body().panel
				if panel then
					local pr2 = rect(root, panel)
					check(tr.x0 >= pr2.x0 - 0.5 and tr.x1 <= pr2.x1 + 0.5 and tr.y0 >= pr2.y0 - 0.5 and tr.y1 <= pr2.y1 + 0.5 or panel:FindFirstChildWhichIsA("ScrollingFrame", true) ~= nil, tag .. ": P2 the tile is inside the panel (or the panel scrolls)", fmt(tr) .. " " .. fmt(pr2))
				end
			end
			auditTree(tag .. " tile", tile, touch)
			-- the pet row: the card opens stacked over the open panel, the report goes out
			sent = {}
			PetTile.opened = 0
			check(PetTile.press(tile, "pet"), tag .. ": P2 the pet row is pressable")
			task.wait(0.2)
			check(Pets.isOpen() and Offline.isOpen(), tag .. ": P2 the card opens over the panel: both open (COLLECT is still there)")
			check(#sent >= 1 and sent[1].offer == "offlineCapped" and sent[1].key == "pass_pet_vault", tag .. ": P2 Shop.OfferSeen { key, offer } reported", sent[1] and (tostring(sent[1].key) .. " " .. tostring(sent[1].offer)))
			check(Pets.offerFor("pet_vault") == "offlineCapped" and Pets.offerFor("pet_guard") == nil, tag .. ": P2 a BUY on that pet's card carries the offer, another pet's does not")
			local gotKey, gotOffer
			Pets._setBuyFn(function(k, o) gotKey, gotOffer = k, o return true end)
			Pets.buy("pet_vault")
			check(gotKey == "pass_pet_vault" and gotOffer == "offlineCapped", tag .. ": P2 Pets.buy hands the shop's buy the offer", tostring(gotOffer))
			Pets._setBuyFn(nil)
			Pets.close()
			task.wait(0.15)
			check(Offline.isOpen(), tag .. ": P2 closing the card leaves the panel open")
			-- the free route: COLLECT first, then the upgrade
			local opened
			PetTile.openFree = function(key) opened = key end
			local tile2 = root:FindFirstChild("PetTile_offlineCapped", true)
			check(tile2 ~= nil and PetTile.press(tile2, "free"), tag .. ": P2 the free route is pressable")
			Offline.onResult({ ok = true, amount = 12500 })
			task.wait(0.7)
			check(opened == "offlineCapped", tag .. ": P2 the free route collects first, then opens the upgrade", tostring(opened))
			PetTile.openFree = realOpenFree
		end
		closeAll()
		-- owned: no tile
		BonusChips._owned = { pet_vault = true }
		Offline.show(summary)
		task.wait(0.1)
		check(root:FindFirstChild("PetTile_offlineCapped", true) == nil, tag .. ": P2 the pet is owned: no tile")
		-- P3 the Vault Hamster line
		local chip = root:FindFirstChild("BonusChip", true)
		check(chip ~= nil and chip:FindFirstChild("Word") and chip.Word.Text == "Vault Hamster: +$12,400", tag .. ": P3 the Vault Hamster line reads the cash the hours held", chip and chip:FindFirstChild("Word") and chip.Word.Text)
		check(chip ~= nil and chip:GetAttribute("BonusSize") == "big", tag .. ": P3 large the first time in a session")
		if chip then
			local collect = root:FindFirstChild("Collect", true)
			check(collect ~= nil and not overlap(rect(root, chip), rect(root, collect)), tag .. ": P3 the line is clear of COLLECT")
			auditTree(tag .. " vault line", chip, touch, true)
		end
		closeAll()
		Offline.show(summary)
		task.wait(0.1)
		local chip2 = root:FindFirstChild("BonusChip", true)
		check(chip2 ~= nil and chip2:GetAttribute("BonusSize") == "small", tag .. ": P3 small after the first")
		closeAll()
		-- not owner: no line
		BonusChips._owned = {}
		Offline.show({ seconds = 21600, total = 12500, vaultCash = 12400 })
		task.wait(0.1)
		check(root:FindFirstChild("BonusChip", true) == nil, tag .. ": P3 not an owner: no Vault Hamster line")
		closeAll()
		-- the server's offer decides: no `offer` field, no tile
		Offline.show({ seconds = 21600, total = 12500, cappedS = 12000 })
		task.wait(0.1)
		check(root:FindFirstChild("PetTile_offlineCapped", true) == nil, tag .. ": P2 no `offer` from the server: no tile (the client never decides)")
		closeAll()

		-- P4 fightLost tile under the toast --------------------------------------------------------------------------------------------------
		reset()
		PetTile._on, BonusChips._on = true, true
		Toasts.show(N.ui.toasts.fightLost, "warn")
		PetTile.onFight({ state = "loss", offer = "fightLost" })
		task.wait(0.2)
		local lt = PetTile.state().lossTile
		check(lt ~= nil and (lt.Parent == Toasts.instance() or lt.Parent == root), tag .. ": P4 the loss tile sits in the toast stack (or, on a short screen, beside it at the root, clear of the Huss bar)")
		if lt then
			local free, pet = lt:FindFirstChild("FreeRoute"), lt:FindFirstChild("PetOffer")
			check(free ~= nil and pet ~= nil and (rect(root, free).y1 <= rect(root, pet).y0 + 0.5 or rect(root, free).x1 <= rect(root, pet).x0 + 0.5), tag .. ": P4 the free route (Extra Hearts) first, the pet under it")
			check(free ~= nil and string.find(free.Face.Label.Text, "Extra Hearts upgrade: $", 1, true) ~= nil, tag .. ": P4 the free route shows the real next price", free and free.Face.Label.Text)
			local say = lt:FindFirstChild("Say")
			check(say ~= nil and say.Text == "2 more hearts would help.", tag .. ": P4 one honest line", say and say.Text)
			local lr = rect(root, lt)
			check(lr.x0 >= 0 and lr.x1 <= rootW and lr.y1 <= rootH, tag .. ": P4 inside the screen", fmt(lr))
			local huss = rect(root, Hud.huss.instance())
			check(not overlap(lr, huss), tag .. ": P4 clear of the Huss button", fmt(lr) .. " " .. fmt(huss))
			auditTree(tag .. " loss tile", lt, touch)
			PetTile.onFight({ state = "started" })
			check(PetTile.state().lossTile == nil, tag .. ": P4 a new fight clears the tile")
		end
		BonusChips._owned = { pet_guard = true }
		PetTile.onFight({ state = "loss", offer = "fightLost" })
		task.wait(0.1)
		check(PetTile.state().lossTile == nil, tag .. ": P4 an owner of the pet gets no tile")
		BonusChips._owned = {}
		PetTile.onFight({ state = "loss" })
		task.wait(0.1)
		check(PetTile.state().lossTile == nil, tag .. ": P4 no `offer` from the server: no tile")
		local oldLife = PetTile.LOSS_LIFE_S
		PetTile.LOSS_LIFE_S = 0.2
		PetTile.onFight({ state = "loss", offer = "fightLost" })
		task.wait(0.15)
		check(PetTile.state().lossTile ~= nil, tag .. ": P4 the tile is up")
		task.wait(0.4)
		check(PetTile.state().lossTile == nil, tag .. ": P4 it leaves by itself, silently")
		PetTile.LOSS_LIFE_S = oldLife
		PetTile.clearLoss()

		-- P5 Heart Hedgehog -------------------------------------------------------------------------------------------------------------------
		reset()
		PetTile._on, BonusChips._on = true, true
		BonusChips._owned = { pet_guard = true }
		local oldChipS = FightOverlay.BONUS_CHIP_S
		FightOverlay.BONUS_CHIP_S = 0.2
		Hud.fight.show({ creatureId = "z2_t3", band = "hard", health = 100, maxHealth = 100, hearts = 5 })
		local marks = {}
		for _, d in ipairs(FightOverlay.parts().plate:GetDescendants()) do
			if d.Name == "BonusMark" then table.insert(marks, d) end
		end
		check(#marks == 2, tag .. ": P5 two extra hearts carry the outline (5 hearts, pet +2)", #marks)
		for _, m in ipairs(marks) do
			check(m:FindFirstChildOfClass("UIStroke") and m:FindFirstChildOfClass("UIStroke").Color == C.shopGold, tag .. ": P5 the outline is gold")
		end
		local hc = FightOverlay.parts().plate:FindFirstChild("BonusChip")
		check(hc ~= nil and hc.Word.Text == "+2" and hc:GetAttribute("BonusSize") == "big", tag .. ": P5 the +2 chip, large the first time", hc and hc.Word.Text)
		if hc then
			auditTree(tag .. " +2 chip", hc, false, true)
			local pr = rect(root, FightOverlay.parts().plate)
			local cr = rect(root, hc)
			check(cr.x0 >= pr.x0 - 0.5 and cr.x1 <= pr.x1 + 0.5, tag .. ": P5 the chip is inside the plate's width", fmt(cr) .. " " .. fmt(pr))
		end
		task.wait(0.5)
		check(FightOverlay.parts().plate:FindFirstChild("BonusChip") == nil, tag .. ": P5 the chip was a moment; the outline stays")
		Hud.fight.hide()
		Hud.fight.show({ creatureId = "z2_t3", band = "hard", health = 100, maxHealth = 100, hearts = 5 })
		local hc2 = FightOverlay.parts().plate:FindFirstChild("BonusChip")
		check(hc2 ~= nil and hc2:GetAttribute("BonusSize") == "small", tag .. ": P5 small after the first time")
		Hud.fight.hide()
		Hud.fight.show({ creatureId = "z2_t3", band = "hard", health = 100, maxHealth = 100, hearts = 3 })
		check(FightOverlay.parts().plate:FindFirstChild("BonusMark", true) == nil, tag .. ": P5 3 hearts (the pet's two not in them): no outline")
		BonusChips._owned = {}
		Hud.fight.hide()
		Hud.fight.show({ creatureId = "z2_t3", band = "hard", health = 100, maxHealth = 100, hearts = 5 })
		check(FightOverlay.parts().plate:FindFirstChild("BonusMark", true) == nil and FightOverlay.parts().plate:FindFirstChild("BonusChip") == nil, tag .. ": P5 not an owner: nothing")
		FightOverlay.BONUS_CHIP_S = oldChipS
		Hud.fight.hide()

		-- P6 Zen Panda -------------------------------------------------------------------------------------------------------------------------
		local zone = Config.Punch.zone(25, 0, 1)
		BonusChips._owned = { pet_focus = true }
		HussButton.setZone(zone)
		bar = HussBar.parts()
		check(bar.tickHi.Visible and bar.tickLo.Visible and bar.zenHi.Visible and bar.zenLo.Visible, tag .. ": P6 an owner sees the ticks and the lighter extra width")
		local c, w3, barEnd = zone.centre / zone.barEnd, zone.w3 / zone.barEnd, zone.barEnd
		local base = w3 / 1.25
		local hiPos = bar.tickHi.Position.Y.Scale
		check(math.abs(hiPos - (1 - math.clamp(c + base, 0, 1))) < 0.002, tag .. ": P6 the upper tick marks where the zone would end without the pet", hiPos)
		check(bar.zenHi.Size.Y.Scale > 0 and math.abs(bar.zenHi.Size.Y.Scale - (math.clamp(c + w3, 0, 1) - math.clamp(c + base, 0, 1))) < 0.002, tag .. ": P6 the extra width is the pet's 25%", bar.zenHi.Size.Y.Scale)
		check(bar.zenHi.BackgroundTransparency > 0 and bar.zenHi.BackgroundColor3 == C.white, tag .. ": P6 the extra is a lighter shade of the zone")
		BonusChips._owned = {}
		HussButton.setZone(zone)
		check(not bar.tickHi.Visible and not bar.zenHi.Visible, tag .. ": P6 not an owner: the bar is today's")
		BonusChips._owned = { pet_focus = true }
		HussButton.setZone(zone)
		local ba = rect(root, bar.root)
		check(ba.x0 >= 0 and ba.x1 <= rootW and ba.y0 >= 0 and ba.y1 <= rootH, tag .. ": P6 the bar with ticks is inside the screen", fmt(ba))
		auditTree(tag .. " hold bar", bar.root, false, true)
		BonusChips._owned = {}
		HussButton.setZone(zone)

		-- P7 BEATEN ----------------------------------------------------------------------------------------------------------------------------
		local T = 1000000
		EventChip._now = function() return T end
		EventChip._calendarOn, EventChip._bossHoursOn = true, true
		EventChip.build({ manual = true })
		FightOverlay._giantOn, FightOverlay._giantRange = true, true
		EventChip.onState({ giant = { hour = 4, endsAt = T + 300 }, giantNext = T + 3100 })
		EventChip._wonHour = 4
		local txt = FightOverlay.beatenText()
		check(txt == "BEATEN.\nNext in 51:40", tag .. ": P7 this hour won: BEATEN. / Next in 51:40", tostring(txt))
		FightOverlay.syncBeaten()
		local face = HussButton.parts().face
		local cap = face:FindFirstChild("BeatenCaption")
		check(cap ~= nil and cap.Text == txt and not HussButton.parts().label.Visible, tag .. ": P7 the caption replaces the button's word")
		if cap then
			local fr, cr = rect(root, face), rect(root, cap)
			check(cr.x0 >= fr.x0 - 0.5 and cr.x1 <= fr.x1 + 0.5 and cr.y0 >= fr.y0 - 0.5 and cr.y1 <= fr.y1 + 0.5, tag .. ": P7 the caption is inside the button", fmt(cr) .. " " .. fmt(fr))
			auditTree(tag .. " BEATEN", cap, false, true)
		end
		T += 20
		EventChip.onState({ giant = { hour = 4, endsAt = T + 280 }, giantNext = T + 3080 })
		FightOverlay.syncBeaten()
		check(cap ~= nil and cap.Parent ~= nil and string.find(cap.Text, "51:00", 1, true) ~= nil or (face:FindFirstChild("BeatenCaption") and string.find(face.BeatenCaption.Text, "51:", 1, true) ~= nil), tag .. ": P7 the time follows the clock", face:FindFirstChild("BeatenCaption") and face.BeatenCaption.Text)
		EventChip._wonHour = 3
		FightOverlay.syncBeaten()
		check(face:FindFirstChild("BeatenCaption") == nil and HussButton.parts().label.Visible, tag .. ": P7 another hour's win: the button says what it did")
		EventChip._wonHour = 4
		FightOverlay._giantRange = false
		FightOverlay.syncBeaten()
		check(face:FindFirstChild("BeatenCaption") == nil and HussButton.parts().label.Visible, tag .. ": P7 out of the giant's range: today's word")
		FightOverlay._giantRange, FightOverlay._giantOn = true, false
		check(FightOverlay.beatenText() == nil, tag .. ": P7 giant flags off: nothing")
		EventChip.destroy()
		reset()
		Hud.destroy()
	end
end)
if not ok then
	failed += 1
	print("ScreensM7Pets: ERROR " .. tostring(err))
end
PetTile.openFree = realOpenFree
reset()
PetTile._sendFn = nil
for _, undo in ipairs(filled) do
	undo()
end
pcall(function() Hud.destroy() end)
for _, g in ipairs(StarterGui:GetChildren()) do
	if g.Name == "HussHud" then g:Destroy() end
end
print(("ScreensM7Pets: %d passed, %d failed"):format(passed, failed))
print(failed == 0 and "ScreensM7Pets: PASS" or "ScreensM7Pets: FAIL")
