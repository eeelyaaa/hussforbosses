--!nonstrict
-- Moves/sig/z3_t4: Tangle Squid (m6-creatures-b.md s3), the tentacled floater's reference (Moves/floater.lua). Its signature IS the type's lash, returned here
-- so it counts as the creature's own (the zone's element sound layer plays on a signature's impact, Controllers/Audio):
--   attack    0.45 s "whips both front tentacle fists in a double lash": 0.00-0.15 both fists swing back and up over the head (+130), the body leans back 10, the
--             mantle top flops back; 0.21 s FistR lashes down to the player's chest (-40 from rest, pop 1.2); 0.33 s FistL; the tip flops forward on each.
--   lastHeart 1.0 s: the same with a 0.2 s wind-up, then the gloat: both tentacle fists straight up, wiggling twice, the tip flopping.
local Floater = require(script.Parent.Parent.floater)
local Geo = require(script.Parent.Parent._geo)
local Lib = require(script.Parent.Parent._lib)

local geo = Geo.creatures.z3_t4
local pair = Lib.attackPair(function(w, e)
	return Floater.lash(geo, w, e)
end, function(t0)
	return Floater.gloatKeys(geo, t0)
end, { strike = "FistR", second = true })
return Floater.finish(pair, geo)
