--!nonstrict
-- Ui/EventBanner: the server-wide event announcements (F10; M4-F10-2, gui-designer). Contract: team/requirements/m3-feedback-contract.md sections 1, 5, 6.
-- Lives in Hud.eventSlot() (top centre, 340 x 40 design px). The slot shows ONE thing at a time:
--   1. BRIEF arrival (titanHere, rushStart; EVT-UI-1): a compact stud plate (one headline line + one short line, 300 x 50 design px, was 400 x 92)
--      drops in (0.15 s, one 4 px shake), holds Config.Events.NOTIFY_S (3 s), then shrinks and flies into the chip. Icon (Icons.titan / rareRush /
--      event; id 0 = no icon), headline from Names.events[key], the creature name (Titan) or the rush line. A tap on the plate opens the card.
--   2. NOTICE (every other key: titanSoon, titanBeaten, titanMore, titanLeaving, titanGone, rushEnd, titanBeatenGlobal, giantSoon/Leaving/Gone,
--      titanHourStart, rushWeekendStart, underdog, meterFull): a stud plate (M75-NOTICE-STUDS; it was a flat white well) with the text, the same 4 s. The end of an event (titanGone, rushEnd) is such a notice.
--   3. the timer CHIP (while Events.State says an event runs; EVT-UI-1): a small stud button, the event's icon and a live M:SS, right of centre
--      (CHIP_BIAS), clear of the counters, the slot stacks and the Huss button. The last Config.Events.CHIP_WARN_S seconds it turns to the warning
--      colour and pops each second. Tap (or the gamepad button) shows the brief plate again for NOTIFY_S (Controllers/EventGuide still aims
--      the arrow on that tap). Hidden while the tutorial holds the top slot, under the fight plate in a fight (as before). With both a Titan and
--      a Rush up, the chip alternates every BANNER_S.
-- Announcements queue (Config.Events.BANNER_QUEUE_MAX), one at a time. While a fight shows (Hud.fightShowing) nothing big is shown: the small
-- banner moves under the fight plate, big arrivals are skipped (the state already carries the banner), notices wait up to NOTICE_WAIT_S.
-- Reduced motion (Controllers/Feel options): no drop, no shake, no shrink; the plate only fades. The banner never moves the Huss button, the hold bar
-- or the fight overlay: it sits top centre, and its width follows the free space between the left stack and the screen edge.
-- All text is the skin's (Names.events, Names.ui.events); numbers come from Events.State and Config.Events. Display only: no authority, nothing is sent.
-- API for checks: build(opts), destroy(), show(key, args), onState(p), onAnnounce(p), tick(dt), snapshot(), openCard(kind?), closeCard(),
--   _now (override the clock), _reduced (override reduced motion), EventBanner.NOTICE_WAIT_S.
-- Started once by Main.client (start(ctx)).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared:WaitForChild("Skin"))
local Net = require(Shared:WaitForChild("Net"))
local Ids = require(Shared:WaitForChild("Ids"))
local Config = require(Shared:WaitForChild("Config"))
local TestHooks = require(Shared:WaitForChild("TestHooks"))
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names

local EventBanner = { AUTO_START = false }
EventBanner.NOTICE_WAIT_S = 15 -- a notice that waited this long behind a fight is dropped
EventBanner._now = nil -- check seam: function() -> server time
EventBanner._reduced = nil -- check seam: boolean overrides the Feel option

local BIG_KEYS = { titanHere = "titan", rushStart = "rush", giantHere = "giant" } -- announcement key -> event kind (M7 W1: the Boss Hour start callout)
local KIND_OF_KEY = { titanSoon = "titan", titanHere = "titan", titanBeaten = "titan", titanMore = "titan", titanLeaving = "titan", titanGone = "titan", titanBeatenGlobal = "titan", rushStart = "rush", rushEnd = "rush",
	giantSoon = "giant", giantHere = "giant", giantLeaving = "giant", giantGone = "giant", titanHourStart = "titanHour", rushWeekendStart = "rushWeekend" }
local ORDER = { "giant", "titan", "rush" } -- M7 W1: the giant first (spec 4.2 priority); its state exists only while BOSS_HOURS is on
local ICON_KEY = { titan = "titan", rush = "rareRush", giant = "titan" } -- Skin.Icons keys; the giant borrows the Titan's until its own icon is uploaded
local BIG_MAX_W, BIG_H, BIG_MIN_W = 300, 50, 280 -- EVT-UI-1: the brief plate (was 400 x 92)
local CHIP_W, CHIP_H, CHIP_BIAS, CHIP_ICON = 84, 32, 96, 22 -- the timer chip, design px; CHIP_BIAS = how far right of centre it prefers
local NOTICE_MAX_W = 340
local IN_S, OUT_S, DROP_PX, SHAKE_PX = 0.15, 0.2, 24, 4
local OVERDUE_S = 3 -- a state whose end passed this long ago is hidden even if the server has not cleared it

-- ---------------------------------------------------------------- state

local built = false
local manual = false
local slot = nil
local hbConn, scaleSub, fightConn = nil, nil, nil
local state = { giant = nil, titan = nil, rush = nil }
local queue = {}
local stage = nil -- { kind = "big" | "notice", key, ev, group, plate, t, phase, countdown, text }
local banner = nil -- { root, button, timer, shown, text }
local rot, rotT = 1, 0
local card = nil -- { modal, kind, label }
local names = {} -- userId -> display name
local clock = nil
local acc = 0
local stats = { shown = 0, bigs = 0, notices = 0, dropped = 0, skippedInFight = 0 }

