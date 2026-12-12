-- Layout state for the HUD kit (ui-system 1.1, 5, 7.2, 7.3; m3-spec 2.1 to 2.3):
-- input mode, compact switch, scale s, live thumb reserves, layers and Ui.place.
-- Client only. Required through src/client/Ui.luau.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))

local Layout = {}

local forced: string? = nil
local inputListeners = {}
local layoutListeners = {}

local function camera(): Camera
	return workspace.CurrentCamera
end

-- Full screen size, measured by an empty ScreenGui with no insets. GUI layout follows
-- the Device Simulator even when the camera viewport reads 1 x 1 (Studio minimized).
local probe: ScreenGui? = nil
local function probeGui(): ScreenGui?
	if probe and probe.Parent then
		return probe
	end
	local pg = Players.LocalPlayer:FindFirstChild("PlayerGui")
	if not pg then
		return nil
	end
	probe = Instance.new("ScreenGui")
	probe.Name = "LayoutProbe"
	probe.ResetOnSpawn = false
	probe.ScreenInsets = Enum.ScreenInsets.None
	probe.Enabled = true
	probe.DisplayOrder = -100
	probe.Parent = pg
	return probe
end

local forcedViewport: Vector2? = nil

function Layout.viewport(): Vector2
	if forcedViewport then
		return forcedViewport
	end
	local g = probeGui()
	if g and g.AbsoluteSize.X > 2 then
		return g.AbsoluteSize
	end
	return camera().ViewportSize
end

-- Compact when the shorter screen side is under Config.UI.compactBelow (500 px).
function Layout.compact(): boolean
	local v = Layout.viewport()
	return math.min(v.X, v.Y) < Config.UI.compactBelow
end

-- "Touch" | "Mouse" | "Gamepad", live from PreferredInput unless forced by a test.
function Layout.input(): string
	if forced then
		return forced
	end
	local ok, p = pcall(function()
		return UserInputService.PreferredInput
	end)
	local name = if ok then tostring(p) else ""
	if string.find(name, "Touch") then
		return "Touch"
	elseif string.find(name, "Gamepad") then
		return "Gamepad"
	elseif not ok and UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
		return "Touch"
	end
	return "Mouse"
end

-- du to px for a viewport and input mode (pure; the pixel checks use it for sizes they cannot open).
function Layout.scaleFor(v: Vector2, input: string): number
	if math.min(v.X, v.Y) < Config.UI.compactBelow then
		return math.clamp(math.min(v.Y / 420, v.X / 740), Config.UI.compactScale[1], Config.UI.compactScale[2])
	end
	local smin = if input == "Touch" then Config.UI.touchMinScale else Config.UI.mouseMinScale
	return math.clamp(math.min(v.X / 1280, v.Y / 720), smin, 2)
end

-- du to px.
function Layout.scale(): number
	return Layout.scaleFor(Layout.viewport(), Layout.input())
end

local function fire(list)
	for _, fn in list do
		task.spawn(fn, Layout.compact(), Layout.scale())
	end
end

-- Studio checks: lay every panel out as if the screen were v (nil: the real screen again).
function Layout.forceViewport(v: Vector2?)
	forcedViewport = v
	fire(layoutListeners)
end

function Layout.forceInput(mode: string?)
	forced = mode
	fire(inputListeners)
	fire(layoutListeners)
end

function Layout.onInput(fn): { Disconnect: () -> () }
	table.insert(inputListeners, fn)
	return {
		Disconnect = function()
			local i = table.find(inputListeners, fn)
			if i then
				table.remove(inputListeners, i)
			end
		end,
	}
end

function Layout.onLayout(fn): { Disconnect: () -> () }
	table.insert(layoutListeners, fn)
	return {
		Disconnect = function()
			local i = table.find(layoutListeners, fn)
			if i then
				table.remove(layoutListeners, i)
			end
		end,
	}
end

-- Stock touch control rectangles, read live (m3-spec 2.2, probe P4).
local function touchControl(name: string): GuiObject?
	local pg = Players.LocalPlayer:FindFirstChild("PlayerGui")
	local tg = pg and pg:FindFirstChild("TouchGui")
	local frame = tg and tg:FindFirstChild("TouchControlFrame")
	if not frame then
		return nil
	end
	if name == "Left" then
		return frame:FindFirstChild("ClassicThumbstickFrame")
			or frame:FindFirstChild("ThumbstickFrame")
			or frame:FindFirstChild("DynamicThumbstickFrame")
	end
	return frame:FindFirstChild("JumpButton")
end

-- Thumb reserve in screen px (same space as AbsolutePosition): the live stick or jump
-- rectangle plus 12 du, or the table in m3-spec 2.3. nil off touch.
function Layout.reserve(side: string)
	if Layout.input() ~= "Touch" then
		return nil
	end
	local s = Layout.scale()
	local v = Layout.viewport()
	local inset = GuiService:GetGuiInset()
	local h = v.Y - inset.Y -- AbsolutePosition space starts under the top inset
	local ctl = touchControl(side)
	if ctl and ctl.Visible and ctl.AbsoluteSize.X > 1 then
		-- Bounds of the control and its visible images (the stick ring can be larger than its frame).
		local a, b = ctl.AbsolutePosition, ctl.AbsolutePosition + ctl.AbsoluteSize
		for _, d in ctl:GetDescendants() do
			if d:IsA("GuiObject") and d.Visible and d.AbsoluteSize.X > 1 then
				a = Vector2.new(math.min(a.X, d.AbsolutePosition.X), math.min(a.Y, d.AbsolutePosition.Y))
				local e = d.AbsolutePosition + d.AbsoluteSize
				b = Vector2.new(math.max(b.X, e.X), math.max(b.Y, e.Y))
			end
		end
		local p, z = a, b - a
		local pad = 12 * s
		if side == "Left" then
			return { x0 = 0, y0 = math.max(0, p.Y - pad), x1 = p.X + z.X + pad, y1 = h }
		end
		return { x0 = p.X - pad, y0 = math.max(0, p.Y - pad), x1 = v.X, y1 = h }
	end
	local w, hh
	if Layout.compact() then
		w, hh = if side == "Left" then 190 * s else 130 * s, if side == "Left" then 200 * s else 130 * s
	else
		w, hh = if side == "Left" then 300 else 190 * s, if side == "Left" then 300 else 190 * s
	end
	if side == "Left" then
		return { x0 = 0, y0 = h - hh, x1 = w, y1 = h }
	end
	return { x0 = v.X - w, y0 = h - hh, x1 = v.X, y1 = h }
end

-- True when a screen point (AbsolutePosition space) is inside either thumb reserve.
function Layout.inReserve(pt: Vector2): boolean
	for _, side in { "Left", "Right" } do
		local r = Layout.reserve(side)
		if r and pt.X >= r.x0 and pt.X <= r.x1 and pt.Y >= r.y0 and pt.Y <= r.y1 then
			return true
		end
	end
	return false
end

camera():GetPropertyChangedSignal("ViewportSize"):Connect(function()
	fire(layoutListeners)
end)
task.defer(function()
	local g = probeGui()
	if g then
		g:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			fire(layoutListeners)
		end)
	end
end)
pcall(function()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		fire(inputListeners)
		fire(layoutListeners)
	end)
end)

return Layout
