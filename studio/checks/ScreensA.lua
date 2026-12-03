if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M2-13 plain screens A check (gui-designer). Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensA.lua")
-- Builds the HUD and the screens into StarterGui at five viewports, drives each screen with the contract's payloads through the modules'
-- own handlers (the local fake: Bag.State, Boss.Result, Offline.Summary, Profile.Changed ... as tables, no remotes), reads layout back in screen px.
-- On-screen mode: set workspace attribute ScreensAShow to boss|bag|bag2|away|rebirth|confirm|settings|toasts (and ScreensAVp to phone|small|tablet|desktop);
-- the run builds that one screen and LEAVES it in StarterGui for a look. Set the attribute to "" and run again to remove it.
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Counters = require(Ui.Counters)
local BossPanel = require(Ui.BossPanel)
local BagPanel = require(Ui.BagPanel)
local Offline = require(Ui.Offline)
local Rebirth = require(Ui.Rebirth)
local Settings = require(Ui.Settings)
local Toasts = require(Ui.Toasts)
local Skin = require(game:GetService("ReplicatedStorage").Shared.Skin)
local U, C, N = Skin.Tokens.ui, Skin.Tokens.colors, Skin.Names
local Config = require(game:GetService("ReplicatedStorage").Shared.Config) -- M6 N12: Base.SELL_HOLD_S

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
		print(("ScreensA: FAIL %s%s"):format(what, detail and (" [" .. detail .. "]") or ""))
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
local function inScroll(o, stop)
	local p = o.Parent
	while p and p ~= stop do
		if p:IsA("ScrollingFrame") then
			return true
		end
		p = p.Parent
	end
	return false
end

