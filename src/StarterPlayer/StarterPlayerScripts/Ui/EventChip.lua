--!nonstrict
-- Ui/EventChip (M7 W1, gui-designer; spec requirements/roadmap/m7-spec.md 4.2 and 4.3; contract requirements/m7-contract.md sections 1, 4, 7).
-- ONE chip in the HUD's top slot (Hud.eventSlot(), where Ui/EventBanner's timer chip sat) for whichever window is running or next, and the hours list
-- a tap on it opens. Flag CALENDAR (Features.client; off = nothing visible, and EventBanner's own timer chip is back exactly as in M6); the giant's
-- rows and chip entries need BOSS_HOURS as well.
--   The chip.     Running: "GIANT HERE 8:12", "TITAN HOUR 41:03", "RUSH WEEKEND" (the live Titan / Rare Rush keep their own timers: "TITAN 4:12").
--                 It pulses once every Config.Calendar.PULSE_EVERY_S (also in the minute before a Boss Hour). Not running: "GIANT in 23:10",
--                 "TITAN HOUR in 2h 14m", still, plate blue. A small tick when the player has won this Boss Hour. A red "!" until the list was opened
--                 once (Profile.Changed flags.CalendarSeen, or this session's first open, which also tells the server: Profile.Seen { key = 'calendar' }).
--                 Under an hour M:SS, from an hour "Xh Ym". In a fight it shrinks to its icon and sits under the fight plate. Hidden while a banner,
--                 notice, zone card or the tutorial holds the slot. The "!" is quiet in the tutorial like Config.Alerts.QUIET_IN_TUTORIAL says.
--   The list.     A Hud.modal: the next three Boss Hours (with "Wins n / 5"), "Boss Hours end Sun 13 Dec", today's and tomorrow's Titan Hours, the Rush
--                 Weekend; at most Config.Calendar.LIST_MAX_ROWS rows, one line each, an icon. Times are the player's LOCAL time, worked out from the
--                 server clock (workspace:GetServerTimeNow() + the CalendarOffset test hook) and Shared/Calendar's pure window answers; the list never
--                 invents a window. Gamepad: the chip's face is the pad extra (Hud.setPadExtra via EventBanner.start): A opens, B closes the modal.
-- Display only: it sends Profile.Seen once and nothing else. All words are Names.ui.calendar; numbers are Config.Calendar; colours Tokens names.
-- API for checks: build(opts), destroy(), onState(p), tick(dt), snapshot(), view(now?), rows(now?), openList(), closeList(), owns(), padFace(),
--   _now (clock), _offsetS (local UTC offset in seconds), _reduced, _calendarOn / _bossHoursOn (flag overrides), _wins (override GiantWins), _wonHour.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local EventBanner = require(script.Parent.EventBanner)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared:WaitForChild("Skin"))
local Net = require(Shared:WaitForChild("Net"))
local Config = require(Shared:WaitForChild("Config"))
local C, TY, N = Skin.Tokens.colors, Skin.Tokens.type, Skin.Names

local EventChip = { AUTO_START = true }
EventChip._now = nil
EventChip._offsetS = nil
EventChip._reduced = nil
EventChip._calendarOn = nil
EventChip._bossHoursOn = nil
EventChip._wins = nil
EventChip._wonHour = nil

local CFG = Config.Calendar
local CHIP, LIST = CFG.CHIP, CFG.LIST

-- ---------------------------------------------------------------- state

local built = false
local manual = false
local slot = nil
local root, button, label, icon, wonIcon, badge, badgeCtl = nil, nil, nil, nil, nil, nil, nil
local iconKey, lastText, lastMode = nil, nil, nil
local hbConn, scaleSub, fightConn, seenConn = nil, nil, nil, nil
local acc = 0
local pulseT = 0
local state = { run = {}, nxt = {} }
local seen = false
local sentSeen = false
local modal = nil
local listSig = nil
local stats = { pulses = 0, opens = 0 }

local function flagOn(name: string, override): boolean
	if override ~= nil then
		return override == true
	end
	return Config.Features.client(name)
end

local function calendarOn(): boolean
	return flagOn("CALENDAR", EventChip._calendarOn)
end

local function bossHoursOn(): boolean
	return flagOn("BOSS_HOURS", EventChip._bossHoursOn)
end

local function now(): number
	local t
	if EventChip._now then
		t = EventChip._now()
	else
		t = workspace:GetServerTimeNow()
	end
	local ok, off = pcall(function()
		return require(Shared:WaitForChild("TestHooks")).get("CalendarOffset") -- Studio only; nil on Live. The server's calendar clock moves by it, so the chip follows
	end)
	if ok and typeof(off) == "number" then
		t += off
	end
	return t
end

local function reduced(): boolean
	if EventChip._reduced ~= nil then
		return EventChip._reduced == true
	end
	local ok, r = pcall(function()
		return require(script.Parent.Parent.Controllers.Feel).options().reducedMotion
	end)
	return ok and r == true
end

local function words()
	return N.ui.calendar
end

local function fill(text: string, vals): string
	local out = string.gsub(text, "{(%w+)}", function(k)
		local v = vals and vals[k]
		return if v == nil then "" else tostring(v)
	end)
	return out
end

local function colourOf(kind: string?): Color3
	local name = CFG.COLOUR[kind or "idle"] or CFG.COLOUR.idle
	return C[name] or C.plateBlue
end

-- ---------------------------------------------------------------- what the chip says

-- seconds -> "M:SS" under HOURS_FORMAT_FROM_S, "Xh Ym" from it, "Xd Yh" from a day
local function fmtSpan(sec: number): string
	local w = words()
	sec = math.max(0, sec)
	if sec < CFG.HOURS_FORMAT_FROM_S then
		local s = math.ceil(sec - 1e-6)
		return fill(w.fmtMS, { m = s // 60, s = ("%02d"):format(s % 60) })
	end
	local m = sec // 60
	if sec >= 86400 then
		return fill(w.fmtDH, { d = sec // 86400, h = (sec % 86400) // 3600 })
	end
	return fill(w.fmtHM, { h = m // 60, m = m % 60 })
end
EventChip.fmtSpan = fmtSpan

local function clampRun(p)
	if typeof(p) ~= "table" then
		return nil
	end
	return { endsAt = if typeof(p.endsAt) == "number" then p.endsAt else nil, hour = if typeof(p.hour) == "number" then p.hour else nil }
end

local function num(v): number?
	return if typeof(v) == "number" then v else nil
end

-- Events.State -> what the chip may show. Each key is optional (a missing running entry ended); the giant's need BOSS_HOURS.
-- M7 W1 merge (the fight button's giant refusals, Ui/Toasts): (up, nextText). up = a giant is running now (Events.State.giant, not past its
-- end); nextText = the time to the next Boss Hour start in the chip's format, nil when none is known. Drawing only.
function EventChip.giantNow(t: number?): (boolean, string?)
	local tt = t or now()
	local g = state.run and state.run.giant
	local up = g ~= nil and (g.endsAt == nil or g.endsAt > tt)
	local nx = state.nxt and state.nxt.giant
	return up, if typeof(nx) == "number" and nx > tt then fmtSpan(nx - tt) else nil
end

function EventChip.onState(p)
	if typeof(p) ~= "table" then
		return
	end
	local run, nxt = {}, {}
	run.giant = clampRun(p.giant)
	run.titan = clampRun(p.titan)
	run.rush = clampRun(p.rush)
	run.titanHour = clampRun(p.titanHour)
	run.rushWeekend = clampRun(p.rushWeekend)
	nxt.giant = num(p.giantNext)
	nxt.titanHour = num(p.titanHourNext)
	nxt.rushWeekend = num(p.rushWeekendNext)
	state = { run = run, nxt = nxt }
	if built then
		EventChip.tick(0)
	end
end

local function winsNow(): number?
	if EventChip._wins ~= nil then
		return EventChip._wins
	end
	local lp = Players.LocalPlayer
	local v = lp and lp:GetAttribute("GiantWins")
	return if typeof(v) == "number" then v else nil
end

local function wonHourNow(): number?
	if EventChip._wonHour ~= nil then
		return EventChip._wonHour
	end
	local lp = Players.LocalPlayer
	local v = lp and lp:GetAttribute("GiantWonHour")
	return if typeof(v) == "number" then v else nil
end

local function hourIndexOf(startsAt: number): number
	local bh = Config.Events.BOSS_HOURS
	return (startsAt - bh.START_UNIX) // bh.EVERY_S
end

-- The view: which window the chip shows at time t. Returns nil (hide) or { kind, running, left, text, mode, won, attention }.
function EventChip.view(t: number?)
	t = t or now()
	if not calendarOn() then
		return nil
	end
	local w = words()
	local function allowed(kind: string): boolean
		return kind ~= "giant" or bossHoursOn()
	end
	for _, kind in ipairs(CFG.RUNNING_ORDER) do
		local r = state.run[kind]
		if r and allowed(kind) then
			local left = if r.endsAt then r.endsAt - t else nil
			if left == nil or left > -CFG.OVERDUE_S then
				local timeText = if left then fmtSpan(left) else ""
				local text = fill(w.run[kind] or "", { time = timeText })
				local won = kind == "giant" and r.hour ~= nil and wonHourNow() == r.hour
				return { kind = kind, running = true, left = left, text = text, timeText = timeText, won = won, attention = true }
			end
		end
	end
	local best, bestAt = nil, math.huge
	for _, kind in ipairs(CFG.PRIORITY) do -- ties go to the earlier entry: the giant, then Titan Hour, then Rush Weekend
		local at = state.nxt[kind]
		if at and allowed(kind) and at - t > -CFG.OVERDUE_S and at < bestAt then
			best, bestAt = kind, at
		end
	end
	if not best then
		return nil
	end
	local left = bestAt - t
	local timeText = fmtSpan(left)
	local won = best == "giant" and wonHourNow() ~= nil and wonHourNow() == hourIndexOf(bestAt) - 1
	local soon = best == "giant" and left <= (Config.Events.BOSS_HOURS.SOON_S or 60)
	return { kind = best, running = false, left = left, text = fill(w.nxt[best] or "", { time = timeText }), timeText = timeText, won = won, attention = soon }
end

-- ---------------------------------------------------------------- local time

local function utcOffsetS(): number
	if EventChip._offsetS ~= nil then
		return EventChip._offsetS
	end
	local ok, off = pcall(function()
		local dt = DateTime.now()
		local function secs(d)
			return os.time({ year = d.Year, month = d.Month, day = d.Day, hour = d.Hour, min = d.Minute, sec = d.Second })
		end
		return secs(dt:ToLocalTime()) - secs(dt:ToUniversalTime())
	end)
	return if ok and typeof(off) == "number" then off else 0
end

-- local calendar parts of a unix time: { day = 1..31, mon = 1..12, wday = 1 (Sunday) .. 7, hour, min }, and the local day number
local function local_(ts: number, off: number)
	local d = os.date("!*t", math.floor(ts + off))
	return d, (ts + off) // 86400
end

local function fmtClock(ts: number, off: number): string
	local w = words()
	local d = local_(ts, off)
	local h12 = d.hour % 12
	if h12 == 0 then
		h12 = 12
	end
	local ap = if d.hour < 12 then w.am else w.pm
	if d.min == 0 then
		return fill(w.fmtTimeHour, { h = h12, ap = ap })
	end
	return fill(w.fmtTime, { h = h12, mm = ("%02d"):format(d.min), ap = ap })
end

local function fmtDay(ts: number, off: number): string
	return words().days[local_(ts, off).wday]
end

local function fmtDate(ts: number, off: number): string
	local w = words()
	local d = local_(ts, off)
	return fill(w.fmtDate, { day = w.days[d.wday], d = d.day, mon = w.months[d.month] })
end

-- ---------------------------------------------------------------- the list's rows

local function cal()
	local mod = Shared:FindFirstChild("Calendar")
	if not mod then
		return nil
	end
	local ok, m = pcall(require, mod)
	return if ok then m else nil
end

-- rows(t) -> { { kind, icon, title, sub, live } } (at most Config.Calendar.LIST_MAX_ROWS). The windows come from Shared/Calendar (pure, the
-- server's schedule); the words and the local clock are this module's. Nothing here decides when anything runs.
function EventChip.rows(t: number?)
	t = t or now()
	local out = {}
	if not calendarOn() then
		return out
	end
	local Cal = cal()
	if not Cal then
		return out
	end
	local w = words()
	local off = utcOffsetS()
	local E = Config.Events
	local steps = CFG.UPCOMING_STEPS
	local function add(row)
		if #out < CFG.LIST_MAX_ROWS then
			table.insert(out, row)
		end
	end
	-- Boss Hours: the live one (if any), then the next ones, chained through bossHour's next-start answer
	if bossHoursOn() and type(Cal.bossHour) == "function" then
		local wins = winsNow()
		local maxWins = Config.Giant.STAR_WINS[#Config.Giant.STAR_WINS]
		local function giantRow(startsAt: number, hour: number?, live: boolean)
			local won = hour ~= nil and wonHourNow() == hour
			add({
				kind = "giant",
				icon = CFG.ICON.giant,
				title = fill(w.rowGiant, { day = fmtDay(startsAt, off), time = fmtClock(startsAt, off) }),
				sub = if wins ~= nil then fill(if won then w.rowBeaten else w.rowWins, { n = wins, max = maxWins }) else "",
				live = live,
				won = won,
				startsAt = startsAt,
			})
		end
		local count = 0
		local ok, live, hour, endsAt, nextAt = pcall(Cal.bossHour, t)
		if ok and live and hour then
			giantRow(E.BOSS_HOURS.START_UNIX + hour * E.BOSS_HOURS.EVERY_S, hour, true)
			count += 1
		end
		local ts = if ok then nextAt else nil
		for _ = 1, steps do
			if not ts or count >= CFG.LIST_BOSS_HOURS then
				break
			end
			giantRow(ts, hourIndexOf(ts), false)
			count += 1
			local ok2, _, _, _, n2 = pcall(Cal.bossHour, ts)
			ts = if ok2 then n2 else nil
		end
		if count > 0 then
			add({ kind = "ends", icon = CFG.ICON.list, title = fill(w.rowEnds, { date = fmtDate(E.BOSS_HOURS.END_UNIX - 86400, 0) }), sub = "", live = false })
		end
	end
	-- Titan Hours: today's remaining and tomorrow's, in the player's day
	if type(Cal.titanHour) == "function" then
		local len = E.GLOBAL.TITAN_HOUR.LEN_S
		local _, todayN = local_(t, off)
		local starts, liveStart = {}, nil
		local ok, live, endsAt, nextAt = pcall(Cal.titanHour, t)
		if ok and live and endsAt then
			liveStart = endsAt - len
			table.insert(starts, liveStart)
		end
		local ts = if ok then nextAt else nil
		for _ = 1, steps + 4 do
			if not ts then
				break
			end
			local _, dn = local_(ts, off)
			if dn > todayN + CFG.LIST_TITAN_DAYS - 1 then
				break
			end
			table.insert(starts, ts)
			local ok2, _, _, n2 = pcall(Cal.titanHour, ts)
			ts = if ok2 then n2 else nil
		end
		for dayOffset = 0, CFG.LIST_TITAN_DAYS - 1 do
			local times, liveToday = {}, false
			for _, st in ipairs(starts) do
				local _, dn = local_(st, off)
				if dn == todayN + dayOffset then
					table.insert(times, fmtClock(st, off))
					if st == liveStart then
						liveToday = true
					end
				end
			end
			local dayWord = if dayOffset == 0 then w.today elseif dayOffset == 1 then w.tomorrow else fmtDay(t + dayOffset * 86400, off)
			local sub = if #times > 0 then fill(w.rowTitanLeft, { times = table.concat(times, w.timesJoin) }) else w.rowTitanNone
			add({ kind = "titanHour", icon = CFG.ICON.titanHour, title = fill(w.rowTitan, { day = dayWord }), sub = sub, live = liveToday })
		end
	end
	-- Rush Weekend: this one if it is on, else the next
	if type(Cal.rushWeekend) == "function" then
		local ok, live, endsAt, nextAt = pcall(Cal.rushWeekend, t)
		if ok then
			local startsAt, stopsAt
			if live and endsAt then
				startsAt, stopsAt = endsAt - E.RUSH_WEEKEND.LEN_S, endsAt
			elseif nextAt then
				startsAt, stopsAt = nextAt, nextAt + E.RUSH_WEEKEND.LEN_S
			end
			if startsAt then
				add({
					kind = "rushWeekend",
					icon = CFG.ICON.rushWeekend,
					title = w.rowRush,
					sub = fill(w.rowRushSpan, { d1 = fmtDay(startsAt, off), t1 = fmtClock(startsAt, off), d2 = fmtDay(stopsAt, off), t2 = fmtClock(stopsAt, off) }),
					live = live == true,
				})
			end
		end
	end
	return out
end

-- ---------------------------------------------------------------- the list (a modal)

local function buildList(body, m)
	local w = words()
	local rows = EventChip.rows()
	local y = 0
	local hint = Kit.Text(body, { name = "Hint", text = w.hint, size = TY.small, body = true, color = C.ink, plain = true, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(0, 0), sizeU = UDim2.new(1, 0, 0, LIST.HINT_H) })
	hint.TextTruncate = Enum.TextTruncate.AtEnd
	y += LIST.HINT_H + LIST.GAP
	for i, r in ipairs(rows) do
		local row, parts = Kit.Row(body, { name = "Row" .. i, height = LIST.ROW_H, size = UDim2.new(1, 0, 0, LIST.ROW_H), position = UDim2.fromOffset(0, y), icon = r.icon, title = r.title, sub = r.sub })
		row:SetAttribute("Kind", r.kind)
		local rightW = 12
		if r.live then
			local chip, chipLabel = Kit.Chip(parts.right, { name = "Now", fill = colourOf(r.kind == "giant" and "giant" or r.kind), text = w.now, textColor = C.white, height = 22, anchor = Vector2.new(1, 0.5), position = UDim2.new(1, 0, 0.5, 0) })
			rightW = 62
			_ = chipLabel
		elseif r.won then
			Kit.Icon(parts.right, CFG.ICON.won, { name = "Won", size = CHIP.WON_PX + 8, anchor = Vector2.new(1, 0.5), position = UDim2.new(1, 0, 0.5, 0) })
			rightW = 36
		end
		local x = LIST.ROW_H -- the icon's column, as Kit.Row
		parts.title.Size = UDim2.new(1, -(x + rightW), 0, parts.title.Size.Y.Offset)
		parts.sub.Size = UDim2.new(1, -(x + rightW), 0, parts.sub.Size.Y.Offset)
		y += LIST.ROW_H + LIST.GAP
	end
	listSig = EventChip.rowsSignature(rows)
	if #rows == 0 then
		local empty = Kit.Text(body, { name = "Empty", text = w.rowTitanNone, size = TY.small, body = true, color = C.ink, plain = true, position = UDim2.fromOffset(0, y), sizeU = UDim2.new(1, 0, 0, 28) })
		_ = empty
		y += 28
	end
	return math.max(60, y - LIST.GAP)
end

function EventChip.rowsSignature(rows): string
	local parts = {}
	for _, r in ipairs(rows) do
		table.insert(parts, r.title .. "|" .. r.sub .. "|" .. tostring(r.live) .. "|" .. tostring(r.won))
	end
	return table.concat(parts, "\n")
end

local function markSeen()
	if seen and sentSeen then
		return
	end
	seen = true
	if sentSeen then
		return
	end
	sentSeen = true
	task.spawn(function()
		local ok, r = pcall(Net.get, "Profile", "Seen") -- the server (Systems/Calendar) refuses it while CALENDAR is off or the key is not 'calendar'
		if ok and r and r.FireServer then
			pcall(function()
				r:FireServer({ key = CFG.SEEN_REPORT or "calendar" }) -- Config.Calendar.SEEN_REPORT
			end)
		end
	end)
end

function EventChip.openList(): boolean
	if not built or not calendarOn() then
		return false
	end
	modal = modal or Hud.modal("Calendar", { title = "", width = LIST.WIDTH })
	modal.params.titleText = words().title
	modal.open(buildList)
	stats.opens += 1
	markSeen()
	EventChip.tick(0)
	return true
end

function EventChip.closeList()
	if modal and modal.isOpen() then
		modal.close()
	end
end

function EventChip.isOpen(): boolean
	return modal ~= nil and modal.isOpen()
end

-- ---------------------------------------------------------------- the chip

local function destroyChip()
	if root then
		root:Destroy()
	end
	root, button, label, icon, wonIcon, badge, badgeCtl = nil, nil, nil, nil, nil, nil, nil
	iconKey, lastText, lastMode = nil, nil, nil
end

local function buildChip()
	if root or not slot then
		return
	end
	root = Instance.new("Frame")
	root.Name = "CalendarChip"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0)
	root.Position = UDim2.new(0.5, 0, 0, 0)
	root.Size = UDim2.fromOffset(CHIP.ICON_ONLY_W, CHIP.H)
	root.ZIndex = 41
	root.Visible = false
	root.Parent = slot
	button = Kit.Button(root, { name = "Chip", text = "", fill = colourOf("idle"), size = UDim2.fromScale(1, 1), textSize = TY.small })
	button.face.Selectable = true
	button.label.Visible = false
	label = Kit.Text(button.face, { name = "Label", text = "", size = TY.small, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(6 + CHIP.ICON + 4, 0), sizeU = UDim2.fromOffset(60, CHIP.H) })
	label.ZIndex = 4
	label.TextTruncate = Enum.TextTruncate.AtEnd
	button.onActivated(function()
		EventChip.openList()
	end)
	local _badgeLabel
	badge, _badgeLabel, badgeCtl = Kit.Badge(root, { name = "Seen", text = N.ui.alerts.badge, px = CHIP.BADGE_PX, anchor = Vector2.new(0.5, 0.5) })
	badge.ZIndex = 8
	badge.Visible = false
end

local function setIcon(key: string)
	if iconKey == key and icon and icon.Parent then
		return
	end
	if icon then
		icon:Destroy()
	end
	iconKey = key
	icon = Kit.Icon(button.face, key, { name = "Icon", size = CHIP.ICON, position = UDim2.fromOffset(6, (CHIP.H - CHIP.ICON) / 2) })
	icon.ZIndex = 4
end

local function setWon(on: boolean)
	if on and not wonIcon then
		wonIcon = Kit.Icon(button.face, CFG.ICON.won, { name = "Won", size = CHIP.WON_PX, anchor = Vector2.new(1, 1), position = UDim2.new(1, -3, 1, -2) })
		wonIcon.ZIndex = 6
	elseif not on and wonIcon then
		wonIcon:Destroy()
		wonIcon = nil
	end
end

local function textWidth(text: string): number
	return math.ceil(Kit.measure(text, TY.small, 600, false).X)
end

-- the chip's present need: width for the full text, the time only, or the icon alone
local function placeChip(v, fighting: boolean)
	local pad = 6 + CHIP.ICON + 4 + 8
	local full = math.clamp(pad + textWidth(v.text) + 4, CHIP.ICON_ONLY_W, CHIP.MAX_W)
	local short = if v.timeText ~= "" then math.clamp(pad + textWidth(v.timeText) + 4, CHIP.ICON_ONLY_W, CHIP.MAX_W) else CHIP.ICON_ONLY_W
	local mode = if fighting then "icon" else "full"
	local width = if fighting then CHIP.ICON_ONLY_W else full
	local cw, dx, y, room = EventBanner.chipSpot(width, CHIP.H, CHIP.BIAS)
	if mode == "full" and room < width then
		mode, width = "time", short
		cw, dx, y, room = EventBanner.chipSpot(width, CHIP.H, CHIP.BIAS)
		if room < width then
			mode, width = "icon", CHIP.ICON_ONLY_W
			cw, dx, y, room = EventBanner.chipSpot(width, CHIP.H, CHIP.BIAS)
		end
	end
	return mode, cw, dx, y
end

local function refresh()
	if not built then
		return
	end
	local v = EventChip.view()
	local visible = v ~= nil and slot ~= nil and EventBanner.slotFree()
	if not v then
		if root then
			root.Visible = false
		end
		Hud.linkPad()
		return
	end
	buildChip()
	if not root then
		return
	end
	local fighting = Hud.fightShowing()
	local text = v.text
	setIcon(CFG.ICON[v.kind] or CFG.ICON.list)
	local fillC = colourOf(if v.running then v.kind else "idle")
	if button.fillShown ~= fillC then
		button.fillShown = fillC
		button.restyle(fillC, C.white)
	end
	local mode, cw, dx, y = placeChip(v, fighting)
	label.Visible = mode ~= "icon"
	label.Text = if mode == "time" then v.timeText else text
	local left = 6 + CHIP.ICON + 4
	label.Position = UDim2.fromOffset(left, 0)
	label.Size = UDim2.fromOffset(math.max(10, cw - left - 6), CHIP.H)
	root.Size = UDim2.fromOffset(cw, CHIP.H)
	root.Position = UDim2.new(0.5, dx, 0, y)
	setWon(v.won == true and mode ~= "icon")
	-- the "!" : until the list was opened once; quiet in the tutorial (the chip itself is hidden then too)
	local bang = not seen and not Hud.tutorialHolds()
	if badge.Visible ~= bang then
		badge.Visible = bang
		if bang and badgeCtl then
			badgeCtl.appear()
		end
	end
	badge.Position = UDim2.fromOffset(cw - 2, 4)
	if bang and badgeCtl and not Kit.badgeHopping(badge) then
		badgeCtl.hop()
	end
	local was = root.Visible
	root.Visible = visible
	if visible and not was and not reduced() then
		Kit.popScale(root, 1.06, 0.06, 0.1)
	end
	lastMode, lastText = mode, label.Text
	root:SetAttribute("Kind", v.kind)
	root:SetAttribute("Running", v.running)
	Hud.linkPad() -- the gamepad chain follows the chip's visibility
end

function EventChip.tick(dt: number)
	if not built then
		return
	end
	local v = EventChip.view()
	-- the pulse: once every PULSE_EVERY_S while something runs (or the giant is a minute away)
	if v and v.attention and root and root.Visible then
		pulseT += dt
		if pulseT >= CFG.PULSE_EVERY_S then
			pulseT = 0
			stats.pulses += 1
			Kit.popScale(root, 1.12, 0.08, 0.12) -- a no-op under reduced motion
		end
	else
		pulseT = 0
	end
	refresh()
	if modal and modal.isOpen() then
		local sig = EventChip.rowsSignature(EventChip.rows())
		if sig ~= listSig then
			modal.refresh()
		end
	end
end

-- ---------------------------------------------------------------- API

function EventChip.owns(): boolean
	return calendarOn()
end

-- the chip's face for the gamepad chain, only while it shows
function EventChip.padFace(): GuiObject?
	if built and root and root.Visible and button then
		return button.face
	end
	return nil
end

function EventChip.snapshot()
	local v = EventChip.view()
	return {
		built = built,
		view = v,
		root = root,
		face = button and button.face,
		label = label,
		icon = icon,
		badge = badge,
		won = wonIcon,
		visible = root ~= nil and root.Visible,
		mode = lastMode,
		text = lastText,
		seen = seen,
		listOpen = EventChip.isOpen(),
		modal = modal,
		stats = stats,
		state = state,
	}
end

function EventChip.markSeenLocal(v: boolean)
	seen = v
end

function EventChip.destroy()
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
	if seenConn then
		seenConn:Disconnect()
		seenConn = nil
	end
	if modal and modal.isOpen() then
		modal.close()
	end
	modal = nil
	destroyChip()
	built, slot = false, nil
	acc, pulseT, listSig = 0, 0, nil
end

-- Builds into the HUD's event slot. opts.manual = true: no Heartbeat (a check drives tick). Keeps the state and the seen mark.
function EventChip.build(opts)
	local keepState, keepSeen = state, seen
	EventChip.destroy()
	state, seen = keepState, keepSeen
	slot = Hud.eventSlot()
	if not slot then
		return false
	end
	built = true
	manual = opts ~= nil and opts.manual == true
	if not manual then
		hbConn = RunService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc >= CHIP.TICK_S then
				local d = acc
				acc = 0
				EventChip.tick(d)
			end
		end)
	end
	scaleSub = Kit.onScale(function()
		if built then
			refresh()
		end
	end)
	local parts = Hud.fight.parts()
	if parts and parts.plate then
		fightConn = parts.plate:GetPropertyChangedSignal("Visible"):Connect(function()
			if built then
				EventChip.tick(0)
			end
		end)
	end
	refresh()
	return true
end

function EventChip.start(_ctx)
	if not RunService:IsRunning() then
		return
	end
	EventChip.build()
	local function listen(family: string, name: string, fn)
		task.spawn(function()
			local ok, r = pcall(Net.get, family, name)
			if ok and r then
				r.OnClientEvent:Connect(fn)
			end
		end)
	end
	listen("Events", "State", EventChip.onState)
	listen("Profile", "Changed", function(p)
		if typeof(p) == "table" and typeof(p.flags) == "table" and p.flags[CFG.SEEN_FLAG] == true then
			seen = true
			sentSeen = true
			if built then
				refresh()
			end
		end
	end)
end

return EventChip
