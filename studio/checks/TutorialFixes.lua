if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- TUT-FIX-1 / TUT-FIX-2 (gui-designer gui-tutorial-fixes, 2026-12-01). Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/TutorialFixes.lua")
-- Fake targets only: no remote, no profile, nothing saved. Leaves nothing behind.
--   F1a the tutorial ScreenGui has ScreenInsets None and its root sits at the screen's (0, 0) with the full screen size, at a small phone, a
--       standard phone, a tablet and a desktop, each with a notch (Kit.testInsets in screen px) and without
--   F1b the dim covers the screen edge to edge: with a screen step on a target, the dim cells' union reaches x 0 and the full width on the left
--       and right of the hole (screen px), top and bottom too
--   F1c the hole (the cur rect) matches the target's own rect plus HOLE_PAD within 2 screen px (the coordinate space did not move)
--   F2  Config.Tutorial POWER_GOAL_MIN_S and POWER_GOAL_WALK_CAP_S are 0 (T4 ends in the evaluation that sees the goal met). The banner timing
--       itself (Power reaching the goal to the line change) needs play mode: see the on-screen list in verification/release-tutorial-fixes.md.
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SPS = StarterPlayer:WaitForChild("StarterPlayerScripts")
local Ui = SPS:WaitForChild("Ui")
local Kit = require(Ui.Kit)
local TutUi = require(Ui.Tutorial)
local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)

local function P(ok, name, detail) print((ok and "PASS " or "FAIL ") .. name .. (detail and (" | " .. detail) or "")) end
local function frames(n) for _ = 1, n do RunService.Heartbeat:Wait() end end

local views = {
	{ name = "small phone 640x300", vp = Vector2.new(640, 300), notch = { left = 44, right = 44, top = 0, bottom = 14 } },
	{ name = "phone 874x402", vp = Vector2.new(874, 402), notch = { left = 62, right = 62, top = 0, bottom = 21 } },
	{ name = "tablet 1180x820", vp = Vector2.new(1180, 820), notch = { left = 0, right = 0, top = 0, bottom = 20 } },
	{ name = "desktop 1920x1080", vp = Vector2.new(1920, 1080), notch = nil },
}

local probe = Instance.new("ScreenGui")
probe.Name = "TutFixProbe"
probe.IgnoreGuiInset = true
pcall(function() (probe :: any).ScreenInsets = Enum.ScreenInsets.None end)
probe.Parent = StarterGui
local target = Instance.new("Frame")
target.Name = "Target"
target.Position = UDim2.fromOffset(300, 120)
target.Size = UDim2.fromOffset(120, 60)
target.Parent = probe

for _, v in ipairs(views) do
	for _, withNotch in ipairs({ false, true }) do
		if withNotch == false or v.notch then
			Kit.testInsets = if withNotch then v.notch else nil
			local tag = v.name .. (withNotch and " notch" or " no notch")
			TutUi.build(StarterGui, { viewport = v.vp, mouse = v.vp.X > 1500 })
			frames(3)
			local root = TutUi.root()
			local gui = root.Parent
			P(gui.ScreenInsets == Enum.ScreenInsets.None, "F1a " .. tag .. " ScreenInsets None", tostring(gui.ScreenInsets))
			local s = Kit.scale()
			TutUi.show({ kind = "screen", target = function() return target end, dim = 0.6, line = "WALK TO YOUR PUNCHING BAG", skip = true, progress = 0.2, key = "tf" })
			for _ = 1, 40 do TutUi.setViewport(v.vp, v.vp.X > 1500); frames(1); if TutUi.snapshot().dimFrames > 0 then break end end
			frames(30) -- the move settles (T.MOVE_S) and the dim level reaches its target
			local abs = root.AbsoluteSize
			local okSize = abs.X >= v.vp.X - 0.5 and abs.Y >= v.vp.Y - 0.5 and abs.X <= v.vp.X + 4 and abs.Y <= v.vp.Y + 4 and root.AbsolutePosition.Magnitude <= 1
			P(okSize, "F1a " .. tag .. " overlay root covers the full screen (at most one design px over, clipped)", ("size %s pos %s want %s"):format(tostring(abs), tostring(root.AbsolutePosition), tostring(v.vp)))
			local minX, maxX, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
			for _, d in ipairs(root:GetChildren()) do
				if d.Name == "Dim" and d.Visible and d.BackgroundTransparency < 0.99 then
					minX = math.min(minX, d.AbsolutePosition.X)
					maxX = math.max(maxX, d.AbsolutePosition.X + d.AbsoluteSize.X)
					minY = math.min(minY, d.AbsolutePosition.Y)
					maxY = math.max(maxY, d.AbsolutePosition.Y + d.AbsoluteSize.Y)
				end
			end
			P(minX <= 0.5 and maxX >= v.vp.X - 0.5 and minY <= 0.5 and maxY >= v.vp.Y - 0.5, "F1b " .. tag .. " dim reaches every screen edge",
				("x %.1f..%.1f of %d, y %.1f..%.1f of %d"):format(minX, maxX, v.vp.X, minY, maxY, v.vp.Y))
			local snap = TutUi.snapshot()
			local h = snap.holes[1] and snap.holes[1].cur
			if h then
				local pad = Config.Funnel.TUT_UI.HOLE_PAD
				local want = { x0 = 300 - pad * s, y0 = 120 - pad * s, x1 = 420 + pad * s, y1 = 180 + pad * s }
				local got = { x0 = h.x0 * s, y0 = h.y0 * s, x1 = h.x1 * s, y1 = h.y1 * s }
				local err = math.max(math.abs(got.x0 - want.x0), math.abs(got.y0 - want.y0), math.abs(got.x1 - want.x1), math.abs(got.y1 - want.y1))
				P(err <= 2, "F1c " .. tag .. " hole lines up with its target (screen px)", ("max error %.2f"):format(err))
			else
				P(false, "F1c " .. tag .. " hole exists")
			end
			TutUi.destroy()
		end
	end
end
Kit.testInsets = nil
probe:Destroy()

P(Config.Tutorial.POWER_GOAL_MIN_S == 0 and Config.Tutorial.POWER_GOAL_WALK_CAP_S == 0, "F2 T4 has no dwell after the Power goal is met",
	("MIN_S %s CAP_S %s"):format(tostring(Config.Tutorial.POWER_GOAL_MIN_S), tostring(Config.Tutorial.POWER_GOAL_WALK_CAP_S)))
