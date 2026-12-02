--!nonstrict
-- Controllers/LockedSpots: a locked base spot says how it opens (LOCKED-SPOTS, the manager 2026-12-02: asked "how do those empty spots
-- unlock?", "yea let's add that"; decisions.md "Locked base spots say how they open"). Display and asks only; the server decides.
--   * On the player's OWN plot (TEAM CALL: owner only; a visitor has no use for the words), every locked spot carries a world label:
--     spots 11 to 15 "REBIRTH n" (n = the rebirth that opens it: spot 10 + n), the Extra Spots pass's spots 16 and 17 "EXTRA SPOTS" over a
--     gold "R$ price" (gold means Robux in this UI). A label goes the moment its spot unlocks (Base.State: a rebirth, the pass bought live).
--   * The label is a Ui/WorldLabel billboard in STUDS (shrinks with distance like the world; the screen-space cap and the HUD shrink-out
--     are WorldLabel's), on the kit's clean plate: grey for a rebirth, gold for Robux. It hangs off a small client-only hit part lying on the
--     spot (the spot itself may be not drawn (16, 17) or not queryable).
--   * Tap / click (ClickDetector on the hit part) or E / gamepad X (a ProximityPrompt on it, 9 studs): EXTRA SPOTS opens the shop on the
--     Extra Spots pass card (Ui/Shop.openAt: nothing prompts until BUY); REBIRTH n opens the Rebirth screen (TEAM CALL).
--   M7 change (the manager, 2026-12-02: "only appear when the player approaches the spot ... very close, within say 5 studs"): a label is
--   hidden by default and fades in (0.15 s) while the character is within SHOW_WITHIN studs of the spot's EDGE (TEAM CALL: edge, not centre;
--   the spot is 8 x 8 so that is 9 studs from its centre on a straight approach), out when it leaves (0.5 stud of hysteresis). Hidden, the
--   tap target and the prompt are off too. Seams: LockedSpots._rootPos (a Vector3 standing in for the character), LockedSpots.step(dt).
--   Strings: Names.ui.lockedSpots (both skins). Nothing here sends a remote.
--   LockedSpots.snapshot() -> { ["plot:i"] = { kind, text, sub, w, h } }   LockedSpots.apply(p)   LockedSpots.activate(plotId, i)
--   Seams for the edit-mode check: LockedSpots._me (a user id), LockedSpots._noSpawn.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Skin = require(Shared.Skin)
local Kit = require(script.Parent.Parent.Ui.Kit)
local WorldLabel = require(script.Parent.Parent.Ui.WorldLabel)

local C = Skin.Tokens.colors
local N = Skin.Names

local LockedSpots = { AUTO_START = true }
LockedSpots._me = nil
LockedSpots._openers = nil
local W = { rebirth = { w = 5.6, h = 2.2 }, extra = { w = 6.4, h = 3.2 } } -- label size in studs (the spot is 8 x 8)
LockedSpots.SHOW_WITHIN = 5 -- studs from the spot's edge (flat); config value, one line to change
local HYST = 0.5
local FADE_S = 0.15
local LIFT = 1.6 -- studs above the spot's top
local labels = {} -- "plot:i" -> { gui, part, kind, text, sub, subLabel, prompt, click, plotId, i }
local plots = {} -- plotId -> { owner, unlocked = { [i] = bool }, extra }
local folder = nil

local function me(): number?
	return LockedSpots._me or (Players.LocalPlayer and Players.LocalPlayer.UserId)
end

local function plotModel(plotId)
	local f = workspace:FindFirstChild("Plots") -- stream-ok: looked up on every use
	return f and f:FindFirstChild("Plot" .. tostring(plotId))
end

local function words(): any
	return N.ui.lockedSpots
end

local function fill(s: string, n: number?): string
	return (string.gsub(s, "{n}", tostring(n or "")))
end

local function extraPrice(): number?
	local ok, Shop = pcall(require, script.Parent.Parent.Ui.Shop)
	if ok and type(Shop) == "table" and type(Shop.price) == "function" then
		local okP, p = pcall(Shop.price, Config.Base.EXTRA_PASS)
		if okP and type(p) == "number" then
			return p
		end
	end
	return nil
end

local function subText(): string
	local p = extraPrice()
	return if p then fill(words().robuxPrice, p) else words().robux
end

local function isExtra(i: number): boolean
	return table.find(Config.Base.EXTRA_SPOTS, i) ~= nil
end

local function kindOf(i: number): string?
	if isExtra(i) then
		return "extra"
	elseif i > Config.Base.SPOTS_AT_START and i <= Config.Base.SPOTS_AT_START + Config.Base.REBIRTH_SPOTS then
		return "rebirth"
	end
	return nil
end

-- ------------------------------------------------------------------ the tap
function LockedSpots.activate(plotId, i: number): string?
	local kind = kindOf(i)
	local seam = LockedSpots._openers -- the edit-mode check's seam: { shop = fn(passKey), rebirth = fn() }
	if seam then
		if kind == "extra" and seam.shop then
			seam.shop(Config.Base.EXTRA_PASS)
			return "shop"
		elseif kind == "rebirth" and seam.rebirth then
			seam.rebirth()
			return "rebirth"
		end
	end
	if kind == "extra" then
		local ok, Shop = pcall(require, script.Parent.Parent.Ui.Shop)
		if ok and type(Shop) == "table" and type(Shop.openAt) == "function" then
			pcall(Shop.openAt, Config.Base.EXTRA_PASS)
		end
		return "shop"
	elseif kind == "rebirth" then
		local ok, Rebirth = pcall(require, script.Parent.Parent.Ui.Rebirth)
		if ok and type(Rebirth) == "table" and type(Rebirth.open) == "function" then
			pcall(Rebirth.open)
		end
		return "rebirth"
	end
	return nil
end

-- ------------------------------------------------------------------ one label
local function textLine(parent: Instance, name: string, y: number, h: number, text: string, color: Color3, stroke: Color3?)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromScale(0.04, y)
	l.Size = UDim2.fromScale(0.92, h)
	l.FontFace = Kit.Font()
	l.TextScaled = true
	l.TextColor3 = color
	l.Text = text
	l.Parent = parent
	if stroke then
		local st = Instance.new("UIStroke")
		st.Thickness = 2
		st.Color = stroke
		st.Parent = l
	end
	return l
end

local function destroy(key: string)
	local e = labels[key]
	if not e then
		return
	end
	labels[key] = nil
	if e.gui then
		e.gui:Destroy()
	end
	if e.part then
		e.part:Destroy()
	end
end

local function build(key: string, plotId, i: number, spot: BasePart, kind: string)
	if not folder or not folder.Parent then
		folder = Instance.new("Folder")
		folder.Name = "HFB_LockedSpots"
		folder.Parent = workspace
	end
	local part = Instance.new("Part")
	part.Name = "Locked_" .. key
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = true
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(spot.Size.X, 0.4, spot.Size.Z)
	part.CFrame = CFrame.new(spot.Position + Vector3.new(0, spot.Size.Y / 2 + 0.2, 0))
	part:SetAttribute("SpotIndex", i)
	part.Parent = folder
	local size = W[kind]
	local gui = WorldLabel.new({
		name = "LockedLabel",
		adornee = part,
		studsW = size.w,
		studsH = size.h,
		offset = Vector3.new(0, LIFT, 0),
		maxDistance = 120,
		parent = part,
	})
	local w = words()
	local text = if kind == "rebirth" then fill(w.rebirth, i - Config.Base.SPOTS_AT_START) else w.extra
	local sub = nil
	local subLabel = nil
	if kind == "rebirth" then
		WorldLabel.plate(gui, C.panelGrey, 0.85, C.ink)
		textLine(gui, "Text", 0.12, 0.76, text, C.white, C.ink)
	else
		WorldLabel.plate(gui, C.shopGold, 0.95, C.ink)
		textLine(gui, "Text", 0.08, 0.5, text, C.ink)
		sub = subText()
		subLabel = textLine(gui, "Price", 0.56, 0.36, sub, C.ink)
	end
	local click = Instance.new("ClickDetector")
	click.MaxActivationDistance = 120
	click.Parent = part
	click.MouseClick:Connect(function()
		LockedSpots.activate(plotId, i)
	end)
	local pr = Instance.new("ProximityPrompt")
	pr.Name = "HFB_LockedSpot"
	pr.ActionText = if kind == "rebirth" then w.rebirthAction else w.extraAction
	pr.ObjectText = text
	pr.MaxActivationDistance = 9
	pr.HoldDuration = 0
	pr.RequiresLineOfSight = false
	pr.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
	pr.KeyboardKeyCode = Enum.KeyCode.E
	pr.GamepadKeyCode = Enum.KeyCode.ButtonX
	pr.Parent = part
	pr.Triggered:Connect(function()
		LockedSpots.activate(plotId, i)
	end)
	click.MaxActivationDistance = 0
	pr.Enabled = false
	gui.Enabled = false
	local bases = {}
	for _, d in ipairs(gui:GetDescendants()) do
		if d:IsA("TextLabel") then
			bases[d] = { "TextTransparency", d.TextTransparency }
		elseif d:IsA("Frame") then
			bases[d] = { "BackgroundTransparency", d.BackgroundTransparency }
		elseif d:IsA("UIStroke") then
			bases[d] = { "Transparency", d.Transparency }
		end
	end
	labels[key] = { alpha = 0, shown = false, bases = bases, gui = gui, part = part, kind = kind, text = text, sub = sub, subLabel = subLabel, prompt = pr, click = click, plotId = plotId, i = i, w = size.w, h = size.h }
end

-- ------------------------------------------------------------------ near: show within SHOW_WITHIN of the spot's edge
local function rootPos(): Vector3?
	if LockedSpots._rootPos then
		return LockedSpots._rootPos
	end
	local lp = Players.LocalPlayer
	local c = lp and lp.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return r and r.Position or nil
end

local function applyAlpha(e)
	for obj, b in pairs(e.bases) do
		if obj.Parent then
			obj[b[1]] = 1 - (1 - b[2]) * e.alpha
		end
	end
	e.gui.Enabled = e.alpha > 0.01
end

function LockedSpots.edgeDistance(pos: Vector3, part: BasePart): number
	local dx = math.max(math.abs(pos.X - part.Position.X) - part.Size.X / 2, 0)
	local dz = math.max(math.abs(pos.Z - part.Position.Z) - part.Size.Z / 2, 0)
	return math.sqrt(dx * dx + dz * dz)
end

function LockedSpots.step(dt: number)
	local pos = rootPos()
	for _, e in pairs(labels) do
		if e.part and e.part.Parent then
			local d = if pos then LockedSpots.edgeDistance(pos, e.part) else math.huge
			local want = if e.shown then d <= LockedSpots.SHOW_WITHIN + HYST else d <= LockedSpots.SHOW_WITHIN
			if want ~= e.shown then
				e.shown = want
				e.click.MaxActivationDistance = if want then 120 else 0
				e.prompt.Enabled = want
			end
			local target = if e.shown then 1 else 0
			if e.alpha ~= target then
				local stepA = if dt >= FADE_S then 1 else dt / FADE_S
				e.alpha = if target > e.alpha then math.min(e.alpha + stepA, 1) else math.max(e.alpha - stepA, 0)
				applyAlpha(e)
			end
		end
	end
end

-- ------------------------------------------------------------------ reconcile
local function reconcile()
	local mine = me()
	local want = {}
	for plotId, plot in pairs(plots) do
		if mine ~= nil and plot.owner == mine then
			for i = 1, Config.Base.MAX_SPOTS do
				local kind = kindOf(i)
				if kind and plot.unlocked[i] ~= true then
					want["" .. plotId .. ":" .. i] = { plotId = plotId, i = i, kind = kind }
				end
			end
		end
	end
	for key in pairs(labels) do
		if not want[key] then
			destroy(key)
		end
	end
	for key, w in pairs(want) do
		local e = labels[key]
		local pm = plotModel(w.plotId)
		local spot = pm and pm:FindFirstChild("Spot_" .. w.i)
		if spot and spot:IsA("BasePart") then
			if e and (not e.part.Parent) then
				destroy(key)
				e = nil
			end
			if not e then
				build(key, w.plotId, w.i, spot, w.kind)
			elseif e.kind == "extra" and e.subLabel then
				local t = subText() -- the price may land after the label (Roblox's quote)
				if t ~= e.sub then
					e.sub = t
					e.subLabel.Text = t
				end
			end
		end
	end
end

-- Base.State { plotId, ownerUserId, unlocked = { [1..17] = bool }, extraSpots, ... }
function LockedSpots.apply(p)
	if typeof(p) ~= "table" or typeof(p.plotId) ~= "number" then
		return
	end
	local unlocked = {}
	for i = 1, Config.Base.MAX_SPOTS do
		unlocked[i] = if typeof(p.unlocked) == "table" then p.unlocked[i] == true else i <= Config.Base.SPOTS_AT_START
	end
	plots[p.plotId] = { owner = p.ownerUserId, unlocked = unlocked, extra = p.extraSpots == true }
	reconcile()
end

function LockedSpots.snapshot()
	local out = {}
	for key, e in pairs(labels) do
		out[key] = { shown = e.shown, alpha = e.alpha, kind = e.kind, text = e.text, sub = e.sub, w = e.w, h = e.h, enabled = e.gui.Enabled, prompt = e.prompt.ActionText }
	end
	return out
end

function LockedSpots.start()
	task.spawn(function()
		local ok, r = pcall(Net.get, "Base", "State")
		if ok and r then
			r.OnClientEvent:Connect(LockedSpots.apply)
		end
	end)
	game:GetService("RunService").Heartbeat:Connect(function(dt)
		if next(labels) then
			LockedSpots.step(dt)
		end
	end)
	-- streamed-in parts and a late price: a slow pass over the stored state (labels never poll the server)
	task.spawn(function()
		while true do
			task.wait(1)
			pcall(reconcile)
		end
	end)
end

return LockedSpots
