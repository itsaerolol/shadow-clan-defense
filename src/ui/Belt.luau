--!strict
-- The lobby belt (ui-system 4.5, m4-spec 4.5): one row at bottom centre. A tile that is not
-- built yet is not shown, and the belt re-centres. Later milestones flip `enabled`.
local C = Color3.fromRGB

local Belt = {}

Belt.TILES = {
	{ id = "ninjas", label = "NINJAS", mark = "Ninja", color = C(196, 36, 48), group = 1, enabled = true }, -- lite in M4, full M5
	{ id = "recruit", label = "RECRUIT", mark = "Pip", color = C(60, 200, 230), group = 1, enabled = false }, -- M5
	{ id = "forge", label = "FORGE", mark = "Fire", color = C(240, 120, 40), group = 1, enabled = false }, -- M6
	{ id = "orders", label = "ORDERS", mark = "Check", color = C(70, 200, 150), group = 2, enabled = false }, -- M7
	{ id = "clan", label = "CLAN", mark = "Gate", color = C(90, 90, 210), group = 2, enabled = false }, -- M7
	{ id = "market", label = "MARKET", mark = "Pip", color = C(255, 196, 48), group = 2, enabled = false }, -- M7
}

function Belt.enabled(): { any }
	local out = {}
	for _, t in Belt.TILES do
		if t.enabled then
			table.insert(out, t)
		end
	end
	return out
end

return Belt
