--!nonstrict
-- Controllers/MeterTube (M7 W2, builder-m7w2, 2026-12-02): the hub's stud tube that fills with the Server Huss Meter (spec m7-spec.md section 5; contract
-- m7-contract.md section 4, 5). Display only: it reads ReplicatedStorage.HussMeter (Configuration, attributes Count, Target, RestUntil, FilledAt; created by
-- Systems/Meter while the flag HUSS_METER is on) and draws; it sends nothing and decides nothing.
-- The model is studio/BuildMeterTube.lua's: tag HFB_MeterTube, attributes TubeHeight (studs, Config.Meter.TUBE_HEIGHT), FillBottomY; children Fill (6 x 6,
-- the part this module resizes), Beacon (Neon), Sign (the face the count is drawn on) and the rest, which never change. It exists in Workspace only while the
-- flag is on (Systems/FlagWorld), so with the flag off there is nothing to find and nothing is drawn.
--   * Fill height = round(fraction x TubeHeight) whole studs (the stud grid: a 2-stud brick is two steps); at 0 the fill is hidden. It follows the server's
--     Count / Target with a short ease, so a bag release lifts it a step rather than jumping.
--   * Full (a new FilledAt): the fill shows full and the beacon flashes three times; then, while RestUntil is in the future, the tube drains over 2 s (1 s
--     after the fill) and rests empty (the sign counts the rest down as m:ss, numbers only: no word is drawn). Joining mid-rest shows the drained tube.
--   * Near (fraction >= Config.Meter.NEAR_FRAC, filling): the whole tube shakes a little (0.2 stud, 25 Hz); off under Reduced motion (Feel.options) and at
--     FxQuality 0 (BossFx.level), like Controllers/Sway. The beacon glows steadier near the top.
--   * The count is a SurfaceGui on the Sign: sized in studs (PixelsPerStud), NOT a BillboardGui, so it shrinks with distance like the world (the manager's rule).
--   * Streaming-safe: tubes arrive and leave with the tag signals. One Heartbeat connection at 20 Hz that does nothing while no tube is within RANGE studs
--     of the camera (the hub is 412 wide; the tube is a landmark, not a HUD).
-- API: start(ctx) (AUTO_START); count() -> tracked tubes; fraction(state, now) -> 0..1 (pure, for checks); fillStuds(f, height) -> whole studs.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Skin = require(Shared:WaitForChild("Skin"))
local Kit = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("Kit"))

local MeterTube = { AUTO_START = true }

local TAG = "HFB_MeterTube"
local FOLDER = "HussMeter"
local HZ = 20
local RANGE = 320 -- studs from the camera: farther tubes are left alone
local HOLD_S, DRAIN_S = 1, 2 -- full shown for 1 s after the fill, then drained over 2 s
local EASE = 7 -- per second, the displayed fraction toward the server's
local SHAKE_STUDS, SHAKE_HZ = 0.2, 25
local FLASH_S = 1.2
local PPS = 40 -- canvas pixels per stud: the 8 x 3 stud sign is 320 x 120

local C = Skin.Tokens.colors

type Rec = {
	model: Model,
	fill: BasePart,
	beacon: BasePart?,
	label: TextLabel?,
	height: number,
	bottom: number,
	home: CFrame, -- the model's pivot as built
	fillX: number,
	fillZ: number,
	disp: number, -- displayed fraction
	shown: number, -- whole studs currently drawn (-1 = never)
	text: string,
	flashT: number, -- os.clock() of the last full, 0 = none
	lastFilled: number?,
	shaking: boolean,
	beaconColor: Color3,
}
local tubes: { [Model]: Rec } = {}
local acc = 0
local feelMod, fxMod = nil, nil

-- ------------------------------------------------------------------------------------------------ pure helpers
function MeterTube.fillStuds(f: number, height: number): number
	return math.floor(math.clamp(f, 0, 1) * height + 0.5)
