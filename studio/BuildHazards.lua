if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
workspace:SetAttribute("LiveWorldMode", "hide"); require(game.ServerStorage.DevSync:Clone()).run("LiveWorld.lua") -- REL75-WORLD-1: start from the built state (every flag world back in ServerStorage)
-- M2-11 (scripter-hazardsbase): the hazards of zones 2..6 and the base's spots 11..17. M3-18 (builder-closeA, 2026-11-28): the six hazards are
-- restyled to the style guide (the Rolling Log is a voxel log of 21 parts, each hazard has a striped Track_<n> Model beside it, colours from
-- Skins Dressing.hazards); the hit shapes, names, tags, attributes and the parts the client poses are unchanged. Run AFTER BuildSlice.lua and BuildStrip.lua (BuildSlice wipes Plots and Zones; run this again after
-- it). Idempotent: removes what it made (attribute BuiltBy = "BuildHazards") and rebuilds.
--   require(game.ServerStorage.DevSync:Clone()).run("BuildHazards.lua")
-- Hazards: zone n's throat is Z0 .. Z0 + 30 with Z0 = 236 + 120 (n - 1) (the strip, verification/m2-10b-six-zones.md); the
-- pads start 40 in, so the throat is clear. Each model Workspace.Zones.Z<n>.Hazard_<n> carries tag HFB_Hazard, HazardId n,
-- and TrackHome = CFrame at the lane centre line (X 206), the lane top (Y 0.2), the throat's middle (Z0 + 15), not turned
-- (across = world X). Its parts are the pose at t = 0 from Shared/Hazards.volumes, never colliding, never queried or
-- touched: the server's hit test is the only rule; the client (M2-12) animates them from the same functions.
-- Zone 1 keeps BuildSlice's Rolling Log (HazardId 1).
-- Spots 11..17 (base-layout plot plan items 11 to 13): 11 = left y 68, 12 = right y 68, 13 / 14 / 15 = back row x 21 /
-- 11 / 31, 16 / 17 = back corners x 1 / 41, all y 82..90; cash pads: 11 left x 10..13, 12 right x 37..40 (y 68..76);
-- back row 8 x 3 at y 78..81 under each back spot. Placed in each plot's own frame (from Spot_1, Spot_2, Spot_9).
-- Attributes SpotIndex, SpotKind ("rebirth" | "extra"); tags HFB_Spot, HFB_CashPad. The server sets Unlocked and Glow;
-- the client draws ghosts (11..15 locked) and hides 16, 17 without the pass (M2-12).
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")

local skins = RS:FindFirstChild("Skins")
local tokMod = skins and skins:FindFirstChild("brickbrawl") and skins.brickbrawl:FindFirstChild("Tokens")
if not tokMod then error("BuildHazards: ReplicatedStorage.Skins.brickbrawl.Tokens missing; run the DevSync sync first", 0) end
local Tokens = require(tokMod)
local C = Tokens.colors
local VARIANT = Tokens.stud.variantName
local StudLook = (function() local m = Instance.new("ModuleScript") m.Name = "StudLook" -- the one stud-look helper (studio/lib/StudLook.lua, M3-11)
	m.Source = game:GetService("HttpService"):GetAsync("http://127.0.0.1:34874/studio/lib/StudLook.lua", true)
	return require(m) end)()
local SH = require(RS.Shared.Hazards)
local Dressing = require(skins.brickbrawl.Dressing)
if not (Dressing.hazards and Dressing.hazards.log) then error("BuildHazards: Skins.brickbrawl.Dressing.hazards missing; run the DevSync sync first", 0) end

