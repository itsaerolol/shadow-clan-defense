-- Lobby name plates (m7-spec 9.5): crest, Clan Level, title and the Patron seal over each head.
-- Read from the player attributes the server sets; nothing here is saved.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ui = require(script.Parent.Ui)
local Cosmetics = require(ReplicatedStorage.Shared.Cosmetics)

local me = Players.LocalPlayer
local WATCH = { "ClanLevel", "LookCrest", "LookTitle", "Patron", "Oaths", "Scene" }

local plates: { [Player]: BillboardGui } = {}

local function draw(p: Player)
	local old = plates[p]
	if old then
		old:Destroy()
		plates[p] = nil
	end
	local head = p.Character and p.Character:FindFirstChild("Head")
	if not head or me:GetAttribute("Scene") ~= "Lobby" or not p:GetAttribute("ClanLevel") then
		return
	end
	local gui = Ui.new("BillboardGui", { Name = "ClanPlate3D", ResetOnSpawn = false, Adornee = head, Size = UDim2.fromOffset(190, 44), StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0), MaxDistance = 60, LightInfluence = 0, Parent = me:WaitForChild("PlayerGui") })
	local crest = Cosmetics.byId[p:GetAttribute("LookCrest") or ""]
	local seal = Ui.new("Frame", { Name = "Crest", Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(4, 6), BackgroundColor3 = Ui.INK, Parent = gui })
	Ui.corner(seal, 16)
	-- Oath rings push the seal in and the text right, so the plate grows with them.
	local pad = Ui.oathRings(seal, p:GetAttribute("Oaths") or 0)
	gui.Size = UDim2.fromOffset(190 + 2 * pad, 44 + 2 * pad)
	seal.Position = UDim2.fromOffset(4 + pad, 6 + pad)
	Ui.stroke(seal, if crest then crest.color else Ui.LINE, 2, true)
	if crest and crest.shape then
		Ui.mark(seal, "Crest_" .. crest.shape, 24, crest.color, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	end
	-- No crest, Oath or Patron yet: no empty disc, and the words sit over the head.
	local bare = not crest and (p:GetAttribute("Oaths") or 0) == 0 and not p:GetAttribute("Patron")
	seal.Visible = not bare
	local left = if bare then 22 else 44 + 2 * pad
	local align = if bare then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	local level = `Clan Lv {p:GetAttribute("ClanLevel")}`
	Ui.text(gui, { Name = "Level", Text = level, TextSize = 16, Position = UDim2.fromOffset(left, 4 + pad), Size = UDim2.fromOffset(146, 18), TextXAlignment = align })
	local title = Cosmetics.byId[p:GetAttribute("LookTitle") or ""]
	Ui.text(gui, { Name = "Title", Text = if title then title.name else "", TextSize = 14, TextColor3 = Ui.GOLD, Position = UDim2.fromOffset(left, 22 + pad), Size = UDim2.fromOffset(146, 18), TextXAlignment = align })
	if p:GetAttribute("Patron") then
		local patron = Ui.hanko(gui, 18, "Star")
		patron.Position = UDim2.fromOffset(24 + pad, 24 + pad)
	end
	plates[p] = gui
end

local function watch(p: Player)
	for _, a in WATCH do
		p:GetAttributeChangedSignal(a):Connect(function()
			draw(p)
		end)
	end
	p.CharacterAdded:Connect(function(character)
		character:WaitForChild("Head", 10)
		draw(p)
	end)
	draw(p)
end

me:GetAttributeChangedSignal("Scene"):Connect(function()
	for _, p in Players:GetPlayers() do
		draw(p)
	end
end)
Players.PlayerAdded:Connect(watch)
Players.PlayerRemoving:Connect(function(p)
	if plates[p] then
		plates[p]:Destroy()
		plates[p] = nil
	end
end)
for _, p in Players:GetPlayers() do
	watch(p)
end
