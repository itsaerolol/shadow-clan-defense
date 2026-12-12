--!strict
-- Rarity tables (m5-spec 3.2, 4.1, 5). Tune here, never in logic.
local Rarity = {}

Rarity.ORDER = { "Common", "Rare", "Epic", "Legendary" }
Rarity.rank = { Common = 1, Rare = 2, Epic = 3, Legendary = 4 } -- also the pip count (ui-system 1.2)
Rarity.pips = Rarity.rank

-- Copies needed for the next star, star 1 to 5 (5). Past 5 stars a copy pays `refund` koban.
Rarity.COPIES = {
	Common = { 2, 4, 6, 8, 10 },
	Rare = { 1, 2, 3, 4, 5 },
	Epic = { 1, 1, 2, 2, 3 },
	Legendary = { 1, 1, 1, 2, 2 },
}
Rarity.REFUND = { Common = 20, Rare = 40, Epic = 80, Legendary = 200 }
Rarity.MAX_STARS = 5

-- Look budget (4.1): kit and trim pieces added on top of the base ninja.
Rarity.PIECES = { Common = 6, Rare = 6, Epic = 9, Legendary = 12 }

-- Copies needed to go from `stars` to `stars + 1`; nil at the top.
function Rarity.need(rarity: string, stars: number): number?
	local t = Rarity.COPIES[rarity]
	return t and t[stars + 1]
end

return Rarity
