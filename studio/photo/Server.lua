if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Script HFB_PhotoModeServer (ServerScriptService), built by studio/BuildPhotoMode.lua. STUDIO ONLY: on a live server it deletes the photo scripts
-- and itself FIRST (the installer drops line 1, so nothing above the purge reads the workspace; the M6-SEC L1 rule of review/Guard.lua).
-- Driven by ONE Workspace attribute set in edit mode before Play (or in play, from the server command bar): HFB_Photo = base | punch | fight | icon | carry | flythrough | bosses | bagpower | shot.
-- "shot" (the camera rig, studio/photo/CamRig.lua): HFB_PhotoShot names the shot; SHOT_KIND maps it to the set-up of an existing shot (lane and boss shots place nothing).
-- It sets the shot's state through the game's own test hooks, one state hook at a time, and prints "Photo: ..." lines. See team/verification/m6-photo-mode.md.
local RunService = game:GetService("RunService")
local function purge()
	local sps = game:GetService("StarterPlayer").StarterPlayerScripts
	for _, n in ipairs({ "HFB_PhotoMode", "HFB_CamRig", "HFB_Shots", "HFB_PhotoModeClient", "HFB_PhotoProbe" }) do
		local s = sps:FindFirstChild(n)
		if s then s:Destroy() end
	end
	script:Destroy()
end
if not RunService:IsStudio() then purge() return end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local TestHooks = require(RS:WaitForChild("Shared"):WaitForChild("TestHooks"))
local Session = require(SSS:WaitForChild("Data"):WaitForChild("Session"))
local Systems = SSS:WaitForChild("Systems")
local Roam = require(Systems:WaitForChild("Roam"))
local Fight = require(Systems:WaitForChild("Fight"))
local Zones = require(Systems:WaitForChild("Zones"))
local Carry = require(Systems:WaitForChild("Carry"))

-- ---------------------------------------------------------------- the boy (the manager, 2026-11-30: Roblox's classic default boy; HumanoidDescription, the game's gloves stay)
-- White body colours all over, the default smile, and three Roblox-made default items. Each id is checked with MarketplaceService:GetProductInfo before use:
-- the name must match and the creator must be Roblox (id 1); an item that fails is left OFF and the line says so. Studio-only: players' own avatars are untouched.
local WHITE = Color3.fromRGB(248, 248, 248) -- Institutional white
local FACE_ID = 144075659 -- Roblox's default smile
local ITEMS = {
	{ key = "hair", id = 63690008, want = "pal hair" },
	{ key = "shirt", id = 144076358, want = "motorcycle" },
	{ key = "pants", id = 144076760, want = "dark green jeans" },
}
local verified: { [string]: number } = {}
local function verifyItems()
	local MPS = game:GetService("MarketplaceService")
	for _, it in ipairs(ITEMS) do
		local ok, info = pcall(function() return MPS:GetProductInfo(it.id, Enum.InfoType.Asset) end)
		if not ok then
			warn(("Photo: item %s %d not checked (%s): left OFF"):format(it.key, it.id, tostring(info)))
		else
			local name = tostring(info.Name)
			local creator = info.Creator and info.Creator.Id
			local good = name:lower():find(it.want, 1, true) ~= nil and creator == 1
			print(("Photo: item %s %d = '%s' by creator %s (%s): %s"):format(it.key, it.id, name, tostring(creator), tostring(info.Creator and info.Creator.Name), good and "VERIFIED, used" or "REJECTED, left OFF"))
			if good then verified[it.key] = it.id end
		end
	end
end

