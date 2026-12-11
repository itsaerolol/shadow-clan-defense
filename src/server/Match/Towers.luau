-- Ninja posts: a ninja on a finished pad that throws at the oni furthest along the lane.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Looks = require(ReplicatedStorage.Shared.Looks)
local Rig = require(script.Parent.Parent.Rig)
local Enemies = require(script.Parent.Enemies)

local Towers = {}
Towers.list = {}
Towers.onShot = function(_from: Vector3, _target: Model) end

local LOOK = Looks.ninja("Ninja", Looks.Element.Fire)
local gen = 0

function Towers.build(pad, folder: Instance)
	local myGen = gen
	local model = Rig.spawn(LOOK, pad.pos + Vector3.new(0, 0.4, 0), 0, folder, { label = false })
	if myGen ~= gen then
		model:Destroy()
		return
	end
	table.insert(Towers.list, { model = model, pos = pad.pos, cd = 0.3 })
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function Towers.update(dt: number)
	local cfg = Config.TOWER
	for _, t in Towers.list do
		t.cd -= dt
		if t.cd <= 0 then
			local best, bestD = nil, -1
			for _, e in Enemies.list do
				if e.alive and e.d > bestD and (flat(Enemies.position(e)) - flat(t.pos)).Magnitude <= cfg.range then
					best, bestD = e, e.d
				end
			end
			if best then
				t.cd = cfg.cooldown
				local pivot = t.model:GetPivot()
				local aim = Enemies.position(best)
				t.model:PivotTo(CFrame.lookAt(pivot.Position, Vector3.new(aim.X, pivot.Y, aim.Z)))
				Towers.onShot(pivot.Position + Vector3.new(0, 1.5, 0), best.model)
				local target = best
				task.delay(cfg.shotTime, function()
					Enemies.damage(target, cfg.damage)
				end)
			end
		end
	end
end

function Towers.clear()
	gen += 1
	for _, t in Towers.list do
		t.model:Destroy()
	end
	table.clear(Towers.list)
end

return Towers
