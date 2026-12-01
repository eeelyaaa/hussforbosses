if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- REL-CONSOLE (scripter-console, 2026-12-01; team/verification/release-console-controls.md): the CLIENT half of the gamepad check. Source of the
-- LocalScript StarterPlayer.StarterPlayerScripts.HFB_PadProbe that studio/checks/Gamepad.lua installs (guard line stripped). Runs once when the
-- place starts with Workspace.HFB_PadRun = true (set in EDIT mode with HFB_ForceInput = "gamepad", HFB_SaveOff = true, HFB_TutorialReset = true).
-- Reads the LIVE client (the module instances Main.client started). Rows go to the server as Profile.TestReport "pad<n>" (the server's log
-- prints them: "[HFB] TestReport pad<n> ...") and the last report is "padend" with the totals.
-- LIMIT (vault/patterns/studio-test-mode-facts.md): code can not press a real gamepad button (VirtualInputManager needs RobloxScript). So:
--   * Input's bindings run through Input._began / Input._ended with stand-in InputObjects (KeyCode + UserInputType Gamepad1): the same handler a
--     real press reaches. Roblox's own handlers (the engine's D-pad navigation, A on a selected button) can't be driven:
--   * D-pad / stick walking is checked as REACHABILITY: from the screen's default selection, every selectable button is reached by following
--     NextSelection* links, else the nearest selectable in that direction (an approximation of the engine's pick: the emulator confirms).
--   * "A" is the screen's own open/close call (what the button's Activated runs); "B" is Hud.padBack() (what Hud's ButtonB listener runs).
-- Rows: G1 bindings, G2 the HUD menu (L1), G3 each screen (default selection, reach, scroll-follow, B, cleared after close), G4 refresh keeps the
-- selection, G5 a stacked card returns the selection to the screen under it, G6 the restore after a Robux prompt, G7 the tutorial (Skip in the
-- menu, the skip question and B, the CLAIM card, the gamepad words, RT press and release), G8 console traps (Hit areas, the virtual cursor, the
-- touch controls), G9 text sizes at 1920 x 1080 on a console (no mouse scale), G10 no "tap" / "click" words on a screen while a gamepad is in use.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
if workspace:GetAttribute("HFB_PadRun") ~= true then return end
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lp = Players.LocalPlayer
local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))
local Skin = require(ReplicatedStorage.Shared.Skin)
local N = Skin.Names

local ps = lp:WaitForChild("PlayerScripts")
local UiF, CtlF = ps:WaitForChild("Ui"), ps:WaitForChild("Controllers")
local function req(folder, name)
	local m = folder:FindFirstChild(name)
	if not m then return nil end
	local ok, v = pcall(require, m)
	return ok and v or nil
end

local buf, sent, pass, fail = {}, 0, 0, 0
local fails = {}
local function flush()
	if #buf == 0 then return end
	sent += 1
	local json = HttpService:JSONEncode(buf)
	if #json > 1000 then json = json:sub(1, 1000) end
	pcall(function() Net.get("Profile", "TestReport"):FireServer({ name = "pad" .. sent, json = json }) end)
	buf = {}
	task.wait(0.25)
