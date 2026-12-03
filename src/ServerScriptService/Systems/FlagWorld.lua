--!strict
-- Systems/FlagWorld (M7 W2, scripter D; requirements/m7-contract.md section 4 and TEAM CALL M7-CT-8; m7-plan.md W0-FLAGS rule 5):
-- world pieces behind a feature flag. "Nothing of an off feature is visible to players": a piece that belongs to a flag is built by
-- its `studio/` script into ServerStorage.FlagWorld.<FLAG> (one Folder per flag, nothing in Workspace), and this system parents that
-- folder's pieces into Workspace.FlagWorld.<FLAG> only while the flag is SHOWN, and back to ServerStorage while it is not. So on Live
-- with the flag off the pieces do not exist in Workspace at all (the released look; Workspace.FlagWorld itself is absent while nothing
-- is shown), and a client cannot see, stream or touch them.
--
-- Shown = Config.Features.on(FLAG) and none of UNLESS[FLAG] is on (ZONE7_TEASE: the cracked-wall overlay goes when ZONE7 itself is on,
-- contract section 5: "ZONE7 on removes the ZONE7_TEASE overlay"). Checked at start and on every Features.onChanged (Studio's
-- HFB_Flag_<NAME> hooks; a Live server's flags never change while it runs).
--
-- Children of ServerStorage.FlagWorld.<FLAG>:
--   * any Instance but a Configuration: a PIECE. Moved (same instance, never cloned) to Workspace.FlagWorld.<FLAG> while shown.
--   * a Configuration: a DIRECTIVE on pieces already in the saved world, never moved itself. Attributes:
--       Root  (string)  dotted path from Workspace to the model holding the parts, e.g. "Skyline.BigBag" (else DEFAULT_ROOT[name])
--       Parts (string)  comma list of part names under Root (searched recursively, first match)
--       Tag   (string)  while shown: the parts get this CollectionService tag (only if they did not already have it) and every other
--                       attribute of the directive except Root / Parts / Tag / Hide (e.g. Hinge, Axis for Controllers/Sway); while not
--                       shown the tag is removed and those attributes restored to what they were
--       Hide  (boolean) true: while shown the parts are moved out of Workspace into ServerStorage.FlagWorld._held.<FLAG> (a piece
--                       of the released world that the feature replaces), and put back under their old parent while not shown
--       Shift (Vector3) M7.5 (M75-CT; m7.5-contract.md section 4): while shown every part's CFrame is its built CFrame + Shift (the SAME
--                       instances move: ZONE7 moves Workspace.Skyline.BigBag 200 studs down the lane), and while not shown each goes
--                       back to the exact CFrame it had. Anchored parts only (an unanchored one is skipped with a note). A part is in at
--                       most one Shift directive. Hide and Shift in one directive: Hide wins (the part is held, not moved)
--   Parts = "*" (M7.5): every BasePart under Root (descendants; Root itself if it is a part), so a whole model (an end wall's Model, the
--   Big Bag's folder) needs no name list.
--   A directive whose Root or a part is missing is skipped with one printed note (nothing else changes).
--
-- API: FlagWorld.start(), FlagWorld.shown(flag) -> boolean (the rule), FlagWorld.apply(flag) (re-apply now; checks),
--   FlagWorld.refresh() (every flag), FlagWorld.state() -> { [flag]: { shown, pieces, tagged, held } } (checks), FlagWorld.UNLESS.
-- No remote, no save, no client code: clients see the pieces by normal replication.
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)

local FlagWorld = {}

FlagWorld.STORE = "FlagWorld" -- ServerStorage.<STORE>.<FLAG> (built by studio/ scripts) and Workspace.<STORE>.<FLAG> (while shown)
FlagWorld.HELD = "_held" -- ServerStorage.<STORE>._held.<FLAG>: released-world parts a Hide directive took out
-- A flag's world is NOT shown while any of these is on (contract section 5).
-- A directive's Root when it has no Root attribute, by directive name (the builder's BagSway names parts of Workspace.Skyline.BigBag;
-- team/verification/m7-tease-tube.md, "Lines for scripter D").
FlagWorld.DEFAULT_ROOT = {
	BagSway = "Skyline.BigBag",
} :: { [string]: string }
FlagWorld.UNLESS = {
	ZONE7_TEASE = { "ZONE7" },
} :: { [string]: { string } }

