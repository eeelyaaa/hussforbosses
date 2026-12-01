if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- REL-FIGHT-HDR (gui-fighthud, 2026-12-01): the fight header names its numbers, and a toast never covers it.
--   require(game.ServerStorage.DevSync:Clone()).run("checks/FightHeader.lua")   (edit mode, studio lock held, after a sync)
-- At 1920x1080 (mouse), 874x402 and 640x300 (phones) it builds the HUD, shows the fight header for a 2-digit boss, a 7-digit boss (Power 1,500,000,
-- health 15,000,000 / 15,000,000, 8 hearts, the longest creature name, the longest band word) and a middle one, and checks:
--   H1 the header is no taller than before (82 design px), the Power tag (fist + number), name, rarity chip and band word are inside it, in one row, none over another
--   H2 the Power tag's number is the boss's Power (the number the world label shows: Config.Zones.POWER), full commas unless the row cannot hold them
--   H3 the health text starts with HP and is the health, right of the hearts, inside the plate, not over a heart, and it fits its box (no truncation)
--   H4 a toast shown BEFORE the fight header arrives moves clear of it when it does; toasts shown during a fight (clock on or off, 1 to 3 of them,
--      every kind) sit under the header and its clock, clear of the hearts, the clock pill, the hold bar, the Huss button and Run
-- It removes what it built.
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local FightOverlay = require(Ui.FightOverlay)
local Toasts = require(Ui.Toasts)
local HussBar = require(Ui.HussBar)
local HussButton = require(Ui.HussButton)
local Skin = require(ReplicatedStorage.Shared.Skin)
local Config = require(ReplicatedStorage.Shared.Config)
local N = Skin.Names

