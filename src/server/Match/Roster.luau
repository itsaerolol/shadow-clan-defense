-- Who is in the match: real players plus Studio-only stand-in bots (m2-spec §15.4).
-- A bot is a Folder with the same attributes a player has (Coins, Earned, Voted, UserId)
-- and a Position attribute in place of a character. All match code reads the roster,
-- never Players:GetPlayers() directly.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local Roster = {}
Roster.list = {} :: { Instance }
Roster.FULL_TEXT = "This match is full. Try another server."
Roster.onAdded = function(_entry: Instance) end
Roster.onRemoved = function(_entry: Instance) end

local botFolder: Folder? = nil
local nextBotId = 0

-- Adds a player or bot. A match holds at most Config.MAX_TEAM; a player past that is
-- kicked with a plain message, a bot is refused. Returns true when the entry is in.
function Roster.add(entry: Instance): boolean
	if table.find(Roster.list, entry) then
		return true
	end
	if entry:GetAttribute("Refused") then
		return false -- an arrival the ticket checks sent back (review M5)
	end
	if #Roster.list >= Config.MAX_TEAM then
		if entry:IsA("Player") then
			entry:Kick(Roster.FULL_TEXT)
		end
		return false
	end
	table.insert(Roster.list, entry)
	Roster.onAdded(entry)
	return true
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
	if #Roster.list >= Config.MAX_TEAM then
		return nil
	end
	nextBotId += 1
	local bot = Instance.new("Folder")
	bot.Name = name or `Bot{nextBotId}`
	-- Below -1000 so bot ids never match Studio test players (UserIds -1, -2, ...).
	bot:SetAttribute("UserId", -1000 - nextBotId)
	bot:SetAttribute("Position", Vector3.new(0, -1000, 0))
	bot.Parent = botFolder
	Roster.add(bot)
	return bot
end

-- Studio only: the bot leaves and comes back as a new instance with the same UserId,
-- as a player who rejoins. Returns the new bot.
function Roster.rejoinBot(bot: Instance): Instance?
	if not RunService:IsStudio() or not Roster.isBot(bot) then
		return nil
	end
	Roster.remove(bot)
	local again = Instance.new("Folder")
	again.Name = bot.Name
	again:SetAttribute("UserId", bot:GetAttribute("UserId"))
	again:SetAttribute("Position", bot:GetAttribute("Position"))
	again.Parent = bot.Parent
	bot:Destroy()
	Roster.add(again)
	return again
end

function Roster.removeBot(bot: Instance)
	if Roster.isBot(bot) then
		Roster.remove(bot)
		bot:Destroy()
	end
end

-- Players are in the match while their Scene is "Match" (m4-spec 3.4). In the Match build that
-- is always; in Dev a player moves between the lobby and the match with no rejoin.
function Roster.start()
	local Scene = require(script.Parent.Parent.Core.Scene)
	local function follow(p: Player)
		if Scene.get(p) == "Match" then
			Roster.add(p)
		else
			Roster.remove(p)
		end
	end
	local function watch(p: Player)
		p:GetAttributeChangedSignal("Scene"):Connect(function()
			if p.Parent then
				follow(p)
			end
		end)
		follow(p)
	end
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(Roster.remove)
end

return Roster
