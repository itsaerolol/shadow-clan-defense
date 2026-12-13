-- Looks (m7-spec 10.3): crest, title, scarf dye, deploy mark. All code drawn: a colour, and for a
-- crest or a mark the name of a simple shape the client draws. No uploads.
-- source: "koban" (bought), "unlock" (clan level), "path" (Clan Path), "pass" (a game pass).
local C3 = Color3.fromRGB
local K = {}

K.SLOTS = { "crest", "title", "dye", "mark" }
K.PRICE = { crest = 1500, title = 800, dye = 1200, mark = 2000 } -- koban

K.list = {} :: { any }
K.byId = {} :: { [string]: any }

local function add(id: string, slot: string, name: string, source: string, color: Color3?, shape: string?, pass: string?)
	local row = {
		id = id, slot = slot, name = name, source = source,
		color = color, shape = shape, pass = pass,
		price = if source == "koban" then K.PRICE[slot] else nil,
	}
	table.insert(K.list, row)
	K.byId[id] = row
end

-- Bought with koban.
add("crest_wave", "crest", "Rolling Wave", "koban", C3(90, 190, 230), "wave")
add("crest_flame", "crest", "Still Flame", "koban", C3(240, 110, 60), "flame")
add("crest_peak", "crest", "Grey Peak", "koban", C3(170, 180, 196), "peak")
add("crest_fan", "crest", "War Fan", "koban", C3(220, 70, 80), "fan")
add("crest_leaf", "crest", "Fallen Leaf", "koban", C3(130, 190, 90), "leaf")
add("crest_star", "crest", "Seven Points", "koban", C3(240, 200, 90), "star")
add("title_quiet", "title", "The Quiet", "koban")
add("title_swift", "title", "Swiftfoot", "koban")
add("title_stone", "title", "Stonehand", "koban")
add("title_lantern", "title", "Lantern Bearer", "koban")
add("title_nightowl", "title", "Night Owl", "koban")
add("title_oni", "title", "Oni Breaker", "koban")
add("dye_crimson", "dye", "Crimson", "koban", C3(200, 40, 60))
add("dye_jade", "dye", "Jade", "koban", C3(60, 170, 120))
add("dye_saffron", "dye", "Saffron", "koban", C3(240, 170, 40))
add("dye_plum", "dye", "Plum", "koban", C3(140, 70, 150))
add("dye_snow", "dye", "Snow", "koban", C3(235, 238, 245))
add("dye_ink", "dye", "Ink", "koban", C3(30, 32, 44))
add("mark_wave", "mark", "Water Ring", "koban", C3(90, 190, 230), "wave")
add("mark_thorn", "mark", "Thorn Ring", "koban", C3(130, 190, 90), "thorn")
add("mark_sun", "mark", "Sun Ring", "koban", C3(240, 190, 70), "sun")

-- Clan level (3.3).
add("crest_pines", "crest", "Twin Pines", "unlock", C3(90, 160, 100), "pines")
add("dye_indigo", "dye", "Indigo", "unlock", C3(60, 70, 160))
add("title_gatekeeper", "title", "Gatekeeper", "unlock")
add("mark_inkring", "mark", "Ink Ring", "unlock", C3(40, 42, 56), "ink")
add("crest_crow", "crest", "Crow in Flight", "unlock", C3(60, 64, 80), "crow")
add("title_warden", "title", "Warden", "unlock")
add("crest_oath", "crest", "Oathkeeper", "unlock", C3(214, 48, 38), "oath")
add("title_25", "title", "Elder", "unlock")
add("title_30", "title", "Shadow Elder", "unlock")
add("title_40", "title", "Mountain Shadow", "unlock")
add("title_50", "title", "Legend of the Hold", "unlock")

