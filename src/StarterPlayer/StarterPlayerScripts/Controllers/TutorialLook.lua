--!nonstrict
-- Controllers/TutorialLook: the tutorial turns the camera to the way (TUT-ZONE1-2 + TUT-BAG-1, gui-look 2026-12-02; spec requirements/tutorial-drop-2.md
-- section 3; every number in Config.Tutorial.LOOK, ENABLED = false takes it all out).
--
-- Why: at T5 (go beat the boss) the camera still looked at the bag the player had just punched, so the plot's gap, the hub gate, the boss beacon and the
-- first dashes of the trail were all behind it at every plot; at T1 the camera could look anywhere when the loading cover fell.
-- What: the camera's LOOK is eased (TURN_S, Quad Out; a snap under the loading cover and with reduced motion) toward the way. The avatar is never turned,
-- CameraType is never changed, input is never blocked. The mouse's Classic camera keeps the direction it is left in; a Follow camera (phones by default)
-- does not, so after the turn the view is held while the camera's own direction is walked to it (see "The Follow camera" below).
--   * Stops AT ONCE on a camera drag: a moving touch on the right of the screen, the right mouse button held and moved, or the right stick (Thumbstick2).
--   * Never runs with a screen open, in the review place, in a fight (Scriptable camera), or when the aim is already within OFF_DEG.
--   * T5: one turn DELAY_S after the step began (not held back by a HUSS beat: the thumb is on the button as T4 ends, and that is the player to turn),
--     to the point AHEAD_STUDS along the trail's route (else the target). A step with no progress for IDLE_S gets the pulse and the turn again (the turn
--     not within QUIET_AFTER_HUSS_S of a HUSS beat, nor after a recent drag), at most MAX_NUDGES times (the 45 s rule of Controllers/Tutorial carries on).
--   * T1 (and T2/T3 'walkToBag'): the aim is the bag pad. While PlayerGui.HussLoading exists the turn is a SNAP, re-applied each poll while the camera is
--     more than OFF_DEG off, so the camera is right when the cover fades and nobody sees it move.
-- API (Controllers/Tutorial drives it; it decides nothing about the tutorial):
--   Look.init({ aimPoint = fn(name) -> Vector3?, trail = TutorialTrail?, pulse = fn, canTurn = fn() -> boolean, reduced = fn() -> boolean })
--   Look.poll(aimName?, stepNo)      every tutorial poll (0.1 s); aimName "bagPad" | "bagBoss" | nil
--   Look.noteBeat()                  a HUSS beat happened
--   Look.noteDrag()                  the player dragged the camera (the listeners below call it; checks call it to stand in for a finger)
--   Look.snapshot() -> { turns, snaps, nudges, stops, lastAimDeg, running, aim, key, settling, follow, holds, follows, framesHeld, capped }
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Look = {}

local Config: any = nil
local deps: any = {}
local inited = false

local BIND = "HFB_TutorialLook"
local turnState: any = nil -- the running turn: { t0, dur, yaw0, dyaw, pitch0, dpitch }
local lastDragAt = -math.huge
local lastBeatAt = -math.huge
local stats = { turns = 0, snaps = 0, nudges = 0, stops = 0, lastAimDeg = nil :: number?, aim = nil :: Vector3? }

-- the step entry being watched
local entryKey: string? = nil
local entryAt = 0
local entryTurned = false
local lastProgressAt = 0
local markPos: Vector3? = nil -- where the player stood at the last progress mark
local nudges = 0

local function cfg(): any
	return (Config and Config.Tutorial and Config.Tutorial.LOOK) or {}
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function hrpPos(): Vector3?
	local c = Players.LocalPlayer and Players.LocalPlayer.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return r and (r :: BasePart).Position or nil
end

local function coverUp(): boolean
	local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChild("PlayerGui")
	return pg ~= nil and pg:FindFirstChild("HussLoading") ~= nil
end

local function yawPitch(look: Vector3): (number, number)
	return math.atan2(-look.X, -look.Z), math.asin(math.clamp(look.Y, -1, 1))
