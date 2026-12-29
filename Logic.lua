-- Pure rules, no client calls: which place the arrow should point at, and the arrow's new angle. Tested under busted.
-- World frame as Polestar's (UnitPosition): x grows north, y grows west.
local _, ns = ...

local Logic = {}
ns.Logic = Logic

local atan2, pi = math.atan2, math.pi

-- The end of the walk the player is on. Polestar cuts one walk into pieces (a gate, a bridge, a pass), each its own
-- "walk" leg; the pieces up to the next ride (flight, boat, lift) or the route's end count as one.
--   legs, index: Nav.GetRoute()
-- Returns the leg's `to` point { c, wx, wy }, and true when it is the end of the whole route; nil when the player
-- is not on a walk of a route.
function Logic.walkEnd(legs, index)
	if type(legs) ~= "table" or type(index) ~= "number" then
		return nil
	end
	local leg = legs[index]
	if type(leg) ~= "table" or leg.kind ~= "walk" then
		return nil
	end
	local last = index
	while legs[last + 1] and legs[last + 1].kind == "walk" do
		last = last + 1
	end
	return legs[last].to, last == #legs
end

-- The arrow's angle (radians from facing, counter-clockwise) turned from the way (dn, dw) Polestar aimed at to the
-- way (toN, toW). Works from Polestar's own angle, so the player's facing is not read a second time.
function Logic.turn(angle, dn, dw, toN, toW)
	if toN == 0 and toW == 0 then
		return angle
	end
	local a = (angle + atan2(toW, toN) - atan2(dw, dn)) % (2 * pi)
	if a > pi then
		a = a - 2 * pi
	end
	return a
end
