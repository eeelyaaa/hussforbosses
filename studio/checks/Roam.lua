if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-F1-1+F5-1: the rarity mix (F1) and roaming bosses (F5) on the server (Systems/Roam, Systems/Zones' one roll, the
-- Fight.Start start entry). Spec: team/requirements/m3-feedback-design.md 1-2; evidence team/verification/m3-f1-f5-server.md.
-- PLAY MODE, one call per phase (each well under 60 s), installed into ServerStorage.TmpChecks next to CheckLib:
--   { phase = "a" }  pure + simulated: ZONE_MIX rows, 10,000 rolls per zone within 2 percentage points of
--                    ZONE_MIX x ROLL_ODDS (every creature and every home-zone share), the rush tables, Shared/Roam leg
--                    math, 2,000 target draws, then ONE SIMULATED HOUR of the real roam code (Roam.simulate: lives,
--                    legs, leaves, spawns, holds past the cap) with every position sampled every 0.1 s: never outside
--                    the roam area, never in a keep-out, legs >= MIN_LEG, >= 0.6 s still at each target, a held roamer
--                    never moves, lives <= LIFE_S + FIGHT_EXTEND_MAX_S; Zones.Roam send rate and bytes reported. Then
--                    the live server: 30 roamers inside their areas, anchors are the Commons, the full payload size.
--   { phase = "b" }  Fight.Start refusals on a roamer: bad ids and payloads, out of range by 1 stud (and the boundary
--                    in), height, carrying, running, 20 starts in a row = one fight and one hold, the rate limit.
--   { phase = "c" }  the core loop on a roaming boss (server side): start in range -> the roamer stops for everyone
--                    -> win -> Zones.RoamBeaten, zonesBeaten = the creature's HOME zone -> carrying -> placed on the
--                    plot; 'beaten' until the anchor is back (PadFastBack 2); a mixed roll (ForceRoam z1_roam1=z3_t1)
--                    pays zonesBeaten 3, still 'beaten' after Leave + Rejoin (SF1); a loss: knocked, then 'closed' for PAD_COOLDOWN_S; the roamer walks on.
-- The real-client core loop on a roaming boss needs M3-F5-3's client (Controllers/Pads); until then checks/CoreLoop.lua
-- (pads) must still pass unchanged.
-- M5-Z-2 (2026-11-28, G7; evidence team/verification/m5-z2-roam.md): rows marked M5 check the new layout (Config bounds
-- 200 x 92, the anchors incl. the bag boss z1_anchor2 and its leash, live counts 3 / zone 1: 4, capture -> leave ->
-- respawn after RESPAWN_S, Rare Rush 4 rollers in the simulated copy, traffic per player). Phase a's simulated hour now
-- captures half of the simulated fights on rollers. Phase c's C6 is the capture with another fight still on the roll
-- (SF1 kept: still 'beaten' after Leave + Rejoin while it is held), then the leave and the respawn; C8 the bag boss.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Fight, Carry, Session, Zones, Base, Net, Ids = L.Config, L.Fight, L.Carry, L.Session, L.Zones, L.Base, L.Net, L.Ids
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RoamMath = require(RS.Shared.Roam)
local Roam = require(game:GetService("ServerScriptService").Systems.Roam)
local s = L.s

local ctx = L.begin("Roam", ARGS)
local p = ctx.p
L.rootY(ctx)
local Z = Config.Zones
local P = Z.ROAM

local function near(a, b, tol) return math.abs(a - b) <= (tol or 1e-6) end
local function setv(name, v) L.hook(ctx, name, v); task.wait(0.15) end
local function clearCarry() if Carry.get(p) then Carry.lose(p, "check") end; task.wait(0.05) end
local function standAt(pos) L.tp(ctx, Vector3.new(pos.X, pos.Y + L.rootY(ctx), pos.Z)); task.wait(0.05) end

