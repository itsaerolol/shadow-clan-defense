-- Team boosts (m7-spec 10.6): rewards only, for the whole team, for a limited time. Pure data.
-- Saved as shop.boosts[id] = { ["until"] = server seconds, charges = n }. `until` is a Luau
-- keyword, so read it as row["until"].
local B = {}

B.MINUTES = 30
B.MAX_AHEAD = 120 * 60 -- lighting may not put `until` further ahead than this
B.BANK_CAP = 99 -- the Market stops offering past this; a receipt is still granted
B.CHARGE_CAP = 9999

-- bonus: added to the match reward factors of the same names (Core/Rewards). sold: can a Robux
-- product give it (the Bell only with Shop.PAID_KOBAN).
B.list = {
	{ id = "drum", name = "War Drum", text = "Whole team: clan XP and unit XP +50% for 30 minutes", bonus = { drum = 0.50 } },
	{ id = "wind", name = "Forge Wind", text = "Whole team: Iron Sand and map material +50% for 30 minutes", bonus = { wind = 0.50 } },
	{ id = "bell", name = "Fortune Bell", text = "Whole team: koban +25% for 30 minutes", bonus = { bell = 0.25 } },
}
B.byId = {} :: { [string]: any }
for _, b in B.list do
	B.byId[b.id] = b
end

return B
