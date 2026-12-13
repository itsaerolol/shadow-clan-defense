-- The return payoff (clan-map-spec 9.1): the map is drawn as it stood before the match, then the
-- played node glows, takes its stamp, paths draw to the islands it opened and the koban counts up.
-- A tap jumps to the end state. With Reduce motion the same beats are short fades.
--
-- play(m, arrival, done) runs on ClanMap's handles (10.1): m.nodes, m.paths, m.koban, m.viewOf,
-- m.renderHeld, m.render. The beats are appended to MapArrival.log as { beat, t }.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Islands = require(ReplicatedStorage.Shared.Islands)
local MapNode = require(script.Parent.MapNode)

local A = Config.CLAN_MAP.arrival
local MapArrival = {}
MapArrival.log = {} :: { any }

local running = 0

function MapArrival.play(m: any, arrival: any, done: (() -> ())?)
	local Ui = m.ui
	running += 1
	local mine = running
	local skipped = false
	local tweens: { Tween } = {}
	local temps: { Instance } = {}
	table.clear(MapArrival.log)
	m.renderHeld(arrival)

	local function alive(): boolean
		return mine == running and not skipped and m.open
	end

	task.spawn(function()
		-- Times count from the moment the curtain is off.
		while mine == running and m.open and Ui.curtain.isUp() do
			task.wait(0.05)
		end
		local reduced = Ui.reducedMotion()
		local t0 = os.clock()
		local tap = UserInputService.InputBegan:Connect(function(input)
			local kind = input.UserInputType
			if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
				skipped = true
			end
		end)
		local function beat(name: string)
			table.insert(MapArrival.log, { beat = name, t = os.clock() - t0 })
		end
		local function at(seconds: number): boolean
			while alive() and os.clock() - t0 < seconds do
				task.wait()
			end
			return alive()
		end
		local function tween(obj: Instance, seconds: number, goals: { [string]: any }, style: Enum.EasingStyle?)
			local t = TweenService:Create(obj, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goals)
			table.insert(tweens, t)
			t:Play()
		end
		local played = m.nodes[arrival.island]
		local opened = arrival.won and arrival.opened or {}
		local paid = (arrival.koban or 0) + (arrival.bundle and arrival.bundle.koban or 0)

		-- The played node glows gold.
		beat("glow")
		if played then
			played.ring.Visible = true
			if not reduced then
				played.ringStroke.Transparency = 1
				tween(played.ringStroke, 0.2, { Transparency = 0 })
			end
		end

		-- Stamp, pip, paper plate, and the island's own reward.
		if arrival.won and at(if reduced then 0.05 else A.stamp) then
			beat("stamp")
			if played then
				local view = m.viewOf(arrival.island)
				view.picked = true
				MapNode.apply(Ui, played, view)
				if not reduced then
					played.stampScale.Scale = 1.8
					played.stamp.Rotation = -14
					Ui.motion.to(played.stampScale, "stamp", { Scale = 1 })
					tween(played.stamp, 0.2, { Rotation = -8 })
				end
				local words = Islands.rewardText(arrival.bundle)
				if words ~= "" then
					local rise = Ui.text(played.cell, { Name = "Gain", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(220, 20), Text = `+{words}`, Font = Ui.DISPLAY, TextSize = 15, TextColor3 = Ui.T.color.GOLD, ZIndex = 9 })
					table.insert(temps, rise)
					if not reduced then
						tween(rise, 1.2, { Position = UDim2.new(0.5, 0, 0.5, -16) })
					end
					task.delay(1.2, function()
						rise:Destroy()
					end)
				end
			end
		end

		-- New paths draw from the played node; fog lifts.
		if #opened > 0 and at(if reduced then 0.1 else A.paths) then
			beat("paths")
			for i, id in opened do
				task.delay(if reduced then 0 else (i - 1) * A.pathStagger, function()
					if not alive() then
						return
					end
					local path, n = m.paths[id], m.nodes[id]
					if path then
						path.faint.Visible = false
						path.brush.Visible = true
						if not reduced then
							path.brush.Size = UDim2.fromOffset(0, path.thick)
							path.brush.Position = UDim2.fromOffset(path.from.X, path.from.Y)
							tween(path.brush, A.pathEach, { Size = path.size, Position = path.position }, Enum.EasingStyle.Linear)
						end
					end
					if n then
						MapNode.apply(Ui, n, m.viewOf(id))
						if not reduced then
							local scale = Ui.motion.scaleOf(n.cell)
							scale.Scale = 0.8
							Ui.motion.to(scale, "rise", { Scale = 1 })
							local stamp = Ui.motion.scaleOf(n.newTag)
							stamp.Scale = 1.8
							Ui.motion.to(stamp, "stamp", { Scale = 1 })
						end
					end
					-- The islands behind the new one come out of the fog.
					for _, child in Islands.children(id) do
						local c = m.nodes[child.id]
						if c then
							MapNode.apply(Ui, c, m.viewOf(child.id))
							if not reduced and not c.fog.Visible then
								c.fog.Visible = true
								tween(c.fog, 0.4, { GroupTransparency = 1 })
								task.delay(0.4, function()
									if mine == running then
										c.fog.Visible = false
										c.fog.GroupTransparency = 0.1
									end
								end)
							end
						end
					end
				end)
			end
		end

		-- Koban: the gain beside the pill, the pill counting with it.
		if paid > 0 and at(if reduced then 0.15 else (if arrival.won then A.koban else A.glow)) then
			beat("koban")
			local show = function(n: number): string
				return `+{n}`
			end
			m.koban.gain.Visible = true
			Ui.motion.count(m.koban.gain, 0, show)
			Ui.motion.count(m.koban.gain, paid, show)
			Ui.motion.count(m.koban.pill, m.kobanNow())
		end

		at(if reduced then 0.3 else (if arrival.won then A.paths + A.koban else A.glow + A.koban))
		tap:Disconnect()
		if mine ~= running then
			return
		end
		-- The end state, also where a tap lands.
		for _, t in tweens do
			t:Cancel()
		end
		for _, x in temps do
			x:Destroy()
		end
		for _, n in m.nodes do
			n.stampScale.Scale = 1
			n.stamp.Rotation = -8
			n.fog.GroupTransparency = 0.1
			Ui.motion.scaleOf(n.cell).Scale = 1
			Ui.motion.scaleOf(n.newTag).Scale = 1
		end
		m.koban.gain.Visible = false
		m.render()
		beat("done")
		if done then
			done()
		end
	end)
end

return MapArrival
