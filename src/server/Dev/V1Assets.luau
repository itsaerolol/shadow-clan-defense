-- UI art table (UI5): 49 names, every id a whole number, every painted mark and the image lookup
-- work with ids at 0 and with a real id.
--   D:Invoke("run", "v1assets")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiAssets = require(ReplicatedStorage.Shared.UiAssets)
local Checks = require(script.Parent.Checks)

local line = Checks.line
local checks = {}

function checks.v1assets()
	local out = {}
	local n, set, bad = 0, 0, {}
	for name, id in UiAssets.ids do
		n += 1
		if type(id) ~= "number" or id < 0 or id % 1 ~= 0 then
			table.insert(bad, name)
		elseif id > 0 then
			set += 1
		end
	end
	table.insert(out, line(n == 49 and #bad == 0, "v1assets/table", `{n} names, {set} uploaded, bad: {table.concat(bad, ", ")}`))

	local missing = {}
	for mark, name in UiAssets.marks do
		if UiAssets.ids[name] == nil then
			table.insert(missing, `{mark}: {name}`)
		end
	end
	table.insert(out, line(#missing == 0, "v1assets/marks", `missing: {table.concat(missing, ", ")}`))

	local test = ReplicatedStorage:GetAttribute("UiTestImage")
	ReplicatedStorage:SetAttribute("UiTestImage", nil)
	local kept = UiAssets.ids.coin
	UiAssets.ids.coin = 0
	local none = UiAssets.image("coin")
	UiAssets.ids.coin = 123
	local real = UiAssets.image("coin")
	UiAssets.ids.coin = kept
	ReplicatedStorage:SetAttribute("UiTestImage", test)
	table.insert(out, line(none == nil and real == "rbxassetid://123", "v1assets/lookup", `id 0 gives {tostring(none)}, id 123 gives {tostring(real)}`))
	table.insert(out, line(UiAssets.slice("panel_lacquer") ~= nil and UiAssets.slice("coin") == nil, "v1assets/slices", "frames slice, icons do not"))
	return out
end

return { checks = checks, order = { "v1assets" } }
