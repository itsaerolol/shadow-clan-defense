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

function M.get(id: any): Map?
	if type(id) ~= "string" then
		return nil
	end
	return Maps[id]
end

return M
