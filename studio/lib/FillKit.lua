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
-- triangles of one piece as modelled (KIT-1b report, verification/m6-kit1b-meshes.md): the budgets are read against these, not the spec's caps
FK.KIT_TRIS = { Blob_A = 294, Blob_B = 294, Cone_Tier = 540, Frond_Fan = 608, Trunk_Curve = 392, Tuft = 128, Flower_Heads = 290, Cactus = 519, Dead_Tree = 519,
	Vine_Hang = 522, Rock_A = 130, Rock_B = 190, Crystal = 90, Hill_Mound = 519, Mountain_Flat = 574, Arch = 256, Bunting_Run = 218, Rope_Swag = 400,
	Cloth_Banner = 108, Awning_Round = 840, Tyre = 224, Boat = 240, Skull_Panel = 136, Critter_Bird = 186, Critter_Butterfly = 134, Critter_Crab = 356, Critter_Fish = 148 }
function FK.new(o)
	local K, P, C, fill, StudLook, CS = o.K, o.P, o.C, o.fill, o.StudLook, o.CollectionService
	local F = { stats = {}, K = K }
	local missing = {}
	local function resolve(zn, name)
		if typeof(name) == "Color3" then return name end -- a colour already read from the skin (water, for one)
		if name:sub(1, 11) == "kit.shared." then -- M6: Dressing.kit.shared (dirtPath, lily, rope, tyre, bird, birdDark, band2, band3, band3b, cloud)
			local v = o.kit and o.kit.shared and o.kit.shared[name:sub(12)]
			if v == nil then error("FillKit: no kit.shared colour " .. name, 0) end
			return v
		end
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
		if fl.N or (fl.R and roleNeon) then mo.stud = { neon = true } elseif fl.smooth then mo.stud = { smooth = true } end -- smooth: flat ground plates (M6 N-4)
		local p = K.mk(parent, name, X0, Z0, X1, Z1, Y0, Y1 - Y0, col, mo)
		if fl.smooth then p:SetAttribute("HFB_Smooth", true) end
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
	-- ======================================================================================================== M6 kit helpers (m6-map-build-spec.md 2.3)
	-- F.mesh / F.round / F.light / F.bunting / F.awning / F.plate: the zone builders reuse these (names fixed by the spec). Nothing here sets a MeshId:
	-- a piece is cloned from ServerStorage.KitScratch (template name = piece name) and its MeshId must contain the skin's kit.meshes id.
	local ServerStorage = game:GetService("ServerStorage")
	local ks = { inst = 0, tris = 0, neon = 0, lights = 0, byPiece = {}, tags = {}, plates = {} }
	F.kitStats = ks
	local function tagIt(p, tag, attrs)
		CS:AddTag(p, tag)
		for k, v in pairs(attrs or {}) do p:SetAttribute(k, v) end
		ks.tags[tag] = (ks.tags[tag] or 0) + 1
	end
	F.tagIt = tagIt
	local tpl = {}
	local function template(piece)
		if tpl[piece] then return tpl[piece] end
		local scratch = ServerStorage:FindFirstChild("KitScratch")
		local t = scratch and scratch:FindFirstChild(piece)
		if t and t:IsA("Model") then t = t:FindFirstChild(piece, true) end -- the importer wraps each piece in a Model of the same name (measured 2026-11-30)
		if not (t and t:IsA("MeshPart")) then error("KIT MISSING " .. piece .. " (no MeshPart ServerStorage.KitScratch." .. piece .. ")", 0) end
		local want = o.kit and o.kit.meshes and o.kit.meshes[piece]
		if want and want ~= 0 and not tostring(t.MeshId):find(tostring(want), 1, true) then
			error(("KIT ID MISMATCH %s: template MeshId %s, skin kit.meshes %s"):format(piece, tostring(t.MeshId), tostring(want)), 0)
		end
		tpl[piece] = t
		return t
	end
	-- the sway attribute set of the tag contract (m6-amb1-ambient.md): hinge (world), unit axis, degrees, seconds
	function F.sway(hinge, axis, deg, period) return { tag = "HFB_AmbSway", attrs = { Hinge = hinge, Axis = axis, Deg = deg or 5, Period = period or 2.4 } } end
	function F.path(path, home, radius, speed, pause, span)
		return { tag = "HFB_AmbPath", attrs = { Path = path, Home = home, Radius = radius, Speed = speed, Pause = pause, Span = span } }
	end

	-- flags: N neon, R neon-by-role, T transparency, collide (Box fidelity), shadow, double (DoubleSided), hang (Ybase is the TOP), cy (centre Y override),
	-- rot (extra CFrame turn), cframe (replaces the whole orientation, position and all), amb = { tag, attrs }
	function F.mesh(parent, name, piece, X, Ybase, Z, sx, sy, sz, yawDeg, colourName, zn, fl)
		fl = fl or {}
		local p = template(piece):Clone()
		p.Name = name
		p.Size = Vector3.new(sx, sy, sz)
		local cy = fl.hang and (Ybase - sy / 2) or (Ybase - 0.3 + sy / 2) -- standing pieces sink 0.3 into what they stand on
		if fl.cy then cy = fl.cy end
		local cf = CFrame.new(X, cy, Z) * CFrame.Angles(0, math.rad(yawDeg or 0), 0)
		if fl.rot then cf = cf * fl.rot end
		if fl.cframe then cf = fl.cframe end -- a full CFrame (the plot swing's tyre stands on edge in a plot's own frame)
		p.CFrame = cf
		local col, tr, roleNeon = resolve(zn, colourName)
		p.Color = col
		local neon = fl.N or (fl.R and roleNeon)
		-- (M6-HP-1: the stepped hills are no longer meshes; F.stepHill / F.stepMound below build them from studded Block Parts)
		StudLook.apply(p, neon and { neon = true } or { smooth = true })
		if neon then ks.neon += 1 end
		local t = fl.T or tr
		if t then p.Transparency = t end
		p.Anchored = true
		p.CanCollide = fl.collide == true
		p.CanQuery = fl.collide == true
		p.CanTouch = false
		p.CastShadow = fl.shadow == true
		if fl.collide then pcall(function() p.CollisionFidelity = Enum.CollisionFidelity.Box end) end
		if fl.double then pcall(function() p.DoubleSided = true end) end
		p:SetAttribute("HFB_Kit", true)
		p:SetAttribute("KitPiece", piece)
		if fl.amb then tagIt(p, fl.amb.tag, fl.amb.attrs) end
		p.Parent = parent
		K.count += 1
		ks.inst += 1
		ks.byPiece[piece] = (ks.byPiece[piece] or 0) + 1
		ks.tris += FK.KIT_TRIS[piece] or 0
		return p
	end

	-- a Cylinder or Ball Part. Ball: sx = diameter. Cylinder: sx = LENGTH along its axis, sy = diameter. Y0 is the bottom of the finished shape.
	-- flags: axis "x"|"y"|"z" (default y), smooth, N, collide, shadow, amb
	function F.round(parent, name, shape, X, Y0, Z, sx, sy, sz, colourName, zn, fl)
		fl = fl or {}
		local p = Instance.new("Part")
		p.Name = name
		local axis = fl.axis or "y"
		local ext
		if shape == "Ball" then
			p.Shape = Enum.PartType.Ball
			p.Size = Vector3.new(sx, sx, sx)
			ext = Vector3.new(sx, sx, sx)
		else
			p.Shape = Enum.PartType.Cylinder
			p.Size = Vector3.new(sx, sy, sy)
			ext = (axis == "x") and Vector3.new(sx, sy, sy) or ((axis == "y") and Vector3.new(sy, sx, sy) or Vector3.new(sy, sy, sx))
		end
		local cf = CFrame.new(X, Y0 + ext.Y / 2, Z)
		if shape ~= "Ball" then
			if axis == "y" then cf = cf * CFrame.Angles(0, 0, math.pi / 2) elseif axis == "z" then cf = cf * CFrame.Angles(0, math.pi / 2, 0) end
		end
		p.CFrame = cf
		local col, tr, roleNeon = resolve(zn, colourName)
		p.Color = col
		local neon = fl.N or (fl.R and roleNeon)
		if neon then StudLook.apply(p, { neon = true }); ks.neon += 1
		elseif fl.smooth then StudLook.apply(p, { smooth = true }); p:SetAttribute("HFB_Smooth", true)
		else StudLook.apply(p) end
		local t = fl.T or tr
		if t then p.Transparency = t end
		p.Anchored = true
		p.CanCollide = fl.collide == true
		p.CanQuery = fl.collide == true
		p.CanTouch = false
		p.CastShadow = fl.shadow == true
		if fl.amb then tagIt(p, fl.amb.tag, fl.amb.attrs) end
		p.Parent = parent
		K.count += 1
		return p
	end

	-- a flat disc plate (N-4 water / dirt, N-7 lily pad): thickness, diameter, bottom Y. Smooth, no collision, recorded for KITFLAT.
	function F.disc(parent, name, X, Z, diameter, y0, thick, colourName, zn, fl)
		fl = fl or {}
		fl.smooth = true
		local p = F.round(parent, name, "Cylinder", X, y0, Z, thick, diameter, diameter, colourName, zn, fl)
		table.insert(ks.plates, { x0 = X - diameter / 2, x1 = X + diameter / 2, z0 = Z - diameter / 2, z1 = Z + diameter / 2, y0 = y0, y1 = y0 + thick, name = name, disc = true })
		return p
	end
	-- a flat rectangular plate 0.2 thick lying at Y 0..0.2 (smooth, no collision)
	function F.plate(parent, name, X0, X1, Z0, Z1, colourName, zn, fl)
		fl = fl or {}
		fl.smooth = true
		local p = F.box(parent, name, X0, X1, 0, 0.2, Z0, Z1, colourName, zn, fl)
		table.insert(ks.plates, { x0 = X0, x1 = X1, z0 = Z0, z1 = Z1, y0 = 0, y1 = 0.2, name = name })
		return p
	end
	-- KITFLAT: no two flat plates (same Y band) overlap in area. Returns pairs (a list) and the number of plates
	function F.kitFlat()
		local bad = {}
		for i = 1, #ks.plates do
			for j = i + 1, #ks.plates do
				local a, b = ks.plates[i], ks.plates[j]
				if a.y0 < b.y1 and b.y0 < a.y1 then
					local ox = math.min(a.x1, b.x1) - math.max(a.x0, b.x0)
					local oz = math.min(a.z1, b.z1) - math.max(a.z0, b.z0)
					if ox > 0.01 and oz > 0.01 then table.insert(bad, a.name .. " <-> " .. b.name) end
				end
			end
		end
		return bad, #ks.plates
	end

	-- a PointLight under `part`, BUILT OFF (m6 spec 2.6): range 12, brightness 0.8, no shadows; the part is tagged HFB_AmbLight
	function F.light(part, colourName, zn, range)
		local l = Instance.new("PointLight")
		l.Name = "Light"
		l.Range = range or 12
		l.Brightness = 0.8
		l.Shadows = false
		l.Color = (resolve(zn, colourName))
		l.Enabled = false
		l.Parent = part
		tagIt(part, "HFB_AmbLight")
		ks.lights += 1
		return l
	end

	-- N-6 two-colour bunting: two Bunting_Run at one place, the second turned 180 about Y and 0.3 lower. cx, cz = the middle; ytop = the rope ends
	function F.bunting(parent, name, cx, ytop, cz, len, alongZ, colA, colB, zn)
		local yaw = alongZ and 90 or 0
		local axisV = alongZ and Vector3.new(0, 0, 1) or Vector3.new(1, 0, 0)
		local function one(suffix, y, turn, col)
			return F.mesh(parent, name .. suffix, "Bunting_Run", cx, y, cz, len, 3, 0.4, yaw + turn, col, zn,
				{ hang = true, double = true, amb = F.sway(Vector3.new(cx, y, cz), axisV, 5, 2.4) })
		end
		return one("_A", ytop, 0, colA), one("_B", ytop - 0.3, 180, colB)
	end
	-- N-5 striped awning: two Awning_Round at one place, the second shifted by one slat (size X / 12) along the width, in the second colour
	function F.awning(parent, name, cx, ybase, cz, sx, sy, sz, yaw, colA, colB, zn)
		local sh = CFrame.Angles(0, math.rad(yaw), 0) * Vector3.new(sx / 12, 0, 0)
		local a = F.mesh(parent, name .. "_A", "Awning_Round", cx, ybase, cz, sx, sy, sz, yaw, colA, zn)
		local b = F.mesh(parent, name .. "_B", "Awning_Round", cx + sh.X, ybase, cz + sh.Z, sx, sy, sz, yaw, colB, zn)
		return a, b
	end

	-- ======================================================================================================== M6-HP: stepped hills from studded Parts
	-- TEAM CALL M6-HP-1 (builder-m6hills, 2026-11-30; the manager: "it's using the wrong stud type for the hills"): the background hills, the wall-top mounds and
	-- the zone 2 dunes are stacked Block Parts made through F.box, so they carry the walls' own stud (StudLook: Plastic, legacy Studs on the top and the four
	-- sides, as a wall block). One hill = a Folder named as the mesh was (Hill3, Mid2, Hill2L, Mound4, Dune1), attribute HFB_StepHill = its family, holding
	-- <name>_T1 .. _Tn bottom to top (attribute HFB_HillTier). The top tier is centred on the box, at the box top (Ybase + sy), and carries HFB_HillTop: props
	-- stand there. Every X / Z edge is a whole world stud, so no top face shows a cut stud. Nothing collides, answers a ray, touches or casts a shadow.
	-- Before a tier is placed its faces are tested against the visible axis-aligned Block parts already standing there (WallKit.zfight's rule, 0.1 studs): a
	-- face that would lie in another part's plane, same facing, makes the tier slide 0.5 away from it (X / Z; the size stays whole studs) or moves 0.5 (a bottom down, a top
	-- tier's top up; a middle top down). F.hillStats.nudges
	-- lists each move. Tier counts are the caller's (opts.tiers): the loaded-part budget of 6,000 per zone sets them (team/verification/m6-hills-parts.md).
	local hs = { hills = 0, parts = 0, byFamily = {}, partsByFamily = {}, nudged = 0, nudges = {} }
	F.hillStats = hs
	local function even(x) return 2 * math.ceil(x / 2 - 1e-6) end
	local function r2(v) return math.floor(v * 2 + 0.5) / 2 end
	-- a local rectangle (u along the piece's X, w along its Z, round 0) turned by a yaw that is a multiple of 90, as world X0, X1, Z0, Z1 round cx, cz
	local function worldRect(cx, cz, yaw, u0, u1, w0, w1)
		local cf = CFrame.Angles(0, math.rad(yaw or 0), 0)
		local a, b = cf * Vector3.new(u0, 0, w0), cf * Vector3.new(u1, 0, w1)
		return r2(cx + math.min(a.X, b.X)), r2(cx + math.max(a.X, b.X)), r2(cz + math.min(a.Z, b.Z)), r2(cz + math.max(a.Z, b.Z))
	end
	-- the visible axis-aligned Block parts whose box comes within 1 stud of lo..hi (WallKit.zfight's filter)
	local function boxesNear(lo, hi)
		local out = {}
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("Part") and d.Shape == Enum.PartType.Block and d.Transparency < 1 then
				local p, s = d.Position, d.Size
				local r = math.max(s.X, s.Y, s.Z)
				if p.X + r > lo[1] - 1 and p.X - r < hi[1] + 1 and p.Y + r > lo[2] - 1 and p.Y - r < hi[2] + 1 and p.Z + r > lo[3] - 1 and p.Z - r < hi[3] + 1 then
					local cf = d.CFrame
					local ax, ok = {}, true
					for i, v in ipairs({ cf.RightVector, cf.UpVector, cf.LookVector }) do
						local k
						for a, c in ipairs({ v.X, v.Y, v.Z }) do if math.abs(math.abs(c) - 1) < 1e-3 then k = a end end
						if not k then ok = false break end
						ax[i] = k
					end
					if ok then
						local sz = {}
						sz[ax[1]] = s.X; sz[ax[2]] = s.Y; sz[ax[3]] = s.Z
						local pos = { p.X, p.Y, p.Z }
						local blo, bhi = {}, {}
						for a = 1, 3 do blo[a] = pos[a] - sz[a] / 2; bhi[a] = pos[a] + sz[a] / 2 end
						table.insert(out, { part = d, lo = blo, hi = bhi })
					end
				end
			end
		end
		return out
	end
	local AX = { "X", "Y", "Z" }
	-- move b's faces off every same-facing plane of `list` they would share (overlapping in the other two axes). fixBottom: the bottom sits on the tier below
	local function clearBox(b, list, isTop, fixBottom, who)
		for _ = 1, 4 do
			local moved = false
			for _, A in ipairs(list) do
				local near = true
				for a = 1, 3 do if A.lo[a] > b.hi[a] + 0.1 or b.lo[a] > A.hi[a] + 0.1 then near = false break end end
				if near then
					for a = 1, 3 do
						local o1, o2 = a % 3 + 1, (a + 1) % 3 + 1
						local ov1 = math.min(A.hi[o1], b.hi[o1]) - math.max(A.lo[o1], b.lo[o1])
						local ov2 = math.min(A.hi[o2], b.hi[o2]) - math.max(A.lo[o2], b.lo[o2])
						if ov1 > 0.01 and ov2 > 0.01 then
							-- X / Z: the whole tier slides 0.5 away from the shared plane (its size stays whole studs); Y: the bottom sinks 0.5, a top rises 0.5
							if math.abs(A.lo[a] - b.lo[a]) < 0.1 and not (a == 2 and fixBottom) then
								if a == 2 then b.lo[2] -= 0.5 else b.lo[a] += 0.5; b.hi[a] += 0.5 end
								moved = true
								table.insert(hs.nudges, ("%s -%s off %s"):format(who, AX[a], A.part:GetFullName()))
							end
							if math.abs(A.hi[a] - b.hi[a]) < 0.1 then
								if a == 2 then b.hi[2] += (isTop and 0.5 or -0.5) else b.lo[a] -= 0.5; b.hi[a] -= 0.5 end
								moved = true
								table.insert(hs.nudges, ("%s +%s off %s"):format(who, AX[a], A.part:GetFullName()))
							end
						end
					end
				end
			end
			if not moved then break end
			hs.nudged += 1
		end
		return b
	end
	-- tiers = { { lo = {x, y, z}, hi = {x, y, z} }, ... } bottom to top, in world studs; builds the folder
	local function buildTiers(parent, name, family, tiers, colourName, zn, fl)
		local folder = Instance.new("Folder")
		folder.Name = name
		folder:SetAttribute("HFB_StepHill", family)
		folder:SetAttribute("Tiers", #tiers)
		folder.Parent = parent
		local lo, hi = { 1e9, 1e9, 1e9 }, { -1e9, -1e9, -1e9 }
		for _, t in ipairs(tiers) do for a = 1, 3 do lo[a] = math.min(lo[a], t.lo[a]); hi[a] = math.max(hi[a], t.hi[a]) end end
		local list = boxesNear(lo, hi)
		local prev
		for k, t in ipairs(tiers) do
			local b = { lo = { t.lo[1], t.lo[2], t.lo[3] }, hi = { t.hi[1], t.hi[2], t.hi[3] } }
			if prev then
				b.lo[2] = prev.hi[2]
				for a = 1, 3, 2 do b.lo[a] = math.max(b.lo[a], prev.lo[a]); b.hi[a] = math.min(b.hi[a], prev.hi[a]) end -- never overhangs the tier below
			end
			clearBox(b, list, k == #tiers, prev ~= nil, name .. "_T" .. k)
			if prev then for a = 1, 3, 2 do b.lo[a] = math.max(b.lo[a], prev.lo[a]); b.hi[a] = math.min(b.hi[a], prev.hi[a]) end end
			local p = F.box(folder, name .. "_T" .. k, b.lo[1], b.hi[1], b.lo[2], b.hi[2], b.lo[3], b.hi[3], colourName, zn, fl or {})
			p:SetAttribute("HFB_HillTier", k)
			if k == #tiers then p:SetAttribute("HFB_HillTop", true) end
			prev = b
		end
		hs.hills += 1
		hs.parts += #tiers
		hs.byFamily[family] = (hs.byFamily[family] or 0) + 1
		hs.partsByFamily[family] = (hs.partsByFamily[family] or 0) + #tiers
		return folder
	end
	local function seedOf(name, cx, cz)
		local s = math.floor(cx) * 7 + math.floor(cz) * 13
		for i = 1, #name do s += name:byte(i) * i end
		return math.abs(s)
	end
	-- insets of a rectangle's four sides (u-, u+, w-, w+) as fractions of the margins m1 (u) / m2 (w), the pattern turned by the seed: one side stays flush
	local function insets(m1, m2, seed, pat)
		local out = {}
		for i = 1, 4 do out[i] = math.floor(((i <= 2) and m1 or m2) * pat[((i + seed) % 4) + 1]) end
		return out
	end

	-- F.stepHill: one hill inside the box the Hill_Step mesh had (centre cx, cz; Ybase .. Ybase + sy; local sx x sz turned by yawDeg, a multiple of 90).
	-- opts: tiers (2 or 3), vis (the Y below which no camera sees it: the zone wall or hub wall top seen from the floor; nothing under it is stepped),
	-- top = { fu, fw } (the top tier's share of each side, default 0.6: >= 36% of the footprint), family (for the counts), fl (F.box flags)
	-- 3 tiers: the base (the whole footprint, Ybase .. y1), a middle tier flush with the base on one side and set in on the others (by the seed), the top.
	-- 2 tiers: the base set in on two sides, then the top. The middle heights split what shows above `vis` at about a third and two thirds (+-1 by the seed).
	function F.stepHill(parent, name, cx, ybase, cz, sx, sy, sz, yawDeg, colourName, zn, opts)
		opts = opts or {}
		local n = opts.tiers or 3
		local H = ybase + sy
		local seed = seedOf(name, cx, cz)
		local vis = math.max(ybase + 3, math.min(opts.vis or (ybase + 0.4 * sy), H - 4 * n))
		local tf = opts.top or { 0.6, 0.6 }
		local tw, td = even(sx * tf[1]), even(sz * tf[2])
		local mu, mw = (sx - tw) / 2, (sz - td) / 2
		local frac = (n >= 3) and { 0.32, 0.66 } or { 0.5 }
		local ys = { [0] = ybase }
		for k = 1, n - 1 do
			ys[k] = math.floor(vis + (H - vis) * frac[k] + 0.5) + ((seed // (3 * k)) % 3) - 1
			ys[k] = math.max(ys[k], ys[k - 1] + 3)
		end
		ys[n] = H
		for k = n - 1, 1, -1 do ys[k] = math.min(ys[k], ys[k + 1] - 3) end
		local rects = {}
		local function inset(r) return { -sx / 2 + r[1], sx / 2 - r[2], -sz / 2 + r[3], sz / 2 - r[4] } end
		if n >= 3 then
			rects[1] = inset({ 0, 0, 0, 0 })
			rects[2] = inset(insets(mu, mw, seed, { 0, 0.3, 0.8, 0.55 }))
		else
			rects[1] = inset(insets(mu, mw, seed, { 0, 0.45, 0, 0.3 }))
		end
		rects[n] = { -tw / 2, tw / 2, -td / 2, td / 2 }
		local tiers = {}
		for k = 1, n do
			local r = rects[k]
			local X0, X1, Z0, Z1 = worldRect(cx, cz, yawDeg, r[1], r[2], r[3], r[4])
			X0, X1, Z0, Z1 = math.ceil(X0 - 1e-6), math.floor(X1 + 1e-6), math.ceil(Z0 - 1e-6), math.floor(Z1 + 1e-6)
			tiers[k] = { lo = { X0, ys[k - 1], Z0 }, hi = { X1, ys[k], Z1 } }
		end
		return buildTiers(parent, name, opts.family or "hill", tiers, colourName, zn, opts.fl)
	end

	-- F.stepMound: the wall-top mounds (12 x 3.5 x 6 on a cap, Ybase 0.5 under the cap top) and the zone 2 dunes (14 x 2.5 x 5 on the floor), same call as the mesh.
	-- 2 tiers (a mound): T1 the long side less 1 stud each end, the short side 1 over each edge, Ybase .. +2; T2 4 long (the gap between two merlons), the short
	-- side less 1 each edge, +2 .. +4. opts.single = "lump" (one block: T1's footprint, Ybase .. +4) or "dune" (one block: the nominal footprint, 0.5 into the
	-- ground, to Ybase + sy). Edges snap inward to whole studs (a cap centred on a half stud gives an odd width).
	function F.stepMound(parent, name, cx, ybase, cz, sx, sy, sz, yawDeg, colourName, zn, opts)
		opts = opts or {}
		local X0, X1, Z0, Z1 = worldRect(cx, cz, yawDeg, -sx / 2, sx / 2, -sz / 2, sz / 2)
		local alongX = (X1 - X0) >= (Z1 - Z0)
		local L, S = math.max(X1 - X0, Z1 - Z0), math.min(X1 - X0, Z1 - Z0)
		local cl, cs = alongX and cx or cz, alongX and cz or cx
		local function span(c, half) return { math.ceil(c - half - 1e-6), math.floor(c + half + 1e-6) } end
		local spec
		if opts.single == "dune" then
			spec = { { span(cl, L / 2), span(cs, S / 2), ybase - 0.5, ybase + sy } }
		elseif opts.single == "lump" then
			spec = { { span(cl, L / 2 - 1), span(cs, S / 2 + 1), ybase, ybase + 4 } }
		else
			spec = { { span(cl, L / 2 - 1), span(cs, S / 2 + 1), ybase, ybase + 2 }, { span(cl, 2), span(cs, S / 2 - 1), ybase + 2, ybase + 4 } }
		end
		local tiers = {}
		for k, s in ipairs(spec) do
			local xs, zs = alongX and s[1] or s[2], alongX and s[2] or s[1]
			tiers[k] = { lo = { xs[1], s[3], zs[1] }, hi = { xs[2], s[4], zs[2] } }
		end
		return buildTiers(parent, name, opts.family or ((opts.single == "dune") and "dune" or "mound"), tiers, colourName, zn, opts.fl)
	end
	return F
end

return FK
