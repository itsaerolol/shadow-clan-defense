-- The painted UI art (ui-v2 section 7, art/ui-kit). The owner uploads the PNGs and pastes each
-- image id here, by file name. 0: not uploaded, and the code drawn art stays (U2-3).
-- Studio: a string in ReplicatedStorage's `UiTestImage` attribute stands in for every image, set
-- before Play, to see the painted paths without an upload.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UiAssets = {}

local ids: { [string]: number } = {
	belt_clan = 136302778604970, belt_forge = 114420730137296, belt_market = 99674001623579, belt_ninjas = 102167490763808, belt_orders = 118315263965183,
	belt_recruit = 127710329010687, close_seal = 117984041310345, coin = 126692944125870, element_earth = 122956060026547, element_fire = 112692051093558,
	element_water = 127269798775761, element_wind = 90056304823936, gate = 101081774043453, gloss_band = 102452244428876, header_forge = 73053900679590,
	header_market = 133860901973535, header_mission = 72125955080066, header_ninjas = 138643881846504, header_recruit = 122998625286818,
	header_slate = 110053373141348, jade = 94772775815724, koban = 132648840808566, mat_ember_coal = 111386977346729, mat_horn_earth = 92085897154636,
	mat_horn_fire = 71865159300515, mat_horn_water = 121644606193395, mat_horn_wind = 131166274404980, mat_iron_sand = 138163579489751,
	mat_marsh_reed = 131221350271933, mat_pine_cord = 81746810193598, oni = 84795781271522, panel_lacquer = 89812518021494, panel_paper = 114962838142536,
	panel_reward = 104954687785919, pattern_asanoha = 97644404864826, pattern_seigaiha = 90644379118717, stat_damage = 138197569396299, stat_range = 88316589704692,
	stat_speed = 103466932263690, tile_common = 92508827857092, tile_epic = 132762553540835, tile_legendary = 117307310588258, tile_rare = 73469549960705,
	trait_burn = 91091744260553, trait_chain = 90005132371100, trait_slow = 110990346724513, trait_splash = 93862097243079, trait_stun = 103358110663154,
	xp_scroll = 120264350514621,
	-- Clan Map (clan-map-spec 6.2): not uploaded, the code drawn art stays
	map_paper = 0, map_fog = 0, map_plate = 0, map_plate_dark = 0, map_stamp = 0, map_brush = 0, map_hold = 0,
	head_gaki = 0, head_kakeri = 0, head_dozan = 0, head_tobi = 0, head_kanabo = 0, head_boss = 0,
}
UiAssets.ids = ids

-- Which image paints which code drawn mark (src/ui/Marks.luau). The others stay drawn.
UiAssets.marks = {
	Fire = "element_fire", Wind = "element_wind", Earth = "element_earth", Water = "element_water",
	Oni = "oni", Gate = "gate", Burn = "trait_burn", Chain = "trait_chain", Slow = "trait_slow",
	Stun = "trait_stun", Splash = "trait_splash", Iron = "mat_iron_sand", Cord = "mat_pine_cord", Reed = "mat_marsh_reed",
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
