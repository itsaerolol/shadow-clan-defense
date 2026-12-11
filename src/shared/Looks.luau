--!strict
-- Character looks as pure data. A look is a stock Roblox R15 body (body colours only)
-- plus simple block pieces welded on top, the way Aether-style avatars wear accessories.
--
-- Piece fields:
--   name   unique name, later pieces can sit on it
--   on     body part name (Head, UpperTorso, RightHand, ...) or an earlier piece name
--   shape  "Block" (default), "Wedge", "Cylinder" or "Ball"
--   fit    true: size is a multiple of the parent's size. false: size is in studs
--   size   Vector3
--   at     CFrame. Its position is in multiples of the parent's size, its rotation is used as is
--   color  Color3
--   mat    Enum.Material name, default SmoothPlastic

export type Piece = {
	name: string,
	on: string,
	shape: string?,
	fit: boolean?,
	size: Vector3,
	at: CFrame?,
	color: Color3,
	mat: string?,
}

export type Look = {
	name: string,
	label: string,
	body: { head: Color3, torso: Color3, arms: Color3, legs: Color3 },
	noFace: boolean,
	scale: number,
	pieces: { Piece },
}

local C = Color3.fromRGB
local V = Vector3.new
local A = CFrame.Angles
local rad = math.rad

local Looks = {}

Looks.Element = {
	Fire = C(226, 98, 42),
	Wind = C(52, 178, 150),
	Earth = C(201, 150, 52),
	Water = C(54, 118, 214),
}

local CLOTH = C(38, 40, 48)
local WRAP = C(118, 112, 104)
local SKIN = C(232, 186, 150)
local BONE = C(228, 218, 190)
local IRON = C(92, 94, 100)
local LEATHER = C(84, 58, 40)
local WOOD = C(96, 66, 44)
local INK = C(22, 22, 26)
local CRIMSON = C(186, 36, 46)
local GOLD = C(214, 170, 58)

local function add(list: { Piece }, more: { Piece })
	for _, p in more do
		table.insert(list, p)
	end
end

local function wraps(list: { Piece }, color: Color3)
	for _, part in { "LeftLowerArm", "RightLowerArm", "LeftLowerLeg", "RightLowerLeg" } do
		table.insert(list, {
			name = part .. "Wrap",
			on = part,
			fit = true,
			size = V(1.04, 0.3, 1.04),
			at = CFrame.new(0, -0.28, 0),
			color = color,
			mat = "Fabric",
		})
	end
end