local VPS = {
	{ name = "desktop 1920x1080", vp = Vector2.new(1920, 1080), mouse = true },
	{ name = "phone 874x402", vp = Vector2.new(874, 402), mouse = false },
	{ name = "small phone 640x300", vp = Vector2.new(640, 300), mouse = false },
}

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then
		passed += 1
	else
		failed += 1
		print(("FightHeader: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or ""))
	end
end
local function rect(root, o)
	local s = Kit.scale()
	local p, a = o.AbsolutePosition - root.AbsolutePosition, o.AbsoluteSize
	return { x0 = p.X / s, y0 = p.Y / s, x1 = (p.X + a.X) / s, y1 = (p.Y + a.Y) / s }
end
local function overlap(a, b)
	return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5
end
local function inside(a, b, tol)
	tol = tol or 0.5
	return a.x0 >= b.x0 - tol and a.x1 <= b.x1 + tol and a.y0 >= b.y0 - tol and a.y1 <= b.y1 + tol
end
local function fmt(r) return ("(%.0f,%.0f)-(%.0f,%.0f)"):format(r.x0, r.y0, r.x1, r.y1) end

local function clean()
	pcall(function() Hud.destroy() end)
	for _, g in ipairs(StarterGui:GetChildren()) do
		if g.Name == "HussHud" then g:Destroy() end
	end
end

local longest, longestId = "", "z1_t1"
for id, nm in pairs(N.creatures) do
	if #nm > #longest then longest, longestId = nm, id end
end
local longestTier = "Legendary"
local CASES = {
	{ label = "2-digit", id = "z1_t1", power = 25, hearts = 3, band = "easy" },
	{ label = "mid", id = "z3_t3", power = 10000, hearts = 3, band = "brutal", health = 99995 },
	{ label = "7-digit, 8 hearts, longest name", id = longestId, power = 1500000, hearts = 8, band = "impossible" },
	{ label = "7-digit, 3 hearts, legendary", id = "z4_t5", power = 1500000, hearts = 3, band = "impossible" },
}

local function showCase(c, withClock)
	local hp = c.power * Config.Fight.HEALTH_PER_POWER
	Hud.fight.show({
		creatureId = c.id, band = c.band, health = c.health or hp, maxHealth = hp, hearts = c.hearts,
		bossName = Skin.get("Names.creatures." .. c.id),
		endsAt = if withClock then workspace:GetServerTimeNow() + 30 else nil, timeLimitS = if withClock then 30 else nil,
	})
	FightOverlay.setHealth(c.health or hp, hp)
	FightOverlay.setHearts(c.hearts)
	FightOverlay.setBand(c.band)
	task.wait()
end

local ok, err = pcall(function()
	for _, v in ipairs(VPS) do
		for _, c in ipairs(CASES) do
			local tag = v.name .. " / " .. c.label
			clean()
			Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
			local root = Hud.root()
			Hud.huss.setMode("fight")
			for i, n in ipairs({ "shop", "rebirth", "settings", "bag" }) do
				Hud.tile(n, N.ui.tiles[n], i, function() end)
			end
			Toasts.build(root)
			local s = Kit.scale()
			local rootW, rootH = root.AbsoluteSize.X / s, root.AbsoluteSize.Y / s

			-- H4a: a toast up before the header arrives
			Toasts.show("Wait a moment.", "warn", 30)
			Toasts.place()
			showCase(c, true)
			Toasts.place()
			local P = FightOverlay.parts()
			local plateR = rect(root, P.plate)
			local holderToast = Toasts.instance():FindFirstChild("Toast")
			local tr = holderToast and rect(root, holderToast)
			check(tr and not overlap(tr, plateR), tag .. ": H4 a toast shown before the header moves clear of it", tr and (fmt(tr) .. " vs " .. fmt(plateR)))
			local clockR = rect(root, P.clock.plate)
			check(tr and not overlap(tr, clockR), tag .. ": H4 ... and clear of the clock pill", tr and fmt(tr))
			Toasts.instance():ClearAllChildren()
			local l = Instance.new("UIListLayout") l.Padding = UDim.new(0, 4) l.HorizontalAlignment = Enum.HorizontalAlignment.Center l.SortOrder = Enum.SortOrder.LayoutOrder l.Parent = Toasts.instance()

			-- H1 header
			local rowEls = { P.powerTag, P.name, P.chip, P.bandWord }
			check(math.abs(plateR.y1 - plateR.y0 - 82) < 0.6, tag .. ": H1 the header is 82 design px tall (no taller than before)", plateR.y1 - plateR.y0)
			local rects = {}
			for i, o in ipairs(rowEls) do
				rects[i] = rect(root, o)
				check(inside(rects[i], plateR), tag .. ": H1 " .. o.Name .. " is inside the header", fmt(rects[i]) .. " vs " .. fmt(plateR))
				check(rects[i].y1 <= plateR.y0 + 34, tag .. ": H1 " .. o.Name .. " is in row 1", fmt(rects[i]))
			end
			for i = 1, #rects do
				for j = i + 1, #rects do
					check(not overlap(rects[i], rects[j]), tag .. (": H1 %s and %s do not overlap"):format(rowEls[i].Name, rowEls[j].Name), fmt(rects[i]) .. " " .. fmt(rects[j]))
				end
			end
			local rf = P.rowFit
			check(rf and rf.fits, tag .. ": H1 row 1 fits at the ladder's end", rf and ("w %.0f of %.0f, size %d, gap %d, '%s'"):format(rf.width, rf.inner, rf.size, rf.gap, rf.power))
			check(P.powerIcon.Parent == P.powerTag and P.powerIcon.AbsoluteSize.X > 0, tag .. ": H1 the Power tag has its fist")
			-- H2 the number
			local ptxt = P.powerText.Text
			check(ptxt == Kit.commas(c.power) or (rf and rf.power == ptxt and ptxt ~= ""), tag .. ": H2 the Power number is the boss's Power", ptxt .. " vs " .. Kit.commas(c.power))
			-- H3 health
			local hr = rect(root, P.healthText)
			local htxt = P.healthText.Text
			check(string.sub(htxt, 1, #N.hudWords.hp + 1) == N.hudWords.hp .. " ", tag .. ": H3 the health starts with HP", htxt)
			check(inside(hr, plateR), tag .. ": H3 the health text box is inside the header", fmt(hr))
			local textW = Kit.measure(htxt, Skin.Tokens.type.small, 100000).X
			check(textW <= hr.x1 - hr.x0 + 0.5, tag .. ": H3 the health text fits its box (no cut)", ("%.0f of %.0f '%s'"):format(textW, hr.x1 - hr.x0, htxt))
			local bx0 = hr.x1 - textW
			for i, h in ipairs(P.hearts) do
				local hrr = rect(root, h.holder)
				check(hrr.x1 <= bx0 + 0.5 and inside(hrr, plateR), tag .. (": H3 heart %d is clear of the health text"):format(i), fmt(hrr) .. " text from " .. ("%.0f"):format(bx0))
			end
			print(("FightHeader: INFO %s | row %s | health '%s' | plate %s"):format(tag, rf and ("w %.0f/%.0f size %d gap %d power '%s'"):format(rf.width, rf.inner, rf.size, rf.gap, rf.power) or "?", htxt, fmt(plateR)))

			-- H4b toasts during the fight, every kind, 1..3, clock on and off
			local hold = HussBar.parts()
			local hb = HussButton.parts()
			for _, withClock in ipairs({ true, false }) do
				if not withClock then
					FightOverlay.clearClock()
					Hud.fight.show({ creatureId = c.id, band = c.band, health = c.power * 10, maxHealth = c.power * 10, hearts = c.hearts, bossName = Skin.get("Names.creatures." .. c.id) })
					task.wait()
				end
				for n = 1, 3 do
					Toasts.instance():ClearAllChildren()
					local l2 = Instance.new("UIListLayout") l2.Padding = UDim.new(0, 4) l2.HorizontalAlignment = Enum.HorizontalAlignment.Center l2.SortOrder = Enum.SortOrder.LayoutOrder l2.Parent = Toasts.instance()
					local kinds = { "warn", "info", "good" }
					for k = 1, n do
						Toasts.show(({ N.ui.reasons.cooldown, N.ui.toasts.fightLost, "Two lines of toast text that wraps onto a second line on a phone." })[k], kinds[k], 30)
					end
					task.wait()
					Toasts.place()
					local plateR2 = rect(root, P.plate)
					local clockR2 = rect(root, P.clock.plate)
					local top, bot = 1e9, -1e9
					local x0, x1 = 1e9, -1e9
					for _, t in ipairs(Toasts.instance():GetChildren()) do
						if t.Name == "Toast" then
							local r = rect(root, t)
							top, bot = math.min(top, r.y0), math.max(bot, r.y1)
							x0, x1 = math.min(x0, r.x0), math.max(x1, r.x1)
						end
					end
					local blk = { x0 = x0, y0 = top, x1 = x1, y1 = bot }
					local lbl = ("%s clock %s x%d"):format(tag, tostring(withClock), n)
					check(not overlap(blk, plateR2), lbl .. ": H4 toasts clear of the header", fmt(blk) .. " vs " .. fmt(plateR2))
					if withClock and P.clock.plate.Visible then
						check(not overlap(blk, clockR2), lbl .. ": H4 toasts clear of the clock pill", fmt(blk) .. " vs " .. fmt(clockR2))
					end
					for i, h in ipairs(P.hearts) do
						check(not overlap(blk, rect(root, h.holder)), lbl .. (": H4 toasts clear of heart %d"):format(i))
					end
					check(not overlap(blk, rect(root, hold.root)), lbl .. ": H4 toasts clear of the hold bar", fmt(rect(root, hold.root)) .. " vs " .. fmt(blk))
					check(not overlap(blk, rect(root, hb.face)), lbl .. ": H4 toasts clear of the Huss button", fmt(rect(root, hb.face)) .. " vs " .. fmt(blk))
					check(not overlap(blk, rect(root, P.run.root)), lbl .. ": H4 toasts clear of Run")
					check(blk.y1 <= rootH and blk.x0 >= 0 and blk.x1 <= rootW, lbl .. ": H4 toasts inside the screen", fmt(blk))
				end
			end
			Toasts.instance():ClearAllChildren()
		end
	end
end)
if not ok then
	failed += 1
	print("FightHeader: ERROR " .. tostring(err))
end
clean()
print(("FightHeader: %d passed, %d failed"):format(passed, failed))
print(failed == 0 and "FightHeader: PASS" or "FightHeader: FAIL")
