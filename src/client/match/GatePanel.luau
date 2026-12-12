-- The panel over a tapped gate (v1 grill Q3): name and level, HP, one big Fortify or Repair
-- button with its price, and what that gives. Same sheet, fade and close seal as the ninja
-- panel. Deploy owns input: it asks `pick` which gate is under a tap, then opens or closes.
-- The server decides everything (Match/GateRequests); this only reads gate attributes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Ui = require(script.Parent.Parent.Core.Ui)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local camera = workspace.CurrentCamera

-- One size for every screen: 260 x 156 du fits 667 x 375 with room to spare.
local W, H = 260, 156
local OVER_WALL = 7.5 -- studs: the panel's foot sits where the HP bar hangs (Gates.client)

local GatePanel = {}

local current: Model? = nil
local conns: { RBXScriptConnection } = {}

local function coins(): number
	return player:GetAttribute("Coins") or 0
end

local function gates(): { Instance }
	local match = workspace:FindFirstChild("Match")
	local folder = match and match:FindFirstChild("Gates")
	return if folder then folder:GetChildren() else {}
end

local function wallOf(model: Instance): BasePart?
	local standing = model:FindFirstChild("Standing")
	return standing and standing:FindFirstChild("Wall") :: BasePart?
end

-- The tap target: an unseen box round the whole gate, made on this client the first time.
local function tapBox(model: Instance): BasePart?
	local box = model:FindFirstChild("TapBox") :: BasePart?
	if box then
		return box
	end
	local wall = wallOf(model)
	if not wall or not model:GetAttribute("GateId") then
		return nil
	end
	local ground = workspace:GetAttribute("GroundY") or 0
	local height = wall.Position.Y - ground + 3
	local b = Instance.new("Part")
	b.Name = "TapBox"
	b.Anchored = true
	b.CanCollide = false
	b.CanTouch = false
	b.CastShadow = false
	b.Transparency = 1
	b.Size = Vector3.new(wall.Size.X, height, 5)
	b.CFrame = wall.CFrame.Rotation + Vector3.new(wall.Position.X, ground + height / 2, wall.Position.Z)
	b.Parent = model
	return b
end

-- The gate under a screen point. exact true: the tap is on the gate itself. false: it is inside the
-- smallest target of a gate that draws small (a unit near the tap wins over that). nil: no gate.
function GatePanel.pick(screen: Vector2): (Model?, boolean)
	local boxes = {}
	for _, m in gates() do
		local b = tapBox(m)
		if b then
			table.insert(boxes, b)
		end
	end
	if #boxes == 0 then
		return nil, false
	end
	local ray = camera:ScreenPointToRay(screen.X, screen.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = boxes
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 600, params)
	if hit then
		return hit.Instance.Parent :: Model, true
	end
	local half = Config.UI.gateTapMin / 2
	local best: Model?, bestD = nil, math.huge
	for _, b in boxes do
		local sp = camera:WorldToScreenPoint(b.Position)
		local dx, dy = math.abs(sp.X - screen.X), math.abs(sp.Y - screen.Y)
		if sp.Z > 0 and dx <= half and dy <= half and dx + dy < bestD then
			best, bestD = b.Parent :: Model, dx + dy
		end
	end
	return best, false
end

