if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- DIM-EDGES-1 (gui-designer gui-dimfix, 2026-12-02): the manager's phone: the grey dim behind a menu stopped short of the screen edges (the
-- notch strips) and of the top bar. Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ModalDim.lua")
-- Hud.modal at 874x402, 640x300, 1024x768, 1280x720, 1920x1080, each with no inset and with a notch (Kit.testInsets, screen px), plain,
-- stacked (a confirm card) and not dismissible: the Dim's rect (in the HUD root's screen px) covers the WHOLE screen (0..vp), keeps its
-- colour (ink) and transparency (1 - dimAlpha), is a button that closes the modal on Activated, is the bottom child of the modal frame (under the
-- panel), and the panel stays inside the safe rectangle. Fake content only; nothing saved, nothing left behind.
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Skin = require(ReplicatedStorage:WaitForChild("Shared").Skin)
local U, C = Skin.Tokens.ui, Skin.Tokens.colors

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then
		passed += 1
	else
		failed += 1
		print("ModalDim: FAIL " .. what .. (detail and (" -- " .. tostring(detail)) or ""))
	end
end
local function cleanup()
	for _, g in ipairs(StarterGui:GetChildren()) do
		if g.Name == "HussHud" then
			g:Destroy()
		end
	end
end
local VPS = {
	{ name = "phone 874x402", vp = Vector2.new(874, 402), mouse = false, notch = { left = 62, right = 62, top = 0, bottom = 21 } },
	{ name = "small phone 640x300", vp = Vector2.new(640, 300), mouse = false, notch = { left = 44, right = 44, top = 0, bottom = 15 } },
	{ name = "tablet 1024x768", vp = Vector2.new(1024, 768), mouse = false, notch = { left = 0, right = 0, top = 0, bottom = 20 } },
	{ name = "desktop 1280x720", vp = Vector2.new(1280, 720), mouse = true, notch = { left = 0, right = 0, top = 0, bottom = 0 } },
	{ name = "desktop 1920x1080", vp = Vector2.new(1920, 1080), mouse = true, notch = { left = 0, right = 0, top = 0, bottom = 0 } },
}
local KINDS = {
	{ name = "plain", p = { title = "TEST", width = 600 } },
	{ name = "stacked", p = { title = "TEST", width = 520, stack = true } },
	{ name = "no-dismiss", p = { title = "TEST", width = 600, dismiss = false } },
}

for _, v in ipairs(VPS) do
	for _, withNotch in ipairs({ false, true }) do
		for _, k in ipairs(KINDS) do
			local tag = ("%s%s %s"):format(v.name, withNotch and " +notch" or "", k.name)
			Kit.testInsets = if withNotch then v.notch else nil
			cleanup()
			Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
			local m = Hud.modal("DimProbe", k.p)
			m.open(function(body)
				local l = Instance.new("TextLabel")
				l.Size = UDim2.fromOffset(200, 80)
				l.Text = "probe"
				l.BackgroundTransparency = 1
				l.Parent = body
				return 80
			end)
			for _ = 1, 4 do
				task.wait()
			end
			local f = Hud.layer():FindFirstChild("Modal_DimProbe")
			local dim = f and f:FindFirstChild("Dim")
			local panel = f and f:FindFirstChild("Panel")
			check(dim ~= nil and panel ~= nil, tag .. ": the modal opens with a Dim and a Panel")
			if dim and panel then
				local root = f:FindFirstAncestor("Root")
				local o = root.AbsolutePosition
				local x0, y0 = dim.AbsolutePosition.X - o.X, dim.AbsolutePosition.Y - o.Y
				local x1, y1 = x0 + dim.AbsoluteSize.X, y0 + dim.AbsoluteSize.Y
				check(x0 <= 0.5 and y0 <= 0.5 and x1 >= v.vp.X - 0.5 and y1 >= v.vp.Y - 0.5,
					tag .. ": the dim covers the whole screen", ("dim x %.0f..%.0f y %.0f..%.0f vs screen 0..%d 0..%d"):format(x0, x1, y0, y1, v.vp.X, v.vp.Y))
				-- at runtime the HUD root is laid out INSIDE the device safe area / below the top bar (that was the bug), so the dim must overhang the
				-- root by at least the inset on each side (and 100 screen px for a device whose insets are larger than the emulated ones)
				local ti0 = Kit.testInsets or { left = 0, right = 0, top = 0, bottom = 0 }
				local topNeed = math.max(GuiService.TopbarInset.Max.Y, ti0.top, 100)
				local nL, nR, nB = math.max(ti0.left, 100), math.max(ti0.right, 100), math.max(ti0.bottom, 100)
				check(x0 <= -nL + 0.5 and y0 <= -topNeed + 0.5 and x1 >= v.vp.X + nR - 0.5 and y1 >= v.vp.Y + nB - 0.5,
					tag .. ": the dim overhangs the root past every inset (left/right/top/bottom)", ("overhang L %.0f R %.0f T %.0f B %.0f"):format(-x0, x1 - v.vp.X, -y0, y1 - v.vp.Y))
				check(dim:IsA("TextButton") and dim.BackgroundColor3 == C.ink and math.abs(dim.BackgroundTransparency - (1 - U.dimAlpha)) < 1e-4,
					tag .. ": the dim keeps its colour and transparency")
				check(dim.ZIndex <= panel.ZIndex and f.ZIndex >= 1, tag .. ": the dim is under the panel")
				local ti = Kit.testInsets or { left = 0, right = 0, top = 0, bottom = 0 }
				local safe = { x0 = ti.left, y0 = math.max(GuiService.TopbarInset.Max.Y, ti.top), x1 = v.vp.X - ti.right, y1 = v.vp.Y - ti.bottom }
				local px0, py0 = panel.AbsolutePosition.X - o.X, panel.AbsolutePosition.Y - o.Y
				local px1, py1 = px0 + panel.AbsoluteSize.X, py0 + panel.AbsoluteSize.Y
				check(px0 >= safe.x0 - 0.5 and py0 >= safe.y0 - 0.5 and px1 <= safe.x1 + 0.5 and py1 <= safe.y1 + 0.5,
					tag .. ": the panel stays inside the safe area", ("panel x %.0f..%.0f y %.0f..%.0f vs safe x %.0f..%.0f y %.0f..%.0f"):format(px0, px1, py0, py1, safe.x0, safe.x1, safe.y0, safe.y1))
				check(dim:IsA("TextButton") and dim.Active ~= false and dim.Visible, tag .. ": the dim is a live button (tap to close)")
			end
			pcall(function() m.close() end)
			Hud.destroy()
		end
	end
end
Kit.testInsets = nil
pcall(function() Hud.destroy() end)
cleanup()
print(("ModalDim: %d passed, %d failed"):format(passed, failed))
print(failed == 0 and "ModalDim: PASS" or "ModalDim: FAIL")
