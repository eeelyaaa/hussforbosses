if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- PTR-3 (gui-playtime): the PLAYTIME tab (Ui/Rewards), the countdown chip (Ui/Hud), the "!" (Ui/Alerts), driven by stand-in PlaytimeRewards.State
-- payloads (Ui/Playtime.onState) and a fake monotonic clock, so nothing needs the server or a profile. Touches no player profile and no HFB_ attribute.
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensPlaytime.lua")     (edit mode, after a sync)
--   P1 off: no State, or a State that says off: no tab bar, no chip, no "!"; the screen is the daily screen
--   P2 on, a gift ready: the screen opens on PLAYTIME; tab bar with a "!" on PLAYTIME; 8 tiles, states ready / locked / next, gold outline on the 8th
--   P3 layout at every viewport: every tile inside the body and the panel, no overlap between tiles, no clipped or hidden text, no text under the
--      floor, touch targets, every surface studded (strict)
--   P4 the countdown ticks (tile, top line, chip) from the State and the fake clock; paused freezes; the track fills
--   P5 claims: a ready tile sends PlaytimeRewards.Claim once with the quote key (a second press sends nothing); a locked tile sends nothing;
--      the moment plays and ends; the next State draws the tile claimed; stale asks for a fresh State and claims once more; refusals toast
--   P6 the big gift: the celebrate card after the stamp
--   P7 the "!" rule (Ui/Alerts): only claimable > 0 with the feature on and the tutorial done; never held, never off
--   P8 the chip: beside the Rewards slot, GIFT! on cash green when ready, hidden when held / all claimed / off / another slot in its place;
--      clear of the Huss button, the thumb zone, the jump button, the counters and the event banner; inside the safe area (a simulated notch at 874 x 402)
--   P9 the gamepad: the link graph reaches both tabs and all 8 tiles, 2 x 4 with no wrap, up from the top row returns to the tab; B closes
--   P10 garbage payloads raise nothing
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Rewards = require(Ui.Rewards)
local Alerts = require(Ui.Alerts)
local Playtime = require(Ui.Playtime)
local HussButton = require(Ui.HussButton)
local Counters = require(Ui.Counters)
local Config = require(ReplicatedStorage.Shared.Config)
local Skin = require(ReplicatedStorage.Shared.Skin)
local C, N, U = Skin.Tokens.colors, Skin.Names, Skin.Tokens.ui
local PT = Config.UiScreens.PLAYTIME

