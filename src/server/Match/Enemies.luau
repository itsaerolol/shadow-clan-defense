-- Oni that walk the lane. Server moves them along the path (no physics).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Looks = require(ReplicatedStorage.Shared.Looks)
local Rig = require(script.Parent.Parent.Rig)

local Enemies = {}
Enemies.list = {}
Enemies.onDeath = function(_pos: Vector3) end
Enemies.onLeak = function() end
Enemies.onHit = function(_pos: Vector3, _amount: number) end

local path, cum, total = {}, {}, 0
local gen = 0

function Enemies.setPath(p)
	path = p
	cum = { 0 }
	for i = 2, #p do
		cum[i] = cum[i - 1] + (p[i] - p[i - 1]).Magnitude
	end
	total = cum[#p]
end

local function sample(d: number): (Vector3, Vector3)
	for i = 2, #path do
		if d <= cum[i] then
			local a, b = path[i - 1], path[i]
			local t = (d - cum[i - 1]) / (cum[i] - cum[i - 1])
			return a:Lerp(b, t), (b - a).Unit
		end
	end
	return path[#path], (path[#path] - path[#path - 1]).Unit
end

local function hpBar(model: Model)
	local head = model:FindFirstChild("Head") :: BasePart
	local gui = Instance.new("BillboardGui")
	gui.Name = "HP"
	gui.Size = UDim2.fromOffset(56, 8)
	gui.StudsOffsetWorldSpace = Vector3.new(0, head.Size.Y + 1.4, 0)
	gui.Enabled = false -- shown once hit
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(30, 20, 20)
	bg.BorderSizePixel = 0
	bg.Parent = gui
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(220, 50, 50)
	fill.BorderSizePixel = 0
	fill.Parent = bg
	gui.Parent = head
	return gui, fill
end

local LOOK = Looks.oni("Oni", Color3.fromRGB(176, 52, 46), Looks.Element.Fire)

function Enemies.spawn(folder: Instance)
	local myGen = gen
	local e = { hp = Config.ENEMY.hp, maxHp = Config.ENEMY.hp, d = 0, alive = false, dead = false }
	table.insert(Enemies.list, e)
	local model = Rig.spawn(LOOK, path[1], 0, folder, { label = false, anim = Rig.WALK_ANIM, animSpeed = 1.1 })
	if myGen ~= gen or e.dead then
		model:Destroy()
		return
	end
	e.model = model
	e.standY = model:GetPivot().Y - path[1].Y
	e.gui, e.fill = hpBar(model)
	e.alive = true
end

local function remove(e)
	e.alive = false
	e.dead = true
	if e.model then
		e.model:Destroy()
	end
	local i = table.find(Enemies.list, e)
	if i then
		table.remove(Enemies.list, i)
	end
end

function Enemies.position(e): Vector3
	return (sample(e.d))
end

-- Returns the damage actually dealt (0 if it was already dead).
function Enemies.damage(e, amount: number): number
	if not e.alive then
		return 0
	end
	local dealt = math.min(amount, e.hp)
	e.hp -= amount
	local pos = Enemies.position(e)
	Enemies.onHit(pos + Vector3.new(0, e.standY + 2.5, 0), amount)
	e.gui.Enabled = true
	e.fill.Size = UDim2.fromScale(math.max(0, e.hp / e.maxHp), 1)
	if e.hp <= 0 then
		remove(e)
		Enemies.onDeath(pos)
	end
	return dealt
end

function Enemies.update(dt: number)
	for i = #Enemies.list, 1, -1 do
		local e = Enemies.list[i]
		if e.alive then
			e.d += Config.ENEMY.speed * dt
			if e.d >= total then
				remove(e)
				Enemies.onLeak()
			else
				local pos, dir = sample(e.d)
				local at = pos + Vector3.new(0, e.standY, 0)
				e.model:PivotTo(CFrame.lookAt(at, at + dir))
			end
		end
	end
end

-- Enemies still on the field, including ones still being built.
function Enemies.count(): number
	return #Enemies.list
end

function Enemies.clear()
	gen += 1
	for i = #Enemies.list, 1, -1 do
		remove(Enemies.list[i])
	end
end

return Enemies
