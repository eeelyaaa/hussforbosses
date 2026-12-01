--!nonstrict
-- Controllers/Pets: pets following and idling near their owners, everyone's (F9). M3-F9-5 (scripter). Contract:
-- team/requirements/m3-feedback-contract.md sections 5, 6; looks: requirements/m3-pets-look.md; numbers: Config/PetsLook.
--   Reads Pets.Followers (every player; a joining player gets the full list, then one row per change, empty lists = left) and
--   Pets.State (own); models are the templates ReplicatedStorage.PetTemplates.<Skin.Models.pets[id].model> (studio/SetupPets.lua).
--   PURE VISUALS: no remote is sent, nothing here decides anything. Pets never collide and never answer a raycast (CanQuery off).
--   * Followers: up to Config.Pets.FOLLOW_MAX of a row's `shown`, in a loose triangle behind the owner (slots 1 and 2 left and
--     right, level with the owner, 3 out on the right; none on the camera-to-avatar line; drawn at PetsLook.FOLLOW_SCALE), smoothed, facing the owner's heading, teleporting with the owner. Hover pets float
--     (a Sine bob, a lean into the direction of travel); hop pets hop while the owner moves. The tell part idles (TELLS) within
--     Config.PetsLook.TELL_DIST of the camera only.
--   * Plot pets: owned and not shown stand still in a row beside the owner's plot bag (found by the plot's OwnerUserId attribute).
--     No plot or no Bag streamed in: skipped (TODO M3-13: a named plot anchor, if the plot gets one).
--   * Limits: own first, then by distance to the camera; Config.PetsLook budgets (phones: fewer); the far ones go first.
--   * Out of the way: a pet near the camera, or on the camera-to-avatar line (own), fades with LocalTransparencyModifier.
--   Test seam (Studio checks): Pets.seam. Test hook: PetForce (client; a comma list of pet ids shown on the local player).
-- Started once by Main.client (start(ctx)); AUTO_START is false because Main lists it by name.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Skin = require(Shared.Skin)
local TestHooks = require(Shared.TestHooks)

local BossVisuals = require(script.Parent.BossVisuals)
local Pets = {}
Pets.AUTO_START = false

local L = Config.PetsLook
local PC = Config.Pets
local rad = math.rad

local rows = {} -- userId -> { shown = { id }, owned = { id } }   (the server's rows; the PetForce hook overrides the local player's)
local active = {} -- key -> rec
local seamRoots = {} -- userId -> BasePart (checks: fake owners)
local plotCache = {} -- userId -> Model
local templates = {} -- pet id -> template Model
local warned = {}
local fxFolder = nil
local started = false
local phoneForced = nil -- true/false from the seam; nil = detect
local pickClock = 0
local manualStep = false -- a check steps the controller itself (seam.manual)
local stats = { follow = 0, plot = 0, dropped = 0, spawned = 0, removed = 0, picks = 0 }

local function warnOnce(key, msg)
	if not warned[key] then
		warned[key] = true
		warn("[HFB] pets: " .. msg)
	end
end

local function isPhone(): boolean
	if phoneForced ~= nil then
		return phoneForced
	end
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function folder(): Folder
	if fxFolder and fxFolder.Parent then
		return fxFolder
	end
	fxFolder = workspace:FindFirstChild("HFB_ClientPets") -- stream-ok: client-created folder
	if not fxFolder then
		fxFolder = Instance.new("Folder")
		fxFolder.Name = "HFB_ClientPets"
		fxFolder.Parent = workspace
	end
	return fxFolder
end

-- ------------------------------------------------------------------------------------------------ owners and plots
-- The owner's root and the height of its feet below the root. Nil: not there (left, not streamed in, no character).
local function ownerRoot(userId: number): (BasePart?, number)
	local fake = seamRoots[userId]
	if fake then
		return if fake.Parent then fake else nil, fake.Size.Y / 2
	end
	local pl = Players:GetPlayerByUserId(userId)
	local ch = pl and pl.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return nil, 0
	end
	local hum = ch:FindFirstChildOfClass("Humanoid")
	local hip = if hum then hum.HipHeight else 2
	return root, root.Size.Y / 2 + hip
