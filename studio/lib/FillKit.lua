if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- FillKit (M5-WF-1 / WF-2, builder-wf, 2026-11-29): the world fill-in of team/requirements/m5-world-fill.md as data and helpers.
-- Every recipe is a text block, one box a line:   a0 a1 y0 y1 d0 d1 colour [N] [S] [R] [C]
--   (a = along the wall / p / s, y = up, d = depth / q / t, in studs, in the frame named by the caller; the numbers are the spec's tables)
--   N = Neon, S = swaying cloth (tag HFB_Sway, Hinge + Axis attributes), R = Neon when the zone's role is Neon (zone 5 / 6 embers and star bits),
--   C = keeps collision (every fill part is non-colliding unless the call asks for collision).
-- Colour names: a role of Skins/brickbrawl/Dressing.fill.zones[n] (mass, trim, leaf, leaf2, pop, cloth, lamp, x1, x2, wallC, floorC), `shared.<key>`,
-- `z.<token>` (a Tokens zone colour of the recipe's zone: wallA, wallB, wallTrim, capA, capB, floorA, floorB), or a Tokens colour (kerbWhite, plateBlue,
-- padStone, fencePost, fenceRail, bagRed, laneGrey). No hex lives here.
-- Load like the other libs:   local FK = loadLib("FillKit")
--   FK.new{ K, P, C, fill, StudLook, CollectionService, XL, XR, CX } -> F    (K = WallKit.kit, P = WallKit.palette, C = Tokens.colors)
--   F.box(parent, name, X0, X1, Y0, Y1, Z0, Z1, colourName, zn, flags)   a world box through K.mk
--   F.place(parent, prefix, text, zn, mapper, flags) -> n parts          mapper(rec) -> X0, X1, Y0, Y1, Z0, Z1
--   FK.wallMap(axis, f, sgn, aoff, dy) -> mapper    wall frame: a from aoff along the run, d from the face f toward sgn
--   FK.plan(g, centres, order, Lof, bayHere) -> placements, stats          the slot rules of 2.4
local FK = {}

-- ---------------------------------------------------------------------------------------------------- recipes (2.2, 2.3)
FK.S = {
	S1 = { L = 6, text = [[
0 3 1 3 2 4 leaf
3 6 1 4 2 4 leaf2
1 2 3 4 3 4 pop R]] },
	S2 = { L = 5, text = [[
0 5 1 3 2 4 mass
1 4 3 5 2 4 mass
2 4 5 6 2 4 z.capA]] },
	S3 = { L = 5, text = [[
0 2 1 3 2 4 mass
0 2 3 4 2 4 trim
3 5 1 3 2 4 mass
3 5 3 5 2 4 trim]] },
	S4 = { L = 5, text = [[
0 2 1 2 2 4 mass
0 2 2 3 2 4 trim
0 2 3 4 2 4 mass
3 5 1 2 2 4 mass
3 5 2 3 2 4 trim
3 5 3 4 2 4 mass]] },
	S5 = { L = 11, text = [[
0 1 1 4 3 4 mass
5 6 1 4 3 4 mass
10 11 1 4 3 4 mass
1 5 2 3 3 4 trim
6 10 2 3 3 4 trim]] },
	S6 = { L = 2, text = [[
0 2 1 2 2 4 trim
0 1 2 11 2 3 trim
0 1 11 12 2 4 trim
0 1 9 11 3 4 lamp N]] },
	S7 = { L = 4, text = [[
0 2 1 2 2 4 trim
0 1 2 15 2 3 trim
0 4 15 16 2 3 trim
1 4 9 15 2 3 cloth S]] },
	S8 = { L = 4, text = [[
0 1 1 2 3 4 pop R
2 3 1 2 2 3 x2 R
3 4 1 2 3 4 pop R]] },
}

local T4_CRYSTAL = [[
1 3 1 8 2 4 x1
3 5 1 5 2 4 x2
0 1 1 4 3 4 x2
2 3 8 9 3 4 pop]]
local BONES = [[
0 4 1 2 3 4 %s
1 2 1 4 2 3 %s
3 4 1 4 2 3 %s
4 6 1 3 3 4 %s]]

FK.T = {
	[1] = {
		T1 = { L = 6, text = [[
2 4 1 7 2 4 mass
0 6 7 9 1 4 leaf
1 5 9 11 2 4 leaf2
2 4 11 12 1 3 leaf
1 2 6 7 3 4 pop
5 6 1 2 3 4 x2]] },
		T2 = { L = 5, text = [[
0 4 1 3 2 4 x1
1 5 3 5 2 4 x1
1 3 5 6 2 4 x1
2 3 6 7 3 4 x2]] },
		T3 = { L = 6, text = [[
0 6 1 2 2 4 mass
1 5 2 3 2 4 trim
2 4 3 4 2 4 mass
5 6 2 3 3 4 pop]] },
		T4 = { L = 2, text = [[
0 1 1 7 3 4 mass
0 2 7 9 2 4 x2
0 2 9 10 2 4 pop
1 2 1 2 2 3 pop]] },
	},
	[2] = {
		T1 = { L = 5, text = [[
2 4 1 9 2 4 leaf
0 2 4 5 2 4 leaf
0 1 5 8 2 4 leaf
4 5 5 6 2 4 leaf
4 5 6 8 2 4 leaf2
2 3 9 10 3 4 pop]] },
		T2 = { L = 6, text = BONES:format("x1", "x1", "x1", "x1") },
		T3 = { L = 8, text = [[
0 1 1 5 3 4 mass
7 8 1 5 3 4 mass
0 8 7 8 1 2 cloth
0 8 6 7 2 3 kerbWhite
0 8 5 6 3 4 cloth
3 5 1 3 2 3 trim]] },
		T4 = { L = 4, text = [[
0 2 1 3 2 4 trim
2 4 1 2 2 4 x2
0 1 3 4 3 4 pop]] },
	},
	[3] = {
		T1 = { L = 8, text = [[
3 5 1 2 2 4 trim
3 5 2 17 2 4 mass
0 8 14 15 1 2 trim
1 7 8 14 1 2 x1
2 6 17 18 2 4 trim
5 7 15 17 2 3 cloth S]] },
		T2 = { L = 10, text = [[
0 10 1 2 2 4 mass
0 1 2 5 3 4 trim
9 10 2 5 3 4 trim
1 9 4 5 3 4 x2
4 6 2 4 2 3 x1
7 9 2 4 2 3 mass]] },
		T3 = { L = 5, text = [[
0 4 1 3 2 4 mass
0 4 3 4 2 4 trim
1 3 4 5 3 4 lamp N
4 5 1 2 3 4 trim]] },
		T4 = { L = 6, text = [[
0 4 1 2 2 4 mass
1 6 2 4 2 4 shared.ink
0 1 2 5 2 4 trim
1 2 4 5 3 4 pop]] },
	},
	[4] = {
		T1 = { L = 5, text = T4_CRYSTAL },
		T2 = { L = 8, text = [[
0 3 1 3 2 4 leaf2
5 8 1 3 2 4 leaf2
3 5 1 3 2 4 trim
1 7 3 5 2 4 leaf2
2 6 5 6 2 4 z.floorB]] },
		T3 = { L = 6, text = [[
2 4 1 4 2 4 trim
0 6 4 6 1 4 leaf
1 5 6 9 1 4 leaf
2 4 9 12 2 3 leaf
2 4 12 13 1 3 leaf2
5 6 1 2 3 4 leaf2]] },
		T4 = { L = 5, text = [[
0 5 1 2 2 4 trim
1 4 2 3 2 4 pop
2 3 3 4 2 4 x2]] },
	},
	[5] = {
		T1 = { L = 4, text = [[
0 4 1 3 2 4 mass
1 3 3 4 2 4 pop N
1 2 5 6 3 4 x1 N
3 4 7 8 2 3 pop N]] },
		T2 = { L = 6, text = [[
0 2 1 9 2 4 mass
2 4 1 13 2 4 trim
4 6 1 6 2 4 mass
0 2 9 10 2 4 leaf2
2 4 13 14 2 4 leaf2
4 6 6 7 2 4 leaf2]] },
		T3 = { L = 6, text = BONES:format("x2", "x2", "x2", "x2") },
		T4 = { L = 3, text = [[
0 3 1 2 2 4 trim
1 2 2 5 2 4 mass
0 3 5 6 2 4 trim
1 2 6 7 2 4 x1 N]] },
	},
	[6] = {
		T1 = { L = 4, text = [[
0 2 1 2 2 4 mass
0 1 2 16 2 3 mass
1 4 12 13 2 3 mass
1 3 9 10 2 3 mass
0 1 16 17 2 3 x2 N]] },
		T2 = { L = 5, text = [[
1 3 1 8 2 4 leaf
3 5 1 5 2 4 leaf2
0 1 1 4 3 4 leaf2
2 3 8 9 3 4 pop N]] },
		T3 = { L = 5, text = [[
2 3 1 5 2 4 mass
0 5 5 6 2 4 x1
0 1 6 8 2 4 x1
4 5 6 8 2 4 x1
2 3 6 8 3 4 x2 N]] },
		T4 = { L = 8, text = [[
0 3 1 4 2 4 x1
5 8 1 4 2 4 x1
3 5 1 4 2 4 x2 N
1 7 4 6 2 4 x1
2 6 6 7 2 4 mass]] },
	},
}

-- 2.5 toppers: a = across the gap (0..4), y absolute, d = e (across the cap: -2 outer face, 0 inner face, +3 overhang edge)
FK.TOP = {
	[1] = { TA = [[
1 3 29 34 -1 1 mass
-1 5 34 37 -3 3 leaf
0 4 37 39 -2 2 leaf2]], TB = [[
0 4 29 31 -2 2 leaf
1 3 31 32 -1 1 pop]] },
	[2] = { TA = [[
1 3 29 36 -1 1 leaf
3 5 33 34 -1 1 leaf
4 5 34 36 -1 1 leaf2]], TB = [[
1 3 29 31 -1 1 trim
1 3 31 32 -1 1 pop]] },
	[3] = { TA = [[
1 3 29 36 -1 1 mass
-2 6 36 37 -1 1 leaf
1 3 37 38 -4 4 leaf2]], TB = [[
1 2 29 37 0 1 mass
2 5 34 37 0 1 cloth S]] },
	[4] = { TA = [[
0 4 29 32 -2 2 leaf
1 3 32 35 -1 1 leaf
1 3 35 36 -1 1 leaf2]], TB = [[
1 3 29 34 -1 1 x1
0 1 29 31 -1 1 x2]] },
	[5] = { TA = [[
0 4 29 32 -2 2 mass
1 3 32 37 -1 1 trim
1 3 37 38 -1 1 pop N]], TB = [[
0 4 29 31 -2 2 mass
1 3 31 32 -1 1 x1 N]] },
	[6] = { TA = [[
1 3 29 30 -1 1 mass
1 2 30 38 0 1 mass
1 2 38 39 0 1 pop N]], TB = [[
0 4 29 31 -2 2 mass
1 3 31 32 -1 1 x2 N]] },
}

-- 2.6 hero landmarks. Hero A frame p (along u from the bay centre), y, q (depth into the bay). Hero B: p, y, q (away from the lane).
FK.HEROA = {
	[1] = { kind = "windmill", text = [[
-7 7 0 16 2 14 z.wallA
-6 6 16 30 3 13 z.wallB
-5 5 30 40 4 12 z.wallA
-6 6 40 43 3 13 z.wallTrim
-4 4 43 46 5 11 z.wallTrim
-2 2 46 48 7 9 wallC
-2 2 0 6 1 2 z.wallTrim
-5 -3 22 25 2 3 lamp N
-1 1 35 37 1 4 kerbWhite
-1 1 37 56 1 2 kerbWhite
-1 1 16 35 1 2 kerbWhite
1 20 35 37 1 2 kerbWhite
-20 -1 35 37 1 2 kerbWhite
3 17 37 41 1 2 wallC
-5 -1 39 53 1 2 wallC
-17 -3 32 35 1 2 wallC
1 5 19 33 1 2 wallC]] },
	[2] = { kind = "pyramid", text = [[
-10 10 0 8 1 15 mass
-8 8 8 16 2 14 z.floorA
-6 6 16 24 3 13 mass
-4 4 24 32 4 12 z.floorA
-3 3 32 40 5 11 mass
-2 2 40 48 6 10 z.floorA
-1 1 48 54 7 9 pop
-1 1 54 56 7 9 lamp N
-2 2 0 5 0 1 trim]] },
	[3] = { kind = "ship", text = [[
-9 9 0 4 4 12 mass
-10 10 4 8 3 13 trim
-10 10 8 9 3 4 mass
-10 10 8 9 12 13 mass
-9 -4 8 14 5 11 mass
-10 -3 14 15 4 12 trim
-1 1 8 52 7 9 mass
-8 8 40 41 6 7 trim
-6 6 26 27 6 7 trim
-7 7 34 40 6 7 x1
-7 7 28 34 6 7 pop
-5 5 16 26 6 7 x1
-2 2 52 54 6 10 trim
0 1 54 58 8 9 mass
1 5 55 58 8 9 cloth S]] },
	[4] = { kind = "fort", text = [[
-8 8 0 21 2 14 mass
-9 9 21 23 1 15 leaf2
-6 6 23 38 4 12 z.wallB
-9 -7 23 26 1 3 leaf2
7 9 23 26 1 3 leaf2
-9 -7 23 26 13 15 leaf2
7 9 23 26 13 15 leaf2
-3 3 38 48 5 11 mass
-4 4 48 50 4 12 leaf2
-1 1 50 58 7 9 x1
-2 2 0 7 1 2 trim
-1 1 28 32 3 4 lamp N]] },
	[5] = { kind = "volcano", text = [[
-10 10 0 10 1 15 mass
-8 8 10 20 2 14 z.wallA
-6 6 20 30 3 13 mass
-4 4 30 40 4 12 z.wallA
-3 3 40 46 5 11 mass
-2 2 46 48 6 10 pop N
-1 1 40 46 4 5 pop N
-1 1 30 40 3 4 pop N
-1 1 20 30 2 3 pop N
-1 1 10 20 1 2 pop N
-4 -2 50 52 6 8 x1 N
1 3 53 55 7 9 x1 N
-1 1 56 58 8 10 x1 N]] },
	[6] = { kind = "rocket", text = [[
-8 8 0 2 1 15 mass
-4 4 2 26 4 12 x1
-4 4 26 30 4 12 leaf
-4 4 30 38 4 12 x1
-3 3 38 44 5 11 x1
-2 2 44 50 6 10 leaf
-1 1 50 54 7 9 x1
-7 -4 2 12 7 9 leaf
4 7 2 12 7 9 leaf
-1 1 2 12 1 4 leaf
-1 1 2 12 12 15 leaf
-2 2 32 36 3 4 x2 N
6 8 2 40 10 12 trim
4 6 36 38 10 12 trim
-1 1 56 58 7 9 pop N]] },
}
FK.HEROB = {
	[1] = { kind = "great oak", text = [[
-5 5 -1 40 -5 5 mass
-14 14 40 46 -14 14 leaf
-11 11 46 52 -11 11 leaf2
-8 8 52 58 -8 8 leaf
-4 4 58 62 -4 4 leaf2
-6 -4 48 50 -13 -11 pop
3 5 48 50 -13 -11 pop
-1 1 54 56 -10 -8 pop]] },
	[2] = { kind = "twin obelisks", text = [[
-8 8 -1 34 -6 6 z.wallTrim
-7 -1 34 58 -3 3 mass
-6 -2 58 66 -2 2 z.floorA
-5 -3 66 70 -1 1 pop
2 8 34 50 -3 3 mass
3 7 50 56 -2 2 z.floorA
4 6 56 60 -1 1 pop]] },
	[3] = { kind = "lighthouse", text = [[
-7 7 -1 33 -7 7 z.floorB
-5 5 33 41 -5 5 kerbWhite
-5 5 41 49 -5 5 pop
-5 5 49 57 -5 5 kerbWhite
-7 7 57 59 -7 7 trim
-3 3 59 65 -3 3 lamp N
-4 4 65 67 -4 4 pop
-2 2 67 70 -2 2 pop]] },
	[4] = { kind = "ice spire", text = [[
-8 8 -1 34 -7 7 mass
-6 2 34 50 -5 3 x2
-3 3 50 64 -3 3 x1
-1 1 64 72 -1 1 x1
3 7 34 44 -2 4 x1
-1 1 72 74 -1 1 pop]] },
	[5] = { kind = "forge chimney", text = [[
-8 8 -1 34 -8 8 wallC
-5 5 34 50 -5 5 z.wallB
-4 4 50 62 -4 4 wallC
-5 5 62 64 -5 5 trim
-3 3 64 66 -3 3 pop N
0 3 68 71 -1 2 leaf2
2 6 72 76 0 4 leaf2
-3 0 70 72 -3 0 leaf2]] },
	[6] = { kind = "dish station", text = [[
-7 7 -1 34 -7 7 mass
-2 2 34 48 -2 2 trim
-4 4 48 50 -4 4 x1
-8 8 50 52 -8 8 x1
-10 10 52 54 -10 10 x1
-1 1 54 62 -1 1 trim
-2 2 62 66 -2 2 pop N]] },
}

-- 4.2 niche items (a, y, d 1..2) and the shell (back, jambs, arch)
FK.NICHE_SHELL = [[
1 7 2 14 0 1 z.wallTrim
0 1 2 14 0 2 wallC
7 8 2 14 0 2 wallC
0 8 14 16 0 2 wallC]]
FK.NICHE_ITEM = {
	[1] = "3 5 2 4 1 2 trim\n3 4 4 6 1 2 pop",
	[2] = "3 5 2 5 1 2 trim\n3 5 5 6 1 2 pop",
	[3] = "3 5 2 3 1 2 trim\n3 5 3 6 1 2 lamp N",
	[4] = "3 5 2 3 1 2 mass\n3 5 3 6 1 2 lamp N",
	[5] = "3 5 2 4 1 2 x2\n3 4 4 5 1 2 pop N",
	[6] = "3 5 2 3 1 2 mass\n3 5 5 7 1 2 pop N",
}
-- 4.3 hangers (a 0..4 across the slot, d 1..2)
FK.HANGER = {
	[1] = [[
1 3 14 26 1 2 leaf
0 1 19 23 1 2 leaf2
3 4 16 20 1 2 leaf2
1 2 13 14 1 2 pop]],
	[2] = [[
0 4 24 25 1 2 trim
0 4 20 24 1 2 pop
0 4 17 20 1 2 x1
0 4 13 17 1 2 pop]],
	[3] = [[
0 4 25 26 1 2 x2
0 1 22 25 1 2 pop
2 3 20 25 1 2 x1
3 4 23 25 1 2 pop]],
	[4] = [[
0 1 20 26 1 2 x1
1 3 16 26 1 2 x2
3 4 22 26 1 2 x1
1 2 13 16 1 2 x1]],
	[5] = [[
1 3 16 26 1 2 pop N
1 2 13 16 1 2 pop N
0 1 22 26 1 2 trim
3 4 20 26 1 2 trim]],
	[6] = [[
0 1 14 26 1 2 trim
1 2 14 26 1 2 x2 N
2 4 14 26 1 2 trim
0 4 13 14 1 2 mass]],
}
-- 4.4 tower crowns: s, y relative to the tower top, t (the three parts of one tower)
FK.CROWN = {
	[1] = [[
2 6 0 3 2 6 leaf
3 5 3 5 3 5 leaf2
3 5 5 6 3 5 pop]],
	[2] = [[
2 6 0 2 2 6 mass
3 5 2 5 3 5 z.floorA
3 5 5 7 3 5 pop]],
	[3] = [[
3 5 0 10 3 5 mass
2 6 10 11 2 6 trim
5 8 7 10 3 4 cloth S]],
	[4] = [[
2 4 0 8 2 4 x1
4 6 0 5 3 5 x2
2 4 0 3 4 6 x2]],
	[5] = [[
2 6 0 3 2 6 mass
3 5 3 7 3 5 trim
3 5 7 9 3 5 pop N]],
	[6] = [[
3 5 0 2 3 5 mass
3 4 2 10 3 4 mass
3 5 10 12 3 5 pop N]],
}
-- 3.4 scatter plates colours (A, B)
FK.SCATTER = {
	[1] = { "pop", "x2" }, [2] = { "floorC", "pop" }, [3] = { "x1", "pop" }, [4] = { "x1", "x2", notrans = true },
	[5] = { "trim", "pop", bN = true }, [6] = { "floorC", "pop", bN = true },
}

-- ---------------------------------------------------------------------------------------------------- parse / map / plan
local parsed = {}
function FK.parse(text)
	if parsed[text] then return parsed[text] end
	local out = {}
	for line in text:gmatch("[^\n]+") do
		local toks = {}
		for t in line:gmatch("%S+") do toks[#toks + 1] = t end
		if #toks >= 7 and tonumber(toks[1]) then
			local r = { a0 = tonumber(toks[1]), a1 = tonumber(toks[2]), y0 = tonumber(toks[3]), y1 = tonumber(toks[4]), d0 = tonumber(toks[5]), d1 = tonumber(toks[6]), col = toks[7] }
			for i = 8, #toks do
				local f = toks[i]
				if f == "N" then r.N = true elseif f == "S" then r.S = true elseif f == "R" then r.R = true elseif f == "C" then r.C = true end
			end
			out[#out + 1] = r
		end
	end
	parsed[text] = out
	return out
end

function FK.wallMap(axis, f, sgn, aoff, dy)
	return function(r)
		local p0, p1 = f + sgn * r.d0, f + sgn * r.d1
		if p0 > p1 then p0, p1 = p1, p0 end
		local a0, a1 = aoff + r.a0, aoff + r.a1
		local y0, y1 = r.y0 + (dy or 0), r.y1 + (dy or 0)
		if axis == "z" then return p0, p1, y0, y1, a0, a1 end
		return a0, a1, y0, y1, p0, p1
	end
end

-- pilaster positions of a decorated run (WallKit's rule: p = 22 + 48 m, whole pilaster inside the run)
function FK.pilasters(a0, a1)
	local out = {}
	for m = math.ceil((a0 - 22) / 48), math.floor((a1 - 4 - 22) / 48) do
		local p = 22 + 48 * m
		if p >= a0 and p + 4 <= a1 then out[#out + 1] = p end
	end
	return out
end

-- 2.4: slots along one wall. centres[i] with order[i]; Lof[id] = the recipe's length. Returns { {id, u0, slot} }, stats
function FK.plan(g, centres, order, Lof, bayHere, avoid)
	local placed, st = {}, { slots = #centres, placed = 0, moved = 0, dropped = 0, dropBay = 0, dropPil = 0, dropEnd = 0, dropGap = 0, dropNiche = 0 }
	local pils = FK.pilasters(g + 33, g + 195)
	local function start(i) return centres[i] - math.floor(Lof[order[i]] / 2) end
	for i, c in ipairs(centres) do
		local id = order[i]
		local len = Lof[id]
		local s = start(i)
		local drop
		local function bayHit(u0) return bayHere and u0 < 129 and u0 + len > 101 end
		if bayHit(s) then
			drop = "dropBay"
		else
			for _, p in ipairs(pils) do
				if g + s < p + 4 and g + s + len > p then
					if id == "S5" then drop = "dropPil"
					else
						local shift = p + 5 - (g + s)
						if shift > 4 then drop = "dropPil" else s += shift; st.moved += 1 end
					end
					break
				end
			end
			if not drop and bayHit(s) then drop = "dropBay" end
			if not drop and s + len > 196 then drop = "dropEnd" end
			if not drop then for _, av in ipairs(avoid or {}) do if s < av[2] and s + len > av[1] then drop = "dropNiche" end end end
			if not drop and centres[i + 1] and s + len + 1 > start(i + 1) then drop = "dropGap" end
		end
		if drop then st.dropped += 1; st[drop] += 1 else placed[#placed + 1] = { id = id, u0 = s, slot = i }; st.placed += 1 end
	end
	return placed, st
end

-- spec 2.1: at most this many Neon parts a zone (BuildZones trims the extras after the fill; M5 G3, TEAM CALL M5-G3-a)
FK.NEON_CAP = 40

-- ---------------------------------------------------------------------------------------------------- the kit
function FK.new(o)
	local K, P, C, fill, StudLook, CS = o.K, o.P, o.C, o.fill, o.StudLook, o.CollectionService
	local F = { stats = {}, K = K }
	local missing = {}
	local function resolve(zn, name)
		if name:sub(1, 2) == "z." then
			local v = P.zone[zn][name:sub(3)]
			if v == nil then error("FillKit: no zone colour " .. name .. " for zone " .. zn, 0) end
			return v
		end
		if name:sub(1, 7) == "shared." then
			local v = fill.shared[name:sub(8)]
			if v == nil then error("FillKit: no shared colour " .. name, 0) end
			return v
		end
		local Z = fill.zones[zn]
		if Z[name] ~= nil and name ~= "t" and name ~= "neon" then return Z[name], Z.t and Z.t[name], Z.neon and Z.neon[name] end
		if C[name] ~= nil then return C[name] end
		error("FillKit: unknown colour " .. name, 0)
	end
	F.colour = resolve

	-- one world box. flags: N neon, R neon-by-role, shadow (keeps CastShadow), collide, sway, notrans, trans (override), tag, invisible/blocker (K.mk)
	function F.box(parent, name, X0, X1, Y0, Y1, Z0, Z1, spec, zn, fl)
		fl = fl or {}
		local col, tr, roleNeon = resolve(zn, spec)
		local mo = { noshadow = not fl.shadow }
		if fl.N or (fl.R and roleNeon) then mo.stud = { neon = true } end
		local p = K.mk(parent, name, X0, Z0, X1, Z1, Y0, Y1 - Y0, col, mo)
		local t = fl.trans or ((not fl.notrans) and tr or nil)
		if t then p.Transparency = t end
		if not fl.collide then
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
		end
		if fl.sway then
			CS:AddTag(p, "HFB_Sway")
			p:SetAttribute("Hinge", Vector3.new(p.Position.X, p.Position.Y + p.Size.Y / 2, p.Position.Z))
			p:SetAttribute("Axis", (p.Size.X > p.Size.Z) and Vector3.new(1, 0, 0) or Vector3.new(0, 0, 1))
		end
		if fl.tag then CS:AddTag(p, fl.tag) end
		return p
	end

	-- a recipe text through a mapper. fl as F.box; per-line flags: S (sway, no collision), C (collision), N, R
	function F.place(parent, prefix, text, zn, mapper, fl)
		fl = fl or {}
		local n = 0
		for i, r in ipairs(FK.parse(text)) do
			local X0, X1, Y0, Y1, Z0, Z1 = mapper(r)
			local f2 = {}
			for k, v in pairs(fl) do f2[k] = v end
			if r.N then f2.N = true end
			if r.R then f2.R = true end
			if r.S then f2.sway = true; f2.collide = false elseif r.C then f2.collide = true end
			F.box(parent, ("%s_%d"):format(prefix, i), X0, X1, Y0, Y1, Z0, Z1, r.col, zn, f2)
			n += 1
		end
		return n
	end
	return F
end

return FK
