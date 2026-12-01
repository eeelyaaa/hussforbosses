--!nonstrict
-- Controllers/CarryOthers (REL-CARRY-12; the manager's two-device playtest, 2026-12-01: "other players don't see you carrying a boss
-- home... they should be able to"): every OTHER player's carried boss on their head, and their dropped boss on the ground with its
-- timer plate, drawn from the Carry* attributes Systems/Carry publishes on each Player (Shared/Net.lua, Carry entry). The local
-- player's own carry stays Controllers/Carry's (Carry.State); this module never draws the local player.
--   carrying : the same clone Carry draws (BossVisuals.make at Config.Carry.MAX_HEIGHT, "LEVEL n" label, Titan look), feet
--              HEAD_GAP over the carrier's head, facing where the carrier faces, rocking "carryRock" at the carrier's carry speed.
--   dropped  : the same lying boss and white seconds plate (Carry.build.dropped) at CarryDropPos until CarryGraceEnds; no Grab
--              prompt (only the dropper may grab).
-- Drawn only while the carrier's character (Head and HumanoidRootPart) exists on this client: a streamed-out or respawning carrier
-- loses the drawing at once; it comes back when the character does (a 4 Hz retry for wanted-but-not-drawn players only). The
-- outline: each model is an ordinary candidate of BossVisuals.outline (ranked by distance under Config.Perf.OUTLINE_BUDGET, as the
-- local dropped boss; `always` stays for this player's own fought and carried boss). Per frame: one re-base per drawn carried boss
-- (as Carry.followHead does for the local one) and one text write per drawn drop plate; nothing when nobody else carries.
-- API: CarryOthers.start(ctx) (AUTO_START), CarryOthers.snapshot() -> { [userId] = { st, carried, dropped, uid, headDist } } (checks),
-- CarryOthers.drawFor(player) (checks: re-read now).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Clock = require(script.Parent.Clock)
local BossVisuals = require(script.Parent.BossVisuals)
local CarryCtl = require(script.Parent.Carry)

local CFG = Config.Carry
local CarryOthers = { AUTO_START = true }

local moves = nil
local LocalPlayer = Players.LocalPlayer
local recs = {} -- player -> { st, uid, model?, rp, raw, written, err, label?, drop? (Carry.build.dropped record), char }
local dirty = {} -- player -> true: attributes changed, re-read next frame (every Carry* attribute of one server write has arrived)
local pending = {} -- player -> true: wants a drawing this client could not make yet (no character, no template)
local nextRetry = 0
local conns = {} -- player -> { RBXScriptConnection }

local function call(target, method, ...)
	if target and type(target[method]) == "function" then
		local ok, err = pcall(target[method], ...)
		if not ok then
			warn(("[HFB] CarryOthers: %s failed: %s"):format(method, tostring(err)))
		end
	end
end

-- A subject is a Player, or (Studio checks only, CarryOthers._addStandIn) a stand-in rig that carries the Carry* attributes itself and
-- is its own character: one play session has one player, so the observer path is checked on a rig.
local function charOf(s)
	if s:IsA("Player") then
		return s.Character
	end
	return if s.Parent then s else nil
end
local function alive(s): boolean
	if s:IsA("Player") then
		return s.Parent == Players
	end
	return s.Parent ~= nil
end
local function idOf(s): number
	if s:IsA("Player") then
		return s.UserId
	end
	return s:GetAttribute("StandInUserId") or -1
end

local function parts(player)
	local c = charOf(player)
	if c and not c:IsDescendantOf(workspace) then
		return nil -- a streamed-out character can still be Player.Character with its parts inside it
	end
	local head = c and c:FindFirstChild("Head")
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if head and r and head:IsA("BasePart") and r:IsA("BasePart") then
		return c, head, r
	end
	return nil
end

local function headTarget(head: BasePart, r: BasePart): CFrame
	local pos = head.Position + Vector3.new(0, head.Size.Y / 2 + CFG.HEAD_GAP, 0)
	local look = Vector3.new(r.CFrame.LookVector.X, 0, r.CFrame.LookVector.Z)
	if look.Magnitude < 1e-3 then
		look = Vector3.new(0, 0, -1)
	end
	return CFrame.lookAt(pos, pos + look.Unit)
end

local function clearModel(rec)
	if rec.model then
		BossVisuals.outline(rec.model, false)
		if moves and rec.model.Parent then
			call(moves, "stop", rec.model)
		end
		rec.model:Destroy()
		rec.model, rec.label, rec.raw, rec.written = nil, nil, nil, nil
	end
	if rec.drop then
		BossVisuals.outline(rec.drop.model, false)
		rec.drop.model:Destroy()
		rec.drop.anchor:Destroy()
		rec.drop = nil
	end
end

local function clear(player: Player)
	local rec = recs[player]
	if rec then
		clearModel(rec)
		recs[player] = nil
	end
	pending[player] = nil
end

local function read(player: Player)
	local st = player:GetAttribute("CarryState")
	local id = player:GetAttribute("CarryCreature")
	if (st ~= "carrying" and st ~= "dropped") or typeof(id) ~= "string" then
		return nil
	end
	return {
		st = st,
		creatureId = id,
		uid = player:GetAttribute("CarryUid"),
		level = player:GetAttribute("CarryLevel"),
		variant = if player:GetAttribute("CarryVariant") == "titan" then "titan" else nil,
		speed = player:GetAttribute("CarrySpeed"),
		dropPos = player:GetAttribute("CarryDropPos"),
		graceEnds = player:GetAttribute("CarryGraceEnds"),
	}
end

local function buildCarried(player: Player, w, rec): boolean
	local c, head, r = parts(player)
	if not c then
		return false
	end
	local model = BossVisuals.make(w.creatureId, CFG.MAX_HEIGHT)
	if not model then
		return false
	end
	model:PivotTo(headTarget(head, r))
	model:SetAttribute("CarriedBy", idOf(player)) -- (not CarryUid: checks find the LOCAL carried boss by that)
	model:SetAttribute("OtherCarryUid", w.uid)
	CarryCtl.build.titan(model, w.variant)
	BossVisuals.outline(model, true) -- a ranked candidate (see the header)
	rec.model, rec.rp, rec.raw, rec.written, rec.char = model, model:GetPivot(), nil, nil, c
	rec.label = CarryCtl.build.levelLabel(model, w.level or 1)
	BossVisuals.whenWarm(model, function()
		if rec.model ~= model or not model.Parent then
			return
		end
		call(moves, "loop", model, "carryRock", { phase = 0 })
		if typeof(w.speed) == "number" then
			call(moves, "setSpeed", model, w.speed / CFG.CARRY)
		end
	end)
	return true
end

local function buildDropped(player: Player, w, rec): boolean
	local c, _, r = parts(player)
	if not c or typeof(w.dropPos) ~= "Vector3" then
		return false
	end
	local look = Vector3.new(r.CFrame.LookVector.X, 0, r.CFrame.LookVector.Z)
	local d = CarryCtl.build.dropped({ creatureId = w.creatureId, variant = w.variant, dropPos = w.dropPos, uid = w.uid }, look)
	if not d then
		return false
	end
	d.model:SetAttribute("DroppedBy", idOf(player))
	rec.drop, rec.char = d, c
	return true
end

-- Makes this client's drawing of one player match their attributes.
function CarryOthers.drawFor(player: Player)
	dirty[player] = nil
	if player == LocalPlayer or not alive(player) then
		clear(player)
		return
	end
	local w = read(player)
	if not w then
		clear(player)
		return
	end
	local rec = recs[player]
	if rec and rec.st == w.st and rec.uid == w.uid and (rec.model or rec.drop) and rec.char == charOf(player) then
		-- the same carry re-published (Fast Carry bought, a level change): update, do not rebuild
		rec.w = w
		if rec.label then
			rec.label.Text = CarryCtl.build.levelText(w.level or 1)
		end
		if rec.model and typeof(w.speed) == "number" then
			call(moves, "setSpeed", rec.model, w.speed / CFG.CARRY)
		end
		return
	end
	if rec then
		clearModel(rec)
	else
		rec = {}
		recs[player] = rec
	end
	rec.st, rec.uid, rec.w = w.st, w.uid, w
	local ok = if w.st == "carrying" then buildCarried(player, w, rec) else buildDropped(player, w, rec)
	pending[player] = if ok then nil else true
end

-- Re-bases the carried boss's raw pose (BossMoves writes it each Heartbeat) onto the carrier's head, as Carry.followHead.
local function follow(rec, head: BasePart, r: BasePart)
	local body = rec.model.PrimaryPart
	if not body then
		return
	end
	local target = headTarget(head, r)
	if rec.written == nil or body.CFrame ~= rec.written then
		rec.raw = body.CFrame
	end
	body.CFrame = target * rec.rp:Inverse() * rec.raw
	rec.written = body.CFrame
	rec.at = rec.model:GetPivot().Position -- after the write, same frame (BossMoves' Heartbeat writes the raw pose again later)
	rec.err = (rec.at - target.Position).Magnitude
end

local function update()
	if next(dirty) ~= nil then
		for p in pairs(table.clone(dirty)) do
			CarryOthers.drawFor(p)
		end
	end
	local now = os.clock()
	if next(pending) ~= nil and now >= nextRetry then
		nextRetry = now + 0.25
		for p in pairs(table.clone(pending)) do
			CarryOthers.drawFor(p)
		end
	end
	for p, rec in pairs(recs) do
		if rec.model or rec.drop then
			local c, head, r = parts(p)
			if not c or c ~= rec.char then
				-- the carrier's character left this client (streamed out, respawned, removed): drop the drawing, retry later
				clearModel(rec)
				pending[p] = true
			elseif rec.model then
				if rec.model.Parent then
					follow(rec, head, r)
				else
					clearModel(rec)
					pending[p] = true
				end
			elseif rec.drop then
				local left = (rec.w and rec.w.graceEnds or 0) - Clock.now()
				rec.drop.label.Text = tostring(math.max(0, math.ceil(left)))
				rec.drop.bar.Size = UDim2.fromScale(math.clamp(left / rec.drop.total, 0, 1), 1)
			end
		end
	end
end

local function watch(player: Player)
	if player == LocalPlayer or conns[player] then
		return
	end
	local list = {}
	for _, k in ipairs({ "CarryState", "CarryCreature", "CarryUid", "CarryLevel", "CarryVariant", "CarrySpeed", "CarryDropPos", "CarryGraceEnds" }) do
		table.insert(list, player:GetAttributeChangedSignal(k):Connect(function()
			dirty[player] = true
		end))
	end
	table.insert(list, player.CharacterRemoving:Connect(function()
		local rec = recs[player]
		if rec then
			clearModel(rec)
			pending[player] = true
		end
	end))
	table.insert(list, player.CharacterAdded:Connect(function()
		dirty[player] = true
	end))
	conns[player] = list
	dirty[player] = true -- a player already carrying when we join (or when this starts) is drawn on the next frame
end

local function unwatch(player: Player)
	local list = conns[player]
	if list then
		for _, c in ipairs(list) do
			c:Disconnect()
		end
		conns[player] = nil
	end
	dirty[player] = nil
	clear(player)
end

-- Studio checks only: a rig that stands in for another player (its own Carry* attributes, its own Head and HumanoidRootPart).
function CarryOthers._addStandIn(rig: Model)
	if not RunService:IsStudio() or conns[rig] then
		return
	end
	local list = {}
	for _, k in ipairs({ "CarryState", "CarryCreature", "CarryUid", "CarryLevel", "CarryVariant", "CarrySpeed", "CarryDropPos", "CarryGraceEnds" }) do
		table.insert(list, rig:GetAttributeChangedSignal(k):Connect(function()
			dirty[rig] = true
		end))
	end
	table.insert(list, rig.AncestryChanged:Connect(function()
		dirty[rig] = true -- gone: drawFor clears; back: drawFor draws again
	end))
	conns[rig] = list
	dirty[rig] = true
end
function CarryOthers._removeStandIn(rig: Model)
	unwatch(rig)
end

function CarryOthers.snapshot()
	local out = {}
	for p, rec in pairs(recs) do
		out[idOf(p)] = {
			st = rec.st,
			uid = rec.uid,
			carried = rec.model ~= nil and rec.model.Parent ~= nil,
			dropped = rec.drop ~= nil,
			plate = rec.drop and rec.drop.label.Text or nil,
			lvl = rec.label and rec.label.Text or nil,
			headDist = rec.err and math.floor(rec.err * 100 + 0.5) / 100 or nil,
			model = rec.model or (rec.drop and rec.drop.model) or nil,
			at = rec.at,
		}
	end
	for p in pairs(pending) do
		out[idOf(p)] = out[idOf(p)] or {}
		out[idOf(p)].pending = true
	end
	return out
end

function CarryOthers.start(ctx)
	moves = ctx and ctx.BossMoves
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(unwatch)
	for _, p in ipairs(Players:GetPlayers()) do
		watch(p)
	end
	RunService.RenderStepped:Connect(update)
end

return CarryOthers