end

local function angleDelta(a: number, b: number): number -- b - a, shortest, -pi..pi
	local d = (b - a) % (2 * math.pi)
	if d > math.pi then
		d -= 2 * math.pi
	end
	return d
end

-- the flat angle (degrees) between where the camera looks and the way from the avatar to p; nil = too close or no camera
local function offDeg(p: Vector3): number?
	local cam = workspace.CurrentCamera
	local me = hrpPos()
	if not (cam and me) then
		return nil
	end
	local want = flat(p - me)
	local have = flat(cam.CFrame.LookVector)
	if want.Magnitude < 4 or have.Magnitude < 0.05 then
		return nil
	end
	return math.deg(math.acos(math.clamp(want.Unit:Dot(have.Unit), -1, 1)))
end
Look.offDeg = offDeg

-- ---------------------------------------------------------------- the turn

-- The Follow camera (FIX 2026-12-04, the manager: "it flips back to where it was before after it finishes moving"). The default camera on a phone (touch
-- movement mode Default = Follow), and on a computer whose player picked Follow in the settings, does not take its direction from Camera.CFrame: every
-- frame it turns the camera back to the direction ITS OWN last frame had (PlayerModule ClassicCamera, isFollowCamera: lastCameraTransform), unless the
-- player is panning or the difference is under 0.4 rad/s x dt (its dead zone). So a turn written after it lasted only while it was written: measured in
-- play, -100 deg at the end of the turn, back to 0 one frame later. The mouse's Classic camera reads Camera.CFrame back and was never affected.
-- The cure (no CameraType change, no input blocked; a LocalScript cannot set the Dev camera modes): after the eased turn the view is HELD at the turned
-- direction (written after the camera, as the turn is) while, before the camera runs, the camera's own direction is walked to it in steps inside its dead
-- zone (FOLLOW_RATE), which it takes as its own. When the camera's own direction is there (within DONE_DEG) nothing is written any more and it follows
-- from the new direction as normal. A Classic camera takes the turn at once, so the hold ends on the next frame. A drag ends it at once (panning makes the
-- camera take the view it is shown, so nothing jumps). HOLD_MAX_S caps it.
local BIND_PRE = "HFB_TutorialLookPre"
local FOLLOW_RATE = 0.3 -- rad/s the camera's own direction is walked (its dead zone is 0.4 rad/s)
local DONE_DEG = 0.75
local HOLD_MAX_S = 20
local settle: any = nil -- after the turn: { yaw, pitch, t0 } the view is held at
local follow = false -- the camera in use was seen not to keep what was written (a Follow camera)
local track: any = nil -- the camera's own frame as it stood before our write: { cf, focus, hrp }
local lastWrite: CFrame? = nil
local holdStats = { holds = 0, follows = 0, framesHeld = 0, capped = 0 }

local function yawOf(v: Vector3): number
	return math.atan2(-v.X, -v.Z)
end

local function unbind()
	pcall(function()
		RunService:UnbindFromRenderStep(BIND)
	end)
	pcall(function()
		RunService:UnbindFromRenderStep(BIND_PRE)
	end)
	turnState, settle, track, lastWrite, follow = nil, nil, nil, nil, false
end

-- Ends a turn where it is. A drag ends everything at once (the player's own pan makes the camera take what it shows). Anything else (a step change, a
-- screen opening, ENABLED going off) stops the MOVE but keeps the hold where the view is now, so a Follow camera does not flip back (measured: a step
-- entry dropping the hold did exactly that).
local function freeze()
	local st = turnState
	local cam = workspace.CurrentCamera
	if st and cam then
		local yaw, pitch = yawPitch((lastWrite or cam.CFrame).LookVector) -- what the player sees: our last write
		turnState = nil
		settle = { yaw = yaw, pitch = pitch, t0 = os.clock() }
	end
end

local function stopTurn(byDrag: boolean)
	if byDrag then
		if turnState or settle then
			unbind()
			stats.stops += 1
		end
	else
		freeze()
	end
end

