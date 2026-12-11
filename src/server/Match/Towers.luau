-- Units deployed from the hotbar. The server validates, charges, places, upgrades and sells.
-- Each placed unit is a Model in workspace.Match.Towers with attributes the client reads:
-- TowerId, UnitId, Level, Owner (UserId), Target, Spent, Damage.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Looks = require(ReplicatedStorage.Shared.Looks)
local Placement = require(ReplicatedStorage.Shared.Placement)
local Units = require(ReplicatedStorage.Shared.Units)
local Rig = require(script.Parent.Parent.Rig)
local Enemies = require(script.Parent.Enemies)
local Economy = require(script.Parent.Economy)

local Towers = {}
Towers.list = {} -- { model, id, unit, level, owner, pos, cd, target, spent, damage }
Towers.onShot = function(_from: Vector3, _target: Model) end
Towers.onPlaced = function(_pos: Vector3) end

local folder: Instance
local ground = 0
local nextId = 0
local templates: Folder

local LOOKS = {
	kaen = Looks.ninja("Kaen", Looks.Element.Fire),
	soyo = Looks.ninja("Soyo", Looks.Element.Wind),
	iwao = Looks.ninja("Iwao", Looks.Element.Earth),
	shizuku = Looks.ninja("Shizuku", Looks.Element.Water),
}

-- Builds one still template per unit in ReplicatedStorage.UnitTemplates.
-- The client clones these for the placement ghost and the manage panel portrait.
function Towers.setup(towerFolder: Instance, groundY: number)
	folder = towerFolder
	ground = groundY
	templates = Instance.new("Folder")
	templates.Name = "UnitTemplates"
	for _, u in Units.list do
		local model = Rig.spawn(LOOKS[u.id], Vector3.zero, 0, templates, { label = false, still = true })
		model.Name = u.id
		model:SetAttribute("StandY", model:GetPivot().Y)
		-- Cyan ring under every placed unit. Doubles as a big tap target.
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
		local ring = Instance.new("Part")
		ring.Name = "Ring"
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.1, 4, 4)
		ring.CFrame = CFrame.new(0, 0.06, 0) * CFrame.Angles(0, 0, math.pi / 2)
		ring.Color = Color3.fromRGB(70, 230, 255)
		ring.Material = Enum.Material.Neon
		ring.Transparency = 0.55
		ring.CanCollide = false
		ring.CanTouch = false
		ring.Massless = true
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = ring
		w.Parent = ring
		ring.Parent = model
	end
	templates.Parent = ReplicatedStorage
end

local function positions(): { Vector3 }
	local out = {}
	for _, t in Towers.list do
		table.insert(out, t.pos)
	end
	return out
end

local function countFor(p: Player, unitId: string): number
	local n = 0
	for _, t in Towers.list do
		if t.owner == p and t.unit.id == unitId then
			n += 1
		end
	end
	return n
end

local function find(id: number)
	for _, t in Towers.list do
		if t.id == id then
			return t
		end
	end
	return nil
end

local function sync(t)
	t.model:SetAttribute("Level", t.level)
	t.model:SetAttribute("Target", Config.TARGET_MODES[t.target])
	t.model:SetAttribute("Spent", t.spent)
	t.model:SetAttribute("Damage", t.damage)
end

-- Returns ok, reason.
function Towers.place(p: Player, unitId: string, pos: Vector3, facing: number): (boolean, string?)
	local unit = Placement.unit(unitId)
	if not unit then
		return false, "Unknown unit"
	end
	if typeof(pos) ~= "Vector3" or typeof(facing) ~= "number" or pos ~= pos or facing ~= facing then
		return false, "Bad request"
	end
	pos = Vector3.new(pos.X, ground, pos.Z)
	local ok, _, reason = Placement.check(pos, positions())
	if not ok then
		return false, reason
	end
	if countFor(p, unitId) >= unit.cap then
		return false, `Placement limit reached ({unit.cap})`
	end
	if not Economy.spend(p, unit.cost) then
		return false, "Not enough coins"
	end

	local model = templates:FindFirstChild(unitId):Clone()
	nextId += 1
	local standY = model:GetAttribute("StandY")
	model:PivotTo(CFrame.new(pos + Vector3.new(0, standY, 0)) * CFrame.Angles(0, facing, 0))
	model:SetAttribute("TowerId", nextId)
	model:SetAttribute("UnitId", unitId)
	model:SetAttribute("Owner", p.UserId)
	model.Parent = folder
	Rig.animate(model)

	local t = {
		model = model,
		id = nextId,
		unit = unit,
		level = 1,
		owner = p,
		pos = pos,
		cd = 0.3,
		target = 1,
		spent = unit.cost,
		damage = 0,
	}
	table.insert(Towers.list, t)
	sync(t)
	Towers.onPlaced(pos)
	return true, nil
end

function Towers.upgrade(p: Player, id: number): (boolean, string?)
	local t = find(id)
	if not t or t.owner ~= p then
		return false, "Not your unit"
	end
	local nextLevel = t.unit.levels[t.level + 1]
	if not nextLevel then
		return false, "Max level"
	end
	if not Economy.spend(p, nextLevel.cost) then
		return false, "Not enough coins"
	end
	t.level += 1
	t.spent += nextLevel.cost
	sync(t)
	return true, nil
end

function Towers.sell(p: Player, id: number): (boolean, string?)
	local t = find(id)
	if not t or t.owner ~= p then
		return false, "Not your unit"
	end
	Economy.refund(p, math.floor(t.spent * Config.SELL_REFUND))
	t.model:Destroy()
	table.remove(Towers.list, table.find(Towers.list, t))
	return true, nil
end

function Towers.cycleTarget(p: Player, id: number): (boolean, string?)
	local t = find(id)
	if not t or t.owner ~= p then
		return false, "Not your unit"
	end
	t.target = t.target % #Config.TARGET_MODES + 1
	sync(t)
	return true, nil
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function pick(t, stats)
	local mode = Config.TARGET_MODES[t.target]
	local best, bestScore = nil, -math.huge
	for _, e in Enemies.list do
		if e.alive and (flat(Enemies.position(e)) - flat(t.pos)).Magnitude <= stats.range then
			local score = if mode == "First" then e.d elseif mode == "Last" then -e.d else e.hp
			if score > bestScore then
				best, bestScore = e, score
			end
		end
	end
	return best
end

function Towers.update(dt: number)
	for _, t in Towers.list do
		t.cd -= dt
		if t.cd <= 0 then
			local stats = t.unit.levels[t.level]
			local target = pick(t, stats)
			if target then
				t.cd = stats.cooldown
				local pivot = t.model:GetPivot()
				local aim = Enemies.position(target)
				t.model:PivotTo(CFrame.lookAt(pivot.Position, Vector3.new(aim.X, pivot.Y, aim.Z)))
				Towers.onShot(pivot.Position + Vector3.new(0, 1.5, 0), target.model)
				task.delay(Config.SHOT_TIME, function()
					if t.model.Parent then
						t.damage += Enemies.damage(target, stats.damage)
						t.model:SetAttribute("Damage", t.damage)
					end
				end)
			end
		end
	end
end

function Towers.clear()
	for _, t in Towers.list do
		t.model:Destroy()
	end
	table.clear(Towers.list)
end

return Towers
