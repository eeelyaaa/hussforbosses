if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- LOCKED-SPOTS check (gui-lockedspots, 2026-12-02). Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/LockedSpots.lua")
-- Controllers/LockedSpots on a throw-away Plots.Plot97 (17 spots of 8 x 8): labels on exactly the locked spots of the owner's plot at 0, 1 and 5
-- rebirths and with / without the Extra Spots pass; gone after a live unlock; sized in studs; the tap routes to the right card; no remote.
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SPS = StarterPlayer:WaitForChild("StarterPlayerScripts")
local LS = require(SPS.Controllers.LockedSpots)
local Config = require(ReplicatedStorage.Shared.Config)
local Skin = require(ReplicatedStorage.Shared.Skin)
local N = Skin.Names

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then passed += 1 else failed += 1; print(("LockedSpots: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or "")) end
end

local made = false
local plots = workspace:FindFirstChild("Plots")
if not plots then plots = Instance.new("Folder"); plots.Name = "Plots"; plots.Parent = workspace; made = true end
local plot = Instance.new("Model"); plot.Name = "Plot97"; plot.Parent = plots
for i = 1, 17 do
	local p = Instance.new("Part"); p.Name = "Spot_" .. i; p.Anchored = true; p.Size = Vector3.new(8, 1, 8)
	p.Position = Vector3.new(((i - 1) % 5) * 12, 0.5, math.floor((i - 1) / 5) * 12); p.Parent = plot
end
local ME, OTHER = 424242, 515151
LS._me = ME
local opened = {}
LS._openers = { shop = function(k) table.insert(opened, "shop:" .. k) end, rebirth = function() table.insert(opened, "rebirth") end }

local function state(rebirths, extra, owner)
	local u = {}
	for i = 1, 17 do u[i] = i <= 10 + rebirths or (extra and i >= 16) end
	return { plotId = 97, ownerUserId = owner or ME, unlocked = u, extraSpots = extra, rebirthSpots = rebirths, spots = {} }
end
local function keys()
	local t = {}
	for k in pairs(LS.snapshot()) do table.insert(t, tonumber(string.match(k, ":(%d+)$"))) end
	table.sort(t)
	return table.concat(t, ",")
end

-- 1. 0 rebirths, no pass: 11..17
LS.apply(state(0, false))
check(keys() == "11,12,13,14,15,16,17", "a0 no rebirth, no pass: labels on 11 to 17", keys())
local snap = LS.snapshot()
check(snap["97:11"].text == "REBIRTH 1" and snap["97:15"].text == "REBIRTH 5", "a1 spot 11 reads REBIRTH 1, spot 15 REBIRTH 5", snap["97:11"].text .. " / " .. snap["97:15"].text)
check(snap["97:16"].text == "EXTRA SPOTS" and snap["97:17"].text == "EXTRA SPOTS" and type(snap["97:16"].sub) == "string" and snap["97:16"].sub:find("R%$") ~= nil, "a2 spots 16 and 17 read EXTRA SPOTS over an R$ line", snap["97:16"].sub)
-- 2. 1 rebirth
LS.apply(state(1, false))
check(keys() == "12,13,14,15,16,17", "b 1 rebirth: 11 loses its label", keys())
-- 3. 5 rebirths
LS.apply(state(5, false))
check(keys() == "16,17", "c 5 rebirths: only the two Extra Spots labels", keys())
-- 4. the pass, live
LS.apply(state(5, true))
check(keys() == "", "d the pass bought live: both labels gone", keys())
check(#plot.Parent.Parent:FindFirstChild("HFB_LockedSpots"):GetChildren() == 0, "d2 their hit parts and prompts went with them")
-- 5. the pass without rebirths: 11..15 stay, 16 / 17 not
LS.apply(state(0, true))
check(keys() == "11,12,13,14,15", "e the pass with no rebirth: 11 to 15 only", keys())
-- 6. a live rebirth unlock
LS.apply(state(0, false)); LS.apply(state(1, false))
check(snap ~= nil and LS.snapshot()["97:11"] == nil and LS.snapshot()["97:12"] ~= nil, "f a live rebirth: 11's label is gone the same message, 12 stays")
-- 7. a visitor's view: nobody else's plot
LS.apply(state(0, false, OTHER))
check(keys() == "", "g someone else's plot: no labels (TEAM CALL: owner only)", keys())
LS.apply(state(0, false))
-- 7b. near only (the manager, 2026-12-02): hidden by default, shown within SHOW_WITHIN of the spot's edge, hidden again leaving
check(LS.SHOW_WITHIN == 5, "k0 SHOW_WITHIN is 5")
local spot12 = plot.Spot_12
local function standAt(dx) LS._rootPos = spot12.Position + Vector3.new(4 + dx, 3, 0) end -- dx studs past the spot's +X edge
standAt(40); LS.step(1)
check(next(LS.snapshot()) ~= nil and not LS.snapshot()["97:12"].shown and workspace.HFB_LockedSpots["Locked_97:12"].LockedLabel.Enabled == false, "k1 far away: every label hidden")
standAt(4.9); LS.step(1)
local s12 = LS.snapshot()["97:12"]
check(s12.shown and s12.alpha == 1 and workspace.HFB_LockedSpots["Locked_97:12"].LockedLabel.Enabled, "k2 4.9 studs from the edge: the label shows", s12.alpha)
check(not LS.snapshot()["97:15"].shown and not LS.snapshot()["97:17"].shown, "k3 spots farther away stay hidden (13, 4 studs gap, is itself within 5 of this point)")
check(workspace.HFB_LockedSpots["Locked_97:12"].ClickDetector.MaxActivationDistance > 0 and workspace.HFB_LockedSpots["Locked_97:12"].HFB_LockedSpot.Enabled, "k4 shown: tap target and prompt are on")
standAt(5.2); LS.step(1)
check(LS.snapshot()["97:12"].shown, "k5 5.2 studs: still shown (half a stud of hysteresis)")
standAt(6); LS.step(1)
check(not LS.snapshot()["97:12"].shown and workspace.HFB_LockedSpots["Locked_97:12"].ClickDetector.MaxActivationDistance == 0 and not workspace.HFB_LockedSpots["Locked_97:12"].HFB_LockedSpot.Enabled, "k6 6 studs: hidden again, tap target and prompt off")
standAt(2); LS.step(0.05)
local mid = LS.snapshot()["97:12"]
check(mid.alpha > 0 and mid.alpha < 1, "k7 a quick fade, not a snap (alpha after 0.05 s)", mid.alpha)
check(LS.edgeDistance(spot12.Position + Vector3.new(4, 0, 0), spot12) == 0 and math.abs(LS.edgeDistance(spot12.Position + Vector3.new(9, 0, 0), spot12) - 5) < 1e-6, "k8 distance is to the edge: on the spot 0, 9 studs from the centre 5")
for i = 11, 17 do standAt(0); LS._rootPos = plot["Spot_" .. i].Position + Vector3.new(0, 3, 0) end
LS.step(1)

-- 8. studs, never pixels
local folder = workspace:FindFirstChild("HFB_LockedSpots")
local guis = 0
for _, g in ipairs(folder:GetDescendants()) do
	if g:IsA("BillboardGui") then
		guis += 1
		check(g.Size.X.Offset == 0 and g.Size.Y.Offset == 0 and g.Size.X.Scale > 0 and g.Size.X.Scale <= 8 and not g.AlwaysOnTop and g.MaxDistance <= 150, "h BillboardGui in studs (" .. g.Size.X.Scale .. " x " .. g.Size.Y.Scale .. "), not on top", g.Parent.Name)
	end
end
check(guis == 7, "h2 seven labels drawn", guis)
for _, g in ipairs(folder:GetDescendants()) do
	if g:IsA("TextLabel") then
		check(g.TextScaled and g.Text ~= "" and g.Text ~= "REBIRTH" , "h3 text scaled and not empty: " .. g.Text)
	end
end
-- 9. the tap: ClickDetector and prompt on the hit part, routed by kind
local hit16, hit12 = folder:FindFirstChild("Locked_97:16"), folder:FindFirstChild("Locked_97:12")
check(hit16 and hit16:FindFirstChildOfClass("ClickDetector") and hit16:FindFirstChildOfClass("ProximityPrompt"), "i1 a tap target (ClickDetector) and a prompt (E / gamepad X) on the Extra Spots hit part")
local pr = hit16 and hit16:FindFirstChildOfClass("ProximityPrompt")
check(pr and pr.GamepadKeyCode == Enum.KeyCode.ButtonX and pr.HoldDuration == 0 and pr.ActionText == N.ui.lockedSpots.extraAction, "i2 the prompt: X on a pad, no hold, the skin's words")
opened = {}
LS.activate(97, 17)
check(opened[1] == "shop:" .. Config.Base.EXTRA_PASS and opened[#opened] == "shop:" .. Config.Base.EXTRA_PASS, "i3 EXTRA SPOTS opens the Extra Spots pass card", table.concat(opened, ","))
opened = {}
LS.activate(97, 12)
check(opened[1] == "rebirth" and #opened == 1, "i4 REBIRTH n opens the Rebirth screen", table.concat(opened, ","))
opened = {}
LS.activate(97, 3)
check(#opened == 0, "i5 an ordinary spot does nothing")
-- 10. source scans: nothing sent, nothing bought; the shop opens ON a card, never buys
local src = SPS.Controllers.LockedSpots.Source
check(not src:find("FireServer") and not src:find("InvokeServer") and not src:find("%.buy%("), "j1 no remote sent, nothing bought from the label")
local ssrc = SPS.Ui.Shop.Source
check(ssrc:find("function Shop.openAt", 1, true) ~= nil and ssrc:find("cardY[it.key] = y", 1, true) ~= nil, "j2 Ui/Shop.openAt scrolls to the card's row")
check(typeof(require(SPS.Ui.Shop).openAt) == "function", "j3 Shop.openAt exists")
check(N.ui.lockedSpots.rebirth:find("{n}", 1, true) ~= nil and N.ui.lockedSpots.extra ~= nil, "j4 the skin holds the strings")

-- clean up
LS.apply(state(10, true))
LS._me, LS._openers, LS._rootPos = nil, nil, nil
plot:Destroy()
if made then plots:Destroy() end
if workspace:FindFirstChild("HFB_LockedSpots") then workspace.HFB_LockedSpots:Destroy() end
print(("LockedSpots: %d passed, %d failed"):format(passed, failed))
