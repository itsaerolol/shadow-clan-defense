-- Material and gear tiles (m6-spec 9.6), shared by the Forge, the Ninjas detail, Results and the
-- Mission spoils. Code drawn: a gradient square with a mark, and an optional count.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Forge = require(ReplicatedStorage.Shared.Forge)
local Gear = require(ReplicatedStorage.Shared.Gear)

local C = Color3.fromRGB
local Items = {}

local MATERIAL = {
	iron = { mark = "Iron", color = C(208, 214, 226), back = C(84, 90, 104) },
	cord = { mark = "Cord", color = C(232, 204, 140), back = C(110, 84, 44) },
	reed = { mark = "Reed", color = C(170, 230, 130), back = C(52, 96, 52) },
	coal = { mark = "Coal", color = C(255, 150, 80), back = C(96, 40, 36) },
}
local PLAIN = C(96, 100, 114)

function Items.materialLook(Ui: any, id: string): (string, Color3, Color3)
	local m = MATERIAL[id]
	if m then
		return m.mark, m.color, m.back
	end
	local row = Forge.byId[id]
	local tone = row and Ui.T.element[row.element]
	return "Horn", if tone then tone.bright else Ui.WHITE, if tone then tone.dark else PLAIN
end

-- UI6: a wooden tag in three classes: Common (plain), Rare (element gear), Epic (boss horns).
local function square(Ui: any, parent: Instance, size: number, back: Color3, class: string, props: { [string]: any }?): Frame
	local t = Ui.new("Frame", { Size = UDim2.fromOffset(size, size), BackgroundColor3 = Ui.WHITE, Parent = parent })
	for k, v in props or {} do
		(t :: any)[k] = v
	end
	Ui.corner(t, math.floor(size / 6))
	Ui.gradient(t, back:Lerp(Color3.new(1, 1, 1), 0.12), back:Lerp(Color3.new(0, 0, 0), 0.3), 90)
	local edge = Ui.stroke(t, Ui.INK, 2, true)
	local rim = Ui.new("Frame", { Name = "Rim", Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4), BackgroundTransparency = 1, Parent = t })
	Ui.corner(rim, math.floor(size / 8))
	Ui.stroke(rim, Ui.RARITY[class], 1, true).Transparency = 0.35
	if size >= 40 then
		Ui.pattern(t, "asanoha", Ui.WHITE, 0.86)
	end
	local frame = Ui.art(t, `tile_{string.lower(class)}`, { ZIndex = 0 })
	if frame then
		Ui.swap(frame, function(loaded)
			t.BackgroundTransparency = if loaded then 1 else 0
			edge.Enabled, rim.Visible = not loaded, not loaded
		end)
	end
	return t
end

-- A material tile. count (number or string) sits at the bottom right.
function Items.material(Ui: any, parent: Instance, id: string, size: number, count: any?, props: { [string]: any }?): Frame
	local mark, color, back = Items.materialLook(Ui, id)
	local row = Forge.byId[id]
	local t = square(Ui, parent, size, back, if mark == "Horn" then "Epic" else "Common", props)
	t.Name = id
	local holder = Ui.mark(t, mark, math.floor(size * 0.66), color, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, if count then 0.42 else 0.5) }, back)
	if mark == "Horn" and row then
		Ui.markArt(holder, `mat_horn_{string.lower(row.element)}`, color)
	end
	if count ~= nil then
		Ui.text(t, { Name = "Count", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -3, 1, -1), Size = UDim2.new(1, -4, 0, 16), Text = tostring(count), Font = Ui.DISPLAY, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Right })
	end
	return t
end

-- A gear tile: element colour (plain: grey), the slot mark, and "+n" when level is given.
function Items.gear(Ui: any, parent: Instance, gearId: string, size: number, level: number?, props: { [string]: any }?): Frame
	local p = Gear.get(gearId)
	local tone = p and p.element and Ui.T.element[p.element]
	local back = if tone then tone.dark else PLAIN
	local t = square(Ui, parent, size, back, if tone then "Rare" else "Common", props)
	local mark = if p and p.slot == "charm" then "Charm" else "Kunai"
	Ui.mark(t, mark, math.floor(size * 0.62), if tone then tone.bright else C(226, 230, 240), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, if level then 0.44 else 0.5) }, back)
	if level then
		Ui.text(t, { Name = "Level", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -3, 1, -1), Size = UDim2.new(1, -4, 0, 16), Text = `+{level}`, Font = Ui.DISPLAY, TextSize = 15, TextColor3 = Ui.GOLD, TextXAlignment = Enum.TextXAlignment.Right })
	end
	return t
end

-- "damage +9%" or "range +1.4" for a piece at a level.
function Items.stat(gearId: string, level: number): string
	local p = Gear.get(gearId)
	if not p then
		return ""
	end
	local v = Gear.value(gearId, level)
	if p.slot == "weapon" then
		return `damage +{math.floor(v * 100 + 0.5)}%`
	end
	return `range +{string.format("%.1f", v)}`
end

return Items
