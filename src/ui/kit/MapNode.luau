-- A Clan Map node (clan-map-spec 3.3): name, plate with the arena's road, twist seal, element
-- discs, difficulty pips, reward tag, clan stamp, fog. Code drawn; map_* and head_* art replaces
-- parts of it once uploaded. `build` makes the parts once; `apply` sets the state.
--
-- record = { cell (TextButton, the hit pad), body, plate, plateScale, name, glyph, lock, stamp,
--            pips, fog, ring, outer, tag, tagCheck, newTag, chip, island, compact }
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Elements = require(ReplicatedStorage.Shared.Elements)
local Islands = require(ReplicatedStorage.Shared.Islands)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Omens = require(ReplicatedStorage.Shared.Omens)
local Glyph = require(script.Parent.Glyph)

local C = Color3.fromRGB
local MapNode = {}

MapNode.SIZE = {
	regular = { cell = { 150, 132 }, main = 72, side = 60, name = 15, nameH = 20, margin = 6, stroke = 3, seal = 24, disc = 18, pip = 12, tag = 28, stamp = 32, chip = 20 },
	compact = { cell = { 84, 66 }, main = 46, side = 40, name = 13, nameH = 14, margin = 4, stroke = 2.5, seal = 16, disc = 12, pip = 8, tag = 20, stamp = 22, chip = 16 },
}
local CRIMSON = C(120, 24, 36)
local PIPS = { { "normal", C(150, 158, 178) }, { "hard", C(255, 112, 48) }, { "nightfall", C(196, 24, 44) } }
local TINT = { volcano = C(236, 196, 170), ice = C(206, 226, 236) }

-- The elements an arena sends, in Elements.LIST order.
local elements: { [string]: { string } } = {}
local function elementsOf(arena: string): { string }
	if not elements[arena] then
		local seen, out = {}, {}
		for _, foe in Maps.roster(arena) do
			for _, e in foe.elements do
				seen[e] = true
			end
		end
		for _, e in Elements.LIST do
			if seen[e] then
				table.insert(out, e)
			end
		end
		elements[arena] = out
	end
	return elements[arena]
end

local function round(Ui: any, f: GuiObject)
	Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = f })
end

local function center(x: number, y: number): { [string]: any }
	return { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y) }
end

-- An oni head token: the Oni mark on a round plate, or the head_<type> art (6.2).
function MapNode.head(Ui: any, parent: Instance, typeId: string, boss: boolean, size: number): Frame
	local T = Ui.T.color
	local f = Ui.new("Frame", { Name = `Head_{typeId}`, Size = UDim2.fromOffset(size, size), BackgroundColor3 = T.MAP_SLATE, Parent = parent })
	round(Ui, f)
	Ui.stroke(f, T.MAP_INK, 2, true)
	local mark = Ui.mark(f, "Oni", math.floor(size * 0.66), if boss then T.GOLD else T.MAP_PAPER, center(size / 2, size / 2), T.MAP_SLATE)
	local art = Ui.art(f, if boss then "head_boss" else `head_{typeId}`, {})
	if art then
		Ui.swap(art, function(loaded)
			mark.Visible = not loaded
		end)
	end
	return f
end

-- The round crimson seal with an omen's mark (the same one as the match HUD).
function MapNode.omenSeal(Ui: any, parent: Instance, omen: string, size: number): Frame?
	local o = Omens.get(omen)
	if not o then
		return nil
	end
	local seal = Ui.new("Frame", { Name = o.name, Size = UDim2.fromOffset(size, size), BackgroundColor3 = CRIMSON, Parent = parent })
	round(Ui, seal)
	Ui.stroke(seal, Ui.INK, 2, true)
	Ui.mark(seal, o.name, math.floor(size * 0.66), Ui.WHITE, center(size / 2, size / 2), CRIMSON)
	return seal
end