local function now(): number
	if EventBanner._now then
		return EventBanner._now()
	end
	if clock and type(clock.now) == "function" then
		local ok, v = pcall(clock.now)
		if ok and type(v) == "number" then
			return v
		end
	end
	return workspace:GetServerTimeNow()
end

local function words()
	return N.ui.events
end

local function fill(text: string, vals): string
	local out = string.gsub(text, "{(%w+)}", function(k)
		local v = vals and vals[k]
		if v == nil then
			return ""
		end
		return tostring(v)
	end)
	out = string.gsub(out, "%s%s+", " ")
	out = string.gsub(out, "^%s+", "")
	out = string.gsub(out, "%s+$", "")
	return out
end

-- "M:SS" from seconds (ceil, so the last second shows 0:01 and not 0:00 early)
local function fmtTime(sec: number): string
	local s = math.max(0, math.ceil(sec - 1e-6))
	return ("%d:%02d"):format(s // 60, s % 60)
end

local function reduced(): boolean
	if EventBanner._reduced ~= nil then
		return EventBanner._reduced == true
	end
	local ok, r = pcall(function()
		local Feel = require(script.Parent.Parent.Controllers.Feel)
		return Feel.options().reducedMotion
	end)
	return ok and r == true
end

local function iconFor(kind: string): string?
	for _, k in ipairs({ ICON_KEY[kind], "event" }) do
		local id = k and Skin.Icons[k]
		if id and id ~= 0 then
			return k
		end
	end
	return nil
end

local function eventColour(kind: string): Color3
	if kind == "giant" then
		return C.hussRed
	end
	return if kind == "titan" then C.alarmOrange else C.plateBlue
end

local function clampState(p, kind: string)
	if typeof(p) ~= "table" then
		return nil
	end
	local zone = if typeof(p.zone) == "number" then p.zone else nil
	local endsAt = if typeof(p.endsAt) == "number" then p.endsAt else nil
	if kind == "giant" then
		-- M7 W1: Events.State.giant = { hour, endsAt, roamerId }; drawn only while the server's BOSS_HOURS flag copy is on (drawing only, the server decides)
		if not Config.Features.client("BOSS_HOURS") then
			return nil
		end
		return { zone = Config.Giant.ZONE, endsAt = endsAt, hour = if typeof(p.hour) == "number" then p.hour else nil }
	end
	if kind == "titan" then
		return { zone = zone, creatureId = if typeof(p.creatureId) == "string" then p.creatureId else nil, roamerId = p.roamerId, endsAt = endsAt }
	end
	return { zone = zone, endsAt = endsAt }
end

local function remaining(kind: string): number?
	local s = state[kind]
	if not s or s.endsAt == nil then
		return nil
	end
	return s.endsAt - now()
end

local function activeKinds()
	local out = {}
	for _, k in ipairs(ORDER) do
		local s = state[k]
		if s and k ~= "giant" then -- M7 HUD: the Boss Hour has its start callout and no timer chip
			local r = remaining(k)
			if r == nil or r > -OVERDUE_S then
				table.insert(out, k)
			end
		end
	end
	return out
end

-- ---------------------------------------------------------------- layout

local function rootInfo()
	local root = Hud.root()
	if not root or root.AbsoluteSize.X <= 0 then
		return nil
	end
	return root, Kit.scale()
end

-- Where a plate of up to maxW design px goes at the top centre: centred when it fits between the counters (and, for something tall, the slot
-- stack) on the left and the screen edge (or `hi`, a limit from a button on the right), else slid right (or left) to clear them, else narrower.
-- Returns width, dx (design px from the centre).
local function fit(maxW: number, tall: boolean, hiLimit: number?, bias: number?): (number, number)
	local root, s = rootInfo()
	if not root then
		return maxW, 0
	end
	local rootW = root.AbsoluteSize.X / s
	local left = 0
	local function reach(inst: Instance?)
		if inst and inst:IsA("GuiObject") and inst.Visible and inst.AbsoluteSize.X > 0 then
			left = math.max(left, (inst.AbsolutePosition.X - root.AbsolutePosition.X + inst.AbsoluteSize.X) / s)
		end
	end
	local ok, counters = pcall(function()
		return require(script.Parent.Counters).instance()
	end)
	if ok then
		reach(counters)
	end
	if tall and not Hud.fightShowing() then
		reach(root:FindFirstChild("Tiles"))
	end
	local lo = left + 8
	local hi = math.min(rootW - 8, hiLimit or math.huge)
	if tall and not Hud.fightShowing() then
		-- M6 UI-1: the right column of slots (TilesR) and the Sell slot beside it (TilesS) are a keep-out on the right as well
		for _, nm in ipairs({ "TilesR", "TilesS" }) do
			local r = root:FindFirstChild(nm)
			if r and r:IsA("GuiObject") and r.Visible and r.AbsoluteSize.X > 0 then
				hi = math.min(hi, (r.AbsolutePosition.X - root.AbsolutePosition.X) / s - 8)
			end
		end
	end
	local w = math.clamp(math.min(maxW, hi - lo), math.min(BIG_MIN_W, maxW), maxW)
	local mid = rootW / 2
	local c = mid + (bias or 0) -- EVT-UI-1: the chip prefers a spot right of centre; the limits above still win
	local x0 = c - w / 2
	if x0 < lo then
		x0 = lo
	end
	if x0 + w > hi then
		x0 = hi - w
	end
	return w, x0 + w / 2 - mid, hi - lo -- M7 W1: the third value is the room between the left and right keep-outs (design px)
end

-- design-px left edge of the Huss button and the hold bar (the banner stays left of them where they share its rows)
local function rightLimit(top: number, bottom: number): number?
	local root, s = rootInfo()
	if not root then
		return nil
	end
	local lim = nil
	local function look(inst: Instance?)
		if inst and inst:IsA("GuiObject") and inst.AbsoluteSize.X > 0 then
			local y0 = (inst.AbsolutePosition.Y - root.AbsolutePosition.Y) / s
			local y1 = y0 + inst.AbsoluteSize.Y / s
			if y0 < bottom and y1 > top then
				local x0 = (inst.AbsolutePosition.X - root.AbsolutePosition.X) / s - 8
				lim = math.min(lim or math.huge, x0)
			end
		end
	end
	look(require(script.Parent.HussButton).instance())
	local bar = require(script.Parent.HussBar).parts()
	look(bar and bar.root)
	return lim
end

-- Where the slot's content starts: 0, or under the fight plate while a fight shows (the banner never covers it).
local function yOffset(): number
	if not Hud.fightShowing() then
		return 0
	end
	local root, s = rootInfo()
	local parts = Hud.fight.parts()
	local plate = parts and parts.plate
	if root and plate and slot and plate.AbsoluteSize.Y > 0 then
		local plateBottom = (plate.AbsolutePosition.Y + plate.AbsoluteSize.Y - root.AbsolutePosition.Y) / s
		local slotTop = (slot.AbsolutePosition.Y - root.AbsolutePosition.Y) / s
		return math.max(0, math.ceil(plateBottom + 6 - slotTop))
	end
	return 90
end


-- Rush chip fix (gui-rushchip, 2026-12-02): in a fight the chip used to sit under the fight plate (plateBottom + 6) but the fight CLOCK plate hangs
-- there (plateBottom + 4, 32 px) and the chip covered its number. Now it sits on the clock's row, to the right of the clock (and of the TIME! stamp
-- while it shows), 8 px clear. No room to the right (the Huss button / hold bar, a narrow phone): it drops to the row under the clock, still
-- clear of both. Returns width, dx (from the slot's centre), y (design px), room. Out of a fight: unchanged (yOffset, fit).
local function fightSpot(w: number, h: number, bias: number?): (number, number, number, number?)
	local y = yOffset()
	local hroot = Hud.root()
	local slotTop = hroot and slot and (slot.AbsolutePosition.Y - hroot.AbsolutePosition.Y) / Kit.scale() or 0
	local root, s = rootInfo()
	local parts = Hud.fightShowing() and Hud.fight.parts() or nil
	local clock = parts and parts.clock and parts.clock.plate
	if not (root and parts and clock and clock.Visible and clock.AbsoluteSize.X > 0) then
		local lim = rightLimit(slotTop + y, slotTop + y + h + 10)
		local cw, dx, room = fit(w, true, lim and (lim - 11) or nil, bias)
		return cw, dx, y, room
	end
	local function rel(inst: GuiObject): (number, number, number)
		return (inst.AbsolutePosition.X - root.AbsolutePosition.X) / s, (inst.AbsolutePosition.X + inst.AbsoluteSize.X - root.AbsolutePosition.X) / s, (inst.AbsolutePosition.Y - root.AbsolutePosition.Y) / s
	end
	local _, cRight, cTop = rel(clock)
	local cBottom = cTop + clock.AbsoluteSize.Y / s
	local stamp = parts.timeUp and parts.timeUp.plate
	if stamp and stamp.Visible and stamp.AbsoluteSize.X > 0 then
		local _, sRight, _ = rel(stamp)
		cRight = math.max(cRight, sRight)
		cBottom = math.max(cBottom, (stamp.AbsolutePosition.Y + stamp.AbsoluteSize.Y - root.AbsolutePosition.Y) / s)
	end
	local rootW = root.AbsoluteSize.X / s
	local mid = rootW / 2
	local rowY = cTop - slotTop
	local lim = rightLimit(cTop, cTop + h + 10)
	local hi = math.min(rootW - 8, lim and (lim - 11) or math.huge)
	local lo = cRight + 8
	if hi - lo >= w then
		local cw = math.min(w, hi - lo)
		return cw, lo + cw / 2 - mid, rowY, hi - lo
	end
	-- no room beside the clock: the row under it
	local y2 = cBottom + 4 - slotTop
	local lim2 = rightLimit(cBottom + 4, cBottom + 4 + h + 10)
	local cw, dx, room = fit(w, true, lim2 and (lim2 - 11) or nil, bias)
	return cw, dx, y2, room
end

-- ---------------------------------------------------------------- text

local function playerName(userId): string
	if typeof(userId) ~= "number" then
		return words().unknownPlayer
	end
	if names[userId] then
		return names[userId]
	end
	local p = Players:GetPlayerByUserId(userId)
	if p then
		names[userId] = p.DisplayName
		return names[userId]
	end
	task.spawn(function() -- a player who has left: ask once, the next announcement uses it
		local ok, n = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		if ok and typeof(n) == "string" then
			names[userId] = n
		end
	end)
	return words().unknownPlayer
end

local function slotsFor(key: string, args)
	args = args or {}
	local kind = KIND_OF_KEY[key]
	local st = kind and state[kind]
	local zone = if typeof(args.zone) == "number" then args.zone else (st and st.zone)
	local creatureId = if typeof(args.creatureId) == "string" then args.creatureId else (st and st.creatureId)
	if zone == nil and kind == "giant" then
		zone = Config.Giant.ZONE
	end
	return {
		zone = zone,
		creature = creatureId and N.creatures[creatureId] or nil,
		player = if args.userId ~= nil then playerName(args.userId) else nil,
		count = args.count,
		seconds = args.seconds,
		minutes = args.minutes,
		time = if typeof(args.seconds) == "number" then fmtTime(args.seconds) else nil, -- M7 W1: giantSoon / giantLeaving
		x = if typeof(args.count) == "number" then (math.floor(args.count) / 10) else nil, -- M7 W1: underdog (count = floor(ratio x 10))
	}, creatureId, zone
end

local function announceText(key: string, args): string
	local text = N.events[key]
	if not text then
		return ""
	end
	local vals = slotsFor(key, args)
	return fill(text, vals)
end

local function bannerText(kind: string): string
	local w = words()
	local st = state[kind]
	local tag = if kind == "giant" then w.giantTag elseif kind == "titan" then w.titanTag else w.rushTag
	return fill(w.banner, { tag = tag, zone = st and st.zone })
end

local function timerText(kind: string): string
	local r = remaining(kind)
	return if r == nil then "" else fmtTime(r)
end

-- ---------------------------------------------------------------- the stage: big arrival and notices

local function destroyStage()
	if stage and stage.group then
		stage.group:Destroy()
	end
	stage = nil
end

local function groupFor(name: string, w: number, h: number): CanvasGroup
	local g = Instance.new("CanvasGroup")
	g.Name = name
	g.BackgroundTransparency = 1
	g.AnchorPoint = Vector2.new(0.5, 0)
	g.Size = UDim2.fromOffset(w + 12, h + 12) -- 6 px each side: the plate's outline is drawn outside its edge and a CanvasGroup clips
	g.ZIndex = 41
	local sc = Instance.new("UIScale")
	sc.Name = "Shrink"
	sc.Parent = g
	g.Parent = slot
	return g
end

local function buildBig(key: string, kind: string, args)
	local _, creatureId, zone = slotsFor(key, args)
	local w, dx = fit(BIG_MAX_W, true)
	local group = groupFor("Big", w, BIG_H)
	local plate = Kit.Plate(group, { name = "BigPlate", fill = eventColour(kind), size = UDim2.fromOffset(w, BIG_H), position = UDim2.fromOffset(6, 6) })
	local icon = iconFor(kind)
	local left = 12
	if icon then
		local ic = Kit.Icon(plate, icon, { name = "Icon", size = 36, position = UDim2.fromOffset(8, (BIG_H - 36) / 2) })
		ic.ZIndex = 3
		left = 52
	end
	local textW = w - left - 10
	local head = Kit.Text(plate, { name = "Headline", text = announceText(key, args), size = TY.name, position = UDim2.fromOffset(left, 5), sizeU = UDim2.fromOffset(textW, 22) })
	head.TextTruncate = Enum.TextTruncate.AtEnd
	local subText = if kind == "giant" then words().giantLine elseif kind == "titan" then (creatureId and N.creatures[creatureId]) or "" else words().rushLine
	if subText ~= "" then
		local sub = Kit.Text(plate, { name = "Sub", text = subText, size = TY.small, position = UDim2.fromOffset(left, 27), sizeU = UDim2.fromOffset(textW, 18) })
		sub.TextTruncate = Enum.TextTruncate.AtEnd
	end
	-- a tap on the brief plate opens the card (what it is, where, reward): the chip's job is the re-show, the plate's is the detail
	-- (a Frame that takes taps, not a button: the plate is a transient read-out, the touch-floor audit is for buttons)
	local hit = Instance.new("Frame")
	hit.Name = "CardHit"
	hit.BackgroundTransparency = 1
	hit.Active = true
	hit.Size = UDim2.fromScale(1, 1)
	hit.ZIndex = 10
	hit.Parent = plate
	hit.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			EventBanner.openCard(kind)
		end
	end)
	return group, plate, nil, zone, BIG_H, dx
