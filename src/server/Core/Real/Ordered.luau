--!strict
-- Ordered data stores (m7-spec 8, 14.2). Integer values only. Every call may throw.
local DataStoreService = game:GetService("DataStoreService")

local Ordered = {}
local stores: { [string]: OrderedDataStore } = {}

local function store(name: string): OrderedDataStore
	local s = stores[name]
	if not s then
		s = DataStoreService:GetOrderedDataStore(name)
		stores[name] = s
	end
	return s
end

function Ordered.set(name: string, key: string, value: number)
	store(name):SetAsync(key, value)
end

function Ordered.get(name: string, key: string): number?
	local v = store(name):GetAsync(key)
	return v
end

function Ordered.remove(name: string, key: string)
	store(name):RemoveAsync(key)
end

-- The highest `n` rows (at most 100), highest first: { { key, value } }.
function Ordered.top(name: string, n: number): { { key: string, value: number } }
	local out = {}
	local page = store(name):GetSortedAsync(false, math.clamp(n, 1, 100)):GetCurrentPage()
	for _, row in page do
		table.insert(out, { key = row.key, value = row.value })
	end
	return out
end

-- Writes left this minute.
function Ordered.budget(_n: number?): number
	return DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.SetIncrementSortedAsync)
end

return Ordered