local function rewardTag(Ui: any, parent: Instance, mark: string, size: number): (Frame, GuiObject)
	local T = Ui.T.color
	local tag = Ui.new("Frame", { Name = "Tag", Size = UDim2.fromOffset(size, size), BackgroundColor3 = T.PANEL, ZIndex = 4, Parent = parent })
	Ui.corner(tag, math.floor(size / 5))
	Ui.stroke(tag, T.BRASS, 1, true)
	if mark == "Koban" then
		Ui.koban(tag, size - 6, UDim2.fromOffset(3, 3))
	else
		local color = if mark == "Horn" then T.GOLD else T.PAPER
		Ui.mark(tag, mark, math.floor(size * 0.66), color, center(size / 2, size / 2), T.PANEL).ZIndex = 4
	end
	local check = Ui.mark(tag, "Check", math.floor(size * 0.8), T.LIME, center(size / 2, size / 2))
	check.ZIndex = 6
	return tag, check
end

-- Builds every part of a node once. `isFinal`: the last main island of its province (1.25x plate,
-- gold stroke, crimson ring).
function MapNode.build(Ui: any, parent: Instance, island: any, compact: boolean, isFinal: boolean?): any
	local T = Ui.T.color
	local S = if compact then MapNode.SIZE.compact else MapNode.SIZE.regular
	local cw, ch = S.cell[1], S.cell[2]
	local side = island.kind ~= "main"
	local base = if side then S.side else S.main
	local plateSize = if isFinal then math.min(math.floor(base * 1.25), ch - S.nameH - 2) else base
	local plateY = S.nameH + 2 + plateSize / 2

	local cell = Ui.new("TextButton", { Name = island.id, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(cw, ch), Parent = parent })
	local press = Ui.new("UIScale", { Name = "Press", Parent = cell })
	local body = Ui.new("CanvasGroup", { Name = "Body", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = cell })
	local name = Ui.text(body, { Name = "Name", Size = UDim2.new(1, 0, 0, S.nameH), Text = string.upper(island.name), Font = Ui.DISPLAY, TextSize = S.name, TextColor3 = T.PAPER, TextTruncate = Enum.TextTruncate.AtEnd })

	local ring = Ui.new("Frame", { Name = "Ring", Size = UDim2.fromOffset(plateSize + 8, plateSize + 8), BackgroundTransparency = 1, Visible = false, Parent = body })
	ring.AnchorPoint, ring.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset(cw / 2, plateY)
	Ui.corner(ring, 18)
	local ringStroke = Ui.stroke(ring, T.GOLD, 3, true)
	local ringScale = Ui.new("UIScale", { Parent = ring })
	local outer = Ui.new("Frame", { Name = "Outer", Size = UDim2.fromOffset(plateSize + 6, plateSize + 6), BackgroundTransparency = 1, Visible = isFinal == true, Parent = body })
	outer.AnchorPoint, outer.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset(cw / 2, plateY)
	Ui.corner(outer, 17)
	Ui.stroke(outer, CRIMSON, 3, true)

	local plate = Ui.new("Frame", { Name = "Plate", Size = UDim2.fromOffset(plateSize, plateSize), BackgroundColor3 = T.MAP_SLATE, Parent = body })
	plate.AnchorPoint, plate.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset(cw / 2, plateY)
	Ui.corner(plate, if compact then 10 else 14)
	Ui.stroke(plate, if isFinal then T.GOLD else T.MAP_INK, 2, true)
	local plateScale = Ui.new("UIScale", { Parent = plate })
	local art = Ui.art(plate, "map_plate", {})
	local darkArt = Ui.art(plate, "map_plate_dark", {})
	local glyph = Glyph.draw(plate, island.map, plateSize - S.margin * 2, S.stroke, T.MAP_PAPER)
	glyph.AnchorPoint, glyph.Position, glyph.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), 2
	local lock = Ui.mark(plate, "Lock", math.floor(plateSize * 0.5), T.PAPER, center(plateSize / 2, plateSize / 2))
	lock.ZIndex = 3
	lock.Visible = false

	-- Twist seal, plate top right. Stamp, top left.
	if island.twist[1] then
		local seal = MapNode.omenSeal(Ui, body, island.twist[1], S.seal)
		if seal then
			seal.AnchorPoint, seal.Position, seal.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromOffset(cw / 2 + plateSize / 2, plateY - plateSize / 2 + 2), 4
		end
	end
	local stamp = Ui.hanko(body, S.stamp, "Ninja")
	stamp.AnchorPoint, stamp.Position, stamp.Rotation = Vector2.new(0.5, 0.5), UDim2.fromOffset(cw / 2 - plateSize / 2 + 2, plateY - plateSize / 2 + 2), -8
	stamp.ZIndex = 4
	local stampScale = Ui.new("UIScale", { Name = "Stamp", Parent = stamp })
	local stampArt = Ui.art(stamp, "map_stamp", { ZIndex = 5 })
	if stampArt then
		Ui.swap(stampArt, function(loaded)
			stamp.BackgroundTransparency = if loaded then 1 else 0
		end)
	end

	-- Under the plate: element discs left, difficulty pips right.
	local rowY = math.min(ch - S.disc / 2, plateY + plateSize / 2 + S.disc / 2 + 2)
	for i, e in elementsOf(island.map) do
		Ui.elementDisc(body, e, S.disc, center(S.disc / 2 + (i - 1) * (S.disc - (if compact then 4 else 3)), rowY)).ZIndex = 3
	end
	local pips = Ui.new("Frame", { Name = "Pips", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromOffset(cw, rowY), Size = UDim2.fromOffset(S.pip * 3 + 6, S.pip), Parent = body })
	local pip = {}
	for i, p in PIPS do
		local f = Ui.new("Frame", { Name = p[1], Size = UDim2.fromOffset(S.pip - 2, S.pip - 2), BackgroundColor3 = p[2], Rotation = 45, Parent = pips })
		f.AnchorPoint, f.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset((i - 1) * (S.pip + 3) + S.pip / 2, S.pip / 2)
		Ui.stroke(f, p[2], 1, true)
		pip[p[1]] = f
	end

	local tag, tagCheck = nil, nil
	local mark = Islands.tagOf(island)
	if mark then
		tag, tagCheck = rewardTag(Ui, body, mark, S.tag)
		tag.AnchorPoint, tag.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset(cw / 2 + plateSize / 2 + 2, plateY + plateSize / 2 - 4)
	end

	local newTag = Ui.new("Frame", { Name = "New", Size = UDim2.fromOffset(if compact then 34 else 42, if compact then 14 else 18), BackgroundColor3 = T.SEAL, Visible = false, ZIndex = 5, Parent = body })
	newTag.AnchorPoint, newTag.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset(cw / 2, plateY + plateSize / 2)
	Ui.corner(newTag, 6)
	Ui.text(newTag, { Size = UDim2.fromScale(1, 1), Text = "NEW", Font = Ui.DISPLAY, TextSize = if compact then 11 else 13, ZIndex = 6 })

	-- The leader's headshot on the picked node's ring (parties of 2 or more).
	local chip = Ui.new("ImageLabel", { Name = "Chip", Size = UDim2.fromOffset(S.chip, S.chip), BackgroundColor3 = T.PANEL, Visible = false, ZIndex = 6, Parent = body })
	chip.AnchorPoint, chip.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset(cw / 2 + plateSize / 2, plateY)
	round(Ui, chip)
	Ui.stroke(chip, T.GOLD, 2, true)

	-- Fog: three overlapping ink clouds over the whole node.
	local fog = Ui.new("CanvasGroup", { Name = "Fog", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), GroupTransparency = 0.1, Visible = false, Parent = cell })
	local clouds = {}
	for i, at in { { -0.22, 0.04, 0.9 }, { 0.2, -0.02, 0.8 }, { 0, 0.16, 1 } } do
		local d = math.floor(plateSize * at[3])
		local puff = Ui.new("Frame", { Size = UDim2.fromOffset(d, d), BackgroundColor3 = T.MAP_FOG, ZIndex = i, Parent = fog })
		puff.AnchorPoint, puff.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset(cw / 2 + at[1] * plateSize, plateY + at[2] * plateSize)
		round(Ui, puff)
		table.insert(clouds, puff)
	end
	local fogArt = Ui.art(fog, "map_fog", { Size = UDim2.fromOffset(plateSize * 1.5, plateSize * 1.2), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cw / 2, plateY), ZIndex = 4 })
	if fogArt then
		Ui.swap(fogArt, function(loaded)
			for _, puff in clouds do
				puff.Visible = not loaded
			end
		end)
	end

	return {
		island = island, compact = compact, final = isFinal == true, cell = cell, press = press, body = body, name = name,
		plate = plate, plateScale = plateScale, glyph = glyph, lock = lock, stamp = stamp, stampScale = stampScale, pips = pips, pip = pip,
		fog = fog, ring = ring, ringStroke = ringStroke, ringScale = ringScale, outer = outer, tag = tag, tagCheck = tagCheck,
		newTag = newTag, chip = chip, art = art, darkArt = darkArt,
	}