end

-- M75-NOTICE-STUDS (the manager, 2026-12-02: "the notifications with white background, they don't have a stud background like all our other UIs.
-- they should"): a notice is a STUD plate like the brief plate and the toasts, not a flat white well. The colour is the event's (Titan orange, Rush
-- blue; the giant's red is not used on a notice, the style guide has no red toast) and plateBlue for a notice that belongs to no event (UNDERDOG!,
-- the Huss meter, the calendar starts). The words stand on the studs as everywhere else (REL-UI-1: white, the heavy face, the ink outline). Size,
-- position, timing and wording are as they were.
local function noticeFill(key: string): Color3
	local kind = KIND_OF_KEY[key]
	if kind == "titan" or kind == "rush" then
		return eventColour(kind)
	end
	return C.plateBlue
end

local function buildNotice(key: string, kind: string, args)
	local w, dx = fit(NOTICE_MAX_W, true)
	local text = announceText(key, args)
	local group = groupFor("Notice", w, 62)
	local plate = Kit.Plate(group, { name = "NoticePlate", fill = noticeFill(key), size = UDim2.fromOffset(w, 62), position = UDim2.fromOffset(6, 6) })
	local label = Kit.Text(plate, { name = "Text", text = text, size = TY.small, position = UDim2.fromOffset(10, 0), sizeU = UDim2.new(1, -20, 1, 0) })
	label.ZIndex = 3
	label.TextWrapped = true
	-- size the plate to its text: one line 40, two 62
	local bh = label.TextBounds.Y
	local h = if bh > 0 then math.clamp(math.ceil(bh) + 18, 40, 76) else 62
	group.Size = UDim2.fromOffset(w + 12, h + 12)
	plate.Size = UDim2.fromOffset(w, h)
	return group, plate, nil, nil, h, dx
