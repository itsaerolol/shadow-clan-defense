-- When the curtain comes up and goes down (m4-spec 8): T1 on join, T3 and T4 around travel, T6
-- when travel fails. It hides once this scene is ready: the profile is loaded, the character
-- exists, and the lobby HUD is built (lobby) or the match is ready (match). After a travel
-- curtain it waits for the scene to change, unless the server says Curtain(false).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Ui = require(script.Parent.Ui)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Islands = require(ReplicatedStorage.Shared.Islands)
local kit = script.Parent.Parent.Parent:WaitForChild("UI"):WaitForChild("kit")
local Glyph = require(kit:WaitForChild("Glyph"))
local MapNode = require(kit:WaitForChild("MapNode"))

local player = Players.LocalPlayer
local Curtain = Ui.curtain
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local tips = {}
for i = 1, 20 do
	local t = Strings[`tip.{i}`]
	if t then
		table.insert(tips, t)
	end
end
local function tip(): string
	return if #tips > 0 then tips[math.random(1, #tips)] else ""
end
Curtain.strings.still = Strings["curtain.still"] or Curtain.strings.still
Curtain.strings.escape = Strings["curtain.return"] or Curtain.strings.escape

Curtain.adopt()
Curtain.setTip(tip())

-- The node row (clan-map-spec 4): the island's road plate and "Preparing Mossback", or the home
-- mark on the way back to the Clan Map. nil for any other curtain.
local function nodeRow(card: any): Frame?
	if type(card) ~= "table" then
		return nil
	end
	local island = if card.kind == "island" then Islands.get(card.id) else nil
	if not island and card.kind ~= "map" then
		return nil
	end
	local T = Ui.T.color
	local compact = Ui.compact()
	local size = if compact then 48 else 64
	local row = Ui.new("Frame", { Name = "NodeRow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.57), Size = UDim2.fromOffset(900, size), BackgroundTransparency = 1 })
	Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 16), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
	local holder = Ui.new("Frame", { Name = "Holder", Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, LayoutOrder = 1, Parent = row })
	local plate = Ui.new("Frame", { Name = "Plate", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.MAP_SLATE, Parent = holder })
	Ui.corner(plate, if compact then 10 else 14)
	Ui.stroke(plate, T.BRASS, 2, true)
	Ui.new("UIScale", { Parent = plate })
	if island then
		local glyph = Glyph.draw(plate, island.map, size - 12, 3, T.MAP_PAPER)
		glyph.AnchorPoint, glyph.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		if island.twist[1] then
			local seal = MapNode.omenSeal(Ui, plate, island.twist[1], if compact then 18 else 24)
			if seal then
				seal.AnchorPoint, seal.Position, seal.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(1, 0), 4
			end
		end
	else
		Ui.mark(plate, "Gate", math.floor(size * 0.62), T.MAP_PAPER, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }, T.MAP_SLATE)
	end
	Ui.text(row, { Name = "Text", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, size), LayoutOrder = 2, Font = Ui.DISPLAY, TextSize = if compact then 18 else 24, Text = if island then string.format(Strings["curtain.preparing"], island.name) else Strings["curtain.toMap"] })
	return row
end

local fromScene: string? = nil -- set while a travel curtain waits for the scene to change

local function sceneReady(): boolean
	if player:GetAttribute("ProfileReady") ~= true or not player.Character then
		return false
	end
	local scene = player:GetAttribute("Scene")
	if fromScene and scene == fromScene then
		return false
	end
	local pg = player:FindFirstChild("PlayerGui")
	if scene == "Lobby" then
		-- A return to the Clan Map: the curtain stays until the server has sent the map (7.2).
		if player:GetAttribute("MapPending") == true then
			return false
		end
		local hud = pg and pg:FindFirstChild("HudLobby")
		return hud ~= nil and hud:FindFirstChild("ClanPlate", true) ~= nil
	elseif scene == "Match" then
		return workspace:GetAttribute("MatchReady") == true and pg ~= nil and pg:FindFirstChild("HudMatch") ~= nil
	end
	return false
end

task.spawn(function()
	while true do
		if Curtain.isUp() and sceneReady() then
			fromScene = nil
			Curtain.hide()
		end
		task.wait(0.1)
	end
end)

remotes:WaitForChild("Curtain").OnClientEvent:Connect(function(on: boolean, t: string?, card: any?)
	if on then
		fromScene = player:GetAttribute("Scene")
		Curtain.show(t or tip())
		local row = nodeRow(card)
		if row then
			Curtain.setRow(row, Ui.compact())
		end
		-- A real teleport shows this picture instead of Roblox's grey card (R12). Scripts inside
		-- a teleport gui do not run, so it is a still frame of the curtain.
		local still = Curtain.still()
		if still then
			pcall(function()
				game:GetService("TeleportService"):SetTeleportGui(still)
			end)
		end
	else
		-- Travel failed (T6) or was cancelled: down after its minimum, wherever we are.
		fromScene = nil
		task.spawn(Curtain.hide)
	end
end)

Curtain.onEscape = function()
	local esc = remotes:WaitForChild("CurtainEscape", 5)
	if esc then
		(esc :: RemoteEvent):FireServer()
	end
end

-- Studio only: the show and hide log, for T14.
if RunService:IsStudio() then
	local dev = Instance.new("BindableFunction")
	dev.Name = "DevCurtain"
	dev.OnInvoke = function(op: string)
		if op == "log" then
			return { up = Curtain.isUp(), log = Curtain.log }
		elseif op == "show" then
			fromScene = nil
			Curtain.show(tip())
			return true
		end
		return nil
	end
	dev.Parent = script
end
