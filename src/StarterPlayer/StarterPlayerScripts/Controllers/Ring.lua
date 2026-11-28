--!nonstrict
-- Controllers/Ring: SHIM (M3-04, m3-contract.md section A). The timing ring is gone; the release huss lives in
-- Controllers/Hold. Ui/BagPanel (and the studio checks) still read Ring.onBagPad / current / onEvent until M3-31 moves
-- BagPanel; M3-07 deletes this file after that.
local Hold = require(script.Parent:WaitForChild("Hold"))

return {
	onBagPad = Hold.onBagPad,
	current = Hold.current,
	onEvent = Hold.onEvent,
}
