--!nonstrict
-- Controllers/BossVisuals: clones of a boss model for the carried, dropped and placed boss, and the ROAMING bosses (client-only
-- visuals of server state). M3-F5-3 rewrote the pad half: there are no pad bosses and no spawn squares any more.
--   BossVisuals.init()                  capture a template per CreatureId from the tagged world bosses (the six Persistent Boss_*)
--   BossVisuals.make(creatureId, scaleToMax?) -> Model?   a clone in workspace.HFB_ClientFx (tag HFB_Boss removed). A stand-in id
--                                       (Skin.creature standIn) is its base's template at its own tier's height (M3-F1-2)
--   BossVisuals.source(creatureId, roamerId?) -> Model?   the drawn roamer (the one being fought, else any of that creature)
--   BossVisuals.hide(model) / BossVisuals.show(model)     LocalTransparencyModifier, this client only (the carry's hop)
--   BossVisuals.fx() -> Folder
-- Roamers (Controllers/Pads feeds these from Zones.Roam / Zones.RoamBeaten; nothing here is per-frame traffic):
--   BossVisuals.roamLeg(leg, isFull)     one Zones.Roam entry { id, c?, v?, a, b, t, s, p, e?, f?, x? }
--   BossVisuals.roamPrune(idSet)         a full set arrived: drop every roamer not in it
--   BossVisuals.roamBeaten(p)            Zones.RoamBeaten { full?, beaten = { { id, backAt? } }, cleared? }
--   BossVisuals.setPower(n)              this player's Power (ring and tag colours follow the difficulty band)
--   BossVisuals.inRange(rootPos) -> id?  the roamer whose fight range holds `rootPos` (the Huss button reads FIGHT)
--   BossVisuals.roamBoss(id) -> Model?   the drawn model of a roamer     BossVisuals.roamState(id) / roamIds() / roamStats()  for checks
--   BossVisuals.hidePads()               the old pad squares and the world's own pad bosses are not drawn (this client only)
-- Outline (2026-12-01 experiment, the manager: "a black outline on all the bosses"; Config.Perf.BOSS_OUTLINE, hook HFB_BossOutline):
--   BossVisuals.outline(model, on, opts?)  register a BOSS or a following PET model as a candidate for the black Highlight (opts.always =
--                                       never dropped for distance: the carried boss; opts.rec is the roamer's record, the fought boss is
--                                       always; opts.pet / opts.own = a pet, the local player's own pets rank right after the always ones).
--                                       Nothing else is outlined (the manager, 2026-12-01: "only ... bosses and pets"). NOT for
--                                       ViewportFrame portraits (Highlights do not render there). Only the picked models hold one.
--   BossVisuals.outlineState() -> table  for checks: enabled, budget, count, held models, candidates     BossVisuals._outlineTick()  pick now
-- Position and heading come from the server's leg and the server clock (Shared/Roam.at), each frame, locally. A boss is drawn
-- only within CREATE_DIST of the camera (destroyed past DESTROY_DIST), at most WALK_BUDGET are animated (nearest first, the rest
-- slide in their rest pose), the ground ring shows within ROAM.RING_SHOW studs, a label sized in studs hangs over the head.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Ids = require(Shared.Ids)
local Skin = require(Shared.Skin)
local Roam = require(Shared.Roam)
local TestHooks = require(Shared.TestHooks)
local Clock = require(script.Parent.Clock)
local BossMoves = require(script.Parent.BossMoves)
local Kit = require(script.Parent.Parent.Ui.Kit)
local WorldLabel = require(script.Parent.Parent.Ui.WorldLabel)

local T = Skin.Tokens
local C = T.colors
local ROAM = Config.Zones.ROAM
local SHADOW_DIST = Config.Perf.ROAMER_SHADOW_DIST -- M3-50: a roamer beyond this from the camera casts no shadow (shadow draw calls)
local SHADOW_NEAR = Config.Perf.ROAMER_SHADOW_NEAR -- ... and within this every part casts; between the two only its body groups do

-- Studs from the camera: drawn / dropped. M5 (G7): the draw distance follows the room's length from Config (170 deep on the M5
-- layout -> 190 / 240; 90 deep on the M4 one -> 150 / 200), so a boss at the far end of the camera's own room is drawn and one in a
-- room it cannot see through the gate never is (V.visibleFrom below: the hub, or a room behind a wall, sees only through the opening).
local REGION = Config.Zones.REGION
local ROOM_LEN = REGION.ROOM_END - REGION.ROOM_START
local CREATE_DIST = math.max(150, ROOM_LEN + 20)
local DESTROY_DIST = CREATE_DIST + 50
-- A respawn or an anchor coming back arrives with a small pop (rises into place over POP_S while it fades in), not a blink.
local POP_S = ROAM.POP_S or 0.6
local POP_RISE = ROAM.POP_RISE or 1.2 -- studs it starts above its spot
local WALK_BUDGET = 12 -- animated walkers, nearest first (M3-F5-3 brief); BossMoves has its own per-quality cap on top
local MAX_CREATES_PER_FRAME = 1 -- M3-41: one clone a frame (each create measured up to 1.7 ms on desktop, the frame's worst spike)
-- M6-G2 (CR-S3's note): a creature's first move build (the corner rule on every move, on its guard) is 115-290 ms in Studio in ONE call. A roamer within
-- WARM_DIST of the camera that is not drawn yet queues its creature id; one worker warms the queue in order, one move a frame (Moves.warm), so the model's
-- first loop, and a fight's first wind-up, find the moves built. One worker: never two creatures' builds in one frame.
local WARM_DIST = CREATE_DIST + 150
local Moves = require(Shared:WaitForChild("Moves"))
local warmQueued: { [string]: boolean } = {}
local warmList: { string } = {}
local warmBusy = false
-- M6 PERF-F: `first` puts the id at the head of the queue (a placed or carried boss is on screen now; a roamer is still on its way).
-- The queue entry carries the body type to warm: the model's own BodyType attribute when the caller has the model, else the skin row's.
local warmBt: { [string]: number } = {}
local warmDone: { [string]: { () -> () } } = {} -- creature id -> callbacks waiting for its warm to finish
local warmingNow: string? = nil
local function warmCreature(cid: string?, first: boolean?, bt: number?)
	if type(cid) ~= "string" then
		return
	end
	if type(bt) == "number" then
		warmBt[cid] = warmBt[cid] or bt
	end
	if warmQueued[cid] then
		if first then -- still waiting in the queue: move it to the head
			local i = table.find(warmList, cid)
			if i and i > 1 then
				table.remove(warmList, i)
				table.insert(warmList, 1, cid)
			end
		end
		return
	end
	warmQueued[cid] = true
	if first then
		table.insert(warmList, 1, cid)
	else
		table.insert(warmList, cid)
	end
	if warmBusy then
		return
	end
	warmBusy = true
	task.spawn(function()
		while #warmList > 0 do
			local id = table.remove(warmList, 1)
			local row = Skin.creature(id)
			local btw = warmBt[id] or (row and row.bodyType)
			warmingNow = id
			if type(btw) == "number" then
				local ok, err = pcall(Moves.warm, btw, id)
				if not ok then
					warn("BossVisuals: Moves.warm " .. id .. ": " .. tostring(err))
				end
			end
			warmingNow = nil
			local waiting = warmDone[id]
			warmDone[id] = nil
			for _, fn in ipairs(waiting or {}) do
				task.spawn(fn)
			end
			task.wait()
		end
		warmBusy = false
	end)
end

-- M75-PERF F1 (scripter, 2026-12-03): a roamer is created only once its creature's moves are warm (the create branch below asks this). Waits only
-- while a warm is queued or running: a warm that ended without building (a failed build, warned) never holds a roamer back; it is drawn as before.
local warmReady: { [string]: boolean } = {}
local function roamerWaitsForWarm(cid: any): boolean
	if type(cid) ~= "string" or warmReady[cid] then
		return false
	end
	local row = Skin.creature(cid)
	local bt = warmBt[cid] or (row and row.bodyType)
	if type(bt) ~= "number" or Moves.isWarm(bt, cid) then
		warmReady[cid] = true
		return false
	end
	warmCreature(cid, true) -- queued, or moved to the head of the queue (the camera is close)
	return warmingNow == cid or table.find(warmList, cid) ~= nil
end
-- ... and when the player enters zone n, zone n+1's creatures are queued (behind anything already waiting), so walking on through the next gate
-- rarely meets the wait (the audit's patch). Zones.Entered is the server's own send (no new remote); a zone that does not exist now is skipped.
local function warmNextZone(payload: any)
	local zone = type(payload) == "table" and payload.zone
	if typeof(zone) ~= "number" then
		return
	end
	local nextZone = zone + 1
	if not Config.Zones.isLive(nextZone) then
		return
	end
	for _, tier in ipairs(Ids.TIERS) do
		for _, cid in ipairs(Ids.tierCreatures(nextZone, tier)) do
			warmCreature(cid)
		end
	end
end

-- M6 PERF-F (TEAM CALL M6-PERFF-2): a placed or carried boss is warmed the way a roamer is (G2's queue), and its first loop waits for it, so
-- its moves are built over frames instead of in the frame it appears (one plain first resolve was 115-290 ms in Studio for batch B/C;
-- a plot of placed bosses at join was several of those in one frame). `fn` runs at once when the creature's moves are already built,
-- else when the warm ends (the model stands in its rest pose meanwhile, about one second). Never yields.
local function whenWarm(model: Model, fn: () -> ())
	local cid = model:GetAttribute("CreatureId")
	local bt = model:GetAttribute("BodyType")
	if type(cid) ~= "string" or type(bt) ~= "number" or Moves.isWarm(bt, cid) then
		fn()
		return
	end
	local list = warmDone[cid]
	if not list then
		list = {}
		warmDone[cid] = list
	end
	table.insert(list, function()
		if model.Parent then
			fn()
		end
	end)
	if warmQueued[cid] and not table.find(warmList, cid) and warmingNow ~= cid then
		-- warmed before, but not under this body type (or the warm failed): warm it again under the model's
		warmQueued[cid] = nil
		warmBt[cid] = bt
	end
	warmCreature(cid, true, bt)
end
local LEAVE_S = ROAM.LEAVE_S or 0.5
local TAG_W, TAG_H = 10, 4.4 -- studs (art director's look review F2, 2026-11-28)
local TAG_NEAR, TAG_MAXD, TAG_POWER_ONLY_FROM = 30, 90, 45 -- near clamp start; draw distance; past this only the Power row
local RING_ALPHA = 0.62
local TAG_NEAREST = 6 -- only the nearest roamers carry a tag; the rest show the rarity dot (look review F2)
-- P2 (manager's playtest 2026-11-28, "the UI's above each boss seem to flash really fast"; verification/m5-playtest-bugs.md):
-- the mode was re-picked from scratch every 0.25 s with hard edges (rank 6/7, 45 studs) and every text tag was lifted by its
-- distance RANK, so two roamers swapping places made both tags jump. Now: hysteresis on each edge, a minimum hold before a tag
-- changes mode, a fixed height (no rank stagger), a farther tag that covers a nearer one on screen drops to its dot, and every
-- change fades instead of popping.
local TAG_EXIT_RANK = TAG_NEAREST + 2 -- a tag that has text keeps it until it is past this rank
local TAG_BAND_PAD = 4 -- studs either side of TAG_POWER_ONLY_FROM (enter power-only at 49, back to full at 41)
local TAG_HOLD_S = 1.2 -- a tag holds its mode at least this long (beaten / leaving excepted)
local TAG_COVER_HOLD_S = 1.0 -- W1-FIX: ... except a covered tag going to its dot, after this
local TAG_FADE_S = 0.18
local TAG_OVERLAP_IN, TAG_OVERLAP_OUT = 0.8, 1.15 -- screen distance / tag height: covered below IN, clear again above OUT
local TweenService = game:GetService("TweenService")

local V = {}
local outlineRemove -- defined with the outline manager below
V.whenWarm = whenWarm -- M6 PERF-F: Base (placed) and Carry (carried) start their first loop through this

-- ------------------------------------------------------------------------------------------------------ visibility budget
-- The strip is hub | gate 1 | zone 1 | gate 2 | zone 2 ... along the lane axis; each gate is a 40-tall wall with an opening.
-- A roamer is worth drawing for a camera only in its own section, or when the sight line crosses every gate wall between the
-- two inside the opening (the hub sees zone 1's room through gate 1). Everything else is hidden behind a wall: not drawn.
local LANE = Config.Zones.LANE
local FALLBACK = ROAM.FALLBACK_AREA
local VIEW = ROAM.VIEW
local function gateAlong(n: number): number
	return FALLBACK.GATE_FIRST + FALLBACK.GATE_STEP * (n - 1)
end
local function sectionOf(along: number): number -- 0 = hub, n = the room beyond gate n
	local s = 0
	while s < 6 and along >= gateAlong(s + 1) do
		s += 1
	end
	return s
end
-- true when `pos` can be seen from `cam` through the gate openings between their sections (or they share a section)
function V.visibleFrom(cam: Vector3, pos: Vector3): boolean
	local ca = (cam - LANE.origin):Dot(LANE.axis)
	local pa = (pos - LANE.origin):Dot(LANE.axis)
	local sc, sp = sectionOf(ca), sectionOf(pa)
	if sc == sp then
		return true
	end
	local lo, hi = math.min(sc, sp) + 1, math.max(sc, sp)
	local across = LANE.axis:Cross(Vector3.yAxis)
	local cx, px = (cam - LANE.origin):Dot(across), (pos - LANE.origin):Dot(across)
	local half = VIEW.GATE_HALF + VIEW.MARGIN
	for g = lo, hi do
		local k = (gateAlong(g) - ca) / (pa - ca)
		if math.abs(cx + (px - cx) * k) > half then
			return false
		end
	end
	return true
end

local templates = {}
local templateWaiters = {} -- REL-MODEL-1: base creature id -> { fn } waiting for its template (V.onTemplate)
local recs = {} -- roamerId -> rec
local stats = { created = 0, destroyed = 0, bursts = 0, reused = 0, pooled = 0 }
-- M3-50 roamer pool (perf M3-41 fix 3): a roamer leaving draw range parks its model (unparented, reset) and the next roamer of the
-- same creature and scale takes it instead of a Clone. Bounded: POOL_PER_KEY per creature and POOL_TOTAL in all (the rest is destroyed).
local POOL_PER_KEY, POOL_TOTAL = 3, 12
local pool = {} -- "<creatureId>|<extra>" -> { Model }
local poolCount = 0
local beatenMap = {} -- roamerId -> true | backAt (server time): beaten for this player
local myPower = 1
local lastFightRoamer = nil
local bursts = {}

function V.fx(): Folder
	local f = workspace:FindFirstChild("HFB_ClientFx") -- stream-ok: client-created folder
	if not f then
		f = Instance.new("Folder")
		f.Name = "HFB_ClientFx"
		f.Parent = workspace
	end
	return f
end

local function optionalBossFx()
	local ok, m = pcall(require, script.Parent.BossFx)
	if ok and type(m) == "table" and type(rawget(m, "add")) == "function" then
		return m
	end
	return nil
end

-- ------------------------------------------------------------------------------------------------------ templates
local function sanitize(m: Model)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("Motor6D") then
			d.Transform = CFrame.identity
		end
	end
	CollectionService:RemoveTag(m, "HFB_Boss")
	-- the replicated copy can arrive without its PrimaryPart (found in the M1-14 play check): Body is the root group
	local body = m:FindFirstChild("Body", true)
	if body and body:IsA("BasePart") then
		m.PrimaryPart = body
	end
end

-- Sig exists on some body types only (squat, golem); the tailed, swayer and biped sets have Body Head FistL FistR + their own groups
local GROUPS = { "Body", "Head", "FistL", "FistR" }
-- All five groups and their joints are there (the model can arrive on the client before its children do).
local function complete(m: Model): boolean
	for _, g in ipairs(GROUPS) do
		if not m:FindFirstChild(g, true) then
			return false
		end
	end
	local joints = 0
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("Motor6D") then
			joints += 1
		end
	end
	return joints >= #GROUPS - 1
end

local function capture(m: Model): boolean
	local id = m:GetAttribute("CreatureId")
	if typeof(id) ~= "string" then
		return false
	end
	if templates[id] then
		return true
	end
	if not complete(m) then
		return false
	end
	local t = m:Clone()
	sanitize(t)
	-- (a pad sweep may have faded the original already: the template must be clean)
	for _, d in ipairs(t:GetDescendants()) do
		if d:IsA("BasePart") and d.LocalTransparencyModifier ~= 0 then
			d.LocalTransparencyModifier = 0
		end
	end
	templates[id] = t
	-- REL-MODEL-1: whoever waited for this creature's template (a placed boss at join) draws it now
	local waiting = templateWaiters[id]
	if waiting then
		templateWaiters[id] = nil
		for _, fn in ipairs(waiting) do
			task.spawn(fn)
		end
	end
	return true
end

-- Waits for a world boss to arrive whole, then takes the template. REL-MODEL-1: up to 120 s (was 15: on a slow join a model that
-- came whole later was never taken, and the old nearest-tier fallback drew another creature in its place).
local function watch(m: Instance)
	if not m:IsA("Model") or m:IsDescendantOf(V.fx()) then
		return
	end
	task.spawn(function()
		local t0 = os.clock()
		while m.Parent and not capture(m) and os.clock() - t0 < 120 do
			task.wait(0.1)
		end
	end)
end

-- The world's own model of an id (the tagged Persistent Boss_<id>), not a client clone.
local function worldModel(creatureId: string): Model?
	local fx = workspace:FindFirstChild("HFB_ClientFx") -- stream-ok: client-created folder
	for _, m in ipairs(CollectionService:GetTagged("HFB_Boss")) do
		if m:IsA("Model") and m:GetAttribute("CreatureId") == creatureId and not (fx and m:IsDescendantOf(fx)) then
			return m
		end
	end
	return nil
end

-- The template drawn for an id: its OWN model only (a stand-in id: its base's, scaled by makeModel). REL-MODEL-1 (the manager,
-- 2026-12-01: "her cinder newt became a dragon"): this used to fall back to the same zone's nearest tier while a template was missing.
-- At join the Persistent boss models arrive after Base.State, so a placed Cinder Newt (z5_t1) was cloned from Ember Drake (z5_t5)
-- and kept that model until the boss moved. Now a missing template is nil and the caller waits (V.onTemplate) or retries.
local function baseIdOf(creatureId: string): string
	local row = Skin.creature(creatureId)
	return if row and row.baseId then row.baseId else creatureId
end

local function templateFor(creatureId: string)
	local baseId = baseIdOf(creatureId)
	local t = templates[baseId]
	if t then
		return t
	end
	local w = worldModel(baseId)
	if w and capture(w) then
		return templates[baseId]
	end
	return nil
end

-- REL-MODEL-1: fn runs once when the creature's template exists (at once, deferred, if it already does). For callers that do not
-- retry by themselves (Controllers/Base's placed bosses).
function V.onTemplate(creatureId: string, fn: () -> ())
	if type(creatureId) ~= "string" then
		return
	end
	local baseId = baseIdOf(creatureId)
	if templateFor(baseId) then
		task.defer(fn)
		return
	end
	local list = templateWaiters[baseId]
	if not list then
		list = {}
		templateWaiters[baseId] = list
	end
	table.insert(list, fn)
end

-- For checks (studio/checks/RelModelEdit.lua): forget a taken template so the join race can be replayed in one edit session.
function V._forgetTemplate(creatureId: string)
	templates[creatureId] = nil
end

-- For checks: the CreatureId of the template an id is drawn from now (nil while it has none). Equal to the id's base for every id.
function V.templateId(creatureId: string): string?
	local t = if type(creatureId) == "string" then templateFor(creatureId) else nil
	return t and t:GetAttribute("CreatureId") or nil
end

function V.source(creatureId: string, roamerId: string?): Model?
	local r = roamerId and recs[roamerId]
	if r and r.boss and r.boss.Parent and r.c == creatureId then
		return r.boss
	end
	r = lastFightRoamer and recs[lastFightRoamer]
	if r and r.boss and r.boss.Parent and r.c == creatureId then
		return r.boss
	end
	for _, rr in pairs(recs) do
		if rr.boss and rr.boss.Parent and rr.c == creatureId and not rr.dying then
			return rr.boss
		end
	end
	return worldModel(creatureId)
end

local inited = false
local initRoam = function() end -- defined below
function V.init()
	if inited then
		return
	end
	inited = true
	for _, m in ipairs(CollectionService:GetTagged("HFB_Boss")) do
		watch(m)
	end
	CollectionService:GetInstanceAddedSignal("HFB_Boss"):Connect(watch)
	initRoam()
end

-- A clone of the creature's model. extra: a further scale (a Titan, 1.3). The clone carries ITS OWN CreatureId (a stand-in's
-- template says its base's), the H attribute BossMoves and BossFx read, and no leftover fade.
local function makeModel(creatureId: string, maxHeight: number?, extra: number?, poolKey: string?): Model?
	if poolKey then
		local list = pool[poolKey]
		local pm = list and table.remove(list)
		if pm then
			poolCount -= 1
			stats.reused += 1
			pm.Parent = V.fx()
			return pm
		end
	end
	local row = Skin.creature(creatureId)
	-- REL-MODEL-1: only the creature's own template (its base's for a stand-in); nil until it has arrived, never another creature's
	local t = templateFor(creatureId)
	if not t then
		return nil
	end
	local m = t:Clone()
	m:SetAttribute("CreatureId", creatureId)
	local h = m:GetAttribute("H")
	if row and row.standIn then
		m:ScaleTo(row.scale)
		h = row.heightStuds
		m:SetAttribute("H", h)
	end
	if extra and extra ~= 1 then
		m:ScaleTo(m:GetScale() * extra)
		if typeof(h) == "number" then
			h = h * extra
			m:SetAttribute("H", h)
		end
	end
	if maxHeight and typeof(h) == "number" and h > maxHeight then
		m:ScaleTo(m:GetScale() * maxHeight / h)
		m:SetAttribute("H", maxHeight)
	end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.LocalTransparencyModifier ~= 0 then
			d.LocalTransparencyModifier = 0
		end
	end
	m.Parent = V.fx()
	return m
end

-- REL-UI-2 (the manager, 2026-11-30: "i captured a bumble brute and there was no picture"): a clone of the creature's REAL model for a
-- picture (Kit.Portrait / Kit.ModelView puts it in a ViewportFrame). The same template the world draws (a stand-in id draws its base's
-- model, as in the world); taken from the tagged Persistent world boss on first use, so it works before init() and in edit-mode checks.
-- Not parented, not in HFB_ClientFx, nothing animates it. nil when this client has no model for the id.
function V.portraitModel(creatureId: string): Model?
	if type(creatureId) ~= "string" then
		return nil
	end
	local t = templateFor(creatureId) -- REL-MODEL-1: its own template only (taken from the world model on first use)
	if not t then
		return nil
	end
	local m = t:Clone()
	m:SetAttribute("CreatureId", creatureId)
	return m
end

function V.make(creatureId: string, maxHeight: number?): Model?
	return makeModel(creatureId, maxHeight, nil)
end

local function setHidden(model: Instance, on: boolean)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = on and 1 or 0
		end
	end
end
function V.hide(model: Instance)
	model:SetAttribute("CarryHidden", true)
	setHidden(model, true)
end
function V.show(model: Instance)
	model:SetAttribute("CarryHidden", nil)
	setHidden(model, false) -- (a beaten roamer's fade is put back by the next slow tick)
end

-- ------------------------------------------------------------------------------------------------------ boss outline
-- A black Highlight (fill clear, Skin.Effects.bossOutline) on the bosses that matter most on screen, never more than Config.Perf.OUTLINE_BUDGET.
-- Every boss model asks through V.outline(); the pick runs OUTLINE_TICK_S apart (not per frame): the fought and the carried boss first,
-- then the rest by distance to the camera with hysteresis (a holder keeps its outline unless another is OUTLINE_STICKY studs nearer, and
-- is held at least OUTLINE_MIN_HOLD_S). A model that is faded, hidden (the carry's hop, a beaten ghost, the placed LOD's block) or
-- unparented loses it: the test is the body's LocalTransparencyModifier. Highlights are created and destroyed only when the pick changes.
local PERF = Config.Perf
local OUTFX = Skin.Effects.bossOutline
local outCands = setmetatable({}, { __mode = "k" }) -- model -> { always = bool, rec = roamer record? }
local outHeld = {} -- model -> { hl = Highlight, at = os.clock() }
local outHeldN = 0
local outAcc = 0

local function outlineEnabled(): boolean
	local h = TestHooks.get("BossOutline")
	if h ~= nil then
		return h == true
	end
	return PERF.BOSS_OUTLINE == true
end

local function outlineRelease(model: Instance)
	local h = outHeld[model]
	if h then
		outHeld[model] = nil
		outHeldN -= 1
		if h.hl.Parent then
			h.hl:Destroy()
		end
	end
end

local function outlineEligible(model: Model): boolean
	if not (model.Parent and model:IsDescendantOf(workspace)) or model:GetAttribute("CarryHidden") == true then
		return false
	end
	local body = model.PrimaryPart
	return body ~= nil and body.LocalTransparencyModifier < 0.5
end

function V.outline(model: Model, on: boolean, opts)
	if typeof(model) ~= "Instance" or not model:IsA("Model") then
		return
	end
	if on then
		local c = outCands[model]
		if not c then
			c = {}
			outCands[model] = c
		end
		c.always = opts ~= nil and opts.always == true
		c.own = opts ~= nil and opts.own == true
		c.pet = opts ~= nil and opts.pet == true
		c.rec = opts ~= nil and opts.rec or nil
	else
		outCands[model] = nil
		outlineRelease(model)
	end
end
outlineRemove = function(model: Instance)
	outCands[model] = nil
	outlineRelease(model)
end

function V._outlineTick()
	local clk = os.clock()
	if not outlineEnabled() then
		for m in pairs(table.clone(outHeld)) do
			outlineRelease(m)
		end
		return
	end
	local cam = workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position
	local look = cam and cam.CFrame.LookVector
	local forced, rest, mine = {}, {}, {}
	for m, c in pairs(table.clone(outCands)) do
		if outlineEligible(m) then -- (a pet model is parented at its first placement: not eligible before that, not dropped either)
			if c.always or (c.rec and c.rec.mine == true) then
				table.insert(forced, m)
			elseif c.own then
				table.insert(mine, m) -- the local player's own pets: right after the fought and carried boss (still behind the budget)
			else
				local pos = m:GetPivot().Position
				local d = if camPos then (pos - camPos).Magnitude else 0
				if d <= PERF.OUTLINE_MAX_DIST then
					local held = outHeld[m]
					local score = d
					if camPos and look and (pos - camPos):Dot(look) < 0 then
						score += 1000 -- behind the camera: after everything in front
					end
					if held then
						score -= PERF.OUTLINE_STICKY
						if clk - held.at < PERF.OUTLINE_MIN_HOLD_S then
							score = -1 -- a fresh holder keeps it a moment
						end
					end
					table.insert(rest, { m = m, s = score })
				end
			end
		end
	end
	table.sort(rest, function(a, b)
		return a.s < b.s
	end)
	local want, n = {}, 0
	for _, m in ipairs(forced) do
		if n < PERF.OUTLINE_BUDGET then
			want[m] = true
			n += 1
		end
	end
	for _, m in ipairs(mine) do
		if n < PERF.OUTLINE_BUDGET then
			want[m] = true
			n += 1
		end
	end
	for _, e in ipairs(rest) do
		if n >= PERF.OUTLINE_BUDGET then
			break
		end
		want[e.m] = true
		n += 1
	end
	for m in pairs(table.clone(outHeld)) do
		if not want[m] or not m.Parent then
			outlineRelease(m)
		end
	end
	for m in pairs(want) do
		if not outHeld[m] then
			local hl = Instance.new("Highlight")
			hl.Name = "HFB_BossOutline"
			hl.FillColor = OUTFX.color
			hl.FillTransparency = OUTFX.fillAlpha
			hl.OutlineColor = OUTFX.color
			hl.OutlineTransparency = OUTFX.outlineAlpha
			hl.DepthMode = Enum.HighlightDepthMode.Occluded -- walls hide it
			hl.Adornee = m
			hl.Parent = m
			outHeld[m] = { hl = hl, at = clk }
			outHeldN += 1
		end
	end
end

function V.outlineState()
	local held, cands = {}, 0
	for m in pairs(outHeld) do
		table.insert(held, m)
	end
	for _ in pairs(outCands) do
		cands += 1
	end
	return { enabled = outlineEnabled(), budget = PERF.OUTLINE_BUDGET, count = outHeldN, held = held, candidates = cands }
end

-- ------------------------------------------------------------------------------------------------------ pads, not drawn
-- The pads stay in the world until the server retires them (TEAM CALL M3-F15-1), but their squares, labels and the world's own
-- pad bosses are not drawn on this client. A Boss_* template is left alone until its template is taken.
local function padHide(pad: Instance)
	for _, d in ipairs(pad:GetDescendants()) do
		if d:IsA("BasePart") then
			local boss = d:FindFirstAncestorOfClass("Model")
			local pending = false
			while boss and boss ~= pad do
				local cid = boss:GetAttribute("CreatureId")
				if typeof(cid) == "string" and not templates[cid] and CollectionService:HasTag(boss, "HFB_Boss") then
					pending = true
					break
				end
				boss = boss:FindFirstAncestorOfClass("Model")
			end
			if not pending and d.LocalTransparencyModifier ~= 1 then
				d.LocalTransparencyModifier = 1
			end
		elseif (d:IsA("Decal") or d:IsA("Texture")) and d.Transparency ~= 1 then
			d.Transparency = 1
		elseif (d:IsA("BillboardGui") or d:IsA("SurfaceGui")) and d.Enabled then
			d.Enabled = false
		end
	end
end

function V.hidePads()
	for _, pad in ipairs(CollectionService:GetTagged("HFB_BossPad")) do
		padHide(pad)
	end
end

-- ------------------------------------------------------------------------------------------------------ roamers: views
local function tierOf(creatureId: string): number
	local _, tier = Ids.parseCreature(creatureId)
	return tier or 1
end

local function powerOf(creatureId: string, variant: string?): number
	local p = Config.Zones.POWER[creatureId] or 1
	if variant == "titan" then
		local TT = Config.Events and Config.Events.TITAN
		p *= (TT and TT.POWER_MULT) or 1
	end
	return p
end

local function bandOf(creatureId: string, variant: string?): string
	local r = powerOf(creatureId, variant) / math.max(myPower, 1)
	return Config.Fight.band(r).id
end

-- 2026-12-01 (the manager's playtest: the world label's number read as the boss's health): the Power row is "[fist] 10,000". The Power
-- fist is the HUD counter's own icon (Skin.Icons.power via Kit.Icon). The row's group (icon, gap, number) is centred and laid out in STUDS from
-- the digit count, so a 7-digit value (1,500,000) shrinks its number (TextScaled) instead of pushing it off the label.
local POWER_ROW_H = TAG_H * 0.4 -- studs: the row's height (matches its 0.4 share of the label)
local POWER_ICON = POWER_ROW_H * 0.85 -- studs: the fist is about the digits' height
local POWER_GAP = 0.2 -- studs between the fist and the number
local function layoutPower(rec)
	local label, icon = rec.power, rec.powerIcon
	if not (label and icon) then
		return
	end
	local text = label.Text
	local digits = #string.gsub(text, "%D", "")
	local commas = #text - digits
	local want = (digits * 0.58 + commas * 0.3) * POWER_ROW_H -- studs a number of this length draws about
	local avail = TAG_W * 0.96 - POWER_ICON - POWER_GAP
	local textW = math.min(want * 1.06, avail)
	local x0 = (TAG_W - (POWER_ICON + POWER_GAP + textW)) / 2
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Size = UDim2.fromScale(POWER_ICON / TAG_W, POWER_ICON / TAG_H)
	icon.Position = UDim2.fromScale(x0 / TAG_W, 0.8)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.Size = UDim2.fromScale(textW / TAG_W, 0.4)
	label.Position = UDim2.fromScale((x0 + POWER_ICON + POWER_GAP) / TAG_W, 0.6)
end

V._layoutPower = layoutPower -- for checks

local function applyColours(rec)
	if not rec.c then
		return
	end
	local band = bandOf(rec.c, rec.v)
	local col = C.band[band]
	if rec.ring then
		rec.ring.Color = col
	end
	if rec.power then
		rec.power.Text = Kit.commas(powerOf(rec.c, rec.v))
		rec.power.TextColor3 = col
		layoutPower(rec)
	end
	rec.band = band
end

local function textLabel(parent: Instance, name: string, size: UDim2, pos: UDim2, colour: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Size = size
	label.Position = pos
	label.FontFace = Kit.Font()
	label.TextScaled = true
	label.TextColor3 = colour
	label.Text = ""
	label.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = T.ui.textOutlinePx
	stroke.Color = C.ink
	stroke.Parent = label
	return label
end

local function buildTag(rec, body: BasePart, lift: number)
	local gui = WorldLabel.new({
		name = "RoamTag",
		adornee = body,
		studsW = TAG_W,
		studsH = TAG_H,
		offset = Vector3.new(0, lift, 0),
		maxDistance = TAG_MAXD,
		nearStuds = TAG_NEAR,
	})
	local tier = tierOf(rec.c)
	local home = Ids.homeZone(rec.c)
	local visitZone = Ids.parseRoamer(rec.id)
	-- M5 G2 (M5-B-2 patch 1): tier 0 is the Starter (the Bag Brute): its own word and grey chip, not a blank white one
	local starter = tier == 0
	-- M6-CR-S1: the day-7 special's chip is its own word and "champion teal" (Ids.rarityOf = "special"), never the Epic purple its tier 4 would give
	local special = Ids.rarityOf(rec.c) == Ids.RARITY_SPECIAL
	local tierWord = (if starter then Skin.get("Names.rarity.starter") elseif special then Skin.get("Names.rarity.special") else Skin.get("Names.tiers." .. tier)) or ""
	local tierFill = (if starter then (C.rarity and C.rarity.starter) elseif special then (C.rarity and C.rarity.special) else C.tier[tier]) or C.white
	-- the rarity is a chip plate (a tier-coloured Frame, ink stroke, rounded), as wide as its word + 20%
	local word = string.upper(tierWord)
	local nameText = Skin.get("Names.creatures." .. rec.c) or rec.c
	if rec.v == "titan" then
		nameText = "TITAN " .. nameText
	end
	if home and visitZone and home ~= visitZone then
		local zn = Skin.get("Names.zones")
		local zname = zn and zn[home]
		if zname then
			nameText = nameText .. " (from " .. zname .. ")"
		end
	end
	local chip = Instance.new("Frame")
	chip.Name = "Rarity"
	chip.AnchorPoint = Vector2.new(0.5, 0)
	local cw = math.clamp((#word * 0.5 * TAG_H * 0.24 * 1.2 + 0.5) / TAG_W, 0.2, 1)
	chip.Size = UDim2.fromScale(cw, 0.24)
	chip.Position = UDim2.fromScale(0.5, 0)
	chip.BackgroundColor3 = tierFill
	chip.BorderSizePixel = 0
	local chipCorner = Instance.new("UICorner")
	chipCorner.CornerRadius = UDim.new(0.12, 0)
	chipCorner.Parent = chip
	local chipStroke = Instance.new("UIStroke")
	chipStroke.Thickness = 2
	chipStroke.Color = C.ink
	chipStroke.Parent = chip
	chip.Parent = gui
	textLabel(chip, "Word", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), C.white).Text = word
	local top = chip
	textLabel(gui, "Name", UDim2.fromScale(1, 0.36), UDim2.fromScale(0, 0.24), C.white).Text = nameText
	rec.power = textLabel(gui, "Power", UDim2.fromScale(1, 0.4), UDim2.fromScale(0, 0.6), C.white)
	rec.powerIcon = Kit.Icon(gui, "power", { name = "PowerIcon", size = 32 }) -- the HUD Power counter's fist; sized by layoutPower
	rec.texts = { top, gui:FindFirstChild("Name"), rec.power, rec.powerIcon }
	-- the rarity dot: what a far roamer shows instead of the text
	local dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.75)
	dot.Size = UDim2.fromScale(0.09, 0.2)
	dot.BackgroundColor3 = tierFill
	dot.BorderSizePixel = 0
	dot.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = dot
	dot.Parent = gui
	rec.dot = dot
	rec.tagLift = lift
	rec.mode = "full"
	rec.modeAt = 0 -- a new tag may settle at once on its first slow tick
	rec.near, rec.far, rec.covered = true, false, false
	rec.gui = gui
	gui:SetAttribute("TagMode", "full")
	V._tagFade(rec, "full", true)
end

-- Every element of a tag fades to its mode (P2: no pop). Visible stays true; transparency carries the change.
local FADE_INFO = TweenInfo.new(TAG_FADE_S, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local function fadeObj(o: GuiObject, alpha: number, instant: boolean)
	local props = {}
	if o:IsA("TextLabel") then
		props.TextTransparency = alpha
	elseif o:IsA("ImageLabel") then
		props.ImageTransparency = alpha
	end
	if o.Name == "Rarity" or o.Name == "Dot" then
		props.BackgroundTransparency = alpha
	end
	if instant then
		for k, v in pairs(props) do
			(o :: any)[k] = v
		end
	elseif next(props) then
		TweenService:Create(o, FADE_INFO, props):Play()
	end
	for _, s in ipairs(o:GetChildren()) do
		if s:IsA("UIStroke") then
			if instant then
				s.Transparency = alpha
			else
				TweenService:Create(s, FADE_INFO, { Transparency = alpha }):Play()
			end
		elseif s:IsA("GuiObject") then
			fadeObj(s, alpha, instant)
		end
	end
end
function V._tagFade(rec, mode: string, instant: boolean?)
	local t = rec.texts
	if not t then
		return
	end
	fadeObj(t[1], if mode == "full" then 0 else 1, instant == true)
	fadeObj(t[2], if mode == "full" then 0 else 1, instant == true)
	fadeObj(t[3], if mode == "dot" then 1 else 0, instant == true)
	if t[4] then
		fadeObj(t[4], if mode == "dot" then 1 else 0, instant == true)
	end
	fadeObj(rec.dot, if mode == "dot" then 0 else 1, instant == true)
	rec.dot.Visible = true
end

local function burst(pos: Vector3, colour: Color3, reverse: boolean, size: number)
	stats.bursts += 1
	local fx = V.fx()
	local radius = math.clamp(size * 0.5, 2, 6)
	local t0 = os.clock()
	for i = 1, 8 do
		local ang = (i / 8) * math.pi * 2
		local dir = Vector3.new(math.cos(ang), 0.6 + (i % 2) * 0.5, math.sin(ang)).Unit
		local p = Instance.new("Part")
		p.Name = "RoamBurst"
		p.Size = Vector3.one * 0.9
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = colour
		local out = pos + Vector3.new(0, size * 0.5, 0) + dir * radius
		local inn = pos + Vector3.new(0, size * 0.5, 0)
		p.CFrame = CFrame.new(if reverse then out else inn)
		p.Parent = fx
		table.insert(bursts, { part = p, from = if reverse then out else inn, to = if reverse then inn else out, t0 = t0, spin = i })
	end
end

local function stepBursts(now: number)
	for i = #bursts, 1, -1 do
		local b = bursts[i]
		local a = (now - b.t0) / LEAVE_S
		if a >= 1 or not b.part.Parent then
			b.part:Destroy()
			table.remove(bursts, i)
		else
			local p = b.from:Lerp(b.to, a)
			b.part.CFrame = CFrame.new(p) * CFrame.Angles(a * b.spin, a * 2, 0)
			b.part.Transparency = math.max(0, a - 0.5) * 1.6
		end
	end
end

local function destroyBoss(rec)
	if rec.boss then
		outlineRemove(rec.boss)
		pcall(BossMoves.stop, rec.boss)
		local fxm = optionalBossFx()
		if fxm and type(fxm.remove) == "function" then
			pcall(fxm.remove, rec.boss)
		end
		local key = rec.poolKey
		local list = key and pool[key] or nil
		if key and rec.boss.Parent and poolCount < POOL_TOTAL and (not list or #list < POOL_PER_KEY) then
			-- park it clean: no tag, no leftover fade or hide, joints at rest (BossMoves.stop restored them), out of the workspace
			local m = rec.boss
			if rec.gui then
				rec.gui:Destroy()
			end
			m:SetAttribute("PadBoss", nil)
			m:SetAttribute("RoamerId", nil)
			m:SetAttribute("CarryHidden", nil)
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") and d.LocalTransparencyModifier ~= 0 then
					d.LocalTransparencyModifier = 0
				end
			end
			m.Parent = nil
			if not list then
				list = {}
				pool[key] = list
			end
			table.insert(list, m)
			poolCount += 1
			stats.pooled += 1
		else
			rec.boss:Destroy()
		end
		stats.destroyed += 1
	end
	if rec.ring then
		rec.ring:Destroy()
	end
	rec.boss, rec.ring, rec.gui, rec.power, rec.powerIcon, rec.anim, rec.faded = nil, nil, nil, nil, nil, nil, nil
end

local function createBoss(rec, pos: Vector3, arrive: boolean)
	local extra = if rec.v == "titan" then ((Config.Events and Config.Events.TITAN and Config.Events.TITAN.SCALE) or 1.3) else 1
	local key = rec.c .. "|" .. tostring(extra)
	local m = makeModel(rec.c, nil, extra, key)
	if not m then
		return false
	end
	rec.poolKey = key
	rec.shadowOn = nil -- the next slow tick sets it by distance (a pooled model keeps its last)
	m.Name = rec.id
	m:SetAttribute("PadBoss", true) -- BossFx's discovery key for client-drawn bosses
	m:SetAttribute("RoamerId", rec.id)
	m:SetAttribute("Variant", rec.v)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanTouch = false
		end
	end
	local h = Roam.heading(rec.leg) or rec.head or Vector3.zAxis
	rec.head = h
	m:PivotTo(CFrame.lookAt(pos, pos + h))
	local _, size = m:GetBoundingBox()
	rec.range = Roam.range(Roam.groundHalf(size.X, size.Z), ROAM.FIGHT_RANGE_PAD)
	rec.H = m:GetAttribute("H") or size.Y
	rec.boss = m
	V.outline(m, true, { rec = rec }) -- the fought one (rec.mine) always holds its outline
	rec.born = if arrive then os.clock() else nil
	rec.anim = false
	local body = m.PrimaryPart
	if body then
		local lift = rec.H - (body.Position.Y - pos.Y) + 2.5
		buildTag(rec, body, lift)
	end
	local ring = Instance.new("Part")
	ring.Name = "RoamRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.2, rec.range * 2, rec.range * 2)
	ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow = true, false, false, false, false
	ring.Material = Enum.Material.SmoothPlastic
	ring.Transparency = 1
	ring.CFrame = CFrame.new(pos.X, pos.Y + 0.12, pos.Z) * CFrame.Angles(0, 0, math.pi / 2)
	ring.Parent = V.fx()
	rec.ring = ring
	applyColours(rec)
	local fxm = optionalBossFx()
	if fxm and type(fxm.add) == "function" then
		pcall(fxm.add, m)
	end
	stats.created += 1
	if arrive then
		burst(pos, C.tier[tierOf(rec.c)] or C.white, true, rec.H)
	end
	return true
end

local function isBeaten(id: string, now: number): boolean
	local b = beatenMap[id]
	if b == nil then
		return false
	end
	if b == true then
		return true
	end
	return now < b
end

-- REL-BOSS-1: another player's fight holds this boss (its server leg is a held leg, f = true, and the fight is not this client's).
-- It is drawn "taken" with the looks a beaten boss already has: the ghost fade, no ring, no tag, and no FIGHT on the Huss button.
-- The leg comes in every Zones.Roam full set, so a late joiner or a boss drawn again on coming into view shows it at once.
-- REL-BOSS-2: never a Titan (several players fight it at once, as before).
local function takenFor(rec): boolean
	-- M7 (W1 merge): the Boss Hour giant is fought by many at once, like the Titan: never drawn taken for another's fight
	return rec.leg ~= nil and rec.leg.f == true and not rec.mine and not rec.dying and rec.kind ~= "titan" and rec.kind ~= "giant" and rec.v ~= "titan"
end

-- An ANCHOR this player beat is gone for them until its back time (G7: "anchors vanish for the winner only"): no ghost, a leave
-- burst when it goes (unless the carry's hop already hid it) and a spawn burst + pop when it returns. A rolling roamer is not
-- hidden this way: the server captures it for everyone (the leave path). Not while this player's fight or carry hop holds it.
local function goneFor(rec, now: number): boolean
	return rec.kind == "anchor" and not rec.mine and isBeaten(rec.id, now)
end

-- ------------------------------------------------------------------------------------------------------ roamers: feed
local function dropRec(id: string)
	local rec = recs[id]
	if rec then
		destroyBoss(rec)
		recs[id] = nil
	end
end

local function validLeg(l): boolean
	return typeof(l) == "table"
		and typeof(l.id) == "string"
		and Ids.parseRoamer(l.id) ~= nil
		and typeof(l.a) == "Vector3"
		and typeof(l.b) == "Vector3"
		and typeof(l.t) == "number"
		and typeof(l.s) == "number"
end

function V.roamLeg(leg, isFull: boolean?)
	if not validLeg(leg) then
		return
	end
	local id = leg.id
	local rec = recs[id]
	if leg.x == true then
		if rec and not rec.dying then
			rec.leg = leg
			rec.dying = os.clock()
			rec.dyingPos = leg.a
			if rec.boss and not isFull then
				burst(leg.a, C.tier[tierOf(rec.c)] or C.white, false, rec.H or 6)
			end
			if not rec.boss or isFull then
				dropRec(id)
			end
		end
		return
	end
	local newRoll = typeof(leg.c) == "string"
	if rec and ((newRoll and leg.c ~= rec.c) or (newRoll and rec.dying)) then
		dropRec(id) -- the next roll under the same id
		beatenMap[id] = nil
		rec = nil
	end
	if not rec then
		if not newRoll then
			return -- a leg for a boss this client never heard the creature of: the next full set carries it
		end
		local _, kind = Ids.parseRoamer(id)
		rec = { id = id, c = leg.c, v = if typeof(leg.v) == "string" then leg.v else nil, leg = leg, arrive = not isFull, kind = kind }
		recs[id] = rec
	end
	if rec.dying and rec.c == leg.c then
		rec.dying = nil -- (a full set after the leave: alive again)
	end
	if typeof(leg.c) == "string" then
		rec.c = leg.c
		rec.v = if typeof(leg.v) == "string" then leg.v else rec.v
	end
	rec.leg = leg
end

function V.roamPrune(idSet)
	for id in pairs(table.clone(recs)) do
		if not idSet[id] then
			dropRec(id)
		end
	end
end

function V.roamBeaten(p)
	if typeof(p) ~= "table" then
		return
	end
	if p.full == true then
		table.clear(beatenMap)
	end
	if typeof(p.beaten) == "table" then
		for _, e in ipairs(p.beaten) do
			if typeof(e) == "table" and typeof(e.id) == "string" then
				beatenMap[e.id] = if typeof(e.backAt) == "number" then e.backAt else true
			end
		end
	end
	if typeof(p.cleared) == "table" then
		for _, id in ipairs(p.cleared) do
			if typeof(id) == "string" then
				beatenMap[id] = nil
			end
		end
	end
end

function V.setPower(n: number)
	myPower = n
	for _, rec in pairs(recs) do
		applyColours(rec)
	end
end

function V.roamBoss(id: string): Model?
	local rec = recs[id]
	return rec and rec.boss or nil
end

function V.roamIds(): { string }
	local out = {}
	for id in pairs(recs) do
		table.insert(out, id)
	end
	table.sort(out)
	return out
end

-- For checks and the probe: what this client draws for a roamer.
function V.roamState(id: string)
	local rec = recs[id]
	if not rec then
		return nil
	end
	local now = Clock.now()
	local want = Roam.at(rec.leg, now)
	local pos = rec.boss and rec.boss:GetPivot().Position
	return {
		id = id, creatureId = rec.c, variant = rec.v, drawn = rec.boss ~= nil, pos = pos, wanted = want,
		err = if pos then (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(want.X, 0, want.Z)).Magnitude else nil,
		walking = Roam.walking(rec.leg, now), anim = rec.anim == true, beaten = isBeaten(id, now), held = rec.leg.f == true, taken = takenFor(rec),
		frozen = rec.frozen ~= nil, dying = rec.dying ~= nil, range = rec.range, band = rec.band, boss = rec.boss, ring = rec.ring,
		popping = rec.born ~= nil, gone = rec.gone == true, kind = rec.kind, ringShown = rec.ring ~= nil and rec.ring.Transparency < 1, tag = rec.gui ~= nil, leg = rec.leg,
		power = rec.power and rec.power.Text, power_color = rec.power and rec.power.TextColor3:ToHex(),
	}
end

function V.roamStats()
	local drawn, anim = 0, 0
	for _, rec in pairs(recs) do
		if rec.boss then
			drawn += 1
		end
		if rec.anim then
			anim += 1
		end
	end
	return { roamers = #V.roamIds(), drawn = drawn, animated = anim, created = stats.created, destroyed = stats.destroyed, reused = stats.reused, pooled = stats.pooled, poolCount = poolCount, bursts = stats.bursts, fxChildren = #V.fx():GetChildren() }
end

-- Which roamer's fight range holds the player: nearest by range fraction. Not a beaten one, not one that is leaving or arriving.
function V.inRange(rootPos: Vector3): string?
	local now = Clock.now()
	local best, bestF = nil, math.huge
	for id, rec in pairs(recs) do
		if rec.boss and rec.range and not rec.dying and not isBeaten(id, now) and not takenFor(rec) then
			local p = Roam.at(rec.leg, now)
			local d = Vector2.new(rootPos.X - p.X, rootPos.Z - p.Z).Magnitude
			if d <= rec.range and math.abs(rootPos.Y - p.Y) <= 10 and d / rec.range < bestF then
				best, bestF = id, d / rec.range
			end
		end
	end
	return best
end

-- ------------------------------------------------------------------------------------------------------ fight (the fighter's own)
local function onFightState(p)
	if typeof(p) ~= "table" or typeof(p.state) ~= "string" then
		return
	end
	local id = p.padId -- the roamer id (Fight.State.padId carries it)
	local rec = typeof(id) == "string" and recs[id] or nil
	if not rec then
		return
	end
	if p.state == "started" then
		lastFightRoamer = id
		local now = Clock.now()
		local pos = if typeof(p.bossPos) == "Vector3" then p.bossPos else Roam.at(rec.leg, now)
		pos = Vector3.new(pos.X, Roam.at(rec.leg, now).Y, pos.Z)
		local char = Players.LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local face = if root then Vector3.new(root.Position.X, pos.Y, root.Position.Z) else pos + Vector3.zAxis
		rec.frozen = if (face - pos).Magnitude > 0.1 then CFrame.lookAt(pos, face) else CFrame.new(pos)
		rec.mine, rec.winHold = true, false
	elseif p.state == "win" then
		rec.winHold = true -- stays where it was beaten for the carry's hop, then rejoins its leg as this player's faded copy
		rec.winUntil = os.clock() + 8
	elseif p.state == "loss" or p.state == "run" then
		rec.frozen, rec.mine, rec.winHold = nil, false, false
	end
end
V._onFightState = onFightState -- for checks (a fake Fight.State)

-- ------------------------------------------------------------------------------------------------------ the frame
local function fadeParts(model: Model, alpha: number)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = alpha
		end
	end
end

local function slowTick(camPos: Vector3?, now: number)
	-- who is animated: the WALK_BUDGET nearest drawn bosses
	local list = {}
	for _, rec in pairs(recs) do
		if rec.boss and rec.boss.Parent and not rec.dying then
			local pos = Roam.at(rec.leg, now)
			table.insert(list, { rec = rec, d = if camPos then (camPos - pos).Magnitude else 0 })
		end
	end
	table.sort(list, function(a, b)
		return a.d < b.d
	end)
	-- tags (P2): each edge has hysteresis, a farther tag covering a nearer one on screen shows its dot, a mode holds TAG_HOLD_S
	local cam = workspace.CurrentCamera
	local placed = {} -- screen points of the text tags already kept this tick (nearest first): { x, y, h }
	local clk = os.clock()
	for i, e in ipairs(list) do
		local rec = e.rec
		if rec.gui and rec.dot then
			if rec.near then
				rec.near = i <= TAG_EXIT_RANK
			else
				rec.near = i <= TAG_NEAREST
			end
			if rec.far then
				rec.far = e.d >= TAG_POWER_ONLY_FROM - TAG_BAND_PAD
			else
				rec.far = e.d >= TAG_POWER_ONLY_FROM + TAG_BAND_PAD
			end
			local want = if not rec.near then "dot" elseif rec.far then "power" else "full"
			if want ~= "dot" and cam and camPos then
				local body = rec.gui.Adornee
				local wp = (body and body.Position or Roam.at(rec.leg, now)) + rec.gui.StudsOffset
				local sp, onScreen = cam:WorldToViewportPoint(wp)
				if onScreen and sp.Z > 0 then
					-- W1-FIX: the size WorldLabel actually draws (its screen-space cap included), not a re-derived one
					local ws = WorldLabel.state(rec.gui)
					local f = (ws and ws.fs) or math.clamp(sp.Z / TAG_NEAR, WorldLabel.NEAR_MIN, 1)
					local h = TAG_H * f * cam.ViewportSize.Y / (2 * sp.Z * math.tan(math.rad(cam.FieldOfView) / 2))
					local hit = false
					for _, q in ipairs(placed) do
						local lim = math.max(h, q.h) * (if rec.covered then TAG_OVERLAP_OUT else TAG_OVERLAP_IN)
						if math.abs(sp.X - q.x) < lim * (TAG_W / TAG_H) * 0.6 and math.abs(sp.Y - q.y) < lim then
							hit = true
							break
						end
					end
					rec.covered = hit
					if hit then
						want = "dot"
					else
						table.insert(placed, { x = sp.X, y = sp.Y, h = h })
					end
				end
			end
			-- W1-FIX (G1 PlaytestBugs P2, two tags over each other 2.07 s): a tag COVERED by a nearer one drops to its dot after
			-- TAG_COVER_HOLD_S (1.0, still at most one change a second: P2's other row) instead of TAG_HOLD_S; worst overlap
			-- 1.0 + one 0.25 s tick + the 0.18 s fade, under P2's 1.5 s
			local held = clk - (rec.modeAt or 0)
			if want ~= rec.mode and (held >= TAG_HOLD_S or (want == "dot" and rec.covered and held >= TAG_COVER_HOLD_S)) then
				rec.mode = want
				rec.modeAt = clk
				rec.gui:SetAttribute("TagMode", want)
				V._tagFade(rec, want, false)
			end
		end
		-- shadow: 2 = every part (a roamer within SHADOW_NEAR, the fight ring), 1 = body groups only (up to SHADOW_DIST), 0 = none
		local sh = if e.d <= SHADOW_NEAR + (if rec.shadowOn == 2 then 8 else 0) then 2 elseif e.d <= SHADOW_DIST + (if rec.shadowOn and rec.shadowOn >= 1 then 8 else 0) then 1 else 0
		if rec.shadowOn ~= sh then
			rec.shadowOn = sh
			for _, d in ipairs(rec.boss:GetDescendants()) do
				if d:IsA("BasePart") then
					d.CastShadow = sh == 2 or (sh == 1 and (d.Name == "Body" or d.Name == "Upper"))
				end
			end
		end
		local want = i <= WALK_BUDGET
		if want and not rec.anim then
			rec.anim = true
			if BossMoves.restPivot(rec.boss) == nil then
				BossMoves.startPadIdle(rec.boss)
			end
		elseif not want and rec.anim then
			rec.anim = false
			if not rec.mine then
				BossMoves.stop(rec.boss) -- static: slides in the rest pose
			end
		end
		-- this player's beaten copy is faded (the carry's hop puts its own hide and show on the same model)
		local body = rec.boss.PrimaryPart
		if body and rec.boss:GetAttribute("CarryHidden") ~= true then
			local ghost = isBeaten(rec.id, now) or takenFor(rec) -- REL-BOSS-1: another player's fight: the same ghost look
			local wantA = if ghost then 0.75 else 0
			if not rec.dying and not rec.born and body.LocalTransparencyModifier ~= wantA then
				fadeParts(rec.boss, wantA)
			end
		end
		if rec.ring then
			local near = e.d <= (ROAM.RING_SHOW or 40) + rec.range
			local show = near and not isBeaten(rec.id, now) and not rec.dying and not takenFor(rec)
			rec.ring.Transparency = if show then RING_ALPHA else 1
		end
		if rec.gui then
			rec.gui.Enabled = not isBeaten(rec.id, now) and not rec.dying and not takenFor(rec)
		end
	end
end

initRoam = function()
	Net.get("Fight", "State").OnClientEvent:Connect(onFightState)
	local okEntered, entered = pcall(Net.get, "Zones", "Entered")
	if okEntered and entered then
		entered.OnClientEvent:Connect(warmNextZone) -- M75-PERF F1
	end
	local slowAcc, padAcc = 0, 1.9
	CollectionService:GetInstanceAddedSignal("HFB_BossPad"):Connect(function(pad)
		task.defer(padHide, pad)
	end)
	RunService.RenderStepped:Connect(function(dt: number)
		local now = Clock.now()
		local clk = os.clock()
		local cam = workspace.CurrentCamera
		local camPos = cam and cam.CFrame.Position
		stepBursts(clk)
		slowAcc += dt
		padAcc += dt
		if padAcc >= 2 then
			padAcc = 0
			V.hidePads() -- the pads stay out of sight (a late stream-in, a rebuilt pad)
		end
		local slow = slowAcc >= 0.25
		if slow then
			slowAcc = 0
		end
		local creates = 0
		for id, rec in pairs(recs) do
			local leg = rec.leg
			local pos = Roam.at(leg, now)
			if not rec.dying and goneFor(rec, now) then
				if rec.boss then
					if rec.boss:GetAttribute("CarryHidden") ~= true then
						burst(pos, C.tier[tierOf(rec.c)] or C.white, false, rec.H or 6)
					end
					destroyBoss(rec)
				end
				rec.gone = true
				continue
			elseif rec.gone then
				rec.gone = nil
				rec.popIn = true -- back: the next create arrives with the spawn burst and the pop
			end
			if rec.dying then
				local a = (clk - rec.dying) / LEAVE_S
				if a >= 1 or not rec.boss then
					dropRec(id)
					continue
				end
				if rec.boss then
					fadeParts(rec.boss, a)
				end
			end
			if not rec.boss then
				local d = if camPos then (camPos - pos).Magnitude else 0
				if d < WARM_DIST and not rec.dying then
					warmCreature(rec.c) -- M6-G2: build its moves in the background before it is drawn (once per id)
				end
				if d < CREATE_DIST and not rec.dying and creates < MAX_CREATES_PER_FRAME and (not camPos or V.visibleFrom(camPos, pos)) then
					if roamerWaitsForWarm(rec.c) then
						continue -- M75-PERF F1: drawn on a later frame, once its warm has ended (its first walk then builds nothing)
					end
					creates += 1
					local arrive = (rec.arrive == true and (now - leg.t) < 3) or rec.popIn == true
					rec.arrive, rec.popIn = nil, nil
					createBoss(rec, pos, arrive)
				end
			else
				local m = rec.boss
				if not m.Parent then
					destroyBoss(rec)
				else
					local d = if camPos then (camPos - pos).Magnitude else 0
					if slow and camPos and not rec.mine and not rec.dying then
						-- behind a gate wall for HIDE_AFTER_S: drop it (a sight line that flickers at the opening's edge keeps it)
						if V.visibleFrom(camPos, pos) then
							rec.hidSince = nil
						else
							rec.hidSince = rec.hidSince or clk
						end
					end
					if (d > DESTROY_DIST or (rec.hidSince and clk - rec.hidSince > 1.5)) and not rec.mine and not rec.dying then
						rec.hidSince = nil
						destroyBoss(rec)
					else
						if rec.winHold and clk > (rec.winUntil or 0) then
							rec.frozen, rec.mine, rec.winHold = nil, false, false
						end
						local h = Roam.heading(leg)
						if h then
							rec.head = h
						end
						local face = rec.head or Vector3.zAxis
						local target = rec.frozen or CFrame.lookAt(pos, pos + face)
						if rec.born and not rec.frozen then
							local pa = math.clamp((clk - rec.born) / POP_S, 0, 1)
							target = target + Vector3.new(0, POP_RISE * (1 - pa) * (1 - pa), 0)
						end
						if not rec.mine and not rec.frozen and not leg.f and rec.heldPose ~= false then
							-- W1-FIX look item 6: a fight's held pose (wind-up raised, defeat) never walks on with the roamer
							rec.heldPose = if BossMoves.clearHeld(m) then nil else false
						elseif leg.f or rec.mine then
							rec.heldPose = nil -- a fight may leave a held pose again: look once more when it walks on
						end
						if rec.anim and not rec.mine then
							local walking = Roam.walking(leg, now)
							BossMoves.walk(m, if walking then leg.s else 0, face)
						end
						BossMoves.place(m, target)
						-- arrival fade-in
						if rec.born then
							local a = (clk - rec.born) / POP_S
							if a >= 1 then
								rec.born = nil
								fadeParts(m, 0)
							else
								fadeParts(m, 1 - a)
							end
						end
						local ring = rec.ring
						if ring then
							local gp = if rec.frozen then rec.frozen.Position else pos
							ring.CFrame = CFrame.new(gp.X, gp.Y + 0.12, gp.Z) * CFrame.Angles(0, 0, math.pi / 2)
						end
					end
				end
			end
		end
		if slow then
			slowTick(camPos, now)
		end
		outAcc += dt
		if outAcc >= PERF.OUTLINE_TICK_S then
			outAcc = 0
			V._outlineTick()
		end
	end)
end

return V
