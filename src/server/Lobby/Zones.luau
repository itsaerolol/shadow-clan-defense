-- The Mission Gate trigger (m4-spec 4.3, 4.4): every 0.2 s the server checks which lobby
-- characters have their root inside a ring. No Touched events. After 0.6 s inside, the player
-- joins or leads that gate's party. A refusal is said once, until they step out.
-- Players get `Zone` (gate id while dwelling) and `ZoneRefused` (a count) for the client pill.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local L = require(ReplicatedStorage.Shared.LobbyData)
local Core = script.Parent.Parent.Core
local Services = require(Core.Services)
local Remotes = require(Core.Remotes)
local Guard = require(Core.Guard)
local Party = require(script.Parent.Party)

local Clock = Services.Clock
local Toast = Remotes.event("Toast")

local Zones = {}
local dwell = {} :: { [Player]: { gate: string, since: number, refused: boolean } }

local function gateParty(gateId: string): any
	for _, party in Party.list do
		if party.gate == gateId then
			return party
		end
	end
	return nil
end

-- Step 3 of 4.4, also used by `bot gate`. Returns ok, code.
function Zones.enter(e: Instance, gateId: string): (boolean, string?)
	if not Guard.ready(e) then
		return false, "NO_PROFILE"
	end
	if Party.of(e) then
		return false, "IN_PARTY"
	end
	local party = gateParty(gateId)
	if not party then
		Party.create(e, gateId)
		return true, nil
	end
	return Party.join(party, e)
end

local function gateAt(pos: Vector3): string?
	for _, g in L.GATES do
		if L.inRing(g, pos) then
			return g.id
		end
	end
	return nil
end

function Zones.step()
	local now = Clock.now() -- whole seconds: cooldowns
	local t = Clock.clock() -- fractional: the 0.6 s dwell (os.time would round it to 0 or 1 s)
	for _, p in Players:GetPlayers() do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local here = nil
		if root and p:GetAttribute("Scene") == "Lobby" and not Party.of(p) and now >= (Party.cooldown[p.UserId] or 0) then
			here = gateAt(root.Position)
		end
		local d = dwell[p]
		if not here then
			if d then
				dwell[p] = nil
				p:SetAttribute("Zone", nil)
			end
		elseif not d or d.gate ~= here then
			dwell[p] = { gate = here, since = t, refused = false }
			p:SetAttribute("Zone", here)
		elseif not d.refused and t - d.since >= L.ZONE_DWELL then
			local ok, code = Zones.enter(p, here)
			if ok then
				dwell[p] = nil
				p:SetAttribute("Zone", nil)
			else
				d.refused = true
				p:SetAttribute("ZoneRefused", (p:GetAttribute("ZoneRefused") or 0) + 1)
				Toast:FireClient(p, "error", Guard.TEXT[code or ""] or "Can't join")
			end
		end
	end
	Party.tick()
end

function Zones.start()
	Players.PlayerRemoving:Connect(function(p)
		dwell[p] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(L.ZONE_TICK)
			local ok, err = pcall(Zones.step)
			if not ok then
				warn(`[zones] {err}`)
			end
		end
	end)
end

return Zones