-- Clan Path (7.5).
add("title_passkeeper", "title", "Pass Keeper", "path")
add("dye_reed", "dye", "Reed", "path", C3(150, 190, 100))
add("dye_cinder", "dye", "Cinder", "path", C3(190, 90, 50))
add("title_comrade", "title", "Comrade", "path")
add("mark_brush", "mark", "Brush Stroke", "path", C3(80, 60, 50), "brush")
add("crest_newmoon", "crest", "New Moon", "path", C3(190, 200, 230), "moon")
add("title_faithful", "title", "Faithful", "path")
add("crest_dawns", "crest", "Thirty Dawns", "path", C3(245, 170, 90), "sun")
add("crest_summit", "crest", "Summit", "path", C3(200, 215, 240), "peak")
add("title_nightwalker", "title", "Nightwalker", "path")
add("mark_oathseal", "mark", "Oath Seal", "path", C3(214, 48, 38), "seal")
add("title_benefactor", "title", "Benefactor", "path")
add("title_recruiter", "title", "Recruiter", "path")

-- Clan Patron.
add("crest_goldcrow", "crest", "Golden Crow", "pass", C3(245, 196, 60), "crow", "patron")
add("title_patron", "title", "Patron", "pass", nil, nil, "patron")
add("mark_goldring", "mark", "Gold Ring", "pass", C3(245, 196, 60), "seal", "patron")

-- Ink Master Looks: 4 crests, 3 dyes, 2 marks, 2 titles.
add("crest_ink_dragon", "crest", "Ink Dragon", "pass", C3(40, 42, 56), "wave", "looks_ink")
add("crest_ink_crane", "crest", "Ink Crane", "pass", C3(230, 232, 240), "crow", "looks_ink")
add("crest_ink_tiger", "crest", "Ink Tiger", "pass", C3(240, 150, 60), "flame", "looks_ink")
add("crest_ink_koi", "crest", "Ink Koi", "pass", C3(230, 80, 70), "fan", "looks_ink")
add("dye_inkwash", "dye", "Ink Wash", "pass", C3(96, 100, 116), nil, "looks_ink")
add("dye_vermilion", "dye", "Vermilion", "pass", C3(230, 76, 40), nil, "looks_ink")
add("dye_paper", "dye", "Rice Paper", "pass", C3(244, 236, 220), nil, "looks_ink")
add("mark_ink_drop", "mark", "Ink Drop", "pass", C3(30, 32, 44), "ink", "looks_ink")
add("mark_ink_brush", "mark", "Dry Brush", "pass", C3(96, 100, 116), "brush", "looks_ink")
add("title_inkmaster", "title", "Ink Master", "pass", nil, nil, "looks_ink")
add("title_calm", "title", "Calm Hand", "pass", nil, nil, "looks_ink")

-- Storm Looks: data only, for a later season.
add("crest_storm_bolt", "crest", "Forked Sky", "pass", C3(250, 230, 90), "star", "looks_storm")
add("crest_storm_cloud", "crest", "Black Cloud", "pass", C3(90, 96, 130), "wave", "looks_storm")
add("crest_storm_hawk", "crest", "Gale Hawk", "pass", C3(120, 230, 190), "crow", "looks_storm")
add("crest_storm_drum", "crest", "Thunder Drum", "pass", C3(200, 90, 200), "seal", "looks_storm")
add("dye_tempest", "dye", "Tempest", "pass", C3(70, 100, 170), nil, "looks_storm")
add("dye_lightning", "dye", "Lightning", "pass", C3(250, 230, 90), nil, "looks_storm")
add("dye_rain", "dye", "Rain", "pass", C3(130, 170, 200), nil, "looks_storm")
add("mark_bolt", "mark", "Bolt Ring", "pass", C3(250, 230, 90), "thorn", "looks_storm")
add("mark_gale", "mark", "Gale Ring", "pass", C3(120, 230, 190), "wave", "looks_storm")
add("title_stormcaller", "title", "Stormcaller", "pass", nil, nil, "looks_storm")
add("title_tempest", "title", "Eye of the Storm", "pass", nil, nil, "looks_storm")

return K
