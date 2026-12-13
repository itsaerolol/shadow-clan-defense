-- Elements come in opposed pairs, never a loop. A hit on the opposite element does 1.5x, on the
-- same element 0.75x, anything else 1x. A new pair (say Void and Heaven) is one row in PAIRS plus
-- its two names in LIST.
local Elements = {}

Elements.LIST = { "Fire", "Wind", "Earth", "Water" }
Elements.PAIRS = { { "Fire", "Water" }, { "Wind", "Earth" } }
Elements.STRONG = 1.5
Elements.WEAK = 0.75

local opposite: { [string]: string } = {}
for _, pair in Elements.PAIRS do
	opposite[pair[1]] = pair[2]
	opposite[pair[2]] = pair[1]
end

-- beats[a] is the element `a` is strong against; weakTo[a] is the element strong against `a`.
-- With pairs both are the opposite.
Elements.beats = opposite
Elements.weakTo = opposite

function Elements.multiplier(attacker: string, target: string): number
	if opposite[attacker] == nil then
		return 1
	elseif opposite[attacker] == target then
		return Elements.STRONG
	elseif attacker == target then
		return Elements.WEAK
	end
	return 1
end

-- "strong", "normal" or "weak".
function Elements.matchup(attacker: string, target: string): string
	local m = Elements.multiplier(attacker, target)
	return if m > 1 then "strong" elseif m < 1 then "weak" else "normal"
end

-- Final damage after the element rule, rounded half up.
function Elements.damage(amount: number, attacker: string, target: string): number
	return math.floor(amount * Elements.multiplier(attacker, target) + 0.5)
end

return Elements
