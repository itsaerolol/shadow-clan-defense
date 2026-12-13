-- "Saving is delayed" pill (m4-spec 6.4, review M10): shown while the server's SaveState for this
-- player is "failing" (autosaves failing for a while, or a write refused because the data would
-- not load). Both scenes, top centre, under the top bar. Text only, no button.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ui = require(script.Parent.Ui)
local Strings = require(ReplicatedStorage.Shared.Strings)

local player = Players.LocalPlayer
local T = Ui.T.color

local pill = Ui.new("Frame", {
	Name = "SavePill",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 64),
	Size = UDim2.fromOffset(520, 40),
	BackgroundColor3 = T.INK,
	BackgroundTransparency = 0.1,
	Visible = false,
	ZIndex = 30,
	Parent = Ui.layer("Overlay"),
})
Ui.corner(pill, 20)
-- Compact: 520 du ran under the vote card and over the clan plate.
Ui.place(pill, { size = UDim2.fromOffset(520, 40) }, { size = UDim2.fromOffset(420, 40) })
Ui.stroke(pill, T.GOLD, 2, true)
Ui.text(pill, { Name = "Text", Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0), Text = Strings["save.failing"], TextSize = 15, TextWrapped = true, ZIndex = 31 })

local function update()
	pill.Visible = player:GetAttribute("SaveState") == "failing"
end
player:GetAttributeChangedSignal("SaveState"):Connect(update)
update()
