-- The rally flag (MV-1, MV-3): a button in the match HUD. Tap it, pick All or one element, then
-- tap a road: your picked ninjas smoke to legal spots around that point. The server picks the
-- spots and keeps the wait. World taps and clicks come from Deploy, which owns input: it calls
-- Ui.hooks.flagTap while the state "flagging" is on.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Elements = require(ReplicatedStorage.Shared.Elements)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Placement = require(ReplicatedStorage.Shared.Placement)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Ui = require(script.Parent.Parent.Core.Ui)
local FxPool = require(script.Parent.FxPool)
local GatePanel = require(script.Parent.Parent.Parent:WaitForChild("UI"):WaitForChild("panels"):WaitForChild("GatePanel"))

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RallyUnits") :: RemoteFunction
local T = Ui.T
local B = T.button
local LIVE = { Vote = true, Wave = true, Break = true }
local SIZE, GAP = 56, 6 -- du: 56 keeps 44 px at the lowest compact scale 0.8
local SIDE = 145 -- du kept free on each side of a phone screen: the vote card's width

local hud = Ui.layer("Hud", "Match")
local hotbar = hud:WaitForChild("Hotbar") :: Frame

local element = "All" -- the pick, kept between flags
local busy = false
local marker: Model? = nil -- mouse only: where the flag would land

-- ── The button ─────────────────────────────────────────────────────────────
local flag = Ui.button(hud, "", B.steel[1], B.steel[2], { Name = "FlagButton", Size = UDim2.fromOffset(SIZE, SIZE), AnchorPoint = Vector2.new(1, 0), Visible = false })
Ui.mark(flag, "Rally", 24, Ui.WHITE, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 5), ZIndex = 4 })
local word = Ui.text(flag, { Name = "Word", Font = Ui.DISPLAY, TextSize = 14, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -5), Size = UDim2.new(1, 0, 0, 15), ZIndex = 4 })
GatePanel.avoid(flag)

-- ── The picker: ALL, one chip per element, X, above the hotbar ───────────────
-- A centred list that wraps upward, so it holds any number of elements.
local function list(parent: Instance, dir: Enum.FillDirection, pad: number): UIListLayout
	return Ui.new("UIListLayout", {
		FillDirection = dir,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, pad),
		Parent = parent,
	})
end
local strip = Ui.new("Frame", { Name = "FlagPick", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), AutomaticSize = Enum.AutomaticSize.Y, Visible = false, Parent = hud })
list(strip, Enum.FillDirection.Vertical, 2)
Ui.text(strip, { Name = "Hint", Font = Ui.DISPLAY, TextSize = 18, Text = Strings["flag.tap"], LayoutOrder = 1, Size = UDim2.fromOffset(200, 22) })
local row = Ui.new("Frame", { Name = "Chips", BackgroundTransparency = 1, LayoutOrder = 2, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = strip })
list(row, Enum.FillDirection.Horizontal, GAP).Wraps = true

local picks = { "All" }
for _, e in Elements.LIST do
	table.insert(picks, e)
end
local chips: { [string]: TextButton } = {}
for i, name in picks do
	local b = Ui.button(row, if name == "All" then Strings["flag.all"] else "", B.steel[1], B.steel[2], {
		Name = name,
		Size = UDim2.fromOffset(SIZE, SIZE),
		LayoutOrder = i,
		TextSize = 18,
	})
	if name ~= "All" then
		Ui.elementDisc(b, name, 24, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), ZIndex = 4 })
		Ui.text(b, { Name = "Word", Font = Ui.DISPLAY, TextSize = 13, Text = string.upper(name), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -5), Size = UDim2.new(1, 0, 0, 14), ZIndex = 4 })
	end
	chips[name] = b
end
local cancel = Ui.button(row, "X", B.danger[1], B.danger[2], {
	Name = "Cancel",
	Size = UDim2.fromOffset(SIZE, SIZE),
	LayoutOrder = #picks + 1,
	TextSize = 24,
})

local function paintPicks()
	for name, b in chips do
		local e = T.element[name]
		local top, bottom = B.steel[1], B.steel[2]
		if name == element then
			top, bottom = if e then e.bright else B.gold[1], if e then e.dark else B.gold[2]
		end
		Ui.setButtonColors(b, top, bottom)
	end
end
paintPicks()

-- ── State ──────────────────────────────────────────────────────────────────
local function waitLeft(): number
	return math.ceil((player:GetAttribute("FlagAt") or 0) - workspace:GetServerTimeNow())
end

local function allowed(): boolean
	local s = Ui.state
	return player:GetAttribute("Scene") == "Match" and player:GetAttribute("Mustering") ~= true
		and LIVE[workspace:GetAttribute("MatchState") or ""] == true
		and not (s.modal or s.panel or s.placing or s.gatePlacing)
