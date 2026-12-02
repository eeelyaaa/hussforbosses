--!strict
-- Config.CarryStack: carry more than one boss, unlocked by rebirth (the manager, 2026-12-01; requirements/m7-plan.md, "Added by
-- the manager on 2026-12-01"; contract requirements/m7-contract.md section 3). The manager's answers are fixed here; the rest is
-- the game-designer's carry-stack spec (W0-GD). R0-2 stub (tech-lead, 2026-12-02). Flag CARRY_STACK (off: the limit is 1 for
-- everyone, exactly today's game). Nothing reads this module until the carry-stack task (W2, scripter E).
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
CarryStack.STACK_GAP = 0 -- W0-GD sets with the animator (studs between stacked bosses)
CarryStack.MAX_STACK_HEIGHT = 0 -- W0-GD sets (studs; Config.Carry.MAX_HEIGHT is one boss's 6)

return CarryStack
