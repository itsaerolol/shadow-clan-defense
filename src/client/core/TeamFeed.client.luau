-- The team feed (m7-spec 11): up to 3 lines at the top left that fade after 6 s. A boost line that
-- is not yours carries THANKS. The same script serves the match and the lobby. Toggle: Team feed.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Core = script.Parent
local Ui = require(Core.Ui)
local Prefs = require(Core.Prefs)
local Feed = require(ReplicatedStorage.Shared.Feed)
local Strings = require(ReplicatedStorage.Shared.Strings)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local names: { [number]: string } = {}
local function nameOf(userId: number): string
	local p = Players:GetPlayerByUserId(userId)
	if p then
		names[userId] = p.DisplayName
	end
	return names[userId] or "A teammate"
end
local function remember(p: Player)
	names[p.UserId] = p.DisplayName
end
Players.PlayerAdded:Connect(remember)
for _, p in Players:GetPlayers() do
	remember(p)
end

-- Match: under the Roblox bar. Lobby: under the clan plate.
local columns: { [string]: Frame } = {}
local function column(): Frame
	local scene = if player:GetAttribute("Scene") == "Lobby" then "Lobby" else "Match"
	local c = columns[scene]
	if not c then
		c = Ui.new("Frame", {
			Name = "TeamFeed",
			Size = UDim2.fromOffset(440, 160),
			Position = UDim2.fromOffset(12, if scene == "Lobby" then 108 else 8),
			BackgroundTransparency = 1,
			Parent = Ui.layer("Hud", scene),
		})
		Ui.new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = c })
		columns[scene] = c
	end
	return c
end

local function fade(row: CanvasGroup)
	if not row.Parent then
		return
	end
	local t = TweenService:Create(row, TweenInfo.new(0.4), { GroupTransparency = 1 })
	t.Completed:Connect(function()
		row:Destroy()
	end)
	t:Play()
end

local order = 0
local function add(line: any)
	if Prefs.get("feed") == false then
		return
	end
	local text = Feed.text(line, nameOf)
	if not text then
		return
	end
	local parent = column()
	local thankable = line.thanks == true and line.userId ~= player.UserId
	order += 1
	local row = Ui.new("CanvasGroup", { Name = line.kind, Size = UDim2.new(1, 0, 0, if thankable then 56 else 28), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.35, LayoutOrder = order, Parent = parent })
	Ui.corner(row, 8)
	Ui.text(row, { Name = "Line", Text = text, TextSize = 15, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, if thankable then -120 else -20, 1, 0) })
	if thankable then
		-- 56 du tall: 44 px at the lowest compact scale.
		local b = Ui.button(row, Strings["feed.thanksButton"], Ui.LIME, Color3.fromRGB(60, 160, 20), { Name = "Thanks", Size = UDim2.fromOffset(100, 56), AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), TextSize = 18 })
		b.Activated:Connect(function()
			b.Visible = false
			local ok, done, _code, why = pcall(function()
				return remotes:WaitForChild("FeedThanks"):InvokeServer(line.seq)
			end)
			if ok and not done and why then
				Ui.toast(why, "info")
			end
		end)
	end
	local rows = {}
	for _, c in parent:GetChildren() do
		if c:IsA("CanvasGroup") then
			table.insert(rows, c)
		end
	end
	table.sort(rows, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for i = 1, #rows - Feed.SHOWN do
		rows[i]:Destroy()
	end
	task.delay(Feed.LIFE, fade, row)
end

remotes:WaitForChild("TeamFeed").OnClientEvent:Connect(add)
