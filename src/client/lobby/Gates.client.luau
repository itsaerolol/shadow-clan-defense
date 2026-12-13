-- Mission Gate looks (m4-spec 4.3): every client colours the ring and writes the banner's second
-- line from the gate model's attributes. State is never colour alone: the banner always says it.
-- Pulses run on Heartbeat; Reduce Motion holds the colour still.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Ui = require(script.Parent.Parent.Core.Ui)
local Scene = require(script.Parent.Parent.Core.Scene)
local Strings = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Strings"))

local T = Ui.T.color
local JADE = Color3.fromRGB(70, 200, 150)
local looks = {
	Empty = { color = T.PAPER, pulse = 0 },
	Forming = { color = JADE, pulse = 1.2 },
	Friends = { color = T.STEEL, pulse = 0 },
	Full = { color = T.STEEL, pulse = 0 },
	Departing = { color = T.GOLD, pulse = 0.4 },
}

local gates = {} -- { model, arcs, line2, look }

local function line2(m: Model): string
	local state = m:GetAttribute("State") or "Empty"
	local count, max = m:GetAttribute("Count") or 0, m:GetAttribute("Max") or 4
	local leader = m:GetAttribute("LeaderName") or ""
	if state == "Empty" then
		return if m:GetAttribute("Endless") then Strings["endless.gateHint"] else "Step in to lead a mission"
	elseif state == "Full" then
		return `Full  {count}/{max}`
	elseif state == "Departing" then
		return "Departing"
	elseif m:GetAttribute("Privacy") == "Friends" then
		return `{leader}'s party  {count}/{max}  friends only`
	end
	return `{leader}'s party  {count}/{max}  {m:GetAttribute("Difficulty") or "Normal"}`
end

local function refresh(g)
	local m = g.model
	local state = m:GetAttribute("State") or "Empty"
	local key = if state == "Forming" and m:GetAttribute("Privacy") == "Friends" then "Friends" else state
	g.look = looks[key] or looks.Empty
	g.line2.Text = line2(m)
	g.lock.Visible = key == "Friends"
	m:SetAttribute("Look", key) -- read back by checks
	for _, a in g.arcs do
		a.Color = g.look.color
	end
end

local function hook(m: Model)
	local board = m:WaitForChild("Banner"):WaitForChild("Board") :: BillboardGui
	local g = { model = m, arcs = {}, line2 = board:WaitForChild("Line2") :: TextLabel, look = looks.Empty }
	-- Lock mark for friends only: a small steel padlock drawn from two frames.
	local lock = Instance.new("Frame")
	lock.Name = "Lock"
	lock.Size = UDim2.fromOffset(16, 12)
	lock.Position = UDim2.new(0.5, -8, 0, -16)
	lock.BackgroundColor3 = T.STEEL
	lock.Visible = false
	lock.Parent = board
	local shackle = Instance.new("Frame")
	shackle.Size = UDim2.fromOffset(10, 8)
	shackle.Position = UDim2.fromOffset(3, -7)
	shackle.BackgroundTransparency = 1
	shackle.Parent = lock
	local st = Instance.new("UIStroke")
	st.Thickness = 2
	st.Color = T.STEEL
	st.Parent = shackle
	g.lock = lock
	for _, d in m:GetChildren() do
		if d:IsA("BasePart") and d:GetAttribute("Ring") then
			table.insert(g.arcs, d)
		end
	end
	for _, a in { "State", "Count", "Max", "Privacy", "LeaderName", "Difficulty", "MapName" } do
		m:GetAttributeChangedSignal(a):Connect(function()
			refresh(g)
		end)
	end
	refresh(g)
	table.insert(gates, g)
end

local function start()
	local f = workspace:WaitForChild("Lobby", 30)
	if not f then
		return
	end
	for _, id in { "A", "B", "C", "E" } do
		local m = f:WaitForChild("Gate" .. id, 10)
		if m and not table.find(gates, m) then
			hook(m :: Model)
		end
	end
end

local started = false
Scene.when("Lobby", function()
	if not started then
		started = true
		start()
	end
end)

RunService.Heartbeat:Connect(function()
	if #gates == 0 or Players.LocalPlayer:GetAttribute("Scene") ~= "Lobby" then
		return
	end
	local t = os.clock()
	for _, g in gates do
		local p = g.look.pulse
		if p > 0 and not Ui.reducedMotion() then
			local k = 0.5 + 0.5 * math.sin(t * 2 * math.pi / p)
			local c = g.look.color:Lerp(Color3.new(1, 1, 1), 0.35 * k)
			for _, a in g.arcs do
				a.Color = c
			end
		end
	end
end)
