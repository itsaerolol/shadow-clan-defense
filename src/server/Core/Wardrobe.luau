-- Looks (m7-spec 10.3): buy with koban, equip one per slot, and show them. A look is a colour and a
-- shape; it has no stat (FP6). Pass looks are never written as owned: they are read from the pass,
-- so a refund takes them away cleanly and the equipped id comes back with the pass (10.7).
-- Player attributes the clients read: LookCrest, LookTitle, LookDye, LookMark, Patron.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cosmetics = require(ReplicatedStorage.Shared.Cosmetics)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Save = require(script.Parent.Save)
local Services = require(script.Parent.Services)

local Wardrobe = {}

local ATTRIBUTE = { crest = "LookCrest", title = "LookTitle", dye = "LookDye", mark = "LookMark" }

local function passes(data: any): any
	return (data.shop and data.shop.passes) or {}
end

-- Owned, unlocked, or covered by a pass the last check found.
function Wardrobe.has(data: any, id: string): boolean
	local row = Cosmetics.byId[id]
	if not row then
		return false
	end
	if row.source == "pass" then
		return passes(data)[row.pass] == true
	end
	return data.shop.cosmetics.owned[id] == true
end

-- What shows: each equipped id that the player still has, else "".
function Wardrobe.worn(data: any): { [string]: string }
	local out = {}
	local equipped = data.shop.cosmetics.equipped
	for _, slot in Cosmetics.SLOTS do
		local id = equipped[slot]
		out[slot] = if type(id) == "string" and Wardrobe.has(data, id) then id else ""
	end
	return out
end

-- Buys one look for koban, in one frame. Returns ok, code, text.
function Wardrobe.buy(data: any, id: string): (boolean, string?, string?)
	local row = Cosmetics.byId[id]
	if not row then
		return false, "BAD_LOOK", nil
	end
	if row.source ~= "koban" then
		return false, "NOT_FOR_SALE", Strings["code.NOT_FOR_SALE"]
	end
	if data.shop.cosmetics.owned[id] then
		return false, "OWNED", Strings["code.OWNED"]
	end
	if (data.wallet.koban or 0) < row.price then
		return false, "NO_KOBAN", string.format(Strings["code.NO_KOBAN"], row.price)
	end
	data.wallet.koban -= row.price
	data.shop.cosmetics.owned[id] = true
	return true
end

-- id "" takes the slot off. Returns ok, code, text.
function Wardrobe.equip(data: any, slot: string, id: string): (boolean, string?, string?)
	if not table.find(Cosmetics.SLOTS, slot) then
		return false, "BAD_SLOT", nil
	end
	if id ~= "" then
		local row = Cosmetics.byId[id]
		if not row or row.slot ~= slot then
			return false, "BAD_LOOK", nil
		end
		if not Wardrobe.has(data, id) then
			return false, "NOT_OWNED", Strings["code.LOOK_NOT_OWNED"]
		end
	end
	data.shop.cosmetics.equipped[slot] = if id == "" then nil else id
	return true
end

-- Asks Roblox about one pass and keeps the answer (10.7). Yields. A failed call keeps the last
-- known answer; a successful false clears it.
function Wardrobe.checkPass(profile: any, key: string): boolean
	local ok, owns = pcall(function()
		return Services.Market.ownsPass(profile.userId, Services.Market.idOf(key))
	end)
	local data = profile.data
	if ok then
		data.shop.passes[key] = if owns == true then true else nil
	end
	return data.shop.passes[key] == true
end

-- Writes the attributes. Call after anything that changes what shows: equip, a pass, the title
-- setting, or a load.
function Wardrobe.publish(entry: Instance)
	local profile = Save.of(entry)
	if not profile or not entry.Parent then
		return
	end
	local data = profile.data
	local worn = Wardrobe.worn(data)
	if data.settings.title == false then
		worn.title = ""
	end
	for slot, attribute in ATTRIBUTE do
		entry:SetAttribute(attribute, worn[slot])
	end
	entry:SetAttribute("Patron", passes(data).patron == true)
end

-- The scarf dye and deploy mark on a ninja the player places. The dye recolours a scarf if the
-- look has one, else adds a small collar and tail. The element band and sash stay (they carry the
-- matchup). The mark is read by the client's unit ring.
function Wardrobe.place(model: Model, entry: Instance)
	local profile = Save.of(entry)
	if not profile then
		return
	end
	local worn = Wardrobe.worn(profile.data)
	if worn.mark ~= "" then
		model:SetAttribute("Mark", worn.mark)
	end
	local dye = Cosmetics.byId[worn.dye]
	if not dye or not dye.color then
		return
	end
	local found = false
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and (part.Name == "Scarf" or part.Name == "ScarfTail") then
			part.Color = dye.color
			found = true
		end
	end
	local torso = model:FindFirstChild("UpperTorso")
	if found or not torso or not torso:IsA("BasePart") then
		return
	end
	local function add(name: string, size: Vector3, offset: CFrame)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = torso.CFrame * offset
		p.Color = dye.color
		p.Material = Enum.Material.Fabric
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CastShadow = false
		p.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = torso
		weld.Part1 = p
		weld.Parent = p
		p.Parent = model
	end
	local s = torso.Size
	add("Scarf", Vector3.new(s.X * 0.72, s.Y * 0.16, s.Z * 1.18), CFrame.new(0, s.Y * 0.44, 0))
	add("ScarfTail", Vector3.new(0.3, s.Y * 0.9, 0.08), CFrame.new(s.X * 0.16, -s.Y * 0.05, s.Z / 2 + 0.06) * CFrame.Angles(math.rad(10), 0, math.rad(-6)))
end

local started = false
function Wardrobe.start()
	if started then
		return
	end
	started = true
	local function watch(p: Player)
		p:GetAttributeChangedSignal("ProfileReady"):Connect(function()
			if p:GetAttribute("ProfileReady") then
				Wardrobe.publish(p)
			end
		end)
		if p:GetAttribute("ProfileReady") then
			Wardrobe.publish(p)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
end

return Wardrobe
