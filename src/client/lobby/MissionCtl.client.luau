-- Clan Map controller (clan-map-spec 3; m4-spec 5). Builds the map on the Lobby scene layers; it
-- opens on PartyState and closes when the party is gone.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Core = script.Parent.Parent.Core
local Ui = require(Core.Ui)
local ProfileView = require(Core.ProfileView)
local UIFolder = script.Parent.Parent.Parent:WaitForChild("UI")
local ClanMap = require(UIFolder:WaitForChild("panels"):WaitForChild("ClanMap"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local m = ClanMap.build(Ui, ProfileView, remotes, "Lobby")
Ui.panels = Ui.panels or {}
Ui.panels.mission = m -- DEPLOY shows the map again (CM-5)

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
			local nodes, count = {}, 0
			for id, n in m.missionRows do
				count += 1
				nodes[id] = { state = m.stateOf(id), picked = n.picked == true, stamp = n.stamp.Visible, new = n.newTag.Visible }
			end
			return { open = m.open, visible = m.sheet.Visible and Ui.panelOpen(m.sheet), reason = m.reason, party = m.state and m.state.state, island = m.state and m.state.island, card = m.card.Visible and Ui.panelOpen(m.card), koban = m.koban.pill.Text, nodes = nodes, nodeCount = count, texts = texts }
		elseif op == "bounds" or op == "nodes" then
			-- Laid out for a ("WxH") under touch when given: what lies outside the screen, and each
			-- node cell's rectangle in pixels.
			local Layout = require(UIFolder:WaitForChild("Layout"))
			local w, h = string.match(a or "", "(%d+)x(%d+)")
			if w then
				Layout.forceInput("Touch")
				Layout.forceViewport(Vector2.new(tonumber(w) :: number, tonumber(h) :: number))
				task.wait(0.4)
			end
			local root = m.sheet.Parent :: GuiObject
			local lo, hi = root.AbsolutePosition, root.AbsolutePosition + root.AbsoluteSize
			local out, rects = {}, {}
			for _, d in m.sheet:GetDescendants() do
				if not d:IsA("GuiObject") or not d.Visible then
					continue
				end
				local shown, clipped, o = true, false, d.Parent
				while o and o ~= m.sheet and o:IsA("GuiObject") do
					shown = shown and o.Visible
					clipped = clipped or o.ClipsDescendants or o:IsA("ScrollingFrame") or o:IsA("CanvasGroup")
					o = o.Parent
				end
				local p, size = d.AbsolutePosition, d.AbsoluteSize
				if shown and not clipped and size.X > 0 and size.Y > 0 and (p.X < lo.X - 1 or p.Y < lo.Y - 1 or p.X + size.X > hi.X + 1 or p.Y + size.Y > hi.Y + 1) then
					table.insert(out, d:GetFullName():match("[^.]+%.[^.]+$") or d.Name)
				end
			end
			for id, n in m.missionRows do
				local p, size = n.cell.AbsolutePosition, n.cell.AbsoluteSize
				rects[id] = { x = p.X, y = p.Y, w = size.X, h = size.Y }
			end
			local compact = Ui.compact()
			if w then
				Layout.forceViewport(nil)
				Layout.forceInput(nil)
			end
			return { outside = out, nodes = rects, compact = compact }
		elseif op == "arrivalLog" then
			return m.arrivalLog and m.arrivalLog() or {}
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