local ZFA = require(RS.Shared.Config.Zones).M5.FALLBACK_AREA
local fails = 0
local function check(label, ok, detail)
	if not ok then fails += 1 end
	print(("%s BuildHazards %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
end

local Zones = workspace:FindFirstChild("Zones")
local Plots = workspace:FindFirstChild("Plots")
if not (Zones and Zones:FindFirstChild("Z6") and Plots) then
	error("BuildHazards: run BuildSlice.lua and BuildStrip.lua first (Workspace.Zones.Z6 or Workspace.Plots missing)", 0)
end

-- M75-WORLD (2026-12-02): `workspace:SetAttribute("HFB_Hazard7Only", true)` before the run builds ONLY Hazard_7 (into ServerStorage.FlagWorld.ZONE7) and leaves hazards 1..6 and the plots' spots alone.
-- Without it the whole script runs as before and builds Hazard_7 too. Clear the attribute after.
local ONLY7 = workspace:GetAttribute("HFB_Hazard7Only") == true
-- remove the last run's pieces
if not ONLY7 then
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:GetAttribute("BuiltBy") == "BuildHazards" then
			d:Destroy()
		end
	end
end

local function part(parent, name, cf, size, col, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	if shape then p.Shape = shape end
	p.Size = size
	p.CFrame = cf
	p.Color = col
	StudLook.apply(p)
	p.Parent = parent
	return p
end

-- ============ the six hazards (M3-18): model + its static track (Track_<n>, a sibling Model: the client poses only the hazard model)
local LANE_TOP = 0.2
local CX = 206
local DH = Dressing.hazards
local OR, INK, KERB = C.alarmOrange, C.ink, C.kerbWhite
local counts = { models = 0, track = 0 }
local function slab(parent, name, x0, z0, x1, z1, y0, y1, col, tr)
	local p = part(parent, name, CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), Vector3.new(x1 - x0, y1 - y0, z1 - z0), col)
	if tr then p.Transparency = tr end
	return p
end
local function trackModel(n)
	local t = Instance.new("Model")
	t.Name = "Track_" .. n
	t:SetAttribute("BuiltBy", "BuildHazards")
	t:SetAttribute("TrackOf", n)
	return t
end
-- the striped run strip (style guide: "its path is drawn on the ground, striped the same"): an ink base plate with alarm-orange squares on it every 4 studs
local function stripe(parent, prefix, x0, z0, x1, z1)
	local base = slab(parent, prefix .. "Base", x0, z0, x1, z1, LANE_TOP, LANE_TOP + 0.2, INK)
	local k = 0
	for x = x0, x1 - 2, 4 do
		k += 1
		slab(parent, prefix .. "Stripe_" .. k, x, z0, x + 2, z1, LANE_TOP + 0.2, LANE_TOP + 0.4, OR)
	end
	return k + 1
end

-- ============ 7 Big Stomp (M75-WORLD; m7.5-contract.md 3.1): Model Hazard_7 in ServerStorage.FlagWorld.ZONE7 (never Workspace; Systems/FlagWorld parents it in while ZONE7 is on). Tag HFB_Hazard, HazardId 7,
-- TrackHome = (lane centre X, lane top, gateZ(7) + THROAT_LEN / 2), LaneWidth 36. Children: Print_1..3 (the footprint pads: ink, 12 x 0.4 x 8 on the lane, three orange stripes on each), Shadow_1..3 (flat plates 12 x 0.05 x 8
-- the client scales 0 -> full over warn_s), Foot_1..3 (Models: Body, Heel, Toe_1..3, Ankle, and its own leg Shin, Knee, Thigh, ThighCap; built in the UP pose, bottom at pad top + up_y; the client poses them, the leg rides with the foot). Nothing collides.
-- 2026-12-03 (the manager: "CHECK THIS WEIRD green statue"): there is NO static Leg any more (it hung in the air over the throat, attached to nothing); each foot carries its own blocky, stepped leg.
-- Pad centres come from Config.Hazards.STOMP: X = home.X + ACROSS[k], Z = home.Z - ALONG[k] (along = toward the hub = -Z).
local function buildHazard7()
	local Cfg = require(RS.Shared.Config)
	local ZCfg = require(RS.Shared.Config.Zones)
	local S = Cfg.Hazards.STOMP
	assert(S and S.prints == 3, "BuildHazards: Config.Hazards.STOMP missing")
	local FZ = Dressing.fill.zones[7]
	assert(FZ and Dressing.zone7, "BuildHazards: Dressing.fill.zones[7] / zone7 missing; run the DevSync sync first")
	local root = game:GetService("ServerStorage"):FindFirstChild("FlagWorld")
	if not root then root = Instance.new("Folder"); root.Name = "FlagWorld"; root.Parent = game:GetService("ServerStorage") end
	local Fw = root:FindFirstChild("ZONE7")
	if not Fw then Fw = Instance.new("Folder"); Fw.Name = "ZONE7"; Fw.Parent = root end
	local old = Fw:FindFirstChild("Hazard_7")
	if old then old:Destroy() end
	local g7 = ZCfg.gateZ(7)
	local home = CFrame.new(CX, LANE_TOP, g7 + ZCfg.M5.REGION.THROAT_LEN / 2)
	local m = Instance.new("Model")
	m.Name = "Hazard_7"
	m:SetAttribute("BuiltBy", "BuildHazards7")
	m:SetAttribute("HazardId", 7)
	m:SetAttribute("TrackHome", home)
	m:SetAttribute("LaneWidth", 36)
	local padTop = LANE_TOP + 0.4
	local upY = S.up_y or 36
	local n = 0
	for k = 1, S.prints do
		local cx, cz = home.Position.X + S.ACROSS[k], home.Position.Z - S.ALONG[k]
		local pad = part(m, "Print_" .. k, CFrame.new(cx, LANE_TOP + 0.2, cz), Vector3.new(S.print_across, 0.4, S.print_along), INK)
		pad:SetAttribute("Print", k); pad:SetAttribute("Across", S.ACROSS[k]); pad:SetAttribute("Along", S.ALONG[k])
		for i = 0, 2 do -- three orange stripes along the print's length (a 12-wide pad: 2 wide at -5, -1, +3 across)
			part(pad, ("Stripe_%d_%d"):format(k, i + 1), CFrame.new(cx - 4 + 4 * i, padTop + 0.1, cz), Vector3.new(2, 0.2, S.print_along), OR)
		end
		local sh = part(m, "Shadow_" .. k, CFrame.new(cx, padTop + 0.2 + 0.3 + 0.025, cz), Vector3.new(S.print_across, 0.05, S.print_along), INK)
		StudLook.apply(sh, { smooth = true })
		sh.Transparency = 0.4
		sh:SetAttribute("Print", k); sh:SetAttribute("HFB_Smooth", true)
		-- the foot, up pose: bottom at padTop + upY, centred on the print. Local (across, up, along) boxes of 10 x 8 x 8
		local fm = Instance.new("Model")
		fm.Name = "Foot_" .. k
		fm:SetAttribute("Print", k); fm:SetAttribute("UpY", padTop + upY); fm:SetAttribute("DownY", padTop)
		local by = padTop + upY
		local function fpart(name, ox, oy, oz, sx, sy, sz, col) return part(fm, name, CFrame.new(cx + ox, by + oy + sy / 2, cz + oz), Vector3.new(sx, sy, sz), col) end
		fpart("Body", 0, 0, 0, 10, 4, 4, FZ.trim)
		fpart("Heel", 0, 0, 3, 8, 2, 2, FZ.trim)
		for ti, tx in ipairs({ -3, 0, 3 }) do fpart("Toe_" .. ti, tx, 0, -3, 2, 2, 2, FZ.mass) end
		fpart("Ankle", 0, 4, 0, 6, 4, 4, FZ.leaf)
		-- the leg, on the ankle (local up from the foot's bottom): Shin 8..22, Knee band 22..24, Thigh 24..36, its top stepped in once (ThighCap 36..38). Each stacked pair meets on a hidden contact face; no two visible faces share a plane over an area
		fpart("Shin", 0, 8, 0, 4, 14, 4, FZ.leaf)
		fpart("Knee", 0, 22, 0, 6, 2, 6, FZ.x2)
		fpart("Thigh", 0, 24, 0, 6, 12, 6, FZ.leaf)
		fpart("ThighCap", 0, 36, 0, 4, 2, 4, FZ.trim)
		fm.WorldPivot = CFrame.new(cx, by + 4, cz)
		fm.Parent = m
		n += 1
	end
	local lx, lz = home.Position.X, home.Position.Z
	m.WorldPivot = home
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	m.Parent = Fw
	CollectionService:AddTag(m, "HFB_Hazard")
	local np = 0
	for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then np += 1 end end
	local okPads = true
	for k = 1, S.prints do
		local p = m:FindFirstChild("Print_" .. k)
		local want = Vector3.new(home.Position.X + S.ACROSS[k], LANE_TOP + 0.2, home.Position.Z - S.ALONG[k])
		if not (p and (p.Position - want).Magnitude <= 0.05 and math.abs(p.Size.X - S.print_across) <= 0.05 and math.abs(p.Size.Z - S.print_along) <= 0.05) then okPads = false end
	end
	check(("Hazard_7 built into ServerStorage.FlagWorld.ZONE7: %d parts, 3 prints within 0.05 of STOMP, TrackHome (%g, %g, %g), up pose bottom Y %g"):format(np, lx, LANE_TOP, lz, padTop + upY), okPads and n == 3 and m.Parent == Fw and workspace:FindFirstChild("FlagWorld") == nil, np)
end
buildHazard7()
if ONLY7 then
	print(("BuildHazards: Hazard_7 only: %s, %d failed"):format(fails == 0 and "PASS" or "FAIL", fails))
	require(game.ServerStorage.DevSync:Clone()).run("LiveWorld.lua") -- REL75-WORLD-1: the saved state again
	return true
end

local LOGC = require(RS.Shared.Config).Hazards.LOG
local Zone1 = Zones.Z1
do -- 1 Rolling Log: the voxel log, 21 parts (stepped octagon slabs). Frame F: local X is the log's axis (turned to world Z), local Z across the lane.
	local old = Zone1:FindFirstChild("Hazard_Log")
	if old then old:Destroy() end
	local F = CFrame.new(CX, LANE_TOP + LOGC.thickness / 2, 248) * CFrame.Angles(0, math.rad(90), 0)
	local m = Instance.new("Model")
	m.Name = "Hazard_Log"
	m:SetAttribute("BuiltBy", "BuildHazards")
	m:SetAttribute("HazardId", 1)
	m.WorldPivot = F
	-- cross-sections of the octagon: A = 6 across x 2 up, M = 4 x 4, B = 2 x 6 (all whole studs, so the studs line up); the three of a ring end at
	-- different lengths so no two end faces share a plane (the z-fighting rule)
	local SEC = { A = { 6, 2 }, M = { 4, 4 }, B = { 2, 6 } }
	local function piece(name, ty, s0, s1, col)
		local w, h = SEC[ty][1], SEC[ty][2]
		local cf = F * CFrame.new((s0 + s1) / 2, 0, 0) * CFrame.Angles(0, 0, math.pi / 2) -- the part's Y is the log's axis, X up, Z across
		part(m, name, cf, Vector3.new(h, s1 - s0, w), col)
	end
	piece("Trunk_A", "A", -4, 4, DH.log.trunk)
	piece("Trunk_M", "M", -3.75, 3.75, DH.log.trunk)
	piece("Trunk_B", "B", -3.5, 3.5, DH.log.trunk)
	local END = {
		{ "Band1", "A", 4, 5, OR }, { "Band1", "M", 3.75, 4.75, OR }, { "Band1", "B", 3.5, 4.5, OR },
		{ "Band2", "A", 5, 5.75, INK }, { "Band2", "M", 4.75, 5.5, INK }, { "Band2", "B", 4.5, 5.25, INK },
		{ "Ring", "A", 5.75, 6, DH.log.pale }, { "Ring", "M", 5.5, 5.875, DH.log.pale }, { "Ring", "B", 5.25, 5.625, DH.log.pale },
	}
	for e, sg in ipairs({ 1, -1 }) do
		for _, r in ipairs(END) do
			local a, b = r[3] * sg, r[4] * sg
			piece(("End%d_%s_%s"):format(e, r[1], r[2]), r[2], math.min(a, b), math.max(a, b), r[5])
		end
	end
	m.Parent = Zone1
	CollectionService:AddTag(m, "HFB_Hazard")
	counts.models += 1
	-- the track: the run strip across the lane (the log's centre travels X 191..221) and kerb-white stop blocks where its ends wait
	local t = trackModel(1)
	counts.track += stripe(t, "Run", 191, 254, 221, 256) -- just in front of the log (a plate under it would share the lane plane with the trunk's underside)
	slab(t, "StopL", 194, 245, 195, 251, LANE_TOP, LANE_TOP + 1, KERB)
	slab(t, "StopR", 217, 245, 218, 251, LANE_TOP, LANE_TOP + 1, KERB)
	counts.track += 2
	t.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	t.Parent = Zone1
end

-- M5-HZ-1: a themed voxel model around the Body proxy. Body keeps the server's hit-sized shape (Transparency 1) and is the
-- part the client moves; every detail part is a WeldConstraint child (unanchored, Massless, no collision), so it rides along.
local function kid(m, body, name, off, size, col, neon)
	local p = part(m, name, body.CFrame * CFrame.new(off), size, col)
	p.Anchored = false
	p.Massless = true
	if neon then p.Material = Enum.Material.Neon end
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = body, p
	w.Parent = p
	return p
end
-- a stepped voxel ball of radius r (the shape of the log's octagon, three crossing slabs and a core cube): no two faces share a plane
local function voxBall(m, body, r, colMain, colCore)
	local s = r / 4
	kid(m, body, "VoxA", Vector3.zero, Vector3.new(7, 4, 4) * s, colMain)
	kid(m, body, "VoxB", Vector3.zero, Vector3.new(4, 7, 3.5) * s, colMain)
	kid(m, body, "VoxC", Vector3.zero, Vector3.new(3.5, 3.5, 7) * s, colMain)
	kid(m, body, "VoxCore", Vector3.zero, Vector3.one * 4.5 * s, colCore)
end

-- ============ hazards 2..6: the same models as before (the client poses Body / Chain / Shadow / Tile_k), restyled, plus a static track beside them
local built = 1
for n = 2, 6 do
	local zone = Zones:FindFirstChild("Z" .. n)
	local z0 = ZFA.GATE_FIRST + ZFA.GATE_STEP * (n - 1) -- M5-Z-1: Config.Zones.M5 read directly (the layout)
	local zc = z0 + 15
	local home = CFrame.new(CX, LANE_TOP, zc)
	local m = Instance.new("Model")
	m.Name = "Hazard_" .. n
	m:SetAttribute("BuiltBy", "BuildHazards")
	m:SetAttribute("HazardId", n)
	m:SetAttribute("TrackHome", home)
	local track = SH.makeTrack(home)
	local t = trackModel(n)
	if n == 5 then
		-- six tiles, 0.2 thick, 0.2 above the lane (the z-fighting rule), named Tile_1..6 (the client recolours them every frame)
		local V = require(RS.Shared.Config).Hazards.LAVA
		local tw = track.laneWidth / V.tiles
		for k = 1, V.tiles do
			local a = -track.laneWidth / 2 + tw * (k - 0.5)
			part(m, "Tile_" .. k, CFrame.new(home.Position + Vector3.new(a, 0.2 + 0.1, 0)), Vector3.new(tw, 0.2, V.tile_along), OR).Transparency = 0.2
		end
		m.PrimaryPart = m:FindFirstChild("Tile_1") :: BasePart
		-- the striped frame of the row, on the two ends of the tiles' depth (the tiles keep the lane between them)
		local d = V.tile_along / 2
		slab(t, "FrameN", 189, zc - d - 1, 223, zc - d, LANE_TOP, LANE_TOP + 0.2, OR)
		slab(t, "FrameS", 189, zc + d, 223, zc + d + 1, LANE_TOP, LANE_TOP + 0.2, INK)
		counts.track += 2
		-- M5-HZ-1 basalt: a post at every tile boundary on both frames (the tiles keep the lane), each capped with a neon ember vent
		local DL = DH.lava
		for _, side in ipairs({ { "N", zc - d - 1, zc - d }, { "S", zc + d, zc + d + 1 } }) do
			for k = 1, V.tiles - 1 do
				local bx = 188 + 6 * k
				local y1 = LANE_TOP + 0.2
				slab(t, ("Basalt%s_%d"):format(side[1], k), bx - 1, side[2], bx + 1, side[3], y1, y1 + 3, if k % 2 == 1 then DL.rock else DL.rockHi)
				local c = slab(t, ("Ember%s_%d"):format(side[1], k), bx - 0.5, side[2], bx + 0.5, side[3], y1 + 3, y1 + 3.5, DL.ember)
				c.Material = Enum.Material.Neon
				counts.track += 2
			end
		end
	else
		local v = SH.volumes(n, track, if n == 2 then 0.5 elseif n == 3 then 1.5 else 0)[1] -- M5-HZ-1: the anchor rests mid-lane (t 1.5), not against the wall slot
		assert(v, "no volume at rest for hazard " .. n)
		local cf = SH.toWorld(track, v)
		local body
		if v.shape == "ball" then
			body = part(m, "Body", cf, Vector3.one * (2 * v.r), if n == 2 then DH.cactus.body else DH.meteor.body, Enum.PartType.Ball)
		else
			body = part(m, "Body", cf, Vector3.new(2 * v.ha, 2 * v.hy, 2 * v.hl), if n == 3 then DH.anchor.body else DH.ice.body)
		end
		body.Transparency = 1 -- the hit-sized proxy; the model is the welded children
		m.PrimaryPart = body
		local V3 = Vector3.new
		if n == 2 then
			-- Tumble Cactus: a barrel cactus of voxel slabs, cream spines (tips stay inside r 4.0), a pink flower on top
			voxBall(m, body, v.r, DH.cactus.body, DH.cactus.core)
			for k, o in ipairs({ V3(3.75, 0, 0), V3(-3.75, 0, 0), V3(0, 0, 3.75), V3(0, 0, -3.75), V3(0, -3.75, 0) }) do
				kid(m, body, "Spine_" .. k, o, Vector3.one * 0.5, DH.cactus.spine)
			end
			kid(m, body, "FlowerHeart", V3(0, 3.75, 0), Vector3.one * 0.5, DH.cactus.pollen)
			for k, o in ipairs({ V3(0.5, 3.75, 0), V3(-0.5, 3.75, 0), V3(0, 3.75, 0.5), V3(0, 3.75, -0.5) }) do
				kid(m, body, "Petal_" .. k, o, Vector3.one * 0.5, DH.cactus.bloom)
			end
			local k = 0
			for _, sa in ipairs({ -1, 1 }) do for _, sb in ipairs({ -1, 1 }) do
				k += 1; kid(m, body, "SpikeXY_" .. k, V3(2.4 * sa, 2.4 * sb, 0), Vector3.one * 0.6, DH.cactus.spine)
				kid(m, body, "SpikeXZ_" .. k, V3(2.4 * sa, 0, 2.4 * sb), Vector3.one * 0.6, DH.cactus.spine)
				kid(m, body, "SpikeYZ_" .. k, V3(0, 2.4 * sa, 2.4 * sb), Vector3.one * 0.6, DH.cactus.spine)
			end end
		elseif n == 3 then
			-- Swinging Anchor: ring, stock with knobs, shank, crown bar, two arms and pale flukes; all inside the 4 x 5 x 3 hit box
			kid(m, body, "Ring", V3(0, 2.25, 0), V3(1.2, 0.5, 0.5), DH.anchor.fluke)
			kid(m, body, "Stock", V3(0, 1.5, 0), V3(3, 0.6, 0.6), DH.anchor.rust)
			kid(m, body, "KnobL", V3(-1.75, 1.5, 0), V3(0.5, 1, 0.8), DH.anchor.rust)
			kid(m, body, "KnobR", V3(1.75, 1.5, 0), V3(0.5, 1, 0.8), DH.anchor.rust)
			kid(m, body, "Shank", V3(0, 0.125, 0), V3(0.9, 3.75, 0.9), DH.anchor.body)
			kid(m, body, "Crown", V3(0, -2.125, 0), V3(4, 0.75, 1.5), DH.anchor.body)
			kid(m, body, "ArmL", V3(-1.625, -1, 0), V3(0.75, 1.5, 1.5), DH.anchor.body)
			kid(m, body, "ArmR", V3(1.625, -1, 0), V3(0.75, 1.5, 1.5), DH.anchor.body)
			-- M6-G2 (m6-map-build-spec.md 3.7 "Hazard L2"): the flukes 1.5 times wider (0.75 -> 1.125), the outer edge kept at the hit box's x +-2
			kid(m, body, "FlukeL", V3(-1.4375, 0.125, 0), V3(1.125, 0.75, 2), DH.anchor.fluke)
			kid(m, body, "FlukeR", V3(1.4375, 0.125, 0), V3(1.125, 0.75, 2), DH.anchor.fluke)
		elseif n == 4 then
			-- Sliding Ice Block: stacked layers inside the 10 x 6 x 10 hit box: base, collar, mid, snow cap and four snow lumps
			kid(m, body, "IceBase", V3(0, -1.5, 0), V3(10, 3, 10), DH.ice.body).Transparency = 0.2
			kid(m, body, "Collar", V3(0, 0.375, 0), V3(9.5, 0.75, 9.5), DH.ice.plate)
			kid(m, body, "IceMid", V3(0, 1.375, 0), V3(10, 1.25, 10), DH.ice.body).Transparency = 0.2
			kid(m, body, "SnowCap", V3(0, 2.3, 0), V3(9, 0.6, 9), DH.ice.cap)
			kid(m, body, "SnowTop", V3(0, 2.8, 0), V3(6, 0.4, 6), DH.ice.cap)
			local k = 0
			for _, sa in ipairs({ -1, 1 }) do for _, sb in ipairs({ -1, 1 }) do
				k += 1; kid(m, body, "SnowLump_" .. k, V3(4 * sa, 2.8, 4 * sb), V3(2, 0.4, 2), DH.ice.cap)
			end end
		elseif n == 6 then
			-- Orbit Meteor: a voxel rock with dark craters, pale chips and a neon ember vent on top (tips inside r 3)
			voxBall(m, body, v.r, DH.meteor.body, DH.meteor.core)
			for k, o in ipairs({ V3(2.7, 0, 0), V3(-2.7, 0, 0), V3(0, 0, 2.7), V3(0, 0, -2.7), V3(0, -2.7, 0) }) do
				kid(m, body, "Crater_" .. k, o, Vector3.one * 0.6, INK)
			end
			kid(m, body, "EmberVent", V3(0, 2.6, 0), Vector3.one * 0.8, DH.meteor.ember, true)
			for k, o in ipairs({ V3(1.8, 1.8, 0), V3(-1.8, 1.8, 0), V3(0, 1.8, 1.8), V3(0, 1.8, -1.8) }) do
				kid(m, body, "Chip_" .. k, o, Vector3.one * 0.5, DH.meteor.chip)
			end
		end
		if n == 2 then
			-- the zigzag marked by striped plates down the lane: the cactus's own path at five moments of its run, alternate orange / ink
			for k = 1, 5 do
				local w = SH.toWorld(track, SH.volumes(2, track, 0.2 + 0.4 * (k - 1))[1])
				local x, z = math.floor(w.Position.X + 0.5), math.floor(w.Position.Z + 0.5)
				slab(t, "Chevron_" .. k, x - 2, z - 1, x + 2, z + 1, LANE_TOP, LANE_TOP + 0.2, if k % 2 == 1 then OR else INK)
				counts.track += 1
			end
		elseif n == 3 then
			local A = require(RS.Shared.Config).Hazards.ANCHOR
			local top = home.Position + Vector3.new(0, A.pivot_height, 0)
			local bottom = cf.Position + Vector3.new(0, v.hy, 0)
			local len = (top - bottom).Magnitude
			local chain = part(m, "Chain", CFrame.lookAt((top + bottom) / 2, bottom), Vector3.new(0.6, 0.6, len), DH.anchor.chain)
			-- M6-G2 (m6-map-build-spec.md 3.7 "Hazard L2", look review L2: the one solid ink bar cut the view in two): Chain stays the posed proxy, invisible;
			-- welded 1 x 1 x 1 cubes along it, n = ceil(L / 1.5) evenly spaced (<= 1.5 apart), every third laneGrey. They ride the Chain as the head's parts ride Body
			-- (Controllers/Hazards poses Chain, and hides every part of the model with the body).
			chain.Transparency = 1
			local nLinks = math.ceil(len / 1.5)
			local gap = len / nLinks
			for k = 1, nLinks do
				kid(m, chain, "ChainLink_" .. k, V3(0, 0, -len / 2 + gap * (k - 0.5)), Vector3.one, if k % 3 == 0 then C.laneGrey else DH.anchor.chain)
			end
			-- the plank gantry over the lane: two posts in the wall slots and a beam whose underside is the chain's pivot
			slab(t, "GantryPostL", 192, zc - 1, 194, zc + 1, LANE_TOP + 0.2, top.Y, DH.anchor.gantry)
			slab(t, "GantryPostR", 218, zc - 1, 220, zc + 1, LANE_TOP + 0.2, top.Y, DH.anchor.gantry)
			slab(t, "GantryBeam", 192, zc - 1, 220, zc + 1, top.Y, top.Y + 2, DH.anchor.gantry)
			counts.track += 3
			counts.track += stripe(t, "Sweep", 194, zc - 1, 218, zc + 1) -- the middle 24 studs the head sweeps
		elseif n == 4 then
			local V = require(RS.Shared.Config).Hazards.ICE
			local h = V.size / 2
			-- the slick strip: deep-ice rails either side of the block's run, each edged with a stripe (a plate under the block would share its plane)
			slab(t, "IceN", 189, zc - h - 3, 223, zc - h - 1, LANE_TOP, LANE_TOP + 0.2, DH.ice.plate)
			slab(t, "IceS", 189, zc + h + 1, 223, zc + h + 3, LANE_TOP, LANE_TOP + 0.2, DH.ice.plate)
			slab(t, "EdgeN", 189, zc - h - 1, 223, zc - h, LANE_TOP, LANE_TOP + 0.2, OR)
			slab(t, "EdgeS", 189, zc + h, 223, zc + h + 1, LANE_TOP, LANE_TOP + 0.2, INK)
			counts.track += 4
		elseif n == 6 then
			part(m, "Shadow", CFrame.new(cf.Position.X, LANE_TOP + 0.25, cf.Position.Z) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.1, 2 * v.r, 2 * v.r), DH.meteor.shadow, Enum.PartType.Cylinder).Transparency = 0.5
			-- the circle marked in striped plates: eight 2 x 2 squares round the orbit, alternate orange / ink
			local R = require(RS.Shared.Config).Hazards.METEOR.circle_r
			for k = 0, 7 do
				local a = math.rad(45 * k)
				local x, z = math.floor(CX + R * math.cos(a) + 0.5), math.floor(zc + R * math.sin(a) + 0.5)
				slab(t, "Orbit_" .. (k + 1), x - 1, z - 1, x + 1, z + 1, LANE_TOP, LANE_TOP + 0.2, if k % 2 == 0 then OR else INK)
				counts.track += 1
			end
			-- the mast at the circle's centre: an ink plate, a kerb-white post and a neon orange lamp
			slab(t, "MastBase", CX - 2, zc - 2, CX + 2, zc + 2, LANE_TOP, LANE_TOP + 0.6, INK)
			slab(t, "MastPost", CX - 0.5, zc - 0.5, CX + 0.5, zc + 0.5, LANE_TOP + 0.6, LANE_TOP + 5.6, KERB)
			slab(t, "MastLamp", CX - 1, zc - 1, CX + 1, zc + 1, LANE_TOP + 5.6, LANE_TOP + 6.6, OR).Material = Enum.Material.Neon
			counts.track += 3
		end
	end
	m.Parent = zone
	CollectionService:AddTag(m, "HFB_Hazard")
	t.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	t.Parent = zone
	built += 1
end
check("hazard models 1..6 built", built == 6 and counts.models == 1, built)
local function countParts(root)
	local c = 0
	for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then c += 1 end end
	return c
end
do -- the new parts, the budget line (M5-HZ-1: the six hazards and their tracks at most 260)
	local nm, nt = 0, 0
	for _, d in ipairs(CollectionService:GetTagged("HFB_Hazard")) do nm += countParts(d) end
	for _, d in ipairs(workspace:GetDescendants()) do if d:IsA("Model") and d:GetAttribute("TrackOf") then nt += countParts(d) end end
	check(("hazard parts: %d in the six models, %d in the six Track models (track parts built %d)"):format(nm, nt, counts.track), nt == counts.track and nm + nt <= 260, nm + nt)
	print(("BuildHazards: hazard parts %d"):format(nm + nt))
end
-- the log's extents (in its own frame) equal Config within 0.1 stud: 12 long, 6 across, 6 up
do
	local m
	for _, d in ipairs(CollectionService:GetTagged("HFB_Hazard")) do if d:GetAttribute("HazardId") == 1 then m = d end end
	local F = m:GetPivot()
	local lo, hi = Vector3.one * 1e9, Vector3.one * -1e9
	for _, d in ipairs(m:GetChildren()) do
		if d:IsA("BasePart") then
			for sx = -1, 1, 2 do for sy = -1, 1, 2 do for sz = -1, 1, 2 do
				local c = F:PointToObjectSpace(d.CFrame:PointToWorldSpace(Vector3.new(sx * d.Size.X / 2, sy * d.Size.Y / 2, sz * d.Size.Z / 2)))
				lo = Vector3.new(math.min(lo.X, c.X), math.min(lo.Y, c.Y), math.min(lo.Z, c.Z))
				hi = Vector3.new(math.max(hi.X, c.X), math.max(hi.Y, c.Y), math.max(hi.Z, c.Z))
			end end end
		end
	end
	local ext = hi - lo
	check(("Rolling Log extents %.2f x %.2f x %.2f = Config LOG %g long x %g thick within 0.1 (pivot on the lane centre, rolling axis height %g)"):format(ext.X, ext.Y, ext.Z, LOGC.length, LOGC.thickness, F.Position.Y),
		math.abs(ext.X - LOGC.length) <= 0.1 and math.abs(ext.Y - LOGC.thickness) <= 0.1 and math.abs(ext.Z - LOGC.thickness) <= 0.1 and math.abs(F.Position.X - CX) < 1e-3 and math.abs(F.Position.Y - (LANE_TOP + LOGC.thickness / 2)) < 1e-3)
end
-- hazards 2..6: the body's size equals the server's volume at rest within 0.1
do
	local ok, why = true, {}
	for n = 2, 6 do
		if n ~= 5 then
			local m
			for _, d in ipairs(CollectionService:GetTagged("HFB_Hazard")) do if d:GetAttribute("HazardId") == n then m = d end end
			local body = m and m:FindFirstChild("Body")
			local v = SH.volumes(n, SH.trackOf(m), if n == 2 then 0.5 else 0)[1]
			local want = if v.shape == "ball" then Vector3.one * 2 * v.r else Vector3.new(2 * v.ha, 2 * v.hy, 2 * v.hl)
			if not (body and (body.Size - want).Magnitude <= 0.1) then ok = false; table.insert(why, tostring(n)) end
		end
	end
	check("hazards 2, 3, 4, 6: Body size = the server's volume shape within 0.1 (tiles 6 for hazard 5 as before)", ok, table.concat(why, ","))
end

-- every id 1..6 has exactly one tagged model with a TrackHome or a pivot, in its own zone's throat
for id = 1, 6 do
	local found = {}
	for _, m in ipairs(CollectionService:GetTagged("HFB_Hazard")) do
		if m:GetAttribute("HazardId") == id then table.insert(found, m) end
	end
	local m = found[1]
	local track = m and SH.trackOf(m)
	local z0 = ZFA.GATE_FIRST + ZFA.GATE_STEP * (id - 1)
	local zc = track and track.home.Position.Z
	check(("hazard %d: one model, home in its throat (Z %d..%d)"):format(id, z0, z0 + 30), #found == 1 and zc ~= nil and zc >= z0 and zc <= z0 + 30 and math.abs(track.home.Position.X - 206) < 1e-3,
		("%d models, home Z %s"):format(#found, tostring(zc)))
end

-- ============ spots 11..17 on every plot
local LOCAL = {
	-- index = { spot x, spot y, pad x, pad y, pad w, pad d, kind }
	[11] = { 1, 68, 10, 68, 3, 8, "rebirth" },
	[12] = { 41, 68, 37, 68, 3, 8, "rebirth" },
	[13] = { 21, 82, 21, 78, 8, 3, "rebirth" },
	[14] = { 11, 82, 11, 78, 8, 3, "rebirth" },
	[15] = { 31, 82, 31, 78, 8, 3, "rebirth" },
	[16] = { 1, 82, 1, 78, 8, 3, "extra" },
	[17] = { 41, 82, 41, 78, 8, 3, "extra" },
}
local nplots, nspots = 0, 0
for _, plot in ipairs(Plots:GetChildren()) do
	local s1, s2, s9 = plot:FindFirstChild("Spot_1"), plot:FindFirstChild("Spot_2"), plot:FindFirstChild("Spot_9")
	if plot:IsA("Model") and s1 and s2 and s9 then
		nplots += 1
		local function fl(v) return Vector3.new(v.X, 0, v.Z) end
		local ex = (fl(s2.Position - s1.Position) / 40).Unit
		local ey = (fl(s9.Position - s1.Position) / 40).Unit
		local o = fl(s1.Position) - ex * 5 - ey * 22
		local spotY = s1.Position.Y
		local pad1 = plot:FindFirstChild("CashPad_1")
		local padY = if pad1 then pad1.Position.Y else spotY
		local function rect(name, x, y, w, d, py, h, col, attrs, tag)
			local centre = o + ex * (x + w / 2) + ey * (y + d / 2) + Vector3.new(0, py, 0)
			local p = Instance.new("Part")
			p.Name = name
			p.Anchored = true
			p.Size = Vector3.new(w, h, d)
			p.CFrame = CFrame.fromMatrix(centre, ex, Vector3.yAxis)
			p.Color = col
			StudLook.apply(p)
			for k, v in pairs(attrs) do p:SetAttribute(k, v) end
			p:SetAttribute("BuiltBy", "BuildHazards")
			p.Parent = plot
			CollectionService:AddTag(p, tag)
			return p
		end
		for i = 11, 17 do
			local L = LOCAL[i]
			for _, nm in ipairs({ "Spot_" .. i, "CashPad_" .. i }) do
				local old = plot:FindFirstChild(nm)
				if old then old:Destroy() end
			end
			rect("Spot_" .. i, L[1], L[2], 8, 8, spotY, s1.Size.Y, C.padStone, { SpotIndex = i, SpotKind = L[7] }, "HFB_Spot")
			rect("CashPad_" .. i, L[3], L[4], L[5], L[6], padY, pad1 and pad1.Size.Y or 1, C.cashGreen, { SpotIndex = i, SpotKind = L[7] }, "HFB_CashPad")
			nspots += 1
		end
	end
end
check("spots 11..17 and their cash pads on every plot", nplots > 0 and nspots == 7 * nplots, ("%d plots, %d spots"):format(nplots, nspots))

-- every plot: Spot_1..17 and CashPad_1..17, each with its SpotIndex, no two spots overlapping
for _, plot in ipairs(Plots:GetChildren()) do
	if plot:IsA("Model") and plot:FindFirstChild("Spot_1") then
		local ok, overlap = true, 0
		local boxes = {}
		for i = 1, 17 do
			local s, c = plot:FindFirstChild("Spot_" .. i), plot:FindFirstChild("CashPad_" .. i)
			if not (s and c and s:GetAttribute("SpotIndex") == i and c:GetAttribute("SpotIndex") == i) then ok = false end
			if s then table.insert(boxes, s) end
			if c then table.insert(boxes, c) end
		end
		for a = 1, #boxes do
			for b = a + 1, #boxes do
				local A, B = boxes[a], boxes[b]
				local ha, hb = A.Size / 2, B.Size / 2
				local ra = A.CFrame:VectorToWorldSpace(ha)
				local rb = B.CFrame:VectorToWorldSpace(hb)
				local dx = math.abs(A.Position.X - B.Position.X) - (math.abs(ra.X) + math.abs(rb.X))
				local dz = math.abs(A.Position.Z - B.Position.Z) - (math.abs(ra.Z) + math.abs(rb.Z))
				if dx < -0.01 and dz < -0.01 then overlap += 1 end
			end
		end
		check(plot.Name .. ": Spot_1..17 and CashPad_1..17 with SpotIndex, none overlapping", ok and overlap == 0, ("overlaps %d"):format(overlap))
	end
end

-- z-fighting (manager's rule): no visible face of what this script built within 0.1 studs of a same-facing visible face
-- it overlaps
local mine, others = {}, {}
for _, d in ipairs(workspace:GetDescendants()) do
	if d:IsA("Part") and d.Transparency < 1 and d.Shape == Enum.PartType.Block then
		local isMine = d:GetAttribute("BuiltBy") == "BuildHazards" or (d.Parent and d.Parent:GetAttribute("BuiltBy") == "BuildHazards")
		local cf = d.CFrame
		local ax, okAx = {}, true
		for i, v in ipairs({ cf.RightVector, cf.UpVector, cf.LookVector }) do
			local k
			for a, c in ipairs({ v.X, v.Y, v.Z }) do if math.abs(math.abs(c) - 1) < 1e-3 then k = a end end
			if not k then okAx = false; break end
			ax[i] = k
		end
		if okAx then
			local sz = {}
			sz[ax[1]] = d.Size.X; sz[ax[2]] = d.Size.Y; sz[ax[3]] = d.Size.Z
			local p = { cf.Position.X, cf.Position.Y, cf.Position.Z }
			local lo, hi = {}, {}
			for a = 1, 3 do lo[a] = p[a] - sz[a] / 2; hi[a] = p[a] + sz[a] / 2 end
			table.insert(if isMine then mine else others, { part = d, lo = lo, hi = hi })
		end
	end
end
local zf = {}
local all = table.clone(others)
for _, b in ipairs(mine) do table.insert(all, b) end
for _, A in ipairs(mine) do
	for _, B in ipairs(all) do
		if A ~= B then
			for a = 1, 3 do
				local o1, o2 = a % 3 + 1, (a + 1) % 3 + 1
				local ov1 = math.min(A.hi[o1], B.hi[o1]) - math.max(A.lo[o1], B.lo[o1])
				local ov2 = math.min(A.hi[o2], B.hi[o2]) - math.max(A.lo[o2], B.lo[o2])
				if ov1 > 0.01 and ov2 > 0.01 then
					if math.abs(A.lo[a] - B.lo[a]) < 0.1 or math.abs(A.hi[a] - B.hi[a]) < 0.1 then
						table.insert(zf, A.part:GetFullName() .. " <-> " .. B.part:GetFullName())
					end
				end
			end
		end
	end
end
for _, z in ipairs(zf) do print("BuildHazards: ZFIGHT " .. z) end
check(("ZFIGHT (%d built boxes against %d): pairs within 0.1 studs, same facing, overlapping"):format(#mine, #all), #zf == 0, #zf)

print(("BuildHazards: %s, %d failed"):format(fails == 0 and "PASS" or "FAIL", fails))

-- REL75-WORLD-1: leave the place in its saved state (every Live = true flag's world shown, as a player's server makes it)
require(game.ServerStorage.DevSync:Clone()).run("LiveWorld.lua")