-- Ninja: hood open at the face, mask, element headband and scarf, belt, wraps.
function Looks.ninja(label: string, accent: Color3, hero: boolean?): Look
	local p: { Piece } = {
		{ name = "HoodTop", on = "Head", fit = true, size = V(1.12, 0.3, 1.12), at = CFrame.new(0, 0.42, 0.02), color = CLOTH, mat = "Fabric" },
		{ name = "HoodBack", on = "Head", fit = true, size = V(1.12, 1.08, 0.16), at = CFrame.new(0, 0.02, 0.5), color = CLOTH, mat = "Fabric" },
		{ name = "HoodL", on = "Head", fit = true, size = V(0.14, 1.08, 1.1), at = CFrame.new(-0.52, 0.02, 0.02), color = CLOTH, mat = "Fabric" },
		{ name = "HoodR", on = "Head", fit = true, size = V(0.14, 1.08, 1.1), at = CFrame.new(0.52, 0.02, 0.02), color = CLOTH, mat = "Fabric" },
		{ name = "Mask", on = "Head", fit = true, size = V(1.06, 0.5, 0.12), at = CFrame.new(0, -0.27, -0.5), color = CLOTH, mat = "Fabric" },
		{ name = "EyeL", on = "Head", size = V(0.16, 0.1, 0.04), at = CFrame.new(-0.18, 0.08, -0.51), color = INK },
		{ name = "EyeR", on = "Head", size = V(0.16, 0.1, 0.04), at = CFrame.new(0.18, 0.08, -0.51), color = INK },
		{ name = "Headband", on = "Head", fit = true, size = V(1.16, 0.12, 1.16), at = CFrame.new(0, 0.26, 0.02), color = accent, mat = "Fabric" },
		{ name = "BandTailL", on = "Head", size = V(0.12, 0.5, 0.06), at = CFrame.new(-0.1, 0.1, 0.62) * A(rad(-25), 0, rad(14)), color = accent, mat = "Fabric" },
		{ name = "BandTailR", on = "Head", size = V(0.12, 0.44, 0.06), at = CFrame.new(0.1, 0.1, 0.62) * A(rad(-25), 0, rad(-14)), color = accent, mat = "Fabric" },
		{ name = "Scarf", on = "UpperTorso", fit = true, size = V(0.7, 0.22, 1.16), at = CFrame.new(0, 0.38, 0), color = accent, mat = "Fabric" },
		{ name = "ScarfFront", on = "UpperTorso", size = V(0.3, 0.6, 0.06), at = CFrame.new(-0.16, 0.12, -0.54) * A(0, 0, rad(8)), color = accent, mat = "Fabric" },
		{ name = "ScarfTail", on = "UpperTorso", size = V(0.34, hero and 1.5 or 1.0, 0.08), at = CFrame.new(0.22, hero and -0.08 or 0.05, 0.56) * A(rad(8), 0, rad(-6)), color = accent, mat = "Fabric" },
		{ name = "Belt", on = "LowerTorso", fit = true, size = V(1.04, 0.7, 1.08), at = CFrame.new(0, 0.1, 0), color = LEATHER },
		{ name = "Knot", on = "LowerTorso", size = V(0.3, 0.26, 0.1), at = CFrame.new(0, 0.1, -0.58), color = accent, mat = "Fabric" },
	}
	wraps(p, WRAP)

	if hero then
		-- Hero: coin stack on the back (the core loop), katana at the hip.
		add(p, {
			{ name = "Kasa", on = "Head", shape = "Cylinder", size = V(0.28, 3.0, 3.0), at = CFrame.new(0, 0.66, 0) * A(0, 0, rad(90)), color = C(196, 160, 96), mat = "Fabric" },
			{ name = "KasaTop", on = "Kasa", shape = "Cylinder", size = V(0.3, 1.6, 1.6), at = CFrame.new(0.9, 0, 0), color = C(176, 140, 80), mat = "Fabric" },
			{ name = "KasaTip", on = "Kasa", shape = "Cylinder", size = V(0.28, 0.6, 0.6), at = CFrame.new(1.8, 0, 0), color = C(150, 116, 64), mat = "Fabric" },
		})
		table.insert(p, { name = "Pack", on = "UpperTorso", fit = true, size = V(0.5, 0.5, 0.2), at = CFrame.new(0, -0.15, 0.6), color = LEATHER })
		for i = 0, 5 do
			table.insert(p, {
				name = "Coin" .. i,
				on = "UpperTorso",
				shape = "Cylinder",
				size = V(0.16, 0.82, 0.82),
				at = CFrame.new(0, (-0.2 + i * 0.17) / 1.6, 0.98) * A(0, 0, rad(90)),
				color = GOLD,
				mat = "Metal",
			})
		end
		add(p, {
			{ name = "Sheath", on = "LowerTorso", size = V(0.14, 2.2, 0.12), at = CFrame.new(-0.62, 0, 0.1) * A(rad(-72), 0, 0), color = INK },
			{ name = "Guard", on = "Sheath", size = V(0.3, 0.06, 0.28), at = CFrame.new(0, -0.52, 0), color = C(150, 124, 70), mat = "Metal" },
			{ name = "Grip", on = "Sheath", size = V(0.12, 0.6, 0.12), at = CFrame.new(0, -0.66, 0), color = C(60, 40, 36) },
		})
	else
		-- Clan ninja: katana across the back.
		add(p, {
			{ name = "Sheath", on = "UpperTorso", size = V(0.16, 2.6, 0.14), at = CFrame.new(0, -0.05, 0.62) * A(0, 0, rad(38)), color = INK },
			{ name = "Guard", on = "Sheath", size = V(0.34, 0.07, 0.3), at = CFrame.new(0, 0.52, 0), color = C(150, 124, 70), mat = "Metal" },
			{ name = "Grip", on = "Sheath", size = V(0.12, 0.7, 0.12), at = CFrame.new(0, 0.66, 0), color = C(60, 40, 36) },
		})
	end

	return {
		name = hero and "Hero" or "Ninja",
		label = label,
		body = { head = SKIN, torso = CLOTH, arms = CLOTH, legs = CLOTH },
		noFace = true,
		scale = 1,
		pieces = p,
	}
end

