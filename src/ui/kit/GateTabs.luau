-- The NINJAS / GATES pair in the header of the Ninjas and Recruit panels (gate-system-spec 10.4,
-- 10.5). 56 du tall, so 44 px at the compact floor scale.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)

local GateTabs = {}

-- onGates() switches to the gate side. Returns place(x, y, w) for the panel's layout.
function GateTabs.build(Ui: any, sheet: GuiObject, onGates: () -> ())
	local T = Ui.T.color
	local out = {}
	for i, id in { "ninjas", "title" } do
		local b = Ui.new("TextButton", { Name = `Side{i}`, Text = Strings["gates." .. id], Font = Ui.DISPLAY, TextSize = 17, AutoButtonColor = true, BackgroundColor3 = if i == 1 then T.PAPER else T.PANEL_HI, TextColor3 = if i == 1 then T.INK else T.STEEL, ZIndex = 4, Parent = sheet })
		Ui.corner(b, 8)
		Ui.motion.press(b)
		b.Visible = Config.GATES.mode == "placed" -- the preset rows have nothing to collect
		out[i] = b
	end
	out[2].Activated:Connect(function()
		Ui.audio.play("click")
		onGates()
	end)
	return function(x: number, y: number, w: number)
		for i, b in out do
			b.Position = UDim2.fromOffset(x + (i - 1) * (w + 4), y)
			b.Size = UDim2.fromOffset(w, 56)
		end
	end
end

return GateTabs
