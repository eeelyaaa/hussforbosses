if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- LocalScript HFB_PhotoModeClient (StarterPlayerScripts), built by studio/BuildPhotoMode.lua. STUDIO ONLY: outside Studio it deletes itself and its module.
-- The client half of the release-art photo helper (team/verification/m6-photo-mode.md). While Workspace HFB_Photo names a shot and the server has set it up
-- (player attribute HFB_PhotoReady), it: hides every ScreenGui, the CoreGui and the ProximityPrompts; keeps the character from fading; owns the camera at
-- Render Priority Last with the shot's rig (HFB_PhotoMode.solve: framed for the safe 16:9 box); holds the avatar's pose when the shot says so.
-- Keys: 1 / 2 / 3 = camera variant, [ and ] = camera distance -/+ 10%, ; and ' = camera height -/+ 1 stud, P = one jab (Avatar.startJab).
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
	local m = script.Parent:FindFirstChild("HFB_PhotoMode")
	if m then m:Destroy() end
	script:Destroy()
	return
end
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UIS = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RS = game:GetService("ReplicatedStorage")
local lp = Players.LocalPlayer
local PhotoMode = require(script.Parent:WaitForChild("HFB_PhotoMode"))
print("Photo: client script started")
local TestHooks = require(RS:WaitForChild("Shared"):WaitForChild("TestHooks"))
local Controllers = script.Parent:WaitForChild("Controllers")
local Avatar = require(Controllers:WaitForChild("Avatar"))
local BossVisuals = require(Controllers:WaitForChild("BossVisuals"))
local Hold = require(Controllers:WaitForChild("Hold"))
local cam = workspace.CurrentCamera
local S = PhotoMode.state

local shot: string? = nil
local startedAt = 0
local readyPrinted = false
local savedGuis: { [ScreenGui]: boolean } = {}
local hudOn = false
local nudgeH = 0 -- studs, the camera height nudge
local prevFit: number? = nil
local cache: { [Instance]: { cf: CFrame, size: Vector3 } } = setmetatable({}, { __mode = "k" }) :: any
local lastJab = 0
local waitSince = 0
local savedAutoRotate: boolean? = nil

local function say(s: string) print("Photo: " .. s) end

-- ---------------------------------------------------------------- the HUD
local function hudHide()
	if not hudOn then
		hudOn = true
		pcall(function() ProximityPromptService.Enabled = false end)
	end
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false) end)
	local pg = lp:FindFirstChildOfClass("PlayerGui")
	if pg then
		for _, g in ipairs(pg:GetChildren()) do
			if g:IsA("ScreenGui") and g.Enabled then
				savedGuis[g] = true
				g.Enabled = false
			end
		end
	end
	-- the first-session guide arrow is a world part: not drawn for a shot
	local arrow = workspace:FindFirstChild("HFB_FirstArrow")
	if arrow then
		for _, d in ipairs(arrow:GetDescendants()) do
			if d:IsA("BasePart") then d.LocalTransparencyModifier = 1 elseif d:IsA("Highlight") then d.Enabled = false end
		end
	end
end
local function hudRestore()
	if not hudOn then return end
	hudOn = false
	pcall(function() ProximityPromptService.Enabled = true end)
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, true) end)
	for g in pairs(savedGuis) do
		if g.Parent then g.Enabled = true end
	end
	table.clear(savedGuis)
end

-- ---------------------------------------------------------------- finding things
local function myPlot(): Model?
	local root = workspace:FindFirstChild("Plots")
	if not root then return nil end
	for _, m in ipairs(root:GetChildren()) do
		if m:IsA("Model") and m:GetAttribute("OwnerUserId") == lp.UserId then return m end
	end
	return nil
end

