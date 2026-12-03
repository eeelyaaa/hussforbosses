if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- ReviewLine driver (M2-32). ModuleScript HFB_ReviewLineDriver in StarterPlayerScripts, built by studio/BuildReviewLine.lua.
-- Studio only. start(root, opts?) loops every boss through its moves and the two dummies through the avatar clips, with a
-- 1 s break between moves, forever. opts.log = a table that receives { who, move, t0, t1 } rows (timing check).
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local D = {}
D.BREAK = 1.0
-- M6-REV-1: the order a creature plays in, resolved per creature (a move it has no table for is skipped: Champ Roo has only idle, jab (inside the idle) and cheer
-- of its own, the rest fall to the biped set). "windup" is the fight-back pair: the derived wind-up (0.6 s) then the strike. "walk" plays in place.
D.BOSS_MOVES = { "idle", "walk", "guard", "hitGood", "hitPerfect", "hitBig", "staggered", "windup", "attack", "lastHeart", "gloat", "cheer",
	"enrageRoar", "pad1", "pad2", "pad3", "pad4", "notice", "defeat", "carryRock",
	-- M75-LAB: Rascal Ringtail's own (Moves.EXTRA_NAMES: skipped by every creature that has no table for them)
	"bigScary", "dash", "slap", "shadowBox" }
D.LOOP_HOLD = { guard = 3.0, carryRock = 3.0, walk = 4.0, dash = 3.0 } -- other loops play their full length (the special's idle is 12 s: it holds Lil Jab's jab)
D.WINDUP_S = 0.6
D.HOLD_BREAK = 0.4 -- the break between two plays of a held move
D.CLIPS = { "jab3", "bigThird", "flinch", "carryHold", "knockdown", "stun" }
D.CLIP_LOOP_HOLD = 2.0 -- carryHold loops: show two turns
D.NEAR_MARGIN = Vector3.new(20, 40, 20) -- M6 PERF-F: the line runs while the player is within the Floor's box + this (Tutorial's review-place margin)
D.AWAY_POLL = 0.5
D.AWAY_TEXT = "- paused: nobody at the line -"
D.WARM_TEXT = "- getting ready -"

