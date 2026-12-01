--!nonstrict
-- Controllers/Carry: the carried, dropped and (via Base) placed boss as client visuals of the server's Carry.State
-- (m1-contract.md B, C; m1-carry-base-income.md). The server owns every result; this module shows and asks.
--   carrying : the boss clone stands on the head (feet Config.Carry.HEAD_GAP above it, never over MAX_HEIGHT tall),
--              BossMoves "carryRock" (leans back 8, rocks 4), Avatar.carryHold(true). After a won fight the pad boss
--              plays "defeat" with its hop onto the head first, then the clone takes over and the pad boss is hidden
--              until its deadline (Zones.PadBeaten retired with the pads: roamers fade and return in BossVisuals).
--   dropped  : the clone lies on its back at dropPos with a white square timer plate (seconds left to graceEnds); the
--              Grab prompt shows while the server would accept (dropper, before graceEnds, within GRAB_RANGE).
--   Grab     : the prompt or interact (E / X) sends Carry.Grab { uid }.
-- The body is moved by BossMoves each Heartbeat (Body.CFrame = rest pivot x pose); each RenderStepped this module re-bases
-- the raw pose onto the head: world = target * restPivot^-1 * raw.
-- M2-12: Carry.State { origin, level, bought, speed } is kept (Carry.info()): Base's Sell and Swap read the level and
--   the bought mark from it; the carried boss shows a "LEVEL n" label over its head (a studs-sized world label); the rock follows the
--   server's carry speed (12, 16 with Fast Carry: BossMoves.setSpeed(model, speed / Config.Carry.CARRY)).
-- API: Carry.init(deps{Avatar, BossMoves, Prompts}), Carry.state() -> name, uid, creatureId, Carry.info(), Carry.snapshot().
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared:WaitForChild("Net"))
local Skin = require(Shared.Skin)
local Clock = require(script.Parent.Clock)
local BossVisuals = require(script.Parent.BossVisuals)
local Input = require(script.Parent.Input)
local Fight = require(script.Parent.Fight)
local Kit = require(script.Parent.Parent.Ui.Kit)
local WorldLabel = require(script.Parent.Parent.Ui.WorldLabel)

local C = Skin.Tokens.colors
local CFG = Config.Carry

