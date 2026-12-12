-- Ui.curtain (m4-spec 8, ui-system 4.14): adopts the first-frame `Curtain` ScreenGui and shows
-- it for every change of place. Minimum show time 1.2 s so the seal beat lands. After 20 s the
-- tip says "Still travelling..."; after 45 s a RETURN TO HOLD button appears (onEscape).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Curtain = {}
Curtain.MIN = Config.TRAVEL.curtainMin
Curtain.STILL = Config.TRAVEL.curtainStill
Curtain.ESCAPE = Config.TRAVEL.curtainEscape
Curtain.onEscape = nil :: (() -> ())?
Curtain.log = {} :: { any } -- { event, t, shownFor? } for T14
Curtain.strings = { still = "Still travelling...", escape = "RETURN TO HOLD" }

local gui: ScreenGui? = nil
local parts: any = {}
local token = 0
local hiding = false

local function find(name: string): any
	return gui and gui:FindFirstChild(name, true)
end

function Curtain.adopt(): ScreenGui?
	if gui then
		return gui
	end
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = pg:WaitForChild("Curtain", 10) :: ScreenGui?
	if not gui then
		return nil
	end
	parts = { root = find("Root"), title = find("Title"), sub = find("Sub"), seal = find("Seal"), enso = find("Enso"), tip = find("Tip") }
	-- The escape button lives in the kit (the first-frame script does not need it).
	local esc = Instance.new("TextButton")
	esc.Name = "Escape"
	esc.AnchorPoint = Vector2.new(0.5, 0.5)
	esc.Position = UDim2.new(0.5, 0, 0, 660)
	esc.Size = UDim2.fromOffset(260, 56)
	esc.BackgroundColor3 = Color3.fromRGB(62, 68, 88)
	esc.Font = Enum.Font.LuckiestGuy
	esc.TextSize = 22
	esc.TextColor3 = Color3.new(1, 1, 1)
	esc.Text = Curtain.strings.escape
	esc.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = esc
	esc.Parent = find("Stage")
	esc.Activated:Connect(function()
		esc.Visible = false
		if Curtain.onEscape then
			Curtain.onEscape()
		end
	end)
	parts.escape = esc
	table.insert(Curtain.log, { event = "show", t = gui:GetAttribute("ShownAt") or os.clock(), first = true })
	Curtain._watch(token)
	return gui
end

function Curtain.isUp(): boolean
	return gui ~= nil and gui.Enabled and gui:GetAttribute("Up") == true
end

function Curtain.setTip(t: string)
	if parts.tip then
		parts.tip.Text = t
	end
end

-- Long-wait text and escape for the curtain shown at `tk`.
function Curtain._watch(tk: number)
	local shownAt = gui and gui:GetAttribute("ShownAt") or os.clock()
	task.spawn(function()
		while tk == token and Curtain.isUp() do
			local up = os.clock() - shownAt
			if up >= Curtain.STILL and parts.tip then
				parts.tip.Text = Curtain.strings.still
			end
			if up >= Curtain.ESCAPE and parts.escape then
				parts.escape.Visible = true
			end
			task.wait(0.5)
		end
	end)
end

-- Show (again). The beat replays: title, seal slam at +1.0 s, enso and tip.
function Curtain.show(tip: string?)
	if not Curtain.adopt() or not gui then
		return
	end
	token += 1
	hiding = false
	local tk = token
	local now = os.clock()
	gui:SetAttribute("ShownAt", now)
	gui:SetAttribute("Up", true)
	gui.Enabled = true
	parts.root.GroupTransparency = 0
	parts.escape.Visible = false
	if tip then
		Curtain.setTip(tip)
	end
	parts.seal.Visible = false
	parts.enso.Visible = false
	parts.tip.Visible = false
	table.insert(Curtain.log, { event = "show", t = now })
	task.delay(1.0, function()
		if tk ~= token then
			return
		end
		parts.seal.Visible = true
		parts.enso.Visible = true
		parts.tip.Visible = true
		gui:SetAttribute("SealAt", os.clock())
	end)
	Curtain._watch(tk)
end

-- Hide once it has been up at least MIN seconds. Fades 0.25 s.
function Curtain.hide()
	if not gui or not Curtain.isUp() or hiding then
		return
	end
	hiding = true
	local tk = token
	local shownAt = gui:GetAttribute("ShownAt") or 0
	local wait = Curtain.MIN - (os.clock() - shownAt)
	if wait > 0 then
		task.wait(wait)
	end
	if tk ~= token then
		return
	end
	local g = gui :: ScreenGui
	TweenService:Create(parts.root, TweenInfo.new(0.25), { GroupTransparency = 1 }):Play()
	task.wait(0.25)
	if tk ~= token then
		return
	end
	g:SetAttribute("Up", false)
	g.Enabled = false
	hiding = false
	table.insert(Curtain.log, { event = "hide", t = os.clock(), shownFor = os.clock() - shownAt, sealed = g:GetAttribute("SealAt") ~= nil and g:GetAttribute("SealAt") >= shownAt })
end

return Curtain