end

-- view = { state = "fog" | "near" | "open" | "won", picked, won = { normal, hard, nightfall } (the
-- viewer's own), claimed (the viewer has the first-win reward), isNew, leader (userId for the chip) }.
-- "won" and "open" come from the leader's profile; stamp, pips and tag show the viewer's record.
function MapNode.apply(Ui: any, n: any, view: any)
	local T = Ui.T.color
	local state = view.state
	local fogged = state == "fog"
	n.fog.Visible = fogged
	n.body.Visible = not fogged
	n.body.GroupTransparency = if state == "near" then 0.5 else 0
	local light = state == "won"
	local paper = TINT[n.island.theme] or T.MAP_PAPER
	n.plate.BackgroundColor3 = if light then paper else T.MAP_SLATE
	for _, pair in { { n.art, light }, { n.darkArt, not light } } do
		local art, on = pair[1], pair[2]
		if art then
			art.Visible = on
			n.plate.BackgroundTransparency = if art.IsLoaded and on then 1 else 0
		end
	end
	Glyph.tint(n.glyph, if light then T.MAP_INK else T.MAP_PAPER)
	n.lock.Visible = state == "near"
	n.glyph.Visible = state ~= "near"
	local won = view.won or {}
	n.stamp.Visible = won.normal == true or won.hard == true or won.nightfall == true
	for id, f in n.pip do
		f.BackgroundTransparency = if won[id] then 0 else 0.85
	end
	if n.tag then
		n.tagCheck.Visible = view.claimed == true
		n.tag.BackgroundTransparency = if view.claimed then 0.5 else 0
	end
	n.newTag.Visible = view.isNew == true and state ~= "near"
	local picked = view.picked == true and not fogged
	n.ring.Visible = picked
	n.plateScale.Scale = if picked then 1.12 else 1
	n.chip.Visible = picked and view.leader ~= nil
	if view.leader and n.chip.Image == "" then
		n.chip.Image = `rbxthumb://type=AvatarHeadShot&id={view.leader}&w=48&h=48`
	end
end

-- T33 and T34, run on the client: `require(MapNode).gallery(Ui, parent)` draws one node in each
-- state at both sizes, and the oni heads.
function MapNode.gallery(Ui: any, parent: Instance): Frame
	local T = Ui.T.color
	local sheet = Ui.new("Frame", { Name = "MapNodeGallery", Size = UDim2.fromOffset(980, 330), BackgroundColor3 = T.MAP_WASH, Parent = parent })
	local states = {
		{ "fog", {} }, { "near", { state = "near" } }, { "open", { state = "open" } },
		{ "won", { state = "won", won = { normal = true, hard = true }, claimed = true } },
		{ "picked", { state = "open", picked = true, leader = 1, isNew = true } },
		{ "final", { state = "open" } },
	}
	local island = Islands.get("crow_mossback") or Islands.list[1]
	for row, compact in { false, true } do
		for i, s in states do
			local final = s[1] == "final"
			local n = MapNode.build(Ui, sheet, if final then Islands.get("ember_pass") or island else island, compact, final)
			n.cell.Position = UDim2.fromOffset(80 + (i - 1) * 160, if row == 1 then 80 else 200)
			local view = table.clone(s[2])
			view.state = view.state or "fog"
			MapNode.apply(Ui, n, view)
		end
	end
	for i, id in { "gaki", "kakeri", "dozan", "tobi", "kanabo", "boss" } do
		MapNode.head(Ui, sheet, id, id == "boss", 36).Position = UDim2.fromOffset(20 + (i - 1) * 46, 270)
	end
	return sheet
end

return MapNode