local Carry = {}
local views, avatar, moves = nil, nil, nil
local S = { name = "none" } -- the server's last state: name, uid, creatureId, dropPos, graceEnds
local carried = nil -- { model, uid, rp, raw, written }
local dropped = nil -- { model, uid, plate, label, bar, anchor }
local hopping = false
-- REL-CARRY-7 (the manager's playtest, 2026-11-30: "if you drop something, then fight another one and pick it up, it doesn't go on top of
-- your character"): the head copy used to be built ONLY when the defeat hop's onDone ran. A captured rolling roamer leaves for everyone at
-- the win (Roam leg x, 0.5 s fade) and BossVisuals.destroyBoss -> BossMoves.stop dropped the 0.8 s defeat overlay with its onDone
-- unrun, so the carry was never drawn (server: carrying; client: nothing on the head) until the next Carry.State. Now the view follows
-- the server's last Carry.State every frame (reconcile): a carry whose uid is not drawn is drawn (after the hop, or at its deadline);
-- a drawn uid the state no longer names is removed; same for the dropped boss.
local hop = nil -- { uid, deadline, source } while the defeat hop owns the first moment of a carry
local HOP_MAX_S = 1.2 -- the defeat is 0.8 s (Moves.LENGTHS.defeat); past this the head copy is drawn whatever the hop did
local nextTry = 0 -- a failed build (no template yet, no head) is tried again at most 4 times a second
local sources = {} -- hidden pad boss -> deadline (os.clock) before which it stays hidden
local padDeadline = {} -- padId -> os.clock deadline from Zones.PadBeaten
local grabShown = false
local pendingUntil = 0
local lastReport = 0

local function call(target, method, ...)
	if target and type(target[method]) == "function" then
		local ok, err = pcall(target[method], ...)
		if not ok then
			warn(("[HFB] Carry: %s failed: %s"):format(method, tostring(err)))
		end
	end
end

local function character()
	return Players.LocalPlayer and Players.LocalPlayer.Character
end
local function root(): BasePart?
	local c = character()
	return c and c:FindFirstChild("HumanoidRootPart")
end

-- Where the boss's feet go: on top of the head, facing where the player faces.
local function headTarget(): CFrame?
	local c = character()
	local head = c and c:FindFirstChild("Head")
	local r = root()
	if not (head and r) then
		return nil
	end
	local pos = head.Position + Vector3.new(0, head.Size.Y / 2 + CFG.HEAD_GAP, 0)
	local look = Vector3.new(r.CFrame.LookVector.X, 0, r.CFrame.LookVector.Z)
	if look.Magnitude < 1e-3 then
		look = Vector3.new(0, 0, -1)
	end
	return CFrame.lookAt(pos, pos + look.Unit)
end

local function clearCarried()
	if carried then
		if moves and carried.model.Parent then
			call(moves, "stop", carried.model)
		end
		carried.model:Destroy()
		carried = nil
	end
end

local function clearDropped()
	if dropped then
		dropped.model:Destroy()
		dropped.anchor:Destroy()
		dropped = nil
	end
	if grabShown then
		grabShown = false
		call(views.Prompts, "hide", "grab")
	end
end

local function levelText(level): string
	local line = Skin.get("Names.ui.boss.level") or ""
	return (string.gsub(line, "{n}", tostring(level or 1)))
end

-- A studs-sized "LEVEL n" over the carried boss (shrinks with distance like the world).
local function addLevelLabel(model: Model, level: any?) -- REL-CARRY-12: level given by CarryOthers; the local carry reads S.level
	if level == nil then
		level = S.level
	end
	local body = model.PrimaryPart
	if not body then
		return
	end
	local h = model:GetAttribute("H")
	local gui = WorldLabel.new({
		name = "CarryLevel",
		adornee = body,
		studsW = 6,
		studsH = 1.4,
		offset = Vector3.new(0, (if typeof(h) == "number" then h else 4) * 0.5 + 1.5, 0),
		maxDistance = 100,
	})
	local label = Instance.new("TextLabel")
	label.Name = "Level"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = Kit.Font()
	label.TextScaled = true
	label.TextColor3 = C.white
	label.Text = levelText(level)
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = C.ink
	stroke.Parent = label
	return label
end

local function markTitan(model: Model, variant: any) -- M4-F10-3 (applied at M4 integration): tint + the modest aura on a carried Titan
	if variant ~= "titan" then
		return
	end
	model:SetAttribute("Variant", "titan")
	local okF, Fx = pcall(require, script.Parent.BossFx)
	if okF and type(Fx) == "table" and type(Fx.add) == "function" then
		pcall(Fx.add, model)
	end
end

local function attach(creatureId: string)
	clearCarried()
	local target = headTarget()
	local model = BossVisuals.make(creatureId, CFG.MAX_HEIGHT)
	if not (model and target) then
		if model then
			model:Destroy()
		end
		return
	end
	model:PivotTo(target)
	BossVisuals.outline(model, true, { always = true }) -- the carried boss always holds its outline (the experiment: Config.Perf.BOSS_OUTLINE)
	markTitan(model, S.variant)
	model:SetAttribute("CarryUid", S.uid) -- REL-CARRY-7: which carry this head copy draws (checks read it)
	carried = { model = model, uid = S.uid, rp = model:GetPivot(), raw = nil, written = nil }
	carried.label = addLevelLabel(model)
	-- M6 PERF-F: a carried boss starts rocking once its moves are warm (at once when it was just fought, the usual case; after a rejoin
	-- mid-carry it rests on the head for about a second while they are built over frames)
	BossVisuals.whenWarm(model, function()
		if not (carried and carried.model == model) then
			return
		end
		call(moves, "loop", model, "carryRock", { phase = 0 })
		if typeof(S.speed) == "number" then
			call(moves, "setSpeed", model, S.speed / CFG.CARRY)
		end
	end)
	call(avatar, "carryHold", true)
end

-- Re-bases the model's raw pose (set by BossMoves each Heartbeat) onto the head.
local function followHead()
	local c = carried
	if not c then
		return
	end
	local body = c.model.PrimaryPart
	local target = headTarget()
	if not (body and target) then
		return
	end
	if c.written == nil or body.CFrame ~= c.written then
		c.raw = body.CFrame -- a fresh pose from BossMoves
	end
	body.CFrame = target * c.rp:Inverse() * c.raw
	c.written = body.CFrame
	local at = c.model:GetPivot().Position
	c.err = (at - target.Position).Magnitude -- after the write: where the clone stands against the head, same frame
	c.at = at
end

-- The dropped boss and its timer plate (REL-CARRY-12: shared with CarryOthers, which draws another player's drop the same way).
-- p: { creatureId, variant?, dropPos, uid }; look: the flat direction the dropper faced. Returns the record or nil.
local function buildDropped(p, look: Vector3)
	local dropPos = p.dropPos
	local model = BossVisuals.make(p.creatureId, CFG.MAX_HEIGHT)
	if not (model and typeof(dropPos) == "Vector3") then
		if model then
			model:Destroy()
		end
		return nil
	end
	markTitan(model, p.variant)
	BossVisuals.outline(model, true)
	local lift = model:GetExtentsSize().Z / 2
	if look.Magnitude < 1e-3 then
		look = Vector3.new(0, 0, -1)
	end
	-- on its back: tipped fully back (+X) from facing the way the player faced when it fell
	local at = dropPos + Vector3.new(0, lift, 0)
	model:PivotTo(CFrame.lookAt(at, at + look.Unit) * CFrame.Angles(math.rad(90), 0, 0))
	-- timer plate: a white square with the seconds left and a draining bar
	local anchor = Instance.new("Part")
	anchor.Name = "DropPlate"
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Position = dropPos + Vector3.new(0, lift * 2 + 2.2, 0)
	anchor.Parent = BossVisuals.fx()
	local gui = WorldLabel.new({ name = "DropPlate", adornee = anchor, studsW = 4, studsH = 4 })
	local plate = Instance.new("Frame")
	plate.Name = "Plate"
	plate.Size = UDim2.fromScale(1, 1)
	plate.BackgroundColor3 = C.white
	plate.BorderSizePixel = 0
	plate.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = C.ink
	stroke.Parent = plate
	local label = Instance.new("TextLabel")
	label.Name = "Seconds"
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, 0, 0.7, 0)
	label.FontFace = Kit.Font()
	label.TextScaled = true
	label.TextColor3 = C.ink
	label.Text = tostring(math.ceil(CFG.GRAB_S))
	label.Parent = plate
	local track = Instance.new("Frame")
	track.Name = "BarTrack"
	track.Position = UDim2.new(0.1, 0, 0.78, 0)
	track.Size = UDim2.new(0.8, 0, 0.12, 0)
	track.BackgroundColor3 = C.pipEmpty
	track.BorderSizePixel = 0
	track.Parent = plate
	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.Size = UDim2.fromScale(1, 1)
	bar.BackgroundColor3 = C.alarmOrange
	bar.BorderSizePixel = 0
	bar.Parent = track
	return { model = model, uid = p.uid, plate = plate, label = label, bar = bar, anchor = anchor, total = CFG.GRAB_S }
end

local function makeDropped(p)
	clearDropped()
	local r = root()
	local look = r and Vector3.new(r.CFrame.LookVector.X, 0, r.CFrame.LookVector.Z) or Vector3.new(0, 0, -1)
	dropped = buildDropped(p, look)
end

local function hideSource(source: Model, padId)
	local deadline = padId and padDeadline[padId]
	if deadline and os.clock() >= deadline then
		return -- the pad's boss is already due back
	end
	BossVisuals.hide(source)
	sources[source] = deadline or math.huge
	if deadline then
		task.delay(deadline - os.clock(), function()
			if sources[source] and source.Parent then
				-- restoreSource is defined below; called through the module table
				Carry._restore(source)
			end
		end)
	end
end

local function restoreSource(source: Model)
	if not sources[source] then
		return
	end
	sources[source] = nil
	call(moves, "stop", source)
	BossVisuals.show(source)
	call(moves, "startPadIdle", source)
end

Carry._restore = function(source)
	restoreSource(source)
end

local function recentWin(creatureId: string): boolean
	local ev = Fight.log[#Fight.log]
	return ev ~= nil and ev.kind == "end" and ev.data.how == "win" and os.clock() - ev.at < 3
end

local function startCarrying(p)
	clearDropped()
	local uid, id = p.uid, p.creatureId
	if typeof(id) ~= "string" then
		return
	end
	local source = BossVisuals.source(id)
	local target = headTarget()
	-- REL-CARRY-7: only a fight carry hops (a crate or spot carry within 3 s of a win used to hop a world boss too)
	if p.origin == "fight" and recentWin(id) and source and target and not sources[source] and S.prev == "none" then
		hopping = true
		hop = { uid = uid, deadline = os.clock() + HOP_MAX_S, source = source }
		call(avatar, "carryHold", true)
		call(moves, "play", source, "defeat", {
			hopTo = target.Position,
			onDone = function()
				if source.Parent then
					local padId = source.Parent:GetAttribute("PadId")
					hideSource(source, padId)
				end
				if hop and hop.uid == uid then
					hop = nil
					hopping = false
				end
				if S.name == "carrying" and S.uid == uid and not (carried and carried.uid == uid and carried.model.Parent) then
					attach(id)
				end
			end,
		})
	else
		attach(id)
	end
end

local function onState(p)
	if typeof(p) ~= "table" or typeof(p.state) ~= "string" then
		return
	end
	S.prev = S.name
	S = {
		name = p.state, uid = p.uid, creatureId = p.creatureId, dropPos = p.dropPos, graceEnds = p.graceEnds, prev = S.name,
		origin = p.origin, level = p.level, bought = p.bought, speed = p.speed,
		variant = if p.variant == "titan" then "titan" else nil, -- M4-F10-1: a carried Titan
	}
	if p.state == "carrying" and carried and carried.model.Parent and S.prev == "carrying" and carried.uid == p.uid then
		-- the same carry re-sent (Fast Carry bought, a level change): update, do not rebuild
		if carried.label then
			carried.label.Text = levelText(S.level)
		end
		if typeof(S.speed) == "number" then
			call(moves, "setSpeed", carried.model, S.speed / CFG.CARRY)
		end
		return
	end
	if p.state == "carrying" and S.prev == "carrying" and hop and hop.uid == p.uid then
		return -- the same carry re-sent while its hop is on the way: the hop (or reconcile at its deadline) draws it
	end
	hop, hopping = nil, false -- a new state ends any hop still waiting (its onDone checks the uid before it draws)
	if p.state == "carrying" then
		clearCarried()
		startCarrying(p)
	elseif p.state == "dropped" then
		clearCarried()
		call(avatar, "carryHold", false)
		makeDropped(p)
	else -- none, placed
		clearCarried()
		clearDropped()
		call(avatar, "carryHold", false)
	end
end

local function grabAccepted(): boolean
	local r = root()
	if S.name ~= "dropped" or not r or typeof(S.dropPos) ~= "Vector3" or typeof(S.graceEnds) ~= "number" then
		return false
	end
	return Clock.now() < S.graceEnds and (r.Position - S.dropPos).Magnitude <= CFG.GRAB_RANGE
end

local function requestGrab()
	if not grabAccepted() or os.clock() < pendingUntil then
		return
	end
	pendingUntil = os.clock() + 0.3
	Net.get("Carry", "Grab"):FireServer({ uid = S.uid })
end

-- REL-CARRY-7: the view is whatever the server's last Carry.State says, every frame, whatever happened to a hop, a build or the character.
local function reconcile()
	local now = os.clock()
	if S.name == "carrying" then
		if carried and (carried.uid ~= S.uid or not carried.model.Parent) then
			clearCarried()
		end
		if not carried then
			local src = hop and hop.source
			local hopAlive = src ~= nil and src.Parent ~= nil and moves ~= nil and type(moves.isPlaying) == "function" and moves.isPlaying(src, "defeat")
			if hop and hop.uid == S.uid and now < hop.deadline and hopAlive then
				-- the defeat hop is still on its way to the head (a source that left or was stopped ends the wait at once)
			elseif now >= nextTry and typeof(S.creatureId) == "string" then
				hop, hopping = nil, false
				nextTry = now + 0.25
				attach(S.creatureId)
			end
		end
	elseif carried then
		clearCarried()
	end
	if S.name == "dropped" then
		if dropped and (dropped.uid ~= S.uid or not dropped.model.Parent) then
			clearDropped()
		end
		if not dropped and now >= nextTry then
			nextTry = now + 0.25
			makeDropped(S)
		end
	elseif dropped then
		clearDropped()
	end
	if next(sources) ~= nil then
		for m in pairs(sources) do
			if not m.Parent or m:GetAttribute("CarryHidden") ~= true then
				sources[m] = nil -- pooled or shown again by BossVisuals: no longer ours to hide
			end
		end
	end
end

local function update()
	reconcile()
	followHead()
	if dropped then
		local left = (S.graceEnds or 0) - Clock.now()
		dropped.label.Text = tostring(math.max(0, math.ceil(left)))
		dropped.bar.Size = UDim2.fromScale(math.clamp(left / dropped.total, 0, 1), 1)
	end
	local want = grabAccepted()
	if want and not grabShown then
		grabShown = true
		call(views.Prompts, "show", "grab", Input.kind())
	elseif not want and grabShown then
		grabShown = false
		call(views.Prompts, "hide", "grab")
	end
end

function Carry.state()
	return S.name, S.uid, S.creatureId
end

-- What Base's Sell and Swap need (and the check reads): the server's last Carry.State.
function Carry.info()
	return { state = S.name, uid = S.uid, creatureId = S.creatureId, level = S.level, bought = S.bought, origin = S.origin, speed = S.speed, variant = S.variant } -- REL-CARRY-2: variant for the DROP card
end

function Carry.snapshot()
	local r = root()
	local d = carried and carried.err
	local t = headTarget()
	return {
		st = S.name,
		uid = S.uid,
		carried = carried ~= nil,
		headDist = d and math.floor(d * 100 + 0.5) / 100,
		rock = carried and moves and (moves.current(carried.model)) or nil,
		ht = t ~= nil,
		px = carried and carried.at and math.floor(carried.at.X * 10 + 0.5) / 10,
		pz = carried and carried.at and math.floor(carried.at.Z * 10 + 0.5) / 10,
		dropped = dropped ~= nil,
		plate = dropped and dropped.label.Text or nil,
		grab = grabShown,
		hop = hopping,
		lvl = carried and carried.label and carried.label.Text or nil,
		origin = S.origin,
		speed = S.speed,
		hidden = next(sources) ~= nil,
		dist = r and S.dropPos and math.floor((r.Position - S.dropPos).Magnitude * 10 + 0.5) / 10 or nil,
	}
end

-- REL-CARRY-12: the pieces Controllers/CarryOthers draws another player's carry with, so both views are the same model, size,
-- label, Titan look and drop plate.
Carry.build = { levelLabel = addLevelLabel, levelText = levelText, titan = markTitan, dropped = buildDropped }

function Carry.init(deps)
	views = deps.views or {}
	avatar, moves = deps.Avatar, deps.BossMoves
	BossVisuals.init()
	Net.get("Carry", "State").OnClientEvent:Connect(onState)
	-- (Zones.PadBeaten retired with the pads at the M3 W3 integration: a beaten roamer's fade and return are
	-- BossVisuals', from Zones.RoamBeaten; padDeadline stays empty.)
	Input.onInteract(function()
		if grabShown then
			requestGrab()
		end
	end)
	call(views.Prompts, "onPress", "grab", requestGrab)
	Input.onKindChanged(function(kind)
		if grabShown then
			call(views.Prompts, "show", "grab", kind)
		end
	end)
	RunService.RenderStepped:Connect(update)
	Players.LocalPlayer.CharacterAdded:Connect(function()
		clearCarried()
		clearDropped()
		hopping, hop = false, nil -- (reconcile draws the server's state again on the new character)
	end)
end

return Carry