end

local function stop()
	if marker then
		marker:Destroy()
		marker = nil
	end
	strip.Visible = false
	Ui.setState("flagging", false)
end

local function start()
	-- One thing in hand at a time: drop ghosts and close sheets first.
	if Ui.hooks.clearWorldUi then
		Ui.hooks.clearWorldUi()
	end
	Ui.setState("gatePlacing", false)
	paintPicks()
	strip.Visible = true
	Ui.setState("flagging", true)
end

local shown: boolean?, grey: boolean? = nil, nil
local function refresh()
	if Ui.state.flagging and not allowed() then
		stop()
	end
	local show = allowed()
	if show ~= shown then
		shown = show
		flag.Visible = show
	end
	if not show then
		return
	end
	local left = waitLeft()
	word.Text = if left > 0 then tostring(left) else Strings["flag.button"]
	local colors = if left > 0 then B.disabled elseif Ui.state.flagging then B.gold else B.steel
	local isGrey = left > 0
	if isGrey ~= grey or flag:GetAttribute("On") ~= Ui.state.flagging then
		grey = isGrey
		flag:SetAttribute("On", Ui.state.flagging)
		Ui.setButtonColors(flag, colors[1], colors[2])
	end
end

flag.Activated:Connect(function()
	if Ui.state.flagging then
		stop()
		return
	end
	local left = waitLeft()
	if left > 0 then
		Ui.toast(Strings["move.wait"]:format(left))
		return
	end
	start()
end)
cancel.Activated:Connect(stop)
for name, b in chips do
	b.Activated:Connect(function()
		element = name
		paintPicks()
	end)
end

-- ── The tap ────────────────────────────────────────────────────────────────
local function mapInPlay(): any
	local id = workspace:GetAttribute("MapId")
	return if Maps.row(id) then Maps.data(id) else Maps.data(Maps.first)
end

-- The ground under a screen point (AbsolutePosition space).
local function groundAt(p: Vector2): Vector3?
	local ray = camera:ScreenPointToRay(p.X, p.Y)
	if ray.Direction.Y >= -1e-3 then
		return nil
	end
	local y = workspace:GetAttribute("GroundY") or 0
	return ray.Origin + ray.Direction * ((y - ray.Origin.Y) / ray.Direction.Y)
end

Ui.hooks.flagTap = function(p: Vector2)
	local pos = groundAt(p)
	if not pos or busy then
		return
	end
	if not Placement.onRoad(mapInPlay(), pos) then
		Ui.toast(Strings["code.OFF_ROAD"])
		return
	end
	busy = true
	task.spawn(function()
		local ok, reason = remote:InvokeServer(element, pos)
		busy = false
		if ok then
			Ui.audio.play("hotbarSelect")
			FxPool.ring(pos, 2, 9, 0.5, Ui.GOLD, 0.12, 0)
			stop()
		elseif reason then
			Ui.toast(reason) -- still in hand: another element or another road
		end
	end)
end

-- ── Layout and frame ───────────────────────────────────────────────────────
-- The button sits on the right edge under the speed button; both thumb corners stay clear.
local function layout()
	flag.Position = if Ui.compact() then UDim2.new(1, -8, 0, 68) else UDim2.new(1, -12, 0, 136)
	strip.Position = UDim2.new(0.5, 0, 1, -(hotbar.Size.Y.Offset + 14))
	-- On a phone the chips wrap before they reach the vote card at the side.
	strip.Size = UDim2.new(1, -2 * (if Ui.compact() then SIDE else 16), 0, 0)
end
Ui.onLayout(layout)
hotbar:GetPropertyChangedSignal("Size"):Connect(layout)
layout()

UserInputService.InputBegan:Connect(function(input)
	local k = input.KeyCode
	if Ui.state.flagging and (k == Enum.KeyCode.Q or k == Enum.KeyCode.X or k == Enum.KeyCode.Escape or k == Enum.KeyCode.ButtonB) then
		stop()
	end
end)

RunService.RenderStepped:Connect(function()
	refresh()
	if not Ui.state.flagging or Ui.input() ~= "Mouse" then
		if marker then
			marker:Destroy()
			marker = nil
		end
		return
	end
	local at = UserInputService:GetMouseLocation() - game:GetService("GuiService"):GetGuiInset()
	local pos = groundAt(at)
	if not pos then
		return
	end
	local m = marker or Ui.rangeRing(3, workspace)
	marker = m
	m:PivotTo(CFrame.new(pos))
	Ui.tintRing(m, if Placement.onRoad(mapInPlay(), pos) then Ui.GOLD else Ui.RED)
end)
