-- The element wheel: Fire > Wind > Earth > Water > Fire. Strong 1.5x, weak 0.75x.
local Elements = {}

Elements.LIST = { "Fire", "Wind", "Earth", "Water" }
Elements.STRONG = 1.5
Elements.WEAK = 0.75

-- beats[a] is the element `a` is strong against.
Elements.beats = { Fire = "Wind", Wind = "Earth", Earth = "Water", Water = "Fire" }
-- weakTo[a] is the element that is strong against `a`.
Elements.weakTo = { Wind = "Fire", Earth = "Wind", Water = "Earth", Fire = "Water" }

function Elements.multiplier(attacker: string, target: string): number
	if Elements.beats[attacker] == target then
		return Elements.STRONG
	elseif Elements.beats[target] == attacker then
		return Elements.WEAK
	end
	return 1
end

-- "strong", "normal" or "weak".
function Elements.matchup(attacker: string, target: string): string
	local m = Elements.multiplier(attacker, target)
	return if m > 1 then "strong" elseif m < 1 then "weak" else "normal"
end

-- Final damage after the wheel, rounded half up.
function Elements.damage(amount: number, attacker: string, target: string): number
	return math.floor(amount * Elements.multiplier(attacker, target) + 0.5)
end

return Elements