-- ---------------------------------------------------------------- the shots (team/requirements/release-art.md section 2)
local BASE_BOSSES = { "z1_t1", "z2_t2", "z3_t3", "z4_t4", "z5_t5", "z2_t6", "z6_t6" } -- spots 1..7, small to big, Star Golem last (the manager: yes)
local PUNCH_BOSSES = { "z1_t1", "z2_t2", "z3_t3", "z4_t4" }
local POWER_MULT = 0.546 -- REL-FIGHT-1 (damage falls with (1/r)^2.5 above the boss's Power): 0.546 gives the same fight length 0.12 did. Was: the player's Power against the fought Titan; the fight lasts as many beats as it takes (2 x the Titan fell in 3.5 s, 0.6 x in 2 to 4 s)
local ICON_POWER_MULT = 0.12 -- the player's Power against Chomp Frog: a few beats, not one
local ICON_ROAMERS = { "z1_roam1", "z1_roam2", "z1_roam3" }
local BAG_START_POWER = 20 -- bagpower: the counter starts low and climbs with every burst

local mine: { [string]: boolean } = {} -- config / client hooks this script set (cleared when the shot ends)
local token = 0
local shotNow: string? = nil

local function say(s: string) print("Photo: " .. s) end

local function cfg(name: string, v: any)
	mine[name] = true
	workspace:SetAttribute("HFB_" .. name, v)
end

-- one state hook: set, wait for the server to consume (clear) it, settle
local function state(name: string, v: any): boolean
	workspace:SetAttribute("HFB_" .. name, v)
	local t = os.clock()
	while workspace:GetAttribute("HFB_" .. name) ~= nil and os.clock() - t < 8 do
		task.wait(0.05)
	end
	local ok = workspace:GetAttribute("HFB_" .. name) == nil
	if not ok then
		warn("Photo: state hook " .. name .. " was not consumed in 8 s")
		workspace:SetAttribute("HFB_" .. name, nil)
	end
	task.wait(0.4)
	return ok
end

local function clearMine()
	for n in pairs(mine) do
		workspace:SetAttribute("HFB_" .. n, nil)
	end
	table.clear(mine)
end

local function localPlayer(): Player?
	local t = os.clock()
	local p = Players:GetPlayers()[1]
	while not p and os.clock() - t < 30 do
		task.wait(0.2)
		p = Players:GetPlayers()[1]
	end
	return p
end

local function plotOf(p: Player): Model?
	local root = workspace:FindFirstChild("Plots")
	if not root then return nil end
	for _, m in ipairs(root:GetChildren()) do
		if m:IsA("Model") and m:GetAttribute("OwnerUserId") == p.UserId then return m end
	end
	return nil
end

-- character, root and the player's plot (the plot is owned a moment after the join)
local function waitReady(p: Player, secs: number): (Model?, BasePart?, Model?)
	local t = os.clock()
	while os.clock() - t < secs do
		local c = p.Character
		local hrp = c and c:FindFirstChild("HumanoidRootPart")
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		local plot = plotOf(p)
		if c and hrp and hum and hum.Health > 0 and plot and c:IsDescendantOf(workspace) then
			return c, hrp :: BasePart, plot
		end
		task.wait(0.2)
	end
	return nil, nil, nil
end

local function applyPlain(char: Model)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local d = Instance.new("HumanoidDescription")
	if next(verified) == nil and not verified._done then verifyItems() verified._done = 0 end
	d.HeadColor, d.TorsoColor = WHITE, WHITE
	d.LeftArmColor, d.RightArmColor = WHITE, WHITE
	d.LeftLegColor, d.RightLegColor = WHITE, WHITE
	d.Face = FACE_ID
	if verified.hair then d.HairAccessory = tostring(verified.hair) end
	if verified.shirt then d.Shirt = verified.shirt end
	if verified.pants then d.Pants = verified.pants end
	local ok, err = pcall(function() hum:ApplyDescription(d) end)
	d:Destroy()
	local p = Players:GetPlayerFromCharacter(char)
	if p and ok then
		-- read back what the humanoid has, for the check row
		local okA, a = pcall(function() return hum:GetAppliedDescription() end)
		if okA and a then
			local hairId = tonumber((tostring(a.HairAccessory):match("%d+"))) or 0
			p:SetAttribute("HFB_PhotoAvatar", ("hair=%d,shirt=%d,pants=%d,head=%s,torso=%s,larm=%s,lleg=%s"):format(hairId, a.Shirt, a.Pants, a.HeadColor:ToHex(), a.TorsoColor:ToHex(), a.LeftArmColor:ToHex(), a.LeftLegColor:ToHex()))
			a:Destroy()
		end
	end
	if not ok then warn("Photo: ApplyDescription failed: " .. tostring(err)) else say("the boy applied") end
end

local function rootHeight(char: Model, hrp: BasePart): number
	local hum = char:FindFirstChildOfClass("Humanoid")
	return (hum and hum.HipHeight or 2) + hrp.Size.Y / 2
end

local function plotFrame(plot: Model): any
	return Carry.plotFrame(plot)
end

-- put the character at `pos` (feet height handled by the caller) facing `lookAt`; the client holds it there when `hold`
local function place(p: Player, char: Model, pos: Vector3, lookAt: Vector3, hold: boolean)
	local flat = Vector3.new(lookAt.X - pos.X, 0, lookAt.Z - pos.Z)
	local cf = CFrame.lookAt(pos, pos + (if flat.Magnitude > 0.01 then flat.Unit else Vector3.zAxis))
	char:PivotTo(cf)
	local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hrp then hrp.AssemblyLinearVelocity = Vector3.zero end
	pcall(Carry.resetAnchor, p)
	p:SetAttribute("HFB_PhotoHold", if hold then cf else nil)
end

-- ---------------------------------------------------------------- per shot
local function grants(list: { string })
	for i, id in ipairs(list) do
		state("GrantBoss", ("%s,to=%d"):format(id, i))
	end
end

local function standNearRoamer(p: Player, char: Model, hrp: BasePart, id: string): boolean
	local pos = Roam.positionAt(id, Zones.now())
	if not pos then return false end
	local half = Roam.extent(id).half
	local at = pos + Vector3.new(0, rootHeight(char, hrp), -(half + 2.5)) -- on the hub side, inside the fight range
	place(p, char, at, pos, false)
	return true
end

local function waitRoamer(id: string, creature: string?, secs: number): boolean
	local t = os.clock()
	while os.clock() - t < secs do
		local g = Roam.get(id)
		if g and (not creature or g.creatureId == creature) then return true end
		task.wait(0.2)
	end
	return false
end

local setup: (string, number, boolean?) -> ()

-- the rig's shots (studio/photo/Shots.lua META.setup) -> the set-up they reuse. flythrough: nothing placed; bossview: nothing placed, the lane of the boss streamed in;
-- titan: the Titan event without the fight; punch, carry, base: as those photo shots.
local SHOT_KIND: { [string]: string } = {
	lane_low = "flythrough", lane_zone1 = "flythrough", lane_zone2 = "flythrough", lane_zone3 = "flythrough", lane_zone4 = "flythrough", lane_zone5 = "flythrough",
	lane_zone6 = "flythrough", lane_zone7 = "flythrough", bag_push = "punch", boss_orbit = "bossview", boss_push = "bossview", boss_spin = "bossview", carry_follow = "carry",
	base_rise = "base", titan_reveal = "titan",
}

-- key 0 on the client (Profile.TestReport "photo_restart"): start the shot over. Fight and icon set the fight up again, bagpower puts the counter back low;
-- the flythrough and the bosses restart on the client alone.
local function watchRestart(p: Player, shot: string, my: number)
	task.spawn(function()
		local seen = TestHooks.reports.photo_restart and TestHooks.reports.photo_restart.json
		while token == my do
			task.wait(0.25)
			local r = TestHooks.reports.photo_restart
			if r and r.json ~= seen then
				seen = r.json
				if token ~= my then return end
				if shot == "fight" or shot == "icon" then
					say("restart: setting " .. shot .. " up again")
					task.spawn(setup, shot, my, true)
				elseif shot == "bagpower" then
					say("restart: power back to " .. BAG_START_POWER)
					state("SetPower", BAG_START_POWER)
				end
			end
		end
	end)
end

-- a fight shot keeps itself going: when the fight ends (a win leaves the boss on the player's head and blocks the next fight) it sets the shot up again
local function watchFight(p: Player, shot: string, my: number)
	task.spawn(function()
		local fought, since = false, 0
		local idleSince = os.clock()
		while token == my do
			task.wait(0.5)
			if Fight.get(p) then
				if not fought then since = os.clock() end
				fought = true
				idleSince = os.clock()
			elseif fought and os.clock() - idleSince > 2 then
				say(("the fight lasted %.1f s; setting %s up again"):format(idleSince - since, shot))
				task.spawn(setup, shot, my, true)
				return
			elseif not fought and os.clock() - idleSince > 40 then
				say("no fight yet: stand at the boss and press the punch key (F or the mouse)")
				idleSince = os.clock()
			end
		end
	end)
end

function setup(shotArg: string, my: number, again: boolean?)
	local shot = shotArg
	local named = TestHooks.get("PhotoShot")
	if shotArg == "shot" then
		if typeof(named) ~= "string" or not SHOT_KIND[named] then
			warn("Photo: HFB_PhotoShot must be one of " .. table.concat((function() local t = {} for k in pairs(SHOT_KIND) do table.insert(t, k) end table.sort(t) return t end)(), ", "))
			return
		end
		shot = SHOT_KIND[named]
	end
	local p = localPlayer()
	if not p then warn("Photo: no player") return end
	if workspace:GetAttribute("HFB_SaveOff") ~= true then
		warn("Photo: REFUSED. Workspace HFB_SaveOff must be true before Play, so the manager's profile is never loaded. Stop play, set HFB_SaveOff = true, play again.")
		return
	end
	p:SetAttribute("HFB_PhotoReady", nil)
	p:SetAttribute("HFB_PhotoHold", nil)
	local t0 = os.clock()
	while (Session.state(p) == nil or Session.state(p) == "loading") and os.clock() - t0 < 30 do task.wait(0.2) end
	local char, hrp, plot = waitReady(p, 40)
	if not (char and hrp and plot) then warn("Photo: the character or the plot did not appear in 40 s") return end
	if not again then task.wait(3) end -- a few seconds after the plot exists (the game's own spawn placement)
	if token ~= my then return end
	say("setting up " .. shot)

	cfg("FxQuality", 3)
	if again then
		pcall(Carry.take, p) -- a win left the boss on the head: it blocks the next fight
	else
		state("Wipe", true)
		char, hrp, plot = waitReady(p, 40)
		if not (char and hrp and plot) or token ~= my then return end
		task.wait(1)
		applyPlain(char)
		state("TutorialStep", 14)
		state("SetPower", 5000)
	end
	local expect = 0
	local frame = plotFrame(plot)

	if shot == "base" then
		grants(BASE_BOSSES)
		expect = #BASE_BOSSES
		cfg("ClockOffset", 3600) -- cash on the pads
		local pos = frame.o + frame.ex * 25 + frame.ey * 12
		local floor = plot.SpawnPoint.Position.Y + plot.SpawnPoint.Size.Y / 2
		place(p, char, Vector3.new(pos.X, floor + rootHeight(char, hrp), pos.Z), Vector3.new(pos.X, 0, pos.Z) - frame.ey * 10, true) -- facing the yard
	elseif shot == "punch" then
		grants(PUNCH_BOSSES)
		expect = #PUNCH_BOSSES
		cfg("AutoRelease", "perfect")
		local pad = plot.BagPad
		local bag = plot.Bag:GetBoundingBox().Position
		place(p, char, pad.Position + Vector3.new(0, pad.Size.Y / 2 + rootHeight(char, hrp), 0), bag, true)
	elseif shot == "fight" then
		cfg("AutoRelease", "perfect")
		cfg("FightAttack", false)
		state("SetZonesBeaten", "1,2")
		state("SetPower", 1000000)
		local id = "z3_titan"
		state("EventStop", "all")
		state("EventStart", "titan,zone=3,creature=z3_t3,now=1")
		if not waitRoamer(id, "z3_t3", 15) then warn("Photo: the Titan did not appear (z3_titan)") return end
		state("SetPower", math.max(1, math.floor(Roam.get(id).power * POWER_MULT)))
		if not standNearRoamer(p, char, hrp, id) then warn("Photo: the Titan is gone") return end
		p:SetAttribute("HFB_PhotoBoss", id)
		watchFight(p, shot, my)
	elseif shot == "icon" then
		cfg("AutoRelease", "perfect")
		cfg("FightAttack", false)
		state("SetPower", 5000)
		local id = ICON_ROAMERS[1]
		state("ForceRoam", id .. "=z1_t1")
		if not waitRoamer(id, "z1_t1", 15) then warn("Photo: the Chomp Frog roamer did not appear (" .. id .. ")") return end
		state("SetPower", math.max(1, math.floor(Roam.get(id).power * ICON_POWER_MULT)))
		if not standNearRoamer(p, char, hrp, id) then warn("Photo: the roamer is gone") return end
		p:SetAttribute("HFB_PhotoBoss", id)
		watchFight(p, shot, my)
	elseif shot == "carry" then
		cfg("LogForce", "clear")
		state("GrantBoss", "z1_t4")
		-- the Rolling Log (hazard 1) of zone 1 (lane Z 248, the hub deck is higher): stand 9 studs inside the zone, facing the hub, the boss on the head
		local log
		for _, m in ipairs(game:GetService("CollectionService"):GetTagged("HFB_Hazard")) do
			if m:GetAttribute("HazardId") == 1 and m:IsDescendantOf(workspace) then log = m break end
		end
		if not log then warn("Photo: no Rolling Log (HFB_Hazard, HazardId 1) in the place") return end
		local home = (log :: Model):GetPivot().Position
		local rh = rootHeight(char, hrp)
		local pos = Vector3.new(home.X, home.Y - 1 + rh, home.Z + 9)
		-- ground under that point
		local rp = RaycastParams.new()
		rp.FilterDescendantsInstances = { char }
		local hit = workspace:Raycast(pos + Vector3.new(0, 20, 0), Vector3.new(0, -60, 0), rp)
		if hit then pos = Vector3.new(pos.X, hit.Position.Y + rh, pos.Z) end
		place(p, char, pos, pos - Vector3.zAxis * 10, named ~= "carry_follow") -- carry_follow: the client walks the avatar toward the hub, so it is not held
		p:SetAttribute("HFB_PhotoLog", home)
	elseif shot == "flythrough" then
		-- nothing is placed: the client carries the (hidden, anchored) character under the camera so the world streams in ahead of it
		p:SetAttribute("HFB_PhotoHold", nil)
	elseif shot == "bosses" then
		-- the creatures are client-side clones on each zone's lane; here the zones are asked for one after another so the first cut has its backdrop
		p:SetAttribute("HFB_PhotoHold", nil)
		for n = 1, 6 do
			local z = 236 + 200 * (n - 1) + 120
			local ok, err = pcall(function() p:RequestStreamAroundAsync(Vector3.new(206, 8, z), 8) end)
			if not ok then warn("Photo: stream request zone " .. n .. " failed: " .. tostring(err)) end
		end
		pcall(function() p:RequestStreamAroundAsync(Vector3.new(206, 8, 356), 8) end)
	elseif shot == "bossview" then
		-- boss_orbit / boss_push: the creature is a client-side clone on its lane; the lane is asked for here so the backdrop is there
		p:SetAttribute("HFB_PhotoHold", nil)
		local id = TestHooks.get("PhotoBossId")
		local zone = tonumber((typeof(id) == "string" and id or "z1_t3"):match("^z(%d)_t%d")) or 1
		pcall(function() p:RequestStreamAroundAsync(Vector3.new(206, 8, 236 + 200 * (zone - 1) + 110), 8) end)
		pcall(function() p:RequestStreamAroundAsync(Vector3.new(206, 8, 236 + 200 * 2 + 150), 8) end) -- boss_spin stands every boss on Shots.SPIN_SPOT (zone 3)
	elseif shot == "titan" then
		-- titan_reveal: the zone 3 Titan event as the fight shot sets it up, but no fight; the client hides the avatar and parks it at the camera
		state("SetZonesBeaten", "1,2")
		state("EventStop", "all")
		state("EventStart", "titan,zone=3,creature=z3_t3,now=1")
		if not waitRoamer("z3_titan", "z3_t3", 15) then warn("Photo: the Titan did not appear (z3_titan)") return end
		p:SetAttribute("HFB_PhotoBoss", "z3_titan")
		p:SetAttribute("HFB_PhotoHold", nil)
		pcall(function() p:RequestStreamAroundAsync(Roam.positionAt("z3_titan", Zones.now()) or Vector3.new(206, 8, 836), 8) end)
	elseif shot == "bagpower" then
		-- the punch shot's set-up with a low Power that climbs
		grants(PUNCH_BOSSES)
		expect = #PUNCH_BOSSES
		cfg("AutoRelease", "perfect")
		state("SetPower", BAG_START_POWER)
		local pad = plot.BagPad
		local bag = plot.Bag:GetBoundingBox().Position
		place(p, char, pad.Position + Vector3.new(0, pad.Size.Y / 2 + rootHeight(char, hrp), 0), bag, true)
	end
	p:SetAttribute("HFB_PhotoExpect", expect)
	p:SetAttribute("HFB_PhotoReady", shotArg)
	if not again then watchRestart(p, shot, my) end
	say("server ready " .. shot)
end

local function onShot()
	local v = TestHooks.get("Photo")
	token += 1
	local my = token
	local p = Players:GetPlayers()[1]
	if p then
		p:SetAttribute("HFB_PhotoReady", nil)
		p:SetAttribute("HFB_PhotoHold", nil)
		p:SetAttribute("HFB_PhotoBoss", nil)
	end
	if typeof(v) ~= "string" then
		if shotNow then say("off") end
		shotNow = nil
		clearMine()
		return
	end
	if not table.find({ "base", "punch", "fight", "icon", "carry", "flythrough", "bosses", "bagpower", "shot" }, v) then
		warn("Photo: HFB_Photo '" .. v .. "' is not one of base, punch, fight, icon, carry, flythrough, bosses, bagpower, shot")
		shotNow = nil
		return
	end
	shotNow = v
	clearMine()
	task.spawn(setup, v, my)
end

workspace:GetAttributeChangedSignal("HFB_Photo"):Connect(onShot)
-- a new shot name in play: set up again only when the world set-up differs (lane and boss shots place nothing; the client rebuilds the shot on its own)
local lastKind: string? = nil
workspace:GetAttributeChangedSignal("HFB_PhotoShot"):Connect(function()
	if TestHooks.get("Photo") ~= "shot" then return end
	local n = TestHooks.get("PhotoShot")
	local kind = typeof(n) == "string" and SHOT_KIND[n] or nil
	if kind and kind == lastKind and (kind == "flythrough" or kind == "bossview") then return end
	lastKind = kind
	onShot()
 end)
task.defer(onShot)
