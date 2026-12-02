if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- BossLock (REL-BOSS-1, scripter-boss-lock, 2026-12-01; team/verification/release-boss-lock.md). The manager: "when one player is
-- fighting a boss, another player in server should NOT be able to fight that same boss ... one boss per player if captured that's
-- it. first come first served", and for the tutorial: "make sure that tutorial boss is shown specific for user. and if another user
-- takes that boss, you send them to another one or spawn another one for them in the area."
-- PLAY MODE on the stand-in profile (HFB_SaveOff = true + HFB_AgentGuard in edit mode; StandIn first; CheckLib.begin refuses the REAL
-- profile). Studio has one real player, so the second player is a SERVER-SIDE STAND-IN: a hold with no player (Roam.hold(id, <negative
-- fight id>, nil): another player's fight) and a capture by a stand-in UserId (Roam.markBeaten / captureForCheck).
--   require(game.ServerStorage.TmpChecks.BossLock)({ phase = "a" })   L1-L12 one fighter, freed at once, one capture, same frame
--   require(game.ServerStorage.TmpChecks.BossLock)({ phase = "t" })   T1-T9 the tutorial's own target, retarget, spares and their cap
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Fight, Carry, Session, Zones, Roam = L.Config, L.Fight, L.Carry, L.Session, L.Zones, L.Roam
local SSS = game:GetService("ServerScriptService")
local Tutorial = require(SSS.Systems.Tutorial)
local s = L.s
local ctx = L.begin("BossLock", ARGS)
local p = ctx.p
L.rootY(ctx)

local function C(label, ok, detail) return L.check(ctx, label, ok, detail) end
local function setv(name, v) L.hook(ctx, name, v); task.wait(0.15) end
local function clearCarry() if Carry.get(p) then Carry.lose(p, "check") end; task.wait(0.05) end
local function endFight() local f = Fight.get(p); if f then Fight.finish(p, f, "run") end; task.wait(0.05) end
local function standNear(id)
	local pos = Roam.positionAt(id, Zones.now())
	local r = Roam.raw(id)
	local dir = L.RoamMath.heading(r.leg) or Vector3.new(0, 0, 1)
	dir = Vector3.new(dir.X, 0, dir.Z)
	dir = if dir.Magnitude > 1e-3 then dir.Unit else Vector3.new(0, 0, 1)
	L.tp(ctx, pos + dir * (Roam.extent(id).half + 1) + Vector3.new(0, L.rootY(ctx), 0))
	task.wait(0.05)
end
local function winNow(f)
	for _ = 1, 20 do
		if not Fight.get(p) then break end
		Fight.applyBeat(p, f.fightId, 1, "three", 3)
		task.wait()
	end
	return L.waitFor(function() return Fight.get(p) == nil end, 2)
end
-- a free live zone 1 roamer of `kind` (nil = any) that is not held, captured or beaten by this player
local function freeRoamer(kind, notId)
	for _, id in ipairs(Roam.list()) do
		local g = Roam.get(id)
		if g and g.zone == 1 and (kind == nil or g.kind == kind) and id ~= notId and not g.held and not g.captured and g.variant == nil and not g.spare
			and not Roam.isBeaten(p, id) and Zones.isOpen(p, id) then
			return id
		end
	end
	return nil
end
local function waitFree(kind, notId, secs)
	return L.waitFor(function() return freeRoamer(kind, notId) end, secs or 8, 0.1)
end
local function begin(id)
	clearCarry()
	standNear(id)
	return Fight.begin(p, id)
end

-- ------------------------------------------------------------------ phase a: the server rules
local function phaseA()
	setv("Wipe", true)
	task.wait(0.3)
	setv("SetPower", 1e6)
	setv("PadFastBack", 2) -- Studio: a captured anchor respawns 2 s after its leave (RESPAWN_S live)
	local taken0 = Fight.stats.refused.taken or 0

	-- L1 another player's fight holds the boss: this player is refused 'taken' and no fight starts
	local id = waitFree("anchor")
	if not C("setup: a free zone 1 anchor", id ~= nil) then return end
	local OTHER = -9101
	local okO = Roam.hold(id, OTHER, nil)
	standNear(id)
	local why = Fight.canStart(p, id)
	local f = Fight.begin(p, id)
	C("L1 another player's fight holds it: canStart 'taken', Fight.Start refused (no fight), refusal sent", okO and why == "taken" and f == nil and Fight.get(p) == nil and (Fight.stats.refused.taken or 0) == taken0 + 1, tostring(why))
	local g = Roam.get(id)
	local leg = Roam.legPayload(id)
	local full = Roam.payload(true)
	local inFull = nil
	for _, e in ipairs(full.legs) do if e.id == id then inFull = e end end
	C("L2 the replicated state says 'in a fight': the Zones.Roam leg has f = true, also in a late joiner's full set; takenBy set", leg ~= nil and leg.f == true and inFull ~= nil and inFull.f == true and g ~= nil and g.held and g.takenBy ~= nil, leg and tostring(leg.f))
	-- L3 freed at once when that fight ends without a capture (loss, run, death, leave all release through Fight.onEnd)
	Roam.release(id, OTHER)
	standNear(id)
	local why3 = Fight.canStart(p, id)
	C("L3 the other fight ends with no capture: free again at once (canStart nil, not held, no f leg)", why3 == nil and not Roam.get(id).held and Roam.legPayload(id).f == nil, tostring(why3))

	-- L4 this player fights: a second fighter's claim is refused; this player's run frees it at once
	local f4 = begin(id)
	local okB = Roam.hold(id, -9102, nil)
	C("L4 this player's fight holds it: another player's claim (Roam.hold) is refused", f4 ~= nil and okB == false and Roam.get(id).takenBy == p.UserId, tostring(okB))
	if f4 then Fight.finish(p, f4, "run") end
	task.wait(0.05)
	local okC = Roam.hold(id, -9103, nil)
	C("L5 this player runs: the boss is free for the other player at once (their claim succeeds)", okC == true, tostring(okC))
	Roam.release(id, -9103)
	-- L6 a loss (reason 'died' / 'left': the death and leave paths) frees it at once too
	task.wait(Config.Fight.PAD_COOLDOWN_S + 0.2)
	local id6 = waitFree("roam") or waitFree(nil)
	local f6 = id6 and begin(id6)
	if f6 then Fight.finish(p, f6, "loss", "left") end
	task.wait(0.05)
	local ok6 = id6 and Roam.hold(id6, -9104, nil)
	C("L6 a fight that ends as a loss 'left' (the leave path) frees the boss at once", f6 ~= nil and ok6 == true, tostring(id6))
	if id6 then Roam.release(id6, -9104) end
	-- L7 a hold whose fight no longer exists (a lost onEnd) is swept on the next roam step: never a stuck boss
	local id7 = waitFree("roam", id6) or waitFree(nil, id6)
	if id7 then
		Roam.hold(id7, -9999, p) -- this player, a fight id that is not running
		local swept = L.waitFor(function() return Roam.get(id7) and not Roam.get(id7).held end, 1)
		C("L7 a stale hold (player's fight not running) is released by the next roam step (<= 0.2 s)", swept ~= nil, tostring(id7))
	else
		C("L7 setup: a free roamer", false)
	end

	-- L8 same frame: two claims in one run -> exactly one wins; a real Fight.Start and a stand-in claim in the same run -> one fight
	local id8 = waitFree("roam", id6) or waitFree(nil)
	if id8 then
		local a, b = Roam.hold(id8, -9201, nil), Roam.hold(id8, -9202, nil)
		C("L8 two claims on one boss in the same frame: exactly one wins", a == true and b == false, ("%s %s"):format(tostring(a), tostring(b)))
		Roam.release(id8, -9201)
		standNear(id8)
		local fA = Fight.begin(p, id8)
		local bB = Roam.hold(id8, -9203, nil) -- the other player's start arriving in the same frame, after this one
		C("L8 a real Fight.Start then another player's start in the same frame: one fight (this one), the other refused", fA ~= nil and bB == false and Roam.get(id8).takenBy == p.UserId, tostring(bB))
		endFight()
		task.wait(Config.Fight.PAD_COOLDOWN_S + 0.2)
		Roam.hold(id8, -9204, nil)
		standNear(id8)
		local t0 = Fight.stats.refused.taken or 0
		local fB = Fight.begin(p, id8) -- the reverse order: the other player's start came first in the frame
		C("L8 the reverse order: the other player's start first, this Fight.Start refused 'taken'", fB == nil and (Fight.stats.refused.taken or 0) == t0 + 1)
		Roam.release(id8, -9204)
	else
		C("L8 setup: a free roamer", false)
	end

	-- L9 a capture removes it for everyone: a rolling roamer, the real respawn (RESPAWN_S)
	task.wait(Config.Fight.PAD_COOLDOWN_S + 0.2)
	local id9 = waitFree("roam")
	if id9 then
		local roll9 = Roam.raw(id9).rollId
		local f9 = begin(id9)
		if f9 then winNow(f9) end
		task.wait(0.1)
		local raw = Roam.raw(id9)
		local x = Roam.legPayload(id9)
		local okOther = Roam.hold(id9, -9301, nil)
		C("L9 a win captures the roller: gone for everyone at once (Roam.get nil, x = true on the wire), no one else can claim it", f9 ~= nil and raw.gone and raw.rollId == roll9 and Roam.get(id9) == nil and x.x == true and okOther == false, tostring(id9))
		C("L9 the other player cannot capture it either (a stand-in win: no second capture, still gone)", (function() Roam.captureForCheck(id9, -9302); return Roam.raw(id9).gone and Roam.raw(id9).rollId == roll9 end)())
		clearCarry()
		local t0 = raw.leftAt
		local back = L.waitFor(function() local r = Roam.raw(id9); return r and not r.gone and r.rollId > roll9 and r end, Config.Zones.M5.RESPAWN_S + 2)
		local gap = back and (back.leg.t - t0)
		C(("L9 the next roll arrives RESPAWN_S (%s s) after the capture leave, free (not captured, not held)"):format(s(Config.Zones.M5.RESPAWN_S)), back ~= nil and math.abs(gap - Config.Zones.M5.RESPAWN_S) <= 0.35 and not Roam.get(id9).captured and not Roam.get(id9).held, gap and ("%.2f s"):format(gap))
	else
		C("L9 setup: a free roller", false)
	end
	-- L10 an anchor is no longer per player: the win captures it for everyone, it returns as the same creature
	task.wait(Config.Fight.PAD_COOLDOWN_S + 0.2)
	local idA = waitFree("anchor")
	if idA then
		local cid = Roam.get(idA).creatureId
		local fA = begin(idA)
		if fA then winNow(fA) end
		task.wait(0.1)
		C("L10 an anchor's win captures it for EVERYONE (was per player): gone, x = true, a stand-in cannot claim it", fA ~= nil and Roam.get(idA) == nil and Roam.legPayload(idA).x == true and Roam.hold(idA, -9401, nil) == false, idA)
		clearCarry()
		local back = L.waitFor(function() return Roam.get(idA) end, 4)
		C("L10 it comes back (PadFastBack 2 in Studio; RESPAWN_S live) as the same creature, free", back ~= nil and back.creatureId == cid and not back.captured and not back.held, back and back.creatureId)
	else
		C("L10 setup: a free anchor", false)
	end
	-- L11 / L13 the Titan is EXEMPT (REL-BOSS-2, the manager: "exempt the titan"): M4-F10-1 as before: several fights at once, each
	-- player beats it once, a win removes nothing and every win counts (Systems/Events), it leaves when its event ends
	local Events = require(SSS.Systems.Events)
	setv("EventTimes", "titanGap=7200,titanSure=7200,rushEvery=7200,rushJitter=0,titanSoon=0,titanLife=60")
	setv("EventStart", "titan,zone=2,creature=z2_t4,now=1")
	local tid = "z2_titan"
	if Roam.get(tid) then
		local okO = Roam.hold(tid, -9501, nil) -- another player's fight on it
		standNear(tid)
		local wT = Fight.canStart(p, tid)
		local fT = Fight.begin(p, tid)
		local g = Roam.get(tid)
		C("L11 (REL-BOSS-2) the Titan takes two fights at once: another player's fight holds it and this player's start is NOT refused (no 'taken', no taken look: takenBy nil)", okO and wT == nil and fT ~= nil and g ~= nil and g.takenBy == nil, tostring(wT))
		local n0 = Events.raw().titan and Events.raw().titan.nWins or -1
		if fT then winNow(fT) end
		clearCarry()
		task.wait(0.1)
		local other = { UserId = -9502, Name = "TitanOther", Parent = nil }
		Roam.markBeaten(other, tid) -- the other player's win (Zones.markBeaten's path)
		Events._onFightEndForCheck(other, { padId = tid, variant = "titan", startedAt = workspace:GetServerTimeNow() }, "win")
		Roam.release(tid, -9501)
		task.wait(0.1)
		local raw = Events.raw().titan
		C("L13 (REL-BOSS-2) both players' wins count (Events nWins +2), the Titan stays up for everyone (not captured, not gone)", raw ~= nil and raw.nWins == n0 + 2 and Roam.get(tid) ~= nil and not Roam.get(tid).captured, raw and ("wins %d -> %d"):format(n0, raw.nWins))
		standNear(tid)
		C("L13 each player beats it once: a second start by this player is refused 'beaten'; the other player is beaten too", Fight.canStart(p, tid) == "beaten" and Roam.isBeaten(other, tid), tostring(Fight.canStart(p, tid)))
	else
		C("L11 setup: a Titan up (EventStart)", false)
	end
	setv("EventStop", "titan")
	L.waitFor(function() return Roam.get(tid) == nil end, 3)
	-- L12 nothing was left held by the check
	local held = {}
	for _, x in ipairs(Roam.list()) do if Roam.get(x).held then table.insert(held, x) end end
	C("L12 no boss is left held after the phase", #held == 0, table.concat(held, ","))
	workspace:SetAttribute("HFB_PadFastBack", nil)
	ctx.hooks.PadFastBack = nil
end

-- ------------------------------------------------------------------ phase t: the tutorial's own target
local TC = Config.Tutorial
local STEP = {}
for i, row in ipairs(TC.STEPS) do STEP[row.id] = i end
local RT = Tutorial._rt
local function target() local st = Tutorial.state(p); return st.target and st.target.roamerId end
local function waitTarget(notId, secs)
	return L.waitFor(function() local t = target(); return t and t ~= notId and Roam.get(t) and t end, secs or 2, 0.02)
end

local function phaseT()
	clearCarry(); endFight()
	ctx.expect = "hook"
	L.hook(ctx, "Wipe", true)
	L.waitFor(function() return L.power(ctx) == 0 and workspace:GetAttribute("HFB_Wipe") == nil end, 3)
	L.waitFor(function() return Session.get(p).tutorialDone == true end, 2)
	L.passesOff(ctx)
	L.hook(ctx, "TutorialStep", STEP.goToBoss)
	L.waitFor(function() return Tutorial.step(p) == STEP.goToBoss end, 3)
	ctx.expect = nil
	setv("SetPower", 10)
	local idle0 = TC.SPARE.IDLE_S
	local bag = L.waitFor(function() return Roam.get("z1_anchor2") and not Roam.get("z1_anchor2").held and "z1_anchor2" end, 8)
	local t1 = waitTarget(nil, 2)
	C("T1 at T5 the player gets their own target: the free Bag Brute (z1_anchor2)", bag ~= nil and t1 == "z1_anchor2", tostring(t1))

	-- T2 another player starts fighting it: retargeted at once to a spare spawned for them (no other free Bag Brute)
	local OTHER = -9601
	local spares0 = Tutorial.stats.sparesSpawned
	local c0 = os.clock()
	Roam.hold("z1_anchor2", OTHER, nil)
	local t2, waited = waitTarget("z1_anchor2", 2)
	local g2 = t2 and Roam.get(t2)
	C("T2 another player fights the target: the T5 target moves at once to a free Bag Brute spawned for them (a spare z1_anchor3..)", g2 ~= nil and g2.spare and g2.creatureId == TC.TARGET_CREATURE and not g2.held and Tutorial.stats.sparesSpawned == spares0 + 1, ("%s after %.2f s"):format(tostring(t2), os.clock() - c0))
	_G.HFB_BOSSLOCK_WAIT = waited
	local inArea = t2 and L.RoamMath.inRect(Roam.areaOf(t2), Roam.positionAt(t2, Zones.now()), 1e-3)
	C("T3 the spare walks the Bag Brute's own area (its leash), Power 10, and a fight may start on it", inArea and g2.power == 10 and (function() standNear(t2); return Fight.canStart(p, t2) end)() == nil, tostring(t2) .. " " .. (t2 and tostring(Fight.canStart(p, t2)) or ""))
	-- T4 the target stays theirs while free; the original Bag Brute freed is not handed back mid-way
	Roam.release("z1_anchor2", OTHER)
	task.wait(0.3)
	C("T4 the target is kept while it stays free for them (no flip back to z1_anchor2)", target() == t2, tostring(target()))
	-- T5 two tutorial players are not given the same boss while another is free: a stand-in tutorial player holds t2 as target
	local fake = { UserId = -9602, Name = "TutorialOther", Parent = nil }
	RT[fake] = { step = STEP.goToBoss, target = t2 }
	RT[p].target = nil
	local mine = Tutorial._pickTarget(p)
	RT[fake] = nil
	C("T5 a second tutorial player targeting the spare: this player is given the OTHER free Bag Brute (z1_anchor2)", mine == "z1_anchor2", tostring(mine))
	-- T6 the target is captured by another player: retargeted at once (the spare, free)
	Roam.captureForCheck("z1_anchor2", -9603)
	local t6 = waitTarget("z1_anchor2", 2)
	C("T6 another player captures the target: retargeted at once to a free Bag Brute", t6 ~= nil and Roam.get(t6).creatureId == TC.TARGET_CREATURE, tostring(t6))
	-- T7 the cap: every Bag Brute taken, picks keep spawning spares up to SPARE.MAX, then fall back to the Frog / any free zone 1 boss
	local holds = {}
	local function holdAll()
		for _, b in ipairs(Roam.list()) do
			local gb = Roam.get(b)
			if gb.zone == 1 and gb.creatureId == TC.TARGET_CREATURE and not gb.held then
				local fid = -9700 - #holds
				if Roam.hold(b, fid, nil) then table.insert(holds, { b, fid }) end
			end
		end
	end
	local picks = {}
	for _ = 1, TC.SPARE.MAX + 2 do
		holdAll()
		RT[p].target = nil
		table.insert(picks, tostring(Tutorial._pickTarget(p)))
	end
	local nSp = #Roam.spares()
	local last = Roam.get(picks[#picks])
	C(("T7 spares are capped at SPARE.MAX (%d) per server; past the cap the pick falls back to another free zone 1 boss (never a taken one)"):format(TC.SPARE.MAX), nSp <= TC.SPARE.MAX and last ~= nil and not last.held and last.creatureId ~= TC.TARGET_CREATURE, ("spares %d picks %s"):format(nSp, table.concat(picks, ",")))
	for _, h in ipairs(holds) do Roam.release(h[1], h[2]) end
	-- T8 the step still completes promptly: this player starts a fight on their target -> T6 (counter)
	RT[p].target = nil
	local tt = Tutorial._pickTarget(p)
	local f8 = tt and begin(tt)
	local moved = L.waitFor(function() return Tutorial.step(p) == STEP.counter end, 1)
	C("T8 a fight on the retargeted boss completes T5 at once (step 6)", f8 ~= nil and moved ~= nil, tostring(tt) .. " step " .. tostring(Tutorial.step(p)))
	endFight()
	-- T9 spares nobody targets leave and are removed (SPARE.IDLE_S, shortened at runtime here), never respawned
	ctx.expect = "hook"
	L.hook(ctx, "TutorialStep", 0)
	task.wait(0.2)
	ctx.expect = nil
	TC.SPARE.IDLE_S = 1
	local cleared = L.waitFor(function() return #Roam.spares() == 0 end, 4)
	TC.SPARE.IDLE_S = idle0
	task.wait(Config.Zones.ROAM.LEAVE_S + 0.3)
	local left = {}
	for k = 3, 9 do if Roam.raw(("z1_anchor%d"):format(k)) then table.insert(left, k) end end
	C("T9 unwanted spares leave after SPARE.IDLE_S and are removed from the roster (not respawned)", cleared ~= nil and #left == 0, table.concat(left, ","))
	print(("BossLock T worst retarget wait %.3f s"):format(_G.HFB_BOSSLOCK_WAIT or -1))
	_G.HFB_BOSSLOCK_WAIT = nil
	clearCarry()
	ctx.expect = "hook"
	L.hook(ctx, "Wipe", true)
	L.waitFor(function() return Session.get(p).tutorialDone == true end, 2)
	ctx.expect = nil
end

local ok, err = pcall(function()
	if ARGS.phase == "a" then phaseA() elseif ARGS.phase == "t" then phaseT() else error("BossLock: phase a or t") end
end)
if not ok then
	L.check(ctx, "the check ran without a script error", false, tostring(err))
end
L.finish(ctx)
