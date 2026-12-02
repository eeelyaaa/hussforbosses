--!nonstrict
-- Ui/Rewards: the Rewards screen (G10 daily, G11 group join, G12 invite a friend; m5-design.md sections 4 and 5, m5-fun-ui.md 3.9 and 3.11).
--   * the 7-day strip: seven tiles in one row (days 1-6 at 76 x 96, day 7 at 112 x 96), a track line behind; claimed days dim with the done
--     tick, today's tile is cash green, raised 10 px, and bounces (Kit.attention priority 80, mode "hop": the only thing that moves); a future
--     day shows its reward at TODAY's values (the quote); day 7 holds the Epic boss portrait on the Epic tier colour.
--   * CLAIM (green, 160 x 52) under the strip; after the claim it becomes a white well "Next reward in 5h 12m" (once a minute).
--   * the claim moment on the tile itself (1.5 s, a tap skips to the end): chestClosed shakes, chestOpen slams with a burst, the reward icon
--     rises and its amount counts up, six icons fly to the cash plate, the tile stamps CLAIMED. Day 7 then shows the rarity reveal card.
--   * the group card (emblem, JOIN / CLAIM / TRY AGAIN) and the invite card (counts, INVITE, a neutral line after the prompt).
-- Authority: nothing here grants or computes a reward. Every amount shown is the server's quote (Rewards.Quote) or state (Rewards.State); the
-- client sends Rewards.Claim { quoteKey }, Rewards.GroupClaim {} (after Roblox's own group prompt said Joined / AlreadyMember, or CLAIM as a
-- member) and the analytics-only GroupPromptReport / InviteReport. A missing remote or state is guarded: the screen shows what it has.
-- Roblox's prompts (vault/roblox-docs/social-rewards-policy.md, 2026-11-28): GroupService:PromptJoinAsync(groupId) and
-- SocialService:CanSendGameInviteAsync / PromptGameInvite, each in a pcall. The group claim after a Joined result is the player's, the
-- server asks IsInGroupAsync only then.
--   Rewards.start(ctx)  Rewards.open()  Rewards.close()  Rewards.isOpen()
-- M7 HUD (the manager, 2026-12-02: "Put it in Rewards"; TEAM CALL M7-HUD-5): with the CALENDAR flag on, a third tab, EVENTS, holds the hours list
-- (Ui/EventChip.buildRows: Boss Hours with Wins n / 5, Titan Hours today and tomorrow, the Rush Weekend, in the player's local time). It sits in the
-- tab bar, so the D-pad / stick reaches it with the other tabs and B closes the screen. A red "!" sits on the tab until it was opened once (EventChip.unseen).
-- With PLAYTIME off and CALENDAR on the bar is DAILY | EVENTS; with both off the screen is the daily screen exactly as before.
-- PTR-3 (requirements/playtime-rewards.md section 6): when the server's PlaytimeRewards.State says the feature is on, a tab bar (DAILY | PLAYTIME)
-- tops the screen and the PLAYTIME tab shows the 8 gift tiles (locked with a live countdown, ready, claimed); the claim moment is the daily's
-- (claimMoment, below). With the feature off, or no State, the screen is exactly the daily screen (no tab bar). What it knows of the gifts
-- comes from Ui/Playtime (the model: State, the derived countdown); the claim sends PlaytimeRewards.Claim { index, quoteKey } and the server's
-- PlaytimeRewards.Result is the only source of the moment.
--   Check seams: Rewards.onQuote(q) / onState(s) / onResult(r) (what the remotes call), Rewards.onPlaytimeResult(r), Rewards._fire(family, name, payload) (replaces the
--   remote), Rewards._svc ({ joinPrompt(groupId) -> status, isMember() -> bool, canInvite() -> bool, invite(message) }), Rewards._now() (server
--   time), Rewards.snapshot(), Rewards.reset().
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Counters = require(script.Parent.Counters)
local Playtime = require(script.Parent.Playtime)
local Toasts = require(script.Parent.Toasts)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared:WaitForChild("Skin"))
local Net = require(Shared:WaitForChild("Net"))
local Config = require(Shared:WaitForChild("Config"))
local Ids = require(Shared:WaitForChild("Ids"))
local TestHooks = require(Shared:WaitForChild("TestHooks"))
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names

local Rewards = {}
Rewards.AUTO_START = false
local PT = Config.UiScreens.PLAYTIME