end

-- The fraction the tube should show: s = { count, target, restUntil, filledAt }, now = server time.
function MeterTube.fraction(s, now: number): number
	if s.restUntil ~= nil and s.restUntil > now then
		local e = now - (s.filledAt or 0)
		if e < HOLD_S then
			return 1
		end
		return math.clamp(1 - (e - HOLD_S) / DRAIN_S, 0, 1)
	end
	if not s.target or s.target <= 0 then
		return 0
	end
	return math.clamp((s.count or 0) / s.target, 0, 1)
end

-- ------------------------------------------------------------------------------------------------ options (like Controllers/Sway)
local function sibling(name)
	local m = script.Parent:FindFirstChild(name)
	if not m then
		return nil
	end
	local ok, mod = pcall(require, m)
	return if ok and type(mod) == "table" then mod else nil
end

local function motionOk(): boolean
	if feelMod == nil then
		feelMod = sibling("Feel") or false
	end
	if fxMod == nil then
		fxMod = sibling("BossFx") or false
	end
	if feelMod and type(feelMod.options) == "function" then
		local ok, o = pcall(feelMod.options)
		if ok and type(o) == "table" and o.reducedMotion then
			return false
		end
	end
	if fxMod and type(fxMod.level) == "function" then
		local ok, lv = pcall(fxMod.level)
		if ok and lv == 0 then
			return false
		end
	end
	return true
end

-- ------------------------------------------------------------------------------------------------ tubes
local function makeLabel(sign: BasePart): TextLabel
	local old = sign:FindFirstChild("MeterGui")
	if old then
		old:Destroy()
	end
	local g = Instance.new("SurfaceGui")
	g.Name = "MeterGui"
	g.Face = Enum.NormalId.Back -- the sign's +Z face looks at the start line
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = PPS
	g.LightInfluence = 0
	g.AlwaysOnTop = false
	g.ResetOnSpawn = false
	g.Parent = sign
	local l = Instance.new("TextLabel")
	l.Name = "Count"
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.FontFace = Kit.Font()
	l.TextColor3 = C.white
	l.TextScaled = true
	l.RichText = false
	l.Text = ""
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 12)
	pad.PaddingBottom = UDim.new(0, 12)
	pad.Parent = l
	local lim = Instance.new("UITextSizeConstraint")
	lim.MaxTextSize = 3 * PPS - 24
	lim.Parent = l
	l.Parent = g
	return l
end

local function add(m: Instance)
	if not m:IsA("Model") or tubes[m] then
		return
	end
	local fill, beacon, sign = m:FindFirstChild("Fill"), m:FindFirstChild("Beacon"), m:FindFirstChild("Sign")
	if not (fill and fill:IsA("BasePart")) then
		return
	end
	local h = m:GetAttribute("TubeHeight")
	local height = if type(h) == "number" and h >= 2 then h else Config.Meter.TUBE_HEIGHT
	local b = m:GetAttribute("FillBottomY")
	local rec: Rec = {
		model = m,
		fill = fill,
		beacon = if beacon and beacon:IsA("BasePart") then beacon else nil,
		label = if sign and sign:IsA("BasePart") then makeLabel(sign) else nil,
		height = height,
		bottom = if type(b) == "number" then b else fill.Position.Y - fill.Size.Y / 2,
		home = m:GetPivot(),
		fillX = fill.Position.X,
		fillZ = fill.Position.Z,
		disp = 0,
		shown = -1,
		text = "",
		flashT = 0,
		lastFilled = nil,
		shaking = false,
		beaconColor = if beacon and beacon:IsA("BasePart") then beacon.Color else C.shopGold,
	}
	fill.CanCollide, fill.CanQuery, fill.CanTouch = false, false, false
	tubes[m] = rec
end

local function remove(m: Instance)
	tubes[m :: Model] = nil
end