local VPS = {
	{ name = "phone floor 640x300", vp = Vector2.new(640, 300), mouse = false },
	{ name = "phone 874x402 + notch", vp = Vector2.new(874, 402), mouse = false, insets = { left = 62, top = 0, right = 62, bottom = 21 } },
	{ name = "tablet 1180x820", vp = Vector2.new(1180, 820), mouse = false },
	{ name = "desktop 1920x1080", vp = Vector2.new(1920, 1080), mouse = true },
}
local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then passed += 1 else failed += 1 print(("ScreensPlaytime: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or "")) end
end
local function find(root, name) return root and root:FindFirstChild(name, true) end
local function hasText(tree, str)
	for _, d in ipairs(tree:GetDescendants()) do
		if d:IsA("TextLabel") and string.find(d.Text, str, 1, true) then return true end
	end
	return false
end
local function rectOf(o) return o.AbsolutePosition, o.AbsolutePosition + o.AbsoluteSize end
local function overlap(a, b, slack)
	slack = slack or 0
	local a0, a1 = rectOf(a)
	local b0, b1 = rectOf(b)
	return a0.X < b1.X - slack and a1.X > b0.X + slack and a0.Y < b1.Y - slack and a1.Y > b0.Y + slack
end

local sent = {}
Rewards._fire = function(family, name, payload) table.insert(sent, { family = family, name = name, payload = payload }) end
local function sentCount(family, name) local n = 0 for _, s in ipairs(sent) do if s.family == family and s.name == name then n += 1 end end return n end
local fakeNow = 5000
local realClock = Playtime._clock
Playtime._clock = function() return fakeNow end
Rewards._now = function() return 1000000 end
Rewards._svc = { isMember = function() return true end, joinPrompt = function() return "None" end, canInvite = function() return true end, invite = function() return true end }

-- the ladder as the server sends it (section 4.2): index, at, kind, cash / boost / seconds, state
local AT = { 120, 300, 600, 900, 1200, 1800, 2700, 3600 }
local CASH = { [1] = 300, [3] = 33000, [5] = 810000, [7] = 40000000, [8] = 300000000 }
local function gifts(seconds, claimed)
	local out = {}
	for i = 1, 8 do
		local g = { index = i, at = AT[i] }
		if i == 2 or i == 6 then g.kind, g.boost, g.seconds = "boost", "power2x", (i == 2 and 300 or 600)
		elseif i == 4 then g.kind, g.boost, g.seconds = "boost", "income2x", 300
		elseif i == 8 then g.kind, g.cash, g.boost, g.seconds = "both", CASH[8], "income2x", 600
		else g.kind, g.cash = "cash", CASH[i] end
		g.state = if claimed and claimed[i] then "claimed" elseif seconds >= AT[i] then "ready" else "locked"
		out[i] = g
	end
	return out
end
local function stateOf(seconds, o)
	o = o or {}
	local gs = gifts(seconds, o.claimed)
	local ready = 0
	for _, g in ipairs(gs) do if g.state == "ready" then ready += 1 end end
	return { enabled = true, day = 20000, seconds = seconds, active = o.active ~= false, held = o.held == true, claimable = if o.held then 0 else ready, gifts = gs, quoteKey = o.key or "q1", expiresAt = 1000300, nextDayAt = 1000000 + 6 * 3600 + 12 * 60, nowUnix = 1000000 }
end
local function dailyState(index, claimable, groupDone)
	return { daily = { index = index, claimable = claimable, lastDay = if claimable then 0 else 20000, weeks = 0, nextDayAt = 1000000 + 5 * 3600 }, group = { rewarded = groupDone == true, claimable = not groupDone, enabled = true, cash = 1500, seconds = 1800 }, invite = { total = 0, today = 0, cap = 5, cash = 1200, welcome = false, claimable = false } }
end
local function dailyQuote(index, claimable)
	local cards = {}
	for i, row in ipairs(Config.Rewards.DAILY) do
		local c = { kind = row.kind }
		if row.kind == "boost" then c.boost, c.seconds = row.boost, row.seconds else c.cash = 1000 * i end
		if row.kind == "boss" then c.creatureId = "z2_t4" end
		cards[i] = c
	end
	return { quoteKey = "k" .. index, expiresAt = 1000300, day = 20000, index = index, claimable = claimable, cards = cards, nextDayAt = 1000000 + 5 * 3600 }
end
local function feedDaily(claimable)
	Rewards.onQuote(dailyQuote(2, claimable))
	Rewards.onState(dailyState(2, claimable, true))
end
local function body() return Hud.layer():FindFirstChild("Modal_Rewards") end
local function reopen()
	Rewards.close()
	task.wait(0.2)
	Rewards.open()
	task.wait(0.35)
end
local function tileOf(i) local pt = Rewards.snapshot().refs.pt return pt and pt.tiles[i] end
local function press(info) if info then for _, cb in ipairs(info.button.callbacks) do cb() end end end

local ok, err = pcall(function()
	for _, v in ipairs(VPS) do
		local tag = v.name
		Kit.testInsets = v.insets
		Playtime.reset()
		Rewards.reset()
		sent = {}
		fakeNow = 5000
		Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
		Alerts.reset()
		Alerts.hook()
		Rewards.start({ Hud = Hud })
		task.wait(0.15)
		local root = Hud.root()
		local chipParts = Hud._chip
		check(chipParts ~= nil, tag .. ": P8 the chip is built on the Rewards slot")
		feedDaily(false)

		-- P1 off: no State at all, then a State that says off
		Rewards.open()
		task.wait(0.3)
		local m = body()
		check(m ~= nil and not find(m, "Tabs") and find(m, "Strip") ~= nil, tag .. ": P1 no State: the screen is the daily screen, no tab bar")
		check(chipParts and not chipParts.anchor.Visible, tag .. ": P1 no State: no chip")
		Playtime.onState({ enabled = false })
		task.wait(0.3)
		m = body()
		check(m ~= nil and not find(m, "Tabs"), tag .. ": P1 a State that says off: still no tab bar")
		check(chipParts and not chipParts.anchor.Visible and not Alerts.active("rewards"), tag .. ": P1 off: no chip and no '!'")
		Alerts.onPlaytimeState({ enabled = false, claimable = 3 })
		check(not Alerts.active("rewards"), tag .. ": P1 an off State never lights the '!'")
		Rewards.close()
		task.wait(0.2)

		-- P2 on: 200 s played, gift 1 ready, gift 2 next (1:40 to go)
		Playtime.onState(stateOf(200))
		Alerts.onPlaytimeState(stateOf(200))
		task.wait(0.15)
		Rewards.open()
		task.wait(0.4)
		m = body()
		local snap = Rewards.snapshot()
		check(snap.tab == "playtime", tag .. ": P2 opens on PLAYTIME when a gift is ready and the daily is not", snap.tab)
		check(m ~= nil and find(m, "Tabs") ~= nil and find(m, "PlaytimeContent") ~= nil, tag .. ": P2 the tab bar and the playtime content")
		local tabs = snap.refs.tabs
		check(tabs ~= nil and tabs.selected == "playtime", tag .. ": P2 PLAYTIME is the selected tab")
		check(tabs ~= nil and tabs.buttons.playtime.root:FindFirstChild("TabBadge") ~= nil, tag .. ": P2 a '!' on the PLAYTIME tab while a gift is ready")
		check(tabs ~= nil and tabs.buttons.daily.root:FindFirstChild("TabBadge") == nil, tag .. ": P2 no '!' on DAILY when the daily is not claimable")
		check(Alerts.active("rewards"), tag .. ": P2 the Rewards slot's '!' is lit by the ready gift")
		local pt = snap.refs.pt
		check(pt ~= nil and #pt.tiles == 8, tag .. ": P2 eight gift tiles")
		if pt and #pt.tiles == 8 then
			local t = pt.tiles
			check(t[1].tile:GetAttribute("Status") == "ready" and t[1].tile.BackgroundColor3 == C.cashGreen, tag .. ": P2 gift 1 ready: cash green")
			check(t[1].root.Position.Y.Offset < t[3].root.Position.Y.Offset, tag .. ": P2 the ready tile stands higher than a locked one in its row")
			check(t[2].tile:GetAttribute("Status") == "locked" and t[2].tile.BackgroundColor3 == C.panelGrey, tag .. ": P2 gift 2 locked: panel grey")
			local st2 = t[2].tile:FindFirstChildOfClass("UIStroke")
			check(st2 ~= nil and st2.Color == C.plateBlue, tag .. ": P2 the next gift has the plate blue outline")
			check(find(t[2].tile, "TimerIcon") ~= nil and t[2].label.Text == "1:40", tag .. ": P2 the next gift shows the timer and the countdown", t[2].label.Text)
			check(t[3].label.Text == "10 MIN" and find(t[3].tile, "Locked") ~= nil, tag .. ": P2 a later locked gift: its minutes and the padlock", t[3].label.Text)
			check(t[1].label.Text == N.ui.playtime.claim, tag .. ": P2 a ready tile says CLAIM")
			local st8 = t[8].tile:FindFirstChildOfClass("UIStroke")
			check(st8 ~= nil and st8.Color == C.shopGold, tag .. ": P2 the big gift has the gold outline")
			check(t[3].amount ~= nil and string.find(t[3].amount.Text, "+", 1, true) == 1 and t[2].amount ~= nil and (t[2].amount.Text == "2x Power 5m" or t[2].amount.Text == "2x 5m"), tag .. ": P2 amounts: +cash and the boost words", t[2].amount and t[2].amount.Text)
			check(pt.hopping == t[1].root, tag .. ": P2 only the lowest ready tile carries the hop")
			check(hasText(body(), "Played today: 3m") and hasText(body(), "Next gift in 1:40"), tag .. ": P2 the top line", pt.leftLab.Text .. " | " .. pt.rightLab.Text)

			-- P3 layout
			local bodyF = find(m, "Body")
			local panel = m:FindFirstChild("Panel")
			local b0, b1 = rectOf(bodyF)
			local p0, p1 = rectOf(panel)
			local outside, ovl = {}, {}
			for i, info in ipairs(t) do
				local f0, f1 = rectOf(info.root)
				if f0.X < b0.X - 1 or f1.X > b1.X + 1 or f0.Y < b0.Y - 1 or f1.Y > b1.Y + 1 or f0.X < p0.X or f1.X > p1.X then
					table.insert(outside, "gift" .. i)
				end
				for j = i + 1, #t do
					if overlap(info.root, t[j].root, 1) then table.insert(ovl, ("%d/%d"):format(i, j)) end
				end
			end
			check(#outside == 0, tag .. ": P3 every tile inside the card", outside[1])
			check(#ovl == 0, tag .. ": P3 no two tiles overlap", ovl[1])
			local rowsOk = t[1].root.AbsolutePosition.Y + 1 >= t[1].root.AbsolutePosition.Y and math.abs((t[2].root.AbsolutePosition.Y - t[4].root.AbsolutePosition.Y)) < 1 and math.abs((t[6].root.AbsolutePosition.Y - t[8].root.AbsolutePosition.Y)) < 1 and t[5].root.AbsolutePosition.Y > t[4].root.AbsolutePosition.Y
			check(rowsOk, tag .. ": P3 a 2 x 4 grid (gifts 2-4 share a row, 5-8 sit under)")
			local staticTop = find(m, "Played")
			local trackF = find(m, "Track")
			check(staticTop ~= nil and trackF ~= nil and trackF.AbsolutePosition.Y >= staticTop.AbsolutePosition.Y + staticTop.AbsoluteSize.Y - 1, tag .. ": P3 the progress track sits under the top line")
			local ta = Kit.textAudit(m)
			check(#ta.cut == 0, tag .. ": P3 no string cut", ta.cut[1] and (ta.cut[1].name or ta.cut[1]))
			check(#ta.hidden == 0, tag .. ": P3 no text hidden in an inner scroll")
			local au = Kit.audit(m)
			check(#au.smallText == 0, tag .. ": P3 no text under the floor", au.smallText[1] and au.smallText[1].name)
			check(#au.smallTarget == 0, tag .. ": P3 touch targets 44 px", au.smallTarget[1] and au.smallTarget[1].name)
			local sa = Kit.studAudit(m, true)
			check(#sa.flat == 0, tag .. ": P3 every surface studded", sa.flat[1])
			check(#(sa.underText or {}) + #(sa.layoutSkipped or {}) == 0, tag .. ": P3 every glyph straight on the studs and readable", (sa.underText or {})[1] or (sa.layoutSkipped or {})[1])
			print(("ScreensPlaytime: %s panel %dx%d px, scrolls=%s, body %d design px"):format(tag, panel.AbsoluteSize.X, panel.AbsoluteSize.Y, tostring(panel:GetAttribute("Scrolls")), math.floor((b1.Y - b0.Y) / Kit.scale())))

			-- P4 the countdown ticks from the State and the clock
			fakeNow += 5
			task.wait(1.3)
			t = Rewards.snapshot().refs.pt.tiles
			check(t[2].label.Text == "1:35", tag .. ": P4 the next tile's countdown ticked 5 s", t[2].label.Text)
			check(hasText(body(), "Next gift in 1:35"), tag .. ": P4 the top line ticked too")
			if chipParts then
				check(chipParts.label.Text == N.ui.playtime.chipReady, tag .. ": P8 the chip reads GIFT! while a gift is ready", chipParts.label.Text)
			end
			-- paused: the clock stops showing time passing; the line says so
			Playtime.onState(stateOf(200, { active = false }))
			task.wait(0.3)
			local before = Rewards.snapshot().refs.pt.tiles[2].label.Text
			fakeNow += 30
			task.wait(1.3)
			local after = Rewards.snapshot().refs.pt.tiles[2].label.Text
			check(before == after and before == "1:40", tag .. ": P4 paused: the countdown is frozen", before .. " -> " .. after)
			check(hasText(body(), N.ui.playtime.paused), tag .. ": P4 paused: the line says why")
			Playtime.onState(stateOf(200))
			task.wait(0.3)

			-- P5 claims
			sent = {}
			t = Rewards.snapshot().refs.pt.tiles
			press(t[3])
			press(t[3])
			task.wait(0.1)
			check(sentCount("PlaytimeRewards", "Claim") == 0, tag .. ": P5 a locked tile sends nothing")
			press(t[1])
			press(t[1])
			task.wait(0.1)
			local c1 = nil
			for _, s in ipairs(sent) do if s.name == "Claim" then c1 = s end end
			check(sentCount("PlaytimeRewards", "Claim") == 1 and c1 and c1.payload.index == 1 and c1.payload.quoteKey == "q1", tag .. ": P5 a ready tile sends one Claim with its index and the quote key", sentCount("PlaytimeRewards", "Claim"))
			Rewards.onPlaytimeResult({ action = "claim", ok = true, index = 1, cash = 300 })
			task.wait(0.15)
			check(Rewards.snapshot().anim == true or Kit.reduced() or (tileOf(1) and hasText(tileOf(1).tile, N.ui.playtime.claimed)), tag .. ": P5 the claim moment plays (or lands at once under reduced motion)")
			-- the server's State arrives during the moment: the redraw waits for it
			Playtime.onState(stateOf(205, { claimed = { [1] = true } }))
			task.wait(2.2)
			check(Rewards.snapshot().anim == false, tag .. ": P5 the claim moment ends")
			t = Rewards.snapshot().refs.pt.tiles
			check(t[1].tile:GetAttribute("Status") == "claimed" and hasText(t[1].tile, N.ui.playtime.claimed), tag .. ": P5 the next State draws gift 1 claimed with the stamp")
			check(Rewards.snapshot().refs.pt.hopping == nil, tag .. ": P5 nothing hops once nothing is ready")
			check(tabs ~= nil and (Rewards.snapshot().refs.tabs.buttons.playtime.root:FindFirstChild("TabBadge") == nil), tag .. ": P5 the tab '!' is gone with the last ready gift")
			Alerts.onPlaytimeState(stateOf(205, { claimed = { [1] = true } }))
			check(not Alerts.active("rewards"), tag .. ": P7 the Rewards '!' goes off on the claim that empties the ready set")

			-- stale: a fresh State is asked, the claim is made once more with its key
			Playtime.onState(stateOf(310, { claimed = { [1] = true }, key = "q2" }))
			task.wait(0.3)
			sent = {}
			press(Rewards.snapshot().refs.pt.tiles[2])
			task.wait(0.05)
			Rewards.onPlaytimeResult({ action = "claim", ok = false, reason = "stale", index = 2 })
			task.wait(0.1)
			check(sentCount("PlaytimeRewards", "State") >= 1, tag .. ": P5 stale asks for a fresh State")
			Playtime.onState(stateOf(311, { claimed = { [1] = true }, key = "q3" }))
			task.wait(0.2)
			local retried = nil
			for _, s in ipairs(sent) do if s.name == "Claim" and s.payload.quoteKey == "q3" then retried = s end end
			check(retried ~= nil and retried.payload.index == 2, tag .. ": P5 stale: the claim is made once more with the new key")
			Rewards.onPlaytimeResult({ action = "claim", ok = false, reason = "notYet", index = 2 })
			Rewards.onPlaytimeResult({ action = "claim", ok = false, reason = "claimed" })
			Rewards.onPlaytimeResult({ action = "claim", ok = false, reason = "save" })
			Rewards.onPlaytimeResult({ action = "carryOver", ok = true, cash = 1200, boost = "power2x", seconds = 300 })
			Rewards.onPlaytimeResult({ action = "carryOver", ok = true, boost = "income2x", seconds = 300 })
			task.wait(0.2)
			check(Rewards.snapshot().pendingPT == false, tag .. ": P5 a refusal frees the tiles")

			-- P6 the big gift: every gift ready, claim the 8th
			Playtime.onState(stateOf(3700, { claimed = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true, [7] = true } }))
			task.wait(0.4)
			sent = {}
			t = Rewards.snapshot().refs.pt.tiles
			check(t[8].tile:GetAttribute("Status") == "ready" and find(t[8].tile, "BoostIcon") ~= nil, tag .. ": P6 the big gift ready, with its +2x Cash badge")
			press(t[8])
			task.wait(0.1)
			Rewards.onPlaytimeResult({ action = "claim", ok = true, index = 8, cash = 300000000, boost = "income2x", seconds = 600 })
			task.wait(1.9)
			check(Kit.celebrateActive() ~= nil and Kit.celebrateActive() ~= false, tag .. ": P6 the big gift's celebrate card follows the stamp")
			Playtime.onState(stateOf(3700, { claimed = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true, [7] = true, [8] = true } }))
			task.wait(0.5)
			t = Rewards.snapshot().refs.pt.tiles
			local st8c = t[8].tile:FindFirstChildOfClass("UIStroke")
			check(t[8].tile:GetAttribute("Status") == "claimed" and st8c and st8c.Color == C.shopGold, tag .. ": P6 the claimed big gift keeps its gold outline")
			check(hasText(body(), "All gifts claimed! New gifts in 6h 12m"), tag .. ": P6 all claimed: the line and the day-end countdown")
			if chipParts then
				check(not chipParts.anchor.Visible, tag .. ": P8 all claimed: no chip")
			end
		end
		Rewards.close()
		task.wait(0.2)

		-- P8 the chip
		if chipParts then
			Playtime.onState(stateOf(130, { claimed = { [1] = true } }))
			task.wait(0.4)
			local ch, an = chipParts.chip, chipParts.anchor
			check(an.Visible and chipParts.label.Text == "2:50", tag .. ": P8 the chip shows the time to the next gift", chipParts.label.Text)
			check(ch.BackgroundColor3 == C.white, tag .. ": P8 white while counting")
			local tile = find(root, "Tile_rewards")
			local face = tile and find(tile, "Face")
			if tile and face then
				local gap = face.AbsolutePosition.X - (ch.AbsolutePosition.X + ch.AbsoluteSize.X)
				check(gap >= 0 and gap <= (PT.CHIP_GAP + 3) * Kit.scale() + 2, tag .. ": P8 the chip's right edge sits CHIP_GAP from the slot's face", gap)
				local cy = ch.AbsolutePosition.Y + ch.AbsoluteSize.Y / 2
				local fy = face.AbsolutePosition.Y + face.AbsoluteSize.Y / 2
				check(math.abs(cy - fy) <= 2, tag .. ": P8 vertically centred on the face", cy - fy)
			end
			local vp = v.vp
			local ins = v.insets or { left = 0, right = 0, top = 0, bottom = 0 }
			local c0, c1 = rectOf(ch)
			check(c0.X >= ins.left and c1.X <= vp.X - ins.right and c0.Y >= 0 and c1.Y <= vp.Y - ins.bottom, tag .. ": P8 the chip is inside the safe area", ("%d,%d-%d,%d"):format(c0.X, c0.Y, c1.X, c1.Y))
			local hb = HussButton.instance()
			check(not hb or not overlap(ch, hb), tag .. ": P8 clear of the Huss button")
			local cnt = Counters.instance()
			check(not cnt or not overlap(ch, cnt), tag .. ": P8 clear of the counters")
			local ev = Hud.eventSlot()
			check(not ev or not overlap(ch, ev), tag .. ": P8 clear of the event banner's slot")
			local ko = Kit.keepOut(Hud.root().AbsoluteSize / Kit.scale())
			local s = Kit.scale()
			local jump = { x0 = ko.jump.x0 * s, y0 = ko.jump.y0 * s, x1 = ko.jump.x1 * s, y1 = ko.jump.y1 * s }
			check(not (c0.X < jump.x1 and c1.X > jump.x0 and c0.Y < jump.y1 and c1.Y > jump.y0), tag .. ": P8 nothing under the jump button")
			for _, nm in ipairs({ "Tile_rebirth", "Tile_settings", "Tile_upgrades", "Tile_pets", "Tile_shop" }) do
				local o = find(root, nm)
				check(not o or not overlap(ch, o), tag .. ": P8 clear of " .. nm)
			end
			check(chipParts.hit.Visible and chipParts.hit.AbsoluteSize.Y >= Kit.minDesign(U.touchMin) * s - 1, tag .. ": P8 the chip's touch area is the 44 px floor", chipParts.hit.AbsoluteSize.Y)
			-- tap: opens Rewards on PLAYTIME
			Playtime.wantTab = nil
			-- (a script cannot press a button in edit mode: the chip's own press path is Playtime.wantTab + Hud.open)
			Playtime.wantTab = "playtime"
			Hud.open("rewards")
			task.wait(0.4)
			check(Rewards.isOpen() and Rewards.snapshot().tab == "playtime", tag .. ": P8 the chip's tap opens Rewards on PLAYTIME")
			check(Playtime.wantTab == nil, tag .. ": P8 the request is cleared once used")
			Rewards.close()
			task.wait(0.2)
			-- ready: GIFT! on cash green, hopping
			Playtime.onState(stateOf(310, { claimed = { [1] = true } }))
			task.wait(0.4)
			check(chipParts.label.Text == N.ui.playtime.chipReady and ch.BackgroundColor3 == C.cashGreen, tag .. ": P8 ready: GIFT! on cash green")
			check(Kit.reduced() or Kit.badgeHopping(ch), tag .. ": P8 ready: the chip hops on the shared beat")
			-- paused: greyed
			Playtime.onState(stateOf(130, { claimed = { [1] = true }, active = false }))
			task.wait(0.4)
			local frozen = chipParts.label.Text
			fakeNow += 40
			task.wait(1.3)
			check(chipParts.label.TextTransparency > 0 and chipParts.label.Text == frozen and frozen == "2:50", tag .. ": P8 paused: greyed and frozen", frozen .. " / " .. chipParts.label.Text)
			-- counting again: ticks
			Playtime.onState(stateOf(130, { claimed = { [1] = true } }))
			task.wait(0.3)
			fakeNow += 5
			task.wait(1.3)
			check(chipParts.label.Text == "2:45", tag .. ": P8 the chip's countdown ticks from the State", chipParts.label.Text)
			-- hidden: the tutorial hold, off, another slot in its place
			Playtime.onState(stateOf(130, { held = true }))
			task.wait(0.3)
			check(not an.Visible, tag .. ": P8 held by the tutorial: no chip")
			Alerts.onPlaytimeState(stateOf(130, { held = true }))
			check(not Alerts.active("rewards"), tag .. ": P8 held by the tutorial: no '!'")
			Playtime.onState(stateOf(130, { claimed = { [1] = true } }))
			task.wait(0.3)
			check(an.Visible, tag .. ": P8 back after the hold")
			local sell = Hud.tile("sell", "SELL", 3, function() end)
			if sell then sell.setVisible(true) end
			task.wait(0.4)
			chipParts = Hud._chip
			check(chipParts ~= nil, tag .. ": P8 the chip is rebuilt when the Rewards slot is")
			chipParts.refresh()
			local sellHolder = find(root, "Tile_sell")
			local sellShows = sellHolder ~= nil and sellHolder.Parent ~= nil and sellHolder.Visible
			check(not sellShows or not chipParts.anchor.Visible or not overlap(chipParts.chip, sellHolder), tag .. ": P8 the Sell column and the chip never share the place")
			if sell then sell.setVisible(false) end
			task.wait(0.2)
			Playtime.onState({ enabled = false })
			task.wait(0.3)
			check(not chipParts.anchor.Visible, tag .. ": P8 the feature off: no chip")
		end

		-- P7 the "!" rule
		Alerts.reset()
		Alerts.hook()
		Alerts.onTutorialState({ step = 14, done = true })
		Alerts.onPlaytimeState(stateOf(10))
		check(not Alerts.active("rewards"), tag .. ": P7 no '!' for gifts still counting down")
		Alerts.onPlaytimeState(stateOf(130))
		check(Alerts.active("rewards"), tag .. ": P7 '!' once a gift is unlocked and unclaimed")
		Alerts.onTutorialState({ step = 3, done = false })
		check(not Alerts.active("rewards"), tag .. ": P7 quiet during the tutorial")
		Alerts.onTutorialState({ step = 14, done = true })
		Alerts.onPlaytimeState({ enabled = false, claimable = 2 })
		check(not Alerts.active("rewards"), tag .. ": P7 the feature off: no '!'")
		Alerts.onPlaytimeState(stateOf(130, { held = true }))
		check(not Alerts.active("rewards"), tag .. ": P7 held: no '!'")
		Alerts.onPlaytimeState(stateOf(130))
		Alerts.onRewardsState(dailyState(2, false, true))
		check(Alerts.active("rewards"), tag .. ": P7 the daily's State does not clear the playtime '!'")
		Alerts.onPlaytimeState(stateOf(130, { claimed = { [1] = true } }))
		check(not Alerts.active("rewards"), tag .. ": P7 off when the ready set is empty and the daily is done")
		Alerts.onRewardsState(dailyState(1, true, true))
		check(Alerts.active("rewards"), tag .. ": P7 the daily's own '!' still lights (REL-RWD-2 unchanged)")
		Alerts.onRewardsState(dailyState(2, false, true))

		-- P9 the gamepad: the link graph (the engine's own selection moves along NextSelection*; B is Hud.padBack)
		Playtime.onState(stateOf(130))
		Rewards.reset()
		Playtime.onState(stateOf(130))
		feedDaily(false)
		Rewards.open()
		task.wait(0.5)
		snap = Rewards.snapshot()
		local tb = snap.refs.tabs
		pt = snap.refs.pt
		if tb and pt and #pt.tiles == 8 then
			local seen, queue, n = {}, { tb.buttons.daily.face }, 0
			seen[tb.buttons.daily.face] = true
			while #queue > 0 do
				local o = table.remove(queue, 1)
				n += 1
				for _, prop in ipairs({ "NextSelectionLeft", "NextSelectionRight", "NextSelectionUp", "NextSelectionDown" }) do
					local nx = o[prop]
					if nx and not seen[nx] then seen[nx] = true table.insert(queue, nx) end
				end
			end
			local all = seen[tb.buttons.playtime.face] == true
			for _, info in ipairs(pt.tiles) do if not seen[info.tile] then all = false end end
			check(all, tag .. ": P9 the D-pad reaches both tabs and all 8 tiles from the first tab", n)
			local T = pt.tiles
			check(tb.buttons.daily.face.NextSelectionRight == tb.buttons.playtime.face and tb.buttons.playtime.face.NextSelectionLeft == tb.buttons.daily.face, tag .. ": P9 left / right switches between the tabs")
			check(tb.buttons.playtime.face.NextSelectionDown == T[1].tile, tag .. ": P9 down from the tab bar enters the grid")
			check(T[4].tile.NextSelectionRight == nil and T[5].tile.NextSelectionLeft == nil and T[8].tile.NextSelectionRight == nil and T[8].tile.NextSelectionDown == nil, tag .. ": P9 no wrap at the row ends or the bottom")
			check(T[1].tile.NextSelectionUp == tb.buttons.playtime.face and T[4].tile.NextSelectionUp == tb.buttons.playtime.face, tag .. ": P9 up from the top row returns to the PLAYTIME tab")
			check(T[1].tile.NextSelectionDown == T[5].tile and T[5].tile.NextSelectionUp == T[1].tile and T[2].tile.NextSelectionRight == T[3].tile, tag .. ": P9 the grid walks 2 x 4")
			local stops = 0
			for _, info in ipairs(T) do if Kit.padStop(info.tile) then stops += 1 end end
			check(stops == 8, tag .. ": P9 every tile is a gamepad stop (A claims a ready one, a locked one shakes)", stops)
			check(Kit.padFirst(find(body(), "Body")) == tb.buttons.daily.face, tag .. ": P9 the first selection row is the tab bar")
			local closed = Hud.padBack()
			task.wait(0.3)
			check(closed == "close" and not Rewards.isOpen(), tag .. ": P9 B closes the screen", closed)
		else
			check(false, tag .. ": P9 the tab bar and the grid exist for the link walk")
		end

		-- P10 garbage
		local okG, eG = pcall(function()
			Playtime.onState(nil) Playtime.onState({}) Playtime.onState({ enabled = true }) Playtime.onState({ enabled = true, gifts = { 1, 2 } })
			Playtime.onState({ enabled = true, gifts = { { index = "x" } } })
			Rewards.onPlaytimeResult(nil) Rewards.onPlaytimeResult({}) Rewards.onPlaytimeResult({ action = "claim", ok = true }) Rewards.onPlaytimeResult({ action = "zzz" })
			Alerts.onPlaytimeState(nil) Alerts.onPlaytimeState({}) Alerts.onPlaytimeState({ enabled = true, claimable = "x" })
		end)
		check(okG, tag .. ": P10 garbage raises nothing", eG)
		Rewards.reset()
		Rewards.close()
		Alerts.reset()
		Hud.destroy()
		Kit.testInsets = nil
	end
end)
if not ok then failed += 1 print("ScreensPlaytime: ERROR " .. tostring(err)) end
Kit.testInsets = nil
Playtime._clock = realClock
Rewards._fire, Rewards._svc, Rewards._now = nil, nil, nil
pcall(function() Playtime.reset() end)
pcall(function() Rewards.reset() end)
pcall(function() Hud.destroy() end)
for _, g in ipairs(StarterGui:GetChildren()) do if g.Name == "HussHud" then g:Destroy() end end
print(("ScreensPlaytime: %d passed, %d failed"):format(passed, failed))
print(failed == 0 and "ScreensPlaytime: PASS" or "ScreensPlaytime: FAIL")
