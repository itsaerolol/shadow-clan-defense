-- The Clan Map's bright lobby backdrop (owner, 2026-12-13): code-drawn scenery behind the party
-- screen, in flat UI shapes. Deep blue sky, a big tree at the left, a stone temple with violet
-- neon at the centre, a floating crystal at the top right, and a pale stone floor at the bottom.
-- Everything is sized in scale, so it fills any screen. Pure scenery: no words, no hit pads.
--
-- local frame = LobbyBackdrop.new(Ui, parent) -- parent is a full-screen frame
local LobbyBackdrop = {}

local C = Color3.fromRGB

local SKY_TOP = C(0, 16, 190)
local SKY_LOW = C(38, 120, 230)
local STONE = C(96, 104, 122)
local STONE_DK = C(52, 58, 78)
local STONE_LT = C(140, 150, 170)
local BRASS = C(214, 172, 96)
local TRUNK = C(58, 38, 26)
local LEAF_A = C(16, 54, 140)
local LEAF_B = C(24, 88, 170)
local LEAF_C = C(52, 140, 200)
local NEON = C(176, 92, 255)
local CYAN = C(120, 240, 255)
local FLOOR_A = C(154, 158, 168)
local FLOOR_B = C(104, 108, 122)
local GRASS = C(74, 170, 84)

