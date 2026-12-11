-- Who is in the match: real players plus Studio-only stand-in bots (m2-spec §15.4).
-- A bot is a Folder with the same attributes a player has (Coins, Earned, Voted, UserId)
-- and a Position attribute in place of a character. All match code reads the roster,
-- never Players:GetPlayers() directly.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Roster = {}
Roster.list = {} :: { Instance }
Roster.onAdded = function(_entry: Instance) end
Roster.onRemoved = function(_entry: Instance) end

local botFolder: Folder? = nil
local nextBotId = 0

function Roster.add(entry: Instance)
	if table.find(Roster.list, entry) then
		return
	end
	table.insert(Roster.list, entry)
	Roster.onAdded(entry)
end

function Roster.remove(entry: Instance)
	local i = table.find(Roster.list, entry)
	if i then
		table.remove(Roster.list, i)
		Roster.onRemoved(entry)
	end
end

function Roster.has(entry: any): boolean
	return typeof(entry) == "Instance" and table.find(Roster.list, entry) ~= nil
end

function Roster.count(): number
	return #Roster.list
end

function Roster.isBot(entry: Instance): boolean
	return not entry:IsA("Player")
end

function Roster.userId(entry: Instance): number
	if entry:IsA("Player") then
		return entry.UserId
	end
	return entry:GetAttribute("UserId") or 0
end

function Roster.name(entry: Instance): string
	if entry:IsA("Player") then
		return entry.DisplayName
	end
	return entry.Name
end

-- Where the entry stands (root part for players, Position attribute for bots).
function Roster.position(entry: Instance): Vector3?
	if entry:IsA("Player") then
		local char = entry.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and hum and hum.Health > 0 then
			return root.Position
		end
		return nil
	end
	return entry:GetAttribute("Position")
end

-- Players only (for remotes that go to clients).
function Roster.players(): { Player }
	local out = {}
	for _, e in Roster.list do
		if e:IsA("Player") then
			table.insert(out, e :: Player)
		end
	end
	return out
end

-- Studio only: a stand-in player. Returns nil outside Studio.
function Roster.addBot(name: string?): Instance?
	if not RunService:IsStudio() then
		return nil
	end
	if not botFolder then
		local f = Instance.new("Folder")
		f.Name = "Bots"
		f.Parent = ServerStorage
		botFolder = f
	end
	nextBotId += 1
	local bot = Instance.new("Folder")
	bot.Name = name or `Bot{nextBotId}`
	bot:SetAttribute("UserId", -nextBotId)
	bot:SetAttribute("Position", Vector3.new(0, -1000, 0))
	bot.Parent = botFolder
	Roster.add(bot)
	return bot
end

function Roster.removeBot(bot: Instance)
	if Roster.isBot(bot) then
		Roster.remove(bot)
		bot:Destroy()
	end
end

function Roster.start()
	for _, p in Players:GetPlayers() do
		Roster.add(p)
	end
	Players.PlayerAdded:Connect(Roster.add)
	Players.PlayerRemoving:Connect(Roster.remove)
end

return Roster
