--!strict
-- Mock analytics: a list of what would have been logged, newest last.
local Analytics = {}

local CAP = 2000
local log: { any } = {}

local function add(player: any, row: any)
	row.userId = if typeof(player) == "Instance" then (if player:IsA("Player") then (player :: any).UserId else player:GetAttribute("UserId")) else player
	table.insert(log, row)
	if #log > CAP then
		table.remove(log, 1)
	end
end

function Analytics.onboarding(player: any, step: number, name: string)
	add(player, { kind = "onboarding", step = step, name = name })
end

function Analytics.funnel(player: any, funnel: string, session: string, step: number, name: string)
	add(player, { kind = "funnel", funnel = funnel, session = session, step = step, name = name })
end

function Analytics.economy(player: any, flow: string, currency: string, amount: number, balance: number, transaction: string, sku: string)
	add(player, { kind = "economy", flow = flow, currency = currency, amount = amount, balance = balance, transaction = transaction, sku = sku })
end

function Analytics.progression(player: any, path: string, status: string, level: number)
	add(player, { kind = "progression", path = path, status = status, level = level })
end

function Analytics.custom(player: any, name: string, value: number?, fields: { any }?)
	add(player, { kind = "custom", name = name, value = value or 1, fields = fields })
end

function Analytics.dump(): { any }
	return table.clone(log)
end

function Analytics.clear()
	table.clear(log)
end

return Analytics