local function writeLook(cam: Camera, yaw: number, pitch: number)
	local look = CFrame.fromEulerAnglesYXZ(pitch, yaw, 0).LookVector
	local focus = cam.Focus.Position
	local dist = math.max((cam.CFrame.Position - focus).Magnitude, 0.01)
	cam.CFrame = CFrame.lookAt(focus - look * dist, focus)
end

-- RenderStep Camera - 1 (before the default camera): step the camera's own direction toward the held one, inside its dead zone
local function pre(dt: number)
	local cam = workspace.CurrentCamera
	local goal = if settle then settle.yaw elseif turnState then turnState.yaw0 + turnState.dyaw else nil
	if not (follow and goal and cam and track) then
		return
	end
	local me = hrpPos()
	local subject = track.focus + (if me and track.hrp then me - track.hrp else Vector3.zero) -- where the camera's subject is this frame
	local lastVec = flat(subject - track.cf.Position)
	if lastVec.Magnitude < 0.1 then
		return
	end
	local own = yawOf(lastVec)
	local rem = angleDelta(own, goal)
	local stepMax = FOLLOW_RATE * math.clamp(dt, 1 / 240, 0.1)
	local _, pitch = yawPitch(cam.CFrame.LookVector)
	writeLook(cam, own + math.clamp(rem, -stepMax, stepMax), pitch)
end

-- RenderStep Camera + 1 (after the default camera): the eased turn, then the hold
local function frame()
	local st = turnState
	local cam = workspace.CurrentCamera
	if not ((st or settle) and cam) then
		unbind()
		return
	end
	if cam.CameraType ~= Enum.CameraType.Custom then
		unbind() -- a fight took the camera: it is the fight's now
		return
	end
	if st and deps.canTurn and not deps.canTurn() then
		freeze() -- a screen opened: the move stops where it is, the view is held there
		st = nil
	end
	-- what the default camera made of the last frame: a camera that kept our last write is not a Follow camera
	local own = cam.CFrame
	if lastWrite and not follow and math.deg(math.abs(angleDelta(yawOf(own.LookVector), yawOf(lastWrite.LookVector)))) > 2 then
		follow = true
		holdStats.follows += 1
	end
	local me = hrpPos()
	track = { cf = own, focus = cam.Focus.Position, hrp = me }
	if st then
		local a = if st.dur <= 0 then 1 else math.clamp((os.clock() - st.t0) / st.dur, 0, 1)
		local e = 1 - (1 - a) * (1 - a) -- Quad Out
		writeLook(cam, st.yaw0 + st.dyaw * e, st.pitch0 + st.dpitch * e)
		lastWrite = cam.CFrame
		if a >= 1 then
			turnState = nil
			settle = { yaw = st.yaw0 + st.dyaw, pitch = st.pitch0 + st.dpitch, t0 = os.clock() }
			holdStats.holds += 1
		end
		return
	end
	-- the hold: done when the camera's own direction is the held one
	local rem = math.deg(math.abs(angleDelta(yawOf(own.LookVector), settle.yaw)))
	if rem <= DONE_DEG then
		unbind()
		return
	end
	if os.clock() - settle.t0 > HOLD_MAX_S then
		holdStats.capped += 1
		unbind()
		return
	end
	local _, pitch = yawPitch(own.LookVector)
	writeLook(cam, settle.yaw, if follow then settle.pitch else pitch)
	lastWrite = cam.CFrame
	holdStats.framesHeld += 1
end

