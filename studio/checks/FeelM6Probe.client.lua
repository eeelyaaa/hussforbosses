if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6-FE-1 REAL-PLAY feel probe (animator-vfx, 2026-11-29). A CLIENT probe, installed by the gate driver as
-- StarterPlayer.StarterPlayerScripts.HFB_FeelM6Probe (guard line stripped) and removed after; Studio only, never ships.
-- It reads what the LIVE Controllers/Feel does in a real play session, sampled at RenderStepped over time (not edit-mode rows):
--   workspace attribute FeelM6Probe = "hit"   for weight 1..4 (HFB_HitWeight forced, one real Feel.play("hit") each): the camera is made
--       Scriptable and held at a fixed base (the case that once drifted 13.7 studs), the hit is played, the camera is sampled every frame
--       for 2.2 s (peak offset, when it came to rest, the final error against the base), then the camera type is given back.
--       Report: { w, peakPos, peakAngDeg, restS, endErr } per weight and `ok` (every endErr < 1e-4, peaks grow 1 -> 4).
--   FeelM6Probe = "bag"   the player must stand within 30 studs of their own bag. For chain 1, 3, 6 (HFB_BagChain forced): one perfect
--       beat 3 on the bag, the pendulum sampled every frame for 3 s (peak degrees, the degrees ~0.6 s later), then 8 s of rest: the body must
--       be exactly at its first CFrame and Size. Report { chain, peak, at06, back } and `ok` (peaks grow, 6 <= 18, at06 ~ half, back).
--   FeelM6Probe = "sold" one bossSold, report what fired.
-- Reports go through Profile.TestReport name "fem6" (< 1 KB) and print "[FeelM6] ...". The gate reads them.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local Net = require(RS:WaitForChild("Shared"):WaitForChild("Net"))
local TestHooks = require(RS.Shared:WaitForChild("TestHooks"))
local Weights = require(RS.Shared:WaitForChild("Weights"))
local Feel = require(script.Parent:WaitForChild("Controllers"):WaitForChild("Feel"))
local lp = Players.LocalPlayer

local function send(t)
	local js = HttpService:JSONEncode(t)
	pcall(function() Net.get("Profile", "TestReport"):FireServer({ name = "fem6", json = js:sub(1, 900) }) end)
	print("[FeelM6] " .. js:sub(1, 900))
end
local function r3(x) return math.floor((x or 0) * 1000 + 0.5) / 1000 end
local function hook(name, v) workspace:SetAttribute(TestHooks.PREFIX .. name, v) end

-- one sampling pass: calls `each(dt)` at RenderStepped (after Feel's own step, which is bound at Camera + 1) for `seconds`
local function sample(seconds, each)
	local t0, conn = os.clock(), nil
	local done = false
	conn = RunService:BindToRenderStep("HFB_FeelM6Probe", Enum.RenderPriority.Camera.Value + 2, function(dt)
		if os.clock() - t0 >= seconds then
			done = true
			return
		end
		each(os.clock() - t0)
	end)
	while not done do task.wait() end
	RunService:UnbindFromRenderStep("HFB_FeelM6Probe")
end

local function probeHit()
	local cam = workspace.CurrentCamera
	local oldType, oldCF = cam.CameraType, cam.CFrame
	local base = oldCF
	local boss = nil
	for _, m in ipairs(game:GetService("CollectionService"):GetTagged("HFB_Boss")) do
		if m:IsA("Model") and m.Parent then boss = m break end
	end
	local from = if boss then boss:GetPivot().Position else (base.Position + base.LookVector * 20)
	local out, okAll, lastPeak = {}, true, -1
	for w = 1, 4 do
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = base
		task.wait(0.4) -- any previous shake gone
		hook("HitWeight", w)
		local peakPos, peakAng, restT = 0, 0, nil
		local fired = Feel.play("hit", { boss = boss, from = from })
		sample(2.2, function(t)
			local off = Feel.cameraOffset()
			local p = off.Position.Magnitude
			local rx, ry, rz = off:ToEulerAnglesXYZ()
			peakPos = math.max(peakPos, p)
			peakAng = math.max(peakAng, math.deg(math.max(math.abs(rx), math.abs(ry), math.abs(rz))))
			if p > 1e-6 then restT = nil elseif restT == nil then restT = t end
		end)
		hook("HitWeight", nil)
		local err = (cam.CFrame.Position - base.Position).Magnitude
		local ang = math.deg(math.acos(math.clamp(cam.CFrame.LookVector:Dot(base.LookVector), -1, 1)))
		local good = err < 1e-4 and ang < 0.01 and peakPos > lastPeak - 1e-9
		okAll = okAll and good
		lastPeak = peakPos
		table.insert(out, { w = w, peakPos = r3(peakPos), peakAng = r3(peakAng), restS = r3(restT or 9), endErr = err, fired = fired.trauma and "T" or "-" })
	end
	cam.CameraType, cam.CFrame = oldType, oldCF
	send({ probe = "hit", ok = okAll, rows = out })
end

local function myBag()
	local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	local plots = workspace:FindFirstChild("Plots")
	if not (root and plots) then return nil end
	local best, bd = nil, 30
	for _, plot in ipairs(plots:GetChildren()) do
		local b = plot:FindFirstChild("Bag")
		local body = b and b:FindFirstChild("Body")
		if body and body:IsA("BasePart") and (body.Position - root.Position).Magnitude < bd then best, bd = body, (body.Position - root.Position).Magnitude end
	end
	return best
end

local function probeBag()
	local body = myBag()
	if not body then send({ probe = "bag", ok = false, why = "UNVERIFIED: not within 30 studs of the own bag" }) return end
	local cf0, size0 = body.CFrame, body.Size
	local out, okAll, lastPeak = {}, true, 0
	for _, c in ipairs({ 1, 3, 6 }) do
		task.wait(1.5)
		hook("BagChain", c)
		local chain = Weights.forcedChain() or c
		local bb = Weights.bagBeat("perfect", 3, chain)
		Feel.play("bagHitBig", { n = 3, big = true, chain = chain, amp = Weights.bagAmp(chain), grade = "perfect", beat = 3, auto = false, own = true, trauma = bb and bb.trauma })
		local peak, at06 = math.abs(Feel.bagSwing(body)), 0
		sample(3, function(t)
			local a = math.abs(Feel.bagSwing(body))
			peak = math.max(peak, a)
			if t >= 0.5 and t <= 0.7 then at06 = math.max(at06, a) end
		end)
		hook("BagChain", nil)
		task.wait(8)
		local back = body.CFrame == cf0 and body.Size == size0
		local grows = peak > lastPeak
		okAll = okAll and back and grows and peak <= 18 + 1e-6
		lastPeak = peak
		table.insert(out, { chain = chain, peak = r3(peak), at06 = r3(at06), back = back })
	end
	send({ probe = "bag", ok = okAll, rows = out })
end

local function onProbe()
	local v = workspace:GetAttribute("FeelM6Probe")
	if typeof(v) ~= "string" or v == "" then return end
	workspace:SetAttribute("FeelM6Probe", nil)
	local ok, err = pcall(function()
		if v == "hit" then probeHit()
		elseif v == "bag" then probeBag()
		elseif v == "sold" then
			local f = Feel.play("bossSold", { cash = 100 })
			send({ probe = "sold", fired = f })
		end
	end)
	if not ok then send({ probe = v, ok = false, err = tostring(err) }) end
end
workspace:GetAttributeChangedSignal("FeelM6Probe"):Connect(function() task.spawn(onProbe) end)
task.spawn(onProbe)
