--!nonstrict
-- Ui/MeterBar (M7 W2, gui-designer A; spec requirements/roadmap/m7-spec.md section 5; contract requirements/m7-contract.md sections 4 and 7).
-- The Server Huss Meter's bar. Flag HUSS_METER (Features.client; off = nothing is built; Systems/Meter creates no ReplicatedStorage.HussMeter either).
--   Reads:   ReplicatedStorage.HussMeter attributes Count, Target, RestUntil (server time; 0 = filling), FilledAt (server time of the last fill). Sends nothing:
--            the server counts the releases (Punch.onPaid), the client only draws what it was told.
--   Where:   a thin bar under the top strip (the chips of the HUD's top slot), centred, shown while the player stands at a bag or on their plot and
--            hidden in a fight, in the tutorial, while a banner / notice / zone card holds the slot and while a toast is up (a toast drops into
--            the bar's row). The power2x icon, then the bar with "120 / 300" (and the words HUSS METER when they fit).
--   Moves:   at most once a second (Config.Meter.PUBLISH_S): the server publishes at that rate and the bar applies the latest value no sooner than
--            that after the last one, with a short fill tween.
--   States:  filling (plate blue); near (>= Config.Meter.NEAR_FRAC: alarm orange, "ALMOST!", a gentle punch every few seconds); full (green, "FULL! 2x POWER",
--            FULL_HOLD_S, the sound moment "meterFull"); resting (grey, "RESTING 9:12" from RestUntil, the sound moment "meterRest" once as it starts).
--   The hub tube is Controllers/MeterTube (builder). Sounds are moments (Kit.emitSound: meterNear, meterFull, meterRest); "meterTick" belongs to the
--   player's own releases, which Controllers/Audio hears; this module never plays it.
-- Display only; words Names.ui.meter, colours Tokens names, numbers Config.Meter. API for checks: build(opts), destroy(), tick(dt), view(), snapshot(),
--   _on (flag override), _state (replaces the attributes: { Count, Target, RestUntil, FilledAt }), _now (server clock), _bag (override "at a bag or plot"),
--   _tutorial / _fight / _toast (guard overrides), _reduced.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local EventBanner = require(script.Parent.EventBanner)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared:WaitForChild("Skin"))
local Config = require(Shared:WaitForChild("Config"))
local C, TY, N = Skin.Tokens.colors, Skin.Tokens.type, Skin.Names

local MeterBar = { AUTO_START = true }
MeterBar._on = nil
MeterBar._state = nil
MeterBar._now = nil
MeterBar._bag = nil
MeterBar._tutorial = nil
MeterBar._fight = nil
MeterBar._toast = nil
MeterBar._reduced = nil

local CFG = Config.Meter
-- design px (874 x 402 frame): layout, not tuning. FULL_HOLD_S: how long the full callout shows; NEAR_PUNCH_S: the near state's gentle punch.
local L = { H = 24, ICON = 22, MAX_W = 270, MIN_W = 120, GAP = 4, PAD = 4, TICK_S = 0.25, FULL_HOLD_S = 3, NEAR_PUNCH_S = 3.5, PLOT_EVERY_S = 1 }

local built = false
local manual = false
local root, icon, bar = nil, nil, nil
local hbConn, scaleSub = nil, nil
local acc = 0
local shown = { count = 0, target = 1, restUntil = 0, filledAt = 0 } -- what the bar draws now (changes at most once per PUBLISH_S)
local appliedAt = -math.huge
local seenFilledAt = nil
local fullUntil = nil
local nearSounded, restSounded = false, false
local nearPunchT = 0
local lastText, lastMode = nil, nil
local plot, plotAt = nil, -math.huge
local stats = { applied = 0, fulls = 0, rests = 0, nears = 0 }

local function flagOn(): boolean
	if MeterBar._on ~= nil then
		return MeterBar._on == true
	end
	return Config.Features.client("HUSS_METER")
end

local function serverNow(): number
	return if MeterBar._now then MeterBar._now() else workspace:GetServerTimeNow()
end

local function clock(): number
	return os.clock()
end

local function reduced(): boolean
	if MeterBar._reduced ~= nil then
		return MeterBar._reduced == true
	end
	return Kit.reduced()
end

local function fill(text: string, vals): string
	return (string.gsub(text, "{(%w+)}", function(k)
		local v = vals and vals[k]
		return if v == nil then "" else tostring(v)
	end))
end

-- ---------------------------------------------------------------- what the server said

local function folder(): Instance?
	return ReplicatedStorage:FindFirstChild("HussMeter")
end

local function readState()
	if MeterBar._state then
		return MeterBar._state
	end
	local f = folder()
	if not f then
		return nil
	end
	return { Count = f:GetAttribute("Count"), Target = f:GetAttribute("Target"), RestUntil = f:GetAttribute("RestUntil"), FilledAt = f:GetAttribute("FilledAt") }
end

local function num(v, default: number): number
	return if typeof(v) == "number" and v == v then v else default
end

-- ---------------------------------------------------------------- where the player is

local function tutorialHolds(): boolean
	if MeterBar._tutorial ~= nil then
		return MeterBar._tutorial == true
	end
	return Hud.tutorialHolds()
end

local function fightActive(): boolean
	if MeterBar._fight ~= nil then
		return MeterBar._fight == true
	end
	return Hud.fightShowing()
end

local function toastUp(): boolean
	if MeterBar._toast ~= nil then
		return MeterBar._toast == true
	end
	local okT, Toasts = pcall(function()
		return require(script.Parent.Toasts)
	end)
	local holder = okT and Toasts and type(Toasts.instance) == "function" and Toasts.instance()
	if holder then
		for _, c in ipairs(holder:GetChildren()) do
			if c:IsA("GuiObject") and c.Visible then
				return true
			end
		end
	end
	return false
end

-- at the own bag pad (the Huss button's "bag" job) or inside the own plot's footprint
local function atBagOrPlot(): boolean
	if MeterBar._bag ~= nil then
		return MeterBar._bag == true
	end
	local okC, Hold = pcall(function()
		return require(script.Parent.Parent.Controllers.Hold)
	end)
	if okC and Hold and type(Hold.onBagPad) == "function" and Hold.onBagPad() then
		return true
	end
	local lp = Players.LocalPlayer
	local char = lp and lp.Character
	local rootPart = char and char:FindFirstChild("HumanoidRootPart")
	if not rootPart then
		return false
	end
	if clock() - plotAt >= L.PLOT_EVERY_S then
		plotAt = clock()
		plot = nil
		local plots = workspace:FindFirstChild("Plots") -- stream-ok: re-read every second until found
		if plots then
			for _, p in ipairs(plots:GetChildren()) do
				if p:GetAttribute("OwnerUserId") == lp.UserId then
					plot = p
					break
				end
			end
		end
	end
	if plot and plot.Parent and plot:IsA("Model") then
		local cf, size = plot:GetBoundingBox()
		local rel = cf:PointToObjectSpace(rootPart.Position)
		return math.abs(rel.X) <= size.X / 2 and math.abs(rel.Z) <= size.Z / 2
	end
	return false
end

-- ---------------------------------------------------------------- the view

-- view(): nil (hide) or { mode = "fill" | "near" | "full" | "rest", frac, text, short, fill, left? }
function MeterBar.view()
	if not flagOn() then
		return nil
	end
	local count, target = shown.count, math.max(shown.target, 1)
	local w = N.ui.meter
	local now = serverNow()
	if fullUntil and clock() < fullUntil then
		-- the callout first: the server starts the rest in the same breath as the fill, so the rest would otherwise hide it
		return { mode = "full", frac = 1, text = w.full, short = w.full, fill = C.cashGreen }
	end
	if shown.restUntil > now then
		local left = shown.restUntil - now
		local s = math.ceil(left - 1e-6)
		local t = fill(w.rest, { time = fill(w.fmtMS, { m = s // 60, s = ("%02d"):format(s % 60) }) })
		return { mode = "rest", frac = math.clamp(left / math.max(CFG.REST_S, 1), 0, 1), text = t, short = t, fill = C.disabledGrey, left = left }
	end
	local frac = math.clamp(count / target, 0, 1)
	local counts = fill(w.count, { n = Kit.commas(math.floor(count)), max = Kit.commas(math.floor(target)) })
	if frac >= CFG.NEAR_FRAC then
		return { mode = "near", frac = frac, text = fill(w.near, { n = Kit.commas(math.floor(count)), max = Kit.commas(math.floor(target)) }), short = counts, fill = C.alarmOrange }
	end
	return { mode = "fill", frac = frac, text = w.title .. " " .. counts, short = counts, fill = C.plateBlue }
end

-- ---------------------------------------------------------------- applying the server's numbers (at most once per PUBLISH_S)

local function apply(st)
	shown.count = num(st.Count, shown.count)
	shown.target = math.max(1, num(st.Target, shown.target))
	shown.restUntil = num(st.RestUntil, 0)
	local filled = num(st.FilledAt, 0)
	if seenFilledAt == nil then
		seenFilledAt = filled -- the fill that was already there at join is not a callout
	elseif filled > seenFilledAt then
		seenFilledAt = filled
		stats.fulls += 1
		fullUntil = clock() + L.FULL_HOLD_S
		Kit.emitSound("meterFull", root)
		if root and root.Visible and not reduced() then
			Kit.popScale(root, 1.15, 0.08, 0.14)
		end
	end
	shown.filledAt = filled
	appliedAt = clock()
	stats.applied += 1
end

local function sync(force: boolean?)
	local st = readState()
	if not st then
		return
	end
	local changed = num(st.Count, 0) ~= shown.count or num(st.Target, 1) ~= shown.target or num(st.RestUntil, 0) ~= shown.restUntil or num(st.FilledAt, 0) ~= shown.filledAt
	if seenFilledAt == nil then
		apply(st) -- the first read: no wait
		return
	end
	if changed and (force or clock() - appliedAt >= (CFG.PUBLISH_S or 1)) then
		apply(st)
	end
end

-- ---------------------------------------------------------------- the bar

local function destroyBar()
	if root then
		root:Destroy()
	end
	root, icon, bar = nil, nil, nil
	lastText, lastMode = nil, nil
end

local function buildBar()
	if root then
		return
	end
	local hroot = Hud.root()
	if not hroot then
		return
	end
	root = Instance.new("Frame")
	root.Name = "HussMeterBar"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0)
	root.Size = UDim2.fromOffset(L.MIN_W, L.H)
	root.ZIndex = 40
	root.Visible = false
	root.Parent = hroot
	icon = Kit.Icon(root, "power2x", { name = "Icon", size = L.ICON, position = UDim2.fromOffset(0, (L.H - L.ICON) / 2) })
	icon.ZIndex = 41
	bar = Kit.ProgressBar(root, { name = "Meter", size = UDim2.fromOffset(L.MIN_W - L.ICON - L.GAP, L.H), position = UDim2.fromOffset(L.ICON + L.GAP, 0), value = 0, text = "", textSize = TY.small, fill = C.plateBlue })
	bar.frame.ZIndex = 41
	bar.bar.ZIndex = 42
	bar.label.ZIndex = 43
end

local function rectOf(o: GuiObject?)
	local r, s = Hud.root(), Kit.scale()
	if not (r and o and o.AbsoluteSize.X > 0) then
		return nil
	end
	local p, a = o.AbsolutePosition - r.AbsolutePosition, o.AbsoluteSize
	return { x0 = p.X / s, y0 = p.Y / s, x1 = (p.X + a.X) / s, y1 = (p.Y + a.Y) / s }
end

-- the lowest bottom of the chips the slot holds now (design px in the HUD root), or the slot's own top when it holds none
local function chipsBottom(slotRect)
	local bottom = slotRect.y0
	local function look(inst: GuiObject?)
		if inst and inst.Visible then
			local rc = rectOf(inst)
			if rc then
				bottom = math.max(bottom, rc.y1)
			end
		end
	end
	local slot = Hud.eventSlot()
	if slot then
		for _, ch in ipairs(slot:GetChildren()) do
			if ch:IsA("GuiObject") and (ch.Name == "CalendarChip" or ch.Name == "ZoneGoalChip") then
				look(ch)
			end
		end
	end
	return bottom
end

local function textWidth(text: string): number
	return math.ceil(Kit.measure(text, TY.small, 600, false).X)
end

local function refresh()
	if not built then
		return
	end
	if root and not root.Parent then
		destroyBar() -- the HUD was rebuilt under it
	end
	local v = MeterBar.view()
	local slot = Hud.eventSlot()
	local have = folder() ~= nil or MeterBar._state ~= nil -- Systems/Meter makes the folder only while its flag is on
	local show = v ~= nil and have and slot ~= nil and not fightActive() and not tutorialHolds() and atBagOrPlot() and EventBanner.slotFree() and not toastUp()
	if not show then
		if root then
			root.Visible = false
		end
		return
	end
	buildBar()
	if not root then
		return
	end
	local sr = rectOf(slot)
	if not sr then
		return
	end
	local pad = L.ICON + L.GAP + 2 * L.PAD
	local wFull = math.clamp(pad + textWidth(v.text), L.MIN_W, L.MAX_W)
	local wShort = math.clamp(pad + textWidth(v.short), L.MIN_W, L.MAX_W)
	local cw, dx = EventBanner.chipSpot(wFull, L.H, 0)
	local text = v.text
	if cw < wFull then
		cw, dx = EventBanner.chipSpot(wShort, L.H, 0)
		text = v.short
	end
	local mid = (sr.x0 + sr.x1) / 2
	local y = chipsBottom(sr) + (if chipsBottom(sr) > sr.y0 then L.GAP else 0)
	root.Size = UDim2.fromOffset(cw, L.H)
	root.Position = UDim2.fromOffset(mid + dx, y)
	bar.frame.Size = UDim2.fromOffset(cw - L.ICON - L.GAP, L.H)
	if bar.bar.BackgroundColor3 ~= v.fill then
		bar.bar.BackgroundColor3 = v.fill
	end
	local animate = not reduced() and lastMode == v.mode
	bar.set(v.frac, text, animate)
	local was = root.Visible
	root.Visible = true
	if not was and not reduced() then
		Kit.popScale(root, 1.05, 0.06, 0.1)
	end
	-- the sound moments: once as the state begins
	if v.mode == "near" and not nearSounded then
		nearSounded = true
		stats.nears += 1
		Kit.emitSound("meterNear", root)
	elseif v.mode ~= "near" then
		nearSounded = false
	end
	if v.mode == "rest" and not restSounded then
		restSounded = true
		stats.rests += 1
		Kit.emitSound("meterRest", root)
	elseif v.mode ~= "rest" then
		restSounded = false
	end
	if v.mode == "near" and not reduced() and clock() - nearPunchT >= L.NEAR_PUNCH_S then
		nearPunchT = clock()
		Kit.popScale(root, 1.06, 0.1, 0.16)
	end
	lastText, lastMode = text, v.mode
	root:SetAttribute("Mode", v.mode)
end

function MeterBar.tick(_dt: number?)
	if not built then
		return
	end
	if flagOn() then
		sync(false)
	end
	if fullUntil and clock() >= fullUntil then
		fullUntil = nil
	end
	refresh()
end

-- ---------------------------------------------------------------- API

function MeterBar.snapshot()
	return {
		built = built,
		view = MeterBar.view(),
		root = root,
		bar = bar,
		icon = icon,
		visible = root ~= nil and root.Visible,
		mode = lastMode,
		text = lastText,
		shown = shown,
		stats = stats,
	}
end

function MeterBar.destroy()
	if hbConn then
		hbConn:Disconnect()
		hbConn = nil
	end
	if scaleSub then
		scaleSub.Disconnect()
		scaleSub = nil
	end
	destroyBar()
	built = false
	acc = 0
	fullUntil, seenFilledAt = nil, nil
	nearSounded, restSounded = false, false
	shown = { count = 0, target = 1, restUntil = 0, filledAt = 0 }
	appliedAt = -math.huge
end

-- Builds when the HUD exists. opts.manual = true: no Heartbeat (a check drives tick).
function MeterBar.build(opts)
	MeterBar.destroy()
	if not Hud.root() then
		return false
	end
	built = true
	manual = opts ~= nil and opts.manual == true
	if not manual then
		hbConn = RunService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc >= L.TICK_S then
				local d = acc
				acc = 0
				MeterBar.tick(d)
			end
		end)
	end
	scaleSub = Kit.onScale(function()
		if built then
			refresh()
		end
	end)
	refresh()
	return true
end

function MeterBar.start(_ctx)
	if not RunService:IsRunning() then
		return
	end
	MeterBar.build()
end

return MeterBar
