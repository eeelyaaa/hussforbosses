--!nonstrict
-- Ui/HussBar: the hold bar beside the Huss button (M3-05; m3-release-huss-numbers.md section 2, m3-contract.md section I).
-- A view: it draws what it is told. The one thing it reads is a clock for the fill (default workspace:GetServerTimeNow(), because
-- a hold's startAt is server time and may lie in the future, queued behind a burst); a check swaps it with setClock.
--   HussBar.build(holder)          made by HussButton.build, a child of the button's holder (moves with it)
--   HussBar.layout(H)              re-place beside a button of diameter H (design px); called by HussButton's layout
--   HussBar.setLive(bool)          the bar is drawn in the bag and fight modes only
--   HussBar.setZone(zone)          the idle bar: draws the zone bands, no fill. zone = { T, w3, w2, barEnd, centre } in SECONDS
--   HussBar.holdStart(startAt, zone)   the fill runs once, linearly, from startAt to zone.barEnd; the bands snap to zone.
--                                  (a table in the first place is read as (zone, startAt): contract I writes it that way)
--   HussBar.holdEnd(grade, how)    the fill stops where the release landed, a mark shows it, then it drops back. how 'over' flashes the top
--   HussBar.cancel()               drop the fill at once (a fight started, the hold was refused)
--   HussBar.progress()             fill share 0..1 (nil when no hold is open)
--   HussBar.setWindup(info?)       M5-F-3 (P3, the boss winds up): info = FightEvents' windup info (needs strikeAt, server time); nil clears.
--                                  The bar widens, its outline turns band.brutal, a red STRIKE LINE shows the fill the bar will have at
--                                  strikeAt if held from now (a hold in progress: from its start), and everything above that line is tinted
--                                  red (too late: still holding there when the boss strikes = a hit). Letting go anywhere below the line
--                                  counters; a release in the yellow band below the line is a perfect counter. Always drawn, with or
--                                  without reduced motion (it is data, not decoration).
--   HussBar.windupShare()          the strike line's share 0..1 (nil when no wind-up or past the strike): for the checks
-- Shape (the manager's words: "a bar"): a vertical track left of the button (the right thumb keeps the space above for PERFECT),
-- bottom edge level with the button's bottom, barLengthPx tall (never under 180 design px: the perfect band stays 9 px at the floor).
-- The perfect zone is flash yellow with a 2 px ink centre line, the near-miss zone a darker flash yellow around it, the fill white
-- with a leading edge that is wider than the track. All colours are kit tokens; the near band is Kit.shade of flash yellow.
-- The fill is not drawn for the first Config.Punch.BAR_SHOW_S of a hold, so a tap never flashes a bar.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared:WaitForChild("Skin"))
local Config = require(Shared:WaitForChild("Config"))
local C, U = Skin.Tokens.colors, Skin.Tokens.ui
local BonusChips = require(script.Parent.BonusChips)

local HussBar = {}
local S = nil

local function clock(): number
	return S.clock and S.clock() or workspace:GetServerTimeNow()
end

local function frame(parent: Instance, name: string, color: Color3, z: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.ZIndex = z
	f.Parent = parent
	return f
end

local function stroke(f: Frame, thick: number): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = C.ink
	s.Thickness = thick
	s.Parent = f
	return s
end

local WIDEN_PX = 12 -- the bar is this much wider while the boss winds up (centre fixed, into the gap beside the button)
local WINDUP_STROKE_PX = 3

-- A share 0..1 from the bottom of the track as a vertical scale position from the top.
local function topScale(share: number): number
	return 1 - share
end

local function paintZone()
	local z = S.zone
	local has = z ~= nil and z.barEnd ~= nil and z.barEnd > 0
	S.near.Visible, S.perfect.Visible, S.centreLine.Visible = has, has, has
	if not has then
		for _, f in ipairs({ S.zenHi, S.zenLo, S.tickHi, S.tickLo }) do
			f.Visible = false
		end
		return
	end
	local c, w3, w2 = z.centre / z.barEnd, z.w3 / z.barEnd, z.w2 / z.barEnd
	local function band(f: Frame, w: number)
		local lo, hi = math.clamp(c - w, 0, 1), math.clamp(c + w, 0, 1)
		f.Position = UDim2.fromScale(0, topScale(hi))
		f.Size = UDim2.fromScale(1, hi - lo)
	end
	band(S.near, w2)
	band(S.perfect, w3)
	S.centreLine.Position = UDim2.new(0, 0, topScale(math.clamp(c, 0, 1)), -1)
	-- M7 W2 (m7-spec 7.3, flag PET_PROMPTS): a Zen Panda owner sees where the Perfect zone would end without the pet: a tick on each edge of
	-- the zone it would have had, and the extra width in a lighter shade. Display only (the zone itself is the server's, already widened).
	local mult = BonusChips.benefit("pet_focus", "zone", "mult")
	-- REMOVED by the manager, 2026-12-02 ("no we want to remove those"): the ticks and the lighter extra never show. The pieces stay hidden.
	local zen = false and mult ~= nil and mult > 1 and BonusChips.active("pet_focus")
	for _, f in ipairs({ S.zenHi, S.zenLo, S.tickHi, S.tickLo }) do
		f.Visible = zen
	end
	if zen then
		local base = w3 / mult
		local function extra(f: Frame, a: number, b: number)
			local lo, hi = math.clamp(math.min(a, b), 0, 1), math.clamp(math.max(a, b), 0, 1)
			f.Position = UDim2.fromScale(0, topScale(hi))
			f.Size = UDim2.fromScale(1, math.max(hi - lo, 0))
		end
		extra(S.zenHi, c + base, c + w3)
		extra(S.zenLo, c - w3, c - base)
		S.tickHi.Position = UDim2.new(0.5, 0, topScale(math.clamp(c + base, 0, 1)), 0)
		S.tickLo.Position = UDim2.new(0.5, 0, topScale(math.clamp(c - base, 0, 1)), 0)
	end
end

local function paintFill(p: number?, shown: boolean)
	S.fill.Visible = shown and p ~= nil
	S.edge.Visible = shown and p ~= nil
	if p == nil then
		return
	end
	S.fill.Size = UDim2.fromScale(1, p)
	S.edge.Position = UDim2.new(0.5, 0, topScale(p), 0)
end

local function stopLoop()
	if S.conn then
		S.conn:Disconnect()
		S.conn = nil
	end
end

local function reset()
	S.gen += 1
	stopLoop()
	S.holding, S.p, S.startAt = false, nil, nil
	S.fill.BackgroundColor3 = C.white
	paintFill(nil, false)
end

local function step()
	if not S.holding then
		return
	end
	local h = clock() - S.startAt
	local barEnd = S.zone and S.zone.barEnd or 1
	local p = math.clamp(h / barEnd, 0, 1)
	S.p = p
	paintFill(p, h >= (Config.Punch.BAR_SHOW_S or 0.1))
	-- a hold nobody ended (the controller sends the release at barEnd): drop the bar rather than leave it full
	if h > barEnd + 0.6 then
		reset()
	end
end

-- One fill update now (the loop calls it every frame; checks call it with a controlled clock).
function HussBar.update()
	if S then
		step()
		HussBar.updateStrike()
	end
end

-- The strike line's share of the track (0 bottom .. 1 top) = the fill at strikeAt: a hold in progress runs from its start, an idle bar from now
-- (a press this instant). nil when no wind-up, no zone, or the strike has gone by.
function HussBar.windupShare(): number?
	local w = S and S.windup
	local barEnd = S and S.zone and S.zone.barEnd
	if not w or not barEnd or barEnd <= 0 or type(w.strikeAt) ~= "number" then
		return nil
	end
	local from = S.holding and S.startAt or clock()
	local share = (w.strikeAt - from) / barEnd
	if share <= 0 then
		return nil
	end
	return math.min(share, 1)
end

function HussBar.updateStrike()
	if not S or not S.windup then
		return
	end
	local share = HussBar.windupShare()
	S.strike.Visible = share ~= nil
	S.danger.Visible = share ~= nil and share < 0.999
	if share == nil then
		return
	end
	S.strike.Position = UDim2.fromScale(0.5, topScale(share))
	S.danger.Position = UDim2.fromScale(0, 0)
	S.danger.Size = UDim2.fromScale(1, topScale(share))
end

local function stopWindupLoop()
	if S.windupConn then
		S.windupConn:Disconnect()
		S.windupConn = nil
	end
end

function HussBar.setWindup(info)
	if not S then
		return
	end
	stopWindupLoop()
	S.windup = type(info) == "table" and info or nil
	local on = S.windup ~= nil
	S.trackStroke.Color = on and C.band.brutal or C.ink
	S.trackStroke.Thickness = on and WINDUP_STROKE_PX or U.wellOutlinePx
	if not on then
		S.strike.Visible, S.danger.Visible = false, false
	end
	if S.H then
		HussBar.layout(S.H)
	end
	if on then
		S.windupConn = RunService.RenderStepped:Connect(HussBar.updateStrike)
		HussBar.updateStrike()
	end
end

function HussBar.build(holder: Instance)
	HussBar.destroy()
	S = { gen = 0, holding = false }
	local root = Instance.new("Frame")
	root.Name = "HussBar"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 1)
	root.ZIndex = 2
	root.Visible = false
	root.Parent = holder
	S.root = root

	S.track = frame(root, "Track", C.pipEmpty, 2)
	S.track.Size = UDim2.fromScale(1, 1)
	S.trackStroke = stroke(S.track, U.wellOutlinePx)
	Kit.StudTile(S.track) -- UI look pass (styling only): the hold bar's track carries the stud tile
	S.fill = frame(root, "Fill", C.white, 3)
	S.fill.AnchorPoint = Vector2.new(0, 1)
	S.fill.Position = UDim2.fromScale(0, 1)
	S.fill.Size = UDim2.fromScale(1, 0)
	S.fill.Visible = false
	S.near = frame(root, "NearZone", Kit.shade(C.flashYellow, U.barNearShade), 5)
	S.perfect = frame(root, "PerfectZone", C.flashYellow, 6)
	S.centreLine = frame(root, "CentreLine", C.ink, 7)
	S.centreLine.Size = UDim2.new(1, 0, 0, 2)
	S.near.Visible, S.perfect.Visible, S.centreLine.Visible = false, false, false
	-- M7 W2 (PET_PROMPTS, Zen Panda): the extra width of the Perfect zone (lighter, over the yellow) and a tick on each edge of the zone it would
	-- have without the pet. Hidden unless the flag is on and the pet is owned (paintZone decides).
	S.zenHi = frame(root, "ZenExtraHi", C.white, 7)
	S.zenLo = frame(root, "ZenExtraLo", C.white, 7)
	S.zenHi.BackgroundTransparency, S.zenLo.BackgroundTransparency = 0.45, 0.45
	for _, nm in ipairs({ "Hi", "Lo" }) do
		local t = frame(root, "ZenTick" .. nm, C.ink, 8)
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Size = UDim2.new(1, 8, 0, 3)
		S["tick" .. nm] = t
	end
	for _, f in ipairs({ S.zenHi, S.zenLo, S.tickHi, S.tickLo }) do
		f.Visible = false
	end

	-- M5-F-3: the wind-up's "too late" tint (above the strike line, under the yellow band) and the strike line itself (over everything)
	S.danger = frame(root, "DangerZone", C.band.brutal, 4)
	S.danger.BackgroundTransparency = 0.45
	S.danger.Visible = false
	S.strike = frame(root, "StrikeLine", C.ink, 9)
	S.strike.AnchorPoint = Vector2.new(0.5, 0.5)
	S.strike.Size = UDim2.new(1, 14, 0, 6)
	S.strike.Visible = false
	local sl = frame(S.strike, "Red", C.band.brutal, 10)
	sl.Position = UDim2.fromOffset(0, 1)
	sl.Size = UDim2.new(1, 0, 1, -2) -- 4 px red with 1 px ink above and below (the 6 px frame)

	-- the leading edge / the release mark: wider than the track so it reads over the zones
	S.edge = frame(root, "Edge", C.white, 8)
	S.edge.AnchorPoint = Vector2.new(0.5, 0.5)
	S.edge.Size = UDim2.new(1, 10, 0, 6)
	stroke(S.edge, U.wellOutlinePx)
	S.edge.Visible = false
	return root
end

function HussBar.destroy()
	if not S then
		return
	end
	stopLoop()
	stopWindupLoop()
	S.root:Destroy()
	S = nil
end

function HussBar.parts()
	return S
end

function HussBar.setClock(fn)
	if S then
		S.clock = fn
	end
end

-- Place the bar beside a button of diameter H (design px): its centre barGapPx left of the button's left edge, its bottom level with the
-- button's bottom edge. The holder's centre is the button's centre.
function HussBar.layout(H: number)
	if not S then
		return
	end
	local w, len = U.barWidthPx, U.barLengthPx
	S.H = H
	S.root.Size = UDim2.fromOffset(w + (S.windup and WIDEN_PX or 0), len)
	S.root.Position = UDim2.new(0.5, -(H / 2 + U.barGapPx + w / 2), 0.5, H / 2) -- the centre never moves when the bar widens
end

function HussBar.setLive(on: boolean)
	if not S then
		return
	end
	S.root.Visible = on
	if not on then
		reset()
		HussBar.setWindup(nil)
	end
end

function HussBar.setZone(zone)
	if not S then
		return
	end
	S.zone = zone
	paintZone()
end

function HussBar.holdStart(a, b)
	if not S then
		return
	end
	local startAt, zone = a, b
	if type(a) == "table" then
		startAt, zone = b, a
	end
	if zone then
		S.zone = zone
		paintZone()
	end
	if type(startAt) ~= "number" then
		startAt = clock()
	end
	S.gen += 1
	stopLoop()
	S.holding, S.startAt, S.p = true, startAt, 0
	S.fill.BackgroundColor3 = C.white
	S.edge.BackgroundColor3 = C.white
	paintFill(0, false)
	S.conn = RunService.RenderStepped:Connect(step)
	step()
end

-- Fix 3 (M4-Q1): the perfect band flashes white and back twice (colour only: the band's size and place are the bar's zone). Display only.
HussBar.pulses = 0 -- for the check
function HussBar.pulsePerfect()
	if not S or not S.perfect.Visible then
		return false
	end
	HussBar.pulses += 1
	S.pulseGen = (S.pulseGen or 0) + 1
	local gen = S.pulseGen
	local band = S.perfect
	task.spawn(function()
		for _ = 1, 2 do
			if not S or S.pulseGen ~= gen or band.Parent == nil then
				return
			end
			Kit.tween(band, { BackgroundColor3 = C.white }, 0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			task.wait(0.12)
			if not S or S.pulseGen ~= gen or band.Parent == nil then
				break
			end
			Kit.tween(band, { BackgroundColor3 = C.flashYellow }, 0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(0.12)
		end
		if S and S.pulseGen == gen and band.Parent then
			band.BackgroundColor3 = C.flashYellow
		end
	end)
	return true
end

-- The release: freeze where it landed, mark it (flash yellow for three, white for two, grey for one), hold the mark barMarkS, then drop
-- back over barDropS. 'over' (the bar ran out) flashes the whole fill at its top instead of marking a release point.
function HussBar.holdEnd(grade: string?, how: string?, hint: boolean?)
	if not S or not S.holding then
		return
	end
	if hint == true then
		HussBar.pulsePerfect() -- the hold hint is on: every release points the eye at the target band (M4-Q1 fix 3)
	end
	step()
	stopLoop()
	S.holding = false
	S.gen += 1
	local gen = S.gen
	local p = S.p or 0
	local shown = p * (S.zone and S.zone.barEnd or 1) >= (Config.Punch.BAR_SHOW_S or 0.1)
	if not shown then
		paintFill(nil, false) -- a tap: nothing was drawn, nothing to drop
		S.p = nil
		return
	end
	local tint = if how == "over" or grade == "three" then C.flashYellow elseif grade == "two" then C.white else C.disabledGrey
	S.edge.BackgroundColor3 = tint
	if how == "over" then
		S.fill.BackgroundColor3 = C.flashYellow
	end
	task.delay(U.barMarkS, function()
		if not S or S.gen ~= gen then
			return
		end
		local drop = Kit.tween(S.fill, { Size = UDim2.fromScale(1, 0) }, U.barDropS, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Kit.tween(S.edge, { Position = UDim2.new(0.5, 0, 1, 0) }, U.barDropS, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(U.barDropS + 0.02, function()
			if S and S.gen == gen then
				reset()
			end
		end)
		return drop
	end)
end

function HussBar.cancel()
	if S then
		reset()
	end
end

function HussBar.progress(): number?
	return S and S.p or nil
end

return HussBar
