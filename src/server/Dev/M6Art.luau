-- M6 map art (m6-spec 13.3 P15, P16): static counts and the lighting row per built map.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Checks = require(script.Parent.Checks)
local LightingData = require(ReplicatedStorage.Shared.LightingData)
local Maps = require(ReplicatedStorage.Shared.Maps)

local line = Checks.line
local api, checks = {}, {}

-- Art maps checked so far (S8 adds ember_pass).
local ART = { "crow_pine_pass", "bamboo_marsh" } -- bamboo_marsh: graybox until the world pass; P16 still reads its lighting row

-- artCount: static parts, lights and shadow casters of the map in play (units and oni excluded).
function api.artCount()
	local folder = workspace:FindFirstChild("Match")
	local parts, lights, shadows = 0, 0, 0
	for _, c in (folder and folder:GetChildren() or {}) do
		if c.Name == "Towers" or c.Name == "Oni" then
			continue
		end
		for _, d in c:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
				shadows += if d.CastShadow and d.Transparency < 1 then 1 else 0
			elseif d:IsA("Light") then
				lights += 1
			end
		end
		if c:IsA("BasePart") then
			parts += 1
			shadows += if c.CastShadow then 1 else 0
		end
	end
	return { parts = parts, lights = lights, shadows = shadows }
end

local function same(a: any, b: any): boolean
	if typeof(a) == "number" and typeof(b) == "number" then
		return math.abs(a - b) < 1e-3
	end
	if typeof(a) == "Color3" and typeof(b) == "Color3" then
		return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.01
	end
	return a == b
end

function checks.m6art()
	local out = {}
	local A = Checks.api
	local rows15, rows16, ok15, ok16 = {}, {}, true, true
	for _, id in ART do
		A.scene("Match", id, "normal")
		local n = api.artCount()
		local ok = n.parts < 1800 and n.lights <= 10 and n.shadows < 400
		ok15 = ok15 and ok
		table.insert(rows15, `{id} {n.parts} parts, {n.lights} lights, {n.shadows} shadow casters`)
		local row = LightingData[id] or LightingData.map1
		local bad = {}
		for k, v in row.lighting do
			if not same((Lighting :: any)[k], v) then
				table.insert(bad, k)
			end
		end
		local atm = Lighting:FindFirstChildOfClass("Atmosphere")
		for k, v in row.atmosphere do
			if not atm or not same((atm :: any)[k], v) then
				table.insert(bad, "Atmosphere." .. k)
			end
		end
		local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
		for k, v in row.colorCorrection do
			if not cc or not same((cc :: any)[k], v) then
				table.insert(bad, "ColorCorrection." .. k)
			end
		end
		ok16 = ok16 and #bad == 0
		table.insert(rows16, `{id} ClockTime {Lighting.ClockTime}{if #bad > 0 then " differs: " .. table.concat(bad, ",") else " matches"}`)
	end
	table.insert(out, line(ok15, "m6art/P15 art counts", table.concat(rows15, "; ")))
	table.insert(out, line(ok16, "m6art/P16 lighting", table.concat(rows16, "; ")))
	A.scene("Match")
	return out
end

return { api = api, checks = checks, order = { "m6art" } }