-- Starts a turn toward the flat direction of `aim` from the avatar. snap = no ease. Returns true when one started.
local function startTurn(aim: Vector3, snap: boolean): boolean
	local cam = workspace.CurrentCamera
	local me = hrpPos()
	if not (cam and me) or cam.CameraType ~= Enum.CameraType.Custom then
		return false
	end
	local want = flat(aim - me)
	if want.Magnitude < 4 then
		return false
	end
	local L = cfg()
	local yaw0, pitch0 = yawPitch(cam.CFrame.LookVector)
	local yaw1 = math.atan2(-want.X, -want.Z)
	local pitch1 = -math.rad(L.PITCH_DEG or 14)
	local reduced = deps.reduced and deps.reduced() == true
	snap = snap or reduced or (L.TURN_S or 0) <= 0
	unbind()
	turnState = { t0 = os.clock(), dur = if snap then 0 else L.TURN_S, yaw0 = yaw0, dyaw = angleDelta(yaw0, yaw1), pitch0 = pitch0, dpitch = pitch1 - pitch0 }
	if snap then
		stats.snaps += 1
	end
	stats.turns += 1
	stats.aim = aim
	RunService:BindToRenderStep(BIND_PRE, Enum.RenderPriority.Camera.Value - 1, pre)
	RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 1, frame)
	return true
end

-- ---------------------------------------------------------------- the player's own input

function Look.noteDrag()
	lastDragAt = os.clock()
	stopTurn(true)
end

local listening = false
local function listen()
	if listening then
		return
	end
	listening = true
	UserInputService.InputChanged:Connect(function(io, processed)
		local L = cfg()
		local t = io.UserInputType
		if t == Enum.UserInputType.Touch then
			local cam = workspace.CurrentCamera
			local w = cam and cam.ViewportSize.X or 0
			if not processed and w > 0 and io.Position.X > w * (L.DRAG_TOUCH_FROM or 0.35) and io.Delta.Magnitude >= 1 then
				Look.noteDrag()
			end
		elseif t == Enum.UserInputType.MouseMovement then
			if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) and io.Delta.Magnitude >= 1 then
				Look.noteDrag()
			end
		elseif io.KeyCode == Enum.KeyCode.Thumbstick2 then
			if Vector2.new(io.Position.X, io.Position.Y).Magnitude > (L.DRAG_STICK or 0.2) then
				Look.noteDrag()
			end
		end
	end)
end

-- ---------------------------------------------------------------- the aim

