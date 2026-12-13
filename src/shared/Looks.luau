--!strict
-- Character looks as pure data (art-direction 3.5, m3-spec 5.1). A look is a stock Roblox R15
-- body (HumanoidDescription scales and body colours) plus catalog wear and Part pieces.
--
-- Every wear, shirt, pants and face id is 0 in the repo (decision A4, M3-9): no catalog item is
-- used until the owner approves the shortlist. A piece with `unless = <slot>` is the Part
-- fallback for that slot and is built only while the slot's id is 0. Swapping in an approved
-- id is one edit here: set the id and its fallback piece drops out.
--
-- Piece fields:
--   name    unique name, later pieces can sit on it
--   on      body part name (Head, UpperTorso, RightHand, ...) or an earlier piece name
--   shape   "Block" (default), "Wedge", "Cylinder" or "Ball"
--   mesh    a SpecialMesh type on a Block: "Sphere" (an ellipsoid of the piece's size) or "Head"
--   fit     true: size is a multiple of the parent's size. false: size is in studs
--   size    Vector3
--   at      CFrame. Its position is in multiples of the parent's size, its rotation is used as is
--   color   Color3
--   mat     Enum.Material name, default SmoothPlastic
--   unless  a wear slot: built only while that slot's id is 0
--   sway    degrees: the client rocks this piece +- sway over 1.6 s (off in Low detail / Reduce motion)
--
-- Rules (art-direction 3.4): no bare box over 1 stud, one outline-breaking piece per look,
-- three tones plus skin, no Neon except oni eyes and the boss sigil, at most 14 pieces per
-- unit or oni and 24 for a boss (counted by a check).

local CharacterArt = require(script.Parent.CharacterArt)

export type Piece = {
	name: string,
	on: string,
	shape: string?,
	mesh: string?,
	fit: boolean?,
	size: Vector3,
	at: CFrame?,
	color: Color3,
	mat: string?,
	unless: string?,
	sway: number?,
}

export type Wear = {
	slot: string, -- "Hair" | "Hat" | "Face" | "Neck" | "Shoulders" | "Front" | "Back" | "Waist"
	id: number, -- catalog asset id. 0 = not chosen yet
	search: string, -- what to search for in the catalog (S12 shortlist)
}

export type Avatar = { height: number, width: number, depth: number, head: number, bodyType: number, proportion: number }

export type Look = {
	name: string,
	label: string,
	body: { head: Color3, torso: Color3, arms: Color3, legs: Color3 },
	noFace: boolean,
	scale: number,
	avatar: Avatar,
	shirt: number,
	pants: number,
	face: number,
	wear: { Wear },
	pieces: { Piece },
	budget: number,
	art: CharacterArt.Art?, -- painted clothing, face and generated meshes (shared/CharacterArt)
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

-- Oni body colour says its element (art-direction 3.5).
Looks.OniSkin = {
	Fire = C(196, 58, 48),
	Wind = C(70, 150, 118),
	Earth = C(170, 124, 62),
	Water = C(62, 98, 190),
}

local SKIN = C(232, 186, 150)
local CLOTH = C(38, 40, 48) -- ninja base
local TRIM = C(70, 74, 88) -- ninja mid tone
local STEEL = C(176, 182, 194)
local BONE = C(228, 218, 190)
local IRON = C(92, 94, 100)
local LEATHER = C(84, 58, 40)
local WOOD = C(96, 66, 44)
local PAPER = C(240, 234, 220)
local VERMIL = C(206, 52, 40)
local GOLD = C(214, 170, 58)
local EYE = C(255, 214, 70)
local HIDE = C(214, 160, 60)

local DOWN = A(rad(-90), 0, 0) -- a Wedge's thin end (-Z) pointing down
local UP = A(rad(90), 0, 0) -- a Wedge's thin end pointing up
local VERTICAL = A(0, 0, rad(90)) -- a Cylinder's axis (X) turned to Y

local NINJA_AVATAR: Avatar = { height = 1.00, width = 0.85, depth = 0.85, head = 1.00, bodyType = 0, proportion = 0 }

local function look(t: { [string]: any }): Look
	t.noFace = t.noFace == true
	t.scale = t.scale or 1
	t.shirt = t.shirt or 0
	t.pants = t.pants or 0
	t.face = t.face or 0
	t.wear = t.wear or {}
	t.budget = t.budget or 14
	return t :: any
end

-- ── Hero (lookbook and the catalog shortlist; players keep their own avatar) ──
function Looks.hero(): Look
	local p: { Piece } = {
		{ name = "Kasa", on = "Head", shape = "Cylinder", size = V(0.28, 3.0, 3.0), at = CFrame.new(0, 0.62, 0) * VERTICAL, color = C(196, 160, 96), mat = "Fabric", unless = "Hat" },
		{ name = "KasaTop", on = "Kasa", shape = "Cylinder", size = V(0.34, 1.5, 1.5), at = CFrame.new(0.9, 0, 0), color = C(170, 134, 76), mat = "Fabric", unless = "Hat" },
		{ name = "Mask", on = "Head", fit = true, size = V(1.04, 0.46, 1.04), at = CFrame.new(0, -0.27, 0), color = CLOTH, mat = "Fabric", unless = "Face" },
		{ name = "Scarf", on = "UpperTorso", fit = true, size = V(0.7, 0.22, 1.16), at = CFrame.new(0, 0.38, 0), color = VERMIL, mat = "Fabric", unless = "Neck" },
		{ name = "ScarfTail", on = "UpperTorso", size = V(0.34, 1.7, 0.08), at = CFrame.new(0.12, -0.14, 0.56) * A(rad(10), 0, rad(-6)), color = VERMIL, mat = "Fabric", unless = "Neck", sway = 6 },
		{ name = "Belt", on = "LowerTorso", fit = true, size = V(1.04, 0.8, 1.08), at = CFrame.new(0, 0.15, 0), color = LEATHER, mat = "Leather" },
		{ name = "Pack", on = "UpperTorso", fit = true, size = V(0.5, 0.5, 0.2), at = CFrame.new(0, -0.15, 0.6), color = LEATHER, mat = "Leather" },
	}
	-- The coin stack on the pack: the core loop on the hero's back.
	for i = 0, 3 do
		table.insert(p, { name = "Coin" .. i, on = "UpperTorso", shape = "Cylinder", size = V(0.16, 0.82, 0.82), at = CFrame.new(0, (-0.2 + i * 0.17) / 1.6, 0.98) * VERTICAL, color = GOLD, mat = "Metal" })
	end
	table.insert(p, { name = "Sheath", on = "LowerTorso", shape = "Cylinder", size = V(2.2, 0.16, 0.16), at = CFrame.new(-0.6, 0, 0.1) * A(0, rad(90), 0) * A(0, 0, rad(-18)), color = C(22, 22, 26), unless = "Back" })
	table.insert(p, { name = "SheathTip", on = "Sheath", shape = "Wedge", size = V(0.16, 0.16, 0.3), at = CFrame.new(-0.56, 0, 0) * A(0, rad(90), 0), color = C(22, 22, 26), unless = "Back" })
	table.insert(p, { name = "Guard", on = "Sheath", shape = "Cylinder", size = V(0.07, 0.36, 0.36), at = CFrame.new(0.42, 0, 0), color = GOLD, mat = "Metal", unless = "Back" })
	return look({
		name = "Hero",
		label = "Hero",
		avatar = { height = 1.05, width = 0.90, depth = 0.90, head = 1.00, bodyType = 0, proportion = 0 },
		body = { head = SKIN, torso = CLOTH, arms = CLOTH, legs = CLOTH },
		wear = {
			{ slot = "Hat", id = 0, search = "straw kasa hat / ronin straw hat" },
			{ slot = "Face", id = 0, search = "black ninja mask, lower face cloth" },
			{ slot = "Hair", id = 0, search = "black short messy anime hair (shows under the hat)" },
			{ slot = "Neck", id = 0, search = "long red scarf" },
			{ slot = "Back", id = 0, search = "sheathed katana back accessory" },
		},
		pieces = p,
	})
end

-- ── Element ninja: one builder for all four; only the accent and the weapon change ──
local WEAPONS: { [string]: { Piece } } = {
	-- Twin kunai held ready, blades up and out from each hand (measured on a live rig: the
	-- left blade's top end sits outside the hand with a +roll): two spikes off the outline (V8
	-- silhouette test; hanging tips-down they vanished into the legs at 64 px).
	Fire = {
		{ name = "KunaiL", on = "LeftHand", size = V(0.1, 1.4, 0.24), at = CFrame.new(-0.4, 1.9, -0.1) * A(0, 0, rad(45)), color = STEEL, mat = "Metal" },
		{ name = "KunaiR", on = "RightHand", size = V(0.1, 1.4, 0.24), at = CFrame.new(0.4, 1.9, -0.1) * A(0, 0, rad(-45)), color = STEEL, mat = "Metal" },
	},
	-- Open war fan slung over the right shoulder: a round shape above the outline. The accent
	-- rim sits behind the paper, so from the back the fan is an element-coloured disc.
	Wind = {
		{ name = "Fan", on = "UpperTorso", shape = "Cylinder", size = V(0.06, 2.1, 2.1), at = CFrame.new(0.9, 1.25, 0.7) * A(0, rad(90), 0), color = PAPER, mat = "Fabric" },
		{ name = "FanRim", on = "Fan", shape = "Cylinder", size = V(0.04, 2.3, 2.3), at = CFrame.new(-0.05, 0, 0), color = C(0, 0, 0), mat = "Fabric" },
	},
	-- Bo staff held upright in the right hand, foot near the ground, top above the head.
	-- Offsets in `at` are fractions of the parent part's size (Rig.addPiece), so 3.4 on a
	-- 0.3-stud hand is 1 stud up, and 0.27 on the 6-stud staff is 1.6 studs along it.
	Earth = {
		{ name = "Staff", on = "RightHand", shape = "Cylinder", size = V(6.0, 0.3, 0.3), at = CFrame.new(0.15, 3.4, -0.25) * VERTICAL, color = WOOD, mat = "Wood" },
		{ name = "BandA", on = "Staff", shape = "Cylinder", size = V(0.2, 0.38, 0.38), at = CFrame.new(0.27, 0, 0), color = IRON, mat = "Metal" },
		{ name = "BandB", on = "Staff", shape = "Cylinder", size = V(0.2, 0.38, 0.38), at = CFrame.new(-0.27, 0, 0), color = IRON, mat = "Metal" },
	},
	-- Naginata on the back: long shaft, blade and a tapered tip.
	Water = {
		{ name = "Shaft", on = "UpperTorso", shape = "Cylinder", size = V(4.2, 0.18, 0.18), at = CFrame.new(0, 0, 0.75) * A(0, 0, rad(70)), color = WOOD, mat = "Wood" },
		{ name = "Blade", on = "Shaft", size = V(0.9, 0.24, 0.06), at = CFrame.new(0.6, 0, 0) * A(0, 0, rad(-6)), color = STEEL, mat = "Metal" },
		{ name = "BladeTip", on = "Blade", shape = "Wedge", size = V(0.06, 0.24, 0.5), at = CFrame.new(0.78, 0, 0) * A(0, rad(-90), 0), color = STEEL, mat = "Metal" },
	},
}

-- The base weapon pieces of each element ninja: a unit kit removes them (m5-spec 4.1).
Looks.WEAPON_NAMES = {} :: { [string]: { string } }
for element, list in WEAPONS do
	local names = {}
	for _, piece in list do
		table.insert(names, piece.name)
	end
	Looks.WEAPON_NAMES[element] = names
end

-- Rarity trim (m5-spec 4.1). Returns pieces to remove and pieces to add. Bracers replace the
-- cloth wraps (no extra pieces); a Rare also drops one headband tail so it stays at 14 Parts
-- with its kit (A123). Epic adds a short mantle; Legendary gold bracers, a long mantle, two
-- brow crests and a gold knot.
function Looks.rarityTrim(rarity: string, accent: Color3): ({ string }, { Piece })
	if rarity == "Common" then
		return {}, {}
	end
	local dark = accent:Lerp(Color3.new(0, 0, 0), 0.35)
	local gold = rarity == "Legendary"
	local metal = if gold then GOLD else STEEL
	local remove = { "WrapL", "WrapR" }
	local add: { Piece } = {
		{ name = "BracerL", on = "LeftLowerArm", fit = true, size = V(1.12, 0.42, 1.12), at = CFrame.new(0, -0.26, 0), color = metal, mat = "Metal" },
		{ name = "BracerR", on = "RightLowerArm", fit = true, size = V(1.12, 0.42, 1.12), at = CFrame.new(0, -0.26, 0), color = metal, mat = "Metal" },
	}
	if rarity == "Rare" then
		table.insert(remove, "BandTailR")
	elseif rarity == "Epic" then
		table.insert(add, { name = "Mantle", on = "UpperTorso", size = V(1.7, 1.3, 0.08), at = CFrame.new(0, -0.15, 0.56), color = dark, mat = "Fabric", sway = 4 })
	else
		table.insert(add, { name = "Mantle", on = "UpperTorso", size = V(1.8, 2.6, 0.08), at = CFrame.new(0, -0.55, 0.56), color = dark, mat = "Fabric", sway = 4 })
		table.insert(add, { name = "CrestL", on = "Head", size = V(0.1, 0.55, 0.1), at = CFrame.new(-0.28, 0.62, -0.42) * A(0, 0, rad(22)), color = GOLD, mat = "Metal" })
		table.insert(add, { name = "CrestR", on = "Head", size = V(0.1, 0.55, 0.1), at = CFrame.new(0.28, 0.62, -0.42) * A(0, 0, rad(-22)), color = GOLD, mat = "Metal" })
		table.insert(add, { name = "Knot", on = "LowerTorso", size = V(0.42, 0.42, 0.3), at = CFrame.new(0, 0.12, -0.6), color = GOLD, mat = "Metal" })
	end
	return remove, add
end

function Looks.ninja(label: string, element: string): Look
	local accent = Looks.Element[element]
	assert(accent, `Looks.ninja: unknown element {element}`)
	local p: { Piece } = {
		-- The element signal: band, two tails, sash, sash tail and shoulder pads in the element
		-- colour. The pads are what reads from the match camera at phone size (V9).
		{ name = "Hood", on = "Head", shape = "Ball", size = V(1.46, 1.46, 1.46), at = CFrame.new(0, 0.1, 0.22), color = CLOTH, mat = "Fabric", unless = "Hat" },
		{ name = "Mask", on = "Head", fit = true, size = V(1.04, 0.46, 1.04), at = CFrame.new(0, -0.27, 0), color = CLOTH, mat = "Fabric", unless = "Face" },
		{ name = "Headband", on = "Head", shape = "Cylinder", fit = true, size = V(0.12, 1.26, 1.26), at = CFrame.new(0, 0.22, 0.18) * VERTICAL, color = accent, mat = "Fabric" },
		{ name = "BandTailL", on = "Head", size = V(0.14, 0.7, 0.06), at = CFrame.new(-0.1, 0.0, 0.88) * A(rad(-25), 0, rad(14)), color = accent, mat = "Fabric", sway = 8 },
		{ name = "BandTailR", on = "Head", size = V(0.14, 0.58, 0.06), at = CFrame.new(0.1, 0.02, 0.88) * A(rad(-25), 0, rad(-14)), color = accent, mat = "Fabric", sway = 8 },
		{ name = "Sash", on = "LowerTorso", fit = true, size = V(1.05, 0.9, 1.08), at = CFrame.new(0, 0.1, 0), color = accent, mat = "Fabric" },
		{ name = "SashTail", on = "LowerTorso", size = V(0.3, 1.1, 0.08), at = CFrame.new(-0.32, -1.45, -0.56) * A(0, 0, rad(6)), color = accent, mat = "Fabric", sway = 6 },
		{ name = "ShoulderL", on = "LeftUpperArm", fit = true, size = V(1.12, 0.3, 1.12), at = CFrame.new(0, 0.38, 0), color = accent, mat = "Fabric" },
		{ name = "ShoulderR", on = "RightUpperArm", fit = true, size = V(1.12, 0.3, 1.12), at = CFrame.new(0, 0.38, 0), color = accent, mat = "Fabric" },
		{ name = "WrapL", on = "LeftLowerArm", fit = true, size = V(1.06, 0.3, 1.06), at = CFrame.new(0, -0.28, 0), color = TRIM, mat = "Fabric" },
		{ name = "WrapR", on = "RightLowerArm", fit = true, size = V(1.06, 0.3, 1.06), at = CFrame.new(0, -0.28, 0), color = TRIM, mat = "Fabric" },
	}
	for _, w in WEAPONS[element] do
		local piece = table.clone(w)
		if piece.name == "FanRim" then
			piece.color = accent
		end
		table.insert(p, piece)
	end
	return look({
		name = "Ninja",
		label = label,
		avatar = NINJA_AVATAR,
		body = { head = SKIN, torso = CLOTH, arms = CLOTH, legs = CLOTH },
		wear = {
			{ slot = "Hat", id = 0, search = "black ninja hood / shinobi cowl (open face)" },
			{ slot = "Face", id = 0, search = "black ninja mask, lower face cloth" },
		},
		pieces = p,
	})
end

-- ── Oni ──
-- Two-part horn: a base and a Wedge tip, turned outward by `lean` degrees.
local function horn(p: { Piece }, side: string, x: number, size: number, lean: number, color: Color3, tipColor: Color3?)
	local sx = if side == "L" then -1 else 1
	table.insert(p, { name = "Horn" .. side, on = "Head", size = V(0.26, 0.4, 0.26) * size, at = CFrame.new(x * sx, 0.62, 0) * A(0, 0, rad(-lean * sx)), color = color, mat = "SmoothPlastic", unless = "Hat" })
	table.insert(p, { name = "Horn" .. side .. "Tip", on = "Horn" .. side, shape = "Wedge", size = V(0.2, 0.2, 0.44) * size, at = CFrame.new(0, 1.0, 0) * A(0, 0, rad(-12 * sx)) * UP, color = tipColor or color, unless = "Hat" })
end

local function eyes(p: { Piece }, width: number)
	-- Glowing slits: the one Neon allowed on oni.
	table.insert(p, { name = "EyeL", on = "Head", size = V(width, 0.08, 0.04), at = CFrame.new(-0.19, 0.06, -0.51) * A(0, 0, rad(-10)), color = EYE, mat = "Neon" })
	table.insert(p, { name = "EyeR", on = "Head", size = V(width, 0.08, 0.04), at = CFrame.new(0.19, 0.06, -0.51) * A(0, 0, rad(10)), color = EYE, mat = "Neon" })
end

-- Regular oni carry no cuffs or wraps (7.4 fix 2, m3 review H1, A81): 3 parts and about
-- 80 draw calls fewer on a 60 oni scene. The boss keeps its full set.
local function grunt(label: string, element: string): Look
	local skin = Looks.OniSkin[element]
	local p: { Piece } = {}
	horn(p, "L", 0.3, 1, 18, BONE)
	horn(p, "R", 0.3, 1, 18, BONE)
	eyes(p, 0.22)
	table.insert(p, { name = "TuskL", on = "Head", shape = "Wedge", size = V(0.08, 0.08, 0.24), at = CFrame.new(-0.18, -0.22, -0.52) * UP, color = BONE })
	table.insert(p, { name = "TuskR", on = "Head", shape = "Wedge", size = V(0.08, 0.08, 0.24), at = CFrame.new(0.18, -0.22, -0.52) * UP, color = BONE })
	table.insert(p, { name = "Sash", on = "UpperTorso", fit = true, size = V(0.16, 1.25, 1.08), at = A(0, 0, rad(40)), color = Looks.Element[element], mat = "Fabric" })
	-- Club held low in the right hand: shaft and a thicker head at the bottom end.
	-- Club raised in the right hand, head up (held low, it sank into the ground).
	table.insert(p, { name = "Shaft", on = "RightHand", shape = "Cylinder", size = V(2.0, 0.26, 0.26), at = CFrame.new(0, 2.4, -0.6) * A(rad(-25), 0, 0) * VERTICAL, color = WOOD, mat = "Wood" })
	table.insert(p, { name = "ClubHead", on = "Shaft", shape = "Cylinder", size = V(1.0, 0.6, 0.6), at = CFrame.new(0.6, 0, 0), color = WOOD, mat = "Wood" })
	return look({
		name = "OniGrunt",
		label = label,
		noFace = true,
		scale = 1.05,
		avatar = { height = 0.95, width = 1.00, depth = 1.00, head = 1.00, bodyType = 0, proportion = 0 },
		body = { head = skin, torso = skin, arms = skin, legs = skin:Lerp(Color3.new(0, 0, 0), 0.35) },
		wear = {
			{ slot = "Hat", id = 0, search = "oni horns / demon horns, bone colour, short" },
			{ slot = "Hair", id = 0, search = "wild black spiky hair" },
		},
		pieces = p,
	})
end

local function runner(label: string, element: string): Look
	local skin = Looks.OniSkin[element]:Lerp(Color3.new(1, 1, 1), 0.12)
	local p: { Piece } = {
		{ name = "Horn", on = "Head", size = V(0.22, 0.36, 0.22), at = CFrame.new(0.15, 0.6, -0.05) * A(0, 0, rad(-10)), color = BONE, unless = "Hat" },
		{ name = "HornTip", on = "Horn", shape = "Wedge", size = V(0.16, 0.16, 0.4), at = CFrame.new(0, 1.0, 0) * UP, color = BONE, unless = "Hat" },
	}
	eyes(p, 0.2)
	table.insert(p, { name = "Sash", on = "UpperTorso", fit = true, size = V(0.12, 1.25, 1.08), at = A(0, 0, rad(-40)), color = Looks.Element[element], mat = "Fabric" })
	-- Long thin tail streaming behind: the speed read.
	table.insert(p, { name = "SashTail", on = "LowerTorso", size = V(0.25, 1.8, 0.06), at = CFrame.new(0.25, -2.2, 0.58) * A(rad(18), 0, 0), color = Looks.Element[element], mat = "Fabric", sway = 12 })
	table.insert(p, { name = "DaggerL", on = "LeftHand", shape = "Wedge", size = V(0.06, 0.18, 0.8), at = CFrame.new(0, -1.8, -0.1) * DOWN, color = BONE })
	table.insert(p, { name = "DaggerR", on = "RightHand", shape = "Wedge", size = V(0.06, 0.18, 0.8), at = CFrame.new(0, -1.8, -0.1) * DOWN, color = BONE })
	return look({
		name = "OniRunner",
		label = label,
		noFace = true,
		scale = 0.9,
		avatar = { height = 0.90, width = 0.70, depth = 0.75, head = 0.95, bodyType = 0, proportion = 0 },
		body = { head = skin, torso = skin, arms = skin, legs = skin:Lerp(Color3.new(0, 0, 0), 0.35) },
		wear = {
			{ slot = "Hat", id = 0, search = "single small demon horn / one-horn headband" },
			{ slot = "Face", id = 0, search = "half oni mask or bandana mask" },
		},
		pieces = p,
	})
end

local function brute(label: string, element: string): Look
	local skin = Looks.OniSkin[element]:Lerp(Color3.new(0, 0, 0), 0.12)
	local p: { Piece } = {}
	horn(p, "L", 0.34, 1.35, 26, BONE)
	horn(p, "R", 0.34, 1.35, 26, BONE)
	eyes(p, 0.24)
	table.insert(p, { name = "PadL", on = "LeftUpperArm", fit = true, size = V(1.3, 0.4, 1.3), at = CFrame.new(0, 0.42, 0), color = IRON, mat = "Metal", unless = "Shoulders" })
	table.insert(p, { name = "PadR", on = "RightUpperArm", fit = true, size = V(1.3, 0.4, 1.3), at = CFrame.new(0, 0.42, 0), color = IRON, mat = "Metal", unless = "Shoulders" })
	table.insert(p, { name = "Sash", on = "UpperTorso", fit = true, size = V(0.3, 1.25, 1.08), at = A(0, 0, rad(40)), color = Looks.Element[element], mat = "Fabric" })
	-- Two-handed kanabo: long shaft, a heavy head, an iron cap band.
	table.insert(p, { name = "Shaft", on = "RightHand", shape = "Cylinder", size = V(2.6, 0.3, 0.3), at = CFrame.new(0, 3.0, -0.6) * A(rad(-30), 0, rad(-25)) * VERTICAL, color = WOOD, mat = "Wood" })
	table.insert(p, { name = "KanaboHead", on = "Shaft", shape = "Cylinder", size = V(1.6, 0.8, 0.8), at = CFrame.new(0.7, 0, 0), color = C(60, 42, 34), mat = "Wood" })
	return look({
		name = "OniBrute",
		label = label,
		noFace = true,
		scale = 1.6,
		avatar = { height = 1.00, width = 1.00, depth = 1.00, head = 0.95, bodyType = 0, proportion = 0 },
		body = { head = skin, torso = skin, arms = skin, legs = skin:Lerp(Color3.new(0, 0, 0), 0.35) },
		wear = {
			{ slot = "Hat", id = 0, search = "large oni horns, bone colour" },
			{ slot = "Shoulders", id = 0, search = "iron spiked pauldrons / samurai shoulder armor, dark" },
			{ slot = "Hair", id = 0, search = "wild black mane hair, long" },
		},
		pieces = p,
	})
end

-- M6 (m6-spec 6.1). Tobi: the Kakeri rig at 0.9 with two cloth streamers on the back, skin
-- (96, 150, 170) with a little of the element skin so the element still reads. 10 pieces.
local function leaper(label: string, element: string): Look
	local l = runner(label, element)
	local skin = C(96, 150, 170):Lerp(Looks.OniSkin[element], 0.3)
	l.name = "OniLeaper"
	l.scale = 0.9
	l.body = { head = skin, torso = skin, arms = skin, legs = skin:Lerp(Color3.new(0, 0, 0), 0.35) }
	for i, x in { -0.3, 0.3 } do
		table.insert(l.pieces, { name = "Streamer" .. i, on = "UpperTorso", size = V(0.22, 1.6, 0.05), at = CFrame.new(x, -0.4, 0.62) * A(rad(22), 0, rad(if i == 1 then 8 else -8)), color = Looks.Element[element], mat = "Fabric", sway = 14 })
	end
	return l
end

-- Kanabo: the brute rig at 1.45 with one studded club (handle, head, studs strip), skin
-- (120, 60, 40) with a little of the element skin. 12 pieces.
local function breaker(label: string, element: string): Look
	local l = brute(label, element)
	local skin = C(120, 60, 40):Lerp(Looks.OniSkin[element], 0.3)
	l.name = "OniBreaker"
	l.scale = 1.45
	l.body = { head = skin, torso = skin, arms = skin, legs = skin:Lerp(Color3.new(0, 0, 0), 0.35) }
	local keep = {}
	for _, p in l.pieces do
		if p.name ~= "Shaft" and p.name ~= "KanaboHead" then
			table.insert(keep, p)
		end
	end
	table.insert(keep, { name = "Shaft", on = "RightHand", shape = "Cylinder", size = V(2.4, 0.32, 0.32), at = CFrame.new(0, 2.8, -0.6) * A(rad(-30), 0, rad(-25)) * VERTICAL, color = WOOD, mat = "Wood" })
	table.insert(keep, { name = "KanaboHead", on = "Shaft", size = V(1.8, 0.9, 0.9), at = CFrame.new(0.75, 0, 0), color = C(52, 40, 34), mat = "Wood" })
	table.insert(keep, { name = "Studs", on = "KanaboHead", size = V(1.6, 1.0, 0.3), at = CFrame.new(0, 0, 0), color = IRON, mat = "Metal" })
	l.pieces = keep
	return l
end

local function boss(label: string, element: string): Look
	local skin = Looks.OniSkin[element]:Lerp(Color3.new(0, 0, 0), 0.25)
	local accent = Looks.Element[element]
	local p: { Piece } = {}
	-- Long curved horns: four stacked pieces each, each smaller and turned in, gold tip.
	for _, side in { "L", "R" } do
		local sx = if side == "L" then -1 else 1
		table.insert(p, { name = "Horn" .. side .. "1", on = "Head", size = V(0.34, 0.5, 0.34), at = CFrame.new(0.36 * sx, 0.62, 0) * A(0, 0, rad(-34 * sx)), color = BONE, unless = "Hat" })
		table.insert(p, { name = "Horn" .. side .. "2", on = "Horn" .. side .. "1", size = V(0.28, 0.5, 0.28), at = CFrame.new(0, 0.9, 0) * A(0, 0, rad(16 * sx)), color = BONE, unless = "Hat" })
		table.insert(p, { name = "Horn" .. side .. "3", on = "Horn" .. side .. "2", size = V(0.22, 0.45, 0.22), at = CFrame.new(0, 0.9, 0) * A(0, 0, rad(14 * sx)), color = BONE, unless = "Hat" })
		table.insert(p, { name = "Horn" .. side .. "4", on = "Horn" .. side .. "3", shape = "Wedge", size = V(0.18, 0.18, 0.45), at = CFrame.new(0, 0.95, 0) * A(0, 0, rad(12 * sx)) * UP, color = GOLD, mat = "Metal", unless = "Hat" })
	end
	eyes(p, 0.26)
	-- Chest sigil: the one allowed glow on the boss.
	table.insert(p, { name = "Sigil", on = "UpperTorso", shape = "Cylinder", size = V(0.05, 0.5, 0.5), at = CFrame.new(0, 0.1, -0.52) * A(0, rad(90), 0), color = accent, mat = "Neon" })
	-- Rope belt with three paper strips.
	table.insert(p, { name = "Rope", on = "LowerTorso", fit = true, size = V(1.1, 0.9, 1.12), at = CFrame.new(0, 0.2, 0), color = PAPER, mat = "Fabric" })
	for i, x in { -0.25, 0, 0.25 } do
		table.insert(p, { name = "Shide" .. i, on = "LowerTorso", size = V(0.16, 0.5, 0.04), at = CFrame.new(x, -0.9, -0.57) * A(0, 0, rad(if i == 2 then 0 else 8 * (i - 2))), color = PAPER, mat = "Fabric" })
	end
	-- Sode shoulder plates.
	table.insert(p, { name = "SodeL", on = "LeftUpperArm", fit = true, size = V(1.2, 0.36, 1.2), at = CFrame.new(-0.12, 0.3, 0) * A(0, 0, rad(28)), color = C(30, 28, 34), mat = "Metal", unless = "Shoulders" })
	table.insert(p, { name = "SodeR", on = "RightUpperArm", fit = true, size = V(1.2, 0.36, 1.2), at = CFrame.new(0.12, 0.3, 0) * A(0, 0, rad(-28)), color = C(30, 28, 34), mat = "Metal", unless = "Shoulders" })
	-- Back banner in the element colour.
	table.insert(p, { name = "Pole", on = "UpperTorso", shape = "Cylinder", size = V(5, 0.16, 0.16), at = CFrame.new(0.3, 0.9, 0.7) * VERTICAL, color = WOOD, mat = "Wood", unless = "Back" })
	table.insert(p, { name = "Flag", on = "Pole", size = V(3, 1.4, 0.06), at = CFrame.new(0.2, -4.6, 0), color = accent, mat = "Fabric", unless = "Back", sway = 5 })
	-- Great kanabo with a gold band.
	table.insert(p, { name = "Shaft", on = "RightHand", shape = "Cylinder", size = V(3.4, 0.36, 0.36), at = CFrame.new(0, 3.8, -0.6) * A(rad(-25), 0, rad(-30)) * VERTICAL, color = WOOD, mat = "Wood" })
	table.insert(p, { name = "KanaboHead", on = "Shaft", shape = "Cylinder", size = V(2.2, 1.1, 1.1), at = CFrame.new(0.7, 0, 0), color = C(44, 32, 28), mat = "Wood" })
	table.insert(p, { name = "GoldBand", on = "KanaboHead", shape = "Cylinder", size = V(0.2, 1.2, 1.2), at = CFrame.new(-0.3, 0, 0), color = GOLD, mat = "Metal" })
	return look({
		name = "OniBoss",
		label = label,
		noFace = true,
		scale = 2.4,
		budget = 24,
		avatar = { height = 1.05, width = 1.00, depth = 1.00, head = 0.95, bodyType = 0, proportion = 0 },
		body = { head = skin, torso = skin, arms = skin, legs = C(30, 28, 34) },
		wear = {
			{ slot = "Face", id = 0, search = "red oni mask / hannya mask" },
			{ slot = "Hat", id = 0, search = "kabuto samurai helmet with horns, dark" },
			{ slot = "Shoulders", id = 0, search = "large samurai sode shoulder armor, dark with gold trim" },
			{ slot = "Back", id = 0, search = "tattered dark cape or war banner on back" },
		},
		pieces = p,
	})
end

local ONI = { gaki = grunt, kakeri = runner, dozan = brute, boss = boss, tobi = leaper, kanabo = breaker }

-- typeId: an Oni.types id (gaki, kakeri, dozan, boss). element: Fire | Wind | Earth | Water.
function Looks.oni(typeId: string, label: string, element: string): Look
	local make = ONI[typeId]
	assert(make, `Looks.oni: unknown type {typeId}`)
	assert(Looks.OniSkin[element], `Looks.oni: unknown element {element}`)
	local l = make(label, element)
	Looks.dress(l, (CharacterArt.oni :: any)[typeId])
	return l
end

-- Gives a look its CharacterArt. A painted face may bring its own head colour (a hood).
function Looks.dress(l: Look, art: CharacterArt.Art?)
	l.art = art
	if art and art.face ~= 0 and art.head then
		l.body.head = art.head
	end
end

-- Is this wear slot still empty (so its `unless` fallback pieces build)?
function Looks.slotEmpty(l: Look, slot: string): boolean
	for _, w in l.wear do
		if w.slot == slot and w.id ~= 0 then
			return false
		end
	end
	return true
end

-- The pieces Rig builds for a look (fallbacks drop out once their slot has an id, and pieces
-- that live CharacterArt stands in for drop out too), then the pieces only the art look wears.
function Looks.built(l: Look): { Piece }
	local out = {}
	local art = CharacterArt.dropped(l.art)
	for _, p in l.pieces do
		if (p.unless == nil or Looks.slotEmpty(l, p.unless)) and not art[p.name] then
			table.insert(out, p)
		end
	end
	for _, p in CharacterArt.added(l.art) do
		table.insert(out, p)
	end
	return out
end

Looks.Colors = { CRIMSON = C(186, 36, 46), VERMIL = VERMIL }

return Looks
