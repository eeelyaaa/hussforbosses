--!nonstrict
-- Moves: the boss move tables (m1-contract.md section H). Structure, not skin: fractions of the boss's height H,
-- degrees, seconds, group names. No display names, colours or asset ids.
--
--   Moves.get(bodyType, creatureId?)    -> the body-type set (1 biped, 2 squat, 3 tailed, 5 swayer) or nil
--   Moves.sig(creatureId)               -> the creature's signature set { attack, lastHeart } or nil
--   Moves.resolve(bodyType, creatureId, name) -> the move table: the signature's if it has one, else the set's
--   Moves.check(set, label)             -> { problem strings } (empty = the schema holds)
--
-- A move: { length, loop?, final?, suppressBase?, blendIn?, perfectScale?, flashAt?, impactAt?, keys }.
-- keys: { { t, ease = "Quad"|"Back"|"Sine", pose = { [group] = { p = {x,y,z}?, r = {x,y,z}?, s = number|{x,y,z}? } } } }
-- Each GROUP has its own track made of the keys it appears in (a key's pose for a group is reached at t, with that
-- key's ease, from the group's previous key; before its first key the group is at rest; after its last it holds).
-- To hold a pose, key it again later; to snap, give the key a short interval. A group absent from a key is not
-- touched by it. p: offset from rest in fractions of H, in the model's own axes (x right, y up, -z forward, the
-- way the boss faces). r: degrees about the group's own pivot, X then Y then Z; +x tips the front up (leans back).
-- s: scale about the group's pivot: a number, or {x,y,z} for a squash and stretch.
-- loop: wraps at length (each group's last key should equal its rest or first pose).
-- final = "hold": the last pose stays after the move (the defeat, which ends on the player's head).
-- suppressBase: the running loop (guard/idle) is paused while this move plays.
-- blendIn: seconds a loop eases in from nothing (so starting a guard does not pop).
-- perfectScale: p and r are multiplied by this when play is given opts.perfect.
-- flashAt: seconds at which the whole boss flashes white for 0.05 s. impactAt: seconds at which onImpact fires.
-- strike: the group that lands the blow (attack, lastHeart). beatsAt: seconds of authored ground or tail slams inside a move
-- (pad2); each fires onMove "beat". Eases: Quad (out), QuadIn, Sine (in and out), Back, Linear.
local Moves = {}

Moves.NAMES = { "idle", "guard", "hitGood", "hitPerfect", "hitBig", "attack", "lastHeart", "gloat", "defeat", "halfIdle", "carryRock",
	-- M3-F2-1 / F3-1: the walk loop, the four pad extras, the two pad reactions (`cheer` is the set's `gloat`) and the enrage roar
	"walk", "pad1", "pad2", "pad3", "pad4", "notice", "cheer", "enrageRoar",
	-- M5-F-4: the counter reaction (every body type's set has one)
	"staggered" }
-- Upper (the rearing swayer's upper body), TailA and TailB (the tailed striker's tail) are M2's; a boss without a group
-- skips it. All joints hang off Body (B11), so a group riding another is made flat in Moves/_lib.lua.
-- LegL and LegR are optional (M3-F2-1): a boss with separate leg groups gets leg swing keys; none of the built six has them.
-- M6-MO-1: WingL and WingR (the flyer's wings; CA s0.5, Ids.GROUPS_M6) join them. A boss without a group skips it.
-- M6-CR-S2: Legs (the floater's tentacle skirt), FistL2 and FistR2 (Tidal Kraken's lower arms) join them (m6-creatures-b.md s0.9).
Moves.GROUPS = { "Body", "Upper", "Head", "Sig", "FistL", "FistR", "TailA", "TailB", "LegL", "LegR", "WingL", "WingR", "Legs", "FistL2", "FistR2" }
-- M75-MOVES: names a signature may add beyond NAMES (the red panda's, played by Controllers/PandaMoves): Big Scary (an overlay on the base loop, every 14 s), the gallop loop of its
-- dash to a pad, the slap that collects, the shadow-box on a nearby win. Resolved like any signature move (Moves.resolve finds a signature's table by name first).
Moves.EXTRA_NAMES = { "bigScary", "dash", "slap", "shadowBox" }
-- The brief's lengths (style guide section 5); loops have no brief length.
Moves.LENGTHS = { hitGood = 0.15, hitPerfect = 0.2, hitBig = 0.3, attack = 0.45, lastHeart = 1.0, gloat = 0.35, defeat = 0.8 }

-- Body types (Skins Models bodyType; build plan "Body types"): 1 biped bruiser, 2 squat stomper, 3 tailed striker,
-- 4 charger, 5 rearing swayer, 6 flyer (M6-MO-1), 7 tentacled floater (M6-CR-S2: Moves/floater.lua, Tangle Squid its reference). A biped whose Geo row has LegL (Bop Bunny, Timber Bear, Bloom Stag, Thump Camel)
-- uses "legged" (the biped's set with a legged walk and a trailing part).
local BODY_TYPE_MODULES = { [1] = "biped", [2] = "squat", [3] = "tailed", [4] = "charger", [5] = "swayer", [6] = "flyer", [7] = "floater" }

local Geo = require(script._geo)
require(script._geo7) -- M75-MOVES: merges the eleven M7.5 creatures' rows (pivots, part boxes, feet) into Geo.creatures before any set or signature is built
local Lib = require(script._lib)
local built = {} -- sets made from a pivot layout, one per creature (or per body type when the creature has no layout yet)

-- MOVES-TAILED-1: the body type is the creature's own (its skin row), never the caller's guess. A caller that asks with another
-- type (a model cloned from another creature's template: REL-MODEL-1) gets the row's type and ONE warning per (id, asked type).
-- Skin is required lazily (a Shared sibling that needs only Config and TestHooks: no cycle) so checks that load Moves alone still work.
local skinMod = nil
local function ownBodyType(creatureId: string?): number?
	if type(creatureId) ~= "string" then
		return nil
	end
	if skinMod == nil then
		local ok, m = pcall(require, script.Parent.Skin)
		skinMod = if ok then m else false
	end
	if not skinMod then
		return nil
	end
	local ok, row = pcall(skinMod.creature, creatureId)
	return if ok and type(row) == "table" and type(row.bodyType) == "number" then row.bodyType else nil
end
local mismatchWarned = {}
Moves.mismatches = 0 -- for checks
local function trueType(bodyType: number, creatureId: string?): number
	local own = ownBodyType(creatureId)
	if own and own ~= bodyType then
		local k = tostring(creatureId) .. ":" .. tostring(bodyType)
		Moves.mismatches += 1
		if not mismatchWarned[k] then
			mismatchWarned[k] = true
			warn(("[HFB] Moves: %s asked as body type %s, is %d: using %d"):format(tostring(creatureId), tostring(bodyType), own, own))
		end
		return own
	end
	return bodyType
end
Moves.trueType = trueType

-- The body type's set. Squat's is a plain table; the others are built from the creature's pivot layout (_geo.lua), the
-- body type's reference boss when the creature has none.
-- M6-G2: `step` (optional, Moves.warm only) yields between moves while the pad-safe copy is made; a plain call that lands meanwhile builds its own at once and
-- wins (the warm's copy is then dropped), so a caller never waits and never sees half a set.
function Moves.get(bodyType: number, creatureId: string?, step: (() -> ())?)
	bodyType = trueType(bodyType, creatureId) -- MOVES-TAILED-1
	local name = BODY_TYPE_MODULES[bodyType]
	local row = creatureId and Geo.creatures[creatureId]
	if bodyType == 1 and row and row.LegL then
		name = "legged"
	end
	local m = name and script:FindFirstChild(name)
	local mod = m and require(m)
	if not mod then
		return nil
	end
	if not mod.build then
		return mod
	end
	local key = (creatureId and Geo.creatures[creatureId]) and creatureId or ("type" .. bodyType)
	local set = built[key]
	if not set then
		local geo = Geo.of(creatureId, bodyType)
		set = mod.build(geo)
		-- M6-CR-S2: a creature whose row has `boxes` gets its own pad-safe copy of the set (the corner rule on every key, Lib.padSafe)
		if key == creatureId and geo and geo.boxes then
			set = Moves.safeSet(set, geo, nil, step)
		end
		if built[key] then
			return built[key] -- built by a plain call while this one yielded
		end
		built[key] = set
	end
	return set
end

-- M6-CR-S2: a creature's own copy of a set (or a signature table) with every move pad-safe. Functions and non-move fields are carried over.
local SAFE_SKIP = { carryRock = true }
-- M6-CR-S3: `under` (optional) = the guard the fight overlays play on; default the set's own guard (its copy): Lib.padSafeSet makes them safe on top of it.
function Moves.safeSet(set, geo, under, step)
	local out, copies = {}, {}
	for name, mv in pairs(set) do
		if type(mv) == "table" and mv.keys then
			local c = copies[mv]
			if not c then
				c = Lib.copyMove(mv)
				copies[mv] = c
			end
			out[name] = c
		else
			out[name] = mv
		end
	end
	return Lib.padSafeSet(out, geo, SAFE_SKIP, out.guard or under, step)
end

-- The group that lands the blow of an attack move (the move's `strike` field; default FistR). BossFx finds the Part by name.
function Moves.strikeOf(bodyType: number, creatureId: string?, name: string): string
	local mv = Moves.resolve(bodyType, creatureId, name)
	return (mv and mv.strike) or "FistR"
end

local safeSigs = {}
function Moves.sig(creatureId: string, bodyType: number?, step: (() -> ())?)
	local folder = script:FindFirstChild("sig")
	local m = folder and creatureId and folder:FindFirstChild(creatureId)
	local s = m and require(m) or nil
	-- M6-CR-S2: a signature of a creature with measured boxes is made pad-safe once (its own copy)
	local geo = s and Geo.creatures[creatureId]
	if geo and geo.boxes then
		local safe = safeSigs[s]
		if not safe then
			-- M6-CR-S3: a signature without its own guard plays its fight moves on the set's guard (known only with the body type: a call without it, a schema
			-- check, gets an uncached copy made safe on its own guard or none)
			if not s.guard and not bodyType then
				return Moves.safeSet(s, geo)
			end
			local setGuard = (not s.guard) and Moves.get(bodyType, creatureId, step)
			safe = Moves.safeSet(s, geo, setGuard and setGuard.guard or nil, step)
			if safeSigs[s] then
				return safeSigs[s] -- made by a plain call while this one yielded (M6-G2)
			end
			safeSigs[s] = safe
		end
		return safe
	end
	return s
end

-- M5-F-4 (P3): the fight-back moves derived from a creature's own `attack` (or `lastHeart`), so every body type and every signature
-- gets a wind-up and a strike that join without a pop, and a set or signature may still override any of them by name.
--   windup      the attack's wind-up: from rest to the raised pose (the pose at windupEnd), the last quarter of it shaking, then
--               held (final = "hold"). Its length is the attack's wind-up in attack seconds; BossMoves plays it with
--               speed = length / (seconds to the strike), so the raised pose is reached two thirds into the server's wind-up
--               (0.10 of 0.15), the shake fills the rest, and the move ends AT the strike on exactly the pose the strike starts from.
--   strike      the attack from the raised pose on (impactAt, impact2At and flashAt move with it): 0.06 s to the impact.
--   strikeLast  the same from lastHeart (it keeps the gloat).
--   unwind      the raised pose back to rest in 0.25 s (the attack moved on, or the fight ended).
-- windupEnd(move) = move.windupEnd or impactAt - 0.06 (every attack in the game: 0.15, lastHeart 0.2).
Moves.SHAKE_DEG, Moves.SHAKE_P = 3, 0.012 -- Body roll (degrees) and slide (fractions of H) of the wind-up's shake
Moves.UNWIND_S = 0.25
function Moves.windupEnd(mv): number
	return mv.windupEnd or ((mv.impactAt or 0.21) - 0.06)
end

local function copyPose(p)
	return { p = p.p, r = p.r, s = p.s }
end

local function snapshot(mv, wt: number)
	local peak = {}
	for _, k in ipairs(mv.keys) do
		if k.t <= wt + 1e-6 then
			for g, p in pairs(k.pose) do
				peak[g] = p
			end
		end
	end
	return peak
end

local derivedCache = setmetatable({}, { __mode = "k" })

local function deriveWindup(mv)
	local wt = Moves.windupEnd(mv)
	local t0 = wt - 0.05
	local keys = {}
	for _, k in ipairs(mv.keys) do
		if k.t <= wt + 1e-6 then
			if k.t > t0 + 1e-6 and k.pose.Body then
				-- Body is re-keyed below for the shake (a group may not have two keys at one time): the others stay
				local pose = {}
				local any = false
				for g, p in pairs(k.pose) do
					if g ~= "Body" then
						pose[g] = p
						any = true
					end
				end
				if any then
					table.insert(keys, Lib.K(k.t, k.ease, pose))
				end
			else
				table.insert(keys, k)
			end
		end
	end
	-- the shake: Body rolls and slides alternately over the last quarter of the pose's hold, ending exactly on the raised pose
	local peak = snapshot(mv, wt)
	local b = peak.Body or Lib.rest()
	local bp, br = b.p or { 0, 0, 0 }, b.r or { 0, 0, 0 }
	for i = 1, 3 do
		local sign = (i % 2 == 1) and 1 or -1
		table.insert(keys, Lib.K(t0 + i * 0.0125, "Linear", {
			Body = { p = { bp[1] + sign * Moves.SHAKE_P, bp[2], bp[3] }, r = { br[1], br[2], br[3] + sign * Moves.SHAKE_DEG }, s = b.s },
		}))
	end
	table.insert(keys, Lib.K(wt, "Linear", { Body = copyPose(b) }))
	table.sort(keys, function(a, c)
		return a.t < c.t
	end)
	-- M5 G2 (M5-B-2 1.4 s row): an attack with windupStill pauses the base loop under its held wind-up (the Bag Brute's guard
	-- swings the hook and gloves, which moved joints under the "held" pose)
	return { length = wt, final = "hold", strike = mv.strike, windupOf = true, suppressBase = mv.windupStill == true or nil, keys = keys }
end

local function deriveStrike(mv)
	local wt = Moves.windupEnd(mv)
	local keys = { Lib.K(0, "Quad", snapshot(mv, wt)) }
	for _, k in ipairs(mv.keys) do
		if k.t > wt + 1e-6 then
			table.insert(keys, Lib.K(k.t - wt, k.ease, k.pose))
		end
	end
	local function shift(t)
		return t and math.max(0, t - wt) or nil
	end
	return {
		length = mv.length - wt, impactAt = shift(mv.impactAt), impact2At = shift(mv.impact2At), strike = mv.strike,
		flashAt = shift(mv.flashAt), strikeOf = true, keys = keys,
	}
end

local function deriveUnwind(mv)
	local wt = Moves.windupEnd(mv)
	local peak = snapshot(mv, wt)
	local from, to = {}, {}
	for g, p in pairs(peak) do
		from[g] = p
		to[g] = Lib.rest()
	end
	return { length = Moves.UNWIND_S, keys = { Lib.K(0, "Quad", from), Lib.K(Moves.UNWIND_S, "Quad", to) } }
end

local onSigGuard = {} -- creatureId -> name -> a set move made safe on the signature's own guard
local DERIVE = { windup = { "attack", deriveWindup }, strike = { "attack", deriveStrike }, unwind = { "attack", deriveUnwind },
	strikeLast = { "lastHeart", deriveStrike } }
Moves.DERIVED = { "windup", "strike", "strikeLast", "unwind" }

local prebuilt = {}
-- M75-PERF F1: `step` (optional, Moves.warm only) is handed to the corner rule of a per-creature overlay or a derived move, so it yields on the
-- warm's budget; a plain call (no step) never yields. A copy made by a plain call while a warm's yielded wins (the warm's is dropped).
function Moves.resolve(bodyType: number, creatureId: string?, name: string, step: (() -> ())?)
	-- M6-CR-S3: the first move asked of a creature (its spawn: a base loop) also builds its derived fight moves, so a fight's FIRST wind-up never pays for building
	-- them (the corner rule on the guard: 20-40 ms; Void Mantis's first 0.6 s wind-up ended 0.085 s late in play, FightBackFx 2026-11-30)
	bodyType = trueType(bodyType, creatureId) -- MOVES-TAILED-1
	local pk = creatureId and (tostring(bodyType) .. ":" .. creatureId)
	if pk and not prebuilt[pk] and Geo.creatures[creatureId] and Geo.creatures[creatureId].boxes then
		prebuilt[pk] = true
		for _, d in ipairs(Moves.DERIVED) do
			Moves.resolve(bodyType, creatureId, d)
		end
	end
	local sig = creatureId and Moves.sig(creatureId, bodyType)
	if sig and sig[name] then
		return sig[name]
	end
	local set = Moves.get(bodyType, creatureId)
	if set and set[name] then
		-- M6-CR-S3: a set's fight overlay on a creature whose signature brings its OWN guard (the hound's wag, the boar's snort, the mantis's tilt) is made safe on
		-- that guard, a copy per creature (the set's copy was made safe on the set's guard)
		local geo = sig and sig.guard and Lib.FIGHT_OVERLAYS[name] and Geo.creatures[creatureId]
		if geo and geo.boxes and not set[name].suppressBase then
			local per = onSigGuard[creatureId]
			if not per then
				per = {}
				onSigGuard[creatureId] = per
			end
			local c = per[name]
			if not c then
				c = Lib.copyMove(set[name])
				Lib.padSafe(c, geo, 0, sig.guard, step)
				if per[name] then
					return per[name] -- made by a plain call while this one yielded
				end
				per[name] = c
			end
			return c
		end
		return set[name]
	end
	local d = DERIVE[name]
	if d then
		local src = Moves.resolve(bodyType, creatureId, d[1], step)
		if not src then
			return nil
		end
		local per = derivedCache[src]
		if not per then
			per = {}
			derivedCache[src] = per
		end
		local mv = per[name]
		if not mv then
			mv = d[2](src)
			-- M6-CR-S2: the derived wind-up's shake rolls the Body 3 degrees: the corner rule applies to it too
			local geo = creatureId and Geo.creatures[creatureId]
			if geo and geo.boxes then
				-- M6-CR-S3: on top of the guard it plays on (the wind-up is held on it)
				local under = Moves.resolve(bodyType, creatureId, "guard", step)
				Lib.padSafe(mv, geo, 0, under, step)
				if per[name] then
					return per[name] -- made by a plain call while this one yielded
				end
			end
			per[name] = mv
		end
		return mv
	end
	return nil
end

-- M6-CR-S3: build a creature's moves ahead of need, ONE MOVE PER FRAME (task.wait between): the first build of a creature with measured boxes runs the corner rule
-- on every move, on its guard (115-290 ms in Studio for batch B and C), which as one call is a hitch on a phone. A client can call this when a creature id first
-- appears (a roam leg, a placed boss) so the fight and the walk find the moves built. Yields; call it in task.spawn.
-- M6-G2: the first resolve built EVERYTHING in one call (the set's pad-safe copy, the signature's, every derived move), so warm's first step was the whole hitch.
-- Now: the set one move a frame, the signature one move a frame, then each derived and per-creature overlay one a frame. `prebuilt` is set before the derived loop
-- so a resolve in it builds only its own move. Safe to call again (a second call returns at once); a plain resolve meanwhile still works (it builds what it needs).
local warming = {}
-- M75-PERF F1 (scripter, 2026-12-03): the warm yields on a time budget instead of after every move: a step yields once WARM_BUDGET_S of work has
-- run since the last yield; the step also reaches the corner rule's sampling inside one move (Lib.padSafe), so a chunk is at most the budget plus one
-- sampled pose time and the set's build (`mod.build`). A creature whose moves are cheap (a shared
-- body-type set: 0.4-2 ms all told) now warms in one frame instead of ~35, so BossVisuals' "draw only once warm" gate costs it nothing; a zone 7
-- creature (150-400 ms all told) still spreads over many frames. Moves.warmStats[pk] = { maxMs, totalMs, yields } of the last warm (for checks).
-- 6 ms: a chunk costs about the budget on ANY device (the work is cut by time, not by count), so it is a phone's frame share too; measured on this
-- desktop: the longest chunk 7.9 ms (z6_t2), the eleven zone 7 creatures 4.3-5.1 ms at a 4 ms budget (TEAM CALL M75-PERF-F1-2).
Moves.WARM_BUDGET_S = 0.006
Moves.warmStats = {}
function Moves.warm(bodyType: number, creatureId: string)
	if type(creatureId) ~= "string" or type(bodyType) ~= "number" then
		return
	end
	bodyType = trueType(bodyType, creatureId) -- MOVES-TAILED-1
	local pk = tostring(bodyType) .. ":" .. creatureId
	if prebuilt[pk] or warming[pk] then
		return
	end
	warming[pk] = true
	local stats = { maxMs = 0, totalMs = 0, yields = 0 }
	local t0 = os.clock()
	local function chunkEnd()
		local ms = (os.clock() - t0) * 1000
		stats.totalMs += ms
		if ms > stats.maxMs then
			stats.maxMs = ms
		end
	end
	-- MOVES-TAILED-1: a failed build clears its flags and warns instead of throwing (before, `warming` stayed set and the pair never warmed again)
	local ok, err = pcall(function()
		local function step()
			if os.clock() - t0 >= Moves.WARM_BUDGET_S then
				chunkEnd()
				stats.yields += 1
				task.wait()
				t0 = os.clock()
			end
		end
		Moves.get(bodyType, creatureId, step)
		step()
		Moves.sig(creatureId, bodyType, step)
		step()
		prebuilt[pk] = true
		for _, n in ipairs(Moves.DERIVED) do
			Moves.resolve(bodyType, creatureId, n, step)
			step()
		end
		for _, n in ipairs(Moves.NAMES) do
			Moves.resolve(bodyType, creatureId, n, step)
			step()
		end
	end)
	chunkEnd()
	Moves.warmStats[pk] = stats
	warming[pk] = nil
	if not ok then
		prebuilt[pk] = nil
		warn(("[HFB] Moves.warm %s (body %d) failed: %s"):format(creatureId, bodyType, tostring(err)))
	end
end
function Moves.isWarm(bodyType: number, creatureId: string): boolean -- for checks
	bodyType = trueType(bodyType, creatureId) -- MOVES-TAILED-1: the same key warm used
	return prebuilt[tostring(bodyType) .. ":" .. creatureId] == true and not warming[tostring(bodyType) .. ":" .. creatureId]
end

-- Quad eases out, QuadIn eases in (a landing), Sine eases in and out, Back overshoots, Linear is for sampled curves.
local EASES = { Quad = true, QuadIn = true, Back = true, Sine = true, Linear = true }

local function vec3ok(v, what, out)
	if type(v) ~= "table" or type(v[1]) ~= "number" or type(v[2]) ~= "number" or type(v[3]) ~= "number" then
		table.insert(out, what .. ": not {x,y,z}")
	end
end

function Moves.check(set, label: string, isSignature: boolean?)
	local problems = {}
	local function bad(s)
		table.insert(problems, label .. ": " .. s)
	end
	local groups = {}
	for _, g in ipairs(Moves.GROUPS) do
		groups[g] = true
	end
	for _, name in ipairs(Moves.NAMES) do
		if not isSignature and not set[name] and name ~= "attack" and name ~= "lastHeart" then
			bad("missing move " .. name)
		end
	end
	for name, mv in pairs(set) do
		if type(mv) == "table" then
			if type(mv.length) ~= "number" or mv.length <= 0 then
				bad(name .. ": length")
			end
			local want = Moves.LENGTHS[name]
			if want and math.abs(mv.length - want) > 1 / 60 then
				bad(("%s: length %.3f, brief says %.2f"):format(name, mv.length, want))
			end
			local prev = -1
			for i, k in ipairs(mv.keys or {}) do
				if type(k.t) ~= "number" or k.t < prev or k.t > mv.length + 1e-6 then
					bad(("%s: key %d time out of order or past the length"):format(name, i))
				end
				prev = k.t or prev
				if not EASES[k.ease] then
					bad(("%s: key %d ease"):format(name, i))
				end
				for g, p in pairs(k.pose or {}) do
					if not groups[g] then
						bad(("%s: key %d unknown group %s"):format(name, i, tostring(g)))
					end
					if p.p then
						vec3ok(p.p, name .. " p", problems)
					end
					if p.r then
						vec3ok(p.r, name .. " r", problems)
					end
					if p.s ~= nil then
						local sx, sy, sz
						if type(p.s) == "number" then
							sx, sy, sz = p.s, p.s, p.s
						else
							sx, sy, sz = p.s[1], p.s[2], p.s[3]
						end
						local lo, hi = 0.0, 1.2
						if g == "Head" then
							lo, hi = 1, 1
						elseif g == "Body" then
							lo, hi = 0.85, 1.15
						end
						for _, v in ipairs({ sx, sy, sz }) do
							if v < lo - 1e-6 or v > hi + 1e-6 then
								bad(("%s: %s scale %.2f outside %.2f..%.2f"):format(name, g, v, lo, hi))
							end
						end
					end
				end
			end
		end
	end
	return problems
end

return Moves
