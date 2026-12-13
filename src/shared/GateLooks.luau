-- What each gate looks like (gate-system-spec S7): one kit per element on top of the Clan Gate's
-- body, and one frame per rarity. Plain data and a part maker, shared by the server's gate models,
-- the placing ghost and the lobby portraits. Local space: the gate is 9.5 wide across X, stands on
-- y = 0 and faces -Z (the oni).
local GateLooks = {}

local WOOD = Color3.fromRGB(120, 82, 52)
local BEAM = Color3.fromRGB(86, 56, 40)
local STONE = Color3.fromRGB(128, 118, 104)
local IRON = Color3.fromRGB(62, 62, 70)
local PLASTER = Color3.fromRGB(226, 218, 200)
local ROOF = Color3.fromRGB(56, 62, 78)
local ROPE = Color3.fromRGB(198, 168, 112)
local REED = Color3.fromRGB(110, 140, 74)
local WATER = Color3.fromRGB(90, 190, 230)

GateLooks.TONE = {
	None = Color3.fromRGB(196, 58, 44),
	Fire = Color3.fromRGB(226, 92, 40),
	Water = Color3.fromRGB(56, 132, 214),
	Wind = Color3.fromRGB(40, 176, 140),
	Earth = Color3.fromRGB(196, 144, 52),
}

local V, C = Vector3.new, CFrame.new

local function add(out: { any }, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, extra: any?)
	local row = { name = name, size = size, cf = cf, color = color, material = material }
	for k, v in extra or {} do
		row[k] = v
	end
	table.insert(out, row)
end

local kits = {}

function kits.Earth(out, tone)
	for _, sx in { -1, 1 } do
		for _, y in { 4.1, 5.7 } do
			add(out, "KitBand", V(1.7, 0.45, 3.2), C(sx * 3.2, y, 0), STONE, Enum.Material.Slate)
		end
	end
	for i = -2, 2 do
		add(out, "KitStake", V(0.35, 2.4, 0.35), C(i * 0.95, 0.95, -2.9) * CFrame.Angles(math.rad(-32), 0, 0), WOOD, Enum.Material.Wood)
	end
	add(out, "KitCrest", V(1.2, 1.2, 0.3), C(0, 8.9, -1) * CFrame.Angles(0, 0, math.rad(45)), tone, Enum.Material.Slate)
end

function kits.Fire(out, tone)
	for _, sx in { -1, 1 } do
		add(out, "KitLeg", V(0.3, 1.2, 0.3), C(sx * 3.3, 0.6, -3.1), IRON, Enum.Material.Metal)
		add(out, "KitBowl", V(1.1, 0.5, 1.1), C(sx * 3.3, 1.4, -3.1), IRON, Enum.Material.Metal)
		add(out, "KitFlame", V(0.8, 0.8, 0.8), C(sx * 3.3, 2, -3.1), tone, Enum.Material.Neon, { ball = true })
		for _, y in { 2.2, 3.6, 5 } do
			add(out, "KitSpike", V(0.22, 0.22, 1.3), C(sx * 1.1, y, -0.9), IRON, Enum.Material.Metal)
		end
	end
end

function kits.Water(out, tone)
	for _, sx in { -1, 1 } do
		for i = 0, 4 do
			add(out, "KitReed", V(0.16, 2.6 + (i % 2) * 0.6, 0.16), C(sx * (4.35 + (i % 2) * 0.25), 1.4 + (i % 2) * 0.3, -1.6 + i * 0.8), REED, Enum.Material.Grass)
		end
		add(out, "KitTie", V(0.2, 0.2, 3.6), C(sx * 4.45, 1.6, 0), ROPE, Enum.Material.Fabric)
	end
	add(out, "KitTrough", V(5.2, 0.5, 0.9), C(0, 0.3, -2.9), WOOD, Enum.Material.WoodPlanks)
	add(out, "KitWater", V(4.8, 0.12, 0.6), C(0, 0.58, -2.9), WATER, Enum.Material.Glass, { transparency = 0.25 })
	add(out, "KitCrest", V(1.2, 1.2, 0.3), C(0, 8.9, -1), tone, Enum.Material.Glass, { ball = true })
end