-- Oni: coloured skin, horns, tusks, glowing eyes, tiger-hide wrap, element sash, club.
function Looks.oni(label: string, skin: Color3, element: Color3, brute: boolean?): Look
	local dark = skin:Lerp(Color3.new(0, 0, 0), 0.35)
	local hide = C(214, 160, 60)
	local p: { Piece } = {
		{ name = "Brow", on = "Head", fit = true, size = V(1.04, 0.14, 0.14), at = CFrame.new(0, 0.16, -0.5), color = dark },
		{ name = "EyeL", on = "Head", size = V(0.2, 0.1, 0.04), at = CFrame.new(-0.22, 0.04, -0.51), color = C(255, 214, 70) },
		{ name = "EyeR", on = "Head", size = V(0.2, 0.1, 0.04), at = CFrame.new(0.22, 0.04, -0.51), color = C(255, 214, 70) },
		{ name = "Mouth", on = "Head", size = V(0.5, 0.08, 0.04), at = CFrame.new(0, -0.24, -0.51), color = C(40, 16, 16) },
		{ name = "TuskL", on = "Head", size = V(0.1, 0.2, 0.1), at = CFrame.new(-0.18, -0.2, -0.52), color = BONE },
		{ name = "TuskR", on = "Head", size = V(0.1, 0.2, 0.1), at = CFrame.new(0.18, -0.2, -0.52), color = BONE },
		{ name = "HornL", on = "Head", size = V(0.26, 0.34, 0.26), at = CFrame.new(-0.32, 0.62, 0) * A(0, 0, rad(18)), color = BONE },
		{ name = "HornLTip", on = "HornL", size = V(0.16, 0.32, 0.16), at = CFrame.new(0, 0.9, 0) * A(0, 0, rad(12)), color = BONE },
		{ name = "HornR", on = "Head", size = V(0.26, 0.34, 0.26), at = CFrame.new(0.32, 0.62, 0) * A(0, 0, rad(-18)), color = BONE },
		{ name = "HornRTip", on = "HornR", size = V(0.16, 0.32, 0.16), at = CFrame.new(0, 0.9, 0) * A(0, 0, rad(-12)), color = BONE },
		{ name = "Mane", on = "Head", fit = true, size = V(1.06, 0.5, 0.4), at = CFrame.new(0, 0.28, 0.36), color = C(30, 26, 30) },
		{ name = "Sash", on = "UpperTorso", fit = true, size = V(0.16, 1.25, 1.08), at = CFrame.new(0, 0, 0) * A(0, 0, rad(40)), color = element, mat = "Fabric" },
		{ name = "Wrap", on = "LowerTorso", fit = true, size = V(1.05, 0.95, 1.08), at = CFrame.new(0, -0.1, 0), color = hide, mat = "Fabric" },
		{ name = "Stripe1", on = "LowerTorso", fit = true, size = V(1.07, 0.14, 1.1), at = CFrame.new(0, 0.05, 0), color = INK },
		{ name = "Stripe2", on = "LowerTorso", fit = true, size = V(1.07, 0.14, 1.1), at = CFrame.new(0, -0.35, 0), color = INK },
		{ name = "Flap", on = "LowerTorso", fit = true, size = V(0.5, 1.9, 0.08), at = CFrame.new(0, -1.25, -0.55), color = hide, mat = "Fabric" },
		{ name = "CuffL", on = "LeftLowerArm", fit = true, size = V(1.12, 0.32, 1.12), at = CFrame.new(0, -0.3, 0), color = IRON, mat = "Metal" },
		{ name = "CuffR", on = "RightLowerArm", fit = true, size = V(1.12, 0.32, 1.12), at = CFrame.new(0, -0.3, 0), color = IRON, mat = "Metal" },
		{ name = "Shaft", on = "RightHand", size = V(0.26, brute and 2.6 or 2.0, 0.26), at = CFrame.new(0, -3.4, 0) * A(rad(-12), 0, 0), color = WOOD, mat = "Wood" },
		{ name = "ClubHead", on = "Shaft", size = V(0.55, 1.0, 0.55), at = CFrame.new(0, -0.4, 0), color = WOOD, mat = "Wood" },
	}
	for i, off in { V(0.55, 0.1, 0), V(-0.55, -0.15, 0), V(0, 0.2, 0.55), V(0, -0.2, -0.55) } do
		table.insert(p, { name = "Spike" .. i, on = "ClubHead", size = V(0.14, 0.14, 0.14), at = CFrame.new(off), color = IRON, mat = "Metal" })
	end
	if brute then
		add(p, {
			{ name = "PadL", on = "LeftUpperArm", fit = true, size = V(1.25, 0.35, 1.25), at = CFrame.new(0, 0.42, 0), color = IRON, mat = "Metal" },
			{ name = "PadR", on = "RightUpperArm", fit = true, size = V(1.25, 0.35, 1.25), at = CFrame.new(0, 0.42, 0), color = IRON, mat = "Metal" },
		})
	end

	return {
		name = brute and "OniBrute" or "Oni",
		label = label,
		body = { head = skin, torso = skin, arms = skin, legs = dark },
		noFace = true,
		scale = brute and 1.6 or 1.1,
		pieces = p,
	}
end

Looks.Colors = { CRIMSON = CRIMSON }

return Looks
