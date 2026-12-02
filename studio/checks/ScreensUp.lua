if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-F6-2 Upgrades screen + fight hearts check (gui-designer). Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensUp.lua")
-- Builds the HUD and Ui/Upgrades into StarterGui at five viewports, drives the panel with the contract's payloads through the module's
-- own handlers (Upgrades.State, Upgrades.Result, Bag.State, Profile.Changed as tables; the remotes are replaced by Upgrades._sender),
-- reads layout back in screen px. Also draws the fight overlay with 3 to 8 hearts. Every expected number is built here from Config.
-- On-screen mode: set workspace attribute ScreensUpShow to rich | poor | max | hidden | hearts8 | hearts5 | hearts3 and ScreensUpVp to
-- phone | small | tablet | desktop; the run builds that one view and LEAVES it in StarterGui. Set the attribute to "" and run again to remove it.
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Counters = require(Ui.Counters)
local Toasts = require(Ui.Toasts)
local Upgrades = require(Ui.Upgrades)
local Alerts = require(Ui.Alerts) -- W1 merge: the badge state is reset per size (see the affordable-badge row)
local ScreenFun = require(Ui.ScreenFun)
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Skin = require(Shared.Skin)
local U, C, N = Skin.Tokens.ui, Skin.Tokens.colors, Skin.Names

local VPS = {
	{ name = "phone 874x402", key = "phone", vp = Vector2.new(874, 402), mouse = false },
	{ name = "small phone 640x300", key = "small", vp = Vector2.new(640, 300), mouse = false },
	{ name = "tablet 1024x768", key = "tablet", vp = Vector2.new(1024, 768), mouse = false },
	{ name = "desktop 1280x720", key = "desktop", vp = Vector2.new(1280, 720), mouse = true },
	{ name = "desktop 1920x1080", key = "desktop2", vp = Vector2.new(1920, 1080), mouse = true },
}

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then
		passed += 1
	else
		failed += 1
		print(("ScreensUp: FAIL %s%s"):format(what, detail and (" [" .. detail .. "]") or ""))
	end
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

-- Stricter than Kit.studAudit (same walk as ScreensB): wells, rows, tracks count too.
local function strictStuds(container)
	local n, flat = 0, {}
	for _, d in ipairs(container:GetDescendants()) do
		if (d:IsA("Frame") or d:IsA("TextButton")) and d:FindFirstChildWhichIsA("UIStroke") and d.AbsoluteSize.X >= 20 and d.AbsoluteSize.Y >= 20
			and d.Name ~= "Lip" and d.Name ~= "Hit" and d.Name ~= "Dim" and d.Name ~= "Inset" and d:GetAttribute("TextWell") ~= true then -- M5 P4: text wells are clean on purpose
			n += 1
			if not d:FindFirstChild("Studs") then
				table.insert(flat, d:GetFullName())
			end
		end
	end
	return n, flat
end