-- the point `ahead` studs along the route from where the avatar stands (nearest route point, flat)
local function alongRoute(route: { Vector3 }, me: Vector3, ahead: number): Vector3?
	if #route < 2 then
		return nil
	end
	local best, bi = math.huge, 1
	for i, p in ipairs(route) do
		local d = flat(p - me).Magnitude
		if d < best then
			best, bi = d, i
		end
	end
	local left = ahead
	for i = bi, #route - 1 do
		local a, b = route[i], route[i + 1]
		local seg = (b - a).Magnitude
		if seg >= left and seg > 1e-6 then
			return a:Lerp(b, left / seg)
		end
		left -= seg
	end
	return route[#route]
end

-- the aim point of a name now; nil = not known yet (wait). `waited` = seconds the route has been waited for.
local function aimOf(name: string, waited: number): Vector3?
	local L = cfg()
	local me = hrpPos()
	if name == "bagBoss" and me and deps.trail then
		local snap = deps.trail.snapshot()
		if snap and snap.key == "bagBoss" then
			local p = alongRoute(snap.route or {}, me, L.AHEAD_STUDS or 40)
			if p then
				return p
			end
			if snap.computing and waited < (L.ROUTE_WAIT_S or 1) then
				return nil
			end
		elseif waited < (L.ROUTE_WAIT_S or 1) then
			return nil -- the trail has not been set for this step yet
		end
	end
	return deps.aimPoint(name)
end
Look.aimOf = aimOf

-- ---------------------------------------------------------------- the poll

function Look.init(d: any)
	Config = require(ReplicatedStorage.Shared.Config)
	deps = d or {}
	inited = true
	listen()
end

function Look.noteBeat()
	lastBeatAt = os.clock()
end

function Look.poll(aimName: string?, stepNo: number?)
	if not inited then
		return
	end
	local L = cfg()
	local now = os.clock()
	if L.ENABLED ~= true or aimName == nil or L.STEPS == nil or L.STEPS[aimName] ~= true then
		if entryKey ~= nil then
			entryKey = nil
			stopTurn(false)
		end
		return
	end
	local key = ("%s:%s"):format(aimName, tostring(stepNo))
	local target = deps.aimPoint(aimName)
	local me = hrpPos()
	if key ~= entryKey then
		entryKey, entryAt, entryTurned = key, now, false
		nudges, lastProgressAt = 0, now
		markPos = me
		stopTurn(false)
		stats.nudges = 0
	end
	if not (me and target) then
		return
	end
	local canTurn = deps.canTurn == nil or deps.canTurn()
	local offLimit = L.OFF_DEG or 25
	local quiet = L.QUIET_AFTER_HUSS_S or 3

	-- progress: the player got PROGRESS_STUDS nearer to the target since the last mark. Both distances are to the target as it is NOW, so a roaming boss that
	-- wanders is not progress (measured: the boss moving reset the timer and no nudge ever came). Walking 3 x that far without getting nearer moves the mark.
	local step = L.PROGRESS_STUDS or 8
	if markPos == nil then
		markPos = me
	end
	if flat(target - markPos).Magnitude - flat(target - me).Magnitude >= step then
		markPos, lastProgressAt = me, now
	elseif flat(me - markPos).Magnitude >= step * 3 then
		markPos = me
	end

	-- T1 under the loading cover: SNAP, again whenever the camera drifts off
	if aimName == "bagPad" and coverUp() then
		lastProgressAt = now
		local off = offDeg(target)
		stats.lastAimDeg = off
		if canTurn and off and off > offLimit and now - lastDragAt > 0.5 then
			startTurn(target, true)
		end
		entryTurned = true -- nothing eased after the cover: only the nudge
		return
	end

	-- the one eased turn on entering the step: T5, or T2/T3 walking back to the bag (T1 itself got its snap under the cover)
	if not entryTurned and canTurn and (aimName == "bagBoss" or stepNo ~= 1) and now - entryAt >= (L.DELAY_S or 0.4) then
		local p = aimOf(aimName, now - entryAt - (L.DELAY_S or 0.4))
		if p then
			entryTurned = true
			local off = offDeg(p)
			stats.lastAimDeg = off
			if off and off > offLimit and now - lastDragAt > 0.5 then
				startTurn(p, false)
			end
		end
	end

	-- the nudge: no progress for IDLE_S -> the pulse and one eased turn; at most MAX_NUDGES per step entry
	if nudges < (L.MAX_NUDGES or 3) and now - lastProgressAt >= (L.IDLE_S or 8) then
		nudges += 1
		stats.nudges = nudges
		lastProgressAt = now
		if deps.pulse then
			pcall(deps.pulse)
		end
		if canTurn and now - lastBeatAt > quiet and now - lastDragAt > (L.IDLE_S or 8) then
			local p = aimOf(aimName, math.huge)
			local off = p and offDeg(p)
			stats.lastAimDeg = off
			if p and off and off > offLimit then
				startTurn(p, false)
			end
		end
	end
end

function Look.snapshot()
	return { turns = stats.turns, snaps = stats.snaps, nudges = stats.nudges, stops = stats.stops, lastAimDeg = stats.lastAimDeg, running = turnState ~= nil, aim = stats.aim, key = entryKey, settling = settle ~= nil, follow = follow, holds = holdStats.holds, follows = holdStats.follows, framesHeld = holdStats.framesHeld, capped = holdStats.capped }
end

-- checks only: a turn toward `p` now, as a poll would start it (the Follow-camera check uses it to point the camera away; a plain CFrame write does not
-- stay on a Follow camera)
function Look._turnTo(p: Vector3, snap: boolean): boolean
	return startTurn(p, snap == true)
end

-- checks only: forget what was counted and restart the watch of the current step
function Look.reset()
	unbind()
	stats.turns, stats.snaps, stats.nudges, stats.stops, stats.lastAimDeg, stats.aim = 0, 0, 0, 0, nil, nil
	holdStats.holds, holdStats.follows, holdStats.framesHeld, holdStats.capped = 0, 0, 0, 0
	entryKey, nudges, lastDragAt, lastBeatAt = nil, 0, -math.huge, -math.huge
end

return Look
