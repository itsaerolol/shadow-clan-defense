-- Code-drawn marks (icons) on a 24 du grid, from ui-system 1.7. One colour per mark.
-- Shape fields: kind "bar" | "circle", x, y (top left of the unrotated box), w, h,
-- rot (degrees), r (corner radius in grid units, or "full"), cut (true: drawn in the
-- background colour, for holes and slits).
local Marks = {}

local function bar(x, y, w, h, rot, r)
	return { kind = "bar", x = x, y = y, w = w, h = h, rot = rot or 0, r = r or 2 }
end
-- A square of side s rotated 45, centred at (cx, cy).
local function diamond(cx, cy, s)
	return { kind = "bar", x = cx - s / 2, y = cy - s / 2, w = s, h = s, rot = 45, r = 2 }
end
local function circle(x, y, d)
	return { kind = "circle", x = x, y = y, w = d, h = d }
end

Marks.shapes = {
	Fire = { bar(9, 3, 6, 18, 0, 3), bar(4, 10, 5, 12, -20, 3), bar(15, 10, 5, 12, 20, 3) },
	Wind = { bar(3, 3, 18, 4, 0, "full"), bar(7, 10, 14, 4, 0, "full"), bar(2, 17, 10, 4, 0, "full") },
	Earth = { diamond(12, 10, 13), bar(2, 18, 20, 5, 0, 2) },
	Water = { circle(5, 9, 14), diamond(12, 8, 9) },
	Oni = {
		bar(4, 8, 16, 14, 0, 5),
		bar(6, 2, 3, 8, -20, 1),
		bar(15, 2, 3, 8, 20, 1),
		{ kind = "bar", x = 6, y = 13, w = 4, h = 2, rot = 0, r = 0, cut = true },
		{ kind = "bar", x = 14, y = 13, w = 4, h = 2, rot = 0, r = 0, cut = true },
	},
	Close = { bar(3, 10, 18, 4, 45, 2), bar(3, 10, 18, 4, -45, 2) },
	-- ui-system: Settings, three sliders each with a knob.
	Sliders = { bar(3, 5, 18, 3, 0, 1), bar(3, 11, 18, 3, 0, 1), bar(3, 17, 18, 3, 0, 1), circle(6, 3.5, 6), circle(14, 9.5, 6), circle(9, 15.5, 6) },
	Check = { bar(5, 12, 4, 8, -45, 2), bar(12, 6, 4, 14, 40, 2) },
	Gate = { bar(6, 7, 3, 16, 0, 1), bar(15, 7, 3, 16, 0, 1), bar(2, 3, 20, 3, 0, 1), bar(5, 9, 14, 3, 0, 1) },
	Slow = { bar(10, 2, 4, 20, 0, 2), bar(10, 2, 4, 20, 60, 2), bar(10, 2, 4, 20, -60, 2) },
	Pip = { diamond(12, 12, 14) },
	-- M5 traits (m5-spec 9.5)
	Burn = { bar(10, 4, 4.2, 12.6, 0, 2), bar(6.5, 9, 3.5, 8.4, -20, 2), bar(14, 9, 3.5, 8.4, 20, 2), bar(4, 19, 16, 3, 0, 1) },
	Chain = { circle(3, 15, 5), circle(10, 7, 5), circle(17, 13, 5), bar(5, 11, 9, 3, -48, 1), bar(12, 10, 8, 3, 34, 1) },
	Stun = { diamond(12, 12, 10), bar(3, 3, 3, 5, 45, 1), bar(18, 3, 3, 5, -45, 1), bar(3, 16, 3, 5, -45, 1), bar(18, 16, 3, 5, 45, 1) },
	Soak = { circle(6, 4, 12), diamond(12, 4, 8), bar(4, 18, 8, 2, 0, 1), bar(12, 21, 8, 2, 0, 1) },
	Rally = { bar(6, 3, 3, 18, 0, 1), bar(9, 3, 11, 8, 0, 1) },
	Splash = { circle(7, 9, 10), circle(1, 6, 5), circle(18, 5, 5), circle(10, 1, 4), bar(3, 20, 18, 3, 0, 1) },
	Star = { diamond(12, 12, 8) },
	-- M6 oni states (m6-spec 6.1 to 6.3): Leap (an arc over a post), Haste (three streaks and a
	-- chevron), Shell (a dome over a base line).
	Leap = { bar(2, 18, 20, 3, 0, 1), bar(10, 10, 3, 10, 0, 1), bar(3, 8, 9, 3, -40, "full"), bar(12, 8, 9, 3, 40, "full") },
	Haste = { bar(2, 5, 12, 3, 0, "full"), bar(4, 11, 10, 3, 0, "full"), bar(2, 17, 12, 3, 0, "full"), bar(14, 7, 3, 9, -40, 1), bar(14, 10, 3, 9, 40, 1) },
	-- Omens (m6-spec 7.3): Swift (two chevrons), Siege (a ram head on a gate post), Mending
	-- (a cross), Ironhide (a shell dome with a rivet line).
	Swift = { bar(3, 6, 10, 4, 45, 1), bar(3, 14, 10, 4, -45, 1), bar(11, 6, 10, 4, 45, 1), bar(11, 14, 10, 4, -45, 1) },
	Siege = { bar(17, 2, 4, 20, 0, 1), bar(2, 9, 13, 6, 0, 2), bar(12, 7, 4, 10, 0, 2) },
	Mending = { bar(9, 3, 6, 18, 0, 2), bar(3, 9, 18, 6, 0, 2) },
	Ironhide = { circle(3, 4, 18), { kind = "bar", x = 3, y = 14, w = 18, h = 10, rot = 0, r = 0, cut = true }, bar(2, 13, 20, 3, 0, 1) },
	Shell = { circle(3, 5, 18), { kind = "bar", x = 6, y = 8, w = 12, h = 12, rot = 0, r = 6, cut = true }, bar(1, 18, 22, 3, 0, 1) },
	-- M7 belt (m7-spec 1.7): the Orders tag and the Market lantern.
	Tag = { bar(4, 2, 16, 20, 0, 3), { kind = "circle", x = 10.5, y = 3.5, w = 3, h = 3, cut = true }, { kind = "bar", x = 7, y = 11, w = 10, h = 2, rot = 0, r = 1, cut = true }, { kind = "bar", x = 7, y = 16, w = 10, h = 2, rot = 0, r = 1, cut = true } },
	Lantern = { bar(6, 5, 12, 14, 0, 5), bar(8, 2, 8, 3, 0, 1), bar(8, 19, 8, 3, 0, 1) },
	-- Locked card (ui-system 2.4) and the empty slot's plus.
	Lock = { bar(4, 10, 16, 12, 0, 2), bar(7, 3, 3, 10, 0, 1), bar(14, 3, 3, 10, 0, 1), bar(7, 2, 10, 3, 0, 1), { kind = "bar", x = 11, y = 14, w = 2, h = 5, rot = 0, r = 0, cut = true } },
	Plus = { bar(10, 3, 4, 18, 0, 2), bar(3, 10, 18, 4, 0, 2) },
	-- The party leader's badge (EN-1 sheet): three points on a band.
	Crown = { diamond(5, 9, 6), diamond(12, 6, 7), diamond(19, 9, 6), bar(3, 10, 18, 7, 0, 1), bar(3, 19, 18, 3, 0, 1) },
	-- M6 forge: the belt's hammer, the two gear slots and the materials (m6-spec 9.2, 9.3).
	Hammer = { bar(3, 3, 13, 8, 45, 2), bar(12, 10, 4, 14, -45, 1) },
	Kunai = { diamond(14, 8, 9), bar(6, 12, 4, 8, 45, 1), circle(2, 17, 6), { kind = "circle", x = 3.5, y = 18.5, w = 3, h = 3, cut = true } },
	Charm = { bar(7, 8, 10, 15, 0, 2), bar(10, 1, 4, 8, 0, 1), { kind = "bar", x = 10, y = 12, w = 4, h = 7, rot = 0, r = 0, cut = true } },
	Iron = { diamond(7, 15, 8), diamond(17, 15, 8), diamond(12, 8, 8), bar(2, 20, 20, 3, 0, 1) },
	Cord = { circle(3, 3, 18), { kind = "circle", x = 7, y = 7, w = 10, h = 10, cut = true }, bar(15, 16, 4, 8, -40, 1) },
	Reed = { bar(5, 4, 3, 19, -10, 1), bar(11, 2, 3, 21, 0, 1), bar(17, 4, 3, 19, 10, 1), bar(4, 3, 5, 7, -10, "full"), bar(16, 3, 5, 7, 10, "full") },
	Coal = { bar(3, 9, 11, 12, 15, 3), bar(11, 7, 10, 10, -20, 3), diamond(12, 17, 9) },
	Horn = { bar(5, 15, 12, 7, 0, 3), bar(9, 8, 8, 11, 20, 3), bar(14, 2, 5, 11, 40, 2) },
	-- Ninja (belt tile NINJAS): a four point throwing star with a hole.
	Ninja = {
		diamond(12, 12, 9),
		bar(10, 1, 4, 22, 0, "full"),
		bar(1, 10, 22, 4, 0, "full"),
		{ kind = "circle", x = 9.5, y = 9.5, w = 5, h = 5, cut = true },
	},
}

