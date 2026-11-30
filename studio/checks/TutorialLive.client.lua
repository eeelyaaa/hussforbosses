if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5 TUT-FIX (scripter-tutfix, 2026-11-29): the tutorial in a REAL play session, read from the CLIENT. Source of the LocalScript
-- ReplicatedFirst.HFB_TutorialLive that studio/checks/TutorialLive.lua installs (first line stripped). This is the check that would
-- have caught the G2 bug (the join's Tutorial.State was lost: the overlay was never drawn; ScreensTutorial passed 6058 rows in edit
-- mode because it calls the overlay directly). Lines go to the server (RemoteEvent ReplicatedStorage.TutorialLive).
-- Workspace attribute TutorialLiveMode (set in edit mode before play; not a game hook, removed after):
--   "walk"   (default) a fresh in-memory profile (HFB_SaveOff) plays ALL 14 steps as a player would: walks onto the bag pad, a one-huss
--            release, a three, Power to the goal, walks to the Bag Brute, counters the 2.0 s wind-up, wins, carries home, places,
--            collects, opens the boss panel and upgrades, opens Upgrades, waits through Pets/Rebirth, presses CLAIM. At every step:
--            L  the overlay is drawn (screen steps: dim + hole + rim + bouncing arrow; world steps: the vignette + the voxel arrow)
--            H  each hole against its real target (a GUI target's AbsolutePosition/Size + HOLE_PAD; a world point's projection): <= 4 px
--            W  the voxel arrow over the right world point (<= 1.5 studs flat)
--            S  the speech plate's line (the Names key's text), fitting (TextFits) and inside the screen; Skip only from T5
--            C  the step completes on the player's action
--            V  the GUI holes and the plate again at 874x402 and 640x300 (the HUD's and the overlay's viewport override) and desktop
--            Z  zone cards: one on the way into zone 1, none on the way out
--            E  after CLAIM: nothing of the tutorial left on screen (dim, plate, arrow, voxel arrow); Rewards opened
--   "skip"   T5 (HFB_TutorialStep 5 through the server listener), the Skip button, its confirm, SKIP: everything cleared, done
--   "watch"  draws nothing itself: reports every State and what is drawn each second (the rejoin / done-profile runs drive the server)
--   M6-BUG (2026-11-29, verification/m6-playtest-bugs.md):
--   "bagpad" N3: T1 onto the pad, then off and back on 3x at T2 and 2x at T3: the Huss spotlight and line come back each time
--   "invite" N6 client half (+ N5 level labels): CanSendGameInviteAsync, the Invite card's text before / after INVITE and after the
--            server half's grants (run with HFB_ReferredBy and the play-mode server script in the verification file)
--   walk + Workspace attribute TutorialLivePost = true: N8, two more minutes after CLAIM (toasts measured, open screens, input sinks,
--            movement, the goal arrow, following it to the next goal's boss)
--   every mode: N1, a seam sampler on every rendered frame (dim cells on whole pixels, no gap between touching cells)
-- Every hole and rect is compared in SCREEN px (a gui that does not IgnoreGuiInset is moved by the inset), so an inset bug shows.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LogService = game:GetService("LogService")
local GuiService = game:GetService("GuiService")
local CollectionService = game:GetService("CollectionService")
local ev = RS:WaitForChild("TutorialLive", 30)
local lp = Players.LocalPlayer
local T0 = os.clock()
local fails, passes = 0, 0
local function say(line) if ev then ev:FireServer(line) end end
local function check(label, ok, extra)
	if ok then passes += 1 else fails += 1 end
	say((ok and "PASS " or "FAIL ") .. label .. (extra ~= nil and (" (" .. tostring(extra) .. ")") or ""))
end
local function info(l) say("INFO " .. l) end
LogService.MessageOut:Connect(function(msg, kind)
	if kind == Enum.MessageType.MessageWarning or kind == Enum.MessageType.MessageError then
		say("LOG " .. kind.Name .. " " .. string.sub(msg, 1, 240))
	end
end)

local MODE = workspace:GetAttribute("TutorialLiveMode")
if MODE ~= "walk" and MODE ~= "skip" and MODE ~= "watch" and MODE ~= "bagpad" and MODE ~= "invite" then
	return -- installed but not armed: a probe left in the place does nothing
end
local states = {} -- every State the probe heard
local function cmd(hook, value) say("CMD " .. hook .. "=" .. tostring(value)) end

local function main()
	local ps = lp:WaitForChild("PlayerScripts")
	local C = ps:WaitForChild("Controllers", 30)
	local U = ps:WaitForChild("Ui", 30)
	local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
	local Net = require(RS.Shared.Net)
	local Skin = require(RS.Shared.Skin)
	local Ctl = require(C:WaitForChild("Tutorial"))
	local Arrow = require(C:WaitForChild("Arrow"))
	local FightC = require(C:WaitForChild("Fight"))
	local CarryC = require(C:WaitForChild("Carry"))
	local BV = require(C:WaitForChild("BossVisuals"))
	local Ui = require(U:WaitForChild("Tutorial"))
	local Hud = require(U:WaitForChild("Hud"))
	local Kit = require(U:WaitForChild("Kit"))
	local HB = require(U:WaitForChild("HussButton"))
	local HBar = require(U:WaitForChild("HussBar"))
	local ZC = require(U:WaitForChild("ZoneCard"))
	local BossPanel = require(U:WaitForChild("BossPanel"))
	local TU = Config.Funnel.TUT_UI
	local STEPS = Config.Tutorial.STEPS
	local NT = Skin.Names.ui.tutorial
	Net.get("Tutorial", "State").OnClientEvent:Connect(function(s)
		if typeof(s) == "table" then
			table.insert(states, { t = os.clock() - T0, step = s.step, done = s.done })
			say(("STATE step=%s done=%s sub=%s t=%.1f"):format(tostring(s.step), tostring(s.done), tostring(s.sub), os.clock() - T0))
		end
	end)
	local char = lp.Character or lp.CharacterAdded:Wait()
	local root = char:WaitForChild("HumanoidRootPart", 20)
	local cam = workspace.CurrentCamera

	-- ------------------------------------------------ helpers
	local function hook(name, v) workspace:SetAttribute("HFB_" .. name, v) end -- client hooks: read locally by the client
	local function stepNow(): number
		local s = Ctl.state()
		if not s or s.done == true then return 0 end
		return tonumber(s.step) or 0
	end
	local function waitStep(want: number, timeout: number): boolean
		local t = os.clock()
		while os.clock() - t < timeout do
			if stepNow() == want or (want == 0 and Ctl.state() and Ctl.state().done == true) then return true end
			task.wait(0.1)
		end
		return false
	end
	local function waitFor(fn, timeout: number): boolean
		local t = os.clock()
		while os.clock() - t < timeout do
			local ok, v = pcall(fn)
			if ok and v then return true end
			task.wait(0.1)
		end
		return false
	end
	local function tp(pos: Vector3)
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
	end
	-- walking (a carrier may not teleport: Systems/Carry pulls it back): the path, waypoint by waypoint, as a player would walk it
	local hum = char:WaitForChild("Humanoid", 10)
	local function walkTo(pos: Vector3, timeout: number): boolean
		local PFS = game:GetService("PathfindingService")
		local t = os.clock()
		local path = PFS:CreatePath({ AgentRadius = 2.5, AgentHeight = 5, AgentCanJump = true })
		local ok = pcall(function() path:ComputeAsync(root.Position, pos) end)
		local wps = (ok and path.Status == Enum.PathStatus.Success) and path:GetWaypoints() or nil
		if not wps then
			info("walk: no path (" .. tostring(path.Status) .. "), walking straight")
			wps = { { Position = pos, Action = Enum.PathWaypointAction.Walk } }
		end
		for _, w in ipairs(wps) do
			if os.clock() - t > timeout then return false end
			if w.Action == Enum.PathWaypointAction.Jump then hum.Jump = true end
			hum:MoveTo(w.Position)
			local t1 = os.clock()
			while os.clock() - t1 < 6 and os.clock() - t < timeout do
				local d = Vector2.new(root.Position.X - w.Position.X, root.Position.Z - w.Position.Z).Magnitude
				if d < 3 then break end
				task.wait(0.1)
			end
		end
		return Vector2.new(root.Position.X - pos.X, root.Position.Z - pos.Z).Magnitude < 6
	end
	local function own(tag: string, spot: number?, glowOnly: boolean?)
		for _, p in ipairs(CollectionService:GetTagged(tag)) do
			local plot = p.Parent
			if p:IsA("BasePart") and plot and plot:GetAttribute("OwnerUserId") == lp.UserId and (spot == nil or p:GetAttribute("SpotIndex") == spot) then
				if not glowOnly or p:GetAttribute("Glow") == true then return p end
			end
		end
		return nil
	end
	local function top(p: BasePart): Vector3 return p.Position + Vector3.new(0, p.Size.Y / 2, 0) end
	local function screenRect(o: GuiObject)
		-- AbsolutePosition is measured from the top-left BELOW the inset for every ScreenGui (an IgnoreGuiInset root at the screen's
		-- top reads y = -inset: measured in this check's first run, 58 px in Studio), so the screen point is AbsolutePosition + inset
		local off = GuiService:GetGuiInset()
		local p, a = o.AbsolutePosition + off, o.AbsoluteSize
		return { x0 = p.X, y0 = p.Y, x1 = p.X + a.X, y1 = p.Y + a.Y }
	end
	local function fmt(r) return r and ("(%.0f,%.0f)-(%.0f,%.0f)"):format(r.x0, r.y0, r.x1, r.y1) or "nil" end
	local function holesScreen()
		local snap = Ui.snapshot()
		local ro = Ui.root()
		if not ro then return {}, snap end
		local o = screenRect(ro)
		local s = Kit.scale()
		local out = {}
		for _, h in ipairs(snap.holes or {}) do
			local c = h.cur
			table.insert(out, { x0 = o.x0 + c.x0 * s, y0 = o.y0 + c.y0 * s, x1 = o.x0 + c.x1 * s, y1 = o.y0 + c.y1 * s })
		end
		return out, snap
	end
	local function maxDiff(a, b) return math.max(math.abs(a.x0 - b.x0), math.abs(a.y0 - b.y0), math.abs(a.x1 - b.x1), math.abs(a.y1 - b.y1)) end
	local function centreDiff(a, b)
		return (Vector2.new((a.x0 + a.x1) / 2, (a.y0 + a.y1) / 2) - Vector2.new((b.x0 + b.x1) / 2, (b.y0 + b.y1) / 2)).Magnitude
	end
	-- the hole a GUI target should get, in screen px
	local function expectGui(o: GuiObject)
		local r = screenRect(o)
		local p = TU.HOLE_PAD * Kit.scale()
		return { x0 = r.x0 - p, y0 = r.y0 - p, x1 = r.x1 + p, y1 = r.y1 + p }
	end
	local function project(v: any)
		local pts = {}
		if typeof(v) == "Vector3" then
			pts = { v }
		elseif typeof(v) == "Instance" and v:IsA("Model") then
			local cf, size = v:GetBoundingBox()
			for _, sx in ipairs({ -0.5, 0.5 }) do for _, sy in ipairs({ -0.5, 0.5 }) do for _, sz in ipairs({ -0.5, 0.5 }) do
				table.insert(pts, (cf * CFrame.new(size.X * sx, size.Y * sy, size.Z * sz)).Position)
			end end end
		else
			return nil
		end
		local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
		for _, p in ipairs(pts) do
			local q = cam:WorldToViewportPoint(p)
			if q.Z > 0 then x0, y0, x1, y1 = math.min(x0, q.X), math.min(y0, q.Y), math.max(x1, q.X), math.max(y1, q.Y) end
		end
		if x0 == math.huge then return nil end
		return { x0 = x0, y0 = y0, x1 = x1, y1 = y1 }
	end
	-- each expected rect matched to its nearest drawn hole
	local function matchHoles(tag: string, expects: { any }, mode: string)
		local holes = holesScreen()
		for _, e in ipairs(expects) do
			local best, bd = nil, math.huge
			for _, h in ipairs(holes) do
				local d = if mode == "centre" then centreDiff(h, e.r) else maxDiff(h, e.r)
				if d < bd then best, bd = h, d end
			end
			check(("%s H hole on %s within 4 px"):format(tag, e.name), best ~= nil and bd <= 4, ("%s %.1f px: hole %s target %s"):format(mode, bd, fmt(best), fmt(e.r)))
		end
	end
	-- key = the Names.ui.tutorial key this step must say (nil: no plate). The drawn line must be the controller's filled line and
	-- carry the key's own words (its text up to the first {placeholder}).
	local function plateCheck(tag: string, key: string?)
		local snap = Ui.snapshot()
		local gui = lp.PlayerGui:FindFirstChild("HFB_Tutorial")
		local lab = gui and gui:FindFirstChild("Line", true)
		if key == nil then
			check(tag .. " S no speech plate on this step", snap.plate == nil, snap.line)
			return
		end
		local tmpl = NT[key] or ("<no Names key " .. key .. ">")
		local lit = string.split(tmpl, "{")[1] or ""
		lit = string.upper((string.gsub(lit, "%s+$", "")))
		local filled = string.upper(Ctl.snapshot().line or "")
		check(tag .. " S the line is the step's text (" .. key .. ")", snap.line ~= "" and snap.line == filled and string.find(snap.line, lit, 1, true) ~= nil, snap.line)
		local fits = lab and lab:IsA("TextLabel") and lab.TextFits
		local pr = snap.plate
		local rs = snap.rootSize
		local inside = pr and rs and pr.x0 >= -0.5 and pr.y0 >= -0.5 and pr.x1 <= rs.X + 0.5 and pr.y1 <= rs.Y + 0.5
		check(tag .. " S the line fits its plate and the plate is on screen", fits == true and inside == true, ("fits %s plate %s root %s"):format(tostring(fits), fmt(pr), tostring(rs)))
	end
	local function fillKey(key: string): string
		local t = NT[key] or ""
		return t
	end
	local VPS = { { "874x402", Vector2.new(874, 402) }, { "640x300", Vector2.new(640, 300) } }
	local function atSizes(tag: string, fn)
		fn(tag .. " [desktop]")
		for _, v in ipairs(VPS) do
			Hud.setViewport(v[2], false)
			Ui.setViewport(v[2], false)
			task.wait(0.6)
			fn(tag .. " [" .. v[1] .. "]")
		end
		Hud.setViewport(nil, nil)
		Ui.setViewport(nil, nil)
		task.wait(0.4)
	end
	local function overlayCheck(tag: string, n: number)
		local snap = Ui.snapshot()
		local row = STEPS[n]
		local kind = row.kind
		if n == 4 or n == 5 or n == 7 or n == 8 or n == 9 or n == 10 then kind = "world" end
		if kind == "screen" and n ~= 14 then
			local want = (n == 6) and 0.4 or Config.Tutorial.DIM
			check(tag .. " L screen step: dimmed with a hole and the bouncing arrow", snap.active and math.abs(snap.dimLevel - want) < 0.02 and #snap.holes >= 1 and snap.dimFrames > 0 and snap.arrowShown,
				("dim %.2f holes %d frames %d arrow %s"):format(snap.dimLevel, #snap.holes, snap.dimFrames, tostring(snap.arrowShown)))
		elseif n ~= 14 then
			check(tag .. " L world step: the vignette, no full dim", snap.active and snap.vigLevel > 0.2 and snap.dimLevel < 0.01, ("vig %.2f dim %.2f"):format(snap.vigLevel, snap.dimLevel))
		end
		check(tag .. " S Skip shown only from T5", snap.skipShown == (n >= Config.Tutorial.SKIP_FROM and n < 14), snap.skipShown)
		return snap
	end
	-- ------------------------------------------------ TUT-FIX-2 rows (the orchestrator's play look: a card over T1, the hole read as a
	-- stud panel, the arrow on the card). 138 rows passed with that on screen because every row asked about the OVERLAY; none asked what
	-- ELSE was on the screen, or what the player could see through the hole.
	--   M  nothing else is open: no modal (except the one the step itself opens), no celebration card, no zone card, no event big
	--      plate, no Starter offer, no "While you were away"; no other screen layer above the tutorial's ScreenGui
	--   O  the hole is a clear cut-out: the rim frames are empty (BackgroundTransparency 1, only a UICorner and a UIStroke, no stud
	--      layer), no dim cell covers the hole's inside, and no other screen's card crosses it
	--   A  the screen arrow's tip is within 12 px of its hole (the target's spotlight), points at it, and is not on the avatar
	--   R  the three hard dim steps (15 / 30 / 45 percent at a 60 percent dim) are drawn
	local function heldK() return (type(Ctl.heldKeys) == "function" and Ctl.heldKeys()) or {} end
	local Offline = require(U:WaitForChild("Offline"))
	local StarterOffer = require(U:WaitForChild("StarterOffer"))
	local EB = require(U:WaitForChild("EventBanner"))
	local function inter(a, b) return math.min(a.x1, b.x1) - math.max(a.x0, b.x0) > 1 and math.min(a.y1, b.y1) - math.max(a.y0, b.y0) > 1 end
	local function opaque(o)
		if not o:IsA("GuiObject") or not o.Visible then return false end
		if o.BackgroundTransparency < 0.98 then return true end
		if (o:IsA("ImageLabel") or o:IsA("ImageButton")) and o.Image ~= "" and o.ImageTransparency < 0.98 then return true end
		return false
	end
	local function visibleChain(o)
		local c = o
		while c and not c:IsA("ScreenGui") do
			if c:IsA("GuiObject") and not c.Visible then return false end
			c = c.Parent
		end
		return c ~= nil and c.Enabled
	end
	local function cleanCheck(tag: string, allow: { [string]: boolean }?)
		allow = allow or {}
		local tg = lp.PlayerGui:FindFirstChild("HFB_Tutorial")
		local tOrder = tg and tg.DisplayOrder or -1
		local open = {}
		local layer, topL = Hud.layer(), Hud.topLayer()
		for _, c in ipairs(layer and layer:GetChildren() or {}) do
			local nm = string.match(c.Name, "^Modal_(.+)$")
			if nm and c:IsA("GuiObject") and c.Visible and not allow[nm] then table.insert(open, c.Name) end
		end
		for _, c in ipairs(topL and topL:GetChildren() or {}) do
			if c:IsA("GuiObject") and c.Visible and c.Name == "Celebrate" and not allow.Celebrate then table.insert(open, "Celebrate") end
		end
		if Kit.celebrateActive() and not allow.Celebrate and not table.find(open, "Celebrate") then table.insert(open, "celebrateActive") end
		if ZC.busy() then table.insert(open, "ZoneCard(" .. tostring(ZC.snapshot().kind) .. ")") end
		local okE, eb = pcall(EB.snapshot)
		if okE and type(eb) == "table" and type(eb.stage) == "table" then table.insert(open, "EventBanner(" .. tostring(eb.stage.kind) .. " " .. tostring(eb.stage.key) .. ")") end
		if okE and type(eb) == "table" and eb.cardOpen then table.insert(open, "EventCard") end
		if StarterOffer.isOpen() then table.insert(open, "StarterOffer") end
		if Offline.isOpen() then table.insert(open, "Offline") end
		check(tag .. " M nothing else open over the tutorial", #open == 0, #open > 0 and table.concat(open, ",") or ("held: " .. table.concat(heldK(), ",")))
		local above = {}
		for _, g in ipairs(lp.PlayerGui:GetChildren()) do
			if g:IsA("ScreenGui") and g ~= tg and g.Enabled and g.DisplayOrder >= tOrder then
				for _, d in ipairs(g:GetDescendants()) do
					if d:IsA("GuiObject") and opaque(d) and visibleChain(d) and d.AbsoluteSize.X > 60 and d.AbsoluteSize.Y > 60 then
						table.insert(above, g.Name .. "/" .. d.Name) break
					end
				end
			end
		end
		check(tag .. " M no screen layer above the tutorial's (DisplayOrder " .. tOrder .. ")", #above == 0, table.concat(above, ","))
	end
	local function holeClearCheck(tag: string, allow)
		allow = allow or {}
		local holes, snap = holesScreen()
		if #holes == 0 then return end
		local tg = lp.PlayerGui:FindFirstChild("HFB_Tutorial")
		local bad = {}
		for _, d in ipairs(tg:GetDescendants()) do
			if d:IsA("GuiObject") and (d.Name == "Rim" or d.Name == "RimInk") then
				local extra = 0
				for _, c in ipairs(d:GetChildren()) do if not (c:IsA("UICorner") or c:IsA("UIStroke")) then extra += 1 end end
				if d.BackgroundTransparency < 1 or extra > 0 then table.insert(bad, d.Name .. " bt " .. d.BackgroundTransparency .. " kids " .. extra) end
			end
		end
		for i, h in ipairs(holes) do
			local inner = { x0 = h.x0 + 4, y0 = h.y0 + 4, x1 = h.x1 - 4, y1 = h.y1 - 4 }
			for _, d in ipairs(tg:GetDescendants()) do
				if d:IsA("Frame") and d.Name == "Dim" and opaque(d) and visibleChain(d) and inter(screenRect(d), inner) then
					table.insert(bad, ("hole %d: a dim cell %s"):format(i, fmt(screenRect(d))))
				end
			end
			local layer, topL = Hud.layer(), Hud.topLayer()
			for _, par in ipairs({ layer, topL }) do
				for _, c in ipairs(par and par:GetChildren() or {}) do
					local mName = string.match(c.Name, "^Modal_(.+)$")
						-- the step's own screen (the boss panel at T11, Upgrades at T12) holds the target: its backdrop is under the hole by design
						if c:IsA("GuiObject") and c.Visible and ((mName and not allow[mName]) or (c.Name == "Celebrate" and not allow.Celebrate)) then
						for _, d in ipairs(c:GetDescendants()) do
							if opaque(d) and visibleChain(d) and d.AbsoluteSize.X > 40 and inter(screenRect(d), inner) then
								table.insert(bad, ("hole %d: %s"):format(i, d:GetFullName())) break
							end
						end
					end
				end
			end
		end
		check(tag .. " O the hole is a clear cut-out (empty rim, nothing drawn inside it)", #bad == 0, #bad > 0 and table.concat(bad, "; ", 1, math.min(#bad, 4)) or ("%d holes"):format(#holes))
		local lv = snap.dimLevel or 0
		if lv > 0.05 then
			local seen = {}
			for _, d in ipairs(tg:GetDescendants()) do
				if d:IsA("Frame") and d.Name == "Dim" and d.Visible then
					local op = 1 - d.BackgroundTransparency
					for k = 1, 3 do if math.abs(op - lv * k / 4) < 0.01 then seen[k] = true end end
				end
			end
			check(tag .. " R the three dim steps around the hole are drawn", seen[1] and seen[2] and seen[3],
				("dim %.2f: %.2f %s, %.2f %s, %.2f %s"):format(lv, lv / 4, tostring(seen[1]), lv / 2, tostring(seen[2]), lv * 3 / 4, tostring(seen[3])))
		end
	end
	local function arrowTipCheck(tag: string)
		local holes, snap = holesScreen()
		if not snap.arrowShown or #holes == 0 then
			check(tag .. " A the screen arrow shows at the hole", false, "arrow " .. tostring(snap.arrowShown) .. " holes " .. #holes)
			return
		end
		local gui = lp.PlayerGui:FindFirstChild("HFB_Tutorial")
		local holder = gui and gui:FindFirstChild("Arrow", true)
		local r = screenRect(holder)
		local cx, cy = (r.x0 + r.x1) / 2, (r.y0 + r.y1) / 2
		local half = (r.x1 - r.x0) / 2
		local dir = ({ above = Vector2.new(0, 1), below = Vector2.new(0, -1), left = Vector2.new(1, 0), right = Vector2.new(-1, 0) })[snap.arrowSide] or Vector2.zero
		local tip = Vector2.new(cx, cy) + dir * half
		local h = holes[1]
		local dx = math.max(h.x0 - tip.X, 0, tip.X - h.x1)
		local dy = math.max(h.y0 - tip.Y, 0, tip.Y - h.y1)
		local d = math.max(dx, dy)
		local toward = Vector2.new((h.x0 + h.x1) / 2, (h.y0 + h.y1) / 2) - Vector2.new(cx, cy)
		local pointsAt = toward.Magnitude < 1 or toward.Unit:Dot(dir) > 0.5
		check(tag .. " A the arrow tip is within 12 px of its hole and points at it", d <= 12 and pointsAt, ("side %s tip (%.0f,%.0f) hole %s %.1f px"):format(tostring(snap.arrowSide), tip.X, tip.Y, fmt(h), d))
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then
			local v = cam:WorldToViewportPoint(hrp.Position)
			local onIt = v.Z > 0 and v.X > r.x0 and v.X < r.x1 and v.Y > r.y0 and v.Y < r.y1
			check(tag .. " A the arrow is not on the avatar", not onIt, ("avatar (%.0f,%.0f) arrow %s"):format(v.X, v.Y, fmt(r)))
		end
	end
	local function screenStepChecks(tag: string, allow)
		cleanCheck(tag, allow)
		holeClearCheck(tag, allow)
		arrowTipCheck(tag)
	end
	local function arrowCheck(tag: string, want: Vector3?, name: string?)
		task.wait(0.3)
		local a = Arrow.snapshot()
		if want == nil then
			check(tag .. " W no voxel arrow from the tutorial", a.owner ~= "tutorial", a.owner)
			return
		end
		local d = a.shown and Vector2.new(a.x - want.X, a.z - want.Z).Magnitude or math.huge
		check(tag .. " W the voxel arrow stands over " .. tostring(name), a.shown and a.owner == "tutorial" and d <= 1.5 and a.y > want.Y, ("shown %s owner %s at (%s,%s,%s) want (%.0f,%.0f,%.0f) flat %.1f"):format(tostring(a.shown), tostring(a.owner), tostring(a.x), tostring(a.y), tostring(a.z), want.X, want.Y, want.Z, d))
	end
	local function settle() task.wait(1.2) end
	local zc0 = ZC.snapshot()
	local function zoneLog(where: string)
		local z = ZC.snapshot()
		info(("zone cards at %s: shown %d first %d repeats %d owed %d busy %s kind %s"):format(where, z.shown, z.first, z.repeats, z.owedTotal or 0, tostring(z.busy), tostring(z.kind)))
		return z
	end

	-- ------------------------------------------------ M6 N1 (the manager's M5 playtest: "a weird line stretch across the screen from the
	-- fading"): a seam sampler on EVERY rendered frame of the session. The dim is a grid of cells around the holes; a cell's edges are
	-- design px x the overlay's UIScale, so a fractional screen edge can round differently for the cell above and the one below and leave
	-- a 1 px undimmed line across the screen. Per frame: (f) the worst distance of a dim cell's screen edge from a whole pixel, (g) the
	-- seams between touching cells when position and size are rounded separately (top = round(y), bottom = round(y) + round(h)).
	-- Edges on whole pixels give no seam under any rounding. Read per step and at the end (rows N1).
	local seam = { frames = 0, worstFrac = 0, gaps = 0, gapFrames = 0, lastGap = nil, byStep = {} }
	do
		local function rnd(v) return math.floor(v + 0.5) end
		game:GetService("RunService").RenderStepped:Connect(function()
			local ro = Ui.root and Ui.root()
			if not ro then return end
			local cells = {}
			for _, d in ipairs(ro:GetChildren()) do
				if d.Name == "Dim" and d:IsA("Frame") and d.Visible and d.BackgroundTransparency < 0.999 then
					local p, s = d.AbsolutePosition, d.AbsoluteSize
					table.insert(cells, { x = p.X, y = p.Y, w = s.X, h = s.Y })
				end
			end
			if #cells == 0 then return end
			seam.frames += 1
			local st = stepNow()
			local b = seam.byStep[st] or { frames = 0, frac = 0, gaps = 0 }
			seam.byStep[st] = b
			b.frames += 1
			local frac = 0
			for _, c in ipairs(cells) do
				for _, v in ipairs({ c.x, c.y, c.x + c.w, c.y + c.h }) do frac = math.max(frac, math.abs(v - rnd(v))) end
			end
			local gaps, where = 0, nil
			for _, a in ipairs(cells) do
				for _, c in ipairs(cells) do
					if a ~= c then
						-- c directly below a
						if math.abs((a.y + a.h) - c.y) < 0.05 and math.min(a.x + a.w, c.x + c.w) - math.max(a.x, c.x) > 0.5 then
							local g = rnd(c.y) - (rnd(a.y) + rnd(a.h))
							if g ~= 0 then gaps += 1 where = where or ("row y %.2f (%+d px)"):format(c.y, g) end
						end
						-- c directly right of a
						if math.abs((a.x + a.w) - c.x) < 0.05 and math.min(a.y + a.h, c.y + c.h) - math.max(a.y, c.y) > 0.5 then
							local g = rnd(c.x) - (rnd(a.x) + rnd(a.w))
							if g ~= 0 then gaps += 1 where = where or ("col x %.2f (%+d px)"):format(c.x, g) end
						end
					end
				end
			end
			seam.worstFrac = math.max(seam.worstFrac, frac)
			b.frac = math.max(b.frac, frac)
			if gaps > 0 then
				seam.gaps += gaps
				seam.gapFrames += 1
				b.gaps += gaps
				seam.lastGap = ("step %d, %d cells: %s"):format(st, #cells, where)
			end
		end)
	end
	local function seamRows(tag: string)
		for st, b in pairs(seam.byStep) do
			info(("N1 seams step %d: %d frames, worst edge %.3f px off a whole pixel, %d separate-rounding seams"):format(st, b.frames, b.frac, b.gaps))
		end
		check(tag .. " N1 every dim cell edge is on a whole screen pixel (<= 0.01 px) on every frame", seam.frames > 0 and seam.worstFrac <= 0.01, ("%d frames, worst %.3f px"):format(seam.frames, seam.worstFrac))
		check(tag .. " N1 no seam between touching dim cells on any frame (position and size rounded apart)", seam.frames > 0 and seam.gaps == 0, ("%d seams on %d of %d frames; last %s"):format(seam.gaps, seam.gapFrames, seam.frames, tostring(seam.lastGap)))
	end

	-- ------------------------------------------------ wait for the first State (the fix: the client asks)
	local gotAt = nil
	waitFor(function() return Ctl.state() ~= nil end, 20)
	gotAt = Ctl.state() and (os.clock() - T0) or nil
	check("J the client has the tutorial State after the join (asked with Advance step 0)", gotAt ~= nil, gotAt and ("%.1f s"):format(gotAt) or "none in 20 s")
	if MODE == "walk" then
		task.wait(2.5) -- the join's own screens (the pass answers, the offline summary, the daily pop-up) have arrived by now
		cleanCheck("J (join, T1 up)")
		info("held for the tutorial at the join: " .. table.concat(heldK(), ","))
	end
	do
		local ro = Ui.root()
		local ins = GuiService:GetGuiInset()
		info(("screen: viewport %dx%d, inset %d,%d, overlay root AbsolutePosition %s (IgnoreGuiInset %s)"):format(cam.ViewportSize.X, cam.ViewportSize.Y, ins.X, ins.Y,
			ro and tostring(ro.AbsolutePosition) or "nil", tostring(ro and ro:FindFirstAncestorWhichIsA("ScreenGui").IgnoreGuiInset)))
	end

	if MODE == "watch" then
		for i = 1, 200 do
			local s, sn = Ctl.state(), Ui.snapshot()
			say(("WATCH %d step %s done %s drawn %s kind %s dim %.2f vig %.2f line %s arrow %s"):format(i, tostring(s and s.step), tostring(s and s.done), tostring(sn.active), tostring(sn.kind), sn.dimLevel or 0, sn.vigLevel or 0, tostring(sn.line), tostring((Arrow.aimed()))))
			task.wait(1)
		end
		return
	end

	if MODE == "skip" then
		cmd("TutorialStep", 5)
		check("K T5 reached", waitStep(5, 10), stepNow())
		settle()
		local snap = Ui.snapshot()
		check("K the Skip button shows on T5", snap.skipShown, snap.skipShown)
		-- TUT-FIX-2: what the server can push while the tutorial runs, delivered to the real client handlers (as the remotes would):
		-- a purchase's grant card, an offline summary, the daily pop-up. None may open; all are held and run after the skip.
		local ShopC = require(C:WaitForChild("Shop"))
		local Rewards = require(U:WaitForChild("Rewards"))
		ShopC._onGrant({ key = "product_cash_small", ok = true, amount = 1 })
		Offline.show({ total = 1, seconds = 600 })
		pcall(Rewards.onState, { autoOpen = true })
		task.wait(1.0)
		cleanCheck("K (pushed during T5)")
		local hk = heldK()
		check("K the grant card, the offline summary and the daily pop-up are held", table.find(hk, "grant:product_cash_small") ~= nil and table.find(hk, "offline") ~= nil and table.find(hk, "rewards") ~= nil, table.concat(hk, ","))
		Ui.askSkip()
		task.wait(0.3)
		check("K the confirm opens", Ui.confirmOpen())
		Ctl.skip() -- the confirm's SKIP press (it calls Tutorial.skip)
		Ui.closeConfirm()
		check("K the server marks it done", waitStep(0, 6), stepNow())
		task.wait(1)
		snap = Ui.snapshot()
		local a = Arrow.snapshot()
		check("K nothing of the tutorial on screen after SKIP", not snap.active and snap.dimFrames == 0 and snap.plate == nil and not snap.arrowShown and not snap.skipShown and a.owner ~= "tutorial",
			("active %s frames %d plate %s arrow %s owner %s"):format(tostring(snap.active), snap.dimFrames, fmt(snap.plate), tostring(snap.arrowShown), tostring(a.owner)))
		-- the held screens now open one at a time, each after the one before has closed
		local sawGrant = waitFor(function() return Kit.celebrateActive() end, 4)
		check("K after SKIP: the held grant card opens", sawGrant, table.concat(heldK(), ","))
		local sawOffline = waitFor(function() return Offline.isOpen() end, 12)
		check("K after SKIP: then the held offline summary opens", sawOffline, ("held %s celebrate %s"):format(table.concat(heldK(), ","), tostring(Kit.celebrateActive())))
		info("held after skip: " .. table.concat(heldK(), ",") .. " ran " .. tostring(Ctl.ranTotal))
		return
	end

	-- ------------------------------------------------ M6 N6 (the manager: "invite friends, verify it actually gives cash. I wasn't able to
	-- verify."): mode "invite", the client half (the server half is the play-mode script in m6-playtest-bugs.md). What Roblox answers in
	-- a Studio session, what the Invite card says, what the INVITE press does; then the card again after the server's grants land.
	if MODE == "invite" then
		local okC, can = pcall(function() return game:GetService("SocialService"):CanSendGameInviteAsync(lp) end)
		info(("I CanSendGameInviteAsync in this Studio session: ok %s -> %s"):format(tostring(okC), tostring(can)))
		local RewardsUi = require(U:WaitForChild("Rewards"))
		local function cardText()
			local m = Hud.root():FindFirstChild("Modal_Rewards", true)
			local card = m and m:FindFirstChild("InviteCard", true)
			if not card then return nil end
			local parts = {}
			for _, d in ipairs(card:GetDescendants()) do
				if d:IsA("TextLabel") and d.Text ~= "" and d.Visible then table.insert(parts, d.Text) end
			end
			return table.concat(parts, " | ")
		end
		local function waitDone()
			waitFor(function() local s = Ctl.state() return s and s.done == true end, 40)
		end
		waitDone()
		task.wait(2)
		pcall(function() Hud.closeTop() end)
		Hud.open("rewards")
		task.wait(2.5)
		local t1 = cardText()
		info("I the Invite card (before the press): " .. tostring(t1))
		check("I the Invite card says what the friend gets and what you get", t1 ~= nil and t1:find("Your friend gets", 1, true) ~= nil and t1:find("first boss", 1, true) ~= nil, t1)
		local refs = RewardsUi.snapshot().refs
		local btn = refs and refs.inviteButton
		if btn then
			for _, fn in ipairs(btn.callbacks) do task.spawn(fn) end
			task.wait(3)
			local t2 = cardText()
			info("I after the INVITE press: " .. tostring(t2))
			-- measured 2026-11-29: in a Studio play session CanSendGameInviteAsync answers true and PromptGameInvite returns (the funnel
			-- logs PromptShown); the card then says the neutral line; when Roblox says no it says the unavailable line
			local okLine = t2 ~= nil and (t2:find(Skin.Names.ui.rewards.inviteSent, 1, true) ~= nil or t2:find(Skin.Names.ui.rewards.inviteUnavailable, 1, true) ~= nil)
			check("I after INVITE the card says what happened (the prompt's neutral line, or unavailable)", okLine, t2)
		else
			info("I no inviteButton ref (the card was not built)")
		end
		-- the server's grants (welcome, inviter credit) land while this waits; the card after them
		task.wait(20)
		pcall(function() Hud.closeTop() end)
		task.wait(0.5)
		Hud.open("rewards")
		task.wait(2.5)
		local t3 = cardText()
		info("I the Invite card after the server's grants: " .. tostring(t3))
		say("CARD " .. tostring(t3))
		check("I the card shows the friend's gift and the waiting credit after the grants", t3 ~= nil and t3:find("Rewards on the way: 1", 1, true) ~= nil, t3)
		-- M6 N5: the level labels over the placed bosses (the server grants bosses onto spots in this session)
		local WL = require(U:WaitForChild("WorldLabel"))
		local tags = {}
		for _, g in ipairs(workspace:GetDescendants()) do
			if g:IsA("BillboardGui") and g.Name == "LevelTag" then table.insert(tags, g) end
		end
		local okSz, texts = true, {}
		for _, g in ipairs(tags) do
			okSz = okSz and g.Size.X.Offset == 0 and g.Size.Y.Offset == 0 and not g.AlwaysOnTop and g.MaxDistance <= 150
			local lv, nmL = g:FindFirstChild("Level"), g:FindFirstChild("Name")
			table.insert(texts, (lv and lv.Text or "?") .. "/" .. (nmL and nmL.Text or "?") .. (WL.state(g) and (" f%.2f"):format(WL.state(g).f or -1) or ""))
		end
		info("N5 level tags: " .. #tags .. " " .. table.concat(texts, ", "))
		check("N5 a level label (LV n + name) stands over each placed boss, sized in studs", #tags >= 1 and okSz, ("%d tags: %s"):format(#tags, table.concat(texts, ", ")))
		return
	end

	-- ------------------------------------------------ M6 N3 (the manager: "if you step on to it, walk off, then go back on, it doesn't
	-- highlight the huss button again"): mode "bagpad". A fresh profile: T1, onto the pad (T2), then three times off the pad (the
	-- 'walkToBag' sub: hole on the bag, the bag arrow) and back on (the hole on the Huss button again), the same at T3. Each return is
	-- read for 3 s: the server's sub, the line drawn, and the hole against the Huss button (screen px).
	if MODE == "bagpad" then
		for _, h in ipairs({ "AutoRelease", "AutoMix", "AutoInteract" }) do hook(h, nil) end
		if not waitStep(1, 12) then check("B T1 shown", false, stepNow()) return end
		task.wait(1.2)
		local pad = own("HFB_BagPad")
		if not pad then check("B the own bag pad exists", false) return end
		local padTop = top(pad)
		local away = padTop + (pad.CFrame.LookVector * -24)
		tp(padTop)
		check("B T1 completes on the pad", waitStep(2, 10), stepNow())
		local function hussRect()
			local hb = HB.instance()
			if not hb or hb.AbsoluteSize.X <= 0 or not visibleChain(hb) then return nil end
			return expectGui(hb)
		end
		local function onHuss(): (boolean, string)
			local e = hussRect()
			local holes, snap = holesScreen()
			if not e then return false, "Huss button not drawn" end
			local bd = math.huge
			for _, h in ipairs(holes) do bd = math.min(bd, maxDiff(h, e)) end
			return bd <= 4 and (snap.dimLevel or 0) > 0.3, ("%d holes, best %.1f px, dim %.2f, line %s"):format(#holes, bd, snap.dimLevel or 0, tostring(snap.line))
		end
		local function cycle(stepN: number, k: number, lineKey: string)
			local tag = ("B T%d cycle %d"):format(stepN, k)
			tp(away)
			local off = waitFor(function() local s = Ctl.state() return s and s.sub == "walkToBag" end, 4)
			task.wait(0.8)
			local snapOff = Ui.snapshot()
			local walkLit = string.upper((string.split(NT.walkToBag or "", "{")[1] or ""):gsub("%s+$", ""))
			check(tag .. " off the pad: the server says walkToBag and the plate says it", off and string.find(snapOff.line or "", walkLit, 1, true) ~= nil, ("sub %s line %s"):format(tostring(Ctl.state() and Ctl.state().sub), tostring(snapOff.line)))
			tp(padTop)
			local back = waitFor(function() local s = Ctl.state() return s and s.sub == nil and stepNow() == stepN end, 4)
			local t0 = os.clock()
			local ok, why = false, ""
			while os.clock() - t0 < 3 do
				ok, why = onHuss()
				if ok then break end
				task.wait(0.1)
			end
			local snapOn = Ui.snapshot()
			local lit = string.upper((string.split(NT[lineKey] or "", "{")[1] or ""):gsub("%s+$", ""))
			check(tag .. " back on the pad: the Huss button is spotlit again within 3 s", back and ok, ("server sub nil %s; %s; %.1f s"):format(tostring(back), why, os.clock() - t0))
			check(tag .. " back on the pad: the plate says the step's line again (" .. lineKey .. ")", string.find(snapOn.line or "", lit, 1, true) ~= nil, tostring(snapOn.line))
		end
		local ok2 = waitFor(function() return (onHuss()) end, 3)
		check("B T2 first time on the pad: the Huss button is spotlit (within 3 s)", ok2, select(2, onHuss()))
		for k = 1, 3 do cycle(2, k, "firstHuss") end
		hook("AutoRelease", "tap")
		local got3 = waitStep(3, 15)
		hook("AutoRelease", nil)
		check("B T2 completes on a release", got3, stepNow())
		if got3 then
			task.wait(1.5)
			for k = 1, 2 do cycle(3, k, "holdRelease") end
		end
		seamRows("B")
		return
	end

	-- ------------------------------------------------ the walk
	local function stuck(n) check(("C T%d completes"):format(n), false, "still on " .. stepNow()) end
	for _, h in ipairs({ "AutoRelease", "AutoMix", "AutoInteract" }) do hook(h, nil) end
	-- T1
	local n = 1
	if not waitStep(1, 10) then check("C T1 shown", false, stepNow()) return end
	settle()
	overlayCheck("T1", 1)
	local pad = own("HFB_BagPad")
	local padTop = pad and top(pad)
	-- TUT-FIX-2 (look review M4a): T1's hole = the union of the projected bag pad and the plot's Bag model, + HOLE_PAD, read THIS frame
	local function areaExpect()
		local pts = {}
		local function add(cf, size)
			for _, sx in ipairs({ -0.5, 0.5 }) do for _, sy in ipairs({ -0.5, 0.5 }) do for _, sz in ipairs({ -0.5, 0.5 }) do
				table.insert(pts, (cf * CFrame.new(size.X * sx, size.Y * sy, size.Z * sz)).Position)
			end end end
		end
		add(pad.CFrame, pad.Size)
		local bag = pad.Parent:FindFirstChild("Bag")
		if bag and bag:IsA("Model") then add(bag:GetBoundingBox()) end
		local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
		for _, p in ipairs(pts) do
			local q = cam:WorldToViewportPoint(p)
			if q.Z > 0 then x0, y0, x1, y1 = math.min(x0, q.X), math.min(y0, q.Y), math.max(x1, q.X), math.max(y1, q.Y) end
		end
		local s = Kit.scale()
		local box = TU.WORLD_BOX_PX * s
		local mx, my = (x0 + x1) / 2, (y0 + y1) / 2
		local w, h = math.max(x1 - x0, box) + 2 * TU.HOLE_PAD * s, math.max(y1 - y0, box) + 2 * TU.HOLE_PAD * s
		return { x0 = mx - w / 2, y0 = my - h / 2, x1 = mx + w / 2, y1 = my + h / 2 }
	end
	if pad then
		matchHoles("T1", { { name = "the bag pad + the bag (union, + pad)", r = areaExpect() } }, "rect")
		-- the camera settles after the spawn: sample over time, every frame read must stay on it
		local worst = 0
		for _ = 1, 20 do
			game:GetService("RunService").RenderStepped:Wait()
			local holes = holesScreen()
			if holes[1] then worst = math.max(worst, maxDiff(holes[1], areaExpect())) end
		end
		check("T1 H the hole stays on the pad + bag over 20 frames (<= 4 px)", worst <= 4, ("worst %.1f px"):format(worst))
	end
	screenStepChecks("T1")
	arrowCheck("T1", padTop, "the bag pad")
	plateCheck("T1", "walkToBag")
	atSizes("T1", function(tag) plateCheck(tag, "walkToBag") cleanCheck(tag) end)
	tp(padTop or root.Position)
	if not waitStep(2, 10) then stuck(1) return end
	check("C T1 completes on the pad", true)
	-- T2
	settle()
	overlayCheck("T2", 2)
	local function hussHoles(tag, withBar)
		local ex = { { name = "the Huss button", r = expectGui(HB.instance()) } }
		if withBar then
			local p = HBar.parts()
			if p and p.root then table.insert(ex, { name = "the hold bar", r = expectGui(p.root) }) end
		end
		matchHoles(tag, ex, "rect")
	end
	atSizes("T2", function(tag) hussHoles(tag, false) plateCheck(tag, "firstHuss") screenStepChecks(tag) end)
	hook("AutoRelease", "tap")
	if not waitStep(3, 15) then stuck(2) return end
	hook("AutoRelease", nil)
	check("C T2 completes on a release", true)
	-- T3
	task.wait(1.5) -- the burst finishes
	overlayCheck("T3", 3)
	atSizes("T3", function(tag) hussHoles(tag, true) plateCheck(tag, "holdRelease") screenStepChecks(tag) end)
	hook("AutoRelease", "perfect")
	if not waitStep(4, 20) then stuck(3) return end
	hook("AutoRelease", nil)
	check("C T3 completes on a three-huss release", true)
	-- T4 (a three-huss release can carry Power past the goal already: the step then lasts one poll. Measured: T4 for 0.2 s on the
	-- first walk. To read it, Power goes back to 0 and the server's step hook puts the player on T4.)
	task.wait(0.3)
	-- M5 G5: W5-FIX-A cut the stood-still cap to 2 s (POWER_GOAL_WALK_CAP_S), so a T4 entered with the goal met ends before the four
	-- sizes are read: Power back to 0 so T4 holds for the read (the 'perfect' releases below bring it to the goal)
	if stepNow() == 4 then cmd("SetPower", 0) task.wait(0.4) end
	if stepNow() ~= 4 then
		info(("T4 passed at once (Power already at the goal after T3: step %d); Power 0 + HFB_TutorialStep 4 to read it"):format(stepNow()))
		cmd("SetPower", 0)
		task.wait(0.5)
		cmd("TutorialStep", 4)
		if not waitStep(4, 6) then check("T4 back on T4 for the read", false, stepNow()) return end
	end
	task.wait(1.2)
	local snap4 = overlayCheck("T4", 4)
	check("T4 L the Power goal chip shows", snap4.chipShown)
	arrowCheck("T4", nil)
	atSizes("T4", function(tag) plateCheck(tag, "powerGoal") cleanCheck(tag) end)
	hook("AutoRelease", "perfect")
	if not waitStep(5, 90) then stuck(4) return end
	hook("AutoRelease", nil)
	check("C T4 completes at the Power goal", true)
	-- T5
	task.wait(1.5)
	overlayCheck("T5", 5)
	local tgt = (Ctl.state().target or {}).roamerId
	local st = tgt and BV.roamState(tgt)
	info("T5 target " .. tostring(tgt) .. " drawn " .. tostring(st and st.drawn))
	arrowCheck("T5", st and st.wanted, "the Bag Brute (" .. tostring(tgt) .. ")")
	plateCheck("T5", Ctl.state().sub or "goToBoss")
	cleanCheck("T5")
	zoneLog("T5 before walking into zone 1")
	-- walk into zone 1: to the boss's ring
	local zBefore = ZC.snapshot().shown
	if st then
		local w = st.wanted
		local r = (st.range or 8) * 0.6
		tp(w + Vector3.new(r, 0, 0))
		task.wait(0.5)
		if not FightC.inStartRing() then tp(w + Vector3.new(0, 0, r)) end
	end
	task.wait(1.0)
	local zIn = zoneLog("T5 in zone 1")
	-- TUT-FIX-2: no zone card over the tutorial (its plate shares the top slot): it is held and shows after T14
	-- W5-FIX-A P1: dropped (not queued): the shown count stays and nothing is held for it
	-- (M5 G5: the probe teleports into the ring, so the server sees an inward crossing on some runs only: dropped 1 on one walk, no Entered on the next;
	-- the row is what the player sees: no card shown and none queued)
	check("Z no zone card on the way into zone 1 during the tutorial (none shown, none queued)", zIn.shown == zBefore and table.find(heldK(), "zoneCard") == nil, ("%d -> %d (kind %s) dropped %s ignored %s held %s"):format(zBefore, zIn.shown, tostring(zIn.kind), tostring(ZC.snapshot().dropped), tostring(ZC.snapshot().ignored), table.concat(heldK(), ",")))
	-- one-huss taps (1 damage each, as a new player taps): measured, one three-huss release beats the Bag Brute before its first
	-- wind-up (fight 1.2 s, T6 and T7 gone in 0.1 s), so the counter lesson needs a fight that lasts
	hook("AutoRelease", "tap") -- in the ring it presses Huss once a second (starts the fight)
	if not waitStep(6, 20) then stuck(5) return end
	check("C T5 completes when the fight starts", true)
	-- T6: taps until the first wind-up (a release landing in it is a counter), read it, then counter
	local hadWindup = waitFor(function() return Ctl.snapshot().windup == true end, 25)
	hook("AutoRelease", nil)
	check("T6 a wind-up is live (the dim shows only then)", hadWindup)
	task.wait(0.35)
	if stepNow() == 6 then
		local s6 = overlayCheck("T6", 6)
		local f = FightC.active()
		local ex = { { name = "the Huss button", r = expectGui(HB.instance()) } }
		matchHoles("T6", ex, "rect")
		local bossR = f and f.boss and project(f.boss)
		if bossR then
			local p = TU.HOLE_PAD * Kit.scale()
			matchHoles("T6 (boss, animated)", { { name = "the boss", r = { x0 = bossR.x0 - p, y0 = bossR.y0 - p, x1 = bossR.x1 + p, y1 = bossR.y1 + p } } }, "centre")
		end
		plateCheck("T6", "counter")
		screenStepChecks("T6")
		if f and f.boss then
			local worst, nS = 0, 0
			for _ = 1, 10 do
				game:GetService("RunService").RenderStepped:Wait()
				local br = project(f.boss)
				local holes = holesScreen()
				if br and #holes > 0 and stepNow() == 6 and Ctl.snapshot().windup then
					local p = TU.HOLE_PAD * Kit.scale()
					local e = { x0 = br.x0 - p, y0 = br.y0 - p, x1 = br.x1 + p, y1 = br.y1 + p }
					local bd = math.huge
					for _, h in ipairs(holes) do bd = math.min(bd, centreDiff(h, e)) end
					worst, nS = math.max(worst, bd), nS + 1
				end
			end
			check("T6 H the boss hole tracks the animated boss frame by frame (<= 4 px; G3 open item, EventGuide e8)", nS > 0 and worst <= 4, ("worst %.1f px over %d frames"):format(worst, nS))
		end
		info(("T6 holes %d line %s"):format(#s6.holes, tostring(s6.line)))
	else
		check("T6 measured inside the wind-up", false, "step already " .. stepNow())
	end
	hook("AutoMix", "100")
	hook("AutoRelease", "react")
	if not waitStep(7, 25) and stepNow() < 7 then stuck(6) return end
	check("C T6 completes on the counter", true)
	hook("AutoMix", "300")
	-- T7
	if stepNow() == 7 then
		task.wait(0.05) -- M5 G5: T7 lasts about 0.2 s (the win starts the carry); read it at once
	end
	if stepNow() ~= 7 then info("T7 over before the read (win -> carry in under 0.1 s): T7 rows skipped") end
	if stepNow() == 7 then
		overlayCheck("T7", 7)
		plateCheck("T7", nil)
		arrowCheck("T7", nil)
	end
	if not waitFor(function() return stepNow() >= 8 end, 90) then stuck(7) return end
	hook("AutoRelease", nil)
	hook("AutoMix", nil)
	check("C T7 completes on the win", true)
	-- T8: carrying (the win carries the boss)
	waitFor(function() return CarryC.state() == "carrying" end, 6)
	task.wait(1.2)
	if stepNow() == 8 then
		overlayCheck("T8", 8)
		local sIdx = (Ctl.state().target or {}).spotIndex
		local spot = (sIdx and own("HFB_Spot", sIdx)) or own("HFB_Spot", nil, true)
		arrowCheck("T8", spot and top(spot), "the empty spot " .. tostring(sIdx))
		local sub = Ctl.state().sub
		plateCheck("T8", sub or "carryHome")
		cleanCheck("T8")
	end
	-- walk home (out of zone 1): into the plot, not yet at the spot
	local zOut0 = ZC.snapshot().shown
	local spotH = own("HFB_Spot", (Ctl.state().target or {}).spotIndex) or own("HFB_Spot", nil, true)
	cmd("LogForce", "clear") -- the log never reaches the carrier on this walk (the hazard is not what this check reads)
	if spotH then
		local walked = walkTo(top(spotH) + Vector3.new(3, 0, 0), 60) -- beside the spot, inside the plot; the Place press comes on T9
		info("walked home: " .. tostring(walked) .. " carry " .. tostring(CarryC.state()))
	end
	if not waitStep(9, 10) then stuck(8) say("INFO carry " .. tostring(CarryC.state()) .. " at " .. tostring(root.Position)) return end
	check("C T8 completes inside the own plot", true)
	task.wait(1.0)
	check("Z no zone card on the way out of zone 1", ZC.snapshot().shown == zOut0, ("%d -> %d"):format(zOut0, ZC.snapshot().shown))
	-- T9
	overlayCheck("T9", 9)
	local sIdx9 = (Ctl.state().target or {}).spotIndex
	local spot9 = (sIdx9 and own("HFB_Spot", sIdx9)) or own("HFB_Spot", nil, true)
	arrowCheck("T9", spot9 and top(spot9), "the empty spot " .. tostring(sIdx9))
	plateCheck("T9", "place")
	cleanCheck("T9")
	if spot9 then tp(top(spot9) + Vector3.new(2, 0, 0)) end
	hook("AutoInteract", true)
	if not waitStep(10, 12) then hook("AutoInteract", nil) stuck(9) return end
	hook("AutoInteract", nil)
	cmd("LogForce", "nil")
	check("C T9 completes on the Place press", true)
	-- T10
	task.wait(1.2)
	overlayCheck("T10", 10)
	local sIdx10 = (Ctl.state().target or {}).spotIndex or 1
	local cashPad = own("HFB_CashPad", sIdx10)
	arrowCheck("T10", cashPad and top(cashPad), "the cash pad " .. tostring(sIdx10))
	plateCheck("T10", "collect")
	cleanCheck("T10")
	if cashPad then tp(top(cashPad)) end
	if not waitStep(11, 15) then stuck(10) return end
	check("C T10 completes on the collect", true)
	-- T11 stage 1: the placed boss
	local spot11 = own("HFB_Spot", (Ctl.state().target or {}).spotIndex or sIdx10)
	if spot11 then tp(top(spot11) + Vector3.new(0, 0, 7)) end
	task.wait(1.6)
	overlayCheck("T11", 11)
	if spot11 then
		local c = project(top(spot11) + Vector3.new(0, 3, 0))
		if c then
			local b = TU.WORLD_BOX_PX * Kit.scale() + 2 * TU.HOLE_PAD * Kit.scale()
			local mx, my = (c.x0 + c.x1) / 2, (c.y0 + c.y1) / 2
			matchHoles("T11a", { { name = "the placed boss", r = { x0 = mx - b / 2, y0 = my - b / 2, x1 = mx + b / 2, y1 = my + b / 2 } } }, "centre")
		end
	end
	plateCheck("T11a", "bossUpgrade")
	screenStepChecks("T11a")
	cmd("SetCash", 100000) -- the scripted player has the cash for the first upgrade
	task.wait(1.0)
	-- the boss's prompt (the real Interact) opens the panel
	local prompt = spot11 and spot11:FindFirstChildWhichIsA("ProximityPrompt", true)
	if prompt then prompt:InputHoldBegin() task.wait(0.1) prompt:InputHoldEnd() end
	local opened = waitFor(function() return BossPanel.isOpen() end, 4)
	check("T11 the boss prompt opens the boss panel", opened, prompt and prompt.ActionText or "no prompt")
	task.wait(0.8)
	local function upBtn()
		local m = Hud.root():FindFirstChild("Modal_Boss", true)
		local u = m and m:FindFirstChild("Upgrade", true)
		return u
	end
	if opened then
		atSizes("T11b", function(tag)
			local u = upBtn()
			if u then matchHoles(tag, { { name = "the boss panel's UPGRADE", r = expectGui(u) } }, "rect") else check(tag .. " H the UPGRADE button exists", false) end
			plateCheck(tag, "bossUpgrade")
			screenStepChecks(tag, { Boss = true })
		end)
	end
	local uid = (Ctl.state().target or {}).uid
	Net.get("Boss", "Upgrade"):FireServer({ uid = uid }) -- the UPGRADE press's payload (BossPanel)
	if not waitStep(12, 10) then stuck(11) return end
	check("C T11 completes on the boss upgrade", true)
	BossPanel.close()
	-- T12
	task.wait(1.4)
	overlayCheck("T12", 12)
	atSizes("T12a", function(tag)
		local t = Ui.target("tile.upgrades")
		if t then matchHoles(tag, { { name = "the Upgrades tile", r = expectGui(t) } }, "rect") else check(tag .. " H the Upgrades tile exists", false) end
		plateCheck(tag, "upgradesScreen")
		screenStepChecks(tag)
	end)
	Hud.open("upgrades")
	task.wait(1.4)
	pcall(function() local UpM = require(U.Upgrades) info(("T12 Upgrades.open calls %s, last fresh %s"):format(tostring(UpM.opens), tostring(UpM.lastFresh))) end)
	atSizes("T12b", function(tag)
		local t = Ui.target("upgrades.strength")
		if t then matchHoles(tag, { { name = "the Strength row", r = expectGui(t) } }, "rect") else check(tag .. " H the Strength row exists", false) end
		plateCheck(tag, "upgradesStrength")
		screenStepChecks(tag, { Upgrades = true })
	end)
	if not waitStep(13, 12) then stuck(12) return end
	check("C T12 completes after the Upgrades screen", true)
	pcall(function() Hud.closeTop() end) -- TUT-FIX-2: close Upgrades as its X does (hiding the frame left it on the modal stack)
	-- T13 (Pets tile, then the Rebirth tile)
	task.wait(0.6)
	overlayCheck("T13", 13)
	local t13a = Ui.target("tile.pets")
	if t13a then matchHoles("T13a", { { name = "the Pets tile", r = expectGui(t13a) } }, "rect") end
	plateCheck("T13a", "petsTile")
	screenStepChecks("T13a")
	waitFor(function() return Ctl.snapshot().stage == 2 end, 4)
	task.wait(0.5)
	if stepNow() == 13 then
		local t13b = Ui.target("tile.rebirth")
		if t13b then matchHoles("T13b", { { name = "the Rebirth tile", r = expectGui(t13b) } }, "rect") end
		plateCheck("T13b", "rebirthTile")
		screenStepChecks("T13b")
	end
	if not waitStep(14, 10) then stuck(13) return end
	check("C T13 completes after both tiles", true)
	-- T14
	local rw = waitFor(function() return Ui.rewardShowing() end, 4)
	task.wait(1.0)
	local card = Hud.root() and Hud.root():FindFirstChild("Celebrate", true)
	local claim = lp.PlayerGui:FindFirstChild("Claim", true)
	check("T14 the reward card with CLAIM shows", rw and claim ~= nil, ("reward %s claim %s card %s"):format(tostring(rw), tostring(claim ~= nil), tostring(card ~= nil)))
	check("T14 L no dim and no plate behind the card", Ui.snapshot().dimLevel < 0.01 and Ui.snapshot().plate == nil)
	cleanCheck("T14", { Celebrate = true })
	Ctl.claim() -- the CLAIM press (Ui.onClaim -> Controllers/Tutorial.claim)
	if not waitStep(0, 8) then stuck(14) return end
	check("C T14 CLAIM finishes the tutorial", true)
	task.wait(1.5)
	local e = Ui.snapshot()
	local a = Arrow.snapshot()
	check("E nothing of the tutorial on screen after CLAIM", not e.active and e.dimFrames == 0 and e.vigLevel < 0.01 and e.plate == nil and not e.arrowShown and not e.skipShown and not e.reward and a.owner ~= "tutorial",
		("active %s frames %d vig %.2f plate %s arrow %s reward %s owner %s"):format(tostring(e.active), e.dimFrames, e.vigLevel, fmt(e.plate), tostring(e.arrowShown), tostring(e.reward), tostring(a.owner)))
	check("E the Rewards screen opened", (function() local m = Hud.root():FindFirstChild("Modal_Rewards", true) return m ~= nil and m.Visible end)())
	zoneLog("end")
	-- TUT-FIX-2: what the tutorial held now shows, one at a time, after the Rewards screen (opened by CLAIM) is closed
	info("held at the end: " .. table.concat(heldK(), ",") .. " held total " .. tostring(Ctl.heldTotal) .. " ran " .. tostring(Ctl.ranTotal))
	local zShown0 = ZC.snapshot().shown
	pcall(function() Hud.closeTop() end)
	pcall(function() local R = require(U.Rewards) R.close() end)
	local cardGone = waitFor(function()
		local tl = Hud.topLayer()
		return not Kit.celebrateActive() and not (tl and tl:FindFirstChild("Celebrate"))
	end, 3)
	check("E the T14 reward card is gone after CLAIM (no celebration card left)", cardGone, ("celebrateActive %s"):format(tostring(Kit.celebrateActive())))
	local ran = waitFor(function() return #heldK() == 0 end, 12)
	info(("after close: modalShowing %s celebrateActive %s holdsAuto %s"):format(tostring(Hud.modalShowing and Hud.modalShowing()), tostring(Kit.celebrateActive()), tostring(Ctl.holdsAuto and Ctl.holdsAuto())))
	task.wait(1.0)
	check("E the held screens run after the tutorial (queue empty)", ran, table.concat(heldK(), ","))
	-- W5-FIX-A P1 (friction F5): the zone card met during the tutorial is dropped, never replayed at home
	task.wait(1.0)
	check("E the zone card met during the tutorial is not replayed after it", ZC.snapshot().shown == zShown0 and not ZC.busy(), ("%d -> %d"):format(zShown0, ZC.snapshot().shown))
	-- M5 G5 (W5-FIX-B #1): the next-goal toast once the held screens are done (and only once)
	local goal = waitFor(function() return (Ctl.nextGoalShown or 0) >= 1 end, 8)
	task.wait(1.0)
	check("E the next-goal toast shows once after the tutorial", goal ~= nil and Ctl.nextGoalShown == 1, tostring(Ctl.nextGoalShown))
	seamRows("W")
	if workspace:GetAttribute("TutorialLivePost") ~= true then return end

	-- ------------------------------------------------ M6 N8 (the manager: "after completing tutorial, it said 'gain power and beat a...'
	-- I think it got cut off there and didn't let me go farther"): P rows. Every toast seen is read for fit (its label's TextFits, the
	-- text's height inside the plate, the plate inside the screen); then two minutes as a player: what is open, what eats input, can
	-- the avatar move, where the arrow points, and does following it reach the first boss and start a fight.
	local Toasts = require(U:WaitForChild("Toasts"))
	local seenToasts = {}
	local function toastScan(tag: string)
		local h = Toasts.instance()
		if not h then return end
		for _, plate in ipairs(h:GetChildren()) do
			local lab = plate:IsA("GuiObject") and plate:FindFirstChild("Text")
			if lab and lab:IsA("TextLabel") then
				local key = lab.Text .. "@" .. tag
				if not seenToasts[key] then
					seenToasts[key] = true
					local pr, lr = screenRect(plate), screenRect(lab)
					local vp = cam.ViewportSize
					local inPlate = lr.y1 <= pr.y1 + 1 and lr.y0 >= pr.y0 - 1
					local tb = lab.TextBounds
					local textIn = tb.Y <= lab.AbsoluteSize.Y + 1 and tb.X <= lab.AbsoluteSize.X + 1
					local onScreen = pr.x0 >= -1 and pr.x1 <= vp.X + 1 and pr.y1 <= vp.Y + 1
					check(("P toast fits [%s]: %q"):format(tag, lab.Text), lab.TextFits and textIn and inPlate and onScreen,
						("TextFits %s bounds %.0fx%.0f label %.0fx%.0f plate %s label %s"):format(tostring(lab.TextFits), tb.X, tb.Y, lab.AbsoluteSize.X, lab.AbsoluteSize.Y, fmt(pr), fmt(lr)))
				end
			end
		end
	end
	local function sinks(): { string }
		local out = {}
		local vp = cam.ViewportSize
		for _, g in ipairs(lp.PlayerGui:GetChildren()) do
			if g:IsA("ScreenGui") and g.Enabled then
				for _, d in ipairs(g:GetDescendants()) do
					if d:IsA("GuiObject") and (d.Active or d:IsA("GuiButton")) and visibleChain(d) and d.AbsoluteSize.X * d.AbsoluteSize.Y > vp.X * vp.Y * 0.35 then
						table.insert(out, g.Name .. "/" .. d:GetFullName():match("[^%.]+%.[^%.]+$"))
					end
				end
			end
		end
		return out
	end
	local function openNow(): { string }
		local open = {}
		local layer, topL = Hud.layer(), Hud.topLayer()
		for _, c in ipairs(layer and layer:GetChildren() or {}) do
			if string.match(c.Name, "^Modal_") and c:IsA("GuiObject") and c.Visible then table.insert(open, c.Name) end
		end
		for _, c in ipairs(topL and topL:GetChildren() or {}) do
			if c:IsA("GuiObject") and c.Visible and c.Name == "Celebrate" then table.insert(open, "Celebrate") end
		end
		if ZC.busy() then table.insert(open, "ZoneCard") end
		if StarterOffer.isOpen() then table.insert(open, "StarterOffer") end
		if Offline.isOpen() then table.insert(open, "Offline") end
		return open
	end
	local p0 = os.clock()
	local function sample(label: string)
		local a = Arrow.snapshot()
		local e = Ui.snapshot()
		info(("P %s +%.0fs at (%.0f,%.0f): open [%s] sinks [%s] held [%s] walk %s anchored %s fight %s carry %s arrow %s/%s shown %s at %s,%s overlay active %s frames %d"):format(
			label, os.clock() - p0, root.Position.X, root.Position.Z, table.concat(openNow(), ","), table.concat(sinks(), ","), table.concat(heldK(), ","), tostring(hum.WalkSpeed),
			tostring(root.Anchored), tostring(FightC.active() ~= nil), tostring(CarryC.state()), tostring(a.owner), tostring(a.step), tostring(a.shown),
			tostring(a.x), tostring(a.z), tostring(e.active), e.dimFrames or 0))
	end
	-- the first 10 s, as it comes (the toast is up 2.6 s)
	for i = 1, 20 do
		toastScan("desktop")
		if i % 4 == 1 then sample("after CLAIM") end
		task.wait(0.5)
	end
	-- the next-goal toast at the phone sizes (shown again by the controller's own function, read at once)
	for _, v in ipairs(VPS) do
		Hud.setViewport(v[2], false)
		task.wait(0.4)
		Ctl.showNextGoal()
		task.wait(0.3)
		toastScan(v[1])
		Hud.setViewport(nil, nil)
		task.wait(0.3)
	end
	-- the longest creature name in the same toast (the {boss} slot), at 640x300
	do
		local longest, nm = "", nil
		for id, n in pairs(Skin.Names.creatures) do if type(n) == "string" and #n > #longest then longest, nm = n, id end end
		Hud.setViewport(Vector2.new(640, 300), false)
		task.wait(0.4)
		Toasts.show(Hud.fill(Skin.Names.ui.toasts.nextGoal, { power = "999.9K", boss = longest }), "good")
		task.wait(0.3)
		toastScan("640x300 longest " .. tostring(nm))
		Hud.setViewport(nil, nil)
	end
	-- M6 N8 fix: the goal guide (owner "goal") points the way from the end of the tutorial
	local guided = waitFor(function() return (Arrow.aimed()) == "goal" and Arrow.snapshot().shown end, 12)
	local o, nm = Arrow.aimed()
	local needP = Config.Zones.POWER[Config.Funnel.ARROW.FIRST_BOSS]
	check("P the guide arrow shows after the tutorial (owner goal)", guided, ("owner %s name %s shown %s Power %s need %s"):format(tostring(o), tostring(nm), tostring(Arrow.snapshot().shown), tostring(Ctl.snapshot().power), tostring(needP)))
	check("P with Power short of the next boss it points at the bag", (Ctl.snapshot().power or 0) >= needP or nm == "bag", ("Power %s name %s"):format(tostring(Ctl.snapshot().power), tostring(nm)))
	-- can the avatar move at all (as WASD / the thumbstick would: Humanoid:MoveTo 25 studs)?
	local m0 = root.Position
	hum:MoveTo(m0 + Vector3.new(25, 0, 0))
	task.wait(2.5)
	local movedBy = Vector2.new(root.Position.X - m0.X, root.Position.Z - m0.Z).Magnitude
	check("P the avatar moves after the tutorial (MoveTo 25 studs)", movedBy > 15 and hum.WalkSpeed > 0, ("moved %.1f walk %s anchored %s"):format(movedBy, tostring(hum.WalkSpeed), tostring(root.Anchored)))
	-- two minutes as a player: follow the arrow
	local moved0 = root.Position
	local fightSeen, reached = false, false
	local fightWith = nil
	-- the fight's own start event (a sampled FightC.active() missed a fight won inside one 3 s wait, measured)
	Net.get("Fight", "State").OnClientEvent:Connect(function(f)
		if typeof(f) == "table" and f.state == "started" then
			fightSeen = true
			fightWith = fightWith or f.creatureId
		end
	end)
	local tEnd = os.clock() + 110
	local lastSample = 0
	while os.clock() < tEnd do
		if os.clock() - lastSample > 10 then lastSample = os.clock() sample("following the arrow") end
		toastScan("desktop")
		local a = Arrow.snapshot()
		if FightC.active() then
			fightSeen = true
			fightWith = fightWith or (FightC.active().creatureId)
			if fightWith == Config.Funnel.ARROW.FIRST_BOSS then break end
		end
		if a.shown and a.x and not FightC.active() and CarryC.state() ~= "carrying" and CarryC.state() ~= "dropped" then -- (after a place the carry state reads "placed")
			local want = Vector3.new(a.x, root.Position.Y, a.z)
			local inRing = select(2, Arrow.aimed()) == "boss" and FightC.inStartRing() ~= nil
			if not inRing and (Vector2.new(want.X - root.Position.X, want.Z - root.Position.Z)).Magnitude > 6 then
				-- the last stretch straight at the (moving) boss; the path only for the long walk
				local dd = (Vector2.new(want.X - root.Position.X, want.Z - root.Position.Z)).Magnitude
				if dd < 40 then
					hum:MoveTo(want)
					task.wait(0.4)
				else
					-- measured: the scripted path from the plot stalled at the plot's edge (98,224) for 90 s (the probe's pathing, a person
					-- walks round): the long stretch is a teleport to 30 studs short of the arrow's point, the rest is walked
					local dir = (Vector3.new(want.X, 0, want.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)).Unit
					tp(Vector3.new(want.X, root.Position.Y - 3, want.Z) - dir * 30)
					task.wait(0.6)
				end
			else
				reached = true
				-- at the arrow: Huss as a player would (perfect releases at the bag; a tap in a boss's ring starts the fight)
				hook("AutoRelease", if select(2, Arrow.aimed()) == "bag" then "perfect" else "tap")
				task.wait(3)
				hook("AutoRelease", nil)
			end
		else
			task.wait(0.5)
		end
	end
	hook("AutoRelease", nil)
	sample("end")
	local dist = Vector2.new(root.Position.X - moved0.X, root.Position.Z - moved0.Z).Magnitude
	info(("P walked %.0f studs following the arrow"):format(dist))
	check("P nothing open eats input after the tutorial (no full-screen input sink)", #sinks() == 0, table.concat(sinks(), ","))
	info(("P following the arrow: reached %s, a fight started %s with %s, Power %s"):format(tostring(reached), tostring(fightSeen), tostring(fightWith), tostring(Ctl.snapshot().power)))
	check("P following the arrow from the end of the tutorial leads to a fight with the next goal's boss", fightWith == Config.Funnel.ARROW.FIRST_BOSS, tostring(fightWith))
	task.wait(1)
	check("P the goal guide ends once that fight starts", (Arrow.aimed()) ~= "goal", tostring((Arrow.aimed())))
end

task.spawn(function()
	local ok, err = pcall(main)
	if not ok then fails += 1 say("FAIL probe error: " .. tostring(err)) end
	for _, h in ipairs({ "AutoRelease", "AutoMix", "AutoInteract" }) do workspace:SetAttribute("HFB_" .. h, nil) end
	say(("DONE mode=%s pass=%d fail=%d t=%.0f"):format(MODE, passes, fails, os.clock() - T0))
end)
