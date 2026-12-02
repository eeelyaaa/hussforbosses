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
-- M7 CARRY_STACK (scripter E, W2; requirements/m7-carry-stack.md 2.7; the manager: "stacked on head"): Carry.State.stack (bottom to top,
--   sent with 2 or more) draws a PILE: each boss Config.CarryStack.heightFor(n) tall (6 / 5 / 4), STACK_GAP between one's feet and the
--   head of the one below, the TOP as before (always-on outline, the one label "LEVEL n x2"), the lower ones ranked outline candidates
--   with no label, each level's "carryRock" ROCK_LAG later in its cycle. A dropped pile lies at dropPos side by side with ONE plate. The
--   pile is rebuilt whenever the stack changes (a win on top, a place from the top). No stack field = exactly the single carry above.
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
local CS = Config.CarryStack -- M7 CARRY_STACK

local Carry = {}
local views, avatar, moves = nil, nil, nil
local S = { name = "none" } -- the server's last state: name, uid, creatureId, dropPos, graceEnds
local carried = nil -- { model, uid, key, rp, raw, written }  (the TOP boss)
local pile = nil -- M7 CARRY_STACK: { key, recs = { { model, uid, rp, raw, written } } }: the bosses UNDER the top, bottom first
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

-- M7 CARRY_STACK: a stack's identity (uids and levels bottom to top), nil for fewer than 2: a change redraws the pile.
local function stackKey(list): string?
	if typeof(list) ~= "table" or #list < 2 then
		return nil
	end
	local t = {}
	for _, e in ipairs(list) do
		table.insert(t, tostring(e.uid or e.creatureId) .. ":" .. tostring(e.level) .. ":" .. tostring(e.variant or ""))
	end
	return table.concat(t, ";")
end

-- Height of each boss in a pile of n (one boss: today's MAX_HEIGHT).
local function heightFor(n: number): number
	if n >= 2 and CS and type(CS.heightFor) == "function" then
		return CS.heightFor(n)
	end
	return CFG.MAX_HEIGHT
end

local function modelH(m: Model): number
	local h = m:GetAttribute("H")
	return if typeof(h) == "number" then h else m:GetExtentsSize().Y
end

local function gap(): number
	return if CS and typeof(CS.STACK_GAP) == "number" then CS.STACK_GAP else CFG.HEAD_GAP
end

-- The head target raised over the models below (each its height plus the gap).
local function raised(base: CFrame, below: { any }?): CFrame
	local up = 0
	for _, r in ipairs(below or {}) do
		if r.model and r.model.Parent then
			up += modelH(r.model) + gap()
		end
	end
	return if up > 0 then base + Vector3.new(0, up, 0) else base
end

-- Where the TOP boss's feet go (over the pile, if any).
local function topTarget(): CFrame?
	local t = headTarget()
	if not t then
		return nil
	end
	return raised(t, pile and pile.recs)
end

local function clearPile()
	if pile then
		for _, r in ipairs(pile.recs) do
			if moves and r.model.Parent then
				call(moves, "stop", r.model)
			end
			BossVisuals.outline(r.model, false)
			r.model:Destroy()
		end
		pile = nil
	end
end

local function clearCarried()
	if carried then
		if moves and carried.model.Parent then
			call(moves, "stop", carried.model)
		end
		carried.model:Destroy()
		carried = nil
	end
	clearPile()
end

-- A dropped record (the lying boss, its plate, M7: the other bosses of the pile) is gone.
local function destroyDropped(d)
	if not d then
		return
	end
	for _, m in ipairs(d.extra or {}) do
		BossVisuals.outline(m, false)
		m:Destroy()
	end
	BossVisuals.outline(d.model, false)
	d.model:Destroy()
	d.anchor:Destroy()
end

local function clearDropped()
	if dropped then
		destroyDropped(dropped)
		dropped = nil
	end
	if grabShown then
		grabShown = false
		call(views.Prompts, "hide", "grab")
	end
end

-- "LEVEL n", and with 2 or 3 on the head (M7 CARRY_STACK) the skin's count beside it ("x2"; Names.ui.carry.stackCount, nothing if the
-- skin has no such line yet).
local function levelText(level, count: number?): string
	local line = Skin.get("Names.ui.boss.level") or ""
	local text = (string.gsub(line, "{n}", tostring(level or 1)))
	if typeof(count) == "number" and count >= 2 then
		local okL, xline = pcall(Skin.get, "Names.ui.carry.stackCount")
		if okL and type(xline) == "string" and xline ~= "" then
			text = text .. " " .. (string.gsub(xline, "{n}", tostring(count)))
		end
	end
	return text
