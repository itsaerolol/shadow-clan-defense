-- The painted UI art (ui-v2 section 7, art/ui-kit). The owner uploads the PNGs and pastes each
-- image id here, by file name. 0: not uploaded, and the code drawn art stays (U2-3).
-- Studio: a string in ReplicatedStorage's `UiTestImage` attribute stands in for every image, set
-- before Play, to see the painted paths without an upload.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UiAssets = {}

local ids: { [string]: number } = {
	belt_clan = 0, belt_forge = 0, belt_market = 0, belt_ninjas = 0, belt_orders = 0,
	belt_recruit = 0, close_seal = 0, coin = 0, element_earth = 0, element_fire = 0,
	element_water = 0, element_wind = 0, gate = 0, gloss_band = 0, header_forge = 0,
	header_market = 0, header_mission = 0, header_ninjas = 0, header_recruit = 0,
	header_slate = 0, jade = 0, koban = 0, mat_ember_coal = 0, mat_horn_earth = 0,
	mat_horn_fire = 0, mat_horn_water = 0, mat_horn_wind = 0, mat_iron_sand = 0,
	mat_marsh_reed = 0, mat_pine_cord = 0, oni = 0, panel_lacquer = 0, panel_paper = 0,
	panel_reward = 0, pattern_asanoha = 0, pattern_seigaiha = 0, stat_damage = 0, stat_range = 0,
	stat_speed = 0, tile_common = 0, tile_epic = 0, tile_legendary = 0, tile_rare = 0,
	trait_burn = 0, trait_chain = 0, trait_slow = 0, trait_splash = 0, trait_stun = 0,
	xp_scroll = 0,
}
UiAssets.ids = ids

-- Which image paints which code drawn mark (src/ui/Marks.luau). The others stay drawn.
UiAssets.marks = {
	Fire = "element_fire", Wind = "element_wind", Earth = "element_earth", Water = "element_water",
	Oni = "oni", Gate = "gate", Burn = "trait_burn", Chain = "trait_chain", Slow = "trait_slow",
	Stun = "trait_stun", Iron = "mat_iron_sand", Cord = "mat_pine_cord", Reed = "mat_marsh_reed",
	Coal = "mat_ember_coal",
}

-- 9-slice centres in source pixels (art/ui-kit/README.md), by the start of the file name.
local SLICES = {
	panel_ = Rect.new(96, 96, 416, 416),
	header_ = Rect.new(64, 56, 448, 104),
	tile_ = Rect.new(128, 128, 384, 384),
	gloss_ = Rect.new(40, 40, 216, 88),
}

function UiAssets.slice(name: string): Rect?
	for prefix, rect in SLICES do
		if string.sub(name, 1, #prefix) == prefix then
			return rect
		end
	end
	return nil
end

-- The image to show for a name, or nil while it has none. Unknown names are a bug.
function UiAssets.image(name: string): string?
	local id = assert(ids[name], name)
	if RunService:IsStudio() then
		local test = ReplicatedStorage:GetAttribute("UiTestImage")
		if type(test) == "string" then
			return test
		end
	end
	return if id > 0 then `rbxassetid://{id}` else nil
end

return UiAssets
