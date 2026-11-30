--!nonstrict
-- Moves/sig/sp_champ: Champ Roo, the day-7 special (m6-design.md s1; m6-creatures-a.md s11). Never fought, never walks: its moves are an idle, the joey jab
-- and the victory cheer; everything else (the carry rock, the pad extras) falls to the biped set. TEAM CALL M6-CT1-5: bodyType 1, no new body type.
-- Groups: Body (the whole kangaroo, its tail included), Head, FistL / FistR (the gloves), Sig (Lil Jab, the joey in the pouch; pivot at the pouch rim).
--   idle / halfIdle  12 s (Config.Rewards.DAY7.JAB_EVERY_S, one loop = one jab): it bounces on its feet at 2 Hz (0.02 H up, a squash to 0.95 tall on each landing,
--                    the tail's weight), the gloves bobbing opposite (down 0.012 H as the body rises). At 6.0 s Lil Jab pops up 0.06 H out of the pouch and
--                    throws three jabs (0.12 s each: out 0.05 H forward with a yaw of 10, left, right, left, pop 1.1), then ducks back.
--   cheer            the victory cheer (m6-design s1.3): a jump of 1.5 studs in 0.35 s (0.1667 H of the 9 stud boss), both gloves straight up, Lil Jab pops up with
--                    them, the landing squashes and settles at 0.5 s.
-- Cost: the idle is 52 keys on four groups, sampled at the idle rate (15 Hz): a cheap loop.
local Lib = require(script.Parent.Parent._lib)
local K, rest, sorted = Lib.K, Lib.rest, Lib.sorted

local LENGTH = 12 -- Config.Rewards.DAY7.JAB_EVERY_S (a number here, not a require: Moves holds no Config; checks/MovesM6 compares them)
local JAB_AT = 6.0
local JAB_COUNT, JAB_S = 3, 0.12 -- Config.Rewards.DAY7.JAB_COUNT / JAB_S

local function idle(amp, bob)
	-- the loop starts on the landing (the pose its last key ends on), so the wrap never pops
	local keys = { K(0, "Sine", { Body = { p = { 0, 0, 0 }, s = { 1.03, 0.95, 1.03 } } }) }
	local n = math.floor(LENGTH / 0.5 + 0.5)
	for i = 0, n - 1 do
		-- up at the middle of each 0.5 s, landing at its end
		table.insert(keys, K(i * 0.5 + 0.25, "Sine", {
			Body = { p = { 0, amp, 0 }, s = 1 },
			FistL = { p = { 0, -bob, 0 } }, FistR = { p = { 0, -bob, 0 } },
			Head = { p = { 0, -amp * 0.4, 0 } },
		}))
		table.insert(keys, K((i + 1) * 0.5, "Sine", {
			Body = { p = { 0, 0, 0 }, s = { 1.03, 0.95, 1.03 } },
			FistL = rest(), FistR = rest(), Head = rest(),
		}))
	end
	-- Lil Jab: up out of the pouch (0.15 s), three jabs, down again (0.25 s). Yaw: left (+10), right (-10), left (+10).
	local sig = { K(JAB_AT - 0.1, "Quad", { Sig = rest() }), K(JAB_AT + 0.05, "Quad", { Sig = { p = { 0, 0.06, 0 } } }) }
	local t = JAB_AT + 0.05
	for j = 1, JAB_COUNT do
		local yaw = (j % 2 == 1) and 10 or -10
		table.insert(sig, K(t + JAB_S / 2, "Quad", { Sig = { p = { 0, 0.06, -0.05 }, r = { 0, yaw, 0 }, s = 1.1 } }))
		table.insert(sig, K(t + JAB_S, "Quad", { Sig = { p = { 0, 0.06, 0 }, r = { 0, 0, 0 }, s = 1 } }))
		t = t + JAB_S
	end
	table.insert(sig, K(t + 0.25, "Quad", { Sig = rest() }))
	for _, k in ipairs(sig) do
		table.insert(keys, k)
	end
	return { length = LENGTH, loop = true, keys = sorted(keys) }
end

local cheer = {
	length = 0.5,
	keys = sorted({
		K(0, "Quad", { Body = rest(), FistL = rest(), FistR = rest(), Sig = rest() }),
		K(0.175, "Quad", { Body = { p = { 0, 0.1667, 0 }, s = { 0.96, 1.05, 0.96 } } }),
		K(0.35, "QuadIn", { Body = { p = { 0, 0, 0 }, s = { 1.05, 0.92, 1.05 } } }),
		K(0.5, "Back", { Body = rest() }),
		K(0.06, "Quad", { FistL = { r = { 100, 0, 0 } }, FistR = { r = { 100, 0, 0 } }, Sig = { p = { 0, 0.06, 0 } } }),
		K(0.38, "Quad", { FistL = { r = { 100, 0, 0 } }, FistR = { r = { 100, 0, 0 } }, Sig = { p = { 0, 0.06, 0 } } }),
		K(0.5, "Back", { FistL = rest(), FistR = rest(), Sig = rest() }),
	}),
}

return { idle = idle(0.02, 0.012), halfIdle = idle(0.014, 0.008), cheer = cheer }
