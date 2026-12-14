-- UI tokens from docs/design/ui-system.md section 1 ("Ink and Seal").
-- Colours, type sizes, element and category tables. Client only.
local C = Color3.fromRGB

local Tokens = {}

Tokens.color = {
	INK = C(12, 12, 16),
	PANEL = C(18, 18, 22),
	PANEL_HI = C(30, 31, 42),
	PANEL_LO = C(8, 8, 10),
	LINE = C(70, 70, 80),
	STEEL = C(150, 158, 178),
	STEEL_DK = C(86, 92, 112),
	WHITE = C(255, 255, 255),
	MUTE = C(200, 200, 210),
	PAPER = C(244, 236, 220),
	GOLD = C(255, 196, 48),
	LIME = C(120, 230, 40),
	RED = C(230, 40, 60),
	SEAL = C(214, 48, 38),
	GREY = C(120, 120, 128),
	NEXT = C(157, 255, 90),
	BRASS = C(214, 172, 96),
	-- Clan Map (clan-map-spec 6.1)
	MAP_PAPER = C(226, 216, 192),
	MAP_WASH = C(168, 172, 160),
	MAP_SLATE = C(74, 82, 96),
	MAP_FOG = C(196, 190, 172),
	MAP_INK = C(36, 34, 40),
	MAP_BG = C(18, 18, 22),
	MAP_MIST = C(108, 134, 138), -- the Clan Map fog: one flat cool mist
	MAP_MIST_WISP = C(160, 184, 188), -- the faint texture drifting over the fog
	MAP_COAST = C(186, 206, 208), -- the solid line along the fog's edge
}

-- Header plaque fills, top and bottom (ui-v2 section 9): one per panel family.
Tokens.header = {
	default = { C(92, 98, 124), C(40, 43, 58) },
	ninjas = { C(176, 72, 196), C(88, 30, 108) },
	recruit = { C(58, 170, 200), C(20, 84, 112) },
	forge = { C(240, 130, 48), C(132, 58, 16) },
	market = { C(232, 178, 48), C(130, 84, 8) },
	mission = { C(214, 60, 48), C(112, 22, 24) },
}

-- Button fills: top, bottom, lip.
Tokens.button = {
	go = { C(150, 245, 40), C(60, 190, 20), C(24, 110, 16) },
	gold = { C(255, 222, 96), C(240, 150, 20), C(150, 84, 8) },
	danger = { C(250, 84, 72), C(196, 24, 44), C(112, 10, 28) },
	-- The quiet styles (owner, 2026-12-13, replacing the three tone grey). Off shades are for a
	-- button that cannot be used now.
	ink = { C(50, 60, 90), C(28, 34, 52), C(16, 19, 30) },
	inkOff = { C(38, 43, 60), C(27, 31, 44), C(16, 19, 30) },
	indigo = { C(90, 99, 224), C(62, 70, 188), C(34, 40, 110) },
	indigoOff = { C(56, 61, 118), C(42, 46, 92), C(24, 27, 56) },
	paper = { C(244, 233, 204), C(218, 203, 163), C(150, 128, 90) },
	paperOff = { C(158, 150, 126), C(134, 126, 104), C(90, 84, 68) },
	info = { C(84, 150, 255), C(40, 84, 220), C(20, 44, 130) },
}

Tokens.button.disabled = Tokens.button.inkOff
Tokens.button.steel = Tokens.button.ink -- old name, still used by the Clan Map
-- Words on a paper button: dark, with no outline.
Tokens.paperText = { on = C(58, 39, 24), off = C(72, 66, 52) }

Tokens.health = {
	healthy = { C(120, 240, 60), C(40, 170, 30) },
	hurt = { C(255, 208, 64), C(214, 130, 16) },
	critical = { C(255, 92, 92), C(196, 16, 30) },
	oni = { C(255, 92, 92), C(196, 16, 30) },
	oniTrack = C(43, 16, 21),
	shell = C(90, 220, 240), -- Uzu's Tide Shell and the Ironhide omen
}

-- Element colours for UI: bright for marks and borders, dark for backings.
Tokens.element = {
	Fire = { bright = C(255, 112, 48), dark = C(178, 52, 20) },
	Wind = { bright = C(60, 214, 170), dark = C(18, 128, 104) },
	Earth = { bright = C(232, 176, 62), dark = C(148, 98, 22) },
	Water = { bright = C(72, 150, 255), dark = C(28, 78, 190) },
}

-- Toast kinds (ui-system 2.5).
Tokens.toast = {
	error = C(200, 30, 40),
	info = C(60, 66, 90),
	reward = C(190, 130, 10),
	team = C(110, 70, 200),
}

Tokens.font = {
	display = Enum.Font.LuckiestGuy,
	body = Enum.Font.FredokaOne,
}

-- Type scale: size in du and font.
Tokens.type = {
	D1 = { 48, "display" },
	D2 = { 34, "display" },
	D3 = { 26, "display" },
	D4 = { 20, "display" },
	D5 = { 15, "display" },
	B1 = { 20, "body" },
	B2 = { 16, "body" },
	B3 = { 13, "body" },
}

-- Text stroke thickness by size (ui-system 1.4).
function Tokens.strokeFor(size: number): number
	if size >= 40 then
		return 4
	elseif size >= 26 then
		return 3
	elseif size >= 18 then
		return 2.5
	end
	return 1.6
end

return Tokens
