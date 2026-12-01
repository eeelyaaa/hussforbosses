--!strict
-- Controllers/Input: the three M1 actions on every input (docs/controls.md; m1-contract.md section I).
--   Input.kind()            -> "keyboard" | "gamepad" | "touch" (the ForceInput hook overrides)
--   Input.onPunch(fn)       Huss: left mouse or F, right trigger, the Huss button (Ui calls Input.fire)
--   Input.onInteract(fn)    E, X, the prompt button
--   Input.onRun(fn)         Backspace, B, the Run button
--   Input.onKindChanged(fn) the input in use changed (prompts swap their glyph)
--   Input.onPressed(fn)     fn(down: boolean) for the Huss button's pressed look on keyboard and gamepad
--   Input.fire(action, src) the one entry every binding goes through (Ui buttons and TestClient's hooks use it)
--   Input.onPunchRelease(fn) M3 (m3-contract.md I): the release edge of the Huss input, fn(source, t, rawId). The press
--                           handlers get (source, t, rawId) too: a hold ends only on the release of the SAME rawId.
--   Input.release(src, t, rawId)  the one entry for a release (TestClient's hooks use it); rawId from the press
--   Input.buttonDown(io?)   the Huss button's down edge (the view's tap callback calls it): fires the press with a fresh
--                           rawId and claims THAT touch (or mouse press): the hold ends on that touch's TouchEnded /
--                           InputEnded, wherever the finger went (pattern touch-holds-end-on-the-touch-and-claim-it)
--   Input.BINDINGS          the table above as data; Input.route(keyCode, inputType) -> action? for the check
-- Every handler gets (source: string, t: number, rawId: string?) where t = os.clock() at the input, taken before anything else.
-- Only the M1 rows are bound here, plus sell and drop (REL-CARRY-2); the rest come with their systems.
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TestHooks = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TestHooks"))

export type Action = "punch" | "interact" | "run" | "sell" | "drop" | "shop" | "menu"
export type Kind = "keyboard" | "gamepad" | "touch"

local Input = {}

-- docs/controls.md rows Punch, Interact, Run. keyboard = KeyCodes or UserInputTypes; touch = the on-screen
-- control that calls Input.fire (built by Ui, M1-08).
Input.BINDINGS = {
	punch = {
		keyboard = { Enum.UserInputType.MouseButton1, Enum.KeyCode.F },
		gamepad = { Enum.KeyCode.ButtonR2 },
		touch = { "HussButton" },
	},
	interact = {
		keyboard = { Enum.KeyCode.E },
		gamepad = { Enum.KeyCode.ButtonX },
		touch = { "PromptButton" },
	},
	run = {
		keyboard = { Enum.KeyCode.Backspace },
		gamepad = { Enum.KeyCode.ButtonB },
		touch = { "RunButton" },
	},
	-- REL-CARRY-2: docs/controls.md "Sell the carried boss" says D-pad down; nothing fired "sell" for it (Controllers/Base only read
	-- D-pad down when Input.on was missing), so it is bound here. Keyboard: the Sell tile (click), as the doc says.
	sell = {
		keyboard = {},
		gamepad = { Enum.KeyCode.DPadDown },
		touch = { "Tile_sell" },
	},
	-- REL-CARRY-2 (the manager, 2026-11-30): DROP the carried boss. G and gamepad Y were free (docs/controls.md); the action only
	-- opens the DROP card (Ui/DropConfirm; REL-CARRY-10: the boss goes on the ground as after a hazard hit), which the server still checks.
	drop = {
		keyboard = { Enum.KeyCode.G },
		gamepad = { Enum.KeyCode.ButtonY },
		touch = { "Tile_drop" },
	},
	-- REL-CONSOLE (2026-12-01): docs/controls.md "Open or close the shop" says B and D-pad up, and Controllers/Shop subscribes to "shop"
	-- (Input.on), but nothing ever fired it: neither key opened the shop (only the tile did). Bound here.
	shop = {
		keyboard = { Enum.KeyCode.B },
		gamepad = { Enum.KeyCode.DPadUp },
		touch = { "Tile_shop" },
	},
	-- REL-CONSOLE (TEAM CALL CONSOLE-1): gamepad L1 (free per docs/controls.md) puts the selection on the HUD slots (Ui/Hud.padMenu); the
	-- D-pad walks them, A opens one, B or L1 leaves. Keyboard and touch reach the slots directly (click, tap).
	menu = {
		keyboard = {},
		gamepad = { Enum.KeyCode.ButtonL1 },
		touch = {},
	},
}

local listeners: { [string]: { (string, number, string?) -> () } } = { punch = {}, interact = {}, run = {}, kind = {}, pressed = {}, punchUp = {}, sell = {}, drop = {}, shop = {}, menu = {} }

local function add(list: { any }, fn: any): () -> ()
	table.insert(list, fn)
	return function()
		local i = table.find(list, fn)
		if i then
			table.remove(list, i)
		end
	end
end

function Input.onPunch(fn: (string, number, string?) -> ()): () -> ()
	return add(listeners.punch, fn)
end
function Input.onPunchRelease(fn: (string, number, string?) -> ()): () -> ()
	return add(listeners.punchUp, fn)
end
function Input.onInteract(fn: (string, number) -> ()): () -> ()
	return add(listeners.interact, fn)
end
function Input.onRun(fn: (string, number) -> ()): () -> ()
	return add(listeners.run, fn)
end
function Input.onKindChanged(fn: (string) -> ()): () -> ()
	return add(listeners.kind, fn :: any)
end
function Input.onPressed(fn: (boolean) -> ()): () -> ()
	return add(listeners.pressed, fn :: any)
end

-- M3-26 / M3-F5-3: the one generic subscription. Input.on("punch" | "interact" | "run" | "punchUp" | "pressed" | "kind", fn) returns
-- the disconnect, exactly as the named onX functions do (they stay). Other names ("shop", "sell") are kept for their binding (M3-38). The roam fight prompt needs no binding of its own: FIGHT is the
-- Huss action in range, so a mouse click or F, the right trigger and a tap on the Huss button all arrive as "punch" and
-- Main.client routes it to Fight.requestStart; E / X / the prompt button reach it through Prompts.onPress ("start").
function Input.on(event: string, fn: any): () -> ()
	-- Base ("sell") and Shop ("shop") already subscribe to events the M3-38 binding will fire; an unknown name just gets its own list.
	local list = listeners[event]
	if list == nil then
		list = {}
		listeners[event] = list
	end
	return add(list, fn)
end

-- Counts per action and source, for the scripted controls check.
Input.counts = {} :: { [string]: number }

-- Held raw presses, by rawId: { io, source, keyCode, inputType }. A release edge goes out when the
-- claimed InputObject ends (TouchEnded / InputEnded / Cancel), or, for a key or button, when that key or button ends.
type Held = { io: InputObject?, source: string, keyCode: Enum.KeyCode?, inputType: Enum.UserInputType?, claimable: boolean }
local held: { [string]: Held } = {}

function Input.fire(action: Action, source: string?, t: number?, rawId: string?)
	local now = t or os.clock()
	local src = source or "code"
	local key = action .. ":" .. src
	Input.counts[key] = (Input.counts[key] or 0) + 1
	for _, fn in ipairs(table.clone(listeners[action])) do
		task.spawn(fn :: any, src, now, rawId)
	end
end

-- The release edge of the Huss input (M3). rawId says which press this ends (nil = the code path: ends any hold).
function Input.release(source: string?, t: number?, rawId: string?)
	local now = t or os.clock()
	local src = source or "code"
	if rawId then
		held[rawId] = nil
	end
	local key = "punchUp:" .. src
	Input.counts[key] = (Input.counts[key] or 0) + 1
	for _, fn in ipairs(table.clone(listeners.punchUp)) do
		task.spawn(fn :: any, src, now, rawId)
	end
end

local rawN = 0
local function newRawId(prefix: string): string
	rawN += 1
	return prefix .. rawN
end
Input.held = held

local function endHeld(rawId: string, t: number)
	local h = held[rawId]
	if not h then
		return
	end
	held[rawId] = nil
	Input.release(h.source, t, rawId)
end

-- A touch or click that began on a GuiButton arrives processed; remembered for a moment so the button's own down
-- callback (before or after it) can claim its InputObject.
local lastGui: { io: InputObject, t: number }? = nil
local unclaimed: string? = nil -- a button press that has not found its InputObject yet
local unclaimedAt = 0
local CLAIM_WINDOW_S = 0.1

local function claim(rawId: string, io: InputObject)
	local h = held[rawId]
	if h then
		h.io = io
		h.inputType = io.UserInputType
		h.claimable = false
	end
end

-- The Huss button's down edge. io = the InputObject when the view passes it; otherwise it is found from the
-- UserInputService.InputBegan of the same touch or click (either order, within 0.1 s).
function Input.buttonDown(io: InputObject?, t: number?)
	local now = t or os.clock()
	local rawId = newRawId("btn")
	local src = if io and io.UserInputType == Enum.UserInputType.Touch then "touch" elseif io then "keyboard" else Input.kind()
	held[rawId] = { io = nil, source = src, claimable = true }
	if io then
		claim(rawId, io)
	elseif lastGui and os.clock() - lastGui.t < CLAIM_WINDOW_S then
		claim(rawId, lastGui.io)
		lastGui = nil
	else
		unclaimed, unclaimedAt = rawId, os.clock()
	end
	Input.fire("punch", held[rawId].source, now, rawId)
	return rawId
end

-- The input in use. Last real input wins; the ForceInput hook (Studio only) overrides.
local current: Kind = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "touch" else "keyboard"

local function kindOf(inputType: Enum.UserInputType): Kind?
	if inputType == Enum.UserInputType.Touch then
		return "touch"
	elseif inputType.Name:match("^Gamepad") then
		return "gamepad"
	elseif inputType == Enum.UserInputType.Keyboard or inputType.Name:match("^Mouse") then
		return "keyboard"
	end
	return nil
end

function Input.kind(): Kind
	local forced = TestHooks.get("ForceInput")
	if forced == "touch" or forced == "gamepad" or forced == "keyboard" then
		return forced
	end
	return current
end

local lastReported: Kind = Input.kind()
local function notifyKind()
	local k = Input.kind()
	if k ~= lastReported then
		lastReported = k
		for _, fn in ipairs(table.clone(listeners.kind)) do
			task.spawn(fn :: any, k)
		end
	end
end

-- Which action a key or mouse button maps to (nil = none). Shared by the live handler and the check.
function Input.route(keyCode: Enum.KeyCode, inputType: Enum.UserInputType): Action?
	for action, rows in pairs(Input.BINDINGS) do
		for _, list in ipairs({ rows.keyboard, rows.gamepad }) do
			for _, b in ipairs(list) do
				if b == keyCode or b == inputType then
					return action :: Action
				end
			end
		end
	end
	return nil
end

local GuiService = game:GetService("GuiService")
local UI_KEYS = { [Enum.KeyCode.ButtonB] = true, [Enum.KeyCode.DPadUp] = true, [Enum.KeyCode.DPadDown] = true, [Enum.KeyCode.DPadLeft] = true, [Enum.KeyCode.DPadRight] = true }

local started = false
function Input.start()
	if started then
		return
	end
	started = true
	UserInputService.LastInputTypeChanged:Connect(function(inputType)
		local k = kindOf(inputType)
		if k then
			current = k
			notifyKind()
		end
	end)
	if TestHooks.get("ForceInput") ~= nil or game:GetService("RunService"):IsStudio() then
		workspace:GetAttributeChangedSignal(TestHooks.PREFIX .. "ForceInput"):Connect(notifyKind)
	end
	local function began(io: InputObject, processed: boolean)
		local t = os.clock()
		-- A tap on a GuiButton (the Huss button itself, menus) arrives processed; the button fires on its own, and its
		-- InputObject is kept so the button's press can claim it (buttonDown).
		if processed then
			if io.UserInputType == Enum.UserInputType.Touch or io.UserInputType == Enum.UserInputType.MouseButton1 then
				if unclaimed and held[unclaimed] and t - unclaimedAt < CLAIM_WINDOW_S then
					claim(unclaimed, io)
					unclaimed = nil
				else
					lastGui = { io = io, t = t }
				end
			end
			return
		end
		local action = Input.route(io.KeyCode, io.UserInputType)
		if action and UI_KEYS[io.KeyCode] and GuiService.SelectedObject ~= nil then
			action = nil -- REL-CONSOLE: while a menu holds the gamepad selection, B and the D-pad belong to the menu (B never also runs from a fight)
		end
		if action then
			local src = kindOf(io.UserInputType) or "keyboard"
			local rawId: string? = nil
			if action == "punch" then
				for _, fn in ipairs(table.clone(listeners.pressed)) do
					task.spawn(fn :: any, true)
				end
				rawId = newRawId("raw")
				held[rawId] = { io = io, source = src, keyCode = io.KeyCode, inputType = io.UserInputType, claimable = false }
			end
			Input.fire(action, src, t, rawId)
		end
	end
	UserInputService.InputBegan:Connect(began)
	local function ended(io: InputObject)
		local t = os.clock()
		if Input.route(io.KeyCode, io.UserInputType) == "punch" then
			for _, fn in ipairs(table.clone(listeners.pressed)) do
				task.spawn(fn :: any, false)
			end
		end
		-- the touch or click that began a button press ends it; a key or button ends its own press
		for rawId, h in pairs(table.clone(held)) do
			local sameType = h.inputType == io.UserInputType and io.UserInputType ~= Enum.UserInputType.Touch
			local sameKey = h.keyCode ~= nil and h.keyCode ~= Enum.KeyCode.Unknown and h.keyCode == io.KeyCode
			if h.io == io or sameKey or (sameType and (h.keyCode == nil or h.keyCode == Enum.KeyCode.Unknown)) then
				endHeld(rawId, t)
			end
		end
	end
	Input._began, Input._ended = began, ended -- for the client probe: stand-in InputObjects (real touches can not be injected)
	UserInputService.InputEnded:Connect(ended)
	-- TouchEnded repeats InputEnded for a touch; endHeld removes the entry, so the second one finds nothing
	UserInputService.TouchEnded:Connect(function(touch: InputObject)
		ended(touch)
	end)
end

return Input
