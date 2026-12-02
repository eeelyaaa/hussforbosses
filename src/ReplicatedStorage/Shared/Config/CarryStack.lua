--!strict
-- Config.CarryStack: carry more than one boss, unlocked by rebirth (the manager, 2026-12-01; requirements/m7-plan.md, "Added by
-- the manager on 2026-12-01"; contract requirements/m7-contract.md section 3). The manager's answers are fixed here; the rest is
-- the game-designer's carry-stack spec (W0-GD). R0-2 stub (tech-lead, 2026-12-02). Flag CARRY_STACK (off: the limit is 1 for
-- everyone, exactly today's game). Filled by the carry-stack task (W2, scripter E, 2026-12-02) from requirements/m7-carry-stack.md 2.7
-- and section 7. Read by Systems/Carry (Carry.limit), Systems/Fight (the 'carrying' refusal), Systems/Base, Controllers/Carry and
-- Controllers/CarryOthers (the pile on the head).
local CarryStack = {}

-- Limit by rebirth count: index = rebirths (0-based through LIMIT_FROM); the manager: 1 with no rebirth, 2 from rebirth 1, 3 from
-- rebirth 2, "it should stay at 3".
CarryStack.LIMIT_FROM = { [0] = 1, [1] = 2, [2] = 3 } -- rebirths >= 2: 3
CarryStack.MAX = 3
CarryStack.DROP = "all" -- the manager: "hazards drop whole stack" (each with the usual Config.Carry.GRAB_S window)
CarryStack.SPEED_PER_BOSS = 1 -- the manager: "no change in carry speed" (a multiplier per extra boss: 1 = none)
CarryStack.PLACE = "top" -- the manager: "place one by one": Base.Place places the TOP of the stack
CarryStack.LOOK = "head" -- the manager: "stacked on head"
CarryStack.PICKUP = "winWhileCarrying" -- W0-GD sets (open question 2; default: a win while carrying adds to the stack under the limit)
CarryStack.STACK_GAP = 0.5 -- studs between one boss's feet and the head of the boss below (= Config.Carry.HEAD_GAP)
CarryStack.MAX_STACK_HEIGHT = 13 -- studs, the whole pile (3 x 4 + 2 x 0.5): over that a phone's camera loses the lane ahead
-- Height of EACH boss by how many are on the head (1: today's Config.Carry.MAX_HEIGHT 6; the pile grows, but slowly)
CarryStack.HEIGHT_BY_COUNT = { 6, 5, 4 }
CarryStack.GRAB = "all" -- TEAM CALL M7-GD-4: one grab (Carry.Grab naming any uid of the pile, or the walk-in) takes the whole pile back
CarryStack.LOSS_KEEPS = true -- TEAM CALL M7-GD-5: a lost fight or a RUN while carrying leaves the stack on the head
CarryStack.FIRST_FLAG = "StackSeen" -- true-only flag: the one-time "2 ON YOUR HEAD!" pop (gui-designer; never in the tutorial)
-- How the pile leans and rocks (Controllers/Carry, CarryOthers): each level above the first plays "carryRock" this much later in its
-- cycle (seconds of phase), so the pile reads as one wobbly stack. The animator-vfx tunes it in the Feel pass.
CarryStack.ROCK_LAG = 0.12
-- M7 security H1 (W2 merge): a carrier held by a fight (or a loss's knockdown) stays within HOLD_RADIUS studs (flat) of the spot the server
-- put them on; further is pulled back there, and the carry movement check restarts from that spot when the hold ends.
CarryStack.HOLD_RADIUS = 6

-- The limit for a rebirth count (pure; the flag and the CarryLimit hook are Systems/Carry's, Carry.limit).
function CarryStack.limitFor(rebirths: any): number
	local n = if typeof(rebirths) == "number" and rebirths == rebirths then math.max(0, math.floor(rebirths)) else 0
	local best = 1
	for r, lim in pairs(CarryStack.LIMIT_FROM) do
		if n >= r and lim > best then
			best = lim
		end
	end
	return math.clamp(best, 1, CarryStack.MAX)
end

-- Height of each boss and the gap for a pile of n (pure): the HEIGHT_BY_COUNT row, shrunk if the whole pile would pass MAX_STACK_HEIGHT.
function CarryStack.heightFor(n: number): number
	local k = math.clamp(math.floor(n), 1, #CarryStack.HEIGHT_BY_COUNT)
	local h = CarryStack.HEIGHT_BY_COUNT[k]
	local total = k * h + (k - 1) * CarryStack.STACK_GAP
	if total > CarryStack.MAX_STACK_HEIGHT and k > 0 then
		h = (CarryStack.MAX_STACK_HEIGHT - (k - 1) * CarryStack.STACK_GAP) / k
	end
	return h
end

return CarryStack
