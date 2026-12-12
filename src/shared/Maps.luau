--!strict
-- Missions that exist (m4-spec 5.3). Only built maps are listed; M6 adds rows. Ids never reused.
export type Map = { id: string, name: string, waves: number, order: number }

local Maps = {
	crow_pine_pass = { id = "crow_pine_pass", name = "Crow Pine Pass", waves = 12, order = 1 },
} :: { [string]: Map }

local list: { Map } = {}
for _, m in Maps do
	table.insert(list, m)
end
table.sort(list, function(a, b)
	return a.order < b.order
end)

local M = {}
M.byId = Maps
M.list = list
M.first = list[1].id

-- Oni elements a map shows on the Mission screen (m4-spec 5.3): every element in its wave table,
-- in wheel order. Crow Pine Pass reads shared/Waves.
local WAVES = { crow_pine_pass = "Waves" }
local WHEEL = { "Fire", "Wind", "Earth", "Water" }
function M.elements(id: string): { string }
	local src = WAVES[id]
	local mod = src and script.Parent:FindFirstChild(src)
	local seen = {}
	local function scan(t: any, depth: number)
		if type(t) ~= "table" or depth > 6 then
			return
		end
		if type(t.element) == "string" then
			seen[t.element] = true
		end
		for _, v in t do
			scan(v, depth + 1)
		end
	end
	if mod then
		scan(require(mod :: ModuleScript), 0)
	end
	local out = {}
	for _, e in WHEEL do
		if seen[e] then
			table.insert(out, e)
		end
	end
	return out
end

function M.get(id: any): Map?
	if type(id) ~= "string" then
		return nil
	end
	return Maps[id]
end

return M