function LobbyBackdrop.new(Ui: any, parent: Instance): Frame
	local root = Ui.new("Frame", {
		Name = "LobbyBackdrop", Size = UDim2.fromScale(1, 1), BorderSizePixel = 0,
		BackgroundColor3 = SKY_TOP, Parent = parent,
	})
	Ui.gradient(root, SKY_TOP, SKY_LOW, 90)

	local function box(name: string, x: number, y: number, w: number, h: number, color: Color3, transp: number?, rot: number?, round_: boolean?)
		local f = Ui.new("Frame", {
			Name = name, BorderSizePixel = 0, BackgroundTransparency = transp or 0, Rotation = rot or 0,
			Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, h), BackgroundColor3 = color, Parent = root,
		})
		if round_ then
			Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = f })
		end
		return f
	end
	local function circle(name: string, x: number, y: number, s: number, color: Color3, transp: number?)
		return box(name, x, y, s, s * 0.82, color, transp, 0, true)
	end

	-- Glow top right, behind the crystal.
	circle("Glow", 0.8, 0.0, 0.24, C(140, 220, 255), 0.55)

	-- Clouds: flat white puffs across the top.
	for i, cl in {
		{ 0.14, 0.05, 0.2 }, { 0.2, 0.03, 0.15 }, { 0.42, 0.08, 0.18 },
		{ 0.62, 0.04, 0.22 }, { 0.05, 0.16, 0.12 }, { 0.55, 0.15, 0.13 },
	} do
		box(`Cloud{i}`, cl[1], cl[2], cl[3], cl[3] * 0.34, Ui.WHITE, 0.35, 0, true)
	end

	-- The temple, centre-left: stacked stone tiers with brass roof trim.
	local tx = 0.3
	box("TempleBase", tx, 0.52, 0.2, 0.3, STONE, 0)
	box("TempleBaseTrim", tx - 0.008, 0.52, 0.216, 0.018, BRASS, 0)
	box("TempleMid", tx + 0.03, 0.38, 0.14, 0.15, STONE_DK, 0)
	box("TempleRoof", tx + 0.018, 0.33, 0.164, 0.03, STONE_LT, 0, -3)
	box("TempleRoofGold", tx + 0.018, 0.325, 0.164, 0.012, BRASS, 0, -3)
	box("TempleTop", tx + 0.062, 0.22, 0.076, 0.12, STONE, 0)
	box("TempleSpire", tx + 0.088, 0.13, 0.024, 0.1, BRASS, 0, 0, true)
	circle("TempleSun", tx + 0.088, 0.1, 0.03, BRASS, 0.1)
	box("TempleDoor", tx + 0.075, 0.64, 0.05, 0.18, C(20, 22, 34), 0, 0, true)
	for i, wy in { 0.42, 0.56, 0.68 } do
		box(`TempleWin{i}`, tx + 0.02 + (i - 1) * 0.001, wy, 0.018, 0.03, CYAN, 0.25, 0, true)
		box(`TempleWinB{i}`, tx + 0.155, wy, 0.018, 0.03, CYAN, 0.45, 0, true)
	end
	box("TempleAnnex", tx + 0.19, 0.62, 0.07, 0.2, STONE_DK, 0)
	box("TempleAnnexRoof", tx + 0.182, 0.585, 0.086, 0.022, BRASS, 0, 4)

	-- Violet neon strips climbing the temple face, and one cyan bar beside the door.
	for i, nx in { 0.345, 0.375, 0.405 } do
		box(`Neon{i}`, nx, 0.26, 0.011, 0.34, NEON, 0.15, 2)
	end
	box("NeonCyan", 0.25, 0.58, 0.05, 0.014, CYAN, 0.1)
	box("NeonCyan2", 0.44, 0.7, 0.04, 0.012, CYAN, 0.25)

	-- The big tree at the left: trunk and branches, then a canopy of leaf clusters.
	box("Trunk", 0.015, 0.52, 0.045, 0.48, TRUNK, 0, 7)
	box("TrunkLow", -0.01, 0.72, 0.06, 0.3, TRUNK, 0, -10)
	box("BranchA", 0.06, 0.34, 0.16, 0.022, TRUNK, 0, -24)
	box("BranchB", 0.05, 0.26, 0.18, 0.02, TRUNK, 0, 14)
	box("BranchC", 0.09, 0.44, 0.13, 0.018, TRUNK, 0, -38)
	local leaves = {
		{ 0.0, 0.0, 0.1 }, { 0.08, -0.02, 0.09 }, { 0.16, 0.0, 0.08 }, { 0.22, 0.03, 0.07 },
		{ 0.03, 0.08, 0.09 }, { 0.11, 0.06, 0.1 }, { 0.19, 0.09, 0.08 }, { 0.25, 0.11, 0.06 },
		{ 0.06, 0.16, 0.1 }, { 0.14, 0.15, 0.09 }, { 0.21, 0.18, 0.07 }, { 0.1, 0.24, 0.08 },
		{ 0.17, 0.24, 0.06 }, { 0.02, 0.2, 0.07 }, { 0.27, 0.05, 0.05 }, { 0.05, 0.3, 0.06 },
		{ 0.13, 0.3, 0.07 }, { 0.2, 0.29, 0.05 }, { 0.08, 0.12, 0.07 }, { 0.15, 0.11, 0.06 },
		{ 0.23, 0.2, 0.055 }, { 0.04, -0.03, 0.08 }, { 0.12, 0.2, 0.06 }, { 0.18, 0.04, 0.07 },
		{ 0.0, 0.14, 0.08 }, { 0.26, 0.16, 0.05 }, { 0.09, 0.36, 0.05 }, { 0.16, 0.35, 0.045 },
		{ 0.22, 0.26, 0.05 }, { 0.28, 0.09, 0.045 },
	}
	for i, lf in leaves do
		circle(`Leaf{i}`, lf[1], lf[2], lf[3], if i % 3 == 0 then LEAF_C elseif i % 3 == 1 then LEAF_A else LEAF_B, 0.05)
	end

	-- The floating crystal, top right: diamonds over a lit platform.
	box("CrystalA", 0.845, 0.03, 0.055, 0.075, C(190, 240, 255), 0.15, 45, true)
	box("CrystalB", 0.885, 0.09, 0.04, 0.055, C(150, 220, 255), 0.25, 45, true)
	box("CrystalC", 0.815, 0.1, 0.03, 0.042, C(220, 250, 255), 0.2, 45, true)
	box("CrystalBase", 0.8, 0.17, 0.13, 0.028, STONE_DK, 0.05, -6)
	box("CrystalStripA", 0.805, 0.185, 0.12, 0.012, CYAN, 0.1, -6)
	box("CrystalStripB", 0.81, 0.205, 0.11, 0.01, C(255, 170, 230), 0.2, -6)

	-- The stone floor: pale slabs with seams running to a vanishing point, grass at the edges.
	local floor = box("Floor", 0, 0.82, 1, 0.18, FLOOR_A, 0)
	Ui.gradient(floor, FLOOR_B, FLOOR_A, 90)
	for i, sx in { 0.12, 0.26, 0.4, 0.54, 0.68, 0.82 } do
		box(`Seam{i}`, sx, 0.83, 0.004, 0.16, C(70, 74, 88), 0.3, (sx - 0.47) * 40)
	end
	box("SeamRow", 0, 0.9, 1, 0.006, C(70, 74, 88), 0.35)
	box("GrassL", 0.2, 0.815, 0.16, 0.035, GRASS, 0.1, -2, true)
	box("GrassR", 0.58, 0.84, 0.2, 0.04, GRASS, 0.15, 2, true)

	-- A few sparks in the sky.
	for i, sp in { { 0.3, 0.06 }, { 0.52, 0.12 }, { 0.7, 0.05 }, { 0.36, 0.2 }, { 0.66, 0.22 } } do
		circle(`Spark{i}`, sp[1], sp[2], 0.008, Ui.WHITE, 0.3)
	end

	-- The last strip stays plain dark: the screen's black bottom bar sits over it.
	box("BaseStrip", 0, 0.93, 1, 0.07, C(8, 8, 12), 0)

	return root
end

return LobbyBackdrop