end

local function tweenTo(obj: Instance, props, t: number, style, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function refreshBanner() end -- forward

local function startStage(item)
	local key = item.key
	local kind = KIND_OF_KEY[key] or "titan"
	local isBig = BIG_KEYS[key] ~= nil
	local group, plate, countdown, zone, h, dx
	if isBig then
		group, plate, countdown, zone, h, dx = buildBig(key, kind, item.args)
		stats.bigs += 1
	else
		group, plate, countdown, zone, h, dx = buildNotice(key, kind, item.args)
		stats.notices += 1
	end
	stats.shown += 1
	local y = yOffset()
	local motion = not reduced()
	stage = { kind = if isBig then "big" else "notice", key = key, ev = kind, group = group, plate = plate, countdown = countdown, t = 0, phase = "in", h = h, y = y, dx = dx, text = announceText(key, item.args), motion = motion, hold = if isBig then Config.Events.NOTIFY_S else Config.Events.BANNER_S }
	if motion then
		group.Position = UDim2.new(0.5, dx, 0, y - h - DROP_PX)
		tweenTo(group, { Position = UDim2.new(0.5, dx, 0, y) }, IN_S)
	else
		group.Position = UDim2.new(0.5, dx, 0, y)
		group.GroupTransparency = 1
		tweenTo(group, { GroupTransparency = 0 }, IN_S)
	end
	-- Feel's hook for an arrival, when the animator has added the row (no row, nothing happens)
	pcall(function()
		local F = require(script.Parent.Parent.Controllers.Feel)
		if Config.Feel and Config.Feel.EVENTS and Config.Feel.EVENTS.eventAnnounce then
			F.play("eventAnnounce", { key = key, kind = kind })
		end
	end)
	refreshBanner()
end

local function beginOut()
	if not stage or stage.phase == "out" then
		return
	end
	stage.phase = "out"
	stage.outT = 0
	local g = stage.group
	if stage.motion then
		local sc = g:FindFirstChild("Shrink")
		-- EVT-UI-1: a brief plate flies into the chip's spot while it shrinks (the chip pops in where it lands)
		local fly = stage.kind == "big" and banner ~= nil and banner.dx ~= nil
		if sc then
			tweenTo(sc, { Scale = if fly then 0.3 else 0.5 }, OUT_S, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
		local target = if fly then UDim2.new(0.5, banner.dx, 0, banner.y or stage.y) else UDim2.new(0.5, stage.dx, 0, stage.y - 8)
		tweenTo(g, { GroupTransparency = 1, Position = target }, OUT_S, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	else
		tweenTo(g, { GroupTransparency = 1 }, OUT_S)
	end
end

local function pump()
	if stage then
		return
	end
	local fighting = Hud.fightShowing()
	local i = 1
	while i <= #queue do
		local item = queue[i]
		if fighting and BIG_KEYS[item.key] then
			table.remove(queue, i) -- the small banner (state) already says it
			stats.skippedInFight += 1
		elseif fighting and os.clock() - item.at > EventBanner.NOTICE_WAIT_S then
			table.remove(queue, i)
			stats.dropped += 1
		else
			i += 1
		end
	end
	if fighting then
		return
	end
	-- TUT-FIX-2: nothing drops into the top slot over the tutorial (its speech plate lives there): the queue holds until it is done
	if Hud.tutorialHolds() then
		stats.heldForTutorial = (stats.heldForTutorial or 0) + 1
		return
	end
	-- M5-ZC-1 (m5-design 7): a zone card goes first in the slot; the queue waits while it shows (it holds its place; NOTICE_WAIT_S counts)
	local okZ, ZC = pcall(function()
		return require(script.Parent.ZoneCard)
	end)
	if okZ and ZC and ZC.busy() then
		return
	end
	local item = table.remove(queue, 1)
	if item then
		startStage(item)
	end
end

-- ---------------------------------------------------------------- the small banner and the card

local function warnColour(kind: string): Color3
	return if kind == "titan" then C.hussRed else C.alarmOrange -- the chip's last seconds: one step up from its own colour (the giant's red goes orange)
end

local function buildBanner()
	if banner or not slot then
		return
	end
	local root = Instance.new("Frame")
	root.Name = "SmallBanner"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0)
	root.Position = UDim2.new(0.5, 0, 0, 0)
	root.Size = UDim2.fromOffset(CHIP_W, CHIP_H)
	root.ZIndex = 41
	root.Parent = slot
	local b = Kit.Button(root, { name = "Banner", text = "", fill = C.alarmOrange, size = UDim2.fromScale(1, 1), textSize = TY.small })
	b.face.Selectable = true
	local label = b.label -- keeps the event's name ("TITAN ZONE 3") for checks and screen readers; the chip shows icon + time only
	label.Visible = false
	local timer = Kit.Text(b.face, { name = "Timer", text = "", size = TY.small, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(8, 0), sizeU = UDim2.fromOffset(CHIP_W - 14, CHIP_H) })
	timer.ZIndex = 4
	banner = { root = root, button = b, label = label, timer = timer, shown = nil, icon = nil }
	b.onActivated(function()
		if banner and banner.kind then
			EventBanner.reshow(banner.kind) -- EVT-UI-1: a tap shows the brief plate again
		end
	end)
end

local function destroyBanner()
	if banner then
		banner.root:Destroy()
		banner = nil
	end
end

local function styleBanner(kind: string)
	local b = banner
	b.warn = nil -- refreshBanner re-applies the colour for the new kind
	local icon = iconFor(kind)
	if b.icon then
		b.icon:Destroy()
		b.icon = nil
	end
	local left = 8
	if icon then
		b.icon = Kit.Icon(b.button.face, icon, { name = "Icon", size = CHIP_ICON, position = UDim2.fromOffset(6, (CHIP_H - CHIP_ICON) / 2) })
		b.icon.ZIndex = 4
		left = 6 + CHIP_ICON + 4
	end
	b.timer.Position = UDim2.fromOffset(left, 0)
	b.timer.Size = UDim2.fromOffset(CHIP_W - left - 6, CHIP_H)
end

-- M7 HUD (the manager, 2026-12-02: "get rid of the permanent titan hour event chip"): there is no permanent calendar chip any more, so nothing
-- takes the small timer banner's place. A live Titan / Rare Rush shows it exactly as in the released M6 game (W1's CALENDAR suppression is gone).
-- A Boss Hour, a Titan Hour and the Rush Weekend show only their start notification (below), never a timer chip.
local function chipOwns(): boolean
	return false
