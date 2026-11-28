--!nonstrict
-- Ui/WorldLabel: the one way to put UI over a thing in the world (M2-05; the manager's rule, 2026-11-25: world labels shrink
-- with distance like the world, or they do not exist). A BillboardGui whose Size is in STUDS (the Scale part of a
-- BillboardGui Size is studs, the Offset part is pixels). Never pass pixel sizes, never AlwaysOnTop, no huge MaxDistance:
-- a label that must be read from far away belongs in the HUD. tools/check_labels.py fails on a BillboardGui with an
-- Offset Size anywhere in src/ or studio/. Display only.
local RunService = game:GetService("RunService")
local WorldLabel = {}

WorldLabel.MAX_DISTANCE = 150 -- studs; past this the label is simply not drawn

-- Near clamp (M3 close, orchestrator's look 2026-11-28: a roamer's label filled a quarter of the screen up close). Inside
-- `nearStuds` of the camera the stud size is scaled by distance / nearStuds (floor NEAR_MIN), so the label stops growing on
-- screen at nearStuds and never fills the view; beyond it, it shrinks with distance as before. One RenderStepped for all.
WorldLabel.NEAR_MIN = 0.25
local entries = {} -- gui -> { w, h, near }
local linked = false

local function step()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local cp = cam.CFrame.Position
	for gui, e in pairs(entries) do
		if not gui.Parent then
			entries[gui] = nil
		elseif gui.Enabled then
			local a = gui.Adornee
			if a and a:IsA("BasePart") then
				local d = (a.CFrame:PointToWorldSpace(Vector3.zero) + gui.StudsOffset - cp).Magnitude
				local f = math.clamp(d / e.near, WorldLabel.NEAR_MIN, 1)
				if f ~= e.f then
					e.f = f
					gui.Size = UDim2.new(e.w * f, 0, e.h * f, 0)
				end
			end
		end
	end
end

-- opts: adornee (BasePart, required), parent (default adornee), studsW, studsH (required, studs), offset (Vector3 studs),
-- name, maxDistance (<= 150), enabled (default true), nearStuds (default 1.5 x studsW, min 8)
function WorldLabel.new(opts)
	assert(opts.adornee and opts.studsW and opts.studsH, "WorldLabel.new needs adornee, studsW, studsH")
	local gui = Instance.new("BillboardGui")
	gui.Name = opts.name or "WorldLabel"
	gui.Size = UDim2.new(opts.studsW, 0, opts.studsH, 0) -- Scale = studs, Offset stays 0
	gui.StudsOffset = opts.offset or Vector3.zero
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.MaxDistance = math.min(opts.maxDistance or WorldLabel.MAX_DISTANCE, WorldLabel.MAX_DISTANCE)
	gui.ResetOnSpawn = false
	gui.Adornee = opts.adornee
	gui.Enabled = opts.enabled ~= false
	gui.Parent = opts.parent or opts.adornee
	entries[gui] = { w = opts.studsW, h = opts.studsH, near = opts.nearStuds or math.max(opts.studsW * 1.5, 8), f = 1 }
	if not linked then
		linked = true
		RunService.RenderStepped:Connect(step)
	end
	return gui
end

return WorldLabel
