--!strict
-- Controllers/Tutorial: the tutorial's client brain (G15). STUB by M5-C-1 (m5-contract.md section 7); filled by M5-T-2
-- (W2). It reads Tutorial.State (Systems/Tutorial is the authority) and drives Ui/Tutorial (screen steps: the darkened
-- screen with a hole; world steps: the vignette, the voxel arrow and beacon through Controllers/Arrow). It never decides a
-- step is done, except the three doneBy 'client' rows of Config.Tutorial, which it reports with Tutorial.Advance.
--   Tutorial.start(ctx)                 ctx from Main.client (Hud, views, Fight, Base, ...)
--   Tutorial.state() -> State?          the last Tutorial.State payload
--   Tutorial.active() -> boolean        a step is showing (screens use it to hide HUD badges: D 6)
--   Tutorial.onState(fn(state))         after every Tutorial.State
--   Tutorial.advance(step) / Tutorial.skip()   send Tutorial.Advance { step } / Tutorial.Skip { confirmed = true }
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tutorial = {}
Tutorial.AUTO_START = false -- started by name from Main.client
Tutorial.STUB = true

local current: any = nil
local listeners: { (any) -> () } = {}

function Tutorial.state(): any?
	return current
end
function Tutorial.active(): boolean
	return current ~= nil and current.done ~= true and (tonumber(current.step) or 0) >= 1
end
function Tutorial.onState(fn: (any) -> ())
	table.insert(listeners, fn)
end

local Net: any = nil
function Tutorial.advance(step: number)
	if Net then
		Net.get("Tutorial", "Advance"):FireServer({ step = step })
	end
end
function Tutorial.skip()
	if Net then
		Net.get("Tutorial", "Skip"):FireServer({ confirmed = true })
	end
end

function Tutorial.start(_ctx: any)
	Net = require(ReplicatedStorage.Shared.Net)
	Net.get("Tutorial", "State").OnClientEvent:Connect(function(s)
		if typeof(s) ~= "table" then
			return
		end
		current = s
		for _, fn in ipairs(listeners) do
			task.spawn(fn, s)
		end
	end)
end

return Tutorial
