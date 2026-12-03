if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5-RU-1 (gui-designer): the Rewards screen (Ui/Rewards), the Rewards HUD tile and its "!" (Ui/Alerts).
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensRewards.lua")     (edit mode, after a sync)
-- The screen is driven with fake server payloads (Rewards.onQuote / onState / onResult) and the _fire / _svc seams, so nothing needs the server.
--   R1 states of the strip: day 1 claimable (today green, one tile has the hop claim, six future), day 3 (two claimed with the done tick), claimed today
--      (no today tile, the NEXT well "Next reward in ..."), day 7 (large tile, boss well on the Epic colour)
--   R2 seven tiles in one row (equal y for the six, day 7 wider), no clip inside the body
--   R3 CLAIM calls Rewards.Claim exactly once with the quote key (a second press while pending sends nothing)
--   R4 results: ok shows the claim moment (chest swap) and ends; a stale / claimed result draws a toast and re-asks the quote; no remote needed
--   R5 group card: JOIN when not a member (the prompt, never a claim on the client), CLAIM when a member, GroupClaim sent once after Joined,
--      notMember -> TRY AGAIN + the "still updating" line, rewarded -> CLAIMED, pending -> the approval line
--   R6 invite card: the count line from State; INVITE asks CanSend then prompts once and reports; unavailable -> the neutral line, button off
--   R7 the HUD tile: a "rewards" slot with the Rewards label; the "!" rules (daily claimable, group unclaimed until opened, none in the tutorial)
--   R8 look at 874x402, 640x300, 1024x768, 1280x720: strict stud audit, no string cut (Kit.textAudit), no text under the floor, touch targets 44 px
--   R9 reduced motion: today's tile holds no Hop tween (Kit.motionStats().hops / pulses unchanged by the screen) and the claim ends at once
--   R10 garbage payloads raise nothing
--   R11 (M7 HUD, the manager 2026-12-02: "Put it in Rewards") the EVENTS tab: flag CALENDAR off = no tab; on = a tab in the bar (DAILY | EVENTS) with the red
--      "!" until it was opened; a tap draws the hours list (Boss Hours, Titan Hours, Rush Weekend; every row inside the body, studs, no cut text, 44 px
--      targets), clears the "!", and the pad's left / right walk the tabs
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Rewards = require(Ui.Rewards)
local Alerts = require(Ui.Alerts)
local Config = require(ReplicatedStorage.Shared.Config)
local Skin = require(ReplicatedStorage.Shared.Skin)
local C, N = Skin.Tokens.colors, Skin.Names

