--!strict
-- Posts (m6-spec 8): a visual post under each placed ninja that grows with its Tier. No stat
-- effect. Pieces are data, like UnitLooks: { name, size, at (offset from the unit's ground
-- point, facing -Z), role, shape? }. role picks the map theme colour: "mat", "wood", "stone",
-- "banner". Tier 4 raises the ninja onto a deck at DECK_Y.
local V = Vector3.new
local C = Color3.fromRGB
local rad = math.rad

local Posts = {}

Posts.DECK_Y = 3
Posts.POP = 0.25 -- seconds new pieces scale from 0.6 to 1 (Reduce Motion: fade)

export type Piece = { name: string, size: Vector3, at: CFrame, role: string, shape: string?, lowDetail: boolean? }

local function mat(): Piece
	return { name = "Mat", size = V(0.1, 3.2, 3.2), at = CFrame.new(0, 0.05, 0) * CFrame.Angles(0, 0, rad(90)), role = "mat", shape = "Cylinder", lowDetail = true }
end

-- Mantlet: 3 uprights 0.7 x 2.4 x 0.3 in a shallow arc on the facing side (-Z).
local function mantlet(): { Piece }
	local out = {}
	for i, ang in { -20, 0, 20 } do
		local cf = CFrame.Angles(0, rad(ang), 0) * CFrame.new(0, 1.2, -1.35)
		table.insert(out, { name = "Upright" .. i, size = V(0.7, 2.4, 0.3), at = cf, role = "wood", lowDetail = i == 2 })
	end
	return out
end

local function list(...): { Piece }
	local out = {}
	for _, t in { ... } do
		for _, p in t do
			table.insert(out, p)
		end
	end
	return out
end

Posts.TIERS = {
	-- 1 Ground: a round woven mat.
	[1] = { mat() },
	-- 2 Cover: the mat and a mantlet.
	[2] = list({ mat() }, mantlet()),
	-- 3 Cover, braced: the mantlet on a stone footing, with 2 leaning side stakes.
	[3] = list({ mat() }, mantlet(), {
		{ name = "Footing", size = V(3, 0.5, 0.8), at = CFrame.new(0, 0.25, -1.35), role = "stone" },
		{ name = "StakeL", size = V(0.25, 2.2, 0.25), at = CFrame.new(-1.5, 0.95, -0.9) * CFrame.Angles(rad(-20), 0, rad(-15)), role = "wood" },
		{ name = "StakeR", size = V(0.25, 2.2, 0.25), at = CFrame.new(1.5, 0.95, -0.9) * CFrame.Angles(rad(-20), 0, rad(15)), role = "wood" },
	}),
	-- 4 Tower: a watch platform 2.8 x 2.8 with the deck at Y +3. 4 legs, 2 cross braces, a low
	-- rail on 3 sides, a small banner in the element colour.
	[4] = {
		{ name = "Deck", size = V(2.8, 0.3, 2.8), at = CFrame.new(0, Posts.DECK_Y - 0.15, 0), role = "wood", lowDetail = true },
		{ name = "Leg1", size = V(0.35, 3, 0.35), at = CFrame.new(-1.2, 1.35, -1.2), role = "wood", lowDetail = true },
		{ name = "Leg2", size = V(0.35, 3, 0.35), at = CFrame.new(1.2, 1.35, -1.2), role = "wood", lowDetail = true },
		{ name = "Leg3", size = V(0.35, 3, 0.35), at = CFrame.new(-1.2, 1.35, 1.2), role = "wood", lowDetail = true },
		{ name = "Leg4", size = V(0.35, 3, 0.35), at = CFrame.new(1.2, 1.35, 1.2), role = "wood", lowDetail = true },
		{ name = "BraceL", size = V(0.2, 3.2, 0.2), at = CFrame.new(-1.2, 1.4, 0) * CFrame.Angles(rad(45), 0, 0), role = "wood" },
		{ name = "BraceR", size = V(0.2, 3.2, 0.2), at = CFrame.new(1.2, 1.4, 0) * CFrame.Angles(rad(45), 0, 0), role = "wood" },
		{ name = "RailFront", size = V(2.8, 0.5, 0.15), at = CFrame.new(0, Posts.DECK_Y + 0.25, -1.33), role = "wood" },
		{ name = "RailL", size = V(0.15, 0.5, 2.8), at = CFrame.new(-1.33, Posts.DECK_Y + 0.25, 0), role = "wood" },
		{ name = "RailR", size = V(0.15, 0.5, 2.8), at = CFrame.new(1.33, Posts.DECK_Y + 0.25, 0), role = "wood" },
		{ name = "BannerPole", size = V(0.12, 2.2, 0.12), at = CFrame.new(1.3, Posts.DECK_Y + 1.1, 1.3), role = "wood" },
		{ name = "Banner", size = V(0.08, 0.9, 0.7), at = CFrame.new(1.3, Posts.DECK_Y + 1.7, 0.95), role = "banner", lowDetail = true },
	},
}

-- Map themes (8): colours and materials per role.
Posts.THEMES = {
	crow_pine_pass = {
		mat = { C(176, 150, 104), Enum.Material.Fabric },
		wood = { C(112, 74, 50), Enum.Material.Wood },
		stone = { C(110, 116, 128), Enum.Material.Slate },
	},
	bamboo_marsh = {
		mat = { C(190, 170, 110), Enum.Material.Fabric },
		wood = { C(148, 168, 78), Enum.Material.Wood },
		stone = { C(60, 70, 52), Enum.Material.Slate },
	},
	ember_pass = {
		mat = { C(120, 104, 96), Enum.Material.Fabric },
		wood = { C(60, 44, 36), Enum.Material.Wood },
		stone = { C(72, 68, 84), Enum.Material.Basalt },
	},
}

function Posts.pieces(tier: number, lowDetail: boolean?): { Piece }
	local all = Posts.TIERS[math.clamp(tier, 1, 4)]
	if not lowDetail then
		return all
	end
	local out = {}
	for _, p in all do
		if p.lowDetail then
			table.insert(out, p)
		end
	end
	return out
end

function Posts.theme(mapId: string?): any
	return Posts.THEMES[mapId or ""] or Posts.THEMES.crow_pine_pass
end

return Posts