-- per flag: what this server did (so it can be undone exactly)
type TagRec = { part: BasePart, tag: string, addedTag: boolean, attrs: { { name: string, old: any } } } -- a list: a nil old value must be kept too
type HoldRec = { inst: Instance, parent: Instance }
type ShiftRec = { part: BasePart, cf: CFrame } -- M7.5
local applied: { [string]: { shown: boolean, tagged: { TagRec }, held: { HoldRec }, shifted: { ShiftRec } } } = {}
local warned: { [string]: boolean } = {}

-- A skipped directive or an unknown folder is PRINTED once (not warned: the play checks count every [HFB] warning as a failure of the
-- check that happens to run). studio/checks/FlagWorld.lua asserts that every directive in the place resolves.
local function warnOnce(key: string, msg: string)
	if warned[key] then
		return
	end
	warned[key] = true
	print("[HFB] FlagWorld: " .. msg)
end
FlagWorld._notes = warned

local function features(): any
	return (Config :: any).Features
end

local function knownFlag(name: string): boolean
	return (features().FLAGS :: any)[name] ~= nil
end

-- REL75-WORLD-1 (scripter-rel75b, 2026-12-03; the manager: "let's just make my studio look the way it would look for a player"): the
-- SAVED place now holds every Live = true flag's world already shown (studio/LiveWorld.lua puts it there in edit mode). A server start
-- still runs reconcile() (everything back) and then refresh() (what the flags say), so it ends in exactly the world it always made, and a
-- Studio hook forcing a flag off still gives the old world. ruleFn: an edit-mode copy of this module (studio/LiveWorld.lua,
-- checks/PreSaveFlagWorld.lua) replaces "is the flag on" with the Live configured value (no hooks); nil on every server.
FlagWorld.ruleFn = nil :: ((string) -> boolean)?

local function isOn(name: string): boolean
	local fn = FlagWorld.ruleFn
	if fn then
		return fn(name) == true
	end
	return features().on(name) == true
end

-- The rule: the flag is on and nothing in UNLESS[flag] is on.
function FlagWorld.shown(flag: string): boolean
	if not knownFlag(flag) or not isOn(flag) then
		return false
	end
	for _, other in ipairs(FlagWorld.UNLESS[flag] or {}) do
		if knownFlag(other) and isOn(other) then
			return false
		end
	end
	return true
end

local function store(): Instance?
	return ServerStorage:FindFirstChild(FlagWorld.STORE)
end

local function folderIn(parent: Instance, name: string): Instance
	local f = parent:FindFirstChild(name)
	if f then
		return f
	end
	local nf = Instance.new("Folder")
	nf.Name = name
	nf.Parent = parent
	return nf
end

local function resolve(path: any): Instance?
	if typeof(path) ~= "string" or path == "" then
		return nil
	end
	local at: Instance? = workspace
	for seg in string.gmatch(path, "[^%.]+") do
		at = if at then at:FindFirstChild(seg) else nil
	end
	return at
end

-- M75-SEC M1: what show() did, written ON the parts (attributes are saved with the place), so a server that starts from a place
-- saved with a flag's world shown can undo it without this server's in-memory record (FlagWorld.reconcile).
FlagWorld.ATTR_HELD = "FW_HeldFrom" -- string: the dotted path from Workspace of the parent a Hide directive took the part from ("" = Workspace)
FlagWorld.ATTR_SHIFT = "FW_ShiftFrom" -- CFrame: the built CFrame a Shift directive moved the part from
FlagWorld.ATTR_TAG = "FW_TagAdded" -- string: the tag a Tag directive added

