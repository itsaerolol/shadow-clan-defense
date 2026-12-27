-- The Clan Map's paper: flat and dark, with dots and diamonds sliding slowly on a diagonal
-- (owner, 2026-12-13). Still with Reduce motion.
local RunService = game:GetService("RunService")

local MapDrift = {}

local TILE = 24
local SECONDS = 4.5 -- per tile

function MapDrift.new(Ui: any, backdrop: GuiObject)
	local T = Ui.T.color
	backdrop.BackgroundColor3 = T.MAP_BG
	backdrop.ClipsDescendants = true
	local layer = Ui.new("Frame", { Name = "Drift", BackgroundTransparency = 1, Parent = backdrop })
	local cols, rows = 0, 0

	local function mark(x: number, y: number, size: number, turn: number)
		local f = Ui.new("Frame", { BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size), Rotation = turn, BackgroundColor3 = T.PAPER, BackgroundTransparency = 0.88, Parent = layer })
	end
	local function fill()
		local size = backdrop.AbsoluteSize
		local c, r = math.min(96, math.ceil(size.X / TILE) + 2), math.min(56, math.ceil(size.Y / TILE) + 2)
		if c <= cols and r <= rows then
			return
		end
		cols, rows = math.max(c, cols), math.max(r, rows)
		layer:ClearAllChildren()
		for i = -1, cols - 1 do
			for j = -1, rows - 1 do
				mark(i * TILE + 6, j * TILE + 6, 1.5, 0)
				mark(i * TILE + 18, j * TILE + 18, 2.25, 45)
			end
		end
	end
	backdrop:GetPropertyChangedSignal("AbsoluteSize"):Connect(fill)

	RunService.RenderStepped:Connect(function()
		if not backdrop.Visible then
			return
		end
		fill()
		local at = if Ui.reducedMotion() then 0 else (os.clock() % SECONDS) / SECONDS * TILE
		layer.Position = UDim2.fromOffset(at, at)
	end)
end

return MapDrift
