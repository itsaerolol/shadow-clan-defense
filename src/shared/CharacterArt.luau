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
	color: Color3?, -- Color on the MeshPart: what the far head block takes from a Hood
	-- Tints the texture: the Rig swaps TextureID for the SurfaceAppearance of the same name in
	-- shared/CharacterSkins.model.json (scripts cannot set ColorMap, only clone one) and sets
	-- its Color. The generator made the hood grey; Kaen's is charcoal.
	tint: Color3?,
	replaces: { string }, -- Part pieces this mesh stands in for
	prompt: string, -- what was asked of the mesh generator (kept for the next batch)
}

export type Art = {
	shirt: number, -- image asset ids. 0 = not uploaded yet
	pants: number,
	face: number,
	-- Part pieces each painted image stands in for (dropped while that id is set).
	drops: { shirt: { string }?, pants: { string }?, face: { string }? },
	meshes: { Mesh },
}

local V = Vector3.new
local A = CFrame.Angles
local rad = math.rad

local CharacterArt = {}

CharacterArt.units = {
	kaen = {
		shirt = 133418092103494, -- art/characters/kaen_shirt.png
		pants = 70568827995154, -- art/characters/kaen_pants.png
		face = 97580665314665, -- art/characters/kaen_face.png
		drops = {
			shirt = { "WrapL", "WrapR", "Sash" }, -- painted forearm wraps and the fire obi
			face = { "Mask" }, -- the painted cloth mask
		},
		meshes = {
			{
				name = "Hood",
				on = "Head",
				model = 0,
				mesh = 73822441934995,
				texture = 126687987403405,
				-- A closed cowl with an eye slit on the mesh's -X side, turned to face forward and
				-- widened (its own width, Z, is narrower than the head).
				size = V(1.7, 1.85, 1.6),
				at = CFrame.new(0, 0.08, 0.02) * A(0, -math.pi / 2, 0), -- slit at eye height
				color = Color3.fromRGB(38, 40, 48),
				tint = Color3.fromRGB(70, 74, 92),
				replaces = { "Hood", "Headband" }, -- the band would cross the eye slit
				prompt = "stylized low poly shinobi hood and cowl, open face, charcoal black cloth with soft folds, worn on a blocky Roblox head, no face",
			},
			{
				name = "KunaiR",
				on = "RightHand",
				model = 0,
				mesh = 111148650643660,
				texture = 79987049080792,
				size = V(0.25, 1.25, 0.14),
				at = CFrame.new(0.4, 1.9, -0.1) * A(0, 0, rad(-45)),
				replaces = { "KunaiR" },
				prompt = "stylized low poly kunai knife, dark steel leaf blade, ring pommel, grip wrapped in orange cloth",
			},
			{
				name = "KunaiL",
				on = "LeftHand",
				model = 0,
				mesh = 111148650643660,
				texture = 79987049080792,
				size = V(0.25, 1.25, 0.14),
				at = CFrame.new(-0.4, 1.9, -0.1) * A(0, 0, rad(45)),
				replaces = { "KunaiL" },
				prompt = "stylized low poly kunai knife, dark steel leaf blade, ring pommel, grip wrapped in orange cloth",
			},
		},
	} :: Art,
}

CharacterArt.oni = {
	gaki = {
		shirt = 81169850668331, -- art/characters/gaki_shirt.png (bare skin shading, straw rope, iron bracers)
		pants = 92652180951144, -- art/characters/gaki_pants.png (tiger hide at the hips)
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
				size = V(1.24, 0.79, 0.92),
				at = CFrame.new(0, 0.62, 0),
				replaces = { "HornL", "HornLTip", "HornR", "HornRTip" },
				prompt = "stylized low poly pair of short curved oni horns, bone white with darker ridged bases, to sit on top of a blocky Roblox head",
			},
			{
				name = "Club",
				on = "RightHand",
				model = 0,
				mesh = 120104502651699,
				texture = 108582748858559,
				size = V(1.0, 2.6, 1.0),
				at = CFrame.new(0, 2.4, -0.6) * A(rad(-25), 0, 0),
				replaces = { "Shaft", "ClubHead" },
				prompt = "stylized low poly wooden oni club, thick knotted head with iron studs, wrapped grip, cartoon proportions",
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