-- The dotted path from Workspace (resolve()'s format); "" for Workspace itself.
local function pathOf(inst: Instance): string
	local segs = {}
	local at: Instance? = inst
	while at and at ~= workspace do
		table.insert(segs, 1, at.Name)
		at = at.Parent
	end
	return table.concat(segs, ".")
end

local function partsOf(cfg: Configuration, flag: string): { BasePart }?
	local root = resolve(cfg:GetAttribute("Root") or FlagWorld.DEFAULT_ROOT[cfg.Name])
	if not root then
		warnOnce(flag .. "/" .. cfg.Name .. "/root", ("%s.%s: Root %q not found in Workspace; directive skipped"):format(flag, cfg.Name, tostring(cfg:GetAttribute("Root"))))
		return nil
	end
	local list = cfg:GetAttribute("Parts")
	if typeof(list) ~= "string" then
		warnOnce(flag .. "/" .. cfg.Name .. "/parts", ("%s.%s: no Parts attribute; directive skipped"):format(flag, cfg.Name))
		return nil
	end
	local out = {}
	if list == "*" then -- M7.5: every BasePart under Root
		if (root :: Instance):IsA("BasePart") then
			table.insert(out, root :: BasePart)
		end
		for _, d in ipairs((root :: Instance):GetDescendants()) do
			if d:IsA("BasePart") then
				table.insert(out, d)
			end
		end
		if #out == 0 then
			warnOnce(flag .. "/" .. cfg.Name .. "/empty", ("%s.%s: Parts * found no part under %s; directive skipped"):format(flag, cfg.Name, (root :: Instance):GetFullName()))
			return nil
		end
		return out
	end
	for name in string.gmatch(list, "[^,%s]+") do
		local p = (root :: Instance):FindFirstChild(name, true)
		if not (p and p:IsA("BasePart")) then
			warnOnce(flag .. "/" .. cfg.Name .. "/" .. name, ("%s.%s: part %q not found under %s; directive skipped"):format(flag, cfg.Name, name, (root :: Instance):GetFullName()))
			return nil
		end
		table.insert(out, p :: BasePart)
	end
	return out
end

local RESERVED = { Root = true, Parts = true, Tag = true, Hide = true, Shift = true }

local function show(flag: string, src: Instance, rec: any)
	-- pieces
	local pieces: { Instance } = {}
	for _, c in ipairs(src:GetChildren()) do
		if not c:IsA("Configuration") then
			table.insert(pieces, c)
		end
	end
	if #pieces > 0 then
		local dst = folderIn(folderIn(workspace, FlagWorld.STORE), flag)
		for _, c in ipairs(pieces) do
			c.Parent = dst
		end
	end
	-- directives
	for _, cfg in ipairs(src:GetChildren()) do
		if cfg:IsA("Configuration") then
			local parts = partsOf(cfg :: Configuration, flag)
			if parts then
				local tag = cfg:GetAttribute("Tag")
				if typeof(tag) == "string" and tag ~= "" then
					for _, p in ipairs(parts) do
						local r: TagRec = { part = p, tag = tag, addedTag = not CollectionService:HasTag(p, tag), attrs = {} }
						for k, v in pairs(cfg:GetAttributes()) do
							if not RESERVED[k] then
								table.insert(r.attrs, { name = k, old = p:GetAttribute(k) }) -- the old value (nil = none)
								p:SetAttribute(k, v)
							end
						end
						if r.addedTag then
							CollectionService:AddTag(p, tag)
							p:SetAttribute(FlagWorld.ATTR_TAG, tag) -- M75-SEC M1: saved with the place, so reconcile can undo it
						end
						table.insert(rec.tagged, r)
					end
				end
				if cfg:GetAttribute("Hide") == true then
					local held = folderIn(folderIn(folderIn(ServerStorage, FlagWorld.STORE), FlagWorld.HELD), flag)
					for _, p in ipairs(parts) do
						table.insert(rec.held, { inst = p, parent = p.Parent :: Instance })
						p:SetAttribute(FlagWorld.ATTR_HELD, pathOf(p.Parent :: Instance)) -- M75-SEC M1: where it goes back, saved with the place
						p.Parent = held
					end
				else
					local shift = cfg:GetAttribute("Shift")
					if typeof(shift) == "Vector3" and shift.Magnitude > 0 then -- M7.5: the same parts, moved
						for _, p in ipairs(parts) do
							if p:GetAttribute(FlagWorld.ATTR_SHIFT) ~= nil then
								-- REL75-WORLD-1: already shifted (its record is on it): never a second shift
								warnOnce(flag .. "/" .. cfg.Name .. "/shifted", ("%s.%s: parts already carry %s; not shifted again"):format(flag, cfg.Name, FlagWorld.ATTR_SHIFT))
							elseif p.Anchored then
								table.insert(rec.shifted, { part = p, cf = p.CFrame })
								p:SetAttribute(FlagWorld.ATTR_SHIFT, p.CFrame) -- M75-SEC M1: the built CFrame, saved with the place
								p.CFrame = p.CFrame + shift
							else
								warnOnce(flag .. "/" .. cfg.Name .. "/unanchored/" .. p.Name, ("%s.%s: %s is not anchored; not shifted"):format(flag, cfg.Name, p:GetFullName()))
							end
						end
					end
				end
			end
		end
	end
end

local function hide(flag: string, src: Instance, rec: any)
	local wsRoot = workspace:FindFirstChild(FlagWorld.STORE)
	local dst = wsRoot and wsRoot:FindFirstChild(flag)
	if dst then
		for _, c in ipairs(dst:GetChildren()) do
			c.Parent = src
		end
		dst:Destroy()
	end
	if wsRoot and #wsRoot:GetChildren() == 0 then
		wsRoot:Destroy()
	end
	for i = #rec.tagged, 1, -1 do
		local r: TagRec = rec.tagged[i]
		if r.addedTag then
			CollectionService:RemoveTag(r.part, r.tag)
			r.part:SetAttribute(FlagWorld.ATTR_TAG, nil)
		end
		for _, a in ipairs(r.attrs) do
			r.part:SetAttribute(a.name, a.old)
		end
	end
	table.clear(rec.tagged)
	for i = #rec.shifted, 1, -1 do -- M7.5: back to the exact built CFrame
		local sh = rec.shifted[i]
		if sh.part.Parent ~= nil then
			sh.part.CFrame = sh.cf
		end
		sh.part:SetAttribute(FlagWorld.ATTR_SHIFT, nil)
	end
	table.clear(rec.shifted)
	for i = #rec.held, 1, -1 do
		local h: HoldRec = rec.held[i]
		if h.parent and h.parent.Parent ~= nil then
			h.inst.Parent = h.parent
			h.inst:SetAttribute(FlagWorld.ATTR_HELD, nil)
		end
	end
	table.clear(rec.held)
	local s = store()
	local heldRoot = s and s:FindFirstChild(FlagWorld.HELD)
	local heldF = heldRoot and heldRoot:FindFirstChild(flag)
	if heldF and #heldF:GetChildren() == 0 then
		heldF:Destroy()
	end
	if heldRoot and #heldRoot:GetChildren() == 0 then
		heldRoot:Destroy()
	end
end

-- Puts one flag's world where the rule says (idempotent).
function FlagWorld.apply(flag: string)
	local s = store()
	local src = s and s:FindFirstChild(flag)
	if not src or flag == FlagWorld.HELD then
		return
	end
	if not knownFlag(flag) then
		warnOnce("unknown/" .. flag, ("ServerStorage.%s.%s names no flag in Config.Features; left in ServerStorage"):format(FlagWorld.STORE, flag))
		return
	end
	local rec = applied[flag]
	if not rec then
		rec = { shown = false, tagged = {}, held = {}, shifted = {} }
		applied[flag] = rec
	end
	local want = FlagWorld.shown(flag)
	if want == rec.shown then
		return
	end
	if want then
		show(flag, src, rec)
	else
		hide(flag, src, rec)
	end
	rec.shown = want
end

function FlagWorld.refresh()
	local s = store()
	if not s then
		return
	end
	for _, f in ipairs(s:GetChildren()) do
		if f.Name ~= FlagWorld.HELD then
			FlagWorld.apply(f.Name)
		end
	end
end

-- For checks: what is applied now.
function FlagWorld.state(): { [string]: any }
	local out = {}
	local ws = workspace:FindFirstChild(FlagWorld.STORE)
	for flag, rec in pairs(applied) do
		local dst = ws and ws:FindFirstChild(flag)
		out[flag] = { shown = rec.shown, pieces = if dst then #dst:GetChildren() else 0, tagged = #rec.tagged, held = #rec.held, shifted = #rec.shifted }
	end
	return out
end

-- ---------------------------------------------------------------- the specials' world templates (pre-save 2026-12-03, scripter-presave2)
-- A special's Boss_<id> template (tag HFB_Boss, built by studio/SetupBosses on its zone's Fixed pad, Persistent) is in the SAVED place so the
-- client can take its template when the feature is on. While the special's flag (Config.Specials.ROWS[id].flag) is OFF the template is not in
-- Workspace at all: it waits in ServerStorage.<TEMPLATES> under its own name and goes back to its old parent when the flag turns on (Studio
-- hooks only; a Live server's flags never change). So on Live with GIANT off no client streams, draws (not even for the first seconds of a
-- join, before BossVisuals hides the pads), raycasts or downloads the giant. Runs first in FlagWorld.start (Main starts FlagWorld first).
FlagWorld.TEMPLATES = "HFB_FlagTemplates"
type TplRec = { model: Model, parent: Instance }
local heldTemplates: { [string]: { TplRec } } = {} -- flag -> templates this server took out

local function specialsByFlag(): { [string]: { [string]: boolean } }
	local out = {}
	local rows = (Config :: any).Specials and (Config :: any).Specials.ROWS
	if type(rows) == "table" then
		for id, row in pairs(rows) do
			if type(row) == "table" and type(row.flag) == "string" then
				out[row.flag] = out[row.flag] or {}
				out[row.flag][id] = true
			end
		end
	end
	return out
end

function FlagWorld.applyTemplates(flag: string)
	local ids = specialsByFlag()[flag]
	if not ids or not knownFlag(flag) then
		return
	end
	local on = features().on(flag)
	local held = heldTemplates[flag]
	if on then
		if held then
			for _, r in ipairs(held) do
				if r.model.Parent ~= nil and r.parent.Parent ~= nil then
					r.model.Parent = r.parent
				end
			end
			heldTemplates[flag] = nil
			local box = ServerStorage:FindFirstChild(FlagWorld.TEMPLATES)
			if box and #box:GetChildren() == 0 then
				box:Destroy()
			end
		end
		return
	end
	for _, m in ipairs(CollectionService:GetTagged("HFB_Boss")) do -- stream-ok: server
		local cid = m:GetAttribute("CreatureId")
		if m:IsA("Model") and typeof(cid) == "string" and ids[cid] and m:IsDescendantOf(workspace) then
			heldTemplates[flag] = heldTemplates[flag] or {}
			table.insert(heldTemplates[flag], { model = m :: Model, parent = m.Parent :: Instance })
			m.Parent = folderIn(ServerStorage, FlagWorld.TEMPLATES)
		end
	end
end

-- For checks (FlagsOffM7 O9 reads the folder; TplToggle reads this list): the template ids held out of Workspace now, per flag.
function FlagWorld.heldTemplates(): { [string]: { string } }
	local out = {}
	for flag, list in pairs(heldTemplates) do
		out[flag] = {}
		for _, r in ipairs(list) do
			table.insert(out[flag], tostring(r.model:GetAttribute("CreatureId")))
		end
	end
	return out
end

-- M75-SEC M1: a place SAVED with a flag's world shown must not ship it. Before the first apply, put every shown piece back in
-- ServerStorage, every held part back under the parent it was taken from (FW_HeldFrom), every shifted part on its built CFrame
-- (FW_ShiftFrom) and every added tag off (FW_TagAdded); then FlagWorld.refresh() shows only what the flags say. Warns only when it
-- found something (a clean place is silent). Returns the counts (checks).
function FlagWorld.reconcile(): { [string]: any }
	local n: any = { pieces = 0, unheld = 0, stuck = 0, shifted = 0, tags = 0, flags = {} }
	local wsRoot = workspace:FindFirstChild(FlagWorld.STORE)
	if wsRoot then
		for _, f in ipairs(wsRoot:GetChildren()) do
			table.insert(n.flags, f.Name)
			local back = folderIn(folderIn(ServerStorage, FlagWorld.STORE), f.Name)
			for _, c in ipairs(f:GetChildren()) do
				c.Parent = back
				n.pieces += 1
			end
		end
		wsRoot:Destroy()
	end
	local s0 = store()
	local heldRoot = s0 and s0:FindFirstChild(FlagWorld.HELD)
	if heldRoot then
		for _, ff in ipairs(heldRoot:GetChildren()) do
			for _, c in ipairs(ff:GetChildren()) do
				local from = c:GetAttribute(FlagWorld.ATTR_HELD)
				local parent = if typeof(from) == "string" then (if from == "" then workspace else resolve(from)) else nil
				if parent then
					c.Parent = parent
					c:SetAttribute(FlagWorld.ATTR_HELD, nil)
					n.unheld += 1
				else
					n.stuck += 1
				end
			end
			if #ff:GetChildren() == 0 then
				ff:Destroy()
			end
		end
		if #heldRoot:GetChildren() == 0 then
			heldRoot:Destroy()
		end
	end
	for _, d in ipairs(workspace:GetDescendants()) do -- stream-ok: server, once at start
		if d:IsA("BasePart") then
			local cf = d:GetAttribute(FlagWorld.ATTR_SHIFT)
			if typeof(cf) == "CFrame" then
				d.CFrame = cf
				d:SetAttribute(FlagWorld.ATTR_SHIFT, nil)
				n.shifted += 1
			end
			local tg = d:GetAttribute(FlagWorld.ATTR_TAG)
			if typeof(tg) == "string" then
				CollectionService:RemoveTag(d, tg)
				d:SetAttribute(FlagWorld.ATTR_TAG, nil)
				n.tags += 1
			end
		end
	end
	if n.pieces + n.unheld + n.stuck + n.shifted + n.tags > 0 then
		-- REL75-WORLD-1: the saved place normally holds the Live flags' worlds shown, so finding them is expected: a print. It stays a
		-- WARNING when a shown piece folder belongs to a flag that is not shown now and no Studio hook forced it off (a place saved with an
		-- off flag's world: the M75-SEC M1 alarm), or when held parts had no record.
		local alarm = {}
		for _, f in ipairs(n.flags or {}) do
			if knownFlag(f) and not FlagWorld.shown(f) and features().forced(f) == nil and FlagWorld.ruleFn == nil then
				table.insert(alarm, f)
			end
		end
		local msg = ("[HFB] FlagWorld: start from a place saved with flag worlds shown (%s); put back: %d pieces, %d held parts (%d without a record stay held), %d shifted parts, %d tags; refresh() shows what the flags say"):format(
			table.concat(n.flags or {}, ","), n.pieces, n.unheld, n.stuck, n.shifted, n.tags)
		if #alarm > 0 or n.stuck > 0 then
			warn(msg .. (if #alarm > 0 then " -- OFF flag world in the saved place: " .. table.concat(alarm, ",") else ""))
		else
			print(msg)
		end
	end
	n.flags = nil
	return n
end

local started = false
function FlagWorld.start()
	if started then
		return
	end
	started = true
	FlagWorld.reconcile() -- M75-SEC M1: before anything is applied
	for flag in pairs(specialsByFlag()) do
		FlagWorld.applyTemplates(flag)
	end
	FlagWorld.refresh()
	features().onChanged(function(name: string, on: boolean)
		FlagWorld.applyTemplates(name)
		-- the flag itself, and every flag whose UNLESS names it. M7.5 (M75-CT): one look at a time on pieces both touch (the Big Bag:
		-- ZONE7_TEASE tags it to sway, ZONE7 shifts it). Turning ON takes the dependants (the overlay) away FIRST, then shows the flag's
		-- world; turning OFF puts the flag's world back FIRST, then lets the dependants show again.
		local deps = {}
		for flag, list in pairs(FlagWorld.UNLESS) do
			if table.find(list, name) then
				table.insert(deps, flag)
			end
		end
		table.sort(deps)
		if on then
			for _, flag in ipairs(deps) do
				FlagWorld.apply(flag)
			end
			FlagWorld.apply(name)
		else
			FlagWorld.apply(name)
			for _, flag in ipairs(deps) do
				FlagWorld.apply(flag)
			end
		end
	end)
end

return FlagWorld
