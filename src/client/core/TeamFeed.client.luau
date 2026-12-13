-- The team feed (m7-spec 11): up to 3 lines at the top left that fade after 6 s. A boost line that
-- is not yours carries THANKS. The same script serves the match and the lobby. While the lobby's
-- Mission screen is up, new lines go in its party column instead. Toggle: Team feed.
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

-- The Clan Map's feed corner, while it is on screen (ClanMap.luau makes `Page.Feed`).
local function partyHost(): GuiObject?
	if player:GetAttribute("Scene") ~= "Lobby" then
		return nil
	end
	local sheet = Ui.layer("Panels", "Lobby"):FindFirstChild("ClanMap") :: GuiObject?
	if not sheet or not sheet.Visible or sheet:GetAttribute("Open") ~= true then
		return nil
	end
	local page = sheet:FindFirstChild("Page")
	local feed = page and page:FindFirstChild("Feed") :: GuiObject?
	return if feed and feed.Visible then feed else nil
end

-- Match: under the Roblox bar. Lobby: under the clan plate, or the party column (`narrow`).
local columns: { [string]: Frame } = {}
local function column(): (Frame, boolean)
	local host = partyHost()
	local scene = if player:GetAttribute("Scene") == "Lobby" then "Lobby" else "Match"
	local key = if host then "Party" else scene
	local c = columns[key]
	if not c then
		c = Ui.new("Frame", {
			Name = "TeamFeed",
			Size = if host then UDim2.fromScale(1, 1) else UDim2.fromOffset(440, 160),
			Position = if host then UDim2.new() else UDim2.fromOffset(12, if scene == "Lobby" then 108 else 8),
			BackgroundTransparency = 1,
			Parent = host or Ui.layer("Hud", scene),
		})
		Ui.new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = if host then Enum.VerticalAlignment.Bottom else Enum.VerticalAlignment.Top, Parent = c })
		columns[key] = c
	end
	return c, host ~= nil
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
	local parent, narrow = column()
	local thanksWidth = if narrow then 84 else 100
	local thankable = line.thanks == true and line.userId ~= player.UserId
	order += 1
	local row = Ui.new("CanvasGroup", { Name = line.kind, Size = UDim2.new(1, 0, 0, if thankable then 56 elseif narrow then 34 else 28), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.35, LayoutOrder = order, Parent = parent })
	Ui.corner(row, 8)
	local words = Ui.text(row, { Name = "Line", Text = text, TextSize = 15, TextScaled = true, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, if thankable then -(thanksWidth + (if narrow then 16 else 20)) else -20, 1, 0) })
	Ui.new("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 10, Parent = words })
	if thankable then
		-- 56 du tall: 44 px at the lowest compact scale.
		local b = Ui.button(row, Strings["feed.thanksButton"], Ui.LIME, Color3.fromRGB(60, 160, 20), { Name = "Thanks", Size = UDim2.fromOffset(thanksWidth, 56), AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), TextSize = if narrow then 16 else 18 })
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
