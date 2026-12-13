--!strict
-- Mock ordered stores: in memory, the same integer rule, a settable budget and failures.
local Ordered = { calls = 0 } -- store calls made, for checks (m7-spec RK10, RK12)

local stores: { [string]: { [string]: number } } = {}
local failing = 0
local budgetLeft: number? = nil

local function begin()
	Ordered.calls += 1
	if failing > 0 then
		failing -= 1
		error("mock ordered store failed", 0)
	end
	if budgetLeft then
		if budgetLeft <= 0 then
			error("mock ordered store budget spent", 0)
		end
		budgetLeft -= 1
	end
end

function Ordered.set(name: string, key: string, value: number)
	begin()
	assert(type(value) == "number" and value == math.floor(value), "ordered values are integers")
	stores[name] = stores[name] or {}
	stores[name][key] = value
end

function Ordered.get(name: string, key: string): number?
	begin()
	return stores[name] and stores[name][key]
end

function Ordered.remove(name: string, key: string)
	begin()
	if stores[name] then
		stores[name][key] = nil
	end
end

function Ordered.top(name: string, n: number): { { key: string, value: number } }
	begin()
	local out = {}
	for key, value in stores[name] or {} do
		table.insert(out, { key = key, value = value })
	end
	table.sort(out, function(a, b)
		if a.value ~= b.value then
			return a.value > b.value
		end
		return a.key < b.key
	end)
	while #out > n do
		table.remove(out)
	end
	return out
end

-- n given: the writes left from now. Returns what is left.
function Ordered.budget(n: number?): number
	if n then
		budgetLeft = n
	end
	return budgetLeft or 1000
end

-- Test extras.
function Ordered.dump(name: string): { [string]: number }
	return table.clone(stores[name] or {})
end

function Ordered.failNext(n: number)
	failing = n
end

function Ordered.reset()
	table.clear(stores)
	failing = 0
	budgetLeft = nil
end

return Ordered
