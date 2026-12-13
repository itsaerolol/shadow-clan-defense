-- The NINJAS / GATES pair in the header of the Ninjas and Recruit panels (gate-system-spec 10.4,
-- 10.5). 56 du tall, so 44 px at the compact floor scale.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)

local GateTabs = {}

-- onGates() switches to the gate side. Returns place(x, y, w) for the panel's layout.
function GateTabs.build(Ui: any, sheet: GuiObject, onGates: () -> ())
	local out = {}
	local track = Ui.tabTrack(sheet)
	track.Visible = Config.GATES.mode == "placed"
	for i, id in { "ninjas", "title" } do
		local b = Ui.new("TextButton", { Name = `Side{i}`, Text = Strings["gates." .. id], Font = Ui.DISPLAY, TextSize = 17, AutoButtonColor = true, ZIndex = 4, Parent = sheet })
		Ui.tabStyle(b, i == 1)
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
		Ui.fitTrack(track, x, y, 2 * w + 4)
		for i, b in out do
			b.Position = UDim2.fromOffset(x + (i - 1) * (w + 4), y)
			b.Size = UDim2.fromOffset(w, 56)
		end
	end
end

return GateTabs
