--!nonstrict
-- Controllers/Tutorial: the tutorial's client brain (G15). M5-T-2 (m5-design.md section 8; m5-contract.md sections 1 and 7).
-- It reads Tutorial.State (Systems/Tutorial is the authority: it decides every step is done) and draws it through Ui/Tutorial (the dim, the hole,
-- the plate) and Controllers/Arrow (the tall voxel arrow and beacon over a world target). It decides nothing, except the doneBy 'client' rows
-- of Config.Tutorial (T12, T13, T14), which it reports with Tutorial.Advance.
--   Tutorial.start(ctx)                 ctx from Main.client (Hud, Fight, Carry, BurstClock, FightEvents ...)
--   Tutorial.state() -> State?          the last Tutorial.State payload
--   Tutorial.active() -> boolean        a step is showing (screens use it to hide HUD badges: D 6)
--   Tutorial.onState(fn(state))         after every Tutorial.State
--   Tutorial.advance(step) / Tutorial.skip()   send Tutorial.Advance { step } / Tutorial.Skip { confirmed = true }
--   Tutorial.preview(step, extra?)      display only, no remote: draws that step as if the server had sent it (the orchestrator's "show hook":
--                                      the server hook HFB_TutorialStep jumps the real step; this one is for the client checks). preview(0) clears.
--   Tutorial.snapshot()                 what the controller shows now (step, stage, line, arrow owner)
-- One guide at a time: the old first-session arrow funnel is off (Config.Funnel.ARROW.LEGACY); this module is the only caller of Arrow.aim("tutorial").
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")

local Tutorial = {}
Tutorial.AUTO_START = false -- started by name from Main.client
Tutorial.STUB = false

local current: any = nil
local listeners: { (any) -> () } = {}
local Net: any = nil
local Config: any = nil
local Skin: any = nil
local Ui: any = nil
local Arrow: any = nil
local Trail: any = nil -- Controllers/TutorialTrail (TUT-ZONE1): the ground dashes toward a world step's target
local Look: any = nil -- Controllers/TutorialLook (TUT-ZONE1-2): the camera turns to the way at T1 and T5
local Hud: any = nil
local Counters: any = nil
local ctxRef: any = nil

local POLL_S = 0.1