end

-- The owner's plot (Model with OwnerUserId = userId under workspace.Plots), nil while it is not streamed in.
local function plotOf(userId: number): Model?
	local cached = plotCache[userId]
	if cached and cached.Parent and cached:GetAttribute("OwnerUserId") == userId then
		return cached
	end
	plotCache[userId] = nil
	local root = workspace:FindFirstChild("Plots") -- stream-ok: re-read every pick tick, nil while streamed out
	if not root then
		return nil
	end
	for _, m in ipairs(root:GetChildren()) do
		if m:IsA("Model") and m:GetAttribute("OwnerUserId") == userId then
			plotCache[userId] = m
			return m
		end
	end
	return nil
end

-- Where the plot pets stand: the bag's bounding box (cframe, size), nil when the plot has no Bag streamed in.
local function plotStand(userId: number): (CFrame?, Vector3?)
	local plot = plotOf(userId)
	local bag = plot and plot:FindFirstChild("Bag")
	if not (bag and bag:IsA("Model")) then
		if plot then
			warnOnce("nobag" .. tostring(plot.Name), "plot " .. plot.Name .. " has no Bag model streamed in: its pets are skipped (TODO M3-13: a plot anchor)")
		end
		return nil, nil
	end
	local cf, size = bag:GetBoundingBox()
	return cf, size
end

-- ------------------------------------------------------------------------------------------------ templates and records
local function templateFor(id: string): Model?
	local t = templates[id]
	if t and t.Parent then
		return t
	end
	local skinPets = Skin.Models and Skin.Models.pets
	local row = skinPets and skinPets[id]
	if type(row) ~= "table" then
		warnOnce("row" .. id, "skin has no Models.pets row for " .. id)
		return nil
	end
	local dir = ReplicatedStorage:FindFirstChild("PetTemplates")
	local m = dir and dir:FindFirstChild(row.model)
	if m and m:IsA("Model") then
		templates[id] = m
		return m
	end
	warnOnce("tpl" .. id, ("no template %s under ReplicatedStorage.PetTemplates (run studio/SetupPets.lua); %s is not drawn"):format(tostring(row.model), id))
	return nil
end

local function jointsOf(model: Model, body: BasePart)
	local joints = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Motor6D") and d.Part1 then
			-- which side of its pivot the part hangs on (a wing or fist on +X rises with a positive turn about Z; on -X with a negative)
			local centre = (d.C0 * d.C1:Inverse()).Position
			local side = if centre.X - d.C0.Position.X >= 0 then 1 else -1
			joints[d.Name] = { j = d, part = d.Part1, size = d.Part1.Size, side = side, c1 = d.C1.Position, scale = 1 }
		end
	end
	return joints
end