end

-- A studs-sized "LEVEL n" over the carried boss (shrinks with distance like the world).
local function addLevelLabel(model: Model, level: any?, count: number?) -- REL-CARRY-12: level given by CarryOthers; the local carry reads S.level
	if level == nil then
		level = S.level
	end
	if count == nil and model == (carried and carried.model) then
		count = S.stack and #S.stack or nil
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
	label.Text = levelText(level, count)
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

-- M7 CARRY_STACK: the bosses under the top (S.stack minus its last entry), stood one on another on the head. Returns false when a model
-- could not be made yet (no template): reconcile tries again.
local function buildPile(list, key): boolean
	clearPile()
	local base = headTarget()
	if not base or typeof(list) ~= "table" or #list < 2 then
		return base ~= nil
	end
	local h = heightFor(#list)
	local recs = {}
	for i = 1, #list - 1 do
		local e = list[i]
		local model = typeof(e.creatureId) == "string" and BossVisuals.make(e.creatureId, h) or nil
		if not model then
			for _, r in ipairs(recs) do
				r.model:Destroy()
			end
			return false
		end
		model:PivotTo(raised(base, recs))
		markTitan(model, e.variant)
		BossVisuals.outline(model, true) -- a ranked candidate (Config.Perf.OUTLINE_BUDGET); only the top keeps `always`
		model:SetAttribute("CarryStackUid", e.uid)
		model:SetAttribute("CarryStackLevel", i)
		local rec = { model = model, uid = e.uid, rp = model:GetPivot(), raw = nil, written = nil }
		table.insert(recs, rec)
		local lag = (i - 1) * (if CS and typeof(CS.ROCK_LAG) == "number" then CS.ROCK_LAG else 0)
		BossVisuals.whenWarm(model, function()
			if not model.Parent then
				return
			end
			call(moves, "loop", model, "carryRock", { phase = lag })
			if typeof(S.speed) == "number" then
				call(moves, "setSpeed", model, S.speed / CFG.CARRY)
			end
		end)
	end
	pile = { key = key, recs = recs }
	return true
end

local function attach(creatureId: string)
	if carried then
		if moves and carried.model.Parent then
			call(moves, "stop", carried.model)
		end
		carried.model:Destroy()
		carried = nil
	end
	local n = if S.stack then #S.stack else 1
	if S.key ~= (pile and pile.key) then
		if not buildPile(S.stack, S.key) then
			return
		end
	end
	local target = topTarget()
	local model = BossVisuals.make(creatureId, heightFor(n))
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
	carried = { model = model, uid = S.uid, key = S.key, rp = model:GetPivot(), raw = nil, written = nil }
	carried.label = addLevelLabel(model, S.level, n)
	-- M6 PERF-F: a carried boss starts rocking once its moves are warm (at once when it was just fought, the usual case; after a rejoin
	-- mid-carry it rests on the head for about a second while they are built over frames)
	BossVisuals.whenWarm(model, function()
		if not (carried and carried.model == model) then
			return
		end
		local lag = (n - 1) * (if CS and typeof(CS.ROCK_LAG) == "number" then CS.ROCK_LAG else 0) -- M7: the top lags the most
		call(moves, "loop", model, "carryRock", { phase = lag })
		if typeof(S.speed) == "number" then
			call(moves, "setSpeed", model, S.speed / CFG.CARRY)
		end
	end)
	call(avatar, "carryHold", true)
end

-- Re-bases one record's raw pose (set by BossMoves each Heartbeat) onto target.
local function rebase(r, target: CFrame)
	local body = r.model.PrimaryPart
	if not body then
		return
	end
	if r.written == nil or body.CFrame ~= r.written then
		r.raw = body.CFrame
	end
	body.CFrame = target * r.rp:Inverse() * r.raw
	r.written = body.CFrame
end

-- Re-bases the model's raw pose (set by BossMoves each Heartbeat) onto the head (M7: the pile first, bottom up, then the top over it).
local function followHead()
	local c = carried
	if pile then
		local base = headTarget()
		if base then
			local below = {}
			for _, r in ipairs(pile.recs) do
				if r.model.Parent then
					rebase(r, raised(base, below))
				end
				table.insert(below, r)
			end
		end
	end
	if not c then
		return
	end
	local body = c.model.PrimaryPart
	local target = topTarget()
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
-- M7 CARRY_STACK: p.stack (bottom to top, 2 or more) lays the other bosses of the pile beside the top one, side by side across the
-- way the dropper faced; one plate for the pile (one shared timer).
local function buildDropped(p, look: Vector3)
	local dropPos = p.dropPos
	local list = if typeof(p.stack) == "table" and #p.stack >= 2 then p.stack else nil
	local model = BossVisuals.make(p.creatureId, if list then heightFor(#list) else CFG.MAX_HEIGHT)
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
	local extra = {}
	if list then
		local across = Vector3.new(-look.Unit.Z, 0, look.Unit.X)
		local step = math.max(model:GetExtentsSize().X, 3) + 0.5
		for i = 1, #list - 1 do
			local e = list[i]
			local m = typeof(e.creatureId) == "string" and BossVisuals.make(e.creatureId, heightFor(#list)) or nil
			if m then
				markTitan(m, e.variant)
				BossVisuals.outline(m, true)
				m:SetAttribute("CarryStackUid", e.uid)
				local side = if i % 2 == 1 then 1 else -1
				local off = across * step * math.ceil(i / 2) * side
				local mlift = m:GetExtentsSize().Z / 2
				local mat = dropPos + off + Vector3.new(0, mlift, 0)
				m:PivotTo(CFrame.lookAt(mat, mat + look.Unit) * CFrame.Angles(math.rad(90), 0, 0))
				table.insert(extra, m)
			end
		end
	end
	return { model = model, uid = p.uid, key = stackKey(list), extra = extra, plate = plate, label = label, bar = bar, anchor = anchor, total = CFG.GRAB_S }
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
	-- M7 CARRY_STACK: a win on top of a carried stack hops too, to the top of the pile (the pile under it is drawn first)
	if S.key then
		buildPile(S.stack, S.key)
		target = topTarget()
	end
	local stackAdd = S.prev == "carrying" and S.key ~= nil and (S.prevN or 0) < #S.stack -- grew: a win went on top (not a place)
	if p.origin == "fight" and recentWin(id) and source and target and not sources[source] and (S.prev == "none" or stackAdd) then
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

-- M7 W2 merge (PET_PROMPTS, m7-spec 7.3): Rocket Duck owners see "FULL SPEED" for a second at a pickup (Ui/BonusChips decides: flag on and
-- the pet owned; nothing for anyone else). Screen chip under the HUD's centre; the speed lines are the animator's (Feel).
local DUCK_CHIP_S = 1
local function duckChip()
	local okB, BonusChips = pcall(require, script.Parent.Parent.Ui.BonusChips)
	local okH, Hud = pcall(require, script.Parent.Parent.Ui.Hud)
	if not (okB and okH and type(BonusChips) == "table" and type(Hud) == "table" and type(Hud.root) == "function") then
		return
	end
	if not BonusChips.active("pet_zoom") then
		return
	end
	local okR, hudRoot = pcall(Hud.root)
	if not okR or not hudRoot then
		return
	end
	local okM, plate = pcall(BonusChips.make, hudRoot, "pet_zoom", "duck")
	if okM and plate then
		plate.Name = "DuckChip"
		plate.AnchorPoint = Vector2.new(0.5, 0.5)
		plate.Position = UDim2.fromScale(0.5, 0.62)
		plate.ZIndex = 30
		task.delay(DUCK_CHIP_S, function()
			plate:Destroy()
		end)
	end
end

local function onState(p)
	if typeof(p) ~= "table" or typeof(p.state) ~= "string" then
		return
	end
	S.prev = S.name
	local prevN = if S.stack then #S.stack elseif S.name == "carrying" then 1 else 0
	S = {
		name = p.state, uid = p.uid, creatureId = p.creatureId, dropPos = p.dropPos, graceEnds = p.graceEnds, prev = S.name,
		origin = p.origin, level = p.level, bought = p.bought, speed = p.speed,
		variant = if p.variant == "titan" then "titan" else nil, -- M4-F10-1: a carried Titan
		stack = if typeof(p.stack) == "table" and #p.stack >= 2 then p.stack else nil, -- M7 CARRY_STACK (bottom to top)
		stackFirst = p.stackFirst == true or nil, -- M7: the first stacked win ever (the gui-designer's one-time pop reads Carry.info)
	}
	S.key = stackKey(S.stack)
	S.prevN = prevN
	if p.state == "carrying" and carried and carried.model.Parent and S.prev == "carrying" and carried.uid == p.uid and carried.key == S.key then
		-- the same carry re-sent (Fast Carry bought, a level change): update, do not rebuild
		if carried.label then
			carried.label.Text = levelText(S.level, S.stack and #S.stack or nil)
		end
		if typeof(S.speed) == "number" then
			call(moves, "setSpeed", carried.model, S.speed / CFG.CARRY)
			for _, r in ipairs(pile and pile.recs or {}) do
				call(moves, "setSpeed", r.model, S.speed / CFG.CARRY)
			end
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
		if S.prev ~= "carrying" then
			task.spawn(duckChip) -- M7: a pickup (not a re-send or a stack add)
		end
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
		if carried and (carried.uid ~= S.uid or carried.key ~= S.key or not carried.model.Parent) then
			clearCarried()
		end
		if pile and pile.key ~= S.key and not (hop and hop.uid == S.uid) then
			clearPile() -- M7: the stack changed under a top that stayed (attach rebuilds it)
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
	elseif carried or pile then
		clearCarried()
	end
	if S.name == "dropped" then
		if dropped and (dropped.uid ~= S.uid or dropped.key ~= S.key or not dropped.model.Parent) then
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

-- M7 CARRY_STACK: true while the head is full (carrying, and as many bosses as the server's limit: Player attribute CarryLimit, 1 when
-- the flag is off). Controllers/Fight keeps FIGHT live while this is false (the server refuses 'carrying' at the limit anyway).
function Carry.full(): boolean
	if S.name ~= "carrying" then
		return false
	end
	local lp = Players.LocalPlayer
	local lim = lp and lp:GetAttribute("CarryLimit")
	local n = if S.stack then #S.stack else 1
	return n >= (if typeof(lim) == "number" then lim else 1)
end

-- M7 CARRY_STACK: how many bosses are on the head (0 with none; 1 with one).
function Carry.count(): number
	if S.stack then
		return #S.stack
	end
	return if S.name == "carrying" or S.name == "dropped" then 1 else 0
end

-- What Base's Sell and Swap need (and the check reads): the server's last Carry.State. M7: + stack (bottom to top, 2 or more), count.
function Carry.info()
	return { state = S.name, uid = S.uid, creatureId = S.creatureId, level = S.level, bought = S.bought, origin = S.origin, speed = S.speed, variant = S.variant, stack = S.stack, count = Carry.count(), stackFirst = S.stackFirst } -- REL-CARRY-2: variant for the DROP card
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
		-- M7 CARRY_STACK: how many bosses the server says / this client draws, the pile's height (feet of the bottom to the top's head)
		count = if S.stack then #S.stack elseif S.name == "carrying" or S.name == "dropped" then 1 else 0,
		drawn = (if carried then 1 else 0) + (if pile then #pile.recs else 0),
		droppedN = if dropped then 1 + #(dropped.extra or {}) else 0,
		pileH = (function()
			if not carried or not carried.model.Parent then
				return nil
			end
			local t = 0
			for _, rr in ipairs(pile and pile.recs or {}) do
				t += modelH(rr.model) + gap()
			end
			return math.floor((t + modelH(carried.model)) * 100 + 0.5) / 100
		end)(),
	}
end

-- REL-CARRY-12: the pieces Controllers/CarryOthers draws another player's carry with, so both views are the same model, size,
-- label, Titan look and drop plate.
-- M7 CARRY_STACK: + heightFor, stackKey, destroyDropped (a dropped record with its pile), raised (the target over a pile's records).
Carry.build = {
	levelLabel = addLevelLabel, levelText = levelText, titan = markTitan, dropped = buildDropped, destroyDropped = destroyDropped,
	heightFor = heightFor, stackKey = stackKey, raised = raised, modelH = modelH,
}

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