-- M6-G2 (orchestrator's looks, G1 and CR-S3: on a fresh profile the tutorial's banner and dim rectangle covered the review view): true while this player's
-- root is over the review place (Workspace.ReviewLine, the manager's Studio review line, studio/BuildReviewLine.lua; Persistent, so its box is read once).
-- A place without it is never "in review".
local reviewBox: { lo: Vector3, hi: Vector3 }? = nil
local function inReviewPlace(): boolean
	local rl = workspace:FindFirstChild("ReviewLine") -- stream-ok: polled every POLL_S, and the line is Persistent
	if not rl then
		reviewBox = nil
		return false
	end
	-- the line's Floor part only: the model also holds the GoPad and HomeSpawn in the hub, so its whole box would cover the hub (measured: hidden at spawn)
	local floor = rl:FindFirstChild("Floor")
	if not reviewBox and floor and floor:IsA("BasePart") then
		local half = floor.Size / 2 + Vector3.new(20, 40, 20) -- margin: walking off the edge of the floor, jumping
		reviewBox = { lo = floor.Position - half, hi = floor.Position + half }
	end
	local box = reviewBox
	local char = Players.LocalPlayer and Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (box and root) then
		return false
	end
	local p = (root :: BasePart).Position
	return p.X >= box.lo.X and p.X <= box.hi.X and p.Y >= box.lo.Y and p.Y <= box.hi.Y and p.Z >= box.lo.Z and p.Z <= box.hi.Z
end
Tutorial.inReviewPlace = inReviewPlace -- for checks
local shownStep = 0 -- the step the Ui shows now
local stage = 1 -- the stage inside a 'a>b' step
local stageAt = 0
local lastProgress = 0
local power = 0
local windupLive = false
local holdReleases = 0
local ghostedFor = 0
local upgradesOpenAt: number? = nil
local upgradesSeen = false
local sentFor = 0 -- the last step an Advance went out for (one per step)
local previewing = false
local lastLine = ""
-- M6 N3 (the manager's M5 playtest: on the pad, off, back on, and the Huss button was not spotlit again): the sub last DRAWN, kept
-- here. It used to live on the State table (s._lastSub), and every State is a new table, so a State with no sub (back on the pad)
-- compared nil with "" and was never drawn: the walk-to-bag line and hole stayed.
local drawnSub: string? = nil
local rewardShownFor = false
local claimPending = false -- a CLAIM press waits for its Tutorial.Result
local acc = 0

local goalPending = false -- M5 W5 (friction F1): a tutorial ran this session and ended; "Next: ..." shows once the screens are clear
function Tutorial.state(): any?
	return current
end

-- M5 W5 (friction F2): does the player already have the Power the tutorial's boss asks for? Then a tutorial loss was a missed counter, not
-- a lack of Power (the line and the toast say so).
function Tutorial.enoughPower(): boolean
	local need = (current and tonumber(current.goal)) or (Config and Config.Zones and Config.Zones.POWER and Config.Zones.POWER[Config.Tutorial.POWER_GOAL_CREATURE]) or 10
	return power >= need
end
function Tutorial.active(): boolean
	return current ~= nil and current.done ~= true and (tonumber(current.step) or 0) >= 1
end

-- ---------------------------------------------------------------- TUT-FIX-2: nothing auto-opens over the tutorial
-- The orchestrator's real play look (2026-11-29): a "GOT IT! Starter Pack OWNED" card stood over T1. Every screen that opens BY ITSELF
-- (the grant card, the Starter Pack offer, "While you were away", the daily Rewards, the event banner's big plate, the zone card) asks
-- Tutorial.holdsAuto() first and, while it is true, hands its opening to Tutorial.later(key, fn): queued, keyed (a newer one of the same
-- key replaces the older), run in order once the tutorial is done or skipped, one at a time, each when no modal and no celebration card
-- is up (the T14 CLAIM opens Rewards: the queue waits for it to close). Before the first State arrives the client does not know whether
-- a tutorial runs, so it holds then too (at most UNKNOWN_HOLD_S). Screens a player opens (a tile, a prompt) are never held.
-- Edit-mode checks never start this controller: holdsAuto() is false there and later() runs at once.
local started = false
local startedAt = 0
local UNKNOWN_HOLD_S = 25 -- longer than REQUEST_TRIES x REQUEST_EVERY_S: the client has asked for its State by then
local queue: { { key: string, fn: () -> () } } = {}
local flushing = false
Tutorial.heldTotal = 0 -- (the probe reads these)
Tutorial.ranTotal = 0

function Tutorial.holdsAuto(): boolean
	if not started then
		return false
	end
	if current == nil or previewing then
		return current == nil and os.clock() - startedAt < UNKNOWN_HOLD_S
	end
	return Tutorial.active()
end

function Tutorial.later(key: string, fn: () -> ()): boolean
	if not Tutorial.holdsAuto() then
		task.spawn(fn)
		return false
	end
	for i, q in ipairs(queue) do
		if q.key == key then
			table.remove(queue, i)
			break
		end
	end
	table.insert(queue, { key = key, fn = fn })
	Tutorial.heldTotal += 1
	return true
end

function Tutorial.heldKeys(): { string }
	local out = {}
	for _, q in ipairs(queue) do
		table.insert(out, q.key)
	end
	return out
end

local function screensBusy(): boolean
	local okH, H = pcall(function()
		return require(script.Parent.Parent.Ui.Hud)
	end)
	if okH and H and type(H.modalShowing) == "function" and H.modalShowing() then
		return true
	end
	local okK, K = pcall(function()
		return require(script.Parent.Parent.Ui.Kit)
	end)
	return okK and K and type(K.celebrateActive) == "function" and K.celebrateActive() == true
end

local function flush()
	if flushing or #queue == 0 then
		return
	end
	flushing = true
	task.spawn(function()
		while #queue > 0 do
			if Tutorial.holdsAuto() then
				break -- a replayed tutorial (the reset hook) holds again
			end
			if screensBusy() then
				task.wait(0.5)
			else
				local q = table.remove(queue, 1)
				Tutorial.ranTotal += 1
				pcall(q.fn)
				task.wait(0.6) -- the next one after this one has opened (it then waits for it to close)
			end
		end
		flushing = false
	end)
end
function Tutorial.onState(fn: (any) -> ())
	table.insert(listeners, fn)
end

function Tutorial.advance(step: number)
	if Net then
		Net.get("Tutorial", "Advance"):FireServer({ step = step })
	end
end
-- the CLAIM press (Ui/Tutorial's button calls it through onClaim): the one Advance whose Result closes the reward card
function Tutorial.claim()
	claimPending = true
	Tutorial.advance(14)
end
function Tutorial.skip()
	if Net then
		Net.get("Tutorial", "Skip"):FireServer({ confirmed = true })
	end
end

-- ---------------------------------------------------------------- the world, by name

local function ownPart(tag: string, spotIndex: number?, glowOnly: boolean?): BasePart?
	local me = Players.LocalPlayer.UserId
	for _, part in ipairs(CollectionService:GetTagged(tag)) do -- stream-ok: read again every poll, never held
		local plot = part.Parent
		if part:IsA("BasePart") and plot and plot:GetAttribute("OwnerUserId") == me and (spotIndex == nil or part:GetAttribute("SpotIndex") == spotIndex) then
			if not glowOnly or part:GetAttribute("Glow") == true then
				return part
			end
		end
	end
	return nil
end

local function topOf(p: BasePart): Vector3
	return p.Position + Vector3.new(0, p.Size.Y / 2, 0)
end

local function targetInfo(): any
	return current and current.target or {}
end

local function bossPoint(): Vector3?
	local ok, BV = pcall(function()
		return require(script.Parent.BossVisuals)
	end)
	if not ok or type(BV) ~= "table" or type(BV.roamState) ~= "function" then
		return nil
	end
	local ids = {}
	if targetInfo().roamerId then
		table.insert(ids, targetInfo().roamerId)
	end
	for _, id in ipairs(Config.Funnel.ARROW.BOSS_ROAMERS or {}) do
		table.insert(ids, id)
	end
	for _, id in ipairs(ids) do
		local st = BV.roamState(id)
		if st and not st.beaten and not st.taken then -- REL-BOSS-1: skip a boss another player is fighting
			return st.wanted
		end
	end
	return nil
end

local function bossRoamer(): any
	local ok, BV = pcall(function()
		return require(script.Parent.BossVisuals)
	end)
	if not ok or type(BV) ~= "table" then
		return nil
	end
	local ids = {}
	if targetInfo().roamerId then
		table.insert(ids, targetInfo().roamerId)
	end
	for _, id in ipairs(Config.Funnel.ARROW.BOSS_ROAMERS or {}) do
		table.insert(ids, id)
	end
	for _, id in ipairs(ids) do
		local st = BV.roamState(id)
		if st and not st.beaten and not st.taken then -- REL-BOSS-1: skip a boss another player is fighting
			return st
		end
	end
	return nil
end

-- the zone 1 gate on the lane, flat on the ground (the fallback aim of T5 while the boss is not known here)
local function gatePoint(): Vector3
	local lane = Config.Zones.LANE
	local axis = Vector3.new(lane.axis.X, 0, lane.axis.Z)
	axis = if axis.Magnitude > 1e-6 then axis.Unit else Vector3.new(0, 0, 1)
	local F = Config.Zones.ROAM and Config.Zones.ROAM.FALLBACK_AREA
	local y = if F and typeof(F.GROUND_Y) == "number" then F.GROUND_Y else 0
	local p = Vector3.new(lane.origin.X, 0, lane.origin.Z) + axis * Config.Zones.gateZ(1)
	return Vector3.new(p.X, y, p.Z)
end

local GETTERS = {
	bagPad = function()
		local p = ownPart("HFB_BagPad")
		return p and topOf(p) or nil
	end,
	-- TUT-FIX-2 (look review M4a): T1's hole frames the pad AND the bag the line names (the plot's "Bag" model beside the pad)
	bagArea = function()
		local p = ownPart("HFB_BagPad")
		if not p then
			return nil
		end
		local bag = p.Parent and p.Parent:FindFirstChild("Bag")
		local list = { p }
		if bag and (bag:IsA("Model") or bag:IsA("BasePart")) then
			table.insert(list, bag)
		end
		return { union = list }
	end,
	cashPad = function()
		local p = ownPart("HFB_CashPad", targetInfo().spotIndex or 1)
		return p and topOf(p) or nil
	end,
	emptySpot = function()
		local idx = targetInfo().spotIndex
		local p = (idx and ownPart("HFB_Spot", idx)) or ownPart("HFB_Spot", nil, true) or ownPart("HFB_Spot", 1)
		return p and topOf(p) or nil
	end,
	placedBoss = function()
		local p = ownPart("HFB_Spot", targetInfo().spotIndex or 1)
		return p and (topOf(p) + Vector3.new(0, 3, 0)) or nil
	end,
	bagBoss = function()
		local pos = bossPoint()
		if pos == nil then
			-- TUT-ZONE1: the client does not know where the tutorial boss is yet (not streamed, not announced): the arrow, the pointer and the
			-- trail go to the zone 1 gate instead of vanishing, and the boss takes over the moment it is known
			pos = gatePoint()
		end
		return pos + Vector3.new(0, 4, 0)
	end,
	fightBoss = function()
		local f = ctxRef and ctxRef.Fight and ctxRef.Fight.active and ctxRef.Fight.active()
		if f and f.boss and f.boss.Parent then
			return f.boss
		end
		local pos = bossPoint()
		return pos and (pos + Vector3.new(0, 4, 0)) or nil
	end,
	droppedBoss = function()
		local d = workspace:FindFirstChild("DropPlate", true) -- stream-ok: read again every poll, never held
		return d and d:IsA("BasePart") and (d.Position - Vector3.new(0, 4, 0)) or nil
	end,
	powerGoal = function()
		return nil
	end,
}

-- the arrow's name for the world steps (the legacy funnel's step names, kept so the old rows still read) and its lift
local ARROW_FOR = {
	bagPad = { name = "bag", lift = "bag" },
	bagBoss = { name = "boss", lift = "boss" },
	emptySpot = { name = "home", lift = "home" },
	droppedBoss = { name = "home", lift = "boss" },
	cashPad = { name = "cash", lift = "cash" },
	placedBoss = { name = "upgrade", lift = "upgrade" },
}

local function worldPos(v: any): Vector3?
	if typeof(v) == "Vector3" then
		return v
	elseif typeof(v) == "Instance" and v:IsA("BasePart") then
		return topOf(v)
	elseif typeof(v) == "Instance" and v:IsA("Model") then
		return v:GetPivot().Position
	end
	return nil
end

-- ---------------------------------------------------------------- lines

local function fillLine(key: string?): string?
	if not key then
		return nil
	end
	local N = Skin.Names
	local text = N.ui.tutorial[key]
	-- REL-CONSOLE: a line that says "Tap" has a gamepad wording (<key>Pad, e.g. "Press RT to HUSS!") used while a gamepad is the input in use
	local padLine = N.ui.tutorial[key .. "Pad"]
	if type(padLine) == "string" then
		local okI, Input = pcall(require, script.Parent.Input)
		if okI and type(Input) == "table" and type(Input.kind) == "function" and Input.kind() == "gamepad" then
			text = padLine
		end
	end
	if type(text) ~= "string" then
		return nil
	end
	local boss = N.creatures[Config.Tutorial.POWER_GOAL_CREATURE] or ""
	local st = bossRoamer()
	if st and st.creatureId and N.creatures[st.creatureId] then
		boss = N.creatures[st.creatureId]
	end
	local need = Config.Zones and Config.Zones.POWER and Config.Zones.POWER[Config.Tutorial.POWER_GOAL_CREATURE]
	local goal = (current and current.goal) or need or 10
	local rebirthNeed = Config.Rebirth and Config.Rebirth.REQUIRED and Config.Rebirth.REQUIRED[1] or 1e6
	return Hud.fill(text, {
		n = Counters.short(goal),
		boss = boss,
		hazard = (N.hazards and N.hazards[1]) or "",
		power = Counters.short(rebirthNeed),
	})
end

-- ---------------------------------------------------------------- showing a step

local function rows(): any
	return Config.Tutorial.STEPS
end

local function stagesOf(row: any): { string }
	local out = {}
	for part in string.gmatch(row.target or "", "[^>]+") do
		table.insert(out, part)
	end
	return out
end

local function modalOpen(name: string): boolean
	local r = Hud.root and Hud.root()
	local m = r and r:FindFirstChild("Modal_" .. name, true)
	return m ~= nil and m:IsA("GuiObject") and m.Visible
end

local function clearWorld()
	if Arrow then
		Arrow.clear("tutorial")
	end
	if Trail then
		Trail.clear()
	end
end

local function aimWorld(targetName: string)
	local info = ARROW_FOR[targetName]
	local getter = GETTERS[targetName]
	if not (Arrow and info and getter) then
		clearWorld()
		return
	end
	-- TUT-ZONE1: the dashes on the ground along the way (T1, T2/T3 off the pad, T5, T8 to T10); same target as the arrow
	local T = Config.Tutorial.TRAIL
	if Trail and T and T.ENABLED and T.STEPS[targetName] then
		Trail.set({
			key = targetName,
			pos = function()
				return worldPos(getter())
			end,
			drop = T.DROP[targetName] or 0,
			stop = T.STOP[targetName] or T.STOP_STUDS,
		})
	elseif Trail then
		Trail.clear()
	end
	Arrow.aim({
		owner = "tutorial",
		name = info.name,
		lift = info.lift,
		column = true,
		pos = function()
			return worldPos(getter())
		end,
	})
end

local function stageReset()
	stage = 1
	stageAt = os.clock()
	lastProgress = os.clock()
end

local function showStep(s: any)
	local n = tonumber(s.step) or 0
	local row = rows()[n]
	if not row then
		return
	end
	local stages = stagesOf(row)
	local tname = stages[math.min(stage, #stages)] or ""
	local lineKey = row.line
	local lineColor = "normal"
	local kind = row.kind
	local dim = row.dim
	local noTarget = false
	local keepEdge = false
	local arrowWorld = nil

	if s.sub and Skin.Names.ui.tutorial[s.sub] then
		lineKey = s.sub
	end
	if s.sub == "winLost" and Tutorial.enoughPower() and Skin.Names.ui.tutorial.counterLost then
		lineKey = "counterLost" -- M5 W5 (friction F2): the Power was enough, the counter was missed
	end
	if s.sub == "counterRetry" then
		lineColor = "red"
	end
	if n == 4 then
		kind, noTarget = "world", true
	elseif n == 5 then
		kind = "world"
		arrowWorld = "bagBoss"
	elseif n == 6 then
		lineColor = "red"
		keepEdge = true
		if not windupLive then
			-- before the first wind-up: no dim, no line; just the Skip
			Ui.show({ kind = "world", vignette = 0, line = nil, skip = s.skippable == true, progress = n / 14 })
			clearWorld()
			return
		end
	elseif n == 7 then
		kind, noTarget = "world", true
		arrowWorld = nil
	elseif n == 8 then
		kind = "world"
		arrowWorld = if s.sub == "carryDropped" then "droppedBoss" else "emptySpot"
		tname = arrowWorld
	elseif n == 9 then
		kind = "world"
		arrowWorld = "emptySpot"
	elseif n == 10 then
		kind = "world"
		arrowWorld = "cashPad"
	elseif n == 11 then
		if stage == 1 then
			arrowWorld = "placedBoss"
		end
	elseif n == 12 then
		if stage == 2 and not s.sub then
			lineKey = "upgradesStrength"
		end
	elseif n == 13 then
		if stage == 2 and not s.sub then
			lineKey = "rebirthTile"
		end
	elseif n == 1 then
		arrowWorld = "bagPad"
	end
	-- W5-FIX-A P2 (friction #5): T2 / T3 while off the own bag pad: the server's sub 'walkToBag' (T1's line); the bag arrow as T1,
	-- and the hole leaves the hidden Huss button for the bag area
	local walkToBag = (n == 2 or n == 3) and s.sub == "walkToBag"
	if walkToBag then
		arrowWorld = "bagPad"
	end
	if n == 14 then
		kind, dim, noTarget = "screen", 0, true
	end
	if n == 12 or n == 13 or n == 11 then
		-- the world arrow stays only while a world stage shows
		if arrowWorld == nil then
			clearWorld()
		end
	end
	if arrowWorld then
		aimWorld(arrowWorld)
	elseif n ~= 11 and n ~= 12 and n ~= 13 then
		clearWorld()
	end

	local spec = {
		kind = kind,
		target = if noTarget then nil else tname,
		dim = if n == 6 then (row.dim or 0.4) else dim,
		line = fillLine(lineKey),
		lineColor = lineColor,
		skip = s.skippable == true,
		progress = n / 14,
		keepEdge = keepEdge,
		noPlate = n == 14,
		key = ("%d:%d"):format(n, stage),
	}
	if n == 4 then
		spec.chip = { have = power, need = s.goal or Config.Zones.POWER and Config.Zones.POWER[Config.Tutorial.POWER_GOAL_CREATURE] or 10 }
	end
	-- a world step with a world target: the screen arrow is the world's (the voxel arrow); the Ui still draws the vignette and the edge pointer
	if kind == "world" and tname ~= "" and GETTERS[tname] then
		spec.target = function()
			return GETTERS[tname]()
		end
	end
	-- T1: a screen step on a world point (the bag pad): the hole goes on the projected point
	if n == 1 or walkToBag then
		spec.target = function()
			return GETTERS.bagArea()
		end
		if walkToBag then
			spec.key = ("%d:walk"):format(n)
		end
	elseif n == 11 and stage == 1 then
		spec.target = function()
			return GETTERS.placedBoss()
		end
	elseif n == 6 then
		spec.target = { function()
			return GETTERS.fightBoss()
		end, "hussButton", "holdBar" }
	end
	Ui.show(spec)
	lastLine = spec.line or ""
end

-- ---------------------------------------------------------------- the step machine

local function onStepChanged(prev: number, n: number, s: any)
	stageReset()
	upgradesOpenAt, upgradesSeen = nil, false
	holdReleases = 0
	windupLive = false
	if prev >= 1 and n > prev then
		Ui.complete()
	end
	if n == 3 and ghostedFor ~= n then
		ghostedFor = n
		task.delay(0.6, function()
			if shownStep == 3 then
				Ui.ghost()
			end
		end)
	end
end

local function advanceOnce(n: number)
	if sentFor ~= n then
		sentFor = n
		Tutorial.advance(n)
	end
end

local function pollStage(s: any, n: number)
	local now = os.clock()
	local row = rows()[n]
	local stages = row and stagesOf(row) or {}
	if n == 11 then
		local want = if modalOpen("Boss") then 2 else 1
		if want ~= stage then
			stage, stageAt, lastProgress = want, now, now
			return true
		end
	elseif n == 12 then
		local open = modalOpen("Upgrades")
		if open and stage == 1 then
			stage, stageAt, lastProgress = 2, now, now
			upgradesOpenAt, upgradesSeen = now, true
			return true
		end
		if open and upgradesOpenAt and now - upgradesOpenAt >= Config.Tutorial.UPGRADES_DWELL_S then
			advanceOnce(12)
		elseif not open and upgradesSeen then
			advanceOnce(12)
		end
	elseif n == 13 then
		local dwell = Config.Tutorial.TILE_SHOW_S
		if stage == 1 and now - stageAt >= dwell then
			stage, stageAt, lastProgress = 2, now, now
			return true
		elseif stage == 2 and now - stageAt >= dwell then
			advanceOnce(13)
		end
	end
	return false
end

-- TUT-ZONE1-2: the aim name Controllers/TutorialLook turns the camera to at this step (nil = no turn): T1 and the walk back to the bag at T2/T3, T5
local function lookAim(n: number, s: any): string?
	if n == 1 or ((n == 2 or n == 3) and s.sub == "walkToBag") then
		return "bagPad"
	elseif n == 5 then
		return "bagBoss"
	end
	return nil
end

local function refresh(force: boolean?)
	if not Ui then
		return
	end
	local s = current
	if not s or s.done == true or (tonumber(s.step) or 0) < 1 then
		if shownStep ~= 0 or force then
			if shownStep >= 1 and started and Config.Funnel then
				goalPending = true -- the tutorial ended (done or skipped) after showing: the next aim comes as one toast
			end
			shownStep = 0
			drawnSub = nil
			if Look then
				Look.poll(nil, 0)
			end
			Ui.hide()
			Ui.closeReward()
			clearWorld()
			rewardShownFor = false
		end
		return
	end
	local n = tonumber(s.step) or 0
	local changed = n ~= shownStep
	if changed then
		local prev = shownStep
		shownStep = n
		onStepChanged(prev, n, s)
	end
	-- M5 W5 (friction F8): a screen the player opened hides the dim until it closes (the step's own screen, the Boss panel at T11 and Upgrades at
	-- T12, keeps it)
	if Ui.setDimHidden then
		local own = (n == 11 and modalOpen("Boss")) or (n == 12 and modalOpen("Upgrades"))
		Ui.setDimHidden(Hud.modalShowing() and not own)
	end
	local stageMoved = pollStage(s, n)
	local line = s.sub or ""
	if changed or stageMoved or force or line ~= (drawnSub or "") then
		drawnSub = line
		if n == 14 then
			if not rewardShownFor then
				rewardShownFor = true
				local R = Config.Tutorial.REWARD
				local N = Skin.Names
				Ui.show({ kind = "screen", dim = 0, noPlate = true, progress = 1, skip = false })
				clearWorld()
				Ui.showReward({
					ribbon = N.ui.tutorial.done,
					big = N.ui.cashPrefix .. tostring(R.cash),
					sub = "+ " .. Hud.fill(N.ui.rewards.boostPower, { n = math.floor(R.seconds / 60) }),
					claimText = N.ui.tutorial.claim,
				})
			end
		else
			showStep(s)
		end
	elseif n == 4 then
		-- the Power goal chip follows the wallet
		showStep(s)
	end
	-- TUT-ZONE1-2: the camera to the way (its own 8 s nudge; never while a preview shows a step)
	if Look then
		Look.poll(if previewing then nil else lookAim(n, s), n)
	end
	-- the no-progress nudge
	if os.clock() - lastProgress >= Config.Tutorial.IDLE_PULSE_S then
		lastProgress = os.clock()
		Ui.pulse()
		if Arrow then
			Arrow.pulse()
		end
		if Trail then
			Trail.pulse()
		end
	end
end

-- M6 N8 (the manager's M5 playtest: after the tutorial "it got cut off there and didn't let me go farther"). Measured in a real play
-- session (TutorialLive walk + post): after CLAIM nothing was open and nothing ate input, but the guide arrow was GONE (no aim: the
-- legacy funnel is off and only the tutorial and events aim it) and the only direction was a 2.6 s toast. The goal guide: from the end
-- of the tutorial until the player starts a fight with the next goal's boss (Config.Funnel.ARROW.FIRST_BOSS, the Chomp Frog), the
-- arrow (owner "goal", Config.Funnel.ARROW.RANK.goal, under events and the tutorial) points at the bag while the Power is short of
-- that boss's, then at the zone 1 anchor roamer that carries it.
local goalGuide = false
local goalAimed: string? = nil
local function goalTarget(): (string?, (() -> Vector3?)?)
	local cfg = Config
	local id = cfg.Funnel.ARROW.FIRST_BOSS
	local need = cfg.Zones.POWER[id] or 0
	if power < need then
		return "bag", function()
			local pad = GETTERS.bagPad and GETTERS.bagPad()
			return worldPos(pad)
		end
	end
	return "boss", function()
		local okB, BV = pcall(require, script.Parent.BossVisuals)
		if not okB or type(BV.roamIds) ~= "function" then
			return nil
		end
		local best, bd = nil, math.huge
		local me = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		for _, rid in ipairs(BV.roamIds()) do
			local st = BV.roamState(rid)
			if st and st.creatureId == id and not st.beaten and not st.taken and st.wanted then
				local d = if me then (st.wanted - (me :: BasePart).Position).Magnitude else 0
				if d < bd then
					best, bd = st.wanted, d
				end
			end
		end
		return best
	end
end
local function goalTick()
	if not goalGuide or not Arrow then
		return
	end
	local name, pos = goalTarget()
	if pos and name ~= goalAimed then
		goalAimed = name
		Arrow.aim({ owner = "goal", name = name, lift = name, column = true, pos = pos })
	end
end
function Tutorial.goalGuide(on: boolean?)
	if on ~= nil then
		goalGuide = on == true
		goalAimed = nil
		if not goalGuide and Arrow then
			Arrow.clear("goal")
		end
	end
	return goalGuide
end

-- M5 W5 (friction audit F1): one toast after the tutorial: "Next: get 25 Power, then beat a Chomp Frog!". The Power and the boss come from
-- Config.Zones.POWER and Config.Funnel.FIRST_BOSS, the words from the skin; nothing is a literal here.
function Tutorial.showNextGoal(): boolean
	local here = script.Parent.Parent
	local okT, T = pcall(require, here.Ui.Toasts)
	local okH, H = pcall(require, here.Ui.Hud)
	local okC, Cn = pcall(require, here.Ui.Counters)
	local cfg = Config or require(ReplicatedStorage.Shared.Config)
	local skin = Skin or require(ReplicatedStorage.Shared.Skin)
	if not (okT and okH and okC and type(T.show) == "function") then
		return false
	end
	local text = skin.Names.ui.toasts and skin.Names.ui.toasts.nextGoal
	local id = cfg.Funnel and cfg.Funnel.ARROW and cfg.Funnel.ARROW.FIRST_BOSS -- M5 G5: FIRST_BOSS lives in Funnel.ARROW
	local need = id and cfg.Zones.POWER[id]
	if type(text) ~= "string" or not need then
		return false
	end
	T.show(H.fill(text, { power = Cn.short(need), boss = skin.Names.creatures[id] or id }), "good", cfg.Tutorial.GOAL_TOAST_S) -- M6 N8: long enough to read
	Tutorial.nextGoalShown = (Tutorial.nextGoalShown or 0) + 1
	return true
end

function Tutorial.preview(step: number, extra: any?)
	previewing = step > 0
	local s = { step = step, done = false, skippable = step >= Config.Tutorial.SKIP_FROM, target = {} }
	for k, v in pairs(extra or {}) do
		s[k] = v
	end
	if step <= 0 then
		s.done = true
	end
	sentFor = 0
	current = s
	shownStep = -1
	rewardShownFor = false
	refresh(true)
end

function Tutorial.snapshot()
	local owner, name = nil, nil
	if Arrow then
		owner, name = Arrow.aimed()
	end
	return { step = shownStep, stage = stage, line = lastLine, arrowOwner = owner, arrowName = name, windup = windupLive, previewing = previewing, power = power, trail = Trail and Trail.snapshot() or nil }
end

function Tutorial.start(ctx)
	ctxRef = ctx
	Net = require(ReplicatedStorage.Shared.Net)
	Config = require(ReplicatedStorage.Shared.Config)
	Skin = require(ReplicatedStorage.Shared.Skin)
	local here = script.Parent.Parent
	local okUi, UiMod = pcall(require, here.Ui.Tutorial)
	local okHud, HudMod = pcall(require, here.Ui.Hud)
	local okC, CountersMod = pcall(require, here.Ui.Counters)
	if not (okUi and okHud and okC) then
		warn("[HFB] Controllers/Tutorial: the overlay could not load: " .. tostring(UiMod))
		return
	end
	Ui, Hud, Counters = UiMod, HudMod, CountersMod
	started, startedAt = true, os.clock()
	local okA, ArrowMod = pcall(require, script.Parent.Arrow)
	Arrow = if okA then ArrowMod else nil
	local okT, TrailMod = pcall(require, script.Parent.TutorialTrail)
	Trail = if okT then TrailMod else nil
	local okL, LookMod = pcall(require, script.Parent.TutorialLook)
	Look = if okL then LookMod else nil
	if Look then
		Look.init({
			trail = Trail,
			aimPoint = function(name)
				local g = GETTERS[name]
				return g and worldPos(g()) or nil
			end,
			pulse = function()
				Ui.pulse()
				if Arrow then
					Arrow.pulse()
				end
				if Trail then
					Trail.pulse()
				end
			end,
			canTurn = function()
				if Hud.modalShowing() or inReviewPlace() then
					return false
				end
				local F = ctxRef and ctxRef.Fight
				return not (F and F.active and F.active())
			end,
			reduced = function()
				local okK, K = pcall(require, here.Ui.Kit)
				return okK and type(K.reduced) == "function" and K.reduced() == true
			end,
		})
	elseif not okL then
		warn("[HFB] Controllers/Tutorial: TutorialLook could not load: " .. tostring(LookMod))
	end
	for name, getter in pairs(GETTERS) do
		Ui.setTarget(name, getter)
	end
	Ui.onSkip(function()
		Tutorial.skip()
	end)
	Ui.onClaim(function()
		Tutorial.claim()
	end)
	Net.get("Tutorial", "State").OnClientEvent:Connect(function(s)
		if typeof(s) ~= "table" then
			return
		end
		previewing = false
		current = s
		s.step = tonumber(s.step) or 0
		for _, fn in ipairs(listeners) do
			task.spawn(fn, s)
		end
		refresh(false)
	end)
	-- TUT-FIX (2026-11-29): the server's join State goes out when the player connects, long before this handler exists, and is
	-- lost (measured in a real play session: the client never drew T1). So the client asks: Advance { step = 0 } is the state
	-- request; again every REQUEST_EVERY_S until a State has arrived (a slow phone, a dropped first answer).
	task.spawn(function()
		for _ = 1, Config.Tutorial.REQUEST_TRIES or 10 do
			if current ~= nil and not previewing then
				return
			end
			Net.get("Tutorial", "Advance"):FireServer({ step = 0 })
			task.wait(Config.Tutorial.REQUEST_EVERY_S or 2)
		end
	end)
	Net.get("Tutorial", "Result").OnClientEvent:Connect(function(r)
		if typeof(r) ~= "table" then
			return
		end
		if r.action == "skip" and r.ok then
			current = { step = 0, done = true, skippable = false }
			refresh(true)
		elseif r.action == "advance" then
			-- TUT-FIX: only the CLAIM's own answer closes the reward card. The T13 -> T14 advance answers ok with step = 14 too, and
			-- it arrives right after the State that drew the card: read as the claim, it closed the card before the player could
			-- press CLAIM (measured in the live walk: the card gone, the tutorial left on T14 with no CLAIM).
			if claimPending then
				claimPending = false
				Ui.rewardResult(r.ok == true)
				if r.ok then
					pcall(function()
						Hud.open("rewards")
					end)
				else
					sentFor = 0
				end
			elseif not r.ok then
				sentFor = 0 -- a refused client step is tried again by the poll
			end
		end
	end)
	-- M6 N8: the goal guide ends when the player takes on the goal's boss
	Net.get("Fight", "State").OnClientEvent:Connect(function(f)
		if goalGuide and typeof(f) == "table" and f.state == "started" and f.creatureId == Config.Funnel.ARROW.FIRST_BOSS then
			Tutorial.goalGuide(false)
		end
	end)
	Net.get("Profile", "Changed").OnClientEvent:Connect(function(p)
		if typeof(p) == "table" and typeof(p.power) == "number" then
			power = p.power
			if shownStep == 4 then
				refresh(true)
			end
		end
	end)
	-- the fight's wind-up (T6: the dim shows only while a wind-up is live; it never covers the telegraph: the hole holds the boss, the button and the bar)
	local FE = ctx and ctx.FightEvents
	if FE and type(FE.on) == "function" then
		FE.on("windup", function()
			windupLive = true
			if shownStep == 6 then
				refresh(true)
			end
		end)
		for _, ev in ipairs({ "countered", "hit", "moved", "ended" }) do
			FE.on(ev, function()
				windupLive = false
				if shownStep == 6 then
					refresh(true)
				end
			end)
		end
	end
	-- T3: the ghost fill after every third one-huss release
	local BC = ctx and ctx.BurstClock
	if BC and type(BC.onBeat) == "function" then
		BC.onBeat(function()
			if Look then
				Look.noteBeat() -- TUT-ZONE1-2: no camera turn within QUIET_AFTER_HUSS_S of a beat
			end
		end)
		BC.onBeat(function(ev)
			if shownStep ~= 3 or ev.noContact or ev.context ~= "bag" then
				return
			end
			local hussies = Config.Punch.HUSSIES[ev.grade] or 3
			if hussies < 2 and ev.n == 1 then
				holdReleases += 1
				if holdReleases % Config.Tutorial.HOLD.GHOST_EVERY == 0 then
					Ui.ghost()
				end
			end
		end)
	end
	-- T13: a tap moves on
	UserInputService.InputBegan:Connect(function(io)
		if shownStep == 13 and (io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch) then
			local now = os.clock()
			if now - stageAt > 0.3 then
				if stage == 1 then
					stage, stageAt, lastProgress = 2, now, now
					refresh(true)
				else
					advanceOnce(13)
				end
			end
		end
	end)
	local acc2 = 0
	RunService.Heartbeat:Connect(function(dt)
		acc2 += dt
		if acc2 >= POLL_S then
			acc2 = 0
			-- M6-G2: the overlay (dim, banner, plate, arrow) is hidden while the player stands in the review place, shown again on return
			if Ui and Ui.setAway then
				Ui.setAway(inReviewPlace())
			end
			refresh(false)
			if #queue > 0 and not flushing and not Tutorial.holdsAuto() then
				flush() -- TUT-FIX-2: the held screens, once the tutorial is done / skipped (or the State never came)
			end
			if goalPending and not Tutorial.holdsAuto() and #queue == 0 and not flushing and not screensBusy() then
				goalPending = false
				Tutorial.showNextGoal()
				Tutorial.goalGuide(true) -- M6 N8: and the arrow keeps pointing the way
			end
			goalTick()
		end
	end)
end

Tutorial._fillLine = fillLine -- REL-CONSOLE: the gamepad check reads a line's words (the <key>Pad wording)

return Tutorial