local smallest = math.huge
local function audit(tag, root, frame, touch)
	local panel = frame:FindFirstChild("Panel", true)
	check(panel ~= nil, tag .. ": panel exists")
	if not panel then
		return
	end
	local n, flat = strictStuds(frame)
	check(n > 0 and #flat == 0, tag .. ": every surface carries the stud tile (" .. (n - #flat) .. " of " .. n .. ")", flat[1])
	local k = Kit.studAudit(frame)
	check(#k.flat == 0, tag .. ": Kit.studAudit finds no flat surface (" .. k.studded .. " of " .. k.checked .. ")", k.flat[1])
	local pr, rr = rect(root, panel), rect(root, root)
	check(pr.x0 >= -0.5 and pr.y0 >= -0.5 and pr.x1 <= rr.x1 + 0.5 and pr.y1 <= rr.y1 + 0.5, tag .. ": panel inside the screen", fmt(pr) .. " of " .. fmt(rr))
	for _, o in ipairs(panel:GetDescendants()) do
		if o:IsA("TextLabel") and o.Text ~= "" then
			local px = o.TextSize * Kit.scale()
			smallest = math.min(smallest, px)
			check(px >= 13.5, tag .. ": text size " .. o.Name .. " '" .. string.sub(o.Text, 1, 20) .. "'", ("%.1f px"):format(px))
			check(o.TextBounds.X <= o.AbsoluteSize.X + 1.5, tag .. ": label fits " .. o.Name .. " '" .. string.sub(o.Text, 1, 28) .. "'", ("%.0f > %.0f"):format(o.TextBounds.X, o.AbsoluteSize.X))
		elseif o:IsA("TextButton") and o.Name == "Face" then
			local r = rect(root, o)
			-- the Hit area behind a face grows the touch target to 44 px; the face itself is built at the button height
			check(r.y1 - r.y0 >= 43.5 or not touch, tag .. ": touch target " .. o.Parent.Name, ("%.1f px tall"):format(r.y1 - r.y0))
			check(r.x1 - r.x0 >= 43.5 or not touch, tag .. ": touch target wide " .. o.Parent.Name, ("%.1f px wide"):format(r.x1 - r.x0))
		end
	end
end

local function textOf(frame, name)
	local o = frame:FindFirstChild(name, true)
	return o and o.Text or ""
end
local function faceOf(frame, rowName)
	local r = frame:FindFirstChild(rowName, true)
	local b = r and r:FindFirstChild("Buy", true)
	return b and b:FindFirstChild("Face")
end
local function isGrey(face)
	return face ~= nil and face.BackgroundColor3 == C.disabledGrey
end

-- expected texts, built from Config only (no number typed here that a design table owns)
local function tidy(v)
	local s = string.format("%.2f", v)
	return (string.gsub(s, "%.?0+$", ""))
end
local function trackAt(track, l)
	local spec = Config.Training.TRACKS[track]
	return Config.Boosts.KEYS[spec.boostKey].base(Config) + Config.Training.boostAdd(track, l)
end
local function price(c)
	return N.ui.cashPrefix .. Counters.short(c)
end

local ids = Config.Training.ORDER
local NEWTRACKS = { "walk", "carry", "focus", "hearts", "mult", "cash", "vault" }
local function levelsAll(l)
	local t = {}
	for _, k in ipairs(NEWTRACKS) do
		t[k] = l
	end
	return t
end
local function nextAll(level)
	local t = {}
	for _, k in ipairs(NEWTRACKS) do
		local c = Config.Training.cost(k, level[k] or 1)
		if c then
			t[k] = c
		end
	end
	return t
end

local sent = {}
local function setup(v)
	Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
	Toasts.build(Hud.root())
	Upgrades.build()
	Hud.onOpen("upgrades", Upgrades.open)
	Upgrades._noGamepad = true
	sent = {}
	Upgrades._sender = function(family, name, payload)
		table.insert(sent, { family = family, name = name, payload = payload })
	end
	return Hud.root()
end
local function feed(cash, levels, strength, speed, hidden)
	Counters.setCash(cash)
	Upgrades.onProfile({ cash = cash })
	Upgrades.onBagState({ tier = 1, strengthLevel = strength, speedLevel = speed, nextStrengthCost = Config.Bag.nextStrengthCost(strength), nextSpeedCost = Config.Bag.nextSpeedCost(speed), autoOn = false, perfectOn = false, autoOwned = false, perfectOwned = false })
	Upgrades.onState({ levels = levels, next = nextAll(levels), hidden = hidden or {}, affordable = true })
end
local function modalFrame()
	return Hud.layer():FindFirstChild("Modal_Upgrades")
end

local function drive(show, root)
	if show == "rich" then
		feed(1240, levelsAll(1), 2, 1)
		Hud.open("upgrades")
	elseif show == "poor" then
		feed(50, levelsAll(1), 2, 1)
		Hud.open("upgrades")
	elseif show == "max" then
		local lv = {}
		for _, k in ipairs(NEWTRACKS) do
			lv[k] = Config.Training.TRACKS[k].max
		end
		feed(1e9, lv, Config.Bag.STRENGTH_MAX, Config.Bag.SPEED_MAX)
		Hud.open("upgrades")
	elseif show == "hidden" then
		feed(1240, levelsAll(1), 2, 1, { carry = true })
		Hud.open("upgrades")
	elseif show == "hearts8" or show == "hearts5" or show == "hearts3" then
		local total = tonumber(string.sub(show, 7))
		Hud.fight.show({ creatureId = "z1_t1", band = "hard", health = 150, maxHealth = 250, hearts = total, bossName = N.creatures.z1_t1, tierWord = N.tiers[1] })
		Hud.fight.setHearts(math.max(total - 2, 0))
		Hud.huss.setMode("fight")
	end
end

local show = workspace:GetAttribute("ScreensUpShow")
if type(show) == "string" and show ~= "" then
	local vpKey = workspace:GetAttribute("ScreensUpVp") or "phone"
	local v = VPS[1]
	for _, c in ipairs(VPS) do if c.key == vpKey then v = c end end
	local root = setup(v)
	drive(show, root)
	print(("ScreensUp: left %s on screen at %s (set ScreensUpShow to '' and run again to remove)"):format(show, v.name))
else
	for _, g in ipairs(StarterGui:GetChildren()) do if g.Name == "HussHud" then g:Destroy() end end
	local ok, err = pcall(function()
		-- the panel guards a missing or malformed state without erroring
		do
			setup({ vp = Vector2.new(874, 402), mouse = false })
			local okg = pcall(function()
				Upgrades.onState(nil); Upgrades.onResult(nil); Upgrades.onBagState({}); Upgrades.onBagResult(nil); Upgrades.onProfile(nil)
				Upgrades.onResult({ track = 5 }); Upgrades.onState({ levels = "x", next = 3 })
			end)
			check(okg, "missing or malformed state does not error")
			Hud.destroy()
		end
		for _, v in ipairs(VPS) do
			local tag = v.name
			local touch = not v.mouse
			local root = setup(v)
			local s = Kit.scale()
			-- ---------------------------------------------------------- the panel, cash 1240
			-- W1 merge (2026-12-02): the affordable badge is checked BEFORE the panel opens, on a fresh Alerts state. Once any earlier
			-- edit check (TextFit, UiFun, ScreensRewards, ...) has wired Alerts.hook in this module instance, opening the panel acks the
			-- slot (clear-on-open, friction F7) and the badge rightly goes: asserting it with the panel open failed by check order.
			Alerts.reset()
			feed(1240, levelsAll(1), 2, 1)
			local tile0 = root.Tiles:FindFirstChild("Tile_upgrades")
			check(tile0 ~= nil and tile0:FindFirstChild("Badge", true) ~= nil, tag .. ": HUD slot shows the affordable badge")
			check(Hud.open("upgrades") == true, tag .. ": the HUD slot opens the Upgrades panel")
			task.wait()
			local f = modalFrame()
			check(f ~= nil and Upgrades.isOpen(), tag .. ": panel is open")
			if f then
				audit(tag .. " upgrades", root, f, touch)
				local rows = Upgrades.parts().rows
				local n = 0
				for _ in pairs(rows) do n += 1 end
				check(n == #ids, tag .. ": one row per track (" .. #ids .. ")", tostring(n))
					-- M5 UF-2: the four groups of m5-design section 10 (PUNCH, MOVE, FIGHT, CASH), each group's tracks in Config.Training.ORDER, top to bottom
					local lastY = -1
					local ordered = true
					for _, g in ipairs(Config.UiScreens.GROUPS) do
						for _, t in ipairs(g.tracks) do
							local r = rows[t]
							if r then
								local y = r.row.AbsolutePosition.Y
								if y < lastY then ordered = false end
								lastY = y
							end
						end
					end
					check(ordered, tag .. ": rows in their group order (PUNCH, MOVE, FIGHT, CASH)")
				-- texts from Config
				local want = {
					strength = { "Punch Strength", "x1.35", "x1.82", price(Config.Bag.nextStrengthCost(2)), "LEVEL 2 / " .. Config.Bag.STRENGTH_MAX },
					speed = { "Punch Speed", string.format("%.2f", Config.Punch.HOLD_T[1]), string.format("%.2f", Config.Punch.HOLD_T[2]), price(Config.Bag.nextSpeedCost(1)), "LEVEL 1 / " .. Config.Bag.SPEED_MAX },
					walk = { "Run Speed", tidy(trackAt("walk", 1)), tidy(trackAt("walk", 2)), price(Config.Training.cost("walk", 1)), "LEVEL 1 / " .. Config.Training.TRACKS.walk.max },
					carry = { "Carry Speed", tostring(math.floor(trackAt("carry", 1) * 100 + 0.5)), tostring(math.floor(trackAt("carry", 2) * 100 + 0.5)), price(Config.Training.cost("carry", 1)), "LEVEL 1 / " .. Config.Training.TRACKS.carry.max },
					focus = { "Steady Hands", tostring(math.floor((trackAt("focus", 1) - 1) * 100 + 0.5)), tostring(math.floor((trackAt("focus", 2) - 1) * 100 + 0.5)), price(Config.Training.cost("focus", 1)), "LEVEL 1 / " .. Config.Training.TRACKS.focus.max },
					hearts = { "Extra Hearts", tidy(trackAt("hearts", 1)), tidy(trackAt("hearts", 2)), price(Config.Training.cost("hearts", 1)), "LEVEL 1 / " .. Config.Training.TRACKS.hearts.max },
					mult = { "Strength Multiplier", tidy(trackAt("mult", 1)), tidy(trackAt("mult", 2)), price(Config.Training.cost("mult", 1)), "LEVEL 1 / " .. Config.Training.TRACKS.mult.max },
					cash = { "Cash Boost", tidy(trackAt("cash", 1)), tidy(trackAt("cash", 2)), price(Config.Training.cost("cash", 1)), "LEVEL 1 / " .. Config.Training.TRACKS.cash.max },
					vault = { "Pad Vault", tidy(trackAt("vault", 1) / 3600), tidy(trackAt("vault", 2) / 3600), price(Config.Training.cost("vault", 1)), "LEVEL 1 / " .. Config.Training.TRACKS.vault.max },
				}
				for _, t in ipairs(ids) do
					local r = rows[t]
					local w = want[t]
					if r and w then
							check(r.title.Text == string.upper(w[1]), tag .. ": " .. t .. " name", r.title.Text)
							-- A-2 3.2: NOW and NEXT are their own big labels (the words stay under them)
							check(string.find(r.nn.nowLabel.Text, w[2], 1, true) and string.find(r.nn.nextLabel.Text, w[3], 1, true), tag .. ": " .. t .. " NOW -> NEXT (" .. w[2] .. " -> " .. w[3] .. ")", r.nn.nowLabel.Text .. " | " .. r.nn.nextLabel.Text)
							check(r.price.label.Text == w[4], tag .. ": " .. t .. " price from Config", r.price.label.Text .. " want " .. w[4])
							local lvl0 = if t == "strength" then 2 else 1
							check(r.tag.Text == ScreenFun.word("lv", { n = lvl0 }), tag .. ": " .. t .. " level tag", r.tag.Text)
							if r.bar then
								check(r.bar.label.Text == w[5], tag .. ": " .. t .. " level text on the bar", r.bar.label.Text .. " want " .. w[5])
							else
								check(r.pips and r.pips.value == lvl0 - 1, tag .. ": " .. t .. " pips filled = level - 1", r.pips and r.pips.value)
							end
					end
				end
				-- affordability at cash 1240: strength 400, speed 100, walk 300, carry 500 yes; focus 2000 and the rest no
				local afford = { strength = true, speed = true, walk = true, carry = true, focus = false, hearts = false, mult = false, cash = false, vault = false }
				for t, yes in pairs(afford) do
					local r = rows[t]
					if r then
						check(r.price.enabled == yes and isGrey(r.price.face) == not yes, tag .. ": " .. t .. (yes and " buy enabled" or " buy disabled (grey) at cash 1240"))
					end
				end
				-- buys: one press = one remote, the right one
				sent = {}
				local function tap(track)
					for _, fn in ipairs(Upgrades.parts().rows[track].price.callbacks) do fn() end
				end
				tap("walk"); tap("walk")
				check(#sent == 1 and sent[1].family == "Upgrades" and sent[1].name == "Buy" and sent[1].payload.track == "walk" and sent[1].payload.expect == 1, tag .. ": walk press sends Upgrades.Buy { track = walk, expect = 1 } once", #sent .. " sent")
				sent = {}
				tap("strength")
				check(#sent == 1 and sent[1].family == "Bag" and sent[1].name == "BuyStrength", tag .. ": strength press sends Bag.BuyStrength once", #sent .. " sent")
				sent = {}
				tap("speed")
				check(#sent == 1 and sent[1].family == "Bag" and sent[1].name == "BuySpeed", tag .. ": speed press sends Bag.BuySpeed once")
				-- the server answers a walk buy
				Upgrades.onResult({ track = "walk", ok = true, level = 2 })
				local lv2 = levelsAll(1); lv2.walk = 2
				feed(940, lv2, 2, 1)
				task.wait()
				local r = Upgrades.parts().rows.walk
					check(r and string.find(r.nn.nowLabel.Text, tidy(trackAt("walk", 2)), 1, true) and string.find(r.nn.nextLabel.Text, tidy(trackAt("walk", 3)), 1, true), tag .. ": walk row shows level 2 -> 3 after the State", r and (r.nn.nowLabel.Text .. " | " .. r.nn.nextLabel.Text))
					check(r and r.price.label.Text == price(Config.Training.cost("walk", 2)) and r.tag.Text == ScreenFun.word("lv", { n = 2 }), tag .. ": walk price and level tag follow the State", r and r.price.label.Text)
				-- a refusal: toast, no error
				Upgrades.onResult({ track = "focus", ok = false, reason = "cash" })
				local th = Toasts.instance()
				local toasts = 0
				for _, c in ipairs(th:GetChildren()) do if c:IsA("Frame") then toasts += 1 end end
				check(toasts >= 1, tag .. ": a refusal shows a toast", tostring(toasts))
				-- cash falls: the rows go grey in place
				Upgrades.onProfile({ cash = 10 })
				check(isGrey(Upgrades.parts().rows.speed.price.face) and not Upgrades.parts().rows.speed.price.enabled, tag .. ": cash 10 greys the buttons in place")
				check(tile0 ~= nil and tile0:FindFirstChild("Badge", true) == nil, tag .. ": badge clears when nothing is affordable")
				-- the close button and B/Esc path
				check(f:FindFirstChild("Close", true) ~= nil, tag .. ": close button exists")
				check(Hud.closeTop() == true and not Upgrades.isOpen(), tag .. ": Hud.closeTop (B / Esc) closes the panel")
			end
			-- ---------------------------------------------------------- max
			do
				local lv = {}
				for _, k in ipairs(NEWTRACKS) do lv[k] = Config.Training.TRACKS[k].max end
				feed(1e9, lv, Config.Bag.STRENGTH_MAX, Config.Bag.SPEED_MAX)
				Hud.open("upgrades"); task.wait()
				local f2 = modalFrame()
				check(f2 ~= nil, tag .. ": panel opens with every track capped")
				if f2 then
					audit(tag .. " upgrades max", root, f2, touch)
					local rows = Upgrades.parts().rows
					for _, t in ipairs(ids) do
						local r = rows[t]
							-- A16: a maxed row has the blue MAX tag with the crown and no buy button, no next value
							check(r and r.maxTag.Visible and not r.price.root.Visible and r.maxTag.BackgroundColor3 == C.plateBlue and r.maxTag:FindFirstChild("Crown") ~= nil and not r.nn.nextLabel.Visible, tag .. ": " .. t .. " shows the MAX tag with the crown, no grey button, no next value", r and tostring(r.maxTag.Visible))
					end
					sent = {}
					for _, fn in ipairs(rows.walk.price.callbacks) do fn() end
					check(#sent == 0, tag .. ": a press on a MAX row sends nothing")
					Upgrades.close()
				end
			end
			-- ---------------------------------------------------------- hidden track (pet_zoom)
			do
				feed(1240, levelsAll(1), 2, 1, { carry = true })
				Hud.open("upgrades"); task.wait()
				local f3 = modalFrame()
				if f3 then
					local hc = Upgrades.parts().rows.carry -- REL-UPG-2: a hidden track keeps its row, in the MAX look with nothing to buy
					check(hc ~= nil and hc.maxTag.Visible == true and hc.price.root.Visible == false and Upgrades.parts().rows.walk ~= nil, tag .. ": a hidden track keeps its row (MAX, no price)")
					Upgrades.close()
				end
				feed(1240, levelsAll(1), 2, 1, {})
			end
			-- ---------------------------------------------------------- scroll list
			do
				Hud.open("upgrades"); task.wait()
				local f4 = modalFrame()
				local list = f4 and f4:FindFirstChild("List", true)
				check(list ~= nil and list:IsA("ScrollingFrame"), tag .. ": the rows sit in a scrolling list")
				if list then
					local pr = rect(root, f4:FindFirstChild("Panel", true))
					local lr = rect(root, list)
					check(lr.y0 >= pr.y0 and lr.y1 <= pr.y1 + 0.5, tag .. ": list inside the panel", fmt(lr))
					check(list.AbsoluteCanvasSize.Y >= list.AbsoluteSize.Y - 1, tag .. ": canvas covers every row", ("%.0f vs %.0f"):format(list.AbsoluteCanvasSize.Y, list.AbsoluteSize.Y))
				end
				Upgrades.close()
			end
			-- ---------------------------------------------------------- fight hearts
			do
				local F = Hud.fight
				local huss = Hud.huss.instance()
				for _, total in ipairs({ 3, 4, 6, 8 }) do
					F.show({ creatureId = "z1_t1", band = "hard", health = 150, maxHealth = 250, hearts = total, bossName = N.creatures.z1_t1, tierWord = N.tiers[1] })
					local fp = F.parts()
					check(#fp.hearts == total, tag .. ": " .. total .. " hearts drawn", tostring(#fp.hearts))
					F.setHearts(total - 1)
					local red = 0
					for i, h in ipairs(fp.hearts) do
						local col = h.holder:GetChildren()[1].BackgroundColor3
						if col == C.hussRed then red += 1 end
					end
					check(red == total - 1, tag .. ": " .. total .. " hearts, one lost -> " .. (total - 1) .. " red", tostring(red))
					local pr = rect(root, fp.plate)
					local tr = fp.healthText.AbsolutePosition - root.AbsolutePosition
					local textR = { x0 = tr.X + fp.healthText.AbsoluteSize.X - fp.healthText.TextBounds.X, x1 = tr.X + fp.healthText.AbsoluteSize.X, y0 = tr.Y, y1 = tr.Y + fp.healthText.AbsoluteSize.Y }
					for i, h in ipairs(fp.hearts) do
						local hr = rect(root, h.holder)
						check(hr.x0 >= pr.x0 - 0.5 and hr.x1 <= pr.x1 + 0.5 and hr.y0 >= pr.y0 - 0.5 and hr.y1 <= pr.y1 + 0.5, tag .. ": heart " .. i .. "/" .. total .. " inside the plate", fmt(hr))
						check(not overlap(hr, textR), tag .. ": heart " .. i .. "/" .. total .. " clear of the health number", fmt(hr) .. " vs " .. fmt(textR))
						if i > 1 then
							check(hr.x0 >= rect(root, fp.hearts[i - 1].holder).x1 - 0.5, tag .. ": hearts do not overlap each other (" .. i .. "/" .. total .. ")")
						end
					end
					if huss then
						Hud.huss.setMode("fight")
						local hit = huss:FindFirstChild("Hit", true) or huss
						local hR = rect(root, hit)
						check(not overlap(pr, hR) and not overlap(rect(root, fp.run.face), hR), tag .. ": plate (" .. total .. " hearts) and Run clear of the Huss button", fmt(pr) .. " vs " .. fmt(hR))
					end
				end
				F.show({ creatureId = "z1_t1", band = "hard", health = 150, maxHealth = 250, hearts = 3, bossName = N.creatures.z1_t1, tierWord = N.tiers[1] })
				check(#F.parts().hearts == 3, tag .. ": a 3-heart fight draws three again")
				F.hide()
			end
			Hud.destroy()
		end
		-- M6-PET-2 (the manager, 2026-11-30: Heart Hedgehog, Zen Panda "don't work"): a track whose Boosts key an owned pet also gives
		-- shows the total the server uses, (base + track + pet add) x pet mult, clamped like Config.Boosts.KEYS, and names the pet;
		-- with no pet owned the row is the track alone and no pet is named. Ownership through Upgrades._setPetOwnedFn.
		local function petOf(track)
			local key = Config.Training.TRACKS[track].boostKey
			for _, id in ipairs(Config.Pets.ORDER) do
				if Config.Pets.BENEFITS[id][key] then return id end
			end
			return nil
		end
		local function totalAt(track, l, pet)
			local spec = Config.Training.TRACKS[track]
			local key = Config.Boosts.KEYS[spec.boostKey]
			local v = trackAt(track, l)
			if pet then
				local part = Config.Pets.BENEFITS[pet][spec.boostKey]
				v = (v + (part.add or 0)) * (part.mult or 1)
				if key.max then v = math.min(key.max, v) end
				if key.int then v = math.floor(v + 0.5) end
			end
			if track == "carry" then return tostring(math.floor(v * 100 + 0.5)) end
			if track == "focus" then return tostring(math.floor((v - 1) * 100 + 0.5)) end
			if track == "vault" then return tidy(v / 3600) end
			return tidy(v)
		end
		for _, vi in ipairs({ 1, 2 }) do
			local v = VPS[vi]
			for _, owned in ipairs({ false, true }) do
				local tag = v.name .. (owned and " pets owned" or " no pets")
				local root = setup(v)
				Upgrades._setPetOwnedFn(function() return owned end)
				feed(1240, levelsAll(1), 2, 1)
				Hud.open("upgrades")
				task.wait()
				local f = modalFrame()
				if f then
					audit(tag .. " upgrades", root, f, not v.mouse)
					local rows = Upgrades.parts().rows
					for _, t in ipairs(NEWTRACKS) do
						local pet = petOf(t)
						local r = rows[t]
						if pet and r then
							local usePet = if owned then pet else nil
							local a, b = totalAt(t, 1, usePet), totalAt(t, 2, usePet)
							check(string.find(r.nn.nowLabel.Text, a, 1, true) ~= nil and string.find(r.nn.nextLabel.Text, b, 1, true) ~= nil,
								tag .. ": PET2 " .. t .. " NOW -> NEXT " .. a .. " -> " .. b, r.nn.nowLabel.Text .. " | " .. r.nn.nextLabel.Text)
							local named = string.find(r.effect.Text, N.pets[pet], 1, true) ~= nil
							check(named == owned, tag .. ": PET2 " .. t .. (owned and " label names " or " label does not name ") .. N.pets[pet], r.effect.Text)
							local rr, er = rect(root, r.row), rect(root, r.effect)
							check(er.y1 <= rr.y1 + 0.5, tag .. ": PET2 " .. t .. " label inside its row", fmt(er) .. " in " .. fmt(rr))
						end
					end
				else
					check(false, tag .. ": PET2 panel open")
				end
				Upgrades._setPetOwnedFn(nil)
				Hud.destroy()
			end
		end
	end)
	pcall(function() Upgrades._setPetOwnedFn(nil) end)
	if not ok then
		failed += 1
		print("ScreensUp: ERROR " .. tostring(err))
	end
	pcall(function() Hud.destroy() end)
	pcall(function() Upgrades._sender = nil end)
	for _, g in ipairs(StarterGui:GetChildren()) do if g.Name == "HussHud" then g:Destroy() end end
	print(("ScreensUp: %d passed, %d failed; smallest text on screen %.1f px"):format(passed, failed, smallest))
	print(failed == 0 and "ScreensUp: PASS" or "ScreensUp: FAIL")
end
