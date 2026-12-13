--!strict
-- The character proof (ART-2): painted classic clothing and faces, and Roblox-generated meshes,
-- for one ninja (Kaen) and one oni (gaki). Pure data; server/Core/Rig builds it.
--
-- Every id is 0 until the owner's proof batch is uploaded (ART-3). With an id at 0 nothing
-- changes: the look keeps its Part pieces. Setting an id swaps that one thing in and drops the
-- Part pieces it stands in for. A mesh that fails to load builds those pieces instead.
--
-- Images: art/characters/*.png, painted by art/characters/paint.py (Roblox's 585 x 559 shirt
-- and pants template; 256 x 256 faces). Upload each as an Image (Decal) asset and put the image
-- id here: the Rig makes Shirt and Pants instances from them, so no catalog clothing (and no
-- Robux) is needed.
-- Meshes: the generator's own mesh and texture ids (`mesh`, `texture`), made into a MeshPart
-- with AssetService; or a Model asset holding one MeshPart (`model`), loaded with InsertService.
-- Either way once per server, then cloned for every rig.

export type Mesh = {
	name: string, -- the part's name (FarBuild reads "Hood"; weapons keep their piece names)
	on: string, -- body part, or a piece built before it
	model: number, -- Model asset id holding one MeshPart. 0 = none
	mesh: number?, -- or: mesh asset id (used when set, before `model`)
	texture: number?, -- its texture image id
	size: Vector3?, -- studs. nil keeps the asset's own size
	at: CFrame?, -- as Looks pieces: position in multiples of the parent's size, rotation as is
	color: Color3?, -- Color on the MeshPart. It shows on a mesh with no texture (a textured one ignores it)
	-- Tints the texture: the Rig swaps TextureID for the SurfaceAppearance of the same name in
	-- shared/CharacterSkins.model.json (scripts cannot set ColorMap, only clone one) and sets
	-- its Color. The generator made the hood grey; Kaen's is charcoal.
	tint: Color3?,
	mat: string?, -- Enum.Material name. nil keeps the MeshPart's own
	replaces: { string }, -- Part pieces this mesh stands in for
	prompt: string, -- what was asked of the mesh generator (kept for the next batch)
	-- Looks pieces welded on this mesh (studs on a club). Built only when the mesh loads.
	pieces: { any }?,
}

export type Art = {
	shirt: number, -- image asset ids. 0 = not uploaded yet
	pants: number,
	face: number,
	-- Part pieces each painted image stands in for (dropped while that id is set).
	drops: { shirt: { string }?, pants: { string }?, face: { string }? },
	meshes: { Mesh },
	-- Head colour while the face image is set: a painted hood is the head itself, so it cannot
	-- float or gap. nil keeps the look's own head colour.
	head: Color3?,
	-- Looks pieces only the art look wears (built while any id of the art is set).
	adds: { any }?,
}

local V = Vector3.new
local A = CFrame.Angles
local C = Color3.fromRGB
local rad = math.rad

local CharacterArt = {}

-- `at` for something held in a hand: turned by `rot`, with the point `along` studs down its own
-- Y axis from its middle sitting in the hand. `hand` is the hand's size at scale 1 (a piece's
-- position is in multiples of its parent's size).
local function held(rot: CFrame, along: number, hand: Vector3, nudge: Vector3?): CFrame
	local shift = rot * V(0, along, 0)
	local n = nudge or Vector3.zero
	return CFrame.new(shift.X / hand.X + n.X, shift.Y / hand.Y + n.Y, shift.Z / hand.Z + n.Z) * rot
end

local FIRE = C(226, 98, 42) -- Looks.Element.Fire
local HOOD = C(38, 40, 48) -- the ninja cloth (Looks CLOTH, paint.py CLOTH)
local IRON_LIGHT, IRON_DARK = C(168, 172, 180), C(70, 72, 80)

-- Kaen's kunai: one generated mesh, held in a reverse grip in each hand, the blades flared out
-- and down from the hips with their flat faces to the front and back. That is the shape that
-- still reads at the match camera (30 studs, from above); held along the arm they vanished.
local NINJA_HAND = V(0.85, 0.3, 0.85) -- R15 hand at width 0.85 (Looks NINJA_AVATAR)
local KUNAI_MESH, KUNAI_TEXTURE = 108861030109502, 123783457661067
local KUNAI_PROMPT = "a single ninja kunai throwing knife, pointing straight up: broad flat leaf-shaped steel blade with a centre ridge, short handle wrapped in dark cloth, round iron ring pommel; stylized low poly, 300 triangles"
local function kunai(side: number): Mesh -- side: 1 right, -1 left
	local name = if side > 0 then "KunaiR" else "KunaiL"
	return {
		name = name,
		on = if side > 0 then "RightHand" else "LeftHand",
		model = 0,
		mesh = KUNAI_MESH,
		texture = KUNAI_TEXTURE,
		size = V(0.56, 2.0, 0.16),
		at = held(A(0, 0, rad(180 + side * 48)) * A(rad(-8), 0, 0), 0.58, NINJA_HAND),
		replaces = { name },
		prompt = KUNAI_PROMPT,
	}
end

-- The gaki's kanabo: a generated bat shape with no texture (it came out pink), coloured as
-- wood, with iron studs, two iron bands and a cord grip as Part pieces on it. Each stud piece
-- is one square slab set across the club: only its four corners stand out of the wood, so one
-- Part gives four blunt studs. Slabs alternate by 45 degrees. `r` is the club's radius there.
local KANABO_LENGTH, KANABO_WIDTH = 4.3, 0.86
local function kanaboPieces(): { any }
	local out: { any } = {}
	for i, row in { { 0.42, 0.405 }, { 0.31, 0.39 }, { 0.20, 0.36 }, { 0.09, 0.325 }, { -0.02, 0.28 } } do
		local w = (row[2] + 0.09) * math.sqrt(2) -- corners 0.09 studs proud of the wood
		table.insert(out, { name = "Stud" .. i, on = "Kanabo", size = V(w, 0.2, w), at = CFrame.new(0, row[1], 0) * A(0, rad(if i % 2 == 0 then 45 else 0), 0), color = IRON_LIGHT })
	end
	table.insert(out, { name = "CapTop", on = "Kanabo", shape = "Cylinder", size = V(0.1, 0.84, 0.84), at = CFrame.new(0, 0.478, 0) * A(0, 0, rad(90)), color = IRON_DARK })
	table.insert(out, { name = "CapLow", on = "Kanabo", shape = "Cylinder", size = V(0.12, 0.58, 0.58), at = CFrame.new(0, -0.115, 0) * A(0, 0, rad(90)), color = IRON_DARK })
	table.insert(out, { name = "Grip", on = "Kanabo", shape = "Cylinder", size = V(0.95, 0.3, 0.3), at = CFrame.new(0, -0.335, 0) * A(0, 0, rad(90)), color = C(34, 32, 36), mat = "Fabric" })
	return out
end

CharacterArt.units = {
	kaen = {
		shirt = 133418092103494, -- art/characters/kaen_shirt.png
		pants = 70568827995154, -- art/characters/kaen_pants.png
		face = 118921833156122, -- art/characters/kaen_face.png (the eye opening of the hood)
		head = HOOD,
		drops = {
			-- painted forearm wraps and the fire obi; the flat shoulder slabs and the loose
			-- strip in front are gone for good
			shirt = { "WrapL", "WrapR", "Sash", "SashTail", "ShoulderL", "ShoulderR" },
			-- the hood and mask are the painted head; the scarf carries the element colour
			face = { "Mask", "Hood", "Headband", "BandTailL", "BandTailR" },
		},
		-- A fire scarf round the neck, knotted at the nape, two tails flying behind: the
		-- element colour from every side, and the far build keeps it (FarBuild size rule).
		adds = {
			{ name = "Scarf", on = "UpperTorso", mesh = "Sphere", size = V(1.5, 0.46, 1.2), at = CFrame.new(0, 0.5, 0), color = FIRE, mat = "Fabric" },
			{ name = "ScarfKnot", on = "UpperTorso", shape = "Ball", size = V(0.36, 0.36, 0.36), at = CFrame.new(0.15, 0.5, 0.64), color = FIRE, mat = "Fabric" },
			{ name = "ScarfTailL", on = "UpperTorso", size = V(0.34, 1.5, 0.07), at = CFrame.new(0.147, 0.103, 1.153) * A(rad(-35), 0, 0) * A(0, 0, rad(-6)), color = FIRE, mat = "Fabric", sway = 6 },
			{ name = "ScarfTailR", on = "UpperTorso", size = V(0.28, 1.1, 0.07), at = CFrame.new(0.21, 0.29, 1.18) * A(rad(-55), 0, 0) * A(0, 0, rad(10)), color = FIRE, mat = "Fabric", sway = 8 },
		},
		meshes = { kunai(1), kunai(-1) },
	} :: Art,
}

CharacterArt.oni = {
	gaki = {
		shirt = 94377057433223, -- art/characters/gaki_shirt.png (bare skin in clean lines, straw rope, iron bracers)
		pants = 96014122414433, -- art/characters/gaki_pants.png (tiger hide at the hips)
		face = 133221521332607, -- art/characters/gaki_face.png (brow, snarl, tusks; the Neon eye slits stay)
		drops = {
			shirt = { "Sash" }, -- the painted rope
			face = { "TuskL", "TuskR" }, -- painted tusks
		},
		meshes = {
			{
				name = "Horns",
				on = "Head",
				model = 0,
				mesh = 136572287776594,
				texture = 100642844399377,
				-- large enough to stand clear of the hair
				size = V(1.24, 0.79, 0.92) * 1.35,
				at = CFrame.new(0, 0.74, -0.04),
				replaces = { "HornL", "HornLTip", "HornR", "HornRTip" },
				prompt = "stylized low poly pair of short curved oni horns, bone white with darker ridged bases, to sit on top of a blocky Roblox head",
			},
			{
				-- A wild black mane. No texture (it came out grey with a white block inside):
				-- coloured black, and sized so its inner block hides in the head.
				name = "Hair",
				on = "Head",
				model = 0,
				mesh = 138440372438030,
				color = C(30, 28, 32),
				size = V(1.373, 1.3, 1.017) * V(1.4, 1.3, 1.6),
				at = CFrame.new(0, 0.30, 0.095),
				replaces = {},
				prompt = "wild spiky black hair wig for a blocky toy head, hair only: thick chunky pointed tufts sweeping up and back, open at the front; stylized low poly, 500 triangles",
			},
			{
				name = "Kanabo",
				on = "RightHand",
				model = 0,
				mesh = 133274675009144,
				color = C(112, 76, 54),
				size = V(KANABO_WIDTH, KANABO_LENGTH, KANABO_WIDTH),
				-- held forward and a little out, so it clears the arm and the head in every pose
				at = held(A(rad(-34), 0, 0) * A(0, 0, rad(-16)), KANABO_LENGTH * 0.37, V(1, 0.285, 1), V(0, 0, -0.1)),
				replaces = { "Shaft", "ClubHead" },
				pieces = kanaboPieces(),
				prompt = "very long thin baseball bat shaped club, six times taller than wide: slim handle at the bottom widening smoothly into a long thick upper body, knob at the bottom end; stylized low poly, 900 triangles",
			},
		},
	} :: Art,
}

-- Whether any id of this art is set (any image or mesh live).
function CharacterArt.live(art: Art?): boolean
	if not art then
		return false
	end
	if art.shirt ~= 0 or art.pants ~= 0 or art.face ~= 0 then
		return true
	end
	for _, m in art.meshes do
		if CharacterArt.meshLive(m) then
			return true
		end
	end
	return false
end

-- Whether a mesh has an id to load.
function CharacterArt.meshLive(m: Mesh): boolean
	return m.model ~= 0 or (m.mesh or 0) ~= 0
end

-- Names of the Part pieces the live art stands in for.
function CharacterArt.dropped(art: Art?): { [string]: boolean }
	local out: { [string]: boolean } = {}
	if not art then
		return out
	end
	for key, list in art.drops :: any do
		if (art :: any)[key] ~= 0 then
			for _, n in list do
				out[n] = true
			end
		end
	end
	for _, m in art.meshes do
		if CharacterArt.meshLive(m) then
			for _, n in m.replaces do
				out[n] = true
			end
		end
	end
	return out
end

-- The pieces only the art look wears, while any of its ids is set.
function CharacterArt.added(art: Art?): { any }
	if art and art.adds and CharacterArt.live(art) then
		return art.adds
	end
	return {}
end

-- How many Part pieces ride on the art's live meshes (they count toward the piece budget).
function CharacterArt.meshPieces(art: Art?): number
	local n = 0
	if art then
		for _, m in art.meshes do
			if CharacterArt.meshLive(m) and m.pieces then
				n += #m.pieces
			end
		end
	end
	return n
end

-- Every asset id the art uses (images and meshes), for checks.
function CharacterArt.ids(art: Art): { number }
	local out = {}
	for _, id in { art.shirt, art.pants, art.face } do
		if id ~= 0 then
			table.insert(out, id)
		end
	end
	for _, m in art.meshes do
		for _, id in { m.model, m.mesh or 0, m.texture or 0 } do
			if id ~= 0 then
				table.insert(out, id)
			end
		end
	end
	return out
end

return CharacterArt