function kits.Wind(out, tone)
	add(out, "KitRope", V(8.6, 0.25, 0.25), C(0, 6.6, -0.95), ROPE, Enum.Material.Fabric)
	for i = -3, 3 do
		if i ~= 0 then
			add(out, "KitStreamer", V(0.35, 1.5, 0.06), C(i * 1.15, 5.8, -1), tone, Enum.Material.Fabric)
		end
	end
end

local function net(out)
	for _, y in { 1.4, 2.8, 4.2 } do
		add(out, "KitNet", V(4.6, 0.1, 0.1), C(0, y, -0.75), ROPE, Enum.Material.Fabric)
	end
	for i = -2, 2 do
		add(out, "KitNet", V(0.1, 3.6, 0.1), C(i * 1.1, 2.8, -0.75), ROPE, Enum.Material.Fabric)
	end
end

local function roofSlabs(out, tone, y: number, width: number, depth: number)
	for _, sz in { -1, 1 } do
		add(out, "KitRoof", V(width, 0.25, depth), C(0, y, sz * depth * 0.42) * CFrame.Angles(math.rad(sz * 24), 0, 0), ROOF, Enum.Material.Slate)
	end
	add(out, "KitRidge", V(width + 0.2, 0.3, 0.3), C(0, y + depth * 0.22, 0), tone, Enum.Material.Wood)
end

-- The pieces the kit and the frame add to a gate row's body.
function GateLooks.parts(row: any): { any }
	local out = {}
	local tone = GateLooks.TONE[row.element] or GateLooks.TONE.None
	local kit = kits[row.element]
	if kit then
		kit(out, tone)
	end
	if row.id == "net_gate" then
		net(out)
	end
	local rank = if row.rarity == "Legendary" then 4 elseif row.rarity == "Epic" then 3 elseif row.rarity == "Rare" then 2 else 1
	if rank >= 2 then
		roofSlabs(out, tone, 9.6, 9.4, 2.2)
	end
	if rank >= 3 then
		for _, sx in { -1, 1 } do
			add(out, "KitSideTower", V(1, 6, 1), C(sx * 5.3, 3, 0), PLASTER, Enum.Material.Plaster)
			add(out, "KitSideCap", V(1.6, 0.45, 1.6), C(sx * 5.3, 6.2, 0), tone, Enum.Material.Wood)
		end
	end
	if rank >= 4 then
		roofSlabs(out, tone, 12, 6, 1.6)
		for _, sx in { -1, 1 } do
			add(out, "KitFlagPole", V(0.2, 3, 0.2), C(sx * 5.3, 7.9, 0), BEAM, Enum.Material.Wood)
			add(out, "KitFlag", V(0.9, 2.2, 0.08), C(sx * 5.3, 8, -0.3), tone, Enum.Material.Fabric)
		end
	end
	return out
end

-- The Clan Gate's body in blocks, for pictures where the built model is not at hand.
function GateLooks.body(row: any): { any }
	local out = {}
	local tone = GateLooks.TONE[row.element] or GateLooks.TONE.None
	for _, sx in { -1, 1 } do
		add(out, "Base", V(1.5, 3.4, 4), C(sx * 3.2, 1.7, 0), STONE, Enum.Material.Slate)
		add(out, "Tower", V(1.5, 4, 3), C(sx * 3.2, 5.4, 0), PLASTER, Enum.Material.Plaster)
		add(out, "Banner", V(1, 4.2, 0.1), C(sx * 3.2, 5.2, -1.56), tone, Enum.Material.Fabric)
		add(out, "Door", V(2.45, 6.8, 0.5), C(sx * 1.23, 3.4, 0), WOOD, Enum.Material.WoodPlanks)
	end
	add(out, "Wall", V(8, 1, 1.2), C(0, 7.9, 0), BEAM, Enum.Material.Wood)
	roofSlabs(out, tone, 8.7, 9.6, 2.6)
	return out
end

-- Makes the parts of a list under `parent`, placed against `base`. Nothing collides.
function GateLooks.make(parent: Instance, base: CFrame, list: { any }): { BasePart }
	local made = {}
	for _, r in list do
		local p = Instance.new("Part")
		p.Name = r.name
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = r.material
		p.Color = r.color
		if r.ball then
			p.Shape = Enum.PartType.Ball
		end
		p.Size = r.size
		p.CFrame = base * r.cf
		if r.transparency then
			p.Transparency = r.transparency
			p:SetAttribute("Solid", r.transparency)
		end
		p.Parent = parent
		table.insert(made, p)
	end
	return made
end

return GateLooks
