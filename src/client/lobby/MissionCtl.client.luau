-- Mission screen controller (m4-spec 4.4, 5; ui-system 4.13). Builds the screen on the Lobby
-- scene layers; it opens on PartyState and closes when the party is gone.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Core = script.Parent.Parent.Core
local Ui = require(Core.Ui)
local ProfileView = require(Core.ProfileView)
local UIFolder = script.Parent.Parent.Parent:WaitForChild("UI")
local Mission = require(UIFolder:WaitForChild("panels"):WaitForChild("Mission"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local m = Mission.build(Ui, ProfileView, remotes, "Lobby")
Ui.panels = Ui.panels or {}
Ui.panels.mission = m -- DEPLOY opens a re-formed party's screen (m4-spec 9.5)

-- Studio only: press the screen's buttons through the same handlers, and read it back.
if RunService:IsStudio() then
	local dev = Instance.new("BindableFunction")
	dev.Name = "DevMission"
	dev.OnInvoke = function(op: string, a: any, b: any)
		if op == "state" then
			local texts = {}
			for _, d in m.sheet:GetDescendants() do
				if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" and d.Visible then
					table.insert(texts, d.Name .. "=" .. d.Text)
				end
			end
			return { open = m.open, visible = m.sheet.Visible and Ui.panelOpen(m.sheet), reason = m.reason, party = m.state and m.state.state, card = m.card.Visible and Ui.panelOpen(m.card), texts = texts }
		elseif op == "pixels" then
			-- Smallest side in px of every button on the screen, the invite sheet and card, with
			-- the panels laid out for a ("WxH") under touch (review M8, R5).
			local Layout = require(UIFolder:WaitForChild("Layout"))
			local w, h = string.match(a, "(%d+)x(%d+)")
			local v = Vector2.new(tonumber(w) :: number, tonumber(h) :: number)
			Layout.forceInput("Touch")
			Layout.forceViewport(v)
			task.wait()
			local s = Layout.scale()
			local compact = Ui.compact()
			local worst, name = math.huge, ""
			for _, root in { m.sheet, m.inviteSheet, m.card } do
				for _, d in root:GetDescendants() do
					if d:IsA("GuiButton") and d.Size.X.Scale == 0 and d.Size.Y.Scale == 0 then
						local px = math.min(d.Size.X.Offset, d.Size.Y.Offset) * s
						if px < worst then
							worst, name = px, d:GetFullName():match("[^.]+%.[^.]+$") or d.Name
						end
					end
				end
			end
			Layout.forceViewport(nil)
			Layout.forceInput(nil)
			return { scale = s, worst = worst, name = name, compact = compact }
		elseif op == "foes" then
			-- The drawn enemy list against the wave files, map by map (playtest G6). The expected
			-- set is read here from the raw waves, not through Maps.roster.
			local Shared = ReplicatedStorage.Shared
			local Maps = require(Shared.Maps)
			local Elements = require(Shared.Elements)
			local out = { pass = true, maps = {} }
			for _, map in Maps.list do
				local want, boss = {}, {}
				for _, wave in require(Shared.waves[map.id]) do
					for _, group in wave.groups do
						local key = if group.type == "boss" then group.boss else group.type
						want[key] = want[key] or {}
						want[key][group.element] = true
						boss[key] = group.type == "boss"
					end
				end
				m.renderFoes(map.id)
				local bad, seen, rows = {}, {}, 0
				for _, row in m.foesList:GetChildren() do
					if not row:IsA("Frame") then
						continue
					end
					rows += 1
					local key = row.Name
					seen[key] = true
					if not want[key] then
						table.insert(bad, `{key} is not in the waves`)
						continue
					end
					if row:GetAttribute("Boss") ~= boss[key] or (row:FindFirstChild("Tag") ~= nil) ~= boss[key] then
						table.insert(bad, `{key} boss mark`)
					end
					local chips = {}
					for _, c in row:GetChildren() do
						local e = c:GetAttribute("Element")
						if e then
							chips[e] = true
							local weak = c:GetAttribute("Weak")
							if not want[key][e] then
								table.insert(bad, `{key} shows {e}, never sent`)
							end
							if Elements.matchup(weak, e) ~= "strong" or not c.WeakDisc:FindFirstChild(weak .. "Mark") then
								table.insert(bad, `{key} {e} weak to {weak}`)
							end
							if not c.ElementDisc:FindFirstChild(e .. "Mark") then
								table.insert(bad, `{key} {e} icon`)
							end
						end
					end
					for e in want[key] do
						if not chips[e] then
							table.insert(bad, `{key} lacks {e}`)
						end
					end
				end
				for key in want do
					if not seen[key] then
						table.insert(bad, `{key} missing`)
					end
				end
				out.maps[map.id] = { rows = rows, bad = bad }
				out.pass = out.pass and #bad == 0
			end
			m.renderFoes(if m.state then m.state.map else Maps.first)
			if m.state then
				m.render()
			end
			return out
		elseif op == "press" then
			local fn = m.actions[a]
			assert(fn, `no action {a}`)
			return fn(b)
		end
		return nil
	end
	dev.Parent = script
end
