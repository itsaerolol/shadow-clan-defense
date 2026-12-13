-- Map 1's art and the pieces other maps reuse. This module is the index: it applies lighting and
-- builds a map from Common (rocks, ground, cliffs), Roads, Flora and Clan.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapArtData = require(ReplicatedStorage.Shared.MapArtData)
local LightingData = require(ReplicatedStorage.Shared.LightingData)
local Common = require(script.Common)
local Roads = require(script.Roads)
local Flora = require(script.Flora)
local Clan = require(script.Clan)
-- Maps 2 and 3 build themselves: { build(parent, data, lanes, y) -> hut, afterGates? }.
local OTHER = { bamboo_marsh = require(script.Marsh), ember_pass = require(script.Ember) }

local C = Color3.fromRGB
local V = Vector3.new
local M = Enum.Material

local PAL, stats, part, light, folder, DISC = Common.PAL, Common.stats, Common.part, Common.light, Common.folder, Common.DISC
local ground, cliffs = Common.ground, Common.cliffs
local path, chevrons = Roads.path, Roads.chevrons
local roof, torii, stoneLantern, shrine, portal = Clan.roof, Clan.torii, Clan.stoneLantern, Clan.shrine, Clan.portal

local MapArt = {}
MapArt.gate = Clan.gate

-- ── Lighting ───────────────────────────────────────────────────────────────
function MapArt.applyLighting(name: string?)
	local d = LightingData[name or "map1"]
	for k, v in d.lighting do
		(Lighting :: any)[k] = v
	end
	for k, v in d.style do
		pcall(function()
			(Lighting :: any)[k] = if k == "LightingStyle" then (Enum :: any).LightingStyle[v] else v
		end)
	end
	local function one(class: string): Instance
		local o = Lighting:FindFirstChildOfClass(class)
		if not o then
			o = Instance.new(class)
			o.Parent = Lighting
		end
		return o
	end
	for k, v in d.atmosphere do
		(one("Atmosphere") :: any)[k] = v
	end
	for k, v in d.sky do
		(one("Sky") :: any)[k] = v
	end
	for k, v in d.colorCorrection do
		(one("ColorCorrectionEffect") :: any)[k] = v
	end
	for k, v in d.bloom do
		(one("BloomEffect") :: any)[k] = v
	end
	for k, v in d.sunRays do
		(one("SunRaysEffect") :: any)[k] = v
	end
	-- No depth of field in a match (art-direction 2.2).
	for _, c in Lighting:GetChildren() do
		if c:IsA("DepthOfFieldEffect") then
			c.Enabled = false
		end
	end
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	for k, v in d.clouds do
		(clouds :: any)[k] = v
	end
	clouds.Parent = workspace.Terrain
end

-- Dressing kinds in MapArtData.
local BUILD = {
	boulder = Common.boulder, ledge = Common.ledge, pebble = Flora.pebble, tree = Flora.tree, pine = Flora.tree,
	fence = Clan.fence, tuft = Flora.tuft, patch = Flora.patch,
}

-- ── Build ──────────────────────────────────────────────────────────────────
-- Everything except the gates (Map.luau builds those through MapArt.gate).
-- Returns the hut Part (named "Shrine") and the counts.
function MapArt.build(parent: Instance, pts: { Vector3 }, y: number, data: any?, lanes: { any }?)
	stats.parts, stats.shadows, stats.lights = 0, 0, 0
	local other = data and OTHER[data.id]
	if other then
		local hut = other.build(parent, data, lanes, y)
		hut.Parent = parent
		return hut, stats
	end
	local art = folder(parent, "Art")
	ground(folder(art, "Ground"), y)
	local pf = folder(art, "Path")
	path(pf, pts, y)
	chevrons(folder(art, "Chevrons"), pts, y)
	cliffs(folder(art, "Cliffs"), y)
	local df = folder(art, "Dressing")
	for _, it in MapArtData.items do
		local fn = BUILD[it.kind]
		if fn then
			fn(df, it, y)
		end
	end
	-- Clan torii across the last leg at (-10, 14).
	torii(folder(art, "Torii"), CFrame.lookAt(V(-10, y, 14), V(-10, y, 20)), 1, PAL.vermilion, M.SmoothPlastic, false)
	local hut = shrine(folder(art, "Shrine"), y)
	hut.Parent = parent -- workspace.Match.Shrine for the shrine effects
	portal(folder(art, "Portal"), pts, y)
	return hut, stats
end

-- What a map adds once Map.luau has built its gates.
function MapArt.afterGates(data: any, gates: Instance, y: number)
	local other = OTHER[data.id]
	if other and other.afterGates then
		other.afterGates(data, gates, y)
	end
end

function MapArt.stats()
	return stats
end

-- The recipes, for the other maps' art modules (m6-spec 4.3, 5.3).
MapArt.kit = {
	part = part, light = light, folder = folder, DISC = DISC, PAL = PAL, BUILD = BUILD, stats = stats,
	roof = roof, torii = torii, stoneLantern = stoneLantern, cliffs = cliffs, shrine = shrine, portal = portal,
	ground = ground,
}

return MapArt
