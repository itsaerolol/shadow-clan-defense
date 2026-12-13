-- The match speed button (A460), under the settings button. A 2x Speed pass holder taps it to
-- switch the whole match. Everyone else sees it only while the match runs at 2x.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ui = require(script.Parent.Parent.Core.Ui)

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SpeedSet")
local B = Ui.T.button

local button = Ui.button(Ui.layer("Hud", "Match"), "1x", B.steel[1], B.steel[2], {
	Name = "Speed",
	Size = UDim2.fromOffset(56, 56),
	AnchorPoint = Vector2.new(1, 0),
	TextSize = 22,
	Visible = false,
})

local LIVE = { Vote = true, Wave = true, Break = true }
local busy = false

local function speed(): number
	return workspace:GetAttribute("MatchSpeed") or 1
end

local function refresh()
	local fast = speed() > 1
	local mine = player:GetAttribute("Speed2x") == true
	button.Visible = LIVE[workspace:GetAttribute("MatchState") or ""] == true and (mine or fast)
	button.Text = if fast then `{speed()}x` else "1x"
	local colors = if fast then B.gold else B.steel
	Ui.setButtonColors(button, colors[1], colors[2])
end

button.Activated:Connect(function()
	if player:GetAttribute("Speed2x") ~= true then
		Ui.toast("A teammate has 2x Speed on", "info")
		return
	end
	if busy then
		return
	end
	busy = true
	local ok, _, text = remote:InvokeServer(speed() <= 1) -- ok, code, text
	busy = false
	if not ok then
		Ui.toast(text or "Not right now", "error")
	end
end)

local function layout()
	-- Compact: the unit panel takes the top right (206 tall), so the button steps below it.
	button.Position = if not Ui.compact()
		then UDim2.new(1, -12, 0, 72)
		else UDim2.new(1, -8, 0, if Ui.state.manage then 222 else 6)
end
Ui.onLayout(layout)
Ui.onState(function(key: string)
	if key == "manage" then
		layout()
	end
end)
layout()

workspace:GetAttributeChangedSignal("MatchSpeed"):Connect(refresh)
workspace:GetAttributeChangedSignal("MatchState"):Connect(refresh)
player:GetAttributeChangedSignal("Speed2x"):Connect(refresh)
refresh()