local function plotFrame(plot: Model) -- o, ex, ey as Systems/Carry.plotFrame; nil when the spots are not streamed in
	local s1, s2, s9 = plot:FindFirstChild("Spot_1"), plot:FindFirstChild("Spot_2"), plot:FindFirstChild("Spot_9")
	if not (s1 and s2 and s9) then return nil end
	local function fl(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end
	local ex = (fl((s2 :: BasePart).Position - (s1 :: BasePart).Position) / 40).Unit
	local ey = (fl((s9 :: BasePart).Position - (s1 :: BasePart).Position) / 40).Unit
	return fl((s1 :: BasePart).Position) - ex * 5 - ey * 22, ex, ey
end

local function corners(cf: CFrame, size: Vector3): { Vector3 }
	local out = {}
	for _, sx in { -0.5, 0.5 } do for _, sy in { -0.5, 0.5 } do for _, sz in { -0.5, 0.5 } do
		table.insert(out, (cf * CFrame.new(size.X * sx, size.Y * sy, size.Z * sz)).Position)
	end end end
	return out
end

-- a model's box, grown to the biggest seen (an idle or a wind-up must not make the camera swim)
local function boxOf(m: Model): (CFrame, Vector3)
	local cf, size = m:GetBoundingBox()
	local c = cache[m]
	if not c then
		cache[m] = { cf = cf, size = size }
		return cf, size
	end
	c.size = Vector3.new(math.max(c.size.X, size.X), math.max(c.size.Y, size.Y), math.max(c.size.Z, size.Z))
	c.cf = CFrame.new(cf.Position) -- the centre follows the model; the box stays upright
	return c.cf, c.size
end

local function flat(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end

local function avatarParts(): (Model?, BasePart?, BasePart?)
	local c = lp.Character
	return c, c and c:FindFirstChild("HumanoidRootPart") :: BasePart?, c and c:FindFirstChild("Head") :: BasePart?
end

-- placed bosses: the ClientFx models standing on the plot's Spot_1..n
local function placedBosses(plot: Model, n: number): { Model }
	local fx = workspace:FindFirstChild("HFB_ClientFx")
	local out = {}
	if not fx then return out end
	for i = 1, n do
		local spot = plot:FindFirstChild("Spot_" .. i)
		if spot then
			local best, bd
			for _, m in ipairs(fx:GetChildren()) do
				if m:IsA("Model") and m:FindFirstChildWhichIsA("BasePart", true) then
					local d = flat(m:GetPivot().Position - (spot :: BasePart).Position).Magnitude
					if d < 7 and (not bd or d < bd) then best, bd = m, d end
				end
			end
			if best then table.insert(out, best) end
		end
	end
	return out
end

-- the ctx PhotoMode.solve wants, plus the named subjects the probe asserts; nil while something is not there yet
local function gather(sh: string): any?
	local char, hrp, head = avatarParts()
	if not (char and hrp and head) then return nil end
	local subjects: { any } = {}
	local required: { Vector3 } = {}
	local optional: { Vector3 } = {}
	local p0 = hrp.Position
	local function addAvatar(into: { Vector3 }?)
		local to = into or required
		table.insert(to, p0 + Vector3.new(0, 3.3, 0))
		table.insert(to, p0 - Vector3.new(0, 2.8, 0))
		table.insert(subjects, { name = "avatar", kind = "avatar", point = head.Position })
	end
	local function addModel(m: Model, name: string, kind: string, into: { Vector3 })
		local cf, size = boxOf(m)
		for _, c in ipairs(corners(cf, size)) do table.insert(into, c) end
		table.insert(subjects, { name = name, kind = kind, point = cf.Position })
	end
	local ctx: any = { required = required, optional = optional, subjects = subjects }
	local expect = lp:GetAttribute("HFB_PhotoExpect") or 0
	local plot = myPlot()
	local o, ex, ey
	if plot then
		local fo, fex, fey = plotFrame(plot)
		o, ex, ey = fo, fex, fey
	end
	if sh == "base" then
		if not (plot and ey) then return nil end
		addAvatar()
		local bosses = placedBosses(plot, expect)
		if #bosses < expect and os.clock() - waitSince < 25 then return nil end
		for i, m in ipairs(bosses) do addModel(m, "boss" .. i, "boss", required) end
		ctx.f, ctx.yardDir = ey, -ey
	elseif sh == "punch" then
		if not (plot and ey) then return nil end
		addAvatar()
		local bag = plot:FindFirstChild("Bag")
		if not bag then return nil end
		addModel(bag :: Model, "bag", "bag", required)
		local bosses = placedBosses(plot, expect)
		if #bosses < expect and os.clock() - waitSince < 25 then return nil end
		for i, m in ipairs(bosses) do addModel(m, "boss" .. i, "boss", optional) end
		ctx.f = flat(subjects[2].point - p0).Unit
		ctx.optionalMax = 3
		ctx.yardDir = -ey
	elseif sh == "fight" or sh == "icon" then
		local id = lp:GetAttribute("HFB_PhotoBoss")
		local st = id and BossVisuals.roamState(id)
		local boss = st and st.boss
		if not (boss and boss.Parent) then return nil end
		addAvatar(if sh == "icon" then optional else nil) -- the icon is the glove and the face; the avatar joins the frame only if it costs little
		ctx.optionalMax = 1.6
		addModel(boss, if sh == "fight" then "titan" else "frog", "boss", required)
		local bp = subjects[2].point
		ctx.f = flat(bp - p0)
		if ctx.f.Magnitude < 0.1 then return nil end
		ctx.f = ctx.f.Unit
		if sh == "icon" then
			local cf, size = boxOf(boss)
			local face = Vector3.new(cf.Position.X, cf.Position.Y - size.Y / 2 + size.Y * 0.7, cf.Position.Z)
			local glove = p0 + ctx.f * 2.8 + Vector3.new(0, 0.4, 0)
			table.insert(required, glove)
			ctx.focus = face:Lerp(glove, 0.5)
		end
	elseif sh == "carry" then
		addAvatar()
		table.insert(required, p0 + Vector3.new(0, 8, 0)) -- the boss on the head
		local home = lp:GetAttribute("HFB_PhotoLog")
		if typeof(home) == "Vector3" then
			table.insert(subjects, { name = "log", kind = "log", point = home })
			table.insert(optional, home + Vector3.new(0, 1, 0))
			table.insert(optional, home + Vector3.new(0, 4, 0))
		end
		ctx.f = flat(hrp.CFrame.LookVector).Unit
		ctx.optionalMax = 3
	else
		return nil
	end
	if nudgeH ~= 0 and ctx.focus == nil then
		local lo, hi = required[1], required[1]
		for _, v in ipairs(required) do
			lo = Vector3.new(math.min(lo.X, v.X), math.min(lo.Y, v.Y), math.min(lo.Z, v.Z))
			hi = Vector3.new(math.max(hi.X, v.X), math.max(hi.Y, v.Y), math.max(hi.Z, v.Z))
		end
		ctx.focus = (lo + hi) / 2
	end
	if nudgeH ~= 0 then ctx.focus = ctx.focus + Vector3.new(0, nudgeH, 0) end
	return ctx
end

-- ---------------------------------------------------------------- per frame
local function character(): Model? return lp.Character end

local function neutraliseFade()
	local c = character()
	if not c then return end
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("BasePart") and d.LocalTransparencyModifier ~= 0 then d.LocalTransparencyModifier = 0 end
	end
end

local function cameraStep()
	if not shot then return end
	hudHide()
	if lp:GetAttribute("HFB_PhotoReady") ~= shot then
		waitSince = os.clock()
		return
	end
	local ctx = gather(shot)
	if not ctx then return end
	local vp = cam.ViewportSize
	local sol = PhotoMode.solve(shot, S.variant, S.nudge, ctx, vp.X, vp.Y, prevFit)
	prevFit = sol.fitted
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = sol.cf
	cam.FieldOfView = sol.fov
	S.shot, S.cf, S.fov, S.dist, S.subjects, S.viewport = shot, sol.cf, sol.fov, sol.dist, ctx.subjects, vp
	if not S.ready then
		S.ready = true
	end
	if not readyPrinted then
		readyPrinted = true
		say(("ready %s variant %d"):format(shot, S.variant))
	end
	-- punch with no auto-press running (the bag context is not open): one jab every 3 s, the plan's fallback
	if shot == "punch" and os.clock() - startedAt > 8 and os.clock() - lastJab > 3 then
		local cur = Hold.current()
		if cur.context == nil then
			lastJab = os.clock()
			Avatar.startJab("perfect", os.clock())
		end
	end
end

local function lastStep()
	if not shot then return end
	cameraStep()
	-- after the camera module's transparency pass (Camera priority): the character is never faded
	neutraliseFade()
end

local function holdPose()
	if not shot then return end
	local hold = lp:GetAttribute("HFB_PhotoHold")
	local c, hrp = avatarParts()
	if typeof(hold) == "CFrame" and c and hrp then
		local hum = c:FindFirstChildOfClass("Humanoid")
		if hum then
			if savedAutoRotate == nil then savedAutoRotate = hum.AutoRotate end
			hum.AutoRotate = false
		end
		if shot == "base" and S.cf then -- the base shot: the avatar faces the camera (variant by variant)
			local to = flat(S.cf.Position - hold.Position)
			if to.Magnitude > 1 then hold = CFrame.lookAt(hold.Position, hold.Position + to.Unit) end
		end
		hrp.CFrame = hold
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
	end
end

-- ---------------------------------------------------------------- shot on / off
local function stopShot()
	if not shot then return end
	pcall(function() RunService:UnbindFromRenderStep("HFB_PhotoCam") end)
	hudRestore()
	local c = character()
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if hum and savedAutoRotate ~= nil then hum.AutoRotate = savedAutoRotate end
	savedAutoRotate = nil
	cam.CameraType = Enum.CameraType.Custom
	S.shot, S.ready, S.cf = nil, false, nil
	shot, readyPrinted, prevFit = nil, false, nil
	say("off")
end

local function startShot(name: string)
	stopShot()
	shot = name
	startedAt, waitSince = os.clock(), os.clock()
	S.ready, S.nudge, nudgeH = false, 0, 0
	local v = TestHooks.get("PhotoVariant")
	S.variant = if typeof(v) == "number" and v >= 1 and v <= 3 then math.floor(v) else 1
	readyPrinted, prevFit = false, nil
	RunService:BindToRenderStep("HFB_PhotoCam", Enum.RenderPriority.Last.Value, lastStep)
	say("client on for " .. name .. " (waiting for the server)")
end

local function onShotChanged()
	local v = TestHooks.get("Photo")
	if typeof(v) == "string" and table.find(PhotoMode.SHOTS, v) then
		startShot(v)
	else
		stopShot()
	end
end
workspace:GetAttributeChangedSignal("HFB_Photo"):Connect(onShotChanged)
workspace:GetAttributeChangedSignal("HFB_PhotoVariant"):Connect(function()
	local v = TestHooks.get("PhotoVariant")
	if shot and typeof(v) == "number" and v >= 1 and v <= 3 then
		S.variant, prevFit = math.floor(v), nil
		say(("variant %d"):format(S.variant))
	end
end)
lp:GetAttributeChangedSignal("HFB_PhotoReady"):Connect(function()
	if shot and lp:GetAttribute("HFB_PhotoReady") == shot then
		readyPrinted, prevFit, S.ready = false, nil, false
	end
end)
RunService.Stepped:Connect(holdPose)

UIS.InputBegan:Connect(function(input: InputObject)
	if not shot then return end
	local k = input.KeyCode
	if k == Enum.KeyCode.One or k == Enum.KeyCode.Two or k == Enum.KeyCode.Three then
		S.variant = if k == Enum.KeyCode.One then 1 elseif k == Enum.KeyCode.Two then 2 else 3
		prevFit = nil
		say(("variant %d"):format(S.variant))
	elseif k == Enum.KeyCode.LeftBracket then
		S.nudge -= 1
		say(("distance x%.2f"):format(1.1 ^ S.nudge))
	elseif k == Enum.KeyCode.RightBracket then
		S.nudge += 1
		say(("distance x%.2f"):format(1.1 ^ S.nudge))
	elseif k == Enum.KeyCode.Semicolon then
		nudgeH -= 1
		say(("height %+d"):format(nudgeH))
	elseif k == Enum.KeyCode.Quote then
		nudgeH += 1
		say(("height %+d"):format(nudgeH))
	elseif k == Enum.KeyCode.P then
		Avatar.startJab("perfect", os.clock())
	end
end)

-- the probe's handles
PhotoMode.api = {
	setVariant = function(n: number) S.variant, prevFit = n, nil end,
	setNudge = function(n: number) S.nudge, prevFit = n, nil end,
	frame = function() cameraStep(); neutraliseFade() end,
}

print("Photo: client script loaded")
task.defer(onShotChanged)
