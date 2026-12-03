--!strict
-- Systems/Carry: a boss on the player's head, dropping it, grabbing it back (brief systems 6 and 7; m1-contract.md
-- C, E, K, L; m2-contract.md C "Carry", C2, D "Not saved" with [M2-02 M7, M8]).
--
-- Every carry has an ORIGIN ([M2-02 M8]):
--   fight  : a beaten boss (Fight win, or the GrantBoss hook with to=head). Not owned until placed. It is the only
--            carry that can vanish: grace over, death, reset, falling off, leaving. Its uid is minted at the win with
--            Session.newUid (unique for ever).
--   crate  : taken out of the delivery crate (Base.TakeCrate). The boss stays in the profile's `crate` until the one
--            mutate that places or sells it; any other end of the carry leaves it in the crate.
--   spot   : picked up from one of the owner's spots (Base.PickUp). It stays in `bosses` at its spot until the one
--            mutate that places it elsewhere, swaps or sells it; any other end puts it back on that spot. Its pad
--            stops filling while it is carried (the pad's stamp is moved to "now" when it comes back).
-- Crate and spot carries are kept inside the owner's plot (brief 7: "a boss that belongs to you cannot be carried
-- out of your own base"): a carrier more than Config.Carry.BASE_MARGIN outside it is put back where it last stood
-- inside (TEAM CALL M2-11-3).
--
-- States (server's, per player): none -> carrying -> dropped (fight only; Hazards calls Carry.drop) -> carrying
-- (Carry.Grab, or walking into it, inside GRAB_S) or none (grace over) ; carrying -> placed (Base calls Carry.take).
-- The session's runtime key `carry` = { uid, creatureId, origin, spot, state } while carrying or dropped (Fight refuses
-- 'carrying' only while state is "carrying"; Income stops a carried spot boss's pad).
-- TEAM CALL REL-CARRY-1 (the manager, 2026-11-30: "if you beat a boss, drop it from the obstacles on the map, then fight a
-- different boss, it doesn't let you get it"): a dropped boss no longer blocks a fight. Starting a fight while your dropped
-- boss lies on the ground clears it (Carry.lose "fight": it is gone, as when its timer runs out), so the win's boss goes on
-- the head. One carried-or-dropped boss per player, always; nothing is duplicated (the old uid is never placed) and nothing
-- is granted without a win. A grab is refused while a fight runs.
-- REL-CARRY-10 (the manager, 2026-11-30: "it can stay for the regular 8 - 10 secfonds like when they run into an obstacle"): the
-- DROP button (Base.tryDrop) calls Carry.drop, the same function a hazard hit calls: a fight boss lies at the player's feet for
-- GRAB_S (grab back, timer, fight start: all as a hazard drop); a crate or spot boss goes back where the profile has it.
-- The walk-in grab waits until the dropper has once been more than WALK_IN_GRAB away from the boss (`armed`): a hazard pushes the
-- carrier 6 studs off at once, a DROP leaves the boss at the feet, and without this the next step would take it straight back.
--
-- Speed (M3-FC-1): walking = Boosts walk, carrying = Boosts.carrySpeed (walk x carryShare; pet_zoom is the Fast Carry
-- pass), never yields, put
-- back each step if anything changes it. Movement check ([M2-02 M7]) every Heartbeat on the flat: a step longer than
-- speed x dt x STEP_MULT + STEP_PAD is a teleport; more than speed x WINDOW_MULT + WINDOW_PAD over any WINDOW_S
-- window is over-speed. Either pulls the carrier back to its last good position (TEAM CALL M2-11-4).
--
-- c2s: Carry.Grab { uid }; Carry.Drop { sure } (handled by Systems/Base, REL-CARRY-2 / 10). s2c: Carry.State (owner).
-- Everyone: the Carry* attributes on the Player (REL-CARRY-12, Carry.send -> publish).
--
-- M7 CARRY_STACK (scripter E, W2, 2026-12-02; requirements/m7-carry-stack.md; m7-contract.md sections 0, 1, 3, 5). The carry is a STACK,
-- bottom to top, of up to Carry.limit(player) bosses: 1 with no rebirth, 2 from rebirth 1, 3 from rebirth 2 on (Config.CarryStack);
-- the flag off = 1 for everyone, and every rule below then reduces to the single carry above (exactly today's game).
--   * Every entry of a stack shares one state ("carrying", or "dropped" as one pile). Carry.get returns the TOP (every older caller
--     keeps reading one boss); Carry.stack / Carry.count read the whole pile.
--   * begin PUSHES on top while there is room (a win while carrying, a crate take, a pick-up); at the limit it refuses 'busy'. At most
--     one SPOT boss per stack (TEAM CALL M7-CS-1: Income and Base read one carried spot boss off the session's carry), and a uid is
--     never in a stack twice.
--   * drop (a hazard hit, the DROP button) drops the WHOLE stack (the manager: "hazards drop whole stack"): crate and spot bosses go
--     back where the profile has them, every fight boss lies in ONE pile at the feet with one shared GRAB_S timer. tryGrab with any uid
--     of the pile, or the walk-in, takes the whole pile back in its old order (TEAM CALL M7-GD-4). Past the timer the pile is lost.
--   * take pops the TOP (Base: place one by one, swap, sell); lose ends the whole stack, each boss by its origin (leave, death).
--   * The session's runtime `carry` = the spot boss if the stack holds one, else the top: { uid, creatureId, origin, spot, state,
--     count, uids }, so Income / Base / Upgrades / Fight keep their one-boss reads. Never saved (contract section 0).
--   * Speed does not change with the count (SPEED_PER_BOSS 1); while a fight holds a carrier still, neither the speed nor the movement
--     check touches them. The base rule holds while ANY crate or spot boss is in the stack.
--   * Analytics `CarryStack` (custom; value = bosses placed from it; limit, held, end = home | lost | left) when a stack that ever held
--     2 or more ends.
--
-- M7.5 THE STAMPEDE (M75-HZ, 2026-12-02; m7.5-contract.md 3.2, TEAM CALL M75-CT-5; m7-numbers 2.2). In-session server state, never saved.
--   * Starts in Carry.begin only for a NEW carry (the stack was empty: 0 -> 1) of origin "fight", the carrier's root inside zone 7's room
--     (gateZ(7) + ROOM_START .. gateZ(7) + ROOM_END along Z, |X - lane centre| <= ROOM_WIDTH / 2, all from Config.Zones), ZONE7 on.
--     Never on a push onto a stack, a re-grab (tryGrab / walk-in), a crate or spot carry, or with ZONE7 off.
--   * Ends, never to come back in that carry: Carry.drop why "hazard" -> LOST (StampedeLostAt = server time); the DROP button, the
--     stack's last take (placed / sold), Carry.lose (death, respawn, leave, grace, a fight start, a wipe) -> ended.
--   * Boost provider "stampede" (Config.Boosts.STAMPEDE: carryShare +0.25, walk x1.25; walk.max 80 clamps the top case), nil unless on.
--   * Replicated as Player attributes only (no remote): Stampede (true / nil), StampedeLostAt (number / nil, cleared at the next new carry).
--     With ZONE7 off neither is ever written.
--   * REL75 (TEAM CALL REL75-STAMP-1, the manager's playtest 2026-12-03): with Config.Boosts.STAMPEDE.zoneWalkMax, a pack starts in its
--     ZONE phase: walk = Boosts.KEYS.walk.max (80) until the server sees the carrier's root cross GATE 1 into the hub (Z < gateZ(1);
--     REL75-STAMP-2, the manager 2026-12-03: "the stampede should only drop the walkspeed back to what it was before after crossing gate 1.
--     like back to the lobby area. to give players a chance to run all the way back quicker." Was gate 7 in REL75-STAMP-1),
--     checked every Heartbeat in step(). That crossing spends it (once per carry; walking back into zone 7 does NOT bring it back) and
--     the pack's normal parts apply (45 base). The movement check keeps the old (higher) speed for WINDOW_S + ZONE_GRACE_S after the
--     drop, so the last second at 80 is never read as over-speed. No new attribute, no remote: CarrySpeed carries the speed as before.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Session = require(script.Parent.Parent.Data.Session)
local Zones = require(script.Parent.Zones)
local Fight = require(script.Parent.Fight)
local Bag = require(script.Parent.Bag)
local Boosts = require(script.Parent.Boosts) -- M3-FC-1: walk, carryShare (walk/carry tracks, pet_zoom = Fast Carry)
local Ids = require(Shared.Ids) -- M4-F10-1: Ids.VARIANTS
local SharedHazards = require(Shared.Hazards) -- REL-CARRY-10: ROOT_TO_FEET, the hazard drop's ground point
local TestHooks = require(Shared.TestHooks) -- M7 CARRY_STACK: HFB_CarryLimit
local Analytics = require(script.Parent.Analytics) -- M7 CARRY_STACK: the CarryStack event

export type CarryT = {
	state: "carrying" | "dropped",
	origin: string, -- "fight" | "crate" | "spot"
	uid: string,
	creatureId: string,
	level: number,
	bought: any?, -- the bought mark { source, buyer } or nil
	spot: number?, -- origin "spot": the spot it came from
	variant: string?, -- M4-F10-1: nil or one of Ids.VARIANTS ('titan'); Base saves it on the boss
	dropPos: Vector3?,
	graceEnds: number?,
	armed: boolean?, -- REL-CARRY-10: dropped and the dropper has stepped clear once: walking in grabs it
}

local Carry = {}

local ORIGINS = { fight = true, crate = true, spot = true }

local carries: { [Player]: CarryT } = {} -- the TOP of each stack (what Carry.get returns)
local stacks: { [Player]: { CarryT } } = {} -- M7 CARRY_STACK: bottom to top; every entry shares one state
-- M7 CARRY_STACK: one record per stack from its first boss to its end, for the CarryStack event
type Episode = { held: number, limit: number, placed: number, lost: boolean, left: boolean }
local episodes: { [Player]: Episode } = {}
-- M7 CARRY_STACK: the first stacked win ever (flags.StackSeen not yet true): the next Carry.State says stackFirst = true, once
local pendingFirst: { [Player]: boolean } = {}
local listeners: { (Player, string, CarryT?, string?) -> () } = {}
-- movement check: recent flat samples { pos, at } (os.clock) for the window, and the last good position
local samples: { [Player]: { { pos: Vector3, at: number } } } = {}
local lastInside: { [Player]: Vector3 } = {}
-- M7 security H1: while a fight holds a carrier, the spot the server put them on (re-taken when the hold changes: fight -> knockdown)
local held: { [Player]: { key: any, pos: Vector3 } } = {}
-- M7.5 the Stampede: true while this player's carry has the pack (see the header)
local stampedes: { [Player]: boolean } = {}
-- REL75: true while the pack is in its zone phase (max walk), cleared for good at the first gate 1 crossing into the hub (STAMP-2)
local stampedeZone: { [Player]: boolean } = {}
-- REL75: after the zone phase ends, the movement check keeps the higher speed until `untilAt` (os.clock)
local checkGrace: { [Player]: { speed: number, untilAt: number } } = {}
local ZONE_GRACE_S = 0.5 -- on top of Config.Carry.WINDOW_S (replication lag after the speed drop)

Carry.stats = {
	log = {} :: { any },
	refused = {} :: { [string]: number },
	pulledBack = 0,
	teleports = 0,
	overSpeed = 0,
	keptInBase = 0,
	stackEnds = {} :: { any }, -- M7 CARRY_STACK: every CarryStack event built (sent or not): { userId, placed, limit, held, ending }
}
local function logEvent(e: any)
	e.at = Zones.now()
	table.insert(Carry.stats.log, e)
	if #Carry.stats.log > 200 then
		table.remove(Carry.stats.log, 1)
	end
end
local function refused(reason: string)
	Carry.stats.refused[reason] = (Carry.stats.refused[reason] or 0) + 1
end

-- Carry.onChanged(fn(player, state, carry?, why?)): state "none" | "carrying" | "dropped" | "placed"; why is the reason
-- a carry ended ("grace", "died", "respawn", "left", "hazard", "speed", "check", ...) when state is "none".
-- M7 CARRY_STACK: carry = the boss concerned (the pushed one for "carrying", the popped one for "placed", the top otherwise);
-- a "placed" while bosses stay on the head is NOT followed by a "carrying" (nothing new began).
function Carry.onChanged(fn: (Player, string, CarryT?, string?) -> ())
	table.insert(listeners, fn)
end

-- The TOP of the stack (the only carry with the flag off), or nil.
function Carry.get(player: Player): CarryT?
	return carries[player]
end

-- M7 CARRY_STACK: the whole stack, bottom to top (a copy of the list; the entries are the live records: read only).
function Carry.stack(player: Player): { CarryT }
	return table.clone(stacks[player] or {})
end

-- M7 CARRY_STACK: how many bosses are on the head (or in the dropped pile); 0 with none.
function Carry.count(player: Player): number
	local st = stacks[player]
	return if st then #st else 0
end

function Carry.isCarrying(player: Player): boolean
	local c = carries[player]
	return c ~= nil and c.state == "carrying"
end

-- M7 CARRY_STACK seam for checks (Studio only in effect): replaces the limit while set (1..MAX).
Carry.testLimit = nil :: number?

-- M7 CARRY_STACK: how many bosses this player may carry at once. Flag CARRY_STACK off: 1. Studio: Carry.testLimit, then the hook
-- HFB_CarryLimit (1..MAX), replace it. Else Config.CarryStack.limitFor(profile.rebirths), read live (a rebirth is refused while carrying,
-- so the limit never falls under a carried stack).
function Carry.limit(player: Player): number
	local CS = Config.CarryStack
	if not Config.Features.on("CARRY_STACK") then
		return 1
	end
	if RunService:IsStudio() then
		local t = Carry.testLimit
		if typeof(t) == "number" and t >= 1 then
			return math.clamp(math.floor(t), 1, CS.MAX)
		end
		local ok, h = pcall(TestHooks.get, "CarryLimit") -- (pcall: the hook's HOOKS row is scripter D's line; unknown = unset)
		if ok and typeof(h) == "number" and h >= 1 then
			return math.clamp(math.floor(h), 1, CS.MAX)
		end
	end
	local p = Session.get(player)
	return CS.limitFor(p and p.rebirths or 0)
end

-- M7 CARRY_STACK: room for one more boss on the head now (no carry, a dropped pile that a new carry would clear, or a carried stack
-- under the limit).
function Carry.hasRoom(player: Player): boolean
	local c = carries[player]
	if not c or c.state ~= "carrying" then
		return true
	end
	return Carry.count(player) < Carry.limit(player)
end

-- Does the stack hold a boss of this origin?
local function holds(player: Player, origin: string): boolean
	for _, e in ipairs(stacks[player] or {}) do
		if e.origin == origin then
			return true
		end
	end
	return false
end
Carry.holds = holds

-- The walk speed the server holds a carrier to (Fast Carry from the pass cache; never yields).
-- REL-CARRY-13: with Config.Carry.SLOWDOWN off (the manager, 2026-12-01: "they should maintain their walkspeed") a carrier keeps
-- exactly the walk speed they have when not carrying; on, the old walk x carryShare. The movement check, the hazard tolerance and the
-- client's rock all follow this one number.
-- M7 CARRY_STACK: x SPEED_PER_BOSS per boss over one (1: the manager, "no change in carry speed").
function Carry.speed(player: Player): number
	-- REL75-STAMP-4 (the manager, 2026-12-03: "make the stampede walkspeed 100. until gate 1."): the pack's fast phase is a Stampede-only
	-- override of the final carry speed (Config.Boosts.STAMPEDE.zoneWalk), above the walk key's clamp, for this carrier only. REL75-STAMP-5: 110. Nothing else
	-- reads the walk key's max differently; a player without the pack never gets it (stampedeZone is server state set only at a pack start).
	if stampedes[player] == true and stampedeZone[player] == true then
		local S = Config.Boosts.STAMPEDE :: any
		if S.zoneWalkMax == true and typeof(S.zoneWalk) == "number" and S.zoneWalk > 0 then
			return S.zoneWalk
		end
	end
	return Carry.plainSpeed(player, true)
end

-- REL75-HAZ-1: the carry speed WITHOUT the pack (what this carrier walks at with no Stampede): the hazards' tolerance reads this for a pack
-- carrier, so every hazard hits a Stampede carrier exactly as it hits them at their normal carry speed.
-- withPack = true: the pack's own Boosts parts count (the M7.5 Stampede speed; Carry.speed outside the fast phase).
function Carry.plainSpeed(player: Player, withPack: boolean?): number
	local base
	if stampedes[player] == true and withPack ~= true then
		local v = Boosts.valuesWithout(player, "stampede")
		base = if Config.Carry.SLOWDOWN == true then v.walk * v.carryShare else v.walk
	else
		base = if Config.Carry.SLOWDOWN == true then Boosts.carrySpeed(player) else Boosts.get(player, "walk")
	end
	local n = Carry.count(player)
	local per = Config.CarryStack.SPEED_PER_BOSS
	if n > 1 and typeof(per) == "number" and per ~= 1 then
		return base * per ^ (n - 1)
	end
	return base
end

-- ------------------------------------------------------------------------------------------------ M7.5 the Stampede
-- Does this player's carry have the pack now?
function Carry.stampede(player: Player): boolean
	return stampedes[player] == true
end

-- Is the player's root inside zone 7's room? (Config.Zones only; zone 7 = the seven-zone table's last row, no literal.)
function Carry.inStampedeRoom(player: Player): boolean
	local r = Bag.root(player)
	if not r then
		return false
	end
	local Z = Config.Zones
	local R = Z.REGION
	local gate = Z.gateZ(#Z.Z7.ZONE_MIX)
	local pos = r.Position
	return pos.Z >= gate + R.ROOM_START and pos.Z <= gate + R.ROOM_END and math.abs(pos.X - Z.LANE.origin.X) <= R.ROOM_WIDTH / 2
end

-- Called by begin for a NEW carry (the stack was empty), before set(): clears the last pack's StampedeLostAt and starts the pack when
-- the rule allows. The flag is read first, so with ZONE7 off nothing below it runs (no position read, no attribute write).
local function stampedeOnNewCarry(player: Player, origin: string, fightZone: number?)
	if player:GetAttribute("StampedeLostAt") ~= nil then
		player:SetAttribute("StampedeLostAt", nil)
	end
	-- M75-SEC L1: the fight's zone comes from the server's fight (its roamer id), never the client-owned position alone
	if stampedes[player] or origin ~= "fight" or not Config.Features.on(Config.Zones.ZONE7_FLAG) or fightZone ~= #Config.Zones.Z7.ZONE_MIX
		or not Carry.inStampedeRoom(player) then
		return
	end
	stampedes[player] = true
	stampedeZone[player] = if (Config.Boosts.STAMPEDE :: any).zoneWalkMax == true then true else nil -- REL75: starts in the room = zone phase
	player:SetAttribute("Stampede", true)
	logEvent({ kind = "stampedeStart", userId = player.UserId })
	Boosts.refresh(player) -- Boost_walk / Boost_carryShare republished; set() then applies the carry speed with the pack
end

-- Ends the pack (no-op when it is not on). lost = a hazard hit scattered it. Call BEFORE set() so set's applySpeed reads the speed
-- without the pack.
local function stampedeEnd(player: Player, lost: boolean)
	if not stampedes[player] then
		return
	end
	stampedes[player] = nil
	stampedeZone[player] = nil -- REL75
	if player.Parent == Players then
		if lost then
			player:SetAttribute("StampedeLostAt", Zones.now())
		end
		player:SetAttribute("Stampede", nil)
		Boosts.refresh(player)
	end
	logEvent({ kind = "stampedeEnd", lost = lost, userId = player.UserId })
end

-- REL75: is this carry's pack still in its zone phase (max walk)? Server state only.
function Carry.stampedeZone(player: Player): boolean
	return stampedes[player] == true and stampedeZone[player] == true
end

-- REL75-STAMP-2: the zone phase ends (once per carry) when the server sees the root behind gate 1 (Z < Zones.gateZ(1): the line between
-- the hub and zone 1, the same line Systems/Zones.crossingHome uses for "home past zone 1"). Called from step().
local function stampedeZoneCheck(player: Player, r: BasePart, clock: number)
	if not stampedeZone[player] then
		return
	end
	local Z = Config.Zones
	if r.Position.Z >= Z.gateZ(1) then
		return
	end
	local before = Carry.speed(player)
	local S = Config.Boosts.STAMPEDE :: any
	if S.endsAtGate1 == true then
		-- REL75-STAMP-3 (the manager: "it doesn't go away after going through gate 1"): the Stampede ENDS here, as a finished pack ends
		-- (not lost: no StampedeLostAt; the Stampede attribute clears, the raptors leave, the provider stops): plain carry speed from now
		stampedeEnd(player, false)
	else
		stampedeZone[player] = nil -- STAMP-2: only the fast phase ends; the pack's own parts until it ends
		Boosts.refresh(player)
	end
	local after = Carry.speed(player)
	if before > after then
		checkGrace[player] = { speed = before, untilAt = clock + Config.Carry.WINDOW_S + ZONE_GRACE_S }
	end
	logEvent({ kind = "stampedeZoneEnd", userId = player.UserId, from = before, to = after, z = r.Position.Z, ended = S.endsAtGate1 == true })
	Carry.refreshSpeed(player) -- the new speed on the Humanoid and in CarrySpeed / Carry.State now (the Boosts values may not change)
end

-- ------------------------------------------------------------------------------------------------ plot frame
-- A plot's own frame from its spots (base-layout plot plan: Spot_1 centre at (5, 22), Spot_2 at (45, 22), Spot_9 at
-- (5, 62) in plot units: x across 0..50, y deep 0..92 from the front fence line). Works for any turn of the plot.
local frames: { [Instance]: { o: Vector3, ex: Vector3, ey: Vector3 } } = {}
function Carry.plotFrame(plot: Model): { o: Vector3, ex: Vector3, ey: Vector3 }?
	local f = frames[plot]
	if f then
		return f
	end
	local s1, s2, s9 = plot:FindFirstChild("Spot_1"), plot:FindFirstChild("Spot_2"), plot:FindFirstChild("Spot_9")
	if not (s1 and s2 and s9 and s1:IsA("BasePart") and s2:IsA("BasePart") and s9:IsA("BasePart")) then
		return nil
	end
	local function fl(v: Vector3): Vector3
		return Vector3.new(v.X, 0, v.Z)
	end
	local ex = fl(s2.Position - s1.Position) / 40
	local ey = fl(s9.Position - s1.Position) / 40
	local o = fl(s1.Position) - ex * 5 - ey * 22
	f = { o = o, ex = ex.Unit, ey = ey.Unit }
	frames[plot] = f
	plot.AncestryChanged:Connect(function()
		if not plot:IsDescendantOf(game) then
			frames[plot] = nil
		end
	end)
	return f
end

-- (x, y) of a world position in the plot's frame, or nil when the plot has no frame.
function Carry.plotLocal(plot: Model, pos: Vector3): (number?, number?)
	local f = Carry.plotFrame(plot)
	if not f then
		return nil, nil
	end
	local d = Vector3.new(pos.X, 0, pos.Z) - f.o
	return d:Dot(f.ex), d:Dot(f.ey)
end

-- Is a world position inside the plot's 50 x 92 (plus margin)?
function Carry.insidePlot(plot: Model, pos: Vector3, margin: number?): boolean
	local x, y = Carry.plotLocal(plot, pos)
	if not x or not y then
		return false
	end
	local m = margin or 0
	return x >= -m and x <= Config.Base.PLOT_W + m and y >= -m and y <= Config.Base.PLOT_D + m
end

-- Is the player's root inside the plot they own?
function Carry.insideOwnPlot(player: Player, margin: number?): boolean
	local plot = Session.plot(player)
	local r = Bag.root(player)
	if not plot or not r or plot:GetAttribute("OwnerUserId") ~= player.UserId then
		return false
	end
	return Carry.insidePlot(plot, r.Position, margin)
end

-- ------------------------------------------------------------------------------------------------ state
local function humanoid(player: Player): Humanoid?
	local ch = player.Character
	return ch and ch:FindFirstChildOfClass("Humanoid")
end

-- M7 CARRY_STACK: a fight (or a loss's knockdown) holds the player still: the speed and the movement check are the fight's then.
local function heldByFight(player: Player): boolean
	if Fight.get(player) ~= nil then
		return true
	end
	local isFrozen = (Fight :: any).isFrozen
	return type(isFrozen) == "function" and isFrozen(player) == true
end

local applied: { [Player]: number } = {} -- the WalkSpeed this module last set on a carrier

-- The walk speed the server holds a carrier to right now.
function Carry.walkSpeed(player: Player): number
	return Carry.speed(player)
end

local function applySpeed(player: Player)
	local hum = humanoid(player)
	if not hum then
		return
	end
	if Carry.isCarrying(player) then
		if heldByFight(player) then
			return -- M7 CARRY_STACK: a carrier in a fight stands at 0 (Fight's); the unfreeze and the next step put the carry speed back
		end
		local speed = Carry.walkSpeed(player)
		if hum.WalkSpeed ~= speed then
			hum.WalkSpeed = speed
		end
		applied[player] = speed
	else
		applied[player] = nil
		local walk = Boosts.get(player, "walk")
		if hum.WalkSpeed ~= 0 and hum.WalkSpeed ~= walk then
			-- back to (boosted) walking; a fight's 0 belongs to Systems/Fight and is left alone
			hum.WalkSpeed = walk
		end
	end
end

-- Re-applies the carry speed (Systems/Passes calls it after a Fast Carry purchase).
function Carry.refreshSpeed(player: Player)
	applySpeed(player)
	local c = carries[player]
	if c then
		Carry.send(player, c.state, c)
	end
end

-- REL-CARRY-12 (the manager's two-device playtest, 2026-12-01: "other players don't see you carrying a boss home... they should be
-- able to"): Carry.State goes to the owner only, so no other client knew a carry existed. The server now also publishes who carries
-- (or dropped) what as attributes on the Player (Players replicate to every client always, whatever streaming does, and a late
-- joiner gets them with the Player): CarryCreature, CarryUid, CarryLevel, CarryVariant, CarrySpeed, CarryDropPos, CarryGraceEnds,
-- and CarryState ('carrying' | 'dropped', nil otherwise). Only this function writes them. Controllers/CarryOthers draws them for
-- every player but the local one (whose own view stays Carry.State's). Not a remote: Shared/Net.lua's Carry entry notes it.
-- M7 CARRY_STACK (contract section 5): + CarryCount (1..3 while carrying or dropped, nil otherwise) and CarryStack
-- ("<creatureId>:<level>:<variant>;..." bottom to top, nil with fewer than 2); the REL-CARRY-12 attributes stay the TOP boss. Both are
-- written only while CARRY_STACK is on.
-- CarryLimit (1..3, while carrying or dropped, flag on only): the server's limit for this player, so the owner's client can keep FIGHT
-- live while there is room (a drawing aid; the server checks the limit itself on every Fight.Start).
local PUB = { "CarryCreature", "CarryUid", "CarryLevel", "CarryVariant", "CarrySpeed", "CarryDropPos", "CarryGraceEnds", "CarryCount", "CarryStack", "CarryLimit", "CarryState" }

-- "<creatureId>:<level>:<variant>;..." bottom to top (variant empty when none), or nil with fewer than 2.
local function stackString(list: { CarryT }?): string?
	if not list or #list < 2 then
		return nil
	end
	local parts = {}
	for _, e in ipairs(list) do
		table.insert(parts, e.creatureId .. ":" .. tostring(e.level) .. ":" .. (e.variant or ""))
	end
	return table.concat(parts, ";")
end
Carry.stackString = stackString

local function publish(player: Player, state: string, c: CarryT?)
	local on = c ~= nil and (state == "carrying" or state == "dropped")
	local cc = c :: CarryT
	local list = stacks[player]
	-- the M7 attributes exist only while the flag is on (off = no new field for any client: contract "Off = M6")
	local stackOn = on and Config.Features.on("CARRY_STACK")
	local n: number? = if stackOn then (if list and #list > 0 then #list else 1) else nil
	local v = {
		CarryCreature = on and cc.creatureId or nil,
		CarryUid = on and cc.uid or nil,
		CarryLevel = on and cc.level or nil,
		CarryVariant = on and cc.variant or nil,
		CarrySpeed = on and Carry.speed(player) or nil,
		CarryDropPos = if on and state == "dropped" then cc.dropPos else nil,
		CarryGraceEnds = if on and state == "dropped" then cc.graceEnds else nil,
		CarryCount = n,
		CarryStack = if stackOn then stackString(list) else nil,
		CarryLimit = if stackOn then Carry.limit(player) else nil,
		CarryState = on and state or nil,
	}
	for _, k in ipairs(PUB) do -- CarryState last (the client re-reads all of them a frame later anyway)
		if player:GetAttribute(k) ~= (v :: any)[k] then
			player:SetAttribute(k, (v :: any)[k])
		end
	end
end
Carry.publish = publish

-- The stack for Carry.State (contract section 1): bottom to top, only when it holds 2 or more.
local function stackPayload(player: Player): { any }?
	local list = stacks[player]
	if not list or #list < 2 then
		return nil
	end
	local out = {}
	for _, e in ipairs(list) do
		table.insert(out, { uid = e.uid, creatureId = e.creatureId, level = e.level, bought = e.bought and e.bought.source or nil, variant = e.variant })
	end
	return out
end

function Carry.send(player: Player, state: string, c: CarryT?)
	if player.Parent ~= Players then
		return
	end
	publish(player, state, c)
	local live = state == "carrying" or state == "dropped"
	Net.get("Carry", "State"):FireClient(player, {
		state = state,
		uid = c and c.uid,
		creatureId = c and c.creatureId,
		level = c and c.level,
		bought = c and c.bought and c.bought.source or nil,
		speed = Carry.speed(player),
		origin = c and c.origin,
		dropPos = c and c.dropPos,
		graceEnds = c and c.graceEnds,
		variant = c and c.variant, -- M4-F10-1 ('titan': the head copy is drawn as the Titan)
		stack = if live then stackPayload(player) else nil, -- M7 CARRY_STACK
		stackFirst = if live and pendingFirst[player] then true else nil, -- M7: the one-time "2 ON YOUR HEAD!" pop (gui-designer)
	})
	pendingFirst[player] = nil
end

-- Writes carries (the top) and the session's runtime carry from the stack as it is now.
local function commit(player: Player)
	local list = stacks[player]
	if list and #list == 0 then
		stacks[player] = nil
		list = nil
	end
	if list then
		local top = list[#list]
		carries[player] = top
		-- the spot boss when the stack holds one (Income / Base / Upgrades read one carried spot boss off it), else the top.
		-- REL-CARRY-1: the state rides along so Fight can tell a dropped boss (no block) from a carried one; M7: count for Fight's limit
		local primary = top
		local uids = {}
		for _, e in ipairs(list) do
			table.insert(uids, e.uid)
			if e.origin == "spot" then
				primary = e
			end
		end
		Session.set(player, "carry", {
			uid = primary.uid, creatureId = primary.creatureId, origin = primary.origin, spot = primary.spot, state = top.state,
			count = #list, uids = uids,
		})
	else
		carries[player] = nil
		if Session.get(player) then
			Session.set(player, "carry", nil)
		end
	end
end

-- M7 CARRY_STACK: the CarryStack event when a stack ends (nothing left on the head or on the ground), for a stack that held 2+.
local function endEpisode(player: Player)
	if stacks[player] ~= nil then
		return
	end
	local ep = episodes[player]
	episodes[player] = nil
	if not ep or ep.held < 2 then
		return
	end
	local ending = if ep.left then "left" elseif ep.lost then "lost" else "home"
	table.insert(Carry.stats.stackEnds, { userId = player.UserId, placed = ep.placed, limit = ep.limit, held = ep.held, ending = ending })
	if #Carry.stats.stackEnds > 50 then
		table.remove(Carry.stats.stackEnds, 1)
	end
	Analytics.custom(player, "CarryStack", ep.placed, { limit = tostring(ep.limit), held = tostring(ep.held), ["end"] = ending })
end

-- state: the event for the listeners and the client; c: the boss concerned. The stack is already what it should be.
local function set(player: Player, state: string, c: CarryT?, why: string?)
	commit(player)
	samples[player] = nil
	if not Carry.isCarrying(player) then
		lastInside[player] = nil
	end
	applySpeed(player)
	local top = carries[player]
	if state == "placed" and top then
		Carry.send(player, top.state, top) -- M7: the next boss is the top now (one message; the client redraws the pile)
	else
		Carry.send(player, state, c)
	end
	logEvent({ kind = state, why = why, userId = player.UserId, uid = c and c.uid, creatureId = c and c.creatureId, origin = c and c.origin, count = Carry.count(player) })
	for _, fn in ipairs(table.clone(listeners)) do
		local ok, err = pcall(fn, player, state, c, why)
		if not ok then
			warn("[HFB] Carry listener error: " .. tostring(err))
		end
	end
	endEpisode(player)
end

-- Puts a boss on the player's head: on TOP of the stack while it holds fewer than Carry.limit (M7 CARRY_STACK; the limit is 1 with the
-- flag off: refused while carrying, as before). opts: { origin = "fight" (default) | "crate" | "spot", uid, level, bought, spot,
-- variant }. A fight carry with no uid gets one from Session.newUid. Refused ('busy') while a pile lies dropped (callers clear it
-- first: Carry.clearDropped, Fight.onStart), at the limit, for a second spot boss, or ('dup') for a uid already in the stack.
function Carry.begin(player: Player, creatureId: string, opts: { [string]: any }?): CarryT?
	local o = opts or {}
	local origin = o.origin or "fight"
	local list = stacks[player]
	if list and #list > 0 then
		if list[#list].state ~= "carrying" or #list >= Carry.limit(player) then
			refused("busy")
			return nil
		end
		if origin == "spot" and holds(player, "spot") then
			refused("busy") -- TEAM CALL M7-CS-1: one spot boss per stack
			return nil
		end
		if o.uid ~= nil then
			for _, e in ipairs(list) do
				if e.uid == o.uid then
					refused("dup")
					return nil
				end
			end
		end
	end
	if not Session.get(player) or Config.Zones.POWER[creatureId] == nil or not ORIGINS[origin] then
		refused("bad")
		return nil
	end
	local uid = o.uid
	if uid == nil then
		if origin ~= "fight" then
			refused("bad")
			return nil
		end
		uid = Session.newUid(player)
		if uid == nil then
			refused("bad")
			return nil
		end
	end
	local level = if Net.isInt(o.level, 1, Config.Upgrades.LEVEL_CAP) then o.level else Config.Income.DEFAULT_LEVEL
	local c: CarryT = {
		state = "carrying",
		origin = origin,
		uid = uid,
		creatureId = creatureId,
		level = level,
		bought = o.bought,
		spot = o.spot,
		variant = if Net.isOneOf(o.variant, Ids.VARIANTS) then o.variant else nil, -- M4-F10-1
	}
	local nl: { CarryT } = stacks[player] or {}
	table.insert(nl, c)
	stacks[player] = nl
	local ep = episodes[player]
	if not ep then
		ep = { held = 0, limit = 1, placed = 0, lost = false, left = false }
		episodes[player] = ep
	end
	local e = ep :: Episode
	e.held = math.max(e.held, #nl)
	e.limit = math.max(e.limit, Carry.limit(player))
	-- M7 CARRY_STACK (spec 3.3): the first time ever 2 are on the head, the true-only flag (Config.CarryStack.FIRST_FLAG) is written once
	-- and this Carry.State carries stackFirst = true
	local flagKey = Config.CarryStack.FIRST_FLAG
	local pr = Session.get(player)
	if #nl == 2 and type(flagKey) == "string" and pr and not (type(pr.flags) == "table" and pr.flags[flagKey] == true) then
		pendingFirst[player] = true
		Session.mutate(player, function(q)
			if type(q.flags) ~= "table" then
				q.flags = {}
			end
			q.flags[flagKey] = true
		end)
	end
	if #nl == 1 then
		stampedeOnNewCarry(player, origin, o.fightZone) -- M7.5: only a new carry (0 -> 1); a push onto a stack never starts or restarts it
	end
	set(player, "carrying", c)
	return c
end

-- A spot boss's pad starts filling again from now (it is back on its spot). One mutate for the list.
local function stampSpots(player: Player, list: { CarryT })
	local uids = {}
	for _, e in ipairs(list) do
		if e.origin == "spot" then
			uids[e.uid] = true
		end
	end
	if next(uids) == nil or not Session.get(player) then
		return
	end
	local now = Zones.now()
	Session.mutate(player, function(q)
		for _, b in ipairs(q.bosses) do
			if uids[b.uid] then
				b.padStamp = math.max(b.padStamp, now)
			end
		end
	end)
end

-- A hazard hit (why "hazard") or the DROP button (why "button", REL-CARRY-10) while carrying. A fight carry's boss lies where it
-- fell for GRAB_S; any other carry ends at once ([M2-02 M8]: crate and spot bosses stay where the profile has them).
-- Systems/Hazards pushes the carrier; the button does not. Returns true when the carry was affected.
-- M7 CARRY_STACK: the WHOLE stack (CarryStack.DROP "all"): crate and spot bosses go back, every fight boss lies in one pile at `at`
-- (each keeps its uid; one shared timer). With no fight boss in it the carry simply ends.
function Carry.drop(player: Player, at: Vector3, why: string?): boolean
	local c = carries[player]
	local list = stacks[player]
	if not c or c.state ~= "carrying" or not list then
		return false
	end
	stampedeEnd(player, why == nil or why == "hazard") -- M7.5: a hazard hit scatters the pack (lost); the DROP button just ends it
	local pile: { CarryT } = {}
	local back: { CarryT } = {}
	local graceEnds = Zones.now() + Config.Carry.GRAB_S
	for _, e in ipairs(list) do
		if e.origin == "fight" then
			local d: CarryT = table.clone(e)
			d.state = "dropped"
			d.dropPos = at
			d.graceEnds = graceEnds
			d.armed = false
			table.insert(pile, d)
		else
			table.insert(back, e)
		end
	end
	for _, e in ipairs(back) do
		logEvent({ kind = "lost", why = why or "hazard", userId = player.UserId, origin = e.origin, uid = e.uid })
	end
	if #pile == 0 then
		stacks[player] = nil
		set(player, "none", c, why or "hazard")
		stampSpots(player, back)
		return true
	end
	stacks[player] = pile
	set(player, "dropped", pile[#pile], why)
	stampSpots(player, back)
	return true
end

-- The ground under the player's feet, the point a hazard drop uses (Systems/Hazards: root - Shared/Hazards.ROOT_TO_FEET), or nil
-- without a character.
function Carry.feet(player: Player): Vector3?
	local r = Bag.root(player)
	if not r then
		return nil
	end
	return r.Position - Vector3.new(0, SharedHazards.ROOT_TO_FEET, 0)
end

-- The carry ends without placing: a fight boss is gone; a crate boss is still in the crate; a spot boss is back on its
-- spot (its pad starts filling again from now). M7 CARRY_STACK: the whole stack (or pile), each boss by its origin.
function Carry.lose(player: Player, why: string)
	local c = carries[player]
	if not c then
		return
	end
	local list = stacks[player] or { c }
	local ep = episodes[player]
	stampedeEnd(player, false) -- M7.5: death, respawn, leave, grace, a fight start, a check: the pack ends with the carry
	for _, e in ipairs(list) do
		logEvent({ kind = "lost", why = why, userId = player.UserId, origin = e.origin, uid = e.uid })
		if ep and e.origin == "fight" then
			ep.lost = true
		end
	end
	if ep and why == "left" and c.state == "carrying" then
		ep.left = true
	end
	stacks[player] = nil
	set(player, "none", c, why)
	stampSpots(player, list)
end

-- REL-CARRY-11: a dropped boss does not block a new carry (taking from the crate, picking up a spot boss), as REL-CARRY-1 has it for
-- a fight: the dropped one is gone (as when its timer ends) before the new carry starts. Systems/Base calls this right before
-- Carry.begin. A carried boss is never touched here.
function Carry.clearDropped(player: Player, why: string)
	local c = carries[player]
	if c and c.state == "dropped" then
		Carry.lose(player, why)
	end
end

-- Systems/Base: the TOP boss leaves the head for a spot, or is sold (how = "sold"; anything else counts as placed for the CarryStack
-- event). M7 CARRY_STACK: the next boss down becomes the top. Returns the carry or nil.
function Carry.take(player: Player, how: string?): CarryT?
	local c = carries[player]
	local list = stacks[player]
	if not c or c.state ~= "carrying" or not list then
		return nil
	end
	table.remove(list, #list)
	local ep = episodes[player]
	if ep and how ~= "sold" then
		ep.placed += 1
	end
	if #list == 0 then
		stampedeEnd(player, false) -- M7.5: the stack's last take (placed or sold) ends the pack; a take that leaves bosses on keeps it
	end
	set(player, "placed", c)
	return c
end

-- Grab a dropped boss (only a fight carry is ever dropped). Rules (contract C): only the dropper, within
-- GRAB_RANGE of it, before graceEnds, alive. Returns nil on success or the refusal reason.
-- M7 CARRY_STACK (TEAM CALL M7-GD-4): uid may name ANY boss of the caller's own pile; the whole pile goes back on the head in its old
-- order. A uid that is not in the caller's pile is refused 'uid' (a placed uid, someone else's, a made-up one).
function Carry.tryGrab(player: Player, uid: any): string?
	if not Net.isShortString(uid, 64) then
		refused("bad")
		return "bad"
	end
	local c = carries[player]
	local list = stacks[player]
	if not c or c.state ~= "dropped" or c.origin ~= "fight" or not list then
		refused("state")
		return "state"
	end
	local mine = false
	for _, e in ipairs(list) do
		if e.uid == uid then
			mine = true
		end
	end
	if not mine then
		refused("uid")
		return "uid"
	end
	if Fight.get(player) ~= nil then
		-- REL-CARRY-1: never mid-fight (a fight start clears the drop; this guards the gap)
		refused("fight")
		return "fight"
	end
	if Zones.now() > (c.graceEnds :: number) then
		refused("late")
		return "late"
	end
	local r = Bag.root(player)
	if not r or (r.Position - (c.dropPos :: Vector3)).Magnitude > Config.Carry.GRAB_RANGE then
		refused("range")
		return "range"
	end
	local back: { CarryT } = {}
	for _, e in ipairs(list) do
		local g: CarryT = table.clone(e)
		g.state = "carrying"
		g.dropPos = nil
		g.graceEnds = nil
		g.armed = nil
		table.insert(back, g)
	end
	stacks[player] = back
	set(player, "carrying", back[#back])
	return nil
end

-- The server moved the character itself (a push, a check): the movement check starts over from here.
function Carry.resetAnchor(player: Player)
	samples[player] = nil
end

local function flatDist(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function putBack(player: Player, r: BasePart, to: Vector3)
	local ch = player.Character :: Model
	local back = Vector3.new(to.X, math.max(to.Y, r.Position.Y), to.Z)
	ch:PivotTo(CFrame.new(back) * r.CFrame.Rotation)
	r.AssemblyLinearVelocity = Vector3.zero
	samples[player] = { { pos = back, at = os.clock() } }
end

-- One carrier's movement check. Returns false when the carry ended.
local function checkMove(player: Player, c: CarryT, r: BasePart, clock: number, dt: number): boolean
	local list = samples[player]
	local pos = r.Position
	if not list or #list == 0 then
		samples[player] = { { pos = pos, at = clock } }
		return true
	end
	local speed = Carry.speed(player)
	local g = checkGrace[player] -- REL75: the zone phase just ended; the last window was walked at the higher speed
	if g then
		if clock < g.untilAt then
			speed = math.max(speed, g.speed)
		else
			checkGrace[player] = nil
		end
	end
	local C = Config.Carry
	local last = list[#list]
	local stepLen = flatDist(pos, last.pos)
	local kind: string? = nil
	local backTo = last.pos
	-- REL75-STAMP-4: a client-owned character's position reaches the server in replication bursts. Measured at 100 studs/s: one-frame
	-- steps of 7.6 to 9.2 studs (threshold 100 x 1/60 x 2 + 4 = 7.3) on a real walk. In the Stampede's fast phase or its grace ONLY, the
	-- step is measured from the newest sample at least STEP_SPAN_S old (the bursts average out over it); a jump of more than
	-- speed x span x STEP_MULT + STEP_PAD (110 x 0.25 x 2 + 4 = 59 studs at STAMP-5's 110) is still a teleport. Every other carrier keeps the old rule exactly
	-- (a sample every frame, the step over one frame), so no one else can move further in a frame than before.
	local burst = stampedeZone[player] == true or checkGrace[player] ~= nil
	local gap = math.max(dt, clock - last.at)
	if burst then
		local span = C.STEP_SPAN_S or 0.25
		local ref = list[1]
		for i = #list, 1, -1 do
			if clock - list[i].at >= span then
				ref = list[i]
				break
			end
		end
		gap = math.max(dt, clock - ref.at)
		stepLen = flatDist(pos, ref.pos)
	end
	if stepLen > speed * gap * C.STEP_MULT + C.STEP_PAD then
		kind = "teleport"
	else
		-- drop samples older than the window; the oldest left is the window's start
		while #list > 1 and clock - list[1].at > C.WINDOW_S do
			table.remove(list, 1)
		end
		if flatDist(pos, list[1].pos) > speed * C.WINDOW_MULT + C.WINDOW_PAD then
			kind = "overSpeed"
			backTo = list[1].pos -- the window's start: the last position known to be within the rule
		end
	end
	if kind then
		if kind == "teleport" then
			Carry.stats.teleports += 1
		else
			Carry.stats.overSpeed += 1
		end
		logEvent({ kind = kind, userId = player.UserId, origin = c.origin, moved = stepLen })
		Carry.stats.pulledBack += 1
		putBack(player, r, backTo)
		return true
	end
	table.insert(list, { pos = pos, at = clock })
	if #list > 240 then
		table.remove(list, 1)
	end
	return true
end

-- A crate or spot carrier stays inside the own plot.
local function keepInBase(player: Player, r: BasePart)
	local plot = Session.plot(player)
	if not plot or plot:GetAttribute("OwnerUserId") ~= player.UserId then
		return
	end
	if Carry.insidePlot(plot, r.Position, Config.Carry.BASE_MARGIN) then
		lastInside[player] = r.Position
		return
	end
	local back = lastInside[player]
	if back then
		Carry.stats.keptInBase += 1
		logEvent({ kind = "keptInBase", userId = player.UserId })
		putBack(player, r, back)
	end
end

local function step(dt: number)
	local now = Zones.now()
	local clock = os.clock()
	for player, c in pairs(carries) do
		if c.state == "dropped" then
			if now > (c.graceEnds :: number) then
				Carry.lose(player, "grace")
			else
				local r = Bag.root(player)
				if r then
					local near = flatDist(r.Position, c.dropPos :: Vector3) <= Config.Carry.WALK_IN_GRAB
						and math.abs(r.Position.Y - (c.dropPos :: Vector3).Y) < 6
					if not c.armed then
						-- REL-CARRY-10: walking in counts only after the dropper has once stepped clear of the boss
						if not near then
							c.armed = true
						end
					elseif near then
						Carry.tryGrab(player, c.uid)
					end
				end
			end
		elseif heldByFight(player) then
			-- M7 CARRY_STACK: a carrier in a fight (or knocked down after a loss) is placed by Fight: no speed. M7 security H1: the carrier
			-- may not move off the spot Fight put them on (Fight pivots synchronously in begin / finish, so the first held step reads it):
			-- further than HOLD_RADIUS is pulled back; a new hold (fight -> knockdown) takes the new spot.
			local r = Bag.root(player)
			if r then
				local key = Fight.get(player) or "frozen"
				local h = held[player]
				if not h or h.key ~= key then
					h = { key = key, pos = r.Position }
					held[player] = h
				elseif flatDist(r.Position, h.pos) > (Config.CarryStack.HOLD_RADIUS or 6) then
					Carry.stats.pulledBack += 1
					logEvent({ kind = "heldMoved", userId = player.UserId, origin = c.origin, moved = flatDist(r.Position, h.pos) })
					putBack(player, r, h.pos)
				end
			end
			samples[player] = nil
		else
			local h = held[player]
			if h then
				-- M7 security H1: the hold ended: the movement check starts from the held spot, not from wherever the root is now
				held[player] = nil
				samples[player] = { { pos = h.pos, at = clock - dt } }
			end
			local r = Bag.root(player)
			if r and stampedes[player] then
				stampedeZoneCheck(player, r, clock) -- REL75: before applySpeed, so the new speed applies this step
			end
			applySpeed(player)
			if r and checkMove(player, c, r, clock, dt) then
				-- M7 CARRY_STACK: any crate or spot boss in the stack keeps the carrier inside the own plot
				if (holds(player, "crate") or holds(player, "spot")) and carries[player] == c then
					keepInBase(player, r)
				end
			end
		end
	end
end

function Carry.start()
	Fight.onEnd(function(player, f, state)
		-- M7 (W1 merge): the giant is never carried (m7-spec 1.2: the first win sends it to the crate, Systems/Giant); no carry, no
		-- BossCaptured for a giant win
		-- M7 CARRY_STACK: a win while carrying goes on TOP (Carry.begin pushes under the limit). A loss or a run leaves the stack as it is
		-- (TEAM CALL M7-GD-5).
		if state == "win" and player.Parent == Players and not (f :: any).giant then
			Carry.begin(player, f.creatureId, { variant = (f :: any).variant, fightZone = (Ids.parseRoamer(f.padId)) }) -- M4-F10-1: a Titan win carries 'titan'; M75-SEC L1: the fight's zone
		end
	end)
	-- REL-CARRY-1: a fight that starts while the player's boss lies dropped clears it (before, Fight refused the start
	-- 'carrying' for the whole grab window and Carry.begin would have refused the win 'busy'). Fight calls this through
	-- task.spawn inside the start; it does not yield, so it runs before any Heartbeat could walk the player into the drop.
	-- M7 CARRY_STACK: the whole dropped pile is cleared.
	Fight.onStart(function(player, _f)
		local c = carries[player]
		if c and c.state == "dropped" then
			Carry.lose(player, "fight")
		end
	end)

	Net.onServerEvent("Carry", "Grab", function(player, payload)
		Carry.tryGrab(player, payload.uid)
	end)

	local function watch(player: Player)
		player.CharacterAdded:Connect(function(ch)
			-- a respawn (reset, death, falling off the map) while carrying or dropped
			Carry.lose(player, "respawn")
			local hum = ch:WaitForChild("Humanoid", 5) :: Humanoid?
			if hum then
				hum.WalkSpeed = Boosts.get(player, "walk") -- M3-08b: Roblox starts at 16; the game walks at Carry.WALK (+ boosts)
				hum.Died:Connect(function()
					Carry.lose(player, "died")
				end)
			end
		end)
		local ch = player.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if hum then
			if not Carry.isCarrying(player) and hum.WalkSpeed ~= 0 then
				hum.WalkSpeed = Boosts.get(player, "walk")
			end
			hum.Died:Connect(function()
				Carry.lose(player, "died")
			end)
		end
		Carry.send(player, "none", nil)
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(watch, p)
	end
	-- Leaving (and the Leave hook, shutdown): the carry ends before the final save, so a spot boss's stamp is right.
	-- M7 CARRY_STACK: every boss of the stack ends by its origin (fight lost, crate kept, spot back); nothing of the stack is saved.
	Session.onLeaving(function(player)
		if carries[player] then
			Carry.lose(player, "left")
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		if carries[player] then
			logEvent({ kind = "lost", why = "left", userId = player.UserId })
		end
		carries[player] = nil
		stacks[player] = nil
		episodes[player] = nil
		pendingFirst[player] = nil
		samples[player] = nil
		lastInside[player] = nil
		applied[player] = nil
		held[player] = nil
		stampedes[player] = nil
		stampedeZone[player] = nil -- REL75
		checkGrace[player] = nil
	end)

	-- M7.5 the Stampede's boost: nil unless this carry has the pack AND ZONE7 is on (so a flag-off server never gets a part from it)
	Boosts.register("stampede", function(player: Player, _p: any)
		if stampedes[player] ~= true or not Config.Features.on(Config.Zones.ZONE7_FLAG) then
			return nil
		end
		local S = Config.Boosts.STAMPEDE :: any
		local walk = table.clone(S.walk)
		-- REL75-STAMP-4: the fast phase is no longer a Boosts part (it was walk + walk.max, clamped to 80): Carry.speed overrides the final
		-- carry speed with STAMPEDE.zoneWalk instead, so the walk key's clamp stays 80 for the whole game
		return { carryShare = table.clone(S.carryShare), walk = walk }
	end)
	-- a ZONE7 flip to off (Studio hook only) ends every pack at once
	Config.Features.onChanged(function(name: string, on: boolean)
		if name == Config.Zones.ZONE7_FLAG and not on then
			for player in pairs(stampedes) do
				stampedeEnd(player, false)
				Carry.refreshSpeed(player)
			end
		end
	end)

	-- M3-FC-1: a walk or carry boost changed (an upgrade, a pet, a rebirth): apply it now.
	Boosts.onChanged(Carry.refreshSpeed)
	-- A wipe clears the carry (the session's carry key becomes nil from outside this module).
	Session.onChanged(function(player, key, value)
		if key == "carry" and value == nil and carries[player] then
			stampedeEnd(player, false) -- M7.5
			carries[player] = nil
			stacks[player] = nil
			episodes[player] = nil
			samples[player] = nil
			applySpeed(player)
			Carry.send(player, "none", nil)
		end
	end)

	RunService.Heartbeat:Connect(step)
end

return Carry