end
local function row(id, ok, what, detail)
	if ok == nil then
		table.insert(buf, ("%s|UNVERIFIED|%s|%s"):format(id, what, tostring(detail or "")))
	else
		if ok then pass += 1 else fail += 1; table.insert(fails, id) end
		table.insert(buf, ("%s|%s|%s|%s"):format(id, ok and "PASS" or "FAIL", what, tostring(detail or "")))
	end
	print(("PAD ROW %s"):format(buf[#buf]))
	if #buf >= 4 then flush() end
end
local function frames(n) for _ = 1, n or 2 do RunService.Heartbeat:Wait() end end

local Input = req(CtlF, "Input")
local Hud = req(UiF, "Hud")
local Kit = req(UiF, "Kit")
local ok0 = Input and Hud and Kit
if not ok0 then
	row("G0", false, "modules", "Input/Hud/Kit did not load")
	flush()
	pcall(function() Net.get("Profile", "TestReport"):FireServer({ name = "padend", json = "pass=0 fail=1" }) end)
	return
end
local t0 = os.clock()
while not (Hud.root() and Hud.topLayer()) and os.clock() - t0 < 20 do task.wait(0.2) end
task.wait(3) -- the screens' start() and the first State

local function stand(key, kind)
	return { KeyCode = key, UserInputType = kind or Enum.UserInputType.Gamepad1, Position = Vector3.zero, Delta = Vector3.zero, UserInputState = Enum.UserInputState.Begin }
end
local function press(key)
	Input._began(stand(key), false)
end
local function sel() return GuiService.SelectedObject end
local function nm(o) return o and o:GetFullName():gsub("^Players%.[^%.]+%.PlayerGui%.", "") or "nil" end

-- ---------------------------------------------------------------- G0: the input in use
row("G0", Input.kind() == "gamepad" and Kit.padActive(), "the input in use reads gamepad (ForceInput)", Input.kind())

-- ---------------------------------------------------------------- G1: bindings (docs/controls.md, gamepad column)
do
	local GP = Enum.UserInputType.Gamepad1
	local want = { { Enum.KeyCode.ButtonR2, "punch" }, { Enum.KeyCode.ButtonX, "interact" }, { Enum.KeyCode.ButtonB, "run" }, { Enum.KeyCode.DPadDown, "sell" },
		{ Enum.KeyCode.ButtonY, "drop" }, { Enum.KeyCode.DPadUp, "shop" }, { Enum.KeyCode.ButtonL1, "menu" } }
	local bad = {}
	for _, w in ipairs(want) do
		local a = Input.route(w[1], GP)
		if a ~= w[2] then table.insert(bad, w[1].Name .. "->" .. tostring(a)) end
	end
	row("G1a", #bad == 0, "every gamepad row of docs/controls.md routes to its action (R2 punch, X interact, B run, down sell, Y drop, up shop, L1 menu)", table.concat(bad, ","))
	row("G1b", Input.route(Enum.KeyCode.B, Enum.UserInputType.Keyboard) == "shop", "keyboard B routes to shop (was unbound: Controllers/Shop listened for an action nothing fired)", tostring(Input.route(Enum.KeyCode.B, Enum.UserInputType.Keyboard)))
	-- the shop's D-pad up really opens it (Input -> Controllers/Shop.toggle)
	local ShopCtl = req(CtlF, "Shop")
	if ShopCtl then
		if ShopCtl.isOpen() then ShopCtl.close() end
		Kit.padClear(nil)
		frames(2)
		press(Enum.KeyCode.DPadUp)
		task.wait(0.4)
		row("G1c", ShopCtl.isOpen(), "D-pad up opens the shop", tostring(ShopCtl.isOpen()))
		if ShopCtl.isOpen() then
			-- with the shop's selection held, D-pad up is the menu's (it does not close the shop) and B closes it
			press(Enum.KeyCode.DPadUp)
			task.wait(0.3)
			row("G1d", ShopCtl.isOpen() and sel() ~= nil, "with a selection in the shop, D-pad up walks the menu (does not toggle the shop)", nm(sel()))
			Hud.padBack()
			task.wait(0.4)
			row("G1e", not ShopCtl.isOpen() and sel() == nil, "B closes the shop and the selection clears", nm(sel()))
		end
	end
	-- R2: the Huss press and release, from the gamepad (counts in Input; the hold opens on the server's terms)
	local before = (Input.counts["punch:gamepad"] or 0)
	local upBefore = (Input.counts["punchUp:gamepad"] or 0)
	Input._began(stand(Enum.KeyCode.ButtonR2), false)
	task.wait(0.3)
	Input._ended(stand(Enum.KeyCode.ButtonR2))
	task.wait(0.1)
	row("G1f", (Input.counts["punch:gamepad"] or 0) == before + 1 and (Input.counts["punchUp:gamepad"] or 0) == upBefore + 1, "right trigger: one Huss press and its release (source gamepad)",
		("press %d->%d up %d->%d"):format(before, Input.counts["punch:gamepad"] or 0, upBefore, Input.counts["punchUp:gamepad"] or 0))
	-- B with a selection does not also fire "run" (the fight's Run)
	local runBefore = Input.counts["run:gamepad"] or 0
	Hud.padMenu()
	frames(2)
	press(Enum.KeyCode.ButtonB)
	task.wait(0.1)
	row("G1g", (Input.counts["run:gamepad"] or 0) == runBefore, "B while a menu holds the selection is the menu's (no Run from a fight)", ("run %d->%d"):format(runBefore, Input.counts["run:gamepad"] or 0))
	Kit.padClear(nil)
	press(Enum.KeyCode.ButtonB)
	task.wait(0.1)
	row("G1h", (Input.counts["run:gamepad"] or 0) == runBefore + 1, "B with no selection is Run (docs/controls.md)", ("run %d"):format(Input.counts["run:gamepad"] or 0))
end
flush()

-- ---------------------------------------------------------------- reachability (approximation of the engine's D-pad pick)
local DIRS = { Up = Vector2.new(0, -1), Down = Vector2.new(0, 1), Left = Vector2.new(-1, 0), Right = Vector2.new(1, 0) }
local function center(o) return o.AbsolutePosition + o.AbsoluteSize / 2 end
local function stopsIn(container)
	local out = {}
	for _, d in ipairs(container:GetDescendants()) do
		if Kit.padStop(d) then table.insert(out, d) end
	end
	return out
end
local function step(from, dir, stops)
	local explicit = from["NextSelection" .. dir]
	if explicit then return explicit end
	local c0, d = center(from), DIRS[dir]
	local best, bs = nil, nil
	for _, o in ipairs(stops) do
		if o ~= from then
			local v = center(o) - c0
			local along = v.X * d.X + v.Y * d.Y
			if along > 1 then
				local across = math.abs(v.X * d.Y - v.Y * d.X)
				local score = along + 2 * across
				if not bs or score < bs then best, bs = o, score end
			end
		end
	end
	return best
end
local function reach(start, stops)
	local seen, queue = { [start] = true }, { start }
	while #queue > 0 do
		local o = table.remove(queue, 1)
		for dir in pairs(DIRS) do
			local n = step(o, dir, stops)
			if n and not seen[n] and table.find(stops, n) then
				seen[n] = true
				table.insert(queue, n)
			end
		end
	end
	local missing = {}
	for _, o in ipairs(stops) do
		if not seen[o] then table.insert(missing, o.Parent and o.Parent.Name .. "." .. o.Name or o.Name) end
	end
	return missing
end
local function inView(o)
	local c = o.Parent
	while c and not c:IsA("LayerCollector") do
		if c:IsA("ScrollingFrame") then
			local top = o.AbsolutePosition.Y - c.AbsolutePosition.Y
			local bottom = top + o.AbsoluteSize.Y
			if top < -1 or bottom > c.AbsoluteWindowSize.Y + 1 then return false, ("%s top %.0f bottom %.0f window %.0f"):format(c.Name, top, bottom, c.AbsoluteWindowSize.Y) end
		end
		c = c.Parent
	end
	return true
end
local function tapWords(root)
	local hits = {}
	for _, d in ipairs(root:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" and Kit.padDrawn(d) then
			local t = " " .. string.lower(d.Text) .. " "
			-- an instruction: "Tap ..." / "Click ..." opening the text or a sentence (a description such as "every auto tap" is a game word)
			if t:find("^%s*tap%s") or t:find("^%s*click%s") or t:find("[%.!%?]%s+tap%s") or t:find("[%.!%?]%s+click%s") or t:find("%Wtap or%W") then table.insert(hits, d.Text:sub(1, 40)) end
		end
	end
	return hits
end

-- ---------------------------------------------------------------- G2: the HUD menu (L1)
do
	Kit.padClear(nil)
	frames(2)
	press(Enum.KeyCode.ButtonL1)
	task.wait(0.2)
	local s = sel()
	local onHud = s ~= nil and Hud.padOnHud(s)
	row("G2a", onHud, "L1 puts the selection on a HUD slot", nm(s))
	local tiles = {}
	for _, d in ipairs(Hud.root():GetDescendants()) do
		if d.Name == "Face" and d:IsA("GuiButton") and Hud.padOnHud(d) and Kit.padStop(d) then table.insert(tiles, d) end
	end
	local names = {}
	for _, f in ipairs(tiles) do
		local h = f:FindFirstAncestorWhichIsA("Frame")
		while h and not h.Name:match("^Tile_") and h.Parent do h = h.Parent end
		table.insert(names, h and h.Name or f.Name)
	end
	row("G2b", #tiles >= 5, "visible HUD slots", ("%d: %s"):format(#tiles, table.concat(names, ",")))
	if s then
		local miss = reach(s, tiles)
		row("G2c", #miss == 0, "every visible slot is reached from the first by the D-pad (NextSelection links)", table.concat(miss, ","))
	end
	local img = lp.PlayerGui.SelectionImageObject
	row("G2d", img ~= nil and img:GetAttribute("PadSelection") == true, "the selection look is the kit's ring (PlayerGui.SelectionImageObject)", img and img.Name or "default")
	press(Enum.KeyCode.ButtonL1)
	task.wait(0.1)
	row("G2e", sel() == nil, "L1 again leaves the menu", nm(sel()))
	Hud.padMenu()
	frames(2)
	local what = Hud.padBack()
	row("G2f", sel() == nil and what == "menu", "B leaves the menu", tostring(what) .. " " .. nm(sel()))
end
flush()

-- ---------------------------------------------------------------- G7 (first, while the tutorial runs): Skip, the question, CLAIM, words
local TutUi, TutCtl = req(UiF, "Tutorial"), req(CtlF, "Tutorial")
do
	if TutUi and TutCtl then
		task.wait(1)
		local skipFace, skipRoot, forced = nil, nil, false
		pcall(function()
			local g = lp.PlayerGui:FindFirstChild("HFB_Tutorial")
			skipRoot = g and g:FindFirstChild("Skip", true)
			skipFace = skipRoot and skipRoot:FindFirstChild("Face")
		end)
		if skipRoot and not skipRoot.Visible then
			skipRoot.Visible = true -- step 1 has no Skip (not skippable there): shown for this row only, put back below
			forced = true
			frames(2)
		end
		if skipFace and Kit.padDrawn(skipFace) then
			Hud.padMenu()
			frames(2)
			local first = sel()
			local up = first and first.NextSelectionUp
			local hops = 0
			while up and up ~= skipFace and hops < 3 do up = up.NextSelectionRight; hops += 1 end
			row("G7a", up == skipFace, "the tutorial's Skip is in the HUD menu (up from the top slot)" .. (forced and " [Skip shown by the probe: step 1 hides it]" or ""), nm(first) .. " up-> " .. nm(first and first.NextSelectionUp))
			Kit.padClear(nil)
			if forced then skipRoot.Visible = false end
		else
			row("G7a", nil, "the tutorial's Skip is in the HUD menu", "Skip not showing at this step")
		end
		TutUi.askSkip()
		frames(2)
		local s = sel()
		row("G7b", s ~= nil and s.Parent ~= nil and s.Parent.Name == "Keep", "the skip question selects KEEP GOING", nm(s))
		local what = Hud.padBack()
		frames(2)
		row("G7c", not TutUi.confirmOpen() and what == "handler" and sel() == nil, "B answers the skip question (KEEP GOING) and the selection clears", tostring(what))
		-- the CLAIM card (UI only: CLAIM is not pressed)
		TutUi.showReward({})
		local t1 = os.clock()
		while os.clock() - t1 < 6 and not (sel() and sel().Parent and sel().Parent.Name == "Claim") do task.wait(0.1) end
		row("G7d", sel() ~= nil and sel().Parent ~= nil and sel().Parent.Name == "Claim", "the T14 card selects CLAIM (A claims)", nm(sel()))
		TutUi.closeReward()
		frames(2)
		row("G7e", sel() == nil, "the card's close clears the selection", nm(sel()))
		-- the words
		local fill = TutCtl._fillLine
		if fill then
			local bad = {}
			for _, k in ipairs({ "firstHuss", "counter", "counterRetry", "counterLost" }) do
				local l = fill(k) or ""
				if string.find(string.lower(l), "tap", 1, true) then table.insert(bad, k .. "=" .. l) end
			end
			row("G7f", #bad == 0, "the tutorial lines that said Tap read RT on a gamepad", table.concat(bad, "; "))
			row("G7g", fill("firstHuss") == N.ui.tutorial.firstHussPad, "firstHuss on a gamepad", tostring(fill("firstHuss")))
		end
	else
		row("G7", false, "tutorial modules", "not loaded")
	end
end
flush()

-- skip the tutorial the way SKIP does (Tutorial.Skip { confirmed }): the screens below are not held by it
if TutCtl and TutCtl.skip then
	TutCtl.skip()
	local t1 = os.clock()
	while Hud.tutorialHolds() and os.clock() - t1 < 8 do task.wait(0.2) end
	task.wait(1)
	row("G7h", nil, "the tutorial's SKIP request at step 1 (the server allows a skip only where the Skip shows; the screens below open anyway)", "holds=" .. tostring(Hud.tutorialHolds()))
end
-- a stray modal opened by the skip (Rewards after T14 is not; StarterOffer may be queued): close everything
local function closeAll()
	for _ = 1, 6 do
		local m = Hud.topModal()
		if not m then break end
		m.close()
	end
	Kit.padClear(nil)
	task.wait(0.3)
end
closeAll()

-- ---------------------------------------------------------------- G3: every screen
local ShopCtl, SpinCtl = req(CtlF, "Shop"), req(CtlF, "Spin")
local Rebirth, Settings, BagPanel, SpinUi, StarterOffer, Offline, DropConfirm, Upgrades =
	req(UiF, "Rebirth"), req(UiF, "Settings"), req(UiF, "BagPanel"), req(UiF, "Spin"), req(UiF, "StarterOffer"), req(UiF, "Offline"), req(UiF, "DropConfirm"), req(UiF, "Upgrades")
local SCREENS = {
	{ "shop", function() ShopCtl.open() end },
	{ "upgrades", function() Hud.open("upgrades") end },
	{ "pets", function() Hud.open("pets") end },
	{ "rewards", function() Hud.open("rewards") end },
	{ "rebirth", function() Rebirth.toggle() end },
	{ "settings", function() Settings.toggle() end },
	{ "bag", function() BagPanel.open() end },
	{ "spin", function() SpinUi.open() end },
	{ "starter", function() StarterOffer.reset(); StarterOffer.show() end, free = true },
	{ "offline", function() Offline.show({ seconds = 3600, total = 1234, perBoss = {} }) end, noClose = true, free = true },
	{ "drop", function() DropConfirm.open({ creatureId = "z1_t1", level = 1, bought = false, titan = false, origin = "fight" }) end },
	{ "dropTitan", function() DropConfirm.open({ creatureId = "z1_t6", level = 1, bought = false, titan = true, origin = "fight" }) end },
}
local tapHits = {}
for i, sc in ipairs(SCREENS) do
	local id = "G3." .. sc[1]
	closeAll()
	-- the starter offer and "while you were away" wait for the tutorial (Hud.tutorialHolds) and the offer for nothing owned: in this probe
	-- only, the hold reads false while they open (client-side, the probe's own copy of the session; nothing is sent)
	local realHolds = Hud.tutorialHolds
	if sc.free then Hud.tutorialHolds = function() return false end end
	local okOpen, err = pcall(sc[2])
	Hud.tutorialHolds = realHolds
	local t1 = os.clock()
	while os.clock() - t1 < 2 and not Hud.topModal() do task.wait(0.05) end
	task.wait(0.35) -- the open pop and the deferred focus
	local m = Hud.topModal()
	if not m or not m.frame then
		row(id, nil, "opens", okOpen and "did not open here (refused by its controller in this state)" or tostring(err))
	else
		local s = sel()
		row(id .. "a", s ~= nil and s:IsDescendantOf(m.frame), "opens with a selection inside it", nm(s))
		local stops = stopsIn(m.frame)
		if s and s:IsDescendantOf(m.frame) then
			local miss = reach(s, stops)
			row(id .. "b", #miss == 0, ("every button is reached by the D-pad (%d stops)"):format(#stops), table.concat(miss, ","):sub(1, 160))
		end
		-- scroll-follow: the last stop inside a scrolling frame comes into view when selected
		local last, lastY = nil, -math.huge
		for _, o in ipairs(stops) do
			if o:FindFirstAncestorWhichIsA("ScrollingFrame") and o.AbsolutePosition.Y > lastY then last, lastY = o, o.AbsolutePosition.Y end
		end
		if last then
			GuiService.SelectedObject = last
			task.wait(0.15)
			local okV, why = inView(last)
			local first2 = nil
			for _, o in ipairs(stops) do
				if o:FindFirstAncestorWhichIsA("ScrollingFrame") and (not first2 or o.AbsolutePosition.Y < first2.AbsolutePosition.Y) then first2 = o end
			end
			if first2 then GuiService.SelectedObject = first2; task.wait(0.15) end
			local okV2 = first2 == nil or inView(first2)
			row(id .. "c", okV and okV2, "a scrolling list follows the selection (last row, then back to the first)", why or "")
		end
		for _, h in ipairs(tapWords(m.frame)) do table.insert(tapHits, sc[1] .. ": " .. h) end
		-- B
		local what = Hud.padBack()
		task.wait(0.3)
		if sc.noClose then
			row(id .. "d", m.isOpen() and sel() ~= nil, "B does not close it (no X: Collect is the way out) and the selection stays", tostring(what))
			m.close()
			task.wait(0.2)
			row(id .. "e", sel() == nil, "after it closes the selection is clear", nm(sel()))
		else
			row(id .. "d", not m.isOpen(), "B closes it", tostring(what))
			row(id .. "e", sel() == nil, "after it closes the selection is clear (the D-pad shortcuts work again)", nm(sel()))
		end
	end
end
flush()

-- ---------------------------------------------------------------- G4: refresh keeps the selection; G5 stacked; G6 restore
do
	closeAll()
	Hud.open("upgrades")
	task.wait(0.6)
	local m = Hud.topModal()
	if m and m.frame then
		local stops = stopsIn(m.frame)
		local pick = stops[math.min(3, #stops)]
		GuiService.SelectedObject = pick
		local before = pick and (pick.Parent and pick.Parent.Name .. "." .. pick.Name)
		m.refresh()
		task.wait(0.4)
		local s = sel()
		local after = s and s.Parent and s.Parent.Name .. "." .. s.Name
		row("G4", s ~= nil and s ~= pick and after == before and s:IsDescendantOf(m.frame), "a screen rebuilt under the selection selects the same button again", tostring(before) .. " -> " .. tostring(after))
		-- G5: DROP card on top; closing it gives the selection back to Upgrades
		DropConfirm.open({ creatureId = "z1_t1", level = 1, bought = false, titan = false, origin = "fight" })
		task.wait(0.4)
		local top = Hud.topModal()
		row("G5a", top ~= m and sel() ~= nil and top.frame ~= nil and sel():IsDescendantOf(top.frame), "a card over a screen takes the selection", nm(sel()))
		local nameS = sel() and sel().Parent and sel().Parent.Name
		row("G5b", nameS == "Cancel", "the DROP card selects CANCEL first (the safe answer)", tostring(nameS))
		Hud.padBack()
		task.wait(0.4)
		row("G5c", m.isOpen() and sel() ~= nil and sel():IsDescendantOf(m.frame), "closing the card gives the selection back to the screen under it", nm(sel()))
		-- G6: a Robux prompt took the selection away and closed
		local want = sel()
		GuiService.SelectedObject = nil
		frames(2)
		local restored = Kit.padRestore()
		row("G6", restored and sel() == want, "after a Robux prompt (or Roblox's menu) closes, the game's selection comes back", nm(sel()))
		closeAll()
	else
		row("G4", false, "Upgrades opens", "no modal")
	end
end
flush()

-- ---------------------------------------------------------------- G8: console traps
do
	local selHits = {}
	for _, d in ipairs(lp.PlayerGui:GetDescendants()) do
		if d:IsA("GuiButton") and d.Name == "Hit" and d.Selectable then table.insert(selHits, d.Parent and d.Parent.Name or "?") end
	end
	row("G8a", #selHits == 0, "no invisible Hit area is a gamepad stop (Kit buttons and the Huss button)", table.concat(selHits, ","):sub(1, 160))
	local okG, GS = pcall(game.GetService, game, "GamepadService")
	local cur = okG and GS and GS.GamepadCursorEnabled
	row("G8b", cur ~= true, "the virtual cursor is off (selection navigation is the game's way)", tostring(cur))
	local touchGui = lp.PlayerGui:FindFirstChild("TouchGui")
	row("G8c", nil, "Roblox's touch controls (jump button, thumbstick)", touchGui and ("TouchGui present, Enabled=" .. tostring(touchGui.Enabled) .. " (engine-owned: shown on touch devices only)") or "no TouchGui (none on a console)")
	local hb = Hud.huss
	row("G8d", nil, "the Huss button on a gamepad", "drawn on every input (it carries the hold bar, pips and the LET GO tag; RT presses it: Input.onPressed). Look in the emulator")
end
flush()

-- ---------------------------------------------------------------- G9: text sizes at 1920 x 1080 on a console (no mouse scale)
do
	closeAll()
	Hud.setViewport(Vector2.new(1920, 1080), false)
	task.wait(0.4)
	local function minText(root)
		local best, who = math.huge, ""
		for _, d in ipairs(root:GetDescendants()) do
			if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" and Kit.padDrawn(d) and d.TextTransparency < 0.9 then
				local px = if d.TextScaled then d.TextBounds.Y else d.TextSize * Kit.scale()
				if px > 0 and px < best then best, who = px, d.Name .. "(" .. d.Text:sub(1, 16) .. ")" end
			end
		end
		return best, who
	end
	local hpx, hwho = minText(Hud.root())
	row("G9a", nil, ("HUD smallest text at 1920x1080, scale %.2f"):format(Kit.scale()), ("%.1f px %s"):format(hpx, hwho))
	ShopCtl.open()
	task.wait(0.6)
	local m = Hud.topModal()
	if m and m.frame then
		local spx, swho = minText(m.frame)
		row("G9b", nil, "shop smallest text at 1920x1080", ("%.1f px %s"):format(spx, swho))
	end
	closeAll()
	Hud.setViewport(nil, nil)
	task.wait(0.3)
end

-- ---------------------------------------------------------------- G10: tap / click words on screens
row("G10", #tapHits == 0, "no screen tells a gamepad player to tap or click", table.concat(tapHits, " | "):sub(1, 300))
flush()
print(("PAD TOTAL pass=%d fail=%d fails=%s"):format(pass, fail, table.concat(fails, ",")))
pcall(function() Net.get("Profile", "TestReport"):FireServer({ name = "padend", json = ("pass=%d fail=%d fails=%s"):format(pass, fail, table.concat(fails, ",")) }) end)