function D.start(root, opts)
	opts = opts or {}
	local log = opts.log
	local ctl = script.Parent:FindFirstChild("Controllers")
	local BossMoves = require(ctl.BossMoves)
	local Avatar = require(ctl.Avatar)
	local Moves = require(ReplicatedStorage.Shared.Moves)
	local handle = { running = true, log = log }
	local function setNow(plate, text)
		local l = plate and plate:FindFirstChild("Now", true)
		l = l and l:FindFirstChild("Label", true)
		if l then l.Text = text end
	end
	local function plateOf(name) return root.Plates:FindFirstChild("Plate_" .. name) end
	-- M6-ORC-REV: the plates are built in edit mode, where WorldLabel's step may have left Size at 0; put the stud size back (studs, so it shrinks with distance)
	for _, g in ipairs(root.Plates:GetDescendants()) do
		if g:IsA("BillboardGui") and g:GetAttribute("StudsW") then
			g.Size = UDim2.new(g:GetAttribute("StudsW"), 0, g:GetAttribute("StudsH"), 0)
		end
	end
	local function row(who, move, t0, t1, extra)
		if log then table.insert(log, { who = who, move = move, t0 = t0, t1 = t1, note = extra }) end
	end
	-- hold / next: each boss has a stand in front of it (Stand_<boss>) with two prompts: E "Hold this move" (toggles: the shown move repeats until released)
	-- and F "Next move" (skips ahead; while held it moves the hold on). Prompts fire on the client, so the driver listens here. A boss's `ReviewHold` attribute
	-- (a move name) is the same thing for the command bar: boss:SetAttribute("ReviewHold", "attack") holds it, nil releases it.
	local function listFor(bt, id)
		local list = {}
		for _, name in ipairs(D.BOSS_MOVES) do
			local ok = (name == "windup") and Moves.resolve(bt, id, "windup") or Moves.resolve(bt, id, name)
			if ok then table.insert(list, name) end
		end
		return list
	end
	-- M6 PERF-F (TEAM CALL M6-PERFF-3): the line runs only while this player stands at it (the Floor box + D.NEAR_MARGIN, as
	-- Controllers/Tutorial's review-place test). Before, every Studio client built all 38 creatures' moves at join (listFor) and ran 38
	-- fight moves every frame wherever the player was. Away, each boss is stopped (rest pose) and its plate reads D.AWAY_TEXT; a boss's
	-- move list is built the first time the player arrives, warmed one move a frame (Moves.warm) before its first move.
	local floorBox
	local function atLine()
		local floor = root:FindFirstChild("Floor")
		if not floorBox and floor and floor:IsA("BasePart") then
			local half = floor.Size / 2 + D.NEAR_MARGIN
			floorBox = { lo = floor.Position - half, hi = floor.Position + half }
		end
		local lp = game:GetService("Players").LocalPlayer
		local ch = lp and lp.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		if not (floorBox and hrp) then return false end
		local p = hrp.Position
		return p.X >= floorBox.lo.X and p.X <= floorBox.hi.X and p.Y >= floorBox.lo.Y and p.Y <= floorBox.hi.Y and p.Z >= floorBox.lo.Z and p.Z <= floorBox.hi.Z
	end
	handle.atLine = atLine
	-- the warm queue: ONE creature's moves built at a time (38 in parallel would be 38 moves a frame), the boss nearest the player first
	local warmWaiting, warmBusy = {}, false
	local function warmTurn(boss, bt, id)
		local me = { boss = boss, done = false }
		table.insert(warmWaiting, me)
		if not warmBusy then
			warmBusy = true
			task.spawn(function()
				while #warmWaiting > 0 and handle.running do
					local lp = game:GetService("Players").LocalPlayer
					local hrp = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
					local best, bi = math.huge, 1
					for i, w in ipairs(warmWaiting) do
						local d = hrp and (w.boss:GetPivot().Position - hrp.Position).Magnitude or i
						if d < best then best, bi = d, i end
					end
					local w = table.remove(warmWaiting, bi)
					pcall(Moves.warm, w.boss:GetAttribute("BodyType"), w.boss:GetAttribute("CreatureId"))
					w.done = true
				end
				for _, w in ipairs(warmWaiting) do w.done = true end
				table.clear(warmWaiting)
				warmBusy = false
			end)
		end
		while not me.done do task.wait(0.1) end
	end
	-- M6-CR-S2: the review clones carry no tags, so BossFx gives them only the creature glow (Aurora Owl's aurora tips, Cannon Turtle's fuse blink)
	local okFx, BossFx = pcall(require, ctl.BossFx)
	for _, boss in ipairs(root.Bosses:GetChildren()) do
		if okFx and type(BossFx) == "table" and BossFx.watchGlow then
			pcall(BossFx.watchGlow, boss)
		end
	end
	for _, boss in ipairs(root.Bosses:GetChildren()) do
		task.spawn(function()
			local plate = plateOf(boss.Name)
			local bt, id = boss:GetAttribute("BodyType"), boss:GetAttribute("CreatureId")
			local list
			local st = { idx = 0, skip = false }
			local function waitAtLine()
				if atLine() then return end
				BossMoves.stop(boss)
				setNow(plate, D.AWAY_TEXT)
				while handle.running and not atLine() do task.wait(D.AWAY_POLL) end
			end
			waitAtLine()
			if not handle.running then return end
			if Moves.warm and not (Moves.isWarm and Moves.isWarm(bt, id)) then
				setNow(plate, D.WARM_TEXT)
				warmTurn(boss, bt, id) -- one creature at a time, nearest the player first, one move a frame
			end
			list = listFor(bt, id)
			local stand = root:FindFirstChild("Stands") and root.Stands:FindFirstChild("Stand_" .. boss.Name)
			if stand then
				local hp, np = stand:FindFirstChild("HoldPrompt"), stand:FindFirstChild("NextPrompt")
				if hp then
					hp.Triggered:Connect(function()
						if boss:GetAttribute("ReviewHold") then boss:SetAttribute("ReviewHold", nil) else boss:SetAttribute("ReviewHold", list[math.max(st.idx, 1)]) end
						st.skip = false
					end)
				end
				if np then
					np.Triggered:Connect(function()
						local h = boss:GetAttribute("ReviewHold")
						if h then
							local i = table.find(list, h) or 1
							boss:SetAttribute("ReviewHold", list[i % #list + 1])
						end
						st.skip = true
					end)
				end
			end
			local function waitFor(len)
				local t = 0
				while t < len and handle.running and not st.skip do
					task.wait(0.1)
					t += 0.1
				end
				st.skip = false
			end
			while handle.running do
				waitAtLine()
				if not handle.running then break end
				local name
				local held = boss:GetAttribute("ReviewHold")
				if held and table.find(list, held) then
					name = held
					st.idx = table.find(list, held)
				else
					st.idx = st.idx % #list + 1
					name = list[st.idx]
				end
				if not name then break end
				local lead = name == "windup" and "attack" or name
				local move = Moves.resolve(bt, id, lead)
				setNow(plate, (held and "HOLD: " or "") .. (name == "windup" and "wind-up, strike" or name))
				local t0 = os.clock()
				local len = move.length
				if name == "windup" then
					BossMoves.windup(boss, D.WINDUP_S)
					task.wait(D.WINDUP_S)
					BossMoves.strike(boss)
					len = 0.45
				elseif move.loop then
					BossMoves.loop(boss, name, { phase = 0 })
					len = D.LOOP_HOLD[name] or move.length
				else
					BossMoves.play(boss, name)
				end
				waitFor(len)
				local t1 = os.clock()
				row(boss.Name, name, t0, t1, "len " .. len)
				setNow(plate, "- break -")
				if move.final ~= "hold" then BossMoves.stop(boss) end -- the defeat keeps its last pose through the break
				task.wait(held and D.HOLD_BREAK or D.BREAK)
				BossMoves.stop(boss)
			end
		end)
	end
	for _, rig in ipairs(root.Dummies:GetChildren()) do
		task.spawn(function()
			local plate = plateOf(rig.Name)
			pcall(function() Avatar.equipGloves(rig) end)
			task.wait(1)
			while handle.running do
				for _, clip in ipairs(D.CLIPS) do
					if not handle.running then break end
					setNow(plate, clip)
					local t0 = os.clock()
					local track = Avatar.playClip(clip, nil, rig)
					if track then
						local w = 0 -- the first play of a clip loads it: Length is 0 until then
						while track.Length == 0 and w < 5 do task.wait(0.1) w += 0.1 end
						t0 = os.clock()
						local len = track.Length
						if track.Looped then len = D.CLIP_LOOP_HOLD end
						task.wait(len)
						Avatar.stopClip(clip, rig)
						row(rig.Name, clip, t0, os.clock(), "len " .. len)
					else
						task.wait(1)
						row(rig.Name, clip, t0, os.clock(), "NO TRACK")
					end
					setNow(plate, "- break -")
					task.wait(D.BREAK)
				end
			end
		end)
	end
	function handle.stop()
		handle.running = false
		for _, b in ipairs(root.Bosses:GetChildren()) do BossMoves.stop(b) end
	end
	return handle
end

return D