local function readState()
	local f = ReplicatedStorage:FindFirstChild(FOLDER)
	if not f then
		return nil
	end
	local function n(k)
		local v = f:GetAttribute(k)
		return if type(v) == "number" then v else nil
	end
	return { count = n("Count") or 0, target = n("Target") or 0, restUntil = n("RestUntil") or 0, filledAt = n("FilledAt") or 0 }
end

local function draw(r: Rec, f: number, now: number, s)
	-- the fill, whole studs
	local studs = MeterTube.fillStuds(r.disp, r.height)
	if studs ~= r.shown or r.shaking then
		r.shown = studs
		if studs <= 0 then
			r.fill.Transparency = 1
		else
			r.fill.Transparency = 0
			r.fill.Size = Vector3.new(r.fill.Size.X, studs, r.fill.Size.Z)
		end
	end
	-- the beacon: three flashes after a fill, brighter near the top
	if r.beacon then
		local since = os.clock() - r.flashT
		if r.flashT > 0 and since < FLASH_S then
			r.beacon.Transparency = if math.floor(since / (FLASH_S / 6)) % 2 == 0 then 0 else 0.7
		else
			r.beacon.Transparency = if f >= Config.Meter.NEAR_FRAC then 0 elseif f > 0 then 0.25 else 0.55
		end
	end
	-- the count
	if r.label and s then
		local txt
		if s.restUntil > now then
			local left = math.max(0, math.ceil(s.restUntil - now))
			txt = ("%d:%02d"):format(left // 60, left % 60)
		else
			txt = ("%d / %d"):format(math.floor(s.count), math.floor(s.target))
		end
		if txt ~= r.text then
			r.text = txt
			r.label.Text = txt
		end
	end
end

local function step(_dt: number)
	acc += _dt
	if acc < 1 / HZ then
		return
	end
	local dt = acc
	acc = 0
	local cam = workspace.CurrentCamera
	if not cam or next(tubes) == nil then
		return
	end
	local s = readState()
	local now = workspace:GetServerTimeNow()
	local motion = motionOk()
	local t = os.clock()
	for m, r in pairs(tubes) do
		if m.Parent == nil then
			tubes[m] = nil
		elseif (r.home.Position - cam.CFrame.Position).Magnitude <= RANGE then
			local target = if s then MeterTube.fraction(s, now) else 0
			local resting = s ~= nil and s.restUntil > now
			if s and r.lastFilled ~= nil and s.filledAt ~= r.lastFilled and s.filledAt > 0 and resting then
				r.flashT = os.clock()
			end
			if s then
				r.lastFilled = s.filledAt
			end
			if resting then
				r.disp = target -- the 1 s hold and 2 s drain are the clock's, not eased
			else
				r.disp += (target - r.disp) * math.min(1, dt * EASE)
				if math.abs(target - r.disp) < 0.002 then
					r.disp = target
				end
			end
			local near = motion and s ~= nil and not resting and target >= Config.Meter.NEAR_FRAC and target < 1
			local dx = if near then SHAKE_STUDS * math.sin(t * SHAKE_HZ * 2 * math.pi) else 0
			if near or r.shaking then
				r.model:PivotTo(r.home * CFrame.new(dx, 0, 0))
				r.shaking = near
			end
			local studs = MeterTube.fillStuds(r.disp, r.height)
			if studs > 0 then
				r.fill.CFrame = CFrame.new(r.fillX + dx, r.bottom + studs / 2, r.fillZ)
			end
			draw(r, target, now, s)
		end
	end
end

function MeterTube.count(): number
	local n = 0
	for _ in pairs(tubes) do
		n += 1
	end
	return n
end

local started = false
function MeterTube.start(_ctx)
	if started then
		return
	end
	started = true
	for _, m in ipairs(CollectionService:GetTagged(TAG)) do
		add(m)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)
	RunService.Heartbeat:Connect(step)
end

return MeterTube