-- ------------------------------------------------------------------ phase a
local function phaseA()
	-- the mix table is D's (1.2), rows 100
	local rowsOk = true
	for z = 1, 6 do
		local t = 0
		for _, w in ipairs(Z.ZONE_MIX[z]) do t += w end
		if not near(t, 100, 1e-9) then rowsOk = false end
	end
	L.check(ctx, "F1 ZONE_MIX: 6 rows of 6, each 100; zone 1 own 96.375, zone 6 own 69, zone 2 lower 20", rowsOk and Z.ZONE_MIX[1][1] == 96.375 and Z.ZONE_MIX[6][6] == 69 and Z.ZONE_MIX[2][1] == 20)
	local expOk = true
	for z = 1, 6 do
		local tot = 0
		for _, v in pairs(Zones.expected(z)) do tot += v end
		if not near(tot, 100, 1e-6) then expOk = false end
	end
	L.check(ctx, "F1 Zones.expected: 36 creatures per zone, summing to 100; z1_t1 in zone 1 = 48.1875 (D: 48.19)", expOk and near(Zones.expected(1).z1_t1, 48.1875, 1e-9), s(Zones.expected(1).z1_t1))

	-- 10,000 rolls per zone through the server's own roll (seeded for a reproducible run)
	local N = 10000
	local worstC, worstCAt, worstH, worstHAt = 0, "", 0, ""
	local rng = Random.new(ARGS.seed or 20261128)
	local visitors = {}
	for z = 1, 6 do
		local count, home = {}, {}
		for _ = 1, N do
			local c = Roam.rollWith(rng, z)
			count[c] = (count[c] or 0) + 1
			local h = Ids.homeZone(c)
			home[h] = (home[h] or 0) + 1 -- M7.5: a seventh home zone while ZONE7 is on
		end
		for c, pct in pairs(Zones.expected(z)) do
			local d = math.abs((count[c] or 0) / N * 100 - pct)
			if d > worstC then worstC, worstCAt = d, ("zone %d %s %.2f%% vs %.3f%%"):format(z, c, (count[c] or 0) / N * 100, pct) end
		end
		local mix = Zones.mixRow(z)
		for h = 1, #mix do -- M7.5: the row's own length (6; 7 while ZONE7 is on)
			home[h] = home[h] or 0
			local d = math.abs(home[h] / N * 100 - mix[h])
			if d > worstH then worstH, worstHAt = d, ("zone %d home %d %.2f%% vs %.3f%%"):format(z, h, home[h] / N * 100, mix[h]) end
		end
		visitors[z] = ("%.1f%%"):format((N - home[z]) / N * 100)
	end
	L.check(ctx, "F1 10,000 rolls per zone: every creature within 2 percentage points of ZONE_MIX x ROLL_ODDS", worstC <= 2, ("worst %.3f pp at %s"):format(worstC, worstCAt))
	L.check(ctx, "F1 10,000 rolls per zone: every home-zone share within 2 percentage points of ZONE_MIX", worstH <= 2, ("worst %.3f pp at %s"):format(worstH, worstHAt))
	L.note(ctx, "ROLLS visitors (home zone not the zone rolled) per zone 1..6: " .. table.concat(visitors, " "))
	-- the Rare Rush tables (D 6.2): rows still 100, higher x5, Legendary/Mythic x3
	local m3, o3 = Zones.mixRow(3, true), Zones.oddsRow(3, true)
	local tm, to = 0, 0
	for i = 1, 6 do tm += m3[i]; to += o3[i] end
	L.check(ctx, "F1 Rare Rush zone 3: rows 100; higher zones x5 (h4 15, h5 2.5, h6 0.5), own pays (55 = 100 - the others); tiers 5/6 x3 (9.9, 2.1), Common pays",
		near(tm, 100, 1e-9) and near(to, 100, 1e-9) and near(m3[4], 15) and near(m3[5], 2.5) and near(m3[6], 0.5) and near(m3[3], 55, 1e-9) and near(o3[5], 9.9, 1e-9) and near(o3[6], 2.1, 1e-9),
		("mix %s / odds %s"):format(table.concat(m3, ","), table.concat(o3, ",")))

	-- Shared/Roam leg math
	local leg = { id = "x", a = Vector3.new(0, 0, 0), b = Vector3.new(10, 0, 0), t = 100, s = 5, p = 104 }
	L.check(ctx, "F5 Shared/Roam: legEnd t + |b-a|/s = 102; at() a before t, half way at 101, b after; heading +X; walking only inside",
		near(RoamMath.legEnd(leg), 102) and RoamMath.at(leg, 99) == leg.a and near(RoamMath.at(leg, 101).X, 5) and RoamMath.at(leg, 103) == leg.b
		and RoamMath.heading(leg) == Vector3.new(1, 0, 0) and RoamMath.walking(leg, 101) and not RoamMath.walking(leg, 102.5) and not RoamMath.walking(leg, 99.9))
	local held = { id = "x", a = Vector3.new(1, 0, 1), b = Vector3.new(1.05, 0, 1), t = 0, s = 0, p = 0, f = true }
	L.check(ctx, "F5 a held leg stands at a, faces b - a, never walks", RoamMath.at(held, 50) == held.a and RoamMath.heading(held) == Vector3.new(1, 0, 0) and not RoamMath.walking(held, 50))
	local rect = Roam.rect(1)
	local block = { cf = (rect.cf :: CFrame) * CFrame.new(0, 0, 0), halfX = 6, halfZ = 6 }
	local drawsOk, n = true, 0
	local r2 = Random.new(5)
	local others = { RoamMath.point(rect, 0.6, 0.6), RoamMath.point(rect, -0.6, -0.6) }
	for _ = 1, 2000 do
		local from = RoamMath.point(rect, r2:NextNumber(-1, 1), r2:NextNumber(-1, 1))
		if not RoamMath.inRect(block, from) then
			local q = RoamMath.pickTarget(r2, rect, from, others, { block }, P)
			if q then
				n += 1
				if not RoamMath.inRect(rect, q, 1e-3) or L.flat(q, from) < P.MIN_LEG or L.flat(q, others[1]) < P.TARGET_SPACING or L.flat(q, others[2]) < P.TARGET_SPACING or RoamMath.segmentHits(block, from, q) then drawsOk = false end
			end
		end
	end
	L.check(ctx, ("F5 2,000 target draws: inside the area, >= MIN_LEG %s away, >= TARGET_SPACING %s from the others' targets, the leg crosses no keep-out"):format(s(P.MIN_LEG), s(P.TARGET_SPACING)), drawsOk and n > 1800, ("%d targets found"):format(n))

	-- M5-Z-2: the layout in force (G7: zones 200 x 92, 3 bosses a zone, zone 1: 4, capture respawn 6 s)
	local M = Z.M5
	local G = Z.REGION
	local fullCount, fullMax, anchorsN = 0, 0, 0
	for z = 1, 6 do
		local na = #Roam.anchorsOf(z)
		anchorsN += na
		fullCount += na + P.ROLLING
		fullMax = math.max(fullMax, na + P.ROLLING)
	end
	L.check(ctx, "M5 layout live: M5_LAYOUT on; REGION = Zones.M5.REGION (room 30..200, width 92, roam along 34..196 x +/-42); gates 236, 436 .. 1236 (Zones.gateZ)",
		Z.m5Live() and G.ROOM_END == M.REGION.ROOM_END and G.ROOM_WIDTH == M.REGION.ROOM_WIDTH and G.ROAM_ALONG_MIN == M.REGION.ROAM_ALONG_MIN and G.ROAM_ALONG_MAX == M.REGION.ROAM_ALONG_MAX
		and G.ROAM_HALF_WIDTH == M.REGION.ROAM_HALF_WIDTH and Z.gateZ(1) == M.FALLBACK_AREA.GATE_FIRST and Z.gateZ(6) == M.FALLBACK_AREA.GATE_FIRST + 5 * M.FALLBACK_AREA.GATE_STEP,
		("room %s..%s width %s, roam %s..%s x %s, gate 2 %s, gate 6 %s"):format(s(G.ROOM_START), s(G.ROOM_END), s(G.ROOM_WIDTH), s(G.ROAM_ALONG_MIN), s(G.ROAM_ALONG_MAX), s(G.ROAM_HALF_WIDTH), s(Z.gateZ(2)), s(Z.gateZ(6))))
	L.check(ctx, "M5 roam numbers: ROLLING 2, LIFE 60, STAGGER 30, SPACING 20, SPAWN_AWAY 20, RESPAWN 3 (REL-BOSS-3; was 6), ANCHOR_BACK 10; MIN_LIVE 3 (zone 1: 4) = each zone's full count",
		P.ROLLING == M.ROAM.ROLLING and P.LIFE_S == M.ROAM.LIFE_S and P.STAGGER_S == M.ROAM.STAGGER_S and P.TARGET_SPACING == M.ROAM.TARGET_SPACING and P.SPAWN_AWAY == M.ROAM.SPAWN_AWAY
		and M.RESPAWN_S == 3 and P.ANCHOR_BACK_S == 10 and Roam.minLive(1) == #Roam.anchorsOf(1) + P.ROLLING and Roam.minLive(2) == #Roam.anchorsOf(2) + P.ROLLING,
		("full count per zone 1..6: %d, %d x5; minLive %d / %d"):format(#Roam.anchorsOf(1) + P.ROLLING, #Roam.anchorsOf(2) + P.ROLLING, Roam.minLive(1), Roam.minLive(2)))
	local A2 = Roam.anchorsOf(1)[2]
	L.check(ctx, "M5 anchors: zone 1 = z1_t1 (z1_anchor) + the bag boss z1_t0 (z1_anchor2, leash 30 around along 50 / across -14, speed 3); zones 2-6 one Common",
		#Roam.anchorsOf(1) == 2 and Roam.anchorsOf(1)[1].creatureId == "z1_t1" and A2 and A2.creatureId == "z1_t0" and A2.k == 2 and A2.SPEED == 3 and #Roam.anchorsOf(4) == 1 and Roam.anchorsOf(4)[1].creatureId == "z4_t1")
	local ER = Config.Events.RUSH
	L.check(ctx, "M5 Rare Rush rollers: Config.Events.RUSH.ROLLING 4, STAGGER_S 15 (m5-economy 10), and Zones.M5.RUSH_ROLLING agrees", ER.ROLLING == 4 and ER.STAGGER_S == 15 and M.RUSH_ROLLING == ER.ROLLING)
	-- the zone rects: the fallback is REGION on the strip; a builder's box must match it within BOX_TOLERANCE
	local rectOk, rectInfo = true, {}
	for z = 1, 6 do
		local rr = Roam.rect(z)
		local wantX, wantZ = G.ROAM_HALF_WIDTH, (G.ROAM_ALONG_MAX - G.ROAM_ALONG_MIN) / 2
		local centreAlong = (rr.cf.Position.Z - Z.LANE.origin.Z) - Z.gateZ(z)
		if math.abs(rr.halfX - wantX) > P.BOX_TOLERANCE or math.abs(rr.halfZ - wantZ) > P.BOX_TOLERANCE or math.abs(centreAlong - (G.ROAM_ALONG_MIN + wantZ)) > P.BOX_TOLERANCE + 0.5 then rectOk = false end
		table.insert(rectInfo, ("%d:%s %.0fx%.0f@%.0f"):format(z, rr.source, 2 * rr.halfX, 2 * rr.halfZ, centreAlong))
	end
	L.check(ctx, "M5 roam areas = bounds minus shoulder and hazard throat: 84 x 162 studs centred at along 115 past each gate (box or fallback)", rectOk, table.concat(rectInfo, " "))
	local leash = Roam.areaOf("z1_anchor2")
	local lc = leash and Roam.rect(1).cf:PointToObjectSpace(leash.cf.Position)
	L.check(ctx, "M5 the bag boss's walk area: its leash clipped to zone 1's roam area (inside it, about 60 wide x 46 along)", leash ~= nil and leash ~= Roam.rect(1) and lc ~= nil
		and math.abs(lc.X) + leash.halfX <= Roam.rect(1).halfX + 1e-3 and math.abs(lc.Z) + leash.halfZ <= Roam.rect(1).halfZ + 1e-3,
		leash and ("%.1f x %.1f, %s"):format(2 * leash.halfX, 2 * leash.halfZ, tostring(leash.source)))

	-- one simulated hour of the real roam code (fights every 25 s, half of those on a roller end in a win = a capture)
	local rep = Roam.simulate(3600, { dt = P.TICK_S, seed = ARGS.seed or 11, winShare = 0.5 })
	local tickN = 3600 / P.TICK_S
	L.check(ctx, "F5 simulated hour: no roamer ever outside its roam area (bounds minus shoulder and throat), sampled every 0.1 s", rep.outside == 0 and rep.samples > fullCount * tickN * 0.85, ("%d samples, %d outside (worst %.3f studs)"):format(rep.samples, rep.outside, rep.worstOutside))
	L.check(ctx, "M5 simulated hour: the bag boss never leaves its leash", rep.leashSamples > tickN * 0.9 and rep.leashOutside == 0, ("%d samples, %d outside"):format(rep.leashSamples, rep.leashOutside))
	L.check(ctx, "F5 simulated hour: never inside a keep-out (HFB_RoamBlock)", rep.inBlock == 0, ("%d in a keep-out, %d keep-outs in the world"):format(rep.inBlock, #Roam.blocks(1) + #Roam.blocks(2) + #Roam.blocks(3) + #Roam.blocks(4) + #Roam.blocks(5) + #Roam.blocks(6)))
	L.check(ctx, ("F5 simulated hour: every walking leg >= MIN_LEG %s; at each target it stands >= 0.6 s (BM) and >= the pause floor + turn (1.8 s)"):format(s(P.MIN_LEG)), rep.minLeg >= P.MIN_LEG - 1e-6 and rep.minStill >= 1.8 - 1e-6, ("%d legs, shortest %.2f studs, shortest stand %.2f s"):format(rep.legs, rep.minLeg, rep.minStill))
	L.check(ctx, "F5 simulated hour: a held roamer never moves (0 studs) while a fight holds it", rep.holds > 100 and rep.heldMoved < 1e-6, ("%d holds, moved %.4f"):format(rep.holds, rep.heldMoved))
	local SLIP = 2 * P.LEAVE_S + P.TICK_S + 1e-6 -- a roamer past its end waits for the one leaving (at most a couple of 0.5 s leaves)
	L.check(ctx, "F5 simulated hour: no life past LIFE_S + FIGHT_EXTEND_MAX_S (90 s)",
		rep.maxOverCap <= SLIP and rep.maxLife <= P.LIFE_S + P.FIGHT_EXTEND_MAX_S + SLIP,
		("%d lives, %.1f..%.1f s, over cap %.2f s"):format(rep.lives, rep.minLife, rep.maxLife, rep.maxOverCap))
	local hist = {}
	for k, v in pairs(rep.liveHist) do table.insert(hist, ("%s=%.1f%%"):format(k, v / tickN * 100)) end
	table.sort(hist)
	L.check(ctx, "M5 live counts: never more than the full count (3, zone 1: 4); without a capture respawn pending, never below full - 1 (one natural 0.5 s leave at a time)",
		rep.overFull <= 0 and rep.natSlack >= -1 and rep.maxLivePerZone == fullMax,
		("max over full %d, min natural slack %d, live per zone %d..%d"):format(rep.overFull, rep.natSlack, rep.minLivePerZone, rep.maxLivePerZone))
	L.note(ctx, "LIVE share of time per zone:count  " .. table.concat(hist, " "))
	L.check(ctx, ("M5 capture respawn: wins capture (%d), each next roll arrives RESPAWN_S %s s after the capture leave (one tick allowed)"):format(rep.captures, s(M.RESPAWN_S)),
		rep.captures >= 20 and rep.respawns >= 20 and rep.respawnMin >= M.RESPAWN_S - 1e-6 and rep.respawnMax <= M.RESPAWN_S + P.TICK_S + 1e-6,
		("%d wins, %d captures, %d respawns, gap %.2f..%.2f s"):format(rep.wins, rep.captures, rep.respawns, rep.respawnMin, rep.respawnMax))
	local rollLo, rollHi = 6 * P.ROLLING * 3600 / P.LIFE_S * 0.9, 6 * P.ROLLING * 3600 / P.LIFE_S + rep.captures + fullCount + 30
	L.check(ctx, ("M5 simulated hour: rolls = %d a zone an hour (ROLLING x 60 min / LIFE) plus one more for each capture"):format(P.ROLLING * 3600 / P.LIFE_S), rep.rolls >= rollLo and rep.rolls <= rollHi,
		("%d rolls (band %d..%d; per zone %s; %d visitors)"):format(rep.rolls, rollLo, rollHi, table.concat(rep.rollsPerZone, ","), rep.visitors))
	local perS = rep.entries / 3600
	L.check(ctx, "F5 Zones.Roam send rate and size (M5 budget: under 1 KB/s per player, about 420 B/s expected with fewer bosses; a leg under 200 B)", perS < 6 and rep.bytes / 3600 < 1024 and rep.maxEntryBytes < 200,
		("%.2f sends/s, %.2f legs/s, %.0f B/s per player (x8 players = %.1f KB/s), largest leg %d B, largest send %d B, %.0f ms for the hour"):format(rep.sends / 3600, perS, rep.bytes / 3600, rep.bytes / 3600 * 8 / 1024, rep.maxEntryBytes, rep.maxSendBytes, rep.ms))
	L.note(ctx, ("TRAFFIC M5 per player: %.0f B/s, %.2f legs/s (M3-41 measured the M4 roster at about 30 roamers; this hour has %d)"):format(rep.bytes / 3600, perS, fullCount))
	-- a Rare Rush in the copy: zone 2 from minute 1 for 3 minutes, then 6 minutes more
	local rr = Roam.simulate(600, { dt = P.TICK_S, seed = (ARGS.seed or 11) + 1, winShare = 0.5, rush = { zone = 2, at = 60, life = 180 } })
	L.check(ctx, ("M5 Rare Rush: the rushed zone runs %d rolling (live %d) and turns over every %s s (>= 13 rolls in its 3 minutes, M4 had about 16 with its 15 s stagger)"):format(ER.ROLLING, #Roam.anchorsOf(2) + ER.ROLLING, s(ER.STAGGER_S)),
		rr.rushMax == #Roam.anchorsOf(2) + ER.ROLLING and rr.rushRolls >= 13 and rr.outside == 0,
		("max live %d, %d rolls in the rush, %d outside"):format(rr.rushMax, rr.rushRolls, rr.outside))
	L.check(ctx, "M5 Rare Rush end: the extras finish their life and are not replaced (none left 6 minutes after); other zones never above full",
		rr.rushExtrasLeft == 0 and rr.overFull <= 0, ("%d extras left, max over full elsewhere %d"):format(rr.rushExtrasLeft, rr.overFull))

	-- the live server
	local ids = Roam.list()
	local inside, anchors, n2, rollN, starters = true, true, 0, 0, 0
	for _, id in ipairs(ids) do
		local g = Roam.get(id)
		if not RoamMath.inRect(Roam.rect(g.zone), Roam.positionAt(id, Zones.now()), 1e-3) then inside = false end
		local _, _, k = Ids.parseRoamer(id)
		if g.kind == "anchor" and k == nil and g.creatureId ~= Ids.creature(g.zone, 1) then anchors = false end
		if g.kind == "anchor" and k == 2 then n2 += 1; if g.creatureId ~= "z1_t0" or g.power ~= 10 then anchors = false end end
		if g.kind == "roam" then rollN += 1; if g.creatureId == "z1_t0" then starters += 1 end end
	end
	local liveN = 0
	for _, id in ipairs(ids) do if Roam.get(id).kind ~= "titan" and not Roam.get(id).extra then liveN += 1 end end
	L.check(ctx, ("M5 live: %d roamers (%d anchors + %d rolling) minus at most 2 leaving or respawning, every one inside its area now; anchors are the Commons, z1_anchor2 the bag boss (Power 10); no roll is ever the Starter"):format(fullCount, anchorsN, 6 * P.ROLLING),
		liveN >= fullCount - 2 and liveN <= fullCount and inside and anchors and n2 == 1 and starters == 0, ("%d live (%d rolling)"):format(liveN, rollN))
	local src = {}
	for z = 1, 6 do table.insert(src, Roam.rect(z).source) end
	L.note(ctx, "AREAS per zone (box = HFB_RoamArea from the world, fallback = REGION on the strip frame): " .. table.concat(src, ","))
	local full = Roam.payload(true)
	L.check(ctx, "F5 the full Zones.Roam set (to a joining player) reported", #full.legs >= fullCount - 2, ("%d legs, about %d B"):format(#full.legs, Roam.wireBytes(full)))
	L.note(ctx, ("LIVE stats since start: %d sends (%d full), %d leg entries, %d B, %d spawns, %d leaves, %d legs"):format(Roam.stats.sends, Roam.stats.fullSends, Roam.stats.entries, Roam.stats.bytes, Roam.stats.spawns, Roam.stats.leaves, Roam.stats.legs))
end

-- ------------------------------------------------------------------ helpers for b and c
local function walkingRoamer(zone)
	for _, id in ipairs(Roam.list()) do
		local g = Roam.get(id)
		if g.zone == zone and not g.held then return id end
	end
	return nil
end

-- stand `d` studs from the roamer's server position now, ahead of it on its leg (so its last LAG_S is farther)
local function standFrom(id, d)
	local r = Roam.raw(id)
	local pos = Roam.positionAt(id, Zones.now())
	local dir = RoamMath.heading(r.leg) or Vector3.new(0, 0, 1)
	standAt(pos + dir * d)
	return pos
end

local function allowedFor(id)
	local _, _, allowed = Roam.inRange(id, Vector3.zero, Zones.now())
	return allowed
end

local function startIn(id)
	clearCarry()
	-- W3 integration: in one gate session phase b ends with a run on a zone 1 roamer (often the anchor): wait out its
	-- PAD_COOLDOWN_S so c starts open (Zones.isOpen), as it did in a fresh session
	L.waitFor(function() return Zones.isOpen(p, id) end, Config.Fight.PAD_COOLDOWN_S + 0.5)
	standFrom(id, Roam.extent(id).half + 1)
	return Fight.begin(p, id)
end

local function winNow(f)
	-- server-side: one big huss on the running fight (the real-client path is CoreLoop / M3-F5-3's probe)
	for _ = 1, 20 do
		if not Fight.get(p) then break end
		Fight.applyBeat(p, f.fightId, 1, "three", 3)
		task.wait()
	end
	return L.waitFor(function() return Fight.get(p) == nil end, 2)
end

-- ------------------------------------------------------------------ phase b: refusals
local function phaseB()
	setv("Wipe", true)
	task.wait(0.3)
	setv("SetPower", 1e6)
	local bad0 = Fight.stats.refused.bad or 0
	for _, v in ipairs({ 123, "", "z9_roam1", "z1_roam9", "z1_anchorX", string.rep("z", 41), "z1_titan" }) do Fight.begin(p, v :: any) end
	L.check(ctx, "F5 Fight.Start bad ids (number, empty, zone 9, roam9 not live, junk, 41 chars, no Titan) start nothing; number, 41 chars, roam9, titan count 'bad'", Fight.get(p) == nil and (Fight.stats.refused.bad or 0) - bad0 >= 4, s((Fight.stats.refused.bad or 0) - bad0))
	local id = walkingRoamer(1)
	if not L.check(ctx, "setup: a free roamer in zone 1", id ~= nil) then return end
	local allowed = allowedFor(id)
	-- range: 1 stud past the server's limit refused 'ring', 0.5 inside accepted (canStart only: no fight)
	standFrom(id, allowed + 1)
	local out = Fight.canStart(p, id)
	standFrom(id, allowed - 0.5)
	local inn = Fight.canStart(p, id)
	L.check(ctx, ("F5 range against the SERVER position: %.1f studs (half-extent + %s + slack %s) ok, +1 stud refused 'ring'"):format(allowed, s(P.FIGHT_RANGE_PAD), s(P.SLACK)), inn == nil and out == "ring", tostring(inn) .. "/" .. tostring(out))
	local pos = Roam.positionAt(id, Zones.now())
	L.tp(ctx, pos + Vector3.new(0, 14 + L.rootY(ctx), 0))
	L.check(ctx, "F5 standing on top of it (14 studs above) refused 'ring'", Fight.canStart(p, id) == "ring")
	-- far away (the client lies about where it is: the server never asks)
	standAt(pos + Vector3.new(60, 0, 0))
	L.check(ctx, "F5 60 studs away refused 'ring' (the client sends only the id)", Fight.canStart(p, id) == "ring")
	-- carrying
	setv("GrantBoss", "z1_t2")
	L.waitFor(function() return Carry.get(p) ~= nil end, 2)
	standFrom(id, 2)
	L.check(ctx, "F5 carrying a boss refused 'carrying'", Fight.canStart(p, id) == "carrying")
	clearCarry()
	-- spam: 20 starts in a row on one roamer = one fight, one hold; the rest 'running'
	local holds0 = Roam.stats.holds
	local run0 = Fight.stats.refused.running or 0
	standFrom(id, 2)
	local started = 0
	for _ = 1, 20 do if Fight.begin(p, id) then started += 1 end end
	L.check(ctx, "F5 20 Fight.Start in one frame: one fight, one hold, 19 refused 'running'", started == 1 and Roam.stats.holds - holds0 == 1 and (Fight.stats.refused.running or 0) - run0 == 19, ("%d started, %d holds, %d running"):format(started, Roam.stats.holds - holds0, (Fight.stats.refused.running or 0) - run0))
	local f = Fight.get(p)
	if f then Fight.finish(p, f, "run") end
	task.wait(0.1)
	L.check(ctx, "F5 after a run the roamer is closed to that player (PAD_COOLDOWN_S) -> 'closed', and released (not held)", Fight.canStart(p, id) == "closed" and not Roam.get(id).held, tostring(Fight.canStart(p, id)))
	-- the rate limit in front of the handler (Net, Config.Punch.RATE Fight.Start)
	local rate = Net.rateFor("Fight", "Start")
	task.wait(2.05) -- NET-RATE-2: the token bucket refills to its burst (2 x rate)
	local okN = 0
	for _ = 1, 2 * rate + 10 do if Net.limitOk(p, "Fight.Start", rate) then okN += 1 end end
	L.check(ctx, ("F5 Fight.Start rate limit: a burst of %d (2 x %d a second) passes Net's limiter, the rest are dropped before the handler"):format(2 * rate, rate), okN == 2 * rate, ("%d of %d"):format(okN, 2 * rate + 10))
	task.wait(2.05) -- the bucket refills
	-- the payload shape on the real remote handler path: { roamerId = <number> } starts nothing
	local nb = Fight.stats.refused.bad or 0
	Fight.begin(p, ({ roamerId = 5 }).roamerId :: any)
	L.check(ctx, "F5 { roamerId = 5 } refused 'bad'", (Fight.stats.refused.bad or 0) == nb + 1 and Fight.get(p) == nil)
end

-- ------------------------------------------------------------------ phase c: the loop on a roaming boss
local function zonesBeaten() return table.clone(L.prof(ctx).zonesBeaten or {}) end
local function ownPlot()
	for _, pl in ipairs(workspace.Plots:GetChildren()) do
		if pl:GetAttribute("OwnerUserId") == p.UserId then return pl end
	end
	return nil
end

local function phaseC()
	setv("Wipe", true)
	setv("SetZonesBeaten", "")
	task.wait(0.3)
	setv("SetPower", 1e6)
	setv("PadFastBack", 2) -- the anchor is back 2 s after a win (10 s live)
	local id = "z1_anchor"
	local f = startIn(id)
	if not L.check(ctx, "C1 Fight.Start in range on the zone 1 anchor (a roaming boss) starts a fight", f ~= nil, f and f.creatureId) then return end
	local rollC1 = Roam.raw(id).rollId -- REL-BOSS-1: the roll this fight captures
	local leg = Roam.legPayload(id)
	local p1 = Roam.positionAt(id, Zones.now())
	task.wait(0.5)
	local p2 = Roam.positionAt(id, Zones.now())
	L.check(ctx, "C1 the roamer stops for everyone: the Zones.Roam leg says f = true, s = 0; it does not move in 0.5 s", leg and leg.f == true and leg.s == 0 and L.flat(p1, p2) < 1e-6, leg and tostring(leg.f))
	L.check(ctx, "C1 Fight.State bossPos = the held server position; the fighter stands on the line from it, outside its box", f.bossPos ~= nil and L.flat(f.bossPos, p1) < 1e-6 and f.spot ~= nil and L.flat(f.spot, p1) >= Roam.extent(id).half, f.spot and ("%.1f studs from the boss"):format(L.flat(f.spot, p1)))
	L.check(ctx, "C1 the fight spot is inside the zone's room (area + shoulder)", f.spot ~= nil and RoamMath.inRect(Roam.rect(1), f.spot, Config.Zones.REGION.SHOULDER))
	winNow(f)
	local lastWin
	for i = #Fight.stats.log, 1, -1 do if Fight.stats.log[i].fightId == f.fightId and Fight.stats.log[i].kind == "win" then lastWin = Fight.stats.log[i] break end end
	L.check(ctx, "C2 the fight on the roamer is won", lastWin ~= nil)
	L.check(ctx, "C2 zonesBeaten gains 1 (the creature's home zone)", table.find(zonesBeaten(), 1) ~= nil, table.concat(zonesBeaten(), ","))
	L.check(ctx, "C2 the anchor is beaten for this player", Roam.isBeaten(p, id))
	task.wait(0.2)
	-- REL-BOSS-1: was "released after the fight: no longer held" (the anchor stayed, per player); now the win captures it for everyone
	L.check(ctx, "C2 (REL-BOSS-1) the win captured the anchor: gone for everyone (Roam.get nil, x = true on the wire)", Roam.get(id) == nil and Roam.legPayload(id) ~= nil and Roam.legPayload(id).x == true)
	local c = L.waitFor(function() local x = Carry.get(p); return x and x.state == "carrying" and x end, 2)
	L.check(ctx, "C3 carrying z1_t1 after the win (Carry from Fight.onEnd)", c ~= nil and c.creatureId == "z1_t1", c and c.creatureId)
	-- C4 the loop's end: place it on the plot
	local plot = ownPlot()
	local si = Base.freeSpot(p, L.prof(ctx)) or 1
	local spot = plot and Base.spotPart(plot, si)
	if L.check(ctx, "setup: the player's plot and a free spot", spot ~= nil) then
		L.tp(ctx, spot.Position + Vector3.new(2, spot.Size.Y / 2 + L.rootY(ctx), 0))
		task.wait(0.1)
		local why = Base.tryPlace(p, si)
		local placed = false
		for _, b in ipairs(L.prof(ctx).bosses or {}) do if b.creatureId == "z1_t1" and b.spot then placed = true end end
		L.check(ctx, "C4 the roamer's creature placed on the plot (core loop: fight a roaming boss -> carry -> place)", why == nil and placed and Carry.get(p) == nil, tostring(why))
	end
	-- C5 beaten until back (PadFastBack 2 was set before the win)
	-- REL-BOSS-1: was "refused 'beaten'" (still on the map for others); captured, it is gone for everyone until it respawns
	local why5 = Fight.canStart(p, id)
	local raw5 = Roam.raw(id)
	L.check(ctx, "C5 (REL-BOSS-1) the captured roll takes no fight ('bad' while gone, or 'beaten'); or it already respawned as a NEW roll",
		((why5 == "bad" or why5 == "beaten") and Fight.begin(p, id) == nil) or (raw5 ~= nil and raw5.rollId > (rollC1 or math.huge)), tostring(why5) .. " roll " .. tostring(raw5 and raw5.rollId) .. " won " .. tostring(rollC1))
	L.waitFor(function() return Roam.get(id) ~= nil and not Roam.isBeaten(p, id) end, 4)
	standFrom(id, 2)
	L.check(ctx, "C5 the anchor is back for this player after its back time", not Roam.isBeaten(p, id) and Fight.canStart(p, id) == nil, tostring(Fight.canStart(p, id)))
	-- C6 a mixed roll: a zone 3 creature in zone 1 pays zonesBeaten 3
	setv("ForceRoam", "z1_roam1=z3_t1")
	local g = Roam.get("z1_roam1")
	L.check(ctx, "C6 ForceRoam z1_roam1=z3_t1: a zone 3 visitor roams zone 1 with its own Power 2,500", g and g.creatureId == "z3_t1" and g.power == 2500 and g.zone == 1, g and (g.creatureId .. " " .. s(g.power)))
	task.wait(Config.Zones.ROAM.LEAVE_S + 0.1)
	setv("SetPower", 1e7)
	local f3 = startIn("z1_roam1")
	L.check(ctx, "C6 the fight's creature is the roll's (z3_t1), power 2,500", f3 ~= nil and f3.creatureId == "z3_t1" and f3.bossPower == 2500, f3 and f3.creatureId)
	-- M5-Z-2 had a stand-in second fight on the same roll here (it stayed on the map for it). REL-BOSS-1: one fighter, so the stand-in's
	-- hold is REFUSED while this player fights; the win captures the roll and it leaves for everyone at the release.
	local OTHER = -7707
	local otherOk = Roam.hold("z1_roam1", OTHER, nil)
	L.check(ctx, "C6 (REL-BOSS-1) a second fighter's hold on the held roll is refused (one fighter per boss)", otherOk == false)
	local roll0 = Roam.raw("z1_roam1").rollId
	-- the respawn is lengthened at runtime for SF1 (the roll must still be gone through the Leave + Rejoin); BossLock measures the real 6 s
	local respawn0 = Config.Zones.M5.RESPAWN_S
	Config.Zones.M5.RESPAWN_S = 40
	local t0 = Zones.now()
	if f3 then winNow(f3) end
	L.check(ctx, "C6 zonesBeaten gains 3 (home zone), not a second 1 (D 1.3)", table.find(zonesBeaten(), 3) ~= nil, table.concat(zonesBeaten(), ","))
	clearCarry()
	local raw = Roam.raw("z1_roam1")
	L.check(ctx, "M5 C6 (REL-BOSS-1) the win captured the roll and it left for everyone at the fight's release (gone, x = true on the wire)", raw.gone == true and raw.rollId == roll0 and Roam.get("z1_roam1") == nil and Roam.legPayload("z1_roam1").x == true)
	L.check(ctx, "C6 the captured roll takes no fight ('bad': gone) and is beaten for this player", Fight.canStart(p, "z1_roam1") == "bad" and Roam.isBeaten(p, "z1_roam1"), tostring(Fight.canStart(p, "z1_roam1")))
	L.check(ctx, "M5 C6 respawn scheduled RESPAWN_S after the capture leave (raw.nextAt - leftAt; runtime 40 for SF1)", raw.nextAt ~= nil and raw.leftAt ~= nil and math.abs(raw.nextAt - raw.leftAt - 40) < 0.05 and raw.leftAt - t0 < 15, raw.nextAt and ("%.2f s"):format(raw.nextAt - raw.leftAt))
	-- SF1 (M3-06): a leave and rejoin on the same server is the same player: the same roll is still not theirs to fight. Studio's
	-- Leave / Rejoin hooks keep the Player object, so the leave's own cleanup (Roam.playerLeft) is called by hand.
	L.hook(ctx, "Leave", true)
	L.waitFor(function() return Session.get(p) == nil end, 10)
	Roam.playerLeft(p)
	L.hook(ctx, "Rejoin", true)
	L.waitFor(function() return Session.get(p) ~= nil and Session.state(p) == "live" end, 15)
	task.wait(0.3)
	setv("SetPower", 1e7)
	local stillSame = Roam.raw("z1_roam1") and Roam.raw("z1_roam1").rollId == roll0
	L.check(ctx, "C6 SF1: after Leave + the leave's cleanup + Rejoin on the same server, the same roll is still beaten for this player and takes no fight", stillSame and Roam.isBeaten(p, "z1_roam1") and Fight.canStart(p, "z1_roam1") ~= nil, tostring(Fight.canStart(p, "z1_roam1")))
	Config.Zones.M5.RESPAWN_S = respawn0
	-- the next roll now (ForceRoam: arrive), SPAWN_AWAY from the player, a fresh life
	local me = L.Bag.root(p)
	setv("ForceRoam", "z1_roam1=z1_t2")
	local back = L.waitFor(function() local r = Roam.raw("z1_roam1"); return r and not r.gone and r.rollId > roll0 and r end, 2)
	local d = back and me and L.flat(back.leg.a, me.Position)
	L.check(ctx, ("M5 C6 the new roll spawns at least SPAWN_AWAY (%s) studs from the player, with a fresh life"):format(s(P.SPAWN_AWAY)), back ~= nil and d ~= nil and d >= P.SPAWN_AWAY - 1e-3 and back.endsAt and math.abs((back.endsAt - back.leg.t) - P.LIFE_S) < 0.5, d and ("%.1f studs"):format(d))
	L.check(ctx, "C6 after the respawn: not beaten (a new roll), not captured", not Roam.isBeaten(p, "z1_roam1") and Roam.get("z1_roam1") ~= nil and not Roam.get("z1_roam1").captured)
	setv("ForceRoam", "z1_roam1=z1_t2")
	L.check(ctx, "C6 after the re-roll: not beaten", not Roam.isBeaten(p, "z1_roam1"))
	-- C8 (M5): the punching-bag boss is zone 1's second anchor, per player: a win hides it for this player for ANCHOR_BACK_S
	workspace:SetAttribute("HFB_PadFastBack", nil)
	ctx.hooks.PadFastBack = nil
	task.wait(0.15)
	local bag = Roam.get("z1_anchor2")
	L.check(ctx, "M5 C8 z1_anchor2 is live: the bag boss z1_t0, Power 10, inside its leash", bag ~= nil and bag.creatureId == "z1_t0" and bag.power == 10 and bag.kind == "anchor"
		and RoamMath.inRect(Roam.areaOf("z1_anchor2"), Roam.positionAt("z1_anchor2", Zones.now()), 1e-3), bag and bag.creatureId)
	local f8 = bag and startIn("z1_anchor2")
	L.check(ctx, "M5 C8 a fight on the bag boss: creature z1_t0, health = HEALTH_PER_POWER x 10", f8 ~= nil and f8.creatureId == "z1_t0" and math.abs(f8.maxHealth - Config.Fight.HEALTH_PER_POWER * 10) < 1e-6, f8 and s(f8.maxHealth))
	if f8 then winNow(f8) end
	local tw = Zones.now()
	clearCarry()
	-- REL-BOSS-1: was "beaten for this player only (anchorBack), back in ANCHOR_BACK_S; it stays on the server for everyone" and
	-- "RoamBeaten carries backAt". Now the win captures the bag boss for everyone; it returns RESPAWN_S after its leave.
	local raw8 = Roam.raw("z1_anchor2")
	L.check(ctx, "M5 C8 (REL-BOSS-1) won: the bag boss is captured for EVERYONE (gone, x = true), beaten for this player, no fight", raw8 ~= nil and raw8.gone == true and Roam.get("z1_anchor2") == nil and Roam.legPayload("z1_anchor2").x == true and Roam.isBeaten(p, "z1_anchor2") and Fight.canStart(p, "z1_anchor2") == "bad",
		tostring(Fight.canStart(p, "z1_anchor2")))
	local payload = Roam.beatenPayload(p)
	local backAt = false
	for _, e in ipairs(payload.beaten) do if e.id == "z1_anchor2" and e.backAt ~= nil then backAt = true end end
	L.check(ctx, ("M5 C8 (REL-BOSS-1) no per-player backAt; the bag boss respawns RESPAWN_S (%s s) after its leave, the same creature"):format(s(Config.Zones.M5.RESPAWN_S)), backAt == false and raw8 ~= nil and math.abs((raw8.nextAt or 0) - (raw8.leftAt or 0) - Config.Zones.M5.RESPAWN_S) < 0.05 and (raw8.leftAt or 0) - tw < 1, raw8 and raw8.nextAt and ("%.2f s"):format(raw8.nextAt - raw8.leftAt))
	-- C7 a loss: knocked, then closed; the roamer is released and walks on
	setv("SetPower", 1)
	local id2 = walkingRoamer(2)
	local f4 = id2 and startIn(id2)
	if L.check(ctx, "C7 a fight on a zone 2 roamer at Power 1", f4 ~= nil) then
		for _ = 1, (f4.hearts or 3) + 2 do
			if not Fight.get(p) then break end
			Fight.miss(p, "stall")
		end
		L.waitFor(function() return Fight.get(p) == nil end, 2)
		L.check(ctx, "C7 lost: refused 'knocked' during the knockdown", Fight.canStart(p, id2) == "knocked", tostring(Fight.canStart(p, id2)))
		task.wait(Config.Fight.KNOCKDOWN_S + 0.2)
		local why = Fight.canStart(p, id2)
		L.check(ctx, "C7 after the knockdown: 'closed' (PAD_COOLDOWN_S) or 'ring' (knocked out of range)", why == "closed" or why == "ring", tostring(why))
		local r = Roam.raw(id2)
		local walked = L.waitFor(function() return r.leg.s > 0 and not r.leg.f end, 5)
		L.check(ctx, "C7 the roamer walks on within a pause after the fight", walked ~= nil and not Roam.get(id2).held)
	end
end

local ok, err = pcall(function()
	if ctx.phase == "a" then phaseA()
	elseif ctx.phase == "b" then phaseB()
	elseif ctx.phase == "c" then phaseC()
	else L.check(ctx, "known phase", false, ctx.phase) end
end)
if not ok then L.check(ctx, "phase ran without a Lua error", false, tostring(err)) end
clearCarry()
L.finish(ctx)