local function newRec(key: string, id: string, kind: string, owner: number, slot: number)
	local tpl = templateFor(id)
	if not tpl then
		return nil
	end
	local m = tpl:Clone()
	if kind == "follow" then
		m:ScaleTo(L.FOLLOW_SCALE)
	end
	local body = m.PrimaryPart or m:FindFirstChild("Body")
	if not (body and body:IsA("BasePart")) then
		m:Destroy()
		warnOnce("body" .. id, "template of " .. id .. " has no Body")
		return nil
	end
	m.PrimaryPart = body
	local parts = {}
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanQuery = false
			d.CanCollide = false
			d.CanTouch = false
			d.CastShadow = false
			table.insert(parts, d)
		end
	end
	local look = L.PETS[id] or { mode = "hop", tell = "none" }
	local rec = {
		key = key, id = id, kind = kind, owner = owner, slot = slot, model = m, body = body, parts = parts, joints = jointsOf(m, body),
		look = look, hidden = true, fade = 0, fadeTo = 0, yaw = nil, pos = nil, y = nil, hopPhase = 0, lean = 0, moving = false,
		t0 = math.random() * 10, tell = false, nextJab = 0, nextDoor = 0, doorAt = -100, jabAt = nil,
		bobPhase = math.random() * math.pi * 2, lastPos = nil, speed = 0, ownerSpeed = 0,
	}
	if kind == "follow" then -- the black outline experiment (BossVisuals.outline): followers only, own pets rank first among pets
		BossVisuals.outline(m, true, { pet = true, own = owner == Players.LocalPlayer.UserId })
	end
	m:SetAttribute("PetKey", key) -- parented at its first placement (no flash at the template's position)
	stats.spawned += 1
	return rec
end

local function destroyRec(rec)
	if rec.model then
		BossVisuals.outline(rec.model, false)
		rec.model:Destroy()
	end
	active[rec.key] = nil
	stats.removed += 1
end

-- ------------------------------------------------------------------------------------------------ choosing who exists
local function forcedRow(): any?
	local v = TestHooks.get("PetForce")
	if type(v) ~= "string" or v == "" then
		return nil
	end
	local list, seen = {}, {}
	for id in string.gmatch(v, "[^,%s]+") do
		if not seen[id] and table.find(PC.ORDER, id) then
			seen[id] = true
			table.insert(list, id)
		end
	end
	local shown = {}
	for i = 1, math.min(#list, PC.FOLLOW_MAX) do
		shown[i] = list[i]
	end
	return { shown = shown, owned = list }
end

local function cameraPos(): Vector3
	local cam = workspace.CurrentCamera
	if cam then
		return cam.CFrame.Position
	end
	local r = ownerRoot(Players.LocalPlayer.UserId)
	return if r then r.Position else Vector3.zero
end

local function pick()
	stats.picks += 1
	local me = Players.LocalPlayer.UserId
	local cam = cameraPos()
	local phone = isPhone()
	local budF = if phone then L.BUDGET_FOLLOW_PHONE else L.BUDGET_FOLLOW
	local budP = if phone then L.BUDGET_PLOT_PHONE else L.BUDGET_PLOT
	local forced = forcedRow()
	local wantF, wantP = {}, {}

	local function consider(uid: number, row: any)
		local own = uid == me
		local root = ownerRoot(uid)
		if root then
			local dist = if own then 0 else (root.Position - cam).Magnitude
			if own or dist <= L.FOLLOW_DIST then
				for i = 1, math.min(#row.shown, PC.FOLLOW_MAX) do
					table.insert(wantF, { key = ("%d:f:%s"):format(uid, row.shown[i]), id = row.shown[i], uid = uid, slot = i, dist = dist, own = own })
				end
			end
		end
		-- plot pets: owned and not shown, in the owner's order
		local shownSet = {}
		for _, id in ipairs(row.shown) do
			shownSet[id] = true
		end
		local rest = {}
		for _, id in ipairs(row.owned) do
			if not shownSet[id] and #rest < L.PLOT_MAX then
				table.insert(rest, id)
			end
		end
		if #rest > 0 then
			local cf, size = plotStand(uid)
			if cf and size then
				local dist = (cf.Position - cam).Magnitude
				if own or dist <= L.PLOT_DIST then
					for j, id in ipairs(rest) do
						table.insert(wantP, { key = ("%d:p:%s"):format(uid, id), id = id, uid = uid, slot = j, dist = if own then 0 else dist, own = own, cf = cf, size = size })
					end
				end
			end
		end
	end

	local eff = table.clone(rows)
	if forced then
		eff[me] = forced -- the PetForce hook: what the local player shows, whatever the server says
	end
	for uid, row in pairs(eff) do
		consider(uid, row)
	end

	local function cut(list, budget)
		table.sort(list, function(a, b)
			if a.own ~= b.own then
				return a.own
			end
			if a.dist ~= b.dist then
				return a.dist < b.dist
			end
			return a.key < b.key
		end)
		local kept = {}
		for i, w in ipairs(list) do
			if i <= budget or w.own then
				kept[w.key] = w
			else
				stats.dropped += 1
			end
		end
		return kept
	end
	local keepF, keepP = cut(wantF, budF), cut(wantP, budP)

	for key, rec in pairs(active) do
		local w = if rec.kind == "follow" then keepF[key] else keepP[key]
		if not w then
			destroyRec(rec)
		else
			rec.slot = w.slot
			if rec.kind == "plot" then
				rec.stand = { cf = w.cf, size = w.size }
				rec.placed = false
			end
		end
	end
	local nF, nP = 0, 0
	for key, w in pairs(keepF) do
		nF += 1
		if not active[key] then
			local rec = newRec(key, w.id, "follow", w.uid, w.slot)
			if rec then
				active[key] = rec
			end
		end
	end
	for key, w in pairs(keepP) do
		nP += 1
		if not active[key] then
			local rec = newRec(key, w.id, "plot", w.uid, w.slot)
			if rec then
				rec.stand = { cf = w.cf, size = w.size }
				active[key] = rec
			end
		end
	end
	stats.follow, stats.plot = nF, nP
end

-- ------------------------------------------------------------------------------------------------ per-frame motion
local function angleLerp(a: number, b: number, t: number): number
	local d = (b - a + math.pi) % (2 * math.pi) - math.pi
	return a + d * t
end

local function setT(rec, name: string, cf: CFrame)
	local jr = rec.joints[name]
	if jr then
		jr.j.Transform = cf
	end
end

-- Scale a joint's part about its pivot: the part's size times s, and the joint moves the centre to match.
local function setScale(rec, name: string, s: number)
	local jr = rec.joints[name]
	if jr and math.abs(jr.scale - s) > 0.002 then
		jr.scale = s
		jr.part.Size = jr.size * s
		jr.j.Transform = CFrame.new(-jr.c1 * (s - 1))
	end
end

local function resetTell(rec)
	for name, jr in pairs(rec.joints) do
		jr.j.Transform = CFrame.identity
		if jr.scale ~= 1 then
			jr.scale = 1
			jr.part.Size = jr.size
		end
	end
	rec.tell = false
end

local function bump(t: number, from: number, len: number): number
	if t < from or t > from + len then
		return 0
	end
	return math.sin(math.pi * (t - from) / len)
end

local TELLS = {}
function TELLS.flex(rec, now)
	local ph = ((now + rec.t0) % L.FLEX_PERIOD) / L.FLEX_PERIOD
	local left = bump(ph, 0, 0.5)
	local right = bump(ph, 0.5, 0.5)
	local a = rad(L.FLEX_DEG)
	for name, k in pairs({ FistL = left, FistR = right }) do
		local jr = rec.joints[name]
		if jr then
			jr.j.Transform = CFrame.Angles(0, 0, jr.side * a * k)
		end
	end
end
function TELLS.flap(rec, now)
	local up = (math.floor((now + rec.t0) / L.FLAP_STEP) % 2) == 0
	local a = rad(if up then L.FLAP_UP_DEG else L.FLAP_DOWN_DEG)
	for _, name in ipairs({ "WingL", "WingR" }) do
		local jr = rec.joints[name]
		if jr then
			jr.j.Transform = CFrame.Angles(0, 0, jr.side * a)
		end
	end
end
function TELLS.rocket(rec, now)
	setT(rec, "Sig", CFrame.Angles(0, 0, rad(L.ROCKET_SHAKE_DEG) * math.sin((now + rec.t0) * L.ROCKET_SHAKE_HZ * 2 * math.pi)))
	local flick = 0.5 + 0.25 * math.sin((now + rec.t0) * 37) + 0.25 * math.sin((now + rec.t0) * 23.3)
	local s = L.FLAME_MIN + (L.FLAME_MAX - L.FLAME_MIN) * flick
	if rec.ownerSpeed > L.FLAME_SPRINT_SPEED then
		s = L.FLAME_SPRINT
	end
	setScale(rec, "SigFlame", s)
end
function TELLS.jab(rec, now)
	if rec.nextJab == 0 then
		rec.nextJab = now + math.random() * L.JAB_EVERY_MIN
	end
	if not rec.jabAt and now >= rec.nextJab then
		rec.jabAt = now
	end
	if rec.jabAt then
		local t = now - rec.jabAt
		if t >= L.JAB_STEP * 3 then
			rec.jabAt = nil
			rec.nextJab = now + L.JAB_EVERY_MIN + math.random() * (L.JAB_EVERY_MAX - L.JAB_EVERY_MIN)
			setT(rec, "FistL", CFrame.identity)
			setT(rec, "FistR", CFrame.identity)
		else
			local i = math.floor(t / L.JAB_STEP) -- jabs go left, right, left
			local out = math.sin(math.pi * ((t - i * L.JAB_STEP) / L.JAB_STEP)) * L.JAB_OUT
			local left = (i % 2) == 0
			setT(rec, "FistL", CFrame.new(0, 0, if left then -out else 0))
			setT(rec, "FistR", CFrame.new(0, 0, if left then 0 else -out))
		end
	end
end
function TELLS.heart(rec, now)
	local ph = (now + rec.t0) % L.HEART_PERIOD
	local k = math.max(bump(ph, 0, L.HEART_BEAT_S), bump(ph, L.HEART_BEAT2_AT, L.HEART_BEAT_S))
	setScale(rec, "Sig", 1 + (L.HEART_MAX - 1) * k)
end
function TELLS.ring(rec, now)
	setT(rec, "Sig", CFrame.Angles(0, ((now + rec.t0) / L.RING_PERIOD) * 2 * math.pi, 0))
end
function TELLS.door(rec, now)
	if rec.nextDoor == 0 then
		rec.nextDoor = now + math.random() * L.DOOR_EVERY_MIN
	end
	if now >= rec.nextDoor then
		rec.doorAt = now
		rec.nextDoor = now + L.DOOR_OPEN_S + L.DOOR_HOLD_S + L.DOOR_EVERY_MIN + math.random() * (L.DOOR_EVERY_MAX - L.DOOR_EVERY_MIN)
	end
	local t = now - rec.doorAt
	local open = 0
	if t >= 0 and t < L.DOOR_OPEN_S then
		open = t / L.DOOR_OPEN_S
	elseif t >= L.DOOR_OPEN_S and t < L.DOOR_OPEN_S + L.DOOR_HOLD_S then
		open = 1
	end -- then it snaps shut
	-- the hinge is the pet's right front edge; Blender +Z (up) -> Roblox +Y. The sign of the swing is UNVERIFIED on screen.
	setT(rec, "Sig", CFrame.Angles(0, rad(L.DOOR_DEG) * open, 0))
end

local function setFade(rec, target: number, dt: number)
	rec.fadeTo = target
	local f = rec.fade + (target - rec.fade) * (1 - math.exp(-L.FADE_RATE * dt))
	if target == 0 and f < 0.01 then
		f = 0
	end
	if math.abs(f - rec.fade) > 0.002 or (f == 0 and rec.fade ~= 0) then
		rec.fade = f
		for _, p in ipairs(rec.parts) do
			p.LocalTransparencyModifier = f
		end
	end
end

local function distToSegment(p: Vector3, a: Vector3, b: Vector3): (number, number)
	local ab = b - a
	local len2 = ab:Dot(ab)
	local t = if len2 > 1e-6 then math.clamp((p - a):Dot(ab) / len2, 0, 1) else 0
	return (p - (a + ab * t)).Magnitude, t
end

local function stepFollow(rec, dt: number, now: number, cam: Vector3, own: boolean)
	local root, feetOff = ownerRoot(rec.owner)
	if not root then
		return
	end
	local rp = root.Position
	local look = root.CFrame.LookVector
	local yawT = rec.yaw
	if look.X * look.X + look.Z * look.Z > 1e-4 then
		yawT = math.atan2(-look.X, -look.Z)
	end
	local first = rec.pos == nil
	if first then
		rec.yaw = yawT or 0
	else
		rec.yaw = angleLerp(rec.yaw, yawT or rec.yaw, 1 - math.exp(-L.YAW_RATE * dt))
	end
	local sx, sz
	if rec.slot == 1 then
		sx, sz = -PC.FOLLOW_SIDE, PC.FOLLOW_BEHIND
	elseif rec.slot == 2 then
		sx, sz = PC.FOLLOW_SIDE, PC.FOLLOW_BEHIND
	else
		sx, sz = L.THIRD_SIDE, PC.FOLLOW_BEHIND + L.THIRD_EXTRA_BEHIND
	end
	local off = CFrame.Angles(0, rec.yaw, 0) * Vector3.new(sx, 0, sz)
	local tx, tz = rp.X + off.X, rp.Z + off.Z
	local feetY = rp.Y - feetOff
	if first or (Vector3.new(tx, 0, tz) - Vector3.new(rec.pos.X, 0, rec.pos.Z)).Magnitude > L.TELEPORT or math.abs(feetY - rec.y) > L.TELEPORT then
		rec.pos = Vector3.new(tx, 0, tz)
		rec.y = feetY
		rec.lastPos = rec.pos
	else
		local a = 1 - math.exp(-L.POS_RATE * dt)
		rec.pos = rec.pos:Lerp(Vector3.new(tx, 0, tz), a)
		rec.y += (feetY - rec.y) * (1 - math.exp(-L.Y_RATE * dt))
	end
	-- speed of the pet itself (horizontal), smoothed a little so a stutter does not flip hop and rest
	local sp = if dt > 0 then (rec.pos - rec.lastPos).Magnitude / dt else 0
	rec.lastPos = rec.pos
	rec.speed += (sp - rec.speed) * math.min(1, dt * 12)
	rec.ownerSpeed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
	local moving = rec.speed > L.MOVING_SPEED
	rec.moving = moving

	local lift, leanT = 0, 0
	local lk = rec.look
	if lk.mode == "hover" then
		lift = L.HOVER_LIFT + math.sin(now * 2 * math.pi / L.BOB_PERIOD + rec.bobPhase) * L.BOB_AMP
		if lk.leanAlways or (lk.leanMove and moving) then
			leanT = rad(lk.leanDeg or 10)
		end
	else
		if moving or rec.hopPhase > 0 then
			rec.hopPhase += dt * math.pi / L.HOP_T
			if rec.hopPhase >= math.pi then
				rec.hopPhase = if moving then rec.hopPhase - math.pi else 0
			end
		end
		lift = math.abs(math.sin(rec.hopPhase)) * (lk.hopH or 0.5)
	end
	rec.lean += (leanT - rec.lean) * (1 - math.exp(-L.LEAN_RATE * dt))

	local cf = CFrame.new(rec.pos.X, rec.y + lift, rec.pos.Z) * CFrame.Angles(0, rec.yaw, 0) * CFrame.Angles(-rec.lean, 0, 0)
	rec.model:PivotTo(cf)
	if not rec.model.Parent then
		rec.model.Parent = folder()
	end

	-- idle tell, near the camera only
	local d = (cf.Position - cam).Magnitude
	if own or d <= L.TELL_DIST then
		local fn = TELLS[lk.tell]
		if fn then
			fn(rec, now)
			rec.tell = true
		end
		if lk.mode == "hop" and rec.joints.Head then
			-- the head bobs the other way from the hop
			rec.joints.Head.j.Transform = CFrame.new(0, -0.35 * lift, 0)
		end
	elseif rec.tell then
		resetTell(rec)
	end

	-- out of the way of the camera
	local target = 0
	local near = (cf.Position + Vector3.new(0, 1.5, 0) - cam).Magnitude
	if near < L.CAM_NEAR + L.CAM_NEAR_BAND then
		target = math.clamp(1 - (near - L.CAM_NEAR) / L.CAM_NEAR_BAND, 0, 1)
	end
	if own then
		local dl, t = distToSegment(cf.Position + Vector3.new(0, 1.5, 0), cam, rp)
		if dl < L.CAM_LINE and t > 0.02 and t < 0.98 then
			target = math.max(target, L.CAM_LINE_FADE)
		end
	end
	setFade(rec, target, dt)
end

local function placePlot(rec, dt: number, cam: Vector3)
	local st = rec.stand
	if not st then
		return
	end
	if not rec.placed then
		rec.placed = true
		local cf, size = st.cf, st.size
		local right = cf.RightVector
		local pos = cf.Position + right * (size.X / 2 + L.PLOT_SIDE_GAP + (rec.slot - 1) * L.PLOT_STEP)
		pos = Vector3.new(pos.X, cf.Position.Y - size.Y / 2, pos.Z)
		local look = cf.LookVector
		rec.model:PivotTo(CFrame.new(pos) * CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0))
		rec.pos = pos
		if not rec.model.Parent then
			rec.model.Parent = folder()
		end
	end
	local near = (rec.pos + Vector3.new(0, 1.5, 0) - cam).Magnitude
	local target = 0
	if near < L.CAM_NEAR + L.CAM_NEAR_BAND then
		target = math.clamp(1 - (near - L.CAM_NEAR) / L.CAM_NEAR_BAND, 0, 1)
	end
	setFade(rec, target, dt)
end

local function step(dt: number)
	pickClock += dt
	if pickClock >= L.PICK_EVERY then
		pickClock = 0
		pick()
	end
	local now = os.clock()
	local cam = cameraPos()
	local me = Players.LocalPlayer.UserId
	for _, rec in pairs(active) do
		if rec.kind == "follow" then
			stepFollow(rec, dt, now, cam, rec.owner == me)
		else
			placePlot(rec, dt, cam)
		end
	end
end

-- ------------------------------------------------------------------------------------------------ data in
local function cleanList(t: any): { string }
	local out = {}
	if type(t) == "table" then
		for _, id in ipairs(t) do
			if type(id) == "string" then
				table.insert(out, id)
			end
		end
	end
	return out
end

local function applyRow(r: any)
	if type(r) ~= "table" or type(r.userId) ~= "number" then
		return
	end
	local shown, owned = cleanList(r.shown), cleanList(r.owned)
	if #shown == 0 and #owned == 0 then
		rows[r.userId] = nil -- left (or owns nothing)
	else
		rows[r.userId] = { shown = shown, owned = owned }
	end
end

local function onFollowers(p: any)
	if type(p) ~= "table" or type(p.players) ~= "table" then
		return
	end
	if p.full == true then
		local me = rows[Players.LocalPlayer.UserId]
		rows = {}
		if me then
			rows[Players.LocalPlayer.UserId] = me -- State may have come first
		end
	end
	for _, r in ipairs(p.players) do
		applyRow(r)
	end
end

local function onState(p: any)
	if type(p) == "table" then
		applyRow({ userId = Players.LocalPlayer.UserId, shown = p.shown, owned = p.owned })
	end
end

local function clearOwner(userId: number)
	rows[userId] = nil
	plotCache[userId] = nil
	for _, rec in pairs(active) do
		if rec.owner == userId then
			destroyRec(rec)
		end
	end
end

function Pets.start(_ctx: any)
	if started then
		return
	end
	started = true
	Net.get("Pets", "Followers").OnClientEvent:Connect(onFollowers)
	Net.get("Pets", "State").OnClientEvent:Connect(onState)
	Players.PlayerRemoving:Connect(function(pl)
		clearOwner(pl.UserId)
	end)
	RunService.RenderStepped:Connect(function(dt)
		if not manualStep then
			step(math.min(dt, 0.1))
		end
	end)
end

-- ------------------------------------------------------------------------------------------------ test seam (Studio checks)
-- setRows({ [userId] = { shown, owned } })  replaces every row; registerRoot(userId, part) makes a fake owner (a Part);
-- unregisterRoot(userId); setPhone(bool?); pick() chooses now; step(dt); manual(bool) stops the controller's own frame step; records() -> { key = rec };
-- stats(); clear() drops all pets and rows; removeOwner(userId).
Pets.seam = {
	setRows = function(r)
		rows = {}
		for uid, row in pairs(r) do
			rows[uid] = { shown = cleanList(row.shown), owned = cleanList(row.owned) }
		end
	end,
	registerRoot = function(uid, part)
		seamRoots[uid] = part
	end,
	unregisterRoot = function(uid)
		seamRoots[uid] = nil
	end,
	setPhone = function(v)
		phoneForced = v
	end,
	pick = pick,
	step = step,
	records = function()
		return active
	end,
	stats = function()
		return stats
	end,
	clear = function()
		for _, rec in pairs(table.clone(active)) do
			destroyRec(rec)
		end
		rows = {}
		seamRoots = {}
		phoneForced = nil
		plotCache = {}
	end,
	removeOwner = clearOwner,
	manual = function(v)
		manualStep = v == true
	end,
}

return Pets