-- M7 crests (m7-spec 10.3): one glyph per Cosmetics shape.
local S = Marks.shapes
S.Crest_wave = { bar(2, 9, 9, 3, -30, "full"), bar(8, 11, 9, 3, 30, "full"), bar(14, 9, 9, 3, -30, "full"), bar(3, 17, 18, 3, 0, "full") }
S.Crest_flame = { bar(9, 3, 6, 16, 0, 3), bar(5, 10, 5, 10, -22, 3), bar(14, 10, 5, 10, 22, 3), circle(7, 12, 10) }
S.Crest_peak = { diamond(9, 14, 10), diamond(16, 16, 8), bar(2, 19, 20, 3, 0, 1) }
S.Crest_fan = { bar(10, 3, 4, 17, 0, 2), bar(6, 4, 4, 16, -30, 2), bar(14, 4, 4, 16, 30, 2), circle(9, 17, 6) }
S.Crest_leaf = { diamond(12, 10, 11), bar(11, 12, 2, 10, 25, 1) }
S.Crest_star = { diamond(12, 12, 9), bar(11, 2, 2, 20, 0, 1), bar(2, 11, 20, 2, 0, 1) }
S.Crest_pines = { diamond(8, 8, 8), diamond(8, 14, 9), diamond(17, 11, 7), diamond(17, 16, 8), bar(2, 21, 20, 2, 0, 1) }
S.Crest_crow = { bar(1, 8, 12, 4, 25, "full"), bar(11, 8, 12, 4, -25, "full"), circle(9, 11, 6), bar(11, 15, 2, 6, 0, 1) }
S.Crest_oath = { bar(10, 2, 4, 17, 0, 1), bar(6, 6, 12, 3, 0, 1), circle(8, 16, 8) }
S.Crest_sun = { circle(7, 7, 10), bar(11, 1, 2, 4, 0, 1), bar(11, 19, 2, 4, 0, 1), bar(1, 11, 4, 2, 0, 1), bar(19, 11, 4, 2, 0, 1) }
S.Crest_moon = { circle(4, 4, 16), { kind = "circle", x = 9, y = 2, w = 14, h = 14, cut = true } }
S.Crest_seal = { bar(4, 4, 16, 16, 0, 3), { kind = "bar", x = 8, y = 8, w = 8, h = 8, rot = 45, r = 1, cut = true } }
S.Crest_thorn = { diamond(12, 4, 6), diamond(20, 12, 6), diamond(12, 20, 6), diamond(4, 12, 6), circle(8, 8, 8) }
S.Crest_ink = { circle(6, 8, 13), circle(3, 4, 5), circle(17, 17, 4), diamond(12, 8, 8) }
S.Crest_brush = { bar(3, 9, 18, 5, -30, 2), bar(5, 14, 14, 3, -30, 1) }

-- Clan Map controls (owner, 2026-12-13: symbols over text).
S.Info = { circle(9.5, 2.5, 5), bar(10, 9, 4, 11, 0, 1), bar(7, 9, 5, 3, 0, 1), bar(7, 18, 10, 3, 0, 1) }
S.Swap = {
	bar(3, 6, 15, 3, 0, 1), bar(13.5, 3.6, 7, 3, 38, 1), bar(13.5, 8.4, 7, 3, -38, 1),
	bar(6, 15, 15, 3, 0, 1), bar(3.5, 12.6, 7, 3, -38, 1), bar(3.5, 17.4, 7, 3, 38, 1),
}
S.Unlock = { bar(4, 11, 16, 11, 0, 2), bar(14, 2, 3, 11, 0, 1), bar(7, 1, 10, 3, 0, 1), bar(7, 1, 3, 5, 0, 1), { kind = "bar", x = 11, y = 14, w = 2, h = 5, rot = 0, r = 0, cut = true } }

return Marks