-- design px layout of the screen (874 x 402 frame); the amounts, texts and timings are the server's, the skin's and Config's.
local L = {
	WIDTH = 640,
	TILE_W = 76, TILE_W7 = 112, TILE_H = 96, TILE_GAP = 6, RAISE = 10, LIP = 3,
	STRIP_H = 106, TRACK_H = 6, DAYS_H = Config.UiScreens.DAY7.DAYS_H, -- M6 UI-1: the "<name> in N days" line under the track
	CLAIM_W = 160, CLAIM_H = 52,
	-- M6 TXT (the manager, 2026-11-30: "the bottom of buttons touches the bottom border of cards ... it should have a small gap"): a Kit.Button's
	-- lip hangs lipPx below its face, so the card is as tall as the button's top + height + lip + the kit's gap (U.gap, the 8 px the emblem and the
	-- button already keep to the card's other edges); it was 112, which left the lip on the border
	BTN_Y = 62, BTN_H = 44,
	CARD_W = 304, CARD_H = 62 + 44 + U.lipPx + U.gap, CARD_GAP = 12,
	SEQ_S = 1.5, -- the claim moment
	COUNTDOWN_EVERY_S = 60,
	HOP_PX = 6, HOP_T = 0.16, HOP_PERIOD = 1.6,
}

local S = {
	quote = nil, -- the last Rewards.Quote
	state = nil, -- the last Rewards.State
	member = nil, -- the client's own read of the group (true / false / nil unknown); display only, the server decides at the claim
	groupPhase = nil, -- nil | "claiming" | "updating" | "pending" | "failed"
	groupMsg = nil,
	inviteCan = nil, -- true / false / nil (not asked yet)
	inviteMsg = nil,
	pendingDaily = false,
	tab = "daily", -- PTR-3: the tab the screen shows ("daily" | "playtime"); chosen again at each open (Rewards.open)
	pendingPT = false, -- PTR-3: the index of the playtime gift whose claim is out, false when none
	retryPT = nil, -- PTR-3: a gift whose claim came back stale: claimed once more with the fresh State's key
	retriedPT = nil, -- PTR-3: the gift of that one retry (a second stale answer is a toast, never a loop)
	anim = nil, -- { skip = function, done = boolean } while the claim moment plays
	dirty = false,
	reported = {},
	clock = 0, -- bumps on every build: stops the countdown loop of a closed screen
}
local modal = nil
local refs = {} -- the live widgets of the open screen (for the checks)

-- ---------------------------------------------------------------- helpers

local function T(): any
	return N.ui.rewards
end

local function fill(text: string, vals): string
	return Hud.fill(text, vals)
end

local function reduced(): boolean
	return Kit.reduced()
end

local function serverNow(): number
	if Rewards._now then
		return Rewards._now()
	end
	return os.time()
end

local function fire(family: string, name: string, payload)
	if Rewards._fire then
		Rewards._fire(family, name, payload)
		return
	end
	task.spawn(function()
		local ok, remote = pcall(Net.get, family, name)
		if ok and remote then
			remote:FireServer(payload)
		end
	end)
end

-- PTR-3: the model's requests (the State ask) go out through this module's seam, so one check seam covers both
Playtime._fire = function(family: string, name: string, payload)
	fire(family, name, payload)
end

local function cashText(n: number?): string
	return (N.ui.cashPrefix or "") .. Counters.short(n or 0)
end

-- M5 G2: a day tile's cash when the full number does not fit its well at the text floor (640x300): one decimal and a suffix
local function compactCash(n: number): string
	local suf = N.ui.suffix or {}
	local v, i = n, 0
	while v >= 1000 and i < #suf do
		v /= 1000
		i += 1
	end
	local str = if i == 0 then tostring(math.floor(v + 0.5)) else (string.format("%.1f", math.floor(v * 10) / 10):gsub("%.0$", "") .. suf[i])
	return (N.ui.cashPrefix or "") .. str
end

local function minutes(seconds: number?): number
	return math.max(1, math.floor((seconds or 0) / 60 + 0.5))
end

local function key(k: string, fallback: string): string
	local t = T()
	return t[k] or t[fallback] or ""
end

-- "5h 12m" from a number of seconds, in the skin's words when it has them (Names.ui.rewards.timeHM / timeM), digits only otherwise
local function durationText(sec: number): string
	sec = math.max(0, math.floor(sec))
	local h, m = math.floor(sec / 3600), math.floor((sec % 3600) / 60)
	local t = T()
	if h > 0 then
		return if t.timeHM then fill(t.timeHM, { h = h, m = m }) else string.format("%d:%02d", h, m)
	end
	return if t.timeM then fill(t.timeM, { m = math.max(1, m) }) else string.format("0:%02d", math.max(1, m))
end

-- the icon key of a daily card
local function iconFor(card): string
	if card.kind == "boost" then
		return if card.boost == "income2x" then "cash2x" else "power2x"
	elseif card.kind == "boss" or card.kind == "special" then
		return "bossBeaten"
	end
	return "cash"
end

-- the boss portrait key for a day 7 boss (M6 UI-1: Ids.portraitKey, so the special has its own key; Kit.Portrait draws a rarity silhouette
-- when the key has no image yet: never an empty frame, never the wrong creature's face)
local function portraitFor(creatureId: string?): string
	return Ids.portraitKey(creatureId) or "portraitZ1T4"
end

-- ---------------------------------------------------------------- what to draw (from the server's quote and state only)

local function dailyView()
	local q, st = S.quote, S.state and S.state.daily
	local rows = Config.Rewards.DAILY
	local cards = {}
	for i = 1, #rows do
		local qc = q and q.cards and q.cards[i]
		cards[i] = qc or { kind = rows[i].kind, boost = rows[i].boost, seconds = rows[i].seconds, pending = true }
		-- M6-G1: since DAY7.LIVE the Config row itself is kind 'special' (no creatureId; the server's quote adds it): a pending card
		-- drew a COMMON chip until the quote came. The special card is always Ids.SPECIAL.
		if cards[i].kind == "special" and cards[i].creatureId == nil then
			cards[i].creatureId = Ids.SPECIAL
		end
	end
	-- M6 UI-1 (HFB_Day7Show): force the last card to the special, display only, so the card can be checked before the server serves it
	if S.day7Force and cards[#rows] and cards[#rows].kind ~= "special" then
		cards[#rows] = { kind = "special", creatureId = Ids.SPECIAL, cash = Config.Rewards.DAY7.ROW.min }
	end
	local index = (q and q.index) or (st and st.index) or 1
	local claimable = false
	if q then
		claimable = q.claimable == true
	elseif st then
		claimable = st.claimable == true
	end
	local lastDay = (st and st.lastDay) or 0
	local through
	if claimable then
		through = index - 1
	elseif lastDay == 0 then
		through = 0
	else
		through = if index == 1 then #rows else index - 1
	end
	local nextAt = (st and st.nextDayAt) or (q and q.nextDayAt)
	return { index = index, claimable = claimable, through = math.clamp(through, 0, #rows), cards = cards, nextAt = nextAt, known = q ~= nil or st ~= nil, never = lastDay == 0 and (st == nil or st.enabled ~= false) }
end

local function amountText(card): string
	if card.kind == "boost" then
		local t = key("boostTile", "boostPower")
		return fill(t, { n = minutes(card.seconds) })
	elseif card.kind == "boss" then
		return key("epicBoss", "epicBoss")
	elseif card.kind == "special" then
		-- M7 W2 merge (DAY7_ROTATION; Rewards card 7 `give`): a special already owned gives a star ("+1 STAR") or comes back after a sale
		-- ("BACK!"); a new one reads its name as in M6 (give 'new', or no give: flag off). `full` arrives as kind 'boss' (the Epic line).
		local t = T()
		if card.give == "star" and typeof(t.giveStar) == "string" then
			return t.giveStar
		elseif card.give == "back" and typeof(t.giveBack) == "string" then
			return t.giveBack
		end
		return N.creatures[card.creatureId or Ids.SPECIAL] or "" -- M6 UI-1: the day-7 card reads the special's name; its cash is in the claim toast
	end
	if card.pending or not card.cash then
		return "..."
	end
	return cashText(card.cash)
end

-- ---------------------------------------------------------------- small builders

local function text(parent, str: string, size: number, p)
	p = p or {}
	local l = Kit.Text(parent, { name = p.name or "Text", text = str, size = size, color = p.color or C.white, plain = p.plain, body = p.body, align = p.align or Enum.TextXAlignment.Center, position = p.position, sizeU = p.sizeU, anchor = p.anchor })
	l.ZIndex = p.z or 5
	if p.wrap then
		l.TextWrapped = true
	end
	return l
end

local function wellText(parent, str: string, size: number, p)
	p = p or {}
	p.color, p.plain, p.body = C.ink, true, true
	return text(parent, str, size, p)
end

-- M6 TXT (TEAM CALL M6-TXT-1): a text-only line has no well: white, the kit's ink outline, straight on what is behind it
local function bareText(parent, str: string, size: number, p)
	p = p or {}
	p.color, p.plain, p.body = C.white, nil, nil
	return text(parent, str, size, p)
end

local function sticker(parent, str: string, fillColour: Color3, deg: number)
	local tag, lab = Kit.Tag(parent, { name = "Sticker", text = str, fill = fillColour, size = TY.small, textColor = C.white })
	Kit.outlineLabel(lab)
	Kit.tilt(tag, deg)
	tag.ZIndex = 5
	return tag
end

local function stampTag(parent, str: string)
	return Kit.stamp(parent, { text = str, fill = C.cashGreen, deg = -8, height = 26, size = TY.small, still = true })
end

-- ---------------------------------------------------------------- the strip

local function tileStatus(i: number, d): string
	if i <= d.through then
		return "claimed"
	elseif i == d.index and d.claimable then
		return "today"
	end
	return "future"
end

-- REL-PT-2 (the new-user playtest, 2026-11-30: the green SPECIAL tag's lower half covered "DAY 7"): the tag no longer hangs on the tile's top
-- edge. It sits wholly ABOVE the day-7 tile, in a band of its own at the top of the strip: the tag's height, a gap, both outlines (screen px, so
-- more design px on a phone) and room for today's hop. Returns the band's height (0 when day 7 is not the special) and the tag's lift above the tile.
local function chipBand(card): (number, number)
	if not (card and card.kind == "special") then
		return 0, 0
	end
	local s = math.max(Kit.scale(), 0.01)
	local oc, ot = U.wellOutlinePx / s, U.outlinePx / s
	local lift = 2 + math.ceil(oc + ot) -- tag bottom outline to the tile's top outline: 2 px clear
	return U.tierChipH + lift + math.ceil(oc) + L.HOP_PX, lift
end

local function buildStrip(body, W: number, d)
	local rows = Config.Rewards.DAILY
	local band, lift = chipBand(d.cards[#rows])
	local strip = Instance.new("Frame")
	strip.Name = "Strip"
	strip.BackgroundTransparency = 1
	strip.Size = UDim2.new(1, 0, 0, L.STRIP_H)
	strip.Position = UDim2.fromOffset(0, band)
	strip:SetAttribute("ChipBand", band)
	strip.Parent = body
	-- M6-G1 (ScreensRewards R8 at 640 x 300): the day-7 tile is as wide as the special's name needs at the text floor (Champ Roo ran
	-- past a 112 px tile there), never narrower than TILE_W7
	local w7 = L.TILE_W7
	local c7 = d.cards[#rows]
	if c7 and c7.kind == "special" then
		w7 = math.max(w7, math.ceil(Kit.measure(amountText(c7), TY.small, 400).X) + 22)
	end
	local total = 6 * L.TILE_W + w7 + 6 * L.TILE_GAP
	local x0 = math.floor((W - total) / 2)
	local xs, ws = {}, {}
	local x = x0
	for i = 1, #rows do
		ws[i] = if i == #rows then w7 else L.TILE_W
		xs[i] = x
		x += ws[i] + L.TILE_GAP
	end
	-- the track line behind the tiles: done part plateBlue, the rest pipEmpty
	local midY = L.RAISE + math.floor(L.TILE_H / 2)
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.BackgroundColor3 = C.pipEmpty
	track.BorderSizePixel = 0
	track.Size = UDim2.fromOffset(total, L.TRACK_H)
	track.Position = UDim2.fromOffset(x0, midY - L.TRACK_H / 2)
	track.Parent = strip
	local upTo = math.min(d.index, #rows)
	local doneW = xs[upTo] + ws[upTo] / 2 - x0
	local trackDone = Instance.new("Frame")
	trackDone.Name = "TrackDone"
	trackDone.BackgroundColor3 = C.plateBlue
	trackDone.BorderSizePixel = 0
	trackDone.Size = UDim2.fromOffset(if d.claimable or d.through > 0 then doneW else 0, L.TRACK_H)
	trackDone.Parent = track
	local tiles = {}
	for i = 1, #rows do
		local card = d.cards[i]
		local status = tileStatus(i, d)
		local isToday = status == "today"
		local fillC = C.panelGrey
		if status == "claimed" then
			fillC = Kit.shade(C.panelGrey, 0.9)
		elseif isToday then
			fillC = C.cashGreen
		elseif i == #rows then
			fillC = if card.kind == "special" then C.rarity.special else C.plateBlue -- M6 UI-1: champion teal for the special's tile
		end
		local y = if isToday then 0 else L.RAISE
		if isToday then
			local lip = Instance.new("Frame")
			lip.Name = "Lip" -- M5 G2: the kit's lip name (smooth by rule); only today's tile has one
			lip.BackgroundColor3 = Kit.shade(C.cashGreen, 0.6)
			lip.Size = UDim2.fromOffset(ws[i], L.TILE_H)
			lip.Position = UDim2.fromOffset(xs[i], y + L.LIP)
			lip.BorderSizePixel = 0
			lip.ZIndex = 2
			local lc = Instance.new("UICorner")
			lc.CornerRadius = UDim.new(0, U.radiusPx)
			lc.Parent = lip
			local ls = Instance.new("UIStroke")
			ls.Color = C.ink
			ls.Thickness = U.outlinePx
			ls.Parent = lip
			lip.Parent = strip
		end
		local tile = Kit.Plate(strip, { name = "Day" .. i, fill = fillC, size = UDim2.fromOffset(ws[i], L.TILE_H), position = UDim2.fromOffset(xs[i], y) })
		tile.ZIndex = 3
		tile:SetAttribute("Status", status)
		tile:SetAttribute("Day", i)
		local dayLab = text(tile, fill(T().day, { n = i }), TY.small, { name = "DayLabel", position = UDim2.fromOffset(0, 1), sizeU = UDim2.new(1, 0, 0, 21) }) -- M5 G2: 21 tall for the 640x300 floor
		Kit.outlineLabel(dayLab)
		local icon
		if status == "claimed" then
			icon = Kit.Icon(tile, "done", { name = "Icon", size = 44, position = UDim2.new(0.5, -22, 0, 22) })
		elseif i == #rows then
			local groundFill = if card.kind == "special" then (Kit.rarityStyle(card.creatureId)) else C.tier[4]
			local ground = Kit.Plate(tile, { name = "BossWell", fill = groundFill, size = UDim2.fromOffset(68, 60), position = UDim2.new(0.5, -34, 0, 21), quiet = true })
			ground.ZIndex = 4
			icon = Kit.Portrait(ground, portraitFor(card.creatureId), { name = "Icon", size = 56, position = UDim2.fromOffset(6, 2), fill = groundFill })
			if card.kind == "special" then
				-- the SPECIAL chip (champion teal, Names.rarity.special) above the tile, in the strip's chip band (REL-PT-2: never over DAY 7)
				local chip = Kit.RarityTag(tile, { name = "SpecialChip", creatureId = card.creatureId, position = UDim2.new(0.5, 0, 0, -lift), anchor = Vector2.new(0.5, 1) })
				chip.ZIndex = 8
				for _, dsc in ipairs(chip:GetDescendants()) do
					if dsc:IsA("GuiObject") then
						dsc.ZIndex = 9
					end
				end
			end
		else
			icon = Kit.Icon(tile, iconFor(card), { name = "Icon", size = 44, position = UDim2.new(0.5, -22, 0, 22) })
		end
		icon.ZIndex = 6
		local well = Kit.Well(tile, { name = "AmountWell", bare = true, size = UDim2.new(1, -6, 0, 22), position = UDim2.new(0, 3, 1, -28) }) -- M6 TXT: no box, so the line may use the tile's width (outlined heavy text is wider than the old Bold on a well; "2x 15m" was cut at 640 x 300)
		well.ZIndex = 5
		local amtStr = amountText(card)
		if card.kind ~= "boost" and card.kind ~= "boss" and card.kind ~= "special" and typeof(card.cash) == "number" and Kit.measure(amtStr, TY.small, 400).X > ws[i] - 18 then
			amtStr = compactCash(card.cash)
		end
		local amt = bareText(well, amtStr, TY.small, { name = "Amount", sizeU = UDim2.new(1, 0, 1, 0), position = UDim2.fromOffset(0, 0) })
		tiles[i] = { tile = tile, icon = icon, amount = amt, status = status, w = ws[i] }
	end
	return strip, tiles, band
end

-- REL-PT-3: the outline of buttons and cards in design px (UIStroke is screen px), whole px up
local function outlineD(): number
	return math.ceil(U.outlinePx / math.max(Kit.scale(), 0.01))
end

-- ---------------------------------------------------------------- the claim moment (on the tile itself)

local function finishAnim()
	local a = S.anim
	if not a or a.done then
		return
	end
	a.done = true
	S.anim = nil
	if S.dirty then
		S.dirty = false
		Rewards.refresh(true)
	end
end

-- res = the Rewards.Result of the claim, info = the tile record, card = the quoted card
local function claimMoment(res, info, card, fromScreen: Vector2?)
	local tile = info.tile
	local layer = Hud.layer()
	local a = { done = false, skipped = false }
	S.anim = a
	local function alive(): boolean
		return not a.done and tile.Parent ~= nil
	end
	local function stampIt()
		if tile.Parent then
			local tag = stampTag(tile, key("claimed", "claimed"))
			tag.AnchorPoint = Vector2.new(0.5, 0.5)
			tag.Position = UDim2.new(0.5, 0, 0.5, 0)
			tag.ZIndex = 9
			Kit.slam(tag)
			Kit.emitSound("stamp", tag)
		end
	end
	local function flyIt()
		if not (layer and tile.Parent) then
			return
		end
		local to
		local parts = Counters.parts()
		if card.kind == "cash" or card.kind == "boss" or card.kind == "special" or card.kind == "both" then
			to = parts and parts.cashPlate
		end
		local from = Kit.toDesign(layer, tile)
		from = from + Vector2.new(tile.AbsoluteSize.X / Kit.scale() / 2, tile.AbsoluteSize.Y / Kit.scale() / 2)
		if to then
			Kit.fly(layer, { icon = "cash", from = from, to = to, count = 6 })
		end
		-- PTR-3 (playtime gifts only: info.flyBoost): the boost icon flies to the boost's chip under its plate (the chip appears with the grant, so
		-- the plate it hangs under is the target until then): 2x Power under the Power plate, 2x Cash under the cash plate
		if info.flyBoost and (card.kind == "boost" or card.kind == "both") and parts then
			local ch = parts.chips and parts.chips[card.boost]
			local bto = if ch and ch.frame and ch.frame.Parent then ch.frame elseif card.boost == "income2x" then parts.cashPlate else parts.powerPlate
			if bto then
				Kit.fly(layer, { icon = if card.boost == "income2x" then "cash2x" else "power2x", from = from, to = bto, count = 3 })
			end
		end
	end
	local function revealBoss()
		if (card.kind == "boss" or card.kind == "special") and res.creatureId then
			local id = res.creatureId
			-- M6 UI-1: colour and word by Ids.rarityOf (the special is champion teal and reads SPECIAL, never EPIC)
			local col, word = Kit.rarityStyle(id, 4)
			Kit.celebrate({
				ribbon = key("newBoss", "claimed"),
				title = N.creatures[id] or "",
				portrait = portraitFor(id),
				fill = col,
				big = word,
				bigColor = col,
				reveal = true,
				hold = 2.6,
				burst = { colors = { col, C.white } },
			})
		end
	end
	local function done()
		stampIt()
		revealBoss()
		if info.afterStamp then
			info.afterStamp(res, card) -- PTR-3: the big gift's celebrate card
		end
		task.delay(0.1, finishAnim)
	end
	if reduced() then
		-- appears complete: the reward lands, the stamp, no shake, no flyers
		task.defer(function()
			if tile.Parent then
				flyIt()
				done()
			end
		end)
		return
	end
	-- a tap anywhere on the tile skips to the end
	local skipBtn = Instance.new("TextButton")
	skipBtn.Name = "Skip"
	skipBtn.Text = ""
	skipBtn.BackgroundTransparency = 1
	skipBtn.Size = UDim2.fromScale(1, 1)
	skipBtn.ZIndex = 20
	skipBtn.Parent = tile
	skipBtn.Activated:Connect(function()
		if not a.skipped and not a.done then
			a.skipped = true
			if info.icon.Parent then
				info.icon.Visible = false
			end
			done()
		end
	end)
	local chestIcon = Kit.Icon(tile, "chestClosed", { name = "Chest", size = 44, position = UDim2.new(0.5, -22, 0, 22) })
	chestIcon.ZIndex = 8
	info.icon.Visible = false
	Kit.emitSound("chest_shake", chestIcon)
	Kit.shake(chestIcon, 4, 3)
	local centre = Kit.toDesign(layer, tile) + Vector2.new(tile.AbsoluteSize.X / Kit.scale() / 2, tile.AbsoluteSize.Y / Kit.scale() / 2 - 12)
	task.delay(0.35, function()
		if not alive() or a.skipped then
			return
		end
		chestIcon:Destroy()
		local open = Kit.Icon(tile, "chestOpen", { name = "ChestOpen", size = 44, position = UDim2.new(0.5, -22, 0, 22) })
		open.ZIndex = 8
		Kit.slam(open)
		Kit.emitSound("chest_open", open)
		local colours = if card.kind == "cash" or card.kind == "both" then { C.cashGreen, C.white } else { C.plateBlue, C.white }
		Kit.burst(layer, centre, { count = "big", colors = colours, spread = 90 })
		task.delay(0.10, function()
			if not alive() or a.skipped then
				return
			end
			-- the reward icon rises 34 px out of the chest and its amount counts up above it
			-- REL-UI-2: a boss rises as its real model too (Kit.Portrait), as the special does
			local rise = (if card.kind == "special" or card.kind == "boss" then Kit.Portrait else Kit.Icon)(tile, if card.kind == "boost" then iconFor(card) elseif card.kind == "boss" or card.kind == "special" then portraitFor(res.creatureId) else "cash", { name = "Reward", size = 36, position = UDim2.new(0.5, -18, 0, 22) })
			rise.ZIndex = 9
			Kit.tween(rise, { Position = UDim2.new(0.5, -18, 0, 22 - 34) }, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			Kit.popScale(rise, 1.25, 0.1, 0.1)
			local amtLab = text(tile, "", TY.big, { name = "RiseAmount", position = UDim2.new(0, -20, 0, -12), sizeU = UDim2.new(1, 40, 0, 28), z = 10 })
			Kit.outlineLabel(amtLab)
			if card.kind == "cash" or card.kind == "boss" or card.kind == "special" or card.kind == "both" then
				local n = res.cash or card.cash or 0
				Kit.countTo(amtLab, 0, n, { dur = 0.5, tick = true, fmt = function(v: number): string
					return cashText(v)
				end })
			else
				amtLab.Text = fill(key("boostTile", "boostPower"), { n = minutes(res.seconds or card.seconds) })
			end
		end)
	end)
	task.delay(1.0, function()
		if alive() and not a.skipped then
			flyIt()
		end
	end)
	task.delay(1.2, function()
		if alive() and not a.skipped then
			done()
		end
	end)
	task.delay(L.SEQ_S + 0.6, function()
		-- safety: never leave the screen waiting on the moment
		if S.anim == a and not a.done then
			finishAnim()
		end
	end)
end

-- ---------------------------------------------------------------- the CLAIM row

local function claimDaily()
	local q = S.quote
	if S.pendingDaily or not q or not q.quoteKey then
		return
	end
	S.pendingDaily = true
	refs.claimTapped = (refs.claimTapped or 0) + 1
	fire("Rewards", "Claim", { quoteKey = q.quoteKey })
	task.delay(6, function()
		if S.pendingDaily then
			S.pendingDaily = false -- no answer: the button comes back
			Rewards.refresh()
		end
	end)
	Rewards.refresh()
end

local function buildClaimRow(body, W: number, y: number, d)
	local th = math.max(L.CLAIM_H, Kit.minDesign(U.touchMin))
	if d.claimable then
		local day = d.index
		local b = Kit.Button(body, { name = "Claim", text = fill(key("claimDay", "claim"), { n = day }), fill = C.cashGreen, textSize = TY.button, size = UDim2.fromOffset(L.CLAIM_W, th), position = UDim2.fromOffset(math.floor((W - L.CLAIM_W) / 2), y) })
		b.root.ZIndex = 4
		local ic = Kit.Icon(b.face, iconFor(d.cards[day]), { name = "DayIcon", size = 28, position = UDim2.new(1, -34, 0.5, -14) })
		ic.ZIndex = 8
		b.label.Size = UDim2.new(1, -40, 1, 0)
		b.label.Position = UDim2.fromOffset(4, 0)
		b.setEnabled(not S.pendingDaily and S.quote ~= nil)
		b.onActivated(claimDaily)
		refs.claim = b
		return th
	end
	local well = Kit.Well(body, { name = "NextWell", bare = true, size = UDim2.fromOffset(300, th - 8), position = UDim2.fromOffset(math.floor((W - 300) / 2), y + 4) })
	well.ZIndex = 4
	local function line(): string
		-- REL-PT-9: a player who has never claimed and cannot claim yet is in the tutorial (the server holds day 1 until it ends): say so, not a countdown
		if d.never and T().afterTutorial then
			return T().afterTutorial
		end
		if d.nextAt then
			return fill(T().nextIn, { time = durationText(d.nextAt - serverNow()) })
		end
		return ""
	end
	local lab = bareText(well, line(), TY.small, { name = "NextIn", sizeU = UDim2.new(1, -8, 1, 0), position = UDim2.fromOffset(4, 0) })
	refs.nextIn = lab
	-- once a minute, never per second; a rebuild bumps S.clock and ends this loop
	local mine = S.clock
	task.spawn(function()
		while S.clock == mine and lab.Parent do
			task.wait(L.COUNTDOWN_EVERY_S)
			if S.clock == mine and lab.Parent then
				lab.Text = line()
			end
		end
	end)
	return th
end

-- ---------------------------------------------------------------- services (Roblox's own prompts), seams for the checks

local function svc()
	if Rewards._svc then
		return Rewards._svc
	end
	return {
		isMember = function(): boolean
			local player = Players.LocalPlayer
			local ok, r = pcall(function()
				return player:IsInGroupAsync(Config.GroupId)
			end)
			return ok and r == true
		end,
		joinPrompt = function(groupId: number): string
			local ok, r = pcall(function()
				return game:GetService("GroupService"):PromptJoinAsync(groupId)
			end)
			if not ok then
				return "error"
			end
			return tostring(r):gsub("^Enum%.GroupMembershipStatus%.", "")
		end,
		canInvite = function(): boolean
			local ok, r = pcall(function()
				return game:GetService("SocialService"):CanSendGameInviteAsync(Players.LocalPlayer)
			end)
			return ok and r == true
		end,
		invite = function(message: string): boolean
			local ok = pcall(function()
				local options = Instance.new("ExperienceInviteOptions")
				options.PromptMessage = message
				game:GetService("SocialService"):PromptGameInvite(Players.LocalPlayer, options)
			end)
			return ok
		end,
	}
end

local function report(family: string, name: string, payload, once: string?)
	if once then
		if S.reported[once] then
			return
		end
		S.reported[once] = true
	end
	fire(family, name, payload)
end

-- the group button: JOIN opens Roblox's prompt; CLAIM / a Joined result sends GroupClaim (the server decides; nothing is granted here)
local function groupPressed()
	if S.groupPhase == "claiming" then
		return
	end
	local function claim()
		S.groupPhase = "claiming"
		S.groupMsg = nil
		fire("Rewards", "GroupClaim", {})
		task.delay(6, function()
			if S.groupPhase == "claiming" then
				S.groupPhase = "failed"
				S.groupMsg = T().reasonError
				Rewards.refresh()
			end
		end)
		Rewards.refresh()
	end
	if S.member == true or S.groupPhase == "updating" or S.groupPhase == "failed" then
		claim() -- CLAIM, or TRY AGAIN (a member whose first check the server could not confirm yet)
		return
	end
	task.spawn(function()
		report("Rewards", "GroupPromptReport", { stage = "promptShown" }, "gp_shown")
		local status = svc().joinPrompt(Config.GroupId)
		report("Rewards", "GroupPromptReport", { stage = "result", status = status })
		if status == "Joined" or status == "AlreadyMember" then
			S.member = true
			claim()
		elseif status == "JoinRequestPending" then
			S.groupPhase = "pending"
			S.groupMsg = T().groupPending
			Rewards.refresh()
		end -- None / error: nothing happens (the player closed the prompt)
	end)
end

local function invitePressed()
	task.spawn(function()
		report("Rewards", "InviteReport", { stage = "pressed" })
		local can = svc().canInvite()
		S.inviteCan = can
		if not can then
			report("Rewards", "InviteReport", { stage = "unavailable" })
			S.inviteMsg = T().inviteUnavailable
			Rewards.refresh()
			return
		end
		report("Rewards", "InviteReport", { stage = "promptShown" })
		local ok = svc().invite(T().invitePrompt)
		if ok then
			report("Rewards", "InviteReport", { stage = "closed" })
			S.inviteMsg = T().inviteSent -- neutral: never "sent" or "declined"
		else
			report("Rewards", "InviteReport", { stage = "error" })
			S.inviteMsg = T().reasonError
		end
		Rewards.refresh()
	end)
end

-- ---------------------------------------------------------------- the two cards

-- REL-PT-3 (the manager, 2026-11-30: "make sure no buttons overlay like the 'claim day 1 button'"; the playtest: the group card's CLAIM sat
-- flush with the card's right border and close to its bottom): a card's button keeps the kit's gap (U.gap) to the card's inner edge on the
-- right and the bottom, and to the sticker row above it, measured from its OUTLINE (3 screen px: 4 design px on a phone), not its face.
-- Returns the button's width, x and y, and the card's height.
local function cardGeom(): (number, number, number, number)
	local o, G = outlineD(), U.gap
	local bw = 112
	local bx = L.CARD_W - G - o - bw
	local by = 32 + 26 + G + o -- under the sticker row (32 + 26)
	return bw, bx, by, by + L.BTN_H + U.lipPx + o + G
end

local function buildCard(parent, name: string, x: number, y: number, iconKey: string, head: string)
	local _, _, _, ch = cardGeom()
	local card = Kit.Panel(parent, { name = name, size = UDim2.fromOffset(L.CARD_W, ch), position = UDim2.fromOffset(x, y) })
	card.ZIndex = 3
	local emblem = Kit.Well(card, { name = "EmblemWell", picture = true, size = UDim2.fromOffset(56, 56), position = UDim2.fromOffset(8, 8) })
	emblem.ZIndex = 4
	local ic = Kit.Icon(emblem, iconKey, { name = "Emblem", size = 48, position = UDim2.fromOffset(2, 2) })
	ic.ZIndex = 6
	local hd = text(card, head, TY.name, { name = "Head", align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(72, 6), sizeU = UDim2.new(1, -80, 0, 22) })
	Kit.strongStroke(hd)
	hd.TextTruncate = Enum.TextTruncate.AtEnd
	local row = Instance.new("Frame")
	row.Name = "Stickers"
	row.BackgroundTransparency = 1
	row.Position = UDim2.fromOffset(72, 32)
	row.Size = UDim2.new(1, -80, 0, 26)
	row.ZIndex = 4
	local lay = Instance.new("UIListLayout")
	lay.FillDirection = Enum.FillDirection.Horizontal
	lay.Padding = UDim.new(0, 6)
	lay.VerticalAlignment = Enum.VerticalAlignment.Center
	lay.Parent = row
	row.Parent = card
	return card, row
end

local function messageWell(card, str: string, x: number, w: number)
	-- M5 G2: as tall as its wrapped text at the text floor (640x300 wraps the count line onto a third line); the card grows with it
	local h = math.max(42, math.ceil(Kit.measure(str, TY.small, w - 12, false).Y) + 4)
	if 62 + h + 8 > card.Size.Y.Offset then
		card.Size = UDim2.fromOffset(card.Size.X.Offset, 62 + h + 8)
	end
	local well = Kit.Well(card, { name = "MessageWell", bare = true, size = UDim2.fromOffset(w, h), position = UDim2.fromOffset(x, 62) })
	well.ZIndex = 4
	local lab = bareText(well, str, TY.small, { name = "Message", align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(6, 0), sizeU = UDim2.new(1, -12, 1, 0), wrap = true })
	return well, lab
end

local function buildGroupCard(body, x: number, y: number, d)
	local t = T()
	local g = (S.state and S.state.group) or { rewarded = false, cash = 0, seconds = Config.Rewards.GROUP.seconds }
	local card, stickers = buildCard(body, "GroupCard", x, y, "group", key("groupHead", "groupTitle"))
	sticker(stickers, fill(t.cash, { cash = cashText(g.cash) }), C.cashGreen, -4)
	sticker(stickers, fill(t.boostPower, { n = minutes(g.seconds) }), C.hussRed, 4)
	local bw, bx, by = cardGeom()
	local mw = bx - outlineD() - U.gap - 8 -- REL-PT-3: the message keeps the gap to the button's outline
	if g.rewarded then
		messageWell(card, S.groupMsg or t.groupDone, 8, mw) -- M5 G2 (R5): a 'once' answer keeps its own line
		local tag = stampTag(card, key("claimed", "claimed"))
		tag.AnchorPoint = Vector2.new(0.5, 0.5)
		tag.Position = UDim2.fromOffset(bx + bw / 2, by + L.BTN_H / 2)
		tag.ZIndex = 8
		refs.groupDone = true
		return card
	end
	if S.groupMsg then
		messageWell(card, S.groupMsg, 8, mw)
	end
	local mode = "join"
	if S.groupPhase == "updating" or S.groupPhase == "failed" then
		mode = "again"
	elseif S.member == true then
		mode = "claim"
	end
	local label = if mode == "claim" then t.claim elseif mode == "again" then t.tryAgain else t.join
	local btn = Kit.Button(card, { name = "GroupButton", text = label, fill = if mode == "claim" then C.cashGreen else C.white, ink = mode ~= "claim", textSize = TY.button, size = UDim2.fromOffset(bw, L.BTN_H), position = UDim2.fromOffset(bx, by) })
	btn.root.ZIndex = 5
	btn.setEnabled(S.groupPhase ~= "claiming" and S.groupPhase ~= "pending")
	btn.onActivated(groupPressed)
	btn.face:SetAttribute("Mode", mode)
	refs.groupButton = btn
	if mode == "claim" and not d.claimable then
		Kit.attention(btn.root, 80) -- the only claim on screen: it pulses (priority 80)
	end
	return card
end

local function buildInviteCard(body, x: number, y: number)
	local t = T()
	local iv = (S.state and S.state.invite) or { total = 0, today = 0, cap = Config.Rewards.INVITE.DAILY_CAP, cash = 0 }
	local card, stickers = buildCard(body, "InviteCard", x, y, "invite", key("inviteHead", "inviteTitle"))
	sticker(stickers, fill(t.cash, { cash = cashText(iv.cash) }), C.cashGreen, -4)
	sticker(stickers, fill(t.boostCash, { n = minutes(Config.Rewards.INVITE.INVITER_SECONDS) }), C.cashGreen, 4)
	local bw, bx, by = cardGeom()
	local count = fill(t.inviteCount, { n = iv.total or 0, m = iv.today or 0, cap = iv.cap or Config.Rewards.INVITE.DAILY_CAP })
	-- M6 N6 (the manager: "verify it actually gives cash. I wasn't able to verify."): the card says plainly what each side gets and
	-- when, and what is on the way. The amounts are the server's (State.invite): the friend's gift, this player's credit now.
	local I = Config.Rewards.INVITE
	local how = t.inviteHow and fill(t.inviteHow, {
		friend = cashText(iv.friendCash or I.INVITEE_CASH),
		cash = cashText(iv.cash),
		n = minutes(iv.seconds or I.INVITER_SECONDS),
	})
	local status = S.inviteMsg or count
	if (iv.pending or 0) > 0 and t.inviteWaiting then
		status ..= "\n" .. fill(t.inviteWaiting, { p = iv.pending })
	end
	refs.inviteText = if how then (how .. "\n" .. status) else status
	messageWell(card, refs.inviteText, 8, bx - outlineD() - U.gap - 8)
	local btn = Kit.Button(card, { name = "InviteButton", text = t.invite, fill = C.white, ink = true, textSize = TY.button, size = UDim2.fromOffset(bw, L.BTN_H), position = UDim2.fromOffset(bx, by) })
	btn.root.ZIndex = 5
	btn.setEnabled(S.inviteCan ~= false)
	btn.onActivated(invitePressed)
	refs.inviteButton = btn
	return card
end

-- ---------------------------------------------------------------- M7 W2: the NEXT WEEK card (spec 2.1; flag DAY7_ROTATION)

-- A small white card at the left end of the strip's chip band (the SPECIAL chip sits over day 7 at the right end, so they never meet): a black
-- silhouette and "NEXT WEEK  ???" while next week's special is not owned (Rewards.State nextOwned == false), "NEXT WEEK  COMING SOON" while the
-- active rotation has one entry (nextSpecial == nil), and its picture and name once it is owned. Drawn only while the server sends the rotation's
-- fields (nextOwned ~= nil: DAY7_ROTATION on there) and the client flag is on; off = the M6 screen. The server's State is the only source.
local function buildNextWeek(body, strip, tiles)
	local st = S.state
	if not (st and st.nextOwned ~= nil and Config.Features.client("DAY7_ROTATION")) then
		return nil
	end
	local t = T()
	local id = if typeof(st.nextSpecial) == "string" then st.nextSpecial else nil
	local owned = id ~= nil and st.nextOwned == true
	local answer = if owned then (N.creatures[id] or "") elseif id == nil then t.comingSoon else t.nextUnknown
	local str = t.nextWeek .. "  " .. answer
	local pic, gap, pad = 18, 6, 8
	local w = math.min(math.ceil(Kit.measure(str, TY.small, 500).X) + pic + gap + 2 * pad, 300)
	local x0 = if tiles[1] and tiles[1].tile then tiles[1].tile.Position.X.Offset else 0
	local card = Kit.Well(body, { name = "NextWeek", size = UDim2.fromOffset(w, U.tierChipH), position = UDim2.fromOffset(x0, 0) })
	card.ZIndex = 3
	card:SetAttribute("Owned", owned)
	card:SetAttribute("Coming", id == nil)
	local sil
	if owned then
		sil = Kit.Portrait(card, portraitFor(id), { name = "Picture", size = pic, position = UDim2.fromOffset(pad - 2, (U.tierChipH - pic) / 2), creatureId = id })
	else
		sil = Kit.Portrait(card, nil, { name = "Silhouette", size = pic, position = UDim2.fromOffset(pad - 2, (U.tierChipH - pic) / 2), fill = C.ink }) -- black: the tint is the fill darkened toward ink
	end
	sil.ZIndex = 5
	local lab = wellText(card, str, TY.small, { name = "Label", align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(pad + pic + gap - 2, 0), sizeU = UDim2.new(1, -(pad + pic + gap + pad - 4), 1, 0) })
	lab.TextTruncate = Enum.TextTruncate.AtEnd
	refs.nextWeek, refs.nextWeekLabel = card, lab
	return card
end

-- ---------------------------------------------------------------- the screen

-- the daily tab: the screen as it was before PTR-3 (drawn straight into the body, or into the tab's content frame)
local function buildDaily(body, m, W: number)
	local d = dailyView()
	local strip, tiles, band = buildStrip(body, W, d)
	refs.strip, refs.tiles = strip, tiles
	refs.nextWeek, refs.nextWeekLabel = nil, nil
	if band > 0 then
		buildNextWeek(body, strip, tiles) -- the chip band is the card's room: no band (day 7 is not the special) = no card
	end
	-- today bounces; nothing else on the screen moves (priority 80)
	local todayInfo = tiles[d.index]
	if todayInfo and todayInfo.status == "today" then
		Kit.attention(todayInfo.tile, 80, { mode = "hop", px = L.HOP_PX, t = L.HOP_T, period = L.HOP_PERIOD })
		refs.today = todayInfo.tile
	end
	local o = outlineD()
	local y = band + L.STRIP_H + 4
	local above = band + L.STRIP_H + o -- REL-PT-3: the lowest edge above the CLAIM row (the tiles' outline, or the days line)
	-- M6 UI-1 (m6-design s1.3): the short-term goal, from day 1: "<name> in N days" / "<name> tomorrow!" under the track (hidden on day 7 itself)
	local last = d.cards[#d.cards]
	local m6 = N.m6 and N.m6.day7
	if m6 and last and last.kind == "special" then
		local n = #d.cards - d.index + (if d.claimable then 0 else 1)
		if n >= 1 then
			local nm = N.creatures[last.creatureId or Ids.SPECIAL] or ""
			local line = text(body, string.upper(fill(if n == 1 then m6.tomorrow else m6.daysLeft, { name = nm, n = n })), TY.small, { name = "DaysLeft", position = UDim2.fromOffset(0, y), sizeU = UDim2.new(1, 0, 0, L.DAYS_H) })
			Kit.outlineLabel(line)
			refs.daysLeft = line
			y += L.DAYS_H
			above = y
		end
	end
	-- REL-PT-3: the CLAIM button (or the next-reward line in its place) keeps the kit's gap from its outline to what is above it and to the cards
	-- below it (their outlines included); its lip hangs U.lipPx under its face
	y = above + U.gap + o
	local th = buildClaimRow(body, W, y, d)
	y += th + U.lipPx + o + U.gap + o
	-- M5 G2 (M5-R-1 P4): a card whose server switch is off (State.<card>.enabled == false; live group card until Q-M5-R1) is not built
	local st = S.state or {}
	local showGroup = not (st.group and st.group.enabled == false)
	local showInvite = not (st.invite and st.invite.enabled == false)
	local n = (if showGroup then 1 else 0) + (if showInvite then 1 else 0)
	if n == 0 then
		return y + U.lipPx + 6
	end
	local gx = math.floor((W - (n * L.CARD_W + (n - 1) * L.CARD_GAP)) / 2)
	if showGroup then
		buildGroupCard(body, gx, y, d)
		gx += L.CARD_W + L.CARD_GAP
		if not S.reported.cardShown then
			report("Rewards", "GroupPromptReport", { stage = "cardShown" }, "cardShown")
		end
	end
	local cardH = select(4, cardGeom())
	if showInvite then
		local ic = buildInviteCard(body, gx, y)
		cardH = math.max(cardH, ic.Size.Y.Offset)
	end
	local gc = body:FindFirstChild("GroupCard")
	if gc then
		cardH = math.max(cardH, gc.Size.Y.Offset)
	end
	return y + cardH + U.lipPx + 6
end

-- ---------------------------------------------------------------- PTR-3: the PLAYTIME tab (requirements/playtime-rewards.md section 6)

local function PTT(): any
	return N.ui.playtime
end

-- the icon of a gift tile: the big gift (the last, kind 'both') is the gift box, a boost its own boost icon, cash the cash icon
local function giftIcon(g): string
	if g.big then
		return "rewards"
	elseif g.kind == "boost" then
		return if g.boost == "income2x" then "cash2x" else "power2x"
	end
	return "cash"
end

local function boostLine(boost: string?, seconds: number?, plus: boolean?): string
	local t = PTT()
	local k = if boost == "income2x" then (if plus then "plusBoostCash" else "boostCash") else "boostPower"
	return fill(t[k] or "", { n = Playtime.fmt.minutes(seconds) })
end

-- the amount line of a tile: the server's quote for today ("+$1.2K", "2x Power 5m"); compact cash when the full number would not fit
local function giftAmount(g, w: number): string
	if g.kind == "boost" then
		local str = boostLine(g.boost, g.seconds)
		if Kit.measure(str, TY.small, 400).X > w - 18 and N.ui.rewards.boostTile then
			str = fill(N.ui.rewards.boostTile, { n = Playtime.fmt.minutes(g.seconds) }) -- "2x 10m": the icon says which boost
		end
		return str
	end
	if typeof(g.cash) ~= "number" then
		return "..."
	end
	local str = fill(PTT().cash, { cash = cashText(g.cash) })
	if Kit.measure(str, TY.small, 400).X > w - 18 then
		str = fill(PTT().cash, { cash = compactCash(g.cash) })
	end
	return str
end

-- the top line's two texts: "Played today: 12m" and, on the right, what matters now (the tutorial hold, the day-end countdown, a paused
-- clock, or the time to the next gift; nothing when every gift is ready or taken)
local function topLine(v): (string, string)
	local t = PTT()
	local left = fill(t.played, { time = Playtime.fmt.played(v.played) })
	local right
	if v.held then
		right = t.held
	elseif v.allClaimed then
		right = fill(t.allDone, { time = Playtime.fmt.countdown(v.dayIn or 0) })
	elseif v.next == nil then
		right = ""
	elseif not v.active then
		right = t.paused
	else
		right = fill(t.nextIn, { time = Playtime.fmt.countdown(v.nextIn or 0) })
	end
	return left, right
end

local function claimGift(i: number)
	if S.pendingPT then
		return
	end
	local v = Playtime.view()
	if not (v.enabled and v.quoteKey) then
		return
	end
	S.pendingPT = i
	refs.ptTapped = (refs.ptTapped or 0) + 1
	fire("PlaytimeRewards", "Claim", { index = i, quoteKey = v.quoteKey })
	task.delay(PT.PENDING_S, function()
		if S.pendingPT == i then
			S.pendingPT = false -- no answer: the tiles answer again
			S.dirty = false
			Rewards.refresh()
		end
	end)
end

local function ptPressed(i: number)
	local v = Playtime.view()
	local g = v.enabled and v.gifts[i] or nil
	if not g then
		return
	end
	local info = refs.pt and refs.pt.tiles[i]
	if g.state == "ready" then
		claimGift(i)
	elseif g.state == "locked" then
		-- never silence: the tile shakes and the toast says when (or that the tutorial comes first)
		if info and info.tile.Parent then
			Kit.shake(info.tile, 4, 3)
			Kit.emitSound("refuse", info.tile)
		end
		if v.held then
			Toasts.show(PTT().held, "info")
		else
			Toasts.show(fill(PTT().readyIn, { time = Playtime.fmt.countdown(g.remaining or g.at) }), "info")
		end
	end
end

-- one gift tile (a Kit.Button: the A button, the tap and the hover are the kit's), 132 x 92: the time label, the reward icon, the amount.
-- Ready: cash green and raised; locked: panel grey, the icon half faded with the padlock, the next one outlined plate blue with the live
-- countdown; claimed: dimmed, the done tick and the CLAIMED stamp; the big gift (the last) has a gold outline in every state.
local function giftTile(parent, g, x: number, y: number, isNext: boolean)
	local ready, locked, claimed = g.state == "ready", g.state == "locked", g.state == "claimed"
	local fillC = if claimed then Kit.shade(C.panelGrey, 0.9) elseif ready then C.cashGreen else C.panelGrey
	local b = Kit.Button(parent, { name = "Gift" .. g.index, text = "", fill = fillC, size = UDim2.fromOffset(PT.TILE_W, PT.TILE_H), position = UDim2.fromOffset(x, if ready then y else y + PT.RAISE), sound = if ready then nil else false })
	b.root.ZIndex = 3
	local stroke = b.face:FindFirstChildOfClass("UIStroke")
	if stroke then
		if g.big then
			stroke.Color = C.shopGold
		elseif locked and isNext then
			stroke.Color = C.plateBlue
		end
	end
	local face = b.face
	b.face:SetAttribute("Status", g.state)
	b.face:SetAttribute("Gift", g.index)
	local labelText, lx = nil, 0
	if ready then
		labelText = PTT().claim -- PTR-UI-1: the time is moot once unlocked, so the word CLAIM takes the label's place (the tile stays 92 tall at the text floor)
	elseif locked and isNext then
		labelText = Playtime.fmt.countdown(g.remaining or g.at)
		local ti = Kit.Icon(face, "timer", { name = "TimerIcon", size = PT.SMALL_ICON, position = UDim2.fromOffset(8, 1) })
		ti.ZIndex = 6
		lx = PT.SMALL_ICON / 2 + 4
	else
		labelText = fill(PTT().at, { m = math.floor(g.at / 60 + 0.5) })
	end
	local lab = text(face, labelText, TY.small, { name = "TimeLabel", position = UDim2.fromOffset(lx, 1), sizeU = UDim2.new(1, -lx, 0, 21) })
	local function dim(o: GuiObject)
		if o:IsA("ImageLabel") then
			o.ImageTransparency = 0.5
		else
			o.BackgroundTransparency = 0.5
		end
	end
	local icon
	if claimed then
		icon = Kit.Icon(face, "done", { name = "Icon", size = PT.ICON, position = UDim2.new(0.5, -PT.ICON / 2, 0, 22) })
	else
		icon = Kit.Icon(face, giftIcon(g), { name = "Icon", size = PT.ICON, position = UDim2.new(0.5, -PT.ICON / 2, 0, 22) })
		if locked then
			dim(icon)
		end
		if g.kind == "both" then
			-- the big gift's boost (+2x Cash): a small badge-sized icon on the gift's top corner, so the amount line stays one line
			local bi = Kit.Icon(face, "cash2x", { name = "BoostIcon", size = 24, position = UDim2.new(0.5, 14, 0, 16) })
			bi.ZIndex = 7
			if locked then
				dim(bi)
			end
		end
		if locked then
			local lk = Kit.Icon(face, "locked", { name = "Locked", size = PT.SMALL_ICON, position = UDim2.new(0.5, -PT.ICON / 2 - 6, 0, 22 + PT.ICON - PT.SMALL_ICON + 2) })
			lk.ZIndex = 7
		end
	end
	icon.ZIndex = 6
	local amt
	if claimed then
		local tag = stampTag(face, PTT().claimed)
		tag.AnchorPoint = Vector2.new(0.5, 1)
		tag.Position = UDim2.new(0.5, 0, 1, -4)
		tag.ZIndex = 8
	else
		local well = Kit.Well(face, { name = "AmountWell", bare = true, size = UDim2.new(1, -6, 0, 22), position = UDim2.new(0, 3, 1, -26) })
		well.ZIndex = 5
		amt = bareText(well, giftAmount(g, PT.TILE_W), TY.small, { name = "Amount", sizeU = UDim2.new(1, 0, 1, 0) })
	end
	b.onActivated(function()
		ptPressed(g.index)
	end)
	return { tile = face, icon = icon, button = b, root = b.root, gift = g, index = g.index, label = lab, amount = amt }
end

-- the PLAYTIME tab's content: the top line, the progress track, the 2 x 4 grid. Returns its height and the lowest-numbered ready tile's face
-- (the gamepad's first stop on this tab).
local function buildPlaytime(content, W: number, v, tabs)
	local pt = { tiles = {}, nextIdx = v.next }
	refs.pt = pt
	local left, right = topLine(v)
	local lm, rm = Kit.measure(left, TY.small, 600), Kit.measure(right, TY.small, 600)
	local lw, rw = math.ceil(lm.X) + 16, math.ceil(rm.X) + 16
	local lh = math.max(PT.LINE_H, math.ceil(lm.Y) + 2)
	-- on one line when both fit the body; else the right text drops to a second line (a long one at the 640 x 300 text floor)
	local stacked = lw + rw + 8 > W
	local lineBlock = if stacked then lh * 2 else lh
	local leftLab = bareText(content, left, TY.small, { name = "Played", align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(2, 0), sizeU = UDim2.fromOffset(lw, lh) })
	local rightLab
	if stacked then
		rightLab = bareText(content, right, TY.small, { name = "NextGift", align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(2, lh), sizeU = UDim2.new(1, -4, 0, lh) })
	else
		rightLab = bareText(content, right, TY.small, { name = "NextGift", align = Enum.TextXAlignment.Right, position = UDim2.fromOffset(lw + 8, 0), sizeU = UDim2.new(1, -(lw + 10), 0, lh) })
	end
	pt.leftLab, pt.rightLab = leftLab, rightLab
	-- the progress track: the daily strip's look (done part plate blue, the rest pip empty), filled to played / an hour
	local trackY = lineBlock + 4
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.BackgroundColor3 = C.pipEmpty
	track.BorderSizePixel = 0
	track.Size = UDim2.fromOffset(W, PT.TRACK_H)
	track.Position = UDim2.fromOffset(0, trackY)
	track.Parent = content
	local trackDone = Instance.new("Frame")
	trackDone.Name = "TrackDone"
	trackDone.BackgroundColor3 = C.plateBlue
	trackDone.BorderSizePixel = 0
	trackDone.Size = UDim2.fromOffset(math.floor(W * math.clamp(v.played / PT.SECONDS_PER_BAR, 0, 1)), PT.TRACK_H)
	trackDone.Parent = track
	pt.trackDone = trackDone
	-- the grid
	local n = #v.gifts
	local cols = PT.COLS
	local gx0 = math.floor((W - (cols * PT.TILE_W + (cols - 1) * PT.GAP)) / 2)
	local y0 = trackY + PT.TRACK_H + 6
	local rowStep = PT.RAISE + PT.TILE_H + U.lipPx + PT.ROW_GAP
	local firstReady = nil
	for i, g in ipairs(v.gifts) do
		local c, r = (i - 1) % cols, math.floor((i - 1) / cols)
		local info = giftTile(content, g, gx0 + c * (PT.TILE_W + PT.GAP), y0 + r * rowStep, v.next == i)
		pt.tiles[i] = info
		if g.state == "ready" and not firstReady then
			firstReady = info
		end
		if v.next == i then
			pt.nextLabel = info.label
		end
	end
	-- only the lowest-numbered ready tile hops (priority 80, the daily's numbers); the other ready ones stand still
	if firstReady then
		Kit.attention(firstReady.root, 80, { mode = "hop", px = L.HOP_PX, t = L.HOP_T, period = L.HOP_PERIOD })
		pt.hopping = firstReady.root
	end
	-- the gamepad: the tab bar is the first row (D-pad left / right between DAILY and PLAYTIME), down enters the grid, the grid is 2 x 4 with
	-- no wrap (a missing link is a stop); up from the top row returns to the PLAYTIME tab; B closes (Hud.padBack)
	for i, info in ipairs(pt.tiles) do
		local f = info.tile
		local c, r = (i - 1) % cols, math.floor((i - 1) / cols)
		f.NextSelectionLeft = if c > 0 then pt.tiles[i - 1].tile else nil
		f.NextSelectionRight = if c < cols - 1 and pt.tiles[i + 1] then pt.tiles[i + 1].tile else nil
		f.NextSelectionUp = if r > 0 then pt.tiles[i - cols].tile else (tabs and tabs.buttons.playtime.face or nil)
		f.NextSelectionDown = if pt.tiles[i + cols] then pt.tiles[i + cols].tile else nil
	end
	if tabs and pt.tiles[1] then
		tabs.buttons.playtime.face.NextSelectionDown = pt.tiles[1].tile
		tabs.buttons.daily.face.NextSelectionDown = pt.tiles[1].tile
	end
	-- the live part: the texts, the track and the next tile's countdown tick once a second from the State (no rebuild, so a claim moment is
	-- never disturbed); a rebuild bumps S.clock and ends this loop
	local mine = S.clock
	local function live()
		local v2 = Playtime.view()
		if not v2.enabled then
			return
		end
		local l, rr = topLine(v2)
		leftLab.Text, rightLab.Text = l, rr
		trackDone.Size = UDim2.fromOffset(math.floor(W * math.clamp(v2.played / PT.SECONDS_PER_BAR, 0, 1)), PT.TRACK_H)
		if pt.nextLabel and pt.nextLabel.Parent and v2.next == pt.nextIdx and v2.gifts[v2.next] then
			pt.nextLabel.Text = Playtime.fmt.countdown(v2.gifts[v2.next].remaining)
		end
	end
	pt.live = live
	task.spawn(function()
		while S.clock == mine and content.Parent do
			task.wait(PT.TICK_S)
			if S.clock ~= mine or not content.Parent then
				break
			end
			Playtime.poll()
			live()
		end
	end)
	local rows = math.ceil(n / cols)
	return y0 + rows * rowStep, firstReady and firstReady.tile or nil
end

-- a small red "!" on a tab (the HUD badge's red): the tab has something to claim
local function tabBadge(btn)
	local FB = Config.UiFun.BADGE
	local b = Kit.Badge(btn.root, { name = "TabBadge", text = N.ui.alerts.badge, px = FB.PX, textSize = FB.TEXT, position = UDim2.new(1, -4, 0, -8), anchor = Vector2.new(1, 0) })
	b.ZIndex = 8
	for _, d in ipairs(b:GetDescendants()) do
		if d:IsA("GuiObject") then
			d.ZIndex = 9
		end
	end
	b.Rotation = FB.APPEAR_DEG
	return b
end

local function dailyHasClaim(): boolean
	local d = dailyView()
	local st = S.state or {}
	return d.claimable or (st.group ~= nil and st.group.claimable == true) or (st.invite ~= nil and st.invite.claimable == true)
end

-- M7 HUD: the hours list's module (lazy: a missing module or the flag off is no tab)
local function eventChip()
	local ok, EC = pcall(function()
		return require(script.Parent.EventChip)
	end)
	return if ok and type(EC) == "table" and type(EC.buildRows) == "function" then EC else nil
end

local function eventsOn(): boolean
	return Config.Features.client("CALENDAR") and eventChip() ~= nil
end

-- the screen: with the feature off (or no State) exactly the daily screen; on, a tab bar over the daily or the playtime content
local function build(body, m)
	S.clock += 1
	refs = { claimTapped = refs.claimTapped, ptTapped = refs.ptTapped }
	local W = L.WIDTH - 2 * U.panelPad
	-- the gift on the header's corner, the title moved clear of it
	local ci = Kit.cornerIcon(m.panel, "rewards", { size = 72, position = UDim2.fromOffset(-22, -26), deg = -8, zindex = 6 })
	if m.title then
		m.title.Position = UDim2.fromOffset(58, 0)
	end
	refs.cornerIcon = ci
	local ptOn = Playtime.enabled()
	local evOn = eventsOn()
	if not ptOn and not evOn then
		return buildDaily(body, m, W)
	end
	if S.tab == "playtime" and not ptOn then
		S.tab = "daily"
	elseif S.tab == "events" and not evOn then
		S.tab = "daily"
	end
	local v = if ptOn then Playtime.view() else nil
	local t = PTT()
	local tabList = { { key = "daily", text = t.tabDaily } }
	if ptOn then
		table.insert(tabList, { key = "playtime", text = t.tabPlaytime })
	end
	if evOn then
		table.insert(tabList, { key = "events", text = N.ui.calendar.tabEvents })
	end
	local tabs = Kit.TabBar(body, { name = "Tabs", tabs = tabList, selected = S.tab })
	refs.tabs = tabs
	-- the gamepad: D-pad left / right walks the tabs in order
	for i, tb in ipairs(tabList) do
		local face = tabs.buttons[tb.key].face
		face.NextSelectionLeft = if tabList[i - 1] then tabs.buttons[tabList[i - 1].key].face else nil
		face.NextSelectionRight = if tabList[i + 1] then tabs.buttons[tabList[i + 1].key].face else nil
	end
	tabs.onSelect(function(k: string)
		if k ~= S.tab then
			S.tab = k
			if k == "playtime" then
				Playtime.request()
			end
			Rewards.refresh()
		end
	end)
	-- the stopwatch on the PLAYTIME tab, beside its word
	if ptOn then
		local pb = tabs.buttons.playtime
		local tabW = (W - U.gap * (#tabList - 1)) / #tabList
		local textW = Kit.measure(t.tabPlaytime, TY.name, 400).X
		pb.label.Position = UDim2.fromOffset(PT.TAB_ICON / 2 + 2, 0)
		local tix = math.max(6, tabW / 2 + PT.TAB_ICON / 2 + 2 - textW / 2 - PT.TAB_ICON - 4)
		local ticon = Kit.Icon(pb.face, "timer", { name = "TabIcon", size = PT.TAB_ICON, position = UDim2.fromOffset(tix, (U.tabH - PT.TAB_ICON) / 2) })
		ticon.ZIndex = 6
	end
	if dailyHasClaim() then
		tabBadge(tabs.buttons.daily)
	end
	if ptOn and v.claimable > 0 then
		tabBadge(tabs.buttons.playtime)
	end
	local EC = eventChip()
	if evOn and S.tab ~= "events" and EC and EC.unseen() then
		tabBadge(tabs.buttons.events)
	end
	local top = U.tabH + U.lipPx + U.gap
	local content = Instance.new("Frame")
	content.Name = if S.tab == "playtime" then "PlaytimeContent" elseif S.tab == "events" then "EventsContent" else "DailyContent"
	content.BackgroundTransparency = 1
	content.Position = UDim2.fromOffset(0, top)
	content.Size = UDim2.new(1, 0, 0, 10)
	content.Parent = body
	local h, focus
	if S.tab == "playtime" then
		h, focus = buildPlaytime(content, W, v, tabs)
	elseif S.tab == "events" then
		h = EC.buildRows(content, m) -- the hours list (Ui/EventChip), in the player's local time
		EC.markSeen()
		local mine = S.clock
		local sig = EC.rowsSignature(EC.rows())
		task.spawn(function() -- a row goes NOW / drops out as the clock moves: rebuild only when the words change
			while S.clock == mine and content.Parent do
				task.wait(1)
				if S.clock ~= mine or not content.Parent then
					break
				end
				local now = EC.rowsSignature(EC.rows())
				if now ~= sig then
					sig = now
					Rewards.refresh()
					break
				end
			end
		end)
	else
		h = buildDaily(content, m, W)
		local cb = refs.claim
		if cb then
			for _, tb in ipairs(tabList) do
				tabs.buttons[tb.key].face.NextSelectionDown = cb.face
			end
		end
	end
	content.Size = UDim2.new(1, 0, 0, h)
	return top + h, focus
end

function Rewards.refresh(force: boolean?)
	if not modal or not modal.isOpen() then
		return
	end
	if S.anim and not force then
		S.dirty = true
		return
	end
	modal.refresh()
end

function Rewards.open()
	if not modal then
		modal = Hud.modal("Rewards", { title = T().title, width = L.WIDTH })
	end
	-- M6 UI-1: HFB_Day7Show (display only; read once, cleared). 'card' forces the special's card; 'claim' also plays its reveal.
	local force = TestHooks.get("Day7Show")
	S.day7Force = nil
	if force == "card" or force == "claim" then
		S.day7Force = force
		workspace:SetAttribute(TestHooks.PREFIX .. "Day7Show", nil)
	end
	fire("Rewards", "Quote", {}) -- ask for a fresh quote (rate 2 a second)
	S.pendingDaily = false
	-- PTR-3: which tab opens: the chip's tap says PLAYTIME; else DAILY when today's daily is claimable, else PLAYTIME when a gift is ready,
	-- else the tab used last in this session. Feature off: the daily screen as it was.
	if Playtime.enabled() then
		if Playtime.wantTab == "playtime" then
			S.tab = "playtime"
		else
			local pv = Playtime.view()
			if dailyView().claimable then
				S.tab = "daily"
			elseif pv.claimable > 0 then
				S.tab = "playtime"
			end
		end
		Playtime.request() -- a fresh State (rate 2 a second on the server)
	else
		S.tab = "daily"
	end
	if S.tab == "events" then
		S.tab = "daily" -- the list is entered by a tap, never reopened by itself
	end
	Playtime.wantTab = nil
	modal.open(build)
	if S.day7Force == "claim" then
		task.delay(0.4, function()
			local col, word = Kit.rarityStyle(Ids.SPECIAL, 4)
			Kit.celebrate({ ribbon = key("newBoss", "claimed"), title = N.creatures[Ids.SPECIAL] or "", portrait = portraitFor(Ids.SPECIAL), fill = col, big = word, bigColor = col, reveal = true, hold = 2.6, burst = { colors = { col, C.white } } })
		end)
	end
	-- the client's own read of the group (display only; the server asks IsInGroupAsync at the claim and nowhere else)
	if S.member == nil then
		task.spawn(function()
			local ok, r = pcall(function()
				return svc().isMember()
			end)
			S.member = ok and r == true
			Rewards.refresh()
		end)
	end
	if S.inviteCan == nil then
		task.spawn(function()
			local ok, r = pcall(function()
				return svc().canInvite()
			end)
			if ok then
				S.inviteCan = r
				if r == false then
					S.inviteMsg = T().inviteUnavailable
				end
				Rewards.refresh()
			end
		end)
	end
end

function Rewards.close()
	if modal then
		modal.close()
	end
end

function Rewards.isOpen(): boolean
	return modal ~= nil and modal.isOpen()
end

-- ---------------------------------------------------------------- what the server sends

function Rewards.onQuote(q)
	if typeof(q) ~= "table" or type(q.cards) ~= "table" then
		return
	end
	S.quote = q
	Rewards.refresh()
end

function Rewards.onState(s)
	if typeof(s) ~= "table" then
		return
	end
	-- M5 G2 (R10): a section of the wrong type is dropped (the server always sends tables)
	for _, k in ipairs({ "daily", "group", "invite" }) do
		if s[k] ~= nil and typeof(s[k]) ~= "table" then
			s[k] = nil
		end
	end
	S.state = s
	if s.group and s.group.rewarded then
		S.groupPhase, S.groupMsg = nil, nil
	end
	Rewards.refresh()
	-- once a UTC day the screen opens by itself, when nothing else is in the way (the server already checked the fight / carry / prompt guard)
	if s.autoOpen == true and not Rewards.isOpen() and not Hud.fightShowing() and not Kit.celebrateActive() then
		if Hud.tutorialHolds() then
			-- TUT-FIX-2: never over the tutorial (the server holds the daily pop-up too); opens once it is done, if still closed
			Hud.afterTutorial("rewards", function()
				if not Rewards.isOpen() then
					Rewards.open()
				end
			end)
		else
			Rewards.open()
		end
	end
end

-- Rewards.Result: the claim answered. ok = the moment; not ok = a short line and the screen as it is.
function Rewards.onResult(r)
	if typeof(r) ~= "table" or type(r.action) ~= "string" then
		return
	end
	local t = T()
	if r.action == "daily" then
		S.pendingDaily = false
		if r.ok then
			local d = dailyView()
			local idx = d.index
			local info = refs.tiles and refs.tiles[idx]
			local card = d.cards[idx]
			local from = nil
			if info and info.tile and info.tile.Parent and Rewards.isOpen() then
				-- the server's quote is spent: mark the tile claimed through the moment, then the next State redraws the strip
				claimMoment(r, info, card, from)
			else
				Rewards.refresh(true)
			end
		else
			local reasons = { claimed = t.reasonClaimed, state = t.reasonState, stale = t.reasonStale, save = t.reasonSave, wait = t.reasonWait, bad = t.reasonError, error = t.reasonError }
			Toasts.show(reasons[r.reason or ""] or t.reasonError, "warn")
			if r.reason == "stale" then
				fire("Rewards", "Quote", {})
			end
			Rewards.refresh()
		end
	elseif r.action == "group" then
		if r.ok then
			S.groupPhase, S.groupMsg = nil, nil
			local g = (S.state and S.state.group) or {}
			if S.state then
				S.state.group = { rewarded = true, cash = r.cash or g.cash or 0, seconds = r.seconds or g.seconds or 0 }
			end
			Kit.celebrate({
				ribbon = key("thanks", "claimed"),
				icon = "group",
				fill = C.white,
				big = cashText(r.cash or g.cash or 0),
				bigColor = C.cashGreen,
				sub = fill(t.boostPower, { n = minutes(r.seconds or g.seconds) }),
				burst = { colors = { C.cashGreen, C.white } },
			})
			local parts = Counters.parts()
			local layer = Hud.layer()
			if parts and parts.cashPlate and layer then
				Kit.fly(layer, { icon = "cash", from = Vector2.new(layer.AbsoluteSize.X / Kit.scale() / 2, layer.AbsoluteSize.Y / Kit.scale() / 2), to = parts.cashPlate, count = 6 })
			end
		else
			local reason = r.reason
			if reason == "once" then
				S.groupPhase, S.groupMsg = nil, t.reasonOnce
				if S.state then
					S.state.group = S.state.group or {}
					S.state.group.rewarded = true
				end
			elseif reason == "notMember" or reason == "error" or reason == "wait" then
				S.groupPhase, S.groupMsg = "updating", t.groupUpdating -- never a grant: TRY AGAIN
			else
				S.groupPhase, S.groupMsg = "failed", t.reasonError
			end
		end
		Rewards.refresh()
	elseif r.action == "inviteCredit" then
		local name = ""
		if type(r.friendUserId) == "number" then
			local ok, n = pcall(function()
				return Players:GetNameFromUserIdAsync(r.friendUserId)
			end)
			name = ok and n or ""
		end
		Toasts.show(fill(t.friendJoined, { name = name, cash = cashText(r.cash or 0) }), "good")
	elseif r.action == "inviteWelcome" then
		Toasts.show(fill(t.welcome, { cash = cashText(r.cash or 0) }), "good")
	end
end

-- PTR-3: the big gift's card after its stamp (the rarity reveal's celebrate, the group claim's wording): the cash it paid and its boost
local function bigGiftCard(res, card)
	Kit.celebrate({
		ribbon = PTT().bigGift,
		icon = "rewards",
		fill = C.white,
		big = cashText(res.cash or card.cash or 0),
		bigColor = C.cashGreen,
		sub = boostLine(card.boost, res.seconds or card.seconds),
		burst = { colors = { C.cashGreen, C.white } },
	})
end

-- PlaytimeRewards.Result: the claim answered (the claim moment's only source) or a day-change carry-over (a plain good toast)
function Rewards.onPlaytimeResult(r)
	if typeof(r) ~= "table" or type(r.action) ~= "string" then
		return
	end
	local t = PTT()
	if not t then
		return
	end
	if r.action == "claim" then
		local was = S.pendingPT
		S.pendingPT = false
		if r.ok then
			S.retriedPT = nil
			local idx = if type(r.index) == "number" then r.index else was
			local info = refs.pt and idx and refs.pt.tiles[idx]
			if info and info.tile.Parent and Rewards.isOpen() and S.tab == "playtime" then
				local g = info.gift
				local card = { kind = g.kind, boost = r.boost or g.boost, cash = r.cash or g.cash, seconds = r.seconds or g.seconds }
				info.flyBoost = true
				if g.big then
					info.afterStamp = bigGiftCard
				end
				claimMoment(r, info, card)
			else
				Rewards.refresh(true)
			end
		else
			local reasons = { notYet = t.reasonNotYet, claimed = t.reasonClaimed, state = t.reasonState, save = t.reasonSave }
			local idx = if type(r.index) == "number" then r.index else was
			if r.reason == "stale" and idx and S.retriedPT ~= idx then
				-- the quote ran out or the day turned: ask for a fresh State and claim once more with its key (once)
				S.retryPT = idx
				Playtime.request()
			else
				S.retriedPT = nil
				Toasts.show(reasons[r.reason or ""] or t.reasonError, "warn")
			end
			S.dirty = false
			Rewards.refresh()
		end
	elseif r.action == "carryOver" and r.ok then
		local text
		-- every boost kind granted (`boosts`, seconds per kind), else the one in `boost` / `seconds`
		local lines = {}
		if typeof(r.boosts) == "table" then
			for _, k in ipairs({ "power2x", "income2x" }) do
				if type(r.boosts[k]) == "number" then
					table.insert(lines, boostLine(k, r.boosts[k]))
				end
			end
		elseif r.boost then
			table.insert(lines, boostLine(r.boost, r.seconds))
		end
		if (r.cash or 0) > 0 then
			text = fill(t.carryOver, { cash = cashText(r.cash) })
			if #lines > 0 then
				text ..= ", " .. table.concat(lines, ", ")
			end
		elseif #lines > 0 then
			text = fill(t.carryOverBoost, { boost = table.concat(lines, ", ") })
		end
		if text then
			Toasts.show(text, "good")
		end
	end
end

-- the model changed (a State arrived): redraw the open screen. While a claim is out the redraw waits for its Result, so the claimed tile is
-- still there for the moment (the Result handler, or the 6 s safety, redraws); a stale claim is tried once more with the new key.
local function ptChanged()
	if S.retryPT then
		local i = S.retryPT
		S.retryPT = nil
		S.retriedPT = i
		local v = Playtime.view()
		local g = v.enabled and v.gifts[i] or nil
		if g and g.state == "ready" then
			claimGift(i)
		end
	end
	if S.pendingPT then
		S.dirty = true
		return
	end
	Rewards.refresh()
end

function Rewards.snapshot()
	return { quote = S.quote, state = S.state, member = S.member, groupPhase = S.groupPhase, pendingDaily = S.pendingDaily, anim = S.anim ~= nil, refs = refs, claimTapped = refs.claimTapped or 0, tab = S.tab, pendingPT = S.pendingPT, ptTapped = refs.ptTapped or 0 }
end

-- test seam: clear what the screen has seen
function Rewards.reset()
	S.quote, S.state, S.member, S.groupPhase, S.groupMsg, S.inviteCan, S.inviteMsg = nil, nil, nil, nil, nil, nil, nil
	S.pendingDaily, S.anim, S.dirty, S.reported = false, nil, false, {}
	S.tab, S.pendingPT, S.retryPT, S.retriedPT = "daily", false, nil, nil -- PTR-3
	Playtime.reset()
	refs = {}
	if modal and modal.isOpen() then
		modal.close()
	end
end

local started = false
function Rewards.start(ctx: any)
	local HudRef = (ctx and ctx.Hud) or Hud
	if type(rawget(HudRef, "onOpen")) == "function" then
		HudRef.onOpen("rewards", Rewards.open)
	end
	if started then
		return
	end
	started = true
	for _, e in ipairs({ { "Rewards", "Quote", Rewards.onQuote }, { "Rewards", "State", Rewards.onState }, { "Rewards", "Result", Rewards.onResult }, { "PlaytimeRewards", "Result", Rewards.onPlaytimeResult } }) do
		task.spawn(function()
			local ok, remote = pcall(Net.get, e[1], e[2])
			if ok and remote then
				remote.OnClientEvent:Connect(e[3])
			end
		end)
	end
	Playtime.onChange(ptChanged) -- PTR-3: PlaytimeRewards.State itself is connected by Ui/Playtime
	pcall(function()
		local Ev = Players.LocalPlayer and game:GetService("SocialService")
		if Ev then
			Ev.GameInvitePromptClosed:Connect(function()
				if S.inviteMsg == nil then
					S.inviteMsg = T().inviteSent
					Rewards.refresh()
				end
			end)
		end
	end)
end

return Rewards