end

refreshBanner = function()
	local act = activeKinds()
	if #act == 0 or chipOwns() then
		destroyBanner()
		Hud.linkPad()
		return
	end
	buildBanner()
	if not banner then
		return
	end
	rot = ((rot - 1) % #act) + 1
	local kind = act[rot]
	-- the brief plate, a notice and the zone card own the slot while they show; the tutorial's speech plate lives there too (EVT-UI-1)
	local visible = stage == nil and not Hud.tutorialHolds()
	do
		local okZ, ZC = pcall(function()
			return require(script.Parent.ZoneCard)
		end)
		if okZ and ZC and ZC.busy() then
			visible = false
		end
	end
	if banner.kind ~= kind then
		banner.kind = kind
		styleBanner(kind)
		banner.shown = nil
	end
	banner.label.Text = bannerText(kind)
	banner.timer.Text = timerText(kind)
	local r = remaining(kind)
	local warn = r ~= nil and r <= Config.Events.CHIP_WARN_S
	if banner.warn ~= warn then
		banner.warn = warn
		banner.button.restyle(if warn then warnColour(kind) else eventColour(kind), C.white)
	end
	if warn and visible and r then
		local sec = math.ceil(r)
		if banner.pulse ~= sec then
			banner.pulse = sec
			Kit.popScale(banner.root, 1.12, 0.06, 0.1) -- a pop each second (Kit.popScale is a no-op under reduced motion)
		end
	end
	-- the arrival pop scales the chip to 1.06 about its centre: keep half of that growth clear of the Huss button too (M5 G0)
	local w, dx, y = fightSpot(CHIP_W, CHIP_H, CHIP_BIAS)
	banner.root.Size = UDim2.fromOffset(w, CHIP_H)
	banner.root.Position = UDim2.new(0.5, dx, 0, y)
	banner.dx, banner.y = dx, y
	local was = banner.root.Visible
	banner.root.Visible = visible
	if visible and (not was or banner.shown ~= kind) then
		banner.shown = kind
		if not reduced() then
			Kit.popScale(banner.root, 1.06, 0.06, 0.1)
		end
	end
	if not visible then
		banner.shown = nil
	end
	Hud.linkPad() -- M4-05: the gamepad focus chain follows the chip's visibility
end

local function cardText(kind: string): string
	local w = words()
	local st = state[kind] or {}
	local r = remaining(kind)
	local vals = {
		zone = st.zone,
		power = if kind == "giant" then Config.Giant.POWER_MULT else Config.Events.TITAN.POWER_MULT,
		creature = st.creatureId and N.creatures[st.creatureId] or nil,
		income = Config.Events.TITAN.INCOME_MULT,
		top = Config.Events.RUSH.TOP_TIER_MULT,
		time = if r then fmtTime(r) else nil,
	}
	local lines
	if kind == "giant" then
		lines = { w.giantWhat, w.giantWhere, w.giantReward, w.cardEnds }
	elseif kind == "titan" then
		lines = { w.titanWhat, w.titanWhere, w.titanReward, w.titanOnce, w.cardEnds }
	else
		lines = { w.rushWhat, w.rushWhere, w.rushReward, w.cardEnds }
	end
	local out = {}
	for _, l in ipairs(lines) do
		if l ~= w.cardEnds or r ~= nil then
			table.insert(out, fill(l, vals))
		end
	end
	return table.concat(out, "\n\n")
end

function EventBanner.openCard(kind: string?)
	if not built then
		return false
	end
	local act = activeKinds()
	kind = kind or act[1]
	if not kind or not state[kind] then
		return false
	end
	card = card or {}
	card.kind = kind
	card.modal = card.modal or Hud.modal("Event", { title = "", width = 380 })
	local m = card.modal
	m.params.titleText = if kind == "giant" then words().cardGiant elseif kind == "titan" then words().cardTitan else words().cardRush
	m.open(function(body)
		-- M5 P4: as tall as its measured text (no hidden inner scroll); the modal scrolls on a short screen
		local h = math.max(120, Kit.measure(cardText(kind), Skin.Tokens.type.small, 380 - 2 * Skin.Tokens.ui.panelPad - 18, false).Y + 14)
		local box = Hud.textBox(body, { name = "CardText", size = UDim2.new(1, 0, 0, h), text = cardText(kind) })
		card.label = box.label
		return h
	end)
	return true
end

function EventBanner.closeCard()
	if card and card.modal and card.modal.isOpen() then
		card.modal.close()
	end
end

-- ---------------------------------------------------------------- tick

-- Test hook (Studio only, client): HFB_EventShow = "<key>[:<zone>[:<creatureId>[:<seconds>]]]" shows that announcement (titanHere and rushStart also set the
-- matching local state, default life from Config.Events), "titan:<zone>:<creatureId>:<seconds>" / "rush:<zone>:<seconds>" set the state only (the late-join look),
-- "clear" ends both. Read once and cleared. Display only: it never sends anything.
local function pollHook()
	if not RunService:IsStudio() then
		return
	end
	local ok, v = pcall(TestHooks.get, "EventShow")
	if not ok or typeof(v) ~= "string" or v == "" then
		return
	end
	workspace:SetAttribute(TestHooks.PREFIX .. "EventShow", nil)
	local parts = string.split(v, ":")
	local a, zone = parts[1], tonumber(parts[2])
	if a == "clear" then
		EventBanner.onState({})
	elseif a == "titan" then
		EventBanner.onState({ titan = { zone = zone or 1, creatureId = parts[3], endsAt = now() + (tonumber(parts[4]) or Config.Events.TITAN.LIFE_S) }, rush = state.rush })
	elseif a == "giant" then
		EventBanner.onState({ giant = { endsAt = now() + (tonumber(parts[4]) or 600) }, titan = state.titan, rush = state.rush })
	elseif a == "rush" then
		EventBanner.onState({ rush = { zone = zone or 1, endsAt = now() + (tonumber(parts[3]) or Config.Events.RUSH.LIFE_S) }, titan = state.titan })
	elseif table.find(Ids.EVENT_ANNOUNCES, a) then
		local creatureId = if parts[3] and parts[3] ~= "" then parts[3] else nil
		if a == "titanHere" then
			EventBanner.onState({ titan = { zone = zone or 1, creatureId = creatureId, endsAt = now() + (tonumber(parts[4]) or Config.Events.TITAN.LIFE_S) }, rush = state.rush })
		elseif a == "giantHere" then
			EventBanner.onState({ giant = { endsAt = now() + (tonumber(parts[4]) or 600) }, titan = state.titan, rush = state.rush })
		elseif a == "rushStart" then
			EventBanner.onState({ rush = { zone = zone or 1, endsAt = now() + (tonumber(parts[4]) or Config.Events.RUSH.LIFE_S) }, titan = state.titan })
		end
		EventBanner.show(a, { zone = zone, creatureId = creatureId, count = 3, seconds = 30, minutes = 3 })
	end
end

function EventBanner.tick(dt: number)
	if not built then
		return
	end
	pollHook()
	-- a fight moves the banner (refreshBanner) and cuts a big arrival short
	local fighting = Hud.fightShowing()
	if stage then
		stage.t += dt
		if fighting and stage.phase ~= "out" then
			beginOut()
		end
		local hold = stage.hold or Config.Events.BANNER_S
		if stage.phase == "in" and stage.t >= IN_S then
			stage.phase = "hold"
			if stage.motion and not reduced() then
				Kit.shake(stage.group, SHAKE_PX, 1)
			end
		end
		if stage.phase == "hold" and stage.t >= hold then
			beginOut()
		end
		if stage.phase == "out" then
			stage.outT = (stage.outT or 0) + dt
			if stage.outT >= OUT_S then
				destroyStage()
				refreshBanner()
			end
		end
		if stage and stage.countdown then
			local r = remaining(stage.ev)
			stage.countdown.Text = if r then fill(words().endsIn, { time = fmtTime(r) }) else ""
		end
	end
	if not stage then
		pump()
	end
	-- two events at once: the banner alternates
	if #activeKinds() > 1 then
		rotT += dt
		if rotT >= Config.Events.BANNER_S then
			rotT = 0
			rot += 1
		end
	else
		rotT, rot = 0, 1
	end
	refreshBanner()
	if card and card.modal and card.modal.isOpen() and card.label and card.label.Parent and card.kind then
		if state[card.kind] then
			card.label.Text = cardText(card.kind)
		else
			EventBanner.closeCard()
		end
	end
end

-- ---------------------------------------------------------------- public API

function EventBanner.show(key: string, args)
	if not built or typeof(key) ~= "string" or N.events[key] == nil then
		return false
	end
	if typeof(args) ~= "table" then
		args = {}
	end
	if typeof(args.userId) == "number" then
		playerName(args.userId) -- warms the cache
	end
	table.insert(queue, { key = key, args = args, at = os.clock() })
	while #queue > Config.Events.BANNER_QUEUE_MAX do
		table.remove(queue, 1)
		stats.dropped += 1
	end
	pump()
	return true
end

-- EVT-UI-1: the chip's tap: the brief plate again (NOTIFY_S) for the event the chip shows. Skipped in a fight like any arrival.
function EventBanner.reshow(kind: string): boolean
	if not built or (kind ~= "titan" and kind ~= "rush" and kind ~= "giant") or not state[kind] then
		return false
	end
	if stage and stage.kind == "big" and stage.ev == kind then
		return false
	end
	for _, q in ipairs(queue) do
		if q.reshow then
			return false
		end
	end
	table.insert(queue, 1, { key = if kind == "giant" then "giantHere" elseif kind == "titan" then "titanHere" else "rushStart", args = {}, at = os.clock(), reshow = true })
	pump()
	return true
end

function EventBanner.onAnnounce(p)
	if typeof(p) ~= "table" or typeof(p.key) ~= "string" or table.find(Ids.EVENT_ANNOUNCES, p.key) == nil then
		return
	end
	EventBanner.show(p.key, p)
end

-- Events.State: the running events. Replaces both (a missing one ended). A late join gets the small banner at once and no arrival.
function EventBanner.onState(p)
	if typeof(p) ~= "table" then
		return
	end
	state.giant = clampState(p.giant, "giant")
	state.titan = clampState(p.titan, "titan")
	state.rush = clampState(p.rush, "rush")
	if built then
		refreshBanner()
		if card and card.kind and card.modal and card.modal.isOpen() and not state[card.kind] then
			EventBanner.closeCard()
		end
	end
end

-- M7 W1 (Ui/EventChip): the slot is free for the calendar chip when no plate, notice, zone card or tutorial speech holds it.
function EventBanner.slotFree(): boolean
	if not built or stage ~= nil or Hud.tutorialHolds() then
		return false
	end
	local okZ, ZC = pcall(function()
		return require(script.Parent.ZoneCard)
	end)
	return not (okZ and ZC and ZC.busy())
end

-- M7 W1 (Ui/EventChip): where a chip of up to w x h design px goes in the slot, the way the timer chip is placed: right of centre, clear of the counters,
-- the slot stacks, the right column and the Huss button, under the fight plate in a fight. Returns width, dx (from the slot's centre), y (design px), room (design px free between the keep-outs).
function EventBanner.chipSpot(w: number, h: number, bias: number): (number, number, number)
	return fightSpot(w, h, bias)
end

function EventBanner.snapshot()
	local act = activeKinds()
	return {
		built = built,
		stage = stage and { kind = stage.kind, key = stage.key, ev = stage.ev, phase = stage.phase, text = stage.text, t = stage.t, group = stage.group, plate = stage.plate, y = stage.y, dx = stage.dx } or nil,
		banner = banner and { root = banner.root, kind = banner.kind, visible = banner.root.Visible, text = banner.label.Text, timer = banner.timer.Text, face = banner.button.face } or nil,
		active = act,
		queue = #queue,
		cardOpen = card ~= nil and card.modal ~= nil and card.modal.isOpen(),
		stats = stats,
		state = state,
	}
end

function EventBanner.destroy()
	if hbConn then
		hbConn:Disconnect()
		hbConn = nil
	end
	if scaleSub then
		scaleSub.Disconnect()
		scaleSub = nil
	end
	if fightConn then
		fightConn:Disconnect()
		fightConn = nil
	end
	if card and card.modal and card.modal.isOpen() then
		card.modal.close()
	end
	card = nil
	destroyStage()
	destroyBanner()
	queue = {}
	rot, rotT, acc = 1, 0, 0
	built = false
	slot = nil
end

-- Builds into the HUD's event slot. opts.manual = true: no Heartbeat (a check drives tick). Keeps the state (a late join builds after State arrives).
function EventBanner.build(opts)
	local keep = state
	EventBanner.destroy()
	state = keep
	slot = Hud.eventSlot()
	if not slot then
		return false
	end
	built = true
	manual = opts ~= nil and opts.manual == true
	if not manual then
		hbConn = RunService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc >= 0.2 then
				local d = acc
				acc = 0
				EventBanner.tick(d)
			end
		end)
	end
	scaleSub = Kit.onScale(function()
		if built then
			refreshBanner()
		end
	end)
	local parts = Hud.fight.parts()
	if parts and parts.plate then
		fightConn = parts.plate:GetPropertyChangedSignal("Visible"):Connect(function()
			if built then
				EventBanner.tick(0)
			end
		end)
	end
	refreshBanner()
	return true
end

function EventBanner.start(ctx)
	clock = ctx and ctx.Clock
	EventBanner.build()
	local function listen(name: string, fn)
		task.spawn(function()
			local ok, r = pcall(Net.get, "Events", name)
			if ok and r then
				r.OnClientEvent:Connect(fn)
			end
		end)
	end
	Hud.setPadExtra(function() -- M4-05: gamepad focus (Hud.linkPad): the banner button, while it shows
		local okC, EC = pcall(function()
			return require(script.Parent.EventChip)
		end)
		local face = okC and EC.padFace() or nil -- M7 W1: the calendar chip, while it shows
		if face then
			return face
		end
		return if banner and banner.root and banner.root.Visible then banner.button.face else nil
	end)
	listen("State", EventBanner.onState)
	listen("Announce", EventBanner.onAnnounce)
end

return EventBanner