-- ── The panel ──────────────────────────────────────────────────────────────
local holder = Ui.new("Frame", {
	Name = "GatePanel",
	Size = UDim2.fromOffset(W, H),
	AnchorPoint = Vector2.new(0.5, 1),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = Ui.layer("Panels", "Match"),
})
local sheet = Ui.sheet(holder, { Name = "Sheet", Size = UDim2.fromScale(1, 1) })
local title = Ui.text(sheet, { Name = "Title", Font = Ui.DISPLAY, TextSize = 19, Size = UDim2.fromOffset(W - 56, 24), Position = UDim2.fromOffset(12, 8), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
local hpLine = Ui.text(sheet, { Name = "Hp", TextSize = 15, Size = UDim2.fromOffset(W - 56, 18), Position = UDim2.fromOffset(12, 32), TextXAlignment = Enum.TextXAlignment.Left })
local buy = Ui.button(sheet, "", Ui.LIME, Color3.fromRGB(60, 160, 20), { Name = "Buy", Size = UDim2.fromOffset(W - 24, 56), Position = UDim2.fromOffset(12, 58), TextSize = 22 })
local info = Ui.text(sheet, { Name = "Next", TextSize = 14, TextColor3 = Color3.fromRGB(190, 190, 200), Size = UDim2.fromOffset(W - 16, 32), Position = UDim2.fromOffset(8, 118), TextWrapped = true })
local close = Ui.closeSeal(holder)
close.Position = UDim2.fromOffset(W - 22, 22)

local function levels(): number
	local id = workspace:GetAttribute("MapId")
	return Maps.data(if Maps.row(id) then id else Maps.first).gate.levels
end

-- What the button does now: kind and price for the request, its label, and the line under it.
local function action(model: Model): (string, number, string, string, boolean)
	local hp, max = model:GetAttribute("Hp") or 0, model:GetAttribute("Max") or 0
	local level = model:GetAttribute("Level") or 0
	if model:GetAttribute("Broken") then
		local price = model:GetAttribute("RebuildPrice") or 0
		return "Rebuild", price, Strings["gate.repair"]:format(price), Strings["gate.nextRebuild"]:format(max), false
	end
	local price = model:GetAttribute("Price") or 0
	local top = model:GetAttribute("Repair") == true
	local full = hp >= max
	if top then
		if full then
			return "Fortify", price, Strings["gate.max"], Strings["gate.nextNone"], true
		end
		return "Fortify", price, Strings["gate.repair"]:format(price), Strings["gate.nextRepair"], false
	end
	local label = (if full then Strings["gate.fortify"] else Strings["gate.repair"]):format(price)
	return "Fortify", price, label, Strings["gate.next"]:format(level + 1, model:GetAttribute("NextMax") or max), false
end

local function refresh()
	local model = current
	if not model then
		return
	end
	local broken = model:GetAttribute("Broken") == true
	title.Text = Strings["gate.title"]:format(model:GetAttribute("GateName") or "Gate", model:GetAttribute("Level") or 0, levels())
	hpLine.Text = if broken then Strings["gate.broken"] else Strings["gate.hp"]:format(math.ceil(model:GetAttribute("Hp") or 0), model:GetAttribute("Max") or 0)
	hpLine.TextColor3 = if broken then Ui.RED else Ui.WHITE
	local _, price, label, line, maxed = action(model)
	buy.Text = label
	info.Text = line
	local good = not maxed and coins() >= price
	if good then
		Ui.setButtonColors(buy, Ui.LIME, Color3.fromRGB(60, 160, 20))
	else
		Ui.setButtonColors(buy, Color3.fromRGB(150, 150, 156), Color3.fromRGB(96, 96, 104))
	end
end

-- Keeps the panel over its gate and on screen, clear of the top bar and the hotbar.
local function follow()
	local model = current
	local wall = model and wallOf(model)
	if not wall then
		return
	end
	local sp = camera:WorldToScreenPoint(wall.Position + Vector3.new(0, OVER_WALL, 0))
	holder.Visible = sp.Z > 0
	local root = holder.Parent :: GuiObject
	local k = Ui.scale()
	local w, h = root.AbsoluteSize.X / k, root.AbsoluteSize.Y / k
	local x = (sp.X - root.AbsolutePosition.X) / k
	local y = (sp.Y - root.AbsolutePosition.Y) / k - 20
	x = math.max(W / 2 + 8, math.min(w - W / 2 - 30, x))
	y = math.max(H + 34, math.min(h - 108, y))
	holder.Position = UDim2.fromOffset(x, y)
end
RunService.RenderStepped:Connect(follow)

function GatePanel.current(): Model?
	return current
end

function GatePanel.close()
	if not current then
		return
	end
	current = nil
	for _, c in conns do
		c:Disconnect()
	end
	table.clear(conns)
	holder.Visible = false
	Ui.setState("panel", false)
	Ui.audio.play("panelClose")
end

function GatePanel.open(model: Model)
	if current == model then
		return
	end
	GatePanel.close()
	current = model
	Ui.setState("panel", true)
	Ui.audio.play("panelOpen")
	table.insert(conns, model.AttributeChanged:Connect(refresh))
	table.insert(conns, model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(workspace) then
			GatePanel.close()
		end
	end))
	refresh()
	follow()
	Ui.fadeIn(sheet)
end

-- A tap on the panel itself must not fall through to the world behind it.
function GatePanel.covers(screen: Vector2): boolean
	if not (current and holder.Visible) then
		return false
	end
	local p, s = holder.AbsolutePosition, holder.AbsoluteSize
	local pad = 8 * Ui.scale()
	return screen.X >= p.X - pad and screen.X <= p.X + s.X + pad and screen.Y >= p.Y - pad and screen.Y <= p.Y + s.Y + pad
end

local busy = false -- one request at a time (a double tap sends one)
function GatePanel.buy()
	local model = current
	if not model or busy then
		return
	end
	local kind, price, _, _, maxed = action(model)
	if maxed then
		return
	end
	busy = true
	local ok, reason = remotes.GateAct:InvokeServer(model:GetAttribute("GateId"), kind, price)
	busy = false
	if not ok and reason then
		Ui.toast(reason)
	end
end

buy.Activated:Connect(GatePanel.buy)
close.Activated:Connect(GatePanel.close)
player:GetAttributeChangedSignal("Coins"):Connect(refresh)

-- Studio checks: what the panel reads and how big its targets draw.
function GatePanel.debug(): any
	local model = current
	if not model then
		return { open = false }
	end
	local box = tapBox(model)
	local onScreen = box and camera:WorldToScreenPoint(box.Position)
	return {
		open = model:GetAttribute("GateId"),
		visible = holder.Visible,
		title = title.Text,
		hp = hpLine.Text,
		button = buy.Text,
		line = info.Text,
		panel = { holder.AbsolutePosition.X, holder.AbsolutePosition.Y, holder.AbsoluteSize.X, holder.AbsoluteSize.Y },
		buttonPx = { buy.AbsoluteSize.X, buy.AbsoluteSize.Y },
		closePx = { close.AbsoluteSize.X, close.AbsoluteSize.Y },
		gateAt = onScreen and { onScreen.X, onScreen.Y } or nil,
	}
end

return GatePanel