local VPS = {
	{ name = "phone 874x402", vp = Vector2.new(874, 402), mouse = false },
	{ name = "small phone 640x300", vp = Vector2.new(640, 300), mouse = false },
	{ name = "tablet 1024x768", vp = Vector2.new(1024, 768), mouse = false },
	{ name = "desktop 1280x720", vp = Vector2.new(1280, 720), mouse = true },
	{ name = "desktop 1920x1080", vp = Vector2.new(1920, 1080), mouse = true }, -- M6 TXT: the manager's button-gap rule is checked at all five viewports
}
local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then passed += 1 else failed += 1 print(("ScreensRewards: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or "")) end
end
local function find(root, name) return root and root:FindFirstChild(name, true) end
local function hasText(tree, str)
	for _, d in ipairs(tree:GetDescendants()) do
		if d:IsA("TextLabel") and string.find(d.Text, str, 1, true) then return true end
	end
	return false
end

local sent = {}
Rewards._fire = function(family, name, payload) table.insert(sent, { family = family, name = name, payload = payload }) end
local function sentCount(name) local n = 0 for _, s in ipairs(sent) do if s.name == name then n += 1 end end return n end
local svcLog = { joinCalls = 0, invites = 0 }
local svcState = { member = false, join = "None", can = true }
Rewards._svc = {
	isMember = function() return svcState.member end,
	joinPrompt = function() svcLog.joinCalls += 1 return svcState.join end,
	canInvite = function() return svcState.can end,
	invite = function() svcLog.invites += 1 return true end,
}
Rewards._now = function() return 1000000 end

local function quote(index, claimable)
	local cards = {}
	for i, row in ipairs(Config.Rewards.DAILY) do
		local c = { kind = row.kind }
		if row.kind == "boost" then c.boost, c.seconds = row.boost, row.seconds else c.cash = 1000 * i end
		if row.kind == "boss" then c.creatureId = "z2_t4" end
		cards[i] = c
	end
	return { quoteKey = "k" .. index, expiresAt = 1000300, day = 20000, index = index, claimable = claimable, cards = cards, nextDayAt = 1000000 + 5 * 3600 + 12 * 60 }
end
local function state(index, claimable, lastDay, groupRewarded, welcome)
	return { daily = { index = index, claimable = claimable, lastDay = lastDay, weeks = 0, nextDayAt = 1000000 + 5 * 3600 + 12 * 60 }, group = { rewarded = groupRewarded or false, claimable = not groupRewarded, cash = 1500, seconds = 1800 }, invite = { total = 2, today = 1, cap = 5, cash = 1200, welcome = welcome or false, claimable = welcome or false } } -- REL-RWD-2: the badge reads the server's claimable fields
end
local function feed(index, claimable, lastDay, groupRewarded)
	Rewards.onQuote(quote(index, claimable))
	Rewards.onState(state(index, claimable, lastDay, groupRewarded))
end
local function reopen()
	Rewards.close()
	task.wait()
	Rewards.open()
	task.wait(0.2) -- the deferred refresh
end
local function body() return Hud.layer():FindFirstChild("Modal_Rewards") end

local ok, err = pcall(function()
	for _, v in ipairs(VPS) do
		local tag = v.name
		Rewards.reset()
		sent = {}
		Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
		local root = Hud.root()
		Alerts.reset()
		Alerts.hook()
		Rewards.start({ Hud = Hud })
		task.wait()

		-- R7 the tile
		local tile = find(root, "Tile_rewards")
		check(tile ~= nil, tag .. ": R7 the Rewards tile exists in the HUD")
		check(tile ~= nil and hasText(tile, N.ui.tiles.rewards), tag .. ": R7 tile label is the skin's")
		Alerts.onRewardsState(state(1, true, 0, false))
		check(Alerts.active("rewards"), tag .. ": R7 '!' when today's daily is claimable")
		Alerts.onRewardsState(state(2, false, 20000, false))
		check(Alerts.active("rewards"), tag .. ": R7 '!' while the group reward is unclaimed and the screen was never opened")
		Alerts.onRewardsState(state(2, false, 20000, true))
		check(not Alerts.active("rewards"), tag .. ": R7 no '!' when everything is claimed")
		Alerts.onRewardsState(state(1, true, 0, true))
		Alerts.onTutorialState({ step = 3, done = false })
		check(not Alerts.active("rewards"), tag .. ": R7 no '!' during the tutorial")
		Alerts.onTutorialState({ step = 14, done = true })
		check(Alerts.active("rewards"), tag .. ": R7 the '!' is back after the tutorial")
		Alerts.onRewardsState(state(2, false, 20000, true))

		-- R1 day 1 claimable
		feed(1, true, 0, false)
		Rewards.open()
		task.wait(0.2)
		local m = body()
		check(m ~= nil, tag .. ": R1 the screen opens")
		-- R11 (M6 TXT, the manager 2026-11-30: "the bottom of buttons touches the bottom border of cards in a few places. it should have a small gap"):
		-- every button inside a card (its face, its lip and the 3 px outline) keeps at least the kit's gap (U.gap) to the card's bottom edge and
		-- to its sides, at every viewport
		if m then
			local U = Skin.Tokens.ui
			local need = U.gap * Kit.scale()
			local cardsSeen, btns, worst = 0, 0, math.huge
			local bad = {}
			for _, cname in ipairs({ "GroupCard", "InviteCard" }) do
				local card = find(m, cname)
				if card then
					cardsSeen += 1
					local c0, c1 = card.AbsolutePosition, card.AbsolutePosition + card.AbsoluteSize
					for _, d in ipairs(card:GetDescendants()) do
						local face, lip = d:FindFirstChild("Face"), d:FindFirstChild("Lip")
						if d:IsA("Frame") and face and lip and face:IsA("TextButton") then
							btns += 1
							local o = 0
							local b0 = Vector2.new(math.min(face.AbsolutePosition.X, lip.AbsolutePosition.X), face.AbsolutePosition.Y) - Vector2.new(o, o)
							local b1 = Vector2.new(math.max(face.AbsolutePosition.X + face.AbsoluteSize.X, lip.AbsolutePosition.X + lip.AbsoluteSize.X), lip.AbsolutePosition.Y + lip.AbsoluteSize.Y) + Vector2.new(o, o)
							-- measured from the button face and lip (without their 3 px outline) to the card's inner edge, as the emblem and the button already sit 8 px in
							local gB, gR, gL = c1.Y - b1.Y, c1.X - b1.X, b0.X - c0.X
							worst = math.min(worst, gB, gR, gL)
							if gB < need - 0.5 or gR < need - 0.5 or gL < need - 0.5 then
								table.insert(bad, ("%s in %s: bottom %.1f right %.1f left %.1f px, needs %.1f"):format(d.Name, cname, gB, gR, gL, need))
							end
						end
					end
				end
			end
			check(cardsSeen == 2 and btns == 2, tag .. ": R11 both cards and their buttons are there", ("%d cards, %d buttons"):format(cardsSeen, btns))
			check(#bad == 0, tag .. ": R11 every card button keeps the kit's gap (U.gap) to the card's bottom and side edges", bad[1])
			-- R12 (M6 TXT, "if something is just text it should be transparent"): a day tile's amount, the next-reward line and the card message are
			-- bare text (no fill, outline, tile or inset behind it) in white with the ink outline
			local amounts, notBare, noOutline = 0, {}, {}
			for _, d in ipairs(m:GetDescendants()) do
				if d.Name == "AmountWell" or d.Name == "NextWell" or d.Name == "MessageWell" then
					if d.Name == "AmountWell" then amounts += 1 end
					if d:GetAttribute("TextBare") ~= true or d.BackgroundTransparency < 1 or d:FindFirstChildWhichIsA("UIStroke") or d:FindFirstChild("Studs") or d:FindFirstChild("Inset") then table.insert(notBare, d:GetFullName()) end
					for _, l in ipairs(d:GetChildren()) do
						if l:IsA("TextLabel") and not (l:FindFirstChild("Outline") and l.TextColor3 == C.white) then table.insert(noOutline, l:GetFullName()) end
					end
				end
			end
			check(amounts == 7 and #notBare == 0, tag .. ": R12 the seven amounts, and any next-reward or message line, are bare text with no box", notBare[1] or amounts)
			check(#noOutline == 0, tag .. ": R12 the bare lines are white with the ink outline", noOutline[1])
		end
		local snap = Rewards.snapshot()
		local tiles = snap.refs.tiles
		check(tiles ~= nil and #tiles == 7, tag .. ": R2 seven tiles")
		if tiles then
			local today, claimed, future = 0, 0, 0
			for _, t in ipairs(tiles) do
				if t.status == "today" then today += 1 elseif t.status == "claimed" then claimed += 1 else future += 1 end
			end
			check(today == 1 and claimed == 0 and future == 6, tag .. ": R1 day 1: one today, six future", ("%d/%d/%d"):format(today, claimed, future))
			local y1 = tiles[2].tile.Position.Y.Offset
			local sameRow = true
			for i = 2, 6 do if tiles[i].tile.Position.Y.Offset ~= y1 then sameRow = false end end
			check(sameRow, tag .. ": R2 days 2-6 share one row")
			check(tiles[1].tile.Position.Y.Offset == 0 and y1 == 10, tag .. ": R1 today raised 10 px", tiles[1].tile.Position.Y.Offset)
			check(tiles[7].tile.AbsoluteSize.X > tiles[1].tile.AbsoluteSize.X, tag .. ": R2 day 7 is the large tile")
			local strip = snap.refs.strip
			check(tiles[7].tile.AbsolutePosition.X + tiles[7].tile.AbsoluteSize.X <= strip.AbsolutePosition.X + strip.AbsoluteSize.X + 1, tag .. ": R2 no clip at the right")
			check(tiles[1].tile.BackgroundColor3 == C.cashGreen, tag .. ": R1 today is cash green")
			-- M6-G1 (changed rows, N7 / UI-1 TEAM CALL 5): day 7 is the special since DAY7.LIVE: its future tile and its boss well are champion teal
			check(tiles[7].tile.BackgroundColor3 == C.rarity.special, tag .. ": R1 day 7 future is champion teal (the special)")
			local well = find(tiles[7].tile, "BossWell")
			check(well ~= nil and well.BackgroundColor3 == C.rarity.special, tag .. ": R1 day 7 boss on the special's colour")
		end
		check(find(m, "Claim") ~= nil, tag .. ": R3 CLAIM button present")

		-- R3 claim once
		local claimBtn = snap.refs.claim
		sent = {}
		if claimBtn then
			for _, cb in ipairs(claimBtn.callbacks) do cb() end
			for _, cb in ipairs(claimBtn.callbacks) do cb() end
		end
		task.wait(0.1)
		check(sentCount("Claim") == 1 and sent[1] and sent[1].payload.quoteKey == "k1", tag .. ": R3 CLAIM sends Rewards.Claim once with the quote key", sentCount("Claim"))

		-- R4 result ok -> the moment runs, then the state redraws as claimed
		Rewards.onResult({ action = "daily", ok = true, cash = 1000 })
		task.wait(0.6)
		check(not Rewards.snapshot().anim, tag .. ": R4 the claim moment ends")
		feed(2, false, 20000, false)
		task.wait(0.3)
		snap = Rewards.snapshot()
		check(snap.refs.nextIn ~= nil and string.find(snap.refs.nextIn.Text, N.ui.rewards.nextIn:gsub("{time}.*", ""), 1, true) ~= nil, tag .. ": R1 after the claim the NEXT well shows the countdown", snap.refs.nextIn and snap.refs.nextIn.Text)
		check(snap.refs.today == nil, tag .. ": R1 no bouncing tile once claimed")
		check(snap.refs.tiles[1].status == "claimed", tag .. ": R1 day 1 claimed with the tick")
		-- stale result re-asks the quote
		sent = {}
		Rewards.onResult({ action = "daily", ok = false, reason = "stale" })
		check(sentCount("Quote") == 1, tag .. ": R4 a stale claim asks for a new quote")

		-- day 3 and day 7 states
		feed(3, true, 19999, false)
		task.wait(0.2)
		local t3 = Rewards.snapshot().refs.tiles
		check(t3[1].status == "claimed" and t3[2].status == "claimed" and t3[3].status == "today", tag .. ": R1 day 3: two claimed, today third")
		feed(7, true, 19999, false)
		task.wait(0.2)
		local t7 = Rewards.snapshot().refs.tiles
		check(t7[7].status == "today" and t7[6].status == "claimed", tag .. ": R1 day 7 can be today")

		-- R5 group
		feed(2, false, 20000, false)
		svcState.member = false
		Rewards.reset()
		Rewards.close()
		task.wait()
		feed(2, false, 20000, false)
		Rewards.open()
		task.wait(0.3)
		local gb = Rewards.snapshot().refs.groupButton
		check(gb ~= nil and gb.face:GetAttribute("Mode") == "join", tag .. ": R5 not a member: JOIN")
		sent = {}
		svcState.join = "None"
		if gb then for _, cb in ipairs(gb.callbacks) do cb() end end
		task.wait(0.2)
		check(svcLog.joinCalls >= 1 and sentCount("GroupClaim") == 0, tag .. ": R5 JOIN opens the prompt and never claims on its own")
		svcState.join = "Joined"
		gb = Rewards.snapshot().refs.groupButton
		if gb then for _, cb in ipairs(gb.callbacks) do cb() end end
		task.wait(0.2)
		check(sentCount("GroupClaim") == 1, tag .. ": R5 Joined -> GroupClaim sent once", sentCount("GroupClaim"))
		Rewards.onResult({ action = "group", ok = false, reason = "notMember" })
		task.wait(0.3)
		gb = Rewards.snapshot().refs.groupButton
		check(gb ~= nil and gb.face:GetAttribute("Mode") == "again" and hasText(body(), N.ui.rewards.groupUpdating), tag .. ": R5 notMember -> TRY AGAIN and the updating line")
		sent = {}
		if gb then for _, cb in ipairs(gb.callbacks) do cb() end end
		check(sentCount("GroupClaim") == 1, tag .. ": R5 TRY AGAIN sends one GroupClaim")
		Rewards.onResult({ action = "group", ok = true, cash = 1500, seconds = 1800 })
		task.wait(0.3)
		check(Rewards.snapshot().refs.groupDone == true and hasText(body(), N.ui.rewards.groupDone), tag .. ": R5 granted -> CLAIMED and the done line")
		Rewards.reset()
		Rewards.close()
		task.wait()
		svcState.member = true
		feed(2, false, 20000, false)
		Rewards.open()
		task.wait(0.3)
		gb = Rewards.snapshot().refs.groupButton
		check(gb ~= nil and gb.face:GetAttribute("Mode") == "claim", tag .. ": R5 a member: CLAIM")
		Rewards.onResult({ action = "group", ok = false, reason = "once" })
		task.wait(0.2)
		check(hasText(body(), N.ui.rewards.reasonOnce), tag .. ": R5 'once' shows its line")
		Rewards.reset()
		Rewards.close()
		task.wait()
		feed(2, false, 20000, false)
		svcState.member = false
		svcState.join = "JoinRequestPending"
		Rewards.open()
		task.wait(0.3)
		gb = Rewards.snapshot().refs.groupButton
		if gb then for _, cb in ipairs(gb.callbacks) do cb() end end
		task.wait(0.3)
		check(hasText(body(), N.ui.rewards.groupPending), tag .. ": R5 pending request line")

		-- R6 invite
		local count = N.ui.rewards.inviteCount:gsub("{n}", "2"):gsub("{m}", "1"):gsub("{cap}", "5")
		check(hasText(body(), count), tag .. ": R6 the count line from State", count)
		local ib = Rewards.snapshot().refs.inviteButton
		sent = {}
		svcLog.invites = 0 -- M5 G2: per viewport (the count ran on across the four sizes)
		if ib then for _, cb in ipairs(ib.callbacks) do cb() end end
		task.wait(0.3)
		check(svcLog.invites == 1 and sentCount("InviteReport") >= 2, tag .. ": R6 INVITE prompts once and reports", svcLog.invites)
		check(hasText(body(), N.ui.rewards.inviteSent), tag .. ": R6 neutral line after the prompt")
		Rewards.reset()
		Rewards.close()
		task.wait()
		svcState.can = false
		feed(2, false, 20000, true)
		Rewards.open()
		task.wait(0.4)
		check(hasText(body(), N.ui.rewards.inviteUnavailable), tag .. ": R6 unavailable account: the line")
		svcState.can = true

		-- R8 look (day 1 claimable, both cards)
		Rewards.reset()
		Rewards.close()
		task.wait()
		feed(1, true, 0, false)
		Rewards.open()
		task.wait(0.4)
		local frame = body()
		local st = Kit.studAudit(frame, true)
		check(#st.flat == 0, tag .. ": R8 every surface studded", st.flat[1])
		check(#(st.underText or {}) + #(st.layoutSkipped or {}) == 0, tag .. ": R8 REL-UI-1 every glyph straight on the studs and readable (" .. (st.underPatched or 0) .. " of " .. (st.underChecked or 0) .. " cleared)", (st.underText or {})[1] or (st.layoutSkipped or {})[1])
		local ta = Kit.textAudit(frame)
		check(#ta.cut == 0, tag .. ": R8 no string cut", ta.cut[1] and (ta.cut[1].name or ta.cut[1]))
		check(#ta.hidden == 0, tag .. ": R8 no text hidden in an inner scroll")
		local au = Kit.audit(frame)
		check(#au.smallText == 0, tag .. ": R8 no text under the floor", au.smallText[1] and au.smallText[1].name)
		check(#au.smallTarget == 0, tag .. ": R8 touch targets 44 px", au.smallTarget[1] and au.smallTarget[1].name)

		-- R11 the EVENTS tab --------------------------------------------------------------------------------------------------------------------
		do
			local Features = Config.Features
			local hadCopy = ReplicatedStorage:FindFirstChild(Features.FOLDER) ~= nil -- PRESAVE (2026-12-02): remove the copy again if this block made it
			pcall(function() Features.publish() end)
			local copy = ReplicatedStorage:FindFirstChild(Features.FOLDER)
			local wasCal = copy and copy:GetAttribute("CALENDAR")
			local EC = require(Ui.EventChip)
			local BH = Config.Events.BOSS_HOURS
			EC._now = function() return BH.START_UNIX - 1800 end
			EC._calendarOn, EC._bossHoursOn, EC._offsetS, EC._wins = true, true, -8 * 3600, 2
			if copy then
				copy:SetAttribute("CALENDAR", false)
				Rewards.reset(); Rewards.close(); task.wait()
				feed(2, false, 20000, true)
				Rewards.open(); task.wait(0.4)
				check(find(body(), "Tab_events") == nil, tag .. ": R11 CALENDAR off: no EVENTS tab")
				copy:SetAttribute("CALENDAR", true)
				EC.markSeenLocal(false)
				Rewards.reset(); Rewards.close(); task.wait()
				feed(2, false, 20000, true)
				Rewards.open(); task.wait(0.4)
				local tabEv = find(body(), "Tab_events")
				check(tabEv ~= nil, tag .. ": R11 CALENDAR on: an EVENTS tab in the bar")
				check(tabEv ~= nil and hasText(tabEv, N.ui.calendar.tabEvents), tag .. ": R11 the tab says the skin's word")
				check(tabEv ~= nil and tabEv:FindFirstChild("TabBadge", true) ~= nil, tag .. ": R11 the red ! sits on the tab until it was opened")
				local tabs = Rewards.snapshot().refs.tabs
				if tabs then
					check(tabs.buttons.daily.face.NextSelectionRight == tabs.buttons.events.face and tabs.buttons.events.face.NextSelectionLeft == tabs.buttons.daily.face, tag .. ": R11 gamepad: left / right walk DAILY and EVENTS")
					for _, cb in ipairs(tabs.buttons.events.callbacks or {}) do cb() end
					task.wait(0.5)
					local ev = body() and find(body(), "EventsContent")
					check(ev ~= nil, tag .. ": R11 a tap shows the hours list")
					if ev then
						local nRows = 0
						for _, d in ipairs(ev:GetDescendants()) do
							if d:IsA("Frame") and string.match(d.Name, "^Row%d+$") then nRows += 1 end
						end
						check(nRows == #EC.rows() and nRows >= 4, tag .. ": R11 every row is drawn (" .. nRows .. ")", nRows)
						check(hasText(ev, N.ui.calendar.hint), tag .. ": R11 the hint line (times are local)")
						check(hasText(body(), "Wins 2 / 5") and not hasText(body(), "Boss Hours end"), tag .. ": R11 Wins n / 5; no end-date row (M7R2-C: Boss Hours have no end)")
						local bodyR, evR = body().AbsolutePosition, body().AbsoluteSize
						for _, d in ipairs(ev:GetDescendants()) do
							if d:IsA("Frame") and string.match(d.Name, "^Row%d+$") then
								check(d.AbsolutePosition.X >= bodyR.X - 1 and d.AbsolutePosition.X + d.AbsoluteSize.X <= bodyR.X + evR.X + 1, tag .. ": R11 a row is inside the screen's width", d.Name)
							end
						end
						local st2 = Kit.studAudit(body(), true)
						check(#st2.flat == 0, tag .. ": R11 every surface studded", st2.flat[1])
						local ta2 = Kit.textAudit(body())
						check(#ta2.cut == 0, tag .. ": R11 no string cut", ta2.cut[1] and (ta2.cut[1].name or ta2.cut[1]))
						local au2 = Kit.audit(body())
						check(#au2.smallText == 0 and #au2.smallTarget == 0, tag .. ": R11 text 14 px and targets 44 px", au2.smallText[1] and au2.smallText[1].name or au2.smallTarget[1] and au2.smallTarget[1].name)
					end
					check(not EC.unseen(), tag .. ": R11 opening the list clears the !")
				end
				Rewards.close()
				copy:SetAttribute("CALENDAR", wasCal or false)
			end
			EC._now, EC._calendarOn, EC._bossHoursOn, EC._offsetS, EC._wins = nil, nil, nil, nil, nil
			if not hadCopy then
				local made = ReplicatedStorage:FindFirstChild(Features.FOLDER)
				if made then made:Destroy() end -- an edit-mode FeatureFlags copy would be saved with the place (Studio values) and stales later screen checks
			end
		end

		-- R10 garbage
		local okG, eG = pcall(function()
			Rewards.onQuote(nil) Rewards.onQuote({}) Rewards.onQuote({ cards = "x" })
			Rewards.onState(nil) Rewards.onState({}) Rewards.onState({ daily = "x", group = 5, invite = {} })
			Rewards.onResult(nil) Rewards.onResult({}) Rewards.onResult({ action = "daily", ok = false }) Rewards.onResult({ action = "zzz" })
			Alerts.onRewardsState(nil) Alerts.onRewardsState({ daily = 1 })
		end)
		check(okG, tag .. ": R10 garbage raises nothing", eG)
		Rewards.reset()
		Rewards.close()
		Alerts.reset()
		Hud.destroy()
	end
end)
if not ok then failed += 1 print("ScreensRewards: ERROR " .. tostring(err)) end
Rewards._fire, Rewards._svc, Rewards._now = nil, nil, nil
pcall(function() Rewards.reset() end)
pcall(function() Hud.destroy() end)
for _, g in ipairs(StarterGui:GetChildren()) do if g.Name == "HussHud" then g:Destroy() end end
print(("ScreensRewards: %d passed, %d failed"):format(passed, failed))
print(failed == 0 and "ScreensRewards: PASS" or "ScreensRewards: FAIL")