local smallest = math.huge
-- every label of an open screen: fits its box, text >= 13 px on screen, clear of nothing hidden; buttons >= 44 px tall (touch) on screen
local function audit(tag, root, frame, touch)
	local panel = frame:FindFirstChild("Panel", true)
	check(panel ~= nil, tag .. ": panel exists")
	if not panel then
		return
	end
	local pr, rr = rect(root, panel), rect(root, root)
	-- M3-31: the manager's rule, every panel, header and button carries the stud tile (smooth parts are the kit's wells, rows, chips)
	check(panel:FindFirstChild("Studs") ~= nil, tag .. ": panel carries the stud tile")
	local sa = Kit.studAudit(frame)
	check(#sa.flat == 0, tag .. ": every surface carries the stud tile (" .. sa.studded .. " of " .. sa.checked .. ")", sa.flat[1])
	check(pr.x0 >= -0.5 and pr.y0 >= -0.5 and pr.x1 <= rr.x1 + 0.5 and pr.y1 <= rr.y1 + 0.5, tag .. ": panel inside the screen", fmt(pr) .. " of " .. fmt(rr))
	for _, o in ipairs(panel:GetDescendants()) do
		if o:IsA("TextLabel") and o.Visible and o.Text ~= "" and not inScroll(o, panel) then
			local px = o.TextSize * Kit.scale()
			smallest = math.min(smallest, px)
			check(px >= 13, tag .. ": text size " .. o.Name, ("%.1f px"):format(px))
			if not o.TextWrapped then
				check(o.TextBounds.X <= o.AbsoluteSize.X + 1.5, tag .. ": label fits " .. o.Name .. " '" .. o.Text .. "'", ("%.0f > %.0f"):format(o.TextBounds.X, o.AbsoluteSize.X))
			else
				check(o.TextBounds.Y <= o.AbsoluteSize.Y + 1.5, tag .. ": wrapped label fits " .. o.Name .. " '" .. string.sub(o.Text, 1, 24) .. "'", ("%.0f > %.0f"):format(o.TextBounds.Y, o.AbsoluteSize.Y))
			end
			local lr = rect(root, o)
			check(lr.x0 >= pr.x0 - 1 and lr.x1 <= pr.x1 + 1 and lr.y0 >= pr.y0 - 1 and lr.y1 <= pr.y1 + 1, tag .. ": label inside panel " .. o.Name, fmt(lr))
		elseif o:IsA("TextLabel") and o.Visible and inScroll(o, panel) then
			smallest = math.min(smallest, o.TextSize * Kit.scale())
		elseif o:IsA("TextButton") and o.Name == "Face" and o.Visible then
			local r = rect(root, o)
			check(r.y1 - r.y0 >= 43.5 or not touch, tag .. ": touch target " .. o.Parent.Name, ("%.1f px tall"):format(r.y1 - r.y0))
			check(r.x1 - r.x0 >= 43.5 or not touch, tag .. ": touch target wide " .. o.Parent.Name, ("%.1f px wide"):format(r.x1 - r.x0))
			check(inScroll(o, panel) or (r.x0 >= pr.x0 - 1 and r.x1 <= pr.x1 + 1 and r.y0 >= pr.y0 - 1 and r.y1 <= pr.y1 + 1), tag .. ": button inside panel " .. o.Parent.Name, fmt(r)) -- M5 P4: a scrolling body may hold it below the view
		end
	end
end

local function disabled(frame, name)
	local b = frame:FindFirstChild(name, true)
	local face = b and b:FindFirstChild("Face")
	return face ~= nil and face.BackgroundColor3 == C.disabledGrey
end
local function textOf(frame, name)
	local o = frame:FindFirstChild(name, true)
	return o and o.Text or ""
end
local function allText(frame)
	local t = {}
	for _, o in ipairs(frame:GetDescendants()) do
		if o:IsA("TextLabel") then
			table.insert(t, o.Text)
		end
	end
	return table.concat(t, "\n")
end

local BASE_FAKE = function(uid)
	return {
		plotId = 1, ownerUserId = 4242, spotsCap = 10, crateCount = 1,
		spots = {
			[1] = { uid = "4242-1", creatureId = "z1_t1", level = 3, income = 1.5, stamp = 0, padCash = 0, capSeconds = 7200, bought = false },
			[2] = { uid = "4242-2", creatureId = "z1_t4", level = 1, income = 12, stamp = 0, padCash = 0, capSeconds = 7200, bought = "pack" },
			[3] = { uid = "4242-3", creatureId = "z2_t5", level = 2, income = 40, stamp = 0, padCash = 0, capSeconds = 7200, bought = "spin" },
		},
	}
end

local function setup(v)
	Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
	BossPanel.build(); BagPanel.build(); Offline.build(); Rebirth.build(); Settings.build(); Toasts.build(Hud.root())
	BossPanel._testUserId, Rebirth._testUserId = 4242, 4242
	return Hud.root()
end

local function drive(show, root)
	if show == "boss" then
		Counters.setCash(1240)
		BossPanel.open({ uid = "4242-1", creatureId = "z1_t1", level = 3, income = 1.5, spot = 1 })
	elseif show == "bag" or show == "bag2" then
		Counters.setCash(1240)
		BagPanel.onState({ tier = 1, strengthLevel = 2, speedLevel = 1, nextStrengthCost = 400, nextSpeedCost = 100, autoOn = true, perfectOn = false, autoOwned = show == "bag2", perfectOwned = false })
		BagPanel.open()
	elseif show == "away" then
		Offline.show({ seconds = 4320, total = 21600, perBoss = {} })
	elseif show == "rebirth" or show == "confirm" then
		Counters.setPower(10.4e6); Rebirth.onProfile({ power = 10.4e6, rebirths = 0, spinTickets = 2, boughtCash = 5000, cash = 1240 })
		Rebirth.onBaseState(BASE_FAKE())
		Rebirth.onCrate({ items = {} })
		Rebirth.open()
		if show == "confirm" then Rebirth.openConfirm() end
	elseif show == "settings" then
		Settings.onProfile({ settings = { music = 0.8, effects = 1 } })
		Settings.open()
	elseif show == "toasts" then
		Toasts.notice("spotsFull"); Toasts.reason("cash"); Toasts.show("Rebirth 1! Your new run starts now.", "good")
	end
end

local show = workspace:GetAttribute("ScreensAShow")
if type(show) == "string" and show ~= "" then
	local vpKey = workspace:GetAttribute("ScreensAVp") or "phone"
	local v = VPS[1]
	for _, c in ipairs(VPS) do if c.key == vpKey then v = c end end
	local root = setup(v)
	drive(show, root)
	print(("ScreensA: left %s on screen at %s (set ScreensAShow to '' and run again to remove)"):format(show, v.name))
else
	local ok, err = pcall(function()
		-- numbers (B16)
		local cases = { [0] = "0", [999] = "999", [1240] = "1,240", [9999] = "9,999", [10000] = "10K", [48200] = "48.2K", [999999] = "999.9K", [1000000] = "1M", [10400000] = "10.4M", [9999999] = "9.9M", [1.3e9] = "1.3B", [4.3e9] = "4.3B", [650e6] = "650M", [1e12] = "1T" }
		for n, want in pairs(cases) do
			check(Counters.short(n) == want, "short(" .. n .. ")", Counters.short(n) .. " want " .. want)
		end
		-- follow-up: tiles built while the viewport is unsettled (tiny) must not stay tall (the two tall white panels), and a boolean spot must not error
		do
			local root = setup({ vp = Vector2.new(60, 30), mouse = true })
			Hud.setViewport(Vector2.new(1920, 1080), true)
			task.wait()
			for _, tl in ipairs(root:FindFirstChild("Tiles"):GetChildren()) do
				if tl:IsA("Frame") then
					local r = rect(root, tl)
					check(r.y1 - r.y0 <= 96 * Kit.scale() + 1 and r.x1 - r.x0 <= (U.iconBtnCellW + 6) * Kit.scale() + 1, "tile " .. tl.Name .. " stays small after a late scale change", fmt(r))
				end
			end
			local okb = pcall(function()
				Rebirth.onBaseState({ plotId = 1, ownerUserId = 4242, spotsCap = 10, crateCount = 0, spots = { [1] = false, [2] = BASE_FAKE().spots[2], [3] = { uid = "9-1", creatureId = "z1_t1", level = 1, income = 1, stamp = 0, padCash = 0, capSeconds = 1, bought = "spin" } } })
				BossPanel.onBaseState({ plotId = 1, ownerUserId = 4242, spots = { [1] = false } })
			end)
			check(okb, "boolean (empty) spots in Base.State do not error")
			Counters.setPower(10.4e6); Rebirth.onProfile({ power = 10.4e6, rebirths = 0, spinTickets = 0, boughtCash = 0 })
			check(Rebirth.numbers().bought == "1", "N6: only the player's own bought boss counts (uid 4242-2, not 9-1)", Rebirth.numbers().bought)
			-- a resent Offline.Summary leaves an open panel alone
			Offline.show({ seconds = 4320, total = 21600, perBoss = {} })
			local f0 = Hud.layer():FindFirstChild("Modal_Offline")
			Offline.show({ seconds = 7200, total = 99999, perBoss = {} })
			task.wait()
			check(Hud.layer():FindFirstChild("Modal_Offline") == f0 and (Hud.layer():FindFirstChild("Modal_Offline"):FindFirstChild("Collect", true) ~= nil), "a resent summary does not rebuild the open panel")
			Hud.destroy()
		end
		for _, v in ipairs(VPS) do
			local tag = v.name
			local root = setup(v)
			local touch = not v.mouse
			-- boss panel
			Counters.setCash(1240)
			BossPanel.open({ uid = "4242-1", creatureId = "z1_t1", level = 3, income = 1.5, spot = 1 })
			local f = Hud.layer():FindFirstChild("Modal_Boss")
			check(f ~= nil, tag .. ": boss panel opens")
			if f then
				audit(tag .. " boss", root, f, touch)
				check(textOf(f, "Title") == "CHOMP FROG", tag .. ": boss title", textOf(f, "Title"))
				local t = allText(f)
				check(t:find("%$1%.50/s") and t:find("%$1%.75/s"), tag .. ": earns now $1.50/s and after $1.75/s", t:gsub("\n", "|"))
				check(t:find("UPGRADE  %$53"), tag .. ": upgrade price from the curve ($53 at level 3: PACE-3 growth 1.33, was $51)")
				check(not disabled(f, "Upgrade"), tag .. ": upgrade enabled with cash 1240")
				Counters.setCash(10); BossPanel.onProfile({ cash = 10 }); task.wait()
				check(disabled(Hud.layer():FindFirstChild("Modal_Boss"), "Upgrade"), tag .. ": upgrade disabled with cash 10")
				BossPanel.onProfile({ cash = 5000 })
				BossPanel.onResult({ uid = "4242-1", ok = true, level = 4, nextCost = 66 }); task.wait()
				local t2 = allText(Hud.layer():FindFirstChild("Modal_Boss"))
				check(t2:find("LEVEL 4") and t2:find("UPGRADE  %$66"), tag .. ": Boss.Result level 4 and next cost 66 shown")
				-- M6-SEC H1: the price shown is Base.State's nextCost (the server's; the special's at max(B, zones beaten)), never re-derived from income
				BossPanel.onBaseState({ plotId = 1, ownerUserId = 4242, spots = { { uid = "4242-1", creatureId = "z1_t1", level = 4, income = 1.75, nextCost = 12e6, sell = 35 } } }); task.wait()
				local t2h = allText(Hud.layer():FindFirstChild("Modal_Boss") or Hud.layer())
				check(BossPanel.isOpen() and t2h:find("UPGRADE  %$12M") ~= nil, tag .. ": M6-SEC H1 Base.State's nextCost ($12M) is the price shown", (t2h:gsub("\n", "|")))
				-- M6-SEC M1: SELL shows the server's sale value (Base.State `sell`: rebirth and passes, no timed 2x), not 20 x the boosted income
				BossPanel.open({ uid = "4242-1", creatureId = "z1_t1", level = 3, income = 3, spot = 1, sell = 30 }); task.wait()
				local mb = Hud.layer():FindFirstChild("Modal_Boss")
				local sfm = mb and mb:FindFirstChild("Sell", true)
				check(sfm ~= nil and allText(sfm):find("SELL %$30") ~= nil, tag .. ": M6-SEC M1 SELL shows Base.State's sell ($30) while the income shows a timed 2x ($3/s)", sfm and allText(sfm))
				BossPanel.onBaseState({ plotId = 1, ownerUserId = 4242, spots = {} }); task.wait()
				check(not BossPanel.isOpen(), tag .. ": panel closes when its boss leaves the spot")
				-- M6 N12 (the manager: "is there no way to sell a boss?"): SELL $X on the placed boss's panel; the game designer's confirm rule
				-- (requirements/m6-design.md section 4): an ordinary boss sells on the second tap ("SELL FOR $X?", 3 s), a precious one (bought,
				-- Titan, level 5+, top earner, last boss: info.precious) only by holding the card's button. The sends are caught (edit mode).
				local Confirm = require(Ui.Confirm)
				local sent = {}
				local NetM = require(game:GetService("ReplicatedStorage").Shared.Net)
				local realGet = NetM.get
				NetM.get = function(fam, name)
					if fam == "Base" and name == "Sell" then
						return { FireServer = function(_, payload) table.insert(sent, payload) end }
					end
					return realGet(fam, name)
				end
				local function press(btn) for _, fn in ipairs(btn.callbacks) do fn() end task.wait() end
				local function sellFrame() local m = Hud.layer():FindFirstChild("Modal_Boss") return m and m:FindFirstChild("Sell", true) end
				-- REL-SELL-1 / REL-SELL-2 (the manager, 2026-12-01): every boss sells the same way: SELL opens the hold card (no double tap, no
				-- 3 s ask); an early release keeps the card open; a full hold sends exactly one sell.
				for _, case in ipairs({ { "ordinary (common)", false, nil, false }, { "bought", "spin", nil, true }, { "titan", false, "titan", true }, { "level 5+ / top earner / last boss", false, nil, true } }) do
					table.clear(sent)
					Confirm.close()
					BossPanel.open({ uid = "4242-1", creatureId = "z1_t1", level = 3, income = 1.5, spot = 2, bought = case[2], variant = case[3], precious = case[4] }); task.wait()
					local sb = BossPanel._sellButton
					local sf = sellFrame()
					check(sb ~= nil and sf ~= nil and allText(sf):find("SELL %$30") ~= nil, tag .. " N12 " .. case[1] .. ": the boss panel shows SELL $30 (20 x $1.50/s)", sf and allText(sf))
					if sb then
						press(sb); task.wait(0.05)
						check(Confirm.isOpen() and Confirm.kind() == "sellPlaced" and #sent == 0 and sb.root:GetAttribute("Armed") == nil, tag .. " SELL-1 " .. case[1] .. ": SELL opens the hold card (nothing sent, no double-tap ask)", tostring(Confirm.kind()))
						local t3 = allText(Hud.layer():FindFirstChild("Modal_Confirm") or Hud.layer())
						local line = (case[1] == "bought" and "bought with Robux") or (case[1] == "titan" and "Titan") or "earns $1.50/s"
						check(t3:find("earns $1.50/s", 1, true) ~= nil and t3:find(line, 1, true) ~= nil and t3:find("HOLD TO SELL $30", 1, true) ~= nil and t3:find("SELL FOR", 1, true) == nil, tag .. " N12 " .. case[1] .. ": the card says what it earns, the value, and HOLD TO SELL", (t3:gsub("%c", "|")))
						Confirm._beginHold(); task.wait(0.3); Confirm._endHold(); task.wait(0.1)
						check(#sent == 0 and Confirm.isOpen(), tag .. " SELL-2 " .. case[1] .. ": a short hold (0.3 s) sells nothing and the card stays open", #sent)
						if case[1] == "ordinary (common)" then
							task.wait(6.5) -- longer than the old 3 s ask and the 6 s suggested window: the card has no timer
							check(#sent == 0 and Confirm.isOpen(), tag .. " SELL-2 " .. case[1] .. ": still armed 6.5 s after the early release", #sent)
						end
						Confirm._beginHold(); task.wait(Config.Base.SELL_HOLD_S + 0.3)
						check(#sent == 1 and sent[1].spotIndex == 2 and sent[1].sure == true and not Confirm.isOpen(), tag .. " SELL-1 " .. case[1] .. ": a full hold (0.8 s) sends exactly one { spotIndex = 2, sure = true }", #sent)
					end
					task.wait(0.7)
				end
				-- REL-SELL-1: every entry point and every rarity shows the one hold label. The HUD's SELL tile (Base.sell) opens Confirm.sell:
				-- a common (z1_t1), a mid tier (z3_t3) and the highest (z6_t6); and the panel's SELL for the highest placed boss.
				for _, cid in ipairs({ "z1_t1", "z3_t3", "z6_t6" }) do
					table.clear(sent)
					Confirm.close()
					Confirm.sell({ creatureId = cid, level = 2, amount = 30, bought = false }); task.wait()
					local tc = allText(Hud.layer():FindFirstChild("Modal_Confirm") or Hud.layer())
					check(Confirm.kind() == "sell" and tc:find("HOLD TO SELL $30", 1, true) ~= nil and tc:find("TAP", 1, true) == nil, tag .. " SELL-1 carried " .. cid .. ": the card says HOLD TO SELL $30", (tc:gsub("%c", "|")))
					Confirm._beginHold(); task.wait(0.3); Confirm._endHold(); task.wait(0.1)
					check(#sent == 0 and Confirm.isOpen(), tag .. " SELL-2 carried " .. cid .. ": an early release keeps the card open, nothing sent", #sent)
					Confirm._beginHold(); task.wait(Config.Base.SELL_HOLD_S + 0.3)
					check(#sent == 1 and sent[1].spotIndex == nil and not Confirm.isOpen(), tag .. " SELL-1 carried " .. cid .. ": a full hold sends exactly one Base.Sell {}", #sent)
					task.wait(0.7)
				end
				table.clear(sent)
				BossPanel.open({ uid = "4242-1", creatureId = "z6_t6", level = 1, income = 1.5, spot = 3 }); task.wait()
				press(BossPanel._sellButton); task.wait(0.05)
				local tt = allText(Hud.layer():FindFirstChild("Modal_Confirm") or Hud.layer())
				check(Confirm.kind() == "sellPlaced" and tt:find("HOLD TO SELL $30", 1, true) ~= nil, tag .. " SELL-1 placed z6_t6 (highest): the card says HOLD TO SELL $30", (tt:gsub("%c", "|")))
				Confirm.close()
				NetM.get = realGet
				Confirm.close()
				BossPanel.close()
				-- TEAM CALL M6-ORC-ROO: the day-7 special's level cap, from Base.State (levelCap / capped / capZone). At the cap: the
				-- button in the kit's disabled look with no price, a line "Beat <zone> to unlock more levels"; under it: "Level a / cap";
				-- at 20: MAX LEVEL like any boss. Every state goes through the layout audit (fits, inside, 13 px, touch targets).
				local SPID = "sp_champ"
				local function capLineOf(m) local o = m and m:FindFirstChild("CapLine", true) return o and o.Text or nil end
				local function upText(m) local b = m and m:FindFirstChild("Upgrade", true) local fc = b and b:FindFirstChild("Face") local lb = fc and fc:FindFirstChild("Label", true) return lb and lb.Text or "" end
				local function clearOf(m, a, b)
					local oa, ob = m and m:FindFirstChild(a, true), m and m:FindFirstChild(b, true)
					if not (oa and ob) then return false end
					if ob:FindFirstChild("Face") then ob = ob.Face end
					if oa:FindFirstChild("Face") then oa = oa.Face end
					return not overlap(rect(root, oa), rect(root, ob))
				end
				local capWant = N.ui.boss.capLine and (N.ui.boss.capLine:gsub("{zone}", N.zones[3])) or "?"
				Counters.setCash(1e9); BossPanel.onProfile({ cash = 1e9 })
				BossPanel.open({ uid = "4242-9", creatureId = SPID, level = 6, income = 120, spot = 4, nextCost = 5000, sell = 2400, levelCap = 6, capped = true, capZone = 3 }); task.wait()
				local mc = Hud.layer():FindFirstChild("Modal_Boss")
				check(mc ~= nil and BossPanel.isOpen(), tag .. ": ROO the special's panel opens (level 6 at cap 6)")
				if mc then
					audit(tag .. " boss ROO at cap", root, mc, touch)
					check(disabled(mc, "Upgrade") and upText(mc) == N.ui.boss.upgrade, tag .. ": ROO at the cap: UPGRADE in the disabled look with no price (cash $1B)", upText(mc))
					check(capLineOf(mc) == capWant, tag .. ": ROO at the cap the line reads '" .. capWant .. "'", tostring(capLineOf(mc)))
					check(clearOf(mc, "CapLine", "Upgrade") and clearOf(mc, "CapLine", "PickUp") and clearOf(mc, "CapLine", "Sell"), tag .. ": ROO the cap line clears UPGRADE, PICK UP and SELL")
				end
				BossPanel.open({ uid = "4242-9", creatureId = SPID, level = 4, income = 100, spot = 4, nextCost = 5000, sell = 2000, levelCap = 6, capped = false, capZone = 3 }); task.wait()
				mc = Hud.layer():FindFirstChild("Modal_Boss")
				if mc then
					audit(tag .. " boss ROO under cap", root, mc, touch)
					local wantL = N.ui.boss.capLevel and (N.ui.boss.capLevel:gsub("{a}", "4"):gsub("{b}", "6")) or "?"
					check(not disabled(mc, "Upgrade") and upText(mc):find("%$5,000") ~= nil and capLineOf(mc) == wantL, tag .. ": ROO under the cap: UPGRADE $5,000 enabled and '" .. wantL .. "'", upText(mc) .. " / " .. tostring(capLineOf(mc)))
				else
					check(false, tag .. ": ROO under-cap panel opens")
				end
				-- the buy that reaches the cap (Boss.Result level 6) turns the panel to the capped state at once
				BossPanel.onResult({ uid = "4242-9", ok = true, level = 6, nextCost = 7000 }); task.wait()
				mc = Hud.layer():FindFirstChild("Modal_Boss")
				check(mc ~= nil and disabled(mc, "Upgrade") and capLineOf(mc) == capWant, tag .. ": ROO Boss.Result to level 6 (cap 6): disabled, the cap line", mc and tostring(capLineOf(mc)))
				-- Base.State raises the cap (zone 3 beaten: cap 10): the button comes back with its price, the line says 6 / 10
				BossPanel.onBaseState({ plotId = 1, ownerUserId = 4242, spots = { [4] = { uid = "4242-9", creatureId = SPID, level = 6, income = 120, nextCost = 7000, sell = 2400, levelCap = 10, capped = false, capZone = 4 } } }); task.wait()
				mc = Hud.layer():FindFirstChild("Modal_Boss")
				local want610 = N.ui.boss.capLevel and (N.ui.boss.capLevel:gsub("{a}", "6"):gsub("{b}", "10")) or "?"
				check(mc ~= nil and not disabled(mc, "Upgrade") and upText(mc):find("%$7,000") ~= nil and capLineOf(mc) == want610, tag .. ": ROO Base.State cap 10: UPGRADE $7,000 enabled, '" .. want610 .. "'", mc and (upText(mc) .. " / " .. tostring(capLineOf(mc))))
				-- level 20 at cap 20: any maxed boss
				BossPanel.open({ uid = "4242-9", creatureId = SPID, level = 20, income = 575, spot = 4, sell = 9000, levelCap = 20, capped = false }); task.wait()
				mc = Hud.layer():FindFirstChild("Modal_Boss")
				check(mc ~= nil and disabled(mc, "Upgrade") and upText(mc) == N.ui.boss.maxLevel and capLineOf(mc) == nil, tag .. ": ROO level 20: MAX LEVEL, no cap line", mc and (upText(mc) .. " / " .. tostring(capLineOf(mc))))
				-- the longest zone name fits at this viewport (Space Baseplate)
				BossPanel.open({ uid = "4242-9", creatureId = SPID, level = 16, income = 500, spot = 4, nextCost = 5000, sell = 2000, levelCap = 16, capped = true, capZone = 6 }); task.wait()
				mc = Hud.layer():FindFirstChild("Modal_Boss")
				if mc then audit(tag .. " boss ROO at cap 16", root, mc, touch) end
				check(mc ~= nil and capLineOf(mc) == (N.ui.boss.capLine and (N.ui.boss.capLine:gsub("{zone}", N.zones[6])) or "?"), tag .. ": ROO cap 16 names " .. N.zones[6], mc and tostring(capLineOf(mc)))
				BossPanel.close()
			end
			-- bag panel
			Counters.setCash(1240)
			BagPanel.onState({ tier = 1, strengthLevel = 2, speedLevel = 1, nextStrengthCost = 400, nextSpeedCost = 100, autoOn = false, perfectOn = false, autoOwned = false, perfectOwned = false })
			BagPanel.open()
			f = Hud.layer():FindFirstChild("Modal_Bag")
			if f then
				audit(tag .. " bag", root, f, touch)
				local rows = 0
				for _, o in ipairs(f:GetDescendants()) do if o.Name == "Row" then rows += 1 end end
				check(rows == 1 and f:FindFirstChild("BagHero", true) ~= nil, tag .. ": bag panel without Auto Punch: the hero block and one Row (Auto Punch; no Perfect row)", tostring(rows))
				local t = allText(f)
				-- M5 P5: the bag panel shows the bag only: no Punch Strength / Speed row, no cash price; an UPGRADES button opens the Upgrades screen
				check(t:find(string.upper(N.bags[1]), 1, true) ~= nil and t:find("x1.35", 1, true) ~= nil and t:find(N.bags[2], 1, true) ~= nil and t:find("%$") == nil, tag .. ": bag row names the bag, its Power and the next bag; no cash price", (t:gsub("\n", "|")))
				local buys = {}
				for _, o in ipairs(f:GetDescendants()) do
					if o.Name == "Buy" and o:FindFirstChild("Face") then
						table.insert(buys, o.Face.Label.Text)
					end
				end
				check(f:FindFirstChild("Upgrades", true) ~= nil and #buys == 1 and buys[1] == N.ui.bag.buy, tag .. ": an UPGRADES button; the only buy button is Auto Punch's BUY (no cash buy)", table.concat(buys, ","))
				BagPanel.onState({ tier = 1, strengthLevel = 2, speedLevel = 1, nextStrengthCost = 400, nextSpeedCost = 100, autoOn = true, perfectOn = false, autoOwned = true, perfectOwned = false }); task.wait()
				f = Hud.layer():FindFirstChild("Modal_Bag")
				rows = 0
				for _, o in ipairs(f:GetDescendants()) do if o.Name == "Row" then rows += 1 end end
				check(rows == 2, tag .. ": Perfect Auto Punch row appears for Auto Punch owners (hero + 2 rows)", tostring(rows))
				audit(tag .. " bag+perfect", root, f, touch)
				-- M75-MERGE: the top bag follows Config.Bag.tierMax() (7 with BAG7 on in Studio, 6 off); the flag-off wording is proved below
				local topT = Config.Bag.tierMax()
				BagPanel.onState({ tier = topT, strengthLevel = topT * Config.Bag.LEVELS_PER_TIER, speedLevel = 10, autoOn = true, perfectOn = true, autoOwned = true, perfectOwned = true }); task.wait()
				f = Hud.layer():FindFirstChild("Modal_Bag")
				check(allText(f):find(N.ui.bag.topTier, 1, true) ~= nil, tag .. ": the top bag says so (tier " .. topT .. ")")
				audit(tag .. " bag capped", root, f, touch)
				local hadB7 = workspace:GetAttribute("HFB_Flag_BAG7")
				workspace:SetAttribute("HFB_Flag_BAG7", "off")
				BagPanel.onState({ tier = 6, strengthLevel = 30, speedLevel = 10, autoOn = true, perfectOn = true, autoOwned = true, perfectOwned = true }); task.wait()
				f = Hud.layer():FindFirstChild("Modal_Bag")
				local offT = allText(f)
				check(Config.Bag.tierMax() == 6 and offT:find(N.ui.bag.topTier, 1, true) ~= nil and (N.bags[7] == nil or offT:find(N.bags[7], 1, true) == nil), tag .. ": BAG7 off: tier 6 is the top bag, as today (no seventh bag named)", (offT:gsub("\n", "|")))
				workspace:SetAttribute("HFB_Flag_BAG7", hadB7)
				BagPanel.close()
			end
			-- offline
			Offline.show({ seconds = 4320, total = 21600, perBoss = {} })
			f = Hud.layer():FindFirstChild("Modal_Offline")
			if f then
				audit(tag .. " away", root, f, touch)
				local t = allText(f)
				check(t:find("Away for 1 h 12 min%.") and t:find("%$21,600") and t:find("COLLECT"), tag .. ": away text, amount and Collect", t:gsub("\n", "|"))
				check(f:FindFirstChild("Close", true) == nil or not f:FindFirstChild("Close", true).Visible, tag .. ": no X on the away panel")
				Offline.onResult({ ok = true, amount = 21600 }); task.wait()
				check(not Offline.isOpen(), tag .. ": Offline.Result closes it")
			end
			-- rebirth
			Counters.setPower(312); Rebirth.onProfile({ power = 312, rebirths = 0, spinTickets = 2, boughtCash = 5000 })
			Rebirth.onBaseState(BASE_FAKE()); Rebirth.onCrate({ items = {} })
			Rebirth.open()
			f = Hud.layer():FindFirstChild("Modal_Rebirth")
			if f then
				check(f:FindFirstChild("Rebirth", true) == nil and f:FindFirstChild("NotReady", true) ~= nil, tag .. ": A17: no REBIRTH button under the requirement; a one-line well says what is missing")
				local need1 = Config.Rebirth.REQUIRED[1] -- PACE-2: the bar reads the live table (2M since M75-REBIRTH-2M, 2026-12-02)
				local have1 = need1 * 6 / 5 -- exact for whole numbers (2.4M), so the round-down counter reads it as is
				Counters.setPower(have1); Rebirth.onProfile({ power = have1 }); task.wait()
				f = Hud.layer():FindFirstChild("Modal_Rebirth")
				audit(tag .. " rebirth", root, f, touch)
				local t = allText(f)
				check(f:FindFirstChild("Rebirth", true) ~= nil and not disabled(f, "Rebirth"), tag .. ": rebirth button enabled at 1.2 x REQUIRED[1]")
				check(t:find("POWER " .. Counters.short(have1) .. " / " .. Counters.short(need1), 1, true) and t:find("Your 2 spin tickets") and t:find("Your 2 bought bosses") and t:find("%$5,000 bought cash") and t:find("Bag Power x2") and t:find("Boss income x1.5") and t:find("%+1 boss spot %(11 spots%)"), tag .. ": the player's own numbers on the rebirth screen", t:gsub("\n", "|"))
				check(textOf(f, "Title") == "REBIRTH 1", tag .. ": title REBIRTH 1")
				Rebirth.openConfirm()
				local cf = Hud.layer():FindFirstChild("Modal_RebirthConfirm")
				check(cf ~= nil and Rebirth.isOpen(), tag .. ": the confirm stacks over the rebirth screen")
				if cf then
					audit(tag .. " confirm", root, cf, touch)
					local ct = allText(cf)
					-- M7 W2 (CARRY_STACK, on in Studio): rebirth 1 also gives "carry 2 bosses at once, " in YOU GET (Ui/Rebirth.carryGain; "" with the flag off)
					local cg = Rebirth.carryGain and Rebirth.carryGain(Rebirth.numbers().n) or nil
					local getIn = "bag Power x2, boss income x1.5, +1 boss spot (11 spots), " .. (cg and ("carry " .. cg .. " bosses at once, ") or "") .. "and a rebirth star"
					check(ct:find("REBIRTH RESETS: your Power") and ct:find("your 2 spin tickets") and ct:find("your 2 bought bosses at their levels") and ct:find("pad cash resets%) and %$5,000 bought cash") and ct:find(getIn, 1, true) and ct:find("REBIRTH NOW%?") and ct:find("CANCEL"), tag .. ": confirm wording with the numbers" .. (cg and " (+ carry " .. cg .. ")" or ""), ct:gsub("\n", "|"))
					if cg then
						check(t:find("Carry " .. cg .. " bosses at once", 1, true) ~= nil, tag .. ": YOU GET column carries the carry line (CARRY_STACK on)", t:gsub("\n", "|"))
					end
					check(cf:FindFirstChild("Confirm", true) ~= nil, tag .. ": second press button exists")
				end
				Rebirth.close()
				check(not Rebirth.isOpen(), tag .. ": rebirth closes")
			end
			-- settings
			Settings.onProfile({ settings = { music = 0.8, effects = 1 } })
			Settings.open()
			f = Hud.layer():FindFirstChild("Modal_Settings")
			if f then
				audit(tag .. " settings", root, f, touch)
				local t = allText(f)
				check(t:find("MUSIC") and t:find("EFFECTS") and t:find("80%%") and t:find("100%%"), tag .. ": settings rows and percentages", t:gsub("\n", "|"))
				Settings.close()
			end
			-- toasts, tiles
			Toasts.notice("spotsFull"); Toasts.reason("cash"); Toasts.show("a", "good"); Toasts.show("b", "warn")
			local th = Toasts.instance()
			local n = 0
			for _, c in ipairs(th:GetChildren()) do if c:IsA("Frame") then n += 1 end end
			check(n == 3, tag .. ": at most 3 toasts", tostring(n))
			for _, c in ipairs(th:GetChildren()) do
				if c:IsA("Frame") then
					check(c:FindFirstChild("Studs") ~= nil, tag .. ": toast carries the stud tile")
				end
			end
			task.wait(0.1)
			local huss = Hud.huss.instance()
			local tr = rect(root, th)
			-- the visible toasts only
			for _, c in ipairs(th:GetChildren()) do
				if c:IsA("Frame") then
					local r = rect(root, c)
					check(r.x0 >= 0 and r.x1 <= rect(root, root).x1, tag .. ": toast on screen", fmt(r))
					if huss then
						check(not overlap(r, rect(root, huss)), tag .. ": toast clear of the Huss button", fmt(r) .. " vs " .. fmt(rect(root, huss)))
						local ring = Hud.huss.diameter and Hud.huss.diameter() or 120
						local hc = huss.AbsolutePosition + huss.AbsoluteSize / 2 - root.AbsolutePosition
						local rr = { x0 = hc.X - ring * Kit.scale() * 0.8, x1 = hc.X + ring * Kit.scale() * 0.8, y0 = hc.Y - ring * Kit.scale() * 0.8, y1 = hc.Y + ring * Kit.scale() * 0.8 }
						check(not overlap(r, rr), tag .. ": toast clear of the Huss ring (1.6x)", fmt(r) .. " vs " .. fmt(rr))
					end
					check(not overlap(r, rect(root, Counters.instance())), tag .. ": toast clear of the counter plates", fmt(r))
					local pr = Hud.prompts.instance()
					if pr then
						-- prompts only draw when shown; the holder is a fixed zone
						check(not overlap(r, rect(root, pr)), tag .. ": toast clear of the prompts zone", fmt(r) .. " vs " .. fmt(rect(root, pr)))
					end
				end
			end
			-- M3-31: HUD slots, stud tile on every HUD surface, the reserved event slot
			do
				local hudSa = Kit.studAudit(root)
				check(#hudSa.flat == 0 and hudSa.checked >= 5, tag .. ": HUD: every surface carries the stud tile (" .. hudSa.studded .. " of " .. hudSa.checked .. ")", hudSa.flat[1])
				for _, nm in ipairs({ "upgrades", "pets" }) do
					local tl = root:FindFirstChild("Tile_" .. nm, true)
					check(tl ~= nil and tl.Button.Face:FindFirstChild("Studs") ~= nil and tl:FindFirstChild("Label") ~= nil and tl.Label.Text ~= "", tag .. ": slot " .. nm .. " has stud face, icon area and label")
				end
				local fired = 0
				Hud.onOpen("upgrades", function() fired += 1 end)
				check(Hud.open("upgrades") == true, tag .. ": Hud.open(upgrades) reaches a registered screen")
				task.wait()
				check(fired == 1, tag .. ": the upgrades callback ran once", tostring(fired))
				-- M4-INT-1: the Pets screen registers on "pets" since M3-F9-6, so the no-screen case is a slot name nobody registers
				check(Hud.open("hfb_check_noscreen") == false, tag .. ": Hud.open of a slot with no screen registered answers false (never an error)")
				local ev = Hud.eventSlot()
				check(ev ~= nil and ev.Parent == root, tag .. ": the event banner slot is reserved")
				if ev then
					local er = rect(root, ev)
					local hs = Hud.huss.instance()
					check(not (hs and overlap(er, rect(root, hs))), tag .. ": event slot clear of the Huss button", fmt(er))
					check(not overlap(er, rect(root, Counters.instance())), tag .. ": event slot clear of the counter plates", fmt(er))
					check(er.x0 >= 0 and er.x1 <= rect(root, root).x1 and math.abs((er.x0 + er.x1) / 2 - rect(root, root).x1 / 2) < 2, tag .. ": event slot centred on screen", fmt(er))
				end
			end
			-- tiles row
			BagPanel.build() -- the bag tile
			local row = root:FindFirstChild("Tiles")
			local counters = Counters.instance()
			local rr = rect(root, row)
			check(not overlap(rr, rect(root, counters)), tag .. ": tile row clear of the counter plates", fmt(rr))
			for _, tl in ipairs(row:GetChildren()) do
				if tl:IsA("Frame") and tl.Visible then
					local b = tl:FindFirstChild("Face", true)
					local r = rect(root, b)
					check(r.y1 - r.y0 >= 43.5 or not touch, tag .. ": tile touch target " .. tl.Name, ("%.1f"):format(r.y1 - r.y0))
					if huss then
						check(not overlap(r, rect(root, huss)), tag .. ": tile clear of the Huss button " .. tl.Name)
					end
					check(r.y1 <= rect(root, root).y1 * 0.72, tag .. ": tile above the thumbstick zone " .. tl.Name, fmt(r))
				end
			end
			for _, c2 in ipairs(th:GetChildren()) do
				if c2:IsA("Frame") then
					check(not overlap(rect(root, c2), rr), tag .. ": toast clear of the tile row", fmt(rect(root, c2)) .. " vs " .. fmt(rr))
				end
			end
			Hud.destroy()
		end
	end)
	if not ok then
		failed += 1
		print("ScreensA: ERROR " .. tostring(err))
	end
	pcall(function() Hud.destroy() end)
	for _, g in ipairs(StarterGui:GetChildren()) do if g.Name == "HussHud" then g:Destroy() end end
	print(("ScreensA: %d passed, %d failed; smallest text on screen %.1f px"):format(passed, failed, smallest))
	print(failed == 0 and "ScreensA: PASS" or "ScreensA: FAIL")
end
