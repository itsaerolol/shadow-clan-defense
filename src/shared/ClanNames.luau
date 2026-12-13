-- Clan names come from two word lists (m7-spec 9.4). No typed text. Saved as "first|second".
local N = {}

local FIRST = {
	"Crow", "Fox", "Wolf", "Crane", "Tiger", "Heron", "Otter", "Hawk",
	"Snow", "Ember", "River", "Stone", "Cloud", "Thunder", "Moon", "Dawn",
	"Iron", "Jade", "Silver", "Amber", "Night", "Mist", "Frost", "Autumn",
}
local SECOND = {
	"Pine", "Bamboo", "Maple", "Willow", "Cedar", "Lotus", "Plum", "Reed",
	"Peak", "Valley", "Ford", "Gate", "Lantern", "Bell", "Blade", "Fan",
	"Path", "Hollow", "Spring", "Ridge", "Grove", "Shrine", "Bridge", "Well",
}

local function list(words: { string }): ({ any }, { [string]: string })
	local rows, by = {}, {}
	for _, w in words do
		local id = string.lower(w)
		table.insert(rows, { id = id, name = w })
		by[id] = w
	end
	return rows, by
end

N.first, N.firstById = list(FIRST)
N.second, N.secondById = list(SECOND)

function N.valid(a: any, b: any): boolean
	return type(a) == "string" and type(b) == "string" and N.firstById[a] ~= nil and N.secondById[b] ~= nil
end

function N.join(a: string, b: string): string
	return `{a}|{b}`
end

-- "Crow Pine Clan", or nil for "" and anything that is not on the lists.
function N.label(saved: any): string?
	if type(saved) ~= "string" then
		return nil
	end
	local a, b = string.match(saved, "^(%a+)|(%a+)$")
	if not N.valid(a, b) then
		return nil
	end
	return `{N.firstById[a :: string]} {N.secondById[b :: string]} Clan`
end

return N
